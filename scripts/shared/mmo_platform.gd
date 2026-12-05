class_name MmoPlatform
extends RefCounted
## Bộ Nhận Diện Nền Tảng & Tối Ưu Đa Nền Tảng (Windows/Linux PC + Android/iOS) cho DauPhaMMO (v2.6 Cross-Play).
## Nguyên tắc vàng: Trên Desktop (khi không bật --mobile-ui), mọi hàm trả về giá trị mặc định nguyên bản
## để đảm bảo 0% ảnh hưởng tới trải nghiệm PC hiện tại.

const SERVERS_CONFIG_PATH: String = "res://data/servers.json"

static var _mobile_override: Variant = null       # null = auto, true/false = ép trạng thái (preview/test)
static var _safe_area_override: Rect2i = Rect2i() # Dùng cho kiểm thử Safe Area tự động
static var _virtual_kb_override: int = -1         # >= 0 để mô phỏng chiều cao bàn phím ảo khi test
static var _servers_cache: Array = []
static var _servers_loaded: bool = false


static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func is_android() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"


static func is_ios() -> bool:
	return OS.has_feature("ios") or OS.get_name() == "iOS"


static func is_mobile() -> bool:
	if _mobile_override is bool:
		return bool(_mobile_override)
	return is_android() or is_ios() or OS.has_feature("mobile")


static func is_touch_primary() -> bool:
	return is_mobile()


static func set_mobile_override(enabled: Variant) -> void:
	if enabled == null:
		_mobile_override = null
	else:
		_mobile_override = bool(enabled)


static func set_safe_area_override(rect: Rect2i) -> void:
	_safe_area_override = rect


static func set_virtual_keyboard_override(height_px: int) -> void:
	_virtual_kb_override = height_px


static func get_platform_tag() -> String:
	if is_android():
		return "android"
	if is_ios():
		return "ios"
	if is_mobile():
		return "mobile_preview"
	var os_n: String = OS.get_name().strip_edges().to_lower()
	return os_n if not os_n.is_empty() else "desktop"


static func get_graphics_tier() -> String:
	var pref_tier: String = str(MmoClientPrefs.get_val("graphics_tier", "auto")).strip_edges().to_lower()
	if pref_tier in ["low", "medium", "high"]:
		return pref_tier
	return "low" if is_mobile() else "high"


static func is_low_graphics() -> bool:
	return get_graphics_tier() == "low"


static func get_weather_particle_scale() -> float:
	match get_graphics_tier():
		"low":
			return 0.40
		"medium":
			return 0.70
		_:
			return 1.0


static func should_enable_atmosphere_mist() -> bool:
	return get_graphics_tier() != "low"


static func should_enable_screen_post_fx(user_post_fx_enabled: bool) -> bool:
	if not user_post_fx_enabled:
		return false
	if is_mobile() and is_low_graphics():
		return bool(MmoClientPrefs.get_val("mobile_force_post_fx", false))
	return true


static func should_enable_point_light_flicker() -> bool:
	return get_graphics_tier() != "low"


static func get_mobile_ui_scale() -> float:
	if not is_mobile():
		return 1.0
	return clampf(float(MmoClientPrefs.get_val("mobile_ui_scale", 1.0)), 0.85, 1.25)


static func get_mobile_joystick_mode() -> String:
	var m: String = str(MmoClientPrefs.get_val("mobile_joystick_mode", "dynamic")).strip_edges().to_lower()
	return m if m in ["dynamic", "fixed"] else "dynamic"


static func apply_runtime_settings() -> void:
	if is_headless():
		return
	if is_mobile():
		var fps_cap: int = clampi(int(MmoClientPrefs.get_val("mobile_fps_limit", 60)), 30, 120)
		Engine.max_fps = fps_cap
		if is_android() or is_ios():
			DisplayServer.screen_set_keep_on(true)
	else:
		# Giữ nguyên cấu hình khung hình mặc định trên PC
		var pc_cap: int = int(MmoClientPrefs.get_val("desktop_fps_limit", 0))
		if pc_cap >= 30:
			Engine.max_fps = pc_cap


static func get_safe_area_insets(vp: Viewport) -> Dictionary:
	var zero := { "left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0 }
	if vp == null:
		return zero
	var has_override: bool = (_safe_area_override.size.x > 0 and _safe_area_override.size.y > 0)
	if not is_mobile() and not has_override:
		return zero

	var vp_sz: Vector2 = vp.get_visible_rect().size
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return zero

	var win_sz_i: Vector2i = DisplayServer.window_get_size() if not is_headless() else Vector2i(int(vp_sz.x), int(vp_sz.y))
	if win_sz_i.x <= 0 or win_sz_i.y <= 0:
		win_sz_i = Vector2i(int(vp_sz.x), int(vp_sz.y))

	var safe: Rect2i = _safe_area_override if has_override else (DisplayServer.get_display_safe_area() if not is_headless() else Rect2i(Vector2i.ZERO, win_sz_i))
	if safe.size.x <= 0 or safe.size.y <= 0:
		return zero

	var scale_x: float = vp_sz.x / maxf(1.0, float(win_sz_i.x))
	var scale_y: float = vp_sz.y / maxf(1.0, float(win_sz_i.y))

	var inset_l: float = clampf(float(maxi(0, safe.position.x)) * scale_x, 0.0, 140.0)
	var inset_t: float = clampf(float(maxi(0, safe.position.y)) * scale_y, 0.0, 90.0)
	var inset_r: float = clampf(float(maxi(0, win_sz_i.x - safe.end.x)) * scale_x, 0.0, 140.0)
	var inset_b: float = clampf(float(maxi(0, win_sz_i.y - safe.end.y)) * scale_y, 0.0, 90.0)
	return { "left": inset_l, "top": inset_t, "right": inset_r, "bottom": inset_b }


static func get_virtual_keyboard_height_vp(vp: Viewport) -> float:
	if vp == null:
		return 0.0
	if _virtual_kb_override < 0 and (is_headless() or not is_mobile()):
		return 0.0
	var kb_px: int = _virtual_kb_override if _virtual_kb_override >= 0 else DisplayServer.virtual_keyboard_get_height()
	if kb_px <= 0:
		return 0.0
	var vp_sz: Vector2 = vp.get_visible_rect().size
	var win_h: float = float(DisplayServer.window_get_size().y) if not is_headless() else vp_sz.y
	if win_h <= 1.0:
		win_h = maxf(1.0, vp_sz.y)
	return clampf(float(kb_px) * (vp_sz.y / win_h), 0.0, vp_sz.y * 0.72)


static func get_preset_servers(force_reload: bool = false) -> Array:
	if _servers_loaded and not force_reload:
		return _servers_cache
	_servers_loaded = true
	_servers_cache = []
	if FileAccess.file_exists(SERVERS_CONFIG_PATH):
		var f := FileAccess.open(SERVERS_CONFIG_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary and parsed.get("servers") is Array:
				for sv in (parsed["servers"] as Array):
					if sv is Dictionary and str(sv.get("name", "")) != "":
						_servers_cache.append((sv as Dictionary).duplicate(true))
	if _servers_cache.is_empty():
		_servers_cache = [
			{
				"id": "local_dev",
				"name": "Server 1 — Cục Bộ / LAN (127.0.0.1)",
				"host": "127.0.0.1",
				"port": 24560,
				"dtls": false,
				"ca": ""
			}
		]
	return _servers_cache
