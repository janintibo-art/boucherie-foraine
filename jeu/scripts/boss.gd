extends RefCounted
## Les quatre boss du championnat : ce qu'ils font en plus de rouler. Appele a chaque pas par game.gd, apres la conduite.
const ROBUSTE := {"bus": 1.15, "eboueur": 1.35, "depanneur": 1.5, "friteuse": 1.6} ## blindage pendant le combat : au volant, le joueur a celui de la fiche
const CRI := {"bus": "LE BUS CHARGE !", "eboueur": "ATTENTION AUX SACS !", "depanneur": "ACCROCHÉ ! NITRO POUR CASSER LE CÂBLE", "friteuse": "ATTENTION, HUILE BOUILLANTE !"}

static func init(c: Car) -> void: c.boss = true; c.armor = ROBUSTE[c.kind]; c.set_meta("b", {"t": 7.0, "k": 0.0, "n": 0, "sacs": [], "cable": null, "secours": false, "gouttes": [], "flaques": []})
static func enrage(c: Car) -> float: return 0.65 if c.health < 50.0 else 1.0

static func vit(c: Car, dt: float, g: Game) -> void:
	var b: Dictionary = c.get_meta("b"); _sacs(b, c, dt, g); _huile(b, c, dt, g)
	if c.wrecked: _lache(b); return
	var p := g.player; var d := p.global_position - c.global_position; var L := d.length(); b.t -= dt
	match c.kind:
		"bus": _bus(c, b, p, d, L, dt, g)
		"eboueur": if b.t <= 0.0 and L < 75.0 and not p.down: _volee(c, b, p, g)
		"depanneur": _cable(c, b, p, d, L, dt, g)
		"friteuse": if b.t <= 0.0 and L < 80.0 and not p.down: _friture(c, b, p, g)

## le bus : il klaxonne, prend son elan, et le choc fait bien plus mal
static func _bus(c: Car, b: Dictionary, p: Car, d: Vector3, L: float, dt: float, g: Game) -> void:
	var f := -c.global_basis.z; var face := f.dot(d / maxf(L, 0.1))
	if b.k > 0.0:
		b.k -= dt; c.nitro_on = true; c.gas = 1.0; c.brake = 0.0; if c.grounded > 2 and c.speed < 44.0 and face > 0.35: c.apply_central_force(f * c.mass * 9.0)
		if b.k <= 0.0 or face < -0.2 and L < 20.0: b.k = 0.0; c.att_av = 1.15; b.t = randf_range(7.0, 11.0) * enrage(c)
	elif b.t <= 0.0 and L > 9.0 and L < 60.0 and face > 0.80 and not p.down:
		b.k = 2.8; c.free_nitro = 2.8; c.att_av = 1.7; c.ai.cib = p; c.ai.mode = "chasse"; c.ai.t = 4.0; c.ai.rev = 0.0; _cri(c, b, g); G.play("corne", c.global_position, 9.0, 0.8)

## l'eboueur : trois sacs pieges en cloche, la ou l'on va passer
static func _volee(c: Car, b: Dictionary, p: Car, g: Game) -> void:
	b.t = randf_range(7.5, 10.5) * enrage(c); _cri(c, b, g); G.play("grince", c.global_position, 3.0, 0.7)
	for i in 3:
		var o := c.global_transform * Vector3(randf_range(-0.5, 0.5), 3.1, 1.4); var T := 1.25 + 0.32 * i; var P := p.global_position + p.linear_velocity * T * randf_range(0.55, 1.0) + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.42; s.height = 0.78; s.radial_segments = 14; s.rings = 8; s.material = G.mat("plast"); m.mesh = s; m.layers = 2; g.add_child(m); m.global_position = o; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var l := OmniLight3D.new(); l.light_color = Color(0.4, 1.0, 0.15); l.light_energy = 2.5; l.omni_range = 5.0; m.add_child(l)
		var lien := MeshInstance3D.new(); var a := TorusMesh.new(); a.inner_radius = 0.36; a.outer_radius = 0.48; a.rings = 18; a.ring_segments = 8; a.material = G.neon(Color(0.45, 1.0, 0.12), 3.0, 0.0, 0.0); lien.mesh = a; lien.layers = 2; m.add_child(lien) # sangle lumineuse : le sac se voit arriver de loin
		b.sacs.append({"m": m, "v": Vector3((P.x - o.x) / T, (P.y + 0.3 - o.y) / T + 9.8 * T * 0.5, (P.z - o.z) / T), "t": T})
static func _sacs(b: Dictionary, c: Car, dt: float, g: Game) -> void:
	for q: Dictionary in b.sacs.duplicate():
		q.t -= dt; q.v.y -= 9.8 * dt; q.m.global_position += q.v * dt; q.m.rotate_x(dt * 7.0); if randf() < 0.5: g.fx.fire(q.m.global_position, q.v * 0.2, 1, 0.16)
		if q.t <= 0.0: b.sacs.erase(q); g.world.explosion(q.m.global_position, 5.5, 0.42, c, c); q.m.queue_free()

## la friteuse : une louche d'huile bouillante devant le joueur. Les flaques brulent, glissent et restent quelques secondes.
static func _friture(c: Car, b: Dictionary, p: Car, g: Game) -> void:
	b.t = randf_range(6.5, 9.5) * enrage(c); _cri(c, b, g); G.play("huile", c.global_position, 8.0)
	for i in 5:
		var o := c.global_transform * Vector3(randf_range(-0.6, 0.6), 3.3, randf_range(-0.6, 1.8)); var T := 1.15 + 0.16 * i; var P := p.global_position + p.linear_velocity * T * randf_range(0.7, 1.05) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.34; s.height = 0.68; s.radial_segments = 12; s.rings = 7; s.material = G.mat("huile"); m.mesh = s; m.layers = 2; g.add_child(m); m.global_position = o; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		b.gouttes.append({"m": m, "v": Vector3((P.x - o.x) / T, (P.y + 0.1 - o.y) / T + 9.8 * T * 0.5, (P.z - o.z) / T), "t": T})
static func _huile(b: Dictionary, c: Car, dt: float, g: Game) -> void:
	for q: Dictionary in b.gouttes.duplicate():
		q.t -= dt; q.v.y -= 9.8 * dt; q.m.global_position += q.v * dt; if randf() < dt * 6.0: g.fx.fire(q.m.global_position, q.v * 0.2, 1, 0.14)
		if q.t > 0.0: continue
		b.gouttes.erase(q); var P: Vector3 = q.m.global_position; q.m.queue_free(); var h: Dictionary = g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(P + Vector3.UP * 3.0, P - Vector3.UP * 6.0, 1)); if h.is_empty(): continue # dans le vide
		var m := MeshInstance3D.new(); var s := CylinderMesh.new(); s.top_radius = 2.9; s.bottom_radius = 3.1; s.height = 0.05; s.radial_segments = 28; s.rings = 1; s.material = G.mat("huile"); m.mesh = s; m.layers = 2; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.add_child(m)
		var n: Vector3 = h.normal; var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized(); m.global_transform = Transform3D(Basis(x, n, x.cross(n)), h.position + n * 0.02); m.scale = Vector3.ONE * 0.2; var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.5, 0.1); l.light_energy = 2.0; l.omni_range = 7.0; l.position.y = 1.2; m.add_child(l)
		b.flaques.append({"m": m, "t": 7.0}); G.play("friture1", h.position, 3.0, randf_range(0.8, 1.1)); g.fx.fire(h.position, n * 3.0, 5, 1.5); g.crowd.blast(h.position, 2.8, null)
	for q: Dictionary in b.flaques.duplicate():
		q.t -= dt; var X: Transform3D = q.m.global_transform; q.m.scale = Vector3.ONE * minf(minf(1.0, (7.0 - q.t) * 5.0 + 0.2), q.t * 1.5 + 0.02); if randf() < dt * 5.0: g.fx.fire(X.origin + Vector3(randf_range(-2, 2), 0.1, randf_range(-2, 2)), Vector3.UP * 1.2, 1, 0.3)
		for o: Car in g.cars:
			if o == c or o.wrecked or o.grounded == 0 or o.global_position.distance_squared_to(X.origin) > 11.0: continue
			o.hurt(11.0 * dt / o.armor * (0.1 if o.tank > 0.0 else 1.0), c); o.glisse = 0.35; if randf() < dt * 7.0: g.fx.fire(o.global_position - o.global_basis.y * 0.3, o.linear_velocity * 0.4, 1, 0.8)
		if q.t <= 0.0: b.flaques.erase(q); q.m.queue_free()

## le depanneur : son cable accroche la voiture et la tire vers lui ; la nitro le casse. A mi-vie, il se repare une fois.
static func _cable(c: Car, b: Dictionary, p: Car, d: Vector3, L: float, dt: float, g: Game) -> void:
	if not b.secours and c.health < 45.0: b.secours = true; c.soigne(26.0); g.msg("IL SE DÉPANNE TOUT SEUL !", Color(1.0, 0.6, 0.15), true); G.play("repare", c.global_position, 5.0)
	if b.k > 0.0:
		b.k -= dt * (3.2 if p.nitro_on and p.nitro > 0.0 else 1.0); var u := d / maxf(L, 0.1)
		if L > 6.5: var f := 17.0 * clampf((L - 5.0) / 8.0, 0.2, 1.0); p.apply_central_force(-u * p.mass * f); c.apply_central_force(u * c.mass * 2.0)
		if b.k <= 0.0 or L > 48.0 or p.down: _lache(b); G.play("arrache", p.global_position, 0.0, 1.4); g.fx.sparks(p.global_position + Vector3.UP, -u * 4.0, 25); b.t = randf_range(8.0, 12.0) * enrage(c); return
		_tend(b.cable, c.global_transform * Vector3(0, 3.2, 3.2), _crochet(p, d))
	elif b.t <= 0.0 and L > 9.0 and L < 34.0 and not p.down and p.tank <= 0.0:
		b.k = 2.6; _cri(c, b, g); G.play("scie", p.global_position, 4.0, 0.6); g.shake(0.5)
		var m := MeshInstance3D.new(); var s := CylinderMesh.new(); s.top_radius = 0.045; s.bottom_radius = 0.045; s.height = 1.0; s.radial_segments = 8; s.rings = 1; s.material = G.neon(Color(1.0, 0.45, 0.08), 2.0, 0.0, 0.0); m.mesh = s; m.layers = 2; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.add_child(m); b.cable = m; _tend(m, c.global_transform * Vector3(0, 3.2, 3.2), _crochet(p, d))
## le crochet prend le pare-chocs le plus proche, jamais le toit : en vue interieure, le cable passerait dans la tete du pilote
static func _crochet(p: Car, d: Vector3) -> Vector3: return p.global_transform * Vector3(0, 0.25, p.half.z * (0.96 if d.dot(p.global_basis.z) < 0.0 else -0.96))
static func _tend(m: MeshInstance3D, a: Vector3, z: Vector3) -> void:
	var u := z - a; var L := maxf(0.1, u.length()); u /= L; var x := u.cross(Vector3.UP if absf(u.y) < 0.95 else Vector3.RIGHT).normalized(); m.global_transform = Transform3D(Basis(x, u * L, x.cross(u)), (a + z) * 0.5)
static func _lache(b: Dictionary) -> void: b.k = 0.0; if is_instance_valid(b.cable): b.cable.queue_free(); b.cable = null

static func _cri(c: Car, b: Dictionary, g: Game) -> void: b.n += 1; if b.n <= 3 or b.n % 3 == 0: g.msg(CRI[c.kind], Color(1.0, 0.55, 0.12), b.n <= 2)
