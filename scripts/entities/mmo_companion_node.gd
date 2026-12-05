class_name MmoCompanionNode
extends Node2D
## Linh Thú / Khôi Lỗi Đồng Hành (Boss-Unlocked Companion) lơ lửng theo sau Đấu Giả trên bản đồ MMO:
## - Chỉ hiển thị khi Đấu Giả đã hạ Boss mở khóa và trang bị Đồng Hành hợp lệ.
## - Tự động chuẩn hóa kích thước sprite (~44px), lơ lửng mượt theo hướng quay của chủ nhân,
##   phát hào quang linh khí + 2 linh châu xoay quỹ đạo và lao kích (assist lunge) khi hỗ trợ chiến đấu.

const FALLBACK_ICON_PATH: String = "res://assets/sprites/icons/skill_hoa_lien.png"
const TARGET_MAX_DIM: float = 44.0
const LUNGE_DURATION: float = 0.28
const LUNGE_DISTANCE: float = 34.0
const BASE_OFFSET_X: float = 38.0
const BASE_OFFSET_Y: float = -34.0

static var _tex_cache: Dictionary = {}

var companion_id: String = ""
var companion_def: Dictionary = {}
var _orbit_time: float = 0.0
var _lunge_timer: float = 0.0
var _lunge_offset: Vector2 = Vector2.ZERO
var _accent_color: Color = Color("#FFD166")
var _anim_meta: Dictionary = {}

var _sprite: Sprite2D = null
var _name_label: Label = null
var _current_side_x: float = -BASE_OFFSET_X


func _init() -> void:
	visible = false
	z_index = 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ensure_nodes() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "CompanionSprite"
		_sprite.centered = true
		_sprite.scale = Vector2(0.46, 0.46)
		add_child(_sprite)

	if _name_label == null:
		_name_label = Label.new()
		_name_label.name = "CompanionNameLabel"
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.custom_minimum_size = Vector2(200.0, 0.0)
		_name_label.position = Vector2(-100.0, -40.0)
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_label.add_theme_font_size_override("font_size", 10)
		_name_label.add_theme_color_override("font_color", _accent_color)
		_name_label.add_theme_color_override("font_outline_color", Color("#05060A"))
		_name_label.add_theme_constant_override("outline_size", 3)
		add_child(_name_label)


func configure(comp_id: String) -> void:
	if comp_id == "":
		visible = false
		companion_id = ""
		companion_def = {}
		_lunge_timer = 0.0
		_lunge_offset = Vector2.ZERO
		return

	var cdef: Dictionary = MmoDatabase.get_companion_def(comp_id)
	if cdef.is_empty():
		visible = false
		companion_id = ""
		companion_def = {}
		_lunge_timer = 0.0
		_lunge_offset = Vector2.ZERO
		return

	_ensure_nodes()

	var is_same_visible: bool = (comp_id == companion_id and visible and _sprite != null and _sprite.texture != null and not companion_def.is_empty())
	if is_same_visible:
		return

	companion_id = comp_id
	companion_def = cdef

	var col_hex: String = str(companion_def.get("color_hex", "#FFD166")).strip_edges()
	if col_hex != "" and Color.html_is_valid(col_hex):
		_accent_color = Color(col_hex)
	else:
		_accent_color = Color("#FFD166")

	var icon_path: String = str(companion_def.get("anim_sheet", companion_def.get("icon_path", ""))).strip_edges()
	var tex: Texture2D = _load_companion_texture(icon_path)
	var scaled_h: float = TARGET_MAX_DIM
	if _sprite != null:
		_sprite.texture = tex
		if tex != null:
			_anim_meta = SpriteAnimHelper.inspect_sheet(tex, "companion", 1, 1)
			var hf: int = maxi(1, int(_anim_meta.get("hframes", 1)))
			var vf: int = maxi(1, int(_anim_meta.get("vframes", 1)))
			_sprite.hframes = hf
			_sprite.vframes = vf
			_sprite.frame = 0
			var cell_w: float = float(_anim_meta.get("cell_w", tex.get_width()))
			var cell_h: float = float(_anim_meta.get("cell_h", tex.get_height()))
			var max_dim: float = maxf(cell_w, cell_h)
			if max_dim > 1.0:
				var fit_scale: float = clampf(TARGET_MAX_DIM / max_dim, 0.04, 1.5)
				_sprite.scale = Vector2(fit_scale, fit_scale)
				scaled_h = cell_h * fit_scale
			else:
				_sprite.scale = Vector2(0.46, 0.46)
		else:
			_sprite.scale = Vector2(0.46, 0.46)

	if _name_label != null:
		var short_name: String = _resolve_short_name(companion_def)
		_name_label.text = "🐉 " + short_name
		_name_label.add_theme_color_override("font_color", _accent_color)
		var label_y: float = -maxf(22.0, scaled_h * 0.5) - 18.0
		_name_label.position = Vector2(-100.0, label_y)

	var flip_side: bool = _get_owner_flip_side()
	if flip_side:
		_current_side_x = BASE_OFFSET_X
	else:
		_current_side_x = -BASE_OFFSET_X
	position = Vector2(_current_side_x, BASE_OFFSET_Y)

	visible = true
	queue_redraw()


func trigger_assist_lunge(dir: Vector2) -> void:
	if not visible or companion_id == "":
		return
	var lunge_dir: Vector2 = dir
	if lunge_dir.length_squared() < 0.0001:
		if _get_owner_flip_side():
			lunge_dir = Vector2.LEFT
		else:
			lunge_dir = Vector2.RIGHT
	_lunge_timer = LUNGE_DURATION
	_lunge_offset = lunge_dir.normalized() * LUNGE_DISTANCE


func _process(delta: float) -> void:
	if not visible or companion_id == "":
		return

	_orbit_time += delta

	var lunge: Vector2 = Vector2.ZERO
	if _lunge_timer > 0.0:
		_lunge_timer = maxf(0.0, _lunge_timer - delta)
		if _lunge_timer > 0.0:
			var prog: float = 1.0 - clampf(_lunge_timer / LUNGE_DURATION, 0.0, 1.0)
			var lunge_factor: float = 0.0
			if prog < 0.28:
				lunge_factor = prog / 0.28
			else:
				var back_t: float = (prog - 0.28) / 0.72
				lunge_factor = (1.0 - back_t) * (1.0 - back_t)
			lunge = _lunge_offset * lunge_factor
		else:
			_lunge_offset = Vector2.ZERO

	var bob: float = sin(_orbit_time * 3.4) * 5.0
	var flip_side: bool = _get_owner_flip_side()
	var target_side_x: float = -BASE_OFFSET_X
	if flip_side:
		target_side_x = BASE_OFFSET_X
	_current_side_x = lerpf(_current_side_x, target_side_x, minf(1.0, delta * 10.0))

	position = Vector2(_current_side_x, BASE_OFFSET_Y + bob) + lunge

	if _sprite != null:
		var total_f: int = maxi(1, _sprite.hframes * _sprite.vframes)
		if total_f > 1:
			var cfps: float = 13.5 if _lunge_timer > 0.0 else 8.5
			_sprite.frame = int(floor(_orbit_time * cfps)) % total_f
		if _lunge_timer > 0.0 and absf(_lunge_offset.x) > 1.0:
			_sprite.flip_h = _lunge_offset.x < 0.0
		else:
			_sprite.flip_h = flip_side
		var tilt: float = sin(_orbit_time * 2.2) * 0.05
		if _lunge_timer > 0.0:
			if _sprite.flip_h:
				tilt -= 0.16
			else:
				tilt += 0.16
		_sprite.rotation = tilt

	var parent_node: Node = get_parent()
	if parent_node != null and "is_dead" in parent_node and bool(parent_node.get("is_dead")):
		modulate = Color(0.55, 0.55, 0.65, 0.45)
	else:
		modulate = Color.WHITE

	queue_redraw()


func _draw() -> void:
	if not visible or companion_id == "":
		return

	var pulse: float = 0.5 + 0.5 * sin(_orbit_time * 4.2)
	var lunge_boost: float = 0.0
	if _lunge_timer > 0.0:
		lunge_boost = clampf(_lunge_timer / LUNGE_DURATION, 0.0, 1.0)

	# Vòng hào quang linh khí dịu nhẹ quanh Đồng Hành
	var halo_r: float = 22.0 + pulse * 1.8 + lunge_boost * 4.5
	var glow_fill := Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.12 + pulse * 0.06 + lunge_boost * 0.14)
	draw_circle(Vector2.ZERO, halo_r - 1.0, glow_fill)

	var ring_col := Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.42 + pulse * 0.18 + lunge_boost * 0.25)
	draw_arc(Vector2.ZERO, halo_r, 0.0, TAU, 32, ring_col, 1.8, true)

	var inner_col := Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.24 + pulse * 0.10)
	var arc_rot: float = _orbit_time * 1.6
	draw_arc(Vector2.ZERO, halo_r - 4.0, arc_rot, arc_rot + PI * 0.65, 16, inner_col, 1.2, true)
	draw_arc(Vector2.ZERO, halo_r - 4.0, arc_rot + PI, arc_rot + PI * 1.65, 16, inner_col, 1.2, true)

	# Dư ảnh lao kích khi Đồng Hành xuất chiêu hỗ trợ
	if lunge_boost > 0.05 and _lunge_offset.length_squared() > 1.0:
		var streak_col := Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.45 * lunge_boost)
		draw_line(-_lunge_offset.normalized() * 18.0 * lunge_boost, Vector2.ZERO, streak_col, 3.0, true)

	# 2 linh châu xoay quỹ đạo trong sắc màu đặc trưng của Đồng Hành
	var core_col: Color = _accent_color.lightened(0.55)
	for i in range(2):
		var ang: float = _orbit_time * 2.6 + float(i) * PI
		var mote_pos := Vector2(cos(ang) * 26.0, sin(ang) * 14.0)
		var trail_ang: float = ang - 0.32
		var trail_pos := Vector2(cos(trail_ang) * 26.0, sin(trail_ang) * 14.0)
		draw_circle(trail_pos, 2.2, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.28))
		draw_circle(mote_pos, 4.6, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.34))
		draw_circle(mote_pos, 2.4, Color(core_col.r, core_col.g, core_col.b, 0.92))


func _get_owner_flip_side() -> bool:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return false
	if "body_sprite" in parent_node:
		var bs: Variant = parent_node.get("body_sprite")
		if bs is Sprite2D:
			return (bs as Sprite2D).flip_h
	if "target_facing_left" in parent_node:
		return bool(parent_node.get("target_facing_left"))
	return false


func _load_companion_texture(icon_path: String) -> Texture2D:
	if icon_path != "":
		if _tex_cache.has(icon_path):
			var cached: Variant = _tex_cache[icon_path]
			if cached is Texture2D:
				return cached as Texture2D
		if ResourceLoader.exists(icon_path):
			var loaded: Texture2D = load(icon_path) as Texture2D
			if loaded != null:
				_tex_cache[icon_path] = loaded
				return loaded

	if _tex_cache.has(FALLBACK_ICON_PATH):
		var cached_fb: Variant = _tex_cache[FALLBACK_ICON_PATH]
		if cached_fb is Texture2D:
			return cached_fb as Texture2D
	if ResourceLoader.exists(FALLBACK_ICON_PATH):
		var fb_tex: Texture2D = load(FALLBACK_ICON_PATH) as Texture2D
		if fb_tex != null:
			_tex_cache[FALLBACK_ICON_PATH] = fb_tex
			return fb_tex
	return null


func _resolve_short_name(cdef: Dictionary) -> String:
	var explicit_short: String = str(cdef.get("short_name", "")).strip_edges()
	if explicit_short != "":
		return explicit_short
	var full_name: String = str(cdef.get("name", "")).strip_edges()
	if full_name == "":
		return "Linh Thú"
	var dot_idx: int = full_name.find("·")
	if dot_idx >= 0:
		var tail_name: String = full_name.substr(dot_idx + 1).strip_edges()
		if tail_name != "":
			return tail_name
	if full_name.length() > 26:
		return full_name.substr(0, 24).strip_edges() + "…"
	return full_name
