extends Node
## outil interne : ecrans 2D seuls (menus, affichage de course), sans la 3D
var main: Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; seed(4); get_viewport().disable_3d = true
	if DisplayServer.get_name() != "headless": load("res://dev/fast.gd").tex()
	main = load("res://main.tscn").instantiate(); add_child(main)
	while not main.ready_: await get_tree().process_frame
	print("pret ", Time.get_ticks_msec(), " menu ", main.menu.size, main.menu.is_visible_in_tree(), " hud ", main.hud.size, main.hud.is_visible_in_tree())
	const E := preload("res://scripts/evolutions.gd")
	if G.demo.has("tournee"): await _tournee(); return
	for p in ["titre", "options", "commandes", "garage", "sauvegarde", "tournee"]: main.menu.open(p); await _cap("menu_" + p)
	G.cfg.banque = 48250; G.cfg.victoires = 3; G.cfg.courses = 7; G.cfg.date = "2026-12-26 15:20:00"; G.cfg.blindage = 2; G.cfg.moteur = 5; G.cfg.evo["corbillard"] = {"gagne": {"belier": 2, "scies": 1, "lames": 3, "corne": 1, "bloc": 1}, "monte": {"avant": "belier", "flancs": "lames", "toit": "corne"}}
	main.menu.open("garage"); await _cap("menu_garage2"); main.menu.nav(4, 0); await _cap("menu_garage3"); main.menu.open("sauvegarde"); await _cap("menu_sauvegarde2")
	E.offre("corbillard"); E.offre("corbillard"); main.menu.open("evolution"); main.menu.nav(1, 0); await _cap("menu_evolution"); G.cfg.choix = []
	main.menu.open("titre"); main._play(); main.auto_drive = true; var g: Game = main.game
	for i in 90: await get_tree().physics_frame
	await _cap("hud_depart")
	Ai.init(g.player, 0.0, 0.9)
	for i in 700:
		await get_tree().physics_frame
		if g.running: Ai.drive(g.player, 1.0 / 60.0, g)
	var k: RefCounted = g.player.casse; k.use("moteur", 66.0); k.use("direction", 35.0); k.use("chassis", 22.0); k.use_roue(g.player.wheels[1], 60.0); g.player.arrache_roue(g.player.wheels[2]) if g.player.has_method("arrache_roue") else null; g.credits = 2350
	for i in 3: g.cars[i].casse.partout([30.0, 65.0, 12.0][i])
	g.cars[3].wreck(g.player); g.combo = 6; g.combo_t = 1.0; g.player.tank = 9.0; g.crowd.trance = 5.0; g.msg("CARNAGE !", Color(1.0, 0.12, 0.08), true); g.award("TÔLE FROISSÉE", 240, 3.0)
	for i in 4: main.hud.splats.append({"p": Vector2(randf(), randf()), "z": 300.0, "r": randf() * TAU, "a": 1.0, "t": i % 3})
	print("hud ", main.hud.size, main.hud.is_visible_in_tree(), " joueur ", g.player != null)
	await _cap("hud_course"); g.player.casse.use("moteur", 400.0); g.player.apres_choc(null, 5.0)
	for i in 20: await get_tree().physics_frame
	await _cap("hud_panne"); g.wrecks = 3; g.place = 1; g.finish(true, "DERNIER SURVIVANT", "Plus rien ne roule, à part toi.")
	for i in 100: await get_tree().physics_frame
	await _cap("hud_fin"); main._pause(true); await _cap("menu_pause"); get_tree().quit()
## --tournee=n : les ecrans du championnat seulement
func _tournee() -> void:
	var k := G.course; G.cfg.tournee = k; G.cfg.gagnes = ["bus"] if k > 2 else []; G.course = -1; main.menu.open("tournee"); await _cap("tournee_menu"); main.menu.nav(3, 0); await _cap("tournee_menu2"); G.cfg.tournee = 9; G.cfg.tournees = 1; G.cfg.voiture = 7; main.menu.open("tournee"); await _cap("tournee_menu3")
	main.menu.open("titre"); await _cap("tournee_titre"); main.menu.nav(3, 0); await _cap("tournee_titre2"); G.cfg.voiture = 0; G.cfg.tournee = k; G.cfg.tournees = 0; G.course = k; main._play(); main.auto_drive = true; var g: Game = main.game
	for i in 90: await get_tree().physics_frame
	await _cap("tournee_depart")
	for i in 420: await get_tree().physics_frame
	if g.boss: g.boss.casse.partout(35.0); g.boss.apres_choc(g.player, 1.0); g.msg(load("res://scripts/boss.gd").CRI[g.boss.kind], Color(1.0, 0.55, 0.12), true); await _cap("tournee_boss"); g.boss.hurt(9000.0, g.player); await _cap("tournee_prise")
	for c in g.cars: if c != g.player: c.hurt(9000.0, g.player)
	for i in 100: await get_tree().physics_frame
	await _cap("tournee_fin"); get_tree().quit()
func _cap(n: String) -> void:
	for i in 3: await get_tree().process_frame
	if DisplayServer.get_name() == "headless": print(n); return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/u_%s.png" % n); print("capture ", n)
