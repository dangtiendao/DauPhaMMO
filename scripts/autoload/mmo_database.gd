extends Node
## Cơ sở dữ liệu dùng chung (Shared Game Data) cho cả Dedicated Server và Client của DauPhaMMO.
## KHÔNG chứa bất kỳ file dialogues_ch*.json hay quests_ch*.json nào của bản Offline 11 Chương.

var realms_list: Array = []
var soul_realms_list: Array = []
var suppression_rules: Dictionary = {}

var flames_by_id: Dictionary = {}
var skills_by_id: Dictionary = {}
var items_by_id: Dictionary = {}
var recipes_list: Array = []
var equipment_templates: Dictionary = {}
var enemies_by_id: Dictionary = {}

var mmo_zones_by_id: Dictionary = {}
var mmo_zone_order: Array = []
var default_zone_id: String = "mmo_o_than_thanh"
var world_maps_by_id: Dictionary = {}


func _init() -> void:
	_setup_input_map()


func _ready() -> void:
	_load_shared_databases()


func _setup_input_map() -> void:
	_bind_key("move_up", KEY_W)
	_bind_key("move_up", KEY_UP)
	_bind_key("move_down", KEY_S)
	_bind_key("move_down", KEY_DOWN)
	_bind_key("move_left", KEY_A)
	_bind_key("move_left", KEY_LEFT)
	_bind_key("move_right", KEY_D)
	_bind_key("move_right", KEY_RIGHT)
	_bind_key("dash", KEY_SPACE)
	_bind_key("interact", KEY_V)
	_bind_key("open_chat", KEY_ENTER)


func _bind_key(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)


func _load_json_dict(res_path: String) -> Dictionary:
	if not FileAccess.file_exists(res_path):
		return {}
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


func _load_shared_databases() -> void:
	var r_data: Dictionary = _load_json_dict("res://data/realms.json")
	realms_list = r_data.get("major_realms", [])
	soul_realms_list = r_data.get("soul_realms", [])
	suppression_rules = r_data.get("suppression_rules", {})

	var f_data: Dictionary = _load_json_dict("res://data/flames.json")
	flames_by_id.clear()
	for entry in f_data.get("flames", []):
		if entry is Dictionary:
			flames_by_id[str(entry.get("id", ""))] = entry

	var s_data: Dictionary = _load_json_dict("res://data/skills.json")
	skills_by_id.clear()
	for sk in s_data.get("skills", []):
		if sk is Dictionary:
			skills_by_id[str(sk.get("id", ""))] = sk

	var a_data: Dictionary = _load_json_dict("res://data/alchemy_items.json")
	items_by_id = a_data.get("items", {})
	recipes_list = a_data.get("recipes", [])

	var eq_data: Dictionary = _load_json_dict("res://data/equipment.json")
	equipment_templates = eq_data.get("templates", {})

	enemies_by_id.clear()
	var enemy_files: Array[String] = [
		"res://data/enemies.json",
		"res://data/enemies_ch04.json",
		"res://data/enemies_ch05.json",
		"res://data/enemies_ch06.json",
		"res://data/enemies_ch07.json",
		"res://data/enemies_ch08.json",
		"res://data/enemies_ch09.json",
		"res://data/enemies_ch10.json",
		"res://data/enemies_ch11.json"
	]
	for ef in enemy_files:
		var ed: Dictionary = _load_json_dict(ef)
		var emap: Dictionary = ed.get("enemies", {})
		for ek in emap.keys():
			enemies_by_id[str(ek)] = emap[ek]

	# Nạp 3 khu vực MMO mở rộng chính (Walking Skeleton)
	var z_data: Dictionary = _load_json_dict("res://data/mmo_zones.json")
	default_zone_id = str(z_data.get("default_zone", "mmo_o_than_thanh"))
	mmo_zones_by_id = z_data.get("zones", {})
	mmo_zone_order = z_data.get("zone_order", mmo_zones_by_id.keys())

	# Nạp thêm toàn bộ 67 bản đồ thế giới đã gỡ bỏ cờ cốt truyện để mở rộng dần về sau
	world_maps_by_id.clear()
	var map_files: Array[String] = [
		"res://data/world_maps/maps.json",
		"res://data/world_maps/maps_ch04.json",
		"res://data/world_maps/maps_ch05.json",
		"res://data/world_maps/maps_ch06.json",
		"res://data/world_maps/maps_ch07.json",
		"res://data/world_maps/maps_ch08.json",
		"res://data/world_maps/maps_ch09.json",
		"res://data/world_maps/maps_ch10.json",
		"res://data/world_maps/maps_ch11.json"
	]
	for mf in map_files:
		var md: Dictionary = _load_json_dict(mf)
		var mmap: Dictionary = md.get("maps", {})
		for mk in mmap.keys():
			world_maps_by_id[str(mk)] = mmap[mk]


func get_zone_def(zone_id: String) -> Dictionary:
	if mmo_zones_by_id.has(zone_id):
		return mmo_zones_by_id[zone_id] as Dictionary
	if world_maps_by_id.has(zone_id):
		return world_maps_by_id[zone_id] as Dictionary
	return mmo_zones_by_id.get(default_zone_id, {}) as Dictionary


func has_zone(zone_id: String) -> bool:
	return mmo_zones_by_id.has(zone_id) or world_maps_by_id.has(zone_id)


func get_zone_bounds(zone_id: String) -> Rect2:
	var zdef: Dictionary = get_zone_def(zone_id)
	var sz: Array = zdef.get("size", [2560, 1600])
	var w: float = float(sz[0]) if sz.size() >= 2 else 2560.0
	var h: float = float(sz[1]) if sz.size() >= 2 else 1600.0
	return Rect2(96.0, 96.0, maxf(256.0, w - 192.0), maxf(256.0, h - 192.0))


func get_zone_spawn(zone_id: String) -> Vector2:
	var zdef: Dictionary = get_zone_def(zone_id)
	var sp: Array = zdef.get("default_spawn", [1280, 860])
	if sp.size() >= 2:
		return Vector2(float(sp[0]), float(sp[1]))
	return Vector2(1280.0, 860.0)


func get_zone_display_name(zone_id: String) -> String:
	var zdef: Dictionary = get_zone_def(zone_id)
	return str(zdef.get("name", zone_id))
