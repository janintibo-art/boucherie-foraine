extends Node3D
## outil interne : vues fixes du parc
func _ready() -> void:
	RenderingServer.render_loop_enabled = false # hors ecran : a ne remettre que pour les images voulues
	if G.demo.has("q"): G.cfg.qualite = int(G.demo.q)
	load("res://dev/fast.gd").tex()
	if G.demo.has("tournee"): G.course = int(G.demo.tournee); G.cfg.circuit = load("res://scripts/tournee.gd").course().circuit # --tournee=n : ambiance d'une course du championnat
	var ville: bool = G.demo.get("circuit", "0") == "1" or G.cfg.circuit == 1; var w: World = load("res://scripts/ville.gd").new() if ville else World.new(); var f := Fx.new(); f.world = w; w.fx = f; add_child(w); add_child(f)
	var t0 := Time.get_ticks_msec()
	await w.build(func(_a, b): print("  ", b, " ", Time.get_ticks_msec() - t0); await get_tree().process_frame)
	print("construit en ", Time.get_ticks_msec() - t0, " ms")
	var cam := Camera3D.new(); cam.fov = 72; add_child(cam); cam.current = true
	var V := {"hors": [Vector3(-112, 2.4, 139), Vector3(-172, 0.6, 150)], "herbe": [Vector3(120, 2.4, 40), Vector3(60, 0.4, 62)], "stands": [Vector3(-14, 2.6, 148.5), Vector3(-26, 3.9, 160)], "depart": [Vector3(26, 3.2, 152), Vector3(-20, 3.0, 148)], "roue": [Vector3(-16, 4, 112), Vector3(6, 17, 60)], "clown": [Vector3(-147, 3, 108), Vector3(-155, 9, 62)], "tente": [Vector3(-84, 3.5, -52), Vector3(-30, 9, -69)], "dans": [Vector3(-52, 3, -64), Vector3(-10, 6, -75)], "haut": [Vector3(60, 60, 190), Vector3(-10, 0, 40)], "canal": [Vector3(58, 4.5, -140), Vector3(100, 1, -150)], "allee": [Vector3(-22, 3, 32), Vector3(-70, 5, 46)], "sol": [Vector3(-10, 1.4, 146), Vector3(-60, 0.4, 150)]}
	if ville: V = {"depart": [Vector3(30, 2.6, 152), Vector3(-30, 5.0, 149)], "rue": [Vector3(-22, 2.2, 153), Vector3(-90, 7.5, 147)], "marche": [Vector3(-150, 2.6, 118), Vector3(-160, 4.5, 70)], "robot": [Vector3(-104, 3.0, -26), Vector3(-60, 9, -32)], "tram": [Vector3(34, 3.0, -30), Vector3(76, 4, -34)],
		"tube": [Vector3(-23, 11.5, -98), Vector3(-6, 11, -62)], "dedans": [Vector3(-3.5, 11.6, -59.5), Vector3(8, 10.5, -36)], "dessous": [Vector3(-22, 2.6, -28), Vector3(14, 9, -34)], "pont": [Vector3(-8, 5.5, -147), Vector3(-27, 8, -110)], "canal": [Vector3(106, 3.4, -152), Vector3(40, 1, -158)], "haut": [Vector3(70, 95, 190), Vector3(-20, 0, 10)],
		"acide": [Vector3(72, 4.2, -147), Vector3(46, -3.0, -168)], "ruelle": [Vector3(-60, 2.4, 128), Vector3(-60, 4, 84)], "saut": [Vector3(28, 13.5, 20), Vector3(44, 5, 52)], "sud": [Vector3(100, 2.6, 78), Vector3(100, 5, 20)], "virage": [Vector3(-118, 2.4, 146), Vector3(-160, 5, 104)], "echoppe": [Vector3(-152, 2.0, 92), Vector3(-146, 2.2, 82)]}
	var want: PackedStringArray = G.demo.get("vues", "depart,roue").split(",")
	cam.look_at_from_position(V[want[0]][0], V[want[0]][1]); RenderingServer.render_loop_enabled = true
	for i in int(G.demo.get("n", "8")):
		var t2 := Time.get_ticks_msec(); await RenderingServer.frame_post_draw; print("  image ", i, " ", Time.get_ticks_msec() - t2, " ms")
	for n in want:
		cam.look_at_from_position(V[n][0], V[n][1])
		for i in 2: await RenderingServer.frame_post_draw
		var t1 := Time.get_ticks_msec(); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/w_%s%s.png" % [G.demo.get("nom", ""), n]); print(n, " ", Time.get_ticks_msec() - t1, " ms, draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
