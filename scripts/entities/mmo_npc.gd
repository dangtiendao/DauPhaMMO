class_name MmoNpcNode
extends Node2D
## Nhân Vật NPC Cốt Truyện & Ủy Thác trên Thế Giới Mở MMO (Sprint 2.6):
## - Hiển thị Sprite HD 1-frame (92x96..108x112) + Bóng tiếp đất + Nhịp thở nhẹ.
## - Dấu [!] (Vàng — Nhiệm Vụ Chính), [?] (Lục — Trả Ủy Thác / Hoàn tất) hoặc [✦] (Lam — Dẫn đường / Ủy Thác)
##   tự động cập nhật theo tiến trình cốt truyện riêng của từng người chơi!
## - Hiện gợi ý "[V] Đối Thoại" khi Đấu Giả bước vào tầm tương tác.

var npc_id: String = ""
var npc_name: String = ""
var npc_title: String = ""
var default_role: String = ""
var sprite_path: String = ""

var marker_symbol: String = ""
var marker_color: Color = Color("#FFD166")
var has_main_marker: bool = false
var is_player_near: bool = false
var is_mouse_hovered: bool = false

var body_sprite: Sprite2D
var npc_motion_mat: ShaderMaterial = null
var name_lbl: Label
var title_lbl: Label
var marker_lbl: Label
var prompt_lbl: Label
var _base_sprite_y: float = -44.0
var _npc_anim_meta: Dictionary = {}
var _t: float = 0.0


func setup_from_def(ndef: Dictionary) -> void:
	npc_id = str(ndef.get("id", ""))
	npc_name = str(ndef.get("name", "Tiền Bối"))
	npc_title = str(ndef.get("title", ""))
	default_role = str(ndef.get("default_role", ""))
	sprite_path = str(ndef.get("sprite", "res://assets/sprites/npcs/npc_duoc_lao.png"))
	name = "Npc_" + npc_id

	var p_arr: Array = ndef.get("pos", [1280, 860])
	if p_arr.size() >= 2:
		position = Vector2(float(p_arr[0]), float(p_arr[1]))

	_build_visuals()


func _build_visuals() -> void:
	WorldVisualPolish.attach_contact_shadow(self, 1.05, 0.85, 6.0, 0.78)

	body_sprite = Sprite2D.new()
	var tex: Texture2D = MmoUiStyle.get_tex(sprite_path)
	if tex != null:
		_npc_anim_meta = SpriteAnimHelper.inspect_sheet(tex, "npc", 1, 1)
		SpriteAnimHelper.apply_to_sprite(body_sprite, tex, _npc_anim_meta, 0.0)
		var cell_h: float = float(_npc_anim_meta.get("cell_h", tex.get_height()))
		var norm_sc: float = clampf(96.0 / maxf(1.0, cell_h), 0.65, 1.0) if cell_h >= 120.0 else 1.0
		body_sprite.scale = Vector2(norm_sc, norm_sc)
		_base_sprite_y = 0.0
	else:
		body_sprite.position = Vector2(0.0, _base_sprite_y)
	add_child(body_sprite)

	if DisplayServer.get_name() != "headless" and body_sprite != null:
		npc_motion_mat = VfxAssets.create_char_motion_material(Color("#72EFDD"), 0.0055, 0.0)
		if npc_motion_mat != null:
			npc_motion_mat.set_shader_parameter("hframes", float(body_sprite.hframes))
			npc_motion_mat.set_shader_parameter("vframes", float(body_sprite.vframes))
			body_sprite.material = npc_motion_mat
			_update_npc_rim_glow()

	var eff_cell_h: float = float(_npc_anim_meta.get("cell_h", 96)) * (body_sprite.scale.y if body_sprite != null else 1.0)
	var top_head: float = -eff_cell_h - 4.0

	name_lbl = Label.new()
	name_lbl.text = npc_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.custom_minimum_size = Vector2(240, 0)
	name_lbl.position = Vector2(-120, top_head - 22.0)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	name_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	name_lbl.add_theme_constant_override("outline_size", 4)
	add_child(name_lbl)

	title_lbl = Label.new()
	title_lbl.text = "<%s>" % npc_title if npc_title != "" else ""
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.custom_minimum_size = Vector2(260, 0)
	title_lbl.position = Vector2(-130, top_head - 5.0)
	title_lbl.add_theme_font_size_override("font_size", 10)
	title_lbl.add_theme_color_override("font_color", Color("#72EFDD"))
	title_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	title_lbl.add_theme_constant_override("outline_size", 3)
	add_child(title_lbl)

	marker_lbl = Label.new()
	marker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker_lbl.custom_minimum_size = Vector2(60, 0)
	marker_lbl.position = Vector2(-30, top_head - 54.0)
	marker_lbl.add_theme_font_size_override("font_size", 24)
	marker_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	marker_lbl.add_theme_constant_override("outline_size", 5)
	marker_lbl.visible = false
	add_child(marker_lbl)

	prompt_lbl = Label.new()
	prompt_lbl.text = "[V / Click] Đối Thoại — %s" % npc_name
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.custom_minimum_size = Vector2(320, 0)
	prompt_lbl.position = Vector2(-160, 14.0)
	prompt_lbl.add_theme_font_size_override("font_size", 12)
	prompt_lbl.add_theme_color_override("font_color", Color("#80ED99"))
	prompt_lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
	prompt_lbl.add_theme_constant_override("outline_size", 4)
	prompt_lbl.visible = false
	add_child(prompt_lbl)


func update_quest_marker(prof_dict: Dictionary) -> void:
	marker_symbol = ""
	has_main_marker = false
	marker_color = Color("#FFD166")

	var main_idx: int = int(prof_dict.get("main_quest_index", 0))
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(main_idx)
	var flags: Dictionary = prof_dict.get("story_flags", {}) as Dictionary

	if not plan.is_empty():
		var target_npc: String = str(plan.get("npc_id", ""))
		var q_mode: String = str(plan.get("mode", "dialogue"))
		var q_prog: int = int(prof_dict.get("main_quest_progress", 0))
		var q_req: int = maxi(1, int(plan.get("target_count", 1)))
		if target_npc == npc_id:
			if q_mode == "kill_mobs" and q_prog >= q_req:
				marker_symbol = "?"
				marker_color = Color("#80ED99")
			else:
				marker_symbol = "!"
				marker_color = Color("#FFD166")
			has_main_marker = true
		elif npc_id == "npc_duoc_lao" or npc_id.find("duoc_lao") != -1:
			marker_symbol = "✦"
			marker_color = Color("#72EFDD")

	if npc_id == "npc_uy_thac" or npc_id.find("uy_thac") != -1 or default_role == "bounty":
		var abid: String = str(prof_dict.get("active_bounty_id", ""))
		if abid != "":
			var bdef: Dictionary = StoryQuestDirector.get_bounty_def(abid)
			var bprog: int = int(prof_dict.get("bounty_progress", 0))
			if bprog >= int(bdef.get("target_count", 1)):
				marker_symbol = "?"
				marker_color = Color("#80ED99")
			else:
				marker_symbol = "…"
				marker_color = Color("#94A3B8")
		else:
			marker_symbol = "!"
			marker_color = Color("#4CC9F0")
	elif (npc_id == "npc_huan_nhi" or npc_id == "npc_v1_huan_nhi") and not has_main_marker and not flags.has("huan_nhi_gift"):
		marker_symbol = "!"
		marker_color = Color("#FFAFCC")

	if marker_lbl != null:
		marker_lbl.visible = (marker_symbol != "")
		marker_lbl.text = marker_symbol
		marker_lbl.add_theme_color_override("font_color", marker_color)
	_update_npc_rim_glow()
	queue_redraw()


func _update_npc_rim_glow() -> void:
	if npc_motion_mat == null:
		return
	if is_mouse_hovered:
		npc_motion_mat.set_shader_parameter("rim_color", Color("#FFD166"))
		npc_motion_mat.set_shader_parameter("rim_strength", 0.55)
	elif is_player_near:
		npc_motion_mat.set_shader_parameter("rim_color", Color("#80ED99"))
		npc_motion_mat.set_shader_parameter("rim_strength", 0.35)
	elif has_main_marker:
		npc_motion_mat.set_shader_parameter("rim_color", Color("#FFD166"))
		npc_motion_mat.set_shader_parameter("rim_strength", 0.22)
	else:
		npc_motion_mat.set_shader_parameter("rim_strength", 0.0)


func _refresh_prompt_and_tint() -> void:
	if prompt_lbl != null:
		prompt_lbl.visible = is_player_near or is_mouse_hovered
	if body_sprite != null:
		body_sprite.modulate = Color(1.12, 1.10, 1.04) if is_mouse_hovered else Color.WHITE
	_update_npc_rim_glow()


func set_player_near(near: bool) -> void:
	if is_player_near == near:
		return
	is_player_near = near
	_refresh_prompt_and_tint()
	queue_redraw()


func set_mouse_hovered(hovered: bool) -> void:
	if is_mouse_hovered == hovered:
		return
	is_mouse_hovered = hovered
	_refresh_prompt_and_tint()
	queue_redraw()


func contains_world_point(world_pt: Vector2) -> bool:
	var dx: float = world_pt.x - global_position.x
	var dy: float = world_pt.y - global_position.y
	return absf(dx) <= 42.0 and dy >= -110.0 and dy <= 18.0


func _process(delta: float) -> void:
	_t += delta
	if body_sprite != null:
		var total_f: int = maxi(1, body_sprite.hframes * body_sprite.vframes)
		if total_f > 1:
			body_sprite.frame = int(floor(_t * 4.5)) % total_f
		body_sprite.position.y = _base_sprite_y + sin(_t * 2.4) * 1.4
	if marker_lbl != null and marker_lbl.visible:
		var eff_ch: float = float(_npc_anim_meta.get("cell_h", 96)) * (body_sprite.scale.y if body_sprite != null else 1.0)
		var top_head: float = -eff_ch - 4.0
		marker_lbl.position.y = top_head - 54.0 + sin(_t * 5.0) * 4.0
	if has_main_marker or is_player_near or is_mouse_hovered:
		queue_redraw()


func _draw() -> void:
	if has_main_marker or is_player_near or is_mouse_hovered:
		draw_set_transform(Vector2(0.0, 8.0), 0.0, Vector2(1.0, 0.42))
		var r: float = 28.0 + sin(_t * 4.5) * 3.0
		if is_mouse_hovered:
			var hover_r: float = 34.0 + sin(_t * 6.0) * 2.5
			draw_circle(Vector2.ZERO, hover_r * 0.92, Color(1.0, 0.85, 0.36, 0.18 + 0.06 * sin(_t * 5.0)))
			draw_arc(Vector2.ZERO, hover_r, 0.0, TAU, 32, Color(1.0, 0.86, 0.40, 0.90), 2.6)
		if has_main_marker or is_player_near:
			var col: Color = Color("#FFD166") if has_main_marker else Color("#80ED99")
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.72), 2.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
