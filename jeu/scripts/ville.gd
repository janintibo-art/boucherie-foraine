extends World
## Neo-Boucherie, deuxieme circuit : une ville cyberpunk sous la pluie. Herite de World et remplace tout le decor de la fete foraine.
## Le plan (rues, immeubles, objets, hauteurs) vient de outils/ville.py.
const VILLE := "res://assets/ville/"
const R_TUBE := 7.0 ## rayon du tube antigravite
const BORD := 7.35 ## demi-largeur du tablier, parapets compris
const OBJETS := { # masse, forme, explosif
	"lampe_led": [130.0, "pole", false], "distributeur": [190.0, "box", false], "scooter": [90.0, "box", false], "sacs": [16.0, "box", false], "borne": [70.0, "cyl", false], "baril_tox": [28.0, "cyl", true], "batterie": [60.0, "box", true],
	"robot_livreur": [38.0, "box", false], "cabine": [170.0, "box", false], "cone_led": [4.0, "cyl", false], "parasol": [26.0, "pole", false], "caisse_led": [30.0, "box", false], "barriere_led": [24.0, "box", false]}
const ECHOPPES := {"echoppe_ramen": ["RAMEN HUMAIN", Color(1.0, 0.42, 0.10)], "echoppe_organes": ["ORGANES FRAIS", Color(0.15, 1.0, 0.35)], "echoppe_bras": ["BRAS D'OCCASION", Color(0.08, 0.72, 1.0)], "echoppe_cerveaux": ["CERVEAUX AU POIDS", Color(1.0, 0.12, 0.62)]}
const NEONS := [Color(0.03, 0.72, 1.0), Color(1.0, 0.04, 0.42), Color(1.0, 0.42, 0.05), Color(0.45, 0.10, 1.0), Color(0.08, 1.0, 0.35), Color(1.0, 0.70, 0.40)]
var pont: PackedFloat32Array ## hauteur du tablier, un point par metre carre, -99 ailleurs
var cote := PackedVector3Array() ## vers la droite de la chaussee
var dessus := PackedVector3Array()
var courbe := PackedFloat32Array() ## courbure de la section : 0 a plat, 1 / R_TUBE dans le tube
var demi := PackedFloat32Array() ## demi-largeur de la section, le long de l'arc
var i_p0 := 0; var i_p1 := 0 ## pont : premier et dernier points
var i_t0 := 0; var i_t1 := 0 ## tube
var i_r0 := 0; var i_r1 := 0 ## rampe de reception
var i_c0 := 0; var i_c1 := 0; var i_c2 := 0 ## canal : bas et haut du tremplin, atterrissage
var zone_tube: AABB
var hasard := RandomNumberGenerator.new()

func _init() -> void:
	kinds = ["punk", "androide", "cadre", "geisha", "flic"]; poids = [0, 0, 0, 1, 1, 1, 2, 2, 3, 3, 4]; tailles = [1.0, 1.0, 1.0, 0.95, 1.08]; fluide = ["androide"]
	musique = "musique_ville"; dossier = "ville"; teintes = ["scooter", "robot_livreur", "distributeur"]; planches = "tole"; vrac = ["gore", "cervelle", "peau", "gore"]
	rayures = {"echoppe_ramen": ["tissu_r", "panneau"], "echoppe_organes": ["tissu_n", "acier"], "echoppe_bras": ["tissu_n", "panneau"], "echoppe_cerveaux": ["tissu_r", "acier"]}
	eclats = ["DÉSINSTALLÉ", "MIS À JOUR", "RECYCLÉ", "FORMATÉ", "ÉCRASÉ", "EN PIXELS", "SERVI TIÈDE", "ÉPARPILLÉ", "COMPRESSÉ"]
	mots = {"APOCALYPSE FORAINE": "APOCALYPSE URBAINE", "BOMBE À CLOWNS": "BOMBE À IMPULSION", "À TRAVERS LE FEU": "À TRAVERS LE LASER", "STAND PULVÉRISÉ": "ÉCHOPPE PULVÉRISÉE", "Le parc est vide. Techniquement, c'est un nettoyage.": "La ville est vide. Les loyers vont enfin baisser."}

func props() -> Dictionary: return OBJETS
func _m(n: String) -> Dictionary: return G.model(VILLE + n + ".glb")

func build(progress: Callable) -> void:
	low = G.vr or G.cfg.qualite == 0; hasard.seed = 2099; set_physics_process(false)
	L = JSON.parse_string(FileAccess.get_file_as_string(VILLE + "layout.json"))
	H = FileAccess.get_file_as_bytes(VILLE + "height.bin").to_float32_array(); walk = FileAccess.get_file_as_bytes(VILLE + "walk.bin"); pont = FileAccess.get_file_as_bytes(VILLE + "pont.bin").to_float32_array()
	splat = G.tex("splat_ville").get_image(); if splat.is_compressed(): splat.decompress()
	for p in L.track: track.append(Vector3(p[0], p[1], p[2]))
	for i in track.size(): tdir.append((track[(i + 1) % track.size()] - track[i - 1]).normalized())
	half_width = L.half_width; i_p0 = L.pont[0]; i_p1 = L.pont[1]; i_t0 = L.tube[0]; i_t1 = L.tube[1]; i_r0 = L.reception[0]; i_r1 = L.reception[1]; i_c0 = L.saut[0]; i_c1 = L.saut[1]; i_c2 = L.saut[2]
	_sections()
	await progress.call(0.08, "On ouvre le robinet du ciel")
	_sky(); _ground(); _route(); _canal()
	await progress.call(0.22, "On empile les immeubles")
	_immeubles(); _enseignes(); _ecrans(); _toits()
	await progress.call(0.42, "On suspend l'autoroute")
	_viaduc(); _tube(); _turbos()
	await progress.call(0.56, "On affûte le boucher")
	_robot(); _tram(); _monuments()
	await progress.call(0.68, "On ouvre les échoppes")
	for o in L.objects:
		if String(o[0]).begins_with("echoppe_"): _stand(o)
		elif o[0] == "rampe_led": var X := Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), Vector3(o[1], 0, o[2])); _add(_m("rampe_led").rampe_dur[0], X); _tri(_m("rampe_led").rampe_dur[0], X); _omni(X * Vector3(0, 2.6, -3.0), NEONS[1], 2.2, 9.0)
		else: _prop(o)
	await progress.call(0.84, "On lâche les voitures volantes")
	_cables(); _lumieres(); _trafic(); _pluie(); _sons(); _fin(); _probes(); TOURNEE.ambiance(self); set_physics_process(true)

# ------------------------------------------------------------------ geometrie du circuit
func _sections() -> void:
	for i in track.size():
		var r := tdir[i].cross(Vector3.UP).normalized(); cote.append(r); dessus.append(r.cross(tdir[i]).normalized())
		var e := smoothstep(0.0, 1.0, minf((i - i_t0) / 8.0, (i_t1 - i) / 8.0)) if i > i_t0 and i < i_t1 else 0.0
		courbe.append(pow(e, 0.6) / R_TUBE); demi.append(lerpf(7.0, PI * R_TUBE, e))
	zone_tube = AABB(track[i_t0], Vector3.ZERO); for i in range(i_t0, i_t1 + 1): zone_tube = zone_tube.expand(track[i])
	zone_tube = zone_tube.grow(15.5)

## point de la section i, a metres du milieu le long de l'arc, h metres au-dessus de la surface
func _sec(i: int, a: float, h := 0.0) -> Vector3:
	var k := courbe[i]; if k < 0.0005: return track[i] + cote[i] * a + dessus[i] * h
	var r := 1.0 / k; return track[i] + cote[i] * sin(k * a) * (r - h) + dessus[i] * (r - cos(k * a) * (r - h))
func _secn(i: int, a: float) -> Vector3: var th := courbe[i] * a; return dessus[i] * cos(th) - cote[i] * sin(th)

func _pont(x: float, z: float) -> float:
	var i := int(floor(z + HALF)); var j := int(floor(x + HALF)); return pont[i * 440 + j] if i >= 0 and j >= 0 and i < 440 and j < 440 else -99.0
func height(x: float, z: float, y := 0.0) -> float: var d := _pont(x, z); return d if d > -50.0 and y > d - 2.2 else super(x, z)
func normal(x: float, z: float, y := 0.0) -> Vector3: var d := _pont(x, z); return Vector3.UP if d > -50.0 and y > d - 2.2 else super(x, z)
func surface(x: float, z: float) -> int: return mini(1, super(x, z))
func walkable(x: float, z: float, y := 0.0) -> bool:
	var i := int(floor(z + HALF)); var j := int(floor(x + HALF)); if i < 0 or j < 0 or i > 439 or j > 439: return false
	var d := pont[i * 440 + j]; return (walk[i * 440 + j] & (2 if d > -50.0 and y > d - 2.2 else 1)) != 0

## comme dans World, mais la hauteur compte : le pont passe au-dessus d'une rue du circuit
func track_index(p: Vector3, hint := -1) -> int:
	var n := track.size(); var best := 1e12; var bi := 0
	if hint >= 0:
		for k in range(-14, 26):
			var i := posmod(hint + k, n); var q := track[i] - p; q.y *= 1.5; var d := q.length_squared(); if d < best: best = d; bi = i
		if best < 1600.0: return bi
		best = 1e12
	for i in range(0, n, 2): var q := track[i] - p; q.y *= 3.0; var d := q.length_squared(); if d < best: best = d; bi = i
	return bi

func up_at(p: Vector3) -> Vector3:
	haut_angle = 0.0; if not zone_tube.has_point(p): return Vector3.UP
	var bi := -1; var bd := 1.7
	for i in range(i_t0, i_t1): var q := p - track[i]; var d := absf(q.dot(tdir[i]) - 1.0); if d < bd and q.length_squared() < 330.0: bd = d; bi = i
	if bi < 0: return Vector3.UP
	var f := clampf((p - track[bi]).dot(tdir[bi]) * 0.5, 0.0, 1.0); var k := lerpf(courbe[bi], courbe[bi + 1], f); if k < 0.002: return Vector3.UP
	var T := tdir[bi].lerp(tdir[bi + 1], f).normalized(); var R := T.cross(Vector3.UP).normalized(); var U := R.cross(T); var v := p - track[bi].lerp(track[bi + 1], f)
	var x := v.dot(R); var y := 1.0 / k - v.dot(U); var rr := sqrt(x * x + y * y); var th := atan2(x, y)
	if rr > 1.0 / k + 0.9 or rr < 0.6 or absf(th) / k > lerpf(demi[bi], demi[bi + 1], f) + 0.8: return Vector3.UP
	haut_axe = T; haut_angle = -th; return U * cos(th) - R * sin(th)

func elan(c: Car, tp: Vector3, vt: float) -> Array:
	var i := c.ti; var b := i_c1 if i >= i_c0 - 26 and i <= i_c1 + 1 else (i_p1 if i >= i_p1 - 20 and i <= i_p1 + 1 else -1)
	if b >= 0: return [track[b] + tdir[b] * 22.0 + cote[b] * clampf((c.global_position - track[b]).dot(cote[b]), -3.0, 3.0), maxf(vt, 38.0 if b == i_c1 else 31.0)]
	return [tp, vt]
func place(i: int) -> int: return i_c0 - 13 if i >= i_c0 - 1 and i <= i_c2 + 1 else (i_r0 + 2 if i >= i_p1 - 1 and i <= i_r0 + 1 else i)
func perdue(c: Car) -> bool:
	if c.global_position.y > -2.7 or c.wrecked: return false
	fx.fluide(c.global_position + Vector3.UP, Vector3.UP * 5.0, 2.0); _son1("acide", c.global_position, 3.0); c.hurt(16.0 if c == game.player else 7.0, null)
	if c == game.player and not game.over: game.msg("BAIN D'ACIDE", Color(0.45, 1.0, 0.15), true); game.shake(0.8)
	return true
func gift_pos(g: Array) -> Vector3: return Vector3(g[0], g[2], g[1])

func spots() -> Array:
	var s := []
	for i in range(i_t0 + 9, i_t1 - 8, 2): # passants antigravite, debout sur les parois du tube
		for q in [-1.0, 1.0]: var a: float = randf_range(8.6, 21.0) * q; var N := _secn(i, a); s.append([_sec(i, a), 0.0, Basis.looking_at(tdir[i].rotated(N, randf() * TAU), N)])
	for i in range(100, 152, 5): for q in [-1.0, 1.0]: s.append([track[i] + cote[i] * 8.6 * q, 3.0]) # marche de nuit
	return s

# ------------------------------------------------------------------ construction de maillages, regroupes par matiere
var _bld := {}
var _cube := BoxMesh.new()
func _st(k: String) -> SurfaceTool:
	if not _bld.has(k): var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); _bld[k] = s
	return _bld[k]
func _q(k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: ## face a b c d, dans le sens horaire vue de l'exterieur
	var s := _st(k); var n := (c - a).cross(b - a).normalized(); for p in [a, b, c, a, c, d]: s.set_normal(n); s.add_vertex(p)
func _boite(k: String, X: Transform3D, z: Vector3) -> void: _st(k).append_from(_cube, 0, X * Transform3D(Basis().scaled(z), Vector3.ZERO))
func _mur(X: Transform3D, z: Vector3) -> StaticBody3D: var s := BoxShape3D.new(); s.size = z; return _static(s, X)
func _fil(k: String, P: PackedVector3Array, N: PackedVector3Array, w: float, h: float, ferme := false) -> void: ## bande a section rectangulaire qui suit P ; N : vers l'exterieur
	var n := P.size(); var C := []
	for i in n:
		var d := (P[(i + 1) % n if ferme else mini(i + 1, n - 1)] - P[posmod(i - 1, n) if ferme else maxi(i - 1, 0)]).normalized(); var x := d.cross(N[i]).normalized() * w * 0.5
		C.append([P[i] - x, P[i] + x, P[i] + x + N[i] * h, P[i] - x + N[i] * h])
	for i in (n if ferme else n - 1):
		var A: Array = C[i]; var B: Array = C[(i + 1) % n]; for j in 4: var l := (j + 1) % 4; _q(k, A[j], A[l], B[l], B[j])
func _fin() -> void:
	for k in _bld: var s: SurfaceTool = _bld[k]; s.set_material(G.mat(k)); var m := _add(s.commit(), Transform3D()); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k.begins_with("led") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_bld.clear()
func _mm(mesh: Mesh, xs: Array, cu: Array = [], mat: Material = null, portee := 0.0) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = not cu.is_empty(); m.mesh = mesh; m.instance_count = xs.size()
	for i in xs.size(): m.set_instance_transform(i, xs[i]); if not cu.is_empty(): m.set_instance_custom_data(i, cu[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if portee > 0.0: n.visibility_range_end = portee
	add_child(n); return n

# ------------------------------------------------------------------ ciel, sol, chaussee
var ciel: ShaderMaterial
func _sky() -> void:
	super(); ciel = ShaderMaterial.new(); ciel.shader = G.shader("ciel_ville"); ciel.set_shader_parameter("noise", G.tex("noise")); env.sky.sky_material = ciel
	env.ambient_light_color = Color(0.22, 0.29, 0.47); env.ambient_light_energy = 1.35; env.tonemap_exposure = 1.18; env.adjustment_saturation = 1.12; env.glow_bloom = 0.04
	env.fog_light_color = Color(0.085, 0.060, 0.155); env.fog_density = 0.0055; env.fog_aerial_perspective = 0.35; env.fog_height = 3.0; env.fog_height_density = 0.045
	moon.light_color = Color(0.52, 0.68, 1.0); moon.light_energy = 0.42; lune_k = 0.42; moon.look_at_from_position(Vector3(0.38, 0.86, -0.34) * 50.0, Vector3.ZERO)
func _qualite() -> void:
	super(); env.volumetric_fog_density = 0.0115; env.volumetric_fog_albedo = Color(0.66, 0.74, 0.92); env.volumetric_fog_emission = Color(0.012, 0.010, 0.026); env.volumetric_fog_length = 120.0

func _sol() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = G.shader("ville_sol")
	for k in ["asphalt", "dalles", "tole"]: m.set_shader_parameter("t_" + k, G.tex(k)); m.set_shader_parameter("n_" + k, G.tex(k + "_n"))
	m.set_shader_parameter("splat", G.tex("splat_ville")); m.set_shader_parameter("noise", G.tex("noise")); return m

## ruban de la chaussee : il suit le pont et s'enroule dans le tube
func _route() -> void:
	var m := _sol(); m.set_shader_parameter("route", true); var n := track.size()
	for d in range(0, n, 44): # par troncons : la carte graphique n'affiche que l'utile
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var fin := mini(d + 44, n)
		for i in range(d, fin + 1):
			for k in 9: var a := -7.0 + k * 1.75; v.append(_sec(i % n, a, 0.012)); nn.append(_secn(i % n, a)); uv.append(Vector2(a, i * 2.0))
			if i < fin and not (i >= i_c1 and i < i_c2) and not (i >= i_p1 and i < i_r0):
				for k in 8: var q := (i - d) * 9 + k; idx.append_array([q, q + 9, q + 10, q, q + 10, q + 1])
		if idx.is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = idx
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); me.surface_set_material(0, m); _add(me, Transform3D())

func _canal() -> void:
	var c: Array = L.canal; var p := PlaneMesh.new(); p.size = Vector2(c[1] - c[0] + 1.0, c[3] - c[2] + 1.0); p.subdivide_width = 24; p.subdivide_depth = 48; var m := ShaderMaterial.new(); m.shader = G.shader("acide"); m.set_shader_parameter("noise", G.tex("noise")); p.material = m
	var mx: float = (c[0] + c[1]) * 0.5; var mz: float = (c[2] + c[3]) * 0.5; _add(p, Transform3D(Basis(), Vector3(mx, -3.2, mz)))
	# quais : bords francs, la ou le relief descend en pente
	for q in [[Vector3(c[0] - 0.9, -3.4, mz), Vector3(2.6, 6.8, c[3] - c[2])], [Vector3(c[1] + 0.9, -3.4, mz), Vector3(2.6, 6.8, c[3] - c[2])], [Vector3(mx, -3.4, c[3] + 0.9), Vector3(c[1] - c[0] + 4.4, 6.8, 2.6)]]:
		_boite("beton", Transform3D(Basis(), q[0]), q[1]); _mur(Transform3D(Basis(), q[0]), q[1])
	for x in [c[0] + 0.42, c[1] - 0.42]: _boite("led_v", Transform3D(Basis(), Vector3(x, -0.25, mz)), Vector3(0.06, 0.10, c[3] - c[2])); _boite("led_v", Transform3D(Basis(), Vector3(x, -2.6, mz)), Vector3(0.06, 0.06, c[3] - c[2]))
	_boite("led_v", Transform3D(Basis(), Vector3(mx, -0.25, c[3] - 0.42)), Vector3(c[1] - c[0], 0.10, 0.06))
	for z in [-138.0, -157.0, -176.0]: _omni(Vector3(mx, -1.2, z), Color(0.25, 1.0, 0.12), 5.0, 22.0, self, 1)

# ------------------------------------------------------------------ immeubles, enseignes, ecrans
func _facade(b: Array) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(b[2])), Vector3(b[0], 0, b[1])) ## la facade sur rue est du cote -z
func _immeubles() -> void:
	var xs := []; var cu := []; var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; var pm := PhysicsMaterial.new(); pm.friction = 0.3; pm.bounce = 0.1; body.physics_material_override = pm; add_child(body)
	for b in L.immeubles:
		var X := _facade(b); xs.append(X * Transform3D(Basis().scaled(Vector3(b[3], b[5], b[4])), Vector3.ZERO)); cu.append(Color(b[6], b[7], b[8], 0.0))
		var s := BoxShape3D.new(); s.size = Vector3(b[3], b[5], b[4]); var c := CollisionShape3D.new(); c.shape = s; c.transform = X * Transform3D(Basis(), Vector3(0, b[5] * 0.5, 0)); body.add_child(c)
	for b in L.lointain: xs.append(_facade(b) * Transform3D(Basis().scaled(Vector3(b[3], b[5], b[4])), Vector3.ZERO)); cu.append(Color(b[6], b[7], 0.0, 1.0))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.append_from(_cube, 0, Transform3D(Basis(), Vector3(0, 0.5, 0))); var m := ShaderMaterial.new(); m.shader = G.shader("immeuble")
	for k in ["noise", "vitrines", "pubs"]: m.set_shader_parameter(k, G.tex(k))
	_mm(st.commit(), xs, cu, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _enseignes() -> void:
	var V := []; var Vc := []; var Hz := []; var Hc := []
	for b in L.immeubles:
		if b[8] < 0.5: continue
		var X := _facade(b); var w: float = b[3]; var h: float = b[5]; var d: float = -b[4] * 0.5; var n := maxi(1, int(w / 5.0)); var sw := w / n
		for k in n: # au-dessus des boutiques
			if hasard.randf() < 0.72: var l := minf(sw - 0.6, 4.3); Hz.append(X * Transform3D(Basis().scaled(Vector3(l, l * 0.25, 0.26)), Vector3((k + 0.5) * sw - w * 0.5, 4.16, d - 0.14))); Hc.append(Color(hasard.randi() % 32, hasard.randf(), 0, 0))
		for k in 2 + int(h > 26.0): # drapeaux perpendiculaires a la facade
			if hasard.randf() > 0.80 or h < 13.0: continue
			var z := hasard.randf_range(1.0, 1.7); var hy := 4.0 * z; var y := hasard.randf_range(5.4 + hy * 0.5, maxf(5.6 + hy * 0.5, minf(h - 2.0, 24.0) - hy * 0.5)); var s := -1.0 if k % 2 else 1.0
			V.append(X * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis().scaled(Vector3(z, hy, 0.24)), Vector3(s * (w * 0.5 - 0.35 - (2.6 if k == 2 else 0.0)), y, d - 0.18 - z * 0.5))); Vc.append(Color(hasard.randi() % 16, hasard.randf(), 0, 0))
	for q in [[V, Vc, "enseignes_v", Vector2(16, 1)], [Hz, Hc, "enseignes_h", Vector2(2, 16)]]:
		var m := ShaderMaterial.new(); m.shader = G.shader("enseigne"); m.set_shader_parameter("atlas", G.tex(q[2])); m.set_shader_parameter("grille", q[3]); _mm(_cube, q[0], q[1], m)

## ecrans geants, sur les facades que l'on a le mieux en face en roulant
func _ecrans() -> void:
	var C := []; var n := track.size()
	for b in L.immeubles:
		if b[8] < 0.5 or b[5] < 21.0 or b[3] < 9.5: continue
		var X := _facade(b); var p := X * Vector3(0, 0, -b[4] * 0.5); var f := -X.basis.z; var i := track_index(p); if Vector2(track[i].x - p.x, track[i].z - p.z).length() > 14.5: continue
		var sc := 0.0
		for k in range(8, 44, 6): var q := track[(i - k + n) % n]; var v := p - q; v.y = 0.0; var l := v.length(); v /= l; sc += maxf(0.0, v.dot(tdir[(i - k + n) % n]) - 0.80) * maxf(0.0, -v.dot(f)) * minf(1.0, 40.0 / l)
		C.append([sc, b, p, X])
	C.sort_custom(func(x, y): return x[0] > y[0]); var pris := []; var m := ShaderMaterial.new(); m.shader = G.shader("ecran"); m.set_shader_parameter("atlas", G.tex("pubs")); m.set_shader_parameter("noise", G.tex("noise"))
	for c in C:
		if pris.size() >= 15: break
		if pris.any(func(q): return q.distance_to(c[2]) < 46.0): continue
		pris.append(c[2]); var b: Array = c[1]; var X: Transform3D = c[3]; var w := minf(b[3] - 1.4, 9.0); var h := minf(w * 1.5, b[5] - 8.0); w = h / 1.5; var o := Vector3(0, 6.4 + h * 0.5, -b[4] * 0.5 - 0.62)
		var q := QuadMesh.new(); q.size = Vector2(w, h); q.material = m; var mi := _add(q, X * Transform3D(Basis(Vector3.UP, PI), o)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_instance_shader_parameter("graine", hasard.randf()); mi.set_instance_shader_parameter("taille", w)
		_boite("plast", X * Transform3D(Basis(), o + Vector3(0, 0, 0.27)), Vector3(w + 0.5, h + 0.5, 0.5)); var co: String = ["led_c", "led_m"][pris.size() % 2]
		for s in [-1.0, 1.0]: _boite(co, X * Transform3D(Basis(), o + Vector3(s * (w * 0.5 + 0.2), 0, 0.0)), Vector3(0.08, h + 0.4, 0.10)); _boite(co, X * Transform3D(Basis(), o + Vector3(0, s * (h * 0.5 + 0.2), 0.0)), Vector3(w + 0.4, 0.08, 0.10))
		_omni(X * (o + Vector3(0, -h * 0.3, -5.0)), [Color(1.0, 0.35, 0.65), Color(0.45, 0.75, 1.0), Color(1.0, 0.7, 0.45)][pris.size() % 3], 4.0, 21.0, self, 1)

## climatiseurs, citernes, antennes
func _toits() -> void:
	var A := []; var C := []; var T := []
	for b in L.immeubles:
		var X := _facade(b); var w: float = b[3]; var h: float = b[5]; var d: float = b[4]
		if b[8] > 0.5: for k in int(w / 3.0): if hasard.randf() < 0.55: A.append(X * Transform3D(Basis(), Vector3(hasard.randf_range(-0.42, 0.42) * w, 4.7 + 3.2 * hasard.randi_range(1, 4) + 0.25, -d * 0.5)))
		if hasard.randf() < 0.30: C.append(X * Transform3D(Basis(), Vector3(hasard.randf_range(-0.3, 0.3) * w, h, hasard.randf_range(-0.3, 0.3) * d)))
		if hasard.randf() < 0.34 and h > 24.0: T.append(X * Transform3D(Basis(Vector3.UP, hasard.randf() * TAU), Vector3(hasard.randf_range(-0.3, 0.3) * w, h, hasard.randf_range(-0.3, 0.3) * d)))
	_mm(_m("clim").clim[0], A, [], null, 110.0); _mm(_m("citerne").citerne[0], C, [], null, 240.0); _mm(_m("antenne").antenne[0], T, [], null, 300.0)

# ------------------------------------------------------------------ pont suspendu et tube
## tablier entre les points a et b ; ea, eb : le parapet s'eleve sur ce nombre de points a chaque bout ; plein : massif jusqu'au sol
func _tablier(a: int, b: int, plein: bool, ea: float, eb: float) -> void:
	var F := PackedVector3Array(); var C := []; var P := [PackedVector3Array(), PackedVector3Array()]; var U := PackedVector3Array()
	for i in range(a, b + 1):
		var h := 0.9 * clampf(minf((i - a) / ea if ea > 0.0 else 1.0, (b - i) / eb if eb > 0.0 else 1.0), 0.0, 1.0); var bas := -0.1 if plein or track[i].y < 2.6 else track[i].y - 0.8; var s := []
		for q in [[-BORD, -1.0], [-BORD, h], [-7.0, h], [-7.0, 0.0], [7.0, 0.0], [7.0, h], [BORD, h], [BORD, -1.0]]:
			var p := _sec(i, q[0], maxf(q[1], 0.0)); if q[1] < 0.0: p.y = bas
			s.append(p)
		C.append(s); U.append(dessus[i]); P[0].append(_sec(i, -7.17, h)); P[1].append(_sec(i, 7.17, h))
	for i in C.size() - 1:
		for k in 8:
			var l := (k + 1) % 8; var A: Array = C[i]; var B: Array = C[i + 1]; F.append_array([A[k], B[k], B[l], A[k], B[l], A[l]])
			if k != 3: _q("acier" if k == 1 or k == 5 else "beton", A[k], B[k], B[l], A[l])
	for e in [0, C.size() - 1]: # bouts du tablier, visibles des deux cotes
		var s: Array = C[e]; var hg: Vector3 = _sec(a + e, -BORD); var hd: Vector3 = _sec(a + e, BORD)
		for t_ in [[s[0], hg, hd, s[7]], [hg, s[1], s[2], s[3]], [s[4], s[5], s[6], hd]]: _q("danger", t_[0], t_[1], t_[2], t_[3]); _q("danger", t_[3], t_[2], t_[1], t_[0]); F.append_array([t_[0], t_[1], t_[2], t_[0], t_[2], t_[3]])
	_fil("led_c", P[0], U, 0.12, 0.05); _fil("led_m", P[1], U, 0.12, 0.05); _faces(F)
func _faces(F: PackedVector3Array) -> void: var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(F); _static(s, Transform3D())

func _viaduc() -> void:
	_tablier(i_p0, i_t0, false, 6.0, 0.0); _tablier(i_t1, i_p1, false, 0.0, 0.0); _tablier(i_r0, i_r1, true, 0.0, 4.0); _tablier(i_c0, i_c1, true, 3.0, 0.0)
	for f in L.piliers:
		var i := int(f); var tb := i >= i_t0 and i <= i_t1; var y := track[i].y - (0.5 if tb else 0.8); var B := Basis(cote[i] * Vector3(1, 0, 1), Vector3.UP, (-tdir[i] * Vector3(1, 0, 1)).normalized()).orthonormalized(); var o := Vector3(track[i].x, 0, track[i].z)
		_boite("beton", Transform3D(B, o + Vector3(0, y * 0.5, 0)), Vector3(2.6, y, 1.3)); _boite("beton", Transform3D(B, o + Vector3(0, y - 0.45, 0)), Vector3(9.5, 0.9, 1.9)); _boite("acier", Transform3D(B, o + Vector3(0, 0.35, 0)), Vector3(3.1, 0.7, 1.8)); _mur(Transform3D(B, o + Vector3(0, y * 0.5, 0)), Vector3(2.8, y, 1.5))
		for s in [-1.0, 1.0]: _boite("led_u", Transform3D(B, o + B * Vector3(0, y * 0.5 + 0.2, s * 0.67)), Vector3(0.12, y - 2.0, 0.06))
		_omni(o + Vector3(0, 2.6, 0) + tdir[i] * 2.4, NEONS[3], 3.0, 13.0)
	for i in range(i_p0 + 14, i_p1, 14): if i < i_t0 or i > i_t1: _omni(_sec(i, 0.0, 4.4), NEONS[(i / 14) % 2], 3.0, 15.0)
	for i in [i_p1 + 1, i_c1 + 1]: _omni(_sec(i - 1, 0.0, 3.4), NEONS[2], 3.2, 14.0)

func _tube() -> void:
	var F := PackedVector3Array(); var m := ShaderMaterial.new(); m.shader = G.shader("verre_tube"); m.set_shader_parameter("noise", G.tex("noise")); var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var K := 44
	for i in range(i_t0, i_t1):
		for k in K:
			var f0 := k * 2.0 / K - 1.0; var f1 := (k + 1) * 2.0 / K - 1.0; var a := _sec(i, f0 * demi[i]); var c := _sec(i + 1, f1 * demi[i + 1]); F.append_array([a, _sec(i + 1, f0 * demi[i + 1]), c, a, c, _sec(i, f1 * demi[i])])
	_faces(F)
	for s in [-1.0, 1.0]:
		var o := v.size()
		for i in range(i_t0, i_t1 + 1):
			for k in 11: var a: float = s * lerpf(7.0, demi[i], k / 10.0); v.append(_sec(i, a)); nn.append(_secn(i, a)); uv.append(Vector2(a, i * 2.0))
			if i < i_t1: for k in 10: var q := o + (i - i_t0) * 11 + k; idx.append_array([q, q + 11, q + 12, q, q + 12, q + 1])
		# coque sous la chaussee
		for i in range(i_t0, i_t1): _q("acier", _sec(i, s * 7.05), _sec(i + 1, s * 7.05), _sec(i + 1, s * 7.05, -0.5), _sec(i, s * 7.05, -0.5)); _q("acier", _sec(i, s * 7.05, -0.5), _sec(i + 1, s * 7.05, -0.5), _sec(i + 1, s * 7.05), _sec(i, s * 7.05))
	for i in range(i_t0, i_t1): for k in 6: var a := -7.05 + k * 2.35; _q("acier", _sec(i, a, -0.5), _sec(i, a + 2.35, -0.5), _sec(i + 1, a + 2.35, -0.5), _sec(i + 1, a, -0.5))
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = idx; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); me.surface_set_material(0, m); _add(me, Transform3D()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(i_t0 + 1, i_t1, 3): # anneaux de lumiere
		var P := PackedVector3Array(); var N := PackedVector3Array(); var plein := demi[i] > PI * R_TUBE - 0.01; var nb := 40 if plein else 41
		for k in nb: var a := lerpf(-demi[i], demi[i], k / 40.0); P.append(_sec(i, a, -0.03)); N.append(-_secn(i, a))
		_fil(["led_c", "led_m", "led_u"][(i / 3) % 3], P, N, 0.34, 0.16, plein); _fil("acier", P, N, 0.62, 0.10, plein)
		if (i / 3) % 2 == 0: _omni(_sec(i, 0.0, 5.0), NEONS[[0, 1, 3][(i / 3) % 3]], 4.2, 15.0, self, 1)
	for a in [-14.0, 14.0]: # lignes tout du long
		var P := PackedVector3Array(); var N := PackedVector3Array(); for i in range(i_t0, i_t1 + 1): if demi[i] > 14.2: P.append(_sec(i, a, -0.02)); N.append(-_secn(i, a))
		_fil("led_b", P, N, 0.10, 0.06)

var turbos := []
func _turbos() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(4.4, 6.5)
	for q in L.turbo:
		var i := int(q[0]); var m := ShaderMaterial.new(); m.shader = G.shader("turbo"); m.set_shader_parameter("couleur", Color(1.0, 0.45, 0.04)); var X := Transform3D(Basis(cote[i], dessus[i], -tdir[i]), _sec(i, q[1], 0.045)); var mi := _add(p, X); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		turbos.append(X); _omni(_sec(i, q[1], 1.6), NEONS[2], 2.6, 9.0)

# ------------------------------------------------------------------ robot boucher
var rob := {}
func _robot() -> void:
	var M := _m("robot_boucher"); var n := Node3D.new(); n.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(L.robot[0], 0, L.robot[1])); add_child(n); var z := Transform3D(Basis().scaled(Vector3.ONE * 0.72), Vector3.ZERO); _add(M.jambes[0], z, n)
	var torse := Node3D.new(); torse.position = Vector3(0, 16.4 * 0.72, 0); n.add_child(torse); _add(M.torse[0], z, torse); var bras := Node3D.new(); bras.position = Vector3(0, 4.1 * 0.72, 5.3 * 0.72); torse.add_child(bras); _add(M.hachoir[0], Transform3D(Basis().scaled(Vector3.ONE * 1.05), Vector3.ZERO), bras)
	for s in [-1.0, 1.0]: _mur(Transform3D(Basis(), Vector3(L.robot[0], 4.0, L.robot[1] + s * 10.6)), Vector3(3.6, 8.0, 3.4))
	# zone de frappe peinte en rouge au sol
	var p := PlaneMesh.new(); p.size = Vector2(4.6, 9.5); var m := ShaderMaterial.new(); m.shader = G.shader("turbo"); m.set_shader_parameter("couleur", Color(1.0, 0.0, 0.0)); var mi := _add(p, Transform3D()); mi.material_override = m; mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var l := _omni(Vector3(L.robot[0] - 12.0, 5.0, L.robot[1]), Color(1.0, 0.04, 0.02), 0.0, 22.0, self, 1); _omni(Vector3(L.robot[0] - 9.0, 13.0, L.robot[1]), Color(1.0, 0.72, 0.50), 13.0, 30.0, self, 1); _omni(Vector3(L.robot[0] + 9.0, 12.0, L.robot[1]), NEONS[0], 8.0, 26.0, self, 1); _omni(Vector3(L.robot[0] - 15.0, 20.0, L.robot[1] + 9.0), NEONS[1], 9.0, 26.0, self, 1)
	rob = {"n": n, "torse": torse, "bras": bras, "cible": mi, "gyro": l, "t": 0.0, "yaw": 0.0, "but": 0.0, "lat": 0.0, "fait": false, "sirene": false}
	_boite("plast", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(L.robot[0] - 2.7, 8.4, L.robot[1])), Vector3(11.0, 1.7, 0.3)); _add(text("DÉCOUPE GRATUITE", 1.15, G.neon(Color(1.0, 0.05, 0.03), 5.0, 0.0, 0.0), 0.10, G.f_neo), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(L.robot[0] - 2.92, 8.4, L.robot[1])))

const HACHE := Vector2(13.07, 0.2966) ## point d'impact vu du robot : distance et angle, bras dans l'axe
func _robot_vit(dt: float) -> void:
	var r := rob; var a: float = r.t; r.t += dt; var o := Vector3(L.robot[0], 0, L.robot[1])
	if a < 2.1: # vise une voiture qui arrive, sinon une voie au hasard
		if a == 0.0: r.lat = randf_range(-4.2, 4.2)
		for c in game.cars if game else []: var q: Vector3 = c.global_position - o; var v: Vector3 = c.linear_velocity; if q.x < -20.0 and q.x > -110.0 and absf(q.z) < 9.0 and v.x > 8.0 and absf((-12.5 - q.x) / v.x - (3.5 - a)) < 1.3: r.lat = clampf(q.z + v.z * 0.4, -5.0, 5.0); break
	var but := HACHE.y - asin(clampf(-r.lat / HACHE.x, -1.0, 1.0)); r.yaw = lerpf(r.yaw, but, 1.0 - exp(-dt * (3.2 if a < 2.9 else 0.0))); var pitch := 0.62
	if a < 2.3: pitch = 0.62 + 0.05 * sin(t * 1.7)
	elif a < 3.45: pitch = lerpf(0.62, 0.86, smoothstep(2.3, 3.3, a))
	elif a < 3.66: pitch = lerpf(0.86, -0.384, pow((a - 3.45) / 0.21, 2.0))
	elif a < 4.35: pitch = -0.384
	elif a < 5.5: pitch = lerpf(-0.384, 0.62, smoothstep(4.35, 5.5, a))
	r.torse.rotation = Vector3(0, r.yaw, -0.10 * smoothstep(0.0, -0.384, pitch)); r.bras.rotation = Vector3(0, 0, pitch)
	var dir := Vector3(-cos(r.yaw), 0, sin(r.yaw)); var C := o + dir * 12.5 * 1.0 + dir.cross(Vector3.UP) * 3.82; C.y = 0.0 # l'epaule est decalee de 3,82 m
	var alerte := a > 2.3 and a < 3.66; r.cible.visible = alerte; r.gyro.light_energy = (5.0 + 5.0 * sin(t * 22.0)) if alerte else 0.0
	if alerte: r.cible.transform = Transform3D(Basis.looking_at(dir), C + Vector3(0, 0.05, 0))
	if alerte and not r.sirene: r.sirene = true; _son1("sirene", o + Vector3(-6, 9, 0), 4.0)
	if a >= 3.66 and not r.fait: r.fait = true; _couperet(C, dir)
	if a >= 5.5: r.t = 0.0; r.fait = false; r.sirene = false

func _couperet(C: Vector3, dir: Vector3) -> void:
	_son1("couperet", C, 9.0); fx.sparks(C + Vector3.UP * 0.2, Vector3.UP * 5.0, 90); fx.smoke(C, Vector3.UP, 12); fx.flash(C + Vector3.UP, Color(1.0, 0.7, 0.4), 12.0, 16.0, 0.25); fx.decal("scorch", C, Vector3.UP, 5.0)
	if not game: return
	var e := dir.cross(Vector3.UP); game.crowd.blast(C, 3.4, null)
	for c in game.cars:
		var q: Vector3 = c.global_position - C; var l := absf(q.dot(dir)); var w := absf(q.dot(e)); var pl: bool = c == game.player
		if l < 5.4 and w < 1.0 + c.half.x and q.y < 3.0:
			c.linear_velocity = Vector3(c.linear_velocity.x * 0.12, -3.0, c.linear_velocity.z * 0.12); var d: float = 58.0 / c.armor * (0.05 if c.tank > 0.0 else 1.0); for k in 3: c.dent(Vector3(randf_range(-0.5, 0.5), c.half.y * 1.9, randf_range(-1.0, 1.0)), Vector3(0, -1, 0), 14.0)
			c.casse.dv_mort = 20.0; c.casse.use("chassis", d * c.fragile.get("chassis", 1.0)); c.hurt(d * 0.45, null) # le chassis encaisse : une voiture deja pliee finit en deux morceaux
			fx.sparks(c.global_position + Vector3.UP, Vector3.UP * 4.0, 60); if pl: game.msg("COUPÉ EN TRANCHES", Color(1.0, 0.12, 0.05), true); game.shake(1.3)
		elif q.length() < 11.0:
			c.apply_central_impulse((q.normalized() + Vector3.UP * 0.9) * c.mass * 4.0 * (1.0 - q.length() / 11.0)); if pl and c.speed > 9.0 and game.running: game.award("ESQUIVE DU BOUCHER", 600, 5.0, Color(0.4, 1.0, 1.0))
	for k in [_cell(C), _cell(C + dir * 4.0), _cell(C - dir * 4.0)]: for q in cells.get(k, []).duplicate(): if is_instance_valid(q) and not q.awake and q.global_position.distance_to(C) < 7.0: q.wake((q.global_position - C).normalized() * 14.0 + Vector3.UP * 12.0, null)
	if game.player: game.shake(clampf(1.1 - game.player.global_position.distance_to(C) / 60.0, 0.0, 0.8))

# ------------------------------------------------------------------ tram
var tram: AnimatableBody3D
var tram_t := 0.0
var tram_feux: Array = []
var tram_son: AudioStreamPlayer3D
func _tram() -> void:
	var x: float = L.tram[0]; var z0: float = L.tram[1]; var z1: float = L.tram[2]
	for s in [-0.72, 0.72]: _boite("acier", Transform3D(Basis(), Vector3(x + s, 0.012, (z0 + z1) * 0.5)), Vector3(0.09, 0.05, z1 - z0 + 12.0))
	_add(_m("portail").portail[0], Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, -101.75))); _add(_m("portail").portail[0], Transform3D(Basis(), Vector3(x, 0, 33.75)))
	tram = AnimatableBody3D.new(); tram.sync_to_physics = false; tram.collision_layer = 1; tram.collision_mask = 0; tram.position = Vector3(x, 0, -110.8); add_child(tram); _add(_m("tram").tram[0], Transform3D(), tram); var c := CollisionShape3D.new(); var s2 := BoxShape3D.new(); s2.size = Vector3(2.7, 3.1, 17.4); c.shape = s2; c.position.y = 1.75; tram.add_child(c)
	for s in [-1.0, 1.0]: var l := SpotLight3D.new(); l.position = Vector3(0, 1.4, s * 8.6); l.rotation.y = PI if s > 0 else 0.0; l.light_color = Color(0.85, 0.94, 1.0); l.light_energy = 6.0; l.spot_range = 34.0; l.spot_angle = 30.0; tram.add_child(l)
	_omni(Vector3(0, 2.0, 0), NEONS[1], 3.0, 9.0, tram)
	var bi := track_index(Vector3(x, 0, -32.0)); var z := track[bi].z; var bo := SphereMesh.new(); bo.radius = 0.13; bo.height = 0.26; bo.material = G.mat("led_r")
	for q in [[-3.4, -9.2, 0.0], [3.4, 9.2, PI], [-3.4, 9.2, -PI * 0.5], [3.4, -9.2, PI * 0.5]]:
		var X := Transform3D(Basis(Vector3.UP, q[2]), Vector3(x + q[0], 0, z + q[1])); _add(_m("signal_tram").signal_tram[0], X)
		for s in [-0.27, 0.27]: for f in [-0.08, 0.08]: var b := _add(bo, X * Transform3D(Basis(), Vector3(s, 2.05, f))); b.visible = false; tram_feux.append([b, s > 0.0])

func _tram_vit(dt: float) -> void:
	tram_t += dt; var per := 15.0; var k := int(tram_t / per); var u := fmod(tram_t, per); var f := clampf((u - 4.6) / 9.8, 0.0, 1.0); var v := 153.6 / 9.8 if f > 0.0 and f < 1.0 else 0.0; var sens := 1.0 if k % 2 == 0 else -1.0
	var z := lerpf(-110.8, 42.8, f if sens > 0.0 else 1.0 - f); var p := tram.position; tram.position.z = z; if absf(p.z - z) > 30.0: tram.reset_physics_interpolation()
	var on := u > 4.0 and u < 13.6; for b in tram_feux: b[0].visible = on and (int(t * 3.4) % 2 == 0) == b[1]
	if on and u - dt <= 4.0: _son1("cloche", Vector3(L.tram[0], 3, -32), 4.0)
	if tram_son: tram_son.volume_db = -2.0 if v > 0.0 else -60.0
	if v > 0.0 and game and game.crowd and game.crowd.active: # il ne freine pour personne
		var cr: Crowd = game.crowd; var av := z + sens * 8.0
		for i in cr.active: if cr.alive[i] == 1 and absf(cr.px[i] - p.x) < 1.6 and absf(cr.pz[i] - av) < 1.6 and cr.py[i] < 2.0: cr.kill(i, null, Vector3(0, 2.0, sens * v), Vector3(0, 0, -2.0), "TRAM")

# ------------------------------------------------------------------ arche, anneau laser, hologrammes, drones
func _holo(me: Mesh, X: Transform3D, c1: Color, c2: Color, f: float, corps := false, nage := 0.0, parent: Node = self) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = G.shader("holo"); m.set_shader_parameter("corps", corps); m.set_shader_parameter("teinte1", c1); m.set_shader_parameter("teinte2", c2); m.set_shader_parameter("force", f); m.set_shader_parameter("nage", nage)
	var mi := _add(me, X, parent); mi.material_override = m; mi.layers = 2; mi.extra_cull_margin = 8.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return mi

func _monuments() -> void:
	var X := Transform3D(Basis.looking_at(tdir[0]), track[0]); _add(_m("arche_ville").arche[0], X); var tx := text("NÉO-BOUCHERIE", 1.75, G.neon(Color(1.0, 0.04, 0.30), 5.5, 0.0, 0.0), 0.12, G.f_neo); var k := minf(1.0, 12.4 / tx.get_aabb().size.x)
	for s in [-1.0, 1.0]: _mur(X * Transform3D(Basis(), Vector3(s * 9.4, 6, 0)), Vector3(2.2, 12, 2.2)); _omni(X * Vector3(s * 7.4, 6.5, 0), NEONS[0 if s < 0 else 1], 4.0, 17.0); _add(tx, X * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI).scaled(Vector3(k, k, 1.0)), Vector3(0, 7.95, s * 0.26)))
	var A := Transform3D(Basis(), Vector3(L.anneau[0], 4.75, L.anneau[1])); _add(_m("anneau").anneau[0], A); ring_pos = A.origin; ring_dir = Vector3(0, 0, -1); _omni(ring_pos, NEONS[1], 5.0, 16.0, self, 1)
	for s in [-1.0, 1.0]: _boite("acier", Transform3D(Basis(), Vector3(A.origin.x + s * 4.95, 2.3, A.origin.z)), Vector3(0.35, 4.6, 0.35)); _mur(Transform3D(Basis(), Vector3(A.origin.x + s * 4.95, 3.0, A.origin.z)), Vector3(0.45, 6.0, 0.45))
	# danseuse geante, debout dans la rue : on lui roule entre les jambes
	var D: String = kinds[3]; var M := G.model("res://assets/peds/%s.glb" % D, false); _holo(M[D][0], Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * 9.5), Vector3(-72, 0.1, 150)), Color(0.05, 0.75, 1.0), Color(1.0, 0.05, 0.55), 1.1, true); _omni(Vector3(-70, 8, 150), Color(0.7, 0.35, 1.0), 5.0, 26.0, self, 1)
	for s in [-1.0, 1.0]: _boite("plast", Transform3D(Basis(), Vector3(-72, 0.25, 150 + s * 8.6)), Vector3(3.0, 0.5, 1.2)); _boite("led_c", Transform3D(Basis(), Vector3(-72, 0.52, 150 + s * 8.6)), Vector3(2.6, 0.06, 0.8))
	# carpes au-dessus du marche de nuit
	for q in [[Vector3(-160, 15, 86), 8.5, 0.22, 2.2, 0], [Vector3(-160, 19, 34), 9.0, -0.18, 2.6, 1], [Vector3(-60, 14, 70), 8.0, 0.25, 1.7, 2]]:
		var pv := Node3D.new(); pv.position = q[0]; add_child(pv); _spin(pv, Vector3.UP, q[2])
		for j in 2: var a := j * PI; _holo(_m("koi").koi[0], Transform3D(Basis(Vector3.UP, a + (0.0 if q[2] > 0 else PI)).scaled(Vector3.ONE * q[3]), Vector3(cos(a), sin(j * 2.0) * 0.4, -sin(a)) * q[1]), [Color(1.0, 0.35, 0.05), Color(0.05, 0.75, 1.0), Color(1.0, 0.1, 0.5)][(q[4] + j) % 3], Color(1.0, 0.85, 0.5), 1.3, false, 1.0, pv)
	var ic := i_t0 - 9; _holo(_m("crane").crane[0], Transform3D(Basis.looking_at(tdir[ic]).scaled(Vector3.ONE * 4.2), _sec(ic, 0.0, 13.5)), Color(0.10, 1.0, 0.45), Color(0.05, 0.6, 1.0), 1.5)
	for q in [[-20, 143, 0], [-108, 140, 1], [-160, 60, 2], [-90, -29, 3], [40, -31, 4], [140, -58, 5], [120, -150, 6], [-10, 74, 7]]: # drones de la police
		var pv := Node3D.new(); pv.position = Vector3(q[0], 7.0 + (q[2] % 3) * 1.3, q[1]); add_child(pv); _spin(pv, Vector3.UP, 0.5 if q[2] % 2 else -0.45); _add(_m("drone").drone[0], Transform3D(Basis(Vector3.UP, 0.0 if q[2] % 2 else PI), Vector3(3.5 + q[2] % 3, 0, 0)), pv, 160.0)

func _stand(o: Array) -> void:
	var p := Vector3(o[1], 0, o[2]); var X := Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), p); var E: Array = ECHOPPES[o[0]]; var n := Node3D.new(); n.transform = X; add_child(n); _add(_m(o[0]).stand_dur[0], Transform3D(), n, 230.0)
	var tx := text(E[0], 0.62, G.neon(E[1], 4.2, 0.0, 0.10), 0.04, G.f_neo); var k := minf(1.0, 4.4 / tx.get_aabb().size.x); _add(tx, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(k, k, 1.0)), Vector3(0, 3.25, -1.65)), n, 130.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := _mur(X * Transform3D(Basis(), Vector3(0, 1.8, 0)), Vector3(5.4, 3.6, 3.1)); var l := _omni(Vector3(0, 2.3, -1.5), E[1], 3.0, 9.0, n); l.distance_fade_begin = 45.0 if low else 75.0; _ombre(l); var d := {"pos": p, "x": X, "node": n, "body": b, "light": l, "kind": o[0], "alive": true}; stands.append(d); b.set_meta("stand", d)

# ------------------------------------------------------------------ cables, lanternes, lumieres
func _cables() -> void:
	var La := []
	var sus := func(a: Vector3, b: Vector3, fl: float, lan: int) -> void:
		var P := PackedVector3Array(); var N := PackedVector3Array(); for k in 11: var f := k / 10.0; P.append(a.lerp(b, f) - Vector3(0, 4.0 * f * (1.0 - f) * fl, 0)); N.append(Vector3.UP)
		_fil("plast", P, N, 0.05, 0.05); for k in lan: var f := (k + 1.0) / (lan + 1.0); La.append(Transform3D(Basis(Vector3.UP, hasard.randf() * TAU).scaled(Vector3.ONE * 1.25), a.lerp(b, f) - Vector3(0, 4.0 * f * (1.0 - f) * fl + 0.75, 0)))
	for i in range(3, track.size(), 7):
		if L.sol[i] < 0.5 or (i > i_c0 - 6 and i < i_c2 + 4) or _pont(track[i].x, track[i].z) > 1.0: continue
		var mk := absf(track[i].x + 156.0) < 17.0 and track[i].z > 4.0 and track[i].z < 126.0; var y := 8.2 if mk else hasard.randf_range(9.0, 17.0)
		sus.call(track[i] + cote[i] * -12.6 + Vector3(0, y, 0), track[(i + 2) % track.size()] + cote[i] * 12.6 + Vector3(0, y + hasard.randf_range(-1.0, 1.0), 0), 1.1 if mk else hasard.randf_range(0.8, 2.2), 7 if mk else 0)
		if mk: _omni(track[i] + Vector3(0, 6.0, 0), Color(1.0, 0.40, 0.12), 3.2, 14.0)
	for a in L.alleys:
		var A := Vector3(a[0], 0, a[1]); var B := Vector3(a[2], 0, a[3]); var l := A.distance_to(B); var d := (B - A) / l; var c := d.cross(Vector3.UP); var k := 0
		for q in range(9, int(l) - 6, 13): var o := A + d * q; sus.call(o - c * (a[4] + 0.6) + Vector3(0, 6.6, 0), o + c * (a[4] + 0.6) + Vector3(0, 6.8, 0), 0.7, 4); k += 1; if k % 2: _omni(o + Vector3(0, 4.8, 0), Color(1.0, 0.42, 0.14), 2.6, 11.0)
	_mm(_m("lanterne").lanterne[0], La, [], null, 170.0)

func _lampe(b: Prop) -> OmniLight3D: return _omni(Vector3(0, 4.75, -1.3), [Color(0.50, 0.75, 1.0), Color(1.0, 0.52, 0.72), Color(1.0, 0.66, 0.42)][lamps.size() % 3], 8.0, 17.0, b)
## lueur des boutiques sur le trottoir
func _lumieres() -> void:
	var pris := []; var pas := 21.0 if low else 13.0
	for b in L.immeubles:
		if b[8] < 0.5: continue
		var p := _facade(b) * Vector3(0, 2.7, -b[4] * 0.5 - 1.7); if pris.any(func(q): return q.distance_to(p) < pas): continue
		pris.append(p); _omni(p, NEONS[int(b[7] * 60.0) % 6], 4.6, 12.5)

# ------------------------------------------------------------------ voitures volantes, pluie, orage, sons
func _trafic() -> void:
	var xs := [[], [], []]; var cu := [[], [], []]; var F := [[Vector3(120, 21, 151), PI * 0.5, 300.0, 9, 21.0], [Vector3(-180, 27, 147), -PI * 0.5, 300.0, 8, 24.0], [Vector3(-190, 28, -31), -PI * 0.5, 380.0, 11, 25.0], [Vector3(190, 34, -35), PI * 0.5, 380.0, 10, 22.0], [Vector3(-157, 21, 180), 0.0, 260.0, 8, 19.0], [Vector3(152, 24, -190), PI, 240.0, 7, 22.0]]
	for k in 7: var a := k * 0.9 + 0.3; var o := Vector3(cos(a * 2.3) * 90.0, 58.0 + k * 7.0, sin(a * 1.7) * 90.0); F.append([o + Vector3(sin(a), 0, cos(a)) * 420.0, a, 840.0, 15, 27.0 + k * 2.0])
	for f in F:
		for k in f[3]: var j := hasard.randi() % 3; xs[j].append(Transform3D(Basis(Vector3.UP, f[1]), f[0] + Basis(Vector3.UP, f[1]) * Vector3(hasard.randf_range(-1.6, 1.6), hasard.randf_range(-1.4, 1.4), 0))); cu[j].append(Color((k + hasard.randf() * 0.7) / f[3], f[4], f[2], hasard.randf()))
	for j in 3: var m := _mm(_m("vol%d" % j)["vol%d" % j][0], xs[j], cu[j]); m.custom_aabb = AABB(Vector3(-450, -10, -450), Vector3(900, 200, 900)); m.layers = 2

var gouttes: Array = []
var _cam_p := Vector3.ZERO
var _cam_v := Vector3.ZERO
func _pluie() -> void:
	var tx := ImageTexture.create_from_image(Image.create_from_data(440, 440, false, Image.FORMAT_RH, FileAccess.get_file_as_bytes(VILLE + "toit.bin")))
	for g in 2:
		var nb: int = [[2600, 4500, 6500, 9000], [500, 900, 1500, 2200]][g][G.cfg.qualite]; if G.vr: nb /= 3
		var m := ShaderMaterial.new(); m.shader = G.shader("pluie"); m.set_shader_parameter("goutte", g == 0); m.set_shader_parameter("toit", tx); var xs := []; var cu := []; for i in nb: xs.append(Transform3D()); cu.append(Color(hasard.randf(), hasard.randf(), hasard.randf(), hasard.randf()))
		var n := _mm(QuadMesh.new(), xs, cu, m); n.custom_aabb = AABB(Vector3(-400, -30, -400), Vector3(800, 200, 800)); n.layers = 2; gouttes.append(m)

func _son(n: String, db: float, parent: Node = self, pos := Vector3.ZERO, taille := 12.0) -> Node: ## son en boucle
	if not ResourceLoader.exists("res://assets/snd/%s.wav" % n) and not ResourceLoader.exists("res://assets/snd/%s.ogg" % n): return null
	if parent == self and pos == Vector3.ZERO: var a := AudioStreamPlayer.new(); a.stream = G.snd(n, true); a.bus = "Effets"; a.volume_db = db; a.autoplay = true; add_child(a); return a
	var b := AudioStreamPlayer3D.new(); b.stream = G.snd(n, true); b.bus = "Effets"; b.volume_db = db; b.unit_size = taille; b.max_distance = 120.0; b.autoplay = true; b.position = pos; parent.add_child(b); return b
func _son1(n: String, p: Vector3, db := 0.0) -> void: G.play(n, p, db)
func _sons() -> void:
	_son("pluie", -15.0); tram_son = _son("tram", -60.0, tram, Vector3(0, 1, 0), 14.0)
	_son("hologramme", -6.0, self, Vector3(-72, 8, 150)); _son("hologramme", -8.0, self, _sec(i_t0 - 9, 0.0, 12.0)); _son("acide_boucle", -4.0, self, Vector3((L.canal[0] + L.canal[1]) * 0.5, -3, -157))

func _probes() -> void:
	if G.demo.has("vite"): return
	for q in [[0, 150, 190, 34], [-150, 60, 44, 170], [-60, -31, 120, 44], [100, -40, 110, 44], [146, -100, 44, 110], [90, -157, 100, 40], [-10, -150, 60, 40], [-60, 60, 34, 130], [70, 110, 60, 80], [100, 30, 34, 120]]:
		var r := ReflectionProbe.new(); r.size = Vector3(q[2], 44, q[3]); r.position = Vector3(q[0], 7.0, q[1]); r.origin_offset = Vector3(0, -3.6, 0); r.update_mode = ReflectionProbe.UPDATE_ONCE; r.max_distance = 170.0; r.cull_mask = 1; r.intensity = 1.0; r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; r.blend_distance = 8.0; add_child(r)

var _orage := 9.0
var orage_k := 1.0 ## plus petit : la foudre tombe plus souvent
var _ecl := 0.0
func _process(dt: float) -> void:
	super(dt); var cam := get_viewport().get_camera_3d()
	if cam and dt > 0.0:
		var p := cam.global_position; var v := (p - _cam_p) / dt; _cam_p = p; if v.length() < 120.0: _cam_v = _cam_v.lerp(v, 1.0 - exp(-dt * 10.0))
		var dedans: bool = G.vr or (game and game.rig and game.rig.mode == 2 and game.player != null); for m in gouttes: m.set_shader_parameter("vcam", _cam_v); m.set_shader_parameter("pres", 2.2 if dedans else 0.7)
	_orage -= dt # eclairs doux : une seule lueur, jamais de clignotement
	if _orage <= 0.0: _orage = randf_range(16.0, 34.0) * orage_k; _ecl = 1.0; get_tree().create_timer(randf_range(0.8, 2.2)).timeout.connect(func(): G.play("tonnerre", null, -7.0, randf_range(0.85, 1.1)))
	if _ecl > 0.0: _ecl = maxf(0.0, _ecl - dt * 1.5); var e := _ecl * _ecl; ciel.set_shader_parameter("eclair", e * 1.6); moon.light_energy = lune_k + e * 0.9

func _physics_process(dt: float) -> void:
	_robot_vit(dt); _tram_vit(dt); if game: _turbos_vit(dt)
func _turbos_vit(dt: float) -> void: ## plaques d'acceleration et prime de la tete en bas
	for c in game.cars:
		var p: Vector3 = c.global_position; var ok := false
		for X: Transform3D in turbos: var q: Vector3 = (p - X.origin) * X.basis; if absf(q.x) < 2.9 and absf(q.z) < 3.9 and q.y > -0.6 and q.y < 1.6: ok = true; break
		if ok and not c.get_meta("turbo", false) and c.speed > 2.0 and not c.wrecked: # plaque d'acceleration
			var f: Vector3 = -c.global_basis.z; c.linear_velocity += f * clampf(78.0 - c.speed, 0.0, 10.0); _son1("turbo", p, 1.0); fx.sparks(p, -f * 6.0, 30); if c == game.player: game.shake(0.35); game.award("TURBO", 100)
		c.set_meta("turbo", ok)
	var pl: Car = game.player
	if pl and pl.haut.y < -0.55 and pl.grounded >= 2 and game.running: pl.inverse_t += dt; if pl.inverse_t >= 0.8 and pl.inverse_t - dt < 0.8: game.award("TÊTE EN BAS", 1200, 6.0, Color(0.5, 1.0, 1.0)); G.play("bonus")
	elif pl and pl.haut == Vector3.UP: pl.inverse_t = 0.0
