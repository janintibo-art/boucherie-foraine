class_name Crowd
extends Node3D
## La foule : deplacement, panique, mort, demembrement.
var kinds: Array = [] ## donnes par le circuit
const PIV := [Vector3(0, 0.95, 0), Vector3(0, 1.47, 0), Vector3(-0.19, 1.39, 0), Vector3(-0.28, 1.12, 0), Vector3(0.19, 1.39, 0), Vector3(0.28, 1.12, 0), Vector3(-0.095, 0.92, 0), Vector3(-0.105, 0.5, 0), Vector3(0.095, 0.92, 0), Vector3(0.105, 0.5, 0)]
const BONES := ["torso", "head", "uarmL", "farmL", "uarmR", "farmR", "thighL", "shinL", "thighR", "shinR"]
const PARENT := [-1, 0, 0, 2, 0, 4, 0, 6, 0, 8]
const BM := [32.0, 5.0, 2.6, 2.0, 2.6, 2.0, 8.0, 4.5, 8.0, 4.5]
enum { REPOS, MARCHE, FUITE, DANSE, CHOC, TITUBE }
var world: World
var fx: Fx
var game: Node
var total := 320
var active := 210
var reserve := 0
var killed := 0
var px := PackedFloat32Array(); var pz := PackedFloat32Array(); var py := PackedFloat32Array()
var ang := PackedFloat32Array(); var spd := PackedFloat32Array(); var ph := PackedFloat32Array(); var tm := PackedFloat32Array(); var sc := PackedFloat32Array(); var seed_ := PackedFloat32Array(); var gore := PackedFloat32Array()
var st := PackedInt32Array(); var kd := PackedInt32Array(); var alive := PackedByteArray(); var fear := PackedFloat32Array()
var mm := []
var mats_live: ShaderMaterial
var mat_part: ShaderMaterial
var buf := []
var bodies: Array = []
var trance := 0.0
var bighead := 0.0
var mini_ := 0.0
var tick := 0
var spots: Array = []
var shapes := {}
var colle: Array = [] ## Basis des passants qui tiennent aux murs du tube antigravite, sinon null
var spots_pris := {}
var cam := Vector3.ZERO

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	kinds = world.kinds; mats_live = ShaderMaterial.new(); mats_live.shader = G.shader("ped"); mats_live.set_shader_parameter("noise", G.tex("noise"))
	mat_part = mats_live.duplicate(); mat_part.set_shader_parameter("part", true)
	for k: String in kinds:
		var M := G.model("res://assets/peds/%s.glb" % k, false); var pair := []
		for far in 2:
			var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = M[k + ("_far" if far else "")][0]; m.instance_count = 90; m.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = mats_live; mi.layers = 2; mi.custom_aabb = AABB(Vector3(-220, -10, -220), Vector3(440, 40, 440)); add_child(mi); pair.append(m)
			if far: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.append(pair)
	for k in kinds.size() * 2: var b := PackedFloat32Array(); b.resize(90 * 20); buf.append(b)
	var warm := Node3D.new(); warm.position.y = -60.0; add_child(warm) # prechauffe les morceaux de corps : pas d'accroc au premier choc
	for k: String in kinds:
		var M := G.model("res://assets/peds/%s.glb" % k, false)
		for b in BONES: var mi := MeshInstance3D.new(); mi.mesh = M[b][0]; mi.material_override = mat_part; mi.layers = 2; warm.add_child(mi)
	get_tree().create_timer(3.0).timeout.connect(warm.queue_free)

func start(n_total: int, n_active: int) -> void:
	total = n_total; active = mini(n_active, n_total); reserve = total - active; killed = 0
	for a in [px, pz, py, ang, spd, ph, tm, sc, seed_, gore, fear]: a.resize(active)
	st.resize(active); kd.resize(active); alive.resize(active); colle.resize(active); colle.fill(null)
	# rassemblements : le long du circuit, dans les allees, devant les stands
	spots.clear()
	var n := world.track.size()
	for i in range(0, n, 5): var s := world.tdir[i].cross(Vector3.UP) * (randf_range(5.0, 10.5) * (1.0 if randf() < 0.5 else -1.0)); spots.append([world.track[i] + s, 5.0])
	for i in range(0, n, 13): spots.append([world.track[i], 5.0])
	for a in world.L.alleys: for k in 5: spots.append([Vector3(lerpf(a[0], a[2], k / 4.0), 0, lerpf(a[1], a[3], k / 4.0)), a[4]])
	for p in world.L.plazas: for k in 5: spots.append([Vector3(p[0], 0, p[1]), p[2] * 1.1])
	for d in world.stands: spots.append([d.x * Vector3(0, 0, -3.8), 2.6])
	spots.append_array(world.spots())
	for i in active: _spawn(i, true)

func _spawn(i: int, first := false) -> void:
	for q in 40:
		var s: Array = spots[randi() % spots.size()]; var a := randf() * TAU; var r: float = s[1] * sqrt(randf()); var x: float = s[0].x + cos(a) * r; var z: float = s[0].z + sin(a) * r; var mur: bool = s.size() > 2
		if not mur and not world.walkable(x, z, s[0].y): continue
		if mur and spots_pris.has(s[0]) and alive[spots_pris[s[0]]] == 1 and colle[spots_pris[s[0]]] != null: continue # un seul par place au mur
		var d := Vector2(x - cam.x, z - cam.z).length(); if (not first and d < 60.0) or (first and Vector2(x - game.start_pos.x, z - game.start_pos.z).length() < 15.0): continue
		px[i] = x; pz[i] = z; py[i] = s[0].y if mur else world.height(x, z, s[0].y); colle[i] = s[2] if mur else null; if mur: spots_pris[s[0]] = i
		break
	ang[i] = randf() * TAU; ph[i] = randf() * TAU; tm[i] = randf_range(0.5, 6.0); seed_[i] = randf(); gore[i] = 0.12 + 0.55 * pow(randf(), 2.5); fear[i] = 0.0
	kd[i] = world.poids[randi() % world.poids.size()]; sc[i] = randf_range(0.93, 1.08) * world.tailles[kd[i]]; st[i] = [REPOS, MARCHE, MARCHE, TITUBE, DANSE][randi() % 5]; spd[i] = _sp(st[i]); alive[i] = 1
	if colle[i] != null: st[i] = DANSE if randf() < 0.6 else REPOS; spd[i] = 0.0

func _sp(s: int) -> float: return [0.0, 1.2, 3.5, 0.0, 0.0, 0.7][s] * randf_range(0.85, 1.2)

func _process(dt: float) -> void:
	if alive.is_empty(): return
	var c := get_viewport().get_camera_3d(); if c: cam = c.global_position
	var cnt := PackedInt32Array(); cnt.resize(kinds.size() * 2)
	var bs := 1.0 if mini_ <= 0.0 else 0.45
	for i in active:
		if alive[i] == 0: continue
		var s := st[i]; var v := spd[i]; var a := ang[i]; var sn := sin(a); var cs := cos(a)
		if v > 0.0:
			var nx := px[i] - sn * v * dt; var nz := pz[i] - cs * v * dt
			if world.walkable(nx - sn * 0.5, nz - cs * 0.5, py[i]): px[i] = nx; pz[i] = nz; py[i] = world.height(nx, nz, py[i])
			else: ang[i] = a + 1.7 + randf() * 1.6
		ph[i] += dt * (v * 2.9 if s == MARCHE or s == TITUBE else (v * 2.3 if s == FUITE else (6.5 if s == DANSE else 3.0)))
		var dx := px[i] - cam.x; var dz := pz[i] - cam.z; var far := 1 if dx * dx + dz * dz > 1100.0 else 0
		var id := kd[i] * 2 + far; var k := cnt[id]; if k >= 90: continue
		cnt[id] = k + 1; var b: PackedFloat32Array = buf[id]; var o := k * 20; var z := sc[i] * bs
		b[o] = cs * z; b[o + 1] = 0.0; b[o + 2] = sn * z; b[o + 3] = px[i]; b[o + 4] = 0.0; b[o + 5] = z; b[o + 6] = 0.0; b[o + 7] = py[i]; b[o + 8] = -sn * z; b[o + 9] = 0.0; b[o + 10] = cs * z; b[o + 11] = pz[i]
		if colle[i] != null: # tete en bas ou de cote : orientation complete
			var C: Basis = colle[i]; for q in 3: b[o + q * 4] = C.x[q] * z; b[o + q * 4 + 1] = C.y[q] * z; b[o + q * 4 + 2] = C.z[q] * z
		var t := 0.72 + 0.28 * seed_[i]; b[o + 12] = t; b[o + 13] = t * (0.86 + 0.14 * fmod(seed_[i] * 7.0, 1.0)); b[o + 14] = t * (0.80 + 0.2 * fmod(seed_[i] * 13.0, 1.0)); b[o + 15] = 1.0
		b[o + 16] = fmod(ph[i], 1256.637); b[o + 17] = float(s); b[o + 18] = seed_[i]; b[o + 19] = gore[i]; buf[id] = b
	for id in cnt.size():
		var m: MultiMesh = mm[id / 2][id % 2]; if cnt[id] > 0: m.buffer = buf[id]
		m.visible_instance_count = cnt[id]
	if trance > 0.0: trance -= dt
	if mini_ > 0.0: mini_ -= dt
	if bighead > 0.0: bighead -= dt
	var bh := 1.0 if bighead <= 0.0 else 2.3
	if bh != _bh: _bh = bh; mats_live.set_shader_parameter("big_head", bh)
var _bh := 1.0

func _physics_process(dt: float) -> void:
	if alive.is_empty() or not game: return
	tick += 1; var cars: Array = game.cars; var nc := cars.size()
	var Pv := []; for c in cars: Pv.append([c.global_position, c.linear_velocity, c.linear_velocity.length(), c.half, c])
	# contacts voiture / pieton : boite de la voiture, a chaque pas
	for q in Pv:
		var P: Vector3 = q[0]; var R: float = q[3].z + 1.1; var R2 := R * R; var car: Car = q[4]; var inv: Transform3D
		var got := false
		for i in active:
			if alive[i] == 0: continue
			var dx := px[i] - P.x; if dx > R or dx < -R: continue
			var dz := pz[i] - P.z; if dx * dx + dz * dz > R2: continue
			if not got: inv = car.global_transform.affine_inverse(); got = true
			var l := inv * (Vector3(px[i], py[i] + 0.8, pz[i]) if colle[i] == null else Vector3(px[i], py[i], pz[i]) + (colle[i] as Basis).y * 0.8); var pad: float = q[2] * dt * 0.9
			if absf(l.x) < q[3].x + 0.30 + car.fauche and l.z > -q[3].z - 0.55 - pad and l.z < q[3].z + 0.3 and l.y > -0.9 and l.y < car.info.cab[6] + 0.7:
				if q[2] > 2.6: kill(i, car, q[1], l)
				elif colle[i] == null: # bouscule
					var out := car.global_basis * Vector3(signf(l.x), 0, 0); px[i] += out.x * 0.12; pz[i] += out.z * 0.12; st[i] = FUITE; spd[i] = 4.5; ang[i] = atan2(-out.x, -out.z); fear[i] = 3.0
	# decisions, une partie de la foule a chaque pas
	for i in range(tick % 8, active, 8):
		if alive[i] == 0:
			if reserve > 0: reserve -= 1; _spawn(i)
			continue
		tm[i] -= dt * 8.0; fear[i] = maxf(0.0, fear[i] - dt * 8.0)
		if st[i] == CHOC:
			if tm[i] <= 0.0: kill(i, game.player, Vector3(0, 4, 0), Vector3.ZERO, "ÉLECTROCUTÉ", true)
			continue
		if trance > 0.0: st[i] = DANSE; spd[i] = 0.0; continue
		if colle[i] != null: continue
		var danger := -1.0; var dir := Vector2.ZERO
		for q in Pv:
			if q[2] < 5.0: continue
			var dx: float = px[i] - q[0].x; var dz: float = pz[i] - q[0].z; var d2 := dx * dx + dz * dz; var rr: float = 6.5 + q[2] * 0.30
			if d2 > rr * rr: continue
			var along: float = (dx * q[1].x + dz * q[1].z) / q[2]; if along < -3.0: continue
			var side: float = (dx * q[1].z - dz * q[1].x) / q[2]; var im := 1.0 / (1.0 + absf(side)) + 1.0 / (1.0 + sqrt(d2) * 0.2)
			if im > danger: danger = im; var s := 1.0 if side >= 0.0 else -1.0; dir = Vector2(q[1].z, -q[1].x) / q[2] * s + Vector2(q[1].x, q[1].z) / q[2] * 0.35
		if danger > 0.0 and st[i] != FUITE and randf() < 0.60: continue # temps de reaction
		if danger > 0.0:
			if st[i] != FUITE and randf() < 0.16: G.play("scream%d" % [0, 1, 2, 4, 3, 5][kd[i] if randf() < 0.7 else randi() % 6], Vector3(px[i], py[i] + 1.5, pz[i]), 0.0, randf_range(0.85, 1.25), 0.32)
			# un sur trois reste petrifie, les autres detalent un peu n'importe ou
			if st[i] != FUITE: spd[i] = 0.0 if randf() < 0.34 else _sp(FUITE) * (0.8 if kd[i] == 4 else 1.0); ang[i] = atan2(-dir.x, -dir.y) + randfn(0.0, 0.75)
			elif spd[i] > 0.0 and randf() < 0.22: ang[i] = atan2(-dir.x, -dir.y) + randfn(0.0, 0.6)
			st[i] = FUITE; fear[i] = randf_range(1.5, 4.0)
		elif st[i] == FUITE:
			if fear[i] <= 0.0: st[i] = MARCHE; spd[i] = _sp(MARCHE); tm[i] = 2.0
			elif randf() < 0.2: ang[i] += randf_range(-0.8, 0.8)
		elif tm[i] <= 0.0:
			tm[i] = randf_range(2.5, 8.0); st[i] = [REPOS, MARCHE, MARCHE, MARCHE, TITUBE, DANSE][randi() % 6]; spd[i] = _sp(st[i]); ang[i] += randf_range(-1.8, 1.8)
	_corpses(Pv)
	# objets projetes
	if tick % 2 == 0:
		for p in get_tree().get_nodes_in_group("projectile"):
			if not is_instance_valid(p) or p.hot <= 0.0: continue
			var v: Vector3 = p.linear_velocity; if v.length_squared() < 34.0: continue
			var w: Vector3 = p.global_position; var rad := 0.9 if p.kind != "lampadaire" else 2.0
			for i in active:
				if alive[i] and absf(px[i] - w.x) < rad and absf(pz[i] - w.z) < rad and absf(py[i] + 0.9 - w.y) < 1.4: kill(i, p.by if p.by is Car else null, v, Vector3.ZERO, "DOMMAGE COLLATÉRAL")

func pick_near(p: Vector3, r: float):
	var best = null; var bd := r * r
	for i in range(randi() % 3, active, 3):
		if alive[i]: var d := (px[i] - p.x) ** 2 + (pz[i] - p.z) ** 2; if d < bd: bd = d; best = i
	return best
func alive_at(i) -> bool: return i != null and i < active and alive[i] == 1
func pos_of(i) -> Vector3: return Vector3(px[i], py[i], pz[i])

func shock(i: int) -> void:
	if alive[i] and st[i] != CHOC: st[i] = CHOC; spd[i] = 0.0; tm[i] = randf_range(0.5, 0.9)

func blast(p: Vector3, r: float, who: Car, how := "EXPLOSÉ") -> int:
	var n := 0
	for i in active:
		if alive[i] == 0: continue
		var d := Vector3(px[i], py[i] + 0.9, pz[i]) - p; if d.length() < r: n += 1; kill(i, who, d.normalized() * lerpf(17.0, 6.0, d.length() / r) + Vector3.UP * 6.0, Vector3.ZERO, how, how == "EXPLOSÉ")
	return n

func kill(i: int, car: Car, v: Vector3, l: Vector3, how := "", charred := false) -> void:
	if alive[i] == 0: return
	alive[i] = 0; killed += 1; var P := Vector3(px[i], py[i], pz[i]); var sp := v.length(); var k := clampf(sp / 24.0, 0.45, 1.5); var U := Vector3.UP if colle[i] == null else (colle[i] as Basis).y; var robot: bool = kinds[kd[i]] in world.fluide
	if robot: fx.fluide(P + U, v * 0.85 + Vector3.UP * 1.5, k)
	else: fx.blood(P + U, v * 0.85 + Vector3.UP * 1.5, k)
	fx.splash(P + U * 0.8, v, clampf(0.75 + sp * 0.016, 0.75, 1.5), robot, U)
	G.play("splat%d" % (randi() % 4) if not robot else "androide", P, clampf(-2.0 + sp * 0.16, -2.0, 5.0), randf_range(0.85, 1.2), 0.02)
	if randf() < 0.3: G.play("scream%d" % (randi() % 6), P, 1.0, randf_range(0.9, 1.3), 0.25)
	if car and how == "": car.bloody(clampf(k, 0.5, 1.4) * (0.15 if robot else 1.0)); car.linear_velocity *= 1.0 - clampf(38.0 / car.mass, 0.0, 0.04)
	if G.cfg.gore > 0 or true: _ragdoll(i, P, v, sp, l, car, charred)
	if game: game.on_kill(car, P, sp, how, l)

func _shape(b: int, ab: AABB) -> Shape3D:
	var key := [b, ab.size]; if shapes.has(key): return shapes[key]
	var s: Shape3D
	if b == 1: s = SphereShape3D.new(); s.radius = clampf(ab.size.x * 0.42, 0.09, 0.2)
	elif b == 0: s = BoxShape3D.new(); s.size = Vector3(minf(ab.size.x * 0.75, 0.42), 0.52, minf(ab.size.z * 0.7, 0.32))
	else: s = CapsuleShape3D.new(); s.radius = 0.055 if b < 6 else 0.075; s.height = clampf(ab.size.y * 0.8, 0.22, 0.5)
	shapes[key] = s; return s

func _ragdoll(i: int, P: Vector3, v: Vector3, sp: float, l: Vector3, car: Car, charred: bool) -> void:
	var M := G.model("res://assets/peds/%s.glb" % kinds[kd[i]], false); var X := Transform3D(Basis(Vector3.UP, ang[i]) if colle[i] == null else colle[i], P + (Vector3.UP if colle[i] == null else (colle[i] as Basis).y) * 0.05); var z := sc[i]
	var soft: bool = G.cfg.gore < 2; var cut := 0.0 if soft else clampf((sp - 9.0) / 24.0, 0.0, 0.85)
	var rb := []; var side := Vector3.ZERO
	if car: side = car.global_basis.x * clampf(l.x, -1, 1) * 2.6
	var base := v * randf_range(0.80, 1.12) + side + Vector3.UP * randf_range(1.5, 3.0 + sp * 0.17); var t := 0.72 + 0.28 * seed_[i]
	for b in 10:
		var me: Mesh = M[BONES[b]][0]; var r := RigidBody3D.new(); r.mass = BM[b]; r.collision_layer = 8; r.collision_mask = 1 | (4 if b == 0 and not car else 0); r.angular_damp = 1.6; r.linear_damp = 0.12
		var ab := me.get_aabb(); var c := CollisionShape3D.new(); c.shape = _shape(b, ab); c.position = Vector3(0, 0.14, 0) if b == 0 else (Vector3(0, 0.17, 0) if b == 1 else Vector3(ab.get_center().x, ab.get_center().y, 0)); r.add_child(c)
		var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = mat_part; mi.layers = 2; mi.scale = Vector3.ONE * z * (2.0 if b == 1 and _bh > 1.0 else 1.0); mi.visibility_range_end = 85.0; r.add_child(mi)
		mi.set_instance_shader_parameter("part_tint", Color(t, t * 0.95, t * 0.92)); if charred: mi.set_instance_shader_parameter("char_burn", 0.75)
		add_child(r); r.global_transform = X * Transform3D(Basis(), PIV[b] * z); r.linear_velocity = base * randf_range(0.92, 1.08); r.angular_velocity = X.basis * Vector3(randf_range(-4, 4) - sp * 0.10, randf_range(-3, 3), randf_range(-4, 4)); r.reset_physics_interpolation(); rb.append(r)
	var loose := 0
	for b in range(1, 10):
		if randf() < cut * (1.15 if b == 1 else (0.9 if b in [2, 4, 6, 8] else 0.45)):
			loose += 1; var d := Vector3(randfn(0, 1), randf_range(0.4, 1.6), randfn(0, 1)) * (2.0 + sp * 0.11); rb[b].linear_velocity += d
			for c in range(1, 10): if PARENT[c] == b: rb[c].linear_velocity += d
			rb[b].set_meta("saigne", 1.4); continue
		var j := ConeTwistJoint3D.new(); j.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, 1.1 if b in [2, 4, 6, 8] else 0.75); j.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, 0.5); add_child(j); j.global_transform = X * Transform3D(Basis(Vector3.BACK, PI / 2), PIV[b] * z); j.node_a = rb[PARENT[b]].get_path(); j.node_b = rb[b].get_path(); rb[b].set_meta("joint", j)
	bodies.append({"rb": rb, "t": 0.0, "p": P, "squash": 0, "drip": 0.0, "frozen": false, "robot": kinds[kd[i]] in world.fluide})
	var maxi_ := 16 if not G.vr else 11
	if bodies.size() > maxi_ + 26: _drop(bodies.pop_front())
	for q in bodies.size() - maxi_: _freeze(bodies[q])

func _freeze(b: Dictionary) -> void:
	if b.frozen: return
	b.frozen = true
	for r in b.rb: if is_instance_valid(r): r.freeze = true; r.collision_layer = 0; r.collision_mask = 0; if r.has_meta("joint") and is_instance_valid(r.get_meta("joint")): r.get_meta("joint").queue_free(); r.remove_meta("joint")
func _drop(b: Dictionary) -> void:
	_freeze(b)
	for r in b.rb: if is_instance_valid(r): r.queue_free()

func _corpses(Pv: Array) -> void:
	for b in bodies:
		if b.frozen: continue
		b.t += 0.0167
		if b.t < 1.5: # traines de sang en vol
			for r in b.rb:
				if r.has_meta("saigne") and randf() < 0.5: fx._em(fx.p_blood if not b.robot else fx.p_fluide, r.global_position, r.linear_velocity * 0.4 + fx._rv(0.7))
		elif tick % 6 == 0 and b.squash < 3:
			var c: Vector3 = b.rb[0].global_position
			if b.squash == 0 and b.t > 2.0 and b.rb[0].linear_velocity.length_squared() < 0.6: b.squash = 1; if not b.robot: fx.decal("blood3", Vector3(c.x, world.height(c.x, c.z, c.y), c.z), Vector3.UP, 1.7)
			for q in Pv:
				if q[2] < 3.0 or q[0].distance_squared_to(c) > 5.0: continue
				b.squash += 1; var w: Vector3 = q[1] * 0.5 + Vector3.UP * 2.0; G.play("splat%d" % (randi() % 4) if not b.robot else "androide", c, -3.0, 1.25, 0.08)
				if b.robot: fx.fluide(c, w, 0.4)
				else: fx.blood(c, w, 0.5); q[4].bloody(0.3)
		if b.t > 24.0: _freeze(b)
