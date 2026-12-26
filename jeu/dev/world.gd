extends Node3D
## outil interne : vues fixes du parc
func _ready() -> void:
	RenderingServer.render_loop_enabled = false # hors ecran : a ne remettre que pour les images voulues
	if G.demo.has("q"): G.cfg.qualite = int(G.demo.q)
	load("res://dev/fast.gd").tex()
	var w := World.new(); var f := Fx.new(); f.world = w; w.fx = f; add_child(w); add_child(f)
	var t0 := Time.get_ticks_msec()
	await w.build(func(_a, b): print("  ", b, " ", Time.get_ticks_msec() - t0); await get_tree().process_frame)
	print("construit en ", Time.get_ticks_msec() - t0, " ms")
	var cam := Camera3D.new(); cam.fov = 72; add_child(cam); cam.current = true
	var V := {"hors": [Vector3(-112, 2.4, 139), Vector3(-172, 0.6, 150)], "herbe": [Vector3(120, 2.4, 40), Vector3(60, 0.4, 62)], "stands": [Vector3(-14, 2.6, 148.5), Vector3(-26, 3.9, 160)], "depart": [Vector3(26, 3.2, 152), Vector3(-20, 3.0, 148)], "roue": [Vector3(-16, 4, 112), Vector3(6, 17, 60)], "clown": [Vector3(-147, 3, 108), Vector3(-155, 9, 62)], "tente": [Vector3(-84, 3.5, -52), Vector3(-30, 9, -69)], "dans": [Vector3(-52, 3, -64), Vector3(-10, 6, -75)], "haut": [Vector3(60, 60, 190), Vector3(-10, 0, 40)], "canal": [Vector3(58, 4.5, -140), Vector3(100, 1, -150)], "allee": [Vector3(-22, 3, 32), Vector3(-70, 5, 46)], "sol": [Vector3(-10, 1.4, 146), Vector3(-60, 0.4, 150)]}
	var want: PackedStringArray = G.demo.get("vues", "depart,roue").split(",")
	cam.look_at_from_position(V[want[0]][0], V[want[0]][1]); RenderingServer.render_loop_enabled = true
	for i in int(G.demo.get("n", "8")):
		var t2 := Time.get_ticks_msec(); await RenderingServer.frame_post_draw; print("  image ", i, " ", Time.get_ticks_msec() - t2, " ms")
	for n in want:
		cam.look_at_from_position(V[n][0], V[n][1])
		for i in 2: await RenderingServer.frame_post_draw
		var t1 := Time.get_ticks_msec(); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/w_%s.png" % n); print(n, " ", Time.get_ticks_msec() - t1, " ms, draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
