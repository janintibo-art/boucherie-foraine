extends Node
## Reglages, commandes, sons, matieres et ressources partagees.
const VERSION := "v6" ## affichee au menu et reprise par GitHub pour nommer la version publiee
const SAVE := "user://boucherie.cfg" ## reglages, communs a toutes les parties
const PARTIE := "user://partie_%d.cfg" ## une partie : credits, garage, evolutions, records
const PARTIES := 3
## ce qui appartient a la partie (valeurs d'une partie neuve) ; tout le reste de cfg est un reglage
const PERSO := {"voiture": 0, "circuit": 0, "difficulte": 1, "banque": 0, "blindage": 0, "moteur": 0, "pneus": 0, "meilleur": 0, "meilleur1": 0, "meilleur2": 0, "evo": {}, "choix": [], "pieces": 0, "victoires": 0, "courses": 0, "casses": 0, "pietons": 0, "temps": 0.0, "date": "", "tournee": 0, "tournees": 0, "gagnes": []}
const CARS := ["faucheuse", "corbillard", "glacier", "tamponneuse", "barbapapa", "bolide", "bus", "eboueur", "depanneur", "friteuse"]
const BASE := 6 ## les premiers sont a tout le monde ; les autres se gagnent au championnat (tournee.gd)
const SPECS := {
	"faucheuse": {"nom": "LA FAUCHEUSE", "txt": "Lame de chasse-victimes, V8 compressé, aucune pitié.", "mass": 1500.0, "acc": 14.5, "vmax": 66.0, "grip": 1.70, "armor": 1.0, "c1": Color(0.52, 0.015, 0.02), "c2": Color(0.02, 0.02, 0.022), "m": 0.55},
	"corbillard": {"nom": "LE CORBILLARD EXPRESS", "txt": "Il livre le client avant même de l'avoir ramassé.", "mass": 2100.0, "acc": 11.8, "vmax": 60.0, "grip": 1.55, "armor": 1.45, "c1": Color(0.022, 0.02, 0.035), "c2": Color(0.09, 0.02, 0.13), "m": 0.6},
	"glacier": {"nom": "LE GLACIER DU DIABLE", "txt": "Parfum du jour : piéton. Supplément coulis offert.", "mass": 2600.0, "acc": 11.0, "vmax": 54.0, "grip": 1.50, "armor": 1.7, "c1": Color(0.62, 0.40, 0.46), "c2": Color(0.10, 0.42, 0.48), "m": 0.1},
	"tamponneuse": {"nom": "TAMPONNEUSE XXL", "txt": "Échappée de son manège. Rebondit, tamponne, recommence.", "mass": 1350.0, "acc": 13.8, "vmax": 58.0, "grip": 1.75, "armor": 1.35, "c1": Color(0.02, 0.17, 0.62), "c2": Color(0.65, 0.42, 0.02), "m": 0.65},
	"barbapapa": {"nom": "MONSTRE À PAPA", "txt": "Trois tonnes de sucre filé sur pneus de tracteur.", "mass": 3200.0, "acc": 11.2, "vmax": 52.0, "grip": 1.60, "armor": 2.1, "c1": Color(0.62, 0.06, 0.32), "c2": Color(0.03, 0.03, 0.035), "m": 0.35},
	"bolide": {"nom": "LE BOLIDE À BOZO", "txt": "Petit, nerveux, avec une clé dans le dos et un grain.", "mass": 1100.0, "acc": 16.0, "vmax": 68.0, "grip": 1.80, "armor": 0.75, "c1": Color(0.68, 0.36, 0.01), "c2": Color(0.50, 0.02, 0.03), "m": 0.3},
	"bus": {"nom": "LE BUS DE RAMASSAGE", "txt": "Il ramasse tout le monde. Personne ne descend.", "don": "Les piétons écrasés rapportent moitié plus.", "mass": 3400.0, "acc": 11.6, "vmax": 56.0, "grip": 1.55, "armor": 2.2, "nez": 0.35, "cm": 0.52, "c1": Color(0.74, 0.37, 0.008), "c2": Color(0.02, 0.02, 0.022), "m": 0.1},
	"eboueur": {"nom": "L'ÉBOUEUR", "txt": "Tri sélectif : les os d'un côté, le reste de l'autre.", "don": "Chaque piéton broyé répare un peu la tôle.", "mass": 4000.0, "acc": 11.3, "vmax": 57.0, "grip": 1.55, "armor": 2.4, "nez": 0.55, "cm": 0.55, "c1": Color(0.13, 0.36, 0.02), "c2": Color(0.018, 0.02, 0.026), "m": 0.35},
	"depanneur": {"nom": "LE DÉPANNEUR", "txt": "Il arrive toujours juste après l'accident. Souvent un peu avant.", "don": "Le dépannage coûte moitié prix.", "mass": 3700.0, "acc": 12.4, "vmax": 59.0, "grip": 1.65, "armor": 2.5, "nez": 0.60, "cm": 0.80, "c1": Color(0.52, 0.47, 0.37), "c2": Color(0.36, 0.012, 0.012), "m": 0.15},
	"friteuse": {"nom": "LA FRITEUSE", "txt": "Portion individuelle, familiale, ou carambolage.", "don": "Les véhicules que tu percutes continuent de cuire.", "mass": 3900.0, "acc": 12.6, "vmax": 59.0, "grip": 1.62, "armor": 2.6, "nez": 0.60, "cm": 0.55, "c1": Color(0.56, 0.018, 0.012), "c2": Color(0.024, 0.020, 0.020), "m": 0.25},
}
const UPS := [["blindage", "BLINDAGE", "Encaisse mieux les chocs"], ["moteur", "MOTEUR", "Accélère plus fort, roule plus vite"], ["pneus", "PNEUS", "Accroche mieux dans les virages"]]
var vr := false
var sans_casque := false
var demo := {}
var course := -1 ## course du championnat en cours (tournee.gd), -1 en course libre
var cfg := {"partie": 1, "tournee": 0, "tournees": 0, "gagnes": [], "evo": {}, "choix": [], "pieces": 0, "victoires": 0, "courses": 0, "casses": 0, "pietons": 0, "temps": 0.0, "date": "", "voiture": 0, "banque": 0, "blindage": 0, "moteur": 0, "pneus": 0, "qualite": 2, "musique": 7, "effets": 9, "gore": 2, "difficulte": 1, "secousses": 1, "plein_ecran": 1, "vignette": 1, "horizon": 1, "meilleur": 0, "meilleur1": 0, "meilleur2": 0, "circuit": 0}
## les circuits au choix : noms, phrases, couleurs du menu et de l'affichage de course
const CIRCUITS := [
	{"nom": "FÊTE FORAINE", "titre": ["BOUCHERIE", "FORAINE"], "txt": "La nuit, la brume, la grande roue, et des clowns sous les roues.", "charge": ["On ouvre les grilles", "On réveille les clowns", "Entrez, entrez"], "clair": Color(1.0, 0.90, 0.72), "vif": Color(0.86, 0.05, 0.04), "etiq": Color(0.95, 0.58, 0.43), "or": Color(1.0, 0.80, 0.30), "fond": Color(0.025, 0.006, 0.018), "barre": Color(0.62, 0.02, 0.03)},
	{"nom": "NÉO-BOUCHERIE", "titre": ["NÉO", "BOUCHERIE"], "txt": "Pluie acide, tube la tête en bas, et un robot boucher en plein sur la route.", "charge": ["On allume les néons", "On branche les androïdes", "Bienvenue en ville"], "clair": Color(0.78, 0.97, 1.0), "vif": Color(1.0, 0.08, 0.42), "etiq": Color(0.30, 0.86, 1.0), "or": Color(1.0, 0.86, 0.20), "fond": Color(0.010, 0.008, 0.040), "barre": Color(0.66, 0.02, 0.32)},
	{"nom": "LA CUISINE GÉANTE", "titre": ["LA CUISINE", "GÉANTE"], "txt": "Un centimètre vaut un mètre. Le chef est un cochon, et il a faim de vengeance.", "charge": ["On allume la hotte", "On fait descendre les cuistots", "À table"], "clair": Color(1.0, 0.95, 0.82), "vif": Color(0.93, 0.13, 0.04), "etiq": Color(1.0, 0.74, 0.30), "or": Color(1.0, 0.82, 0.22), "fond": Color(0.030, 0.014, 0.006), "barre": Color(0.66, 0.07, 0.01)}]
func circuit() -> Dictionary: return CIRCUITS[cfg.circuit]
func record_cle() -> String: return ["meilleur", "meilleur1", "meilleur2"][cfg.circuit]
## le decor du circuit choisi
func monde() -> World: return World.new() if cfg.circuit == 0 else load("res://scripts/%s.gd" % ["", "ville", "cuisine"][cfg.circuit]).new()
var car_info := {}
var f_title: FontFile
var f_sign: FontFile
var f_ui: FontFile
var f_bold: FontFile
var f_neo: FontFile ## enseignes et titres de Neo-Boucherie
var f_cui: FontFile ## et de la cuisine geante
var _tex := {}
var _snd := {}
var _mat := {}
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _i3 := 0
var _i2 := 0
var _last := {}
var music: AudioStreamPlayer

func _init() -> void:
	vr = OS.has_feature("vr") or "--vr" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			demo[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if vr: cfg.qualite = 1
	if demo.is_empty(): _charge()
	cfg.circuit = clampi(int(demo.get("circuit", cfg.circuit)), 0, CIRCUITS.size() - 1)
	f_title = load("res://assets/fonts/Creepster-Regular.ttf")
	f_sign = load("res://assets/fonts/Rye-Regular.ttf")
	f_ui = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	f_bold = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	f_neo = load("res://assets/fonts/Audiowide-Regular.ttf"); f_cui = load("res://assets/fonts/Bangers-Regular.ttf")
	car_info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cars/cars.json"))
	_buses(); _inputs()
	for i in 28:
		var p := AudioStreamPlayer3D.new(); p.bus = "Effets"; p.unit_size = 9.0; p.max_distance = 160.0; p.attenuation_filter_cutoff_hz = 9000.0; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(p); _p3.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new(); p.bus = "Effets"; add_child(p); _p2.append(p)
	music = AudioStreamPlayer.new(); music.bus = "Musique"; add_child(music)
	apply_cfg()

## chaque circuit a ses grandes lettres : [police, taille]
func lettres(f: Font, z: float) -> Array:
	if cfg.circuit == 0 or (f != f_title and f != f_sign): return [f, z]
	return [f_neo, z * (0.64 if f == f_title else 0.84)] if cfg.circuit == 1 else [f_cui, z * (0.92 if f == f_title else 1.06)]
## dossier du jeu (a cote du .exe) s'il accepte l'ecriture, sinon le dossier personnel
var _dos := ""
func ecrit(ci: CanvasItem, S: float, f: Font, p: Vector2, s: String, z: float, c: Color, al := 0, out := 0.0) -> float: ## texte des menus et de la course ; les grandes lettres deviennent des neons dans la ville
	var neo: bool = cfg.circuit == 1 and (f == f_title or f == f_sign); var q_ := lettres(f, z); f = q_[0]; z = q_[1]
	var sz := maxi(4, int(z * S)); var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var q := p - Vector2([0.0, w * 0.5, w][al], 0.0)
	if neo and sz > 26:
		for k in [[0.42, 0.07], [0.27, 0.11], [0.15, 0.20]]: ci.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(sz * k[0]), Color(c.r, c.g, c.b, c.a * k[1]))
		out = maxf(1.0, out * 0.45)
	if out > 0.0: ci.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(out * S), Color(0.02, 0.0, 0.01, c.a * 0.92))
	ci.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c.lerp(Color(1, 1, 1, c.a), 0.28) if neo and sz > 26 else c); return w

func dossier() -> String:
	if _dos != "": return _dos
	_dos = OS.get_executable_path().get_base_dir() if not OS.has_feature("editor") else OS.get_user_data_dir()
	var f := FileAccess.open(_dos.path_join("mesures.txt"), FileAccess.WRITE)
	if f == null: _dos = OS.get_user_data_dir()
	return _dos

## la qualite d'image est retenue a part pour la VR ; credits, voitures et ameliorations sont communs
func _ck(k: String) -> String: return "qualite_vr" if vr and k == "qualite" else k
func save() -> bool:
	if not demo.is_empty(): return true
	var c := _lit(SAVE); if c == null: c = ConfigFile.new() # garde les reglages de l'autre version (PC ou VR)
	for k in cfg:
		if not PERSO.has(k): c.set_value("jeu", _ck(k), cfg[k])
		elif c.has_section_key("jeu", k): c.erase_section_key("jeu", k) # avant la v4, la partie etait rangee ici
	var p := ConfigFile.new(); cfg.date = Time.get_datetime_string_from_system(false, true)
	for k in PERSO: p.set_value("partie", k, cfg[k])
	return _range(PARTIE % cfg.partie, p) and _range(SAVE, c)

## lit un fichier de sauvegarde, ou sa copie de secours s'il manque ou s'il est abime
func _lit(chemin: String) -> ConfigFile:
	for q in [chemin, chemin + ".bak"]:
		var c := ConfigFile.new(); if FileAccess.file_exists(q) and c.load(q) == OK and c.get_sections().size() > 0: return c
	return null
## ecrit a cote puis remplace : une coupure de courant ne peut pas abimer la sauvegarde
func _range(chemin: String, c: ConfigFile) -> bool:
	if c.save(chemin + ".tmp") != OK: return false
	if FileAccess.file_exists(chemin): DirAccess.copy_absolute(chemin, chemin + ".bak")
	return DirAccess.rename_absolute(chemin + ".tmp", chemin) == OK

func _charge() -> void:
	var c := _lit(SAVE)
	if c: for k in cfg: cfg[k] = c.get_value("jeu", _ck(k), cfg[k])
	cfg.partie = clampi(int(cfg.partie), 1, PARTIES); var p := _lit(PARTIE % cfg.partie)
	if p: _ouvre(p)
	elif cfg.partie > 1: _neuve() # la partie 1 reprend l'ancienne sauvegarde unique, lue juste au-dessus
func _neuve() -> void: for k in PERSO: cfg[k] = PERSO[k].duplicate(true) if PERSO[k] is Dictionary or PERSO[k] is Array else PERSO[k]
func _ouvre(p: ConfigFile) -> void:
	_neuve(); for k in PERSO: var v = p.get_value("partie", k, cfg[k]); if typeof(v) == typeof(cfg[k]) or v is float and cfg[k] is int: cfg[k] = v
	cfg.voiture = clampi(int(cfg.voiture), 0, CARS.size() - 1); if cfg.voiture >= BASE and CARS[cfg.voiture] not in cfg.gagnes: cfg.voiture = 0
	cfg.circuit = clampi(int(cfg.circuit), 0, CIRCUITS.size() - 1); cfg.difficulte = clampi(int(cfg.difficulte), 0, 2)
## resume d'une partie pour le menu, vide si elle n'a jamais servi
func resume(n: int) -> Dictionary:
	if n == cfg.partie: return cfg if cfg.courses > 0 or cfg.banque > 0 or cfg.date != "" else {}
	var p := _lit(PARTIE % n); if p == null: return {}
	var o := {}; for k in PERSO: o[k] = p.get_value("partie", k, PERSO[k])
	return o
func change_partie(n: int) -> void:
	save(); cfg.partie = n; var p := _lit(PARTIE % n)
	if p: _ouvre(p)
	else: _neuve()
func efface_partie(n: int) -> void:
	for q in ["", ".bak", ".tmp"]: if FileAccess.file_exists(PARTIE % n + q): DirAccess.remove_absolute(PARTIE % n + q)
	if n == cfg.partie: _neuve()

func _buses() -> void:
	for n in ["Musique", "Effets"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var l := AudioEffectHardLimiter.new(); l.ceiling_db = -0.5; AudioServer.add_bus_effect(0, l)
	var r := AudioEffectReverb.new(); r.room_size = 0.55; r.wet = 0.10; r.dry = 1.0; r.damping = 0.6; AudioServer.add_bus_effect(AudioServer.get_bus_index("Effets"), r)

func apply_cfg() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musique"), linear_to_db(pow(cfg.musique / 10.0, 1.6) * 0.7 + 0.00001))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effets"), linear_to_db(pow(cfg.effets / 10.0, 1.4) + 0.00001))
	if DisplayServer.get_name() != "headless" and demo.is_empty() and not vr:
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.plein_ecran else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)

func key(a: String, keys: Array, btn := [], axes := []) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a, 0.15)
	for k in keys:
		var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for b in btn:
		var e := InputEventJoypadButton.new(); e.button_index = b; e.device = -1; InputMap.action_add_event(a, e)
	for x in axes:
		var e := InputEventJoypadMotion.new(); e.axis = x[0]; e.axis_value = x[1]; e.device = -1; InputMap.action_add_event(a, e)

func _inputs() -> void:
	# touches physiques : ZQSD sur un clavier AZERTY = WASD sur un QWERTY
	key("gaz", [KEY_W, KEY_UP], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	key("frein", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	key("gauche", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	key("droite", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	key("frein_main", [KEY_SPACE], [JOY_BUTTON_A])
	key("nitro", [KEY_SHIFT], [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
	key("reparer", [KEY_BACKSPACE, KEY_E], [JOY_BUTTON_Y])
	key("replacer", [KEY_R], [JOY_BUTTON_BACK])
	key("camera", [KEY_C], [JOY_BUTTON_X])
	key("arriere", [KEY_V], [JOY_BUTTON_RIGHT_STICK])
	key("klaxon", [KEY_H], [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_LEFT_SHOULDER])
	key("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	key("m_haut", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	key("m_bas", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	key("m_gauche", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	key("m_droite", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	key("m_ok", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A])
	key("m_retour", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B])

func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/tex/%s.png" % n)
	return _tex[n]

func snd(n: String, loop := false) -> AudioStream:
	var k := n + ("*" if loop else "")
	if _snd.has(k): return _snd[k]
	var p := "res://assets/snd/%s.wav" % n
	if not ResourceLoader.exists(p): p = "res://assets/snd/%s.ogg" % n
	var s: AudioStream = load(p)
	if loop:
		s = s.duplicate()
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate) - 1
		else: s.loop = true
	_snd[k] = s
	return s

## son ponctuel ; gap = delai minimal entre deux memes sons
func play(n: String, pos = null, db := 0.0, pitch := 1.0, gap := 0.03) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if t - _last.get(n, -9.0) < gap: return
	_last[n] = t
	if pos == null:
		var p := _p2[_i2]; _i2 = (_i2 + 1) % _p2.size(); p.stream = snd(n); p.volume_db = db; p.pitch_scale = pitch; p.play()
	else:
		var p := _p3[_i3]; _i3 = (_i3 + 1) % _p3.size(); p.stream = snd(n); p.volume_db = db; p.pitch_scale = pitch; p.global_position = pos; p.play()

func shader(n: String) -> Shader: return load("res://shaders/%s.gdshader" % n)

func neon(c: Color, e := 5.0, chase := 0.0, fl := 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader("neon")
	m.set_shader_parameter("color", c); m.set_shader_parameter("energy", e * 0.55); m.set_shader_parameter("chase", chase); m.set_shader_parameter("flicker", fl)
	return m

func std(c: Color, r := 0.6, m := 0.0, grime := true, scale := 0.35) -> StandardMaterial3D:
	var s := StandardMaterial3D.new(); s.albedo_color = c; s.roughness = r; s.metallic = m
	if grime:
		s.uv1_triplanar = true; s.uv1_scale = Vector3.ONE * scale; s.albedo_texture = tex("grime"); s.roughness_texture = tex("rough"); s.roughness = minf(1.0, r * 1.5)
	return s

## matieres du decor, par nom de matiere du modele 3D
func mat(n: String) -> Material:
	if _mat.has(n): return _mat[n]
	var m: Material
	match n:
		"neon": m = neon(Color(0.02, 0.85, 1.0), 4.2)
		"neon2": m = neon(Color(1.0, 0.03, 0.42), 4.2)
		"neon_v": m = neon(Color(0.12, 1.0, 0.10), 4.0)
		"bulb": m = neon(Color(1.0, 0.56, 0.20), 4.6, 2.2, 0.08)
		"fil": m = neon(Color(1.0, 0.60, 0.24), 5.5, 0.0, 0.0)
		"headlight": m = neon(Color(1.0, 0.93, 0.78), 7.0, 0.0, 0.0)
		"taillight": m = neon(Color(1.0, 0.02, 0.01), 5.0, 0.0, 0.0)
		"fenetre": m = neon(Color(1.0, 0.45, 0.08), 1.6, 0.0, 0.6)
		"oeil": m = neon(Color(1.0, 0.62, 0.02), 3.2, 0.0, 0.0)
		"nez": m = neon(Color(1.0, 0.02, 0.01), 1.7, 0.0, 0.0)
		"wood", "planche", "ecorce", "ardoise":
			var c: Color = {"wood": Color(0.42, 0.24, 0.12), "planche": Color(0.34, 0.22, 0.15), "ecorce": Color(0.14, 0.11, 0.09), "ardoise": Color(0.13, 0.12, 0.20)}[n]
			m = std(c, 0.8, 0.0, true, 0.42); m.albedo_texture = tex("wood"); m.normal_enabled = true; m.normal_texture = tex("wood_n"); m.normal_scale = 0.9
		"canvas_r", "canvas_w":
			m = std(Color(0.52, 0.022, 0.03) if n == "canvas_r" else Color(0.74, 0.66, 0.52), 0.8, 0.0, true, 0.09); m.backlight_enabled = true; m.backlight = Color(0.30, 0.02, 0.02) if n == "canvas_r" else Color(0.34, 0.27, 0.18); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"metal": m = std(Color(0.40, 0.40, 0.42), 0.36, 0.9)
		"chrome": m = std(Color(0.85, 0.85, 0.87), 0.10, 1.0, false)
		"gold": m = std(Color(0.85, 0.52, 0.15), 0.26, 1.0)
		"dark": m = std(Color(0.03, 0.03, 0.036), 0.5, 0.3)
		"black": m = std(Color(0.004, 0.004, 0.005), 0.95, 0.0, false)
		"white": m = std(Color(0.70, 0.68, 0.62), 0.42)
		"red": m = std(Color(0.52, 0.02, 0.02), 0.36)
		"yellow": m = std(Color(0.80, 0.48, 0.03), 0.4)
		"blue": m = std(Color(0.03, 0.13, 0.50), 0.4)
		"green": m = std(Color(0.03, 0.26, 0.08), 0.5)
		"pink": m = std(Color(0.80, 0.18, 0.40), 0.55)
		"purple": m = std(Color(0.22, 0.03, 0.34), 0.45)
		"orange": m = std(Color(0.90, 0.24, 0.02), 0.45)
		"baril": m = std(Color(0.48, 0.03, 0.025), 0.42, 0.35, true, 0.9)
		"concrete": m = std(Color(0.32, 0.31, 0.31), 0.9)
		"bone": m = std(Color(0.76, 0.70, 0.53), 0.5, 0.0, true, 0.25)
		"gore": m = std(Color(0.34, 0.0, 0.01), 0.14, 0.0, false)
		"rubber": m = std(Color(0.022, 0.022, 0.024), 0.85, 0.0, false)
		"paille": m = std(Color(0.60, 0.44, 0.15), 0.95, 0.0, true, 1.6)
		"peluche": m = std(Color(0.38, 0.20, 0.09), 1.0, 0.0, true, 1.2); m.rim_enabled = true; m.rim = 0.5
		"visage": m = std(Color(0.86, 0.82, 0.74), 0.42, 0.0, true, 0.13)
		"led_b": m = neon(Color(0.78, 0.90, 1.0), 4.6, 0.0, 0.0)
		"led_c": m = neon(Color(0.02, 0.80, 1.0), 4.6, 0.0, 0.10)
		"led_m": m = neon(Color(1.0, 0.03, 0.42), 4.6, 0.0, 0.10)
		"led_j": m = neon(Color(1.0, 0.72, 0.05), 4.2, 0.0, 0.0)
		"led_v": m = neon(Color(0.10, 1.0, 0.25), 4.2, 0.0, 0.08)
		"led_r": m = neon(Color(1.0, 0.02, 0.02), 5.0, 0.0, 0.0)
		"led_o": m = neon(Color(1.0, 0.36, 0.05), 4.4, 0.0, 0.0)
		"led_u": m = neon(Color(0.48, 0.10, 1.0), 4.8, 0.0, 0.0)
		"acier": m = std(Color(0.20, 0.21, 0.24), 0.30, 0.80)
		"panneau": m = std(Color(0.34, 0.36, 0.40), 0.32, 0.25)
		"plast": m = std(Color(0.030, 0.030, 0.036), 0.28, 0.0)
		"beton": m = std(Color(0.16, 0.16, 0.18), 0.55, 0.0, true, 0.16)
		"danger", "jaune": m = std(Color(0.78, 0.46, 0.02), 0.34, 0.1)
		"tole": m = std(Color(0.55, 0.56, 0.60), 0.5, 0.7, true, 0.5); m.albedo_texture = tex("tole"); m.normal_enabled = true; m.normal_texture = tex("tole_n")
		"tissu_r", "tissu_n": m = std(Color(0.50, 0.02, 0.04) if n == "tissu_r" else Color(0.03, 0.03, 0.05), 0.85, 0.0, true, 0.9); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.35, 0.02, 0.02) if n == "tissu_r" else Color(0.05, 0.05, 0.10)
		"peau": m = std(Color(0.66, 0.40, 0.30), 0.42, 0.0, false)
		"cervelle": m = std(Color(0.70, 0.30, 0.32), 0.22, 0.0, false)
		"papier": m = std(Color(0.42, 0.28, 0.16), 0.9)
		"ecran_d": m = ShaderMaterial.new(); m.shader = shader("ecran_d")
		"holo": m = ShaderMaterial.new(); m.shader = shader("holo")
		"trafic": m = ShaderMaterial.new(); m.shader = shader("trafic")
		"levre": m = std(Color(0.66, 0.01, 0.015), 0.16, 0.0, false); m.clearcoat_enabled = true
		"cheveux": m = std(Color(0.03, 0.44, 0.09), 0.9, 0.0, true, 0.6)
		"zombie": m = std(Color(0.34, 0.46, 0.25), 0.55, 0.0, true, 0.7)
		"cadeau": m = std(Color(0.42, 0.03, 0.62), 0.25, 0.2, false); m.emission_enabled = true; m.emission = Color(0.45, 0.03, 0.75); m.emission_energy_multiplier = 0.55
		"ruban": m = neon(Color(1.0, 0.66, 0.08), 2.2, 0.0, 0.0)
		"tint": m = std(Color(0.62, 0.03, 0.03), 0.24, 0.3); m.clearcoat_enabled = true
		"vitre":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.35, 0.45, 0.45, 0.22); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.05
		"inox": m = std(Color(0.95, 0.95, 0.97), 0.55, 0.92, true, 0.05); m.albedo_texture = tex("inox"); m.normal_enabled = true; m.normal_texture = tex("inox_n"); m.normal_scale = 0.5; m.roughness_texture = null; m.roughness = 0.30
		"granit": m = std(Color(1.5, 1.5, 1.5), 0.22, 0.0, true, 0.045); m.albedo_texture = tex("granit"); m.uv1_world_triplanar = true
		"billot": m = std(Color(0.72, 0.72, 0.72), 0.7, 0.0, true, 0.031); m.albedo_texture = tex("billot"); m.normal_enabled = true; m.normal_texture = tex("billot_n"); m.uv1_world_triplanar = true
		"bois", "bois_c": m = std(Color(0.40, 0.19, 0.08) if n == "bois" else Color(0.72, 0.47, 0.25), 0.62, 0.0, true, 0.13); m.albedo_texture = tex("wood"); m.normal_enabled = true; m.normal_texture = tex("wood_n"); m.normal_scale = 0.35
		"placard": m = std(Color(0.11, 0.34, 0.29), 0.36, 0.0, false)
		"cuivre": m = std(Color(0.80, 0.36, 0.17), 0.22, 1.0, true, 0.08)
		"fonte": m = std(Color(0.035, 0.035, 0.038), 0.5, 0.35, true, 0.12)
		"faience", "ceramique": m = std(Color(0.74, 0.74, 0.70), 0.16, 0.0, false)
		"noir_b": m = std(Color(0.022, 0.022, 0.026), 0.20, 0.0, false)
		"plaque_r": m = neon(Color(1.0, 0.13, 0.02), 5.0, 0.0, 0.0)
		"flamme": m = neon(Color(1.0, 0.55, 0.13), 9.0, 0.0, 0.0)
		"huile": m = std(Color(0.80, 0.42, 0.03), 0.05, 0.0, false); m.emission_enabled = true; m.emission = Color(1.0, 0.42, 0.03); m.emission_energy_multiplier = 0.9; m.clearcoat_enabled = true
		"oeil_c": m = neon(Color(1.0, 0.05, 0.01), 7.0, 0.0, 0.0)
		"tomate": m = std(Color(0.62, 0.018, 0.012), 0.13, 0.0, false); m.rim_enabled = true; m.rim = 0.25
		"feuille": m = std(Color(0.06, 0.24, 0.03), 0.55, 0.0, true, 0.5); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"pain": m = std(Color(0.66, 0.33, 0.10), 0.85, 0.0, true, 0.35)
		"mie": m = std(Color(0.84, 0.68, 0.42), 0.95, 0.0, true, 0.5)
		"fromage", "beurre": m = std(Color(0.90, 0.58, 0.11), 0.38, 0.0, true, 0.12)
		"chair": m = std(Color(0.62, 0.13, 0.11), 0.24, 0.0, true, 0.22)
		"gras": m = std(Color(0.85, 0.72, 0.60), 0.3, 0.0, false)
		"peau_c": m = std(Color(0.76, 0.36, 0.30), 0.42, 0.0, true, 0.05); m.rim_enabled = true; m.rim = 0.22; m.rim_tint = 0.6
		"biscuit": m = std(Color(0.62, 0.35, 0.13), 0.85, 0.0, true, 0.8)
		"sucre": m = std(Color(0.80, 0.78, 0.74), 0.8, 0.0, false); m.normal_enabled = true; m.normal_texture = tex("billot_n"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.9
		"chocolat": m = std(Color(0.10, 0.040, 0.018), 0.36, 0.0, true, 0.5)
		"creme", "papier_b", "cire": m = std({"creme": Color(0.80, 0.72, 0.56), "papier_b": Color(0.76, 0.74, 0.68), "cire": Color(0.80, 0.74, 0.64)}[n], 0.42 if n != "papier_b" else 0.9, 0.0, false)
		"glacage": m = std(Color(0.90, 0.20, 0.42), 0.14, 0.0, false)
		"olive", "cornichon": m = std(Color(0.20, 0.24, 0.028), 0.16, 0.0, true, 0.3)
		"carotte": m = std(Color(0.84, 0.26, 0.018), 0.45, 0.0, true, 0.5)
		"plastique_j": m = std(Color(0.95, 0.52, 0.02), 0.12, 0.0, false)
		"vin": m = std(Color(0.12, 0.003, 0.012), 0.08, 0.0, false)
		"liege": m = std(Color(0.55, 0.36, 0.19), 0.95, 0.0, true, 0.6)
		"carton": m = std(Color(0.52, 0.36, 0.21), 0.9, 0.0, true, 0.12)
		"coquille": m = std(Color(0.80, 0.52, 0.36), 0.42, 0.0, false); m.rim_enabled = true; m.rim = 0.2
		"pieds_poule": m = std(Color(0.10, 0.105, 0.13), 0.9, 0.0, true, 0.05)
		"vichy", "jaune_t", "rose_t": m = std({"vichy": Color(0.05, 0.16, 0.45), "jaune_t": Color(0.80, 0.46, 0.05), "rose_t": Color(0.78, 0.22, 0.38)}[n], 0.85, 0.0, true, 0.2); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = m.albedo_color * 0.4
		"tissu_b", "tablier": m = ShaderMaterial.new(); m.shader = shader("tablier"); m.set_shader_parameter("taches", 0.0 if n == "tissu_b" else 0.62); m.set_shader_parameter("noise", tex("noise")); m.set_shader_parameter("grime", tex("grime"))
		"verre", "verre_v":
			m = StandardMaterial3D.new(); m.albedo_color = Color(0.70, 0.82, 0.82, 0.16) if n == "verre" else Color(0.02, 0.14, 0.05, 0.62); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.04; m.metallic_specular = 0.8; m.rim_enabled = true; m.rim = 0.5
		"etiq_boite", "etiq_bocal", "etiq_cereales", "etiq_lait", "etiq_farine", "etiq_vin":
			m = ShaderMaterial.new(); m.shader = shader("etiquette"); m.set_shader_parameter("atlas", tex("etiquettes")); m.set_shader_parameter("cases", {"etiq_boite": Vector3(0, 0, 4), "etiq_bocal": Vector3(1, 0, 4), "etiq_cereales": Vector3(2, 0, 4), "etiq_lait": Vector3(3, 0, 2), "etiq_farine": Vector3(3, 2, 1), "etiq_vin": Vector3(3, 3, 1)}[n])
		"affiche":
			m = ShaderMaterial.new(); m.shader = shader("poster"); m.set_shader_parameter("tex", tex("posters"))
		_:
			if n.ends_with("_b"): m = std({"red": Color(0.85, 0.02, 0.02), "yellow": Color(0.9, 0.6, 0.03), "blue": Color(0.03, 0.15, 0.8), "pink": Color(0.9, 0.2, 0.5), "green": Color(0.05, 0.6, 0.12)}[n.trim_suffix("_b")], 0.12, 0.0, false)
			else: m = std(Color(0.5, 0.5, 0.5))
	_mat[n] = m
	return m

var _scn := {}
## pieces d'un modele : { nom : [Mesh, Transform3D] }, matieres du jeu deja posees
func model(path: String, mats := true) -> Dictionary:
	if _scn.has(path): return _scn[path]
	var root: Node = load(path).instantiate()
	var out := {}
	for c in root.find_children("*", "", true, false):
		if c is MeshInstance3D:
			if mats:
				for i in c.mesh.get_surface_count():
					var sm: Material = c.mesh.surface_get_material(i)
					if sm: c.mesh.surface_set_material(i, mat(sm.resource_name))
			out[String(c.name)] = [c.mesh, c.transform]
		elif c is Node3D: out[String(c.name)] = [null, c.transform]
	root.free()
	_scn[path] = out
	return out
