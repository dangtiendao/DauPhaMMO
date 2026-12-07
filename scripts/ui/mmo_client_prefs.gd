class_name MmoClientPrefs
extends RefCounted
## Quản Lý Tùy Chọn Người Chơi, Ghi Nhớ Đăng Nhập & Tùy Chỉnh Phím Tắt (v2.4 UI/UX Overhaul).
## Lưu bền vững tại user://dauphammo_client_prefs.json (bỏ qua ghi đĩa khi chạy headless trừ khi chỉ định đường dẫn test).

const PREFS_PATH: String = "user://dauphammo_client_prefs.json"

const DEFAULT_KEYBINDS: Dictionary = {
	"move_up": KEY_W,
	"move_down": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"dash": KEY_SPACE,
	"interact": KEY_V,
	"skill_q": KEY_Q,
	"skill_e": KEY_E,
	"skill_r": KEY_R,
	"skill_f": KEY_F,
	"flame_skill": KEY_X,
	"quick_heal": KEY_1,
	"quick_qi": KEY_2,
	"toggle_auto_farm": KEY_Z,
	"toggle_pk_flag": KEY_B,
	"toggle_gear": KEY_I,
	"toggle_skills": KEY_K,
	"toggle_quests": KEY_J,
	"toggle_alchemy": KEY_L,
	"toggle_flames": KEY_H,
	"toggle_party": KEY_P,
	"toggle_market": KEY_U,
	"toggle_endgame": KEY_T,
	"toggle_guild": KEY_G,
	"toggle_world_map": KEY_M,
	"toggle_companion_achieve": KEY_C
}

const REBINDABLE_ORDER: Array[String] = [
	"skill_q", "skill_e", "skill_r", "skill_f", "flame_skill",
	"dash", "interact", "quick_heal", "quick_qi",
	"toggle_auto_farm", "toggle_pk_flag",
	"toggle_gear", "toggle_skills", "toggle_quests",
	"toggle_world_map", "toggle_guild", "toggle_companion_achieve"
]

const ACTION_LABELS: Dictionary = {
	"move_up": "Di chuyển Lên",
	"move_down": "Di chuyển Xuống",
	"move_left": "Di chuyển Trái",
	"move_right": "Di chuyển Phải",
	"dash": "Thân Pháp Lướt",
	"interact": "Tương Tác NPC / Bia",
	"skill_q": "Đấu Kỹ Ô 1 [Q]",
	"skill_e": "Đấu Kỹ Ô 2 [E]",
	"skill_r": "Đấu Kỹ Ô 3 [R]",
	"skill_f": "Tuyệt Kỹ Ô 4 [F]",
	"flame_skill": "Dị Hỏa Bí Kỹ [X]",
	"quick_heal": "Uống Nhanh Đan HP",
	"quick_qi": "Uống Nhanh Đan Đấu Khí",
	"toggle_auto_farm": "Bật/Tắt Auto-Farm",
	"toggle_pk_flag": "Bật/Tắt Cờ PK",
	"toggle_gear": "Túi Đồ & Trang Bị",
	"toggle_skills": "Kho Đấu Kỹ",
	"toggle_quests": "Nhiệm Vụ & Ủy Thác",
	"toggle_alchemy": "Lò Luyện Đan",
	"toggle_flames": "Bảng Dị Hỏa",
	"toggle_party": "Tổ Đội & Giao Dịch",
	"toggle_market": "Phòng Đấu Giá & Thư",
	"toggle_endgame": "Tháp / Boss Rush / Lôi Đài",
	"toggle_guild": "Tông Môn & Công Thành",
	"toggle_world_map": "Bản Đồ Thế Giới",
	"toggle_companion_achieve": "Đồng Hành & Thành Tựu"
}

static var _loaded: bool = false
static var _data: Dictionary = {}
static var _listeners: Array[Callable] = []


static func _default_data() -> Dictionary:
	return {
		"last_host": "127.0.0.1",
		"last_port": 24560,
		"last_username": "",
		"last_auth_mode": "register",
		"last_use_dtls": false,
		"last_dtls_ca": "",
		"show_world_waypoint": true,
		"show_skill_aim_preview": true,
		"camera_zoom": 1.0,
		"camera_lookahead": true,
		"hud_roster_collapsed": true,
		"hud_quest_collapsed": false,
		"hud_chat_collapsed": true,
		"hud_menu_collapsed": true,
		"pc_hud_mode": "clean",
		"tutorial_step": 0,
		"tutorial_dismissed": false,
		"custom_keybinds": {},
		"graphics_tier": "auto",
		"mobile_fps_limit": 60,
		"mobile_joystick_mode": "dynamic",
		"mobile_ui_scale": 1.0,
		"mobile_auto_aim": true,
		"mobile_force_post_fx": false
	}


static func ensure_loaded(path_override: String = "") -> void:
	if _loaded and path_override == "":
		return
	_data = _default_data()
	var p: String = path_override if path_override != "" else PREFS_PATH
	if FileAccess.file_exists(p):
		var f := FileAccess.open(p, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for k in (parsed as Dictionary).keys():
					_data[k] = (parsed as Dictionary)[k]
	_loaded = true


static func save(path_override: String = "") -> bool:
	ensure_loaded()
	if path_override == "" and DisplayServer.get_name() == "headless":
		return true
	var p: String = path_override if path_override != "" else PREFS_PATH
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_data, "\t"))
	f.close()
	return true


static func get_val(key: String, default_val: Variant = null) -> Variant:
	ensure_loaded()
	return _data.get(key, default_val)


static func set_val(key: String, value: Variant, auto_save: bool = true) -> void:
	ensure_loaded()
	_data[key] = value
	if auto_save:
		save()
	_notify_listeners(key)


static func add_listener(cb: Callable) -> void:
	if cb.is_valid() and not _listeners.has(cb):
		_listeners.append(cb)


static func remove_listener(cb: Callable) -> void:
	_listeners.erase(cb)


static func _notify_listeners(changed_key: String) -> void:
	var alive: Array[Callable] = []
	for cb in _listeners:
		if cb.is_valid():
			alive.append(cb)
			cb.call(changed_key)
	_listeners = alive


static func get_action_keycode(action_name: String) -> int:
	ensure_loaded()
	var custom_raw: Variant = _data.get("custom_keybinds", {})
	if custom_raw is Dictionary and (custom_raw as Dictionary).has(action_name):
		var kc: int = int((custom_raw as Dictionary)[action_name])
		if kc > 0:
			return kc
	return int(DEFAULT_KEYBINDS.get(action_name, 0))


static func get_action_key_label(action_name: String, fallback: String = "") -> String:
	var kc: int = get_action_keycode(action_name)
	if kc <= 0:
		return fallback
	if kc == KEY_SPACE:
		return "SPC"
	if kc == KEY_ESCAPE:
		return "ESC"
	if kc == KEY_TAB:
		return "TAB"
	var txt: String = OS.get_keycode_string(kc)
	if txt.is_empty():
		return fallback
	return txt.to_upper()


static func set_action_keycode(action_name: String, keycode: int, auto_save: bool = true) -> bool:
	if action_name == "" or keycode <= 0 or not DEFAULT_KEYBINDS.has(action_name):
		return false
	ensure_loaded()
	var custom_raw: Variant = _data.get("custom_keybinds", {})
	var custom: Dictionary = (custom_raw as Dictionary).duplicate() if (custom_raw is Dictionary) else {}
	custom[action_name] = keycode
	_data["custom_keybinds"] = custom
	_apply_single_keybind(action_name, keycode)
	if auto_save:
		save()
	_notify_listeners("custom_keybinds")
	return true


static func reset_default_keybinds(auto_save: bool = true) -> void:
	ensure_loaded()
	_data["custom_keybinds"] = {}
	apply_custom_keybinds()
	if auto_save:
		save()
	_notify_listeners("custom_keybinds")


static func apply_custom_keybinds() -> void:
	ensure_loaded()
	for action_name in DEFAULT_KEYBINDS.keys():
		var kc: int = get_action_keycode(str(action_name))
		if kc > 0:
			_apply_single_keybind(str(action_name), kc)


static func _apply_single_keybind(action_name: String, keycode: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	# Giữ lại phím mũi tên phụ trợ cho move_* để không làm mất điều khiển mũi tên
	var keep_arrows: Array[InputEvent] = []
	if action_name.begins_with("move_"):
		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventKey:
				var ek: Key = (ev as InputEventKey).physical_keycode
				if ek in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
					keep_arrows.append(ev)
	InputMap.action_erase_events(action_name)
	var new_ev := InputEventKey.new()
	new_ev.physical_keycode = keycode as Key
	InputMap.action_add_event(action_name, new_ev)
	for ka in keep_arrows:
		if (ka as InputEventKey).physical_keycode != keycode:
			InputMap.action_add_event(action_name, ka)
