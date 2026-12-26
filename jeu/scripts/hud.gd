class_name Hud
extends Control
## Affichage de jeu. role : "pc" (tout), "tab" (tablette du tableau de bord VR), "msg" (messages VR).
var game: Game
var rig: Rig
var role := "pc"
var splats: Array = []
var map_pts := PackedVector2Array()
var S := 1.0
const CREAM := Color(1.0, 0.90, 0.72)
const RED := Color(0.86, 0.05, 0.04)

func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _process(dt: float) -> void:
	for s in splats: s.a -= dt * (0.25 if s.a > 0.6 else 0.45)
	splats = splats.filter(func(s): return s.a > 0.0); queue_redraw()

func txt(f: Font, p: Vector2, t: String, z: float, c: Color, al := 0, out := 0.0) -> float:
	var sz := maxi(4, int(z * S)); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var q := p - Vector2([0.0, w * 0.5, w][al], 0.0)
	if out > 0.0: draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(out * S), Color(0.02, 0.0, 0.01, c.a * 0.92))
	draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c); return w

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
			else: _status(); _gauge(); _map(Vector2(170, 905) * S, 128.0 * S); _pops(); _messages(size.y * 0.27)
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
	var g := game; var W := size.x; var x := 44.0 * S
	for r in [["PIÉTONS", "%d / %d" % [g.kills, g.kills + g.crowd.total - g.crowd.killed], 50], ["ÉPAVES", "%d / %d" % [_wr(), g.cars.size() - 1], 118], ["TOUR", "%d / %d   P%d" % [clampi(g.player.lap, 1, Game.LAPS), Game.LAPS, g.rank], 186]]:
		var y: float = r[2] * S; _plate(Rect2(x, y - 8 * S, 330 * S, 58 * S)); txt(G.f_ui, Vector2(x + 24 * S, y + 32 * S), r[0], 27, Color(0.95, 0.55, 0.42)); txt(G.f_bold, Vector2(x + 306 * S, y + 36 * S), r[1], 38, CREAM, 2)
	var low := g.clock < 15.0 and g.running; var pul := 1.0 + (0.10 * absf(sin(g.time * 7.0)) if low else 0.0)
	_plate(Rect2(W / 2 - 150 * S, 26 * S, 300 * S, 104 * S), 0.6); txt(G.f_title, Vector2(W / 2, 112 * S), _time(ceilf(g.clock)), 92 * pul, Color(1.0, 0.12, 0.08) if low else CREAM, 1, 6)
	_plate(Rect2(W - 390 * S, 42 * S, 346 * S, 66 * S)); txt(G.f_bold, Vector2(W - 66 * S, 91 * S), _fmt(g.credits), 48, Color(1.0, 0.80, 0.25), 2); txt(G.f_ui, Vector2(W - 366 * S, 86 * S), "CRÉDITS", 27, Color(0.95, 0.55, 0.42))
	var y := 128.0 * S
	for e in _effects(): var c: Color = e[2]; txt(G.f_bold, Vector2(W - 60 * S, y + 30 * S), "%s  %d" % [e[0], ceil(e[1])], 32, c, 2, 5); y += 40 * S

func _effects() -> Array:
	var p := game.player; var o := []
	for e in [["NITRO GRATUITE", p.free_nitro, Color(0.4, 0.8, 1)], ["CHAR D'ASSAUT", p.tank, Color(1, 0.8, 0.3)], ["GÉNÉRATRICE", p.tesla, Color(0.6, 0.75, 1)], ["PNEUS SAVONNÉS", p.soap, Color(1, 0.4, 0.3)], ["FOULE EN TRANSE", game.crowd.trance, Color(1, 0.5, 0.9)], ["GROSSES TÊTES", game.crowd.bighead, Color(0.6, 1, 0.5)], ["MINI-PIÉTONS", game.crowd.mini_, Color(0.6, 1, 0.5)]]: if e[1] > 0.0: o.append(e)
	return o

func _gauge() -> void:
	var c := Vector2(size.x - 210 * S, size.y - 190 * S); var p := game.player; var r := 150.0 * S
	draw_circle(c, r * 1.08, Color(0.03, 0.01, 0.02, 0.58)); var a0 := PI * 0.75; var sw := PI * 1.5; var f := clampf(p.rpm / 7000.0, 0, 1)
	draw_arc(c, r, a0, a0 + sw, 64, Color(0.25, 0.12, 0.12, 0.9), 12 * S, true); draw_arc(c, r, a0, a0 + sw * f, 64, Color(1.0, 0.75 - f * 0.65, 0.12), 12 * S, true); draw_arc(c, r, a0 + sw * 0.86, a0 + sw, 20, Color(1, 0.05, 0.03, 0.8), 5 * S, true)
	for i in 8: var a := a0 + sw * i / 7.0; var d := Vector2(cos(a), sin(a)); draw_line(c + d * r * 0.80, c + d * r * 0.90, CREAM, 3 * S, true)
	txt(G.f_bold, c + Vector2(0, 28 * S), str(int(absf(p.speed) * 3.6)), 104, CREAM, 1); txt(G.f_ui, c + Vector2(0, 62 * S), "KM/H", 28, Color(0.95, 0.55, 0.42), 1); txt(G.f_bold, c + Vector2(0, 122 * S), "R" if p.speed < -1.0 else str(p.gear), 50, Color(1, 0.8, 0.3), 1)
	var b := Vector2(size.x - 760 * S, size.y - 92 * S)
	for e in [["NITRO", (100.0 if p.free_nitro > 0 else p.nitro), Color(0.15, 0.65, 1.0), 0.0], ["TÔLE", p.health, Color(1.0 - p.health * 0.0085, 0.12 + p.health * 0.007, 0.10), 40.0]]:
		var y: float = b.y + e[3] * S; txt(G.f_ui, Vector2(b.x + 62 * S, y + 21 * S), e[0], 26, CREAM, 2, 4); draw_rect(Rect2(b.x + 74 * S, y, 270 * S, 24 * S), Color(0.03, 0.01, 0.02, 0.65)); draw_rect(Rect2(b.x + 78 * S, y + 4 * S, 262 * S * e[1] * 0.01, 16 * S), e[2])
	if p.health < 70.0 and not p.down: txt(G.f_ui, Vector2(b.x + 209 * S, b.y - 14 * S), "RETOUR ARRIÈRE : RÉPARER (%d)" % game.repair_cost(), 25, Color(1, 0.75, 0.3) if game.credits >= game.repair_cost() else Color(0.7, 0.5, 0.45), 1, 5)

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
	for m in game.msgs: if not m.big: haut += 50.0 * S
	for n in mini(5, game.pops.size()):
		var q: Dictionary = game.pops[game.pops.size() - 1 - n]
		if cam.is_position_behind(q.p): continue
		var s: Vector2 = cam.unproject_position(q.p) * (size / Vector2(get_viewport().get_visible_rect().size)); s.y -= q.a * 90.0 * S; s.x = clampf(s.x, 320.0 * S, size.x - 320.0 * S)
		if n == 0: s.y = clampf(s.y, haut, size.y * 0.80)
		for t in 5: for u in used: if absf(u.x - s.x) < 600.0 * S and absf(u.y - s.y) < 58.0 * S: s.y = u.y - 60.0 * S
		if s.y < haut: continue
		used.append(s); var k: float = 1.0 - clampf((q.a - 0.8) * 2.0, 0, 1)
		txt(G.f_title, s, q.t, 40 + 3 * mini(q.k, 6), Color(1, 0.82 - 0.07 * mini(q.k, 9), 0.25, k), 1, 7)

func _messages(y: float) -> void:
	var g := game; var X := size.x * 0.5
	if not g.running and not g.over: # depart
		var n := int(ceilf(g.count)); if n <= 3 and n > 0: var k := 1.0 + (g.count - floorf(g.count)) * 0.5; txt(G.f_title, Vector2(X, size.y * 0.52), str(n), (300 if role == "pc" else 190) * k, RED, 1, 14)
	var small := y + (74 if role == "pc" else 66) * S
	if role == "msg":
		for i in mini(1, g.pops.size()): var q: Dictionary = g.pops[-1]; txt(G.f_title, Vector2(X, size.y * 0.9), q.t, 52, Color(1, 0.8, 0.25, 1.0 - clampf((q.a - 0.8) * 2, 0, 1)), 1, 7)
	if g.over: return
	var big = null
	for m in g.msgs: if m.big: big = m
	if big: var a: float = big.a; var k := 1.0 + 0.7 * exp(-a * 14.0); txt(G.f_title, Vector2(X, y), big.t, (118 if role == "pc" else 84) * k, Color(big.c, 1.0 - clampf((a - 1.4) * 1.7, 0, 1)), 1, 12)
	for m in g.msgs: if not m.big: txt(G.f_sign, Vector2(X, small), m.t, 38, Color(m.c, 1.0 - clampf((m.a - 1.9) * 1.6, 0, 1)), 1, 8); small += 50 * S
	if g.combo > 1: txt(G.f_title, Vector2(size.x * (0.86 if role == "pc" else 0.5), size.y * (0.46 if role == "pc" else 0.70)), "x%d" % g.combo, 90 + 8 * mini(g.combo, 10), Color(1, 0.75 - 0.06 * mini(g.combo, 10), 0.1, clampf(g.combo_t, 0, 1)), 1, 10)

func _tab() -> void:
	var g := game; _map(Vector2(150, 150) * S, 118 * S); var x := 300.0 * S; var low := g.clock < 15.0
	txt(G.f_title, Vector2(size.x - 24 * S, 122 * S), _time(ceilf(g.clock)), 128, Color(1, 0.12, 0.08) if low else CREAM, 2); txt(G.f_ui, Vector2(x, 60 * S), "TOUR %d/%d" % [clampi(g.player.lap, 1, Game.LAPS), Game.LAPS], 48, Color(0.5, 0.9, 1)); txt(G.f_ui, Vector2(x, 112 * S), "POSITION %d" % g.rank, 40, CREAM)
	var y := 196.0 * S
	for r in [["PIÉTONS", "%d / %d" % [g.kills, g.kills + g.crowd.total - g.crowd.killed]], ["ÉPAVES", "%d / %d" % [_wr(), g.cars.size() - 1]], ["CRÉDITS", _fmt(g.credits)]]: txt(G.f_ui, Vector2(x, y), r[0], 42, Color(0.95, 0.55, 0.42)); txt(G.f_bold, Vector2(size.x - 24 * S, y), r[1], 54, CREAM, 2); y += 58 * S
	for e in [["NITRO", (100.0 if g.player.free_nitro > 0 else g.player.nitro), Color(0.15, 0.65, 1.0), 385.0], ["TÔLE", g.player.health, Color(1.0 - g.player.health * 0.0085, 0.12 + g.player.health * 0.007, 0.10), 435.0]]: txt(G.f_ui, Vector2(30 * S, (e[3] + 30) * S), e[0], 36, CREAM); draw_rect(Rect2(140 * S, e[3] * S, size.x - 170 * S, 34 * S), Color(0.10, 0.05, 0.06)); draw_rect(Rect2(140 * S, e[3] * S, (size.x - 170 * S) * e[1] * 0.01, 34 * S), e[2])
	var fx := _effects(); if fx.size() > 0: txt(G.f_bold, Vector2(size.x / 2, 530 * S), "%s  %d" % [fx[0][0], ceil(fx[0][1])], 44, fx[0][2], 1)
	elif g.player.health < 70.0: txt(G.f_ui, Vector2(size.x / 2, 528 * S), "B : RÉPARER (%d)" % g.repair_cost(), 40, Color(1, 0.75, 0.3), 1)

func _end() -> void:
	var r: Dictionary = game.result; var X := size.x / 2; var k := clampf(r.t * 1.5, 0, 1); if role == "pc": draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.0, 0.01, 0.62 * k))
	var y := size.y * (0.24 if role == "pc" else 0.26); txt(G.f_title, Vector2(X, y), r.title, 128 if role == "pc" else 78, (Color(1, 0.78, 0.2) if r.win else RED), 1, 12); if role != "pc": txt(G.f_bold, Vector2(X, y + 70 * S), "%s CRÉDITS   A : REJOUER   MENU : QUITTER" % _fmt(game.earned), 34, CREAM, 1, 6); return
	txt(G.f_sign, Vector2(X, y + 66 * S), r.sub, 34, CREAM, 1, 6); y += 170 * S
	for q in [["Piétons écrasés", "%d / %d" % [game.kills, game.crowd.total]], ["Adversaires à la casse", str(game.wrecks)], ["Meilleur enchaînement", "x%d" % game.best_combo], ["Prime de victoire", _fmt(r.bonus)], ["Crédits gagnés", _fmt(game.earned)]]: _plate(Rect2(X - 380 * S, y - 40 * S, 760 * S, 56 * S)); txt(G.f_ui, Vector2(X - 340 * S, y), q[0], 36, Color(0.95, 0.6, 0.45)); txt(G.f_bold, Vector2(X + 340 * S, y), q[1], 42, CREAM, 2); y += 70 * S
	if r.rec: txt(G.f_title, Vector2(X, y + 30 * S), "NOUVEAU RECORD !", 60, Color(1, 0.8, 0.2), 1, 8)
	txt(G.f_bold, Vector2(X, size.y * 0.92), "ENTRÉE : REJOUER        ÉCHAP : MENU", 38, CREAM, 1, 6)
