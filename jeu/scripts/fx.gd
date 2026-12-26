class_name Fx
extends Node3D
## Particules, taches de sang, traces de pneus, eclairs, explosions.
const POS_VEL := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY
var world: World
var p_spark: GPUParticles3D
var p_blood: GPUParticles3D
var p_fluide: GPUParticles3D
var p_mist: GPUParticles3D
var p_smoke: GPUParticles3D
var p_dark: GPUParticles3D
var p_fire: GPUParticles3D
var p_dust: GPUParticles3D
var p_meat: GPUParticles3D
var p_glass: GPUParticles3D
var p_jet: GPUParticles3D
var decals: Array[Decal] = []
var di := 0
var marks: MultiMesh
var mi := 0
var flashes: Array[OmniLight3D] = []
var fi := 0
const MARKS := 1800

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p_spark = _emitter(900, 0.75, _pm(9.0, 0.6, 1.4, 0.0, [[0, Color(1, 0.85, 0.5)], [0.4, Color(1, 0.42, 0.08)], [1, Color(0.5, 0.05, 0.0, 0.0)]], [[0, 1.0], [1, 0.3]]), _quad(0.020, 0.20, "spark", true, 6.0), true)
	p_blood = _emitter(2200, 1.4, _pm(12.0, 0.35, 1.5, 0.0, [[0, Color(1, 1, 1)], [1, Color(0.8, 0.8, 0.8)]], [[0, 1.0], [0.8, 0.8], [1, 0.0]]), _quad(0.050, 0.125, "drop", false, 1.0), true)
	if world and world.fluide: # androides : liquide de refroidissement lumineux
		p_fluide = _emitter(700, 1.2, _pm(12.0, 0.4, 1.4, 0.0, [[0, Color(0.10, 0.85, 1.0)], [1, Color(0.03, 0.35, 0.8, 0.6)]], [[0, 1.0], [0.8, 0.8], [1, 0.0]]), _quad(0.055, 0.16, "spark", true, 2.6), true)
	p_mist = _emitter(260, 0.8, _pm(2.0, 0.6, 1.5, 2.0, [[0, Color(0.62, 0.0, 0.012, 0.80)], [1, Color(0.34, 0.0, 0.0, 0.0)]], [[0, 0.35], [0.4, 0.9], [1, 1.25]]), _quad(1.5, 1.5, "smoke", false, 1.0, 2), false)
	p_smoke = _emitter(420, 1.7, _pm(-1.1, 0.6, 1.4, 1.2, [[0, Color(0.55, 0.53, 0.58, 0.0)], [0.12, Color(0.55, 0.53, 0.58, 0.34)], [1, Color(0.4, 0.38, 0.42, 0.0)]], [[0, 0.3], [1, 1.5]]), _quad(1.5, 1.5, "smoke", false, 1.0, 2), false)
	p_dark = _emitter(420, 2.4, _pm(-3.2, 0.6, 1.5, 0.9, [[0, Color(0.05, 0.045, 0.045, 0.0)], [0.12, Color(0.05, 0.045, 0.045, 0.72)], [1, Color(0.03, 0.03, 0.03, 0.0)]], [[0, 0.35], [1, 1.9]]), _quad(1.7, 1.7, "smoke", false, 1.0, 2), false)
	p_fire = _emitter(360, 0.62, _pm(-7.0, 0.6, 1.5, 1.5, [[0, Color(1, 0.8, 0.55, 1)], [0.5, Color(1, 0.5, 0.2, 0.9)], [1, Color(0.6, 0.1, 0.02, 0.0)]], [[0, 0.55], [0.35, 1.0], [1, 0.35]]), _quad(1.0, 1.2, "fire", true, 1.7, 2), false)
	p_jet = _emitter(260, 0.20, _pm(0.0, 0.6, 1.2, 0.5, [[0, Color(0.55, 0.75, 1.0, 1)], [0.35, Color(1, 0.6, 0.25, 0.9)], [1, Color(1, 0.2, 0.05, 0.0)]], [[0, 0.9], [1, 0.25]]), _quad(0.34, 0.42, "fire", true, 1.8, 2), false)
	p_dust = _emitter(300, 1.5, _pm(-0.3, 0.6, 1.5, 2.2, [[0, Color(0.24, 0.17, 0.12, 0.0)], [0.12, Color(0.24, 0.17, 0.12, 0.42)], [1, Color(0.18, 0.13, 0.10, 0.0)]], [[0, 0.35], [1, 1.6]]), _quad(1.6, 1.6, "smoke", false, 1.0, 2), false)
	var chunk := SphereMesh.new(); chunk.radius = 0.05; chunk.height = 0.075; chunk.radial_segments = 6; chunk.rings = 3; chunk.material = G.mat("gore")
	p_meat = _emitter(240, 1.6, _pm(13.0, 0.5, 2.0, 0.0, [[0, Color.WHITE], [1, Color.WHITE]], [[0, 1.0], [0.9, 1.0], [1, 0.0]]), chunk, false)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.6, 0.75, 0.75, 0.7); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.metallic = 0.3; gm.roughness = 0.05; gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pr := PrismMesh.new(); pr.size = Vector3(0.06, 0.06, 0.004); pr.material = gm
	p_glass = _emitter(320, 1.3, _pm(13.0, 0.5, 1.7, 0.0, [[0, Color.WHITE], [1, Color.WHITE]], [[0, 1.0], [0.9, 1.0], [1, 0.0]]), pr, false)
	for i in 170 if not G.vr else 110:
		var d := Decal.new(); d.visible = false; d.cull_mask = 1; d.upper_fade = 0.2; d.lower_fade = 0.2; d.normal_fade = 0.35; d.distance_fade_enabled = true; d.distance_fade_begin = 70.0; d.distance_fade_length = 15.0; add_child(d); decals.append(d)
	for i in 5:
		var l := OmniLight3D.new(); l.visible = false; l.omni_range = 22.0; l.light_color = Color(1.0, 0.55, 0.2); l.shadow_enabled = false; add_child(l); flashes.append(l)
	marks = MultiMesh.new(); marks.transform_format = MultiMesh.TRANSFORM_3D; marks.use_colors = true
	var q := PlaneMesh.new(); q.size = Vector2.ONE; var m := StandardMaterial3D.new(); m.albedo_texture = G.tex("track"); m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.28; m.render_priority = 1; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; q.material = m; marks.mesh = q
	marks.instance_count = MARKS
	for i in MARKS: marks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = marks; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.custom_aabb = AABB(Vector3(-220, -20, -220), Vector3(440, 60, 440)); add_child(mmi)

func _pm(grav: float, smin: float, smax: float, damp: float, ramp: Array, scl: Array) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new(); m.gravity = Vector3(0, -grav, 0); m.scale_min = smin; m.scale_max = smax; m.damping_min = damp; m.damping_max = damp * 1.4; m.angle_min = 0.0; m.angle_max = 360.0; m.anim_offset_min = 0.0; m.anim_offset_max = 1.0
	m.initial_velocity_min = 0.0; m.initial_velocity_max = 0.0
	var g := Gradient.new(); g.offsets = PackedFloat32Array(ramp.map(func(x): return x[0])); g.colors = PackedColorArray(ramp.map(func(x): return x[1])); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
	var c := Curve.new(); c.max_value = 2.0
	for s in scl: c.add_point(Vector2(s[0], s[1]))
	var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct; return m

func _quad(w: float, h: float, tx: String, add: bool, e: float, frames := 1) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(w, h); var m := StandardMaterial3D.new(); m.albedo_texture = G.tex(tx); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if frames > 1: m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.particles_anim_h_frames = frames; m.particles_anim_v_frames = frames; m.particles_anim_loop = false; m.billboard_keep_scale = true
	if add: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = Color(e, e, e)
	elif tx == "drop": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.roughness = 0.15; m.emission_enabled = true; m.emission = Color(0.24, 0.0, 0.004); m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 0.9; m.distance_fade_max_distance = 2.8 # une goutte collee a la camera cacherait la route
	else: m.roughness = 1.0; m.metallic_specular = 0.0; m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP; m.proximity_fade_enabled = not G.vr; m.proximity_fade_distance = 0.5; m.backlight_enabled = true; m.backlight = Color(0.4, 0.4, 0.4)
	if tx != "drop": m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 0.7; m.distance_fade_max_distance = 2.4 # une etincelle devant les yeux eblouirait tout l'ecran, surtout au casque
	q.material = m; return q

func _emitter(n: int, life: float, pm: ParticleProcessMaterial, mesh: Mesh, align: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n if not G.vr else int(n * 0.7); p.lifetime = life; p.process_material = pm; p.draw_pass_1 = mesh; p.emitting = false; p.local_coords = false; p.randomness = 0.4; p.fixed_fps = 60; p.visibility_aabb = AABB(Vector3(-230, -30, -230), Vector3(460, 120, 460)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.layers = 2
	if align: p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	add_child(p); return p

func _rv(s: float) -> Vector3: return Vector3(randfn(0, s), randfn(0, s), randfn(0, s))
func _em(p: GPUParticles3D, pos: Vector3, v: Vector3) -> void: p.emit_particle(Transform3D(Basis(), pos), v, Color.WHITE, Color.BLACK, POS_VEL)

func sparks(pos: Vector3, v: Vector3, n: int) -> void:
	for i in n: _em(p_spark, pos + _rv(0.05), v + _rv(3.4) + Vector3.UP * randf() * 2.5)
func dust(pos: Vector3, n: int, s := 1.0) -> void:
	for i in n: _em(p_dust, pos + _rv(0.35 * s), _rv(1.2 * s) + Vector3.UP * randf() * 1.4)
func smoke(pos: Vector3, v: Vector3, n := 1) -> void:
	for i in n: _em(p_smoke, pos + _rv(0.12), v + _rv(0.45))
func dark(pos: Vector3, v: Vector3, n := 1) -> void:
	for i in n: _em(p_dark, pos + _rv(0.15), v + _rv(0.5))
func fire(pos: Vector3, v: Vector3, n := 1, s := 0.2) -> void:
	for i in n: _em(p_fire, pos + _rv(s), v + _rv(0.6))
func jet(pos: Vector3, v: Vector3, back: Vector3) -> void:
	for i in 3: _em(p_jet, pos + back * randf() * 0.5 + _rv(0.03), v + _rv(0.4))
func glass(pos: Vector3, v: Vector3, n := 40) -> void:
	for i in n: _em(p_glass, pos + _rv(0.35), v * randf_range(0.4, 1.0) + _rv(2.2) + Vector3.UP * randf() * 2.0)

func blood(pos: Vector3, v: Vector3, k := 1.0) -> void:
	var g: int = G.cfg.gore
	if g == 0: return
	k *= 0.55 if g == 1 else 1.0
	for i in int(110 * k): _em(p_blood, pos + _rv(0.16), v * randf_range(0.25, 1.15) + _rv(2.6) + Vector3.UP * randf_range(0.0, 4.5))
	for i in int(9 * k): _em(p_mist, pos + _rv(0.3), v * randf_range(0.15, 0.6) + _rv(1.2))
	if g > 1:
		for i in int(12 * k): _em(p_meat, pos + _rv(0.15), v * randf_range(0.4, 1.1) + _rv(3.0) + Vector3.UP * randf_range(1.0, 5.0))

func decal(tex: String, pos: Vector3, nrm: Vector3, size: float, rot := -1.0, stretch := 1.0) -> Decal:
	var d := decals[di]; di = (di + 1) % decals.size()
	d.texture_albedo = G.tex(tex); d.texture_normal = G.tex(tex + "_n") if tex.begins_with("blood") or tex.begins_with("fluide") else null; d.texture_emission = null
	if tex.begins_with("blood"): d.texture_orm = _orm(); d.modulate = Color(1.25, 1.0, 1.0)
	elif tex.begins_with("fluide"): d.texture_orm = _orm(); d.modulate = Color(0.03, 0.42, 0.62); d.texture_emission = G.tex(tex + "_e"); d.emission_energy = 1.1
	else: d.texture_orm = null; d.modulate = Color.WHITE
	d.albedo_mix = 0.97; var a := randf() * TAU if rot < 0.0 else rot
	var up := nrm.normalized(); var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized(); var z := x.cross(up)
	d.basis = Basis(up, a) * Basis(x, up, z); d.position = pos; d.size = Vector3(size, 1.4, size * stretch); d.visible = true
	return d

static var _ormt: ImageTexture
func _orm() -> Texture2D:
	if _ormt == null: var i := Image.create(4, 4, false, Image.FORMAT_RGBA8); i.fill(Color(1.0, 0.10, 0.0, 1.0)); _ormt = ImageTexture.create_from_image(i)
	return _ormt

## un androide se vide : fluide cyan et court-circuit
func fluide(pos: Vector3, v: Vector3, k := 1.0) -> void:
	if p_fluide == null: return
	for i in int(60 * k): _em(p_fluide, pos + _rv(0.16), v * randf_range(0.25, 1.1) + _rv(2.6) + Vector3.UP * randf_range(0.0, 4.5))
	sparks(pos, v * 0.5, int(30 * k)); flash(pos, Color(0.3, 0.8, 1.0), 5.0, 7.0, 0.18)

## flaque et projections au sol, sur les murs proches
func splash(pos: Vector3, v: Vector3, k := 1.0, robot := false, haut := Vector3.UP) -> void:
	if G.cfg.gore == 0 and not robot: return
	var sorte := "blood%d" if not robot else "fluide%d"
	if haut.y < 0.9: decal(sorte % (randi() % (4 if not robot else 2)), pos - haut * 0.8, haut, randf_range(1.8, 2.8) * k); return # passant colle a un mur
	var gy := world.height(pos.x, pos.z, pos.y); var n := world.normal(pos.x, pos.z, pos.y)
	if pos.y - gy < 4.0:
		decal(sorte % ([0, 3][randi() % 2] if not robot else 0), Vector3(pos.x, gy, pos.z), n, randf_range(1.6, 2.5) * k)
		var f := Vector3(v.x, 0, v.z); var sp := f.length()
		if sp > 5.0:
			f /= sp
			for i in 2:
				var q := pos + f * randf_range(1.4, 3.0 + sp * 0.12) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); decal(sorte % ([1, 2][i % 2] if not robot else 1), Vector3(q.x, world.height(q.x, q.z, pos.y), q.z), n, randf_range(1.7, 3.3) * k, atan2(-f.z, f.x), 1.0)
			var sq := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.6, pos + Vector3.UP * 1.1 + f * 7.0, 1); var h := get_world_3d().direct_space_state.intersect_ray(sq)
			if h and absf(h.normal.y) < 0.6: decal(sorte % [0, 1][randi() % 2], h.position, h.normal, randf_range(1.8, 3.2) * k)

func mark(p: Vector3, d: Vector3, n: Vector3, w: float, len: float, c: Color) -> void:
	if d.length_squared() < 1e-6: return
	var x := d.cross(n).normalized(); var z := n.cross(x).normalized() * -1.0
	marks.set_instance_transform(mi, Transform3D(Basis(x * w, n, z * len), p + n * 0.022)); marks.set_instance_color(mi, c); mi = (mi + 1) % MARKS

func flash(p: Vector3, c: Color, e: float, r: float, dur := 0.4) -> void:
	var l := flashes[fi]; fi = (fi + 1) % flashes.size(); l.position = p; l.light_color = c; l.omni_range = r; l.light_energy = e; l.visible = true
	var t := create_tween(); t.tween_property(l, "light_energy", 0.0, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_callback(func(): l.visible = false)

func explosion(p: Vector3, r: float) -> void:
	flash(p + Vector3.UP * 1.5, Color(1.0, 0.55, 0.18), 26.0, r * 3.4, 0.55)
	for i in 46: var v := _rv(1.0).normalized() * randf_range(2.0, 7.5); v.y = absf(v.y) * 1.3; _em(p_fire, p + v * 0.10, v)
	for i in 26: var v := _rv(1.0).normalized() * randf_range(1.0, 4.5); v.y = absf(v.y) * 1.6; _em(p_dark, p + v * 0.2, v)
	for i in 90: var v := _rv(1.0).normalized() * randf_range(6.0, 19.0); v.y = absf(v.y); _em(p_spark, p, v)
	dust(p, 14, 2.4)
	var gy := world.height(p.x, p.z, p.y)
	if p.y - gy < 3.0: decal("scorch", Vector3(p.x, gy, p.z), world.normal(p.x, p.z, p.y), r * 0.85)

## onde de choc de la corne de brume : un anneau d'air qui s'ouvre au ras du sol
func onde(p: Vector3, r: float) -> void:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(2, 2); var mt := ShaderMaterial.new(); mt.shader = G.shader("onde"); q.material = mt; m.mesh = q; m.layers = 2; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p - Vector3.UP * 0.45
	var t := create_tween().set_parallel(); t.tween_method(func(x: float) -> void: m.scale = Vector3.ONE * lerpf(1.0, r, x); mt.set_shader_parameter("k", x), 0.0, 1.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.chain().tween_callback(m.queue_free)
	flash(p + Vector3.UP, Color(1.0, 0.8, 0.45), 14.0, r * 1.2, 0.35); dust(p, 16, 3.0)

func bolt(a: Vector3, b: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 9; var pr := a; var side := (b - a).cross(Vector3.UP).normalized()
	for i in range(1, n + 1):
		var f := float(i) / n; var q := a.lerp(b, f) + (_rv(0.22) if i < n else Vector3.ZERO); var w := 0.035
		for s in [side, Vector3.UP]:
			for v in [pr - s * w, q - s * w, pr + s * w, pr + s * w, q - s * w, q + s * w]: st.set_normal(Vector3.UP); st.add_vertex(v)
		pr = q
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _bm(); m.layers = 2; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); flash(b, Color(0.5, 0.7, 1.0), 7.0, 9.0, 0.15)
	var t := create_tween(); t.tween_interval(0.09); t.tween_callback(m.queue_free)
static var _bmat: StandardMaterial3D
func _bm() -> StandardMaterial3D:
	if _bmat == null: _bmat = StandardMaterial3D.new(); _bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _bmat.albedo_color = Color(5, 7, 12); _bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _bmat
