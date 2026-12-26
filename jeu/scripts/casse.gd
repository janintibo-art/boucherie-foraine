extends RefCounted
## Casse d'une voiture.
## La tole : une grille 3D de deplacements, lue par les nuanceurs, garde chaque pli pour de bon : le nez raccourcit, les portes s'enfoncent, le capot se plie en tente.
## Les organes : moteur, boite, direction, freins, chassis et quatre roues s'usent selon l'endroit du choc, et chacun change la conduite.
## Les pieces : elles pendent et battent avant de s'arracher. Une epave peut se casser en deux.
const NX := 13
const NY := 9
const NZ := 27
const ORGANES := ["moteur", "boite", "direction", "freins", "chassis"]
const NOMS := {"moteur": "MOTEUR", "boite": "BOÎTE", "direction": "DIRECTION", "freins": "FREINS", "chassis": "CHÂSSIS"}
const PRIX := {"moteur": 26.0, "boite": 17.0, "direction": 10.0, "freins": 9.0, "chassis": 23.0} ## credits par point d'usure
const PRIX_ROUE := 7.0
const PRIX_PIECE := 100.0
const PRIX_TOLE := 7.0
const SEUILS := [35.0, 72.0, 100.0]
const DIT := {
	"moteur": ["MOTEUR TOUCHÉ", "MOTEUR EN FEU", "MOTEUR MORT"], "boite": ["BOÎTE ABÎMÉE", "LA BOÎTE PATINE", "BOÎTE EN MIETTES"], "direction": ["DIRECTION FAUSSÉE", "LA DIRECTION TIRE", "DIRECTION CASSÉE"],
	"freins": ["FREINS ABÎMÉS", "PRESQUE PLUS DE FREINS", "PLUS DE FREINS"], "chassis": ["CHÂSSIS PLIÉ", "LE CHÂSSIS CRAQUE", "CHÂSSIS BRISÉ"]}
const PENDENT := ["hood", "trunk", "door_left", "door_right", "bumper_front", "bumper_rear"]
var c: Car
var us := {"moteur": 0.0, "boite": 0.0, "direction": 0.0, "freins": 0.0, "chassis": 0.0} ## usure de 0 (neuf) a 100 (mort)
var champ := PackedFloat32Array() ## par noeud de la grille : deplacement x, y, z, froissement
var lim := PackedFloat32Array() ## deplacement maximal : le nez s'ecrase, l'habitacle resiste
var coin := Vector3.ZERO
var pas := Vector3.ONE
var tex: ImageTexture3D
var vierge := true
var a_envoyer := false
var plis := 0.0 ## tole froissee, de 0 a 100, pour la facture
var cote := 1.0 ## cote vers lequel tire la direction faussee
var rate := 0.0 ## coupure du moteur en cours
var patine := 0.0 ## boite qui patine
var pend := {} ## pieces qui pendent
var acc := Vector3.ZERO ## acceleration ressentie, repere de la voiture
var dernier := "chassis" ## organe qui a lache en dernier
var dv_mort := 0.0
var coupee := false
var _coque_t := 0.0
var _v := Vector3.ZERO
var _cuit := 0
static var grain := PackedFloat32Array()
static var nul: ImageTexture3D ## champ vide partage par les voitures intactes

func prepare(car: Car) -> void:
	c = car; cote = 1.0 if randf() < 0.5 else -1.0; var i: Dictionary = c.info
	var fin := Vector3(i.hw + 0.40, i.cab[6] + 0.35, -i.y[0] + 0.50); coin = Vector3(-i.hw - 0.40, -0.10, -i.y[1] - 0.80); pas = (fin - coin) / Vector3(NX - 1, NY - 1, NZ - 1)
	champ.resize(NX * NY * NZ * 4); champ.fill(0.0)
	var zc: float = -(i.y[0] + i.y[1]) * 0.5; var L: float = (i.y[1] - i.y[0]) * 0.5
	for z in NZ: for y in NY: for x in NX:
		var q := coin + Vector3(x, y, z) * pas; var a := smoothstep(0.34, 0.98, absf(q.z - zc) / L); lim.append(0.12 + 0.66 * a + (0.20 * smoothstep(0.55, 1.0, absf(q.x) / i.hw) + 0.14 * smoothstep(i.zs, i.cab[6], q.y)) * (1.0 - a))
	if grain.is_empty(): var r := RandomNumberGenerator.new(); r.seed = 7; for k in NX * NY * NZ: grain.append(r.randf_range(0.62, 1.30))
	if nul == null: nul = _texture(champ)

func pose(m: ShaderMaterial, souple := 1.0) -> void: ## branche une matiere sur le champ de la voiture
	m.set_shader_parameter("champ", nul if tex == null else tex); m.set_shader_parameter("champ_o", coin); m.set_shader_parameter("champ_k", Vector3.ONE / (pas * Vector3(NX - 1, NY - 1, NZ - 1))); m.set_shader_parameter("souple", souple)

func _images(f: PackedFloat32Array) -> Array[Image]:
	var L: Array[Image] = []; var o := f.to_byte_array(); var n := NX * NY * 16
	for z in NZ: var g := Image.create_from_data(NX, NY, false, Image.FORMAT_RGBAF, o.slice(z * n, z * n + n)); g.convert(Image.FORMAT_RGBAH); L.append(g)
	return L
func _texture(f: PackedFloat32Array) -> ImageTexture3D: var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBAH, NX, NY, NZ, false, _images(f)); return t

func envoie() -> void:
	a_envoyer = false
	if tex: tex.update(_images(champ)); return
	tex = _texture(champ); for m: ShaderMaterial in c.mats.values() + [c.glass_m]: m.set_shader_parameter("champ", tex)

## deplacement de la tole en un point de la voiture (x, y, z) et froissement (w)
func pli(p: Vector3) -> Vector4:
	if vierge: return Vector4.ZERO
	var q := ((p - coin) / pas).clamp(Vector3.ZERO, Vector3(NX - 1.001, NY - 1.001, NZ - 1.001)); var i := Vector3i(q); var f := q - Vector3(i); var r := Vector4.ZERO
	for dz in 2: for dy in 2: for dx in 2:
		var k := (((i.z + dz) * NY + i.y + dy) * NX + i.x + dx) * 4
		r += Vector4(champ[k], champ[k + 1], champ[k + 2], champ[k + 3]) * (f.x if dx else 1.0 - f.x) * (f.y if dy else 1.0 - f.y) * (f.z if dz else 1.0 - f.z)
	return r
func pli3(p: Vector3) -> Vector3: var r := pli(p); return Vector3(r.x, r.y, r.z)

## enfonce la tole autour de p (repere de la voiture), dans la direction dir, sur prof metres
func plier(p: Vector3, dir: Vector3, prof: float, ray: float, dur := 1.0) -> void:
	p -= pli3(p); vierge = false; a_envoyer = true; plis = minf(100.0, plis + prof * 26.0)
	var R := Vector3.ONE * ray; var ax := dir.abs(); if ax.z > 0.7: R = Vector3(ray * 1.25, ray * 0.95, ray * 1.15)
	elif ax.x > 0.7: R = Vector3(ray, ray * 0.85, ray * 1.30)
	var a := Vector3i(((p - R - coin) / pas).floor().clamp(Vector3.ZERO, Vector3(NX - 1, NY - 1, NZ - 1))); var b := Vector3i(((p + R - coin) / pas).ceil().clamp(Vector3.ZERO, Vector3(NX - 1, NY - 1, NZ - 1))); var u := dir * prof
	for z in range(a.z, b.z + 1):
		var dz := (coin.z + z * pas.z - p.z) / R.z
		for y in range(a.y, b.y + 1):
			var dy := (coin.y + y * pas.y - p.y) / R.y; var e := dz * dz + dy * dy; if e >= 1.0: continue
			for x in range(a.x, b.x + 1):
				var dx := (coin.x + x * pas.x - p.x) / R.x; var d := e + dx * dx; if d >= 1.0: continue
				var n := (z * NY + y) * NX + x; var k := (1.0 - d) * (1.0 - d) * grain[n]; _pousse(n, u * k, k * prof * 3.0, dur)
	# le choc de face fait remonter le capot en tente, celui de l'arriere souleve le coffre
	if ax.z > 0.6 and prof > 0.10:
		var I: Dictionary = c.info; var z0: float = -I.y[1] if dir.z > 0.0 else -I.cab[1]; var z1: float = -I.cab[0] if dir.z > 0.0 else -I.y[0]
		if (dir.z > 0.0) == (p.z < 0.0) and z1 - z0 > 0.4: _tente(z0, z1, prof * 0.55)
	if _coque_t <= 0.0: _coque_t = 0.30

func _pousse(n: int, u: Vector3, f: float, dur := 1.0) -> void:
	var i := n * 4; var v := Vector3(champ[i], champ[i + 1], champ[i + 2]) + u; var L := v.length(); var m := lim[n] * dur
	if L > m: v *= m / L
	champ[i] = v.x; champ[i + 1] = v.y; champ[i + 2] = v.z; champ[i + 3] = minf(1.0, champ[i + 3] + f)

func _tente(z0: float, z1: float, h: float) -> void:
	var bas: float = c.info.zs * 0.86
	for z in NZ:
		var t := (coin.z + z * pas.z - z0) / (z1 - z0); if t <= 0.0 or t >= 1.0: continue
		var k := sin(t * PI); k *= k
		for y in NY:
			if coin.y + y * pas.y < bas: continue
			for x in NX: var n := (z * NY + y) * NX + x; _pousse(n, Vector3(0, h * k * grain[n] * (1.0 - 0.45 * absf(coin.x + x * pas.x) / c.info.hw), 0), h * k * 2.0)

## la forme solide suit la tole : une voiture ecrasee est vraiment plus courte
func coque() -> void:
	for q in c.coques:
		if not is_instance_valid(q[0]): continue
		var P := PackedVector3Array(); for v: Vector3 in q[1]: P.append(v + pli3(v) * 0.85)
		q[0].shape.points = P
	for w in c.wheels: var v := pli(w.rest0); w.rest = w.rest0 + Vector3(v.x * 0.5, 0.0, v.z * 0.5); w.voile = maxf(w.voile, v.w * 0.05)
	if not c.wrecked: # les phares creves s'eteignent
		for k in c.heads.size():
			var l: Light3D = c.heads[k]; if l is SpotLight3D and l.position.z < -1.0 and l.position.y < 3.0: l.visible = pli(l.position).w < 0.62

# ------------------------------------------------------------------ organes
func roues() -> int:
	var n := 0; for w in c.wheels: n += int(w.on)
	return n
func pire() -> float: return maxf(maxf(us.moteur, us.boite), maxf(us.chassis, [100.0, 100.0, 78.0, 40.0, 0.0][roues()]))
func etat() -> float: return 100.0 - pire()

func use(n: String, m: float) -> void:
	var a: float = us[n]; if m <= 0.0 or a >= 100.0: return
	us[n] = minf(100.0, a + m)
	for k in 3:
		if a < SEUILS[k] and us[n] >= SEUILS[k]:
			if k == 2: dernier = n
			if c.is_player and c.game and not c.down: c.game.msg(DIT[n][k], [Color(1.0, 0.85, 0.35), Color(1.0, 0.5, 0.12), Color(1.0, 0.15, 0.08)][k]); if k > 0: G.play("alarme", null, -7.0, 1.0, 0.6)

func use_roue(w: Dictionary, m: float) -> void:
	if not w.on or m <= 0.0: return
	var a: float = w.us; w.us = minf(100.0, a + m / c.dur_roue); w.voile = maxf(w.voile, w.us * 0.0011); w.cam = clampf(w.cam + m * 0.0022 * randf_range(0.4, 1.0), 0.0, 0.30)
	if a < 48.0 and w.us >= 48.0: crever(w)
	if w.us >= 100.0: c.lose_wheel(w)

func crever(w: Dictionary) -> void:
	w.creve = true; var P: Vector3 = c.global_transform * w.rest; G.play("pneu", P, 3.0, randf_range(0.9, 1.1)); c.fx.dust(P - Vector3.UP * 0.2, 5, 0.7); c.fx.sparks(P, c.linear_velocity * 0.4, 6)
	if c.is_player and c.game: c.game.msg("PNEU CREVÉ", Color(1.0, 0.6, 0.2))
	elif c.game: c.game.on_organe(c, "PNEU CREVÉ", 120)

## un choc : p et dir dans le repere de la voiture, dv en m/s, k degats deja divises par le blindage
func choc(p: Vector3, dir: Vector3, dv: float, k: float) -> void:
	var H: Vector3 = c.half; var av := -p.z / H.z; var ec := clampf(absf(p.x) / H.x, 0.0, 1.0); var t := {}
	if p.y > c.info.zs * 1.02 and absf(av) < 0.72: t = {"chassis": 0.95, "moteur": 0.12, "direction": 0.12}
	elif dir.y > 0.75: t = {"chassis": 0.40, "boite": 0.32, "freins": 0.30, "moteur": 0.10}
	elif av > 0.50: t = {"moteur": 0.58, "direction": 0.28 + 0.34 * ec, "chassis": 0.36, "freins": 0.12}
	elif av < -0.50: t = {"boite": 0.80, "freins": 0.40, "chassis": 0.44}
	else: t = {"chassis": 0.80, "boite": 0.18, "freins": 0.26, "direction": 0.20 if av > 0.0 else 0.08, "moteur": 0.12 if av > 0.0 else 0.0}
	dv_mort = dv; for n: String in t: use(n, k * t[n] * randf_range(0.75, 1.25) * c.fragile.get(n, 1.0))
	for w in c.wheels:
		var L := Vector2(p.x - w.rest.x, p.z - w.rest.z).length(); if w.on and L < 1.05 and p.y < w.r * 2.6: use_roue(w, k * 2.1 * (1.0 - L / 1.25))
	if dv > 2.0:
		var d := (dir + Vector3(randf_range(-0.22, 0.22), randf_range(-0.18, 0.12), randf_range(-0.22, 0.22))).normalized(); if d.dot(-p) < 0.0 and dir.y < 0.75: d = (d - p.normalized() * 1.2).normalized()
		plier(p, d * Vector3(1.0, 0.7, 1.0), clampf(dv * 0.031, 0.05, 0.50), clampf(0.52 + dv * 0.045, 0.55, 1.45))
	pieces(p, dv)

## degats sans point d'impact : souffle, decharge, acide
func partout(d: float) -> void:
	for q in [["chassis", 0.85], ["moteur", 0.60], ["boite", 0.40], ["direction", 0.35], ["freins", 0.35]]: use(q[0], d * q[1] * randf_range(0.7, 1.3) * c.fragile.get(q[0], 1.0))
	if d > 5.0: use_roue(c.wheels[randi() % 4], d * 0.7)

func pieces(p: Vector3, dv: float) -> void:
	for n: String in c.parts:
		var q: Dictionary = c.parts[n]; if not q.on or q.hp > 1e8 and not n.begins_with("glass"): continue
		var L: float = ((p - q.c).abs() - q.size * 0.5).max(Vector3.ZERO).length(); if L > 0.55: continue
		if n.begins_with("glass"):
			if dv > 8.0 and randf() < 0.6 and not (c.is_player and n == "glass_front" and dv < 15.0): c.shatter(n)
			continue
		q.hp -= dv * randf_range(0.8, 1.5)
		if q.hp <= 0.0: arrache(n)
		elif q.hp < q.hp0 * 0.62 and n in PENDENT and not pend.has(n): pendre(n)

func arrache(n: String, k := 1.0) -> void:
	if n == "engine": use("moteur", 30.0)
	pend.erase(n); c.detach(n, k); if c.game and not c.is_player: c.game.on_organe(c, "", 60)

# ------------------------------------------------------------------ pieces qui pendent
func pendre(n: String) -> void:
	var q: Dictionary = c.parts[n]; var m: MeshInstance3D = q.node; var z: Vector3 = q.size; var o: Vector3 = q.c; var ax := Vector3.RIGHT; var bas := 0.05; var haut := 1.0; var s := 1.0
	match n:
		"hood": o += Vector3(0, z.y * 0.35, z.z * 0.5); bas = 0.05; haut = 1.75
		"trunk": o += Vector3(0, z.y * 0.35, -z.z * 0.5); s = -1.0; bas = 0.15; haut = 1.35
		"door_left": o += Vector3(0, 0, -z.z * 0.5); ax = Vector3.UP; s = -1.0; bas = 0.10; haut = 1.25
		"door_right": o += Vector3(0, 0, -z.z * 0.5); ax = Vector3.UP; bas = 0.10; haut = 1.25
		_: s = 1.0 if randf() < 0.5 else -1.0; o += Vector3(z.x * 0.42 * s, 0, 0); ax = Vector3.BACK; haut = clampf((q.c.y - z.y * 0.35) / (z.x * 0.80), 0.08, 0.42); bas = haut * 0.55
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; pend[n] = {"o": o, "ax": ax, "s": s, "a": bas, "v": 1.5, "bas": bas, "haut": haut, "m": m, "t": 0.0}
	G.play("grince", c.global_transform * q.c, -3.0, randf_range(0.85, 1.2), 0.2)

func anime(dt: float) -> void:
	if pend.is_empty(): return
	dt = minf(dt, 0.05); var vit := c.speed
	for n: String in pend.keys():
		var h: Dictionary = pend[n]; var q: Dictionary = c.parts[n]; if not q.on: pend.erase(n); continue
		var f := 0.0; var am := 2.2
		match n:
			"hood": f = signf(vit) * vit * vit * 0.030 - 11.0 - acc.y * 0.25 + randfn(0.0, absf(vit) * 0.5)
			"trunk": f = 6.0 * (0.75 - h.a) + randfn(0.0, absf(vit) * 0.9) - acc.y * 0.3; am = 1.6
			"door_left", "door_right": f = acc.x * h.s * -0.9 + acc.z * 0.5 - vit * 0.10 * h.a * 3.0 + randfn(0.0, absf(vit) * 0.35); am = 1.5
			_: f = 30.0 * (h.haut - h.a) + randfn(0.0, absf(vit) * 1.2); am = 5.0
		h.v += (f - h.v * am) * dt; h.a += h.v * dt
		if h.a < h.bas: h.a = h.bas; h.v = absf(h.v) * 0.35
		elif h.a > h.haut: h.a = h.haut; h.v = -absf(h.v) * 0.30
		var o: Vector3 = h.o + pli3(h.o); var B := Basis(h.ax, h.a * h.s); h.m.transform = Transform3D(B, o - B * o)
		h.t += dt * absf(vit) * (1.4 if n == "hood" and h.a > 0.8 else (0.30 if n.begins_with("door") else 0.55))
		if n.begins_with("bumper") and absf(vit) > 5.0 and c.grounded > 1 and randf() < 0.5: c.fx.sparks(c.global_transform * (o - Vector3(q.size.x * 0.84 * h.s, h.a * q.size.x * 0.8, 0)), c.linear_velocity * 0.45, 2)
		if h.t > 95.0: arrache(n, 1.3 if n == "hood" else 0.8) # le vent et les cahots finissent le travail

# ------------------------------------------------------------------ vie de la panne
func vit(dt: float) -> void:
	var v := c.linear_velocity; acc = acc.lerp(c.global_basis.inverse() * ((v - _v) / dt), 0.2); _v = v; rate -= dt; patine -= dt
	if _coque_t > 0.0: _coque_t -= dt; if _coque_t <= 0.0: coque()
	if c.wrecked or c.down or c.locked: return
	if us.moteur > 45.0 and c.gas > 0.3 and rate < -0.25 and randf() < dt * (us.moteur - 40.0) * 0.045: # le moteur a des rates
		rate = randf_range(0.06, 0.20); if c.is_player or randf() < 0.3: G.play("rate", c.global_position, -2.0, randf_range(0.8, 1.25), 0.12)
		for s in [-1.0, 1.0]: c.fx.jet(c.global_transform * Vector3(s * c.half.x * 0.62, c.info.zb + 0.12, c.half.z + 0.05), v * 0.9 + c.global_basis.z * 4.0, c.global_basis.z)
	if us.boite > 50.0 and c.gas > 0.3 and patine < -0.9 and randf() < dt * (us.boite - 45.0) * 0.022:
		patine = randf_range(0.22, 0.55); if c.is_player: G.play("grince", c.global_position, -4.0, 1.5, 0.3)
	if us.moteur >= 72.0: # le feu gagne : reparer, ou perdre le moteur
		use("moteur", dt * 0.9); c.apres_choc(null)
	if roues() <= 2: # les essieux raclent le sol : elle roule encore, mais plus pour longtemps
		use("chassis", dt * (0.55 if absf(c.speed) > 1.5 else 0.25)); c.apres_choc(null)

func acceleration() -> float: return (1.0 - 0.58 * pow(us.moteur * 0.01, 1.3)) * (0.0 if rate > 0.0 else 1.0) * (0.12 if patine > 0.0 else 1.0)
func pointe() -> float: return (1.0 - 0.42 * us.boite * 0.01) * (1.0 - 0.12 * us.moteur * 0.01) * [0.3, 0.35, 0.50, 0.74, 1.0][roues()]
func freinage() -> float: return 1.0 - 0.82 * us.freins * 0.01
func volant(s: float, sp: float) -> float: ## direction faussee : elle tire d'un cote et flotte
	var u: float = us.direction * 0.01; if u < 0.05: return s
	return clampf(s * (1.0 - 0.38 * u) + cote * u * 0.17 * clampf(sp / 12.0, 0.0, 1.0) + (sin(Time.get_ticks_msec() * 0.011) * 0.16 * (u - 0.6) if u > 0.6 else 0.0), -1.0, 1.0)

# ------------------------------------------------------------------ reparation
func cout() -> float:
	var k := plis * PRIX_TOLE
	for n in ORGANES: k += us[n] * PRIX[n]
	for w in c.wheels: k += w.us * PRIX_ROUE
	for n: String in c.parts: var q: Dictionary = c.parts[n]; if n != "driver": k += PRIX_PIECE * (0.4 if n.begins_with("glass") else 1.0) * (0.0 if q.on and (q.hp0 > 1e8 or not pend.has(n)) else clampf(1.0 - q.get("neuf", 0.0), 0.0, 1.0))
	return k

## x : points rendus a chaque organe ; la tole se deplie, les pieces reviennent
func soigne(x: float) -> void:
	for n in ORGANES: us[n] = maxf(0.0, us[n] - x)
	for w in c.wheels:
		w.us = maxf(0.0, w.us - x); if w.us < 40.0 and (not w.on or w.creve): c.remet_roue(w)
		w.voile = minf(w.voile, w.us * 0.0011); w.cam = minf(w.cam, w.us * 0.003)
	for n: String in c.parts:
		var q: Dictionary = c.parts[n]
		if q.on and not pend.has(n): q.hp = minf(q.hp0, q.hp + q.hp0 * x * 0.02); continue
		if n == "driver": continue
		q["neuf"] = q.get("neuf", 0.0) + x * 0.02; if q.neuf >= 1.0: remonte(n)
	_cuit += 1; plis = maxf(0.0, plis - x * 1.3)
	if not vierge and _cuit % 3 == 0:
		var k := maxf(0.0, 1.0 - x * 0.10); var m := 0.0
		for i in champ.size(): champ[i] *= k; m = maxf(m, absf(champ[i]))
		a_envoyer = true; _coque_t = maxf(_coque_t, 0.05)
		if m < 0.02 or plis <= 0.0 and m < 0.08: lisse()

func lisse() -> void: vierge = true; plis = 0.0; champ.fill(0.0); a_envoyer = tex != null; coque()

func remonte(n: String) -> void:
	var q: Dictionary = c.parts[n]; q.on = true; q.hp = q.hp0; q["neuf"] = 0.0
	if pend.has(n): pend.erase(n)
	q.node.transform = q.x0; q.node.visible = not ((n == "driver" or q.get("cache", false)) and c.hide_driver)
	c.fx.sparks(c.global_transform * q.c, c.linear_velocity, 5); G.play("hit1", c.global_transform * q.c, -9.0, 1.3, 0.08)

func releve() -> void: ## remise en marche apres une panne : tout refonctionne, a moitie use
	for n in ORGANES: us[n] = minf(us[n], 48.0)
	for w in c.wheels: w.us = minf(w.us, 38.0); w.voile = minf(w.voile, 0.04); w.cam = minf(w.cam, 0.10); if not w.on or w.creve: c.remet_roue(w)

func neuf() -> void: ## remise a neuf d'un coup
	for n in ORGANES: us[n] = 0.0
	for w in c.wheels: w.us = 0.0; w.voile = 0.0; w.cam = 0.0; c.remet_roue(w)
	for n: String in c.parts: remonte(n)
	lisse()

# ------------------------------------------------------------------ epave coupee en deux
## la moitie arriere devient un second corps : les memes pieces, chacun ne montre que son cote de la cassure (voir "coupe" dans car.gdshader)
func couper() -> void:
	if coupee: return
	coupee = true; var i: Dictionary = c.info; var z := randf_range(-0.10, 0.45); var X := c.global_transform; var v := c.linear_velocity; var b := RigidBody3D.new()
	b.mass = c.mass * 0.45; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4; b.continuous_cd = true; var pm := PhysicsMaterial.new(); pm.friction = 0.55; pm.bounce = 0.15; b.physics_material_override = pm
	var fin: float = -i.y[0]; var o := Vector3(0, i.zb, (z + fin) * 0.5)
	for q in [[Vector3(i.hw * 1.7, i.zs - i.zb, fin - z), Vector3(0, (i.zs + i.zb) * 0.5, (z + fin) * 0.5)], [Vector3(i.cab[4] * 1.5, i.cab[6] - i.zs, maxf(0.3, -i.cab[1] - z)), Vector3(0, (i.cab[6] + i.zs) * 0.5, z + maxf(0.3, -i.cab[1] - z) * 0.5)]]:
		var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = q[0]; s.shape = bx; s.position = q[1] - o; b.add_child(s)
	if i.has("boite"): var u: float = maxf(z, -i.boite[0]); var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(i.boite[2] * 1.9, (i.boite[4] - i.boite[3]) * 0.95, -i.boite[1] - u); s.shape = bx; s.position = Vector3(0, (i.boite[3] + i.boite[4]) * 0.5, (u - i.boite[1]) * 0.5) - o; b.add_child(s)
	c.world.add_child(b); b.global_transform = X * Transform3D(Basis(), o)
	for w in c.wheels:
		if w.front: continue
		if w.on:
			var s := CollisionShape3D.new(); var cy := SphereShape3D.new(); cy.radius = w.r; s.shape = cy; s.position = Vector3(w.rest.x, w.r, w.rest.z) - o; b.add_child(s); w.piv.reparent(b, false); w.piv.position = Vector3(w.rest.x, w.r, w.rest.z) - o; w.piv.set_meta("moitie", true)
		w.on = false
	for n: String in c.parts:
		var q: Dictionary = c.parts[n]; var m: MeshInstance3D = q.node; if not m.visible: continue
		var a: float = q.c.z - q.size.z * 0.5; var e: float = q.c.z + q.size.z * 0.5
		if q.get("fixe", false): a = q.c.z; e = q.c.z # piece rigide : elle suit la moitie ou elle est montee
		if e < z - 0.10 or (q.get("fixe", false) and e < z): continue
		var k := MeshInstance3D.new(); k.mesh = m.mesh; k.layers = 2; k.transform = Transform3D(m.transform.basis, m.transform.origin - o)
		for j in k.mesh.get_surface_count(): k.set_surface_override_material(j, m.get_surface_override_material(j))
		b.add_child(k); if not q.get("fixe", false): k.set_instance_shader_parameter("coupe", Vector2(z, 1.0))
		if a > z + 0.10 or q.get("fixe", false): m.visible = false; q.on = false
		else: m.set_instance_shader_parameter("coupe", Vector2(z, -1.0))
	for q in c.coques: if is_instance_valid(q[0]): q[0].queue_free()
	c.coques = []; var av: float = -i.y[1]
	for q in [[Vector3(i.hw * 1.7, i.zs - i.zb, z - av), Vector3(0, (i.zs + i.zb) * 0.5, (z + av) * 0.5)], [Vector3(i.cab[4] * 1.4, (i.cab[6] - i.zs) * 0.8, maxf(0.3, z + i.cab[2])), Vector3(0, i.zs + (i.cab[6] - i.zs) * 0.4, z - maxf(0.3, z + i.cab[2]) * 0.5)]]:
		var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = q[0]; s.shape = bx; s.position = q[1]; c.add_child(s)
	c.center_of_mass = Vector3(0, 0.45, (z + av) * 0.5); c.mass *= 0.55; c.inertia = Vector3(c.mass * 0.8, c.mass * 0.9, c.mass * 0.5)
	var B := X.basis; b.linear_velocity = v + B.z * 3.4 + Vector3.UP * 3.2; b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-2.5, 2.5), randf_range(-1, 1)); c.linear_velocity = v - B.z * 3.0 + Vector3.UP * 2.6; c.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-2.0, 2.0), randf_range(-1.2, 1.2)); b.reset_physics_interpolation()
	var P := X * Vector3(0, i.zs * 0.7, z); c.fx.sparks(P, v * 0.5 + Vector3.UP * 3.0, 90); c.fx.dark(P, v * 0.4 + Vector3.UP, 5); G.play("arrache", P, 7.0); c.moitie = b

# ------------------------------------------------------------------ affichage de l'etat, vu de dessus
static func teinte(u: float) -> Color: ## 0 neuf : vert ; 100 mort : rouge sombre
	return Color(0.16, 0.85, 0.28).lerp(Color(1.0, 0.82, 0.10), clampf(u / 45.0, 0.0, 1.0)) if u < 45.0 else (Color(1.0, 0.82, 0.10).lerp(Color(1.0, 0.10, 0.04), clampf((u - 45.0) / 40.0, 0.0, 1.0)) if u < 85.0 else Color(1.0, 0.10, 0.04).lerp(Color(0.30, 0.02, 0.02), clampf((u - 85.0) / 15.0, 0.0, 1.0)))

static func dessine(ci: CanvasItem, car: Car, o: Vector2, h: float, t: float) -> void:
	var k: RefCounted = car.casse; if k == null: return
	var L: float = car.half.z; var e := h / (L * 2.0 + 0.6); var hw: float = car.half.x * e; var u: Dictionary = k.us; var z0: float = -L * e; var z1: float = L * e; var li := maxf(1.5, h * 0.012)
	var cl := func(n: String) -> Color:
		if car.wrecked: return Color(0.36, 0.05, 0.04)
		return teinte(u[n]) if u[n] < 85.0 or fmod(t, 0.5) < 0.3 else Color(1, 1, 1)
	var av: float = k.pli(Vector3(0, car.info.zs * 0.7, -L)).z * e; var ar: float = k.pli(Vector3(0, car.info.zs * 0.7, L)).z * e
	var bord := PackedVector2Array([Vector2(-hw * 0.78, z0 + av), Vector2(hw * 0.78, z0 + av), Vector2(hw, z0 * 0.72 + av * 0.5), Vector2(hw * 0.94, 0), Vector2(hw, z1 * 0.72 + ar * 0.5), Vector2(hw * 0.80, z1 + ar), Vector2(-hw * 0.80, z1 + ar), Vector2(-hw, z1 * 0.72 + ar * 0.5), Vector2(-hw * 0.94, 0), Vector2(-hw, z0 * 0.72 + av * 0.5)])
	for i in bord.size(): bord[i] += o
	var ch: Color = cl.call("chassis"); ci.draw_colored_polygon(bord, Color(ch.r * 0.22, ch.g * 0.22, ch.b * 0.22, 0.85)); bord.append(bord[0]); ci.draw_polyline(bord, ch, li * 1.6, true)
	for w in car.wheels:
		var p := o + Vector2(w.rest.x, w.rest.z) * e; var z := Vector2(h * 0.085, h * 0.19); var r := Rect2(p - z * 0.5, z)
		if not w.on: ci.draw_rect(r, Color(0.05, 0.02, 0.02, 0.8)); ci.draw_line(r.position, r.end, Color(1, 0.12, 0.05), li * 1.3, true); ci.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color(1, 0.12, 0.05), li * 1.3, true); continue
		ci.draw_rect(r, teinte(w.us) if not car.wrecked else Color(0.36, 0.05, 0.04)); if w.creve: ci.draw_rect(Rect2(r.position + Vector2(0, z.y * 0.42), Vector2(z.x, z.y * 0.16)), Color(0.02, 0.01, 0.01))
		var f := Vector2(h * 0.030, h * 0.10); ci.draw_rect(Rect2(p + Vector2(-signf(w.rest.x) * (z.x * 0.5 + f.x) - f.x * 0.5, -f.y * 0.5), f), cl.call("freins"))
	var mo := Rect2(o + Vector2(-hw * 0.50, z0 * 0.86 + av), Vector2(hw, h * 0.21)); ci.draw_rect(mo, cl.call("moteur")); for i in 4: ci.draw_line(mo.position + Vector2(hw * (0.14 + 0.24 * i), h * 0.03), mo.position + Vector2(hw * (0.14 + 0.24 * i), h * 0.18), Color(0.03, 0.01, 0.02, 0.8), li * 1.4)
	var di := o + Vector2(0, z0 * 0.30); ci.draw_arc(di, h * 0.060, 0, TAU, 24, cl.call("direction"), li * 2.0, true); ci.draw_line(di - Vector2(h * 0.05, 0), di + Vector2(h * 0.05, 0), cl.call("direction"), li * 1.4, true)
	ci.draw_rect(Rect2(o + Vector2(-h * 0.040, z0 * 0.30 + h * 0.10), Vector2(h * 0.080, h * 0.17)), cl.call("boite")); ci.draw_rect(Rect2(o + Vector2(-h * 0.014, z0 * 0.30 + h * 0.27), Vector2(h * 0.028, z1 * 0.42)), cl.call("boite"))
