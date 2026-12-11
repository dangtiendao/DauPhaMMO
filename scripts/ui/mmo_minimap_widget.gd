class_name MmoMinimapWidget
extends Control
## Tiểu Bản Đồ Thời Gian Thực MMO (Sprint 2.5):
## - Hiển thị khung Zone theo loại vùng (An Toàn / Tranh Đoạt / Tự Do PK / Bí Cảnh), Cổng Không Gian,
##   Ma Thạch Bi, Đấu Giả khác (chấm xanh lam), Quái (chấm đỏ), World Boss (kim cương tím-vàng nhấp nháy)
##   và Mũi Tên hướng nhìn của bản thân (vàng kim)!

signal minimap_clicked()
signal minimap_world_map_requested()

const MINIMAP_PAD: float = 6.0
const CLICK_PING_DURATION: float = 0.9

var pulse_t: float = 0.0
var _redraw_accum: float = 0.0
var _click_ping_pos: Vector2 = Vector2.ZERO
var _click_ping_timer: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(216, 126)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Chuột trái: Di chuyển tới điểm · Chuột phải: Mở Bản Đồ [M]\n▲ Bạn · ● NPC · ● Đấu Giả · ● Quái · ◆ Boss · Đường Nét Đứt: Dẫn Đường Nhiệm Vụ"


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		minimap_world_map_requested.emit()
		minimap_clicked.emit()
		accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.double_click:
			MmoUiStyle.play_ui_sfx("ui_click", 0.04)
			minimap_world_map_requested.emit()
			minimap_clicked.emit()
			accept_event()
			return
		_handle_left_click_move(mb.position)
		accept_event()


func _handle_left_click_move(local_pos: Vector2) -> void:
	var worlds: Array[Node] = get_tree().get_nodes_in_group("mmo_world_stage")
	if worlds.is_empty() or not worlds[0].has_method("get_minimap_snapshot"):
		return
	var world_stage: Node = worlds[0]
	var snap: Dictionary = world_stage.get_minimap_snapshot()
	var m_size: Vector2 = snap.get("map_size", Vector2(2560.0, 1600.0))
	var pad: float = MINIMAP_PAD
	var inner_w: float = size.x - pad * 2.0
	var inner_h: float = size.y - pad * 2.0
	if m_size.x <= 1.0 or m_size.y <= 1.0 or inner_w <= 1.0 or inner_h <= 1.0:
		return
	var sx: float = inner_w / m_size.x
	var sy: float = inner_h / m_size.y
	var raw_world: Vector2 = (local_pos - Vector2(pad, pad)) / Vector2(sx, sy)
	var world_pt := Vector2(
		clampf(raw_world.x, 64.0, maxf(64.0, m_size.x - 64.0)),
		clampf(raw_world.y, 64.0, maxf(64.0, m_size.y - 64.0))
	)
	var pnodes_raw: Variant = world_stage.get("player_nodes")
	if pnodes_raw is Dictionary:
		var local_pl_v: Variant = (pnodes_raw as Dictionary).get(NetworkManager.local_peer_id, null)
		if local_pl_v is Node and is_instance_valid(local_pl_v):
			var local_pl: Node = local_pl_v as Node
			if local_pl.has_method("set_click_move_target"):
				local_pl.call("set_click_move_target", world_pt)
	_click_ping_pos = Vector2(
		clampf(local_pos.x, pad, pad + inner_w),
		clampf(local_pos.y, pad, pad + inner_h)
	)
	_click_ping_timer = CLICK_PING_DURATION
	MmoUiStyle.play_ui_sfx("ui_click", 0.05)
	queue_redraw()


func _process(delta: float) -> void:
	pulse_t += delta
	if _click_ping_timer > 0.0:
		_click_ping_timer = maxf(0.0, _click_ping_timer - delta)
		queue_redraw()
		return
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

	var pad: float = MINIMAP_PAD
	var inner_w: float = w - pad * 2.0
	var inner_h: float = h - pad * 2.0
	if inner_w <= 1.0 or inner_h <= 1.0:
		return
	var sx: float = inner_w / m_size.x
	var sy: float = inner_h / m_size.y

	var ztype: String = str(snap.get("zone_type", "safe"))
	var base_tile_p: String = str(snap.get("base_tile", ""))
	var base_tile_tex: Texture2D = MmoUiStyle.get_tex(base_tile_p) if base_tile_p != "" else null
	var base_c: Color = Color(0.14, 0.20, 0.26, 0.88)
	if ztype == "contest":
		base_c = Color(0.11, 0.22, 0.16, 0.88)
	elif ztype == "free_pk":
		base_c = Color(0.24, 0.10, 0.14, 0.90)
	if bool(snap.get("is_memory", false)):
		base_c = Color(0.18, 0.13, 0.26, 0.90)
	var inner_rc := Rect2(pad, pad, inner_w, inner_h)
	var full_bg_p: String = str(snap.get("full_map_bg", ""))
	var has_full_bg: bool = bool(snap.get("has_full_map_bg", false)) and full_bg_p != ""
	var full_bg_tex: Texture2D = MmoUiStyle.get_tex(full_bg_p) if has_full_bg else null
	if full_bg_tex != null:
		draw_texture_rect(full_bg_tex, inner_rc, false, Color(0.95, 0.97, 1.0, 0.98))
	elif base_tile_tex != null:
		draw_rect(inner_rc, Color(0.08, 0.12, 0.16, 1.0), true)
		draw_texture_rect(base_tile_tex, inner_rc, true, Color(0.86, 0.90, 0.95, 0.96))
		draw_rect(inner_rc, Color(base_c.r, base_c.g, base_c.b, 0.12), true)
	else:
		draw_rect(inner_rc, base_c.lightened(0.28), true)

	if full_bg_tex == null:
		# Khu vực phụ / Lôi đài / Lối đi đá (vẽ tile thật nếu có)
		for s in snap.get("sub_zones", []):
			var rc: Rect2 = s.get("rect", Rect2())
			var s_rc := Rect2(pad + rc.position.x * sx, pad + rc.position.y * sy, rc.size.x * sx, rc.size.y * sy)
			var is_arena: bool = bool(s.get("arena_circle", false))
			var st_p: String = str(s.get("tile", ""))
			var st_tex: Texture2D = MmoUiStyle.get_tex(st_p) if st_p != "" else null
			if st_tex != null:
				draw_texture_rect(st_tex, s_rc, true, Color(0.90, 0.92, 0.96, 0.84))
			else:
				var zc: Color = Color(0.46, 0.30, 0.52, 0.58) if is_arena else Color(0.34, 0.39, 0.46, 0.50)
				draw_rect(s_rc, zc, true)
			if is_arena:
				var ar_c: Vector2 = s_rc.get_center()
				var ar_r: float = minf(s_rc.size.x, s_rc.size.y) * 0.40
				draw_arc(ar_c, ar_r, 0.0, TAU, 24, Color(0.98, 0.84, 0.42, 0.62), 1.4)

		# Lối mòn nối điểm hồi sinh <-> NPC <-> cầu <-> cổng
		for seg_v in snap.get("path_anchors", []):
			if not (seg_v is Array):
				continue
			var seg_arr: Array = seg_v as Array
			if seg_arr.size() < 2:
				continue
			var pts := PackedVector2Array()
			for pt_v in seg_arr:
				if pt_v is Vector2:
					var pv: Vector2 = pt_v as Vector2
					pts.append(Vector2(pad + pv.x * sx, pad + pv.y * sy))
			if pts.size() >= 2:
				draw_polyline(pts, Color(0.88, 0.78, 0.58, 0.58), 2.4, true)

		# Sông ngòi / Dung nham / Đầm độc (không thể đi qua trừ qua cầu)
		for wz in snap.get("water_zones", []):
			if not (wz is Dictionary):
				continue
			var wrc: Rect2 = wz.get("rect", Rect2())
			var mw_rc := Rect2(pad + wrc.position.x * sx, pad + wrc.position.y * sy, maxf(2.0, wrc.size.x * sx), maxf(2.0, wrc.size.y * sy))
			var w_type: String = str(wz.get("water_type", "river"))
			var wc := Color(0.10, 0.44, 0.56, 0.88)
			if w_type == "lava":
				wc = Color(0.78, 0.24, 0.08, 0.90)
			elif w_type == "poison":
				wc = Color(0.24, 0.58, 0.26, 0.86)
			elif w_type == "void":
				wc = Color(0.32, 0.20, 0.58, 0.88)
			draw_rect(mw_rc, wc, true)
			draw_rect(mw_rc, Color(0.03, 0.06, 0.10, 0.65), false, 1.0)

		# Cầu bắc qua sông
		for bg in snap.get("bridges", []):
			if not (bg is Dictionary):
				continue
			var brc: Rect2 = bg.get("rect", Rect2())
			var mb_rc := Rect2(pad + brc.position.x * sx, pad + brc.position.y * sy, maxf(3.0, brc.size.x * sx), maxf(3.0, brc.size.y * sy))
			var b_style: String = str(bg.get("style", "wood"))
			var bc := Color(0.64, 0.48, 0.28, 0.96) if b_style == "wood" else Color(0.66, 0.70, 0.76, 0.96)
			draw_rect(mb_rc, bc, true)
			draw_rect(mb_rc, Color(0.18, 0.14, 0.08, 0.92), false, 1.0)

		# Chướng ngại vật địa hình: Thành trì / Núi / Rừng đa ô (1x1..5x6) & blocked_rects
		for st_v in snap.get("structures", []):
			if not (st_v is Dictionary):
				continue
			var st_d: Dictionary = st_v as Dictionary
			var r_a: Array = st_d.get("rect", [])
			if r_a.size() < 4:
				continue
			var st_rc := Rect2(pad + float(r_a[0]) * sx, pad + float(r_a[1]) * sy, maxf(4.0, float(r_a[2]) * sx), maxf(4.0, float(r_a[3]) * sy))
			var sk: String = str(st_d.get("kind", "compound"))
			var scol := Color(0.22, 0.40, 0.26, 0.88) if sk == "deep_forest" else (Color(0.38, 0.34, 0.30, 0.88) if sk == "mountain_massif" else Color(0.54, 0.50, 0.46, 0.92))
			draw_rect(st_rc, scol, true)
			draw_rect(st_rc, Color(0.18, 0.16, 0.14, 0.90), false, 1.2)

		for br in snap.get("blocked_rects", []):
			if not (br is Dictionary):
				continue
			if bool((br as Dictionary).get("structure_owned", false)):
				continue
			var rrc: Rect2 = br.get("rect", Rect2())
			var mr_rc := Rect2(pad + rrc.position.x * sx, pad + rrc.position.y * sy, maxf(2.0, rrc.size.x * sx), maxf(2.0, rrc.size.y * sy))
			var bk_kind: String = str(br.get("kind", "cliff"))
			var r_col := Color(0.10, 0.28, 0.16, 0.88) if bk_kind == "bamboo_wall" else (Color(0.34, 0.38, 0.44, 0.90) if bk_kind == "wall" else Color(0.26, 0.22, 0.20, 0.88))
			draw_rect(mr_rc, r_col, true)
			draw_rect(mr_rc, Color(0.06, 0.08, 0.10, 0.85), false, 1.0)

		var wg_raw: Variant = snap.get("walk_grid", {})
		if wg_raw is Dictionary and not (wg_raw as Dictionary).is_empty():
			var wg_d: Dictionary = wg_raw as Dictionary
			var cols_m: int = int(wg_d.get("cols", 0))
			var rows_m: int = int(wg_d.get("rows", 0))
			var ts_m: float = float(wg_d.get("tile_size", 32.0))
			var bytes_m: PackedByteArray = wg_d.get("bytes", PackedByteArray()) as PackedByteArray
			if cols_m > 0 and rows_m > 0 and bytes_m.size() == cols_m * rows_m:
				var cw_px: float = maxf(1.5, ts_m * sx)
				var ch_px: float = maxf(1.5, ts_m * sy)
				for gy in range(rows_m):
					var row_off: int = gy * cols_m
					for gx in range(cols_m):
						var gv: int = bytes_m[row_off + gx]
						if gv == 1 or (gv >= 4 and gv <= 7):
							draw_rect(Rect2(pad + float(gx) * ts_m * sx, pad + float(gy) * ts_m * sy, cw_px, ch_px), Color(0.28, 0.24, 0.22, 0.72), true)
						elif gv == 2 or gv >= 8:
							draw_rect(Rect2(pad + float(gx) * ts_m * sx, pad + float(gy) * ts_m * sy, cw_px, ch_px), Color(0.12, 0.48, 0.66, 0.78), true)

	# Vignette 4 cạnh nhẹ giúp marker nổi bật mà vẫn sáng rõ
	for vi in range(4):
		var vt: float = float(vi + 1) * 4.5
		var va: float = 0.16 - float(vi) * 0.035
		var vc := Color(0.04, 0.06, 0.10, va)
		draw_rect(Rect2(pad, pad + vt - 4.5, inner_w, 4.5), vc, true)
		draw_rect(Rect2(pad, pad + inner_h - vt, inner_w, 4.5), vc, true)
		draw_rect(Rect2(pad + vt - 4.5, pad, 4.5, inner_h), vc, true)
		draw_rect(Rect2(pad + inner_w - vt, pad, 4.5, inner_h), vc, true)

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

	# Tính vị trí bản thân & Mũi Tên Dẫn Đường Nhiệm Vụ Chính (Auto-Path Guide)
	var lpos_raw: Variant = snap.get("local_pos", Vector2.ZERO)
	var lpos: Vector2 = (lpos_raw as Vector2) if (lpos_raw is Vector2) else Vector2.ZERO
	var facing_raw: Variant = snap.get("local_facing", Vector2.RIGHT)
	var facing: Vector2 = (facing_raw as Vector2) if (facing_raw is Vector2) else Vector2.RIGHT
	if facing.length() < 0.01:
		facing = Vector2.RIGHT
	facing = facing.normalized()
	var mp_hero := Vector2(
		clampf(pad + lpos.x * sx, pad, pad + inner_w),
		clampf(pad + lpos.y * sy, pad, pad + inner_h)
	)

	var has_qt: bool = bool(snap.get("has_quest_target", false))
	var mt: Vector2 = Vector2.ZERO
	var qt_col: Color = Color("#FFD166")
	var qt_dist: float = 0.0
	var qt_dir: Vector2 = Vector2.RIGHT
	if has_qt:
		var qt_raw: Variant = snap.get("quest_target_pos", Vector2.ZERO)
		if qt_raw is Vector2:
			var qt_pos: Vector2 = qt_raw as Vector2
			mt = Vector2(
				clampf(pad + qt_pos.x * sx, pad, pad + inner_w),
				clampf(pad + qt_pos.y * sy, pad, pad + inner_h)
			)
			var qt_kind: String = str(snap.get("quest_target_kind", ""))
			if qt_kind == "grind_mob":
				qt_col = Color("#80ED99")
			elif qt_kind == "portal":
				qt_col = Color("#70D6FF")
			else:
				qt_col = Color("#FFD166")
			var qt_vec: Vector2 = mt - mp_hero
			qt_dist = qt_vec.length()
			if qt_dist > 0.001:
				qt_dir = qt_vec / qt_dist
		else:
			has_qt = false

	if has_qt:
		# Đường nét đứt phát sáng động cuộn theo pulse_t từ mp_hero tới mt
		var start_d: float = minf(7.0, qt_dist * 0.25)
		var end_d: float = maxf(start_d, qt_dist - 5.5)
		if end_d - start_d > 1.0 and qt_dist > 0.001:
			var dash_len: float = 5.5
			var gap_len: float = 4.5
			var step_len: float = dash_len + gap_len
			var scroll: float = fposmod(pulse_t * 24.0, step_len)
			var glow_alpha: float = 0.28 + 0.14 * sin(pulse_t * 5.0)
			var glow_col := Color(qt_col.r, qt_col.g, qt_col.b, glow_alpha)
			var core_col := Color(qt_col.r, qt_col.g, qt_col.b, 0.92)
			var cur_d: float = start_d + scroll - step_len
			var seg_guard: int = 0
			while cur_d < end_d and seg_guard < 120:
				seg_guard += 1
				var seg_a: float = maxf(start_d, cur_d)
				var seg_b: float = minf(end_d, cur_d + dash_len)
				if seg_b - seg_a >= 0.8:
					var p1: Vector2 = mp_hero + qt_dir * seg_a
					var p2: Vector2 = mp_hero + qt_dir * seg_b
					draw_line(p1, p2, glow_col, 3.8, true)
					draw_line(p1, p2, core_col, 1.5, true)
				cur_d += step_len

		# Vòng ngắm mục tiêu nhấp nháy tại mt
		var p_wave: float = 0.5 + 0.5 * sin(pulse_t * 6.5)
		var outer_r: float = 6.2 + p_wave * 3.0
		var inner_r: float = 3.6 + (1.0 - p_wave) * 1.0
		draw_circle(mt, outer_r, Color(qt_col.r, qt_col.g, qt_col.b, 0.16 + 0.10 * p_wave))
		draw_arc(mt, outer_r, 0.0, TAU, 20, Color(qt_col.r, qt_col.g, qt_col.b, 0.94), 1.6, true)
		draw_arc(mt, inner_r, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.82), 1.0, true)
		var tick_in: float = outer_r - 1.4
		var tick_out: float = outer_r + 2.4
		for ang_i in range(4):
			var ang: float = float(ang_i) * (PI * 0.5)
			var tv := Vector2(cos(ang), sin(ang))
			draw_line(mt + tv * tick_in, mt + tv * tick_out, qt_col, 1.3, true)

	# Bản thân (Mũi tên vàng kim kèm bóng đổ tối tăng độ nổi trên nền tile)
	var perp := Vector2(-facing.y, facing.x)
	var arrow_pts := PackedVector2Array([
		mp_hero + facing * 6.8,
		mp_hero - facing * 4.0 + perp * 4.2,
		mp_hero - facing * 1.8,
		mp_hero - facing * 4.0 - perp * 4.2
	])
	var arrow_shadow := PackedVector2Array([
		arrow_pts[0] + Vector2(1.0, 1.2),
		arrow_pts[1] + Vector2(1.0, 1.2),
		arrow_pts[2] + Vector2(1.0, 1.2),
		arrow_pts[3] + Vector2(1.0, 1.2)
	])
	draw_colored_polygon(arrow_shadow, Color(0.02, 0.03, 0.06, 0.85))
	draw_colored_polygon(arrow_pts, Color("#FFD166"))
	draw_circle(mp_hero, 2.0, Color.WHITE)

	# Mũi tên chỉ hướng nhỏ cách mp_hero một đoạn ngắn chỉ thẳng về mt
	if has_qt and qt_dist > 14.0:
		var bob: float = sin(pulse_t * 7.5) * 1.4
		var arrow_dist: float = minf(12.5 + bob, qt_dist - 6.0)
		if arrow_dist > 7.5:
			var tip: Vector2 = mp_hero + qt_dir * (arrow_dist + 4.8)
			var arrow_base: Vector2 = mp_hero + qt_dir * arrow_dist
			var qt_perp := Vector2(-qt_dir.y, qt_dir.x)
			var guide_pts := PackedVector2Array([
				tip,
				arrow_base - qt_dir * 2.2 + qt_perp * 3.8,
				arrow_base,
				arrow_base - qt_dir * 2.2 - qt_perp * 3.8
			])
			draw_polyline(PackedVector2Array([guide_pts[0], guide_pts[1], guide_pts[2], guide_pts[3], guide_pts[0]]), Color(0.03, 0.04, 0.08, 0.85), 2.2, true)
			draw_colored_polygon(guide_pts, qt_col)

	# Gợn sóng xanh lam khi người chơi click di chuyển trên Tiểu Bản Đồ
	if _click_ping_timer > 0.0:
		var prog: float = 1.0 - clampf(_click_ping_timer / CLICK_PING_DURATION, 0.0, 1.0)
		var p_alpha: float = clampf(1.0 - prog, 0.0, 1.0)
		var r1: float = 3.0 + prog * 15.0
		draw_arc(_click_ping_pos, r1, 0.0, TAU, 20, Color(0.28, 0.92, 1.0, p_alpha * 0.95), 1.8, true)
		if prog > 0.18:
			var r2: float = 2.0 + (prog - 0.18) * 12.0
			draw_arc(_click_ping_pos, r2, 0.0, TAU, 16, Color(0.58, 0.96, 1.0, p_alpha * 0.55), 1.2, true)
		draw_circle(_click_ping_pos, 2.2, Color(0.85, 0.99, 1.0, p_alpha))

	# Ký hiệu La Bàn 4 Phương (B / N / Đ / T)
	var compass_font: Font = get_theme_default_font()
	if compass_font == null:
		compass_font = ThemeDB.fallback_font
	if compass_font != null:
		var c_sh := Color(0.02, 0.03, 0.06, 0.85)
		var c_fg := Color(0.95, 0.86, 0.56, 0.68)
		var compass_pts: Array = [
			["B", Vector2(w * 0.5 - 3.0, pad + 8.5)],
			["N", Vector2(w * 0.5 - 3.5, h - pad - 2.0)],
			["T", Vector2(pad + 2.5, h * 0.5 + 3.0)],
			["Đ", Vector2(w - pad - 8.5, h * 0.5 + 3.0)]
		]
		for cp in compass_pts:
			var ch_txt: String = str(cp[0])
			var ch_pos: Vector2 = cp[1] as Vector2
			draw_string(compass_font, ch_pos + Vector2(1.0, 1.0), ch_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, c_sh)
			draw_string(compass_font, ch_pos, ch_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, c_fg)

	# Tọa độ hiện tại [X, Y] gọn ở góc trái dưới + Khung viền kép cổ phong
	if compass_font != null:
		var coord_txt: String = "%d, %d" % [int(round(lpos.x)), int(round(lpos.y))]
		draw_rect(Rect2(pad + 2.0, h - pad - 15.0, 66.0, 13.0), Color(0.02, 0.03, 0.06, 0.72), true)
		draw_string(compass_font, Vector2(pad + 5.0, h - pad - 4.5), coord_txt, HORIZONTAL_ALIGNMENT_LEFT, 62.0, 9, Color("#CBD5E1"))

	var border_c: Color = Color("#FF4D6D") if ztype == "free_pk" else (Color("#FFD166") if ztype == "contest" else Color("#2EC4B6"))
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.06, 0.90), false, 3.0)
	draw_rect(Rect2(1.5, 1.5, w - 3.0, h - 3.0), border_c, false, 1.4)
	draw_rect(Rect2(pad - 1.0, pad - 1.0, inner_w + 2.0, inner_h + 2.0), Color(0.85, 0.68, 0.34, 0.28), false, 1.0)
	var gc := Color("#FFD166")
	for c_pt in [[Vector2(1.5, 1.5), Vector2(1, 0), Vector2(0, 1)], [Vector2(w - 1.5, 1.5), Vector2(-1, 0), Vector2(0, 1)], [Vector2(1.5, h - 1.5), Vector2(1, 0), Vector2(0, -1)], [Vector2(w - 1.5, h - 1.5), Vector2(-1, 0), Vector2(0, -1)]]:
		var o: Vector2 = c_pt[0]
		draw_line(o, o + (c_pt[1] as Vector2) * 9.0, gc, 2.0)
		draw_line(o, o + (c_pt[2] as Vector2) * 9.0, gc, 2.0)
