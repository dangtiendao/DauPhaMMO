class_name MmoScreenFxOverlay
extends CanvasLayer
## Lớp Hậu Kỳ Toàn Màn Hình Post-FX 3.0 cho DauPhaMMO (Sprint 5 — GL Compatibility 60–144 FPS):
## - Layer = 6: nằm TRÊN bản đồ/nhân vật/hạt thời tiết nhưng DƯỚI MmoHud (layer 10) nên không làm mờ UI!
## - 1. screen_post_fx.gdshader: Radial Vignette mượt, Soft Bloom nhẹ, Color Grading theo từng Khu Vực & nhịp tim đỏ Low-HP.
## - 2. space_shockwave.gdshader: Sóng biến dạng không gian khi thi triển Tuyệt Kỹ / Boss Hazard.
## - 3. Chớp Sáng Additive khi nổ Hỏa Liên / Đột Phá / Đan Văn.

const SHADER_POST_FX_PATH: String = "res://assets/shaders/screen_post_fx.gdshader"

var post_fx_rect: ColorRect
var post_fx_mat: ShaderMaterial
var shockwave_rect: ColorRect
var shockwave_mat: ShaderMaterial
var flash_rect: ColorRect

var sw_active: bool = false
var sw_elapsed: float = 0.0
var sw_duration: float = 0.40
var sw_world_pos: Vector2 = Vector2.ZERO
var sw_max_radius_uv: float = 0.45
var sw_max_force: float = 0.05
var sw_tint: Color = Color("#72EFDD")

var fl_elapsed: float = 0.0
var fl_duration: float = 0.0
var fl_peak_alpha: float = 0.0
var fl_color: Color = Color.WHITE

var _t_sec: float = 0.0
var _post_fx_active: bool = true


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

	if MmoAudioManager != null:
		MmoAudioManager.settings_changed.connect(_sync_display_toggle)
	_sync_display_toggle()


func _exit_tree() -> void:
	if MmoAudioManager != null and MmoAudioManager.settings_changed.is_connected(_sync_display_toggle):
		MmoAudioManager.settings_changed.disconnect(_sync_display_toggle)


func _sync_display_toggle() -> void:
	_post_fx_active = MmoAudioManager.post_fx_enabled if MmoAudioManager != null else true
	if post_fx_rect != null:
		post_fx_rect.visible = _post_fx_active and (post_fx_mat != null)


func trigger_shockwave(world_pos: Vector2, max_radius_px: float, strength: float, tint_col: Color, duration: float = 0.40) -> void:
	if shockwave_mat == null:
		return
	var shake_sc: float = MmoAudioManager.shake_scale if MmoAudioManager != null else 1.0
	if shake_sc <= 0.05:
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var ref_h: float = maxf(360.0, vp_sz.y)
	sw_active = true
	sw_elapsed = 0.0
	sw_duration = maxf(0.12, duration)
	sw_world_pos = world_pos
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


func _sync_shockwave_uniforms(t: float) -> void:
	if shockwave_mat == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return
	var screen_pt: Vector2 = vp.get_canvas_transform() * sw_world_pos
	var center_uv := Vector2(clampf(screen_pt.x / vp_sz.x, -0.25, 1.25), clampf(screen_pt.y / vp_sz.y, -0.25, 1.25))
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

	if _post_fx_active and post_fx_mat != null:
		_sync_post_fx_uniforms()


func _sync_post_fx_uniforms() -> void:
	var zid: String = NetworkManager.local_zone_id
	var vig_str: float = 0.22
	var edge_tint := Color(0.03, 0.05, 0.10, 1.0)
	var glow_str: float = 0.0
	var glow_col := Color(0.20, 0.80, 0.72, 1.0)
	var grade := Vector3(1.0, 1.0, 1.0)
	var bloom: float = 0.14

	if zid.begins_with("tower_inst_") or zid == "ch03_dia_huyet_dung_nham":
		grade = Vector3(1.08, 0.96, 0.90)
		vig_str = 0.30
		glow_str = 0.24 + 0.08 * sin(_t_sec * 3.0)
		glow_col = Color(1.0, 0.42, 0.10, 1.0)
		bloom = 0.20
	elif zid == "mmo_hac_giac_vuc":
		grade = Vector3(0.95, 0.90, 1.06)
		vig_str = 0.34
		glow_str = 0.20 + 0.08 * sin(_t_sec * 2.4)
		glow_col = Color(0.75, 0.12, 0.24, 1.0)
	elif zid.find("van_lam") != -1:
		grade = Vector3(0.96, 1.00, 1.08)
		bloom = 0.18
	elif zid.find("ma_thu") != -1 or zid.find("hau_son") != -1:
		grade = Vector3(0.96, 1.05, 0.98)
	elif zid.find("thach_mac") != -1 or zid.find("oc_dao") != -1 or zid.find("xa_nhan") != -1:
		grade = Vector3(1.07, 1.01, 0.91)
	elif zid == "mmo_o_than_thanh" or zid == "ch04_gia_ma_de_do":
		grade = Vector3(1.04, 1.01, 0.95)

	var low_hp: float = 0.0
	var lp: Dictionary = NetworkManager.local_profile_cache
	if not lp.is_empty():
		var hp_v: float = float(lp.get("hp", 360.0))
		var mhp_v: float = maxf(1.0, float(lp.get("max_hp", 360.0)))
		var ratio: float = hp_v / mhp_v
		if ratio < 0.25 and hp_v > 0.0:
			var urg: float = clampf((0.25 - ratio) / 0.25, 0.0, 1.0)
			low_hp = (0.45 + 0.55 * sin(_t_sec * 6.8)) * (0.38 + 0.62 * urg)

	post_fx_mat.set_shader_parameter("post_fx_enabled", 1.0)
	post_fx_mat.set_shader_parameter("vignette_strength", vig_str)
	post_fx_mat.set_shader_parameter("edge_tint", edge_tint)
	post_fx_mat.set_shader_parameter("edge_glow_strength", glow_str)
	post_fx_mat.set_shader_parameter("edge_glow_color", glow_col)
	post_fx_mat.set_shader_parameter("low_hp_pulse", low_hp)
	post_fx_mat.set_shader_parameter("ink_wash_amount", 0.0)
	post_fx_mat.set_shader_parameter("grade_tint", grade)
	post_fx_mat.set_shader_parameter("bloom_strength", bloom)
