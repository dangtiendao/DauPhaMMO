class_name MmoDialogueOverlay
extends PanelContainer
## Hộp Thoại Tiên Hiệp AAA cho DauPhaMMO:
## - Tự động mở rộng lên phía trên (không bao giờ cắt chữ hay đè thanh chiêu MOBA phía dưới).
## - Tự tách Người Nói, Chỉ Dẫn Biểu Cảm và đổi Chân Dung NPC / Tiêu Viêm động theo từng dòng thoại.
## - Hiển thị BBCode tinh tế, thẻ xem trước Nhiệm Vụ & Phần Thưởng kèm Icon vật phẩm, và 2 tầng lựa chọn (Nhiệm Vụ chính nổi bật + Thanh dịch vụ gọn gàng).

signal dialogue_closed()
signal client_modal_requested(shortcut_key: String)

var portrait_rect: TextureRect
var speaker_lbl: Label
var subtitle_lbl: Label
var body_lbl: RichTextLabel
var page_lbl: Label
var next_btn: Button
var skip_btn: Button
var quest_card_panel: PanelContainer
var quest_card_vb: VBoxContainer
var choices_vb: VBoxContainer
var service_bar_hb: HFlowContainer

var current_npc_id: String = ""
var dialogue_lines: Array = []
var dialogue_choices: Array = []
var line_index: int = 0
var _default_speaker: String = "Tiền Bối"
var _default_portrait_path: String = ""
var _quest_card_data: Dictionary = {}
var _foot_hb: HBoxContainer
var _type_chars: float = 0.0
var _type_total: int = 0
var _last_type_sfx_char: int = 0

const _NARRATION_PREFIXES: Array[String] = [
	"đêm ", "ba năm", "hắc giới", "bóng đen", "giữa ", "trên ", "dưới ",
	"trong ", "khi ", "từ ", "một ", "ánh ", "gió ", "khắp ", "tầng ",
	"mặt ", "không gian", "thiên địa", "sau khi ", "trước mắt", "chợt "
]

const _SPEAKER_PORTRAIT_MAP: Array = [
	["dược lão", "res://assets/sprites/npcs/npc_duoc_lao.png"],
	["dược trần", "res://assets/sprites/npcs/npc_duoc_lao.png"],
	["huân nhi", "res://assets/sprites/npcs/npc_huan_nhi.png"],
	["tiêu chiến", "res://assets/sprites/npcs/npc_tieu_chien.png"],
	["nạp lan kiệt", "res://assets/sprites/npcs/npc_nap_lan_kiet.png"],
	["nạp lan", "res://assets/sprites/npcs/npc_nap_lan_yen_nhien.png"],
	["cát diệp", "res://assets/sprites/npcs/npc_v1_cat_diep.png"],
	["nhược lâm", "res://assets/sprites/npcs/npc_nhuoc_lam.png"],
	["nhã phi", "res://assets/sprites/npcs/npc_nha_phi.png"],
	["tiểu y tiên", "res://assets/sprites/npcs/npc_tieu_y_tien.png"],
	["vân chi", "res://assets/sprites/npcs/npc_van_chi.png"],
	["vân vận", "res://assets/sprites/npcs/npc_van_chi.png"],
	["hải ba đông", "res://assets/sprites/npcs/npc_hai_ba_dong.png"],
	["mỹ đỗ toa", "res://assets/sprites/npcs/npc_my_do_toa.png"],
	["thải lân", "res://assets/sprites/npcs/npc_my_do_toa.png"],
	["tô thiên", "res://assets/sprites/npcs/npc_to_thien.png"],
	["lăng ảnh", "res://assets/sprites/npcs/npc_lang_anh.png"],
	["huyền không", "res://assets/sprites/npcs/npc_huyen_khong_tu.png"],
	["cổ nguyên", "res://assets/sprites/npcs/npc_co_nguyen.png"],
	["tử nghiên", "res://assets/sprites/npcs/npc_tu_nghien.png"],
	["tiêu đỉnh", "res://assets/sprites/npcs/npc_tieu_dinh.png"],
	["tiêu lệ", "res://assets/sprites/npcs/npc_tieu_le.png"],
	["tiêu huyền", "res://assets/sprites/npcs/npc_tieu_huyen.png"],
	["tiêu tiêu", "res://assets/sprites/npcs/npc_tieu_tieu.png"],
	["pháp mã", "res://assets/sprites/npcs/npc_phap_ma.png"],
	["gia hình thiên", "res://assets/sprites/npcs/npc_gia_hinh_thien.png"],
	["phong tôn giả", "res://assets/sprites/npcs/npc_phong_ton_gia.png"],
	["thiên hỏa", "res://assets/sprites/npcs/npc_thien_hoa_ton_gia.png"],
	["thanh lân", "res://assets/sprites/npcs/npc_thanh_lan.png"],
	["vân sơn", "res://assets/sprites/npcs/npc_van_son.png"],
	["chúc khôn", "res://assets/sprites/npcs/npc_chuc_khon_long_hoang.png"],
	["vụ hộ pháp", "res://assets/sprites/npcs/npc_vu_ho_phap.png"],
	["ngô hạo", "res://assets/sprites/npcs/npc_v2_ngo_hao.png"],
	["hổ gia", "res://assets/sprites/npcs/npc_v2_ho_gia.png"],
	["tiêu ngọc", "res://assets/sprites/npcs/npc_v2_tieu_ngoc.png"]
]


func _ready() -> void:
	visible = false
	z_index = 85
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -425
	offset_right = 425
	offset_top = -280
	offset_bottom = -98
	custom_minimum_size = Vector2(850, 196)
	add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("dialogue", 20, 16))
	_build_layout()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			advance_line()
			accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo and choices_vb != null and choices_vb.visible:
			var idx: int = -1
			match ek.physical_keycode:
				KEY_1, KEY_KP_1:
					idx = 0
				KEY_2, KEY_KP_2:
					idx = 1
				KEY_3, KEY_KP_3:
					idx = 2
				KEY_4, KEY_KP_4:
					idx = 3
			if idx >= 0 and trigger_choice_index(idx):
				get_viewport().set_input_as_handled()


func _build_layout() -> void:
	var root_hb := HBoxContainer.new()
	root_hb.add_theme_constant_override("separation", 14)
	root_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root_hb)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(104, 118)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_frame.add_theme_stylebox_override("panel", MmoUiStyle.make_xianxia_panel_style("moba_slot", 4, 4))
	root_hb.add_child(p_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_frame.add_child(portrait_rect)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	right_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	root_hb.add_child(right_vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.mouse_filter = Control.MOUSE_FILTER_PASS
	right_vb.add_child(hdr)

	speaker_lbl = Label.new()
	speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_lbl.clip_text = true
	speaker_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	speaker_lbl.add_theme_font_size_override("font_size", 15)
	speaker_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	speaker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(speaker_lbl)

	page_lbl = Label.new()
	page_lbl.add_theme_font_size_override("font_size", 11)
	page_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	page_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(page_lbl)

	var close_x := Button.new()
	close_x.text = "✖"
	close_x.custom_minimum_size = Vector2(28, 22)
	close_x.focus_mode = Control.FOCUS_NONE
	close_x.pressed.connect(func() -> void:
		MmoUiStyle.play_ui_sfx("ui_close", 0.04)
		close_dialogue()
	)
	hdr.add_child(close_x)

	subtitle_lbl = Label.new()
	subtitle_lbl.clip_text = true
	subtitle_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subtitle_lbl.add_theme_font_size_override("font_size", 11)
	subtitle_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	subtitle_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vb.add_child(subtitle_lbl)

	body_lbl = RichTextLabel.new()
	body_lbl.bbcode_enabled = true
	body_lbl.fit_content = true
	body_lbl.scroll_active = false
	body_lbl.custom_minimum_size = Vector2(0, 58)
	body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_lbl.add_theme_font_size_override("normal_font_size", 13)
	body_lbl.add_theme_font_size_override("italics_font_size", 12)
	body_lbl.add_theme_font_size_override("bold_font_size", 13)
	right_vb.add_child(body_lbl)

	# Thẻ xem trước Nhiệm Vụ & Phần Thưởng (chỉ hiện ở dòng cuối khi có quest_card)
	quest_card_panel = PanelContainer.new()
	quest_card_panel.visible = false
	quest_card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_card_panel.add_theme_stylebox_override(
		"panel",
		MmoUiStyle.make_flat_panel_style(Color(0.04, 0.11, 0.13, 0.94), Color("#38B2AC"), 1, 6, 8)
	)
	right_vb.add_child(quest_card_panel)

	quest_card_vb = VBoxContainer.new()
	quest_card_vb.add_theme_constant_override("separation", 4)
	quest_card_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_card_panel.add_child(quest_card_vb)

	# Tầng 1: Nút lựa chọn Nhiệm Vụ chính nổi bật
	choices_vb = VBoxContainer.new()
	choices_vb.add_theme_constant_override("separation", 5)
	choices_vb.visible = false
	choices_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	right_vb.add_child(choices_vb)

	# Tầng 2: Thanh dịch vụ làng / hồi phục / đóng gọn gàng
	service_bar_hb = HFlowContainer.new()
	service_bar_hb.add_theme_constant_override("h_separation", 6)
	service_bar_hb.add_theme_constant_override("v_separation", 4)
	service_bar_hb.visible = false
	service_bar_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	right_vb.add_child(service_bar_hb)

	_foot_hb = HBoxContainer.new()
	_foot_hb.alignment = BoxContainer.ALIGNMENT_END
	_foot_hb.add_theme_constant_override("separation", 8)
	_foot_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	right_vb.add_child(_foot_hb)

	skip_btn = Button.new()
	skip_btn.text = "⏭ Đến Lựa Chọn"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.add_theme_font_size_override("font_size", 11)
	skip_btn.pressed.connect(_skip_to_end)
	_foot_hb.add_child(skip_btn)

	next_btn = Button.new()
	next_btn.text = "Tiếp Theo ▶"
	next_btn.focus_mode = Control.FOCUS_NONE
	next_btn.custom_minimum_size = Vector2(118, 28)
	next_btn.add_theme_font_size_override("font_size", 12)
	next_btn.pressed.connect(advance_line)
	_foot_hb.add_child(next_btn)


func open_dialogue(payload: Dictionary) -> void:
	current_npc_id = str(payload.get("npc_id", ""))
	dialogue_lines = (payload.get("lines", []) as Array).duplicate()
	if dialogue_lines.is_empty():
		dialogue_lines = ["..."]
	dialogue_choices = (payload.get("choices", []) as Array).duplicate(true)
	line_index = 0

	_default_speaker = str(payload.get("speaker", "Tiền Bối"))
	_default_portrait_path = str(payload.get("portrait", ""))
	var qc_v: Variant = payload.get("quest_card", {})
	_quest_card_data = (qc_v as Dictionary).duplicate(true) if qc_v is Dictionary else {}

	var sub_txt: String = str(payload.get("subtitle", "")).strip_edges()
	subtitle_lbl.text = sub_txt
	subtitle_lbl.visible = not sub_txt.is_empty()

	_show_line(0)
	MmoUiStyle.animate_modal_open(self)
	MmoUiStyle.play_ui_sfx("ui_open", 0.04)


func close_dialogue() -> void:
	visible = false
	dialogue_closed.emit()


func _strip_outer_quotes(txt: String) -> String:
	var s: String = txt.strip_edges()
	if s.length() >= 2:
		if (s.begins_with("'") and s.ends_with("'")) or (s.begins_with("\"") and s.ends_with("\"")) or (s.begins_with("“") and s.ends_with("”")):
			return s.substr(1, s.length() - 2).strip_edges()
	return s


func _is_likely_third_person_narration(txt: String, fallback_speaker: String) -> bool:
	var low: String = txt.to_lower()
	for pref in _NARRATION_PREFIXES:
		if low.begins_with(pref):
			return true
	var fb_low: String = fallback_speaker.strip_edges().to_lower()
	if fb_low != "" and low.begins_with(fb_low + " "):
		return true
	return false


func _parse_dialogue_line(raw_line: String, fallback_speaker: String) -> Dictionary:
	var trimmed: String = raw_line.strip_edges()
	var fb: String = fallback_speaker if fallback_speaker != "" else "Tiền Bối"
	if trimmed == "":
		return {
			"speaker": fb,
			"stage_dir": "",
			"speech": "...",
			"is_narration": true
		}

	if trimmed.begins_with("["):
		var narr_spk: String = "✦ Hồi Ức Nguyên Tác" if (trimmed.begins_with("[Kính Hồi Ức") or trimmed.begins_with("[Ký Ức")) else "✦ Dẫn Chuyện"
		return {
			"speaker": narr_spk,
			"stage_dir": "",
			"speech": trimmed,
			"is_narration": true
		}

	if trimmed.begins_with("(") and trimmed.ends_with(")") and trimmed.length() >= 4:
		var inner_note: String = trimmed.substr(1, trimmed.length() - 2).strip_edges()
		return {
			"speaker": fb,
			"stage_dir": "",
			"speech": inner_note,
			"is_narration": true
		}

	var colon_idx: int = trimmed.find(": ")
	if colon_idx > 0:
		var prefix: String = trimmed.substr(0, colon_idx).strip_edges()
		var rest: String = trimmed.substr(colon_idx + 2).strip_edges()
		if not prefix.begins_with("[") and rest != "":
			var lp: int = prefix.find("(")
			if lp > 0 and prefix.ends_with(")"):
				var spk_part: String = prefix.substr(0, lp).strip_edges()
				var dir_part: String = prefix.substr(lp + 1, prefix.length() - lp - 2).strip_edges()
				if spk_part.length() >= 2 and spk_part.length() <= 55 and spk_part.find(".") == -1 and spk_part.find("!") == -1 and spk_part.find("?") == -1:
					return {
						"speaker": spk_part,
						"stage_dir": dir_part,
						"speech": _strip_outer_quotes(rest),
						"is_narration": false
					}
			elif lp == -1 and prefix.length() >= 2 and prefix.length() <= 55 and prefix.find(".") == -1 and prefix.find("!") == -1 and prefix.find("?") == -1 and prefix.find("—") == -1:
				return {
					"speaker": prefix,
					"stage_dir": "",
					"speech": _strip_outer_quotes(rest),
					"is_narration": false
				}

	var narr_speaker: String = "✦ Dẫn Chuyện" if _is_likely_third_person_narration(trimmed, fb) else fb
	return {
		"speaker": narr_speaker,
		"stage_dir": "",
		"speech": trimmed,
		"is_narration": true
	}


func _escape_and_highlight_brackets(txt: String) -> String:
	var out: String = ""
	var pos: int = 0
	var n: int = txt.length()
	while pos < n:
		var lb_idx: int = txt.find("[", pos)
		if lb_idx == -1:
			out += txt.substr(pos)
			break
		out += txt.substr(pos, lb_idx - pos)
		var rb_idx: int = txt.find("]", lb_idx + 1)
		if rb_idx == -1:
			out += "[lb]"
			pos = lb_idx + 1
			continue
		var inner: String = txt.substr(lb_idx + 1, rb_idx - lb_idx - 1)
		if inner.find("[") != -1:
			out += "[lb]"
			pos = lb_idx + 1
			continue
		out += "[color=#FFD166][lb]%s[rb][/color]" % inner
		pos = rb_idx + 1
	return out


func _format_dialogue_bbcode(parsed: Dictionary) -> String:
	var is_narr: bool = bool(parsed.get("is_narration", false))
	var stage_dir: String = str(parsed.get("stage_dir", "")).strip_edges()
	var speech: String = str(parsed.get("speech", ""))
	var safe_speech: String = _escape_and_highlight_brackets(speech)
	if is_narr:
		return "[i][color=#E2D5B8]%s[/color][/i]" % safe_speech
	var out_bb: String = ""
	if stage_dir != "":
		out_bb += "[i][color=#94A3B8](%s)[/color][/i]\n" % _escape_and_highlight_brackets(stage_dir)
	out_bb += "[color=#F8FAFC]“%s”[/color]" % safe_speech
	return out_bb


func _resolve_speaker_portrait(speaker_name: String, default_portrait_path: String) -> Texture2D:
	var s: String = speaker_name.to_lower()
	if s.find("tiêu viêm") != -1:
		if NetworkManager != null and not NetworkManager.local_profile_cache.is_empty():
			var hero_tex: Texture2D = MmoUiStyle.get_hero_portrait_tex(PlayerProfile.from_dict(NetworkManager.local_profile_cache))
			if hero_tex != null:
				return hero_tex
		var hoa_tex: Texture2D = MmoUiStyle.get_element_portrait_tex("hoa")
		if hoa_tex != null:
			return hoa_tex
		return MmoUiStyle.get_tex(MmoUiStyle.PORTRAIT_YOUTH)

	for pair_v in _SPEAKER_PORTRAIT_MAP:
		var pair: Array = pair_v as Array
		if s.find(str(pair[0])) != -1:
			var sp_tex: Texture2D = MmoUiStyle.get_sprite_frame0_tex(str(pair[1]))
			if sp_tex != null:
				return sp_tex

	if default_portrait_path != "":
		var def_tex: Texture2D = MmoUiStyle.get_sprite_frame0_tex(default_portrait_path)
		if def_tex != null:
			return def_tex
	return MmoUiStyle.get_tex(MmoUiStyle.PORTRAIT_YOUTH)


func _refit_dialogue_box() -> void:
	if MmoPlatform.is_mobile():
		return
	offset_left = -425
	offset_right = 425
	offset_bottom = -98
	var min_h: float = maxf(196.0, get_combined_minimum_size().y)
	offset_top = -98.0 - min_h


func _show_line(idx: int) -> void:
	line_index = clampi(idx, 0, maxi(0, dialogue_lines.size() - 1))
	var raw_txt: String = str(dialogue_lines[line_index])
	var parsed: Dictionary = _parse_dialogue_line(raw_txt, _default_speaker)
	var cur_speaker: String = str(parsed.get("speaker", _default_speaker))
	speaker_lbl.text = cur_speaker
	speaker_lbl.add_theme_color_override("font_color", _get_faction_color(cur_speaker))
	portrait_rect.texture = _resolve_speaker_portrait(cur_speaker, _default_portrait_path)

	var bb_txt: String = _format_dialogue_bbcode(parsed)
	body_lbl.parse_bbcode(bb_txt)
	_type_total = body_lbl.get_total_character_count()
	_type_chars = 0.0
	_last_type_sfx_char = 0
	body_lbl.visible_characters = 0 if DisplayServer.get_name() != "headless" else -1

	var is_last: bool = (line_index >= dialogue_lines.size() - 1)
	if is_last and not dialogue_choices.is_empty():
		page_lbl.text = "Thoại %d / %d · Phím [1-%d]" % [line_index + 1, dialogue_lines.size(), mini(4, dialogue_choices.size())]
	else:
		page_lbl.text = "Thoại %d / %d · Click / Space" % [line_index + 1, dialogue_lines.size()]

	var show_qc: bool = is_last and not _quest_card_data.is_empty()
	quest_card_panel.visible = show_qc
	if show_qc:
		_rebuild_quest_card()

	choices_vb.visible = is_last
	next_btn.visible = not is_last
	skip_btn.visible = not is_last
	if _foot_hb != null:
		_foot_hb.visible = not is_last
	if is_last:
		_rebuild_choices()
	else:
		service_bar_hb.visible = false

	_refit_dialogue_box()
	if is_inside_tree():
		call_deferred("_refit_dialogue_box")


func _rebuild_quest_card() -> void:
	for ch in quest_card_vb.get_children():
		quest_card_vb.remove_child(ch)
		ch.queue_free()

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 6)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_card_vb.add_child(top_hb)

	var badge_s: String = str(_quest_card_data.get("badge", "★ NHIỆM VỤ")).strip_edges()
	if badge_s != "":
		var badge_lbl := Label.new()
		badge_lbl.text = badge_s
		badge_lbl.add_theme_font_size_override("font_size", 11)
		badge_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_hb.add_child(badge_lbl)

	var title_lbl := Label.new()
	title_lbl.text = str(_quest_card_data.get("title", ""))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color("#FFD166"))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(title_lbl)

	var prog_s: String = str(_quest_card_data.get("progress_text", "")).strip_edges()
	if prog_s != "":
		var prog_lbl := Label.new()
		prog_lbl.text = prog_s
		prog_lbl.add_theme_font_size_override("font_size", 11)
		prog_lbl.add_theme_color_override("font_color", Color("#80ED99"))
		prog_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_hb.add_child(prog_lbl)

	var rew_exp: int = int(_quest_card_data.get("reward_exp", 0))
	var rew_gold: int = int(_quest_card_data.get("reward_gold", 0))
	var rew_stones: int = int(_quest_card_data.get("reward_stones", 0))
	var rew_items_v: Variant = _quest_card_data.get("reward_items", {})
	var rew_items: Dictionary = rew_items_v as Dictionary if rew_items_v is Dictionary else {}

	if rew_exp > 0 or rew_gold > 0 or rew_stones > 0 or not rew_items.is_empty():
		var rew_flow := HFlowContainer.new()
		rew_flow.add_theme_constant_override("h_separation", 8)
		rew_flow.add_theme_constant_override("v_separation", 3)
		rew_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quest_card_vb.add_child(rew_flow)

		var lbl_hdr := Label.new()
		lbl_hdr.text = "Phần thưởng:"
		lbl_hdr.add_theme_font_size_override("font_size", 11)
		lbl_hdr.add_theme_color_override("font_color", Color("#94A3B8"))
		lbl_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rew_flow.add_child(lbl_hdr)

		if rew_exp > 0:
			var exp_l := Label.new()
			exp_l.text = "✨ +%s EXP" % MmoUiStyle.fmt_num(float(rew_exp))
			exp_l.add_theme_font_size_override("font_size", 11)
			exp_l.add_theme_color_override("font_color", Color("#70D6FF"))
			exp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rew_flow.add_child(exp_l)

		if rew_gold > 0:
			var gold_l := Label.new()
			gold_l.text = "🪙 +%s Vàng" % MmoUiStyle.fmt_num(float(rew_gold))
			gold_l.add_theme_font_size_override("font_size", 11)
			gold_l.add_theme_color_override("font_color", Color("#FFE599"))
			gold_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rew_flow.add_child(gold_l)

		if rew_stones > 0:
			var st_l := Label.new()
			st_l.text = "💎 +%d Đá CH" % rew_stones
			st_l.add_theme_font_size_override("font_size", 11)
			st_l.add_theme_color_override("font_color", Color("#C77DFF"))
			st_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rew_flow.add_child(st_l)

		for iid_v in rew_items.keys():
			var iid: String = str(iid_v)
			var qty: int = int(rew_items[iid_v])
			if qty <= 0:
				continue
			var item_chip := HBoxContainer.new()
			item_chip.add_theme_constant_override("separation", 3)
			item_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rew_flow.add_child(item_chip)

			var itex: Texture2D = MmoUiStyle.get_item_icon_tex(iid)
			if itex != null:
				var ic := TextureRect.new()
				ic.texture = itex
				ic.custom_minimum_size = Vector2(20, 20)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				item_chip.add_child(ic)

			var iname: String = str(MmoDatabase.get_item_def(iid).get("name", iid))
			var ilbl := Label.new()
			ilbl.text = "%s x%d" % [iname, qty]
			ilbl.add_theme_font_size_override("font_size", 11)
			ilbl.add_theme_color_override("font_color", Color("#80ED99"))
			ilbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item_chip.add_child(ilbl)


func _skip_to_end() -> void:
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
	_show_line(dialogue_lines.size() - 1)
	body_lbl.visible_characters = -1
	_type_chars = float(_type_total)


func advance_line() -> void:
	if not visible:
		return
	if body_lbl.visible_characters >= 0 and body_lbl.visible_characters < _type_total:
		body_lbl.visible_characters = -1
		_type_chars = float(_type_total)
		return
	if line_index < dialogue_lines.size() - 1:
		MmoUiStyle.play_ui_sfx("ui_click", 0.04)
		_show_line(line_index + 1)


func trigger_choice_index(idx: int) -> bool:
	if not visible or choices_vb == null or not choices_vb.visible:
		return false
	if idx < 0 or idx >= dialogue_choices.size():
		return false
	var c_v: Variant = dialogue_choices[idx]
	if not (c_v is Dictionary):
		return false
	_execute_choice(c_v as Dictionary)
	return true


func _execute_choice(c: Dictionary) -> void:
	var act_s: String = str(c.get("action", "close"))
	var cap_npc: String = current_npc_id
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
	close_dialogue()
	if act_s.begins_with("client_open_modal:"):
		client_modal_requested.emit(act_s.substr(18))
	elif act_s != "" and act_s != "close":
		NetworkManager.request_dialogue_choice(cap_npc, act_s)


func _classify_choice_kind(c: Dictionary) -> String:
	var explicit_kind: String = str(c.get("kind", "")).strip_edges().to_lower()
	if explicit_kind in ["quest", "service", "close"]:
		return explicit_kind
	var act_s: String = str(c.get("action", "close"))
	if act_s == "close" or act_s == "":
		return "close"
	if act_s == "npc_heal_full" or act_s == "npc_buy_supply_pack" or act_s.begins_with("client_open_modal:"):
		return "service"
	return "quest"


func _apply_choice_btn_style(btn: Button, bg: Color, border: Color, font_col: Color, pad_h: int = 10, pad_v: int = 5) -> void:
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col.lightened(0.16))
	btn.add_theme_color_override("font_pressed_color", font_col)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = bg
	sb_n.border_color = border
	sb_n.set_border_width_all(1)
	sb_n.set_corner_radius_all(5)
	sb_n.content_margin_left = float(pad_h)
	sb_n.content_margin_right = float(pad_h)
	sb_n.content_margin_top = float(pad_v)
	sb_n.content_margin_bottom = float(pad_v)
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg.lightened(0.12)
	sb_h.border_color = border.lightened(0.18)
	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = bg.darkened(0.10)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)


func _rebuild_choices() -> void:
	for ch in choices_vb.get_children():
		choices_vb.remove_child(ch)
		ch.queue_free()
	for ch2 in service_bar_hb.get_children():
		service_bar_hb.remove_child(ch2)
		ch2.queue_free()

	var primary_count: int = 0
	var service_count: int = 0

	for i in range(dialogue_choices.size()):
		var c_v: Variant = dialogue_choices[i]
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v as Dictionary
		var kind: String = _classify_choice_kind(c)
		var raw_lbl: String = str(c.get("label", "Tiếp tục"))
		var act_s: String = str(c.get("action", "close"))
		var cap_c: Dictionary = c

		if kind == "quest":
			var b := Button.new()
			b.text = ("[%d] %s" % [i + 1, raw_lbl]) if i < 4 else raw_lbl
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 31)
			b.add_theme_font_size_override("font_size", 12)
			if act_s.begins_with("story_enter_boss:"):
				_apply_choice_btn_style(b, Color(0.22, 0.08, 0.10, 0.96), Color("#FF6B6B"), Color("#FFD166"), 11, 5)
			elif act_s.begins_with("story_complete_current:") or act_s == "bounty_claim" or primary_count == 0:
				_apply_choice_btn_style(b, Color(0.10, 0.19, 0.13, 0.96), Color("#80ED99") if act_s.begins_with("story_complete") or act_s == "bounty_claim" else Color("#FFD166"), Color("#FFD166"), 11, 5)
			else:
				_apply_choice_btn_style(b, Color(0.08, 0.12, 0.18, 0.95), Color("#D4A351"), Color("#F8FAFC"), 11, 5)
			b.pressed.connect(func() -> void: _execute_choice(cap_c))
			choices_vb.add_child(b)
			primary_count += 1
		else:
			var sb_btn := Button.new()
			sb_btn.text = raw_lbl
			sb_btn.focus_mode = Control.FOCUS_NONE
			sb_btn.custom_minimum_size = Vector2(0, 26)
			sb_btn.add_theme_font_size_override("font_size", 11)
			if kind == "close":
				_apply_choice_btn_style(sb_btn, Color(0.07, 0.08, 0.12, 0.90), Color("#475569"), Color("#94A3B8"), 9, 4)
			else:
				_apply_choice_btn_style(sb_btn, Color(0.05, 0.12, 0.15, 0.92), Color("#3A6073"), Color("#CBD5E1"), 9, 4)
			sb_btn.pressed.connect(func() -> void: _execute_choice(cap_c))
			service_bar_hb.add_child(sb_btn)
			service_count += 1

	service_bar_hb.visible = (service_count > 0)


func _process(delta: float) -> void:
	if not visible:
		return
	if body_lbl.visible_characters >= 0 and body_lbl.visible_characters < _type_total:
		_type_chars += delta * 62.0
		var new_vis: int = mini(_type_total, int(_type_chars))
		body_lbl.visible_characters = new_vis
		if DisplayServer.get_name() != "headless" and (new_vis - _last_type_sfx_char) >= 4:
			_last_type_sfx_char = new_vis
			MmoUiStyle.play_ui_sfx("ui_type", 0.12)


func _get_faction_color(speaker: String) -> Color:
	if speaker.begins_with("✦"):
		return Color("#D4A351")
	var s: String = speaker.to_lower()
	if s.find("hồn") != -1 or s.find("phạm lăng") != -1 or s.find("cát diệp") != -1:
		return Color("#FF4D6D")
	if s.find("huân nhi") != -1 or s.find("tiểu y tiên") != -1 or s.find("vân chi") != -1 or s.find("vân vận") != -1 or s.find("mỹ đỗ toa") != -1 or s.find("thải lân") != -1 or s.find("nhã phi") != -1 or s.find("nạp lan") != -1 or s.find("tử nghiên") != -1:
		return Color("#FFAFCC")
	if s.find("dược") != -1 or s.find("tiêu chiến") != -1 or s.find("tô thiên") != -1 or s.find("hải ba đông") != -1 or s.find("nhược lâm") != -1 or s.find("cổ nguyên") != -1 or s.find("huyền không") != -1:
		return Color("#72EFDD")
	return Color("#FFD166")
