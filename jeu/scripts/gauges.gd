class_name Gauges
extends Control
## Cadrans du tableau de bord (vue cockpit et VR).
var car: Car
func _process(_d: float) -> void: queue_redraw()
func _dial(c: Vector2, r: float, f: float, col: Color, txt: String, sub: String) -> void:
	draw_arc(c, r, PI * 0.8, PI * 2.2, 40, Color(0.35, 0.28, 0.2), 3.0, true)
	for i in 11: var a := PI * 0.8 + PI * 1.4 * i / 10.0; var d := Vector2(cos(a), sin(a)); draw_line(c + d * r * 0.82, c + d * r, Color(1, 0.85, 0.6) if i < 8 else Color(1, 0.15, 0.1), 3.0, true)
	var a := PI * 0.8 + PI * 1.4 * clampf(f, 0, 1.05); var d := Vector2(cos(a), sin(a)); draw_line(c - d * 8, c + d * r * 0.86, col, 5.0, true); draw_circle(c, 7.0, col)
	draw_string(G.f_bold, c + Vector2(-60, r * 0.74), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, Color(1, 0.9, 0.7)); draw_string(G.f_ui, c + Vector2(-60, r * 0.74 + 16), sub, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.7, 0.55, 0.4))
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.008, 0.010)); if not is_instance_valid(car): return
	_dial(Vector2(110, 78), 66, absf(car.speed) / car.vmax / 1.15, Color(1, 0.25, 0.1), str(int(absf(car.speed) * 3.6)), "KM/H"); _dial(Vector2(402, 78), 66, car.rpm / 7000.0, Color(0.2, 0.9, 1.0), ("R" if car.speed < -1.0 else str(car.gear)), "TR/MIN")
	draw_string(G.f_bold, Vector2(196, 40), "TÔLE", HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(0.8, 0.65, 0.5)); draw_rect(Rect2(196, 48, 120, 14), Color(0.12, 0.08, 0.07)); draw_rect(Rect2(196, 48, 1.2 * car.health, 14), Color(1.0 - car.health * 0.008, 0.2 + car.health * 0.006, 0.15))
	draw_string(G.f_bold, Vector2(196, 92), "NITRO", HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(0.8, 0.65, 0.5)); draw_rect(Rect2(196, 100, 120, 14), Color(0.12, 0.08, 0.07)); draw_rect(Rect2(196, 100, 1.2 * (100.0 if car.free_nitro > 0 else car.nitro), 14), Color(0.15, 0.7, 1.0))
