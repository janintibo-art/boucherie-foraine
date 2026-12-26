class_name World
extends Node3D
## Un circuit : sol, piste, decor, lumieres, objets destructibles. Ce script est la fete foraine ; ville.gd en herite pour Neo-Boucherie.
const N := 221
const HALF := 220.0
const PROPS := { # masse, forme, explosif
	"popcorn": [90.0, "box", false], "guichet": [260.0, "cyl", false], "banc": [40.0, "box", false], "poubelle": [22.0, "cyl", false], "nounours": [14.0, "sph", false],
	"toilette": [85.0, "box", false], "caisse": [30.0, "box", false], "baril": [28.0, "cyl", true], "gaz": [34.0, "cyl", true], "pneus": [44.0, "cyl", false], "cone": [4.0, "cyl", false],
	"paille": [22.0, "box", false], "barriere": [24.0, "box", false], "affiche": [35.0, "box", false], "ballons": [2.0, "pole", false], "dodgem": [230.0, "box", false], "lampadaire": [120.0, "pole", false]}
const SIGNS := {"stand_tir": "TIR AU PIÉTON", "stand_sucre": "BARBE À PAPA", "stand_chamboule": "CHAMBOULE-TOUT", "stand_loterie": "LOTERIE FATALE"}
var TOURNEE: GDScript = load("res://scripts/tournee.gd")
var L: Dictionary
var H: PackedFloat32Array
var walk: PackedByteArray
var splat: Image
var track := PackedVector3Array()
var tdir := PackedVector3Array()
var half_width := 7.0
var cells := {}
var stands: Array = []
var anim: Array = []
var fx: Node
var env: Environment
var moon: DirectionalLight3D
const ECHELLE := [0.77, 1.0, 1.0, 1.0] ## finesse de la 3D selon la qualite
var game: Node
var coaster: Array = []
var trains: Array = []
var ship: AnimatableBody3D
var ring_pos := Vector3.ZERO
var ring_dir := Vector3.ZERO
var ring_mat: ShaderMaterial
var lamps: Array = []
var lights: Array = []
var low := false
var adherence := 1.0 ## route mouillee : tournee.gd
var lune_k := 0.80 ## force normale de la lune, entre deux eclairs
var t := 0.0
# ce qui change d'un circuit a l'autre
var kinds := ["clown", "lapin", "visiteur", "ballerine", "hercule"] ## passants
var poids := [0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 4] ## frequence de chacun
var tailles := [1.02, 1.0, 1.0, 0.96, 1.14]
var fluide := [] ## passants mecaniques : ils perdent un fluide au lieu de sang
var musique := "musique"
var dossier := "props" ## ou sont ses modeles
var eclats := ["ÉCRASÉ", "TARTINÉ", "COMPOSTÉ", "APLATI", "SERVI FROID", "EN PURÉE", "ÉPARPILLÉ", "REPASSÉ"]
var mots := {} ## textes remplaces par ceux du circuit
var rayures := {"stand_tir": ["blue", "canvas_w"], "stand_sucre": ["pink", "canvas_w"], "stand_chamboule": ["canvas_r", "canvas_w"], "stand_loterie": ["purple", "yellow"]} ## stand eclate : matieres des toiles, des planches et de ce qui roule par terre
var planches := "planche"
var teintes := ["dodgem"] ## objets dont la matiere "tint" prend une couleur au hasard
var vrac := ["pink", "yellow", "green", "blue"]

func mot(s: String) -> String: return mots.get(s, s)
## place de la voiture exposee dans le menu
func expo() -> Transform3D: return Transform3D(Basis.looking_at(Vector3(-0.86, 0, 0.5)), Vector3(-9.0, height(-9.0, 150.0) + 0.05, 150.0))
func gift_pos(g: Array) -> Vector3:
	var p := Vector3(g[0], height(g[0], g[1]), g[1]); if Vector2(p.x - 34, p.z - 34).length() < 2: p.y += 5.5
	if Vector2(p.x - 92, p.z + 152).length() < 2: p.y = 6.5
	return p
## rassemblements propres au circuit : [centre, rayon] ; un troisieme terme (Basis) colle le passant a un mur
func spots() -> Array:
	var s := []; for k in 9: s.append([Vector3(-30, 0, -69), 14.0])
	for k in 5: s.append([Vector3(-155, 0, 60 - k * 6), 4.5])
	return s
## direction du haut a cet endroit ; axe et angle du roulis pour la camera
var haut_axe := Vector3.FORWARD
var haut_angle := 0.0
func up_at(_p: Vector3) -> Vector3: return Vector3.UP
## elan des adversaires avant un saut : rend [cible, vitesse]
func elan(c: Car, tp: Vector3, vt: float) -> Array:
	var q := track[c.ti]; var x := c.global_position.x
	if q.x > 45.0 and q.x < 100.0 and q.z < -130.0: vt = maxf(vt, 30.0); if x < 100.0: tp = Vector3(maxf(x + 14.0, 74.0), c.global_position.y, -149.0)
	return [tp, vt]
## une voiture est tombee la ou il ne fallait pas
func perdue(c: Car) -> bool: return c.global_position.y < -14.0
## un objet explosif eclate
func eclate(p: Prop) -> void: explosion(p.global_position + Vector3.UP * 0.4, 9.0 if p.kind == "baril" else 7.5, 1.0, p.by)
func props() -> Dictionary: return PROPS
## ou remettre en piste une voiture perdue pres du point i
func place(i: int) -> int: ## ou remettre une voiture en piste : jamais au fond de la fosse
	while track[i].y < -0.6: i = (i + 1) % track.size()
	return i

## y : hauteur de celui qui demande, utile la ou un pont passe au-dessus d'une rue
func height(x: float, z: float, _y := 0.0) -> float:
	var u := clampf((x + HALF) * 0.5, 0.0, N - 1.001); var v := clampf((z + HALF) * 0.5, 0.0, N - 1.001)
	var i := int(v); var j := int(u); var a := u - j; var b := v - i; var k := i * N + j
	return (H[k] * (1.0 - a) + H[k + 1] * a) * (1.0 - b) + (H[k + N] * (1.0 - a) + H[k + N + 1] * a) * b

func normal(x: float, z: float, _y := 0.0) -> Vector3:
	return Vector3(height(x - 1.0, z) - height(x + 1.0, z), 2.0, height(x, z - 1.0) - height(x, z + 1.0)).normalized()

## 0 asphalte, 1 paves, 2 terre, 3 herbe
func surface(x: float, z: float) -> int:
	var c := splat.get_pixel(clampi(int((x + HALF) / 440.0 * 1024.0), 0, 1023), clampi(int((z + HALF) / 440.0 * 1024.0), 0, 1023))
	if c.r > 0.5: return 0
	if c.g > 0.5: return 1
	return 2 if c.b > 0.5 else 3

func walkable(x: float, z: float, _y := 0.0) -> bool:
	var i := int(floor(z + HALF)); var j := int(floor(x + HALF))
	return i >= 0 and j >= 0 and i < 440 and j < 440 and walk[i * 440 + j] == 1

func track_index(p: Vector3, hint := -1) -> int:
	var n := track.size(); var best := 1e12; var bi := 0
	if hint >= 0:
		for k in range(-14, 26):
			var i := posmod(hint + k, n); var d := Vector2(track[i].x - p.x, track[i].z - p.z).length_squared()
			if d < best: best = d; bi = i
		if best < 1600.0: return bi
		best = 1e12
	for i in range(0, n, 2):
		var d := Vector2(track[i].x - p.x, track[i].z - p.z).length_squared()
		if d < best: best = d; bi = i
	return bi

func build(progress: Callable) -> void:
	low = G.vr or G.cfg.qualite == 0
	L = JSON.parse_string(FileAccess.get_file_as_string("res://assets/layout.json"))
	H = FileAccess.get_file_as_bytes("res://assets/height.bin").to_float32_array()
	walk = FileAccess.get_file_as_bytes("res://assets/walk.bin")
	splat = G.tex("splat").get_image()
	if splat.is_compressed(): splat.decompress()
	for p in L.track: track.append(Vector3(p[0], p[1], p[2]))
	for i in track.size(): tdir.append((track[(i + 1) % track.size()] - track[i - 1]).normalized())
	half_width = L.half_width
	await progress.call(0.08, "On allume la lune")
	_sky(); _ground(); _kerbs(); _water()
	await progress.call(0.25, "On monte les manèges")
	for o in L.objects:
		if o[0] in ["grande_roue", "chapiteau", "bouche_clown", "carrousel", "tour_chute", "bateau_pirate", "train_fantome", "chaises_volantes", "autos_tamponneuses", "arche", "tremplin", "cerceau", "mirador"]: _big(o)
	await progress.call(0.45, "On teste les montagnes russes")
	_coaster()
	await progress.call(0.60, "On installe les stands")
	for o in L.objects:
		if String(o[0]).begins_with("stand_"): _stand(o)
	await progress.call(0.75, "On plante des arbres morts")
	_forest(); _fence()
	for o in L.objects:
		if PROPS.has(o[0]): _prop(o)
	_garlands()
	await progress.call(0.88, "On graisse les rails")
	_probes(); TOURNEE.ambiance(self)

func _add(mesh: Mesh, xf: Transform3D, parent: Node = self, range_end := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.transform = xf; m.layers = 1
	if range_end > 0.0: m.visibility_range_end = range_end; m.visibility_range_end_margin = 8.0
	parent.add_child(m); return m

func _static(shape: Shape3D, xf: Transform3D, layer := 1) -> StaticBody3D:
	var b := StaticBody3D.new(); b.transform = xf; b.collision_layer = layer; b.collision_mask = 0
	var pm := PhysicsMaterial.new(); pm.friction = 0.35; pm.bounce = 0.12; b.physics_material_override = pm
	var c := CollisionShape3D.new(); c.shape = shape; b.add_child(c); add_child(b); return b

func _tri(mesh: Mesh, xf: Transform3D) -> StaticBody3D:
	var s: ConcavePolygonShape3D = mesh.create_trimesh_shape(); s.backface_collision = true
	return _static(s, xf)

## lampe qui porte des ombres en qualite ULTRA, seulement de pres
func _ombre(l: OmniLight3D) -> void: l.set_meta("ombre", true); l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; l.distance_fade_shadow = 30.0; l.shadow_blur = 1.6; l.shadow_opacity = 0.85; l.shadow_enabled = not G.vr and G.cfg.qualite >= 3

func _omni(pos: Vector3, c: Color, e: float, r: float, parent: Node = self, prio := 0) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = pos; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.25; l.light_specular = 0.35 if prio == 0 else 0.0; l.shadow_enabled = false
	l.distance_fade_enabled = true; l.distance_fade_begin = 55.0 if low else 95.0; l.distance_fade_length = 20.0; l.light_volumetric_fog_energy = 0.9
	if prio > 0: l.distance_fade_begin = 180.0
	parent.add_child(l); lights.append(l); return l

func _sky() -> void:
	env = Environment.new()
	var sm := ShaderMaterial.new(); sm.shader = G.shader("sky"); sm.set_shader_parameter("noise", G.tex("noise"))
	var md := Vector3(-0.45, 0.42, -0.79).normalized(); sm.set_shader_parameter("moon", md)
	var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.30, 0.25, 0.46); env.ambient_light_energy = 1.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.22; env.tonemap_white = 7.0
	env.glow_enabled = true; env.glow_intensity = 0.85 if not G.vr else 0.55; env.glow_strength = 1.0; env.glow_bloom = 0.03; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; env.glow_hdr_threshold = 0.95
	env.set_glow_level(0, 0.0); env.set_glow_level(1, 0.8); env.set_glow_level(2, 1.0); env.set_glow_level(3, 0.8); env.set_glow_level(4, 0.55); env.set_glow_level(5, 0.3)
	env.fog_enabled = true; env.fog_light_color = Color(0.16, 0.075, 0.13); env.fog_density = 0.0035; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.25; env.fog_height = 0.5; env.fog_height_density = 0.06
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.10
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	moon = DirectionalLight3D.new(); moon.light_color = Color(0.56, 0.62, 0.95); moon.light_energy = 0.80; moon.light_specular = 0.09; moon.shadow_enabled = true; moon.directional_shadow_max_distance = 90.0; moon.shadow_blur = 1.4; moon.light_angular_distance = 0.4; moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; moon.light_volumetric_fog_energy = 0.4
	add_child(moon); moon.look_at_from_position(md * 50.0, Vector3.ZERO)
	apply_quality()

func apply_quality() -> void: _qualite(); TOURNEE.ambiance(self, false)
func _qualite() -> void:
	var q: int = G.cfg.qualite
	var full := not G.vr
	var ultra := full and q >= 3
	env.volumetric_fog_enabled = full and q >= 1
	env.volumetric_fog_density = 0.0075; env.volumetric_fog_albedo = Color(0.75, 0.70, 0.85); env.volumetric_fog_emission = Color(0.020, 0.010, 0.022); env.volumetric_fog_length = 110.0; env.volumetric_fog_anisotropy = 0.35; env.volumetric_fog_ambient_inject = 0.25; env.volumetric_fog_gi_inject = 0.0; env.volumetric_fog_sky_affect = 0.0
	env.ssr_enabled = full and q >= 2; env.ssr_max_steps = 96 if ultra else 48; env.ssr_fade_in = 0.2; env.ssr_fade_out = 1.6; env.ssr_depth_tolerance = 0.6
	env.ssao_enabled = full and q >= 1; env.ssao_radius = 1.2; env.ssao_intensity = 2.0; env.ssao_power = 1.4
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if full and q >= 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 90.0 if full else 45.0
	if full:
		# ULTRA : brume, reflets et ombres plus fins, lumiere indirecte des neons, ombres portees par les lampadaires, les stands et les phares adverses
		var RS := RenderingServer; var ombres := RS.SHADOW_QUALITY_SOFT_HIGH if ultra else RS.SHADOW_QUALITY_SOFT_LOW
		RS.environment_set_volumetric_fog_volume_size(128 if ultra else 64, 96 if ultra else 64); RS.environment_set_ssr_half_size(not ultra)
		RS.environment_set_ssao_quality(RS.ENV_SSAO_QUALITY_HIGH if ultra else RS.ENV_SSAO_QUALITY_MEDIUM, not ultra, 0.5, 2, 50.0, 300.0)
		env.ssil_enabled = ultra; env.ssil_radius = 6.0; env.ssil_intensity = 1.2; env.ssil_sharpness = 0.98; RS.environment_set_ssil_quality(RS.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
		RS.directional_shadow_atlas_set_size(8192 if ultra else 4096, true); RS.directional_soft_shadow_filter_set_quality(ombres); RS.positional_soft_shadow_filter_set_quality(ombres)
		for l in lights: if is_instance_valid(l) and l.has_meta("ombre"): l.shadow_enabled = ultra
	var vp := get_viewport()
	if vp and full:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]; vp.positional_shadow_atlas_size = 4096 if ultra else 2048; vp.mesh_lod_threshold = 0.5 if ultra else 1.0
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = ECHELLE[q]

func _sol() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = G.shader("ground")
	for t_ in ["asphalt", "pavers", "dirt", "grass"]: m.set_shader_parameter("t_" + t_, G.tex(t_)); m.set_shader_parameter("n_" + t_, G.tex(t_ + "_n"))
	m.set_shader_parameter("splat", G.tex("splat")); m.set_shader_parameter("noise", G.tex("noise")); return m

func _ground() -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array()
	v.resize(N * N); nn.resize(N * N)
	for i in N:
		for j in N:
			var x := -HALF + j * 2.0; var z := -HALF + i * 2.0; var k := i * N + j
			v[k] = Vector3(x, H[k], z)
			nn[k] = Vector3(H[k - (1 if j > 0 else 0)] - H[k + (1 if j < N - 1 else 0)], 4.0, H[k - (N if i > 0 else 0)] - H[k + (N if i < N - 1 else 0)]).normalized()
	# decoupe en 16 dalles pour que la carte graphique n'affiche que l'utile
	var m := _sol()
	for bi in 4:
		for bj in 4:
			var a := []; a.resize(Mesh.ARRAY_MAX); var vv := PackedVector3Array(); var nv := PackedVector3Array(); idx = PackedInt32Array()
			for i in 56:
				for j in 56: var k := (bi * 55 + i) * N + bj * 55 + j; vv.append(v[k]); nv.append(nn[k])
			for i in 55:
				for j in 55: var k := i * 56 + j; idx.append_array([k, k + 1, k + 56, k + 1, k + 57, k + 56])
			a[Mesh.ARRAY_VERTEX] = vv; a[Mesh.ARRAY_NORMAL] = nv; a[Mesh.ARRAY_INDEX] = idx
			var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); me.surface_set_material(0, m)
			_add(me, Transform3D())
	var hs := HeightMapShape3D.new(); hs.map_width = N; hs.map_depth = N
	var h2 := PackedFloat32Array(); h2.resize(N * N)
	for i in N * N: h2[i] = H[i] * 0.5
	hs.map_data = h2
	var b := _static(hs, Transform3D(Basis().scaled(Vector3(2, 2, 2)), Vector3.ZERO)); b.set_meta("sol", true); b.physics_material_override.friction = 0.55
	for s in [-1.0, 1.0]:
		var bx := BoxShape3D.new(); bx.size = Vector3(400, 60, 6); _static(bx, Transform3D(Basis(), Vector3(0, 20, s * 189.2)))
		var by := BoxShape3D.new(); by.size = Vector3(6, 60, 400); _static(by, Transform3D(Basis(), Vector3(s * 189.2, 20, 0)))

func _kerbs() -> void:
	# vibreurs rouges et blancs dans les virages
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := track.size()
	for s in [-1.0, 1.0]:
		for i in n:
			var c := tdir[posmod(i - 4, n)].cross(tdir[(i + 4) % n]).y
			if absf(c) < 0.10 or track[i].distance_to(Vector3(-30, 0, -69)) < 36.0: continue
			for h in 2:
				var a := track[i].lerp(track[(i + 1) % n], h * 0.5); var b := track[i].lerp(track[(i + 1) % n], h * 0.5 + 0.5)
				var ra: Vector3 = tdir[i].lerp(tdir[(i + 1) % n], h * 0.5).cross(Vector3.UP).normalized() * s; var rb: Vector3 = tdir[i].lerp(tdir[(i + 1) % n], h * 0.5 + 0.5).cross(Vector3.UP).normalized() * s
				var col := Color(0.55, 0.02, 0.02) if (i * 2 + h) % 2 == 0 else Color(0.72, 0.70, 0.64)
				var P := []
				for q in [[a, ra], [b, rb]]:
					for w in [[half_width - 0.15, 0.015], [half_width + 0.15, 0.075], [half_width + 0.75, 0.085], [half_width + 0.95, -0.02]]:
						var p: Vector3 = q[0] + q[1] * w[0]; p.y = height(p.x, p.z) + w[1]; P.append(p)
				for k in 3:
					for id in ([k, k + 4, k + 1, k + 1, k + 4, k + 5] if s < 0 else [k, k + 1, k + 4, k + 1, k + 5, k + 4]): st.set_color(col); st.set_normal(Vector3.UP); st.add_vertex(P[id])
	var m := G.std(Color.WHITE, 0.45).duplicate(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = false; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m); _add(st.commit(), Transform3D())
	# fleches lumineuses dans les virages serres
	var am := G.neon(Color(1.0, 0.45, 0.02), 4.5, 0.0, 0.0)
	var ar := SurfaceTool.new(); ar.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var x := k * 0.75 - 0.75
		for p in [[0, 0], [0.62, 0.45], [0.32, 0], [0, 0], [0.30, 0.45], [0.62, 0.45], [0.30, 0.45], [0.32, 0.9], [0.62, 0.45], [0.30, 0.45], [0, 0.9], [0.32, 0.9]]: ar.set_normal(Vector3.BACK); ar.add_vertex(Vector3(x + p[0], p[1] - 0.45, 0.07))
	ar.set_material(am); var am2 := ar.commit(); am.set_shader_parameter("chase", 0.0)
	var pan := BoxMesh.new(); pan.size = Vector3(2.7, 1.25, 0.08); pan.material = G.mat("dark")
	var i2 := 0
	while i2 < n:
		var c := tdir[posmod(i2 - 5, n)].cross(tdir[(i2 + 5) % n]).y
		if absf(c) > 0.30 and track[i2].distance_to(Vector3(-30, 0, -69)) > 40.0 and not (track[i2].x > 74 and track[i2].x < 108 and track[i2].z < -130):
			var side := tdir[i2].cross(Vector3.UP).normalized() * signf(c)
			var p := track[i2] + side * (half_width + 5.6) + tdir[i2] * 5.0; p.y = height(p.x, p.z) + 1.35
			var nd := Node3D.new(); add_child(nd); nd.look_at_from_position(p, p + (side - tdir[i2] * -0.9)); 
			_add(pan, Transform3D(), nd, 170.0); var a3 := _add(am2, Transform3D(Basis().scaled(Vector3(1.0 if c < 0 else -1.0, 1, 1)), Vector3.ZERO), nd, 170.0); a3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_omni(Vector3(0, 0.1, 1.4), Color(1.0, 0.42, 0.06), 2.2, 9.0, nd)
			am.set_shader_parameter("flicker", 0.0); i2 += 7
		else: i2 += 1

func _water() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(30, 92); var m := ShaderMaterial.new(); m.shader = G.shader("water"); m.set_shader_parameter("noise", G.tex("noise")); p.material = m
	_add(p, Transform3D(Basis(), Vector3(92, -3.55, -146)))
	_omni(Vector3(92, -1.0, -150), Color(0.6, 0.05, 0.05), 2.0, 16.0); _omni(Vector3(92, -1.0, -128), Color(0.1, 0.8, 0.3), 1.5, 14.0)

func _spin(n: Node3D, axis: Vector3, sp: float) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; anim.append([n, axis, sp])

var _txt := {}
func text(s: String, size: float, mat: Material, depth := 0.08, font: Font = null) -> TextMesh:
	if _txt.has(s): return _txt[s]
	var tm := TextMesh.new(); tm.text = s; tm.font = font if font else G.f_title; tm.font_size = 64; tm.pixel_size = size / 64.0; tm.depth = depth; tm.curve_step = 2.0; tm.material = mat; _txt[s] = tm; return tm

func _big(o: Array) -> void:
	var p := Vector3(o[1], height(o[1], o[2]), o[2]); var B := Basis(Vector3.UP, deg_to_rad(o[3])); var X := Transform3D(B, p)
	var M := G.model("res://assets/props/%s.glb" % o[0])
	match o[0]:
		"grande_roue":
			_add(M.base[0], X); var r := _add(M.rotor[0], X * M.rotor[1]); _spin(r, Vector3.RIGHT, 0.10)
			var tints := [Color(0.62, 0.03, 0.03), Color(0.75, 0.42, 0.02), Color(0.03, 0.18, 0.55), Color(0.05, 0.38, 0.14)]
			var cabs := []
			for i in 16:
				var c := _add(M.cabin[0], Transform3D(), self); c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
				for s in c.mesh.get_surface_count():
					if c.mesh.surface_get_material(s) == G.mat("tint"): var mm: StandardMaterial3D = G.mat("tint").duplicate(); mm.albedo_color = tints[i % 4]; c.set_surface_override_material(s, mm)
				cabs.append(c)
			anim.append(["roue", r, cabs, X * M.rotor[1]])
			var bs := BoxShape3D.new(); bs.size = Vector3(9, 1.9, 25); _static(bs, X * Transform3D(Basis(), Vector3(0, 0.0, 0)))
			_omni(p + Vector3(0, 26, 6), Color(1.0, 0.15, 0.55), 6.0, 34.0, self, 1); _omni(p + Vector3(0, 9, 7), Color(0.2, 0.8, 1.0), 3.5, 20.0, self, 1); _omni(p + Vector3(0, 9, -7), Color(1.0, 0.2, 0.6), 3.5, 20.0, self, 1)
			for z in [1.0, -1.0]: _add(text("GRANDE ROUE DU DESTIN", 1.5, G.neon(Color(1.0, 0.55, 0.05), 4.0, 0.0, 0.0), 0.15, G.f_sign), Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), p + Vector3(0, 6.6, z * 4.0)))
		"chapiteau":
			for k in M: _add(M[k][0], X); if String(k).ends_with("_dur"): _tri(M[k][0], X)
			_omni(p + Vector3(0, 13, 0), Color(1.0, 0.62, 0.28), 9.0, 36.0, self, 1)
			for a in 4: _omni(p + Vector3(cos(a * PI / 2 + 0.6) * 19, 6, sin(a * PI / 2 + 0.6) * 19), [Color(1.0, 0.3, 0.12), Color(1.0, 0.65, 0.3)][a % 2], 4.0, 18.0)
			for s in [-1.0, 1.0]: _add(text("CHAPITEAU DES SUPPLICES", 1.5, G.neon(Color(1.0, 0.75, 0.1), 5.0, 0.0, 0.0), 0.15, G.f_sign), X * Transform3D(Basis(Vector3.UP, PI if s < 0 else 0.0), Vector3(0, 9.3, s * 29.4)))
		"bouche_clown":
			for k in M: var mi := _add(M[k][0], X); if String(k).ends_with("_dur"): _tri(M[k][0], X)
			for i in 5: _omni(X * Vector3(0, 4.2, 6.5 + i * 5.6), [Color(0.1, 0.8, 1.0), Color(1.0, 0.08, 0.45), Color(1.0, 0.6, 0.25)][i % 3], 3.2, 11.0)
			_omni(X * Vector3(0, 12.0, -13.0), Color(1.0, 0.74, 0.58), 11.0, 26.0, self, 1); _omni(X * Vector3(-7.0, 2.5, -9.0), Color(0.2, 0.75, 1.0), 6.0, 17.0, self, 1); _omni(X * Vector3(0, 2.0, -8.0), Color(1.0, 0.12, 0.10), 4.0, 14.0, self, 1)
			_add(text("ENTREZ DONC", 1.9, G.neon(Color(0.05, 0.85, 1.0), 5.0, 0.0, 0.0), 0.2), X * Transform3D(Basis(Vector3.UP, PI), Vector3(-1.6, 21.2, 0.4)))
		"carrousel":
			_add(M.base[0], X); _spin(_add(M.rotor[0], X), Vector3.UP, 0.55); var cs := CylinderShape3D.new(); cs.radius = 8.5; cs.height = 5.0; _static(cs, X * Transform3D(Basis(), Vector3(0, 1.0, 0)))
			_omni(p + Vector3(0, 3.6, 0), Color(1.0, 0.62, 0.30), 5.5, 15.0, self, 1); _omni(p + Vector3(0, 10.5, 0), Color(1.0, 0.5, 0.3), 2.5, 13.0)
		"tour_chute":
			_add(M.base[0], X); var g := _add(M.nacelle[0], X * M.nacelle[1]); g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; anim.append(["chute", g, p, 0.0, 0]); var bs := BoxShape3D.new(); bs.size = Vector3(9, 1.6, 9); _static(bs, X); var b2 := BoxShape3D.new(); b2.size = Vector3(2.6, 30, 2.6); _static(b2, X * Transform3D(Basis(), Vector3(0, 15, 0)))
			_omni(p + Vector3(3, 4, 3), Color(0.2, 0.8, 1.0), 3.5, 16.0); _omni(p + Vector3(0, 46, 0), Color(1.0, 0.1, 0.2), 4.0, 22.0, self, 1)
			_add(text("LA GUILLOTINE", 1.7, G.neon(Color(1.0, 0.04, 0.06), 5.0, 0.0, 0.0), 0.2), Transform3D(Basis(), p + Vector3(0, 9.2, 1.6))); _add(text("LA GUILLOTINE", 1.7, G.neon(Color(1.0, 0.04, 0.06), 5.0, 0.0, 0.0), 0.2), Transform3D(Basis(Vector3.UP, PI), p + Vector3(0, 9.2, -1.6)))
		"bateau_pirate":
			_add(M.base[0], X); ship = AnimatableBody3D.new(); ship.sync_to_physics = false; ship.collision_layer = 1; ship.collision_mask = 0; ship.transform = X * M.bateau[1]; add_child(ship); _add(M.bateau[0], Transform3D(), ship)
			for q in [-1.0, 0.0, 1.0]: var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(3.6, 2.0, 4.0); c.shape = bs; c.position = Vector3(0, -11.0 + absf(q) * 0.8, q * 4.2); ship.add_child(c)
			ship.set_meta("axe", X * M.bateau[1]); var fl := BoxShape3D.new(); fl.size = Vector3(9, 0.5, 15); _static(fl, X * Transform3D(Basis(), Vector3(0, 0.1, 0)))
			for sx in [-3.4, 3.4]:
				for sz in [-6.0, 6.0]: var bb := BoxShape3D.new(); bb.size = Vector3(0.8, 6, 0.8); _static(bb, X * Transform3D(Basis(), Vector3(sx, 3, sz * 0.86)))
			_omni(p + Vector3(5, 5, 0), Color(0.2, 0.8, 1.0), 4.0, 17.0); _omni(p + Vector3(-5, 5, 0), Color(1.0, 0.55, 0.2), 4.0, 17.0)
		"train_fantome":
			for k in M: _add(M[k][0], X); if String(k).ends_with("_dur"): _tri(M[k][0], X)
			_omni(X * Vector3(-4.2, 3, -3), Color(1.0, 0.1, 0.5), 3.5, 12.0); _omni(X * Vector3(4.2, 3, -3), Color(1.0, 0.1, 0.5), 3.5, 12.0); _omni(X * Vector3(0, 11.5, -6.5), Color(0.3, 1.0, 0.25), 5.0, 16.0, self, 1)
			_add(text("TRAIN FANTÔME", 1.55, G.neon(Color(0.15, 1.0, 0.1), 5.0, 0.0, 0.0), 0.15), X * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 6.3, -0.75)))
		"chaises_volantes":
			_add(M.base[0], X); _spin(_add(M.rotor[0], X * M.rotor[1]), Vector3.UP, 0.8); var cs := CylinderShape3D.new(); cs.radius = 3.6; cs.height = 6.0; _static(cs, X); _omni(p + Vector3(0, 8.4, 0), Color(0.75, 0.3, 1.0), 5.5, 20.0, self, 1)
		"autos_tamponneuses":
			_add(M.piste_dur[0], X); _tri(M.piste_dur[0], X)
			for q in [[0.0, 8.6, 0.0], [PI, 8.6, 0.0], [PI / 2, 13.6, 0.0], [-PI / 2, 13.6, 0.0]]:
				var bs := BoxShape3D.new(); bs.size = Vector3(26 if q[1] < 10 else 16, 0.3, 3.4); var bas := B * Basis(Vector3.UP, q[0]); var xf := Transform3D(bas * Basis(Vector3.RIGHT, 0.125), p + bas * Vector3(0, 0.05, q[1] + 0.95)); _static(bs, xf)
				var bm := BoxMesh.new(); bm.size = bs.size; bm.material = G.mat("metal"); _add(bm, xf)
			for x in [-8.0, 0.0, 8.0]: _omni(p + B * Vector3(x, 4.2, 0), [Color(1.0, 0.1, 0.5), Color(0.1, 0.8, 1.0), Color(1.0, 0.55, 0.2)][int(x / 8.0) + 1], 4.5, 13.0)
			for z in [1.0, -1.0]: _add(text("AUTOS TAMPONNEUSES", 1.2, G.neon(Color(1.0, 0.05, 0.5), 5.0, 0.0, 0.0), 0.12, G.f_sign), Transform3D(B * Basis(Vector3.UP, 0.0 if z > 0 else PI), p + B * Vector3(0, 6.45, z * 7.6)))
		"arche":
			_add(M.arche[0], X)
			for s in [-1.0, 1.0]: var bs := BoxShape3D.new(); bs.size = Vector3(2.2, 12, 2.2); _static(bs, X * Transform3D(Basis(), Vector3(s * 9.5, 6, 0))); _omni(X * Vector3(s * 8.0, 7, 0), Color(1.0, 0.1, 0.4), 4.0, 16.0)
			for s in [1.0, -1.0]: _add(text("BOUCHERIE FORAINE", 2.05, G.neon(Color(1.0, 0.05, 0.03), 5.5, 0.0, 0.0), 0.25), X * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, 9.9, s * 0.42)))
		"tremplin": _add(M.tremplin[0], X); _tri(M.tremplin[0], X); _omni(X * Vector3(0, 3.4, -4), Color(1.0, 0.1, 0.45), 2.5, 9.0)
		"cerceau":
			_add(M.cerceau[0], X); ring_pos = p + Vector3(0, 5.6, 0); ring_dir = -B.z; _omni(ring_pos, Color(1.0, 0.42, 0.08), 6.0, 18.0, self, 1).set_meta("feu", true); _fire_ring(X * Transform3D(Basis(), Vector3(0, 5.6, 0)))
			for s in [-1.0, 1.0]: var bs := BoxShape3D.new(); bs.size = Vector3(0.6, 9, 0.6); _static(bs, X * Transform3D(Basis(), Vector3(s * 5.2, 4.5, 0)))
		"mirador":
			_add(M.mirador[0], X); var bs := BoxShape3D.new(); bs.size = Vector3(4.2, 14, 4.2); _static(bs, X * Transform3D(Basis(), Vector3(0, 7, 0)))
			var l := SpotLight3D.new(); l.light_color = Color(0.85, 0.90, 1.0); l.light_energy = 9.0; l.spot_range = 58.0; l.spot_angle = 38.0; l.spot_attenuation = 0.8; l.light_volumetric_fog_energy = 1.4; l.distance_fade_enabled = true; l.distance_fade_begin = 130.0; add_child(l); l.look_at_from_position(p + Vector3(0, 15, 0), p + (Vector3(0, 0, 20) - p).normalized() * 26.0)

func _fire_ring(X: Transform3D) -> void:
	ring_mat = ShaderMaterial.new(); ring_mat.shader = G.shader("fire"); ring_mat.set_shader_parameter("noise", G.tex("noise"))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lay in [-0.5, 0.0, 0.5]:
		for i in 48:
			var q := []
			for k in 2:
				var a := TAU * (i + k) / 48.0; var d := Vector3(cos(a), sin(a), 0)
				for v in 2: q.append([d * (4.25 + v * 1.25) + Vector3(0, v * 0.75, lay * (0.25 + v * 0.7)), Vector2((i + k) / 48.0 + lay * 0.37, v)])
			for id in [0, 1, 2, 2, 1, 3]: st.set_uv(q[id][1]); st.set_normal(Vector3.BACK); st.add_vertex(q[id][0])
	st.set_material(ring_mat); var m := _add(st.commit(), X); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _coaster() -> void:
	var M := G.model("res://assets/props/montagnes_russes.glb"); _add(M.voie[0], Transform3D()); _add(M.neons[0], Transform3D())
	var J: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/props/coaster.json"))
	for f in J: coaster.append([Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), Vector3(f[6], f[7], f[8])])
	for i in range(0, coaster.size(), 11):
		var c: Vector3 = coaster[i][0]; var ok := c.y > 1.0
		for q in track: if Vector2(q.x - c.x, q.z - c.z).length_squared() <= 100.0: ok = false; break
		if ok: var cs := CylinderShape3D.new(); cs.radius = 0.24; cs.height = c.y + 4.0; _static(cs, Transform3D(Basis(), Vector3(c.x, c.y * 0.5 - 1.0, c.z)))
	for k in 2:
		var cars := []
		for i in 5:
			var w := _add(M.wagon[0], Transform3D()); w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cars.append(w)
			for s in w.mesh.get_surface_count():
				if w.mesh.surface_get_material(s) == G.mat("tint"): var mm: StandardMaterial3D = G.mat("tint").duplicate(); mm.albedo_color = [Color(0.6, 0.02, 0.02), Color(0.05, 0.05, 0.4)][k]; w.set_surface_override_material(s, mm)
		var a := AudioStreamPlayer3D.new(); a.stream = G.snd("roll", true); a.bus = "Effets"; a.unit_size = 14.0; a.max_distance = 110.0; a.autoplay = true; a.pitch_scale = 1.3; cars[2].add_child(a)
		trains.append({"s": k * coaster.size() * 0.5, "v": 12.0, "w": cars})

func _stand(o: Array) -> void:
	var p := Vector3(o[1], height(o[1], o[2]), o[2]); var X := Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), p); var M := G.model("res://assets/props/%s.glb" % o[0])
	var n := Node3D.new(); n.transform = X; add_child(n); _add(M.stand_dur[0], Transform3D(), n, 230.0)
	var tx := text(SIGNS[o[0]], 0.74, G.neon(Color(1.0, 0.62, 0.12), 3.4, 0.0, 0.10), 0.05, G.f_sign); var kt := minf(1.0, 4.7 / tx.get_aabb().size.x) # le texte tient dans le cadre en neon, large de 5,2 m
	var sm := _add(tx, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(kt, kt, 1.0)), Vector3(0, 4.25, -2.02)), n, 130.0); sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bs := BoxShape3D.new(); bs.size = Vector3(6.2, 4.0, 3.5); var b := _static(bs, X * Transform3D(Basis(), Vector3(0, 2, 0)))
	var c: Color = {"stand_tir": Color(0.45, 0.75, 1.0), "stand_sucre": Color(1.0, 0.45, 0.70), "stand_chamboule": Color(1.0, 0.66, 0.35), "stand_loterie": Color(0.85, 0.45, 1.0)}[o[0]]
	var l := _omni(Vector3(0, 2.5, -1.3), c, 2.6, 8.5, n); l.distance_fade_begin = 45.0 if low else 75.0; _ombre(l)
	var d := {"pos": p, "x": X, "node": n, "body": b, "light": l, "kind": o[0], "alive": true}; stands.append(d); b.set_meta("stand", d)

func _forest() -> void:
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; add_child(body)
	for v in 3:
		var xs := []
		for o in L.objects: if o[0] == "arbre%d" % v: xs.append(o)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = G.model("res://assets/props/arbre%d.glb" % v).arbre[0]; mm.instance_count = xs.size()
		for i in xs.size():
			var o: Array = xs[i]; var p := Vector3(o[1], height(o[1], o[2]) - 0.1, o[2]); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])).scaled(Vector3.ONE * o[4]), p))
			var c := CollisionShape3D.new(); var cs := CylinderShape3D.new(); cs.radius = 0.30 * o[4]; cs.height = 5.0; c.shape = cs; c.position = p + Vector3(0, 2.2, 0); body.add_child(c)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi)

func _fence() -> void:
	var xs := []
	for o in L.objects: if o[0] == "cloture": xs.append(o)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = G.model("res://assets/props/cloture.glb").cloture[0]; mm.instance_count = xs.size()
	for i in xs.size(): var o: Array = xs[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), Vector3(o[1], height(o[1], o[2]) - 0.15, o[2])))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi)

func _cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
func forget(p: Prop) -> void:
	var c = p.get_meta("cell", null); if c != null and cells.has(c): cells[c].erase(p)

func _prop(o: Array) -> void:
	var k: String = o[0]; var P: Array = props()[k]; var me: Mesh = G.model("res://assets/%s/%s.glb" % [dossier, k])[k][0]; var lampe: bool = k.begins_with("lamp")
	var b := Prop.new(); b.kind = k; b.world = self; b.mass = P[0]; b.boom = P[2]; b.freeze = true; b.collision_layer = 2; b.collision_mask = 1 | 2 | 4; b.can_sleep = true; b.angular_damp = 0.25
	var floor_y := height(o[1], o[2]); if k == "dodgem" and Vector2(o[1] - 22, o[2] - 110).abs() < Vector2(13, 8) and absf(o[2] - 110) < 8: floor_y += 0.4
	b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), Vector3(o[1], floor_y, o[2]))
	var ab := me.get_aabb(); var c := CollisionShape3D.new(); c.position = ab.get_center()
	match P[1]:
		"cyl": var s := CylinderShape3D.new(); s.radius = maxf(ab.size.x, ab.size.z) * 0.46; s.height = ab.size.y; c.shape = s
		"sph": var s := SphereShape3D.new(); s.radius = ab.size.y * 0.42; c.shape = s
		"pole": var s := CylinderShape3D.new(); s.radius = 0.13; s.height = ab.size.y; c.shape = s; c.position = Vector3(0, ab.size.y * 0.5, 0)
		_:
			var s := BoxShape3D.new(); s.size = ab.size; c.shape = s
			if k == "dodgem": s.size.y = 1.0; c.position.y = 0.55
	b.add_child(c); var mi := _add(me, Transform3D(), b, 260.0 if lampe else 125.0)
	if k in teintes:
		for s in me.get_surface_count(): if me.surface_get_material(s) == G.mat("tint"): var mm: StandardMaterial3D = G.mat("tint").duplicate(); mm.albedo_color = Color.from_hsv(randf(), 0.9, 0.55); mi.set_surface_override_material(s, mm)
	if lampe: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # sinon ses globes cachent sa propre lumiere
	if lampe: b.light = _lampe(b); b.light.light_specular = 0.5; _ombre(b.light); lamps.append(b)
	add_child(b); var ce := _cell(b.position); b.set_meta("cell", ce)
	if not cells.has(ce): cells[ce] = []
	cells[ce].append(b)

func _lampe(b: Prop) -> OmniLight3D: return _omni(Vector3(0, 4.15, 0), Color(1.0, 0.66, 0.36), 5.5, 17.0, b)

func _garlands() -> void:
	# guirlandes d'ampoules tendues entre lampadaires voisins
	var bulb := SphereMesh.new(); bulb.radius = 0.055; bulb.height = 0.11; bulb.radial_segments = 6 if low else 10; bulb.rings = 3 if low else 5; bulb.material = G.mat("fil")
	var done := {}
	for a in lamps:
		var best := []
		for b in lamps:
			if a == b: continue
			var d: float = a.position.distance_to(b.position)
			if d < 30.0 and d > 8.0: best.append([d, b])
		best.sort_custom(func(x, y): return x[0] < y[0])
		for k in mini(2, best.size()):
			var b: Prop = best[k][1]; var id := [mini(a.get_instance_id(), b.get_instance_id()), maxi(a.get_instance_id(), b.get_instance_id())]
			if done.has(id): continue
			done[id] = true
			var A: Vector3 = a.position + Vector3(0, 4.85, 0); var C := b.position + Vector3(0, 4.85, 0); var n := int(best[k][0] / 0.85)
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = bulb; mm.instance_count = n
			for i in n: var f := (i + 0.5) / n; mm.set_instance_transform(i, Transform3D(Basis(), A.lerp(C, f) - Vector3(0, 4.0 * f * (1.0 - f) * 0.75, 0)))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 170.0; add_child(mi); a.strings.append(mi); b.strings.append(mi)

func _probes() -> void:
	if G.demo.has("vite"): return
	for q in [[0, 150, 130, 60], [-40, 80, 130, 80], [30, 40, 110, 80], [-30, -69, 62, 62], [-150, 50, 70, 130], [130, -80, 110, 150], [60, 90, 90, 100]]:
		var r := ReflectionProbe.new(); r.size = Vector3(q[2], 50, q[3]); r.position = Vector3(q[0], height(q[0], q[1]) + 6.0, q[1]); r.origin_offset = Vector3(0, -3.2, 0); r.update_mode = ReflectionProbe.UPDATE_ONCE; r.max_distance = 160.0; r.cull_mask = 1; r.intensity = 1.0; r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; r.blend_distance = 8.0; add_child(r)

func _process(dt: float) -> void:
	t += dt
	for a in anim:
		if a[0] is String:
			if a[0] == "roue":
				var r: Node3D = a[1]
				for i in 16: var c: Node3D = a[2][i]; c.position = r.transform * (Vector3(0, cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * 22.0); c.basis = (a[3] as Transform3D).basis * Basis(Vector3.RIGHT, sin(t * 0.9 + i) * 0.07)
			elif a[0] == "chute":
				a[3] += dt; var y := 3.0
				if a[3] < 9.0: y = 3.0 + 39.0 * smoothstep(0.0, 1.0, a[3] / 9.0)
				elif a[3] < 11.5: y = 42.0
				elif a[3] < 14.0:
					y = maxf(3.0, 42.0 - 13.0 * pow(a[3] - 11.5, 2.0)); if a[4] == 0: a[4] = 1; G.play("scream%d" % (randi() % 6), a[2] + Vector3(0, 25, 0), 4.0, 0.95)
				else: a[3] = -4.0; a[4] = 0
				a[1].position.y = a[2].y + y
		else: a[0].rotate_object_local(a[1], a[2] * dt)
	for tr in trains:
		var i := int(tr.s) % coaster.size(); var sl: float = coaster[i][1].y
		tr.v = clampf(tr.v - sl * 14.0 * dt + (0.8 if tr.v < 11.0 else -0.35) * dt * 3.0, 6.0, 27.0); tr.s = fmod(tr.s + tr.v * dt, coaster.size())
		for k in 5:
			var s := fposmod(tr.s - k * 2.5, coaster.size()); var u := int(s); var f: float = s - u; var A: Array = coaster[u]; var B: Array = coaster[(u + 1) % coaster.size()]
			var fw: Vector3 = A[1].lerp(B[1], f).normalized(); tr.w[k].transform = Transform3D(Basis.looking_at(fw, A[2].lerp(B[2], f)), A[0].lerp(B[0], f) + A[2] * 0.05)

func _physics_process(_dt: float) -> void:
	if ship:
		var X: Transform3D = ship.get_meta("axe"); ship.transform = X * Transform3D(Basis(Vector3.RIGHT, sin(Time.get_ticks_msec() * 0.00092 * Engine.time_scale if false else t * 0.92) * 0.98), Vector3.ZERO)

## reveille les objets juste avant qu'une voiture ne les touche
func wake_near(p: Vector3, v: Vector3, who: Node, r := 3.4) -> void:
	var sp := v.length(); if sp < 1.2: return
	var c := _cell(p + v * 0.05); var d := v / sp
	for i in range(-1, 2):
		for j in range(-1, 2):
			var a: Array = cells.get(c + Vector2i(i, j), [])
			if a.is_empty(): continue
			for q in a.duplicate():
				if not is_instance_valid(q) or q.awake: continue
				var w: Vector3 = q.global_position - p; w.y = 0.0; var al := w.dot(d)
				if al > -1.0 and al < r + sp * 0.05 and (w - d * al).length() < 1.7:
					if q.kind.begins_with("lamp") and sp < 7.0: continue
					q.wake(Vector3.ZERO, who)

func smash_stand(d: Dictionary, v: Vector3, who: Node) -> void:
	if not d.alive: return
	d.alive = false; d.body.queue_free(); d.node.queue_free()
	var X: Transform3D = d.x; G.play("wood", d.pos, 5.0, 0.8); G.play("crash1", d.pos, 1.0, 0.9); fx.dust(d.pos + Vector3.UP, 26, 3.4)
	fx.sparks(X * Vector3(0, 3.2, -1.5), v * 0.3 + Vector3.UP * 3.0, 40)
	var stripe: Array = rayures[d.kind]
	for i in 20:
		var m := BoxMesh.new(); var z := Vector3(randf_range(1.2, 2.8), 0.05, randf_range(0.16, 0.32)); if i % 4 == 0: z = Vector3(randf_range(0.8, 1.5), 0.02, randf_range(0.5, 1.1))
		m.size = z; m.material = G.mat(planches if i % 2 else (stripe[(i / 2) % 2])); debris(m, z, X * Vector3(randf_range(-2.8, 2.8), randf_range(0.5, 3.6), randf_range(-1.4, 1.4)), v, 5.0)
	for i in 7:
		var s := SphereMesh.new(); s.radius = 0.16; s.height = 0.36; s.radial_segments = 10; s.rings = 6; s.material = G.mat(vrac[i % 4]); debris(s, Vector3(0.3, 0.34, 0.3), X * Vector3(randf_range(-2.4, 2.4), 2.4, -1), v, 1.0)

func debris(m: Mesh, size: Vector3, p: Vector3, v: Vector3, mass: float) -> void:
	var b := RigidBody3D.new(); b.mass = mass; b.collision_layer = 8; b.collision_mask = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size.max(Vector3.ONE * 0.06); c.shape = s; b.add_child(c); _add(m, Transform3D(), b, 90.0)
	add_child(b); b.global_transform = Transform3D(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0)), p); b.linear_velocity = v * randf_range(0.25, 0.85) + Vector3(randf_range(-4, 4), randf_range(2, 8), randf_range(-4, 4)); b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)); b.reset_physics_interpolation()
	var tw := b.create_tween(); tw.tween_interval(randf_range(9.0, 14.0)); tw.tween_callback(b.queue_free)

func explosion(p: Vector3, r: float, power: float, who: Node, spare: Node = null) -> void:
	fx.explosion(p, r); G.play("explosion", p, 8.0, randf_range(0.85, 1.1), 0.05)
	for c in cells.values().duplicate():
		for q in c.duplicate():
			if is_instance_valid(q) and not q.awake and q.global_position.distance_squared_to(p) < r * r * 1.4:
				q.wake(Vector3.ZERO, who); var d: Vector3 = (q.global_position - p); q.apply_central_impulse((d.normalized() + Vector3.UP * 0.7) * q.mass * 9.0 * power); if q.boom and q.fuse < 0.0: q.fuse = randf_range(0.12, 0.45)
	for d in stands: if d.alive and d.pos.distance_squared_to(p) < r * r * 0.5: smash_stand(d, (d.pos - p).normalized() * 9.0, who)
	if game: game.on_explosion(p, r, power, who, spare)
