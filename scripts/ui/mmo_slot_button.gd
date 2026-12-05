class_name MmoSlotButton
extends Button
## Ô Kỹ Năng / Vật Phẩm / Hệ Thống Phong Cách MOBA Tiên Hiệp cho DauPhaMMO (Sprint 2.5):
## - Khung 9-slice Ngọc Bích – Hắc Kim (khung đặc biệt Hoa Sen Đỏ-Vàng cho [F] Tuyệt Kỹ).
## - Lớp phủ hồi chiêu quét dọc thời gian thực + Hiệu ứng Kim Quang Ready Flash khi vừa hồi xong.
## - Chấm Thông Báo (!) nhấp nháy ở góc phải trên + phát tín hiệu hover cho Tooltip nổi.

signal slot_hovered(info: Dictionary, anchor_global_pos: Vector2)
signal slot_unhovered()

var key_label_text: String = ""
var sub_badge_text: String = ""
var accent_color: Color = Color("#2EC4B6")
var is_locked: bool = false
var is_active_glow: bool = false
var is_low_resource: bool = false
var is_ultimate_slot: bool = false
var has_notify_badge: bool = false

var cd_remaining: float = 0.0
var cd_total: float = 1.0
var pulse_phase: float = 0.0
var ready_flash_timer: float = 0.0
var _was_on_cd: bool = false

var tooltip_data: Dictionary = {}

var icon_rect: TextureRect
var key_badge_lbl: Label
var level_badge_lbl: Label
var sub_badge_lbl: Label
var cd_center_lbl: Label
var skill_level_val: int = 0
var _cached_sub_col: Color = Color(-1, -1, -1, -1)
var _cached_cd_txt: String = ""
var _visual_initialized: bool = false
var _is_hovered: bool = false
var _slot_px: int = 56
var _touch_holding: bool = false
var _touch_hold_time: float = 0.0
var _touch_tooltip_shown: bool = false
const MOBILE_HOLD_TOOLTIP_SEC: float = 0.42


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	pressed.connect(_on_slot_pressed)


func configure_slot(key_txt: String, slot_px: int = 56, accent: Color = Color("#2EC4B6")) -> void:
	key_label_text = key_txt
	_slot_px = slot_px
	accent_color = accent
	is_ultimate_slot = (key_txt == "F")
	custom_minimum_size = Vector2(slot_px, slot_px)
	size = Vector2(slot_px, slot_px)
	_apply_frame_styles()

	if icon_rect == null:
		icon_rect = TextureRect.new()
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 5
		icon_rect.offset_top = 5
		icon_rect.offset_right = -5
		icon_rect.offset_bottom = -5
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon_rect)

	if key_badge_lbl == null:
		key_badge_lbl = Label.new()
		key_badge_lbl.position = Vector2(6, 4)
		key_badge_lbl.add_theme_font_size_override("font_size", 10 if slot_px >= 48 else 9)
		key_badge_lbl.add_theme_color_override("font_color", Color("#FFD166"))
		key_badge_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 1.0))
		key_badge_lbl.add_theme_constant_override("outline_size", 3)
		key_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(key_badge_lbl)
	key_badge_lbl.text = key_label_text

	if level_badge_lbl == null:
		level_badge_lbl = Label.new()
		level_badge_lbl.anchor_left = 0.0
		level_badge_lbl.anchor_right = 1.0
		level_badge_lbl.anchor_top = 0.0
		level_badge_lbl.anchor_bottom = 0.0
		level_badge_lbl.offset_left = 4
		level_badge_lbl.offset_right = -5
		level_badge_lbl.offset_top = 3
		level_badge_lbl.offset_bottom = 16
		level_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		level_badge_lbl.add_theme_font_size_override("font_size", 9)
		level_badge_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
		level_badge_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 1.0))
		level_badge_lbl.add_theme_constant_override("outline_size", 3)
		level_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level_badge_lbl.visible = false
		add_child(level_badge_lbl)

	if sub_badge_lbl == null:
		sub_badge_lbl = Label.new()
		sub_badge_lbl.anchor_left = 0.0
		sub_badge_lbl.anchor_right = 1.0
		sub_badge_lbl.anchor_top = 1.0
		sub_badge_lbl.anchor_bottom = 1.0
		sub_badge_lbl.offset_left = 4
		sub_badge_lbl.offset_right = -6
		sub_badge_lbl.offset_top = -17
		sub_badge_lbl.offset_bottom = -4
		sub_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sub_badge_lbl.add_theme_font_size_override("font_size", 10)
		sub_badge_lbl.add_theme_color_override("font_color", Color("#F8F9FA"))
		sub_badge_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 1.0))
		sub_badge_lbl.add_theme_constant_override("outline_size", 3)
		sub_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sub_badge_lbl)

	if cd_center_lbl == null:
		cd_center_lbl = Label.new()
		cd_center_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cd_center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_center_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_center_lbl.add_theme_font_size_override("font_size", 16 if slot_px >= 52 else 13)
		cd_center_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		cd_center_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 1.0))
		cd_center_lbl.add_theme_constant_override("outline_size", 4)
		cd_center_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd_center_lbl.visible = false
		add_child(cd_center_lbl)


func _apply_frame_styles() -> void:
	var variant: String = "moba_slot_ult" if (is_ultimate_slot and not is_locked) else "moba_slot"
	var tint_n: Color = Color(0.55, 0.58, 0.66, 0.90) if is_locked else Color.WHITE
	var tint_h: Color = Color(1.16, 1.12, 0.96, 1.0) if not is_locked else Color(0.70, 0.72, 0.78, 0.95)
	var tint_p: Color = Color(0.86, 1.15, 1.12, 1.0)
	var sb_n: StyleBox = MmoUiStyle.make_xianxia_panel_style(variant, 2, 2, tint_n)
	var sb_h: StyleBox = MmoUiStyle.make_xianxia_panel_style(variant, 2, 2, tint_h)
	var sb_p: StyleBox = MmoUiStyle.make_xianxia_panel_style(variant, 2, 2, tint_p)
	add_theme_stylebox_override("normal", sb_n)
	add_theme_stylebox_override("hover", sb_h)
	add_theme_stylebox_override("pressed", sb_p)
	add_theme_stylebox_override("disabled", sb_n)


func set_key_label(key_txt: String) -> void:
	key_label_text = key_txt
	if key_badge_lbl != null:
		key_badge_lbl.text = key_label_text
		var fs: int = 10 if (_slot_px >= 48 and key_txt.length() <= 2) else 9
		key_badge_lbl.add_theme_font_size_override("font_size", fs)


func set_notify_badge(show_badge: bool) -> void:
	if has_notify_badge == show_badge:
		return
	has_notify_badge = show_badge
	queue_redraw()


func set_skill_level(lv: int) -> void:
	var new_lv: int = clampi(lv, 0, SkillProgression.MAX_SKILL_LEVEL)
	if skill_level_val == new_lv:
		return
	skill_level_val = new_lv
	if level_badge_lbl != null:
		if skill_level_val >= 1 and not is_locked:
			level_badge_lbl.visible = true
			level_badge_lbl.text = "Lv.%d" % skill_level_val
			level_badge_lbl.add_theme_color_override("font_color", SkillProgression.get_tier_border_color(skill_level_val))
		else:
			level_badge_lbl.visible = false
			level_badge_lbl.text = ""
	queue_redraw()


func set_slot_visual(icon_tex: Texture2D, badge_txt: String, locked: bool, active_glow: bool = false, low_resource: bool = false, sub_col: Color = Color("#E9ECEF")) -> void:
	var lock_changed: bool = (not _visual_initialized) or (is_locked != locked)
	var same_tex: bool = (icon_rect != null and icon_rect.texture == icon_tex)
	if _visual_initialized and not lock_changed and same_tex and sub_badge_text == badge_txt and is_active_glow == active_glow and is_low_resource == low_resource and _cached_sub_col == sub_col:
		return
	_visual_initialized = true
	is_locked = locked
	is_active_glow = active_glow
	is_low_resource = low_resource
	sub_badge_text = badge_txt
	_cached_sub_col = sub_col
	if lock_changed:
		_apply_frame_styles()
	if icon_rect != null:
		icon_rect.texture = icon_tex
		if is_locked:
			icon_rect.modulate = Color(0.32, 0.34, 0.40, 0.45)
		elif is_low_resource:
			icon_rect.modulate = Color(0.50, 0.58, 0.78, 0.85)
		else:
			icon_rect.modulate = Color.WHITE
	if sub_badge_lbl != null:
		sub_badge_lbl.text = "KHÓA" if is_locked else sub_badge_text
		sub_badge_lbl.add_theme_color_override("font_color", Color("#6C757D") if is_locked else sub_col)
	if key_badge_lbl != null and lock_changed:
		key_badge_lbl.add_theme_color_override("font_color", Color("#6C757D") if is_locked else Color("#FFD166"))
	queue_redraw()


func set_low_resource_state(low_resource: bool, sub_col: Color) -> void:
	if is_locked or (is_low_resource == low_resource and _cached_sub_col == sub_col):
		return
	is_low_resource = low_resource
	_cached_sub_col = sub_col
	if icon_rect != null:
		icon_rect.modulate = Color(0.50, 0.58, 0.78, 0.85) if is_low_resource else Color.WHITE
	if sub_badge_lbl != null:
		sub_badge_lbl.add_theme_color_override("font_color", sub_col)


func set_cooldown(remaining: float, total: float) -> void:
	var new_rem: float = maxf(0.0, remaining)
	var new_tot: float = maxf(0.05, total)
	if _was_on_cd and new_rem <= 0.05 and not is_locked:
		_was_on_cd = false
		ready_flash_timer = 0.34
		queue_redraw()
	elif new_rem > 0.15:
		_was_on_cd = true
	if cd_remaining <= 0.05 and new_rem <= 0.05:
		cd_remaining = 0.0
		return
	cd_remaining = new_rem
	cd_total = new_tot
	if cd_center_lbl != null:
		if cd_remaining > 0.05:
			cd_center_lbl.visible = true
			var next_txt: String = "%.1f" % cd_remaining if cd_remaining < 10.0 else "%d" % int(ceil(cd_remaining))
			if next_txt != _cached_cd_txt:
				_cached_cd_txt = next_txt
				cd_center_lbl.text = next_txt
		else:
			cd_center_lbl.visible = false
			_cached_cd_txt = ""
	queue_redraw()


func set_tooltip_info(title: String, subtitle: String, desc: String, title_col: Color = Color("#FFD166")) -> void:
	tooltip_data = {
		"title": title,
		"subtitle": subtitle,
		"desc": desc,
		"color": title_col
	}


func _process(delta: float) -> void:
	var need_draw: bool = false
	if is_active_glow or has_notify_badge:
		pulse_phase += delta * 5.2
		need_draw = true
	if ready_flash_timer > 0.0:
		ready_flash_timer = maxf(0.0, ready_flash_timer - delta)
		need_draw = true
	if _touch_holding and MmoPlatform.is_mobile():
		_touch_hold_time += delta
		if not _touch_tooltip_shown and _touch_hold_time >= MOBILE_HOLD_TOOLTIP_SEC and not tooltip_data.is_empty():
			_touch_tooltip_shown = true
			slot_hovered.emit(tooltip_data, get_global_rect().position + Vector2(size.x * 0.5, 0.0))
	if need_draw:
		queue_redraw()


func _draw() -> void:
	if not is_locked:
		if skill_level_val >= 5:
			var t_col: Color = SkillProgression.get_tier_border_color(skill_level_val)
			var bw: float = 2.6 if skill_level_val >= 20 else (2.2 if skill_level_val >= 10 else 1.8)
			draw_rect(Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), Color(t_col.r, t_col.g, t_col.b, 0.92 if skill_level_val >= 20 else 0.78), false, bw)
		draw_rect(Rect2(3, 3, size.x - 6, size.y * 0.34), Color(1.0, 1.0, 1.0, 0.06), true)
		if _is_hovered:
			draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(1.0, 0.94, 0.72, 0.13), true)
			draw_rect(Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), Color(1.0, 0.86, 0.45, 0.70), false, 1.6)
	if is_active_glow and not is_locked:
		var a: float = 0.55 + sin(pulse_phase) * 0.35
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(accent_color.r, accent_color.g, accent_color.b, a), false, 2.5)
	if cd_remaining > 0.05 and cd_total > 0.0:
		var ratio: float = clampf(cd_remaining / cd_total, 0.0, 1.0)
		var mask_h: float = (size.y - 4.0) * ratio
		var top_y: float = size.y - 2.0 - mask_h
		draw_rect(Rect2(2, top_y, size.x - 4, mask_h), Color(0.02, 0.03, 0.07, 0.78), true)
		draw_line(Vector2(2, top_y), Vector2(size.x - 2, top_y), Color(0.45, 0.85, 1.0, 0.92), 2.0)
	if ready_flash_timer > 0.0:
		var rf: float = ready_flash_timer / 0.34
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(1.0, 0.94, 0.68, rf * 0.52), true)
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(1.0, 0.92, 0.55, rf * 0.95), false, 3.0)
	if has_notify_badge:
		var np_pos := Vector2(size.x - 8.0, 8.0)
		var pr: float = 4.6 + sin(pulse_phase * 1.4) * 1.1
		draw_circle(np_pos, pr + 1.4, Color(1.0, 0.82, 0.25, 0.55))
		draw_circle(np_pos, pr, Color("#FF4D6D"))


func _on_mouse_entered() -> void:
	if MmoPlatform.is_mobile():
		return
	_is_hovered = true
	queue_redraw()
	if not tooltip_data.is_empty():
		slot_hovered.emit(tooltip_data, get_global_rect().position + Vector2(size.x * 0.5, 0.0))


func _on_mouse_exited() -> void:
	_is_hovered = false
	_touch_holding = false
	_touch_hold_time = 0.0
	if _touch_tooltip_shown:
		_touch_tooltip_shown = false
	queue_redraw()
	slot_unhovered.emit()


func _on_button_down() -> void:
	if MmoPlatform.is_mobile():
		_touch_holding = true
		_touch_hold_time = 0.0
		_touch_tooltip_shown = false


func _on_button_up() -> void:
	_touch_holding = false
	_touch_hold_time = 0.0
	if _touch_tooltip_shown:
		_touch_tooltip_shown = false
		slot_unhovered.emit()


func _on_slot_pressed() -> void:
	if DisplayServer.get_name() != "headless":
		MmoUiStyle.play_ui_sfx("ui_click", 0.05)
