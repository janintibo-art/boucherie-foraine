class_name Ai
## Conduite des adversaires : suivre le circuit, chasser le joueur ou faucher la foule.
static func init(c: Car, aggr: float, skill: float) -> void:
	c.ai = {"mode": "course", "t": randf_range(4, 9), "stuck": 0.0, "rev": 0.0, "off": randf_range(-3.5, 3.5), "aggr": aggr, "skill": skill, "tgt": null, "lost": 0.0}

static var dbg := false
static func drive(c: Car, dt: float, g: Node) -> void:
	var a := c.ai; if c.wrecked: c.gas = 0.0; c.steer_in = 0.0; c.brake = 0.4; return
	var w := c.world; var p := c.global_position; var n := w.track.size(); var pl: Car = g.player
	c.ti = w.track_index(p, c.ti); a.t -= dt
	var dp := p.distance_to(pl.global_position)
	if a.t <= 0.0:
		a.t = randf_range(4.0, 8.0); a.off = randf_range(-3.8, 3.8); a.mode = "course"
		if dp < 75.0 and randf() < a.aggr and not pl.down and g.time > 12.0: a.mode = "chasse"; a.t = randf_range(5.0, 10.0)
		elif randf() < 0.35: a.tgt = g.crowd.pick_near(p + c.global_basis.z * -18.0, 24.0); a.mode = "foule" if a.tgt != null else "course"; a.t = 3.5
	var tp: Vector3; var vt := 30.0; var fwd := -c.global_basis.z
	var td := Vector2(p.x - w.track[c.ti].x, p.z - w.track[c.ti].z).length()
	if a.mode == "chasse" and dp < 110.0:
		tp = pl.global_position + pl.linear_velocity * clampf(dp / 38.0, 0.0, 1.1); vt = 26.0 + 14.0 * a.skill if dp > 14.0 else 38.0
		# jamais a travers le decor : rejoindre le joueur par le circuit s'il est loin de la ligne
		if dp > 40.0 and absf(posmod(pl.ti - c.ti + n / 2, n) - n / 2) > 45: a.mode = "course"
	elif a.mode == "foule" and a.tgt != null and g.crowd.alive_at(a.tgt):
		tp = g.crowd.pos_of(a.tgt); vt = 22.0
		if p.distance_to(tp) < 3.0: a.mode = "course"
	else:
		a.mode = "course"; var look := int(4 + clampf(c.speed, 0.0, 40.0) * 0.24); var i: int = (c.ti + look) % n
		tp = w.track[i] + w.tdir[i].cross(Vector3.UP) * (a.off * (0.4 if td > 9.0 else 1.0))
		var bend := 0.0
		for k in range(4, 26, 3): bend = maxf(bend, absf(w.tdir[(c.ti + k) % n].cross(w.tdir[(c.ti + k + 6) % n]).y) * (1.0 - k * 0.016))
		vt = clampf(48.0 - bend * 52.0, 13.0, 48.0) * lerpf(0.74, 1.0, a.skill)
		var j := (c.ti + 16) % n # elan pour sauter le canal
		if w.track[c.ti].x > 45.0 and w.track[c.ti].x < 100.0 and w.track[c.ti].z < -130.0: vt = maxf(vt, 30.0); tp = Vector3(maxf(p.x + 14.0, 74.0), p.y, -149.0) if p.x < 100.0 else tp
		# elastique : ralentir un peu loin devant, pousser loin derriere
		var gap: float = c.progress - pl.progress; vt *= clampf(1.0 - gap * 0.0011, 0.82, 1.20)
	var to := tp - p; to.y = 0.0; var ang := fwd.signed_angle_to(to, Vector3.UP); var sp := c.speed
	if a.rev > 0.0:
		a.rev -= dt; c.gas = 0.0; c.brake = 1.0; c.steer_in = -signf(ang) if absf(ang) > 0.15 else a.get("rs", 1.0); c.hand = false
		if a.rev <= 0.0: a.stuck = 0.0
		return
	if dbg and c == pl and Engine.get_physics_frames() % 12 == 0: print("  ia ", a.mode, " p=", p.snapped(Vector3.ONE * 0.1), " tp=", tp.snapped(Vector3.ONE * 0.1), " ang=%.2f st=%.2f v=%.0f vt=%.0f fwd=" % [ang, c.steer, sp, vt], fwd.snapped(Vector3.ONE * 0.01), " w=%.2f" % c.angular_velocity.y)
	c.steer_in = clampf(ang * 2.3, -1.0, 1.0); c.hand = absf(ang) > 1.0 and sp > 13.0
	c.gas = 1.0 if sp < vt else 0.0; c.brake = clampf((sp - vt - 2.0) * 0.16, 0.0, 1.0) if a.mode == "course" else 0.0
	if absf(ang) > 1.3 and sp > 9.0: c.gas = 0.3
	c.nitro_on = a.mode == "chasse" and dp < 40.0 and absf(ang) < 0.18 and c.nitro > 35.0
	if absf(sp) < 1.6 and g.running: a.stuck += dt
	else: a.stuck = maxf(0.0, a.stuck - dt * 2.0)
	if a.stuck > 1.1: a.rev = randf_range(0.8, 1.6); a["rs"] = 1.0 if randf() < 0.5 else -1.0; a["n"] = a.get("n", 0) + 1; a.stuck = 0.0; a.mode = "course"
	if sp > 9.0: a["n"] = 0
	a.lost = a.lost + dt if td > 26.0 and a.mode == "course" else 0.0
	if (a.get("n", 0) >= 4 or a.lost > 9.0) and dp > 22.0: a["n"] = 0; a.lost = 0.0; g.reset_car(c, false)
