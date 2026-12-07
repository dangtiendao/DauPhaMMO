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

const SHADER_BAR_FLOW: String = "res://assets/shaders/ui_bar_flow.gdshader"

const ELEMENT_PORTRAIT_IDS: Array[String] = ["hoa", "bang", "loi", "phong", "doc", "moc"]

const AVATAR_FRAME_PATHS: Dictionary = {
	"frame_default": "res://assets/sprites/ui/avatar_frame_default.png",
	"frame_dau_vuong": "res://assets/sprites/ui/avatar_frame_dau_vuong.png",
	"frame_boss_hunter": "res://assets/sprites/ui/avatar_frame_boss_hunter.png",
	"frame_companion_master": "res://assets/sprites/ui/avatar_frame_companion_master.png",
	"frame_guild_conqueror": "res://assets/sprites/ui/avatar_frame_guild_conqueror.png",
	"frame_viem_de": "res://assets/sprites/ui/avatar_frame_viem_de.png"
}

static var _cursor_applied: bool = false
static var _tex_cache: Dictionary = {}
static var _bar_flow_shader: Shader = null
static var _bar_flow_shader_checked: bool = false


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
		if tx != null:
			_tex_cache[path] = tx
			return tx
	if FileAccess.file_exists(path):
		var raw_bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if not raw_bytes.is_empty():
			var img_buf := Image.new()
			var load_err: Error = img_buf.load_png_from_buffer(raw_bytes)
			if load_err != OK and path.to_lower().ends_with(".webp"):
				load_err = img_buf.load_webp_from_buffer(raw_bytes)
			elif load_err != OK and (path.to_lower().ends_with(".jpg") or path.to_lower().ends_with(".jpeg")):
				load_err = img_buf.load_jpg_from_buffer(raw_bytes)
			if load_err == OK and not img_buf.is_empty():
				var itex_buf: ImageTexture = ImageTexture.create_from_image(img_buf)
				_tex_cache[path] = itex_buf
				return itex_buf
		if not MmoPlatform.is_android() and not MmoPlatform.is_ios():
			var abs_path: String = ProjectSettings.globalize_path(path)
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				var itex: ImageTexture = ImageTexture.create_from_image(img)
				_tex_cache[path] = itex
				return itex
	return null


static func make_xianxia_panel_style(variant: String = "xianxia", pad_h: int = 10, pad_v: int = 8, tint: Color = Color.WHITE) -> StyleBox:
	var tex_path: String = TEX_PANEL_XIANXIA
	var margin: float = 22.0
	var min_pad_h: float = 18.0
	var min_pad_v: float = 15.0
	if variant == "boss":
		tex_path = TEX_PANEL_BOSS
		margin = 22.0
	elif variant == "dialogue":
		tex_path = TEX_PANEL_DIALOGUE
		margin = 22.0
	elif variant == "moba_slot":
		tex_path = TEX_MOBA_SLOT
		margin = 14.0
		min_pad_h = 0.0
		min_pad_v = 0.0
	elif variant == "moba_slot_ult":
		tex_path = TEX_MOBA_SLOT_ULT
		margin = 14.0
		min_pad_h = 0.0
		min_pad_v = 0.0
	elif variant == "progress_bg":
		tex_path = TEX_PROGRESS_BG
		margin = 6.0
		min_pad_h = 0.0
		min_pad_v = 0.0

	var tex: Texture2D = get_tex(tex_path)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = margin
		sb.texture_margin_right = margin
		sb.texture_margin_top = margin
		sb.texture_margin_bottom = margin
		sb.content_margin_left = maxf(float(pad_h), min_pad_h)
		sb.content_margin_right = maxf(float(pad_h), min_pad_h)
		sb.content_margin_top = maxf(float(pad_v), min_pad_v)
		sb.content_margin_bottom = maxf(float(pad_v), min_pad_v)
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
	fb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	fb.shadow_size = 3
	fb.shadow_offset = Vector2(0, 2)
	return fb


static func _get_bar_flow_shader() -> Shader:
	if not _bar_flow_shader_checked:
		_bar_flow_shader_checked = true
		if ResourceLoader.exists(SHADER_BAR_FLOW):
			_bar_flow_shader = load(SHADER_BAR_FLOW) as Shader
	return _bar_flow_shader


static func _is_stylebox_transparent(sb: StyleBox) -> bool:
	if sb == null or sb is StyleBoxEmpty:
		return true
	if sb is StyleBoxFlat:
		var fl: StyleBoxFlat = sb as StyleBoxFlat
		return fl.bg_color.a <= 0.01 and fl.border_color.a <= 0.01
	return false


static func apply_bar_shimmer(bar: ProgressBar, bar_col: Color, speed: float = 1.4, strength: float = 0.24) -> void:
	if bar == null or DisplayServer.get_name() == "headless":
		return
	var sh: Shader = _get_bar_flow_shader()
	if sh == null:
		return

	# Bảo vệ nền thanh tiến độ: vì ui_bar_flow.gdshader tô toàn bộ CanvasItem theo bar_color,
	# tách lớp nền không trong suốt (nếu có) ra Panel phía sau (use_parent_material = false)
	# để shader chỉ chảy sáng trên phần fill!
	var existing_bg: Node = bar.get_node_or_null("_ShimmerBgBackdrop")
	var cur_bg_sb: StyleBox = bar.get_theme_stylebox("background")
	if existing_bg == null and not _is_stylebox_transparent(cur_bg_sb):
		var bg_panel := Panel.new()
		bg_panel.name = "_ShimmerBgBackdrop"
		bg_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_panel.show_behind_parent = true
		bg_panel.use_parent_material = false
		bg_panel.add_theme_stylebox_override("panel", cur_bg_sb.duplicate())
		bar.add_child(bg_panel)
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	elif existing_bg != null:
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())

	var mat: ShaderMaterial = null
	if bar.material is ShaderMaterial and (bar.material as ShaderMaterial).shader == sh:
		mat = bar.material as ShaderMaterial
	else:
		mat = ShaderMaterial.new()
		mat.shader = sh
		bar.material = mat

	mat.set_shader_parameter("bar_color", bar_col)
	mat.set_shader_parameter("flow_speed", speed)
	mat.set_shader_parameter("sheen_strength", strength)


static func style_progress_bar(
	bar: ProgressBar,
	fill_col: Color,
	bg_col: Color = Color(0.04, 0.06, 0.10, 0.92),
	border_col: Color = Color("#2C3E50"),
	use_shimmer: bool = false,
	shimmer_speed: float = 1.4,
	shimmer_strength: float = 0.24
) -> void:
	if bar == null:
		return
	var bg_transparent: bool = (bg_col.a <= 0.01 and border_col.a <= 0.01)
	var bg_sb: StyleBox
	if bg_transparent:
		bg_sb = StyleBoxEmpty.new()
	else:
		var bg := StyleBoxFlat.new()
		bg.bg_color = bg_col
		bg.border_color = border_col
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(3)
		bg.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
		bg.shadow_size = 2
		bg.shadow_offset = Vector2(0, 1)
		bg_sb = bg

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.border_width_top = 1
	fill.border_color = Color(
		minf(1.0, fill_col.r + 0.30),
		minf(1.0, fill_col.g + 0.30),
		minf(1.0, fill_col.b + 0.28),
		minf(fill_col.a, 0.72)
	)
	fill.set_corner_radius_all(2)

	var shimmer_bg: Panel = bar.get_node_or_null("_ShimmerBgBackdrop") as Panel
	if shimmer_bg != null:
		shimmer_bg.add_theme_stylebox_override("panel", bg_sb)
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	else:
		bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fill)

	if use_shimmer:
		apply_bar_shimmer(bar, fill_col, shimmer_speed, shimmer_strength)
	elif bar.material is ShaderMaterial:
		var cur_mat: ShaderMaterial = bar.material as ShaderMaterial
		if cur_mat.shader == _get_bar_flow_shader():
			cur_mat.set_shader_parameter("bar_color", fill_col)


static func make_rarity_card_style(rarity_id: String, highlight: bool = false) -> StyleBoxFlat:
	var rcol: Color = EquipmentSystem.get_rarity_color(rarity_id)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.14, 0.94) if not highlight else Color(0.11, 0.14, 0.20, 0.98)
	sb.border_color = rcol
	sb.set_border_width_all(2 if highlight else 1)
	sb.border_width_top = 3 if highlight else 2
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	sb.shadow_color = Color(rcol.r * 0.22, rcol.g * 0.22, rcol.b * 0.22, 0.42) if highlight else Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 4 if highlight else 3
	sb.shadow_offset = Vector2(0, 2)
	sb.anti_aliasing = true
	return sb


static func make_beveled_card_style(
	bg_col: Color,
	border_col: Color,
	border_w: int = 1,
	corner_r: int = 5,
	pad_h: int = 8,
	pad_v: int = 6,
	accent_left_w: int = 3
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.border_width_left = maxi(border_w, accent_left_w)
	sb.border_width_top = maxi(border_w, 2)
	sb.set_corner_radius_all(corner_r)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	sb.shadow_color = Color(border_col.r * 0.14, border_col.g * 0.14, border_col.b * 0.16, 0.45)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.anti_aliasing = true
	return sb


static func get_avatar_frame_tex(frame_id: String) -> Texture2D:
	var key: String = frame_id.strip_edges()
	if key != "" and not AVATAR_FRAME_PATHS.has(key):
		var prefixed: String = "frame_" + key
		if AVATAR_FRAME_PATHS.has(prefixed):
			key = prefixed
	var path: String = str(AVATAR_FRAME_PATHS.get(key, AVATAR_FRAME_PATHS["frame_default"]))
	var tx: Texture2D = get_tex(path)
	if tx != null:
		return tx
	return get_tex(str(AVATAR_FRAME_PATHS["frame_default"]))


static func get_element_portrait_tex(element_id: String) -> Texture2D:
	var el: String = element_id.strip_edges().to_lower()
	if el in ELEMENT_PORTRAIT_IDS:
		return get_tex("res://assets/sprites/ui/portrait_el_%s.png" % el)
	return null


static func get_hero_portrait_tex(prof: PlayerProfile) -> Texture2D:
	if prof == null:
		return get_tex(PORTRAIT_YOUTH)
	if prof.element_id != "":
		var t_el: Texture2D = get_element_portrait_tex(prof.element_id)
		if t_el != null:
			return t_el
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
	if border_w > 0 and bg.a >= 0.45 and margin >= 4:
		sb.border_width_top = border_w + 1
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	if bg.a > 0.15:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		sb.shadow_size = 3
		sb.shadow_offset = Vector2(0, 2)
	sb.anti_aliasing = true
	return sb


static var _frame0_tex_cache: Dictionary = {}


static func get_sprite_frame0_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _frame0_tex_cache.has(path):
		return _frame0_tex_cache[path] as Texture2D
	var raw_tex: Texture2D = get_tex(path)
	if raw_tex == null:
		return null
	var w: int = raw_tex.get_width()
	var h: int = raw_tex.get_height()
	if w > 0 and h > 0:
		var meta: Dictionary = SpriteAnimHelper.inspect_sheet(raw_tex, "npc" if float(w) / float(h) >= 2.5 else "companion", 1, 1)
		var hf: int = maxi(1, int(meta.get("hframes", 1)))
		var vf: int = maxi(1, int(meta.get("vframes", 1)))
		if hf > 1 or vf > 1:
			var cw: int = maxi(1, int(meta.get("cell_w", w / hf)))
			var ch: int = maxi(1, int(meta.get("cell_h", h / vf)))
			var at := AtlasTexture.new()
			at.atlas = raw_tex
			at.region = Rect2(0, 0, cw, ch)
			_frame0_tex_cache[path] = at
			return at
	_frame0_tex_cache[path] = raw_tex
	return raw_tex


static func get_skill_icon_tex(skill_id: String) -> Texture2D:
	var sdef: Dictionary = MmoDatabase.get_skill_def(skill_id)
	var p: String = str(sdef.get("icon", ""))
	var tx: Texture2D = get_tex(p)
	if tx != null:
		return tx
	if skill_id.begins_with("fskill_"):
		var fid: String = skill_id.substr(7)
		var f_tex: Texture2D = get_sprite_frame0_tex("res://assets/sprites/vfx/flame_%s.png" % fid)
		if f_tex != null:
			return f_tex
	return get_tex("res://assets/sprites/icons/skill_toai_thach.png")


static func get_equipment_icon_tex(template_id: String, slot_id: String = "") -> Texture2D:
	var p: String = MmoDatabase.get_equipment_icon_path(template_id, slot_id)
	return get_tex(p)


static func get_item_icon_tex(item_id: String) -> Texture2D:
	var p: String = MmoDatabase.get_item_icon_path(item_id)
	return get_tex(p)


static func apply_pixel_crosshair(enabled: bool = true) -> void:
	if DisplayServer.get_name() == "headless" or MmoPlatform.is_mobile():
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


static func find_best_owned_pill(inv: Dictionary, want_type: String, fallback_id: String = "") -> String:
	var best_id: String = ""
	var best_power: float = -1.0
	for iid_v in inv.keys():
		var iid: String = str(iid_v)
		if int(inv.get(iid_v, 0)) <= 0:
			continue
		var idef: Dictionary = MmoDatabase.get_item_def(iid)
		var itype: String = str(idef.get("type", ""))
		if itype == want_type or (fallback_id != "" and iid == fallback_id):
			var power: float = 0.0
			if want_type == "consumable_hp":
				power = float(idef.get("heal_hp", 75.0))
			else:
				power = float(idef.get("restore_qi", idef.get("heal_qi", 55.0)))
			if power > best_power:
				best_power = power
				best_id = iid
	return best_id


static func count_owned_pills_of_type(inv: Dictionary, want_type: String, fallback_id: String = "") -> int:
	var total: int = 0
	for iid_v in inv.keys():
		var iid: String = str(iid_v)
		var cnt: int = int(inv.get(iid_v, 0))
		if cnt <= 0:
			continue
		var idef: Dictionary = MmoDatabase.get_item_def(iid)
		var itype: String = str(idef.get("type", ""))
		if itype == want_type or (fallback_id != "" and iid == fallback_id):
			total += cnt
	return total


static func play_ui_sfx(sfx_name: String = "ui_click", pitch_jitter: float = 0.04) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if MmoAudioManager != null and MmoAudioManager.has_method("play_sfx"):
		MmoAudioManager.play_sfx(sfx_name, pitch_jitter)


static func animate_modal_open(modal: Control) -> void:
	if modal == null or not is_instance_valid(modal):
		return
	modal.visible = true
	if DisplayServer.get_name() == "headless" or not modal.is_inside_tree():
		modal.modulate = Color.WHITE
		modal.scale = Vector2.ONE
		return
	var target_w: float = maxf(modal.size.x, absf(modal.offset_right - modal.offset_left))
	var target_h: float = maxf(modal.size.y, absf(modal.offset_bottom - modal.offset_top))
	modal.pivot_offset = Vector2(target_w * 0.5, target_h * 0.5)
	modal.modulate = Color(1.0, 1.0, 1.0, 0.0)
	modal.scale = Vector2(0.95, 0.95)
	var tw: Tween = modal.create_tween()
	tw.set_parallel(true)
	tw.tween_property(modal, "modulate:a", 1.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(modal, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _collect_scroll_containers(node: Node, out: Array) -> void:
	if node == null:
		return
	if node is ScrollContainer:
		out.append(node)
	for ch in node.get_children():
		_collect_scroll_containers(ch, out)


static func save_scroll_positions(root: Node) -> Dictionary:
	var saved: Dictionary = {}
	var list: Array = []
	_collect_scroll_containers(root, list)
	for i in range(list.size()):
		var sc: ScrollContainer = list[i] as ScrollContainer
		saved[i] = Vector2i(sc.scroll_horizontal, sc.scroll_vertical)
	return saved


static func restore_scroll_positions(root: Node, saved: Dictionary) -> void:
	if root == null or saved.is_empty():
		return
	var list: Array = []
	_collect_scroll_containers(root, list)
	for i in range(list.size()):
		if saved.has(i):
			var sc: ScrollContainer = list[i] as ScrollContainer
			var pos: Vector2i = saved[i] as Vector2i
			sc.scroll_horizontal = pos.x
			sc.scroll_vertical = pos.y
			sc.set_deferred("scroll_vertical", pos.y)


static func get_action_key_short(action_name: String, fallback: String) -> String:
	return MmoClientPrefs.get_action_key_label(action_name, fallback)
