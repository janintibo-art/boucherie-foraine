extends Node
## outil interne : parcourt menus, course, pause, fin de partie, rejouer, retour au menu, comme un joueur presse
const EVO := preload("res://scripts/evolutions.gd")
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
	var vo := int(G.cfg.voiture); print("        partie 1 au depart : voiture %d, banque %d, blindage %d, records %d et %d, musique %d" % [vo, G.cfg.banque, G.cfg.blindage, G.cfg.meilleur, G.cfg.meilleur1, G.cfg.musique])
	await va("voiture"); for i in 6: await t("m_droite", 12)
	ok(is_instance_valid(M.show_car) and G.cfg.voiture == vo, "les 6 voitures defilent")
	await va("difficulte"); for i in 3: await t("m_gauche")
	await _garage(); await _parties()
	await va("options"); await t("m_ok"); for r in M.menu.rows.size() - 1: for i in 3: await t("m_droite", 1); if i == 2: await t("m_bas", 1)
	ok(M.menu.page == "options", "tous les reglages changes"); await va("retour"); await t("m_ok"); await va("commandes"); await t("m_ok"); await t("m_retour"); ok(M.menu.page == "titre", "commandes puis retour")
	await _course1(); await _choisir(); await _course2(); await _course3()
	var cf := ConfigFile.new(); ok(cf.load(G.PARTIE % 1) == OK and int(cf.get_value("partie", "banque", 0)) > 0 and int(cf.get_value("partie", "courses", 0)) >= 2, "sauvegarde sur le disque : banque %s, courses %s, evolutions %s" % [cf.get_value("partie", "banque", "?"), cf.get_value("partie", "courses", "?"), cf.get_value("partie", "evo", "?")])

func _garage() -> void:
	G.cfg.banque = 500000; G.cfg.voiture = 0; G.cfg.evo = {}; G.cfg.choix = []; await va("garage"); await t("m_ok"); ok(M.menu.page == "garage" and M.menu.rows.size() == 8, "page garage"); await t("m_droite"); ok(EVO.montee("faucheuse", "avant") == "", "rien a monter tant que rien n'est gagne")
	await va("up_blindage"); for i in 3: for k in 6: await t("m_ok", 1); if k == 5: await t("m_bas")
	ok(G.cfg.blindage == 5 and G.cfg.moteur == 5 and G.cfg.pneus == 5, "achats : reste %d" % G.cfg.banque)
	G.cfg.evo["faucheuse"] = {"gagne": {"belier": 2, "scies": 1, "corne": 3}, "monte": {}}; await va("place_avant"); var vus := []
	for i in 3: await t("m_droite", 4); vus.append(M.show_car.evo.keys())
	ok(vus == [["belier"], ["scies"], []], "le garage monte et demonte : %s" % str(vus)); await t("m_droite"); await va("place_toit"); await t("m_gauche", 4); ok(M.show_car.evo == {"belier": 2, "corne": 3}, "voiture exposee avec " + str(M.show_car.evo)); await t("m_retour"); ok(M.menu.page == "titre", "retour au titre")

func _parties() -> void:
	var b: int = G.cfg.banque; var n0: int = G.cfg.partie; await va("sauvegarde"); await t("m_ok"); ok(M.menu.page == "sauvegarde" and n0 == 1, "page sauvegarde, partie %d" % n0)
	await va("partie_2"); await t("m_ok"); await pret(); ok(G.cfg.partie == 2 and G.cfg.banque == 0 and EVO.total() == 0 and G.cfg.blindage == 0 and M.menu.page == "titre", "partie 2, neuve : banque %d, evolutions %s, page %s" % [G.cfg.banque, G.cfg.evo, M.menu.page]); G.cfg.banque = 777; G.save()
	await va("sauvegarde"); await t("m_ok"); await va("partie_1"); await t("m_ok"); await pret(); ok(G.cfg.partie == 1 and G.cfg.banque == b and G.cfg.evo.faucheuse.gagne.belier == 2 and G.cfg.evo.faucheuse.monte.toit == "corne" and int(G.resume(2).get("banque", 0)) == 777, "partie 1 retrouvee, partie 2 gardee")
	await va("sauvegarde"); await t("m_ok"); await va("efface"); await t("m_droite"); ok(M.menu.a_effacer == 2, "effacer : partie 2 visee"); await t("m_ok"); ok(not G.resume(2).is_empty(), "un seul appui n'efface rien"); await t("m_ok"); ok(G.resume(2).is_empty() and G.cfg.banque == b, "deux appuis effacent la partie 2 seule")
	await t("m_retour"); ok(M.menu.page == "titre", "retour au titre")

func _course1() -> void: # tout ce qu'on peut faire en course, puis victoire
	var v0: int = G.cfg.victoires; var p0: int = G.cfg.pieces # la sauvegarde peut venir d'une partie de controle precedente
	G.cfg.gore = 2; G.cfg.difficulte = 1; await va("jouer"); await t("m_ok"); ok(M.game.player != null and not M.menu.visible, "depart"); await course(); ok(true, "feu vert, %d vehicules" % M.game.vivants())
	Input.action_press("gaz"); var vm := 0.0; for i in 240: await f(); vm = maxf(vm, M.game.player.speed)
	ok(vm > 15.0, "accelere : %.0f km/h" % (vm * 3.6))
	Input.action_press("gauche"); await f(60); Input.action_release("gauche"); Input.action_press("nitro"); await f(60); Input.action_release("nitro"); Input.action_press("frein_main"); await f(30); Input.action_release("frein_main")
	for i in 3: await t("camera", 10)
	ok(M.game.player.evo == {"belier": 2, "corne": 3}, "evolutions en course : " + str(M.game.player.evo)); await t("klaxon", 10); ok(M.game.player.corne_t > 0.0, "corne de brume"); await t("klaxon", 10); await t("arriere", 10)
	M.game.player.casse.partout(60.0); M.game.player.apres_choc(null, 5.0); M.game.credits = 30000; var h0: float = M.game.player.health; Input.action_press("reparer"); await f(240); Input.action_release("reparer"); await f(20); ok(M.game.player.health > 97.0 and h0 < 70.0 and M.game.credits < 30000, "reparation tenue : %.0f vers %.0f, reste %d credits" % [h0, M.game.player.health, M.game.credits])
	await t("pause"); ok(get_tree().paused and M.menu.page == "pause", "pause"); var c0: float = M.game.duree; await f(60); ok(is_equal_approx(c0, M.game.duree), "la course est arretee en pause"); await t("m_retour"); ok(not get_tree().paused, "reprise")
	await t("pause"); await va("options"); await t("m_ok"); await t("m_retour"); ok(M.menu.page == "pause", "options depuis la pause"); await va("replacer"); await t("m_ok"); ok(not get_tree().paused, "remise en piste")
	M.game.player.tank = 0.0; M.game.credits = 9000; M.game.player.hurt(400.0, null); await f(20); ok(M.game.player.down and M.game.sursis > 5.0, "en panne, %.1f s pour payer" % M.game.sursis); await t("reparer", 10); ok(not M.game.player.down and M.game.player.health > 45.0 and M.game.credits < 9000 and M.game.pannes == 1, "depanneur paye : etat %.0f, reste %d credits, prochaine panne %d" % [M.game.player.health, M.game.credits, M.game.prix_panne()])
	for i in Game.GIFTS.size(): M.game.give(i, M.game.player); await f(45); if i == 1: ok(M.game.player.health > 99.0, "cadeau reparation")
	ok(true, "les %d cadeaux" % Game.GIFTS.size())
	M.game.player.repair(); var nb := 0
	for c in M.game.cars: if c != M.game.player and not c.wrecked: M.game.player.repair(); c.tank = 0.0; c.hurt(900.0, M.game.player); nb += 1; await f(25); if nb == 1: c.casse.couper()
	await f(60); ok(M.game.over and M.game.result.win and M.game.place == 1, "dernier survivant : %s, %d epaves" % [M.game.result.get("title", "?"), M.game.wrecks]); ok(G.cfg.choix.size() == 1 + (p0 + M.game.wrecks) / 3 and G.cfg.victoires == v0 + 1 and G.cfg.pieces == (p0 + M.game.wrecks) % 3, "%d evolutions a choisir" % G.cfg.choix.size()); Input.action_release("gaz"); await f(120)

func _choisir() -> void:
	await t("m_ok"); await pret(); ok(M.game.player == null and M.menu.visible and M.menu.page == "evolution" and M.menu.rows.size() == 3, "ecran de choix : " + str(M.menu.rows.map(func(x): return x[0]))); await t("m_bas", 5); await t("m_retour"); ok(M.menu.page == "evolution", "on ne peut pas passer sans choisir")
	var n: String = M.menu.rows[M.menu.sel][1]; var k := EVO.niveau("faucheuse", n); ok(M.show_car.evo.get(n, 0) == k + 1, "la proposition est montee sur la voiture exposee"); var combien: int = G.cfg.choix.size(); await t("m_ok", 5)
	ok(EVO.niveau("faucheuse", n) == k + 1 and EVO.portees("faucheuse").has(n) and G.cfg.choix.size() == combien - 1, "%s passe au niveau %d" % [n, k + 1]); while not G.cfg.choix.is_empty(): await t("m_ok", 5)
	ok(M.menu.page == "titre", "retour au titre avec " + str(EVO.portees("faucheuse")))

func _course2() -> void: # en panne sans un sou : a la casse
	await va("jouer"); await t("m_ok"); ok(M.game.player != null and M.game.wrecks == 0 and M.game.kills == 0, "nouvelle course : compteurs a zero"); await course(); M.game.credits = 0; M.game.player.hurt(900.0, null); await f(260); ok(M.game.over and not M.game.result.win and M.game.place == 6 and M.game.player.wrecked, "defaite sans credits : %s, place %d" % [M.game.result.get("title", "?"), M.game.place]); await f(100)

func _course3() -> void: # la foule entiere, puis abandon
	await t("m_ok"); await pret(); ok(M.game.player != null, "rejouer sans repasser par le menu"); await course(); var tours := 0
	while M.crowd.killed < M.crowd.total and tours < 1200 and not M.game.over:
		var k := 0; M.game.player.repair()
		for i in M.crowd.active: if M.crowd.alive[i] and k < 5: k += 1; M.crowd.kill(i, M.game.player, Vector3(randf_range(-9, 9), 2, 14), Vector3(0, 0, -2))
		tours += 1; await f(3)
	await f(40); ok(not M.game.over, "ecrases %d sur %d : la course continue, %d credits" % [M.crowd.killed, M.crowd.total, M.game.credits]); var bq: int = G.cfg.banque; var ga: int = M.game.earned
	await t("pause"); await va("menu"); await t("m_ok"); await pret(); ok(M.menu.visible and M.menu.page == "titre" and M.game.player == null and G.cfg.banque == bq + ga, "abandon : %d credits en banque" % (G.cfg.banque - bq))
