class_name Ai
## Conduite des adversaires : suivre le circuit, chasser une voiture (le joueur ou une autre), faucher la foule, aller se faire reparer.
static func init(c: Car, aggr: float, skill: float) -> void:
	c.ai = {"mode": "course", "t": randf_range(4, 9), "stuck": 0.0, "rev": 0.0, "off": randf_range(-3.5, 3.5), "aggr": aggr, "skill": skill, "tgt": null, "cib": null, "lost": 0.0}

static var dbg := false
static func _ecart(a: Car, b: Car, n: int) -> int: return posmod(b.ti - a.ti + n / 2, n) - n / 2 ## avance de b sur a, en points de piste

## la meilleure proie : proche, deja amochee, ou celle qui vient de frapper
static func _proie(c: Car, g: Node, portee: float) -> Car:
	var best: Car = null; var bs := -1e9; var n: int = c.world.track.size(); var d0: int = G.cfg.difficulte
	for o: Car in g.cars:
		if o == c or o.wrecked or o.down and o == g.player or c.ai.get("clan", false) and o != g.player: continue
		var d := c.global_position.distance_to(o.global_position); if d > portee or (d > 40.0 and absi(_ecart(c, o, n)) > (85 if g.duel else 45)): continue
		var s := randf() * 22.0 - d * 0.55 + (100.0 - o.health) * 0.22
		if o == g.player: s += [-16.0, 0.0, 12.0][d0] + c.ai.get("haine", 0.0)
		if o == c.last_by and g.time - c.last_by_t < 9.0: s += 18.0
		if s > bs: bs = s; best = o
	return best

static func drive(c: Car, dt: float, g: Node) -> void:
	var a := c.ai; if c.wrecked: c.gas = 0.0; c.steer_in = 0.0; c.brake = 0.4; return
	var w := c.world; var p := c.global_position; var n := w.track.size(); var pl: Car = g.player
	c.ti = w.track_index(p, c.ti); a.t -= dt
	var dp := p.distance_to(pl.global_position); var o: Car = a.cib if is_instance_valid(a.cib) else null; if o and o.wrecked: o = null; a.cib = null; a.t = minf(a.t, 0.5)
	if a.t <= 0.0:
		a.t = randf_range(3.5, 7.0); a.off = randf_range(-3.8, 3.8); a.mode = "course"; a.cib = null; o = null
		if g.duree > 6.0 and randf() < a.aggr + g.duree * 0.0016 + (0.5 if g.duel else 0.0): o = _proie(c, g, 170.0 if g.duel else 90.0)
		if c.health < 45.0 and randf() < 0.55: # amochee : un cadeau la repare
			var bd := 70.0; for q in g.gifts: var d: float = p.distance_to(q.p); if q.t <= 0.0 and d < bd and d > 5.0 and (q.p - p).dot(-c.global_basis.z) > 0.0: bd = d; a.tgt = q; a.mode = "soin"; a.t = 5.0
		if a.mode == "soin": o = null
		elif o: a.cib = o; a.mode = "chasse"; a.t = randf_range(6.0, 12.0)
		elif randf() < 0.30: a.tgt = g.crowd.pick_near(p + c.global_basis.z * -18.0, 24.0); a.mode = "foule" if a.tgt != null else "course"; a.t = 3.5
	var tp: Vector3; var vt := 30.0; var fwd := -c.global_basis.z; var dc := 1e9
	var td := Vector2(p.x - w.track[c.ti].x, p.z - w.track[c.ti].z).length()
	if a.mode == "chasse" and o:
		dc = p.distance_to(o.global_position); tp = o.global_position + o.linear_velocity * clampf(dc / 38.0, 0.0, 1.1); vt = 26.0 + 14.0 * a.skill if dc > 14.0 else 38.0
		# jamais a travers le decor : rejoindre la proie par le circuit si elle est loin de la ligne
		if dc > (190.0 if g.duel else 110.0) or dc > 40.0 and absi(_ecart(c, o, n)) > (85 if g.duel else 45): a.mode = "course"
	elif a.mode == "foule" and a.tgt != null and g.crowd.alive_at(a.tgt):
		tp = g.crowd.pos_of(a.tgt); vt = 22.0
		if p.distance_to(tp) < 3.0: a.mode = "course"
	elif a.mode == "soin" and a.tgt is Dictionary and a.tgt.t <= 0.0: tp = a.tgt.p; vt = 24.0
	else: a.mode = "course"
	if a.mode == "course":
		var look := int(4 + clampf(c.speed, 0.0, 40.0) * 0.24); var i: int = (c.ti + look) % n
		tp = w.track[i] + w.tdir[i].cross(Vector3.UP) * (a.off * (0.4 if td > 9.0 else 1.0))
		var bend := 0.0
		for k in range(4, 26, 3): bend = maxf(bend, absf(w.tdir[(c.ti + k) % n].cross(w.tdir[(c.ti + k + 6) % n]).y) * (1.0 - k * 0.016))
		vt = clampf(48.0 - bend * 52.0, 13.0, 48.0) * lerpf(0.74, 1.0, a.skill)
		var el := w.elan(c, tp, vt); tp = el[0]; vt = el[1]
		# la meute se resserre : lever le pied si les autres sont derriere, pousser s'ils sont devant
		var pres := n; for x: Car in g.cars: if x != c and not x.wrecked: var e := _ecart(c, x, n); if absi(e) < absi(pres): pres = e
		if absi(pres) > 12: vt *= clampf(1.0 + pres * 0.004, 0.45 if g.duel else 0.62, 1.25)
	var to := tp - p; to.y = 0.0; var ang := fwd.signed_angle_to(to, Vector3.UP); var sp := c.speed
	if a.rev > 0.0:
		a.rev -= dt; c.gas = 0.0; c.brake = 1.0; c.steer_in = -signf(ang) if absf(ang) > 0.15 else a.get("rs", 1.0); c.hand = false
		if a.rev <= 0.0: a.stuck = 0.0
		return
	if dbg and c == pl and Engine.get_physics_frames() % 12 == 0: print("  ia ", a.mode, " p=", p.snapped(Vector3.ONE * 0.1), " tp=", tp.snapped(Vector3.ONE * 0.1), " ang=%.2f st=%.2f v=%.0f vt=%.0f fwd=" % [ang, c.steer, sp, vt], fwd.snapped(Vector3.ONE * 0.01), " w=%.2f" % c.angular_velocity.y)
	c.steer_in = clampf(ang * 2.3, -1.0, 1.0); c.hand = absf(ang) > 1.0 and sp > 13.0
	c.gas = 1.0 if sp < vt else 0.0; c.brake = clampf((sp - vt - 2.0) * 0.16, 0.0, 1.0) if a.mode == "course" else 0.0
	if absf(ang) > 1.3 and sp > 9.0: c.gas = 0.3
	c.nitro_on = a.mode == "chasse" and dc < 40.0 and absf(ang) < 0.18 and c.nitro > 35.0
	# colle a sa proie sans plus rien casser, a l'arret ou en la poussant : reculer pour mieux refrapper, sans la lacher
	a["colle"] = a.get("colle", 0.0) + dt * (1.0 if absf(sp) < 5.5 else 0.5) if a.mode == "chasse" and dc < 7.0 and g.running and (absf(sp) < 5.5 or c.linear_velocity.distance_to(o.linear_velocity) < 3.5) else maxf(0.0, a.get("colle", 0.0) - dt)
	if a.colle > 0.6: a.colle = 0.0; a.stuck = 0.0; a.t = maxf(a.t, 4.5); a.rev = randf_range(1.0, 1.9); a["rs"] = 1.0 if randf() < 0.5 else -1.0; return
	if absf(sp) < 1.6 and g.running: a.stuck += dt
	else: a.stuck = maxf(0.0, a.stuck - dt * 2.0)
	if a.stuck > 1.1: a.rev = randf_range(0.8, 1.6); a["rs"] = 1.0 if randf() < 0.5 else -1.0; a["n"] = a.get("n", 0) + 1; a.stuck = 0.0; a.mode = "course"
	if sp > 9.0: a["n"] = 0
	var dessous := w.track[c.ti].y - p.y > 2.6 # tombe du viaduc : la piste passe au-dessus de sa tete
	var fosse := w.track[c.ti].y < -1.5 and p.y < -2.0 # au fond du trou, sans assez d'elan pour remonter
	a.lost = a.lost + dt * (2.5 if dessous or fosse else 1.0) if dessous or fosse or (td > 26.0 and a.mode == "course") else 0.0
	if (a.get("n", 0) >= 4 or a.lost > 9.0) and (dp > 22.0 or c == pl): a["n"] = 0; a.lost = 0.0; g.reset_car(c, false)
