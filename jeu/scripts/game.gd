class_name Game
extends Node3D
## Regles : le dernier vehicule qui roule gagne. Les pietons, les portes et les cascades ne sont que des bonus : ils donnent des credits, et les credits paient les reparations.
const EVO := preload("res://scripts/evolutions.gd")
const TOURNEE := preload("res://scripts/tournee.gd")
const BOSS := preload("res://scripts/boss.gd")
const PRIMES := [8000, 4000, 2500, 1500, 800, 400] ## selon la place
const GIFTS := [
	["NITRO À VOLONTÉ", 12, true], ["RÉPARATION EXPRESS", 10, true], ["CHAR D'ASSAUT", 8, true], ["FOULE EN TRANSE", 8, true], ["GROSSES TÊTES", 7, true], ["GÉNÉRATRICE FOLLE", 10, true],
	["BOMBE À CLOWNS", 9, true], ["MÉCANO DE POCHE", 12, true], ["PACTOLE : 2000 CRÉDITS", 9, true], ["PNEUS SAVONNÉS", 6, false], ["RESSORT DANS LE CHÂSSIS", 6, true], ["MINI-PIÉTONS", 6, true], ["SABOTAGE CHEZ LE VOISIN", 8, true]]
const COMBO := {2: "DOUBLÉ", 3: "TRIPLÉ", 5: "CARNAGE", 8: "BOUCHERIE", 12: "HÉCATOMBE", 17: "APOCALYPSE FORAINE"}
var world: World
var fx: Fx
var crowd: Crowd
var cars: Array = []
var player: Car
var rig: Node
var hud: Node
var time := 0.0
var duree := 0.0 ## temps de course
var count := 4.2
var credits := 0
var earned := 0
var running := false
var over := false
var result := {}
var combo := 0
var combo_t := 0.0
var best_combo := 0
var kills := 0
var wrecks := 0
var msgs: Array = []
var pops: Array = []
var gifts: Array = []
var start_pos := Vector3.ZERO
var gates: Array = []
var _dmg_acc := 0.0
var _dmg_t := 0.0
var sursis := 0.0 ## vehicule en panne : secondes pour payer le depanneur
var pannes := 0 ## le depanneur double son prix a chaque fois
var facture := 0.0 ## reparation en cours
var _rep_t := 0.0
var _rep_son := 0.0
var _reste := 0.0
var duel := false
var place := 6
var trn := {} ## course du championnat (tournee.gd), vide en course libre
var boss: Car
var _tesla := 0.0
var _ring_side := 0.0
var _slow := 0.0
var _last_sec := 99
var _anthem: AudioStreamPlayer
var _air := 0.0
var _spin := 0.0

func start(kind: String) -> void:
	time = 0.0; duree = 0.0; credits = [3000, 1500, 500][G.cfg.difficulte]; var n := world.track.size(); var names := G.CARS.slice(0, G.BASE).filter(func(x): return x != kind); names.shuffle()
	trn = TOURNEE.course(); var q := trn; if not q.is_empty(): credits += 1000 * (1 + G.course / 3) # de quoi reparer des les premiers coups
	var k := TOURNEE.tour_k() if not q.is_empty() else 1.0; var nb: int = q.get("n", 5); if q.has("boss"): names.insert(nb, q.boss); nb += 1
	start_pos = world.track[n - 12]
	for i in nb + 1:
		var pl := i == nb; var bo: bool = not pl and q.has("boss") and i == nb - 1; var c := Car.new(); c.setup(kind if pl else names[i], pl, world, fx, self, EVO.portees(kind) if pl else (TOURNEE.KITS[q.boss] if bo else EVO.rival(G.cfg.difficulte, q.get("kit", 0)))); var ti: int = n - 5 - i * 3 / 2 * 2; add_child(c)
		var s: float = (3.1 if i % 2 == 0 else -3.1); var P: Vector3 = world.track[ti] + world.tdir[ti].cross(Vector3.UP) * s; P.y = world.height(P.x, P.z) + 0.12
		c.teleport(Transform3D(Basis.looking_at(world.tdir[ti]), P)); c.ti = ti; cars.append(c); c.ghost = 0.0; c.locked = true
		if pl: player = c
		else: Ai.init(c, [0.30, 0.55, 0.8][G.cfg.difficulte] * randf_range(0.7, 1.3), [0.35, 0.65, 1.0][G.cfg.difficulte] * randf_range(0.8, 1.1)); c.dur = q.get("dur", 1.0) * k; c.ai.aggr *= q.get("envie", 1.0); c.ai["clan"] = q.get("clan", false); c.ai["haine"] = q.get("haine", 0.0); if q.has("boss"): c.ai.aggr *= 0.55 # les sbires laissent de la place au boss
		if bo: boss = c; BOSS.init(c); c.ai.aggr = maxf(c.ai.aggr, 0.75); c.ai.skill = maxf(c.ai.skill, 0.75)
	place = cars.size(); crowd.start(int([240, 320, 400][G.cfg.difficulte] * q.get("foule", 1.0)), [150, 210, 270, 330][G.cfg.qualite] if not G.vr else [110, 150, 180, 220][G.cfg.qualite])
	_gifts(); _gates()
	_anthem = AudioStreamPlayer.new(); _anthem.stream = G.snd("foule", true); _anthem.bus = "Effets"; _anthem.volume_db = -13.0; add_child(_anthem); _anthem.play()

func _gifts() -> void:
	var me: Mesh = G.model("res://assets/props/cadeau.glb").cadeau[0]
	for g in world.L.gifts:
		var m := MeshInstance3D.new(); m.mesh = me; m.layers = 2; m.visibility_range_end = 120.0; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(m)
		gifts.append({"p": world.gift_pos(g), "m": m, "t": 0.0})

func _gates() -> void:
	for k in world.L.checkpoints.size():
		var i: int = world.L.checkpoints[k]; var nd := Node3D.new(); add_child(nd); nd.transform = Transform3D(Basis.looking_at(world.tdir[i]), world.track[i]); var m := G.neon(Color(0.1, 1.0, 0.2), 1.0, 0.0, 0.0)
		for s in [-1.0, 1.0]:
			if k == 0: continue
			var c := CylinderMesh.new(); c.top_radius = 0.09; c.bottom_radius = 0.09; c.height = 6.0; c.material = m; var mi := MeshInstance3D.new(); mi.mesh = c; mi.position = Vector3(s * 8.4, 3.0, 0); mi.layers = 2; nd.add_child(mi)
		var q := QuadMesh.new(); q.size = Vector2(17.0, 5.0); var gm := ShaderMaterial.new(); gm.shader = G.shader("gate"); q.material = gm; var qi := MeshInstance3D.new(); qi.mesh = q; qi.position.y = 2.5; qi.layers = 2; qi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nd.add_child(qi)
		var l := OmniLight3D.new(); l.position = Vector3(0, 4.0, 0); l.light_color = Color(0.2, 1.0, 0.3); l.omni_range = 13.0; l.light_energy = 0.0; nd.add_child(l); gates.append([m, qi, l])

func msg(t: String, c := Color.WHITE, big := false) -> void: msgs.append({"t": t, "c": c, "a": 0.0, "big": big}); if msgs.size() > 5: msgs.pop_front()
func award(t: String, cr: int, s := 0.0, c := Color(1.0, 0.85, 0.3)) -> void:
	credits += cr; earned += cr; if player: player.nitro = minf(100.0, player.nitro + s * 2.0) # s : un peu de nitro en prime
	msg(t + ("  +%d" % cr if cr > 0 else ""), c)
func shake(k: float) -> void: if rig: rig.shake(k)

func on_kill(car: Car, p: Vector3, sp: float, how: String, l: Vector3) -> void:
	if over or player == null or car != player: return
	kills += 1; combo = combo + 1 if combo_t > 0.0 else 1; combo_t = 2.4; best_combo = maxi(best_combo, combo)
	var t: String = how; var v := 50; var pl := player
	if how != "": v = 75
	elif pl.grounded == 0 and pl.air_time > 0.2: t = "VOL PLANÉ"; v = 200
	elif pl.speed < -3.0: t = "EN MARCHE ARRIÈRE"; v = 120
	elif pl.hand and absf(pl.linear_velocity.dot(pl.global_basis.x)) > 4.0: t = "DÉRAPAGE SANGLANT"; v = 140
	elif absf(l.x) > pl.half.x + 0.32 and pl.fauche > 0.0: t = "DÉCOUPÉ AU PASSAGE"; v = 130
	elif absf(l.x) > pl.half.x * 0.92 and l.z > -pl.half.z * 0.5: t = "COUP DE PORTIÈRE"; v = 100
	elif pl.evo.has("scies"): t = ["EN RONDELLES", "SCIÉ EN DEUX", "HACHÉ MENU"][randi() % 3]; v = int(60 * (1.0 + EVO.LISTE.scies[3][pl.evo.scies - 1][0] * 0.01))
	elif sp > 40.0: t = "À PLEINE BALLE"; v = 110
	else: t = world.eclats[randi() % world.eclats.size()]
	if pl.kind == "bus": v = int(v * 1.5)
	elif pl.kind == "eboueur": pl.soigne(0.8)
	v = int(v * minf(1.0 + (combo - 1) * 0.5, 6.0)); credits += v; earned += v; pl.nitro = minf(100.0, pl.nitro + 3.0)
	var der: Dictionary = pops[-1] if pops.size() > 0 else {} # meme mort en rafale : une seule ligne, "x3"
	if der.get("n", "") == t and der.a < 0.5: der.c += 1; der.v += v; der.a = 0.0; der.k = combo; der.t = "%s x%d +%d" % [t, der.c, der.v]; der.p = der.p.lerp(p + Vector3.UP * 2.0, 0.35)
	else: pops.append({"p": p + Vector3.UP * 2.0, "t": "%s +%d" % [t, v], "a": 0.0, "k": combo, "n": t, "c": 1, "v": v})
	if pops.size() > 14: pops.pop_front()
	if COMBO.has(combo): msg("%s !" % world.mot(COMBO[combo]), Color(1.0, 0.12, 0.08), true); credits += combo * 60; earned += combo * 60; G.play("laugh%d" % (combo % 2), null, -4.0, 1.0, 1.2)
	if combo in [5, 12] and not G.vr and G.cfg.secousses: _slow = 0.55
	if hud: hud.add_splat(p + Vector3.UP)
	shake(clampf(0.10 + sp * 0.006, 0.1, 0.35)); Input.start_joy_vibration(0, 0.6, 0.35, 0.12)
	if rig and G.vr: rig.haptic(0.5, 0.08)
	if crowd.killed == crowd.total: award("PLUS PERSONNE À ÉCRASER", 5000, 0.0, Color(1.0, 0.5, 0.1))

# ------------------------------------------------------------------ casse
func vivants() -> int:
	var n := 0; for c in cars: n += int(not c.wrecked)
	return n
## combien un choc use : le temps passe, la ferraille fatigue, et la course finit toujours par finir
func usure_k(v: Car, o: Car) -> float:
	var k := (1.0 + maxf(0.0, duree - 200.0) / 170.0) * (1.4 if duel else 1.0); var d: int = G.cfg.difficulte
	if v == player: return k * trn.get("force", 1.0) * (TOURNEE.tour_k() if not trn.is_empty() else 1.0) * ([0.42, 0.64, 0.95][d] if o else [0.32, 0.46, 0.68][d])
	k /= v.dur; if o == player: return k * [1.45, 1.20, 1.0][d]
	if v.boss: return k * 0.12 # il est pour le joueur, pas pour les murs ni pour ses sbires
	return k * (lerpf(0.55, 1.5, clampf(duree / 200.0, 0.0, 1.0)) if o else 0.30)
func _nom(c: Car) -> String: return Hud.COURT.get(c.kind, c.pname) ## le nom court affiche sous les silhouettes
func on_organe(c: Car, t: String, cr: int) -> void: ## piece ou organe d'un adversaire detruit
	if over or c.last_by != player or time - c.last_by_t > 2.5: return
	credits += cr; earned += cr
	if t != "": msg("%s : %s  +%d" % [t, _nom(c), cr], Color(1.0, 0.75, 0.35))
func on_car_hurt(c: Car, d: float, by: Car) -> void:
	if by == player and c != player: _dmg_acc += d; _dmg_t = 0.45
func on_wreck(c: Car, by: Car) -> void:
	if over: return
	var n := vivants()
	if c == player: place = n + 1; finish(false, "À LA CASSE", ["", "", "Deuxième. Presque le roi de la ferraille.", "Sur le podium, en pièces détachées.", "Au moins, tu n'es pas parti le premier.", "Le ferrailleur te remercie.", "Premier arrivé à la casse. Bravo."][place if place < cars.size() else 6]); return
	if by == player or by == null and c.last_by == player: wrecks += 1; award("ÉPAVE : " + _nom(c), 2000, 20.0, Color(1.0, 0.45, 0.1)); msg("COUPÉE EN DEUX !" if c.casse.coupee else "À LA CASSE !", Color(1.0, 0.12, 0.08), true)
	else: msg("%s DÉTRUIT PAR %s" % [_nom(c), _nom(by)] if by and by != c else "%s NE ROULE PLUS" % _nom(c), Color(0.85, 0.85, 0.85))
	if c.boss: _prise(c)
	if n == 1: place = 1; finish(true, "DERNIER SURVIVANT", "Plus rien ne roule, à part toi.")
	elif n == 2 and not duel: duel = true; msg("DUEL FINAL", Color(1.0, 0.75, 0.15), true); G.play("sirene_duel", null, -2.0)
	else: msg("ENCORE %d EN PISTE" % n, Color(1.0, 0.85, 0.4))

## le vehicule du joueur ne roule plus : quelques secondes pour payer le depanneur, sinon c'est la casse
func prix_panne() -> int: return ([1500, 3000, 5000][G.cfg.difficulte] << mini(pannes, 10)) / (2 if player.kind == "depanneur" else 1)
## le boss est detruit : son vehicule est gagne tout de suite, meme si la course se perd ensuite
var prise := ""
func _prise(c: Car) -> void:
	credits += 5000; earned += 5000; msg("LE BOSS EST MORT  +5000", Color(1.0, 0.8, 0.2)); if not TOURNEE.gagne_vehicule(c.kind): return
	prise = c.kind; G.save(); msg("%s EST À TOI !" % c.pname, Color(1.0, 0.8, 0.2), true); G.play("bonus"); G.play("caisse", null, 2.0)
func player_down() -> void:
	sursis = 9.0; msg("EN PANNE", Color(1, 0.2, 0.1), true); fx.explosion(player.global_position + Vector3.UP, 4.0); G.play("explosion", player.global_position, 2.0); shake(1.0)

func repair_cost() -> int: return int(player.casse.cout())

## reparation a la Carmageddon : tant que la touche est tenue, les credits filent et la tole se redresse
func repare(dt: float) -> void:
	if over or not running or player.wrecked: return
	if player.down: _depanne(); return
	var a: float = player.casse.cout()
	if a < 12.0 or credits <= 0:
		if _rep_t <= -0.7: msg("RIEN À RÉPARER" if a < 12.0 else "PLUS UN CRÉDIT : ÉCRASE DU MONDE", Color(0.7, 0.9, 0.7) if a < 12.0 else Color(1, 0.4, 0.3)); G.play("malus", null, -10.0)
		_rep_t = 0.0; return
	_rep_t = 0.12; player.soigne(34.0 * dt); _reste += maxf(0.0, a - player.casse.cout()); var k := mini(credits, int(_reste)); _reste -= k; credits -= k; facture += k; _rep_son -= dt
	if _rep_son <= 0.0: _rep_son = 0.24; G.play("visse", player.global_position, 1.0, randf_range(0.85, 1.2)); fx.sparks(player.global_transform * Vector3(randf_range(-1, 1) * player.half.x, randf_range(0.3, 1.1), randf_range(-1, 1) * player.half.z), player.linear_velocity, 5)

func _depanne() -> void:
	var a := prix_panne()
	if credits < a:
		if _rep_t <= 0.0: msg("IL TE MANQUE %d CRÉDITS" % (a - credits), Color(1, 0.4, 0.3)); G.play("malus", null, -6.0)
		_rep_t = 0.12; return
	credits -= a; pannes += 1; sursis = 0.0; player.releve(); msg("ÇA ROULE ENCORE  -%d" % a, Color(0.5, 1.0, 0.5), true)
	msg("PROCHAINE PANNE : %d CRÉDITS" % prix_panne(), Color(1.0, 0.75, 0.35)); G.play("repare", player.global_position, 3.0)

func reset_car(c: Car, flip: bool) -> void:
	var i := world.track_index(c.global_position, c.ti); if not flip: i = world.place(i)
	var P := world.track[i]
	if flip and Vector2(c.global_position.x - P.x, c.global_position.z - P.z).length() < 60.0:
		P = c.global_position; P.y = maxf(P.y, world.height(P.x, P.z, P.y)) + 0.9; var f := -c.global_basis.z; f.y = 0.0; if f.length() < 0.1: f = world.tdir[i]
		c.teleport(Transform3D(Basis.looking_at(f.normalized()), P))
	else:
		var s := Vector3.ZERO
		for k in 6: # place libre sur la piste
			s = world.tdir[i].cross(Vector3.UP) * [0.0, 3.5, -3.5, 5.0, -5.0, 0.0][k]; var ok := true
			for o in cars: if o != c and o.global_position.distance_to(P + s) < 5.0: ok = false
			if ok: break
		c.teleport(Transform3D(Basis.looking_at(world.tdir[i]), P + s + Vector3.UP * 0.6))

func on_explosion(p: Vector3, r: float, power: float, who, spare) -> void:
	var by: Car = who if who is Car else null
	crowd.blast(p, r, by)
	for c in cars:
		if c == spare: continue
		var d: Vector3 = c.global_position + Vector3.UP * 0.5 - p; var L := d.length(); if L > r + 2.0: continue
		var k := (1.0 - L / (r + 2.0)) * power; c.apply_impulse((d.normalized() + Vector3.UP * 0.9) * c.mass * 9.0 * k * (0.2 if c.tank > 0.0 else 1.0), Vector3(randf_range(-0.7, 0.7), 0, randf_range(-1, 1)))
		if by and by != c: c.last_by = by; c.last_by_t = time
		c.hurt(34.0 * k / c.armor * (0.05 if c.tank > 0.0 else 1.0), by if by != c else null); c.dent(c.global_transform.affine_inverse() * p * 0.35 + Vector3(0, 0.6, 0), -(c.global_basis.inverse() * d).normalized() * -1.0, 12.0 * k)
	if player: shake(clampf(1.3 - player.global_position.distance_to(p) / 40.0, 0.0, 1.0))

func give(i: int, c: Car) -> void:
	var g: Array = GIFTS[i]; msg(world.mot(g[0]), Color(0.35, 1.0, 0.45) if g[2] else Color(1.0, 0.35, 0.2), true); G.play("bonus" if g[2] else "malus", null, -2.0)
	match i:
		0: c.free_nitro = 14.0; c.nitro = 100.0
		1: c.repair()
		2: c.tank = 16.0; c.mass = c.spec.mass * 3.0; c.inertia = Vector3(c.mass * 1.75, c.mass * 1.85, c.mass * 0.62)
		3: crowd.trance = 18.0
		4: crowd.bighead = 22.0
		5: c.tesla = 13.0
		6: world.explosion(c.global_position + Vector3.UP, 19.0, 1.3, c, c)
		7: soin = 14.0
		8: credits += 2000; earned += 2000
		9: c.soap = 9.0
		10: c.linear_velocity += Vector3.UP * 11.5
		11: crowd.mini_ = 22.0
		12:
			var o: Car = null; for x: Car in cars: if x != c and not x.wrecked and (o == null or x.global_position.distance_squared_to(c.global_position) < o.global_position.distance_squared_to(c.global_position)): o = x
			if o: var L := o.wheels.filter(func(w): return w.on); o.last_by = c; o.last_by_t = time; if L.size() > 0: o.casse.use_roue(L[randi() % L.size()], 400.0); o.apres_choc(c, 5.0)

func finish(win: bool, title: String, sub: String) -> void:
	if over: return
	over = true; running = false; var bonus: int = PRIMES[place - 1]; if win: bonus += int(trn.get("prime", 0) * (TOURNEE.tour_k() if not trn.is_empty() else 1.0))
	var suite: bool = win and not trn.is_empty() and TOURNEE.gagnee(); earned += bonus; var cf: Dictionary = G.cfg
	var kr := G.record_cle(); var rec: bool = earned > cf[kr]; cf[kr] = maxi(earned, cf[kr]); cf.banque += earned
	cf.courses += 1; cf.victoires += int(win); cf.casses += wrecks; cf.pietons += kills; cf.temps += duree
	# une evolution par victoire, une autre tous les trois adversaires detruits
	var n0: int = cf.choix.size(); cf.pieces += wrecks; if win: EVO.offre(player.kind)
	while cf.pieces >= EVO.EPAVES: cf.pieces -= EVO.EPAVES; EVO.offre(player.kind)
	G.save(); result = {"win": win, "title": title, "sub": sub, "bonus": bonus, "rec": rec, "t": 0.0, "evo": cf.choix.size() - n0, "suite": suite, "prise": prise}; G.play("checkpoint" if win else "malus"); G.play("laugh0", null, 0.0, 0.9)
	player.locked = true; if win and not G.vr and cf.secousses: _slow = 0.9
var soin := 0.0 ## cadeau : un mecano repare en roulant

func _physics_process(dt: float) -> void:
	if not player: return
	if not running and not over:
		var a := int(count); count -= dt
		if int(count) != a and int(count) >= 0 and int(count) < 3 and count > 0.0: G.play("bip", null, 0.0)
		if count <= 0.0: running = true; for c in cars: c.locked = false; c.hand = false
		if count <= 0.0: msg("MASSACREZ !", Color(1.0, 0.12, 0.06), true); G.play("go", null, 2.0); G.play("klaxon", null, -6.0)
	time += dt
	if over: result.t += dt
	if running:
		duree += dt; if soin > 0.0: soin -= dt; player.soigne(5.0 * dt)
		if player.down: # en panne : payer ou perdre
			var av := sursis; sursis -= dt; if int(sursis) != int(av) and sursis > 0.0: G.play("bip", null, 0.0, 1.3)
			if sursis > 3.5 and credits < prix_panne(): sursis = 3.5
			if sursis <= 0.0: player.wreck(player.last_by if time - player.last_by_t < 15.0 else null)
		for c in cars: if c != player: Ai.drive(c, dt, self)
		if boss: BOSS.vit(boss, dt, self)
	elif over:
		for c in cars: if c != player: Ai.drive(c, dt, self)
	combo_t -= dt
	if combo_t <= 0.0: combo = 0
	_dmg_t -= dt
	if _dmg_acc > 0.0 and _dmg_t <= 0.0:
		if _dmg_acc > 3.0: award("TÔLE FROISSÉE" if _dmg_acc < 18.0 else "GROS CARTON", int(_dmg_acc * 20.0), minf(5.0, _dmg_acc * 0.12))
		_dmg_acc = 0.0
	if player.tank <= 0.0 and player.mass > player.spec.mass * 1.5: player.mass = player.spec.mass; player.inertia = Vector3(player.mass * 1.75, player.mass * 1.85, player.mass * 0.62)
	_rep_t -= dt; if _rep_t <= 0.0 and facture > 0.0: msg("RÉPARATION  -%d" % int(facture), Color(0.6, 1.0, 0.6)); facture = 0.0
	_laps(); _gift_logic(dt); _ring(); _tesla_logic(dt); _stunts(dt)

func _laps() -> void:
	var n := world.track.size(); var cps: Array = world.L.checkpoints
	for c in cars:
		if c.wrecked: continue
		if c == player: c.ti = world.track_index(c.global_position, c.ti)
		var i: int = cps[c.cp]; var d := posmod(c.ti - i + n / 2, n) - n / 2
		if absi(d) <= (4 if c == player else 14) and Vector2(c.global_position.x - world.track[i].x, c.global_position.z - world.track[i].z).length() < (15.0 if c == player else 45.0) and running:
			if c.cp == 0: c.lap += 1
			c.cp = (c.cp + 1) % cps.size()
			if c == player:
				G.play("checkpoint", null, -3.0)
				if c.cp != 1: award("PORTE", 150, 8.0, Color(0.4, 0.95, 1.0))
				elif c.lap > 1: award("TOUR BOUCLÉ", 1000, 20.0, Color(0.4, 0.95, 1.0)); c.soigne(8.0)
		var t: int = c.ti; c.progress = c.lap * n + t - (n if c.cp == 1 and t > n * 0.7 else 0)
	for k in gates.size():
		var on: bool = k == player.cp and not over; gates[k][0].set_shader_parameter("energy", 5.0 if on else 0.5); gates[k][1].visible = on; gates[k][2].light_energy = 3.0 if on else 0.0

## cascades : long saut, tonneaux, vrille
func _stunts(dt: float) -> void:
	if over or player.down: _air = 0.0; _spin = 0.0; return
	if player.grounded == 0:
		_air += dt; _spin += absf(player.angular_velocity.dot(player.global_basis.z)) * dt + absf(player.angular_velocity.dot(player.global_basis.x)) * dt
	elif player.grounded >= 2:
		if _air > 0.95 and player.global_basis.y.y > 0.5:
			var n := mini(4, int(_spin / 5.6))
			if n > 0: award("TONNEAU" if n == 1 else "%d TONNEAUX" % n, 900 * n, 6.0 * n, Color(0.5, 1.0, 1.0)); G.play("bonus")
			else: award("SAUT DE %.1f S" % _air, int(_air * 350.0), minf(8.0, _air * 3.0), Color(0.5, 1.0, 1.0))
		_air = 0.0; _spin = 0.0

func _gift_logic(dt: float) -> void:
	for g in gifts:
		if g.t > 0.0:
			g.t -= dt
			if g.t <= 0.0: g.m.visible = true
			continue
		for c in cars:
			if c.wrecked: continue
			var q: Vector3 = c.global_position - g.p
			if absf(q.x) < 2.7 and absf(q.z) < 2.7 and absf(q.y) < 3.4:
				g.t = 38.0; g.m.visible = false; fx.sparks(g.p + Vector3.UP, c.linear_velocity * 0.4 + Vector3.UP * 3.0, 24)
				if c == player:
					var tot := 0; for x in GIFTS: tot += x[1]
					var r := randi() % tot; for k in GIFTS.size(): r -= GIFTS[k][1]; if r < 0: give(k, c); break
				elif c.health < 70.0: c.soigne(22.0 if not (duel or c.ai.clan) else 6.0)
				break

func _ring() -> void:
	var q := player.global_position + Vector3.UP * 0.6 - world.ring_pos; var s := q.dot(world.ring_dir)
	if signf(s) != signf(_ring_side) and absf(s) < 3.0 and (q - world.ring_dir * s).length() < 4.2 and _ring_side != 0.0: award(world.mot("À TRAVERS LE FEU"), 1000, 15.0, Color(1.0, 0.5, 0.1)); G.play("feu", null, 2.0); G.play("bonus")
	_ring_side = s

func _tesla_logic(dt: float) -> void:
	if player.tesla <= 0.0: return
	_tesla -= dt
	if _tesla <= 0.0:
		_tesla = 0.22; var o := player.global_position + Vector3.UP * 1.5
		for k in 2:
			var i = crowd.pick_near(player.global_position, 20.0)
			if i != null and crowd.st[i] != Crowd.CHOC: crowd.shock(i); fx.bolt(o, crowd.pos_of(i) + Vector3.UP * 1.1); G.play("zap", crowd.pos_of(i), 0.0, randf_range(0.9, 1.3), 0.1)
		for c in cars: if c != player and not c.wrecked and c.global_position.distance_to(player.global_position) < 15.0 and randf() < 0.3: fx.bolt(o, c.global_position + Vector3.UP); c.last_by = player; c.last_by_t = time; c.hurt(2.2, player)

func _process(dt: float) -> void:
	var rd := dt / maxf(Engine.time_scale, 0.01)
	if _slow > 0.0: _slow -= rd; Engine.time_scale = 0.32 if _slow > 0.12 else 1.0
	elif Engine.time_scale != 1.0 and not get_tree().paused: Engine.time_scale = 1.0
	for m in msgs: m.a += rd
	msgs = msgs.filter(func(m): return m.a < (2.0 if m.big else 2.6))
	for m in pops: m.a += rd
	pops = pops.filter(func(m): return m.a < 1.3)
	for g in gifts: if g.m.visible: g.m.transform = Transform3D(Basis(Vector3.UP, time * 1.8), g.p + Vector3.UP * (0.25 + 0.15 * sin(time * 2.6 + g.p.x)))
