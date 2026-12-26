extends Node3D
## outil interne : essais de conduite sur une piste plate et vide, avec des touches tout ou rien comme au clavier
var L: Array = []
var W: World
var F: Fx
func _ready() -> void:
	if G.demo.has("hz"): Engine.physics_ticks_per_second = int(G.demo.hz)
	W = World.new(); F = Fx.new(); F.world = W; W.fx = F; add_child(W); add_child(F); await W.build(func(_k, _t): pass)
	var b := StaticBody3D.new(); b.collision_layer = 1; var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4000, 2, 6000); s.shape = bx; b.add_child(s); b.position = Vector3(0, 79, -1500); add_child(b)
	for i in G.CARS.size():
		var c := Car.new(); c.setup(G.CARS[i], true, W, F, null); add_child(c); L.append(c)
	await _raz()
	print("--- ligne droite, plein gaz : km/h a 1, 2, 3, 4, 6, 9 s ; temps 0-100")
	var r := {}; var t := 0.0; var t100 := {}
	while t < 9.0:
		for c in L: c.gas = 1.0
		await _pas(); t += dt()
		for c in L:
			if c.speed * 3.6 > 100.0 and not t100.has(c.kind): t100[c.kind] = t
		for q in [1.0, 2.0, 3.0, 4.0, 6.0, 9.0]: if absf(t - q) < dt() * 0.5: for c in L: r[c.kind] = r.get(c.kind, "") + " %3.0f" % (c.speed * 3.6)
	for c in L: print("%-12s %s  0-100 %.1f s  devers %.1f" % [c.kind, r[c.kind], t100.get(c.kind, -1.0), rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1)))])
	print("--- freinage depuis la vitesse atteinte : metres et secondes")
	var p0 := {}; var fini := {}; t = 0.0; var v0 := {}
	for c in L: p0[c.kind] = c.global_position; v0[c.kind] = c.speed * 3.6
	while t < 6.0 and fini.size() < 6:
		for c in L: c.gas = 0.0; c.brake = 1.0 if c.speed > 1.5 else 0.0
		await _pas(); t += dt()
		for c in L: if c.speed < 1.5 and not fini.has(c.kind): fini[c.kind] = "%.0f km/h -> 0 : %.0f m, %.1f s" % [v0[c.kind], c.global_position.distance_to(p0[c.kind]), t]
	for c in L: print("%-12s %s" % [c.kind, fini.get(c.kind, "pas arretee")])
	for vit in [60.0, 100.0, 150.0]:
		await _elan(vit)
		print("--- %d km/h, volant a fond 1.0 s puis lache 1.5 s, gaz constants" % int(vit))
		var m := {}
		for c in L: m[c.kind] = [0.0, 0.0, 0.0, 9.0, c.global_basis.z]
		t = 0.0
		while t < 2.5:
			for c in L: c.gas = 1.0; c.steer_in = 1.0 if t < 1.0 else 0.0
			await _pas(); t += dt()
			for c in L:
				var a: Array = m[c.kind]; var y: float = rad_to_deg(c.angular_velocity.y); a[0] = maxf(a[0], absf(y)); a[1] = maxf(a[1], _derive(c)); a[2] = maxf(a[2], rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1))))
				if t > 1.0 and absf(y) > 6.0: a[3] = t - 1.0
				elif t > 1.0 and a[3] == 9.0: a[3] = 0.0
		for c in L: var a: Array = m[c.kind]; print("%-12s lacet max %3.0f deg/s  derive max %2.0f deg  roulis max %2.0f deg  retour au calme %.2f s  cap tourne %3.0f deg  vitesse %3.0f" % [c.kind, a[0], a[1], a[2], a[3], rad_to_deg(a[4].angle_to(c.global_basis.z)), c.linear_velocity.length() * 3.6])
	await _elan(110.0)
	print("--- 110 km/h, zigzag brutal gauche / droite toutes les 0.45 s pendant 4 s")
	var z := {}; for c in L: z[c.kind] = [0.0, 0.0]
	t = 0.0
	while t < 4.0:
		for c in L: c.gas = 1.0; c.steer_in = 1.0 if fmod(t, 0.9) < 0.45 else -1.0
		await _pas(); t += dt(); for c in L: z[c.kind][0] = maxf(z[c.kind][0], _derive(c)); z[c.kind][1] = maxf(z[c.kind][1], rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1))))
	for c in L: print("%-12s derive max %2.0f deg  roulis max %2.0f deg  vitesse finale %3.0f" % [c.kind, z[c.kind][0], z[c.kind][1], c.linear_velocity.length() * 3.6])
	await _elan(90.0)
	print("--- 90 km/h, frein a main + volant 0.9 s, puis volant droit et gaz 1.6 s")
	var h := {}; for c in L: h[c.kind] = [0.0, c.global_basis.z, 0.0]
	t = 0.0
	while t < 2.5:
		for c in L: c.hand = t < 0.9; c.steer_in = 1.0 if t < 0.9 else 0.0; c.gas = 0.0 if t < 0.9 else 1.0
		await _pas(); t += dt(); for c in L: h[c.kind][0] = maxf(h[c.kind][0], _derive(c)); if t < 0.92: h[c.kind][2] = rad_to_deg(h[c.kind][1].angle_to(c.global_basis.z))
	for c in L: print("%-12s cap a la fin du frein a main %3.0f deg  derive max %2.0f deg  derive finale %2.0f deg  vitesse %3.0f" % [c.kind, h[c.kind][2], h[c.kind][0], _derive(c), c.linear_velocity.length() * 3.6])
	get_tree().quit()
func dt() -> float: return 1.0 / Engine.physics_ticks_per_second
func _pas() -> void: await get_tree().physics_frame
func _derive(c: Car) -> float:
	var v := c.linear_velocity; v.y = 0
	return 0.0 if v.length() < 4.0 else rad_to_deg(v.normalized().angle_to(-(c.global_basis.z * Vector3(1, 0, 1)).normalized()))
func _raz() -> void:
	for i in L.size():
		var c: Car = L[i]; c.gas = 0; c.brake = 0; c.steer_in = 0; c.hand = false; c.steer = 0.0; c.ghost = 0.0; c.teleport(Transform3D(Basis(), Vector3(-1000 + i * 400, 80.4, 1200)))
	for i in 50: await _pas()
func _elan(k: float) -> void: # remet en ligne et amene chaque voiture a la vitesse k
	await _raz(); var t := 0.0
	for c in L: c.linear_velocity = Vector3(0, c.linear_velocity.y, -k / 3.6)
	while t < 0.4:
		for c in L: c.gas = 0.6
		await _pas(); t += dt()
