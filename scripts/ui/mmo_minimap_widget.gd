class_name MmoMinimapWidget
extends Control
## Tiểu Bản Đồ Thời Gian Thực MMO (Sprint 2.5):
## - Hiển thị khung Zone theo loại vùng (An Toàn / Tranh Đoạt / Tự Do PK / Bí Cảnh), Cổng Không Gian,
##   Ma Thạch Bi, Đấu Giả khác (chấm xanh lam), Quái (chấm đỏ), World Boss (kim cương tím-vàng nhấp nháy)
##   và Mũi Tên hướng nhìn của bản thân (vàng kim)!

signal minimap_clicked()

var pulse_t: float = 0.0
var _redraw_accum: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(216, 126)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Vàng: Bạn · Lam: Đấu Giả khác · Đỏ: Quái · Tím: Boss · Vòng Xanh: Cổng (Nhấp mở Nhiệm Vụ [J])"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		minimap_clicked.emit()
		accept_event()


func _process(delta: float) -> void:
	pulse_t += delta
	_redraw_accum += delta
	if _redraw_accum >= 0.065:
		_redraw_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.05, 0.09, 0.94), true)

	var worlds: Array[Node] = get_tree().get_nodes_in_group("mmo_world_stage")
	if worlds.is_empty() or not worlds[0].has_method("get_minimap_snapshot"):
		return
	var snap: Dictionary = worlds[0].get_minimap_snapshot()
	var m_size: Vector2 = snap.get("map_size", Vector2(2560.0, 1600.0))
	if m_size.x <= 1.0 or m_size.y <= 1.0:
		return

	var pad: float = 6.0
	var inner_w: float = w - pad * 2.0
	var inner_h: float = h - pad * 2.0
	var sx: float = inner_w / m_size.x
	var sy: float = inner_h / m_size.y

	var ztype: String = str(snap.get("zone_type", "safe"))
	var base_c: Color = Color(0.14, 0.20, 0.26, 0.88)
	if ztype == "contest":
		base_c = Color(0.11, 0.22, 0.16, 0.88)
	elif ztype == "free_pk":
		base_c = Color(0.24, 0.10, 0.14, 0.90)
	if bool(snap.get("is_memory", false)):
		base_c = Color(0.18, 0.13, 0.26, 0.90)
	draw_rect(Rect2(pad, pad, inner_w, inner_h), base_c, true)

	# Khu vực phụ / Lôi đài
	for s in snap.get("sub_zones", []):
		var rc: Rect2 = s.get("rect", Rect2())
		var is_arena: bool = bool(s.get("arena_circle", false))
		var zc: Color = Color(0.36, 0.20, 0.42, 0.78) if is_arena else Color(0.24, 0.29, 0.36, 0.65)
		draw_rect(Rect2(pad + rc.position.x * sx, pad + rc.position.y * sy, rc.size.x * sx, rc.size.y * sy), zc, true)

	# Cổng chuyển vùng
	for pt in snap.get("portals", []):
		var pp: Vector2 = pt.get("pos", Vector2.ZERO)
		var mp := Vector2(pad + pp.x * sx, pad + pp.y * sy)
		var pc: Color = pt.get("color", Color("#38BDF8")) as Color
		var pr: float = 4.2 + sin(pulse_t * 4.5) * 0.9
		draw_arc(mp, pr, 0.0, TAU, 16, pc, 1.8)

	# Ma Thạch Bi / Biểu tượng cốt truyện
	if bool(snap.get("has_stele", false)):
		var sp: Vector2 = snap.get("stele_pos", Vector2.ZERO)
		var ms := Vector2(pad + sp.x * sx, pad + sp.y * sy)
		draw_rect(Rect2(ms.x - 3.5, ms.y - 3.5, 7.0, 7.0), Color("#FFD166"), true)
		draw_arc(ms, 6.2 + sin(pulse_t * 5.0) * 1.4, 0.0, TAU, 14, Color("#FFD166"), 1.3)

	# Nhân Vật NPC (chấm xanh lục + vòng vàng kim nhấp nháy nếu đang giữ Nhiệm Vụ Chính!)
	for n in snap.get("npcs", []):
		var np_pos: Vector2 = n.get("pos", Vector2.ZERO)
		var mn := Vector2(pad + np_pos.x * sx, pad + np_pos.y * sy)
		draw_circle(mn, 3.3, Color("#80ED99"))
		if bool(n.get("has_main_marker", false)):
			var pr_n: float = 5.0 + sin(pulse_t * 6.0) * 1.6
			draw_arc(mn, pr_n, 0.0, TAU, 14, Color("#FFD166"), 1.8)

	# Quái & World Boss
	for en in snap.get("enemies", []):
		var ep: Vector2 = en.get("pos", Vector2.ZERO)
		var me := Vector2(pad + ep.x * sx, pad + ep.y * sy)
		if bool(en.get("is_boss", false)):
			var s_b: float = 5.5 + sin(pulse_t * 6.0) * 0.8
			var pts := PackedVector2Array([me + Vector2(0, -s_b), me + Vector2(s_b, 0), me + Vector2(0, s_b), me + Vector2(-s_b, 0)])
			draw_colored_polygon(pts, Color("#C77DFF"))
			draw_arc(me, s_b + 2.0, 0.0, TAU, 12, Color("#FFD166"), 1.2)
		else:
			draw_circle(me, 2.3, Color("#FF595E"))

	# Đấu Giả khác trong cùng Zone
	for rp in snap.get("remote_players", []):
		var rpos: Vector2 = rp.get("pos", Vector2.ZERO)
		var mr := Vector2(pad + rpos.x * sx, pad + rpos.y * sy)
		draw_circle(mr, 3.2, Color("#4CC9F0"))
		draw_arc(mr, 4.4, 0.0, TAU, 12, Color(1.0, 1.0, 1.0, 0.65), 1.0)

	# Bản thân (Mũi tên vàng kim)
	var lpos: Vector2 = snap.get("local_pos", Vector2.ZERO)
	var facing: Vector2 = snap.get("local_facing", Vector2.RIGHT)
	if facing.length() < 0.01:
		facing = Vector2.RIGHT
	facing = facing.normalized()
	var mp_hero := Vector2(pad + lpos.x * sx, pad + lpos.y * sy)
	var perp := Vector2(-facing.y, facing.x)
	var arrow_pts := PackedVector2Array([
		mp_hero + facing * 6.8,
		mp_hero - facing * 4.0 + perp * 4.2,
		mp_hero - facing * 1.8,
		mp_hero - facing * 4.0 - perp * 4.2
	])
	draw_colored_polygon(arrow_pts, Color("#FFD166"))
	draw_circle(mp_hero, 2.0, Color.WHITE)

	# Khung viền cổ phong + 4 góc vàng kim
	var border_c: Color = Color("#FF4D6D") if ztype == "free_pk" else (Color("#FFD166") if ztype == "contest" else Color("#2EC4B6"))
	draw_rect(Rect2(0, 0, w, h), border_c, false, 1.6)
	var gc := Color("#FFD166")
	for c_pt in [[Vector2(1, 1), Vector2(1, 0), Vector2(0, 1)], [Vector2(w - 1, 1), Vector2(-1, 0), Vector2(0, 1)], [Vector2(1, h - 1), Vector2(1, 0), Vector2(0, -1)], [Vector2(w - 1, h - 1), Vector2(-1, 0), Vector2(0, -1)]]:
		var o: Vector2 = c_pt[0]
		draw_line(o, o + (c_pt[1] as Vector2) * 8.0, gc, 2.0)
		draw_line(o, o + (c_pt[2] as Vector2) * 8.0, gc, 2.0)
