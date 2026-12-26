extends Node3D
## outil interne : les vehicules seuls, avec leurs evolutions et leur casse, sans charger de circuit
## --autos=faucheuse,... --evo=belier:3,lames:2 (ou tout:3) --casse=avant,cote,arriere,toit,pend,epave --vues=av,ar,cote,siege --nom=prefixe
const EVO := preload("res://scripts/evolutions.gd")
func _ready() -> void:
	load("res://dev/fast.gd").tex(); seed(int(G.demo.get("seed", "3"))); var w := World.new(); add_child(w); w.set_process(false); w.set_physics_process(false); w._sky(); G.cfg.qualite = 1; w.env.ssr_enabled = false; w.env.volumetric_fog_enabled = false; w.env.fog_enabled = false
	var fx := Fx.new(); fx.world = w; add_child(fx); w.fx = fx
	var p := PlaneMesh.new(); p.size = Vector2(200, 200); p.material = G.std(Color(0.16, 0.16, 0.17), 0.6); var mi := MeshInstance3D.new(); mi.mesh = p; add_child(mi)
	for q in [[Vector3(5, 5, -7), Color(1.0, 0.93, 0.82), 7.0], [Vector3(-6, 4, -3), Color(0.70, 0.82, 1.0), 4.5], [Vector3(3, 5, 7), Color(1.0, 0.85, 0.75), 5.0], [Vector3(-5, 3, 6), Color(0.8, 0.8, 1.0), 3.0]]: var l := OmniLight3D.new(); l.position = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.omni_range = 22.0; add_child(l)
	if G.demo.has("bench"): # duree des operations de casse, en microsecondes
		var c := Car.new(); c.setup("faucheuse", true, w, fx, null, {}); c.process_mode = Node.PROCESS_MODE_DISABLED; add_child(c); var s: RefCounted = c.casse; var R := {}
		var chrono := func(n: String, f: Callable) -> void: var t0 := Time.get_ticks_usec(); f.call(); var d := Time.get_ticks_usec() - t0; R[n] = R.get(n, []); R[n].append(d)
		for i in 30:
			chrono.call("choc 8", func(): s.choc(Vector3(0.3, 0.6, -c.half.z), Vector3(0, 0, 1), 8.0, 0.2)); chrono.call("choc 25", func(): s.choc(Vector3(-0.4, 0.6, -c.half.z), Vector3(0, 0, 1), 25.0, 0.2)); chrono.call("coque", s.coque); chrono.call("envoie", s.envoie); chrono.call("anime", s.anime.bind(0.016)); chrono.call("vit", s.vit.bind(0.016)); chrono.call("cout", s.cout)
			for k in 3: chrono.call("soigne", s.soigne.bind(0.5))
		for n in R: R[n].sort(); print("%-9s mediane %5d us   max %5d us" % [n, R[n][R[n].size() / 2], R[n][-1]])
		get_tree().quit(); return
	var cam := Camera3D.new(); cam.near = 0.05; add_child(cam); cam.current = true; var ev := {}
	for q in G.demo.get("evo", "").split(",", false): ev[q.split(":")[0]] = int(q.split(":")[1])
	for k in G.demo.get("autos", "faucheuse").split(","):
		var c := Car.new(); c.setup(k, true, w, fx, null, ev); c.process_mode = Node.PROCESS_MODE_DISABLED; add_child(c); var s: RefCounted = c.casse; var H: Vector3 = c.half; var zs: float = c.info.zs; var epave := false
		if k == G.demo.get("autos", "faucheuse").split(",")[0]: cam.fov = 60; cam.look_at_from_position(Vector3(3.6, 1.9, -4.6), Vector3(0, 0.8, 0)); await RenderingServer.frame_post_draw; print("premiere image ", Time.get_ticks_msec())
		for d in G.demo.get("casse", "").split(",", false):
			match d:
				"avant": for i in 3: s.choc(Vector3([0.3, -0.5, 0.1][i], zs * 0.6, -H.z), Vector3(randf_range(-0.2, 0.2), 0, 1), [17.0, 12.0, 9.0][i], 10.0)
				"coin": for i in 3: s.choc(Vector3(-H.x * 0.8, zs * 0.6, -H.z * 0.92), Vector3(0.45, 0, 0.9).normalized(), 16.0, 14.0)
				"cote": for i in 3: s.choc(Vector3(H.x, zs * 0.65, [0.2, -0.6, 0.7][i]), Vector3(-1, 0, 0), [16.0, 12.0, 11.0][i], 12.0)
				"arriere": for i in 3: s.choc(Vector3([-0.4, 0.4, 0.0][i], zs * 0.6, H.z), Vector3(0, 0, -1), [15.0, 13.0, 9.0][i], 9.0)
				"toit": for i in 3: s.choc(Vector3([0.3, -0.3, 0.0][i], c.info.cab[6], [0.0, 0.5, -0.3][i]), Vector3(0, -1, 0), 14.0, 8.0)
				"pend": for n in ["hood", "trunk", "door_left", "door_right", "bumper_front", "bumper_rear"]: if c.parts.has(n) and c.parts[n].on: s.pendre(n); s.pend[n].a = s.pend[n].haut * 0.8
				"pneus": for i in [0, 3]: s.use_roue(c.wheels[i], 60.0)
				"roue": s.use_roue(c.wheels[1], 200.0)
				"epave": epave = true
		s.coque()
		if epave:
			for n in ["hood", "door_left", "bumper_front"]: if c.parts.has(n): c.detach(n)
			for i in 7: c.dent(Vector3(randf_range(-0.9, 0.9), randf_range(0.5, 1.2), randf_range(-1.8, 1.8)), Vector3(randf_range(-1, 1), -0.6, randf_range(-1, 1)), randf_range(6, 13))
			s.couper(); c._char(0.75); c.moitie.freeze = true; c.moitie.global_transform = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.06), c.moitie.position + Vector3(0.35, 0.05, 1.25))
		s.acc = Vector3.ZERO; for n in s.pend: var h: Dictionary = s.pend[n]; var o: Vector3 = h.o + s.pli3(h.o); var B := Basis(h.ax, h.a * h.s); h.m.transform = Transform3D(B, o - B * o)
		for q in c.wheels: q.yv = q.r
		c._process(0.0001); if s.a_envoyer: s.envoie()
		var R: float = maxf(H.z, 2.0) / 2.2
		for v in G.demo.get("vues", "av,ar").split(","):
			c.set_inside(v == "siege")
			match v:
				"siege": cam.fov = 72; cam.global_transform = Transform3D(Basis(), c.eye + Vector3(0, 0.02, -0.05))
				"av": cam.fov = 42; cam.look_at_from_position(Vector3(3.9, 2.0, -5.2) * R, Vector3(0, H.y * 0.75, -0.1))
				"av2": cam.fov = 42; cam.look_at_from_position(Vector3(-3.9, 1.6, -5.2) * R, Vector3(0, H.y * 0.75, -0.1))
				"ar": cam.fov = 42; cam.look_at_from_position(Vector3(3.9, 2.0, 5.2) * R, Vector3(0, H.y * 0.75, 0.1))
				"cote": cam.fov = 42; cam.look_at_from_position(Vector3(6.6, 1.3, 0) * R, Vector3(0, H.y * 0.8, 0))
				"face": cam.fov = 42; cam.look_at_from_position(Vector3(0, 1.4, -7.0) * R, Vector3(0, H.y * 0.75, 0))
				"haut": cam.fov = 42; cam.look_at_from_position(Vector3(0.01, 7.6, 0) * R, Vector3(0, 0, 0), Vector3.FORWARD)
			for i in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_temp_dir() + "/a_%s_%s_%s.png" % [G.demo.get("nom", "x"), k, v]); print("a_%s_%s_%s " % [G.demo.get("nom", "x"), k, v], Time.get_ticks_msec())
		for x in w.get_children(): if x is RigidBody3D: x.queue_free()
		c.queue_free(); await get_tree().process_frame
	print("fini ", Time.get_ticks_msec()); get_tree().quit()
