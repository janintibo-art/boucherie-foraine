extends "res://scripts/ville.gd"
## La cuisine geante, troisieme circuit : un metre du jeu = un centimetre de cuisine. Un plan de travail en anneau, 85 m au-dessus du carrelage, et un chef qui decoupe tout ce qui passe.
## Herite de Neo-Boucherie pour ses outils (sections, tube antigravite, tremplins, maillages) et remplace tout le decor. Le plan vient de outils/cuisine.py.
const CUISINE := "res://assets/cuisine/"
const MOBILIER := { # masse, forme, explosif
	"lampe_bougie": [60.0, "pole", false], "tomate": [18.0, "sph", false], "oeuf": [14.0, "sph", false], "sucre": [22.0, "box", false], "bouchon": [8.0, "cyl", false], "allumettes": [20.0, "box", false], "sel": [46.0, "cyl", false], "fraise": [9.0, "sph", false], "noix": [14.0, "sph", false],
	"capsule": [7.0, "cyl", false], "olive": [6.0, "sph", false], "briquet": [26.0, "box", true], "chantilly": [40.0, "cyl", true], "biscuit": [12.0, "box", false], "carotte": [20.0, "box", false], "barriere_frites": [16.0, "box", false]}
const GUINGUETTES := {"guinguette_soupe": ["SOUPE DE DOIGTS", Color(1.0, 0.36, 0.05)], "guinguette_brochettes": ["COMMIS EN BROCHETTE", Color(1.0, 0.14, 0.04)], "guinguette_pate": ["PÂTÉ DE CLIENT", Color(1.0, 0.58, 0.06)], "guinguette_gateau": ["MORT AU SUCRE", Color(1.0, 0.18, 0.46)]}
const NOMS := {"beton": "bois_c", "acier": "inox", "danger": "tomate", "led_c": "led_j", "led_m": "led_r", "plast": "noir_b"} ## matieres de la ville, traduites en cuisine
const CHAUD := Color(1.0, 0.62, 0.32)
const FROID := Color(0.55, 0.82, 1.0)
var i_k0 := 0; var i_k1 := 0 ## couteau : pointe et talon
var i_m0 := 0; var i_m1 := 0 ## macaroni, rampes comprises
var sol_m: Array[ShaderMaterial] = [] ## sol et chaussee : ils montrent la chaleur des plaques

func _init() -> void:
	kinds = ["cuistot", "commis", "serveur", "patissiere", "critique"]; poids = [0, 0, 0, 1, 1, 1, 2, 2, 3, 3, 4]; tailles = [1.05, 0.95, 1.0, 0.95, 1.08]; fluide = []
	musique = "musique_cuisine"; dossier = "cuisine"; teintes = ["briquet", "capsule", "lampe_bougie"]; planches = "biscuit"; vrac = ["tomate", "chair", "feuille", "sucre"]
	rayures = {"guinguette_soupe": ["canvas_r", "canvas_w"], "guinguette_brochettes": ["vichy", "canvas_w"], "guinguette_pate": ["jaune_t", "canvas_w"], "guinguette_gateau": ["rose_t", "canvas_w"]}
	eclats = ["HACHÉ MENU", "POCHÉ", "ÉMINCÉ", "RÉDUIT EN SAUCE", "SERVI BLEU", "EN CARPACCIO", "DÉGLACÉ", "FAÇON TARTARE", "BATTU EN NEIGE", "MIS EN PLACE"]
	mots = {"APOCALYPSE FORAINE": "APOCALYPSE CULINAIRE", "BOMBE À CLOWNS": "BOMBE À CUISTOTS", "À TRAVERS LE FEU": "À TRAVERS LE BEIGNET", "STAND PULVÉRISÉ": "GUINGUETTE PULVÉRISÉE", "Le parc est vide. Techniquement, c'est un nettoyage.": "Plus un cuistot debout. Ce soir, on commande des pizzas."}

func props() -> Dictionary: return MOBILIER
func _m(n: String) -> Dictionary: return G.model(CUISINE + n + ".glb")
func _st(k: String) -> SurfaceTool: return super(NOMS.get(k, k))

func build(progress: Callable) -> void:
	low = G.vr or G.cfg.qualite == 0; hasard.seed = 1802; set_physics_process(false)
	L = JSON.parse_string(FileAccess.get_file_as_string(CUISINE + "layout.json"))
	H = FileAccess.get_file_as_bytes(CUISINE + "height.bin").to_float32_array(); walk = FileAccess.get_file_as_bytes(CUISINE + "walk.bin"); pont = FileAccess.get_file_as_bytes(CUISINE + "pont.bin").to_float32_array()
	splat = G.tex("splat_cuisine").get_image(); if splat.is_compressed(): splat.decompress()
	for p in L.track: track.append(Vector3(p[0], p[1], p[2]))
	for i in track.size(): tdir.append((track[(i + 1) % track.size()] - track[i - 1]).normalized())
	half_width = L.half_width; i_t0 = L.tube[0]; i_t1 = L.tube[1]; i_c0 = L.saut[0]; i_c1 = L.saut[1]; i_c2 = L.saut[2]; i_k0 = L.couteau[0]; i_k1 = L.couteau[1]; i_m0 = L.macaroni[0]; i_m1 = L.macaroni[1]; i_p0 = i_k0; i_p1 = i_m1
	_sections()
	await progress.call(0.08, "On éteint la lumière du couloir")
	_sky(); _ground(); _route(); _evier()
	await progress.call(0.20, "On dresse le plan de travail")
	_piece(); _placards(); _bords()
	await progress.call(0.36, "On fait la vaisselle, à peu près")
	_gros(); _frigo()
	await progress.call(0.52, "On aiguise le pont")
	_couteau_pont(); _tablier(i_c0, i_c1, true, 3.0, 0.0); _macaroni(); _turbos()
	await progress.call(0.64, "On réveille le chef")
	_chef(); _rouleau(); _plaques(); _lames(); _monuments()
	await progress.call(0.76, "On installe les guinguettes")
	for o in L.objects:
		if String(o[0]).begins_with("guinguette_"): _stand(o)
		else: _prop(o)
	await progress.call(0.88, "On allume les bougies")
	_suspensions(); _sons(); _fin(); _probes(); TOURNEE.ambiance(self); set_physics_process(true)

# ------------------------------------------------------------------ regles du circuit
func surface(x: float, z: float) -> int: var f: Array = L.frigo; return 4 if x > f[0] and x < f[1] and z > f[2] and z < f[3] else super(x, z) # le givre glisse
func elan(c: Car, tp: Vector3, vt: float) -> Array:
	var i := c.ti; var p := c.global_position
	if i >= i_c0 - 26 and i <= i_c1 + 1: return [track[i_c1] + tdir[i_c1] * 22.0 + cote[i_c1] * clampf((p - track[i_c1]).dot(cote[i_c1]), -3.0, 3.0), maxf(vt, 37.0)]
	if i >= i_k0 - 10 and i <= i_k1: var k := i + 5; return [track[k] + cote[k] * clampf((p - track[k]).dot(cote[k]) * 0.5, -2.0, 2.0), clampf(vt, 20.0, 30.0)]
	if i >= i_k1 and i <= i_m1: var k := i + 5; return [track[k] + cote[k] * clampf((p - track[k]).dot(cote[k]) * 0.4, -2.0, 2.0) if absf(haut_angle) < 0.4 else tp, clampf(vt, 17.0, 27.0)]
	return [tp, vt]
func place(i: int) -> int:
	if i >= i_c0 - 1 and i <= i_c2 + 1: return i_c0 - 14
	if i >= i_k0 - 2 and i <= i_k1 + 1: return i_k0 - 7
	return i_m0 - 7 if i >= i_m0 - 3 and i < i_m1 else i
func perdue(c: Car) -> bool:
	var p := c.global_position; if c.wrecked or p.y > -8.0: return false
	var pl: bool = c == game.player; var ev: Array = L.evier
	if p.x > ev[0] - 3.0 and p.x < ev[1] + 3.0 and p.z < ev[3] + 3.0:
		fx.dust(p + Vector3.UP * 2.0, 22, 2.6); _son1("plouf", p, 4.0); c.hurt(15.0 if pl else 6.0, null)
		if pl and not game.over: game.msg("À LA PLONGE", Color(0.55, 0.85, 1.0), true); game.shake(0.7)
		return true
	if p.y > (-60.0 if pl else -34.0): return false
	c.hurt(20.0 if pl else 8.0, null); G.play("crash2", p, 3.0, 0.7)
	if pl and not game.over: game.msg("TOMBÉ PAR TERRE", Color(1.0, 0.7, 0.2), true); game.msg("Cinq secondes : encore bon", Color(1, 1, 1)); game.shake(1.2)
	return true

func spots() -> Array:
	var s := []
	for i in range(i_t0 + 7, i_t1 - 6, 2): # serveurs antigravite, debout sur les parois du macaroni
		for q in [-1.0, 1.0]: var a: float = randf_range(8.6, 21.0) * q; var N := _secn(i, a); s.append([_sec(i, a), 0.0, Basis.looking_at(tdir[i].rotated(N, randf() * TAU), N)])
	for q in perchoirs: s.append([q, 0.0, Basis(Vector3.UP, randf() * TAU)])
	var B: Array = L.billot; for k in 8: s.append([Vector3(lerpf(B[0], B[1], 0.45), B[4], lerpf(B[2], B[3], 0.5)), 34.0])
	return s
var perchoirs: Array = [] ## des cuistots dansent sur les livres, les assiettes et le grille-pain

# ------------------------------------------------------------------ lumiere, sol, chaussee
func _sky() -> void:
	super(); var sm := ShaderMaterial.new(); sm.shader = G.shader("sky"); sm.set_shader_parameter("noise", G.tex("noise")); sm.set_shader_parameter("piece", 1.0); env.sky.sky_material = sm
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.02, 0.014, 0.010)
	env.ambient_light_color = Color(0.50, 0.38, 0.30); env.ambient_light_energy = 1.15; env.tonemap_exposure = 1.12; env.adjustment_saturation = 1.10; env.glow_bloom = 0.03
	env.fog_light_color = Color(0.082, 0.062, 0.050); env.fog_density = 0.0007; env.fog_aerial_perspective = 0.0; env.fog_height = -30.0; env.fog_height_density = 0.012
	moon.light_color = Color(1.0, 0.80, 0.58); moon.light_energy = 0.85; lune_k = 0.85; moon.light_specular = 0.25; moon.look_at_from_position(Vector3(0.34, 0.86, 0.38) * 50.0, Vector3.ZERO)
func _qualite() -> void:
	super(); env.volumetric_fog_density = 0.0016; env.volumetric_fog_albedo = Color(0.90, 0.88, 0.86); env.volumetric_fog_emission = Color(0.0, 0.0, 0.0); env.volumetric_fog_length = 150.0

func _sol() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = G.shader("cuisine_sol"); for k in ["granit", "billot", "inox"]: m.set_shader_parameter("t_" + k, G.tex(k)); if k != "granit": m.set_shader_parameter("n_" + k, G.tex(k + "_n"))
	m.set_shader_parameter("splat", G.tex("splat_cuisine")); m.set_shader_parameter("noise", G.tex("noise")); sol_m.append(m); return m

func _route() -> void:
	var m := _sol(); m.set_shader_parameter("route", true); var n := track.size()
	for d in range(0, n, 44):
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var fin := mini(d + 44, n)
		for i in range(d, fin + 1):
			for k in 9: var a := -7.0 + k * 1.75; v.append(_sec(i % n, a, 0.014)); nn.append(_secn(i % n, a)); uv.append(Vector2(a, i * 2.0))
			if i < fin and not (i >= i_c1 and i < i_c2) and not (i >= i_k0 + 2 and i < i_k1) and not (i >= i_m0 and i < i_m1):
				for k in 8: var q := (i - d) * 9 + k; idx.append_array([q, q + 9, q + 10, q, q + 10, q + 1])
		if idx.is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = idx
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); me.surface_set_material(0, m); _add(me, Transform3D())

func _bl(k: String, p: Vector3, z: Vector3, dur := false) -> void: _boite(k, Transform3D(Basis(), p), z); if dur: _mur(Transform3D(Basis(), p), z)

func _evier() -> void:
	var c: Array = L.evier; var mx: float = (c[0] + c[1]) * 0.5; var mz: float = (c[2] + c[3]) * 0.5; var w: float = c[1] - c[0]; var d: float = c[3] - c[2]; var h: float = -c[4]
	var p := PlaneMesh.new(); p.size = Vector2(w + 1.0, d + 1.0); p.subdivide_width = 16; p.subdivide_depth = 40; var m := ShaderMaterial.new(); m.shader = G.shader("eau_sale"); m.set_shader_parameter("noise", G.tex("noise")); m.set_shader_parameter("centre", Vector2(mx, mz)); p.material = m; _add(p, Transform3D(Basis(), Vector3(mx, -7.0, mz)))
	for s in [-1.0, 1.0]: _bl("inox", Vector3(mx + s * (w * 0.5 + 0.9), -h * 0.5, mz), Vector3(2.4, h - 0.1, d + 4.0), true); _bl("inox", Vector3(mx, -h * 0.5, mz + s * (d * 0.5 + 0.9)), Vector3(w + 4.0, h - 0.1, 2.4), true) # parois franches
	for s in [-1.0, 1.0]: _bl("chrome", Vector3(mx + s * (w * 0.5 + 0.2), 0.0, mz), Vector3(0.7, 0.12, d + 1.0)); _bl("chrome", Vector3(mx, 0.0, mz + s * (d * 0.5 + 0.2)), Vector3(w + 1.1, 0.12, 0.7))
	# assiettes et couverts qui trempent
	for q in [[-9.0, -126.0, 0.5, 0.9], [1.0, -171.0, 2.0, 0.8], [3.0, -122.0, 4.0, 0.6]]: _add(_m("assiettes").assiettes[0], Transform3D(Basis.from_euler(Vector3(0.7, q[2], 0.3)).scaled(Vector3.ONE * q[3] * 0.6), Vector3(q[0], -9.5, q[1])))
	var X := Transform3D(Basis(Vector3.UP, PI), Vector3(mx, 0, -182.0)); _add(_m("robinet").robinet[0], X); _mur(Transform3D(Basis(), Vector3(mx, 15, -182)), Vector3(5, 30, 5)) # col de cygne au-dessus du bac
	var jet := CylinderMesh.new(); jet.top_radius = 1.0; jet.bottom_radius = 0.75; jet.height = 36.5; jet.radial_segments = 18; var jm := StandardMaterial3D.new(); jm.albedo_color = Color(0.62, 0.74, 0.78, 0.42); jm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; jm.roughness = 0.03; jm.metallic_specular = 0.9; jm.rim_enabled = true; jet.material = jm; _spin(_add(jet, Transform3D(Basis(), Vector3(mx, 10.6, -159.8))), Vector3.UP, 5.0)
	_omni(Vector3(mx, -2.0, -132), Color(0.45, 0.80, 0.85), 4.0, 24.0, self, 1); _omni(Vector3(mx, -2.0, -168), Color(0.45, 0.80, 0.85), 4.0, 24.0, self, 1)

# ------------------------------------------------------------------ la piece
func _mat_mur() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = G.shader("mur_cuisine"); m.set_shader_parameter("noise", G.tex("noise")); return m
func _piece() -> void:
	var m := _mat_mur(); var W := 186.4; var bas := -86.0; var ht := 168.0; var P := []
	for q in [[Vector3(0, 0, -W), 0.0], [Vector3(0, 0, W), PI], [Vector3(-W, 0, 0), PI * 0.5], [Vector3(W, 0, 0), -PI * 0.5]]:
		var pl := QuadMesh.new(); pl.size = Vector2(W * 2.0 + 1.0, ht); pl.material = m; var mi := _add(pl, Transform3D(Basis(Vector3.UP, q[1]), q[0] + Vector3(0, ht * 0.5 - 0.5, 0))); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pf := QuadMesh.new(); pf.size = Vector2(W * 2.0, W * 2.0); pf.material = m; _add(pf, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, ht - 0.6, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# fenetre au-dessus de l'evier : la nuit, la lune, et la fete foraine au loin
	var f := QuadMesh.new(); f.size = Vector2(92, 58); var fm := ShaderMaterial.new(); fm.shader = G.shader("fenetre_nuit"); fm.set_shader_parameter("noise", G.tex("noise")); f.material = fm; _add(f, Transform3D(Basis(), Vector3(-4, 92, -W + 0.4))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1.0, 1.0]: _bl("creme", Vector3(-4 + s * 47.5, 92, -W + 1.6), Vector3(4, 64, 3.2)); _bl("creme", Vector3(-4, 92 + s * 30.5, -W + 1.6), Vector3(98, 4, 3.2)); _bl("vichy", Vector3(-4 + s * 41, 96, -W + 4.0), Vector3(15, 58, 1.2)); _bl("creme", Vector3(-4 + s * 16, 92, -W + 1.2), Vector3(1.6, 58, 1.6))
	_bl("creme", Vector3(-4, 92, -W + 1.2), Vector3(92, 1.6, 1.6)); _bl("bois", Vector3(-4, 126.5, -W + 5.0), Vector3(118, 1.8, 1.8)); _bl("creme", Vector3(-4, 60.5, -W + 4), Vector3(104, 2, 8))
	for k in 5: _bl("vichy", Vector3(-4 + (k - 2) * 22.0, 119, -W + 4.6), Vector3(21.4, 13, 0.8))
	_omni(Vector3(-4, 80, -150), Color(0.42, 0.56, 1.0), 10.0, 95.0, self, 1)
	# ardoise du menu, sur le mur du depart
	var a := QuadMesh.new(); a.size = Vector2(52, 65); var am := StandardMaterial3D.new(); am.albedo_texture = G.tex("ardoise_menu"); am.roughness = 0.85; am.emission_enabled = true; am.emission_texture = G.tex("ardoise_menu"); am.emission_energy_multiplier = 0.35; a.material = am; _add(a, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-W + 1.4, 34.0, 130)))
	_bl("bois", Vector3(-W + 0.6, 34, 130), Vector3(1.4, 71, 58)); _omni(Vector3(-W + 20, 58, 130), CHAUD, 6.0, 44.0, self, 1)
	_add(_m("cuilleres").cuilleres[0], Transform3D(Basis(Vector3.UP, 0.0), Vector3(-92, 12, W - 1.6))); _add(_m("cuilleres").cuilleres[0], Transform3D(Basis(Vector3.UP, PI), Vector3(104, 12, -W + 1.6)))
	_enseigne("LA CUISINE GÉANTE", 15.0, G.neon(Color(1.0, 0.10, 0.03), 2.6, 0.0, 0.05), Vector3(60, 44, W - 2.0), PI, 96.0)

func _enseigne(s: String, z: float, m: Material, p: Vector3, a: float, larg := 0.0) -> void:
	var tx := text(s, z, m, z * 0.10, G.f_cui); var k := minf(1.0, larg / tx.get_aabb().size.x) if larg > 0.0 else 1.0; _add(tx, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(k, k, 1.0)), p)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## placards du haut, sous-meubles qui descendent jusqu'au carrelage, hotte
func _placards() -> void:
	var W := 186.4
	var haut := func(c: Vector3, larg: float, a: float) -> void: # c : milieu du bas, contre le mur
		var X := Transform3D(Basis(Vector3.UP, a), c); _boite("placard", X * Transform3D(Basis(), Vector3(0, 36, 17)), Vector3(larg, 72, 34)); var n := int(larg / 34.0); var w := larg / n
		for k in n: var x := -larg * 0.5 + (k + 0.5) * w; _boite("placard", X * Transform3D(Basis(), Vector3(x, 36, 34.6)), Vector3(w - 1.4, 69, 1.6)); _boite("placard", X * Transform3D(Basis(), Vector3(x, 36, 35.6)), Vector3(w - 9.0, 58, 0.8)); _boite("cuivre", X * Transform3D(Basis(), Vector3(x + (w * 0.5 - 4.0) * (1.0 if k % 2 == 0 else -1.0), 11, 36.6)), Vector3(1.3, 10, 1.6))
		_boite("bulb", X * Transform3D(Basis(), Vector3(0, -0.5, 24)), Vector3(larg - 8.0, 0.8, 1.4))
		var nb := maxi(1, int(larg / 38.0)); for k in nb: _omni(X * Vector3(-larg * 0.5 + (k + 0.5) * larg / nb, -9.0, 24), CHAUD, 9.0, 62.0, self, 1)
	haut.call(Vector3(-102, 62, W), 154.0, PI); haut.call(Vector3(144, 74, W), 80.0, PI); haut.call(Vector3(W, 62, 78), 150.0, -PI * 0.5); haut.call(Vector3(104, 62, -W), 100.0, 0.0); haut.call(Vector3(-122, 62, -W), 120.0, 0.0)
	# hotte au-dessus des plaques
	var h0 := [Vector3(-W, 66, -58), Vector3(-W, 66, 72), Vector3(-112, 66, 72), Vector3(-112, 66, -58)]; var h1 := [Vector3(-W, 104, -20), Vector3(-W, 104, 34), Vector3(-152, 104, 34), Vector3(-152, 104, -20)]
	for k in 4: var l := (k + 1) % 4; _q("inox", h0[k], h0[l], h1[l], h1[k]); _q("inox", h0[l], h0[k], h1[k], h1[l])
	_bl("inox", Vector3(-169, 136, 7), Vector3(34, 64, 54)); _bl("inox", Vector3(-149, 64.6, 7), Vector3(76, 3, 132)); _bl("noir_b", Vector3(-111.4, 66, 7), Vector3(1.4, 5, 60)); for k in 5: _bl("led_r" if k == 0 else "led_j", Vector3(-110.4, 66, -13 + k * 10.0), Vector3(0.6, 2, 2))
	for z in [-32.0, 7.0, 46.0]: _bl("bulb", Vector3(-146, 62.8, z), Vector3(12, 0.8, 8)); _omni(Vector3(-144, 50, z), Color(1.0, 0.78, 0.55), 9.0, 60.0, self, 1)
	# facades du bas, tournees vers le vide
	var R: float = L.vide[1]
	for q in 4:
		var B := Basis(Vector3.UP, q * PI * 0.5)
		_boite("granit", Transform3D(B, B * Vector3(0, -2.35, R - 1.3)), Vector3(R * 2.0 - 5.2, 4.7, 2.6 + 0.02)); _boite("placard", Transform3D(B, B * Vector3(0, -45, R + 1.0)), Vector3(R * 2.0, 82, 6.2)); _mur(Transform3D(B, B * Vector3(0, -45, R + 1.0)), Vector3(R * 2.0, 88, 6.4)); _mur(Transform3D(B, B * Vector3(0, -2.4, R - 0.6)), Vector3(R * 2.0, 4.7, 4.0))
		for k in 6:
			var x := (k - 2.5) * 34.4
			if (k + q) % 3 == 0: for j in 4: _boite("placard", Transform3D(B, B * Vector3(x, -14.5 - j * 18.6, R - 2.8)), Vector3(32.6, 17.2, 1.6)); _boite("cuivre", Transform3D(B, B * Vector3(x, -10.5 - j * 18.6, R - 4.4)), Vector3(12, 1.2, 1.6))
			else: _boite("placard", Transform3D(B, B * Vector3(x, -42, R - 2.8)), Vector3(32.6, 72, 1.6)); _boite("placard", Transform3D(B, B * Vector3(x, -42, R - 3.9)), Vector3(24, 62, 0.8)); _boite("cuivre", Transform3D(B, B * Vector3(x + 12.6 * (1 if k % 2 else -1), -14, R - 4.8)), Vector3(1.4, 11, 1.8))
	# le billot : un ilot de bois debout sur son meuble
	var b: Array = L.billot; var cx: float = (b[0] + b[1]) * 0.5; var cz: float = (b[2] + b[3]) * 0.5; var bw: float = b[1] - b[0]; var bd: float = b[3] - b[2]
	_bl("billot", Vector3(cx, b[4] - 8.03, cz), Vector3(bw + 1.0, 16, bd + 1.0), true); _bl("inox", Vector3(cx, b[4] - 13.0, cz), Vector3(bw + 1.6, 2.4, bd + 1.6)); _bl("placard", Vector3(cx, -48, cz), Vector3(bw - 8.0, 76, bd - 8.0), true)
	for k in 2: _bl("placard", Vector3(b[0] + 3.4, -42, cz - 21 + k * 42), Vector3(1.6, 62, 38)); _bl("placard", Vector3(b[1] - 3.4, -42, cz - 21 + k * 42), Vector3(1.6, 62, 38)); _bl("placard", Vector3(cx - 20 + k * 40, -42, b[3] - 3.4), Vector3(37, 62, 1.6)); _bl("placard", Vector3(cx - 20 + k * 40, -42, b[2] + 3.4), Vector3(37, 62, 1.6))
	for q in [Vector3(-60, -30, -70), Vector3(-60, -30, 70), Vector3(70, -34, -70), Vector3(84, -34, 24), Vector3(16, -34, 78)]: _omni(q, CHAUD, 5.0, 75.0, self, 1)

## petit rebord au bord du vide, ouvert pour le couteau, le macaroni, et a quelques endroits ou l'on peut tomber
func _bords() -> void:
	var R: float = L.vide[1] + 0.4; var b: Array = L.billot; var S := []
	for q in 4:
		var B := Basis(Vector3.UP, q * PI * 0.5); for k in 26: var x := -R + (k + 0.5) * R * 2.0 / 26.0; S.append([B * Vector3(x, 0, R), B, R * 2.0 / 26.0, 0.0])
	for k in 11: var x: float = lerpf(b[0], b[1], (k + 0.5) / 11.0); for z in [b[2] + 0.9, b[3] - 0.9]: S.append([Vector3(x, b[4], z), Basis(), 8.0, 0.0])
	for k in 11: var z: float = lerpf(b[2], b[3], (k + 0.5) / 11.0); for x in [b[0] + 0.9, b[1] - 0.9]: S.append([Vector3(x, b[4], z), Basis(Vector3.UP, PI * 0.5), 8.36, 0.0])
	var n := 0
	for s in S:
		var p: Vector3 = s[0]; var libre := true
		for i in range(i_k0 - 4, i_m1 + 5): if Vector2(track[i].x - p.x, track[i].z - p.z).length() < 11.5: libre = false; break
		n += 1; if not libre or (p.y < 1.0 and n % 9 == 4): continue
		var X := Transform3D(s[1], p); _boite("inox", X * Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(s[2] - 0.35, 0.84, 0.8)); _boite("cuivre", X * Transform3D(Basis(), Vector3(0, 0.9, 0)), Vector3(s[2] - 0.6, 0.14, 0.5)); _mur(X * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(s[2], 0.95, 0.8))

# ------------------------------------------------------------------ gros objets, frigo
const HAUTS := {"livres": 13.2, "assiettes": 14.6, "grille_pain": 17.6, "conserve": 10.9, "mug": 0.0, "fromage": 9.0, "miche": 12.0} ## la ou un cuistot tient debout
var jus: Node3D ## ce qui tourne dans le mixeur
var tartines: Array = []
func _gros() -> void:
	for o in L.gros:
		var X := Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])).scaled(Vector3.ONE * o[4]), Vector3(o[1], height(o[1], o[2]), o[2])); var M := _m(o[0]); var k: String = o[0]
		_add(M[k][0], X); var ab: AABB = M[k][0].get_aabb(); var rond: bool = k not in ["cereales", "lait", "farine", "livres", "grille_pain", "miche", "jambon"]
		if k in ["poele", "casserole"]: # manches a part, pour qu'on passe dessous
			var cs := CylinderShape3D.new(); cs.radius = (13.6 if k == "poele" else 11.6) * o[4]; cs.height = 20.0; _static(cs, Transform3D(Basis(), X.origin + Vector3(0, 10, 0)))
		elif rond: var cs := CylinderShape3D.new(); cs.radius = minf(minf(ab.size.x, ab.size.z) * 0.5, {"mug": 4.3, "essuie_tout": 7.4, "huile": 4.1}.get(k, 99.0)) * o[4]; cs.height = maxf(20.0, ab.size.y) * o[4]; _static(cs, Transform3D(Basis(), X.origin + Vector3(0, cs.height * 0.5, 0)))
		else: var bs := BoxShape3D.new(); bs.size = Vector3(ab.size.x, maxf(20.0, ab.size.y), ab.size.z) * o[4] * Vector3(0.94, 1, 0.94); _static(bs, Transform3D(X.basis.orthonormalized(), X * Vector3(ab.get_center().x, maxf(20.0, ab.size.y) * 0.5, ab.get_center().z)))
		if HAUTS.get(k, 0.0) > 0.0 and hasard.randf() < 0.8: perchoirs.append(X * Vector3(hasard.randf_range(-2.5, 2.5), HAUTS[k], hasard.randf_range(-2.0, 2.0)))
		match k:
			"grille_pain":
				for s in [-1.0, 1.0]: var t_ := _add(M.tartine[0], X * Transform3D(Basis(), Vector3(0, 9.4, -s * 3.6))); t_.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; tartines.append([t_, t_.transform, s * 0.35])
				for x in [-6.0, 6.0]: _omni(X * Vector3(x, 19.0, 0), Color(1.0, 0.22, 0.05), 4.0, 16.0)
			"mixeur":
				_add(M.mixeur_verre[0], X); jus = Node3D.new(); jus.transform = X; add_child(jus); _spin(jus, Vector3.UP, 7.0); _add(M.mixeur_jus[0], Transform3D(), jus); _omni(X * Vector3(0, 21, -10.5), Color(1.0, 0.10, 0.06), 6.0, 24.0, self, 1)
			"casserole": _omni(X * Vector3(0, 16, 0), Color(1.0, 0.75, 0.4), 3.0, 20.0)
			"poele": _omni(X * Vector3(0, 9, 0), Color(1.0, 0.55, 0.25), 3.0, 20.0)

func _frigo() -> void:
	var f: Array = L.frigo; var x0: float = f[0]; var x1: float = f[1]; var z0: float = f[2]; var z1: float = f[3]; var cx := (x0 + x1) * 0.5; var cz := (z0 + z1) * 0.5; var lo := z1 - z0; var H_ := 58.0; var ax := 153.0; var e := 11.6
	# coque ; les bacs a legumes bordent l'allee
	_bl("faience", Vector3(x0 + 1.2, H_ * 0.5, cz), Vector3(2.4, H_, lo), true); _bl("faience", Vector3(x1 - 0.2, H_ * 0.5, cz), Vector3(2.4, H_, lo), true); _bl("faience", Vector3(cx, H_ + 1.2, cz), Vector3(x1 - x0 + 2.4, 2.6, lo))
	for s in [-1.0, 1.0]:
		var a: float = ax - e if s < 0 else ax + e; var b: float = x0 + 2.4 if s < 0 else x1 - 1.4; var m := (a + b) * 0.5; var w := absf(b - a)
		_bl("verre", Vector3(m, 5.0, cz), Vector3(w, 10.0, lo - 3.0)); _mur(Transform3D(Basis(), Vector3(m, 10.0, cz)), Vector3(w, 20.0, lo - 3.0)); _bl("ceramique", Vector3(m, 10.3, cz), Vector3(w + 0.8, 0.8, lo - 2.0)); _bl("inox", Vector3(a - s * 0.2, 10.3, cz), Vector3(0.5, 1.2, lo - 1.6))
		for k in 3: _add(_m(["tomate", "carotte", "fraise"][k])[["tomate", "carotte", "fraise"][k]][0], Transform3D(Basis(Vector3.UP, k * 1.3).scaled(Vector3.ONE * [4.0, 3.6, 3.4][k]), Vector3(m, 0.4, z0 + 9 + k * 17.0)))
		for y in [30.0, 46.0]: _bl("verre", Vector3(m - s * 1.0, y, cz), Vector3(w - 1.0, 0.6, lo - 4.0)); _bl("inox", Vector3(a + s * 0.8, y, cz), Vector3(0.5, 1.0, lo - 4.0))
		_bl("led_b", Vector3(a - s * 0.3, 57.2, cz), Vector3(1.6, 0.8, lo - 8.0)); _bl("led_b", Vector3(a - s * 0.35, 0.5, cz), Vector3(0.20, 0.35, lo - 3.0))
	for q in [["jambon", 137, -80, 11, 20.0, 0.95], ["bocal", 134, -56, 10.7, 0.0, 1.1], ["lait", 176, -84, 10.7, 90.0, 1.0], ["lait", 176, -72, 10.7, 80.0, 1.0], ["fromage", 172, -55, 10.7, 200.0, 0.62], ["conserve", 135, -84, 30.4, 90.0, 1.0], ["conserve", 135, -73, 30.4, 60.0, 1.0], ["pasteque", 136, -55, 30.3, 0.0, 0.62], ["bocal", 173, -83, 30.4, -90.0, 0.95], ["bocal", 173, -70, 30.4, -90.0, 0.95], ["vin", 172, -52, 30.4, 0.0, 0.42], ["miche", 135, -66, 46.4, 90.0, 0.7], ["farine", 172, -76, 46.4, -90.0, 0.45]]:
		_add(_m(q[0])[q[0]][0], Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])).scaled(Vector3.ONE * q[5]), Vector3(q[1], q[3], q[2])))
	# carcasses au crochet, au-dessus de la route
	for k in 4: var z := z0 + 9.0 + k * 12.5; _bl("inox", Vector3(ax + (k % 2) * 7.0 - 3.5, 52, z), Vector3(0.35, 11, 0.35)); _add(_m("jambon").jambon[0], Transform3D(Basis(Vector3.UP, k * 1.7) * Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * 0.62), Vector3(ax + (k % 2) * 7.0 - 3.5, 33, z + 4.5 * cos(k * 1.7))))
	# portes ouvertes, garnies de bouteilles
	for q in [[Vector3(x0 + 0.5, 0, z0), PI + 0.28, 27.0], [Vector3(x1 - 0.6, 0, z0), PI * 0.5 + 0.02, 27.0]]:
		var X := Transform3D(Basis(Vector3.UP, q[1]), q[0]); var w: float = q[2]; var s := -1.0 if q[1] > 2.0 else 1.0
		_boite("faience", X * Transform3D(Basis(), Vector3(w * 0.5, H_ * 0.5 + 0.6, s * 1.6)), Vector3(w, H_, 3.0)); _mur(X * Transform3D(Basis(), Vector3(w * 0.5, 15, s * 0.6)), Vector3(w, 30, 6.0)); _boite("inox", X * Transform3D(Basis(), Vector3(w - 3.0, 32, s * 4.2)), Vector3(1.4, 26, 1.6))
		for y in [6.0, 28.0, 44.0]:
			_boite("verre", X * Transform3D(Basis(), Vector3(w * 0.5, y + 2.0, -s * 5.2)), Vector3(w - 3.0, 4.6, 0.4)); _boite("ceramique", X * Transform3D(Basis(), Vector3(w * 0.5, y, -s * 2.6)), Vector3(w - 3.0, 0.7, 5.4))
			for j in 4: var nm: String = ["huile", "bocal", "vin", "lait", "epices"][(j + int(y)) % 5]; var sc := 0.42 if nm != "epices" else 0.9; _add(_m(nm)[nm][0], X * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI).scaled(Vector3.ONE * sc), Vector3(4.5 + j * 6.0, y + 0.4, -s * 2.6)))
	_enseigne("MORGUE", 9.0, G.neon(Color(0.25, 0.75, 1.0), 4.0, 0.0, 0.04), Vector3(cx, H_ + 7.5, z0 + 0.5), PI, 44.0)
	for z in [z0 + 7.0, cz, z1 - 7.0]: _omni(Vector3(ax, 22, z), FROID, 9.0, 30.0, self, 1); _omni(Vector3(ax, 46, z), FROID, 5.0, 34.0)
	for k in 26: # stalactites
		var z := hasard.randf_range(z0 + 1.0, z1 - 1.0); var c := CylinderMesh.new(); c.top_radius = hasard.randf_range(0.3, 0.8); c.bottom_radius = 0.02; c.height = hasard.randf_range(3.0, 9.0); c.radial_segments = 8; c.material = G.mat("verre"); _add(c, Transform3D(Basis(), Vector3(hasard.randf_range(ax - 11, ax + 11), 57.6 - c.height * 0.5, z)), self, 150.0)

# ------------------------------------------------------------------ couteau en guise de pont
func _couteau_pont() -> void:
	var F := PackedVector3Array(); var C := []; var n := i_k1 - i_k0
	for i in range(i_k0, i_k1 + 1):
		var t_ := float(i - i_k0) / n; var g := lerpf(3.0, 8.4, smoothstep(0.0, 0.22, t_)); var d := 8.4 # a gauche le tranchant, arrondi a la pointe ; a droite le dos
		C.append([_sec(i, -g, 0.02), _sec(i, -g + 2.2, 0.10), _sec(i, d, 0.10), _sec(i, d, -1.0), _sec(i, -g + 2.2, -0.9)])
	for i in n:
		var A: Array = C[i]; var B: Array = C[i + 1]; _q("chrome", A[0], B[0], B[1], A[1]); _q("inox", A[1], B[1], B[2], A[2]); _q("inox", A[2], B[2], B[3], A[3]); _q("inox", A[3], B[3], B[4], A[4]); _q("chrome", A[4], B[4], B[0], A[0])
		for q in [[0, 1], [1, 2], [2, 3], [3, 4], [4, 0]]: F.append_array([A[q[0]], B[q[0]], B[q[1]], A[q[0]], B[q[1]], A[q[1]]])
		if i % 2 == 0 and i > 3: # sang seche le long du tranchant
			var s := 1.6 + 2.2 * absf(sin(i * 1.7)); var h := Vector3(0, 0.025, 0); _q("gore", A[1] + h, B[1] + h, B[1] + h + cote[i + i_k0] * s, A[1] + h + cote[i + i_k0] * s * 0.6)
	_faces(F); var e: Array = C[n]; _q("inox", e[1], e[4], e[3], e[2]); _q("inox", e[2], e[3], e[4], e[1])
	# le manche, pose sur le billot, cote dos
	var X := Transform3D(Basis(Vector3.UP, 0.05), Vector3(43.0, L.billot[4] + 1.5, -22.2)); _boite("noir_b", X, Vector3(27, 3.0, 5.6)); _mur(X, Vector3(27, 3.0, 5.6)); _boite("inox", X * Transform3D(Basis(), Vector3(14.2, 0, 0.4)), Vector3(2.2, 3.4, 6.6)); for k in 3: _boite("gold", X * Transform3D(Basis(), Vector3(-8.0 + k * 8.0, 1.45, 0)), Vector3(1.6, 0.3, 1.6))
	# garde-fou : un chapelet de saucisses tendu entre des cure-dents
	for s in [-1.0, 1.0]:
		var P := []
		for i in range(i_k0 + 5, i_k1 + 1, 4): var p := _sec(i, s * 7.7, 0.1); P.append(p); var c := CylinderMesh.new(); c.top_radius = 0.03; c.bottom_radius = 0.11; c.height = 1.9; c.radial_segments = 8; c.material = G.mat("bois_c"); _add(c, Transform3D(Basis(), p + Vector3(0, 0.9, 0)))
		for k in P.size() - 1:
			for j in 3:
				var a: Vector3 = P[k].lerp(P[k + 1], (j + 0.04) / 3.0) + Vector3(0, 1.25 - 0.55 * sin(PI * (j + 0.04) / 3.0), 0); var b: Vector3 = P[k].lerp(P[k + 1], (j + 0.96) / 3.0) + Vector3(0, 1.25 - 0.55 * sin(PI * (j + 0.96) / 3.0), 0); var ca := CapsuleMesh.new(); ca.radius = 0.24; ca.height = a.distance_to(b); ca.radial_segments = 12; ca.rings = 4; ca.material = G.mat("chair")
				var u := (b - a).normalized(); var x := u.cross(Vector3.UP).normalized(); _add(ca, Transform3D(Basis(x, u, x.cross(u)), (a + b) * 0.5))
			var m: Vector3 = (P[k] + P[k + 1]) * 0.5; var u2: Vector3 = (P[k + 1] - P[k]).normalized(); _mur(Transform3D(Basis.looking_at(u2), m + Vector3(0, 0.6, 0)), Vector3(0.3, 1.5, P[k].distance_to(P[k + 1]) + 0.1))
	for i in range(i_k0 + 4, i_k1, 9): _omni(_sec(i, 0.0, 6.0), CHAUD, 3.4, 18.0)

# ------------------------------------------------------------------ macaroni
func _macaroni() -> void:
	var F := PackedVector3Array(); var m := ShaderMaterial.new(); m.shader = G.shader("pates"); m.set_shader_parameter("noise", G.tex("noise")); var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var K := 48
	for i in range(i_m0, i_m1 + 1):
		var de := demi[i] if courbe[i] > 0.0 else 7.4
		for k in K + 1: var a := lerpf(-de, de, float(k) / K); v.append(_sec(i, a)); nn.append(_secn(i, a)); uv.append(Vector2(a, i * 2.0))
		if i < i_m1: for k in K: var q := (i - i_m0) * (K + 1) + k; idx.append_array([q, q + K + 1, q + K + 2, q, q + K + 2, q + 1])
	for q in range(0, idx.size(), 3): F.append_array([v[idx[q]], v[idx[q + 1]], v[idx[q + 2]]])
	_faces(F); var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = idx; var st := SurfaceTool.new(); st.create_from_arrays(ar); st.generate_tangents(); var me := st.commit(); me.surface_set_material(0, m); _add(me, Transform3D())
	for i in [i_t0 + 1, i_t0 + 4, i_t0 + 8, i_t1 - 8, i_t1 - 4, i_t1 - 1]: # levres epaisses, la ou la pate s'ouvre
		var P := PackedVector3Array(); var N := PackedVector3Array(); var plein := demi[i] > PI * R_TUBE - 0.01; for k in 41: var a := lerpf(-demi[i], demi[i], k / 40.0); P.append(_sec(i, a, 0.06)); N.append(-_secn(i, a))
		if i in [i_t0 + 1, i_t1 - 1, i_t0 + 4, i_t1 - 4]: _fil("fromage", P, N, 0.5, 0.55, plein)
	for i in range(i_t0 + 3, i_t1 - 1, 4): _omni(_sec(i, 0.0, 6.4), Color(1.0, 0.60, 0.24), 2.2, 15.0, self, 1)
	# deux baguettes portent le macaroni, d'un plan de travail a l'autre
	for s in [-1.0, 1.0]:
		var a := _sec(i_m0 - 2, s * 5.4, -0.9); var b := _sec(i_m1 + 3, s * 5.4 - 6.0, -1.0); a.y = 4.9; b.y = -0.6; var c := CylinderMesh.new(); c.top_radius = 0.7; c.bottom_radius = 1.0; c.height = a.distance_to(b) + 6.0; c.radial_segments = 14; c.material = G.mat("bois"); var u := (b - a).normalized(); var x := u.cross(Vector3.UP).normalized(); _add(c, Transform3D(Basis(x, u, x.cross(u)), (a + b) * 0.5 - Vector3(0, 0.9, 0)))

# ------------------------------------------------------------------ le chef
var chef := {}
const L1 := 38.0 ## bras
const L2 := 38.0 ## avant-bras, jusqu'au creux de la main
const LAME := Vector2(15.0, 43.4) ## debut et fin de la lame, mesures depuis la main
func _chef() -> void:
	var M := _m("chef"); var n := Node3D.new(); n.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(L.chef[0], 0, L.chef[1])); n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(n); var corps := _add(M.corps[0], Transform3D(), n); corps.set_instance_shader_parameter("x", 0.0)
	var tete := Node3D.new(); tete.position = Vector3(0, 58, -2); n.add_child(tete); _add(M.tete[0], Transform3D(), tete)
	var bras := []; for s in 2: var h := Node3D.new(); add_child(h); var a := Node3D.new(); add_child(a); _add(M.bras_haut[0], Transform3D(), h); _add(M.avant_bras[0], Transform3D(Basis(), Vector3.ZERO) if s == 0 else Transform3D(Basis().scaled(Vector3(-1, 1, 1)), Vector3.ZERO), a); bras.append([h, a])
	for b in bras: for q in b: q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ha := Node3D.new(); ha.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(ha); _add(M.hachoir[0], Transform3D(), ha)
	var p := PlaneMesh.new(); p.size = Vector2(4.4, LAME.y - LAME.x); var m := ShaderMaterial.new(); m.shader = G.shader("turbo"); m.set_shader_parameter("couleur", Color(1.0, 0.0, 0.0)); var mi := _add(p, Transform3D()); mi.material_override = m; mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cy := CylinderShape3D.new(); cy.radius = 26.0; cy.height = 170.0; _static(cy, Transform3D(Basis(), Vector3(L.chef[0], 0, L.chef[1])))
	var gy := _omni(Vector3(16, 14, 8), Color(1.0, 0.05, 0.02), 0.0, 34.0, self, 1)
	# un projecteur de scene : le chef doit se voir de partout
	var sp := SpotLight3D.new(); sp.light_color = Color(1.0, 0.80, 0.58); sp.light_energy = 34.0; sp.spot_range = 230.0; sp.spot_angle = 34.0; sp.spot_attenuation = 0.7; sp.light_volumetric_fog_energy = 0.5; add_child(sp); sp.look_at_from_position(Vector3(60, 150, 70), Vector3(-50, 40, 2)); lights.append(sp)
	_omni(Vector3(-20, 30, -34), Color(1.0, 0.30, 0.14), 8.0, 62.0, self, 1); _omni(Vector3(-88, 70, 30), Color(0.45, 0.60, 1.0), 9.0, 60.0, self, 1)
	chef = {"n": n, "tete": tete, "bras": bras, "hache": ha, "cible": mi, "gyro": gy, "t": 0.0, "z": 12.0, "fait": false, "cri": false, "main": Vector3(-14, 74, 22), "ang": 1.25, "regard": 0.0}
	_bras(1, Vector3(-27, L.billot[4] + 7.5, -26), Vector3(0, 0, -1)); _chef_vit(0.0)
## pose un bras : epaule fixe, main la ou on veut, coude vers l'exterieur et le bas
func _bras(s: int, main: Vector3, ext: Vector3) -> Vector3:
	var S := Vector3(L.chef[0] + 4.0, 44.0, L.chef[1] + (31.0 if s == 0 else -31.0)); var d := main - S; var D := clampf(d.length(), 8.0, L1 + L2 - 0.5); d = d.normalized(); main = S + d * D
	var a := (L1 * L1 - L2 * L2 + D * D) / (2.0 * D); var h := sqrt(maxf(0.0, L1 * L1 - a * a)); var o := (ext + Vector3(-0.3, -0.5, 0)); o = (o - d * o.dot(d)).normalized(); var E := S + d * a + o * h
	chef.bras[s][0].global_transform = Transform3D(Basis.looking_at(E - S, Vector3.UP), S); chef.bras[s][1].global_transform = Transform3D(Basis.looking_at(main - E, Vector3.UP), E); return main

func _chef_vit(dt: float) -> void:
	var r := chef; var a: float = r.t; r.t += dt; var hb: float = L.billot[4]; var o := Vector3(L.chef[0], 0, L.chef[1]); var pl: Car = game.player if game else null
	if a < 2.4: # vise une voiture qui arrive sur le billot, sinon un endroit au hasard
		if a == 0.0: r.z = randf_range(-6.0, 30.0)
		if game:
			var i1 := track_index(Vector3(18, hb, 4)); for c in game.cars: var e: int = i1 - c.ti; if not c.wrecked and e > -9 and e < 34 and c.speed > 5.0: var k := clampi(c.ti + int(c.speed * maxf(0.0, 3.95 - a) * 0.5), i1 - 8, i1 + 11); r.z = track[k].z; break
	var z: float = clampf(r.z, -12.0, 34.0); var haut_ := Vector3(-16.0, 70.0, 24.0 + z * 0.3); var bas_ := Vector3(-15.0, hb + 14.6, z) # la main au-dessus du billot, la lame a plat dessus
	var but: Vector3; var ang: float; var v := 3.0
	if a < 3.3: but = haut_ + Vector3(0, 1.5 * sin(t * 1.6), 0); ang = 1.05 + 0.05 * sin(t * 1.6)
	elif a < 3.95: but = haut_ + Vector3(-5, 7, 0); ang = 1.45; v = 6.0
	elif a < 4.12: var f := pow((a - 3.95) / 0.17, 2.0); but = (haut_ + Vector3(-5, 7, 0)).lerp(bas_, f); ang = lerpf(1.45, 0.0, f); v = 90.0
	elif a < 5.0: but = bas_; ang = 0.0; v = 90.0
	elif a < 5.5: but = bas_ + Vector3(0, 3.0, 0); ang = 0.12; v = 5.0
	else: but = haut_; ang = 1.05; v = 2.6
	var q := 1.0 - exp(-dt * v); r.main = r.main.lerp(but, q) if v < 60.0 else but; r.ang = lerpf(r.ang, ang, q) if v < 60.0 else ang
	var main := _bras(0, r.main, Vector3(0, 0, 1)); var bz := lerpf(0.0, -0.35, clampf(r.ang, 0.0, 1.0)); var av := Vector3(cos(r.ang) * cos(bz), sin(r.ang), sin(bz) * cos(r.ang)).normalized(); r.hache.global_transform = Transform3D(Basis.looking_at(av, Vector3.UP if absf(av.y) < 0.98 else Vector3.LEFT), main)
	var C := Vector3(bas_.x + (LAME.x + LAME.y) * 0.5, hb, z); var al := a > 2.4 and a < 4.12; r.cible.visible = al; r.gyro.light_energy = (7.0 + 7.0 * sin(t * 22.0)) if al else 0.0
	if al: r.cible.transform = Transform3D(Basis.looking_at(Vector3.RIGHT), C + Vector3(0, 0.06, 0)); r.gyro.position = C + Vector3(0, 9, 0)
	if al and not r.cri: r.cri = true; _son1("grognement", o + Vector3(20, 60, 0), 9.0)
	if a >= 4.12 and not r.fait: r.fait = true; _tranche(C)
	if a >= 6.6: r.t = 0.0; r.fait = false; r.cri = false
	# il suit le joueur des yeux, et penche la tete sur sa planche quand il frappe
	var vers := Vector3(40, 0, 10); if pl and is_instance_valid(pl): vers = pl.global_position - o
	var la := clampf(wrapf(atan2(vers.z, vers.x), -PI, PI), -1.25, 1.25); r.regard = lerpf(r.regard, la if not al else 0.1, 1.0 - exp(-dt * 2.2)); r.tete.rotation = Vector3(-0.34 - 0.20 * smoothstep(3.2, 4.1, a) * (1.0 - smoothstep(4.8, 5.6, a)) + 0.03 * sin(t * 1.3), -r.regard, 0.05 * sin(t * 0.9)); r.n.position.y = 0.6 * sin(t * 1.3)

func _tranche(C: Vector3) -> void: ## le hachoir est tombe : C, milieu de la lame, couchee dans l'axe x
	_son1("couperet", C, 11.0); var l := (LAME.y - LAME.x) * 0.5
	for k in 5: var p := C + Vector3((k - 2) * l * 0.42, 0.2, 0); fx.sparks(p, Vector3.UP * 5.0, 24); fx.dust(p, 5, 1.6)
	fx.flash(C + Vector3.UP * 2.0, Color(1.0, 0.7, 0.4), 12.0, 22.0, 0.25); fx.decal("scorch", C, Vector3.UP, 4.0)
	if not game: return
	for k in 6: game.crowd.blast(C + Vector3((k - 2.5) * l * 0.36, 0, 0), 2.6, null)
	for c in game.cars:
		var q: Vector3 = c.global_position - C; var pl: bool = c == game.player
		if absf(q.x) < l + 1.4 and absf(q.z) < 0.9 + c.half.z * absf(c.global_basis.z.z) + c.half.x * absf(c.global_basis.x.z) and q.y < 3.5 and q.y > -1.5:
			c.linear_velocity = Vector3(c.linear_velocity.x * 0.12, -3.0, c.linear_velocity.z * 0.12); var d: float = 60.0 / c.armor * (0.05 if c.tank > 0.0 else 1.0); for k in 3: c.dent(Vector3(randf_range(-0.5, 0.5), c.half.y * 1.9, randf_range(-1.0, 1.0)), Vector3(0, -1, 0), 14.0)
			c.casse.dv_mort = 20.0; c.casse.use("chassis", d * c.fragile.get("chassis", 1.0)); c.hurt(d * 0.45, null); fx.sparks(c.global_position + Vector3.UP, Vector3.UP * 4.0, 60); if pl: game.msg("ÉMINCÉ", Color(1.0, 0.12, 0.05), true); game.shake(1.4)
		elif absf(q.x) < l + 8.0 and absf(q.z) < 12.0 and absf(q.y) < 4.0:
			c.apply_central_impulse((Vector3(0, 0, signf(q.z)) + Vector3.UP * 0.9) * c.mass * 4.4 * (1.0 - absf(q.z) / 12.0)); if pl and c.speed > 8.0 and game.running: game.award("ESQUIVE DU CHEF", 700, 5.0, Color(1.0, 0.85, 0.3))
	for i in range(-3, 4): for j in range(-1, 2): for q in cells.get(_cell(C + Vector3(i * 6.0, 0, j * 6.0)), []).duplicate(): if is_instance_valid(q) and not q.awake and absf(q.global_position.z - C.z) < 6.0: q.wake((q.global_position - C).normalized() * 9.0 + Vector3.UP * 13.0, null)
	if game.player: game.shake(clampf(1.2 - game.player.global_position.distance_to(C) / 75.0, 0.0, 0.9))

# ------------------------------------------------------------------ rouleau a patisserie
var rou: AnimatableBody3D
var rou_m: MeshInstance3D
var rou_t := 0.0
var rou_son: AudioStreamPlayer3D
var rou_l: OmniLight3D
func _rouleau() -> void:
	rou = AnimatableBody3D.new(); rou.sync_to_physics = false; rou.collision_layer = 1; rou.collision_mask = 0; rou.position = Vector3(L.rouleau[0], 4.2, L.rouleau[3]); add_child(rou); rou_m = _add(_m("rouleau").rouleau[0], Transform3D(), rou)
	# des faces verticales : un cylindre plein coincerait les voitures sous lui et les ferait passer a travers le sol. Le corps ne tourne donc pas, seul le modele roule
	for q in [[7.0, 26.0, 0.0], [2.6, 7.6, -17.0], [2.6, 7.6, 17.0]]: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(q[1], 9.0, q[0]); c.shape = s; c.position = Vector3(q[2], 0.4, 0); rou.add_child(c)
	rou_l = _omni(Vector3(L.rouleau[0], 13, -146), Color(1.0, 0.16, 0.05), 0.0, 26.0, self, 1)
func _rouleau_vit(dt: float) -> void:
	rou_t += dt; var per := 7.5; var k := int(rou_t / per); var u := fmod(rou_t, per); var f := smoothstep(2.6, 6.4, u); var sens := 1.0 if k % 2 == 0 else -1.0; var z0: float = L.rouleau[3]; var z1: float = L.rouleau[4]
	var z := lerpf(z0, z1, f if sens > 0.0 else 1.0 - f); var dz := z - rou.position.z; rou.position.z = z; rou_m.rotate_x(dz / 4.2); var v := dz / maxf(dt, 0.001)
	rou_l.light_energy = 6.0 + 6.0 * sin(t * 16.0) if u > 1.3 and u < 5.6 else 0.0; if u > 1.3 and u - dt <= 1.3: _son1("ding", Vector3(L.rouleau[0], 6, -146), 2.0)
	if rou_son: rou_son.volume_db = lerpf(rou_son.volume_db, -1.0 if absf(v) > 1.5 else -50.0, minf(1.0, dt * 6.0))
	if absf(v) < 0.8 or not game: return
	var cr: Crowd = game.crowd; var x0: float = L.rouleau[0]
	if cr and cr.alive.size() >= cr.active: for i in cr.active: if cr.alive[i] == 1 and absf(cr.px[i] - x0) < 13.4 and absf(cr.pz[i] - z - sens * 2.6) < 1.9 and cr.py[i] < 2.0: cr.kill(i, null, Vector3(0, 0.6, v * 0.5), Vector3(0, 0, -2.0), "ROULEAU")
	for c in game.cars:
		var q: Vector3 = c.global_position - rou.position; var pris: bool = absf(q.x) < 14.0 and q.z * sens > 0.0 and absf(q.z) < 3.4 + c.half.z and c.global_position.y < 3.0
		if pris and not c.get_meta("rouleau", false) and not c.wrecked:
			var d: float = 20.0 / c.armor; for j in 2: c.dent(Vector3(randf_range(-0.6, 0.6), c.half.y * 1.8, randf_range(-1.2, 1.2)), Vector3(0, -1, 0), 10.0)
			c.hurt(d, null); c.linear_velocity += Vector3(0, 2.5, sens * 9.0); G.play("crash1", c.global_position, 3.0, 0.8); if c == game.player: game.msg("ABAISSÉ AU ROULEAU", Color(1.0, 0.85, 0.6), true); game.shake(0.9)
		c.set_meta("rouleau", pris)

# ------------------------------------------------------------------ plaques de cuisson
var chaleur := PackedFloat32Array([0.0, 0.0, 0.9, 0.9])
var plq: Array = [] ## lampes des deux plaques de la route
var plq_t := 0.0
func _plaques() -> void:
	for k in 2: var p: Array = L.plaques[k]; plq.append(_omni(Vector3(p[0], 4.0, p[1]), Color(1.0, 0.16, 0.03), 0.0, p[2] * 1.7, self, 1))
	for k in [2, 3]: var p: Array = L.plaques[k]; _omni(Vector3(p[0], 1.0, p[1]), Color(1.0, 0.16, 0.03), 4.0, p[2] * 1.6)
	_feu_plaques()
func _feu_plaques() -> void:
	var P := []; for k in 4: var p: Array = L.plaques[k]; P.append(Vector4(p[0], p[1], p[2], chaleur[k]))
	for m in sol_m: m.set_shader_parameter("plaques", P)
func _plaques_vit(dt: float) -> void:
	plq_t += dt; var per := 11.0
	for k in 2:
		var u := fmod(plq_t + k * per * 0.5, per); var h := smoothstep(3.6, 5.6, u) * (1.0 - smoothstep(9.6, 10.8, u)); chaleur[k] = h * (1.0 if u > 5.4 else 0.6); plq[k].light_energy = h * 11.0
		if u >= 3.6 and u - dt < 3.6: _son1("gaz", Vector3(L.plaques[k][0], 1, L.plaques[k][1]), 3.0)
		if h < 0.75 or not game: continue
		var c0 := Vector3(L.plaques[k][0], 0, L.plaques[k][1]); var r: float = L.plaques[k][2] - 0.6; var cr: Crowd = game.crowd
		if cr and cr.alive.size() >= cr.active: for i in cr.active: if cr.alive[i] == 1 and cr.py[i] < 2.0 and Vector2(cr.px[i] - c0.x, cr.pz[i] - c0.z).length_squared() < r * r and randf() < dt * 3.0: fx.fire(Vector3(cr.px[i], 0.8, cr.pz[i]), Vector3.UP, 5, 0.5); cr.kill(i, null, Vector3(randf_range(-2, 2), 5.0, randf_range(-2, 2)), Vector3(0, 0, -2.0), "PLAQUE")
		for c in game.cars:
			if c.wrecked or c.grounded == 0: continue
			var q: Vector3 = c.global_position - c0; if q.y > 2.0 or Vector2(q.x, q.z).length() > r: continue
			c.hurt(6.5 * dt / c.armor, null); if randf() < dt * 26.0: var w: Vector3 = c.global_transform * Vector3(signf(randf() - 0.5) * c.half.x, 0.1, signf(randf() - 0.5) * c.half.z * 0.7); fx.fire(w, c.linear_velocity * 0.3 + Vector3.UP * 1.5, 2, 0.45)
			if c == game.player: if t - _gril > 4.0: game.msg("SAISI SUR LES DEUX FACES", Color(1.0, 0.45, 0.1)); _son1("friture1", c.global_position, 2.0)
			if c == game.player: _gril = t
	_feu_plaques()
var _gril := -9.0

# ------------------------------------------------------------------ couteaux qui tombent
var lames: Array = [] ## {n, body, etat, t, a, b}
var lame_t := 3.0
func _lames() -> void:
	var B := Transform3D(Basis(Vector3.UP, PI), Vector3(-78, 52, 176)); _boite("bois", B, Vector3(66, 5, 2.4)); _boite("noir_b", B * Transform3D(Basis(), Vector3(0, 0, 1.4)), Vector3(64, 2.0, 0.6)); for s in [-1.0, 1.0]: _boite("inox", B * Transform3D(Basis(), Vector3(s * 28.0, 5.6, -4.0)), Vector3(1.0, 11.0, 1.0))
	for k in 6:
		var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 0; b.collision_mask = 0; b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(5.0, 20.0, 1.0); c.shape = s; c.position.y = 10.0; b.add_child(c); add_child(b); _add(_m("couteau").couteau[0], Transform3D(), b)
		var X := Transform3D(Basis(), Vector3(-105.0 + k * 10.8, 34.0, 173.6)); b.transform = X; var p := PlaneMesh.new(); p.size = Vector2(6, 6); var m := ShaderMaterial.new(); m.shader = G.shader("turbo"); m.set_shader_parameter("couleur", Color(1.0, 0.0, 0.0)); var mi := _add(p, Transform3D()); mi.material_override = m; mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lames.append({"n": b, "etat": 0, "t": 0.0, "x": X, "but": Vector3.ZERO, "rot": 0.0, "cible": mi})
func _lames_vit(dt: float) -> void:
	lame_t -= dt
	if lame_t <= 0.0:
		lame_t = randf_range(2.6, 4.6); var libres := lames.filter(func(q): return q.etat == 0)
		if not libres.is_empty() and game and not game.cars.is_empty(): # il en tombe un devant une voiture qui passe, le joueur de preference
			var l: Dictionary = libres[randi() % libres.size()]; var c: Car = null; for q: Car in game.cars: if not q.wrecked and q.ti > 2 and q.ti < 66 and q.speed > 6.0 and (c == null or q == game.player or (c != game.player and randf() < 0.3)): c = q
			var i := randi_range(14, 70); if c: i = clampi(c.ti + int(c.speed * 1.75 * 0.5), 10, 78)
			l.but = track[i] + cote[i] * randf_range(-4.6, 4.6); l.rot = atan2(-tdir[i].x, -tdir[i].z) + randf_range(-0.5, 0.5); l.etat = 1; l.t = 0.0; l.cible.transform = Transform3D(Basis(), l.but + Vector3(0, 0.05, 0)); l.cible.visible = true; _son1("lame", l.n.position, 2.0)
	for l in lames:
		if l.etat == 0: continue
		l.t += dt; var n: AnimatableBody3D = l.n; var X: Transform3D = l.x; var B := Basis(Vector3.UP, l.rot) * Basis(Vector3.BACK, 0.12)
		match l.etat:
			1: # il se decroche, vole, et se plante
				if l.t < 0.45: n.transform = Transform3D(Basis(Vector3.BACK, sin(l.t * 40.0) * 0.05), X.origin)
				else:
					var f := minf(1.0, (l.t - 0.45) / 1.30); var p := X.origin.lerp(l.but - Vector3(0, 1.6, 0), f); p.y = lerpf(X.origin.y, -1.6, f * f) + 9.0 * f * (1.0 - f); var mil := Vector3(0, 13, 0); var R := B * Basis(Vector3.RIGHT, (1.0 - f) * TAU * 2.0); n.transform = Transform3D(R, p + mil - R * mil)
					if f >= 1.0: l.etat = 2; l.t = 0.0; l.cible.visible = false; n.transform = Transform3D(B, l.but - Vector3(0, 1.6, 0)); _plante(l)
			2: # plante dans la route : un obstacle
				var w := exp(-l.t * 3.0) * 0.10; n.transform = Transform3D(B * Basis(Vector3.RIGHT, sin(l.t * 34.0) * w), l.but - Vector3(0, 1.6, 0)); n.collision_layer = 1 if l.t > 0.08 else 0
				if l.t > 6.5: l.etat = 3; l.t = 0.0; n.collision_layer = 0
			3: # l'aimant le rappelle
				var f := smoothstep(0.0, 1.0, l.t / 2.4); n.transform = Transform3D(Basis(B.get_rotation_quaternion().slerp(X.basis.get_rotation_quaternion(), f)), (l.but - Vector3(0, 1.6, 0)).lerp(X.origin, f) + Vector3(0, sin(PI * f) * 16.0, 0)); if l.t >= 2.4: l.etat = 0; n.transform = X
func _plante(l: Dictionary) -> void:
	var p: Vector3 = l.but; _son1("plante", p, 6.0); fx.sparks(p + Vector3.UP * 0.3, Vector3.UP * 5.0, 40); fx.dust(p, 6, 1.4); game.crowd.blast(p, 2.6, null); var ax := Basis(Vector3.UP, l.rot).x
	for c in game.cars:
		var q: Vector3 = c.global_position - p; q.y = 0.0
		if absf(q.dot(ax)) < 2.2 + c.half.x and absf(q.dot(ax.cross(Vector3.UP))) < c.half.z * 0.9:
			var d: float = 34.0 / c.armor * (0.05 if c.tank > 0.0 else 1.0); for k in 3: c.dent(Vector3(randf_range(-0.4, 0.4), c.half.y * 1.9, randf_range(-0.8, 0.8)), Vector3(0, -1, 0), 12.0)
			c.casse.dv_mort = 14.0; c.casse.use("chassis", d * c.fragile.get("chassis", 1.0)); c.hurt(d * 0.5, null); c.apply_central_impulse((q.normalized() + Vector3.UP * 0.5) * c.mass * 6.0); fx.sparks(c.global_position + Vector3.UP, Vector3.UP * 4.0, 50); if c == game.player: game.msg("PIQUÉ AU VIF", Color(1.0, 0.12, 0.05), true); game.shake(1.1)
		elif c == game.player and q.length() < 8.0 and c.speed > 8.0 and game.running: game.award("ESQUIVE DU COUTEAU", 400, 5.0, Color(0.8, 0.95, 1.0))

# ------------------------------------------------------------------ arche, beignet, rampes, guinguettes, lampes
func _monuments() -> void:
	var X := Transform3D(Basis.looking_at(tdir[0]), track[0]); _add(_m("arche").arche[0], X); var tx := text("LA CUISINE GÉANTE ", 1.75, G.neon(Color(1.0, 0.13, 0.03), 2.8, 0.0, 0.0), 0.12, G.f_cui); var k := minf(1.0, 12.2 / tx.get_aabb().size.x)
	for s in [-1.0, 1.0]: _mur(X * Transform3D(Basis(), Vector3(s * 9.6, 6, 0)), Vector3(3.6, 12, 3.6)); _omni(X * Vector3(s * 7.4, 6.5, 0), CHAUD, 4.0, 17.0); _add(tx, X * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI).scaled(Vector3(k, k, 1.0)), Vector3(0, 8.6, s * 0.32)))
	var A := Transform3D(Basis(), Vector3(L.anneau[0], 6.0, L.anneau[1])); var bg := _add(_m("beignet").beignet[0], A); _spin(bg, Vector3.BACK, 0.35); ring_pos = A.origin; ring_dir = Vector3(0, 0, 1); _omni(ring_pos, Color(1.0, 0.45, 0.65), 5.0, 18.0, self, 1)
	for s in [-1.0, 1.0]: _bl("bois_c", Vector3(A.origin.x + s * 5.9, 3.0, A.origin.z), Vector3(0.4, 6.0, 0.4), true)
	for r in L.rampes: var Y := Transform3D(Basis(Vector3.UP, deg_to_rad(r[2])), Vector3(r[0], 0, r[1])); _add(_m("rampe_fromage").rampe_dur[0], Y); _tri(_m("rampe_fromage").rampe_dur[0], Y); _omni(Y * Vector3(0, 5.0, 2.0), CHAUD, 3.0, 13.0)

func _stand(o: Array) -> void:
	var p := Vector3(o[1], height(o[1], o[2]), o[2]); var X := Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), p); var E: Array = GUINGUETTES[o[0]]; var n := Node3D.new(); n.transform = X; add_child(n); _add(_m(o[0]).stand_dur[0], Transform3D(), n, 230.0)
	var tx := text(E[0], 0.80, G.neon(E[1], 2.0, 0.0, 0.10), 0.04, G.f_cui); var k := minf(1.0, 4.5 / tx.get_aabb().size.x); _add(tx, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(k, k, 1.0)), Vector3(0, 3.24, -1.70)), n, 130.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := _mur(X * Transform3D(Basis(), Vector3(0, 1.8, 0)), Vector3(5.4, 3.6, 3.1)); var l := _omni(Vector3(0, 2.4, -1.2), E[1], 3.0, 9.0, n); l.distance_fade_begin = 45.0 if low else 75.0; _ombre(l); var d := {"pos": p, "x": X, "node": n, "body": b, "light": l, "kind": o[0], "alive": true}; stands.append(d); b.set_meta("stand", d)

func _lampe(b: Prop) -> OmniLight3D: return _omni(Vector3(0, 5.2, 0), Color(1.0, 0.58, 0.24), 5.0, 16.0, b)
## trois suspensions au-dessus du billot, et une rangee au-dessus du depart
func _suspensions() -> void:
	for q in [Vector3(34, 88, -34), Vector3(52, 88, 12), Vector3(30, 88, 48), Vector3(-30, 78, 146), Vector3(30, 78, 146), Vector3(90, 78, 140), Vector3(146, 80, 60), Vector3(146, 80, 112), Vector3(-60, 80, -140), Vector3(60, 80, -140)]:
		var c := CylinderMesh.new(); c.top_radius = 2.0; c.bottom_radius = 12.0; c.height = 9.0; c.radial_segments = 28; c.cap_bottom = false; var m: StandardMaterial3D = G.mat("tint").duplicate(); m.albedo_color = Color(0.48, 0.03, 0.02) if absf(q.z) < 60.0 and q.x < 60.0 else Color(0.03, 0.20, 0.17); m.cull_mode = BaseMaterial3D.CULL_DISABLED; c.material = m; _add(c, Transform3D(Basis(), q)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := SphereMesh.new(); s.radius = 3.0; s.height = 6.0; s.material = G.mat("fil"); _add(s, Transform3D(Basis(), q - Vector3(0, 3.0, 0))); _bl("noir_b", q + Vector3(0, 44, 0), Vector3(0.5, 80, 0.5))
		var l := SpotLight3D.new(); l.light_color = Color(1.0, 0.76, 0.48); l.light_energy = 17.0; l.spot_range = 130.0; l.spot_angle = 46.0; l.spot_attenuation = 0.8; l.light_volumetric_fog_energy = 1.3; l.position = q - Vector3(0, 3, 0); l.rotation.x = -PI * 0.5; add_child(l); lights.append(l)

func _sons() -> void:
	_son("hotte", -20.0); rou_son = _son("roule", -50.0, rou, Vector3.ZERO, 16.0); _son("eau", -2.0, self, Vector3((L.evier[0] + L.evier[1]) * 0.5, -4, -158), 16.0); _son("friture", -2.0, self, Vector3(L.plaques[2][0], 4, L.plaques[2][1]), 14.0); _son("bouillon", -2.0, self, Vector3(L.plaques[3][0], 8, L.plaques[3][1]), 14.0); _son("frigo", -4.0, self, Vector3(153, 20, -69), 16.0)
	for o in L.gros: if o[0] == "mixeur": _son("mixeur", -9.0, self, Vector3(o[1], 12, o[2]), 10.0)

func _probes() -> void:
	if G.demo.has("vite"): return
	for q in [[0, 146, 230, 84], [-146, 90, 84, 100], [-146, 6, 84, 130], [-140, -110, 90, 100], [-40, -146, 130, 84], [70, -146, 110, 84], [153, -69, 30, 54], [150, -130, 78, 70], [146, 60, 84, 180], [20, 4, 90, 94], [84, -14, 46, 30]]:
		var r := ReflectionProbe.new(); r.size = Vector3(q[2], 60, q[3]); r.position = Vector3(q[0], 12.0 + height(q[0], q[1]) * float(height(q[0], q[1]) > -1.0), q[1]); r.origin_offset = Vector3(0, -6.0, 0); r.update_mode = ReflectionProbe.UPDATE_ONCE; r.max_distance = 260.0; r.cull_mask = 1; r.intensity = 1.0; r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; r.blend_distance = 8.0; add_child(r)

var _pain := 0.0
var _vap := 0.0
func _process(dt: float) -> void:
	t += dt; for a in anim: a[0].rotate_object_local(a[1], a[2] * dt)
	_pain += dt; if _pain > 9.0: _pain = 0.0
	if _pain < 2.2 and _pain - dt <= 0.0 and not tartines.is_empty(): G.play("ding", tartines[0][1].origin + Vector3.UP * 12.0, 4.0, 1.2)
	for q in tartines: # les tartines sautent du grille-pain
		var u := clampf(_pain / 2.2, 0.0, 1.0); var T: Transform3D = q[1]; q[0].transform = Transform3D(T.basis * Basis(Vector3.BACK, q[2] * sin(u * TAU)), T.origin + Vector3(0, 74.0 * u * (1.0 - u), 0))
	_vap -= dt; if _vap <= 0.0 and fx and game: # vapeur de la casserole, brume du frigo
		_vap = 0.16; var cam := get_viewport().get_camera_3d(); if not cam: return
		for q in [[Vector3(L.plaques[3][0], 12, L.plaques[3][1]), 7.0, 5.0], [Vector3(153, 0.6, -69), 24.0, 0.4]]: if cam.global_position.distance_to(q[0]) < 110.0: fx.smoke(q[0] + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * Vector3(minf(q[1], 10.0), 0, q[1]), Vector3.UP * q[2], 1)

func _physics_process(dt: float) -> void:
	_chef_vit(dt); _rouleau_vit(dt); _plaques_vit(dt); _lames_vit(dt); if not game: return
	_turbos_vit(dt)
