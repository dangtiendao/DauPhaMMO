class_name BossHazardVisual
extends Node2D
## Hiệu ứng vùng kỹ năng Boss thuần hiển thị phía Client (60-144 FPS).
## Sát thương thực tế được tính 100% trên Dedicated Server trong ZoneCombatSim.

var mode: String = "pillar"
var radius_px: float = 86.0
var telegraph_sec: float = 0.85
var active_sec: float = 0.45
var zone_color: Color = Color("#FF6B35")
var elapsed: float = 0.0


func configure(pos: Vector2, mode_str: String, rad: float, tele_s: float, act_s: float, col: Color) -> void:
	global_position = pos
	mode = mode_str
	radius_px = rad
	telegraph_sec = maxf(0.1, tele_s)
	active_sec = maxf(0.15, act_s)
	zone_color = col
	elapsed = 0.0
	z_index = 1
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= telegraph_sec + active_sec:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var c := zone_color
	if elapsed < telegraph_sec:
		var prog: float = clampf(elapsed / telegraph_sec, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius_px, Color(c.r, c.g, c.b, 0.12 + 0.14 * prog))
		draw_circle(Vector2.ZERO, radius_px * prog, Color(1.0, 0.28, 0.35, 0.22 + 0.20 * prog))
		draw_arc(Vector2.ZERO, radius_px, 0.0, TAU, 36, Color(1.0, 0.35, 0.40, 0.90), 2.8)
	else:
		var act_p: float = clampf((elapsed - telegraph_sec) / active_sec, 0.0, 1.0)
		var alpha: float = 1.0 - act_p
		if mode == "pillar":
			var beam_w: float = radius_px * (1.25 - 0.35 * act_p)
			draw_rect(Rect2(-beam_w * 0.5, -520.0, beam_w, 520.0), Color(c.r, c.g, c.b, 0.45 * alpha))
			draw_rect(Rect2(-beam_w * 0.24, -520.0, beam_w * 0.48, 520.0), Color(1.0, 0.98, 0.90, 0.72 * alpha))
			draw_circle(Vector2.ZERO, radius_px * (1.0 + 0.18 * act_p), Color(c.r, c.g, c.b, 0.52 * alpha))
			draw_arc(Vector2.ZERO, radius_px * (1.05 + 0.35 * act_p), 0.0, TAU, 36, Color(1.0, 0.96, 0.85, 0.90 * alpha), 4.0)
		else:
			draw_circle(Vector2.ZERO, radius_px, Color(c.r, c.g, c.b, 0.34 * alpha))
			for i in range(4):
				var ang: float = elapsed * 5.2 + float(i) * (TAU * 0.25)
				draw_arc(Vector2.ZERO, radius_px * (0.45 + 0.14 * float(i)), ang, ang + 1.4, 18, Color(1.0, 0.94, 0.82, 0.80 * alpha), 3.0)
