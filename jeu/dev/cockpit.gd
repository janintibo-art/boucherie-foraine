extends Node3D
## outil interne : vue depuis le siege de chaque voiture, sans charger le parc
func _ready() -> void:
	load("res://dev/fast.gd").tex(); var w := World.new(); w.fx = null; add_child(w); w.set_process(false); w.set_physics_process(false); w._sky(); G.cfg.qualite = 1; w.env.ssr_enabled = false; w.env.volumetric_fog_enabled = false
	var p := PlaneMesh.new(); p.size = Vector2(200, 200); p.material = G.std(Color(0.12, 0.12, 0.13), 0.7); var mi := MeshInstance3D.new(); mi.mesh = p; add_child(mi)
	for i in 14: var b := BoxMesh.new(); b.size = Vector3(3, 4, 3); b.material = G.mat(["red", "yellow", "blue", "green"][i % 4]); var bi := MeshInstance3D.new(); bi.mesh = b; bi.position = Vector3(-9 if i % 2 else 9, 2, 6 - i * 5); add_child(bi)
	var l := OmniLight3D.new(); l.position = Vector3(0, 6, -10); l.omni_range = 40; l.light_energy = 3.0; add_child(l)
	var cam := Camera3D.new(); cam.near = 0.05; cam.fov = float(G.demo.get("fov", "72")); add_child(cam); cam.current = true
	for k in G.demo.get("autos", "faucheuse").split(","):
		var c := Car.new(); c.setup(k, true, w, null, null); c.process_mode = Node.PROCESS_MODE_DISABLED; add_child(c)
		if G.demo.has("sang"): for i in 5: c.bloody(1.0)
		if G.demo.has("sang"): c.glass_m.set_shader_parameter("drops", c.drops); c.glass_m.set_shader_parameter("blood", 0.35); for m in c.mats.values(): m.set_shader_parameter("blood", 0.6)
		for v in G.demo.get("vues", "siege").split(","):
			match v:
				"siege": c.set_inside(true); cam.global_transform = Transform3D(Basis(), c.eye + Vector3(0, 0.02, -0.05))
				"gauche": c.set_inside(true); cam.global_transform = Transform3D(Basis(Vector3.UP, 0.9), c.eye)
				"haut": c.set_inside(true); cam.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.6), c.eye)
				"capot": c.set_inside(false); cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, c.info.cab[6] + 0.34, -c.info.cab[2] + 0.1))
				"dehors": c.set_inside(false); cam.look_at_from_position(Vector3(3.6, 1.9, -4.6), Vector3(0, 0.8, 0))
			for i in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/k_%s_%s.png" % [k, v])
		c.queue_free()
	print("fini ", Time.get_ticks_msec()); get_tree().quit()
