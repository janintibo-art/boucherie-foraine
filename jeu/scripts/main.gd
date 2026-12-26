extends Node3D
## Enchainement : chargement, menu avec voiture exposee, course, pause, retour.
const EVO := preload("res://scripts/evolutions.gd")
const TOURNEE := preload("res://scripts/tournee.gd")
static var auto := false
var world: World
var fx: Fx
var crowd: Crowd
var game: Game
var rig: Rig
var menu: Menu
var hud: Hud
var ui: CanvasLayer
var show_car: Car
var huds: Array = []
var ready_ := false
var _nav_t := 0.0
var _xp := {}
var auto_drive := false
var _res_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_tree().paused = false; Engine.time_scale = 1.0
	if G.demo.has("tournee"): G.course = int(G.demo.tournee); G.cfg.circuit = TOURNEE.course().circuit
	elif not auto: G.course = -1
	rig = Rig.new(); add_child(rig)
	ui = CanvasLayer.new(); add_child(ui); menu = Menu.new(); menu.load_k = 0.0; menu.load_t = G.circuit().charge[0]
	if rig.xr_ok:
		var a := rig.screen(Vector2i(1000, 1080), 1.35, true, true); a[0].add_child(menu); rig.menu_vp = a[0]; rig.menu_q = a[1]; a[1].position = Vector3(0, 1.5, -2)
		rig.menu_q.get_parent().remove_child(rig.menu_q); rig.origin.add_child(rig.menu_q)
	else: ui.add_child(menu)
	if G.course >= 0: menu.load_n = TOURNEE.course().nom
	menu.choose.connect(_choose); RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await get_tree().process_frame
	world = load("res://scripts/ville.gd").new() if G.cfg.circuit == 1 else World.new(); fx = Fx.new(); fx.world = world; world.fx = fx
	var holder := Node3D.new(); holder.name = "Jeu"; holder.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(holder); holder.add_child(world); holder.add_child(fx)
	await world.build(_progress)
	crowd = Crowd.new(); crowd.world = world; crowd.fx = fx; game = Game.new(); game.world = world; game.fx = fx; game.crowd = crowd; game.rig = rig; crowd.game = game; world.game = game; rig.game = game
	holder.add_child(crowd); holder.add_child(game)
	if rig.xr_ok:
		var b := rig.screen(Vector2i(900, 560), 0.40, true, false); rig.tab_vp = b[0]; rig.tab_q = b[1]; var c := rig.screen(Vector2i(1200, 420), 4.4, true, true); rig.msg_vp = c[0]; rig.msg_q = c[1]
		for q in [["tab", b[0]], ["msg", c[0]]]: var h := Hud.new(); h.role = q[0]; h.game = game; h.rig = rig; q[1].add_child(h); huds.append(h)
		b[1].visible = false; b[1].layers = 4; c[1].visible = false
	hud = Hud.new(); hud.game = game; hud.rig = rig; game.hud = hud; ui.add_child(hud); ui.move_child(hud, 0); hud.visible = not rig.xr_ok
	await _progress(0.95, G.circuit().charge[1])
	game.start_pos = world.track[world.track.size() - 12]; _showcase(); crowd.start(220, 150)
	await _progress(1.0, G.circuit().charge[2]); menu.load_k = -1.0; ready_ = true
	var mu := G.snd(world.musique, true); if G.music.stream != mu: G.music.stream = mu
	if not G.music.playing: G.music.play()
	if auto: auto = false; _play()
	if G.demo.has("essai"): add_child(load("res://scripts/essai.gd").new())

func _progress(k: float, t: String) -> void: menu.load_k = k; menu.load_t = t; await get_tree().process_frame; await get_tree().process_frame

func _showcase() -> void:
	var X := world.expo()
	if show_car: show_car.queue_free()
	game.cars = []; show_car = Car.new(); show_car.setup(menu.vehicule(), true, world, fx, null, menu.montage()); world.add_child(show_car); show_car.teleport(X); show_car.ghost = 0.0; show_car.locked = true; game.cars = [show_car]; rig.use_car(show_car)
	if show_car.mats.has("headlight"): show_car.mats.headlight.set_shader_parameter("emission_energy", 1.7) # sinon l'eclat des phares cache le pare-chocs
	var ec := 1.0 if G.cfg.circuit == 1 else 0.62 # eclairage d'exposition : les pieces du garage doivent se voir
	for q in [[Vector3(-2.6, 2.4, -3.0), Color(1.0, 0.86, 0.74), 4.0 * ec], [Vector3(-3.0, 1.6, 2.6), Color(0.45, 0.80, 1.0), 3.0 * ec]]: var l := OmniLight3D.new(); l.position = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.omni_range = 8.0; l.light_specular = 0.6; show_car.add_child(l)

## mesures.txt : une ligne toutes les 10 s de course (images par seconde, temps de calcul), pour regler le jeu sur la vraie machine
var _mes := PackedFloat32Array()
var _mes_l := PackedStringArray()
var _avant_us := 0 ## heure de l'image precedente : le dt du moteur est plafonne quand le jeu rame, la vraie duree se lit a l'horloge
var _mes_g := 0.0
var _mes_c := 0.0
func _mesure(ms: float) -> void:
	if not game or not game.player or not game.running or get_tree().paused: _mes.clear(); _mes_g = 0.0; _mes_c = 0.0; return
	var id := get_viewport().get_viewport_rid(); _mes.append(ms); _mes_g += RenderingServer.viewport_get_measured_render_time_gpu(id); _mes_c += RenderingServer.viewport_get_measured_render_time_cpu(id) + RenderingServer.get_frame_setup_time_cpu()
	var tot := 0.0; for v in _mes: tot += v
	if tot < 10000.0: return
	var n := _mes.size(); _mes.sort(); var vp := get_viewport(); var sz: Vector2 = Vector2(DisplayServer.window_get_size()) if not rig.xr_ok else rig.xr.get_render_target_size()
	if _mes_l.is_empty(): _mes_l.append("%s | %s | %s | %s | %s | %d coeurs | maj %s" % [G.VERSION, "VR " + rig.xr.get_name() if rig.xr_ok else "PC", RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), OS.get_processor_name(), OS.get_processor_count(), ",".join(Maj.faites)])
	_mes_l.append("%s  %d x %d  qualite %d  finesse 3D %.2f  images/s : moyenne %.0f, 1%% les plus lentes %.0f  carte graphique %.1f ms  rendu processeur %.1f ms  physique %.1f ms  appels %d" % [Time.get_time_string_from_system(), int(sz.x), int(sz.y), G.cfg.qualite, vp.scaling_3d_scale, n * 1000.0 / tot, 1000.0 / maxf(0.1, _mes[int(n * 0.99)]), _mes_g / n, _mes_c / n, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if _mes_l.size() > 200: _mes_l.remove_at(1)
	var f := FileAccess.open(G.dossier().path_join("mesures.txt"), FileAccess.WRITE); if f: f.store_string("\r\n".join(_mes_l) + "\r\n")
	_mes.clear(); _mes_g = 0.0; _mes_c = 0.0

## F12 : capture d'ecran rangee dans le dossier captures, a cote du jeu
func _capture() -> void:
	var d := G.dossier().path_join("captures"); DirAccess.make_dir_recursive_absolute(d); await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); if im: im.save_jpg(d.path_join("capture_%s.jpg" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "_")), 0.93)

## resolution adaptative : si la carte graphique ne suit pas, la 3D est calculee un peu plus petite ; elle remonte des que possible
func _process(dt: float) -> void:
	if ready_ and menu.visible: rig.vise = menu.visee()
	var top_us := Time.get_ticks_usec(); var reel := (top_us - _avant_us) / 1000000.0 if _avant_us else dt; _avant_us = top_us; _res_t += reel; if ready_: _mesure(reel * 1000.0)
	if _res_t < 1.0 or not ready_ or not (G.demo.is_empty() or G.demo.has("essai")): return
	_res_t = 0.0; var vp := get_viewport(); var ms := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()); var top: float = World.ECHELLE[G.cfg.qualite] if not rig.xr_ok else 1.0; var k := vp.scaling_3d_scale
	var budget := 1000.0 / 60.0 if not rig.xr_ok else 1000.0 / maxf(60.0, Engine.physics_ticks_per_second)
	if ms > budget * 0.88: k = maxf(0.5, k * clampf(sqrt(budget * 0.76 / ms), 0.75, 0.96))
	elif ms > 0.1 and ms < budget * 0.60: k = minf(top, k * 1.05)
	if absf(k - vp.scaling_3d_scale) > 0.012: vp.scaling_3d_scale = k

func _choose(a: String) -> void:
	if a.begins_with("course_"): G.course = a.to_int(); G.cfg.circuit = TOURNEE.course().circuit; G.save(); auto = true; get_tree().reload_current_scene(); return
	match a:
		"jouer": _play()
		"voiture", "apercu": _showcase()
		"circuit": get_tree().reload_current_scene()
		"reprendre": _pause(false)
		"replacer": _pause(false); if game.running: _reset()
		"recentrer": rig.recentre = 0.01
		"menu": _abandon(); _vers_menu(); get_tree().paused = false; get_tree().reload_current_scene()
		"quitter": G.save(); get_tree().quit()
		"qualite": world.apply_quality()

func _play() -> void:
	G.save(); menu.visible = false; if rig.menu_q: rig.menu_q.visible = false
	if show_car: show_car.queue_free(); show_car = null
	game.cars = []; game.start(G.CARS[G.cfg.voiture]); rig.use_car(game.player)
	if rig.xr_ok: rig.tab_q.visible = true; rig.msg_q.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if not rig.xr_ok else Input.MOUSE_MODE_VISIBLE

## course quittee avant la fin : la banque garde ce qui a ete gagne
func _abandon() -> void:
	if game and game.player and not game.over and game.earned > 0: G.cfg.banque += game.earned; G.cfg.pietons += game.kills; game.earned = 0
	G.save()

func _pause(on: bool) -> void:
	get_tree().paused = on; menu.visible = on; if rig.menu_q: rig.menu_q.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_HIDDEN
	if on: menu.open("pause")

func _notification(w: int) -> void: # fenetre quittee : on met en pause ; fenetre fermee : on enregistre
	if w == NOTIFICATION_WM_CLOSE_REQUEST and ready_: _abandon()
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and ready_ and G.demo.is_empty() and not rig.xr_ok and game.player and not game.over and not menu.visible: _pause(true)

func _vers_menu() -> void: Menu.arrivee = "tournee" if G.course >= 0 else ""
func _again() -> void: # une evolution a choisir, ou une course de championnat gagnee : on passe par le menu
	auto = G.cfg.choix.is_empty() and not (G.course >= 0 and game.result.win); if not auto: _vers_menu()
	get_tree().reload_current_scene()

func _input(e: InputEvent) -> void:
	if not ready_ or e.is_echo(): return
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_F12 and not rig.xr_ok: _capture(); return
	if menu.visible:
		var vp := get_viewport() # le menu peut recharger la scene : la demander avant
		if e.is_action_pressed("m_haut"): menu.nav(-1, 0)
		elif e.is_action_pressed("m_bas"): menu.nav(1, 0)
		elif e.is_action_pressed("m_gauche"): menu.nav(0, -1)
		elif e.is_action_pressed("m_droite"): menu.nav(0, 1)
		elif e.is_action_pressed("m_ok"): menu.ok(); vp.set_input_as_handled()
		elif e.is_action_pressed("m_retour") or e.is_action_pressed("pause"): menu.back(); vp.set_input_as_handled()
		return
	if not game.player: return
	if game.over:
		if game.result.t > 1.2:
			if e.is_action_pressed("m_ok"): _again()
			elif e.is_action_pressed("pause"): _vers_menu(); get_tree().reload_current_scene()
		return
	if e.is_action_pressed("pause"): _pause(true)
	elif e.is_action_pressed("camera") and not rig.xr_ok: rig.cycle()
	elif e.is_action_pressed("replacer") and game.running: _reset()
	elif e.is_action_pressed("klaxon"): _klaxon()

func _klaxon() -> void: if not game.running or not EVO.corne(game.player): G.play("klaxon", game.player.global_position, 4.0, 1.0, 0.3)
func _reset() -> void: game.credits = maxi(0, game.credits - 100); game.reset_car(game.player, false)

func _physics_process(dt: float) -> void:
	if not ready_: return
	if rig.xr_ok: _vr_buttons(dt)
	if get_tree().paused or not game.player or not game.running: return
	var p := game.player
	if auto_drive: return
	if Input.is_action_pressed("reparer") or rig.xr_ok and rig.btn("right_hand", "by_button"): game.repare(dt)
	p.gas = Input.get_action_strength("gaz"); p.brake = Input.get_action_strength("frein"); var s := Input.get_action_strength("gauche") - Input.get_action_strength("droite")
	p.steer_in = signf(s) * pow(absf(s), 1.5); p.hand = Input.is_action_pressed("frein_main"); p.nitro_on = Input.is_action_pressed("nitro"); rig.back = Input.is_action_pressed("arriere")
	if rig.xr_ok: rig.vr_drive(p)

func _vr_buttons(dt: float) -> void:
	var st := Vector2.ZERO; for h in rig.hands.values(): var v: Vector2 = h.get_vector2("primary"); if v.length() > st.length(): st = v
	_nav_t -= dt; if st.length() < 0.4: _nav_t = 0.0
	var a := rig.pressed("right_hand", "ax_button"); var b := rig.pressed("right_hand", "by_button"); var y := rig.pressed("left_hand", "by_button"); var m := rig.pressed("left_hand", "menu_button") or rig.pressed("right_hand", "menu_button"); var kl := rig.pressed("left_hand", "primary_click"); var tr := rig.pressed("right_hand", "trigger_click")
	if menu.visible:
		if st.length() > 0.6 and _nav_t <= 0.0: _nav_t = 0.28; if absf(st.y) > absf(st.x): menu.nav(-1 if st.y > 0 else 1, 0)
		else: menu.nav(0, 1 if st.x > 0 else -1)
		if a or tr: menu.ok()
		elif b or m: menu.back()
		return
	if not game.player: return
	if game.over:
		if game.result.t > 1.2: if a: _again()
		elif m: _vers_menu(); get_tree().reload_current_scene()
		return
	if m: _pause(true)
	elif y and game.running: _reset()
	elif kl: _klaxon()
