class_name Car
extends RigidBody3D
## Voiture : suspension a rayons, pneus, degats visibles, pieces arrachables, sons.
const TRAVEL := 0.22
const UPR := 0.35
const DENTS := 24
const PHARES := 0xFFFFB ## les phares n'eclairent pas la couche 4 : l'habitacle vu de l'interieur
var kind := "faucheuse"
var spec: Dictionary
var info: Dictionary
var world: World
var fx: Fx
var game: Node
var is_player := false
var pname := ""
var gas := 0.0
var brake := 0.0
var steer_in := 0.0
var hand := false
var locked := false
var nitro_on := false
var steer := 0.0
var speed := 0.0
var rpm := 900.0
var gear := 1
var grounded := 0
var air_time := 0.0
var health := 100.0
var armor := 1.0
var power := 1.0
var grip_k := 1.0
var vmax := 60.0
var wrecked := false
var down := false
var nitro := 100.0
var free_nitro := 0.0
var tank := 0.0
var soap := 0.0
var tesla := 0.0
var blood := 0.0
var last_by: Car
var last_by_t := -99.0
var wheels: Array = []
var parts := {}
var mats := {}
var glass_m: ShaderMaterial
var dp := PackedVector4Array()
var dd := PackedVector4Array()
var dn := 0
var cab_nodes: Array = []
var steering: Node3D
var driver: Node3D
var gauges: MeshInstance3D
var eye := Vector3.ZERO
var body_vis: Node3D
var heads: Array = []
var tail: OmniLight3D
var ai: Dictionary = {}
var lap := 0
var cp := 0
var ti := 0
var progress := 0.0
var finished := false
var ghost := 0.0
var flip_t := 0.0
var crack := 0.0
var drops := PackedVector4Array()
var drop_i := 0
var _hit := {}
var _hit_cd := 0.0
var _q := PhysicsRayQueryParameters3D.new()
var _eng: Array = []
var _skid: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _smoke_t := 0.0
var _mat_shape: PhysicsMaterial
var burn := 0.0
var redresse := 0.0 ## a la sortie du tube, la voiture se remet a l'endroit plus vite
var vel_prev := Vector3.ZERO
var half := Vector3.ONE
var haut := Vector3.UP ## le haut a cet endroit : dans le tube antigravite, il pointe vers le centre
var roulis := 0.0
var roulis_axe := Vector3.FORWARD
var inverse_t := 0.0 ## temps passe la tete en bas

const COL := {
	"chrome": [Color(0.80, 0.80, 0.83), 1.0, 0.10], "dark": [Color(0.022, 0.022, 0.026), 0.1, 0.50], "metal": [Color(0.36, 0.36, 0.39), 0.95, 0.36], "black": [Color(0.004, 0.004, 0.004), 0.0, 0.9],
	"leather": [Color(0.20, 0.025, 0.02), 0.0, 0.48], "rubber": [Color(0.020, 0.020, 0.022), 0.0, 0.82], "bone": [Color(0.75, 0.68, 0.50), 0.0, 0.45], "gold": [Color(0.85, 0.52, 0.15), 1.0, 0.22], "wood": [Color(0.20, 0.09, 0.04), 0.0, 0.45],
	"white": [Color(0.78, 0.76, 0.70), 0.0, 0.4], "red": [Color(0.60, 0.012, 0.012), 0.0, 0.25], "yellow": [Color(0.80, 0.46, 0.02), 0.0, 0.45], "blue": [Color(0.03, 0.12, 0.5), 0.0, 0.4], "green": [Color(0.03, 0.42, 0.08), 0.0, 0.8], "pink": [Color(0.85, 0.22, 0.46), 0.0, 0.8],
	"canvas_r": [Color(0.55, 0.02, 0.03), 0.0, 0.8], "canvas_w": [Color(0.75, 0.68, 0.55), 0.0, 0.8]}
const GLOWS := {"headlight": [Color(1.0, 0.93, 0.78), 5.0], "taillight": [Color(1.0, 0.015, 0.01), 1.4], "neon": [Color(0.02, 0.85, 1.0), 4.0], "neon2": [Color(1.0, 0.03, 0.42), 4.0], "bulb": [Color(1.0, 0.56, 0.2), 3.0], "gauge": [Color(1.0, 0.6, 0.3), 0.5]}

func setup(k: String, player: bool, w: World, f: Fx, g: Node) -> void:
	kind = k; is_player = player; world = w; fx = f; game = g; spec = G.SPECS[k]; info = G.car_info[k]; pname = spec.nom
	armor = spec.armor; vmax = spec.vmax
	if player: armor *= 1.0 + 0.16 * G.cfg.blindage; power = 1.0 + 0.06 * G.cfg.moteur; vmax *= 1.0 + 0.025 * G.cfg.moteur; grip_k = 1.0 + 0.04 * G.cfg.pneus
	mass = spec.mass; collision_layer = 4; collision_mask = 1 | 2 | 4; can_sleep = false; contact_monitor = true; max_contacts_reported = 10; continuous_cd = true
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, 0.42 if k != "barbapapa" else 0.75, 0.05); angular_damp = 0.35; linear_damp = 0.02
	inertia = Vector3(mass * 1.75, mass * 1.85, mass * 0.62)
	_mat_shape = PhysicsMaterial.new(); _mat_shape.friction = 0.25; _mat_shape.bounce = 0.55 if k == "tamponneuse" else 0.12; physics_material_override = _mat_shape
	dp.resize(DENTS); dd.resize(DENTS); drops.resize(10)
	_shapes(); _visuals(); _sounds()
	_q.collision_mask = 1 | 4; _q.exclude = [get_rid()]; _q.hit_from_inside = false

func _hull(pts: Array) -> void:
	var c := CollisionShape3D.new(); var s := ConvexPolygonShape3D.new(); s.points = PackedVector3Array(pts); s.margin = 0.02; c.shape = s; add_child(c)

func _shapes() -> void:
	var y0: float = -info.y[1]; var y1: float = -info.y[0]; var hw: float = info.hw; var zb: float = info.zb + 0.06; var zs: float = info.zs; var P := []
	var fl := 0.40 if kind in ["faucheuse", "barbapapa"] else 0.10
	for s in [-1.0, 1.0]:
		P.append_array([Vector3(s * hw * 0.80, zb + 0.12, y0 - fl), Vector3(s * hw * 0.74, zs * 0.86, y0 - fl * 0.4), Vector3(s * hw * 0.84, zb, y0 + 0.75), Vector3(s * hw, (zb + zs) * 0.5, y0 + 0.55), Vector3(s * hw * 0.92, zs, y0 + 0.9), Vector3(s * hw * 0.80, zb + 0.14, y1), Vector3(s * hw * 0.80, zs * 0.95, y1), Vector3(s * hw * 0.84, zb, y1 - 0.65), Vector3(s * hw, (zb + zs) * 0.5, y1 - 0.5), Vector3(s * hw * 0.92, zs, y1 - 0.4)])
	_hull(P); var c: Array = info.cab; P = []
	for s in [-1.0, 1.0]: P.append_array([Vector3(s * c[4] * 0.95, zs - 0.1, -c[0]), Vector3(s * c[4] * 0.95, zs - 0.1, -c[1]), Vector3(s * c[5], c[6], -c[2]), Vector3(s * c[5], c[6], -c[3])])
	_hull(P); half = Vector3(hw, c[6] * 0.5, (y1 - y0) * 0.5)

func _shader_mat(n: String) -> ShaderMaterial:
	if mats.has(n): return mats[n]
	var m := ShaderMaterial.new(); m.shader = G.shader("car"); m.set_shader_parameter("wear", G.tex("wear")); m.set_shader_parameter("noise", G.tex("noise"))
	if n == "paint": m.set_shader_parameter("albedo", spec.c1); m.set_shader_parameter("metallic", spec.m); m.set_shader_parameter("roughness", 0.30); m.set_shader_parameter("coat", 1.0)
	elif n == "paint2": m.set_shader_parameter("albedo", spec.c2); m.set_shader_parameter("metallic", 0.25); m.set_shader_parameter("roughness", 0.32); m.set_shader_parameter("coat", 0.8)
	elif GLOWS.has(n): m.set_shader_parameter("albedo", GLOWS[n][0] * 0.4); m.set_shader_parameter("emission", GLOWS[n][0]); m.set_shader_parameter("emission_energy", GLOWS[n][1]); m.set_shader_parameter("metallic", 0.0); m.set_shader_parameter("roughness", 0.15)
	else:
		var c: Array = COL.get(n, [Color(0.4, 0.4, 0.4), 0.0, 0.5]); m.set_shader_parameter("albedo", c[0]); m.set_shader_parameter("metallic", c[1]); m.set_shader_parameter("roughness", c[2])
	if n in ["leather", "gauge"]: m.set_shader_parameter("grime", 0.0)
	var c4: Array = info.cab; m.set_shader_parameter("cab", Vector4(info.zs, c4[6], -c4[0], -c4[1])); m.set_shader_parameter("cab_w", c4[4]); m.set_shader_parameter("skin", 1.0 if n in ["paint", "paint2"] else 0.0)
	mats[n] = m; return m

func _visuals() -> void:
	var M := G.model("res://assets/cars/%s.glb" % kind, false)
	body_vis = Node3D.new(); add_child(body_vis)
	glass_m = ShaderMaterial.new(); glass_m.shader = G.shader("glass"); glass_m.set_shader_parameter("noise", G.tex("noise")); glass_m.set_shader_parameter("splat0", G.tex("blood1")); glass_m.set_shader_parameter("tint", 0.30 if not is_player else 0.16)
	for n in M:
		if n.begins_with("wheel_"): continue
		if M[n][0] == null:
			if n == "eye": eye = (M[n][1] as Transform3D).origin
			continue
		var mi := _mesh(M[n][0], n); mi.transform = M[n][1]; body_vis.add_child(mi)
		if n == "steering": steering = mi
		elif n == "driver": driver = mi
		elif n == "gauges": gauges = mi
		if n in ["steering", "gauges"]:
			for i in mi.mesh.get_surface_count(): # pas de bosses : repere different
				var q: ShaderMaterial = mi.get_surface_override_material(i).duplicate(); q.set_shader_parameter("dent_n", 0); mi.set_surface_override_material(i, q)
		var ab: AABB = M[n][0].get_aabb()
		parts[n] = {"node": mi, "c": ab.get_center(), "size": ab.size, "hp": {"bumper_front": 26.0, "bumper_rear": 20.0, "hood": 24.0, "trunk": 18.0, "door_left": 20.0, "door_right": 20.0, "engine": 70.0, "deco": 95.0}.get(n, 1e9), "on": true}
		parts[n]["hp0"] = parts[n].hp
	var W: Array = info.wheels
	for i in 4:
		var front := i < 2; var left := i % 2 == 0; var r: float = W[3] if front else W[4]
		var piv := Node3D.new(); piv.position = Vector3(W[2] * (-1.0 if left else 1.0), r, -(W[0] if front else W[1])); add_child(piv); piv.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var mi := _mesh(M["wheel_front" if front else "wheel_rear"][0], "wheel"); piv.add_child(mi)
		var fl := Node3D.new(); piv.add_child(fl); mi.reparent(fl, false); if left: fl.rotation.y = PI
		wheels.append({"piv": piv, "mi": mi, "rest": piv.position, "r": r, "front": front, "left": left, "comp": 0.0, "on": true, "hp": 55.0, "spin": 0.0, "slip": 0.0, "blood": 0.0, "last": Vector3.ZERO, "hit": false, "n": Vector3.UP, "p": Vector3.ZERO, "surf": 0, "yv": r})
	# phares
	var fz: float = -info.y[1]; var hy: float = info.zs * 0.78
	if is_player:
		for s in [-1.0, 1.0]:
			var l := SpotLight3D.new(); l.position = Vector3(s * info.hw * 0.62, hy + 0.35, fz - 0.25); l.rotation = Vector3(-0.07, -s * 0.03, 0); l.light_color = Color(1.0, 0.90, 0.72); l.light_energy = 5.0; l.spot_range = 68.0; l.spot_angle = 31.0; l.spot_attenuation = 0.42; l.light_cull_mask = 0xFFFFD; l.spot_angle_attenuation = 0.8; l.shadow_enabled = (s > 0 or (G.cfg.qualite >= 3 and not G.vr)) and G.cfg.qualite > 0; l.shadow_blur = 1.2; l.light_volumetric_fog_energy = 1.1; add_child(l); heads.append(l)
		# passants et voitures (calque 2) : faisceau a part, plus doux, sinon ils deviennent des silhouettes blanches
		var doux := SpotLight3D.new(); doux.position = Vector3(0, hy + 0.35, fz - 0.25); doux.rotation.x = -0.05; doux.light_color = Color(1.0, 0.90, 0.72); doux.light_energy = 2.3; doux.light_specular = 0.6; doux.spot_range = 68.0; doux.spot_angle = 33.0; doux.spot_attenuation = 0.30; doux.spot_angle_attenuation = 0.8; doux.light_volumetric_fog_energy = 0.0; doux.light_cull_mask = 2; add_child(doux); heads.append(doux)
		# eclaire le sol devant la voiture sans bruler les passants (calque 1 : decor seulement)
		var road := SpotLight3D.new(); road.position = Vector3(0, 6.5, fz - 1.0); road.rotation.x = -0.62; road.light_color = Color(1.0, 0.88, 0.68); road.light_energy = 9.0; road.spot_range = 34.0; road.spot_angle = 40.0; road.spot_attenuation = 0.5; road.spot_angle_attenuation = 1.6; road.light_specular = 0.25; road.light_volumetric_fog_energy = 0.0; road.light_cull_mask = 1; add_child(road); heads.append(road)
		tail = OmniLight3D.new(); tail.position = Vector3(0, 0.75, -info.y[0] + 0.45); tail.light_color = Color(1, 0.03, 0.02); tail.light_energy = 0.8; tail.light_specular = 0.0; tail.omni_range = 5.0; add_child(tail)
		var u := OmniLight3D.new(); u.light_cull_mask = 1; u.light_specular = 0.35; u.position = Vector3(0, 0.16, 0); u.light_color = Color(0.05, 0.8, 1.0); u.light_energy = 2.2; u.omni_range = 3.4; u.light_volumetric_fog_energy = 0.0; add_child(u); heads.append(u)
	else:
		var l := SpotLight3D.new(); l.position = Vector3(0, hy, fz - 0.3); l.rotation.x = -0.06; l.light_color = Color(1.0, 0.88, 0.7); l.light_energy = 3.6; l.spot_attenuation = 0.5; l.light_cull_mask = PHARES; l.spot_range = 36.0; l.spot_angle = 34.0; l.distance_fade_enabled = true; l.distance_fade_begin = 60.0; l.distance_fade_shadow = 35.0; l.shadow_enabled = G.cfg.qualite >= 3 and not G.vr; add_child(l); heads.append(l)
	_push_dents()

func _mesh(me: Mesh, part: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.layers = 2; mi.name = part
	for i in me.get_surface_count():
		var n := (me.surface_get_material(i) as Material).resource_name
		mi.set_surface_override_material(i, glass_m if n == "glass" else _shader_mat(n))
	return mi

func _sounds() -> void:
	for n in (["engine_idle", "engine_mid", "engine_high"] if is_player else ["engine_mid"]):
		var a := AudioStreamPlayer3D.new(); a.stream = G.snd(n, true); a.bus = "Effets"; a.unit_size = 9.0 if is_player else 6.0; a.max_distance = 130.0; a.volume_db = -30.0; a.position = Vector3(0, 0.8, -1.2); a.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED if is_player else AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP; a.autoplay = true; add_child(a); _eng.append(a)
	_skid = AudioStreamPlayer3D.new(); _skid.stream = G.snd("skid", true); _skid.bus = "Effets"; _skid.unit_size = 7.0; _skid.volume_db = -60.0; _skid.autoplay = true; add_child(_skid)
	if is_player: _wind = AudioStreamPlayer3D.new(); _wind.stream = G.snd("roll", true); _wind.bus = "Effets"; _wind.unit_size = 8.0; _wind.volume_db = -60.0; _wind.autoplay = true; add_child(_wind)

# ------------------------------------------------------------------ conduite
func _physics_process(dt: float) -> void:
	var X := global_transform; var B := X.basis; var up := B.y; var space := get_world_3d().direct_space_state
	var v := linear_velocity; speed = v.dot(-B.z); var sp := v.length()
	haut = world.up_at(X.origin); roulis = world.haut_angle; roulis_axe = world.haut_axe; var colle := haut != Vector3.UP
	if colle: apply_central_force(-haut * 14.0 * mass)
	if colle != (gravity_scale == 0.0): gravity_scale = 0.0 if colle else 1.0; if not colle: redresse = 1.6
	redresse = maxf(0.0, redresse - dt)
	for k in ["free_nitro", "tank", "soap", "tesla", "ghost"]: if get(k) > 0.0: set(k, maxf(0.0, get(k) - dt))
	if down or wrecked: gas = 0.0; brake = 0.35; nitro_on = false; steer_in *= 0.9
	var mx := lerpf(0.62, 0.115, clampf(absf(speed) / 48.0, 0.0, 1.0) ** 0.62)
	steer = move_toward(steer, steer_in * mx, dt * lerpf(3.4, 1.5, clampf(sp / 50.0, 0, 1)))
	var boost := 1.0
	if nitro_on and (nitro > 0.0 or free_nitro > 0.0) and gas > 0.1:
		boost = 1.75; if free_nitro <= 0.0: nitro = maxf(0.0, nitro - 24.0 * dt)
	else: nitro = minf(100.0, nitro + 3.2 * dt)
	var m4 := mass * 0.25; var kS := m4 * 14.0 / 0.13; var cS := 2.0 * 0.42 * sqrt(kS * m4)
	grounded = 0; var slipmax := 0.0; var fdir := 1.0
	var g_in := gas; var b_in := brake
	if locked: g_in = 0.0; b_in = 1.0
	elif speed < 1.2 and brake > 0.1 and not (down or wrecked): g_in = brake; b_in = 0.0; fdir = -1.0 # marche arriere
	elif speed < -1.2 and gas > 0.1: g_in = 0.0; b_in = gas
	var vm := vmax * (1.22 if boost > 1.0 else 1.0) * (0.30 if fdir < 0 else 1.0)
	var acc: float = spec.acc * power * boost * maxf(0.0, 1.0 - pow(clampf(absf(speed) / vm, 0.0, 1.2), 2.2))
	if health < 30.0: acc *= 0.62 + 0.38 * health / 30.0
	for w in wheels:
		if not w.on: w.hit = false; continue
		var o: Vector3 = X * (w.rest + Vector3(0, UPR, 0)); var L: float = UPR + w.r + TRAVEL
		_q.from = o; _q.to = o - up * L; var h := space.intersect_ray(_q)
		w.hit = not h.is_empty(); w.slip = 0.0
		if not w.hit: w.comp = 0.0; w.yv = lerpf(w.yv, w.r - TRAVEL * 0.7, 0.3); continue
		grounded += 1
		var n: Vector3 = h.normal; var p: Vector3 = h.position; var d := o.distance_to(p); var comp := L - d
		var cv: float = (comp - w.comp) / dt if w.comp > 0.0 else 0.0; w.comp = comp; w.yv = lerpf(w.yv, w.r + comp - TRAVEL, 0.6)
		var N := maxf(0.0, kS * (comp - (TRAVEL - 0.13)) + cS * clampf(cv, -6.0, 8.0)); if comp > TRAVEL + 0.16: N += kS * 2.5 * (comp - TRAVEL - 0.16)
		N = minf(N, mass * 38.0) * clampf(up.dot(n) + 0.15, 0.0, 1.0)
		var rel := p - X.origin; apply_force(n * N, rel)
		w.n = n; w.p = p; w.surf = world.surface(p.x, p.z) if h.collider.has_meta("sol") else 0
		var st: float = steer if w.front else 0.0
		var f := (-B.z).rotated(up, st); f = (f - n * f.dot(n)).normalized(); var r := f.cross(n)
		var pv := v + angular_velocity.cross(rel - B * center_of_mass); var vl := pv.dot(r); var vf := pv.dot(f)
		var mu: float = spec.grip * grip_k * [1.0, 0.95, 0.80, 0.70][w.surf] * (0.42 if soap > 0.0 else 1.0)
		var mul := mu
		if not w.front and hand: mul *= 0.40
		elif absf(vl) > 5.0: mul *= 0.82
		if not w.front and not hand: mul *= 1.0 - 0.33 * clampf(g_in * 1.2, 0.35, 1.0) * absf(steer_in) * clampf((sp - 11.0) / 12.0, 0.0, 1.0) # l'arriere glisse un peu quand on tourne fort en accelerant
		var Nn := lerpf(N, m4 * 14.0, 0.35); var fy := clampf(-vl * m4 / dt * 0.42, -mul * Nn, mul * Nn)
		var fx_ := 0.0
		fx_ += fdir * g_in * acc * mass * (0.20 if w.front else 0.30)
		if b_in > 0.0: fx_ += clampf(-vf * m4 / dt * 0.5, -1.0, 1.0) * minf(absf(vf) * m4 / dt * 0.5, b_in * mass * 5.4)
		if hand and not w.front: fx_ += clampf(-vf * m4 / dt * 0.4, -mass * 2.2, mass * 2.2)
		if g_in < 0.05 and b_in < 0.05: fx_ -= vf * m4 * 0.32
		if w.surf >= 2: fx_ -= vf * m4 * [0, 0, 0.10, 0.20][w.surf]
		fx_ = clampf(fx_, -mu * 1.25 * Nn, mu * 1.25 * Nn)
		var ap := rel + up * (center_of_mass.y * (0.36 if not G.vr else 0.62)) # plus bas = plus de roulis
		apply_force(r * fy + f * fx_, ap)
		w.slip = clampf((absf(vl) - 2.6) * 0.16, 0.0, 1.0) if sp > 4.0 else 0.0
		if hand and not w.front and sp > 5.0: w.slip = maxf(w.slip, 0.7)
		if g_in > 0.8 and absf(speed) < 9.0 and not w.front and fdir > 0: w.slip = maxf(w.slip, 0.45 if sp > 0.6 else 0.0)
		if b_in > 0.7 and sp > 12.0: w.slip = maxf(w.slip, 0.5)
		slipmax = maxf(slipmax, w.slip); w.spin += vf / w.r * dt
		_marks(w, p, n, v)
	# assistance de cap, appui, stabilite en l'air
	var yaw := angular_velocity.dot(up)
	if grounded >= 3:
		air_time = 0.0; var want := speed * tan(steer) / maxf(2.2, info.wheels[0] - info.wheels[1])
		want = clampf(want, -absf(spec.grip * 14.0 / maxf(sp, 3.0)) * 1.1, absf(spec.grip * 14.0 / maxf(sp, 3.0)) * 1.1)
		if hand: want *= 1.45
		angular_velocity += up * (want - yaw) * (0.10 if not hand else 0.055) * (0.3 if soap > 0.0 else 1.0)
		apply_central_force(-up * minf(sp * sp * 0.0045, 9.0) * mass)
	elif grounded == 0:
		air_time += dt; angular_velocity += up.cross(haut) * (1.5 if redresse <= 0.0 and not colle else 9.0) * dt; angular_velocity += (B.x * (brake - gas) * 0.35 - up * steer_in * 0.8 * -1.0) * dt; angular_velocity *= 1.0 - 0.5 * dt
	if not (down or wrecked):
		flip_t = flip_t + dt if (up.dot(haut) < 0.35 and sp < 4.0) else 0.0
		if flip_t > 1.6: flip_t = 0.0; if game: game.reset_car(self, true)
	if game and world.perdue(self): game.reset_car(self, false)
	world.wake_near(global_position, v, self, half.z + 1.6); _stands(v, sp)
	_engine_sound(dt, sp, slipmax, g_in, boost); _effects(dt, sp, boost)
	_hit_cd -= dt; vel_prev = v

func _marks(w: Dictionary, p: Vector3, n: Vector3, v: Vector3) -> void:
	if w.slip > 0.28 or w.blood > 0.04:
		var d: Vector3 = p - w.last; var L := d.length()
		if L > 0.42:
			if L < 2.5:
				var c := Color(0.0, 0.0, 0.0, 0.62 * w.slip) if w.surf < 2 else Color(0.03, 0.02, 0.012, 0.55 * w.slip)
				if w.blood > 0.04: c = Color(0.115, 0.0, 0.002, minf(0.95, w.blood * 1.2)); w.blood -= L * 0.022
				fx.mark((p + w.last) * 0.5, d, n, 0.24 if kind != "barbapapa" else 0.46, L * 1.08, c)
			w.last = p
	else: w.last = p
	if w.slip > 0.45 and randf() < 0.35 * w.slip:
		if w.surf < 2: fx.smoke(p + n * 0.15, v * 0.25 + Vector3.UP * 0.6)
		else: fx.dust(p, 1, 1.0)
	elif w.surf >= 2 and v.length_squared() > 90.0 and randf() < 0.16: fx.dust(p, 1, 1.0)

func _stands(v: Vector3, sp: float) -> void:
	if sp < 9.0: return
	for d in world.stands:
		if not d.alive: continue
		var q: Vector3 = d.pos - global_position
		if q.length_squared() > 64.0 or q.dot(v) < 0.0: continue
		var l: Vector3 = (d.x as Transform3D).affine_inverse() * (global_position + v * 0.05 - global_basis.z * half.z)
		if absf(l.x) < 3.7 and absf(l.z) < 2.5 and l.y < 3.8:
			world.smash_stand(d, v, self); linear_velocity *= 0.84
			_hit = {"dv": 4.0, "p": Vector3(randf_range(-0.6, 0.6), 0.7, -half.z), "d": Vector3(0, 0, 1), "o": null}; _hit_cd = 0.0
			if is_player: game.award(world.mot("STAND PULVÉRISÉ"), 300, 3.0); game.shake(0.5)

func _engine_sound(dt: float, sp: float, slip: float, g: float, boost: float) -> void:
	var tops := [0.0, 0.17, 0.33, 0.52, 0.74, 1.05]; var f := clampf(absf(speed) / vmax, 0.0, 1.04)
	gear = clampi(gear, 1, 5)
	if f > tops[gear] and gear < 5: gear += 1
	elif gear > 1 and f < tops[gear - 1] * 0.82: gear -= 1
	var lo: float = tops[gear - 1] * 0.55; var tg := lerpf(1500.0, 6300.0, clampf((f - lo) / (tops[gear] - lo), 0.0, 1.0)) if sp > 1.5 else 900.0 + 3200.0 * g
	if grounded < 2 and g > 0.3: tg = 6600.0
	if down or wrecked: tg = 0.0
	rpm = lerpf(rpm, tg, 1.0 - exp(-dt * 7.0))
	var on := rpm > 250.0; var load_ := -5.0 + 5.0 * g
	if is_player:
		var a := clampf((rpm - 900.0) / 1700.0, 0, 1); var b := clampf((rpm - 3400.0) / 2000.0, 0, 1)
		var vol := [1.0 - a, a * (1.0 - b), b]; var base := [950.0, 3000.0, 5600.0]
		for i in 3: _eng[i].volume_db = linear_to_db(maxf(0.0005, sqrt(vol[i]) * (0.62 if on else 0.0))) + load_ * 0.6 - 3.0; _eng[i].pitch_scale = clampf(rpm / base[i], 0.4, 1.9)
		_wind.volume_db = linear_to_db(clampf(sp / 55.0, 0.0001, 1.0)) - 7.0; _wind.pitch_scale = 0.7 + sp / 70.0
	else: _eng[0].volume_db = (load_ - 1.0) if on else -80.0; _eng[0].pitch_scale = clampf(rpm / 3000.0, 0.3, 2.0)
	_skid.volume_db = lerpf(_skid.volume_db, linear_to_db(clampf(slip * 0.75, 0.0005, 1.0)) - 4.0, 0.35); _skid.pitch_scale = 0.85 + sp / 160.0

func _effects(dt: float, sp: float, boost: float) -> void:
	if tail: tail.light_energy = 2.6 if brake > 0.1 else 0.8
	if mats.has("taillight"): mats.taillight.set_shader_parameter("emission_energy", (5.5 if brake > 0.1 else 1.4) if not down else 0.0)
	blood = maxf(0.0, blood - dt * 0.012)
	_smoke_t += dt
	if _smoke_t < 0.045: return
	_smoke_t = 0.0; var X := global_transform; var v := linear_velocity
	if boost > 1.0:
		for s in [-1.0, 1.0]: fx.jet(X * Vector3(s * half.x * 0.62, info.zb + 0.12, half.z + 0.05), v * 0.86 + X.basis.z * 5.0, X.basis.z)
	if (is_player or sp < 60.0) and (health < 38.0 or wrecked):
		var p := X * Vector3(0, info.zs + 0.25, -info.y[1] * 0.62)
		if health < 15.0 or (wrecked and burn > 0.0): fx.fire(p, v * 0.85 + Vector3.UP * 1.5, 2, 0.28)
		if randf() < 0.75: fx.dark(p, v * 0.7 + Vector3.UP * 1.2)
	if wrecked: burn -= 0.045
	for w in wheels: if not w.on and sp > 5.0 and grounded >= 1: fx.sparks(X * (w.rest - Vector3(0, w.r, 0)), v * 0.4 + X.basis.z * 2.0, 3)
	for m in mats.values(): m.set_shader_parameter("blood", blood)
	glass_m.set_shader_parameter("blood", blood * 0.55)
	if is_player:
		for i in 10: if drops[i].w > 0.0: drops[i].w = maxf(0.0, drops[i].w - 0.045 * 0.12)
		glass_m.set_shader_parameter("drops", drops)

func _process(dt: float) -> void:
	var tr := global_transform
	for w in wheels:
		if not w.on: continue
		w.piv.position = Vector3(w.rest.x, w.yv, w.rest.z); w.piv.rotation = Vector3(0, steer if w.front else 0.0, 0); w.mi.rotation.x = -w.spin if not w.left else w.spin
	if steering: steering.transform.basis = Basis(Vector3.RIGHT, PI / 2.0 - 0.38) * Basis(Vector3.UP, steer_vis * 1.55); steer_vis = lerpf(steer_vis, clampf(steer_in, -1, 1), 1.0 - exp(-dt * 12.0))
var steer_vis := 0.0

# ------------------------------------------------------------------ chocs
func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	var n := st.get_contact_count(); if n == 0: return
	for i in n:
		var im := st.get_contact_impulse(i); var o := st.get_contact_collider_object(i); var dv := im.length() / mass
		if o is Prop: continue
		if o and o.has_meta("sol"): dv *= 0.45 if st.get_contact_local_normal(i).y > 0.6 else 0.8
		if dv < 1.5 or dv < _hit.get("dv", 0.0): continue
		var X := st.transform; _hit = {"dv": dv, "p": X.affine_inverse() * st.get_contact_local_position(i), "d": (X.basis.inverse() * im).normalized(), "o": o}
	if not _hit.is_empty() and _hit_cd <= 0.0: _hit_cd = 0.11; var h := _hit; _hit = {}; _on_hit.call_deferred(h)

func _on_hit(h: Dictionary) -> void:
	var dv: float = minf(h.dv, 32.0); var p: Vector3 = h.p; var P := global_transform * p; var o = h.o
	var frontal := p.z < -half.z * 0.55; var dmg := pow(dv - 1.2, 1.18) * 1.15 / armor
	if frontal: dmg *= 0.55
	if o is Car:
		o.last_by = self if absf(speed) >= absf(o.speed) * 0.6 else o.last_by; o.last_by_t = game.time if game else 0.0
		if not frontal: dmg *= 1.35
		if kind == "tamponneuse": dmg *= 0.7
		if o.tank > 0.0: dmg *= 2.2
	else: dmg *= 0.62
	if tank > 0.0: dmg *= 0.05
	fx.sparks(P, linear_velocity * 0.3, int(clampf(dv * 4.0, 5, 46)))
	G.play("crash%d" % (randi() % 3) if dv > 6.0 else "hit%d" % (randi() % 2), P, clampf(-10.0 + dv * 0.9, -10.0, 7.0), randf_range(0.85, 1.15), 0.05)
	if is_player: game.shake(clampf(dv * 0.055, 0.05, 1.0)); Input.start_joy_vibration(0, 0.4, clampf(dv * 0.06, 0.1, 1.0), 0.22)
	if tank <= 0.0: dent(p, h.d, dv)
	hurt(dmg, o if o is Car else null)

func dent(p: Vector3, d: Vector3, dv: float) -> void:
	if dv > 2.2:
		var k := dn if dn < DENTS else randi() % DENTS; dn = mini(DENTS, dn + 1); var s := clampf(dv * 0.030, 0.05, 0.42)
		var dir := (d + Vector3(randf_range(-0.3, 0.3), randf_range(-0.25, 0.25), randf_range(-0.3, 0.3))).normalized()
		if dir.dot(-p) < 0.0: dir = (dir - p.normalized()).normalized()
		dp[k] = Vector4(p.x, p.y, p.z, clampf(0.50 + dv * 0.045, 0.5, 1.25)); dd[k] = Vector4(dir.x * s, dir.y * s * 0.6, dir.z * s, 0); _push_dents()
	for n in parts:
		var q: Dictionary = parts[n]; if not q.on: continue
		var a: Vector3 = (p - q.c).abs() - q.size * 0.5; var dist: float = a.max(Vector3.ZERO).length()
		if dist < 0.55:
			q.hp -= dv * randf_range(0.8, 1.5)
			if q.hp <= 0.0: detach(n)
			elif n.begins_with("glass") and dv > 8.5 and randf() < 0.6 and not (is_player and n == "glass_front" and dv < 15.0): shatter(n)
	crack = minf(1.0, crack + dv * 0.022); glass_m.set_shader_parameter("crack", clampf(crack - 0.12, 0, 1))
	for m in mats.values(): m.set_shader_parameter("damage", clampf(1.0 - health / 100.0, 0, 1))
	for w in wheels:
		if w.on and (p - w.rest).length() < 0.95:
			w.hp -= dv
			if w.hp <= 0.0 and wheels.filter(func(x): return x.on).size() > 3: lose_wheel(w)

func shatter(n: String) -> void:
	var q: Dictionary = parts[n]; q.on = false; q.node.visible = false; var P := global_transform * (q.c as Vector3); fx.glass(P, linear_velocity * 0.7, 60); G.play("glass", P, 0.0, randf_range(0.9, 1.2))

func _push_dents() -> void:
	for m in mats.values() + [glass_m]: m.set_shader_parameter("dent_n", dn); m.set_shader_parameter("dent_p", dp); m.set_shader_parameter("dent_d", dd)

func detach(n: String, kick := 1.0) -> void:
	var q: Dictionary = parts[n]; if not q.on: return
	q.on = false; var mi: MeshInstance3D = q.node; mi.visible = false
	var b := RigidBody3D.new(); b.mass = 18.0; b.collision_layer = 8; b.collision_mask = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = (q.size * 0.8).max(Vector3.ONE * 0.08); c.shape = s; b.add_child(c)
	var k := MeshInstance3D.new(); k.mesh = mi.mesh; k.layers = 2; k.position = -q.c
	for i in k.mesh.get_surface_count(): k.set_surface_override_material(i, mi.get_surface_override_material(i))
	b.add_child(k); world.add_child(b); b.global_transform = global_transform * Transform3D(Basis(), q.c); var out: Vector3 = (global_basis * (q.c as Vector3 * Vector3(1, 0, 1)).normalized())
	b.linear_velocity = linear_velocity * 0.72 + out * 3.0 * kick + Vector3.UP * randf_range(3.0, 6.5) * kick; b.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)); b.reset_physics_interpolation()
	G.play("hit1", b.global_position, 2.0, 0.8); var t := b.create_tween(); t.tween_interval(25.0); t.tween_callback(b.queue_free)

func lose_wheel(w: Dictionary) -> void:
	w.on = false; w.piv.visible = false; var b := RigidBody3D.new(); b.mass = 22.0; b.collision_layer = 8; b.collision_mask = 1; var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = w.r; s.height = 0.26; c.shape = s; c.rotation.z = PI / 2; b.add_child(c)
	var k: MeshInstance3D = w.mi.duplicate(); b.add_child(k); world.add_child(b); b.global_transform = global_transform * Transform3D(Basis(), w.rest); b.linear_velocity = linear_velocity * 1.05 + Vector3.UP * 3.0 + global_basis.x * (-2.0 if w.left else 2.0); b.angular_velocity = -global_basis.x * 25.0; b.reset_physics_interpolation()
	var t := b.create_tween(); t.tween_interval(25.0); t.tween_callback(b.queue_free)
	if is_player: game.msg("ROUE PERDUE !", Color(1, 0.4, 0.1))

func hurt(d: float, by: Car = null) -> void:
	if wrecked or down or d <= 0.0: return
	if by == null and game and game.time - last_by_t < 2.5: by = last_by
	health -= d
	if game: game.on_car_hurt(self, d, by)
	if health <= 0.0:
		health = 0.0
		if is_player: down = true; game.player_down()
		else: wreck(by)

func wreck(by: Car = null) -> void:
	if wrecked: return
	wrecked = true; burn = 22.0; world.explosion(global_position + Vector3.UP * 0.7, 7.0, 0.7, by if by else self, self)
	apply_impulse(Vector3(randf_range(-1.5, 1.5), 6.5, randf_range(-1.5, 1.5)) * mass, global_basis * Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.8, 0.8)))
	for n in ["hood", "trunk", "door_left", "door_right", "bumper_front", "bumper_rear"]: if parts.has(n) and randf() < 0.75: detach(n, 1.8)
	for n in parts: if String(n).begins_with("glass") and parts[n].on: shatter(n)
	for i in 7: dent(Vector3(randf_range(-0.9, 0.9), randf_range(0.5, 1.2), randf_range(-1.8, 1.8)), Vector3(randf_range(-1, 1), -0.6, randf_range(-1, 1)), randf_range(6, 13))
	var t := create_tween(); t.tween_method(_char, 0.0, 1.0, 1.4)
	if driver: driver.visible = false
	for l in heads: l.visible = false
	for a in _eng: a.stop()
	if game: game.on_wreck(self, by)

func _char(x: float) -> void:
	for m in mats.values(): m.set_shader_parameter("burnt", x)

func repair() -> void:
	health = 100.0; down = false; crack = 0.0; glass_m.set_shader_parameter("crack", 0.0)
	var d0 := dd.duplicate(); var t := create_tween(); t.tween_method(_undent.bind(d0), 0.0, 1.0, 0.7); t.tween_callback(func(): dn = 0; _push_dents())
	for n in parts: parts[n].on = true; parts[n].hp = parts[n].hp0; parts[n].node.visible = not (n == "driver" and hide_driver)
	for w in wheels: w.on = true; w.hp = 55.0; w.piv.visible = true
	set_inside(hide_driver)
	for m in mats.values(): m.set_shader_parameter("damage", 0.0)
	fx.sparks(global_position + Vector3.UP, Vector3.UP * 2.0, 50); G.play("repare", global_position, 3.0)
var hide_driver := false
var dash: OmniLight3D
## vue interieure : le toit est scie derriere le pare-brise, on voit la fete tout autour
func set_inside(on: bool) -> void:
	hide_driver = on
	if driver: driver.visible = not on
	var c: Array = info.cab; var cut := Vector3(-c[2] + 0.03, info.zs + 0.05, 1.0) if on else Vector3.ZERO
	for m in mats.values(): m.set_shader_parameter("cut", cut)
	if on and dash == null: dash = OmniLight3D.new(); dash.position = eye + Vector3(0.22, 0.10, 0.10); dash.light_color = Color(1.0, 0.72, 0.52); dash.light_energy = 0.55; dash.omni_range = 1.7; dash.omni_attenuation = 0.8; dash.light_specular = 0.1; dash.light_cull_mask = 6; dash.light_volumetric_fog_energy = 0.0; add_child(dash)
	if dash: dash.visible = on
	var lay := 4 if on else 2
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): # cache pendant le changement : sinon Godot 4.7 garde un lien mort entre la piece et les lampes, et plante plus tard
		if m.layers == lay: continue
		var vu := m.visible; m.visible = false; m.layers = lay; m.visible = vu
	glass_m.set_shader_parameter("cut", cut)
	for n in ["deco", "deco_top"]: if parts.has(n) and parts[n].on and parts[n].c.y > c[6] - 0.15: parts[n].node.visible = not on
func _undent(x: float, d0: PackedVector4Array) -> void:
	for i in DENTS: dd[i] = d0[i] * (1.0 - x)
	_push_dents()

## eclaboussure sur la carrosserie et le pare-brise
func bloody(k: float) -> void:
	if G.cfg.gore == 0: return
	blood = minf(1.0, blood + 0.13 * k)
	for w in wheels: w.blood = minf(1.0, w.blood + 0.75 * k)
	if is_player:
		for i in 1 + int(k): var c: Array = info.cab; drops[drop_i] = Vector4(randf_range(-0.7, 0.7) * c[4], randf_range(info.zs + 0.08, c[6] - 0.10), clampf((c[6] - info.zs) * randf_range(0.55, 1.15), 0.16, 0.72), randf_range(0.65, 1.0)); drop_i = (drop_i + 1) % 10

func teleport(X: Transform3D) -> void:
	global_transform = X; linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; reset_physics_interpolation(); ghost = 2.0
	for w in wheels: w.last = X * w.rest; w.comp = 0.0
