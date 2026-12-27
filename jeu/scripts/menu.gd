class_name Menu
extends Control
## Menus dessines a la main, utilisables au clavier, a la souris, a la manette et en VR.
const EVO := preload("res://scripts/evolutions.gd")
const TOURNEE := preload("res://scripts/tournee.gd")
static var arrivee := "" ## page a ouvrir en revenant d'une course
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
var load_n := "" ## course du championnat qui se prepare

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); open(_accueil() if G.cfg.choix.is_empty() else "evolution")
	for i in rows.size(): if rows[i][1] == reprise: sel = i
	reprise = ""
func open(p: String) -> void:
	page = p; sel = 0; sur = -1.0; _rows(); G.play("clic", null, -6.0); if p == "tournee": from = "titre"; sel = mini(TOURNEE.faites(), TOURNEE.COURSES.size()); arrivee = ""; _vise()
func _accueil() -> String: return "tournee" if arrivee == "tournee" else "titre"
## boss de la course visee dans la page du championnat
func _boss() -> String: return TOURNEE.COURSES[sel].get("boss", "") if page == "tournee" and sel < TOURNEE.COURSES.size() else ""
func a_moi() -> bool: return TOURNEE.a_moi(G.CARS[G.cfg.voiture])

var sur := -1.0 ## effacer une partie : temps qui reste pour confirmer
var a_effacer := 1
## vehicule expose a cote du menu, et ce qu'il porte : la proposition visee est montee pour de vrai
func vehicule() -> String: return _boss() if _boss() != "" else G.cfg.choix[0][0] if page == "evolution" and not G.cfg.choix.is_empty() else G.CARS[G.cfg.voiture]
func montage() -> Dictionary:
	var v := vehicule(); if _boss() != "": return TOURNEE.KITS[v]
	var o: Dictionary = EVO.portees(v)
	if page == "evolution" and sel < rows.size() and EVO.LISTE.has(rows[sel][1]):
		var n: String = rows[sel][1]
		for k in o.keys(): if EVO.LISTE[k][0] == EVO.LISTE[n][0]: o.erase(k)
		o[n] = mini(EVO.MAX, EVO.niveau(v, n) + 1)
	return o
## emplacement a montrer de pres : la camera s'y rend
func visee() -> String:
	if page == "evolution" and sel < rows.size(): return EVO.LISTE[rows[sel][1]][0]
	return rows[sel][1].substr(6) if page == "garage" and rows[sel][1].begins_with("place_") else ""
func _resume(q: Dictionary) -> String:
	if q.is_empty(): return "Partie vide. Tout est à gagner."
	var e := 0; for v in q.evo.values(): for n in v.gagne.values(): e += int(n)
	var d: String = q.date; return "%d victoire%s sur %d course%s, %s CR, %d évolution%s%s%s" % [q.victoires, "s" if q.victoires > 1 else "", q.courses, "s" if q.courses > 1 else "", _fmt(q.banque), e, "s" if e > 1 else "", ", championnat %d/%d" % [q.tournee, TOURNEE.COURSES.size()] if q.tournee > 0 or q.tournees > 0 else "", ".  Le %s/%s à %s" % [d.substr(8, 2), d.substr(5, 2), d.substr(11, 5)] if d.length() > 15 else ""]
func _fmt(n: int) -> String:
	var t := str(n); var o := ""
	for i in t.length(): o += t[i]; if (t.length() - i - 1) % 3 == 0 and i < t.length() - 1: o += " "
	return o

func _rows() -> void:
	var c: Dictionary = G.cfg
	match page:
		"titre": rows = [["CHAMPIONNAT", "tournee", "%d / %d" % [TOURNEE.faites(), TOURNEE.COURSES.size()]], ["COURSE LIBRE", "jouer"], ["CIRCUIT", "circuit", G.circuit().nom], ["VÉHICULE", "voiture", G.SPECS[G.CARS[c.voiture]].nom], ["GARAGE", "garage"], ["DIFFICULTÉ", "difficulte", ["PROMENADE", "MASSACRE", "ENFER"][c.difficulte]], ["SAUVEGARDE", "sauvegarde", "PARTIE %d" % c.partie], ["OPTIONS", "options"], ["COMMANDES", "commandes"], ["QUITTER", "quitter"]]
		"tournee":
			rows = []; var f := TOURNEE.faites()
			for k in TOURNEE.COURSES.size(): var q: Dictionary = TOURNEE.COURSES[k]; rows.append(["%d  %s" % [k + 1, q.nom], "course_%d" % k, "GAGNÉE" if k < f else ("À COURIR" if k == f else "FERMÉE"), "", q.txt + ("" if k > f else "  Prime : %s CR." % _fmt(int(q.prime * TOURNEE.tour_k())))])
			if f == TOURNEE.COURSES.size(): rows.append(["RECOMMENCER, EN PLUS DUR", "tournee_neuve", "", "", "Le championnat repart de la première course. Tu gardes tout ce que tu as gagné, et les autres frappent plus fort."])
			rows.append(["RETOUR", "retour"])
		"pause":
			rows = [["REPRENDRE", "reprendre"], ["REMETTRE EN PISTE", "replacer"]]
			if G.vr: rows.append(["RECENTRER LA VUE", "recentrer"])
			rows.append_array([["OPTIONS", "options"], ["COMMANDES", "commandes"], ["ABANDONNER", "menu"]])
		"garage":
			rows = []; var v := vehicule()
			for q in EVO.PLACES: var n: String = EVO.montee(v, q[0]); var L := EVO.LISTE.keys().filter(func(x): return EVO.LISTE[x][0] == q[0] and EVO.niveau(v, x) > 0); rows.append([q[1], "place_" + q[0], ("%s %s" % [EVO.nom(n), EVO.rang(EVO.niveau(v, n))]) if n != "" else ("RIEN" if L.size() > 0 else "À GAGNER"), "", EVO.texte(n, EVO.niveau(v, n)) if n != "" else ("Gauche et droite pour monter une évolution gagnée." if L.size() > 0 else "Gagne une course, ou détruis trois adversaires, pour choisir une évolution.")])
			for u in G.UPS: var n: int = c[u[0]]; rows.append([u[1], "up_" + u[0], n, ("MAX" if n >= 5 else "%s CR" % _fmt(up_cost(n))), u[2] + ". Vaut pour tous les véhicules."])
			rows.append(["RETOUR", "retour"])
		"evolution":
			rows = []; if not c.choix.is_empty(): for n in c.choix[0][1]: rows.append([EVO.nom(n), n])
		"sauvegarde":
			rows = []
			for n in range(1, G.PARTIES + 1): var q: Dictionary = G.resume(n); rows.append(["PARTIE %d" % n, "partie_%d" % n, "EN COURS" if n == c.partie else ("NEUVE" if q.is_empty() else "REPRENDRE"), "", _resume(q)])
			rows.append(["EFFACER", "efface", "SÛR ? ENCORE UNE FOIS" if sur > 0.0 else "PARTIE %d" % a_effacer, "", "Efface pour toujours la partie choisie."]); rows.append(["RETOUR", "retour"])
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
	if dy: sel = posmod(sel + dy, rows.size()); _refus = 0.0; G.play("clic", null, -10.0); _vise()
	if dx: _change(rows[sel][1], dx)
var _montre := ""
func _vise() -> void:
	if page == "evolution" or page == "tournee" and _montre != vehicule(): choose.emit("apercu")
	_montre = vehicule()
var _refus := 0.0 ## course fermee ou vehicule pas encore gagne : la raison clignote
func _non() -> void: _refus = 1.0; G.play("malus", null, -6.0)
func ok() -> void:
	if not visible or load_k >= 0.0 or rows.is_empty(): return
	var a: String = rows[sel][1]
	if page == "evolution": EVO.prend(a); G.save(); G.play("bonus"); G.play("visse", null, -4.0); open(_accueil() if G.cfg.choix.is_empty() else "evolution"); choose.emit("apercu"); return
	if (a == "jouer" or a.begins_with("course_")) and not a_moi(): _non(); return
	if a.begins_with("course_") and not TOURNEE.ouverte(a.to_int()): _non(); return
	if a.begins_with("course_"): G.play("go", null, -6.0); choose.emit(a); return
	match a:
		"options", "commandes", "garage", "sauvegarde", "tournee": from = page if page in ["titre", "pause"] else from; open(a)
		"retour": back()
		"tournee_neuve": G.cfg.tournee = 0; G.save(); G.play("bonus"); open("tournee")
		"jouer", "quitter", "reprendre", "menu", "replacer", "recentrer": G.play("go", null, -6.0); choose.emit(a)
		"efface": _change(a, 0)
		_: _change(a, 1)
func _suit(av: String) -> void: if av != vehicule(): choose.emit("apercu") ## la voiture exposee suit la page
func back() -> void:
	if page in ["options", "commandes", "garage", "sauvegarde", "tournee"]: var av := vehicule(); G.save(); open(from); _suit(av)
	elif page == "pause": choose.emit("reprendre")
func _change(a: String, d: int) -> void:
	var c: Dictionary = G.cfg
	if a.begins_with("up_"):
		var k := a.substr(3); if c[k] < 5 and c.banque >= up_cost(c[k]): c.banque -= up_cost(c[k]); c[k] += 1; G.play("caisse"); G.save()
		else: G.play("malus", null, -8.0)
	elif a.begins_with("course_"): return
	elif a.begins_with("place_"):
		if not EVO.tourne(vehicule(), a.substr(6), d): G.play("malus", null, -8.0)
		else: G.play("visse", null, -4.0); G.save(); choose.emit("apercu")
	elif a.begins_with("partie_"):
		var n := a.to_int(); if n != c.partie: G.change_partie(n); G.save(); G.play("bonus", null, -4.0); choose.emit("circuit"); return
	elif a == "efface":
		if d == 0 and sur <= 0.0: sur = 4.0
		elif d == 0: sur = -1.0; G.efface_partie(a_effacer); G.play("malus"); G.save(); choose.emit("apercu")
		else: sur = -1.0; a_effacer = wrapi(a_effacer + d, 1, G.PARTIES + 1)
	elif a == "voiture": c.voiture = posmod(c.voiture + d, G.CARS.size()); choose.emit("voiture")
	elif a == "circuit": c.circuit = posmod(c.circuit + d, G.CIRCUITS.size()); reprise = a; G.save(); choose.emit(a)
	elif a in ["difficulte", "qualite", "gore"]: c[a] = posmod(c[a] + d, 4 if a == "qualite" else 3); choose.emit(a)
	elif a in ["musique", "effets"]: c[a] = clampi(c[a] + d, 0, 10); G.apply_cfg()
	elif a in ["secousses", "vignette", "horizon", "plein_ecran"]: c[a] = 1 - c[a]; G.apply_cfg()
	else: return
	G.play("clic", null, -6.0); _rows()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: for i in hot.size(): if hot[i].has_point(e.position) and sel != i: sel = i; G.play("clic", null, -12.0); _vise()
	if e is InputEventMouseButton and e.pressed: for i in hot.size(): if hot[i].has_point(e.position): sel = i; if e.button_index == MOUSE_BUTTON_LEFT: ok()
	elif e.button_index == MOUSE_BUTTON_RIGHT: _change(rows[i][1], -1)
func _process(dt: float) -> void:
	t += dt; _refus = maxf(0.0, _refus - dt * 0.7); queue_redraw()
	if sur > 0.0: sur -= dt; if sur <= 0.0: _rows()

func txt(f: Font, p: Vector2, s: String, z: float, c: Color, al := 0, out := 0.0) -> float: return G.ecrit(self, S, f, p, s, z, c, al, out)

func _draw() -> void:
	S = size.y / 1080.0; var W := size.x
	if load_k >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(G.circuit().fond, 1.0)); if G.cfg.circuit == 1: _grille()
		elif G.cfg.circuit == 2: _nappe()
		txt(G.f_title, Vector2(W / 2, size.y * 0.45), " ".join(G.circuit().titre), 170, RED, 1, 10); txt(G.f_sign, Vector2(W / 2, size.y * 0.58), load_t + "...", 40, CREAM, 1); if load_n != "": txt(G.f_sign, Vector2(W / 2, size.y * 0.25), "COURSE %d : %s" % [G.course + 1, load_n], 54, CREAM, 1, 6)
		draw_rect(Rect2(W / 2 - 320 * S, size.y * 0.63, 640 * S, 16 * S), Color(0.15, 0.05, 0.06)); draw_rect(Rect2(W / 2 - 320 * S, size.y * 0.63, 640 * S * load_k, 16 * S), RED); return
	var pw := 800.0 * S if not G.vr else W; var fd: Color = G.circuit().fond; var ti: Array = G.circuit().titre; var ville: bool = G.cfg.circuit == 1
	if G.vr: draw_rect(Rect2(Vector2.ZERO, size), Color(fd, 1.0 if ville else 0.93)) # les neons percent un fond translucide
	else:
		var kx := [0.0, 0.45, 0.70, 0.90, 1.05, 1.20]; var ka := [0.92, 0.90, 0.86, 0.74, 0.34, 0.0] if G.cfg.circuit == 2 else [0.86, 0.80, 0.66, 0.42, 0.18, 0.0] # degrade continu, plus dense devant la nappe claire
		for i in 5: draw_polygon(PackedVector2Array([Vector2(kx[i] * pw, 0), Vector2(kx[i + 1] * pw, 0), Vector2(kx[i + 1] * pw, size.y), Vector2(kx[i] * pw, size.y)]), PackedColorArray([Color(fd, ka[i]), Color(fd, ka[i + 1]), Color(fd, ka[i + 1]), Color(fd, ka[i])]))
		if page == "pause": draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	var x := 84.0 * S; var fl := 1.0 if fmod(t, 5.3) > 0.14 else 0.45; var y := 384.0 * S; hot = []
	if page == "evolution": _choix(x, W); return
	if page == "tournee": # douze courses, quatre etapes
		txt(G.f_title, Vector2(x, 128 * S), "CHAMPIONNAT", 112, Color(RED * 1.12 * fl, 1.0), 0, 10); var nt: int = G.cfg.tournees
		txt(G.f_sign, Vector2(x, 178 * S), "Détruis les boss, prends leur véhicule" if nt == 0 else "Champion, %d fois. Les autres sont plus durs." % nt, 30, CREAM, 0, 6); y = 262.0 * S
	elif page in ["garage", "sauvegarde"]: # pages longues : le titre du jeu laisse la place
		txt(G.f_title, Vector2(x, 138 * S), page.to_upper(), 118, Color(RED * 1.12 * fl, 1.0), 0, 10); txt(G.f_sign, Vector2(x, 196 * S), G.SPECS[vehicule()].nom if page == "garage" else "Tout s'enregistre tout seul", 38 if page == "garage" else 30, CREAM, 0, 6)
		y = 290.0 * S; if page == "garage": txt(G.f_bold, Vector2(x, 246 * S), "EN BANQUE : %s CR" % _fmt(G.cfg.banque), 34, Color(1, 0.8, 0.3)); y = 326.0 * S
	elif ville: txt(G.f_title, Vector2(x, 158 * S), ti[0], 150, Color(LAB * fl, 1.0), 0, 10); txt(G.f_title, Vector2(x, 280 * S), ti[1], 150, RED, 0, 10)
	else: txt(G.f_title, Vector2(x, 170 * S), ti[0], 150, Color(RED * 1.12 * fl, 1.0), 0, 10); txt(G.f_title, Vector2(x + 42 * S, 292 * S), ti[1], 150, Color(CREAM * fl, 1.0), 0, 10)
	if page == "commandes": _controls(x, y + 12 * S); y = 960 * S
	elif page in ["pause", "options"]: txt(G.f_sign, Vector2(x, y + 12 * S), {"pause": "PAUSE", "options": "OPTIONS"}[page], 50, Color(1, 0.7, 0.25)); y += 96 * S
	var st: float = {"titre": 62.0, "tournee": 46.0, "garage": 70.0, "sauvegarde": 116.0}.get(page, 76.0) * S
	for i in rows.size():
		if page == "tournee" and i % 3 == 0: y += (0.0 if i == 0 else (32.0 if i < TOURNEE.COURSES.size() else 8.0)) * S; if i < TOURNEE.COURSES.size(): txt(G.f_ui, Vector2(x, y - 40 * S), "ÉTAPE %d : %s" % [i / 3 + 1, TOURNEE.ETAPES[i / 3]], 24, Color(1, 0.75, 0.3)); draw_line(Vector2(x + 330 * S, y - 48 * S), Vector2(x + 630 * S, y - 48 * S), Color(LAB, 0.35), 2.0 * S)
		var r: Array = rows[i]; var on := i == sel; var tr := page == "tournee"; var rc := Rect2(x - 26 * S, y - (48 if not tr else 36) * S, 690 * S if not G.vr else W - 130 * S, (66 if not tr else 47) * S); hot.append(rc)
		if on: draw_colored_polygon(PackedVector2Array([rc.position + Vector2(16 * S, 0), Vector2(rc.end.x, rc.position.y), Vector2(rc.end.x - 16 * S, rc.end.y), Vector2(rc.position.x, rc.end.y)]), Color(G.circuit().barre, 0.88))
		txt(G.f_bold, Vector2(x + (12 * S if on else 0.0), y), r[0], 47 if not tr else 37, (Color.WHITE if on else CREAM) if not (page == "tournee" and r.size() > 2 and r[2] == "FERMÉE") else Color(0.62, 0.52, 0.50))
		if page == "tournee" and r[1].begins_with("course_"): _case(r, rc, y, i)
		elif r.size() > 2 and (r.size() < 4 or r[3] == ""): txt(G.f_bold, Vector2(rc.end.x - 34 * S, y - 2 * S), ("◄ %s ►" if on and r[2] not in ["", "À GAGNER", "EN COURS"] and r[1] != "tournee" else "%s") % r[2], 36, Color(1, 0.86, 0.4), 2)
		if r.size() > 4 and r[3] != "": _crans(Vector2(rc.end.x - 210 * S, y), r[2]); txt(G.f_bold, Vector2(rc.end.x - 30 * S, y), r[3], 36, Color(1, 0.86, 0.4), 2)
		if r.size() > 4 and page == "sauvegarde": txt(G.f_ui, Vector2(x + 4 * S, y + 46 * S), r[4], 27, Color(0.85, 0.72, 0.62))
		y += st
	if page == "tournee" and rows[sel].size() > 4: draw_multiline_string(G.f_ui, Vector2(x, y + 6 * S), rows[sel][4], HORIZONTAL_ALIGNMENT_LEFT, 660 * S if not G.vr else W - 170 * S, int((31 if rows.size() < 14 else 27) * S), 3, Color(1.0, 0.90, 0.76).lerp(Color(1, 0.2, 0.1), _refus))
	if page == "tournee" and not a_moi(): txt(G.f_bold, Vector2(x, 1058 * S), "Véhicule pas encore gagné : change-le dans le menu", 28, Color(1, 0.45, 0.2))
	if page == "garage" and rows[sel].size() > 4: draw_multiline_string(G.f_ui, Vector2(x, y + 4 * S), rows[sel][4], HORIZONTAL_ALIGNMENT_LEFT, 660 * S if not G.vr else W - 170 * S, int(30 * S), 3, Color(0.92, 0.80, 0.68))
	if page == "titre" and G.sans_casque: txt(G.f_bold, Vector2(W - 60 * S, 70 * S), "CASQUE VR NON DÉTECTÉ : le jeu tourne sur l'écran", 34, Color(1.0, 0.45, 0.2), 2, 6); txt(G.f_ui, Vector2(W - 60 * S, 108 * S), "Allume le casque et SteamVR (ou Quest Link), puis relance", 28, CREAM, 2, 5)
	if page == "titre":
		var sp: Dictionary = G.SPECS[G.CARS[G.cfg.voiture]]; var bx := (W - 700 * S) if not G.vr else x; var by := size.y - (250 if not G.vr else 170) * S
		if rows[sel][1] == "circuit": txt(G.f_title, Vector2(bx if not G.vr else x, by), G.circuit().nom if not G.vr else "", 66, Color(1, 0.8, 0.3), 0, 8); txt(G.f_ui, Vector2(bx, by + (40 if not G.vr else 30) * S), G.circuit().txt, 29 if not G.vr else 32, CREAM, 0, 6)
		elif not G.vr:
			txt(G.f_title, Vector2(bx, by), sp.nom, 66, Color(1, 0.8, 0.3), 0, 8); txt(G.f_ui, Vector2(bx, by + 40 * S), sp.txt, 29, CREAM, 0, 6)
			if sp.has("don"): txt(G.f_ui, Vector2(bx, by - 74 * S), sp.don, 29, Color(0.5, 1.0, 0.5), 0, 6)
			if not a_moi(): txt(G.f_bold, Vector2(bx, by - 112 * S), _verrou(), 34, Color(1, 0.45, 0.2).lerp(Color.WHITE, _refus), 0, 6)
			for q in [["VITESSE", (sp.vmax - 45.0) / 25.0], ["PUNCH", (sp.acc - 9.0) / 8.0], ["BLINDAGE", sp.armor / 2.5], ["ADHÉRENCE", (sp.grip - 1.3) / 0.55]]: by += 34 * S; txt(G.f_ui, Vector2(bx + 150 * S, by + 40 * S), q[0], 26, LAB, 2, 4); draw_rect(Rect2(bx + 164 * S, by + 24 * S, 380 * S, 14 * S), Color(0.1, 0.03, 0.04, 0.8)); draw_rect(Rect2(bx + 164 * S, by + 24 * S, 380 * S * clampf(q[1], 0.05, 1), 14 * S), RED)
		else: txt(G.f_ui, Vector2(bx, by + 30 * S), sp.txt if a_moi() else _verrou(), 34, CREAM if a_moi() else Color(1, 0.45, 0.2))
		txt(G.f_ui, Vector2(x, size.y - 40 * S), "PARTIE %d     BANQUE : %s CR     VICTOIRES : %d     RECORD : %s     VERSION %s" % [G.cfg.partie, _fmt(G.cfg.banque), G.cfg.victoires, _fmt(G.cfg[G.record_cle()]), G.VERSION.trim_prefix("v")], 26, Color(0.75, 0.6, 0.5))

func _verrou() -> String: var k := TOURNEE.ou(G.CARS[G.cfg.voiture]); return "À GAGNER : détruis-le à la course %d du championnat" % (k + 1)
## etat d'une course : gagnee, a courir, fermee ; une tete de boss si elle en a un
func _case(r: Array, rc: Rect2, y: float, i: int) -> void:
	var c := {"GAGNÉE": Color(0.45, 1.0, 0.45), "À COURIR": Color(1, 0.86, 0.4), "FERMÉE": Color(0.55, 0.42, 0.40)}
	txt(G.f_bold, Vector2(rc.end.x - 30 * S, y - 2 * S), r[2], 29, c[r[2]], 2); if not TOURNEE.COURSES[i].has("boss"): return
	var pris: bool = TOURNEE.COURSES[i].boss in G.cfg.gagnes; txt(G.f_bold, Vector2(rc.end.x - 150 * S, y - 2 * S), "BOSS", 27, Color(1.0, 0.25, 0.12) if not pris else Color(0.45, 1.0, 0.45), 2)

## cinq carres : ceux qui sont pleins sont achetes
func _crans(o: Vector2, n: int) -> void:
	for i in 5: draw_rect(Rect2(o.x - (5 - i) * 36 * S, o.y - 27 * S, 28 * S, 28 * S).grow(-1.5 * S), Color(1, 0.7, 0.2), i < n, -1.0 if i < n else 3.0 * S)

## les trois propositions ; celle qu'on vise est montee sur la voiture exposee a cote
func _choix(x: float, W: float) -> void:
	var c: Array = G.cfg.choix; var v: String = c[0][0]; var y := 262.0 * S; var w := (690.0 * S) if not G.vr else W - 130 * S
	txt(G.f_title, Vector2(x, 134 * S), "ÉVOLUTION", 118, Color(RED * 1.12, 1.0), 0, 10); txt(G.f_sign, Vector2(x, 194 * S), "Choisis-en une pour " + String(G.SPECS[v].nom).to_lower().capitalize(), 32, CREAM, 0, 6)
	for i in rows.size():
		var n: String = rows[i][1]; var on := i == sel; var k := EVO.niveau(v, n); var rc := Rect2(x - 26 * S, y - 8 * S, w, 206 * S); hot.append(rc)
		draw_colored_polygon(PackedVector2Array([rc.position + Vector2(16 * S, 0), Vector2(rc.end.x, rc.position.y), Vector2(rc.end.x - 16 * S, rc.end.y), Vector2(rc.position.x, rc.end.y)]), Color(G.circuit().barre, 0.90) if on else Color(0.05, 0.02, 0.03, 0.72))
		if on: draw_rect(Rect2(rc.position.x - 10 * S, rc.position.y, 7 * S, rc.size.y), Color(1, 0.8, 0.3))
		txt(G.f_ui, Vector2(x + 8 * S, y + 32 * S), EVO.PLACES.filter(func(q): return q[0] == EVO.LISTE[n][0])[0][1], 27, LAB if not on else Color(1, 0.8, 0.6)); txt(G.f_bold, Vector2(rc.end.x - 34 * S, y + 34 * S), "NOUVELLE" if k == 0 else "NIVEAU %s, PUIS %s" % [EVO.rang(k), EVO.rang(k + 1)], 28, Color(1, 0.86, 0.4), 2)
		txt(G.f_bold, Vector2(x + 8 * S, y + 86 * S), EVO.nom(n), 52, Color.WHITE if on else CREAM); draw_multiline_string(G.f_ui, Vector2(x + 8 * S, y + 128 * S), EVO.texte(n, k + 1), HORIZONTAL_ALIGNMENT_LEFT, w - 60 * S, int(30 * S), 2, Color(1, 0.90, 0.80) if on else Color(0.82, 0.70, 0.62)); y += 226 * S
	txt(G.f_bold, Vector2(x, y + 44 * S), "ENTRÉE : LA MONTER" if not G.vr else "A : LA MONTER", 36, Color(1, 0.8, 0.3)); if c.size() > 1: txt(G.f_ui, Vector2(x, y + 86 * S), "Encore %d à choisir ensuite." % (c.size() - 1), 28, CREAM)

func _grille() -> void: ## chargement de la ville : une route de lumiere qui file vers l'horizon
	var W := size.x; var H := size.y; var h := H * 0.70
	for i in range(-14, 15): draw_line(Vector2(W * 0.5 + i * W * 0.022, h), Vector2(W * 0.5 + i * W * 0.16, H), Color(RED, 0.34), 2.0 * S, true)
	for i in 9: var y := h + (H - h) * pow((i + fmod(t, 1.0)) / 9.0, 2.2); draw_line(Vector2(0, y), Vector2(W, y), Color(LAB, 0.10 + 0.35 * (y - h) / (H - h)), 2.0 * S, true)
	draw_line(Vector2(0, h), Vector2(W, h), Color(LAB, 0.8), 3.0 * S, true)

func _nappe() -> void: ## chargement de la cuisine : une nappe a carreaux qui glisse sous les roues
	var W := size.x; var H := size.y; var h := H * 0.72; var d := fmod(t * 0.7, 2.0)
	for i in 8:
		var a := pow(clampf((i + d - 1.0) / 7.0, 0.0, 1.0), 2.0); var b := pow(clampf((i + d) / 7.0, 0.0, 1.0), 2.0); var y0 := h + (H - h) * a; var y1 := h + (H - h) * b; if y1 - y0 < 0.5: continue
		for k in range(-9, 9):
			var c := (0.10 if posmod(k, 2) == 0 else 0.0) + (0.10 if i % 2 == 0 else 0.0); if c == 0.0: continue
			var x0 := W * 0.5 + W * 0.12 * (0.45 + 0.9 * a) * k; var x1 := W * 0.5 + W * 0.12 * (0.45 + 0.9 * b) * k; var e0 := W * 0.12 * (0.45 + 0.9 * a); var e1 := W * 0.12 * (0.45 + 0.9 * b)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + e0, y0), Vector2(x1 + e1, y1), Vector2(x1, y1)]), Color(RED, c * 2.6 * (0.35 + 0.65 * b)))

func _controls(x: float, y: float) -> void:
	var L := [["Accélérer / freiner", "Z / S  ou  flèches", "RT / LT"], ["Tourner", "Q / D  ou  flèches", "Stick gauche"], ["Frein à main", "ESPACE", "A"], ["Nitro", "MAJ", "B ou RB"], ["Réparer : tenir", "RET. ARRIÈRE ou E", "Y"], ["Remettre en piste", "R", "SELECT"], ["Caméra / rétro", "C / V", "X / clic stick droit"], ["Klaxon, corne", "H", "LB"], ["Pause", "ÉCHAP", "START"]]
	if G.vr: L = [["Accélérer / freiner", "Gâchette droite / gauche", ""], ["Tourner", "Attraper le volant (grip) ou stick gauche", ""], ["Frein à main", "X", ""], ["Nitro", "A", ""], ["Réparer : tenir", "B", ""], ["Remettre en piste", "Y", ""], ["Recentrer la vue", "Clic stick droit", ""], ["Klaxon, corne", "Clic stick gauche", ""], ["Pause", "Bouton menu", ""]]
	if not G.vr: txt(G.f_sign, Vector2(x + 300 * S, y - 40 * S), "CLAVIER", 24, Color(1, 0.7, 0.25)); txt(G.f_sign, Vector2(x + 560 * S, y - 40 * S), "MANETTE", 24, Color(1, 0.7, 0.25))
	for r in L: txt(G.f_ui, Vector2(x, y), r[0], 31, LAB); txt(G.f_bold, Vector2(x + 300 * S, y), r[1], 32, CREAM); txt(G.f_bold, Vector2(x + 560 * S, y), r[2], 32, CREAM); y += 55 * S
