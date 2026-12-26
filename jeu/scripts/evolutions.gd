extends RefCounted
## Evolutions de vehicule : huit pieces, quatre emplacements, trois niveaux chacune.
## On les gagne en course (victoire, ou trois adversaires detruits), on choisit entre trois propositions, et on monte celles qu'on veut au garage.
## Chaque vehicule a les siennes. Les pieces sont visibles sur la voiture : assets/cars/evo_<vehicule>.glb, fabriquees par outils/evolutions.py
const PLACES := [["avant", "AVANT"], ["flancs", "FLANCS"], ["meca", "MÉCANIQUE"], ["toit", "TOIT"]]
const LISTE := {
	"belier": ["avant", "BÉLIER", "Coups de nez : +%d %% de dégâts, %d %% subis en moins", [[30, 28], [50, 40], [75, 52]]],
	"scies": ["avant", "SCIES CIRCULAIRES", "Elles rongent les voitures au contact. Piétons : +%d %% de crédits", [[50], [80], [120]]],
	"lames": ["flancs", "LAMES DE ROUES", "Crèvent les pneus d'à côté, fauchent les piétons %d cm plus loin", [[45], [65], [90]]],
	"plaques": ["flancs", "TÔLES DE BLINDÉ", "Flancs et arrière : %d %% de dégâts en moins, portes rivetées", [[22], [33], [45]]],
	"bloc": ["meca", "BLOC DE CAMION", "+%d %% de puissance, +%d %% de pointe", [[10, 4], [18, 7], [27, 10]]],
	"reacteur": ["meca", "RÉACTEUR", "Nitro +%d %% de poussée, rechargée %d fois plus vite", [[20, 2], [35, 3], [50, 4]]],
	"cage": ["toit", "CAGE D'ACIER", "Châssis et roues : %d %% d'usure en moins", [[25], [38], [50]]],
	"corne": ["toit", "CORNE DE BRUME", "KLAXON : une onde de %d m couche la foule et renverse les voitures", [[13], [17], [21]]]}
const REPOS := [16.0, 13.0, 10.0] ## secondes entre deux coups de corne
const MAX := 3
const EPAVES := 3 ## adversaires a detruire pour gagner une evolution sans victoire

static func nom(n: String) -> String: return LISTE[n][1]
static func rang(k: int) -> String: return ["", "I", "II", "III"][clampi(k, 0, 3)]
static func texte(n: String, k: int) -> String: return LISTE[n][2] % LISTE[n][3][clampi(k, 1, MAX) - 1]

# ------------------------------------------------------------------ garage : ce qui est gagne, ce qui est monte
static func _fiche(v: String) -> Dictionary:
	var e: Dictionary = G.cfg.evo
	if not e.has(v): e[v] = {"gagne": {}, "monte": {}}
	return e[v]
static func niveau(v: String, n: String) -> int: return int(_fiche(v).gagne.get(n, 0))
static func montee(v: String, place: String) -> String: return String(_fiche(v).monte.get(place, ""))
static func total(v := "") -> int:
	var t := 0
	for k: String in (G.cfg.evo if v == "" else {v: 1}): for n in _fiche(k).gagne.values(): t += int(n)
	return t
## ce que porte la voiture du joueur : { nom : niveau }
static func portees(v: String) -> Dictionary:
	var o := {}
	for n: String in _fiche(v).monte.values(): if n != "" and niveau(v, n) > 0: o[n] = niveau(v, n)
	return o
## choix d'un emplacement : rien, puis chaque piece gagnee
static func tourne(v: String, place: String, d: int) -> bool:
	var L := [""]; for n: String in LISTE: if LISTE[n][0] == place and niveau(v, n) > 0: L.append(n)
	if L.size() < 2: return false
	_fiche(v).monte[place] = L[posmod(L.find(montee(v, place)) + d, L.size())]; return true

## trois propositions pour ce vehicule ; gardees dans la sauvegarde, pour qu'on ne puisse pas les retirer en quittant le jeu
static func tirage(v: String) -> Array:
	var L := LISTE.keys().filter(func(n): return niveau(v, n) < MAX); L.shuffle(); var o := []
	for n in L: if o.size() < 3 and o.filter(func(x): return LISTE[x][0] == LISTE[n][0]).size() < (1 if L.size() > 3 and o.size() < 2 else 2): o.append(n)
	for n in L: if o.size() < 3 and n not in o: o.append(n)
	return o
static func offre(v: String) -> void: ## une evolution de plus a choisir
	if total(v) >= LISTE.size() * MAX: G.cfg.banque += 15000; return
	G.cfg.choix.append([v, tirage(v)])
static func prend(n: String) -> void:
	var q: Array = G.cfg.choix.pop_front(); var f := _fiche(q[0]); f.gagne[n] = mini(MAX, int(f.gagne.get(n, 0)) + 1); f.monte[LISTE[n][0]] = n
	for r in G.cfg.choix: if r[0] == q[0]: r[1] = tirage(q[0]) # les propositions suivantes tiennent compte de ce choix

## les adversaires s'equipent quand le joueur progresse
static func rival(difficulte: int, plus := 0) -> Dictionary:
	var n := clampi(difficulte + int(total() / 4.0) - randi() % 2 + plus, 0, 4); var o := {}; var P := PLACES.map(func(x): return x[0]); P.shuffle()
	for i in n: var L := LISTE.keys().filter(func(x): return LISTE[x][0] == P[i] and x != "corne"); o[L[randi() % L.size()]] = clampi(1 + randi() % (1 + difficulte) + int(total() / 14.0), 1, MAX)
	return o

# ------------------------------------------------------------------ sur la voiture
static func monte(c: Car) -> void:
	for n: String in c.evo:
		var k: int = c.evo[n] - 1; var v: Array = LISTE[n][3][k]
		match n:
			"belier": c.att_av = 1.0 + v[0] * 0.01; c.def_av = 1.0 - v[1] * 0.01
			"plaques": c.def_la = 1.0 - v[0] * 0.01; c.mass *= 1.06; for p in ["door_left", "door_right"]: if c.parts.has(p): c.parts[p].hp = 1e9; c.parts[p].hp0 = 1e9
			"bloc": c.power *= 1.0 + v[0] * 0.01; c.vmax *= 1.0 + v[1] * 0.01
			"reacteur": c.nitro_k = 1.75 * (1.0 + v[0] * 0.01) * 0.98; c.nitro_r = float(v[1])
			"cage": c.fragile["chassis"] = 1.0 - v[0] * 0.01; c.dur_roue = 1.0 / (1.0 - v[0] * 0.01)
			"lames": c.fauche = v[0] * 0.01
	if c.evo.is_empty(): return
	var M := G.model("res://assets/cars/evo_%s.glb" % c.kind, false)
	for nom_: String in M: # evo_<piece>_<niveau>[_...]
		var q := nom_.split("_"); if q.size() < 3 or M[nom_][0] == null or not c.evo.has(q[1]) or c.evo[q[1]] < int(q[2]): continue
		if nom_.ends_with("_roue"):
			for w in c.wheels: var l := _piece(c, M[nom_][0], true); l.position.x = 0.0; w.mi.add_child(l)
			continue
		var fixe: bool = "_pivot" in nom_ or "_tourne" in nom_; var m := _piece(c, M[nom_][0], fixe); m.name = nom_; m.transform = M[nom_][1]; var z: float = {"scies": 0.12, "reacteur": 0.13, "corne": 0.0}.get(q[1], 0.0) * (c.evo[q[1]] - 1)
		if fixe and z > 0.0: m.transform = m.transform * Transform3D(Basis.from_scale(Vector3(1.0 + z, 1.0 + z, 1.0 + z)), Vector3.ZERO)
		c.body_vis.add_child(m); var ab: AABB = m.transform * m.mesh.get_aabb()
		c.parts[nom_] = {"node": m, "c": ab.get_center(), "size": ab.size, "hp": 1e9, "hp0": 1e9, "on": true, "x0": m.transform, "cache": q[1] in ["corne", "cage"] and c.kind != "", "evo": true, "fixe": fixe}
		if "_tourne" in nom_: c.scies.append({"m": m, "x0": m.transform, "s": -1.0 if nom_.ends_with("g") else 1.0})

static func _piece(c: Car, me: Mesh, fixe: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = me; m.layers = 2
	for i in me.get_surface_count(): m.set_surface_override_material(i, c._shader_mat((me.surface_get_material(i) as Material).resource_name, fixe))
	return m

## a chaque pas : scies et lames travaillent au contact
static func agit(c: Car, dt: float) -> void:
	if c.corne_t > 0.0: c.corne_t = maxf(0.0, c.corne_t - dt)
	if not c.game or c.wrecked or c.down or c.locked or not (c.evo.has("scies") or c.evo.has("lames")): return
	var X := c.global_transform; var ks: int = c.evo.get("scies", 0); var kl: int = c.evo.get("lames", 0); var sp := c.linear_velocity.length()
	for o: Car in c.game.cars:
		if o == c or o.wrecked or o.ghost > 0.0 or c.ghost > 0.0 or X.origin.distance_squared_to(o.global_position) > 42.0: continue
		var I := o.global_transform.affine_inverse(); var dur: float = (0.05 if o.tank > 0.0 else 1.0) * c.game.usure_k(o, c)
		if ks > 0: # les disques, devant
			for s in [-1.0, 1.0]:
				var P := X * Vector3(s * c.half.x * 0.8, c.info.zs * 0.55, -c.half.z - 0.62); var p := I * P; var d := (p.abs() - Vector3(o.half.x, o.half.y * 1.2, o.half.z)).max(Vector3.ZERO).length()
				if d > 0.55: continue
				var m := (9.0 + 4.0 * ks) * dt * dur / o.armor; o.casse.use("chassis", m * 0.8 * o.fragile.get("chassis", 1.0)); o.casse.use("direction" if p.z < 0.0 else "boite", m * 0.7)
				for w in o.wheels: if w.on and Vector2(p.x - w.rest.x, p.z - w.rest.z).length() < 1.0: o.casse.use_roue(w, m * 4.0)
				if randf() < 0.5: c.fx.sparks(P.lerp(o.global_position, 0.12), c.global_basis.x * s * -7.0 + Vector3.UP * 3.0, 4)
				if randf() < dt * 5.0: o.casse.plier(p.limit_length(o.half.z), (-p).normalized() * Vector3(1, 0.3, 1), 0.07, 0.45); o.casse.pieces(p, 5.0)
				G.play("scie", P, 2.0, randf_range(0.9, 1.1), 0.22); o.last_by = c; o.last_by_t = c.game.time; o.apres_choc(c, m)
		if kl > 0 and sp > 5.0: # les lames, au moyeu des roues
			for w in c.wheels:
				if not w.on: continue
				var s := -1.0 if w.left else 1.0; var P: Vector3 = X * (w.rest + Vector3(s * (0.22 + c.fauche * 0.6), 0, 0)); var p: Vector3 = I * P
				for v in o.wheels:
					if not v.on or absf(p.x - v.rest.x) > 0.55 or absf(p.z - v.rest.z) > v.r + 0.35: continue
					o.casse.use_roue(v, (34.0 + 14.0 * kl) * dt * dur * clampf(sp / 16.0, 0.4, 1.3)); if randf() < 0.6: c.fx.sparks(P, c.linear_velocity * 0.4 + Vector3.UP * 2.0, 5)
					G.play("scie", P, -1.0, randf_range(1.2, 1.5), 0.16); o.last_by = c; o.last_by_t = c.game.time; o.apres_choc(c, 0.4)

static func anime(c: Car, dt: float) -> void:
	for q in c.scies: q["a"] = q.get("a", 0.0) + q.s * dt * (26.0 if not c.wrecked else 0.0); q.m.transform = q.x0 * Transform3D(Basis(Vector3.UP, q.a), Vector3.ZERO)

## klaxon : l'onde de choc de la corne de brume ; vrai si elle est partie
static func corne(c: Car) -> bool:
	var k: int = c.evo.get("corne", 0); if k == 0 or c.corne_t > 0.0 or c.wrecked or c.down or not c.game: return false
	c.corne_t = REPOS[k - 1]; var R: float = LISTE.corne[3][k - 1][0]; var P := c.global_position + Vector3.UP; G.play("corne", P, 9.0); c.fx.onde(P, R); c.game.shake(0.8)
	c.game.crowd.blast(P, R * 0.8, c, "SOUFFLÉ")
	for o: Car in c.game.cars:
		if o == c or o.wrecked: continue
		var d := o.global_position - c.global_position; var L := d.length(); if L > R: continue
		var f := 1.0 - 0.6 * L / R; o.apply_impulse((d.normalized() + Vector3.UP * 0.55) * o.mass * (7.0 + 2.0 * k) * f * (0.2 if o.tank > 0.0 else 1.0), Vector3(randf_range(-0.5, 0.5), 0.5, randf_range(-0.8, 0.8))); o.last_by = c; o.last_by_t = c.game.time; o.hurt((4.0 + 3.0 * k) * f / o.armor, c)
	return true
