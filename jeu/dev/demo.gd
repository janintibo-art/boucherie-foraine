extends Node
## outil interne : joue tout seul, mesure, capture. --t=duree --shots=nom:temps:mode,... --car=0
var main: Node
var g: Game
var T := 0.0
var shots := []
var pr := 0.0
var maxv := 0.0
var log_t := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 60
	seed(int(G.demo.get("seed", "4")))
	if G.demo.has("q"): G.cfg.qualite = int(G.demo.q)
	G.cfg.voiture = int(G.demo.get("car", "0")); var ev := {"gagne": {}, "monte": {}} # --evo=belier:3,lames:2 : ce que porte la voiture
	for q in G.demo.get("evo", "").split(",", false): var n: String = q.split(":")[0]; ev.gagne[n] = int(q.split(":")[1]); ev.monte[load("res://scripts/evolutions.gd").LISTE[n][0]] = n
	G.cfg.evo[G.CARS[G.cfg.voiture]] = ev; for u in G.UPS: G.cfg[u[0]] = int(G.demo.get("ups", "0")) # --ups=3 : blindage, moteur et pneus au cran 3
	get_viewport().disable_3d = true # la 3D n'est calculee que juste avant les captures (render_loop_enabled n'a pas d'effet ici)
	if DisplayServer.get_name() != "headless": load("res://dev/fast.gd").tex()
	main = load("res://main.tscn").instantiate(); add_child(main)
	while not main.ready_: await get_tree().process_frame
	print("pret ", Time.get_ticks_msec(), " ms")
	if G.demo.has("vrx") and main.rig.xr_ok: main.rig.xr.render_target_size_multiplier = float(G.demo.vrx) # le casque simule ne demande que 128 x 72 points
	if G.demo.has("menu"): # image du menu 3D
		if G.demo.has("page"): # --page=garage, evolution (--choix=scies-corne-bloc) ou sauvegarde, --ligne=curseur
			G.cfg.banque = 23450; G.cfg.victoires = 4; G.cfg.courses = 9; G.cfg.date = "2026-12-26 15:20:00"; G.cfg.blindage = 2; G.cfg.moteur = 3; G.cfg.pneus = 1
			if G.demo.has("choix"): G.cfg.choix = [[G.CARS[G.cfg.voiture], Array(G.demo.choix.split("-"))]]
			main.menu.open(G.demo.page); main.menu.sel = int(G.demo.get("ligne", "0")); main._choose("apercu"); for i in 20: await get_tree().physics_frame
			await get_tree().process_frame; main.rig._vue = main.rig.VUES.get(main.rig.vise, main.rig._vue); main.rig._dec = {"avant": 2.05, "flancs": 1.55, "toit": 1.75}.get(main.rig.vise, 1.25)
		get_viewport().disable_3d = false; for i in int(G.demo.menu): await RenderingServer.frame_post_draw
		_photo("menu" + ("_" + String(G.demo.page) if G.demo.has("page") else "")); print("menu ", Time.get_ticks_msec(), " ms"); get_viewport().disable_3d = true
	main._play(); g = main.game; Ai.dbg = G.demo.has("dbg"); main.auto_drive = true; Ai.init(g.player, float(G.demo.get("aggr", "0.0")), float(G.demo.get("skill", "0.9")))
	for s in G.demo.get("shots", "").split(",", false): var q: PackedStringArray = s.split(":"); shots.append([q[0], float(q[1]), int(q[2])])
	var end := float(G.demo.get("t", "20")); var t0 := Time.get_ticks_msec()
	while T < end:
		await get_tree().physics_frame
		T += 1.0 / Engine.physics_ticks_per_second; var p := g.player
		if g.running: Ai.drive(p, 1.0 / 60.0, g); if p.ai.mode == "course" and randf() < 0.004: p.ai.t = 0.0
		if _massed and T < float(G.demo.masse) + 1.8: p.steer_in = 0.0; p.gas = 1.0; p.brake = 0.0; p.hand = false; p.nitro_on = true
		maxv = maxf(maxv, absf(p.speed)); log_t += 1.0 / 60.0
		if G.demo.has("repare") and g.running: # se comporte comme un joueur : repare en roulant, paie le depanneur
			if p.health < float(G.demo.repare) or p.down: _soin = true
			if p.health > 92.0 or g.credits <= 0: _soin = false
			if _soin: var av := g.credits; g.repare(1.0 / 60.0); depense += av - g.credits
		if g.over and not _fini:
			_fini = true; print("FIN DE COURSE t=%.0f duree=%.0f place=%d titre=%s epaves=%d pannes=%d gagne=%d depense=%d reste=%d tues=%d" % [T, g.duree, g.place, g.result.title, g.wrecks, g.pannes, g.earned, depense, g.credits, g.kills]); if G.demo.has("stop"): end = T + 0.5
		if log_t >= float(G.demo.get("log", "5")): log_t = 0.0; print("t=%.1f v=%.0f km/h pos=%s ti=%d tour=%d etat=%.0f us=%s roues=%d tues=%d epaves=%d vivants=%d cr=%d facture=%d adv=%s props=%d" % [T, p.speed * 3.6, p.global_position.snapped(Vector3.ONE * 0.1), p.ti, p.lap, p.health, p.casse.us.values().map(func(x): return int(x)), p.casse.roues(), g.kills, g.wrecks, g.vivants(), g.credits, g.repair_cost(), g.cars.map(func(c): return "%d/%d" % [int(c.health), int(c.speed * 3.6)]), get_tree().get_nodes_in_group("projectile").size()])
		if G.demo.has("pos") and g.running and not _pose: # --pos=section --arc=metres le long de la paroi --v=vitesse : depart lance n'importe ou
			_pose = true; var w = main.world; var i := int(G.demo.pos); var ar := float(G.demo.get("arc", "0")); var N: Vector3 = w._secn(i, ar) if "zone_tube" in w else Vector3.UP; var P: Vector3 = (w._sec(i, ar) if "zone_tube" in w else w.track[i]) + N * 0.75
			p.ti = i; p.teleport(Transform3D(Basis.looking_at(w.tdir[i], N), P)); p.linear_velocity = w.tdir[i] * float(G.demo.get("v", "36")); p.ghost = 0.0
			if G.demo.has("rob"): w.rob.t = float(G.demo.rob); w.rob.fait = false
			if G.demo.has("chef"): w.chef.t = float(G.demo.chef); w.chef.fait = false # secondes du cycle, le hachoir touche a 4,12
			if G.demo.has("plaques"): w.plq_t = float(G.demo.plaques) # chaudes de 5,5 a 9,6 pour la premiere
		if _pose and G.demo.has("arc"): p.steer_in = clampf(-p.angular_velocity.dot(p.global_basis.y) * 0.5, -1.0, 1.0); p.gas = 1.0; p.brake = 0.0; p.hand = false
		if G.demo.has("chocs"):
			for c in g.cars:
				var av: float = _sante.get(c, 100.0); if av - c.health > 6.0: var o = c._hit.get("o"); print("   choc %s%s t=%.1f -%.0f pos=%s v=%.0f km/h dv=%.1f contre %s" % ["JOUEUR " if c == p else "", c.kind, T, av - c.health, c.global_position.snapped(Vector3.ONE * 0.1), c.speed * 3.6, c._hit.get("dv", 0.0), ("%s %s" % [o.kind if o is Car else o.name, o.get_class()]) if is_instance_valid(o) else "?"])
				_sante[c] = c.health
		if g.running and G.demo.has("blocs"): for c in g.cars: if not c.wrecked and absf(c.speed) < 3.0: print("   bloc %s ti=%d pos=%s v=%.1f mode=%s haut=%s sol=%.1f" % [c.kind, c.ti, c.global_position.snapped(Vector3.ONE * 0.1), c.speed, c.ai.get("mode", "?"), c.global_basis.y.snapped(Vector3.ONE * 0.1), main.world.height(c.global_position.x, c.global_position.z, c.global_position.y)])
		if G.demo.has("masse") and T > float(G.demo.masse) and not _massed: _mass()
		if G.demo.has("duel") and T > float(G.demo.duel) and not _duel: _choc()
		if _duel and T < float(G.demo.duel) + 1.4: p.steer_in = 0.0; p.gas = 1.0; p.brake = 0.0; p.hand = false; p.nitro_on = G.demo.has("nitro")
		if _massed and G.demo.has("dbg2"):
			var cr: Crowd = main.crowd; var best := 1e9; var bi := -1
			for i in cr.active: if cr.alive[i]: var dd := Vector2(cr.px[i] - p.global_position.x, cr.pz[i] - p.global_position.z).length(); if dd < best: best = dd; bi = i
			if bi >= 0: print("  t=%.2f plus proche %d a %.2f m, local %s etat %d v %.1f" % [T, bi, best, p.global_transform.affine_inverse() * Vector3(cr.px[bi], cr.py[bi] + 0.8, cr.pz[bi]), cr.st[bi], cr.spd[bi]])
		if G.demo.has("vide"): for q in g.gifts: q.t = 99.0; q.m.visible = false # --vide=1 : aucun cadeau sur la route, pour les photos de chocs
		if _vict and _vict.wrecked: print("epave t=%.2f coupee=%s a %s devant" % [T, _vict.casse.coupee, (p.global_transform.affine_inverse() * _vict.global_position).snapped(Vector3.ONE * 0.1)]); _vict = null
		if G.demo.has("arriere"): main.rig.back = T > float(G.demo.arriere) # --arriere=secondes : la camera regarde derriere a partir de la
		if shots.size() > 0 and T >= shots[0][1] - pre and get_viewport().disable_3d: main.rig.mode = shots[0][2]; main.rig._apply_mode(); _low(true)
		if shots.size() > 0 and T >= shots[0][1]: await _shot(shots.pop_front())
	if G.demo.has("pause"):
		main._pause(true); _low(false); for i in int(G.demo.pause): await RenderingServer.frame_post_draw
		_photo("pause"); print("pause ", Time.get_ticks_msec(), " ms")
	print("fin : %.1f s de jeu en %.1f s, vmax %.0f km/h, tues %d" % [T, (Time.get_ticks_msec() - t0) / 1000.0, maxv * 3.6, g.kills]); get_tree().quit()
func _process(_dt: float) -> void: # --tete=1 : le casque simule se balance sans arret, on remet la tete a sa place exacte pour les images (apres le reglage de rig.gd)
	if G.vr and G.demo.has("tete") and main and main.rig and main.rig.origin: main.rig.origin.global_transform *= main.rig.xr_cam.transform.affine_inverse()
func _photo(n: String) -> void:
	if G.vr: OS.execute("import", ["-window", "root", OS.get_temp_dir() + "/s_%s.png" % n]) # fenetre miroir du casque simule
	else: get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/s_%s.png" % n)
var pre := 0.65
var _massed := false
var _soin := false
var _fini := false
var depense := 0
var _pose := false
var _sante := {}
var _duel := false
var _vict: Car
func _choc() -> void: # --duel=secondes : un adversaire place droit devant. --face=1 de face, sinon en travers. --use=usure de depart, --qui=numero, --loin=metres
	_duel = true; var c := g.player; var f := -c.global_basis.z; f.y = 0; f = f.normalized(); var o: Car = g.boss if G.demo.has("boss") else g.cars[int(G.demo.get("qui", "0"))]; if G.demo.has("boss"): o.get_meta("b").t = 0.0 # --boss=1 : le boss, qui attaque aussitot
	var P := c.global_position + f * float(G.demo.get("loin", "17")); P.y = main.world.height(P.x, P.z, P.y) + 0.15; var fa := G.demo.has("face")
	_vict = o; o.teleport(Transform3D(Basis.looking_at(-f if fa else f.cross(Vector3.UP).rotated(Vector3.UP, 0.25)), P)); o.ghost = 0.0; o.linear_velocity = (-f * 14.0) if fa else f.cross(Vector3.UP) * 3.0; o.ai.t = 99.0; o.ai.mode = "course"; o.locked = not fa; o.evo = {}; var u := float(G.demo.get("use", "0")); if u > 0.0: o.casse.use("chassis", u); o.casse.use("moteur", u * 0.8)
	if G.demo.has("abime"): for q in 3: c.casse.choc(Vector3([0.5, -0.6, 0.9][q], 0.6, [-1.0, -0.9, 0.1][q] * c.half.z), Vector3([-0.2, 0.3, -1.0][q], 0, [1.0, 0.9, 0.0][q]).normalized(), float(G.demo.abime), 6.0)
func _mass() -> void: # un groupe de passants devant la voiture, pour verifier le gore
	print("groupe place"); _massed = true; var cr: Crowd = main.crowd; var c := g.player; var f := -c.global_basis.z; f.y = 0; f = f.normalized(); var r := f.cross(Vector3.UP); var k := 0
	for i in cr.active:
		if k >= 34: break
		var d := 14.0 + k * 1.15; var p := c.global_position + f * d + r * randf_range(-1.9, 1.9); cr.px[i] = p.x; cr.pz[i] = p.z; cr.py[i] = main.world.height(p.x, p.z); cr.colle[i] = null; cr.alive[i] = 1; cr.st[i] = [1, 3, 5][k % 3]; cr.ang[i] = randf() * TAU; cr.spd[i] = 0.0; k += 1
func _low(on: bool) -> void: # images reduites pour faire vivre particules et reflets a moindre cout
	var vp := get_viewport(); vp.disable_3d = false; vp.scaling_3d_scale = 0.1 if on else 1.0
	main.world.env.ssr_enabled = not on and G.cfg.qualite >= 2; main.world.env.volumetric_fog_enabled = not on and G.cfg.qualite >= 1; main.world.env.ssao_enabled = not on and G.cfg.qualite >= 1
func _shot(s: Array) -> void:
	_low(false)
	for q in G.demo.get("sans", "").split(",", false):
		match q:
			"foule": main.crowd.visible = false
			"fx": main.fx.visible = false
			"hud": main.hud.visible = false; main.menu.visible = false
			"voitures": for c in g.cars: c.visible = false
			"monde": main.world.visible = false
			"lune": main.world.moon.shadow_enabled = false
			"brume": main.world.env.volumetric_fog_enabled = false
			"ssr": main.world.env.ssr_enabled = false
	for i in int(G.demo.get("n", "3")):
		var t2 := Time.get_ticks_msec(); await RenderingServer.frame_post_draw
		if G.demo.has("chrono"): print("   image ", i, " ", Time.get_ticks_msec() - t2, " ms, compilations ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH), " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE), " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))
	_photo(s[0]); print("capture ", s[0], " t=", T, " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ", Time.get_ticks_msec(), " ms"); get_viewport().disable_3d = true
