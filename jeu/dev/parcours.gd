extends Node
## outil interne : parcourt menus, course, pause, fin de partie, rejouer, retour au menu, comme un joueur presse
var M: Node
func _ready() -> void:
	if name != "Parcours":
		var n := Node.new(); n.set_script(get_script()); n.name = "Parcours"; get_tree().root.add_child.call_deferred(n); get_tree().change_scene_to_file.call_deferred("res://main.tscn"); return
	process_mode = Node.PROCESS_MODE_ALWAYS; await _tout(); print("PARCOURS TERMINE"); get_tree().quit()
func f(n := 1) -> void: for i in n: await get_tree().physics_frame
func t(a: String, n := 3) -> void: # appui court sur une commande
	for p in [true, false]: var e := InputEventAction.new(); e.action = a; e.pressed = p; Input.parse_input_event(e); await f(2)
	await f(n)
func pret() -> void:
	await f(3); while true:
		M = get_tree().current_scene
		if M is Node3D and "ready_" in M and M.ready_: break
		await get_tree().process_frame
	await f(5)
func ok(b: bool, s: String) -> void: print("ok      " if b else "ECHEC   ", s)
func va(s: String) -> void: # place le curseur du menu sur une ligne
	for i in 12:
		if M.menu.rows[M.menu.sel][1] == s: return
		await t("m_bas", 1)
	ok(false, "ligne de menu introuvable : " + s)
func course() -> void: while not M.game.running: await f()
func _tout() -> void:
	await pret(); ok(M.menu.visible and M.menu.page == "titre", "menu titre")
	var ci := int(G.cfg.circuit); await va("circuit"); await t("m_droite"); await pret(); ok(G.cfg.circuit == 1 - ci and M.menu.rows[M.menu.sel][1] == "circuit" and M.world.track.size() > 100, "circuit change : %s, %d m" % [G.circuit().nom, M.world.track.size() * 2])
	if G.cfg.circuit != int(OS.get_environment("CIRCUIT")): await va("circuit"); await t("m_gauche"); await pret(); ok(G.cfg.circuit == ci, "retour au circuit " + G.circuit().nom)
	await va("voiture"); for i in 6: await t("m_droite", 12)
	ok(is_instance_valid(M.show_car) and G.cfg.voiture == 0, "les 6 voitures defilent")
	await va("difficulte"); for i in 3: await t("m_gauche")
	G.cfg.banque = 500000; await va("ameliorations"); await t("m_ok"); ok(M.menu.page == "ameliorations", "page ameliorations")
	for i in 3: for k in 6: await t("m_ok", 1); if k == 5: await t("m_bas")
	ok(G.cfg.blindage == 5 and G.cfg.moteur == 5 and G.cfg.pneus == 5, "achats : reste %d" % G.cfg.banque); await t("m_retour"); ok(M.menu.page == "titre", "retour au titre")
	await va("options"); await t("m_ok"); for r in M.menu.rows.size() - 1: for i in 3: await t("m_droite", 1); if i == 2: await t("m_bas", 1)
	ok(M.menu.page == "options", "tous les reglages changes : " + str(G.cfg)); await va("retour"); await t("m_ok"); await va("commandes"); await t("m_ok"); await t("m_retour"); ok(M.menu.page == "titre", "commandes puis retour")
	G.cfg.gore = 2; await va("jouer"); await t("m_ok"); ok(M.game.player != null and not M.menu.visible, "depart"); await course(); ok(true, "feu vert, chrono %.0f" % M.game.clock)
	Input.action_press("gaz"); await f(240); ok(M.game.player.speed > 15.0, "accelere : %.0f km/h" % (M.game.player.speed * 3.6))
	Input.action_press("gauche"); await f(60); Input.action_release("gauche"); Input.action_press("nitro"); await f(60); Input.action_release("nitro"); Input.action_press("frein_main"); await f(30); Input.action_release("frein_main")
	for i in 3: await t("camera", 10)
	for a in ["klaxon", "reparer", "arriere"]: await t(a, 10)
	await t("pause"); ok(get_tree().paused and M.menu.page == "pause", "pause"); var c0: float = M.game.clock; await f(60); ok(is_equal_approx(c0, M.game.clock), "le chrono est arrete en pause"); await t("m_retour"); ok(not get_tree().paused, "reprise")
	await t("pause"); await va("options"); await t("m_ok"); await t("m_retour"); ok(M.menu.page == "pause", "options depuis la pause"); await va("replacer"); await t("m_ok"); ok(not get_tree().paused, "remise en piste")
	M.game.credits = 9000; M.game.player.hurt(200.0, null); await f(20); ok(M.game.player.down, "moteur mort"); await f(180); ok(not M.game.player.down and M.game.player.health > 90.0, "depannage automatique, credits %d" % M.game.credits)
	for i in Game.GIFTS.size(): M.game.give(i, M.game.player); await f(45)
	ok(true, "les %d cadeaux" % Game.GIFTS.size())
	for c in M.game.cars: if c != M.game.player: c.hurt(400.0, M.game.player); await f(20)
	await f(60); ok(M.game.over and M.game.result.win, "victoire par la casse : %s, %d epaves" % [M.game.result.get("title", "?"), M.game.wrecks]); Input.action_release("gaz"); await f(120)
	await t("m_ok"); await pret(); ok(M.game.player != null and M.game.wrecks == 0 and M.game.kills == 0, "rejouer : compteurs a zero"); await course(); M.game.clock = 0.5; await f(60); ok(M.game.over and not M.game.result.win, "defaite au chrono : " + M.game.result.get("title", "?")); await f(100)
	await t("m_ok"); await pret(); await course(); M.game.clock = 900.0; var tours := 0
	while M.crowd.killed < M.crowd.total and tours < 1200:
		var k := 0
		for i in M.crowd.active: if M.crowd.alive[i] and k < 5: k += 1; M.crowd.kill(i, M.game.player, Vector3(randf_range(-9, 9), 2, 14), Vector3(0, 0, -2))
		tours += 1; await f(3)
	await f(40); print("        ecrases %d sur %d, fin %s" % [M.crowd.killed, M.crowd.total, M.game.result.get("title", "aucune")])
	if M.game.over: await f(100); await t("pause")
	else: await t("pause"); await va("menu"); await t("m_ok")
	await pret(); ok(M.menu.visible and M.menu.page == "titre" and M.game.player == null, "retour au menu titre")
	var cf := ConfigFile.new(); ok(cf.load(G.SAVE) == OK and int(cf.get_value("jeu", G.record_cle(), 0)) > 0, "sauvegarde : record %s, banque %s" % [cf.get_value("jeu", G.record_cle(), "?"), cf.get_value("jeu", "banque", "?")])
