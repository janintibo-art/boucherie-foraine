extends Node
## outil interne : ecrans 2D seuls (menus, affichage de course), sans la 3D
var main: Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; seed(4); get_viewport().disable_3d = true
	if DisplayServer.get_name() != "headless": load("res://dev/fast.gd").tex()
	main = load("res://main.tscn").instantiate(); add_child(main)
	while not main.ready_: await get_tree().process_frame
	print("pret ", Time.get_ticks_msec(), " menu ", main.menu.size, main.menu.is_visible_in_tree(), " hud ", main.hud.size, main.hud.is_visible_in_tree())
	var P := {"titre": "titre", "options": "options", "commandes": "commandes", "ameliorations": "ameliorations"}
	for p in P: main.menu.open(p); await _cap("menu_" + p)
	main.menu.open("titre"); main._play(); main.auto_drive = true; var g: Game = main.game
	for i in 90: await get_tree().physics_frame
	await _cap("hud_depart")
	Ai.init(g.player, 0.0, 0.9)
	for i in 700:
		await get_tree().physics_frame
		if g.running: Ai.drive(g.player, 1.0 / 60.0, g)
	g.player.health = 42.0; g.credits = 2350; g.combo = 6; g.combo_t = 1.0; g.player.tank = 9.0; g.crowd.trance = 5.0; g.msg("CARNAGE !", Color(1.0, 0.12, 0.08), true); g.award("TÔLE FROISSÉE", 240, 3.0)
	for i in 4: main.hud.splats.append({"p": Vector2(randf(), randf()), "z": 300.0, "r": randf() * TAU, "a": 1.0, "t": i % 3})
	print("hud ", main.hud.size, main.hud.is_visible_in_tree(), " joueur ", g.player != null)
	await _cap("hud_course"); g.finish(true, "SEUL AU VOLANT", "Tous les adversaires sont des compressions de César.")
	for i in 60: await get_tree().physics_frame
	await _cap("hud_fin"); main._pause(true); await _cap("menu_pause"); get_tree().quit()
func _cap(n: String) -> void:
	for i in 3: await get_tree().process_frame
	if DisplayServer.get_name() == "headless": print(n); return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/u_%s.png" % n); print("capture ", n)
