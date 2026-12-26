extends Node
## Essai automatique : BoucherieForaine.exe -- --essai=60
## Le jeu joue tout seul une course, mesure la fluidite sur la vraie carte graphique, range des captures, ecrit essai.txt a cote du .exe, puis se ferme.
## Aucune sauvegarde n'est touchee (voir G.save).
const COMPILS := [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]
var main: Node
var g: Game
var _l := PackedStringArray() ## lignes du rapport
var _ms := PackedFloat32Array() ## duree reelle de chaque image
var _gpu := 0.0
var _gpu_max := 0.0
var _cpu := 0.0
var _avant := 0
var _saut := 3 ## images a ne pas compter (juste apres une capture)
var _mesure := false
var _lents := PackedStringArray()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; main = get_parent(); seed(4)
	var ec := DisplayServer.window_get_current_screen(); var s := DisplayServer.screen_get_size(ec); var w := DisplayServer.window_get_size()
	_dit("BOUCHERIE FORAINE %s, %s, essai automatique du %s" % [G.VERSION, G.circuit().nom, Time.get_datetime_string_from_system(false, true)])
	_dit("%s | pilote %s | %s | %s, %d coeurs | ecran %d x %d a %.0f Hz | fenetre %d x %d | mises a jour : %s" % [RenderingServer.get_video_adapter_name(), " ".join(OS.get_video_adapter_driver_info()), RenderingServer.get_video_adapter_api_version(), OS.get_processor_name(), OS.get_processor_count(), s.x, s.y, DisplayServer.screen_get_refresh_rate(ec), w.x, w.y, ", ".join(Maj.faites) if Maj.faites else "aucune"])
	_dit("jeu pret %.1f s apres son lancement" % (Time.get_ticks_msec() / 1000.0))
	var d := clampf(float(G.demo.essai), 5.0, 600.0)
	await _phase("menu", 3.0); await _photo("menu")
	G.cfg.qualite = clampi(int(G.demo.get("q", "3")), 0, 3); main.world.apply_quality(); _dit("qualite %d" % G.cfg.qualite)
	main._play(); g = main.game; main.auto_drive = true; Ai.init(g.player, 0.0, 0.9)
	await _phase("depart", 2.0); await _photo("depart")
	while not g.running: await get_tree().process_frame
	var k := 0; var fin := Time.get_ticks_msec() + int(d * 1000.0)
	while Time.get_ticks_msec() < fin and not g.over: k += 1; await _phase("course %d" % k, minf(5.0, d)); if k % 3 == 1: await _photo("course_%d" % k)
	_vue(0); _groupe(); await _phase("carnage", 1.2); await _photo("carnage_1"); await _phase("carnage", 1.0); await _photo("carnage_2")
	_vue(2); await _phase("vue interieure", 5.0); await _photo("interieur")
	_vue(0)
	for q in [3, 2, 1, 0]: G.cfg.qualite = q; main.world.apply_quality(); await _phase("qualite %d" % q, 5.0); await _photo("qualite_%d" % q)
	_dit("fin : %d passants fauches, %d credits, tole %.0f" % [g.kills, g.credits, g.player.health]); get_tree().quit()

func _vue(m: int) -> void: main.rig.mode = m; main.rig._apply_mode()

func _dit(t: String) -> void:
	print(t); _l.append(t); var f := FileAccess.open(G.dossier().path_join("essai.txt"), FileAccess.WRITE); if f: f.store_string("\r\n".join(_l) + "\r\n")

func _compils() -> int:
	var n := 0
	for c: int in COMPILS: n += RenderingServer.get_rendering_info(c)
	return n

func _phase(nom: String, duree: float) -> void:
	_ms.clear(); _lents.clear(); _gpu = 0.0; _gpu_max = 0.0; _cpu = 0.0; _avant = 0; _mesure = true; var c0 := _compils(); var fin := Time.get_ticks_msec() + int(duree * 1000.0)
	while Time.get_ticks_msec() < fin: await get_tree().process_frame
	_mesure = false; var n := _ms.size(); if n < 2: _dit("%s : une seule image en %.0f s" % [nom, duree]); return
	var tot := 0.0; for v in _ms: tot += v
	_ms.sort(); var p := g.player.global_position if g and g.player else Vector3.ZERO; var vp := get_viewport()
	_dit("%-15s images/s %4.0f, 1 %% les plus lentes %4.0f, pire %3.0f ms | carte %.1f ms (max %.1f) | rendu processeur %.1f ms, physique %.1f ms, scripts %.1f ms | finesse %.2f | appels %d, objets %d, %d Mo | nuanceurs +%d | %s v %.0f km/h%s" % [nom, n * 1000.0 / tot, 1000.0 / maxf(0.1, _ms[int(n * 0.99)]), _ms[n - 1], _gpu / n, _gpu_max, _cpu / n, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, vp.scaling_3d_scale, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), _compils() - c0, "(%.0f, %.0f)" % [p.x, p.z], absf(g.player.speed) * 3.6 if g and g.player else 0.0, " | a-coups : " + ", ".join(_lents) if _lents else ""])

func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec(); var ms := (t - _avant) / 1000.0; var neuf := _avant == 0; _avant = t
	if not _mesure or neuf: return
	if _saut > 0: _saut -= 1; return
	var id := get_viewport().get_viewport_rid(); var gp := RenderingServer.viewport_get_measured_render_time_gpu(id)
	_ms.append(ms); _gpu += gp; _gpu_max = maxf(_gpu_max, gp); _cpu += RenderingServer.viewport_get_measured_render_time_cpu(id) + RenderingServer.get_frame_setup_time_cpu()
	if ms > 40.0 and _lents.size() < 8: _lents.append("%.0f ms" % ms)

func _physics_process(dt: float) -> void:
	if not g or not g.running or get_tree().paused: return
	Ai.drive(g.player, dt, g); if g.player.ai.mode == "course" and randf() < 0.004: g.player.ai.t = 0.0 # chasse souvent la foule

func _photo(nom: String) -> void:
	if DisplayServer.get_name() == "headless" or main.rig.xr_ok: return
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var d := G.dossier().path_join("captures"); DirAccess.make_dir_recursive_absolute(d)
	if im: im.save_jpg(d.path_join("essai_%s.jpg" % nom), 0.93)
	_saut = 3

## un groupe de passants devant la voiture, pour voir le carnage
func _groupe() -> void:
	var cr: Crowd = main.crowd; var c := g.player; var f := -c.global_basis.z; f.y = 0.0; f = f.normalized(); var r := f.cross(Vector3.UP); var k := 0
	for i: int in cr.active:
		if k >= 34: break
		var p := c.global_position + f * (14.0 + k * 1.15) + r * randf_range(-1.9, 1.9)
		cr.px[i] = p.x; cr.pz[i] = p.z; cr.py[i] = main.world.height(p.x, p.z); cr.colle[i] = null; cr.alive[i] = 1; cr.st[i] = [1, 3, 5][k % 3]; cr.ang[i] = randf() * TAU; cr.spd[i] = 0.0; k += 1
