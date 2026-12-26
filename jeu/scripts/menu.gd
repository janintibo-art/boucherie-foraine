class_name Menu
extends Control
## Menus dessines a la main, utilisables au clavier, a la souris, a la manette et en VR.
signal choose(what: String)
var page := "titre"
var sel := 0
var rows: Array = []
var S := 1.0
var hot: Array = []
var t := 0.0
var CREAM: Color = G.circuit().clair
var RED: Color = G.circuit().vif
var LAB: Color = G.circuit().etiq
const Q := ["BASSE", "MOYENNE", "HAUTE", "ULTRA"]
var load_k := -1.0
var load_t := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); open("titre")
	for i in rows.size(): if rows[i][1] == reprise: sel = i
	reprise = ""
func open(p: String) -> void: page = p; sel = 0; _rows(); G.play("clic", null, -6.0)

func _rows() -> void:
	var c: Dictionary = G.cfg
	match page:
		"titre": rows = [["JOUER", "jouer"], ["CIRCUIT", "circuit", G.circuit().nom], ["VOITURE", "voiture", G.SPECS[G.CARS[c.voiture]].nom], ["AMÉLIORATIONS", "ameliorations"], ["DIFFICULTÉ", "difficulte", ["PROMENADE", "MASSACRE", "ENFER"][c.difficulte]], ["OPTIONS", "options"], ["COMMANDES", "commandes"], ["QUITTER", "quitter"]]
		"pause":
			rows = [["REPRENDRE", "reprendre"], ["REMETTRE EN PISTE", "replacer"]]
			if G.vr: rows.append(["RECENTRER LA VUE", "recentrer"])
			rows.append_array([["OPTIONS", "options"], ["COMMANDES", "commandes"], ["ABANDONNER", "menu"]])
		"ameliorations":
			rows = []
			for u in G.UPS: var n: int = c[u[0]]; rows.append([u[1], "up_" + u[0], "■".repeat(n) + "□".repeat(5 - n), ("MAX" if n >= 5 else "%d CR" % up_cost(n)), u[2]])
			rows.append(["RETOUR", "retour"])
		"options":
			rows = [["QUALITÉ DES IMAGES", "qualite", Q[c.qualite]], ["GORE", "gore", ["SANS SANG", "MODÉRÉ", "BOUCHERIE"][c.gore]], ["MUSIQUE", "musique", str(c.musique)], ["EFFETS SONORES", "effets", str(c.effets)], ["SECOUSSES ET RALENTIS", "secousses", ["NON", "OUI"][c.secousses]]]
			if G.vr: rows.append_array([["CONFORT : BORDS SOMBRES", "vignette", ["NON", "OUI"][c.vignette]], ["CONFORT : HORIZON STABLE", "horizon", ["NON", "OUI"][c.horizon]]])
			else: rows.append(["PLEIN ÉCRAN", "plein_ecran", ["NON", "OUI"][c.plein_ecran]])
			rows.append(["RETOUR", "retour"])
		"commandes": rows = [["RETOUR", "retour"]]
	sel = clampi(sel, 0, rows.size() - 1)

static func up_cost(n: int) -> int: return [4000, 9000, 18000, 36000, 70000, 0][n]
var from := "titre"
static var reprise := "" ## ligne a retrouver apres un changement de circuit
func nav(dy: int, dx: int) -> void:
	if not visible or load_k >= 0.0: return
	if dy: sel = posmod(sel + dy, rows.size()); G.play("clic", null, -10.0)
	if dx: _change(rows[sel][1], dx)
func ok() -> void:
	if not visible or load_k >= 0.0: return
	var a: String = rows[sel][1]
	match a:
		"options", "commandes", "ameliorations": from = page if page in ["titre", "pause"] else from; open(a)
		"retour": back()
		"jouer", "quitter", "reprendre", "menu", "replacer", "recentrer": G.play("go", null, -6.0); choose.emit(a)
		_: _change(a, 1)
func back() -> void:
	if page in ["options", "commandes", "ameliorations"]: G.save(); open(from)
	elif page == "pause": choose.emit("reprendre")
func _change(a: String, d: int) -> void:
	var c: Dictionary = G.cfg
	if a.begins_with("up_"):
		var k := a.substr(3); if c[k] < 5 and c.banque >= up_cost(c[k]): c.banque -= up_cost(c[k]); c[k] += 1; G.play("caisse"); G.save()
		else: G.play("malus", null, -8.0)
	elif a == "voiture": c.voiture = posmod(c.voiture + d, G.CARS.size()); choose.emit("voiture")
	elif a == "circuit": c.circuit = posmod(c.circuit + d, G.CIRCUITS.size()); reprise = a; G.save(); choose.emit(a)
	elif a in ["difficulte", "qualite", "gore"]: c[a] = posmod(c[a] + d, 4 if a == "qualite" else 3); choose.emit(a)
	elif a in ["musique", "effets"]: c[a] = clampi(c[a] + d, 0, 10); G.apply_cfg()
	elif a in ["secousses", "vignette", "horizon", "plein_ecran"]: c[a] = 1 - c[a]; G.apply_cfg()
	else: return
	G.play("clic", null, -6.0); _rows()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: for i in hot.size(): if hot[i].has_point(e.position) and sel != i: sel = i; G.play("clic", null, -12.0)
	if e is InputEventMouseButton and e.pressed: for i in hot.size(): if hot[i].has_point(e.position): sel = i; if e.button_index == MOUSE_BUTTON_LEFT: ok()
	elif e.button_index == MOUSE_BUTTON_RIGHT: _change(rows[i][1], -1)
func _process(dt: float) -> void: t += dt; queue_redraw()

func txt(f: Font, p: Vector2, s: String, z: float, c: Color, al := 0, out := 0.0) -> float: return G.ecrit(self, S, f, p, s, z, c, al, out)

func _draw() -> void:
	S = size.y / 1080.0; var W := size.x
	if load_k >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(G.circuit().fond, 1.0)); if G.cfg.circuit == 1: _grille()
		txt(G.f_title, Vector2(W / 2, size.y * 0.45), " ".join(G.circuit().titre), 170, RED, 1, 10); txt(G.f_sign, Vector2(W / 2, size.y * 0.58), load_t + "...", 40, CREAM, 1); draw_rect(Rect2(W / 2 - 320 * S, size.y * 0.63, 640 * S, 16 * S), Color(0.15, 0.05, 0.06)); draw_rect(Rect2(W / 2 - 320 * S, size.y * 0.63, 640 * S * load_k, 16 * S), RED); return
	var pw := 800.0 * S if not G.vr else W; var fd: Color = G.circuit().fond; var ti: Array = G.circuit().titre; var ville: bool = G.cfg.circuit == 1
	if G.vr: draw_rect(Rect2(Vector2.ZERO, size), Color(fd, 1.0 if ville else 0.93)) # les neons percent un fond translucide
	else:
		var kx := [0.0, 0.45, 0.70, 0.90, 1.05, 1.20]; var ka := [0.86, 0.80, 0.66, 0.42, 0.18, 0.0] # degrade continu
		for i in 5: draw_polygon(PackedVector2Array([Vector2(kx[i] * pw, 0), Vector2(kx[i + 1] * pw, 0), Vector2(kx[i + 1] * pw, size.y), Vector2(kx[i] * pw, size.y)]), PackedColorArray([Color(fd, ka[i]), Color(fd, ka[i + 1]), Color(fd, ka[i + 1]), Color(fd, ka[i])]))
		if page == "pause": draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	var x := 84.0 * S; var fl := 1.0 if fmod(t, 5.3) > 0.14 else 0.45
	if ville: txt(G.f_title, Vector2(x, 158 * S), ti[0], 150, Color(LAB * fl, 1.0), 0, 10); txt(G.f_title, Vector2(x, 280 * S), ti[1], 150, RED, 0, 10)
	else: txt(G.f_title, Vector2(x, 170 * S), ti[0], 150, Color(RED * 1.12 * fl, 1.0), 0, 10); txt(G.f_title, Vector2(x + 42 * S, 292 * S), ti[1], 150, Color(CREAM * fl, 1.0), 0, 10)
	var y := 396.0 * S; hot = []
	if page == "commandes": _controls(x, y); y = 960 * S
	elif page != "titre": txt(G.f_sign, Vector2(x, y), {"pause": "PAUSE", "options": "OPTIONS", "ameliorations": "AMÉLIORATIONS"}[page], 50, Color(1, 0.7, 0.25)); y += 84 * S
	if page == "ameliorations": txt(G.f_bold, Vector2(x, y - 14 * S), "EN BANQUE : %d CR" % G.cfg.banque, 36, Color(1, 0.8, 0.3)); y += 54 * S
	var st := (118.0 if page == "ameliorations" else (68.0 if page == "titre" else 76.0)) * S
	for i in rows.size():
		var r: Array = rows[i]; var on := i == sel; var rc := Rect2(x - 26 * S, y - 48 * S, 690 * S if not G.vr else W - 130 * S, 66 * S); hot.append(rc)
		if on: draw_colored_polygon(PackedVector2Array([rc.position + Vector2(16 * S, 0), Vector2(rc.end.x, rc.position.y), Vector2(rc.end.x - 16 * S, rc.end.y), Vector2(rc.position.x, rc.end.y)]), Color(G.circuit().barre, 0.88))
		txt(G.f_bold, Vector2(x + (12 * S if on else 0.0), y), r[0], 47, Color.WHITE if on else CREAM)
		if r.size() > 2 and r.size() < 4: txt(G.f_bold, Vector2(rc.end.x - 34 * S, y - 2 * S), ("◄ %s ►" if on else "%s") % r[2], 36, Color(1, 0.86, 0.4), 2)
		if r.size() > 4: txt(G.f_bold, Vector2(rc.end.x - 200 * S, y), r[2], 40, Color(1, 0.7, 0.2), 2); txt(G.f_bold, Vector2(rc.end.x - 30 * S, y), r[3], 36, Color(1, 0.86, 0.4), 2); txt(G.f_ui, Vector2(x + 4 * S, y + 46 * S), r[4], 28, Color(0.8, 0.65, 0.55))
		y += st
	if page == "titre" and G.sans_casque: txt(G.f_bold, Vector2(W - 60 * S, 70 * S), "CASQUE VR NON DÉTECTÉ : le jeu tourne sur l'écran", 34, Color(1.0, 0.45, 0.2), 2, 6); txt(G.f_ui, Vector2(W - 60 * S, 108 * S), "Allume le casque et SteamVR (ou Quest Link), puis relance", 28, CREAM, 2, 5)
	if page == "titre":
		var sp: Dictionary = G.SPECS[G.CARS[G.cfg.voiture]]; var bx := (W - 700 * S) if not G.vr else x; var by := size.y - (250 if not G.vr else 170) * S
		if rows[sel][1] == "circuit": txt(G.f_title, Vector2(bx if not G.vr else x, by), G.circuit().nom if not G.vr else "", 66, Color(1, 0.8, 0.3), 0, 8); txt(G.f_ui, Vector2(bx, by + (40 if not G.vr else 30) * S), G.circuit().txt, 29 if not G.vr else 32, CREAM, 0, 6)
		elif not G.vr:
			txt(G.f_title, Vector2(bx, by), sp.nom, 66, Color(1, 0.8, 0.3), 0, 8); txt(G.f_ui, Vector2(bx, by + 40 * S), sp.txt, 29, CREAM, 0, 6)
			for q in [["VITESSE", (sp.vmax - 45.0) / 25.0], ["PUNCH", (sp.acc - 9.0) / 8.0], ["BLINDAGE", sp.armor / 2.2], ["ADHÉRENCE", (sp.grip - 1.3) / 0.55]]: by += 34 * S; txt(G.f_ui, Vector2(bx + 150 * S, by + 40 * S), q[0], 26, LAB, 2, 4); draw_rect(Rect2(bx + 164 * S, by + 24 * S, 380 * S, 14 * S), Color(0.1, 0.03, 0.04, 0.8)); draw_rect(Rect2(bx + 164 * S, by + 24 * S, 380 * S * clampf(q[1], 0.05, 1), 14 * S), RED)
		else: txt(G.f_ui, Vector2(bx, by + 30 * S), sp.txt, 34, CREAM)
		txt(G.f_ui, Vector2(x, size.y - 40 * S), "RECORD : %d CR     BANQUE : %d CR     VERSION %s" % [G.cfg[G.record_cle()], G.cfg.banque, G.VERSION.trim_prefix("v")], 28, Color(0.75, 0.6, 0.5))

func _grille() -> void: ## chargement de la ville : une route de lumiere qui file vers l'horizon
	var W := size.x; var H := size.y; var h := H * 0.70
	for i in range(-14, 15): draw_line(Vector2(W * 0.5 + i * W * 0.022, h), Vector2(W * 0.5 + i * W * 0.16, H), Color(RED, 0.34), 2.0 * S, true)
	for i in 9: var y := h + (H - h) * pow((i + fmod(t, 1.0)) / 9.0, 2.2); draw_line(Vector2(0, y), Vector2(W, y), Color(LAB, 0.10 + 0.35 * (y - h) / (H - h)), 2.0 * S, true)
	draw_line(Vector2(0, h), Vector2(W, h), Color(LAB, 0.8), 3.0 * S, true)

func _controls(x: float, y: float) -> void:
	var L := [["Accélérer / freiner", "Z / S  ou  flèches", "RT / LT"], ["Tourner", "Q / D  ou  flèches", "Stick gauche"], ["Frein à main", "ESPACE", "A"], ["Nitro", "MAJ", "B ou RB"], ["Réparer (payant)", "RET. ARRIÈRE ou E", "Y"], ["Remettre en piste", "R", "SELECT"], ["Caméra / rétro", "C / V", "X / clic stick droit"], ["Klaxon", "H", "LB"], ["Pause", "ÉCHAP", "START"]]
	if G.vr: L = [["Accélérer / freiner", "Gâchette droite / gauche", ""], ["Tourner", "Attraper le volant (grip) ou stick gauche", ""], ["Frein à main", "X", ""], ["Nitro", "A", ""], ["Réparer (payant)", "B", ""], ["Remettre en piste", "Y", ""], ["Recentrer la vue", "Clic stick droit", ""], ["Klaxon", "Clic stick gauche", ""], ["Pause", "Bouton menu", ""]]
	if not G.vr: txt(G.f_sign, Vector2(x + 300 * S, y - 40 * S), "CLAVIER", 24, Color(1, 0.7, 0.25)); txt(G.f_sign, Vector2(x + 560 * S, y - 40 * S), "MANETTE", 24, Color(1, 0.7, 0.25))
	for r in L: txt(G.f_ui, Vector2(x, y), r[0], 31, LAB); txt(G.f_bold, Vector2(x + 300 * S, y), r[1], 32, CREAM); txt(G.f_bold, Vector2(x + 560 * S, y), r[2], 32, CREAM); y += 55 * S
