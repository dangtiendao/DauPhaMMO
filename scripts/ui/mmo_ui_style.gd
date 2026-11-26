class_name MmoUiStyle
extends RefCounted
## Bộ Trợ Lý Mỹ Thuật UI Cổ Phong Ngọc Bích – Hắc Kim cho DauPhaMMO (Sprint 2.5):
## - Tận dụng trọn bộ 9-slice NinePatch (ui_panel_xianxia, ui_panel_boss, ui_moba_slot, ui_moba_slot_ult).
## - Nạp & cache toàn bộ Icon 37 Đấu Kỹ, Trang Bị 10 Ô, Đan Dược, Ma Hạch & Chân Dung Đấu Giả theo Cảnh Giới.
## - So sánh chỉ số trang bị trực tiếp với ô đang mặc & phát hiện đồ mạnh hơn trong Túi Nạp Giới.

const TEX_PANEL_XIANXIA: String = "res://assets/sprites/ui/ui_panel_xianxia.png"
const TEX_PANEL_BOSS: String = "res://assets/sprites/ui/ui_panel_boss.png"
const TEX_PANEL_DIALOGUE: String = "res://assets/sprites/ui/ui_panel_dialogue.png"
const TEX_MOBA_SLOT: String = "res://assets/sprites/ui/ui_moba_slot.png"
const TEX_MOBA_SLOT_ULT: String = "res://assets/sprites/ui/ui_moba_slot_ult.png"
const TEX_PROGRESS_BG: String = "res://assets/sprites/ui/ui_progress_bg.png"
const TEX_CURSOR_CROSSHAIR: String = "res://assets/sprites/ui/ui_cursor_crosshair.png"

const PORTRAIT_YOUTH: String = "res://assets/sprites/ui/portrait_tieu_viem_youth.png"
const PORTRAIT_BLACK_ROBE: String = "res://assets/sprites/ui/portrait_tieu_viem_black_robe.png"
const PORTRAIT_SAINT: String = "res://assets/sprites/ui/portrait_tieu_viem_saint.png"
const PORTRAIT_EMPEROR: String = "res://assets/sprites/ui/portrait_tieu_viem_emperor.png"

static var _cursor_applied: bool = false
static var _tex_cache: Dictionary = {}


static func fmt_num(val: float) -> String:
	var av: float = absf(val)
	var sign_s: String = "-" if val < 0.0 else ""
	if av >= 1_000_000_000.0:
		return "%s%.2fB" % [sign_s, av / 1_000_000_000.0]
	if av >= 10_000_000.0:
		return "%s%.1fM" % [sign_s, av / 1_000_000.0]
	if av >= 1_000_000.0:
		return "%s%.2fM" % [sign_s, av / 1_000_000.0]
	if av >= 100_000.0:
		return "%s%.0fK" % [sign_s, av / 1_000.0]
	if av >= 10_000.0:
		return "%s%.1fK" % [sign_s, av / 1_000.0]
	return "%s%d" % [sign_s, int(round(av))]


static func get_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tx: Texture2D = load(path) as Texture2D
		_tex_cache[path] = tx
		return tx
	return null


static func make_xianxia_panel_style(variant: String = "xianxia", pad_h: int = 10, pad_v: int = 8, tint: Color = Color.WHITE) -> StyleBox:
	var tex_path: String = TEX_PANEL_XIANXIA
	var margin: float = 12.0
	if variant == "boss":
		tex_path = TEX_PANEL_BOSS
	elif variant == "dialogue":
		tex_path = TEX_PANEL_DIALOGUE
	elif variant == "moba_slot":
		tex_path = TEX_MOBA_SLOT
		margin = 9.0
	elif variant == "moba_slot_ult":
		tex_path = TEX_MOBA_SLOT_ULT
		margin = 10.0
	elif variant == "progress_bg":
		tex_path = TEX_PROGRESS_BG
		margin = 4.0

	var tex: Texture2D = get_tex(tex_path)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = margin
		sb.texture_margin_right = margin
		sb.texture_margin_top = margin
		sb.texture_margin_bottom = margin
		sb.content_margin_left = float(pad_h)
		sb.content_margin_right = float(pad_h)
		sb.content_margin_top = float(pad_v)
		sb.content_margin_bottom = float(pad_v)
		sb.modulate_color = tint
		return sb

	var fb := StyleBoxFlat.new()
	fb.bg_color = Color(0.05, 0.08, 0.13, 0.92)
	fb.border_color = Color("#D4A351")
	fb.set_border_width_all(2)
	fb.set_corner_radius_all(6)
	fb.content_margin_left = float(pad_h)
	fb.content_margin_right = float(pad_h)
	fb.content_margin_top = float(pad_v)
	fb.content_margin_bottom = float(pad_v)
	return fb


static func style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.04, 0.06, 0.10, 0.92), border_col: Color = Color("#2C3E50")) -> void:
	if bar == null:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.border_color = border_col
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func make_rarity_card_style(rarity_id: String, highlight: bool = false) -> StyleBoxFlat:
	var rcol: Color = EquipmentSystem.get_rarity_color(rarity_id)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.14, 0.94) if not highlight else Color(0.11, 0.14, 0.20, 0.98)
	sb.border_color = rcol
	sb.set_border_width_all(2 if highlight else 1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	return sb


static func get_hero_portrait_tex(prof: PlayerProfile) -> Texture2D:
	if prof == null:
		return get_tex(PORTRAIT_YOUTH)
	var r: int = prof.realm_index
	var arm_tid: String = str((prof.equipped_gear.get("armor", {}) as Dictionary).get("template_id", ""))
	if r >= 12 or prof.outfit_id == "outfit_viem_de" or arm_tid == "arm_vinh_hang_viem_de_bao":
		var t_emp: Texture2D = get_tex(PORTRAIT_EMPEROR)
		if t_emp != null:
			return t_emp
	if r >= 8 or prof.outfit_id in ["outfit_thien_phu", "outfit_tinh_van", "outfit_dan_hoi"]:
		var t_st: Texture2D = get_tex(PORTRAIT_SAINT)
		if t_st != null:
			return t_st
	if r >= 4 or prof.outfit_id in ["outfit_hac_bao_mu", "outfit_viem_minh", "outfit_luu_ly"]:
		var t_br: Texture2D = get_tex(PORTRAIT_BLACK_ROBE)
		if t_br != null:
			return t_br
	return get_tex(PORTRAIT_YOUTH)


static func make_flat_panel_style(bg: Color, border: Color, border_w: int = 1, radius: int = 5, margin: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


static func get_skill_icon_tex(skill_id: String) -> Texture2D:
	var sdef: Dictionary = MmoDatabase.get_skill_def(skill_id)
	var p: String = str(sdef.get("icon", ""))
	var tx: Texture2D = get_tex(p)
	if tx != null:
		return tx
	return get_tex("res://assets/sprites/icons/skill_toai_thach.png")


static func get_equipment_icon_tex(template_id: String, slot_id: String = "") -> Texture2D:
	var p: String = MmoDatabase.get_equipment_icon_path(template_id, slot_id)
	return get_tex(p)


static func get_item_icon_tex(item_id: String) -> Texture2D:
	var p: String = MmoDatabase.get_item_icon_path(item_id)
	return get_tex(p)


static func apply_pixel_crosshair(enabled: bool = true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not enabled:
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		_cursor_applied = false
		return
	if _cursor_applied:
		return
	var tex: Texture2D = get_tex(TEX_CURSOR_CROSSHAIR)
	if tex != null:
		Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(16, 16))
		_cursor_applied = true


static func compute_gear_power(inst: Dictionary) -> float:
	if inst.is_empty():
		return 0.0
	var st: Dictionary = EquipmentSystem.compute_item_stats(inst)
	return (
		float(st.get("atk", 0.0)) * 3.2
		+ float(st.get("soul", 0.0)) * 2.6
		+ float(st.get("def", 0.0)) * 2.4
		+ float(st.get("hp", 0.0)) * 0.25
		+ float(st.get("qi", 0.0)) * 0.45
		+ float(st.get("crit_chance", 0.0)) * 12.0
		+ float(st.get("lifesteal", 0.0)) * 16.0
		+ float(st.get("cooldown_red", 0.0)) * 10.0
	)


static func has_better_gear_in_bag(prof: PlayerProfile) -> bool:
	if prof == null:
		return false
	for item_v in prof.gear_bag:
		if not (item_v is Dictionary):
			continue
		var inst: Dictionary = item_v as Dictionary
		var tdef: Dictionary = MmoDatabase.get_equipment_template(str(inst.get("template_id", "")))
		var sid: String = str(tdef.get("slot", ""))
		if sid == "":
			continue
		var cur: Dictionary = prof.equipped_gear.get(sid, {}) as Dictionary
		if compute_gear_power(inst) > compute_gear_power(cur) + 8.0:
			return true
	return false


static func build_gear_tooltip_text(inst: Dictionary, equipped_same_slot: Dictionary = {}) -> String:
	if inst.is_empty():
		return ""
	var tid: String = str(inst.get("template_id", ""))
	var tdef: Dictionary = MmoDatabase.get_equipment_template(tid)
	var rar: String = str(inst.get("rarity", "pham"))
	var rdef: Dictionary = MmoDatabase.equipment_rarities.get(rar, {}) as Dictionary
	var rname: String = str(rdef.get("name", rar))
	var stats: Dictionary = EquipmentSystem.compute_item_stats(inst)

	var lines: Array[String] = []
	lines.append("%s  [%s]" % [EquipmentSystem.get_item_display_name(inst), rname])
	var desc_s: String = str(tdef.get("description", ""))
	if desc_s != "":
		lines.append(desc_s)
	lines.append("──────────────────────────")
	var stat_labels: Array = [
		["atk", "Công Kích", ""],
		["def", "Phòng Ngự", ""],
		["hp", "Sinh Lực", ""],
		["qi", "Đấu Khí", ""],
		["soul", "Linh Hồn", ""],
		["crit_chance", "Bạo Kích", "%"],
		["lifesteal", "Hút Máu", "%"],
		["cooldown_red", "Giảm Hồi Chiêu", "%"]
	]
	var eq_stats: Dictionary = EquipmentSystem.compute_item_stats(equipped_same_slot) if not equipped_same_slot.is_empty() else {}
	var is_comparing: bool = (not equipped_same_slot.is_empty()) and (str(equipped_same_slot.get("uid", "")) != str(inst.get("uid", "")))

	for pair in stat_labels:
		var k: String = str(pair[0])
		var lbl: String = str(pair[1])
		var suf: String = str(pair[2])
		var v: float = float(stats.get(k, 0.0))
		var ev: float = float(eq_stats.get(k, 0.0)) if is_comparing else 0.0
		if absf(v) < 0.01 and absf(ev) < 0.01:
			continue
		var diff_str: String = ""
		if is_comparing:
			var diff: float = v - ev
			if diff > 0.05:
				diff_str = "   (▲ +%d%s)" % [int(round(diff)), suf]
			elif diff < -0.05:
				diff_str = "   (▼ %d%s)" % [int(round(diff)), suf]
		lines.append("• %s: +%d%s%s" % [lbl, int(round(v)), suf, diff_str])

	var set_id: String = str(tdef.get("set_id", ""))
	if set_id != "" and MmoDatabase.equipment_sets.has(set_id):
		var sdef: Dictionary = MmoDatabase.equipment_sets[set_id] as Dictionary
		lines.append("──────────────────────────")
		lines.append("✦ Bộ: %s" % str(sdef.get("name", set_id)))
	if is_comparing:
		var p_diff: float = compute_gear_power(inst) - compute_gear_power(equipped_same_slot)
		if p_diff > 1.0:
			lines.append("★ Chiến Lực: ▲ +%d (Mạnh hơn đồ đang mặc)" % int(round(p_diff)))
		elif p_diff < -1.0:
			lines.append("• Chiến Lực: ▼ %d so với đồ đang mặc" % int(round(p_diff)))
	return "\n".join(lines)
