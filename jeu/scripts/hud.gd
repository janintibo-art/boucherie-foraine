class_name Hud
extends Control
## Affichage de jeu. role : "pc" (tout), "tab" (tablette du tableau de bord VR), "msg" (messages VR).
const CASSE := preload("res://scripts/casse.gd")
const EVO := preload("res://scripts/evolutions.gd")
const TOURNEE := preload("res://scripts/tournee.gd")
var game: Game
var rig: Rig
var role := "pc"
var splats: Array = []
var map_pts := PackedVector2Array()
var S := 1.0
var CREAM: Color = G.circuit().clair
var RED: Color = G.circuit().vif
var LAB: Color = G.circuit().etiq

func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(dt: float) -> void:
	for s in splats: s.a -= dt * (0.25 if s.a > 0.6 else 0.45)
	splats = splats.filter(func(s): return s.a > 0.0); queue_redraw()

func txt(f: Font, p: Vector2, t: String, z: float, c: Color, al := 0, out := 0.0) -> float: return G.ecrit(self, S, f, p, t, z, c, al, out)

func add_splat(p: Vector3) -> void:
	if role != "pc" or G.cfg.gore == 0 or not rig or rig.mode == 2: return
	var d := rig.cam.global_position.distance_to(p); if d > 12.0 or randf() > 1.15 - d * 0.075: return
	splats.append({"p": Vector2(randf(), randf_range(0.05, 0.95)), "z": randf_range(160, 420) * (1.3 - d * 0.06), "r": randf() * TAU, "a": randf_range(0.75, 1.1), "t": randi() % 3}); if splats.size() > 9: splats.pop_front()

func _draw() -> void:
	S = size.y / (1080.0 if role == "pc" else (560.0 if role == "tab" else 420.0))
	if role == "tab": draw_rect(Rect2(Vector2.ZERO, size), Color(0.016, 0.010, 0.014))
	if not game or not is_instance_valid(game) or not game.player: return
	match role:
		"pc":
			_splat_draw()
			if game.over: _end()
			else: _status(); _meute(Vector2(size.x * 0.5, 86.0 * S), 92.0, 118.0); _vie(Vector2(size.x * 0.5, 186.0 * S), 620.0 * S, 18.0 * S, 34.0); _gauge(); _map(Vector2(170, 905) * S, 128.0 * S); _pops(); _messages(size.y * (0.385 if not game.running else (0.30 if game.boss == null or game.boss.wrecked else 0.345)))
		"tab": _tab()
		"msg": _messages(size.y * 0.34); if game.over: _end()

func _splat_draw() -> void:
	for s in splats:
		var z: float = s.z * S * 1.6; draw_set_transform(s.p * size, s.r, Vector2.ONE); draw_texture_rect(G.tex("blood%d" % s.t), Rect2(-z / 2, -z / 2, z, z), false, Color(1.7, 1.2, 1.2, clampf(s.a, 0, 1) * 0.93)); draw_set_transform(Vector2.ZERO)

func _plate(r: Rect2, a := 0.55) -> void:
	var k := 14.0 * S; draw_colored_polygon(PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x - k, r.end.y), Vector2(r.position.x, r.end.y)]), Color(0.03, 0.01, 0.02, a)); draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x - k, r.end.y), RED, 3.0 * S)

func _time(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]
func _fmt(n: int) -> String:
	var s := str(absi(n)); var o := ""
	for i in s.length(): o += s[i]; if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1: o += " "
	return ("-" if n < 0 else "") + o
func _wr() -> int: return game.cars.filter(func(c): return c != game.player and c.wrecked).size()

func _status() -> void:
	var g := game; var W := size.x; var x := 44.0 * S; var y := 42.0 * S
	for r in [["ÉPAVES", "%d / %d" % [_wr(), g.cars.size() - 1]], ["PIÉTONS", _fmt(g.kills)]]: _plate(Rect2(x, y, 300 * S, 58 * S)); txt(G.f_ui, Vector2(x + 24 * S, y + 40 * S), r[0], 27, LAB); txt(G.f_bold, Vector2(x + 276 * S, y + 44 * S), r[1], 38, CREAM, 2); y += 68 * S
	_plate(Rect2(W - 390 * S, 42 * S, 346 * S, 66 * S)); txt(G.f_bold, Vector2(W - 66 * S, 91 * S), _fmt(g.credits), 48, Color(1.0, 0.80, 0.25), 2); txt(G.f_ui, Vector2(W - 366 * S, 86 * S), "CRÉDITS", 27, LAB)
	y = 128.0 * S
	for e in _effects(): var c: Color = e[2]; txt(G.f_bold, Vector2(W - 60 * S, y + 30 * S), "%s  %d" % [e[0], ceil(e[1])], 32, c, 2, 5); y += 40 * S

## tous les vehicules vus de dessus, avec ce qu'il leur reste : le dernier qui roule gagne
func _meute(c: Vector2, h: float, e: float) -> void:
	var L: Array = [game.player]; for k in game.cars: if k != game.player: L.append(k)
	var n := L.size(); var x := c.x - e * S * (n - 1) * 0.5; _plate(Rect2(x - e * S * 0.62, c.y - h * S * 0.62, e * S * (n + 0.24), h * S * 1.55), 0.55)
	for k: Car in L:
		if k == game.player: draw_rect(Rect2(x - e * S * 0.44, c.y - h * S * 0.56, e * S * 0.88, h * S * 1.40), Color(LAB, 0.16))
		CASSE.dessine(self, k, Vector2(x, c.y), h * S, game.time); txt(G.f_ui, Vector2(x, c.y + h * S * 0.76), "TOI" if k == game.player else String(COURT.get(k.kind, k.pname)), h * 0.25, CREAM if not k.wrecked else Color(0.55, 0.38, 0.36), 1)
		if k.wrecked: # rayee de la liste
			var d := Vector2(h * 0.30, h * 0.42) * S; for q in [1.0, -1.0]: draw_line(Vector2(x, c.y) - d * Vector2(q, 1), Vector2(x, c.y) + d * Vector2(q, 1), Color(1.0, 0.06, 0.04), h * 0.065 * S, true)
		x += e * S
const COURT := {"faucheuse": "FAUCHEUSE", "corbillard": "CORBILLARD", "glacier": "GLACIER", "tamponneuse": "TAMPON", "barbapapa": "À PAPA", "bolide": "BOZO", "bus": "LE BUS", "eboueur": "L'ÉBOUEUR", "depanneur": "DÉPANNEUR", "friteuse": "FRITEUSE"}
## ce qui reste au boss
func _vie(o: Vector2, w: float, h: float, z: float) -> void:
	var b: Car = game.boss; if b == null or b.wrecked or not game.running: return # avant le depart, sa place est prise par le nom de la course
	var k := clampf(b.health * 0.01, 0.0, 1.0); draw_rect(Rect2(o.x - w * 0.5 - 4 * S, o.y - 4 * S, w + 8 * S, h + 8 * S), Color(0.03, 0.01, 0.02, 0.75)); draw_rect(Rect2(o.x - w * 0.5, o.y, w * k, h), Color(0.95, 0.10, 0.05).lerp(Color(1.0, 0.65, 0.1), k * 0.5))
	for i in range(1, 10): draw_line(Vector2(o.x - w * 0.5 + w * i * 0.1, o.y), Vector2(o.x - w * 0.5 + w * i * 0.1, o.y + h), Color(0.03, 0.01, 0.02, 0.6), 2 * S)
	txt(G.f_bold, Vector2(o.x, o.y + h + z * S), b.pname, z, CREAM, 1, 6)

func _effects() -> Array:
	var p := game.player; var o := []
	for e in [["NITRO GRATUITE", p.free_nitro, Color(0.4, 0.8, 1)], ["CHAR D'ASSAUT", p.tank, Color(1, 0.8, 0.3)], ["GÉNÉRATRICE", p.tesla, Color(0.6, 0.75, 1)], ["MÉCANO DE POCHE", game.soin, Color(0.5, 1.0, 0.5)], ["PNEUS SAVONNÉS", p.soap, Color(1, 0.4, 0.3)], ["FOULE EN TRANSE", game.crowd.trance, Color(1, 0.5, 0.9)], ["GROSSES TÊTES", game.crowd.bighead, Color(0.6, 1, 0.5)], ["MINI-PIÉTONS", game.crowd.mini_, Color(0.6, 1, 0.5)]]: if e[1] > 0.0: o.append(e)
	return o

func _gauge() -> void:
	var c := Vector2(size.x - 210 * S, size.y - 190 * S); var p := game.player; var r := 150.0 * S
	draw_circle(c, r * 1.08, Color(0.03, 0.01, 0.02, 0.58)); var a0 := PI * 0.75; var sw := PI * 1.5; var f := clampf(p.rpm / 7000.0, 0, 1)
	draw_arc(c, r, a0, a0 + sw, 64, Color(0.25, 0.12, 0.12, 0.9), 12 * S, true); draw_arc(c, r, a0, a0 + sw * f, 64, Color(1.0, 0.75 - f * 0.65, 0.12) if G.cfg.circuit == 0 else Color.from_hsv(lerpf(0.52, 0.95, f), 0.88, 1.0), 12 * S, true); draw_arc(c, r, a0 + sw * 0.86, a0 + sw, 20, Color(1, 0.05, 0.03, 0.8), 5 * S, true)
	for i in 8: var a := a0 + sw * i / 7.0; var d := Vector2(cos(a), sin(a)); draw_line(c + d * r * 0.80, c + d * r * 0.90, CREAM, 3 * S, true)
	txt(G.f_bold, c + Vector2(0, 28 * S), str(int(absf(p.speed) * 3.6)), 104, CREAM, 1); txt(G.f_ui, c + Vector2(0, 62 * S), "KM/H", 28, LAB, 1); txt(G.f_bold, c + Vector2(0, 122 * S), "R" if p.speed < -1.0 else str(p.gear), 50, Color(1, 0.8, 0.3), 1)
	var b := Vector2(size.x - 834 * S, size.y - 92 * S)
	txt(G.f_ui, Vector2(b.x + 62 * S, b.y + 61 * S), "NITRO", 26, CREAM, 2, 4); draw_rect(Rect2(b.x + 74 * S, b.y + 40 * S, 230 * S, 24 * S), Color(0.03, 0.01, 0.02, 0.65)); draw_rect(Rect2(b.x + 78 * S, b.y + 44 * S, 222 * S * (100.0 if p.free_nitro > 0 else p.nitro) * 0.01, 16 * S), Color(0.15, 0.65, 1.0))
	if p.evo.has("corne"): var k: float = 1.0 - p.corne_t / EVO.REPOS[p.evo.corne - 1]; txt(G.f_ui, Vector2(b.x + 62 * S, b.y + 21 * S), "CORNE", 26, CREAM, 2, 4); draw_rect(Rect2(b.x + 74 * S, b.y, 230 * S, 24 * S), Color(0.03, 0.01, 0.02, 0.65)); draw_rect(Rect2(b.x + 78 * S, b.y + 4 * S, 222 * S * k, 16 * S), Color(1.0, 0.75, 0.2) if k >= 1.0 else Color(0.6, 0.4, 0.15))
	var o := Vector2(size.x - 440 * S, size.y - 138 * S); _plate(Rect2(o.x - 66 * S, o.y - 118 * S, 132 * S, 236 * S), 0.5); CASSE.dessine(self, p, o, 208 * S, game.time)
	var k := game.repair_cost()
	if k > 300 and not p.down: txt(G.f_ui, Vector2(b.x + 304 * S, b.y + (18 if not p.evo.has("corne") else -16) * S), "TIENS [RET. ARRIÈRE] : RÉPARER (%s)" % _fmt(k), 25, Color(1, 0.75, 0.3) if game.credits > 0 else Color(0.7, 0.5, 0.45), 2, 5)

func _map(c: Vector2, r: float) -> void:
	var p := game.player; var w := game.world; draw_circle(c, r * 1.06, Color(0.03, 0.01, 0.02, 0.62)); var sc := r / 92.0; var X := p.global_transform; var a := X.basis.get_euler().y; var o := Vector2(X.origin.x, X.origin.z)
	var f := func(v: Vector3) -> Vector2: return (Vector2(v.x, v.z) - o).rotated(a) * sc
	var pts := PackedVector2Array(); var n := w.track.size()
	for i in range(0, n + 3, 3):
		var q: Vector2 = f.call(w.track[i % n])
		if q.length() < r: pts.append(c + q)
		else:
			if pts.size() > 1: draw_polyline(pts, Color(0.75, 0.62, 0.62, 0.75), 9 * S, true)
			pts = PackedVector2Array()
	if pts.size() > 1: draw_polyline(pts, Color(0.75, 0.62, 0.62, 0.75), 9 * S, true)
	var cr := game.crowd
	for i in cr.active: if cr.alive[i]: var q := (Vector2(cr.px[i], cr.pz[i]) - o).rotated(a) * sc; if q.length_squared() < r * r: draw_rect(Rect2(c + q - Vector2(1.6, 1.6) * S, Vector2(3.2, 3.2) * S), Color(1, 0.35, 0.3, 0.85))
	for g in game.gifts: if g.t <= 0.0: var q: Vector2 = f.call(g.p); if q.length() < r: draw_rect(Rect2(c + q - Vector2(3, 3) * S, Vector2(6, 6) * S), Color(0.75, 0.3, 1.0))
	for k in game.cars:
		if k == p or k.wrecked: continue
		var q: Vector2 = f.call(k.global_position); q = q.limit_length(r); draw_circle(c + q, 7 * S, Color(1, 0.7, 0.1))
	var cp: Vector2 = f.call(w.track[w.L.checkpoints[p.cp]]); draw_circle(c + cp.limit_length(r), 9 * S, Color(0.2, 1, 0.35)); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13) * S, c + Vector2(9, 10) * S, c + Vector2(-9, 10) * S]), Color.WHITE); draw_arc(c, r * 1.05, 0, TAU, 64, RED, 4 * S, true)

func _pops() -> void: # les plus recents en bas, les autres s'empilent au-dessus sans se chevaucher ni couvrir les messages du haut
	var cam := get_viewport().get_camera_3d(); if not cam: return
	var used: Array = []; var haut := size.y * 0.27 + 100.0 * S
	for n in mini(5, game.pops.size()):
		var q: Dictionary = game.pops[game.pops.size() - 1 - n]
		if cam.is_position_behind(q.p): continue
		var s: Vector2 = cam.unproject_position(q.p) * (size / Vector2(get_viewport().get_visible_rect().size)); s.y -= q.a * 90.0 * S; s.x = clampf(s.x, 320.0 * S, size.x - 320.0 * S)
		if n == 0: s.y = clampf(s.y, haut, size.y * 0.80)
		for t in 5: for u in used: if absf(u.x - s.x) < 600.0 * S and absf(u.y - s.y) < 58.0 * S: s.y = u.y - 60.0 * S
		if s.y < haut: continue
		used.append(s); var k: float = 1.0 - clampf((q.a - 0.8) * 2.0, 0, 1)
		txt(G.f_title, s, q.t, 40 + 3 * mini(q.k, 6), Color(1, 0.82 - 0.07 * mini(q.k, 9), 0.25, k), 1, 7)

## reduction pour qu'un texte tienne dans une largeur (en points d'un ecran de 1080 lignes)
func _tient(f: Font, t: String, z: float, l: float) -> float:
	var q := G.lettres(f, z); f = q[0]; z = q[1] # comme G.ecrit
	return minf(1.0, l / maxf(1.0, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(z)).x))
func _messages(y: float) -> void:
	var g := game; var X := size.x * 0.5
	if not g.running and not g.over: # depart
		var n := int(ceilf(g.count)); if n <= 3 and n > 0: var k := 1.0 + (g.count - floorf(g.count)) * 0.5; txt(G.f_title, Vector2(X, size.y * 0.52), str(n), (300 if role == "pc" else 190) * k, RED, 1, 14)
	if not g.running and not g.over and not g.trn.is_empty(): txt(G.f_sign, Vector2(X, (218 if G.cfg.circuit != 2 else 230) * S if role == "pc" else y - 60 * S), "COURSE %d : %s" % [G.course + 1, g.trn.nom], 56 if role == "pc" else 46, Color(1, 0.8, 0.3), 1, 8); txt(G.f_ui, Vector2(X, (270 if G.cfg.circuit != 2 else 276) * S if role == "pc" else y - 14 * S), g.trn.txt, 34 if role == "pc" else 32, CREAM, 1, 6)
	var small := y + (74 if role == "pc" else 66) * S
	if g.running and g.player.down: # en panne : le temps de payer
		var t := "%d" % ceilf(maxf(0.0, g.sursis)); txt(G.f_title, Vector2(X, y + (150 if role == "pc" else 90) * S), t, (190 if role == "pc" else 130) * (1.0 + 0.25 * fposmod(g.sursis, 1.0)), Color(1.0, 0.12, 0.06), 1, 12); txt(G.f_sign, Vector2(X, y + (215 if role == "pc" else 140) * S), ("[RETOUR ARRIÈRE] : PAYER LE DÉPANNEUR" if not G.vr else "B : PAYER LE DÉPANNEUR") if g.credits >= g.prix_panne() else "PAS DE QUOI PAYER LE DÉPANNEUR", 40 if role == "pc" else 34, CREAM, 1, 8)
		txt(G.f_bold, Vector2(X, y + (268 if role == "pc" else 184) * S), "%s crédits demandés, %s en poche" % [_fmt(g.prix_panne()), _fmt(g.credits)], 36 if role == "pc" else 32, Color(0.5, 1.0, 0.5) if g.credits >= g.prix_panne() else Color(1, 0.4, 0.3), 1, 6); return
	if g.running and g.duree < 6.0 and g.msgs.is_empty(): txt(G.f_sign, Vector2(X, y), "LE DERNIER QUI ROULE GAGNE", 44 if role == "pc" else 38, Color(CREAM, clampf(6.0 - g.duree, 0, 1)), 1, 8)
	if role == "msg":
		for i in mini(1, g.pops.size()): var q: Dictionary = g.pops[-1]; txt(G.f_title, Vector2(X, size.y * 0.9), q.t, 52, Color(1, 0.8, 0.25, 1.0 - clampf((q.a - 0.8) * 2, 0, 1)), 1, 7)
	if g.over: return
	var big = null
	for m in g.msgs: if m.big: big = m
	if big: var a: float = big.a; var k := (1.0 + 0.7 * exp(-a * 14.0)) * (_tient(G.f_title, big.t, 118.0, 940.0) if role == "pc" else _tient(G.f_title, big.t, 84.0, size.x / S * 0.94)); txt(G.f_title, Vector2(X, y), big.t, (118 if role == "pc" else 84) * k, Color(big.c, 1.0 - clampf((a - 1.4) * 1.7, 0, 1)), 1, 12)
	if role == "pc": # en colonne a gauche : le milieu de l'ecran reste libre pour voir la casse
		small = 228.0 * S
		for m in g.msgs: if not m.big: txt(G.f_sign, Vector2(48.0 * S, small), m.t, 30.0 * _tient(G.f_sign, m.t, 30.0, 450.0), Color(m.c, 1.0 - clampf((m.a - 1.9) * 1.6, 0, 1)), 0, 7); small += 42.0 * S
	else: for m in g.msgs: if not m.big: txt(G.f_sign, Vector2(X, small), m.t, 38, Color(m.c, 1.0 - clampf((m.a - 1.9) * 1.6, 0, 1)), 1, 8); small += 50 * S
	if g.combo > 1: txt(G.f_title, Vector2(size.x * (0.86 if role == "pc" else 0.5), size.y * (0.46 if role == "pc" else 0.70)), "x%d" % g.combo, 90 + 8 * mini(g.combo, 10), Color(1, 0.75 - 0.06 * mini(g.combo, 10), 0.1, clampf(g.combo_t, 0, 1)), 1, 10)

func _tab() -> void:
	var g := game; var p := g.player; _map(Vector2(132, 236) * S, 104 * S); _meute(Vector2(size.x * 0.5, 62 * S), 74.0, 136.0); var bo: bool = g.boss != null and not g.boss.wrecked
	if bo: var bw := size.x - 60 * S; draw_rect(Rect2(30 * S, 129 * S, bw, 12 * S), Color(0.10, 0.05, 0.06)); draw_rect(Rect2(30 * S, 129 * S, bw * g.boss.health * 0.01, 12 * S), Color(0.95, 0.10, 0.05))
	var x := 268.0 * S; var y := 190.0 * S
	for r in [["ÉPAVES", "%d / %d" % [_wr(), g.cars.size() - 1]], ["PIÉTONS", _fmt(g.kills)], ["CRÉDITS", _fmt(g.credits)]]: txt(G.f_ui, Vector2(x, y), r[0], 40, LAB); txt(G.f_bold, Vector2(size.x - 218 * S, y), r[1], 52, CREAM, 2); y += 62 * S
	CASSE.dessine(self, p, Vector2(size.x - 104 * S, 262 * S), 250 * S, g.time); var B := [["NITRO", (100.0 if p.free_nitro > 0 else p.nitro), Color(0.15, 0.65, 1.0)]]; if p.evo.has("corne"): B.append(["CORNE", 100.0 * (1.0 - p.corne_t / EVO.REPOS[p.evo.corne - 1]), Color(1.0, 0.75, 0.2)])
	y = 410.0 * S
	for e in B: txt(G.f_ui, Vector2(30 * S, y + 30 * S), e[0], 36, CREAM); draw_rect(Rect2(150 * S, y, size.x - 380 * S, 34 * S), Color(0.10, 0.05, 0.06)); draw_rect(Rect2(150 * S, y, (size.x - 380 * S) * e[1] * 0.01, 34 * S), e[2]); y += 46 * S
	var fx := _effects(); var k := g.repair_cost()
	if k > 300: txt(G.f_ui, Vector2(size.x / 2, 536 * S), "TIENS B : RÉPARER (%s)" % _fmt(k), 40, Color(1, 0.75, 0.3) if g.credits > 0 else Color(0.7, 0.5, 0.45), 1)
	elif fx.size() > 0: txt(G.f_bold, Vector2(size.x / 2, 536 * S), "%s  %d" % [fx[0][0], ceil(fx[0][1])], 44, fx[0][2], 1)

func _end() -> void:
	var r: Dictionary = game.result; var X := size.x / 2; var k := clampf(r.t * 1.5, 0, 1); if role == "pc": draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.0, 0.01, 0.62 * k))
	var y := size.y * (0.20 if role == "pc" else 0.24); txt(G.f_title, Vector2(X, y), r.title, 128 if role == "pc" else 78, (Color(1, 0.78, 0.2) if r.win else RED), 1, 12); var ch: bool = not G.cfg.choix.is_empty()
	var tr: bool = not game.trn.is_empty(); var go := "CHOISIR TON ÉVOLUTION" if ch else ("REJOUER" if not tr else ("CHAMPIONNAT" if r.win else "RÉESSAYER"))
	var suite := (("ENTRÉE : %s" % go) + ("" if ch else "        ÉCHAP : MENU")) if role == "pc" else (("A : %s" % go) + ("" if ch else "   MENU : QUITTER")); var gain := _gain(r)
	if role != "pc": txt(G.f_bold, Vector2(X, y + 60 * S), "%s   %s CRÉDITS" % [_rang(game.place), _fmt(game.earned)], 36, CREAM, 1, 6); txt(G.f_bold, Vector2(X, y + 162 * S), gain, 34, Color(1, 0.8, 0.2), 1, 6); txt(G.f_bold, Vector2(X, y + 112 * S), suite, 38, Color(1, 0.8, 0.3) if ch else CREAM, 1, 6); return
	txt(G.f_sign, Vector2(X, y + 66 * S), r.sub, 34, CREAM, 1, 6); y += 154 * S
	for q in [["Place", "%s sur %d" % [_rang(game.place), game.cars.size()]], ["Adversaires détruits par toi", str(game.wrecks)], ["Piétons écrasés (bonus)", _fmt(game.kills)], ["Meilleur enchaînement", "x%d" % game.best_combo], ["Prime de place", _fmt(r.bonus)], ["Crédits gagnés", _fmt(game.earned)]]: _plate(Rect2(X - 380 * S, y - 40 * S, 760 * S, 56 * S)); txt(G.f_ui, Vector2(X - 340 * S, y), q[0], 36, LAB); txt(G.f_bold, Vector2(X + 340 * S, y), q[1], 42, CREAM, 2); y += 66 * S
	y += 22 * S; if gain != "": txt(G.f_title, Vector2(X, y), gain, 60 * _tient(G.f_title, gain, 60, 1500.0), Color(1, 0.8, 0.2), 1, 8); y += 58 * S
	if r.evo > 0: txt(G.f_title, Vector2(X, y), "ÉVOLUTION GAGNÉE !" if r.evo == 1 else "%d ÉVOLUTIONS GAGNÉES !" % r.evo, 62 * (1.0 + 0.04 * sin(r.t * 6.0)), Color(1, 0.8, 0.2), 1, 8); y += 56 * S
	txt(G.f_ui, Vector2(X, y), "%sProchaine évolution : une victoire, ou encore %d adversaire%s à détruire." % ["Nouveau record !  " if r.rec else "", EVO.EPAVES - G.cfg.pieces, "s" if EVO.EPAVES - G.cfg.pieces > 1 else ""], 30, CREAM, 1, 6)
	txt(G.f_bold, Vector2(X, size.y * 0.93), suite, 40, Color(1, 0.8, 0.3) if ch else CREAM, 1, 6); txt(G.f_ui, Vector2(X, size.y * 0.93 + 42 * S), "PARTIE %d ENREGISTRÉE" % G.cfg.partie, 26, LAB, 1, 5)
func _gain(r: Dictionary) -> String: ## ce que le championnat vient de donner
	if game.trn.is_empty(): return ""
	if r.prise != "": return "%s EST À TOI !" % G.SPECS[r.prise].nom
	if not r.suite: return ""
	return "CHAMPION ! TOUTE LA TOURNÉE EST À TOI" if TOURNEE.faites() == TOURNEE.COURSES.size() else ("ÉTAPE %d TERMINÉE" % ((G.course + 1) / 3) if G.course % 3 == 2 else "COURSE %d OUVERTE" % (G.course + 2))
func _rang(n: int) -> String: return "1er" if n == 1 else "%de" % n
