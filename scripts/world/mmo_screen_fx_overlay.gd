class_name MmoScreenFxOverlay
extends CanvasLayer
## Lớp Hậu Kỳ Toàn Màn Hình Post-FX 3.0 cho DauPhaMMO (Sprint 5 — GL Compatibility 60–144 FPS):
## - Layer = 6: nằm TRÊN bản đồ/nhân vật/hạt thời tiết nhưng DƯỚI MmoHud (layer 10) nên không làm mờ UI!
## - 1. screen_post_fx.gdshader: Radial Vignette mượt, Soft Bloom nhẹ, Color Grading theo từng Khu Vực & nhịp tim đỏ Low-HP.
## - 2. space_shockwave.gdshader: Sóng biến dạng không gian khi thi triển Tuyệt Kỹ / Boss Hazard.
## - 3. Chớp Sáng Additive khi nổ Hỏa Liên / Đột Phá / Đan Văn.

const SHADER_POST_FX_PATH: String = "res://assets/shaders/screen_post_fx.gdshader"
const ZONE_LERP_DURATION: float = 0.60

var post_fx_rect: ColorRect
var post_fx_mat: ShaderMaterial
var shockwave_rect: ColorRect
var shockwave_mat: ShaderMaterial
var flash_rect: ColorRect
var fade_rect: ColorRect

var sw_active: bool = false
var sw_elapsed: float = 0.0
var sw_duration: float = 0.40
var sw_world_pos: Vector2 = Vector2.ZERO
var sw_screen_centered: bool = false
var sw_max_radius_uv: float = 0.45
var sw_max_force: float = 0.05
var sw_tint: Color = Color("#72EFDD")

var fl_elapsed: float = 0.0
var fl_duration: float = 0.0
var fl_peak_alpha: float = 0.0
var fl_color: Color = Color.WHITE

var fade_elapsed: float = 0.0
var fade_duration: float = 0.0
var fade_start_alpha: float = 0.78

var _t_sec: float = 0.0
var _post_fx_active: bool = true

# Trạng thái nội suy mượt 0.6s khi chuyển bản đồ giữa 61 Khu Vực Quyển I-V
var _has_init_grade: bool = false
var _last_zone_id: String = ""
var _zone_lerp_elapsed: float = ZONE_LERP_DURATION

var _from_grade: Vector3 = Vector3(1.0, 1.0, 1.0)
var _cur_grade: Vector3 = Vector3(1.0, 1.0, 1.0)
var _target_grade: Vector3 = Vector3(1.0, 1.0, 1.0)

var _from_vig: float = 0.22
var _cur_vig: float = 0.22
var _target_vig: float = 0.22

var _from_bloom: float = 0.14
var _cur_bloom: float = 0.14
var _target_bloom: float = 0.14

var _from_ink_wash: float = 0.0
var _cur_ink_wash: float = 0.0
var _target_ink_wash: float = 0.0

var _from_vibrance: float = 0.08
var _cur_vibrance: float = 0.08
var _target_vibrance: float = 0.08

var _from_edge_tint: Color = Color(0.03, 0.05, 0.10, 1.0)
var _cur_edge_tint: Color = Color(0.03, 0.05, 0.10, 1.0)
var _target_edge_tint: Color = Color(0.03, 0.05, 0.10, 1.0)

var _from_glow_col: Color = Color(0.20, 0.80, 0.72, 1.0)
var _cur_glow_col: Color = Color(0.20, 0.80, 0.72, 1.0)
var _target_glow_col: Color = Color(0.20, 0.80, 0.72, 1.0)

var _from_glow_base: float = 0.0
var _cur_glow_base: float = 0.0
var _target_glow_base: float = 0.0

var _from_glow_amp: float = 0.0
var _cur_glow_amp: float = 0.0
var _target_glow_amp: float = 0.0

var _target_glow_freq: float = 2.0


func _ready() -> void:
	layer = 6
	name = "MmoScreenFxOverlay"

	post_fx_rect = ColorRect.new()
	post_fx_rect.name = "PostFxOverlayRect"
	post_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_fx_rect.color = Color.WHITE
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(SHADER_POST_FX_PATH):
		var sh: Shader = load(SHADER_POST_FX_PATH)
		if sh != null:
			post_fx_mat = ShaderMaterial.new()
			post_fx_mat.shader = sh
			post_fx_rect.material = post_fx_mat
	else:
		post_fx_rect.visible = false
	add_child(post_fx_rect)

	shockwave_rect = ColorRect.new()
	shockwave_rect.name = "SpaceShockwaveRect"
	shockwave_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	shockwave_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shockwave_rect.color = Color.WHITE
	if DisplayServer.get_name() != "headless":
		shockwave_mat = VfxAssets.create_space_shockwave_material()
		if shockwave_mat != null:
			shockwave_rect.material = shockwave_mat
	shockwave_rect.visible = false
	add_child(shockwave_rect)

	flash_rect = ColorRect.new()
	flash_rect.name = "ScreenFlashRect"
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.material = VfxAssets.get_additive_material()
	flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	flash_rect.visible = false
	add_child(flash_rect)

	fade_rect = ColorRect.new()
	fade_rect.name = "ZoneFadeRect"
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.visible = false
	add_child(fade_rect)

	if MmoAudioManager != null:
		MmoAudioManager.settings_changed.connect(_sync_display_toggle)
	MmoClientPrefs.add_listener(_on_client_pref_changed)
	_sync_display_toggle()


func _exit_tree() -> void:
	if MmoAudioManager != null and MmoAudioManager.settings_changed.is_connected(_sync_display_toggle):
		MmoAudioManager.settings_changed.disconnect(_sync_display_toggle)
	MmoClientPrefs.remove_listener(_on_client_pref_changed)


func _on_client_pref_changed(changed_key: String) -> void:
	if changed_key in ["graphics_tier", "mobile_force_post_fx"]:
		_sync_display_toggle()


func _sync_display_toggle() -> void:
	var user_on: bool = MmoAudioManager.post_fx_enabled if MmoAudioManager != null else true
	_post_fx_active = MmoPlatform.should_enable_screen_post_fx(user_on)
	if post_fx_rect != null:
		post_fx_rect.visible = _post_fx_active and (post_fx_mat != null)


func trigger_shockwave(world_pos: Vector2, max_radius_px: float, strength: float, tint_col: Color, duration: float = 0.40) -> void:
	if shockwave_mat == null:
		return
	if MmoPlatform.is_mobile() and MmoPlatform.is_low_graphics():
		return
	var shake_sc: float = MmoAudioManager.shake_scale if MmoAudioManager != null else 1.0
	if shake_sc <= 0.05:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	var ref_h: float = maxf(360.0, vp_sz.y)
	sw_active = true
	sw_elapsed = 0.0
	sw_duration = maxf(0.12, duration)
	sw_world_pos = world_pos
	sw_screen_centered = false
	sw_max_radius_uv = clampf(max_radius_px / ref_h, 0.14, 1.05)
	sw_max_force = clampf(strength * (0.45 + 0.55 * shake_sc), 0.01, 0.085)
	sw_tint = tint_col
	shockwave_rect.visible = true
	_sync_shockwave_uniforms(0.0)


func trigger_flash(flash_col: Color, intensity: float = 0.24, duration: float = 0.20) -> void:
	var shake_sc: float = MmoAudioManager.shake_scale if MmoAudioManager != null else 1.0
	if shake_sc <= 0.05:
		return
	fl_elapsed = 0.0
	fl_duration = maxf(0.08, duration)
	fl_peak_alpha = clampf(intensity * (0.45 + 0.55 * shake_sc), 0.04, 0.45)
	fl_color = flash_col
	flash_rect.visible = true
	flash_rect.color = Color(fl_color.r, fl_color.g, fl_color.b, fl_peak_alpha)


func trigger_zone_fade(duration: float = 0.26) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fade_rect == null:
		return
	fade_elapsed = 0.0
	fade_duration = maxf(0.08, duration)
	fade_start_alpha = 0.78
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, fade_start_alpha)


func trigger_breakthrough_flash() -> void:
	if DisplayServer.get_name() == "headless":
		return
	trigger_flash(Color("#FFD166"), 0.36, 0.45)
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	var center_world: Vector2 = vp.get_canvas_transform().affine_inverse() * (vp_sz * 0.5)
	var max_r: float = maxf(260.0, vp_sz.y * 0.85)
	trigger_shockwave(center_world, max_r, 0.046, Color("#FFD166"), 0.52)
	sw_screen_centered = true


func _sync_shockwave_uniforms(t: float) -> void:
	if shockwave_mat == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return
	var center_uv: Vector2 = Vector2(0.5, 0.5)
	if not sw_screen_centered:
		var screen_pt: Vector2 = vp.get_canvas_transform() * sw_world_pos
		center_uv = Vector2(clampf(screen_pt.x / vp_sz.x, -0.25, 1.25), clampf(screen_pt.y / vp_sz.y, -0.25, 1.25))
	var ease_t: float = 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)
	var cur_force: float = sw_max_force * (1.0 - t) * (1.0 - 0.35 * t)
	shockwave_mat.set_shader_parameter("center_uv", center_uv)
	shockwave_mat.set_shader_parameter("radius", sw_max_radius_uv * (0.06 + 0.94 * ease_t))
	shockwave_mat.set_shader_parameter("thickness", lerpf(0.065, 0.125, ease_t))
	shockwave_mat.set_shader_parameter("force", cur_force)
	shockwave_mat.set_shader_parameter("chroma_shift", cur_force * 0.16)
	shockwave_mat.set_shader_parameter("ring_tint", sw_tint)
	shockwave_mat.set_shader_parameter("ring_glow", 0.50 * (1.0 - t))
	shockwave_mat.set_shader_parameter("aspect_ratio", vp_sz.x / vp_sz.y)


func _process(delta: float) -> void:
	_t_sec += delta
	if sw_active:
		sw_elapsed += delta
		var t: float = clampf(sw_elapsed / sw_duration, 0.0, 1.0)
		if t >= 1.0:
			sw_active = false
			sw_screen_centered = false
			shockwave_rect.visible = false
		else:
			_sync_shockwave_uniforms(t)

	if fl_duration > 0.0:
		fl_elapsed += delta
		var ft: float = clampf(fl_elapsed / fl_duration, 0.0, 1.0)
		if ft >= 1.0:
			fl_duration = 0.0
			flash_rect.visible = false
		else:
			flash_rect.color = Color(fl_color.r, fl_color.g, fl_color.b, fl_peak_alpha * pow(1.0 - ft, 2.0))

	if fade_duration > 0.0 and fade_rect != null:
		fade_elapsed += delta
		var zt: float = clampf(fade_elapsed / fade_duration, 0.0, 1.0)
		if zt >= 1.0:
			fade_duration = 0.0
			fade_rect.visible = false
			fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
		else:
			fade_rect.color = Color(0.0, 0.0, 0.0, fade_start_alpha * pow(1.0 - zt, 1.6))

	if _post_fx_active and post_fx_mat != null:
		_sync_post_fx_uniforms(delta)


static func _has_any_keyword(text: String, keywords: PackedStringArray) -> bool:
	for kw in keywords:
		if text.find(kw) != -1:
			return true
	return false


func _resolve_zone_post_fx_target(zid: String) -> Dictionary:
	var zdef: Dictionary = MmoDatabase.get_zone_def(zid) if MmoDatabase != null else {}
	var z_low: String = zid.to_lower()
	var base_tile: String = str(zdef.get("base_tile", "")).to_lower()
	var map_role: String = str(zdef.get("map_role", "")).to_lower()
	var zone_type: String = str(zdef.get("zone_type", "safe")).to_lower()
	var vol: int = int(zdef.get("volume", 1))
	var combined: String = z_low + "|" + base_tile

	var grade := Vector3(1.04, 1.01, 0.95)
	var vig_str: float = 0.21
	var edge_tint := Color(0.04, 0.05, 0.09, 1.0)
	var glow_base: float = 0.05
	var glow_amp: float = 0.02
	var glow_freq: float = 1.5
	var glow_col := Color(0.96, 0.84, 0.46, 1.0)
	var bloom: float = 0.16
	var ink_wash: float = 0.0
	var vibrance: float = 0.08
	var matched_specific: bool = false

	# 1. Bồ Đề Cổ Thụ: Ngọc bích linh khí + Thủy Mặc Bách Thế thơ mộng (ink_wash = 0.18) + bloom 0.22
	if combined.find("bo_de") != -1:
		grade = Vector3(0.92, 1.08, 0.96)
		vig_str = 0.28
		edge_tint = Color(0.02, 0.09, 0.06, 1.0)
		glow_base = 0.16
		glow_amp = 0.06
		glow_freq = 1.8
		glow_col = Color(0.24, 0.88, 0.62, 1.0)
		bloom = 0.22
		ink_wash = 0.18
		vibrance = 0.10
		matched_specific = true

	# 2. Thiên Phần / Dung Nham / Phần Viêm / Yêu Hỏa: Hổ phách rực cháy + viền than thở + bloom 0.24
	elif z_low.begins_with("tower_inst_") or _has_any_keyword(combined, PackedStringArray([
		"dung_nham", "phan_viem", "yeu_hoa", "magma", "lava", "volcanic", "ma_viem", "thien_phan"
	])):
		grade = Vector3(1.10, 0.96, 0.87)
		vig_str = 0.30
		edge_tint = Color(0.11, 0.03, 0.02, 1.0)
		glow_base = 0.24
		glow_amp = 0.08
		glow_freq = 3.0
		glow_col = Color(1.0, 0.42, 0.10, 1.0)
		bloom = 0.24
		vibrance = 0.10
		matched_specific = true

	# 3. Hắc Giác / Vong Hồn / Hồn Điện / Hồn Giới / Huyết Đàm / Cửu Tiêu: Huyết-tím âm u + vignette 0.36
	elif _has_any_keyword(combined, PackedStringArray([
		"hac_giac", "vong_hon", "hon_", "huyet_", "nhan_dien",
		"hac_phong", "hac_an", "hoang_tuyen", "cuu_tieu", "blood_clouds", "tang_thien", "tran_quy_quan"
	])):
		grade = Vector3(0.96, 0.88, 1.06)
		vig_str = 0.36
		edge_tint = Color(0.08, 0.02, 0.09, 1.0)
		glow_base = 0.22
		glow_amp = 0.08
		glow_freq = 2.4
		glow_col = Color(0.76, 0.14, 0.30, 1.0)
		bloom = 0.18
		vibrance = 0.09
		matched_specific = true

	# 4. Hư Không Lôi Trì / Cổ Long / Tinh Vẫn / Tinh Vực / Trùng Động / Đại Thiên: Xanh lam-chàm vũ trụ + bloom 0.24
	elif _has_any_keyword(combined, PackedStringArray([
		"loi_tri", "loi_son", "co_long", "tinh_van", "tinh_vuc",
		"wormhole", "trung_dong", "dai_thien", "thien_mo", "starfield", "void"
	])):
		grade = Vector3(0.92, 0.99, 1.12)
		vig_str = 0.28
		edge_tint = Color(0.02, 0.04, 0.14, 1.0)
		glow_base = 0.18
		glow_amp = 0.07
		glow_freq = 2.6
		glow_col = Color(0.28, 0.78, 1.0, 1.0)
		bloom = 0.24
		vibrance = 0.11
		matched_specific = true

	# 5. Xuất Vân / Độc Tông / Lạc Thần: Lục-tím u ám + viền độc khí mảnh
	elif _has_any_keyword(combined, PackedStringArray([
		"doc_", "xuat_van", "lac_than", "poison", "marsh"
	])):
		grade = Vector3(0.92, 1.05, 1.02)
		vig_str = 0.31
		edge_tint = Color(0.05, 0.03, 0.10, 1.0)
		glow_base = 0.16
		glow_amp = 0.06
		glow_freq = 2.0
		glow_col = Color(0.32, 0.92, 0.36, 1.0)
		bloom = 0.19
		vibrance = 0.09
		matched_specific = true

	# 6. Băng Hà / Vân Lam / Tuyết / Thiên Bắc: Lam bạc băng giá + viền sương trắng mềm
	elif _has_any_keyword(combined, PackedStringArray([
		"van_lam", "bang_ha", "tuyet", "ice", "yunlan", "thien_bac", "bac_vuc"
	])):
		grade = Vector3(0.94, 1.01, 1.10)
		vig_str = 0.22
		edge_tint = Color(0.05, 0.08, 0.15, 1.0)
		glow_base = 0.14
		glow_amp = 0.04
		glow_freq = 1.6
		glow_col = Color(0.86, 0.94, 1.0, 1.0)
		bloom = 0.19
		vibrance = 0.08
		matched_specific = true

	# 7. Sa Mạc / Thạch Mạc / Xà Nhân / Ốc Đảo / Hoàng Mạc: Hoàng hôn sa mạc vàng rực
	elif _has_any_keyword(combined, PackedStringArray([
		"sa_mac", "thach_mac", "xa_nhan", "oc_dao", "hoang_mac", "desert", "sandstone"
	])):
		grade = Vector3(1.09, 1.02, 0.89)
		vig_str = 0.25
		edge_tint = Color(0.10, 0.06, 0.02, 1.0)
		glow_base = 0.12
		glow_amp = 0.04
		glow_freq = 1.7
		glow_col = Color(1.0, 0.76, 0.36, 1.0)
		bloom = 0.18
		vibrance = 0.09
		matched_specific = true

	# 8. Rừng Ma Thú / Mãng Hoang / Hậu Sơn / Dược Giới: Xanh ngọc lục bảo tươi mát
	elif _has_any_keyword(combined, PackedStringArray([
		"ma_thu", "mang_hoang", "hau_son", "rung_", "bamboo", "jungle", "thien_muc", "duoc_gioi", "dan_gioi", "herb"
	])):
		grade = Vector3(0.95, 1.07, 0.96)
		vig_str = 0.24
		edge_tint = Color(0.02, 0.07, 0.05, 1.0)
		glow_base = 0.08
		glow_amp = 0.03
		glow_freq = 1.5
		glow_col = Color(0.36, 0.86, 0.56, 1.0)
		bloom = 0.16
		vibrance = 0.09
		matched_specific = true

	# 9. Cổ Đế Động Phủ / Cổ Giới / Thiên Phủ / Đế Đô / Đan Tháp / Ô Thản / Tiêu Gia / Già Nam / Hoa Tông: Ngọc vàng hoàng gia ấm áp
	elif _has_any_keyword(combined, PackedStringArray([
		"co_de", "co_gioi", "thien_phu", "de_do", "thanh_dan", "o_than", "tieu_gia",
		"gia_nam", "noi_vien", "hoa_tong", "di_tich", "viem_minh", "hoa_binh", "diep_thanh", "hac_nham", "thanh_son", "lien_minh"
	])) or map_role in ["hub", "village"]:
		grade = Vector3(1.05, 1.02, 0.94)
		vig_str = 0.20
		edge_tint = Color(0.05, 0.05, 0.09, 1.0)
		glow_base = 0.06
		glow_amp = 0.03
		glow_freq = 1.4
		glow_col = Color(0.98, 0.84, 0.44, 1.0)
		bloom = 0.17
		vibrance = 0.08
		matched_specific = true

	# Tinh chỉnh nhẹ theo vai trò bản đồ & quyển nếu là đấu trường Boss / PK chưa khớp chuyên biệt
	if not matched_specific:
		if map_role == "boss_field" or zone_type in ["free_pk", "arena_pvp", "arena"]:
			vig_str = minf(vig_str + 0.06, 0.36)
			bloom = minf(bloom + 0.03, 0.22)
		if vol >= 4:
			bloom = minf(bloom + 0.02, 0.24)
			vibrance = minf(vibrance + 0.015, 0.12)

	return {
		"grade": grade,
		"vig": vig_str,
		"edge_tint": edge_tint,
		"glow_base": glow_base,
		"glow_amp": glow_amp,
		"glow_freq": glow_freq,
		"glow_col": glow_col,
		"bloom": bloom,
		"ink_wash": ink_wash,
		"vibrance": vibrance
	}


func _sync_post_fx_uniforms(delta: float = 0.016) -> void:
	var zid: String = NetworkManager.local_zone_id if NetworkManager != null else ""
	if zid != _last_zone_id or not _has_init_grade:
		_last_zone_id = zid
		var target_cfg: Dictionary = _resolve_zone_post_fx_target(zid)
		_target_grade = target_cfg["grade"] as Vector3
		_target_vig = float(target_cfg["vig"])
		_target_edge_tint = target_cfg["edge_tint"] as Color
		_target_glow_base = float(target_cfg["glow_base"])
		_target_glow_amp = float(target_cfg["glow_amp"])
		_target_glow_freq = float(target_cfg["glow_freq"])
		_target_glow_col = target_cfg["glow_col"] as Color
		_target_bloom = float(target_cfg["bloom"])
		_target_ink_wash = float(target_cfg["ink_wash"])
		_target_vibrance = float(target_cfg["vibrance"])

		if not _has_init_grade:
			_has_init_grade = true
			_cur_grade = _target_grade
			_cur_vig = _target_vig
			_cur_edge_tint = _target_edge_tint
			_cur_glow_base = _target_glow_base
			_cur_glow_amp = _target_glow_amp
			_cur_glow_col = _target_glow_col
			_cur_bloom = _target_bloom
			_cur_ink_wash = _target_ink_wash
			_cur_vibrance = _target_vibrance
			_from_grade = _cur_grade
			_from_vig = _cur_vig
			_from_edge_tint = _cur_edge_tint
			_from_glow_base = _cur_glow_base
			_from_glow_amp = _cur_glow_amp
			_from_glow_col = _cur_glow_col
			_from_bloom = _cur_bloom
			_from_ink_wash = _cur_ink_wash
			_from_vibrance = _cur_vibrance
			_zone_lerp_elapsed = ZONE_LERP_DURATION
		else:
			_from_grade = _cur_grade
			_from_vig = _cur_vig
			_from_edge_tint = _cur_edge_tint
			_from_glow_base = _cur_glow_base
			_from_glow_amp = _cur_glow_amp
			_from_glow_col = _cur_glow_col
			_from_bloom = _cur_bloom
			_from_ink_wash = _cur_ink_wash
			_from_vibrance = _cur_vibrance
			_zone_lerp_elapsed = 0.0

	if _zone_lerp_elapsed < ZONE_LERP_DURATION:
		_zone_lerp_elapsed = minf(_zone_lerp_elapsed + maxf(delta, 0.0), ZONE_LERP_DURATION)
		var raw_t: float = clampf(_zone_lerp_elapsed / ZONE_LERP_DURATION, 0.0, 1.0)
		var ease_t: float = raw_t * raw_t * (3.0 - 2.0 * raw_t)
		_cur_grade = _from_grade.lerp(_target_grade, ease_t)
		_cur_vig = lerpf(_from_vig, _target_vig, ease_t)
		_cur_edge_tint = _from_edge_tint.lerp(_target_edge_tint, ease_t)
		_cur_glow_base = lerpf(_from_glow_base, _target_glow_base, ease_t)
		_cur_glow_amp = lerpf(_from_glow_amp, _target_glow_amp, ease_t)
		_cur_glow_col = _from_glow_col.lerp(_target_glow_col, ease_t)
		_cur_bloom = lerpf(_from_bloom, _target_bloom, ease_t)
		_cur_ink_wash = lerpf(_from_ink_wash, _target_ink_wash, ease_t)
		_cur_vibrance = lerpf(_from_vibrance, _target_vibrance, ease_t)
	else:
		_cur_grade = _target_grade
		_cur_vig = _target_vig
		_cur_edge_tint = _target_edge_tint
		_cur_glow_base = _target_glow_base
		_cur_glow_amp = _target_glow_amp
		_cur_glow_col = _target_glow_col
		_cur_bloom = _target_bloom
		_cur_ink_wash = _target_ink_wash
		_cur_vibrance = _target_vibrance

	var glow_str: float = maxf(0.0, _cur_glow_base + _cur_glow_amp * sin(_t_sec * _target_glow_freq))

	var low_hp: float = 0.0
	var lp: Dictionary = NetworkManager.local_profile_cache if NetworkManager != null else {}
	if not lp.is_empty():
		var hp_v: float = float(lp.get("hp", 360.0))
		var mhp_v: float = maxf(1.0, float(lp.get("max_hp", 360.0)))
		var ratio: float = hp_v / mhp_v
		if ratio < 0.25 and hp_v > 0.0:
			var urg: float = clampf((0.25 - ratio) / 0.25, 0.0, 1.0)
			low_hp = (0.45 + 0.55 * sin(_t_sec * 6.8)) * (0.38 + 0.62 * urg)

	post_fx_mat.set_shader_parameter("post_fx_enabled", 1.0)
	post_fx_mat.set_shader_parameter("vignette_strength", _cur_vig)
	post_fx_mat.set_shader_parameter("edge_tint", _cur_edge_tint)
	post_fx_mat.set_shader_parameter("edge_glow_strength", glow_str)
	post_fx_mat.set_shader_parameter("edge_glow_color", _cur_glow_col)
	post_fx_mat.set_shader_parameter("low_hp_pulse", low_hp)
	post_fx_mat.set_shader_parameter("ink_wash_amount", _cur_ink_wash)
	post_fx_mat.set_shader_parameter("grade_tint", _cur_grade)
	post_fx_mat.set_shader_parameter("bloom_strength", _cur_bloom)
	post_fx_mat.set_shader_parameter("vibrance", _cur_vibrance)
