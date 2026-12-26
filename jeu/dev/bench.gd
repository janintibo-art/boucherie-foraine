extends Node
## outil interne : cout d'image par famille d'objets
var main: Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; seed(4); G.cfg.qualite = int(G.demo.get("q", "2"))
	get_viewport().disable_3d = true; load("res://dev/fast.gd").tex(); main = load("res://main.tscn").instantiate(); add_child(main)
	while not main.ready_:
		await get_tree().process_frame; if G.demo.has("suivi"): print("  ", Time.get_ticks_msec(), " ", main.menu.load_t, " dessinees ", Engine.get_frames_drawn())
	print("pret ", Time.get_ticks_msec()); main._play(); var g: Game = main.game; main.auto_drive = true
	for i in 70:
		var t0 := Time.get_ticks_msec(); await get_tree().physics_frame
		if i < 6 or i % 10 == 0: print("  pas ", i, " ", Time.get_ticks_msec() - t0, " ms, images dessinees ", Engine.get_frames_drawn(), " boucle ", RenderingServer.render_loop_enabled)
	get_tree().paused = true
	var e: Environment = main.world.env; var vp := get_viewport()
	var F := {"monde": [main.world], "fx": [main.fx], "voitures": g.cars, "foule": [main.crowd], "hud": [main.hud], "jeu": [g]}
	for k in F: for n in F[k]: n.visible = false
	if G.demo.has("mini"): e.ssr_enabled = false; e.ssao_enabled = false; e.volumetric_fog_enabled = false; e.glow_enabled = false; vp.msaa_3d = Viewport.MSAA_DISABLED; e.background_mode = Environment.BG_COLOR; main.rig.gauge_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("camera ", main.rig.cam.global_transform, " fenetre ", vp.size, " ", DisplayServer.window_get_size())
	vp.disable_3d = false; vp.scaling_3d_scale = float(G.demo.get("ech", "1.0")); await _t("rien")
	for k in G.demo.get("ordre", "jeu,hud,fx,monde,voitures,foule").split(","):
		match k:
			"ssr": e.ssr_enabled = true
			"ssao": e.ssao_enabled = true
			"brume": e.volumetric_fog_enabled = true
			"glow": e.glow_enabled = true
			"msaa": vp.msaa_3d = Viewport.MSAA_4X
			"ciel": e.background_mode = Environment.BG_SKY
			"lune": main.world.moon.shadow_enabled = false
			"grand": vp.scaling_3d_scale = 1.0
			"cadrans": main.rig.gauge_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			_: for n in F[k]: n.visible = true
		await _t(k)
	get_tree().quit()
func _t(n: String) -> void:
	for i in 3: var t := Time.get_ticks_msec(); await RenderingServer.frame_post_draw; print("  ", n, " ", Time.get_ticks_msec() - t, " ms")
