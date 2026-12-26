class_name Rig
extends Node3D
## Cameras PC (poursuite, capot, cockpit) et equipement VR (casque, mains, volant a saisir, ecrans).
var game: Game
var car: Car
var cam: Camera3D
var mode := 0
var trauma := 0.0
var show_t := 0.0
var pos := Vector3.ZERO
var look := Vector3.ZERO
var yaw := 0.0
var back := false
var origin: XROrigin3D
var xr_cam: XRCamera3D
var hands := {}
var xr: OpenXRInterface
var xr_ok := false
var tab_vp: SubViewport
var msg_vp: SubViewport
var menu_vp: SubViewport
var tab_q: MeshInstance3D
var msg_q: MeshInstance3D
var menu_q: MeshInstance3D
var vig: ShaderMaterial
var vig_k := 0.0
var grab := {}
var wheel_ang := 0.0
var grabbing := false
var gauge_vp: SubViewport
var _prev := {}
var recentre := 1.0
var roulis := 0.0 ## la camera tourne avec la voiture dans le tube antigravite

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; process_priority = 50
	cam = Camera3D.new(); cam.near = 0.06; cam.far = 700.0; cam.fov = 70.0; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam)
	if G.vr: _setup_vr()
	if not xr_ok: cam.current = true

func _setup_vr() -> void:
	xr = XRServer.find_interface("OpenXR")
	if xr and not xr.is_initialized(): xr.initialize()
	xr_ok = xr != null and xr.is_initialized()
	if not xr_ok: G.vr = false; G.sans_casque = true; return # repli sur l'ecran, signale dans le menu
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); get_viewport().use_xr = true
	var rate := xr.get_display_refresh_rate(); var rates: Array = xr.get_available_display_refresh_rates()
	if rates.size() > 0: rate = 72.0; for r in rates: if r <= 91.0 and r > rate: rate = r
	if rates.size() > 0: xr.set_display_refresh_rate(rate)
	if rate > 1.0: Engine.physics_ticks_per_second = int(round(rate))
	xr.render_target_size_multiplier = [0.75, 0.9, 1.05, 1.25][G.cfg.qualite]; get_viewport().vrs_mode = Viewport.VRS_XR; xr.vrs_strength = [1.6, 1.2, 0.8, 0.5][G.cfg.qualite]; xr.vrs_min_radius = 26.0
	origin = XROrigin3D.new(); origin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(origin); origin.current = true
	xr_cam = XRCamera3D.new(); xr_cam.near = 0.04; xr_cam.far = 700.0; origin.add_child(xr_cam); xr_cam.current = true
	var me: Mesh = G.model("res://assets/props/main.glb").main[0]
	for s in ["left_hand", "right_hand"]:
		var c := XRController3D.new(); c.tracker = s; c.pose = "grip"; origin.add_child(c); var h := MeshInstance3D.new(); h.mesh = me; h.layers = 2
		h.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)) if s == "right_hand" else Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)) * Basis().scaled(Vector3(-1, 1, 1)), Vector3(0.02 if s == "right_hand" else -0.02, 0.01, 0)); c.add_child(h); hands[s] = c; c.set_meta("mesh", h)
	var q := QuadMesh.new(); q.size = Vector2(1.6, 1.6); vig = ShaderMaterial.new(); vig.shader = G.shader("vignette"); vig.render_priority = 100; q.material = vig; var v := MeshInstance3D.new(); v.mesh = q; v.position.z = -0.45; v.layers = 2; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; xr_cam.add_child(v)

func screen(size: Vector2i, world_w: float, unshaded := true, transp := false) -> Array:
	var vp := SubViewport.new(); vp.size = size; vp.transparent_bg = transp; vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var q := QuadMesh.new(); q.size = Vector2(world_w, world_w * size.y / size.x); var m := StandardMaterial3D.new(); m.albedo_texture = vp.get_texture(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_PIXEL; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if transp: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true; q.material = m; var mi := MeshInstance3D.new(); mi.mesh = q; mi.layers = 2; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return [vp, mi]

func use_car(c: Car) -> void:
	car = c; _apply_mode(); trauma = 0.0; wheel_ang = 0.0; recentre = 0.6
	if gauge_vp: gauge_vp.queue_free()
	gauge_vp = SubViewport.new(); gauge_vp.size = Vector2i(512, 148); gauge_vp.disable_3d = true; gauge_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(gauge_vp); var g := Gauges.new(); g.car = c; g.size = Vector2(512, 148); gauge_vp.add_child(g)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = gauge_vp.get_texture(); m.albedo_color = Color(1.5, 1.5, 1.5)
	c.gauges.material_override = _quad_uv(c.gauges, m)
	var X := c.global_transform; pos = X * Vector3(0, 2.6, 7.0); look = X * Vector3(0, 1, -3); yaw = X.basis.get_euler().y
	if xr_ok and tab_q:
		tab_q.reparent(c, false); var cab: Array = c.info.cab; tab_q.transform = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.16, c.eye.y - 0.235, -cab[0] + 0.36))
		# annonces : dans le ciel juste au-dessus du bord du toit, ou a travers le pare-brise s'il est assez haut
		var el := atan2(cab[6] + 0.05 - c.eye.y, c.eye.z + cab[2]); el = 0.08 if el > 0.45 else el + 0.13
		msg_q.reparent(c, false); msg_q.transform = Transform3D(Basis(Vector3.RIGHT, el), Vector3(c.eye.x * 0.4, c.eye.y + sin(el) * 7.2, c.eye.z - cos(el) * 7.2))

func _quad_uv(mi: MeshInstance3D, m: StandardMaterial3D) -> Material:
	# le cadran n'a pas de coordonnees de texture : on lui en fabrique
	var q := QuadMesh.new(); q.size = Vector2(0.38, 0.11); mi.mesh = q; for i in mi.get_surface_override_material_count(): mi.set_surface_override_material(i, null)
	return m

func _apply_mode() -> void:
	if not car: return
	car.set_inside((mode == 2 or xr_ok) and game != null and game.player == car); yaw = car.global_basis.get_euler().y # au menu, la voiture est montree entiere
	if car.steering: car.steering.visible = true

func cycle() -> void: mode = (mode + 1) % 3; _apply_mode()
func shake(k: float) -> void: trauma = minf(1.0, trauma + k)
func haptic(a: float, d: float) -> void:
	for h in hands.values(): h.trigger_haptic_pulse("haptic", 0.0, a, d, 0.0)

func _process(dt: float) -> void:
	var rd := dt / maxf(0.05, Engine.time_scale); trauma = maxf(0.0, trauma - rd * 1.5)
	if not car or not is_instance_valid(car): return
	var X := car.get_global_transform_interpolated(); var v := car.linear_velocity; var sp := v.length(); roulis = lerp_angle(roulis, car.roulis, 1.0 - exp(-dt * 7.0)); if absf(roulis) < 0.0005: roulis = 0.0
	if xr_ok: _vr(dt, X, sp); return
	var k: float = trauma * trauma * (1.0 if G.cfg.secousses else 0.0); var t := Time.get_ticks_msec() * 0.001; var sh := Vector3(sin(t * 47.0), sin(t * 53.0 + 1.0), sin(t * 41.0 + 2.0)) * k
	if game and not game.running and not game.over and game.player == null: _showcase(dt, X); return
	if mode == 0:
		var R := Basis(car.roulis_axe, roulis) if roulis != 0.0 else Basis(); var Ri := R.transposed(); var U := R.y; var f := Ri * -X.basis.z; f.y = 0.0; var hv := Ri * v; hv.y = 0.0
		var want := atan2(-f.x, -f.z)
		if hv.length() > 6.0 and hv.normalized().dot(f.normalized()) > 0.0: want = lerp_angle(want, atan2(-hv.x, -hv.z), 0.45)
		yaw = lerp_angle(yaw, want, 1.0 - exp(-dt * 6.5)); var B := R * Basis(Vector3.UP, yaw + (PI if back else 0.0))
		var tall: float = car.info.cab[6]; var dist := 5.4 + car.half.z * 0.55 + sp * 0.022; var tgt := X.origin + U * (tall + 0.10); var want_p := tgt + B * Vector3(0, 1.05 + tall * 0.22, dist)
		var q := PhysicsRayQueryParameters3D.create(tgt, want_p, 1); var h := car.get_world_3d().direct_space_state.intersect_ray(q)
		if h: want_p = h.position + h.normal * 0.25
		if roulis == 0.0: want_p.y = maxf(want_p.y, car.world.height(want_p.x, want_p.z, want_p.y) + 0.5)
		pos = want_p; cam.position = pos + sh * 0.35; cam.look_at(tgt + B * Vector3(0, -0.12, -4.0) + sh * 0.2, U); cam.rotate_object_local(Vector3.BACK, sh.x * 0.04)
		cam.fov = lerpf(cam.fov, 68.0 + clampf(sp / 60.0, 0, 1) * 20.0 + (7.0 if car.nitro_on and car.gas > 0.1 else 0.0), 1.0 - exp(-dt * 4.0))
	else:
		var e := car.eye + Vector3(0, 0.02, -0.05) if mode == 2 else Vector3(0, car.info.cab[6] + 0.34, -car.info.cab[2] + 0.1)
		var B := X.basis * Basis(Vector3.UP, (PI if back else 0.0) + (car.steer * 0.16 if mode == 2 else 0.0)); cam.global_transform = Transform3D(B, X * e + X.basis * sh * 0.05).orthonormalized(); cam.rotate_object_local(Vector3.BACK, sh.x * 0.03)
		if mode == 1: cam.rotate_object_local(Vector3.RIGHT, -0.10)
		cam.fov = lerpf(cam.fov, 76.0 + clampf(sp / 60.0, 0, 1) * 16.0, 1.0 - exp(-dt * 4.0))

## au garage, la camera tourne jusqu'a la piece choisie : angle autour de la voiture, hauteur, recul
const VUES := {"avant": Vector3(4.18, 1.30, 5.9), "flancs": Vector3(3.35, 1.25, 5.7), "meca": Vector3(2.25, 1.95, 6.0), "toit": Vector3(3.85, 2.75, 6.0)}
var vise := ""
var _vue := Vector3(2.55, 1.55, 6.2)
var _dec := 1.25
func _showcase(dt: float, X: Transform3D) -> void:
	show_t += dt; var c: Vector3 = VUES[vise] + Vector3(sin(show_t * 0.5) * 0.10, 0, 0) if VUES.has(vise) else Vector3(2.55 + sin(show_t * 0.16) * 0.85, 1.55 + 0.35 * sin(show_t * 0.23), 6.2)
	c.z += maxf(0.0, car.half.z - 2.5) * 1.6 + maxf(0.0, car.info.cab[6] - 1.8) * 1.2 # les gros vehicules demandent du recul
	_vue = _vue.lerp(c, 1.0 - exp(-dt * 3.2)); var p := X.origin + Vector3(cos(_vue.x) * _vue.z, _vue.y, sin(_vue.x) * _vue.z).rotated(Vector3.UP, X.basis.get_euler().y); p.y = maxf(p.y, car.world.height(p.x, p.z) + 0.5)
	cam.position = p; cam.fov = 50.0; cam.look_at(X.origin + Vector3(0, 0.95, 0)); _dec = lerpf(_dec, {"avant": 2.05, "flancs": 1.55, "toit": 1.75}.get(vise, 1.25), 1.0 - exp(-dt * 3.2)); cam.translate_object_local(Vector3(-_dec, 0, 0)) if not G.vr else null # le menu occupe la gauche de l'ecran

# ------------------------------------------------------------------ VR
func btn(h: String, b: String) -> bool: return hands.has(h) and hands[h].is_button_pressed(b)
func pressed(h: String, b: String) -> bool:
	var k := h + b; var n := btn(h, b); var o: bool = _prev.get(k, false); _prev[k] = n; return n and not o

func _vr(dt: float, X: Transform3D, sp: float) -> void:
	var menu := game == null or game.player == null
	if menu:
		var c := X.origin + X.basis * Vector3(3.6, 0, -4.4); c.y = car.world.height(c.x, c.z) + 1.62; origin.global_transform = Transform3D(Basis.looking_at((X.origin - c) * Vector3(1, 0, 1)), c)
	else:
		var R := Basis(car.roulis_axe, roulis) if roulis != 0.0 else Basis(); var B := R.transposed() * X.basis.orthonormalized()
		if G.cfg.horizon: B = Basis(Vector3.UP, B.get_euler().y).slerp(B, lerpf(1.0, 0.25, smoothstep(0.2, 0.7, B.y.y))) # confort : la tete reste presque droite, la voiture penche autour
		origin.global_transform = Transform3D(R * B, X * car.eye)
	if menu_q:
		var O := origin.global_transform; menu_q.global_transform = O * (Transform3D(Basis(Vector3.UP, 0.26), Vector3(-0.62, 0.08, -2.25)) if menu else Transform3D(Basis(), Vector3(0.30, 0.02, -1.35)))
	xr_cam.cull_mask = 0xFFFFB if not menu and menu_q and menu_q.visible else 0xFFFFF # en pause la voiture s'efface : le pare-brise et le volant cacheraient le menu
	if recentre > 0.0: recentre -= dt; if recentre <= 0.0: XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, false)
	if pressed("right_hand", "primary_click"): recentre = 0.01
	var turn := absf(car.angular_velocity.y); var want := 0.0 if menu or not G.cfg.vignette else clampf(turn * 0.35 + (sp - 14.0) * 0.010 + minf(0.30, absf(roulis) * 0.5), 0.0, 0.75) + trauma * 0.2
	vig_k = lerpf(vig_k, want, 1.0 - exp(-dt * 5.0)); vig.set_shader_parameter("k", vig_k)
	_wheel(dt, menu)

func _wheel(dt: float, menu: bool) -> void:
	# saisir le volant avec la gachette laterale (grip), une ou deux mains
	grabbing = false; if menu or not car.steering: return
	var c := car.steering.global_position; var ax := car.global_basis * (Basis(Vector3.RIGHT, -0.38) * Vector3.BACK); var ux := car.global_basis.x; var uy := ax.cross(ux).normalized(); var d := 0.0; var n := 0
	for h in hands:
		var r: Vector3 = hands[h].global_position - c; var near: bool = r.length() < 0.36; var g: bool = btn(h, "grip_click") or hands[h].get_float("grip") > 0.55
		if g and (near or grab.has(h)):
			var a := atan2(r.dot(uy), r.dot(ux))
			if grab.has(h): d += wrapf(a - grab[h], -PI, PI); n += 1
			else: hands[h].trigger_haptic_pulse("haptic", 0.0, 0.4, 0.05, 0.0)
			grab[h] = a; grabbing = true
		else: grab.erase(h)
	if grabbing: wheel_ang = clampf(wheel_ang + d / maxi(1, n), -2.5, 2.5)
	else: wheel_ang = lerpf(wheel_ang, 0.0, 1.0 - exp(-dt * 6.0))

func vr_drive(c: Car) -> void:
	var L: XRController3D = hands.left_hand; var R: XRController3D = hands.right_hand
	c.gas = maxf(c.gas, R.get_float("trigger")); c.brake = maxf(c.brake, L.get_float("trigger")); var s := L.get_vector2("primary").x; if absf(s) < 0.12: s = 0.0
	if grabbing: c.steer_in = clampf(wheel_ang / 1.55, -1.0, 1.0)
	elif s != 0.0: c.steer_in = -s * absf(s) if absf(s) < 0.7 else -s
	c.hand = c.hand or btn("left_hand", "ax_button"); c.nitro_on = c.nitro_on or btn("right_hand", "ax_button")
