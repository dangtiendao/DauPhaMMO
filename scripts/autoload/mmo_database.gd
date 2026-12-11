extends Node
## Cơ sở dữ liệu dùng chung (Shared Game Data) cho cả Dedicated Server và Client của DauPhaMMO.
## Kiến trúc Kết Hợp (A + B):
## - Tuyến A (Thế Giới Mở): data/mmo_zones.json, data/mmo_open_quests.json, data/world_maps/ (không dính cốt truyện).
## - Tuyến B (Bí Cảnh Hồi Ức Viêm Đế): data/memory_campaign/ (11 Chương · 96 mốc nguyên tác chạy trong Phó Bản Riêng / Co-op).

var realms_list: Array = []
var soul_realms_list: Array = []
var suppression_rules: Dictionary = {}

var flames_by_id: Dictionary = {}
var flames_ordered: Array = []
var flame_skills_by_id: Dictionary = {}
var flame_skills_by_flame_id: Dictionary = {}
var skills_by_id: Dictionary = {}
var skills_ordered: Array = []
var items_by_id: Dictionary = {}
var recipes_list: Array = []
var recipes_by_id: Dictionary = {}
var equipment_slots: Array = []
var equipment_rarities: Dictionary = {}
var equipment_affix_pool: Array = []
var equipment_sets: Dictionary = {}
var equipment_templates: Dictionary = {}
var enemies_by_id: Dictionary = {}
var boss_pool_ordered: Array = []

var mmo_zones_by_id: Dictionary = {}
var mmo_zone_order: Array = []
var open_world_zones_order: Array = []
var canon_zones_order: Array = []
var zone_unlock_quest_index: Dictionary = {}   # zone_id -> minimum main_quest_index (0-based)
var zone_unlock_quest_title: Dictionary = {}   # zone_id -> quest title that unlocks this zone
var _zone_colliders_cache: Dictionary = {}
var _zone_terrain_cache: Dictionary = {}
var default_zone_id: String = "mmo_o_than_thanh"
var starter_zone_id: String = "v1_lang_tieu_gia"
var world_maps_by_id: Dictionary = {}

# Tuyến A: Nhiệm vụ Thế Giới Mở cho Đấu Giả Tự Do
var open_quests_list: Array = []
var open_quests_by_id: Dictionary = {}

# Tuyến B & Canon v2.0 (5 Quyển · 20 Arc · 180 Mốc Cốt Truyện Chính + 30 Ủy Thác)
var memory_quests_list: Array = []
var memory_dialogues_by_role: Dictionary = {}
var memory_chapters: Array[Dictionary] = []
var legacy_memory_chapters_by_id: Dictionary = {}
var canon_bounties_list: Array = []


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
	_bind_mouse("attack", MOUSE_BUTTON_LEFT)
	_bind_key("dash", KEY_SPACE)
	_bind_key("interact", KEY_V)
	_bind_key("open_chat", KEY_ENTER)
	_bind_key("skill_q", KEY_Q)
	_bind_key("skill_e", KEY_E)
	_bind_key("skill_r", KEY_R)
	_bind_key("skill_f", KEY_F)
	_bind_key("flame_skill", KEY_X)
	_bind_key("toggle_quests", KEY_J)
	_bind_key("toggle_gear", KEY_I)
	_bind_key("toggle_skills", KEY_K)
	_bind_key("toggle_alchemy", KEY_L)
	_bind_key("toggle_flames", KEY_H)
	_bind_key("toggle_party", KEY_P)
	_bind_key("toggle_market", KEY_U)
	_bind_key("toggle_endgame", KEY_T)
	_bind_key("toggle_pk_flag", KEY_B)
	_bind_key("toggle_guild", KEY_G)
	_bind_key("toggle_world_map", KEY_M)
	_bind_key("toggle_auto_farm", KEY_Z)
	_bind_key("toggle_companion_achieve", KEY_C)
	_bind_key("quick_heal", KEY_1)
	_bind_key("quick_qi", KEY_2)


func _bind_key(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)


func _bind_mouse(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventMouseButton and existing.button_index == button:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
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
	flames_ordered = []
	flame_skills_by_id.clear()
	flame_skills_by_flame_id.clear()
	for entry in f_data.get("flames", []):
		if entry is Dictionary:
			var f_ent: Dictionary = entry as Dictionary
			var fid: String = str(f_ent.get("id", ""))
			flames_ordered.append(f_ent)
			flames_by_id[fid] = f_ent
			var fsk_raw: Variant = f_ent.get("flame_skill", {})
			if fsk_raw is Dictionary and not (fsk_raw as Dictionary).is_empty():
				var fsk: Dictionary = (fsk_raw as Dictionary).duplicate(true)
				fsk["flame_id"] = fid
				fsk["element_scope"] = "flame"
				fsk["category"] = _infer_skill_category(str(fsk.get("behavior", "flame_mortal_spark")))
				flame_skills_by_id[str(fsk.get("id", ""))] = fsk
				flame_skills_by_flame_id[fid] = fsk

	var s_data: Dictionary = _load_json_dict("res://data/skills.json")
	skills_by_id.clear()
	skills_ordered = []
	var raw_skills: Array = s_data.get("skills", [])
	for idx_sk in range(raw_skills.size()):
		var sk_v: Variant = raw_skills[idx_sk]
		if sk_v is Dictionary:
			var sk: Dictionary = (sk_v as Dictionary).duplicate(true)
			# Kiến trúc sẵn sàng tách Kỹ Năng Chung vs Kỹ Năng Riêng Từng Hệ (hiện tại tất cả dùng "shared")
			if not sk.has("element_scope") or str(sk.get("element_scope", "")) == "":
				sk["element_scope"] = "shared"
			sk["category"] = _infer_skill_category(str(sk.get("behavior", "melee_burst")))
			if sk.has("unlock_realm"):
				sk["unlock_realm"] = clampi(int(sk.get("unlock_realm", 1)), 1, 12)
			else:
				sk["unlock_realm"] = 1 if idx_sk < 6 else clampi(1 + int(ceil(float(idx_sk - 5) / 3.0)), 1, 12)
			skills_ordered.append(sk)
			skills_by_id[str(sk.get("id", ""))] = sk

	var a_data: Dictionary = _load_json_dict("res://data/alchemy_items.json")
	items_by_id = a_data.get("items", {})
	recipes_list = a_data.get("recipes", [])
	recipes_by_id.clear()
	for rec in recipes_list:
		if rec is Dictionary:
			recipes_by_id[str(rec.get("id", ""))] = rec

	var eq_data: Dictionary = _load_json_dict("res://data/equipment.json")
	equipment_slots = eq_data.get("slots", [])
	equipment_rarities = eq_data.get("rarities", {})
	equipment_affix_pool = eq_data.get("affix_pool", [])
	equipment_sets = eq_data.get("sets", {})
	equipment_templates = eq_data.get("templates", {})

	enemies_by_id.clear()
	for ef in [
		"res://data/enemies.json",
		"res://data/enemies_ch04.json",
		"res://data/enemies_ch05.json",
		"res://data/enemies_ch06.json",
		"res://data/enemies_ch07.json",
		"res://data/enemies_ch08.json",
		"res://data/enemies_ch09.json",
		"res://data/enemies_ch10.json",
		"res://data/enemies_ch11.json"
	]:
		var ed: Dictionary = _load_json_dict(ef)
		var emap: Dictionary = ed.get("enemies", {})
		for ek in emap.keys():
			enemies_by_id[str(ek)] = emap[ek]

	boss_pool_ordered.clear()
	for ek_v in enemies_by_id.keys():
		var ek_s: String = str(ek_v)
		var ed_b: Dictionary = enemies_by_id[ek_s] as Dictionary
		if bool(ed_b.get("is_boss", false)) or ek_s.ends_with("_boss"):
			var entry_b: Dictionary = ed_b.duplicate(true)
			entry_b["id"] = ek_s
			boss_pool_ordered.append(entry_b)
	boss_pool_ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a.get("realm_index", 1))
		var rb: int = int(b.get("realm_index", 1))
		if ra != rb:
			return ra < rb
		return float(a.get("max_hp", 0.0)) < float(b.get("max_hp", 0.0))
	)

	var z_data: Dictionary = _load_json_dict("res://data/mmo_zones.json")
	default_zone_id = str(z_data.get("default_zone", "mmo_o_than_thanh"))
	mmo_zones_by_id = z_data.get("zones", {})
	mmo_zone_order = z_data.get("zone_order", mmo_zones_by_id.keys())

	world_maps_by_id.clear()
	for mf in [
		"res://data/world_maps/maps.json",
		"res://data/world_maps/maps_ch04.json",
		"res://data/world_maps/maps_ch05.json",
		"res://data/world_maps/maps_ch06.json",
		"res://data/world_maps/maps_ch07.json",
		"res://data/world_maps/maps_ch08.json",
		"res://data/world_maps/maps_ch09.json",
		"res://data/world_maps/maps_ch10.json",
		"res://data/world_maps/maps_ch11.json"
	]:
		var md: Dictionary = _load_json_dict(mf)
		var mmap: Dictionary = md.get("maps", {})
		for mk in mmap.keys():
			world_maps_by_id[str(mk)] = mmap[mk]

	# Mở rộng 15 Bản Đồ Thế Giới Mở Quyển I (3 khu trụ cột + 12 bản đồ Quyển I từ world_maps/)
	_register_volume1_open_world_zones()

	# Tuyến A: Nhiệm vụ Thế Giới Mở
	open_quests_list.clear()
	open_quests_by_id.clear()
	var oq_data: Dictionary = _load_json_dict("res://data/mmo_open_quests.json")
	for q_item in oq_data.get("quests", []):
		if q_item is Dictionary:
			open_quests_list.append(q_item)
			open_quests_by_id[str(q_item.get("id", ""))] = q_item

	# Tuyến B: Bí Cảnh Hồi Ức Viêm Đế (20 file nguyên tác tách biệt trong data/memory_campaign/)
	_load_memory_campaign()

	# Canon Expansion v2.0 (5 Quyển · 20 Arc · 61 Bản Đồ Làng/Up Quái/Boss · 130 Quái/Boss · 180 Nhiệm Vụ Chính)
	_load_canon_expansion()


func _rebuild_boss_pool_ordered() -> void:
	boss_pool_ordered.clear()
	for ek_v in enemies_by_id.keys():
		var ek_s: String = str(ek_v)
		var ed_b: Dictionary = enemies_by_id[ek_s] as Dictionary
		if bool(ed_b.get("is_boss", false)) or ek_s.ends_with("_boss"):
			var entry_b: Dictionary = ed_b.duplicate(true)
			entry_b["id"] = ek_s
			boss_pool_ordered.append(entry_b)
	boss_pool_ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a.get("realm_index", 1))
		var rb: int = int(b.get("realm_index", 1))
		if ra != rb:
			return ra < rb
		return float(a.get("max_hp", 0.0)) < float(b.get("max_hp", 0.0))
	)


func _load_canon_expansion() -> void:
	canon_zones_order.clear()
	canon_bounties_list.clear()

	# Gắn nhãn phân loại cho 3 khu MMO trụ cột để đồng nhất trên Bản Đồ [M]
	if mmo_zones_by_id.has("mmo_o_than_thanh"):
		var hub: Dictionary = mmo_zones_by_id["mmo_o_than_thanh"] as Dictionary
		hub["volume"] = 1
		hub["map_role"] = "hub"
		# Thêm Cổng Không Gian phía Tây dẫn thẳng sang Map Làng Tiêu Gia Trạch Viện (Quyển I)
		var hub_portals: Array = hub.get("portals", []) as Array
		var has_canon_gate: bool = false
		for pt in hub_portals:
			if pt is Dictionary and str((pt as Dictionary).get("target_zone", "")) == "v1_lang_tieu_gia":
				has_canon_gate = true
				break
		if not has_canon_gate:
			hub_portals.append({
				"id": "portal_to_canon_vol1",
				"label": "Khởi Hành Hành Trình: Tiêu Gia Trạch Viện",
				"pos": [180, 800],
				"radius": 78,
				"target_zone": "v1_lang_tieu_gia",
				"target_spawn": [420, 720],
				"color_hex": "#FFD166"
			})
			hub["portals"] = hub_portals
	if mmo_zones_by_id.has("mmo_ma_thu_son_mach"):
		(mmo_zones_by_id["mmo_ma_thu_son_mach"] as Dictionary)["volume"] = 1
		(mmo_zones_by_id["mmo_ma_thu_son_mach"] as Dictionary)["map_role"] = "grind"
	if mmo_zones_by_id.has("mmo_hac_giac_vuc"):
		(mmo_zones_by_id["mmo_hac_giac_vuc"] as Dictionary)["volume"] = 2
		(mmo_zones_by_id["mmo_hac_giac_vuc"] as Dictionary)["map_role"] = "free_pk"

	# 1. Nạp 130 Quái Thường / Tinh Anh / World Boss / Boss Cốt Truyện Quyển I -> V
	var loaded_canon_enemies: int = 0
	for vol_i in range(1, 6):
		var ep: String = "res://data/canon_expansion/enemies/vol%d_enemies.json" % vol_i
		var ed: Dictionary = _load_json_dict(ep)
		var emap: Dictionary = ed.get("enemies", {}) as Dictionary
		for ek in emap.keys():
			enemies_by_id[str(ek)] = emap[ek]
			loaded_canon_enemies += 1
	if loaded_canon_enemies > 0:
		_rebuild_boss_pool_ordered()

	# 2. Nạp 61 Bản Đồ Canon (22 Map Làng 0 Quái + 20 Map Up Quái + 19 Map Boss/PK)
	for vol_i in range(1, 6):
		var mp: String = "res://data/canon_expansion/maps/vol%d_maps.json" % vol_i
		var md: Dictionary = _load_json_dict(mp)
		var mmap: Dictionary = md.get("maps", {}) as Dictionary
		var order_arr: Array = md.get("map_order", mmap.keys()) as Array
		for mid_v in order_arr:
			var mid: String = str(mid_v)
			if not mmap.has(mid):
				continue
			var zdef: Dictionary = (mmap[mid] as Dictionary).duplicate(true)
			zdef["id"] = mid
			zdef["volume"] = int(zdef.get("volume", vol_i))
			zdef["is_canon_v2"] = true
			if not zdef.has("map_role"):
				zdef["map_role"] = "village" if str(zdef.get("zone_type", "")) == "safe" else "grind"
			mmo_zones_by_id[mid] = zdef
			if not canon_zones_order.has(mid):
				canon_zones_order.append(mid)
			if not open_world_zones_order.has(mid):
				open_world_zones_order.append(mid)

	# 3. Nạp 20 Arc + 180 Nhiệm Vụ Chính (có cày cấp kill_mobs) + 388 Hội Thoại + 30 Ủy Thác
	var canon_arcs: Array[Dictionary] = []
	var canon_quests: Array = []
	for vol_i in range(1, 6):
		var qp: String = "res://data/canon_expansion/quests/vol%d_quests.json" % vol_i
		var qd: Dictionary = _load_json_dict(qp)
		if qd.is_empty():
			continue
		for a_v in qd.get("arcs", []):
			if a_v is Dictionary:
				canon_arcs.append((a_v as Dictionary).duplicate(true))
		for q_v in qd.get("main_quests", []):
			if q_v is Dictionary:
				canon_quests.append((q_v as Dictionary).duplicate(true))
		var dlgs: Dictionary = qd.get("dialogues", {}) as Dictionary
		for rk in dlgs.keys():
			memory_dialogues_by_role[str(rk)] = dlgs[rk]
		for b_v in qd.get("bounties", []):
			if b_v is Dictionary:
				canon_bounties_list.append((b_v as Dictionary).duplicate(true))

	# Bảo lưu 11 Chương cũ trong legacy_memory_chapters_by_id để tương thích ngược mem_ch01..ch11
	legacy_memory_chapters_by_id.clear()
	for old_ch in memory_chapters:
		legacy_memory_chapters_by_id[str(old_ch.get("id", ""))] = old_ch

	if not canon_arcs.is_empty():
		canon_arcs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("arc_num", 0)) < int(b.get("arc_num", 0))
		)
		memory_chapters = canon_arcs
	if not canon_quests.is_empty():
		memory_quests_list = canon_quests
	if mmo_zones_by_id.has("v1_lang_tieu_gia"):
		starter_zone_id = "v1_lang_tieu_gia"
	elif not canon_zones_order.is_empty():
		starter_zone_id = str(canon_zones_order[0])
	else:
		starter_zone_id = default_zone_id
	_rebuild_zone_unlock_quest_map()


func get_starter_zone_id() -> String:
	if starter_zone_id != "" and mmo_zones_by_id.has(starter_zone_id):
		return starter_zone_id
	return default_zone_id


func _rebuild_zone_unlock_quest_map() -> void:
	zone_unlock_quest_index.clear()
	zone_unlock_quest_title.clear()

	# Hub trung tâm khởi đầu luôn mở từ Mốc 0
	zone_unlock_quest_index["mmo_o_than_thanh"] = 0
	zone_unlock_quest_title["mmo_o_than_thanh"] = "Khởi Hành Đại Lục Đấu Khí"

	# Quét chính xác 180 Nhiệm Vụ Chính để gắn Mốc NV đầu tiên khai mở từng bản đồ trong 61 bản đồ Canon
	for q_idx in range(memory_quests_list.size()):
		var q_v: Variant = memory_quests_list[q_idx]
		if not (q_v is Dictionary):
			continue
		var qd: Dictionary = q_v as Dictionary
		var q_title: String = str(qd.get("title", "Mốc %d" % (q_idx + 1)))
		for key_z in ["zone_id", "grind_zone_id", "turnin_zone_id"]:
			var zid: String = str(qd.get(key_z, ""))
			if zid != "" and not zone_unlock_quest_index.has(zid):
				zone_unlock_quest_index[zid] = q_idx
				zone_unlock_quest_title[zid] = q_title

	# Các bản đồ Thế Giới Mở Legacy gắn đúng chặng cốt truyện tương ứng
	var legacy_milestones: Dictionary = {
		"mmo_ma_thu_son_mach": { "idx": 10, "title": "Arc 02 — Tiến Vào Ma Thú Sơn Mạch" },
		"mmo_hac_giac_vuc": { "idx": 36, "title": "Quyển II — Tiến Vào Hắc Giác Vực" }
	}
	for lzid in legacy_milestones.keys():
		if not zone_unlock_quest_index.has(lzid):
			var lm: Dictionary = legacy_milestones[lzid] as Dictionary
			zone_unlock_quest_index[lzid] = int(lm["idx"])
			zone_unlock_quest_title[lzid] = str(lm["title"])

	for zid_v in mmo_zones_by_id.keys():
		var zid: String = str(zid_v)
		if zone_unlock_quest_index.has(zid):
			continue
		if zid.begins_with("ch01_"):
			zone_unlock_quest_index[zid] = 0
			zone_unlock_quest_title[zid] = "Arc 01 — Ô Thản Thành"
		elif zid.begins_with("ch02_"):
			zone_unlock_quest_index[zid] = 10
			zone_unlock_quest_title[zid] = "Arc 02 — Ma Thú Sơn Mạch"
		elif zid.begins_with("ch03_"):
			zone_unlock_quest_index[zid] = 18
			zone_unlock_quest_title[zid] = "Arc 03 — Sa Mạc Tháp Qua Nhĩ"
		elif zid.begins_with("ch04_"):
			zone_unlock_quest_index[zid] = 24
			zone_unlock_quest_title[zid] = "Arc 04 — Gia Mã Đế Đô & Vân Lam Sơn"
		else:
			var zdef_fb: Dictionary = mmo_zones_by_id[zid] as Dictionary
			var vol_fb: int = clampi(int(zdef_fb.get("volume", 1)), 1, 5)
			zone_unlock_quest_index[zid] = (vol_fb - 1) * 36
			zone_unlock_quest_title[zid] = "Quyển %d" % vol_fb


func get_zone_unlock_quest_index(zone_id: String) -> int:
	if zone_id == "" or zone_id == "mmo_o_than_thanh":
		return 0
	if zone_unlock_quest_index.has(zone_id):
		return int(zone_unlock_quest_index[zone_id])
	var zdef: Dictionary = get_zone_def(zone_id)
	var vol: int = clampi(int(zdef.get("volume", 1)), 1, 5)
	return (vol - 1) * 36


func get_zone_unlock_quest_title(zone_id: String) -> String:
	if zone_unlock_quest_title.has(zone_id):
		return str(zone_unlock_quest_title[zone_id])
	var req_idx: int = get_zone_unlock_quest_index(zone_id)
	if req_idx >= 0 and req_idx < memory_quests_list.size():
		return str((memory_quests_list[req_idx] as Dictionary).get("title", "Mốc %d" % (req_idx + 1)))
	return "Mốc %d" % (req_idx + 1)


func get_newly_unlocked_zones_at_quest(q_idx: int) -> Array:
	var out: Array = []
	if q_idx <= 0:
		return out
	for zid_v in zone_unlock_quest_index.keys():
		var zid: String = str(zid_v)
		if int(zone_unlock_quest_index[zid]) == q_idx and mmo_zones_by_id.has(zid):
			out.append(zid)
	return out


func _register_volume1_open_world_zones() -> void:
	_zone_colliders_cache.clear()
	# Đảm bảo 3 khu gốc có recommended_realm & bgm
	if mmo_zones_by_id.has("mmo_o_than_thanh"):
		(mmo_zones_by_id["mmo_o_than_thanh"] as Dictionary)["recommended_realm"] = "Đấu Chi Khí (Khu An Toàn)"
		(mmo_zones_by_id["mmo_o_than_thanh"] as Dictionary)["bgm"] = "bgm_peaceful"
	if mmo_zones_by_id.has("mmo_ma_thu_son_mach"):
		(mmo_zones_by_id["mmo_ma_thu_son_mach"] as Dictionary)["recommended_realm"] = "Đấu Giả → Đấu Sư"
		(mmo_zones_by_id["mmo_ma_thu_son_mach"] as Dictionary)["bgm"] = "bgm_wild"
	if mmo_zones_by_id.has("mmo_hac_giac_vuc"):
		(mmo_zones_by_id["mmo_hac_giac_vuc"] as Dictionary)["recommended_realm"] = "Đấu Linh → Đấu Vương (PK Tự Do)"
		(mmo_zones_by_id["mmo_hac_giac_vuc"] as Dictionary)["bgm"] = "bgm_hac_giac"

	var vol1_specs: Array = [
		{ "id": "ch01_tieu_gia", "region": "Ô Thản Thành", "zone_type": "safe", "rec": "Đấu Chi Khí (1–5 Đoạn)", "bgm": "bgm_peaceful", "next": "ch01_hau_son", "boss": "" },
		{ "id": "ch01_hau_son", "region": "Ô Thản Thành", "zone_type": "contest", "rec": "Đấu Chi Khí (5–8 Đoạn)", "bgm": "bgm_wild", "next": "ch01_o_than_thanh", "boss": "tieu_ngoc_boss" },
		{ "id": "ch01_o_than_thanh", "region": "Ô Thản Thành", "zone_type": "contest", "rec": "Đấu Chi Khí (8–9 Đoạn)", "bgm": "bgm_peaceful", "next": "mmo_ma_thu_son_mach", "boss": "gia_liet_ao_boss" },
		{ "id": "ch02_huyen_nhai_dong", "region": "Ma Thú Sơn Mạch", "zone_type": "contest", "rec": "Đấu Giả (1–5 Tinh)", "bgm": "bgm_wild", "next": "ch02_noi_vi_su_vuong", "boss": "" },
		{ "id": "ch02_noi_vi_su_vuong", "region": "Ma Thú Sơn Mạch", "zone_type": "contest", "rec": "Đấu Sư (1–6 Tinh)", "bgm": "bgm_wild", "next": "ch02_thac_nuoc_muc_xa", "boss": "tieu_tu_tinh_su_boss" },
		{ "id": "ch02_thac_nuoc_muc_xa", "region": "Ma Thú Sơn Mạch", "zone_type": "contest", "rec": "Đấu Sư (6–9 Tinh)", "bgm": "bgm_wild", "next": "ch03_thach_mac_thanh", "boss": "muc_xa_boss" },
		{ "id": "ch03_thach_mac_thanh", "region": "Sa Mạc Tháp Qua Nhĩ", "zone_type": "safe", "rec": "Đại Đấu Sư (An Toàn)", "bgm": "bgm_desert", "next": "ch03_oc_dao_diem_le", "boss": "" },
		{ "id": "ch03_oc_dao_diem_le", "region": "Sa Mạc Tháp Qua Nhĩ", "zone_type": "contest", "rec": "Đại Đấu Sư (1–6 Tinh)", "bgm": "bgm_desert", "next": "ch03_dia_huyet_dung_nham", "boss": "" },
		{ "id": "ch03_dia_huyet_dung_nham", "region": "Sa Mạc Tháp Qua Nhĩ", "zone_type": "contest", "rec": "Đại Đấu Sư → Đấu Linh", "bgm": "bgm_lava", "next": "ch03_thanh_thanh_xa_nhan", "boss": "hoa_linh_xa_boss" },
		{ "id": "ch03_thanh_thanh_xa_nhan", "region": "Sa Mạc Tháp Qua Nhĩ", "zone_type": "contest", "rec": "Đấu Linh (1–9 Tinh)", "bgm": "bgm_desert", "next": "ch04_gia_ma_de_do", "boss": "" },
		{ "id": "ch04_gia_ma_de_do", "region": "Gia Mã Đế Đô", "zone_type": "safe", "rec": "Đấu Vương (An Toàn)", "bgm": "bgm_capital", "next": "ch04_dinh_van_lam_son", "boss": "" },
		{ "id": "ch04_dinh_van_lam_son", "region": "Vân Lam Sơn", "zone_type": "contest", "rec": "Đấu Vương → Đấu Hoàng", "bgm": "bgm_yunlan", "next": "mmo_hac_giac_vuc", "boss": "nap_lan_yen_nhien_boss" }
	]

	for sp_v in vol1_specs:
		var sp: Dictionary = sp_v as Dictionary
		var mid: String = str(sp["id"])
		if not world_maps_by_id.has(mid):
			continue
		var zdef: Dictionary = (world_maps_by_id[mid] as Dictionary).duplicate(true)
		var ztype: String = str(sp["zone_type"])
		zdef["id"] = mid
		zdef["region"] = str(sp["region"])
		zdef["zone_type"] = ztype
		zdef["recommended_realm"] = str(sp["rec"])
		zdef["bgm"] = str(zdef.get("bgm", sp["bgm"]))
		zdef["zone_badge"] = "Khu An Toàn (Cấm PK)" if ztype == "safe" else "Khu Tranh Chấp (Cờ PK [B] & Săn Boss)"
		zdef["max_players_per_channel"] = 40
		if not zdef.has("sub_zones") and zdef.has("zones"):
			zdef["sub_zones"] = zdef["zones"]

		var sz: Array = zdef.get("size", [1600, 1024])
		var mw: float = float(sz[0]) if sz.size() >= 2 else 1600.0
		var mh: float = float(sz[1]) if sz.size() >= 2 else 1024.0

		# Đảm bảo mỗi bản đồ Quyển I có Cổng về Ô Thản Thành + Cổng sang vùng kế tiếp
		var portals_out: Array = []
		var p_home: Vector2 = _find_clear_portal_pos(zdef, Vector2(150.0, mh * 0.5), mw, mh)
		portals_out.append({
			"id": "portal_home_" + mid,
			"label": "Về Ô Thản Thành",
			"pos": [snappedf(p_home.x, 0.5), snappedf(p_home.y, 0.5)],
			"radius": 72.0,
			"target_zone": "mmo_o_than_thanh",
			"target_spawn": [1280.0, 860.0],
			"color_hex": "#70D6FF"
		})
		var next_z: String = str(sp.get("next", ""))
		if next_z != "":
			var p_next: Vector2 = _find_clear_portal_pos(zdef, Vector2(mw - 150.0, mh * 0.5), mw, mh)
			portals_out.append({
				"id": "portal_next_" + mid,
				"label": "Tiến Tới Vùng Tiếp Theo",
				"pos": [snappedf(p_next.x, 0.5), snappedf(p_next.y, 0.5)],
				"radius": 72.0,
				"target_zone": next_z,
				"target_spawn": [0.0, 0.0],
				"color_hex": "#80ED99"
			})
		zdef["portals"] = portals_out

		# Chuẩn hóa bãi quái (gỡ điều kiện cốt truyện & thêm World Boss vùng nếu cần)
		var spawns_arr: Array = []
		for raw_sp in zdef.get("spawns", []):
			if raw_sp is Dictionary:
				var s_copy: Dictionary = (raw_sp as Dictionary).duplicate(true)
				var eid: String = str(s_copy.get("enemy_id", ""))
				if eid != "" and enemies_by_id.has(eid):
					if not s_copy.has("respawn_sec"):
						s_copy["respawn_sec"] = 14.0
					spawns_arr.append(s_copy)
		var boss_id: String = str(sp.get("boss", ""))
		if boss_id != "" and enemies_by_id.has(boss_id):
			var has_boss: bool = false
			for s_chk in spawns_arr:
				if str((s_chk as Dictionary).get("enemy_id", "")) == boss_id:
					has_boss = true
					break
			if not has_boss:
				spawns_arr.append({
					"enemy_id": boss_id,
					"pos": [mw * 0.68, mh * 0.50],
					"respawn_sec": 55.0,
					"is_world_boss": true
				})
		zdef["spawns"] = spawns_arr
		mmo_zones_by_id[mid] = zdef

	# Danh sách chuẩn 15 Bản Đồ Thế Giới Mở Quyển I (theo trình tự tu luyện)
	open_world_zones_order = [
		"mmo_o_than_thanh",
		"ch01_tieu_gia",
		"ch01_hau_son",
		"ch01_o_than_thanh",
		"mmo_ma_thu_son_mach",
		"ch02_huyen_nhai_dong",
		"ch02_noi_vi_su_vuong",
		"ch02_thac_nuoc_muc_xa",
		"ch03_thach_mac_thanh",
		"ch03_oc_dao_diem_le",
		"ch03_dia_huyet_dung_nham",
		"ch03_thanh_thanh_xa_nhan",
		"ch04_gia_ma_de_do",
		"ch04_dinh_van_lam_son",
		"mmo_hac_giac_vuc"
	]


const PROP_COLLIDER_RADII: Dictionary = {
	"stele": 28.0,
	"forge_cauldron": 30.0,
	"ancient_altar": 36.0,
	"soul_tower": 32.0,
	"lava_crystal": 26.0,
	"pine": 24.0,
	"bamboo": 20.0,
	"boulder": 34.0,
	"lantern": 14.0,
	"stone_lantern": 18.0,
	"pillar": 26.0,
	"statue": 34.0,
	"blood_pool_altar": 36.0,
	"dragon_core_orb": 30.0,
	"ice_pillar": 26.0,
	"poison_totem": 26.0,
	"star_obelisk": 30.0,
	"chest_closed": 22.0,
	"chest_open": 22.0,
	"bamboo_thicket": 38.0,
	"bamboo_grove_cluster": 36.0,
	"rock_outcrop_cluster": 34.0,
	"volcanic_rock_outcrop": 34.0,
	"city_wall_h": 42.0,
	"city_wall_v": 34.0,
	"cliff_rock_face": 44.0,
	"cliff_corner": 44.0,
	"cliff_forest": 44.0,
	"cliff_desert": 44.0,
	"cliff_volcanic": 44.0,
	"cliff_glacial": 44.0,
	"cliff_abyss": 44.0,
	"waterfall_cliff": 46.0,
	"ancient_dead_tree": 28.0,
	"pavilion": 46.0,
	"alchemy_house": 48.0,
	"market_stall": 38.0,
	"stone_fence": 30.0,
	"citadel_main_keep": 64.0,
	"fortress_watchtower": 38.0,
	"mountain_peak_tall": 60.0,
	"mountain_ridge_wide": 68.0,
	"forest_canopy_cluster": 48.0
}


func _is_raw_point_blocked_in_zdef(zdef: Dictionary, pos: Vector2, mw: float, mh: float, radius: float = 20.0) -> bool:
	if pos.x < 96.0 or pos.x > (mw - 96.0) or pos.y < 96.0 or pos.y > (mh - 96.0):
		return true
	var wg: Dictionary = _load_walk_grid_for_zone(str(zdef.get("id", "")), zdef)
	if not wg.is_empty():
		return _is_point_blocked_in_walk_grid(pos, wg, radius)
	for bp_v in zdef.get("blocked_polys", []):
		if bp_v is Dictionary:
			var pts: PackedVector2Array = _parse_poly_pts((bp_v as Dictionary).get("pts", []))
			if pts.size() >= 3 and _is_point_in_poly_expanded(pos, pts, _compute_poly_aabb(pts), radius):
				return true
	if (zdef.get("blocked_polys", []) as Array).is_empty():
		for br in zdef.get("blocked_rects", []):
			var rc: Rect2 = _parse_zone_rect((br as Dictionary).get("rect", [])) if br is Dictionary else _parse_zone_rect(br)
			if rc.size.x > 1.0 and rc.grow(radius).has_point(pos):
				return true
	var bridge_rects: Array[Rect2] = []
	for bg in zdef.get("bridges", []):
		if bg is Dictionary:
			var brc: Rect2 = _parse_zone_rect((bg as Dictionary).get("rect", []))
			if brc.size.x > 1.0:
				bridge_rects.append(brc)
	for wp_v in zdef.get("water_polys", []):
		if wp_v is Dictionary:
			var pts_w: PackedVector2Array = _parse_poly_pts((wp_v as Dictionary).get("pts", []))
			if pts_w.size() >= 3:
				var aabb_w: Rect2 = _compute_poly_aabb(pts_w)
				if _is_point_in_poly_expanded(pos, pts_w, aabb_w, radius):
					var on_b: bool = false
					for b_rc in bridge_rects:
						if _bridge_walk_rect_for_water(aabb_w, b_rc, radius).has_point(pos):
							on_b = true
							break
					if not on_b:
						return true
	return false


func _is_pos_reachable_in_wg(zdef: Dictionary, pos: Vector2, mw: float, mh: float) -> bool:
	var wg: Dictionary = _load_walk_grid_for_zone(str(zdef.get("id", "")), zdef)
	if wg.is_empty():
		return true
	var cols: int = int(wg.get("cols", 0))
	var rows: int = int(wg.get("rows", 0))
	var ts: float = float(wg.get("tile_size", 16.0))
	var bytes: PackedByteArray = wg["bytes"] as PackedByteArray
	if cols <= 0 or rows <= 0 or bytes.size() < cols * rows:
		return true
	var dsp_arr: Array = zdef.get("default_spawn", [mw * 0.5, mh * 0.5])
	var sx: int = clampi(int(float(dsp_arr[0]) / ts), 0, cols - 1)
	var sy: int = clampi(int(float(dsp_arr[1]) / ts), 0, rows - 1)
	var tx: int = clampi(int(pos.x / ts), 0, cols - 1)
	var ty: int = clampi(int(pos.y / ts), 0, rows - 1)
	if sx == tx and sy == ty:
		return true
	var visited := PackedByteArray()
	visited.resize(cols * rows)
	visited.fill(0)
	var queue: Array[int] = [sy * cols + sx]
	visited[sy * cols + sx] = 1
	var head: int = 0
	var tgt_idx: int = ty * cols + tx
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		if cur == tgt_idx:
			return true
		var cx: int = cur % cols
		var cy: int = cur / cols
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cx + d.x
			var ny: int = cy + d.y
			if nx < 0 or nx >= cols or ny < 0 or ny >= rows:
				continue
			var nidx: int = ny * cols + nx
			if visited[nidx] != 0:
				continue
			var tv: int = bytes[nidx]
			if tv == 0 or tv == 3:
				visited[nidx] = 1
				queue.append(nidx)
	return false


func _find_clear_portal_pos(zdef: Dictionary, desired: Vector2, mw: float, mh: float) -> Vector2:
	if not _is_raw_point_blocked_in_zdef(zdef, desired, mw, mh, 22.0) and _is_pos_reachable_in_wg(zdef, desired, mw, mh):
		return desired
	for raw_pt in zdef.get("portals", []):
		if raw_pt is Dictionary:
			var pa: Array = (raw_pt as Dictionary).get("pos", [])
			if pa.size() >= 2:
				var cand_p := Vector2(float(pa[0]), float(pa[1]))
				if cand_p.distance_to(desired) < 420.0 and not _is_raw_point_blocked_in_zdef(zdef, cand_p, mw, mh, 20.0) and _is_pos_reachable_in_wg(zdef, cand_p, mw, mh):
					return cand_p
	for r_step in [64.0, 128.0, 192.0, 260.0]:
		for ang_i in range(12):
			var ang: float = float(ang_i) * (TAU / 12.0)
			var cand := Vector2(
				clampf(desired.x + cos(ang) * r_step, 116.0, mw - 116.0),
				clampf(desired.y + sin(ang) * r_step, 116.0, mh - 116.0)
			)
			if not _is_raw_point_blocked_in_zdef(zdef, cand, mw, mh, 20.0) and _is_pos_reachable_in_wg(zdef, cand, mw, mh):
				return cand
	var dsp_arr: Array = zdef.get("default_spawn", [mw * 0.5, mh * 0.5])
	return Vector2(float(dsp_arr[0]), float(dsp_arr[1]))


func clear_zone_collider_cache(zone_id: String = "") -> void:
	if zone_id == "":
		_zone_colliders_cache.clear()
		_zone_terrain_cache.clear()
		_walk_grid_cache.clear()
	else:
		_zone_colliders_cache.erase(zone_id)
		_zone_terrain_cache.erase(zone_id)
		_walk_grid_cache.erase(zone_id)


var _walk_grid_cache: Dictionary = {}


func _resolve_walk_grid_id(zone_id: String, zdef: Dictionary) -> String:
	var mem_src: String = str(zdef.get("memory_source_map_id", ""))
	if mem_src != "":
		return mem_src
	if zone_id.begins_with("mem_") or zone_id.begins_with("story_") or zone_id.begins_with("tower_inst_") or zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("guild_boss_") or zone_id.begins_with("territory_war_") or bool(zdef.get("is_instanced_dungeon", false)):
		var bg_p: String = str(zdef.get("full_map_bg", ""))
		if bg_p != "":
			return bg_p.get_file().get_basename()
	return zone_id


func _compile_walk_grid_dict(raw_wg: Dictionary) -> Dictionary:
	if raw_wg.is_empty():
		return {}
	var cols: int = int(raw_wg.get("cols", 0))
	var rows: int = int(raw_wg.get("rows", 0))
	var ts: float = float(raw_wg.get("tile_size", 32.0))
	var rows_data: Array = raw_wg.get("rows_data", []) as Array
	if cols <= 0 or rows <= 0 or ts <= 1.0 or rows_data.size() < rows:
		return {}
	var bytes := PackedByteArray()
	bytes.resize(cols * rows)
	for ry in range(rows):
		var line_s: String = str(rows_data[ry])
		var row_off: int = ry * cols
		var limit_x: int = mini(cols, line_s.length())
		for rx in range(limit_x):
			var c_code: int = line_s.unicode_at(rx)
			if c_code == 35: # '#'
				bytes[row_off + rx] = 1
			elif c_code == 126: # '~'
				bytes[row_off + rx] = 2
			elif c_code == 66: # 'B'
				bytes[row_off + rx] = 3
			elif c_code == 113: # 'q' solid TL
				bytes[row_off + rx] = 4
			elif c_code == 101: # 'e' solid TR
				bytes[row_off + rx] = 5
			elif c_code == 122: # 'z' solid BL
				bytes[row_off + rx] = 6
			elif c_code == 99: # 'c' solid BR
				bytes[row_off + rx] = 7
			elif c_code == 81: # 'Q' water TL
				bytes[row_off + rx] = 8
			elif c_code == 69: # 'E' water TR
				bytes[row_off + rx] = 9
			elif c_code == 90: # 'Z' water BL
				bytes[row_off + rx] = 10
			elif c_code == 67: # 'C' water BR
				bytes[row_off + rx] = 11
			else:
				bytes[row_off + rx] = 0
	return { "tile_size": ts, "cols": cols, "rows": rows, "bytes": bytes, "rows_data": rows_data }


func _load_walk_grid_for_zone(zone_id: String, zdef: Dictionary) -> Dictionary:
	if zdef.has("walk_grid") and zdef["walk_grid"] is Dictionary:
		return _compile_walk_grid_dict(zdef["walk_grid"] as Dictionary)
	var wg_id: String = _resolve_walk_grid_id(zone_id, zdef)
	if wg_id == "":
		return {}
	if _walk_grid_cache.has(wg_id):
		return _walk_grid_cache[wg_id] as Dictionary
	var wg_path: String = "res://data/walk_grids/%s.json" % wg_id
	var compiled: Dictionary = {}
	if FileAccess.file_exists(wg_path):
		compiled = _compile_walk_grid_dict(_load_json_dict(wg_path))
	_walk_grid_cache[wg_id] = compiled
	return compiled


func _parse_zone_rect(raw: Variant) -> Rect2:
	if raw is Rect2:
		return raw as Rect2
	if raw is Array:
		var arr: Array = raw as Array
		if arr.size() >= 4:
			return Rect2(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))
	return Rect2()


func _parse_poly_pts(raw: Variant) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not (raw is Array):
		return out
	for pt_v in (raw as Array):
		if pt_v is Array and (pt_v as Array).size() >= 2:
			out.append(Vector2(float((pt_v as Array)[0]), float((pt_v as Array)[1])))
		elif pt_v is Vector2:
			out.append(pt_v as Vector2)
	return out


func _compute_poly_aabb(pts: PackedVector2Array) -> Rect2:
	if pts.is_empty():
		return Rect2()
	var min_v: Vector2 = pts[0]
	var max_v: Vector2 = pts[0]
	for i in range(1, pts.size()):
		var p: Vector2 = pts[i]
		min_v.x = minf(min_v.x, p.x)
		min_v.y = minf(min_v.y, p.y)
		max_v.x = maxf(max_v.x, p.x)
		max_v.y = maxf(max_v.y, p.y)
	return Rect2(min_v, max_v - min_v)


func _is_point_in_poly_expanded(pos: Vector2, pts: PackedVector2Array, aabb: Rect2, margin: float) -> bool:
	if pts.size() < 3:
		return false
	var exp_box := aabb.grow(margin)
	if not exp_box.has_point(pos):
		return false
	if Geometry2D.is_point_in_polygon(pos, pts):
		return true
	if margin <= 0.0:
		return false
	var m2: float = margin * margin
	var n: int = pts.size()
	for i in range(n):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var cp: Vector2 = Geometry2D.get_closest_point_to_segment(pos, a, b)
		if pos.distance_squared_to(cp) < m2:
			return true
	return false


func _push_out_of_poly(pos: Vector2, pts: PackedVector2Array, aabb: Rect2, margin: float) -> Vector2:
	if pts.size() < 3:
		return pos
	var exp_box := aabb.grow(margin)
	if not exp_box.has_point(pos):
		return pos
	var inside: bool = Geometry2D.is_point_in_polygon(pos, pts)
	var best_cp: Vector2 = pos
	var best_d2: float = INF
	var n: int = pts.size()
	for i in range(n):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var cp: Vector2 = Geometry2D.get_closest_point_to_segment(pos, a, b)
		var d2: float = pos.distance_squared_to(cp)
		if d2 < best_d2:
			best_d2 = d2
			best_cp = cp
	if not inside and best_d2 >= margin * margin:
		return pos
	var dir: Vector2 = (best_cp - pos) if inside else (pos - best_cp)
	var d_len: float = dir.length()
	if d_len < 0.001:
		var center_v: Vector2 = aabb.get_center()
		dir = (pos - center_v).normalized() if pos.distance_to(center_v) > 0.001 else Vector2(0.0, 1.0)
	else:
		dir /= d_len
	return best_cp + dir * (margin + 0.5)


func get_zone_terrain_obstacles(zone_id: String) -> Dictionary:
	if _zone_terrain_cache.has(zone_id):
		return _zone_terrain_cache[zone_id] as Dictionary
	var zdef: Dictionary = get_zone_def(zone_id)
	var blocked: Array[Rect2] = []
	for br in zdef.get("blocked_rects", []):
		if br is Dictionary:
			var rc: Rect2 = _parse_zone_rect((br as Dictionary).get("rect", []))
			if rc.size.x > 1.0 and rc.size.y > 1.0:
				blocked.append(rc)
		elif br is Array or br is Rect2:
			var rc2: Rect2 = _parse_zone_rect(br)
			if rc2.size.x > 1.0 and rc2.size.y > 1.0:
				blocked.append(rc2)
	var water: Array[Rect2] = []
	for wz in zdef.get("water_zones", []):
		if wz is Dictionary:
			var wrc: Rect2 = _parse_zone_rect((wz as Dictionary).get("rect", []))
			if wrc.size.x > 1.0 and wrc.size.y > 1.0:
				water.append(wrc)
	var bridges: Array[Rect2] = []
	for bg in zdef.get("bridges", []):
		if bg is Dictionary:
			var brc: Rect2 = _parse_zone_rect((bg as Dictionary).get("rect", []))
			if brc.size.x > 1.0 and brc.size.y > 1.0:
				bridges.append(brc)
	var blocked_polys: Array = []
	for bp_v in zdef.get("blocked_polys", []):
		if bp_v is Dictionary:
			var pts_b: PackedVector2Array = _parse_poly_pts((bp_v as Dictionary).get("pts", []))
			if pts_b.size() >= 3:
				blocked_polys.append({ "pts": pts_b, "aabb": _compute_poly_aabb(pts_b) })
	var water_polys: Array = []
	for wp_v in zdef.get("water_polys", []):
		if wp_v is Dictionary:
			var pts_w: PackedVector2Array = _parse_poly_pts((wp_v as Dictionary).get("pts", []))
			if pts_w.size() >= 3:
				water_polys.append({ "pts": pts_w, "aabb": _compute_poly_aabb(pts_w) })
	var unmatched_blocked: Array[Rect2] = []
	for b_rc in blocked:
		var b_cent: Vector2 = b_rc.get_center()
		var covered: bool = false
		for bp_d in blocked_polys:
			var bp_dict: Dictionary = bp_d as Dictionary
			var pts_chk: PackedVector2Array = bp_dict["pts"] as PackedVector2Array
			var aabb_chk: Rect2 = bp_dict["aabb"] as Rect2
			if aabb_chk.intersects(b_rc) or _is_point_in_poly_expanded(b_cent, pts_chk, aabb_chk, 8.0):
				covered = true
				break
		if not covered:
			unmatched_blocked.append(b_rc)
	var parsed: Dictionary = {
		"blocked_rects": blocked,
		"unmatched_blocked_rects": unmatched_blocked,
		"water_rects": water,
		"bridge_rects": bridges,
		"blocked_polys": blocked_polys,
		"water_polys": water_polys,
		"walk_grid": _load_walk_grid_for_zone(zone_id, zdef)
	}
	_zone_terrain_cache[zone_id] = parsed
	return parsed


func _push_deep_cell_toward_walkable(pos: Vector2, start_x: int, start_y: int, bytes: PackedByteArray, cols: int, rows: int, ts: float, actor_radius: float) -> Vector2:
	var visited: Dictionary = { start_y * cols + start_x: true }
	var queue: Array[Vector2i] = [Vector2i(start_x, start_y)]
	var head: int = 0
	while head < queue.size() and head < 480:
		var c: Vector2i = queue[head]
		head += 1
		var cval: int = bytes[c.y * cols + c.x]
		if cval == 0 or cval == 3:
			var target_c := Vector2((float(c.x) + 0.5) * ts, (float(c.y) + 0.5) * ts)
			var push_extra: float = maxf(0.0, actor_radius + 0.5 - ts * 0.5)
			var out_p := target_c
			var blk_l: bool = c.x > 0 and bytes[c.y * cols + c.x - 1] != 0 and bytes[c.y * cols + c.x - 1] != 3
			var blk_r: bool = c.x + 1 < cols and bytes[c.y * cols + c.x + 1] != 0 and bytes[c.y * cols + c.x + 1] != 3
			var blk_u: bool = c.y > 0 and bytes[(c.y - 1) * cols + c.x] != 0 and bytes[(c.y - 1) * cols + c.x] != 3
			var blk_d: bool = c.y + 1 < rows and bytes[(c.y + 1) * cols + c.x] != 0 and bytes[(c.y + 1) * cols + c.x] != 3
			if blk_l and not blk_r:
				out_p.x += push_extra
			elif blk_r and not blk_l:
				out_p.x -= push_extra
			if blk_u and not blk_d:
				out_p.y += push_extra
			elif blk_d and not blk_u:
				out_p.y -= push_extra
			return out_p
		for dir_v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = c.x + dir_v.x
			var ny: int = c.y + dir_v.y
			if nx >= 0 and nx < cols and ny >= 0 and ny < rows:
				var key: int = ny * cols + nx
				if not visited.has(key):
					visited[key] = true
					queue.append(Vector2i(nx, ny))
	return pos


func _walk_grid_tri_closest_and_inside(val: int, rx0: float, ry0: float, ts: float, pos: Vector2) -> Vector3:
	var tri_dir: int = (val - 4) % 4
	var u: float = pos.x - rx0
	var v: float = pos.y - ry0
	var in_box: bool = u >= 0.0 and u <= ts and v >= 0.0 and v <= ts
	var inside: bool = false
	var v0: Vector2
	var v1: Vector2
	var v2: Vector2
	if tri_dir == 0: # TL ◤
		inside = in_box and (u + v <= ts)
		v0 = Vector2(rx0, ry0)
		v1 = Vector2(rx0 + ts, ry0)
		v2 = Vector2(rx0, ry0 + ts)
	elif tri_dir == 1: # TR ◥
		inside = in_box and (u >= v)
		v0 = Vector2(rx0, ry0)
		v1 = Vector2(rx0 + ts, ry0)
		v2 = Vector2(rx0 + ts, ry0 + ts)
	elif tri_dir == 2: # BL ◣
		inside = in_box and (v >= u)
		v0 = Vector2(rx0, ry0)
		v1 = Vector2(rx0 + ts, ry0 + ts)
		v2 = Vector2(rx0, ry0 + ts)
	else: # BR ◢
		inside = in_box and (u + v >= ts)
		v0 = Vector2(rx0 + ts, ry0)
		v1 = Vector2(rx0 + ts, ry0 + ts)
		v2 = Vector2(rx0, ry0 + ts)
	var cp0: Vector2 = Geometry2D.get_closest_point_to_segment(pos, v0, v1)
	var cp1: Vector2 = Geometry2D.get_closest_point_to_segment(pos, v1, v2)
	var cp2: Vector2 = Geometry2D.get_closest_point_to_segment(pos, v2, v0)
	var best_cp: Vector2 = cp0
	var best_d2: float = pos.distance_squared_to(cp0)
	var d1: float = pos.distance_squared_to(cp1)
	if d1 < best_d2:
		best_d2 = d1
		best_cp = cp1
	var d2: float = pos.distance_squared_to(cp2)
	if d2 < best_d2:
		best_cp = cp2
	return Vector3(best_cp.x, best_cp.y, 1.0 if inside else 0.0)


func _walk_grid_tri_hyp_push(val: int, rx0: float, ry0: float, ts: float, pos: Vector2, actor_radius: float) -> Vector2:
	var tri_dir: int = (val - 4) % 4
	var ha: Vector2
	var hb: Vector2
	var n_out: Vector2
	const INV_SQRT2: float = 0.70710678
	if tri_dir == 0: # TL -> push SE
		ha = Vector2(rx0 + ts, ry0)
		hb = Vector2(rx0, ry0 + ts)
		n_out = Vector2(INV_SQRT2, INV_SQRT2)
	elif tri_dir == 1: # TR -> push SW
		ha = Vector2(rx0, ry0)
		hb = Vector2(rx0 + ts, ry0 + ts)
		n_out = Vector2(-INV_SQRT2, INV_SQRT2)
	elif tri_dir == 2: # BL -> push NE
		ha = Vector2(rx0, ry0)
		hb = Vector2(rx0 + ts, ry0 + ts)
		n_out = Vector2(INV_SQRT2, -INV_SQRT2)
	else: # BR -> push NW
		ha = Vector2(rx0 + ts, ry0)
		hb = Vector2(rx0, ry0 + ts)
		n_out = Vector2(-INV_SQRT2, -INV_SQRT2)
	var hyp_cp: Vector2 = Geometry2D.get_closest_point_to_segment(pos, ha, hb)
	return hyp_cp + n_out * (actor_radius + 0.5)


func _push_out_of_walk_grid(pos: Vector2, wg: Dictionary, actor_radius: float) -> Vector2:
	var cols: int = int(wg.get("cols", 0))
	var rows: int = int(wg.get("rows", 0))
	var ts: float = float(wg.get("tile_size", 32.0))
	if cols <= 0 or rows <= 0:
		return pos
	var bytes: PackedByteArray = wg["bytes"] as PackedByteArray
	var cur: Vector2 = pos
	var r2: float = actor_radius * actor_radius
	var ix0: int = maxi(0, int(floor((cur.x - actor_radius - ts * 0.5) / ts)))
	var ix1: int = mini(cols - 1, int(floor((cur.x + actor_radius + ts * 0.5) / ts)))
	var iy0: int = maxi(0, int(floor((cur.y - actor_radius - ts * 0.5) / ts)))
	var iy1: int = mini(rows - 1, int(floor((cur.y + actor_radius + ts * 0.5) / ts)))
	for iy in range(iy0, iy1 + 1):
		var row_off: int = iy * cols
		var ry0: float = float(iy) * ts
		var ry1: float = ry0 + ts
		for ix in range(ix0, ix1 + 1):
			var val: int = bytes[row_off + ix]
			if val == 0 or val == 3:
				continue
			var rx0: float = float(ix) * ts
			if val >= 4:
				var tri_q: Vector3 = _walk_grid_tri_closest_and_inside(val, rx0, ry0, ts, cur)
				var cp_t := Vector2(tri_q.x, tri_q.y)
				if tri_q.z > 0.5:
					cur = _walk_grid_tri_hyp_push(val, rx0, ry0, ts, cur, actor_radius)
				else:
					var diff_t: Vector2 = cur - cp_t
					var d2_t: float = diff_t.length_squared()
					if d2_t < r2:
						if d2_t > 0.0001:
							cur = cp_t + (diff_t / sqrt(d2_t)) * (actor_radius + 0.5)
						else:
							cur = _walk_grid_tri_hyp_push(val, rx0, ry0, ts, cur, actor_radius)
				continue
			var rx1: float = rx0 + ts
			var cp := Vector2(clampf(cur.x, rx0, rx1), clampf(cur.y, ry0, ry1))
			var diff: Vector2 = cur - cp
			var d2: float = diff.length_squared()
			if d2 >= r2:
				continue
			if d2 > 0.0001:
				cur = cp + (diff / sqrt(d2)) * (actor_radius + 0.5)
			else:
				cur = _push_deep_cell_toward_walkable(cur, ix, iy, bytes, cols, rows, ts, actor_radius)
	return cur


func _is_point_blocked_in_walk_grid(pos: Vector2, wg: Dictionary, actor_radius: float) -> bool:
	var cols: int = int(wg.get("cols", 0))
	var rows: int = int(wg.get("rows", 0))
	var ts: float = float(wg.get("tile_size", 32.0))
	if cols <= 0 or rows <= 0:
		return false
	var bytes: PackedByteArray = wg["bytes"] as PackedByteArray
	var r2: float = actor_radius * actor_radius
	var ix0: int = maxi(0, int(floor((pos.x - actor_radius) / ts)))
	var ix1: int = mini(cols - 1, int(floor((pos.x + actor_radius) / ts)))
	var iy0: int = maxi(0, int(floor((pos.y - actor_radius) / ts)))
	var iy1: int = mini(rows - 1, int(floor((pos.y + actor_radius) / ts)))
	for iy in range(iy0, iy1 + 1):
		var row_off: int = iy * cols
		var ry0: float = float(iy) * ts
		var ry1: float = ry0 + ts
		for ix in range(ix0, ix1 + 1):
			var val: int = bytes[row_off + ix]
			if val == 0 or val == 3:
				continue
			var rx0: float = float(ix) * ts
			if val >= 4:
				var tri_q: Vector3 = _walk_grid_tri_closest_and_inside(val, rx0, ry0, ts, pos)
				if tri_q.z > 0.5 or pos.distance_squared_to(Vector2(tri_q.x, tri_q.y)) < r2:
					return true
				continue
			var rx1: float = rx0 + ts
			var cp := Vector2(clampf(pos.x, rx0, rx1), clampf(pos.y, ry0, ry1))
			if pos.distance_squared_to(cp) < r2:
				return true
	return false


func get_zone_colliders(zone_id: String) -> Array:
	if _zone_colliders_cache.has(zone_id):
		return _zone_colliders_cache[zone_id] as Array
	var zdef: Dictionary = get_zone_def(zone_id)
	var out: Array = []
	for pr in zdef.get("props", []):
		if not (pr is Dictionary):
			continue
		var ptype: String = str(pr.get("type", ""))
		var parr: Array = pr.get("pos", [])
		if parr.size() < 2:
			continue
		var pvec := Vector2(float(parr[0]), float(parr[1]))
		if ptype == "gate":
			# Archway: open walk-through center, solid left & right gate pillars
			out.append({ "pos": pvec + Vector2(-48.0, 0.0), "radius": 14.0, "type": "gate_pillar" })
			out.append({ "pos": pvec + Vector2(48.0, 0.0), "radius": 14.0, "type": "gate_pillar" })
			continue
		var rad: float = float(PROP_COLLIDER_RADII.get(ptype, 0.0))
		if rad <= 0.0:
			continue
		out.append({ "pos": pvec, "radius": rad, "type": ptype })
	_zone_colliders_cache[zone_id] = out
	return out


func _push_out_of_rect(pos: Vector2, rc: Rect2, margin: float) -> Vector2:
	var exp_rc := Rect2(
		rc.position.x - margin,
		rc.position.y - margin,
		rc.size.x + margin * 2.0,
		rc.size.y + margin * 2.0
	)
	if not exp_rc.has_point(pos):
		return pos
	var d_left: float = pos.x - exp_rc.position.x
	var d_right: float = exp_rc.end.x - pos.x
	var d_top: float = pos.y - exp_rc.position.y
	var d_bot: float = exp_rc.end.y - pos.y
	var min_d: float = minf(minf(d_left, d_right), minf(d_top, d_bot))
	if min_d == d_left:
		return Vector2(exp_rc.position.x - 0.5, pos.y)
	elif min_d == d_right:
		return Vector2(exp_rc.end.x + 0.5, pos.y)
	elif min_d == d_top:
		return Vector2(pos.x, exp_rc.position.y - 0.5)
	return Vector2(pos.x, exp_rc.end.y + 0.5)


func _clamp_point_into_rect(pos: Vector2, rc: Rect2, inset: float = 0.0) -> Vector2:
	var safe_inset_x: float = minf(inset, rc.size.x * 0.25)
	var safe_inset_y: float = minf(inset, rc.size.y * 0.25)
	return Vector2(
		clampf(pos.x, rc.position.x + safe_inset_x, rc.end.x - safe_inset_x),
		clampf(pos.y, rc.position.y + safe_inset_y, rc.end.y - safe_inset_y)
	)


func _bridge_walk_rect_for_water(w_rc: Rect2, b_rc: Rect2, actor_radius: float) -> Rect2:
	var pad: float = actor_radius + 4.0
	var b_is_vert: bool = b_rc.size.y >= b_rc.size.x if absf(b_rc.size.x - b_rc.size.y) > 8.0 else (w_rc.size.x >= w_rc.size.y)
	if b_is_vert:
		return Rect2(b_rc.position.x, b_rc.position.y - pad, b_rc.size.x, b_rc.size.y + pad * 2.0)
	return Rect2(b_rc.position.x - pad, b_rc.position.y, b_rc.size.x + pad * 2.0, b_rc.size.y)


func _resolve_water_vs_bridges(pos: Vector2, water_rects: Array, bridge_rects: Array, actor_radius: float) -> Vector2:
	var cur: Vector2 = pos
	for w_v in water_rects:
		var w_rc: Rect2 = w_v as Rect2
		var w_exp := Rect2(
			w_rc.position.x - actor_radius,
			w_rc.position.y - actor_radius,
			w_rc.size.x + actor_radius * 2.0,
			w_rc.size.y + actor_radius * 2.0
		)
		if not w_exp.has_point(cur):
			continue
		var on_bridge: bool = false
		for b_v in bridge_rects:
			if _bridge_walk_rect_for_water(w_rc, b_v as Rect2, actor_radius).has_point(cur):
				on_bridge = true
				break
		if on_bridge:
			continue
		var bank_pt: Vector2 = _push_out_of_rect(cur, w_rc, actor_radius)
		var best_pt: Vector2 = bank_pt
		var best_dist: float = cur.distance_to(bank_pt)
		var rail_inset: float = minf(8.0, actor_radius * 0.4)
		for b_v in bridge_rects:
			var b_rc: Rect2 = _bridge_walk_rect_for_water(w_rc, b_v as Rect2, actor_radius)
			var clamped_b: Vector2 = _clamp_point_into_rect(cur, b_rc, rail_inset)
			var d_b: float = cur.distance_to(clamped_b)
			if d_b < best_dist:
				best_dist = d_b
				best_pt = clamped_b
		cur = best_pt
	return cur


func _resolve_water_polys_vs_bridges(pos: Vector2, water_polys: Array, bridge_rects: Array, actor_radius: float) -> Vector2:
	var cur: Vector2 = pos
	for wp_v in water_polys:
		var wp: Dictionary = wp_v as Dictionary
		var pts: PackedVector2Array = wp["pts"] as PackedVector2Array
		var aabb: Rect2 = wp["aabb"] as Rect2
		if not _is_point_in_poly_expanded(cur, pts, aabb, actor_radius):
			continue
		var on_bridge: bool = false
		for b_v in bridge_rects:
			if _bridge_walk_rect_for_water(aabb, b_v as Rect2, actor_radius).has_point(cur):
				on_bridge = true
				break
		if on_bridge:
			continue
		var bank_pt: Vector2 = _push_out_of_poly(cur, pts, aabb, actor_radius)
		var best_pt: Vector2 = bank_pt
		var best_dist: float = cur.distance_to(bank_pt)
		var rail_inset: float = minf(8.0, actor_radius * 0.4)
		for b_v in bridge_rects:
			var b_rc: Rect2 = _bridge_walk_rect_for_water(aabb, b_v as Rect2, actor_radius)
			var clamped_b: Vector2 = _clamp_point_into_rect(cur, b_rc, rail_inset)
			var d_b: float = cur.distance_to(clamped_b)
			if d_b < best_dist:
				best_dist = d_b
				best_pt = clamped_b
		cur = best_pt
	return cur


func resolve_prop_collisions(zone_id: String, pos: Vector2, actor_radius: float = 14.0) -> Vector2:
	var cols: Array = get_zone_colliders(zone_id)
	var terrain: Dictionary = get_zone_terrain_obstacles(zone_id)
	var wg: Dictionary = terrain.get("walk_grid", {}) as Dictionary
	var has_wg: bool = not wg.is_empty()
	var blocked_rects: Array = terrain.get("blocked_rects", [])
	var unmatched_blocked_rects: Array = terrain.get("unmatched_blocked_rects", [])
	var water_rects: Array = terrain.get("water_rects", [])
	var blocked_polys: Array = terrain.get("blocked_polys", [])
	var water_polys: Array = terrain.get("water_polys", [])
	var bridge_rects: Array = terrain.get("bridge_rects", [])
	var cur: Vector2 = pos
	if has_wg or not cols.is_empty() or not blocked_rects.is_empty() or not water_rects.is_empty() or not blocked_polys.is_empty() or not water_polys.is_empty():
		for _pass in range(4):
			for c_v in cols:
				var c: Dictionary = c_v as Dictionary
				var cpos: Vector2 = c["pos"] as Vector2
				var min_d: float = float(c["radius"]) + actor_radius
				var diff: Vector2 = cur - cpos
				var dist_sq: float = diff.length_squared()
				if dist_sq < min_d * min_d:
					var dist: float = sqrt(dist_sq)
					var push_dir: Vector2 = (diff / dist) if dist > 0.001 else Vector2(0.0, 1.0)
					cur = cpos + push_dir * min_d
			if has_wg:
				cur = _push_out_of_walk_grid(cur, wg, actor_radius)
			else:
				if not blocked_polys.is_empty():
					for bp_v in blocked_polys:
						var bp: Dictionary = bp_v as Dictionary
						cur = _push_out_of_poly(cur, bp["pts"] as PackedVector2Array, bp["aabb"] as Rect2, actor_radius)
					for ub_v in unmatched_blocked_rects:
						cur = _push_out_of_rect(cur, ub_v as Rect2, actor_radius)
				else:
					for b_v in blocked_rects:
						cur = _push_out_of_rect(cur, b_v as Rect2, actor_radius)
				if not water_polys.is_empty():
					cur = _resolve_water_polys_vs_bridges(cur, water_polys, bridge_rects, actor_radius)
				elif not water_rects.is_empty():
					cur = _resolve_water_vs_bridges(cur, water_rects, bridge_rects, actor_radius)
	var bounds: Rect2 = get_zone_bounds(zone_id)
	cur.x = clampf(cur.x, bounds.position.x, bounds.end.x)
	cur.y = clampf(cur.y, bounds.position.y, bounds.end.y)
	return cur


func resolve_movement_segment(zone_id: String, from_pos: Vector2, to_pos: Vector2, actor_radius: float = 14.0) -> Vector2:
	var delta: Vector2 = to_pos - from_pos
	var dist: float = delta.length()
	if dist <= 10.0:
		return resolve_prop_collisions(zone_id, to_pos, actor_radius)
	var steps: int = clampi(int(ceil(dist / 10.0)), 2, 48)
	var step_v: Vector2 = delta / float(steps)
	var cur: Vector2 = from_pos
	for _i in range(steps):
		cur = resolve_prop_collisions(zone_id, cur + step_v, actor_radius)
	return cur


func resolve_teleport_landing(zone_id: String, from_pos: Vector2, target_pos: Vector2, actor_radius: float = 14.0) -> Vector2:
	var bounds: Rect2 = get_zone_bounds(zone_id)
	var tgt := Vector2(clampf(target_pos.x, bounds.position.x, bounds.end.x), clampf(target_pos.y, bounds.position.y, bounds.end.y))
	if not is_point_blocked(zone_id, tgt, actor_radius * 0.85):
		return resolve_prop_collisions(zone_id, tgt, actor_radius)
	var delta: Vector2 = from_pos - tgt
	var dist: float = delta.length()
	var steps: int = clampi(int(ceil(dist / 16.0)), 2, 24)
	var back_dir: Vector2 = (delta / dist) if dist > 0.01 else Vector2.LEFT
	var side_dir := Vector2(-back_dir.y, back_dir.x)
	for i in range(1, steps + 1):
		var base_p: Vector2 = tgt.lerp(from_pos, float(i) / float(steps))
		for lat in [0.0, 28.0, -28.0]:
			var cand: Vector2 = base_p + side_dir * lat
			if not is_point_blocked(zone_id, cand, actor_radius * 0.85):
				return resolve_prop_collisions(zone_id, cand, actor_radius)
	return resolve_prop_collisions(zone_id, from_pos, actor_radius)


func is_point_blocked(zone_id: String, pos: Vector2, actor_radius: float = 16.0) -> bool:
	var bounds: Rect2 = get_zone_bounds(zone_id)
	if not bounds.has_point(pos):
		return true
	var terrain: Dictionary = get_zone_terrain_obstacles(zone_id)
	var wg: Dictionary = terrain.get("walk_grid", {}) as Dictionary
	if not wg.is_empty():
		if _is_point_blocked_in_walk_grid(pos, wg, actor_radius):
			return true
	else:
		var blocked_polys: Array = terrain.get("blocked_polys", [])
		if not blocked_polys.is_empty():
			for bp_v in blocked_polys:
				var bp: Dictionary = bp_v as Dictionary
				if _is_point_in_poly_expanded(pos, bp["pts"] as PackedVector2Array, bp["aabb"] as Rect2, actor_radius):
					return true
			for ub_v in terrain.get("unmatched_blocked_rects", []):
				var ub_rc: Rect2 = ub_v as Rect2
				if ub_rc.grow(actor_radius).has_point(pos):
					return true
		else:
			for b_v in terrain.get("blocked_rects", []):
				var b_rc: Rect2 = b_v as Rect2
				if b_rc.grow(actor_radius).has_point(pos):
					return true
		var bridge_rects: Array = terrain.get("bridge_rects", [])
		var water_polys: Array = terrain.get("water_polys", [])
		if not water_polys.is_empty():
			for wp_v in water_polys:
				var wp: Dictionary = wp_v as Dictionary
				var aabb_w: Rect2 = wp["aabb"] as Rect2
				if _is_point_in_poly_expanded(pos, wp["pts"] as PackedVector2Array, aabb_w, actor_radius):
					var on_b: bool = false
					for bg_v in bridge_rects:
						if _bridge_walk_rect_for_water(aabb_w, bg_v as Rect2, actor_radius).has_point(pos):
							on_b = true
							break
					if not on_b:
						return true
		else:
			for w_v in terrain.get("water_rects", []):
				var w_rc: Rect2 = w_v as Rect2
				if w_rc.grow(actor_radius).has_point(pos):
					var on_b: bool = false
					for bg_v in bridge_rects:
						if _bridge_walk_rect_for_water(w_rc, bg_v as Rect2, actor_radius).has_point(pos):
							on_b = true
							break
					if not on_b:
						return true
	for c_v in get_zone_colliders(zone_id):
		var c: Dictionary = c_v as Dictionary
		var cpos: Vector2 = c["pos"] as Vector2
		var min_d: float = float(c["radius"]) + actor_radius * 0.7
		if pos.distance_squared_to(cpos) < min_d * min_d:
			return true
	return false


func is_segment_clear(zone_id: String, from_pos: Vector2, to_pos: Vector2, actor_radius: float = 12.0) -> bool:
	var dist: float = from_pos.distance_to(to_pos)
	var samples: int = clampi(int(ceil(dist / 12.0)), 2, 96)
	for i in range(1, samples):
		var pt: Vector2 = from_pos.lerp(to_pos, float(i) / float(samples))
		if is_point_blocked(zone_id, pt, actor_radius):
			return false
	return true


func _grid_bfs_waypoint(zone_id: String, wg: Dictionary, from_pos: Vector2, to_pos: Vector2) -> Vector2:
	var cols: int = int(wg.get("cols", 0))
	var rows: int = int(wg.get("rows", 0))
	var ts: float = float(wg.get("tile_size", 32.0))
	if cols <= 0 or rows <= 0:
		return to_pos
	var bytes: PackedByteArray = wg["bytes"] as PackedByteArray
	var total: int = cols * rows
	var oob_margin: int = maxi(1, int(ceil(96.0 / ts)))
	var sx: int = clampi(int(from_pos.x / ts), oob_margin, cols - oob_margin - 1)
	var sy: int = clampi(int(from_pos.y / ts), oob_margin, rows - oob_margin - 1)
	var gx: int = clampi(int(to_pos.x / ts), oob_margin, cols - oob_margin - 1)
	var gy: int = clampi(int(to_pos.y / ts), oob_margin, rows - oob_margin - 1)
	var start_idx: int = sy * cols + sx
	var goal_idx: int = gy * cols + gx

	# Nudge start if sitting on a blocked or sloped edge cell
	if bytes[start_idx] != 0 and bytes[start_idx] != 3:
		var alt_s: Vector2 = resolve_prop_collisions(zone_id, from_pos, 14.0)
		sx = clampi(int(alt_s.x / ts), oob_margin, cols - oob_margin - 1)
		sy = clampi(int(alt_s.y / ts), oob_margin, rows - oob_margin - 1)
		start_idx = sy * cols + sx

	var parent := PackedInt32Array()
	parent.resize(total)
	parent.fill(-1)
	parent[start_idx] = start_idx

	var queue := PackedInt32Array([start_idx])
	var head: int = 0
	var best_idx: int = start_idx
	var best_h2: float = float((gx - sx) * (gx - sx) + (gy - sy) * (gy - sy))
	var found: bool = false

	const DIRS_8: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)
	]

	while head < queue.size():
		var cur_idx: int = queue[head]
		head += 1
		if cur_idx == goal_idx:
			best_idx = goal_idx
			found = true
			break
		var cx: int = cur_idx % cols
		var cy: int = int(cur_idx / cols)
		var h2: float = float((gx - cx) * (gx - cx) + (gy - cy) * (gy - cy))
		if h2 < best_h2:
			best_h2 = h2
			best_idx = cur_idx
		for d_v in DIRS_8:
			var nx: int = cx + d_v.x
			var ny: int = cy + d_v.y
			if nx < oob_margin or nx >= cols - oob_margin or ny < oob_margin or ny >= rows - oob_margin:
				continue
			var n_idx: int = ny * cols + nx
			if parent[n_idx] != -1:
				continue
			var cv: int = bytes[n_idx]
			if cv != 0 and cv != 3:
				continue
			if d_v.x != 0 and d_v.y != 0:
				var o1: int = bytes[cy * cols + nx]
				var o2: int = bytes[ny * cols + cx]
				if (o1 != 0 and o1 != 3) or (o2 != 0 and o2 != 3):
					continue
			parent[n_idx] = cur_idx
			queue.append(n_idx)

	var end_idx: int = goal_idx if found else best_idx
	if end_idx == start_idx:
		return to_pos
	var path_pts: Array[Vector2] = []
	var trace: int = end_idx
	var guard: int = 0
	var edge_nudge: float = ts * 0.45 if ts <= 20.0 else 0.0
	while trace != start_idx and trace >= 0 and guard < total:
		var tx: int = trace % cols
		var ty: int = int(trace / cols)
		var pt_v := Vector2((float(tx) + 0.5) * ts, (float(ty) + 0.5) * ts)
		if edge_nudge > 0.0:
			var blk_l: bool = tx > 0 and (bytes[ty * cols + tx - 1] != 0 and bytes[ty * cols + tx - 1] != 3)
			var blk_r: bool = tx + 1 < cols and (bytes[ty * cols + tx + 1] != 0 and bytes[ty * cols + tx + 1] != 3)
			var blk_u: bool = ty > 0 and (bytes[(ty - 1) * cols + tx] != 0 and bytes[(ty - 1) * cols + tx] != 3)
			var blk_d: bool = ty + 1 < rows and (bytes[(ty + 1) * cols + tx] != 0 and bytes[(ty + 1) * cols + tx] != 3)
			if blk_l and not blk_r:
				pt_v.x += edge_nudge
			elif blk_r and not blk_l:
				pt_v.x -= edge_nudge
			if blk_u and not blk_d:
				pt_v.y += edge_nudge
			elif blk_d and not blk_u:
				pt_v.y -= edge_nudge
		path_pts.append(pt_v)
		trace = parent[trace]
		guard += 1
	path_pts.reverse()
	if path_pts.is_empty():
		return to_pos
	for k in range(path_pts.size() - 1, -1, -1):
		var cand: Vector2 = path_pts[k]
		if not is_point_blocked(zone_id, cand, 12.0) and is_segment_clear(zone_id, from_pos, cand, 10.0):
			return cand
	var first_wp: Vector2 = path_pts[0]
	if is_point_blocked(zone_id, first_wp, 12.0):
		first_wp = resolve_prop_collisions(zone_id, first_wp, 14.0)
	return first_wp


func get_navigation_waypoint(zone_id: String, from_pos: Vector2, to_pos: Vector2) -> Vector2:
	if is_segment_clear(zone_id, from_pos, to_pos, 12.0):
		return to_pos
	var terrain: Dictionary = get_zone_terrain_obstacles(zone_id)
	var wg: Dictionary = terrain.get("walk_grid", {}) as Dictionary
	if not wg.is_empty():
		return _grid_bfs_waypoint(zone_id, wg, from_pos, to_pos)
	var bridge_rects: Array = terrain.get("bridge_rects", [])
	var blocked_rects: Array = terrain.get("blocked_rects", [])
	var candidates: Array = []
	for bg_v in bridge_rects:
		var b_rc: Rect2 = bg_v as Rect2
		var bc: Vector2 = b_rc.get_center()
		var mouth_pad: float = 28.0
		var exits: Array[Vector2] = [
			Vector2(bc.x, b_rc.position.y - mouth_pad),
			Vector2(bc.x, b_rc.end.y + mouth_pad),
			Vector2(b_rc.position.x - mouth_pad, bc.y),
			Vector2(b_rc.end.x + mouth_pad, bc.y),
			bc
		]
		for ex in exits:
			candidates.append({ "pt": ex, "is_bridge": true, "exits": exits })
	for b_v in blocked_rects:
		var rc: Rect2 = b_v as Rect2
		var pad: float = 34.0
		for cp in [
			Vector2(rc.position.x - pad, rc.position.y - pad),
			Vector2(rc.end.x + pad, rc.position.y - pad),
			Vector2(rc.position.x - pad, rc.end.y + pad),
			Vector2(rc.end.x + pad, rc.end.y + pad)
		]:
			candidates.append({ "pt": cp, "is_bridge": false, "exits": [] })
	var best_wp: Vector2 = to_pos
	var best_score: float = INF
	for c_item in candidates:
		var cand: Vector2 = c_item["pt"] as Vector2
		if is_point_blocked(zone_id, cand, 10.0):
			continue
		if from_pos.distance_to(cand) < 24.0:
			continue
		if not is_segment_clear(zone_id, from_pos, cand, 10.0):
			continue
		var total_d: float = from_pos.distance_to(cand) + cand.distance_to(to_pos)
		var reaches_target: bool = is_segment_clear(zone_id, cand, to_pos, 10.0)
		if not reaches_target and bool(c_item["is_bridge"]):
			for ex_v in (c_item["exits"] as Array):
				var ex_pt: Vector2 = ex_v as Vector2
				if ex_pt.distance_to(cand) > 20.0 and is_segment_clear(zone_id, cand, ex_pt, 10.0) and is_segment_clear(zone_id, ex_pt, to_pos, 10.0):
					reaches_target = true
					break
		if not reaches_target:
			total_d += 10000.0
		if total_d < best_score:
			best_score = total_d
			best_wp = cand
	return best_wp


func _load_memory_campaign() -> void:
	memory_quests_list.clear()
	memory_dialogues_by_role.clear()

	for qf in [
		"res://data/memory_campaign/quests_ch01.json",
		"res://data/memory_campaign/quests_ch04.json",
		"res://data/memory_campaign/quests_ch05.json",
		"res://data/memory_campaign/quests_ch06.json",
		"res://data/memory_campaign/quests_ch07.json",
		"res://data/memory_campaign/quests_ch08.json",
		"res://data/memory_campaign/quests_ch09.json",
		"res://data/memory_campaign/quests_ch10.json",
		"res://data/memory_campaign/quests_ch11.json"
	]:
		var qd: Dictionary = _load_json_dict(qf)
		for qi in qd.get("quests", []):
			if qi is Dictionary:
				memory_quests_list.append(qi)

	for ch_idx in range(1, 12):
		var df: String = "res://data/memory_campaign/dialogues_ch%02d.json" % ch_idx
		var dd: Dictionary = _load_json_dict(df)
		var dlgs: Dictionary = dd.get("dialogues", {})
		for rk in dlgs.keys():
			memory_dialogues_by_role[str(rk)] = dlgs[rk]

	memory_chapters = [
		{ "id": "ch01", "title": "Chương 01 — Ô Thản Thành (Từ Hôn & Gia Liệt)", "boss_id": "gia_liet_ao_boss", "rec_realm": 1, "hp_scale": 1400.0, "atk_scale": 16.0, "tile": "res://assets/sprites/tiles/courtyard_stone.png", "reward_exp": 480, "reward_gold": 350, "reward_stones": 5, "title_reward": "Nhân Chứng Ô Thản Thành", "story_role": "story_tu_hon" },
		{ "id": "ch02", "title": "Chương 02 — Ma Thú Sơn Mạch (Mục Xà)", "boss_id": "muc_xa_boss", "rec_realm": 2, "hp_scale": 2100.0, "atk_scale": 21.0, "tile": "res://assets/sprites/tiles/bamboo_grass.png", "reward_exp": 720, "reward_gold": 520, "reward_stones": 7, "title_reward": "Thợ Săn Ma Thú", "story_role": "story_tieu_y_tien" },
		{ "id": "ch03", "title": "Chương 03 — Sa Mạc Tháp Qua Nhĩ (Thanh Liên)", "boss_id": "hoa_linh_xa_boss", "rec_realm": 3, "hp_scale": 3000.0, "atk_scale": 26.0, "tile": "res://assets/sprites/tiles/desert_sand.png", "reward_exp": 1100, "reward_gold": 800, "reward_stones": 9, "title_reward": "Hành Giả Sa Mạc", "story_role": "story_my_do_toa" },
		{ "id": "ch04", "title": "Chương 04 — Ước Hẹn 3 Năm Vân Lam Sơn", "boss_id": "nap_lan_yen_nhien_boss", "rec_realm": 4, "hp_scale": 4200.0, "atk_scale": 32.0, "tile": "res://assets/sprites/tiles/yunlan_marble.png", "reward_exp": 1600, "reward_gold": 1200, "reward_stones": 12, "title_reward": "Chứng Nhân Ước Hẹn 3 Năm", "story_role": "story_nap_lan_ch04" },
		{ "id": "ch05", "title": "Chương 05 — Hắc Giác Vực & Ngoại Viện Già Nam", "boss_id": "ngo_hao_boss", "rec_realm": 5, "hp_scale": 5600.0, "atk_scale": 38.0, "tile": "res://assets/sprites/tiles/gia_nam_courtyard.png", "reward_exp": 2200, "reward_gold": 1650, "reward_stones": 15, "title_reward": "Tinh Anh Ngoại Viện", "story_role": "story_huan_nhi_ch05" },
		{ "id": "ch06", "title": "Chương 06 — Đáy Tháp Thiên Phần (Vẫn Lạc Tâm Viêm)", "boss_id": "van_lac_tam_viem_boss", "rec_realm": 6, "hp_scale": 7400.0, "atk_scale": 46.0, "tile": "res://assets/sprites/tiles/thien_phan_magma.png", "reward_exp": 3000, "reward_gold": 2200, "reward_stones": 18, "title_reward": "Luyện Khí Tháp Hành Giả", "story_role": "story_to_thien_ch06" },
		{ "id": "ch07", "title": "Chương 07 — Tam Thượng Vân Lam Sơn (Vân Sơn)", "boss_id": "van_son_boss", "rec_realm": 7, "hp_scale": 9800.0, "atk_scale": 56.0, "tile": "res://assets/sprites/tiles/yunlan_marble.png", "reward_exp": 4100, "reward_gold": 3000, "reward_stones": 22, "title_reward": "Phá Trận Vân Lam", "story_role": "story_van_van_ch07" },
		{ "id": "ch08", "title": "Chương 08 — Trung Châu Bắc Vực & Đan Hội", "boss_id": "phi_thien_boss", "rec_realm": 8, "hp_scale": 12800.0, "atk_scale": 68.0, "tile": "res://assets/sprites/tiles/thanh_dan_white_marble.png", "reward_exp": 5600, "reward_gold": 4200, "reward_stones": 26, "title_reward": "Trung Châu Cường Giả", "story_role": "story_huyen_khong_ch08" },
		{ "id": "ch09", "title": "Chương 09 — Vong Hồn Sơn Mạch & Thiên Mộ", "boss_id": "trich_tinh_lao_quy_boss", "rec_realm": 9, "hp_scale": 16500.0, "atk_scale": 82.0, "tile": "res://assets/sprites/tiles/vong_hon_mist_stone.png", "reward_exp": 7500, "reward_gold": 5600, "reward_stones": 32, "title_reward": "Chinh Phục Thiên Mộ", "story_role": "story_duoc_tran_ch09" },
		{ "id": "ch10", "title": "Chương 10 — Bồ Đề Hóa Thánh & Yêu Hỏa Không Gian", "boss_id": "ac_niem_dau_de_boss", "rec_realm": 10, "hp_scale": 21500.0, "atk_scale": 98.0, "tile": "res://assets/sprites/tiles/yeu_hoa_lotus_sea.png", "reward_exp": 10000, "reward_gold": 7500, "reward_stones": 40, "title_reward": "Thánh Giả Đạo Tâm", "story_role": "story_tinh_lien_ch10" },
		{ "id": "ch11", "title": "Chương 11 — Cửu Tiêu Thương Khung (Song Đế Chi Chiến)", "boss_id": "hon_thien_de_boss", "rec_realm": 11, "hp_scale": 28000.0, "atk_scale": 120.0, "tile": "res://assets/sprites/tiles/cuu_tieu_blood_clouds.png", "reward_exp": 15000, "reward_gold": 12000, "reward_stones": 55, "title_reward": "Chứng Nhân Song Đế", "story_role": "story_tieu_chien_ch11" }
	]


func get_memory_chapter_def(chapter_id: String) -> Dictionary:
	for ch in memory_chapters:
		if str(ch.get("id", "")) == chapter_id:
			return ch
	if legacy_memory_chapters_by_id.has(chapter_id):
		return legacy_memory_chapters_by_id[chapter_id] as Dictionary
	return {}


func get_memory_preview_lines(chapter_id: String) -> Array:
	var ch: Dictionary = get_memory_chapter_def(chapter_id)
	if ch.is_empty():
		return []
	var role_key: String = str(ch.get("story_role", ""))
	if memory_dialogues_by_role.has(role_key):
		var ddef: Dictionary = memory_dialogues_by_role[role_key] as Dictionary
		var branches: Array = ddef.get("branches", [])
		for br in branches:
			if br is Dictionary:
				var cond: Dictionary = br.get("when", {}) as Dictionary
				if bool(cond.get("is_ng_plus", false)):
					continue
				if not (br.get("lines", []) as Array).is_empty():
					return br.get("lines", []) as Array
	# Fallback: lấy mô tả nhiệm vụ đầu tiên thuộc Arc / Chương đó từ memory_quests_list
	var prefix: String = chapter_id.replace("ch", "q")
	for q in memory_quests_list:
		if str(q.get("arc_id", "")) == chapter_id or str(q.get("id", "")).begins_with(prefix):
			return [str(q.get("title", "")), str(q.get("intro_log", q.get("objective", "")))]
	return ["Hồi Ức Đấu Đế — %s" % str(ch.get("title", chapter_id))]


const MEMORY_CHAPTER_START_MAP: Dictionary = {
	"ch01": "ch01_tieu_gia",
	"ch02": "ch02_ma_thu_son_mach",
	"ch03": "ch03_thach_mac_thanh",
	"ch04": "ch04_mac_gia_trang",
	"ch05": "ch05_hem_nui_hac_phong",
	"ch06": "ch06_noi_vien_ban_mon",
	"ch07": "ch07_dinh_nui_chia_ly",
	"ch08": "ch08_hoang_mac_van_phong",
	"ch09": "ch09_tinh_van_cac",
	"ch10": "ch10_viem_minh_chien_truong",
	"ch11": "ch11_duoc_gioi_van_duoc_son"
}


func _resolve_instance_arena_bg(zone_id: String, base_tile: String) -> String:
	var probe: String = (zone_id + " " + base_tile).to_lower()
	if zone_id.begins_with("tower_inst_") or probe.find("magma") != -1 or probe.find("lava") != -1 or probe.find("volcanic") != -1:
		return "res://assets/sprites/maps/arena_tower_magma.png"
	if zone_id.begins_with("bossrush_inst_") or probe.find("lotus") != -1 or probe.find("blood") != -1 or probe.find("void") != -1 or probe.find("hac_giac") != -1:
		return "res://assets/sprites/maps/arena_lotus_void.png"
	if zone_id.begins_with("arena_inst_") or probe.find("yunlan") != -1 or probe.find("bamboo") != -1 or probe.find("frost") != -1:
		return "res://assets/sprites/maps/arena_yunlan_duel.png"
	if zone_id.begins_with("guild_boss_") or zone_id.begins_with("territory_war_") or probe.find("de_do") != -1 or probe.find("courtyard") != -1 or probe.find("sand") != -1:
		return "res://assets/sprites/maps/arena_imperial_palace.png"
	if zone_id.begins_with("mem_"):
		return "res://assets/sprites/maps/arena_memory_stele.png"
	return "res://assets/sprites/maps/arena_ancient_sanctum.png"


func _get_instance_arena_collision_spec(bg_path: String) -> Dictionary:
	if bg_path.find("arena_tower_magma") != -1:
		return {
			"blocked_polys": [
				{ "kind": "cliff", "label": "Núi Dung Nham Tây Bắc", "pts": [[72, 72], [320, 72], [250, 128], [152, 165], [135, 305], [72, 330]] },
				{ "kind": "cliff", "label": "Vách Đá Bắc Tây", "pts": [[320, 72], [615, 72], [615, 130], [320, 130]] },
				{ "kind": "cliff", "label": "Vách Đá Đông Bắc", "pts": [[825, 72], [1368, 72], [1368, 255], [1285, 220], [1195, 138], [825, 138]] },
				{ "kind": "cliff", "label": "Vách Dung Nham Tây Nam", "pts": [[72, 605], [162, 632], [148, 755], [270, 815], [335, 888], [72, 888]] },
				{ "kind": "cliff", "label": "Vách Đá Đông Nam", "pts": [[1280, 565], [1368, 565], [1368, 888], [840, 888], [840, 825], [1205, 812], [1285, 740]] }
			],
			"water_polys": []
		}
	if bg_path.find("arena_lotus_void") != -1:
		return {
			"blocked_polys": [
				{ "kind": "cliff", "label": "Vách Đá Tây Bắc", "pts": [[72, 72], [350, 72], [290, 135], [150, 270], [72, 315]] },
				{ "kind": "cliff", "label": "Vách Đá Đông Bắc", "pts": [[1065, 72], [1368, 72], [1368, 285], [1285, 255], [1190, 145], [1065, 122]] },
				{ "kind": "cliff", "label": "Vách Đá Tây Nam", "pts": [[72, 635], [152, 655], [275, 795], [345, 888], [72, 888]] },
				{ "kind": "cliff", "label": "Vách Đá Đông Nam", "pts": [[1125, 610], [1270, 595], [1368, 620], [1368, 888], [1035, 888], [1065, 770], [1105, 665]] }
			],
			"water_polys": []
		}
	if bg_path.find("arena_yunlan_duel") != -1:
		return {
			"blocked_polys": [
				{ "kind": "cliff", "label": "Đá Băng Tây Bắc", "pts": [[72, 72], [315, 72], [278, 126], [168, 145], [115, 225], [72, 240]] },
				{ "kind": "cliff", "label": "Vách Băng Đông Bắc", "pts": [[1055, 72], [1368, 72], [1368, 300], [1275, 250], [1220, 138], [1055, 122]] },
				{ "kind": "cliff", "label": "Thạch Đài Tây Nam", "pts": [[72, 650], [162, 675], [175, 765], [260, 825], [275, 888], [72, 888]] },
				{ "kind": "cliff", "label": "Vách Đá Đông Nam", "pts": [[1135, 680], [1295, 665], [1368, 690], [1368, 888], [1095, 888], [1120, 795]] }
			],
			"water_polys": []
		}
	if bg_path.find("arena_imperial_palace") != -1:
		return {
			"blocked_polys": [
				{ "kind": "cliff", "label": "Sơn Thạch Tây Bắc", "pts": [[72, 72], [355, 72], [295, 128], [162, 152], [132, 285], [72, 315]] },
				{ "kind": "cliff", "label": "Trúc Lâm Đông Bắc", "pts": [[925, 72], [1368, 72], [1368, 300], [1265, 285], [1235, 142], [925, 118]] },
				{ "kind": "cliff", "label": "Sơn Lâm Tây Nam", "pts": [[72, 665], [155, 695], [168, 765], [210, 825], [330, 888], [72, 888]] },
				{ "kind": "cliff", "label": "Sơn Lâm Đông Nam", "pts": [[1165, 680], [1368, 665], [1368, 888], [975, 888], [1060, 825]] }
			],
			"water_polys": []
		}
	if bg_path.find("arena_memory_stele") != -1:
		return {
			"blocked_polys": [
				{ "kind": "cliff", "label": "Vách Cổ Tây Bắc", "pts": [[72, 72], [320, 72], [275, 128], [158, 152], [128, 302], [72, 325]] },
				{ "kind": "cliff", "label": "Vách Cổ Đông Bắc", "pts": [[1095, 72], [1368, 72], [1368, 305], [1278, 305], [1145, 212], [1095, 130]] },
				{ "kind": "cliff", "label": "Rừng Trúc Tây Nam", "pts": [[72, 610], [156, 645], [162, 755], [225, 825], [320, 888], [72, 888]] },
				{ "kind": "cliff", "label": "Vách Cổ Đông Nam", "pts": [[1280, 560], [1368, 560], [1368, 888], [1070, 888], [1165, 818], [1282, 735]] }
			],
			"water_polys": []
		}
	if bg_path.find("arena_ancient_sanctum") != -1:
		return {
			"blocked_polys": [
				{ "kind": "cliff", "label": "Vách Tinh Vân Tây Bắc", "pts": [[72, 72], [320, 72], [275, 136], [152, 245], [72, 295]] },
				{ "kind": "cliff", "label": "Vách Tinh Vân Đông Bắc", "pts": [[1065, 72], [1368, 72], [1368, 285], [1242, 222], [1158, 130], [1065, 118]] },
				{ "kind": "cliff", "label": "Vách Tinh Vân Tây Nam", "pts": [[72, 650], [150, 695], [260, 825], [330, 888], [72, 888]] },
				{ "kind": "cliff", "label": "Vách Tinh Vân Đông Nam", "pts": [[1155, 720], [1368, 690], [1368, 888], [1045, 888], [1105, 818]] }
			],
			"water_polys": [
				{ "water_type": "void", "pts": [[1240, 320], [1368, 320], [1368, 645], [1240, 645], [1220, 520], [1225, 420]] }
			]
		}
	return {}


func _apply_instance_arena_colliders(zdef: Dictionary) -> Dictionary:
	var bg: String = str(zdef.get("full_map_bg", ""))
	var col_spec: Dictionary = _get_instance_arena_collision_spec(bg)
	if col_spec.has("blocked_polys"):
		zdef["blocked_polys"] = (col_spec["blocked_polys"] as Array).duplicate(true)
	if col_spec.has("water_polys"):
		zdef["water_polys"] = (col_spec["water_polys"] as Array).duplicate(true)
	if bg.find("arena_imperial_palace") != -1:
		zdef["default_spawn"] = [440, 480]
		for sp_v in zdef.get("spawns", []):
			if sp_v is Dictionary:
				var sp_d: Dictionary = sp_v as Dictionary
				var sp_pos: Array = sp_d.get("pos", [])
				if sp_pos.size() >= 2 and absf(float(sp_pos[0]) - 1040.0) < 32.0:
					sp_d["pos"] = [1100, float(sp_pos[1])]
	return zdef


func resolve_memory_entry_map_id(chapter_or_arc_id: String) -> String:
	if chapter_or_arc_id == "":
		return ""
	if world_maps_by_id.has(chapter_or_arc_id):
		return chapter_or_arc_id
	if MEMORY_CHAPTER_START_MAP.has(chapter_or_arc_id):
		var m0: String = str(MEMORY_CHAPTER_START_MAP[chapter_or_arc_id])
		if world_maps_by_id.has(m0):
			return m0
	if chapter_or_arc_id.begins_with("arc"):
		var arc_num: int = int(chapter_or_arc_id.substr(3))
		var ch_map: Array[String] = [
			"", "ch01", "ch02", "ch03", "ch04", "ch04",
			"ch05", "ch06", "ch06", "ch07",
			"ch08", "ch08", "ch08",
			"ch09", "ch09", "ch09",
			"ch10", "ch10", "ch10",
			"ch11", "ch11"
		]
		if arc_num >= 1 and arc_num < ch_map.size():
			var mapped_ch: String = ch_map[arc_num]
			var m1: String = str(MEMORY_CHAPTER_START_MAP.get(mapped_ch, ""))
			if m1 != "" and world_maps_by_id.has(m1):
				return m1
	return ""


func _infer_memory_chapter_for_world_map(map_id: String) -> String:
	var ch_prefix: String = map_id.substr(0, 4) if map_id.length() >= 4 and map_id.begins_with("ch") else ""
	var ch_to_arc: Dictionary = {
		"ch01": "arc01", "ch02": "arc02", "ch03": "arc03", "ch04": "arc05",
		"ch05": "arc06", "ch06": "arc08", "ch07": "arc09", "ch08": "arc12",
		"ch09": "arc14", "ch10": "arc16", "ch11": "arc20"
	}
	var cand_arc: String = str(ch_to_arc.get(ch_prefix, ""))
	if cand_arc != "" and not get_memory_chapter_def(cand_arc).is_empty():
		return cand_arc
	if ch_prefix != "" and not get_memory_chapter_def(ch_prefix).is_empty():
		return ch_prefix
	return ""


func build_world_map_memory_instance_def(full_zone_id: String, group_key: String, map_id: String) -> Dictionary:
	if not world_maps_by_id.has(map_id):
		return {}
	var zdef: Dictionary = (world_maps_by_id[map_id] as Dictionary).duplicate(true)
	var mem_ch_id: String = _infer_memory_chapter_for_world_map(map_id)
	zdef["id"] = full_zone_id
	zdef["memory_source_map_id"] = map_id
	zdef["memory_chapter_id"] = mem_ch_id
	zdef["is_memory_instance"] = true
	zdef["zone_type"] = "safe"
	zdef["zone_badge"] = "Kính Hồi Ức · Chuỗi Phó Bản Tổ Đội (Cấm PK)"
	zdef["max_players_per_channel"] = 4
	if not zdef.has("sub_zones") and zdef.has("zones"):
		zdef["sub_zones"] = zdef["zones"]

	var sz: Array = zdef.get("size", [2048, 1152])
	var mw: float = float(sz[0]) if sz.size() >= 2 else 2048.0
	var mh: float = float(sz[1]) if sz.size() >= 2 else 1152.0

	var rewritten_portals: Array = []
	var has_home_exit: bool = false
	for raw_pt in zdef.get("portals", []):
		if not (raw_pt is Dictionary):
			continue
		var pt: Dictionary = (raw_pt as Dictionary).duplicate(true)
		var target_m: String = str(pt.get("target_zone", pt.get("target_map", "")))
		if target_m == "mmo_o_than_thanh":
			has_home_exit = true
			pt["target_zone"] = target_m
		elif target_m != "" and world_maps_by_id.has(target_m):
			pt["target_zone"] = "mem_inst_%s__%s" % [group_key, target_m]
			var tgt_def: Dictionary = world_maps_by_id[target_m] as Dictionary
			if not pt.has("target_spawn"):
				pt["target_spawn"] = tgt_def.get("default_spawn", [340, 480])
			if not pt.has("label") or str(pt.get("label", "")) == "":
				pt["label"] = str(tgt_def.get("name", target_m)).split(" —")[0]
		pt["radius"] = float(pt.get("radius", 72.0))
		if str(pt.get("color_hex", "")) == "":
			pt["color_hex"] = "#80ED99"
		rewritten_portals.append(pt)

	if not has_home_exit:
		var dsp: Array = zdef.get("default_spawn", [mw * 0.5, mh * 0.5])
		var ex_x: float = clampf(float(dsp[0]) - 135.0, 130.0, mw - 130.0)
		var ex_y: float = clampf(float(dsp[1]), 130.0, mh - 130.0)
		rewritten_portals.append({
			"id": "portal_exit_memory_" + map_id,
			"label": "Rời Kính Hồi Ức Về Ô Thản Thành",
			"pos": [ex_x, ex_y],
			"radius": 72.0,
			"target_zone": "mmo_o_than_thanh",
			"target_spawn": [940.0, 660.0],
			"color_hex": "#70D6FF"
		})
	zdef["portals"] = rewritten_portals

	var fixed_spawns: Array = []
	for raw_sp in zdef.get("spawns", []):
		if not (raw_sp is Dictionary):
			continue
		var sp_c: Dictionary = (raw_sp as Dictionary).duplicate(true)
		var eid: String = str(sp_c.get("enemy_id", ""))
		if eid == "" or not enemies_by_id.has(eid):
			continue
		var edef: Dictionary = enemies_by_id[eid] as Dictionary
		if bool(sp_c.get("is_boss", false)) or bool(edef.get("is_boss", false)) or eid.ends_with("_boss"):
			sp_c["is_world_boss"] = true
			sp_c["is_memory_boss"] = true
			sp_c["memory_chapter_id"] = mem_ch_id
		fixed_spawns.append(sp_c)
	zdef["spawns"] = fixed_spawns
	return zdef


func build_memory_instance_zone_def(chapter_id: String) -> Dictionary:
	var ch: Dictionary = get_memory_chapter_def(chapter_id)
	if ch.is_empty():
		ch = memory_chapters[0]
	var boss_id: String = str(ch.get("boss_id", "gia_liet_ao_boss"))
	var bdef: Dictionary = get_enemy_def(boss_id)
	var bname: String = str(bdef.get("name", boss_id))
	return _apply_instance_arena_colliders({
		"id": "mem_" + str(ch["id"]),
		"memory_chapter_id": str(ch["id"]),
		"is_memory_instance": true,
		"name": "Bí Cảnh Hồi Ức · %s" % str(ch["title"]),
		"region": "Kính Hồi Ức Viêm Đế",
		"zone_type": "safe",
		"zone_badge": "Phó Bản Hồi Ức (Solo / Co-op · Cấm PK)",
		"max_players_per_channel": 4,
		"size": [1440, 960],
		"ambient_hex": "#c4cbe4",
		"base_tile": str(ch.get("tile", "res://assets/sprites/tiles/arena_violet.png")),
		"full_map_bg": _resolve_instance_arena_bg("mem_" + str(ch["id"]), str(ch.get("tile", ""))),
		"default_spawn": [340, 480],
		"sub_zones": [
			{
				"rect": [200, 140, 1040, 680],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": "#FFD166",
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [440, 82],
				"text": "HỒI ỨC VIÊM ĐẾ — %s\n(Hạ Boss [%s] để hoàn tất Hồi Ức!)" % [str(ch["title"]).to_upper(), bname],
				"color": "#FFD166"
			}
		],
		"props": [
			{ "type": "lantern", "pos": [180, 160] },
			{ "type": "lantern", "pos": [1260, 160] },
			{ "type": "lantern", "pos": [180, 800] },
			{ "type": "lantern", "pos": [1260, 800] }
		],
		"spawns": [
			{
				"enemy_id": boss_id,
				"pos": [1040, 480],
				"respawn_sec": 9999.0,
				"is_world_boss": true,
				"is_memory_boss": true,
				"memory_chapter_id": str(ch["id"]),
				"hp_override": float(ch.get("hp_scale", 1400.0)),
				"atk_override": float(ch.get("atk_scale", 16.0))
			}
		],
		"portals": [
			{
				"id": "portal_exit_memory",
				"label": "Rời Hồi Ức Về Ô Thản Thành",
				"pos": [150, 480],
				"radius": 72,
				"target_zone": "mmo_o_than_thanh",
				"target_spawn": [940, 660],
				"color_hex": "#70D6FF"
			}
		]
	})


func get_enemy_def(enemy_id: String) -> Dictionary:
	return enemies_by_id.get(enemy_id, {}) as Dictionary


func get_skill_def(skill_id: String) -> Dictionary:
	if skills_by_id.has(skill_id):
		return skills_by_id.get(skill_id, {}) as Dictionary
	return flame_skills_by_id.get(skill_id, {}) as Dictionary


func get_skill_stats_at_level(skill_id: String, level: int = 1) -> Dictionary:
	return SkillProgression.get_effective_skill_stats(get_skill_def(skill_id), level)


func _infer_skill_category(behavior: String) -> String:
	match behavior:
		"flame_dash", "thunder_blink", "wing_cyclone", "wind_haste_buff":
			return "mobility"
		"pull_pulse", "sonic_stun", "golden_roar", "space_lock", "spatial_giant_palm", "yellow_springs_wrath", "ice_shards", "ice_dragon_lance", "frost_shatter_nova", "wood_vine_root", "flame_yinyang_pull", "flame_thunder_paralyze", "flame_slow_cloud", "flame_dragon_stun", "flame_frost_burn":
			return "control"
		"flame_shield", "flame_buff", "flame_buff_tier2", "flame_buff_tier3", "xiao_clan_crest", "emperor_soul_avatar", "ice_shield", "thunder_overdrive", "wood_party_heal", "wood_bark_shield", "flame_earth_shield", "flame_guard_aura", "flame_life_bloom":
			return "buff_shield"
		"poison_palm", "glazed_lotus_vortex", "yellow_springs_palm", "poison_needles", "poison_detonate", "flame_poison_corrode", "flame_chain_plague", "flame_inner_burn", "flame_qi_void_burn":
			return "dot_debuff"
		"flame_clone", "thunder_clone", "ten_golden_puppets", "purifying_lotus_array", "flame_plaza_seal", "glacier_domain", "wind_cyclone_zone", "poison_fog_zone", "wood_thorn_domain", "flame_pack_rush", "flame_lava_lotus_zone":
			return "summon_zone"
		"fire_lotus_ult", "reincarnation_fire_disc", "myriad_flames_meteor", "eternal_ruler_cleave", "genesis_fire_lotus", "wind_sword_storm", "woeful_poison_body", "wood_genesis_bloom", "flame_purify_boss", "flame_blackhole_drain", "flame_emperor_domain":
			return "ultimate"
		_:
			return "burst"


func get_skills_for_element(element_id: String, scope_filter: String = "all") -> Array:
	var out: Array = []
	for sk_v in skills_ordered:
		if not (sk_v is Dictionary):
			continue
		var sk: Dictionary = sk_v as Dictionary
		var sc: String = str(sk.get("element_scope", "shared"))
		if scope_filter == "shared":
			if sc == "shared":
				out.append(sk)
		elif scope_filter == "element":
			if sc == element_id:
				out.append(sk)
		else:
			if sc == "shared" or sc == element_id:
				out.append(sk)
	return out


func get_skill_scope_label(sdef: Dictionary) -> String:
	var sc: String = str(sdef.get("element_scope", "shared"))
	if sc == "shared" or sc == "":
		return "Dùng Chung (6 Hệ)"
	return "Riêng %s" % str(PlayerProfile.get_element_def(sc).get("name", sc))


func get_skill_category_label(cat: String) -> String:
	match cat:
		"mobility":
			return "Thân Pháp"
		"control":
			return "Khống Chế"
		"buff_shield":
			return "Thuẫn / Tăng Ích"
		"dot_debuff":
			return "Độc / Thiêu Đốt"
		"summon_zone":
			return "Phân Thân / Trận"
		"ultimate":
			return "Tuyệt Kỹ"
		_:
			return "Bạo Phát"


func get_equipment_icon_path(template_id: String, slot_id: String = "") -> String:
	var tdef: Dictionary = get_equipment_template(template_id)
	for key_c in ["icon", "visual_sprite", "sprite"]:
		var p: String = str(tdef.get(key_c, ""))
		if p != "" and ResourceLoader.exists(p):
			return p
	var sid: String = slot_id if slot_id != "" else str(tdef.get("slot", ""))
	for s_def in equipment_slots:
		if s_def is Dictionary and str(s_def.get("id", "")) == sid:
			var dp: String = str(s_def.get("default_icon", ""))
			if dp != "" and ResourceLoader.exists(dp):
				return dp
	return "res://assets/sprites/icons/icon_armor.png"


func get_item_icon_path(item_id: String) -> String:
	var idef: Dictionary = get_item_def(item_id)
	var custom_ic: String = str(idef.get("icon", ""))
	if custom_ic != "" and ResourceLoader.exists(custom_ic):
		return custom_ic
	var itype: String = str(idef.get("type", ""))
	if itype == "consumable_hp" or item_id in ["pill_ngung_huyet_tan", "pill_bang_tam_dan"]:
		return "res://assets/sprites/icons/pill_hp_red.png"
	if itype == "consumable_qi" or item_id in ["pill_hoi_khi_dan", "pill_thanh_lien_tu"]:
		return "res://assets/sprites/icons/pill_qi_blue.png"
	if itype == "consumable_exp" or itype == "breakthrough" or item_id.begins_with("pill_"):
		return "res://assets/sprites/icons/pill_exp_jade.png"
	if itype == "monster_core" or item_id.begins_with("core_"):
		return "res://assets/sprites/icons/icon_stone.png"
	return "res://assets/sprites/icons/icon_cauldron.png"


func get_equipment_template(template_id: String) -> Dictionary:
	return equipment_templates.get(template_id, {}) as Dictionary


func get_item_def(item_id: String) -> Dictionary:
	return items_by_id.get(item_id, {}) as Dictionary


func get_flame_def(flame_id: String) -> Dictionary:
	return flames_by_id.get(flame_id, {}) as Dictionary


func get_flame_skill_def(flame_id: String) -> Dictionary:
	return flame_skills_by_flame_id.get(flame_id, {}) as Dictionary


func get_recipe_def(recipe_id: String) -> Dictionary:
	return recipes_by_id.get(recipe_id, {}) as Dictionary


func get_alchemist_rank_label(soul_val: float) -> String:
	if soul_val >= 3000.0:
		return "Đế Phẩm Luyện Đan Tông Sư"
	if soul_val >= 1600.0:
		return "Cửu Phẩm Luyện Đan Sư"
	if soul_val >= 900.0:
		return "Bát Phẩm Luyện Đan Sư"
	if soul_val >= 300.0:
		return "Thất Phẩm Luyện Đan Sư"
	if soul_val >= 120.0:
		return "Lục Phẩm Luyện Đan Sư"
	if soul_val >= 55.0:
		return "Ngũ Phẩm Luyện Đan Sư"
	if soul_val >= 28.0:
		return "Tứ Phẩm Luyện Đan Sư"
	if soul_val >= 18.0:
		return "Tam Phẩm Luyện Đan Sư"
	if soul_val >= 10.0:
		return "Nhị Phẩm Luyện Đan Sư"
	return "Nhất Phẩm Luyện Đan Sư"


const _BOSS_COLOR_TOKENS_LOTUS_PINK: PackedStringArray = [
	"tinh_lien", "yeu_hoa_ta_quan"
]
const _BOSS_COLOR_TOKENS_IMPERIAL_GOLD: PackedStringArray = [
	"de_pham", "ao_anh_", "ac_niem", "kim_de", "co_de", "lam_dong", "muc_tran", "co_yeu"
]
const _BOSS_COLOR_TOKENS_VOID_FLAME: PackedStringArray = [
	"hu_vo", "tam_thien", "van_lac", "tieu_tu_tinh_su", "bac_long", "cuu_long_loi_cuong"
]
const _BOSS_COLOR_TOKENS_SOUL_BLOOD: PackedStringArray = [
	"hon_", "chi_hon", "huyet", "pham_", "ngo_hao", "tu_ma",
	"vu_ho_phap", "mo_cot", "trich_tinh", "hac_bach", "thien_ton",
	"pho_dien_chu", "vuong_tran", "hoang_tuyen", "thien_minh", "dia_ma", "la_hau"
]
const _BOSS_COLOR_TOKENS_POISON_LIME: PackedStringArray = [
	"doc", "hat_tat", "mang", "viem_loi"
]
const _BOSS_COLOR_TOKENS_JADE_HERB: PackedStringArray = [
	"thanh_lien", "hoa_linh_xa", "muc_xa", "muc_luc", "lieu_tich", "han_phong", "moc_chien", "duoc"
]
const _BOSS_COLOR_TOKENS_FROST_WIND_THUNDER: PackedStringArray = [
	"nap_lan", "van_son", "van_lang", "van_yen", "van_phan",
	"bang_ha", "tuyet_ma", "hai_ba_dong", "phi_thien", "bach_son",
	"phuong_thanh", "nhan_lac_thien", "bach_thanh"
]
const _BOSS_COLOR_TOKENS_FLAME_ORANGE: PackedStringArray = [
	"gia_liet", "mac_thua", "la_bo", "ngo_than", "di_hoa",
	"co_ha", "mac_ba_tu", "tieu_ninh", "lieu_kinh"
]

const _HAZARD_TOKENS_FIRE: PackedStringArray = [
	"hu_vo", "tinh_lien", "tam_thien", "van_lac", "tieu_tu_tinh_su",
	"thanh_lien", "hoa_linh_xa", "di_hoa", "ngo_than", "han_phong",
	"gia_liet", "mac_thua", "la_bo", "co_ha", "cuu_long_loi_cuong"
]
const _HAZARD_TOKENS_POISON: PackedStringArray = [
	"doc", "hat_tat", "mang", "muc_xa", "muc_luc", "viem_loi"
]
const _HAZARD_TOKENS_FROST_WIND: PackedStringArray = [
	"nap_lan", "van_son", "van_lang", "van_yen", "van_phan",
	"bang_ha", "tuyet_ma", "hai_ba_dong", "nhan_lac_thien"
]
const _HAZARD_TOKENS_SOUL_THUNDER: PackedStringArray = [
	"phi_thien", "bach_son", "phuong_thanh", "ac_niem"
]

var _boss_hazard_alt_by_id: Dictionary = {}


func _id_matches_any(eid: String, tokens: PackedStringArray) -> bool:
	for tok: String in tokens:
		if eid.find(tok) != -1:
			return true
	return false


func _is_soul_blood_boss(eid: String) -> bool:
	if eid.find("hu_vo") != -1 or eid.find("de_pham") != -1:
		return false
	return _id_matches_any(eid, _BOSS_COLOR_TOKENS_SOUL_BLOOD) or eid.ends_with("_hon")


func get_boss_signature_color(enemy_id: String) -> Color:
	var eid: String = enemy_id.to_lower()
	# 1. Dị Hỏa đặc thù / Đế Phẩm / Ảo Ảnh Đại Thiên / Hư Vô (kiểm tra trước Hồn/Phạm để tránh khớp chuỗi con)
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_LOTUS_PINK):
		return Color("#FFAFCC")
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_IMPERIAL_GOLD):
		return Color("#FFD700")
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_VOID_FLAME):
		return Color("#C77DFF")
	# 2. Hồn Điện / Huyết Tông / Hồn Thiên Đế / Hồn Diệt Sinh / Huyết Đao / Phạm Lăng / Phạm Lao / Tứ Ma Thánh
	if _is_soul_blood_boss(eid):
		return Color("#FF4D6D")
	# 3. Thanh Liên / Dược / Độc / Xà / Vạn Hạt / Mãng
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_POISON_LIME):
		return Color("#9EF01A")
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_JADE_HERB):
		return Color("#2EC4B6")
	# 4. Băng / Phong / Vân Lam / Lôi
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_FROST_WIND_THUNDER):
		return Color("#4CC9F0")
	# 5. Hỏa / Mặc Thừa / La Bố / Gia Liệt / Hộ Vệ Dị Hỏa
	if _id_matches_any(eid, _BOSS_COLOR_TOKENS_FLAME_ORANGE):
		return Color("#FF9F1C")
	return Color("#FF6B35")


func get_boss_hazard_profile(enemy_id: String) -> Dictionary:
	var eid: String = enemy_id.to_lower()
	var sig_col: Color = get_boss_signature_color(enemy_id)
	var col_hex: String = "#" + sig_col.to_html(false).to_upper()

	# 1. Dị Hỏa / Hỏa -> Cột lửa bùng nổ + Thiêu đốt
	if _id_matches_any(eid, _HAZARD_TOKENS_FIRE):
		return {
			"mode": "pillar",
			"color_hex": col_hex,
			"telegraph": 0.85,
			"active": 0.55,
			"status": "burn"
		}
	# 2. Độc / Vạn Hạt / Mãng / Xà -> Vòng xoáy độc + Trúng độc
	if _id_matches_any(eid, _HAZARD_TOKENS_POISON):
		return {
			"mode": "vortex",
			"color_hex": col_hex,
			"telegraph": 0.95,
			"active": 2.20,
			"status": "poison"
		}
	# 3. Băng / Phong / Vân Lam -> Vòng xoáy hàn phong + Làm chậm
	if _id_matches_any(eid, _HAZARD_TOKENS_FROST_WIND):
		return {
			"mode": "vortex",
			"color_hex": col_hex,
			"telegraph": 0.90,
			"active": 2.00,
			"status": "slow"
		}
	# 4. Hồn Điện / Huyết Tông / Lôi -> Trụ hồn lôi giáng xuống + Nhiếp hồn
	if _is_soul_blood_boss(eid) or _id_matches_any(eid, _HAZARD_TOKENS_SOUL_THUNDER):
		return {
			"mode": "pillar",
			"color_hex": col_hex,
			"telegraph": 0.78,
			"active": 0.50,
			"status": "soul"
		}
	# 5. Mặc định -> Luân phiên "pillar" / "vortex"
	var use_vortex: bool = bool(_boss_hazard_alt_by_id.get(eid, false))
	if _boss_hazard_alt_by_id.size() > 256:
		_boss_hazard_alt_by_id.clear()
	_boss_hazard_alt_by_id[eid] = not use_vortex
	var mode_str: String = "vortex" if use_vortex else "pillar"
	return {
		"mode": mode_str,
		"color_hex": col_hex,
		"telegraph": 0.85,
		"active": 1.80 if use_vortex else 0.45,
		"status": ""
	}


func get_zone_def(zone_id: String) -> Dictionary:
	if zone_id.begins_with("mem_inst_"):
		var sep_i: int = zone_id.find("__")
		var group_key: String = zone_id.substr(9, sep_i - 9) if sep_i > 9 else "p0"
		var suffix_id: String = zone_id.substr(sep_i + 2) if sep_i >= 0 else "ch01"
		if world_maps_by_id.has(suffix_id):
			return build_world_map_memory_instance_def(zone_id, group_key, suffix_id)
		var mapped_entry: String = resolve_memory_entry_map_id(suffix_id)
		if mapped_entry != "" and world_maps_by_id.has(mapped_entry):
			var zd_chain: Dictionary = build_world_map_memory_instance_def(zone_id, group_key, mapped_entry)
			zd_chain["memory_chapter_id"] = suffix_id
			return zd_chain
		var zd: Dictionary = build_memory_instance_zone_def(suffix_id)
		zd["id"] = zone_id
		zd["zone_badge"] = "Phó Bản Hồi Ức Riêng Tổ Đội (Cấm PK)"
		return zd
	if zone_id.begins_with("mem_"):
		return build_memory_instance_zone_def(zone_id.substr(4))
	if zone_id.begins_with("story_"):
		return build_story_boss_zone_def(zone_id.substr(6))
	if zone_id.begins_with("tower_inst_"):
		return build_tower_instance_zone_def(zone_id)
	if zone_id.begins_with("bossrush_inst_"):
		return build_boss_rush_instance_zone_def(zone_id)
	if zone_id.begins_with("arena_inst_"):
		return build_arena_instance_zone_def(zone_id)
	if zone_id.begins_with("guild_boss_"):
		return build_guild_boss_zone_def(zone_id)
	if zone_id.begins_with("territory_war_"):
		return build_territory_war_zone_def(zone_id)
	if mmo_zones_by_id.has(zone_id):
		return mmo_zones_by_id[zone_id] as Dictionary
	if world_maps_by_id.has(zone_id):
		return world_maps_by_id[zone_id] as Dictionary
	return mmo_zones_by_id.get(default_zone_id, {}) as Dictionary


func build_tower_instance_zone_def(zone_id: String) -> Dictionary:
	return _apply_instance_arena_colliders({
		"id": zone_id,
		"is_instanced_dungeon": true,
		"is_tower_instance": true,
		"name": "Thiên Phần Luyện Khí Tháp (Phó Bản Co-op)",
		"region": "Nội Viện Già Nam",
		"zone_type": "safe",
		"zone_badge": "Thiên Phần Tháp 1–4 Người · Chọn Chúc Phúc Cuối Tầng",
		"max_players_per_channel": 4,
		"size": [1440, 960],
		"ambient_hex": "#e8b9a0",
		"base_tile": "res://assets/sprites/tiles/thien_phan_magma.png",
		"full_map_bg": _resolve_instance_arena_bg(zone_id, "thien_phan_magma"),
		"default_spawn": [340, 480],
		"sub_zones": [
			{
				"rect": [200, 140, 1040, 680],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": "#FF6B35",
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [440, 78],
				"text": "THIÊN PHẦN LUYỆN KHÍ THÁP — PHÒNG TỔ ĐỘI RIÊNG\n(Quét sạch Hỏa Thú mỗi tầng để nhận Tinh Hỏa Năng & Chọn Chúc Phúc!)",
				"color": "#FFD166"
			}
		],
		"props": [
			{ "type": "lava_crystal", "pos": [180, 180] },
			{ "type": "lava_crystal", "pos": [1260, 180] },
			{ "type": "lava_crystal", "pos": [180, 780] },
			{ "type": "lava_crystal", "pos": [1260, 780] },
			{ "type": "forge_cauldron", "pos": [720, 160] }
		],
		"spawns": [],
		"portals": [
			{
				"id": "portal_exit_tower",
				"label": "Rời Thiên Phần Tháp Về Ô Thản Thành",
				"pos": [140, 480],
				"radius": 72,
				"target_zone": "mmo_o_than_thanh",
				"target_spawn": [1280, 860],
				"color_hex": "#FF9F1C"
			}
		]
	})


func build_boss_rush_instance_zone_def(zone_id: String) -> Dictionary:
	return _apply_instance_arena_colliders({
		"id": zone_id,
		"is_instanced_dungeon": true,
		"is_boss_rush_instance": true,
		"name": "Tâm Ma Boss Rush (Phó Bản Co-op · Chấm Hạng C→SSS)",
		"region": "Tâm Ma Huyễn Cảnh",
		"zone_type": "safe",
		"zone_badge": "Tâm Ma Boss Rush 1–4 Người · 3 Độ Khó",
		"max_players_per_channel": 4,
		"size": [1440, 960],
		"ambient_hex": "#cab8e8",
		"base_tile": "res://assets/sprites/tiles/yeu_hoa_lotus_sea.png",
		"full_map_bg": _resolve_instance_arena_bg(zone_id, "yeu_hoa_lotus_sea"),
		"default_spawn": [340, 480],
		"sub_zones": [
			{
				"rect": [200, 140, 1040, 680],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": "#C77DFF",
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [440, 78],
				"text": "TÂM MA BOSS RUSH — ĐẤU TRƯỜNG CHẤM HẠNG C → SSS\n(Hạ liên hoàn toàn bộ Boss mà không trọng thương để đạt SSS!)",
				"color": "#C77DFF"
			}
		],
		"props": [
			{ "type": "soul_tower", "pos": [190, 180] },
			{ "type": "soul_tower", "pos": [1250, 180] },
			{ "type": "soul_tower", "pos": [190, 780] },
			{ "type": "soul_tower", "pos": [1250, 780] }
		],
		"spawns": [],
		"portals": [
			{
				"id": "portal_exit_bossrush",
				"label": "Rời Tâm Ma Boss Rush Về Ô Thản Thành",
				"pos": [140, 480],
				"radius": 72,
				"target_zone": "mmo_o_than_thanh",
				"target_spawn": [1280, 860],
				"color_hex": "#C77DFF"
			}
		]
	})


func build_arena_instance_zone_def(zone_id: String) -> Dictionary:
	return _apply_instance_arena_colliders({
		"id": zone_id,
		"is_instanced_dungeon": true,
		"is_arena_instance": true,
		"name": "Lôi Đài Tỷ Thí 1v1 (Tính Điểm ELO)",
		"region": "Đấu Trường Già Nam",
		"zone_type": "arena_pvp",
		"zone_badge": "⚔ LÔI ĐÀI 1v1 ELO · Không Tăng Sát Khí",
		"max_players_per_channel": 2,
		"size": [1440, 960],
		"ambient_hex": "#d4e4f7",
		"base_tile": "res://assets/sprites/tiles/yunlan_marble.png",
		"full_map_bg": _resolve_instance_arena_bg(zone_id, "yunlan_marble"),
		"default_spawn": [360, 480],
		"sub_zones": [
			{
				"rect": [220, 160, 1000, 640],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": "#FFD166",
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [480, 82],
				"text": "LÔI ĐÀI TỶ THÍ 1v1 — ĐẤU KHÍ PHÂN CAO THẤP\n(Thắng cộng điểm ELO & thưởng Vàng + Đá Cường Hóa!)",
				"color": "#FFD166"
			}
		],
		"props": [
			{ "type": "lantern", "pos": [200, 160] },
			{ "type": "lantern", "pos": [1240, 160] },
			{ "type": "lantern", "pos": [200, 800] },
			{ "type": "lantern", "pos": [1240, 800] }
		],
		"spawns": [],
		"portals": []
	})


func build_guild_boss_zone_def(zone_id: String) -> Dictionary:
	return _apply_instance_arena_colliders({
		"id": zone_id,
		"is_instanced_dungeon": true,
		"is_guild_boss_instance": true,
		"name": "Đấu Trường Boss Tông Môn (Phó Bản Bang Hội)",
		"region": "Tông Môn Bí Cảnh",
		"zone_type": "safe",
		"zone_badge": "🐉 Boss Tông Môn (Toàn Bang Đánh Chung · Cấm PK)",
		"bgm": "bgm_boss",
		"max_players_per_channel": 30,
		"size": [1440, 960],
		"ambient_hex": "#d9c2e8",
		"base_tile": "res://assets/sprites/tiles/de_do_palace.png",
		"full_map_bg": _resolve_instance_arena_bg(zone_id, "de_do_palace"),
		"default_spawn": [440, 480],
		"sub_zones": [
			{
				"rect": [200, 140, 1040, 680],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": "#FFD166",
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [440, 78],
				"text": "ĐẤU TRƯỜNG BOSS TÔNG MÔN — HỢP LỰC ĐỒNG MÔN\n(Hạ Boss cộng +400 Quỹ Tông Môn & thưởng lớn cho toàn thành viên!)",
				"color": "#FFD166"
			}
		],
		"props": [
			{ "type": "ancient_altar", "pos": [720, 165] },
			{ "type": "lantern", "pos": [190, 180] },
			{ "type": "lantern", "pos": [1250, 180] },
			{ "type": "lantern", "pos": [190, 780] },
			{ "type": "lantern", "pos": [1250, 780] }
		],
		"spawns": [],
		"portals": [
			{
				"id": "portal_exit_guild_boss",
				"label": "Rời Đấu Trường Về Ô Thản Thành",
				"pos": [140, 480],
				"radius": 72,
				"target_zone": "mmo_o_than_thanh",
				"target_spawn": [1280, 860],
				"color_hex": "#C77DFF"
			}
		]
	})


func get_npc_def_in_zone(zone_id: String, npc_id: String) -> Dictionary:
	var zdef: Dictionary = get_zone_def(zone_id)
	for n in zdef.get("npcs", []):
		if n is Dictionary and str((n as Dictionary).get("id", "")) == npc_id:
			return n as Dictionary
	return {}


func find_story_quest_index(quest_id: String) -> int:
	for i in range(memory_quests_list.size()):
		if str((memory_quests_list[i] as Dictionary).get("id", "")) == quest_id:
			return i
	return -1


func build_story_boss_zone_def(quest_id: String) -> Dictionary:
	var q_idx: int = find_story_quest_index(quest_id)
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(q_idx)
	var ch_num: int = int(plan.get("chapter", 1))
	var arc_id: String = str(plan.get("arc_id", "arc%02d" % ch_num))
	var ch_def: Dictionary = get_memory_chapter_def(arc_id)
	if ch_def.is_empty():
		ch_def = get_memory_chapter_def("ch%02d" % ch_num)
	var boss_id: String = str(plan.get("boss_id", ""))
	if boss_id == "":
		boss_id = str(ch_def.get("boss_id", "v1_boss_lieu_tich"))
	var bdef: Dictionary = get_enemy_def(boss_id)
	if bdef.is_empty():
		boss_id = "gia_liet_ao_boss"
		bdef = get_enemy_def(boss_id)
	var bname: String = StoryQuestDirector.clean_boss_display_name(str(bdef.get("name", boss_id)))
	var ret_zone: String = str(plan.get("turnin_zone_id", ""))
	if ret_zone == "" or not mmo_zones_by_id.has(ret_zone):
		ret_zone = str(plan.get("zone_id", default_zone_id))
	if not mmo_zones_by_id.has(ret_zone):
		ret_zone = default_zone_id
	var hp_val: float = float(bdef.get("max_hp", float(ch_def.get("hp_scale", 1200.0)) * 0.72))
	var atk_val: float = float(bdef.get("atk", float(ch_def.get("atk_scale", 15.0)) * 0.85))
	var clean_q_title: String = StoryQuestDirector.strip_quest_number_prefix(str(plan.get("title", quest_id)))
	return _apply_instance_arena_colliders({
		"id": "story_" + quest_id,
		"story_quest_id": quest_id,
		"is_story_instance": true,
		"is_memory_instance": true,
		"name": "Lôi Đài Chương %02d: %s" % [ch_num, bname],
		"region": "Hành Trình Chính Tuyến · Đấu Khí Đại Lục",
		"zone_type": "safe",
		"zone_badge": "Lôi Đài Quyết Đấu (Solo / Tổ Đội · Cấm PK)",
		"bgm": "bgm_boss",
		"max_players_per_channel": 4,
		"size": [1440, 960],
		"ambient_hex": "#c4cbe4",
		"base_tile": str(ch_def.get("tile", "res://assets/sprites/tiles/arena_violet.png")),
		"full_map_bg": _resolve_instance_arena_bg("story_" + quest_id, str(ch_def.get("tile", ""))),
		"default_spawn": [340, 480],
		"sub_zones": [
			{
				"rect": [200, 140, 1040, 680],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": "#FFD166",
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [380, 78],
				"text": "THỬ THÁCH CHÍNH TUYẾN — %s\n(Đánh bại [%s] để tiếp tục hành trình!)" % [clean_q_title, bname],
				"color": "#FFD166"
			}
		],
		"props": [
			{ "type": "lantern", "pos": [180, 160] },
			{ "type": "lantern", "pos": [1260, 160] },
			{ "type": "lantern", "pos": [180, 800] },
			{ "type": "lantern", "pos": [1260, 800] }
		],
		"spawns": [
			{
				"enemy_id": boss_id,
				"pos": [1040, 480],
				"respawn_sec": 9999.0,
				"is_world_boss": true,
				"is_story_boss": true,
				"story_quest_id": quest_id,
				"hp_override": hp_val,
				"atk_override": atk_val
			}
		],
		"portals": [
			{
				"id": "portal_exit_story",
				"label": "Rời Phó Bản Về %s" % get_zone_display_name(ret_zone),
				"pos": [150, 480],
				"radius": 72,
				"target_zone": ret_zone,
				"target_spawn": get_zone_def(ret_zone).get("default_spawn", [1280, 860]),
				"color_hex": "#70D6FF"
			}
		]
	})


func has_zone(zone_id: String) -> bool:
	if zone_id.begins_with("mem_inst_"):
		var sep_i: int = zone_id.find("__")
		if sep_i < 0:
			return false
		var suffix_id: String = zone_id.substr(sep_i + 2)
		return world_maps_by_id.has(suffix_id) or resolve_memory_entry_map_id(suffix_id) != "" or not get_memory_chapter_def(suffix_id).is_empty()
	if zone_id.begins_with("mem_"):
		return not get_memory_chapter_def(zone_id.substr(4)).is_empty()
	if zone_id.begins_with("story_"):
		return find_story_quest_index(zone_id.substr(6)) >= 0
	if zone_id.begins_with("territory_war_"):
		return not get_territory_def(zone_id.substr(14)).is_empty()
	if zone_id.begins_with("tower_inst_") or zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("guild_boss_"):
		return true
	return mmo_zones_by_id.has(zone_id) or world_maps_by_id.has(zone_id)


const DEFAULT_KHU_PER_MAP: int = 5
const MAX_KHU_PER_MAP: int = 50


func get_zone_khu_count(zone_id: String, default_count: int = DEFAULT_KHU_PER_MAP) -> int:
	if (
		zone_id.begins_with("tower_inst_")
		or zone_id.begins_with("bossrush_inst_")
		or zone_id.begins_with("arena_inst_")
		or zone_id.begins_with("guild_boss_")
		or zone_id.begins_with("mem_inst_")
		or zone_id.begins_with("mem_")
		or zone_id.begins_with("story_")
		or zone_id.begins_with("territory_war_")
	):
		return 1
	var zdef: Dictionary = get_zone_def(zone_id)
	if bool(zdef.get("is_instanced_dungeon", false)) or bool(zdef.get("is_memory_instance", false)):
		return 1
	var map_override: int = int(zdef.get("max_khu", zdef.get("khu_count", 0)))
	if map_override > 0:
		return clampi(map_override, 1, MAX_KHU_PER_MAP)
	return clampi(default_count, 1, MAX_KHU_PER_MAP)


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


# ==============================================================================
# v2.1 + v2.2: CỬA HÀNG LÀNG 5 QUYỂN · ĐỒNG HÀNH BOSS-UNLOCK · CÔNG THÀNH CHIẾN
#              KHUNG AVATAR · THÀNH TỰU · MỞ KHÓA VÙNG THEO TIẾN TRÌNH
# ==============================================================================

const VILLAGE_SHOP_TIERS: Dictionary = {
	1: [
		{ "item_id": "pill_ngung_huyet_tan", "price": 25, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_hoi_khi_dan", "price": 25, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "herb_ngung_huyet_thao", "price": 18, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "herb_tu_diep_lan", "price": 20, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "herb_tay_cot_hoa", "price": 22, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "core_hoa_1", "price": 45, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "pill_truc_co_linh_dich", "price": 90, "count": 1, "category": "Đan Tu Luyện" },
		{ "item_id": "pill_bang_tam_dan", "price": 110, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_thanh_lien_tu", "price": 110, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "pill_tu_khi_tan", "price": 180, "count": 1, "category": "Đan Đột Phá" }
	],
	2: [
		{ "item_id": "pill_huyet_ngung_dan", "price": 160, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_dan_hoan_ngot", "price": 140, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "pill_hoa_lien_dan", "price": 220, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "herb_huyet_tinh_thao", "price": 95, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "herb_thanh_moc_tien_dang", "price": 120, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "core_loi_5", "price": 280, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "core_huyet_5", "price": 280, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "pill_dau_linh_dan", "price": 420, "count": 1, "category": "Đan Đột Phá" },
		{ "item_id": "pill_hoang_cuc_dan", "price": 580, "count": 1, "category": "Đan Đột Phá" }
	],
	3: [
		{ "item_id": "pill_viem_minh_linh_dan", "price": 380, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_thanh_hon_dan", "price": 360, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "pill_thang_linh_dan", "price": 550, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_hoa_bo_dan", "price": 680, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "herb_thanh_tam_thao", "price": 220, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "herb_tuyet_cot_hoa", "price": 280, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "core_doc_6", "price": 520, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "core_loi_7", "price": 780, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "pill_pha_tong_dan", "price": 850, "count": 1, "category": "Đan Đột Phá" },
		{ "item_id": "pill_sinh_cot_dung_huyet", "price": 1200, "count": 1, "category": "Đan Đột Phá" }
	],
	4: [
		{ "item_id": "pill_kim_cuong_bat_hoai", "price": 1100, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_phuc_hon_thanh_dan", "price": 980, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "pill_cuu_duong_hoan_cot", "price": 1650, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_thanh_linh_phuc_nguyen", "price": 2100, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "herb_hon_anh_yeu_qua", "price": 680, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "herb_long_huyet_qua", "price": 720, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "core_nang_luong_8", "price": 1450, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "core_nang_luong_9", "price": 2200, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "item_bo_de_tu", "price": 2400, "count": 1, "category": "Đan Đột Phá" },
		{ "item_id": "item_bo_de_tam", "price": 3200, "count": 1, "category": "Đan Đột Phá" }
	],
	5: [
		{ "item_id": "pill_tru_nhan_thanh_dan", "price": 2800, "count": 1, "category": "Đan Hồi HP" },
		{ "item_id": "pill_bo_de_cuu_pham_kim_dan", "price": 3600, "count": 1, "category": "Đan Hồi Khí" },
		{ "item_id": "pill_loi_kiep_huyen_dan", "price": 4800, "count": 1, "category": "Đan Tu Luyện" },
		{ "item_id": "herb_sinh_linh_thao", "price": 1400, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "item_hu_vo_am_tinh", "price": 1650, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "item_co_de_thach_tam", "price": 1900, "count": 1, "category": "Dược Thảo" },
		{ "item_id": "core_kim_loi_9", "price": 3500, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "core_de_viem_10", "price": 6200, "count": 1, "category": "Ma Hạch" },
		{ "item_id": "pill_de_pham_so_dan", "price": 7500, "count": 1, "category": "Đan Đột Phá" }
	]
}

const COMPANION_DEFS: Array = [
	{
		"id": "comp_that_thai_mang",
		"name": "Thất Thải Thôn Thiên Mãng",
		"volume": 1,
		"grade": "Huyền Giai",
		"color_hex": "#F472B6",
		"icon_path": "res://assets/sprites/enemies/pet_thai_lan.png",
		"anim_sheet": "res://assets/sprites/companions/comp_that_thai_mang.png",
		"unlock_boss_ids": ["v1_boss_song_dau_hoa_linh_xa", "hoa_linh_xa_boss", "v1_boss_my_do_toa"],
		"unlock_boss_label": "Hạ Song Đầu Hỏa Linh Xà / Nữ Vương Mỹ Đỗ Toa (Q1)",
		"atk_pct": 0.06,
		"hp_pct": 0.05,
		"def_pct": 0.04,
		"soul_pct": 0.06,
		"crit_add": 0.02,
		"assist_name": "Thất Thải Thôn Phệ",
		"assist_atk_ratio": 0.65,
		"desc": "Tiểu linh xà tiến hóa từ huyết mạch Mỹ Đỗ Toa, ẩn giấu uy năng Thôn Thiên cổ đại."
	},
	{
		"id": "comp_tieu_tu_tinh_su",
		"name": "Tiểu Tử Tinh Dực Sư",
		"volume": 1,
		"grade": "Huyền Giai",
		"color_hex": "#C77DFF",
		"icon_path": "res://assets/sprites/enemies/tieu_tu_tinh_su_boss.png",
		"anim_sheet": "res://assets/sprites/companions/comp_tieu_tu_tinh_su.png",
		"unlock_boss_ids": ["v1_boss_tieu_tu_tinh_su", "tieu_tu_tinh_su_boss"],
		"unlock_boss_label": "Hạ World Boss Tiểu Tử Tinh Dực Sư Vương (Q1)",
		"atk_pct": 0.07,
		"hp_pct": 0.06,
		"def_pct": 0.05,
		"soul_pct": 0.03,
		"crit_add": 0.02,
		"assist_name": "Tử Hỏa Sư Hống",
		"assist_atk_ratio": 0.70,
		"desc": "Ấu thú Tử Tinh Dực Sư mang Tử Hỏa thiên phú, gầm vang chấn nhiếp Ma Thú Sơn Mạch."
	},
	{
		"id": "comp_dia_yeu_khoi",
		"name": "Địa Yêu Khôi",
		"volume": 2,
		"grade": "Địa Giai",
		"color_hex": "#90E0EF",
		"icon_path": "res://assets/sprites/npcs/npc_dia_yeu_khoi.png",
		"anim_sheet": "res://assets/sprites/companions/comp_dia_yeu_khoi.png",
		"unlock_boss_ids": ["v2_boss_dia_ma_lao_quy", "v2_boss_han_phong", "pham_lang_boss"],
		"unlock_boss_label": "Hạ Địa Ma Lão Quỷ / Hàn Phong / Phạm Lăng (Q2)",
		"atk_pct": 0.09,
		"hp_pct": 0.10,
		"def_pct": 0.12,
		"soul_pct": 0.04,
		"crit_add": 0.03,
		"assist_name": "Yêu Khôi Bạo Quyền",
		"assist_atk_ratio": 0.85,
		"desc": "Khôi lỗi bất tử luyện từ thi cốt Đấu Tông cùng Thiên Thiết Hàn Tinh, mình đồng da sắt."
	},
	{
		"id": "comp_thien_yeu_khoi",
		"name": "Kim Sắc Thiên Yêu Khôi",
		"volume": 3,
		"grade": "Địa Giai Đỉnh",
		"color_hex": "#FFD166",
		"icon_path": "res://assets/sprites/icons/skill_thap_tuyet_kim_khoi_tran.png",
		"anim_sheet": "res://assets/sprites/companions/comp_thien_yeu_khoi.png",
		"unlock_boss_ids": ["v3_boss_tan_hon_tao_hoa", "v3_boss_mo_cot_lao_nhan", "trich_tinh_lao_quy_boss"],
		"unlock_boss_label": "Hạ Tàn Hồn Tạo Hóa / Mộ Cốt Lão Nhân / Trích Tinh Lão Quỷ (Q3)",
		"atk_pct": 0.12,
		"hp_pct": 0.12,
		"def_pct": 0.14,
		"soul_pct": 0.06,
		"crit_add": 0.04,
		"assist_name": "Thiên Lôi Kim Thân Trảm",
		"assist_atk_ratio": 1.00,
		"desc": "Địa Yêu Khôi hấp thu Đan Lôi Cửu Sắc tiến giai Kim Sắc Thiên Yêu Khôi, chiến lực bậc Đấu Tôn."
	},
	{
		"id": "comp_tieu_y_tien_doc",
		"name": "Ách Nan Độc Linh",
		"volume": 3,
		"grade": "Thiên Giai Sơ",
		"color_hex": "#9EF01A",
		"icon_path": "res://assets/sprites/icons/skill_ach_nan_doc_the.png",
		"anim_sheet": "res://assets/sprites/companions/comp_tieu_y_tien_doc.png",
		"unlock_boss_ids": ["v3_boss_bang_ha_ton_gia", "v2_boss_hat_tat_bi_tu"],
		"unlock_boss_label": "Hạ Băng Hà Tôn Giả / Lão Tổ Vạn Hạt Môn (Q3)",
		"atk_pct": 0.13,
		"hp_pct": 0.09,
		"def_pct": 0.08,
		"soul_pct": 0.12,
		"crit_add": 0.05,
		"assist_name": "Ách Nan Độc Bạo",
		"assist_atk_ratio": 1.08,
		"desc": "Tinh linh Độc Đan ngưng tụ từ Ách Nan Độc Thể của Thiên Độc Nữ, phun trào độc chướng phá giáp."
	},
	{
		"id": "comp_bac_vuong_khoi",
		"name": "Bắc Vương Khôi Lỗi",
		"volume": 4,
		"grade": "Thiên Giai Trung",
		"color_hex": "#FBBF24",
		"icon_path": "res://assets/sprites/npcs/npc_bac_vuong.png",
		"anim_sheet": "res://assets/sprites/companions/comp_bac_vuong_khoi.png",
		"unlock_boss_ids": ["v4_boss_ac_niem_dau_de", "ac_niem_dau_de_boss", "v4_boss_hon_diet_sinh"],
		"unlock_boss_label": "Hạ Ác Niệm Đấu Đế / Hồn Diệt Sinh (Q4)",
		"atk_pct": 0.15,
		"hp_pct": 0.16,
		"def_pct": 0.18,
		"soul_pct": 0.08,
		"crit_add": 0.05,
		"assist_name": "Bắc Vương Cửu Lôi Chấn",
		"assist_atk_ratio": 1.20,
		"desc": "Thánh Khôi rèn từ di hài Bắc Long Vương hấp thu Cửu Huyền Kim Lôi, hộ vệ tối cường bậc Đấu Thánh."
	},
	{
		"id": "comp_tinh_lien_hoa_linh",
		"name": "Tịnh Liên Hỏa Linh",
		"volume": 4,
		"grade": "Thiên Giai Cao",
		"color_hex": "#FFAFCC",
		"icon_path": "res://assets/sprites/icons/skill_tinh_lien_yeu_tran.png",
		"anim_sheet": "res://assets/sprites/companions/comp_tinh_lien_hoa_linh.png",
		"unlock_boss_ids": ["v4_boss_tinh_lien_yeu_hoa", "v3_boss_tam_thien_diem_viem"],
		"unlock_boss_label": "Hạ Tịnh Liên Yêu Hỏa #3 / Tam Thiên Diễm Viêm Hỏa (Q4)",
		"atk_pct": 0.18,
		"hp_pct": 0.14,
		"def_pct": 0.12,
		"soul_pct": 0.18,
		"crit_add": 0.06,
		"assist_name": "Tịnh Liên Hỏa Vũ",
		"assist_atk_ratio": 1.32,
		"desc": "Tiểu Hỏa Linh sinh ra từ bản nguyên Dị Hỏa #3 Tịnh Liên Yêu Hỏa, thanh tẩy vạn vật bằng sen hồng."
	},
	{
		"id": "comp_tu_nghien_co_long",
		"name": "Thái Hư Cổ Long Hoàng · Tử Nghiên",
		"volume": 5,
		"grade": "Đế Giai",
		"color_hex": "#E0AAFF",
		"icon_path": "res://assets/sprites/npcs/npc_tu_nghien_long_hoang.png",
		"anim_sheet": "res://assets/sprites/companions/comp_tu_nghien_co_long.png",
		"unlock_boss_ids": ["v5_boss_bac_long_vuong", "v5_boss_hon_thien_de", "hon_thien_de_boss"],
		"unlock_boss_label": "Hạ Bắc Long Vương / Hồn Thiên Đế (Q5)",
		"atk_pct": 0.22,
		"hp_pct": 0.20,
		"def_pct": 0.16,
		"soul_pct": 0.16,
		"crit_add": 0.08,
		"assist_name": "Long Hoàng Đồ Long Kiếm",
		"assist_atk_ratio": 1.50,
		"desc": "Nữ Hoàng Thái Hư Cổ Long nhất tộc, xé rách hư không bằng long uy tối thượng trợ chiến chủ nhân."
	}
]

# Ánh xạ bí danh Boss thực tế trong JSON sang mã chuẩn để mọi Boss tương đương đều mở khóa Đồng Hành chuẩn xác
const _COMPANION_BOSS_ALIASES: Dictionary = {
	"dia_ma_lao_quy_boss": "v2_boss_dia_ma_lao_quy",
	"han_phong_boss": "v2_boss_han_phong",
	"han_phong_dau_tong_boss": "v2_boss_han_phong",
	"v2_boss_pham_lang": "pham_lang_boss",
	"tan_hon_tao_hoa_boss": "v3_boss_tan_hon_tao_hoa",
	"mo_cot_lao_nhan_boss": "v3_boss_mo_cot_lao_nhan",
	"v4_boss_mo_cot_lao_nhan": "v3_boss_mo_cot_lao_nhan",
	"v3_boss_trich_tinh_lao_quy": "trich_tinh_lao_quy_boss",
	"v3_boss_bang_ha_thanh_hai": "v3_boss_bang_ha_ton_gia",
	"bang_ha_thanh_hai_boss": "v3_boss_bang_ha_ton_gia",
	"v2_boss_hat_tat_nham": "v2_boss_hat_tat_bi_tu",
	"hat_tat_nham_boss": "v2_boss_hat_tat_bi_tu",
	"hon_diet_sinh_boss": "v4_boss_hon_diet_sinh",
	"v5_wb_hon_diet_sinh": "v4_boss_hon_diet_sinh",
	"tinh_lien_yeu_hoa_boss": "v4_boss_tinh_lien_yeu_hoa",
	"tam_thien_diem_viem_boss": "v3_boss_tam_thien_diem_viem",
	"bac_long_vuong_boss": "v5_boss_bac_long_vuong"
}

# Chuẩn Lực Chiến Người Chơi Trung Bình 12 Cảnh Giới (BALANCE_REPORT_V2.md Bảng 3 — Stage 5 / Giữa Cảnh Giới)
const REALM_COMBAT_BASELINES: Dictionary = {
	1: { "hp": 490.0, "dps": 335.0, "def": 29.0, "exp_unit": 150, "gold_unit": 60 },
	2: { "hp": 1318.0, "dps": 914.0, "def": 108.0, "exp_unit": 600, "gold_unit": 160 },
	3: { "hp": 2915.0, "dps": 3722.0, "def": 215.0, "exp_unit": 1800, "gold_unit": 350 },
	4: { "hp": 6030.0, "dps": 8706.0, "def": 464.0, "exp_unit": 4800, "gold_unit": 720 },
	5: { "hp": 13609.0, "dps": 20905.0, "def": 883.0, "exp_unit": 11000, "gold_unit": 1400 },
	6: { "hp": 28713.0, "dps": 49301.0, "def": 1748.0, "exp_unit": 26000, "gold_unit": 2600 },
	7: { "hp": 61790.0, "dps": 105809.0, "def": 3627.0, "exp_unit": 68000, "gold_unit": 4800 },
	8: { "hp": 120375.0, "dps": 241513.0, "def": 7164.0, "exp_unit": 165000, "gold_unit": 9000 },
	9: { "hp": 250195.0, "dps": 573364.0, "def": 14475.0, "exp_unit": 440000, "gold_unit": 16500 },
	10: { "hp": 388583.0, "dps": 1196424.0, "def": 23008.0, "exp_unit": 820000, "gold_unit": 26000 },
	11: { "hp": 884675.0, "dps": 3182655.0, "def": 50526.0, "exp_unit": 2400000, "gold_unit": 45000 },
	12: { "hp": 2196236.0, "dps": 13184046.0, "def": 115043.0, "exp_unit": 6000000, "gold_unit": 85000 }
}


static func get_realm_combat_baseline(r_idx: int) -> Dictionary:
	var key: int = clampi(r_idx, 1, 12)
	return (REALM_COMBAT_BASELINES[key] as Dictionary).duplicate()


const TERRITORY_DEFS: Array = [
	{
		"id": "terr_gia_ma_thanh",
		"name": "Gia Mã Thánh Thành",
		"volume": 1,
		"recommended_realm": 4,
		"zone_id": "v1_lang_gia_ma_thanh_thanh",
		"boss_id": "v1_boss_van_lang",
		"fallback_boss_id": "van_lang_boss",
		"boss_hp": 480000.0,
		"boss_atk": 950.0,
		"boss_def": 750.0,
		"fund_reward": 500,
		"exp_reward": 18000,
		"gold_reward": 2500,
		"atk_pct": 0.04,
		"def_pct": 0.04,
		"hp_pct": 0.05,
		"exp_pct": 0.08,
		"crit_add": 0.01,
		"buff_desc": "+4% ATK · +4% DEF · +5% HP · +8% EXP · +1% Bạo Kích",
		"color_hex": "#FFD166"
	},
	{
		"id": "terr_hac_an_thanh",
		"name": "Hắc Ấn Thành (Hắc Giác Vực)",
		"volume": 2,
		"recommended_realm": 7,
		"zone_id": "v2_pk_hac_an_thanh",
		"boss_id": "v2_boss_han_phong",
		"fallback_boss_id": "pham_lang_boss",
		"boss_hp": 4500000.0,
		"boss_atk": 8200.0,
		"boss_def": 6800.0,
		"fund_reward": 800,
		"exp_reward": 180000,
		"gold_reward": 14000,
		"atk_pct": 0.07,
		"def_pct": 0.03,
		"hp_pct": 0.05,
		"exp_pct": 0.06,
		"crit_add": 0.03,
		"buff_desc": "+7% ATK · +3% DEF · +5% HP · +6% EXP · +3% Bạo Kích",
		"color_hex": "#FF4D6D"
	},
	{
		"id": "terr_tinh_van_gioi",
		"name": "Tinh Vẫn Giới (Trung Châu)",
		"volume": 3,
		"recommended_realm": 9,
		"zone_id": "v3_lang_tinh_van_gioi",
		"boss_id": "v3_boss_trich_tinh_lao_quy",
		"fallback_boss_id": "trich_tinh_lao_quy_boss",
		"boss_hp": 26000000.0,
		"boss_atk": 38000.0,
		"boss_def": 32000.0,
		"fund_reward": 1200,
		"exp_reward": 1200000,
		"gold_reward": 48000,
		"atk_pct": 0.06,
		"def_pct": 0.07,
		"hp_pct": 0.08,
		"exp_pct": 0.10,
		"crit_add": 0.03,
		"buff_desc": "+6% ATK · +7% DEF · +8% HP · +10% EXP · +3% Bạo Kích",
		"color_hex": "#70D6FF"
	},
	{
		"id": "terr_thien_phu_thanh",
		"name": "Thiên Phủ Liên Minh Thành",
		"volume": 4,
		"recommended_realm": 11,
		"zone_id": "v4_lang_thien_phu_thanh",
		"boss_id": "v4_boss_hon_diet_sinh",
		"fallback_boss_id": "hon_diet_sinh_boss",
		"boss_hp": 150000000.0,
		"boss_atk": 128000.0,
		"boss_def": 125000.0,
		"fund_reward": 1800,
		"exp_reward": 6500000,
		"gold_reward": 120000,
		"atk_pct": 0.10,
		"def_pct": 0.08,
		"hp_pct": 0.10,
		"exp_pct": 0.12,
		"crit_add": 0.05,
		"buff_desc": "+10% ATK · +8% DEF · +10% HP · +12% EXP · +5% Bạo Kích",
		"color_hex": "#C77DFF"
	}
]

const AVATAR_FRAME_DEFS: Array = [
	{
		"id": "frame_default",
		"name": "Thanh Sam Sơ Khởi",
		"border_hex": "#8D99AE",
		"bg_hex": "#1B2234",
		"badge": "⚔",
		"unlock_desc": "Khung mặc định dành cho mọi Đấu Giả."
	},
	{
		"id": "frame_dau_vuong",
		"name": "Đấu Vương Hóa Dực",
		"border_hex": "#C77DFF",
		"bg_hex": "#241638",
		"badge": "🪽",
		"unlock_desc": "Đạt cảnh giới Đấu Vương (Thành Tựu Cảnh Giới)."
	},
	{
		"id": "frame_boss_hunter",
		"name": "Thợ Săn Hung Thú",
		"border_hex": "#FF4D6D",
		"bg_hex": "#341422",
		"badge": "☠",
		"unlock_desc": "Tiêu diệt 5 World Boss trên Đấu Khí Đại Lục."
	},
	{
		"id": "frame_companion_master",
		"name": "Ngự Thú Tôn Giả",
		"border_hex": "#2EC4B6",
		"bg_hex": "#122B2D",
		"badge": "🐉",
		"unlock_desc": "Mở khóa 3 Linh Thú / Khôi Lỗi Đồng Hành từ Boss."
	},
	{
		"id": "frame_guild_conqueror",
		"name": "Bá Chủ Công Thành",
		"border_hex": "#FFD166",
		"bg_hex": "#332610",
		"badge": "🏯",
		"unlock_desc": "Cùng Tông Môn chiếm lĩnh Thành Trì trong Công Thành Chiến."
	},
	{
		"id": "frame_viem_de",
		"name": "Viêm Đế Chi Tôn",
		"border_hex": "#FF9F1C",
		"bg_hex": "#3B170E",
		"badge": "🔥",
		"unlock_desc": "Sở hữu 4 Dị Hỏa / Thú Hỏa thiên địa."
	}
]

const ACHIEVEMENT_DEFS: Array = [
	{
		"id": "ach_realm_dau_vuong",
		"name": "Đấu Khí Hóa Dực",
		"desc": "Đột phá đạt Đại Cảnh Giới Đấu Vương (Cảnh giới 6).",
		"metric": "realm_index",
		"target": 6,
		"reward_gold": 600,
		"reward_stones": 8,
		"title_reward": "Đấu Vương Ngự Không",
		"frame_reward": "frame_dau_vuong"
	},
	{
		"id": "ach_world_boss_5",
		"name": "Thợ Săn World Boss",
		"desc": "Tham gia tiêu diệt 5 World Boss trên toàn Đại Lục.",
		"metric": "world_boss_kills",
		"target": 5,
		"reward_gold": 800,
		"reward_stones": 10,
		"title_reward": "Diệt Boss Cường Giả",
		"frame_reward": "frame_boss_hunter"
	},
	{
		"id": "ach_companions_3",
		"name": "Ngự Thú Tông Sư",
		"desc": "Thu phục 3 Đồng Hành Linh Thú / Khôi Lỗi từ Boss.",
		"metric": "owned_companions",
		"target": 3,
		"reward_gold": 750,
		"reward_stones": 10,
		"title_reward": "Ngự Thú Tôn Sư",
		"frame_reward": "frame_companion_master"
	},
	{
		"id": "ach_alchemy_10",
		"name": "Diệu Thủ Luyện Đan",
		"desc": "Luyện chế thành công 10 lò Đan Dược.",
		"metric": "pills_crafted",
		"target": 10,
		"reward_gold": 500,
		"reward_stones": 6,
		"title_reward": "Diệu Thủ Đan Sư",
		"frame_reward": ""
	},
	{
		"id": "ach_bounty_5",
		"name": "Truy Nã Lệnh Hành Giả",
		"desc": "Hoàn thành 5 nhiệm vụ Ủy Thác Thế Giới Mở.",
		"metric": "bounties_completed",
		"target": 5,
		"reward_gold": 550,
		"reward_stones": 7,
		"title_reward": "Hành Hiệp Trượng Nghĩa",
		"frame_reward": ""
	},
	{
		"id": "ach_explorer_12",
		"name": "Du Lịch Đấu Khí Đại Lục",
		"desc": "Đặt chân khám phá 12 bản đồ khác nhau trên thế giới.",
		"metric": "visited_zones",
		"target": 12,
		"reward_gold": 650,
		"reward_stones": 8,
		"title_reward": "Hành Giả Đại Lục",
		"frame_reward": ""
	},
	{
		"id": "ach_story_36",
		"name": "Khắc Dấu Quyển I",
		"desc": "Hoàn thành 36 chặng Hành Trình Chính Tuyến tại Gia Mã Đế Quốc.",
		"metric": "main_quest_index",
		"target": 36,
		"reward_gold": 900,
		"reward_stones": 12,
		"title_reward": "Kẻ Kế Thừa Viêm Đế",
		"frame_reward": ""
	},
	{
		"id": "ach_territory_1",
		"name": "Bá Chủ Công Thành",
		"desc": "Cùng Tông Môn giành thắng lợi chiếm lĩnh 1 Thành Trì.",
		"metric": "territory_captures",
		"target": 1,
		"reward_gold": 1200,
		"reward_stones": 15,
		"title_reward": "Bá Chủ Công Thành",
		"frame_reward": "frame_guild_conqueror"
	},
	{
		"id": "ach_boss_rush_3",
		"name": "Trảm Phá Tâm Ma",
		"desc": "Hoàn tất Phó Bản Tâm Ma Boss Rush 3 lần.",
		"metric": "boss_rush_clears",
		"target": 3,
		"reward_gold": 950,
		"reward_stones": 12,
		"title_reward": "Trảm Phá Tâm Ma",
		"frame_reward": ""
	},
	{
		"id": "ach_arena_5",
		"name": "Chiến Thần Lôi Đài",
		"desc": "Giành 5 chiến thắng trên Lôi Đài Tỷ Thí 1v1 ELO.",
		"metric": "arena_wins",
		"target": 5,
		"reward_gold": 700,
		"reward_stones": 9,
		"title_reward": "Chiến Thần Lôi Đài",
		"frame_reward": ""
	},
	{
		"id": "ach_tower_5",
		"name": "Chinh Phục Thiên Phần Tháp",
		"desc": "Vượt tới Tầng 5 Thiên Phần Luyện Khí Tháp.",
		"metric": "tower_best_floor",
		"target": 5,
		"reward_gold": 850,
		"reward_stones": 10,
		"title_reward": "Luyện Khí Tháp Đỉnh Phong",
		"frame_reward": ""
	},
	{
		"id": "ach_flames_4",
		"name": "Vạn Hỏa Chí Tôn",
		"desc": "Thôn phệ và sở hữu 4 loại Dị Hỏa / Thú Hỏa.",
		"metric": "owned_flames",
		"target": 4,
		"reward_gold": 2000,
		"reward_stones": 25,
		"title_reward": "Vạn Hỏa Chí Tôn",
		"frame_reward": "frame_viem_de"
	}
]


func get_village_shop_catalog(vol: int) -> Array:
	var v: int = clampi(vol, 1, 5)
	var raw: Array = VILLAGE_SHOP_TIERS.get(v, []) as Array
	var out: Array = []
	for entry_v in raw:
		if entry_v is Dictionary:
			var d: Dictionary = (entry_v as Dictionary).duplicate(true)
			d["volume"] = v
			out.append(d)
	return out


func get_village_shop_item(item_id: String) -> Dictionary:
	if item_id == "":
		return {}
	for v in range(1, 6):
		var arr: Array = VILLAGE_SHOP_TIERS.get(v, []) as Array
		for entry_v in arr:
			if entry_v is Dictionary and str((entry_v as Dictionary).get("item_id", "")) == item_id:
				var d: Dictionary = (entry_v as Dictionary).duplicate(true)
				d["volume"] = v
				return d
	return {}


func get_companion_def(comp_id: String) -> Dictionary:
	if comp_id == "":
		return {}
	for c_v in COMPANION_DEFS:
		if c_v is Dictionary and str((c_v as Dictionary).get("id", "")) == comp_id:
			return (c_v as Dictionary).duplicate(true)
	return {}


func find_companions_for_boss(boss_id: String) -> Array:
	if boss_id == "":
		return []
	var aliased: String = str(_COMPANION_BOSS_ALIASES.get(boss_id, ""))
	var out: Array = []
	for c_v in COMPANION_DEFS:
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v as Dictionary
		var bosses: Array = c.get("unlock_boss_ids", []) as Array
		if bosses.has(boss_id) or (aliased != "" and bosses.has(aliased)):
			out.append(c.duplicate(true))
	return out


func get_territory_def(terr_id: String) -> Dictionary:
	if terr_id == "":
		return {}
	for t_v in TERRITORY_DEFS:
		if t_v is Dictionary and str((t_v as Dictionary).get("id", "")) == terr_id:
			return (t_v as Dictionary).duplicate(true)
	return {}


func get_territory_for_zone(zone_id: String) -> Dictionary:
	if zone_id == "":
		return {}
	if zone_id.begins_with("territory_war_"):
		return get_territory_def(zone_id.substr(14))
	for t_v in TERRITORY_DEFS:
		if t_v is Dictionary and str((t_v as Dictionary).get("zone_id", "")) == zone_id:
			return (t_v as Dictionary).duplicate(true)
	return {}


func build_territory_war_zone_def(zone_id: String) -> Dictionary:
	var tid: String = zone_id.substr(14) if zone_id.begins_with("territory_war_") else zone_id
	var tdef: Dictionary = get_territory_def(tid)
	if tdef.is_empty() and not TERRITORY_DEFS.is_empty():
		tdef = (TERRITORY_DEFS[0] as Dictionary).duplicate(true)
		tid = str(tdef.get("id", "terr_gia_ma_thanh"))
	var tname: String = str(tdef.get("name", tid))
	var vol_n: int = int(tdef.get("volume", 1))
	var col_hex: String = str(tdef.get("color_hex", "#FFD166"))
	var linked_zid: String = str(tdef.get("zone_id", ""))
	var tile_path: String = "res://assets/sprites/tiles/viem_minh_siege_wall.png"
	if linked_zid != "" and mmo_zones_by_id.has(linked_zid):
		var lz: Dictionary = mmo_zones_by_id[linked_zid] as Dictionary
		var cand_tile: String = str(lz.get("base_tile", ""))
		if cand_tile != "":
			tile_path = cand_tile
	return _apply_instance_arena_colliders({
		"id": zone_id,
		"territory_id": str(tdef.get("id", tid)),
		"volume": vol_n,
		"is_instanced_dungeon": true,
		"is_territory_war_instance": true,
		"name": "Công Thành Chiến · %s" % tname,
		"region": "Lãnh Địa Tông Môn · Quyển %d" % vol_n,
		"zone_type": "territory_war",
		"zone_badge": "⚔ CÔNG THÀNH CHIẾN (GvG · Không Sát Khí) · Hạ Thủ Thành Hộ Thú Để Chiếm Thành!",
		"bgm": "bgm_boss",
		"max_players_per_channel": 40,
		"size": [1440, 960],
		"ambient_hex": "#d8c8e8",
		"base_tile": tile_path,
		"full_map_bg": _resolve_instance_arena_bg(zone_id, tile_path),
		"default_spawn": [440, 480],
		"sub_zones": [
			{
				"rect": [200, 140, 1040, 680],
				"tile": "res://assets/sprites/tiles/arena_violet.png",
				"border_hex": col_hex,
				"arena_circle": true
			}
		],
		"signs": [
			{
				"pos": [420, 78],
				"text": "CÔNG THÀNH CHIẾN — %s\n(Hạ Thủ Thành Hộ Thú để Tông Môn chiếm lĩnh Thành Trì · +%d Quỹ Bang!)" % [tname.to_upper(), int(tdef.get("fund_reward", 500))],
				"color": col_hex
			}
		],
		"props": [
			{ "type": "ancient_altar", "pos": [720, 155] },
			{ "type": "pillar", "pos": [190, 180] },
			{ "type": "pillar", "pos": [1250, 180] },
			{ "type": "lantern", "pos": [190, 780] },
			{ "type": "lantern", "pos": [1250, 780] }
		],
		"spawns": [],
		"portals": [
			{
				"id": "portal_exit_territory_war",
				"label": "Rời Công Thành Về Ô Thản Thành",
				"pos": [140, 480],
				"radius": 72,
				"target_zone": "mmo_o_than_thanh",
				"target_spawn": [1280, 860],
				"color_hex": col_hex
			}
		]
	})


func get_avatar_frame_def(frame_id: String) -> Dictionary:
	if frame_id == "":
		return {}
	for f_v in AVATAR_FRAME_DEFS:
		if f_v is Dictionary and str((f_v as Dictionary).get("id", "")) == frame_id:
			return (f_v as Dictionary).duplicate(true)
	return {}


func get_achievement_def(ach_id: String) -> Dictionary:
	if ach_id == "":
		return {}
	for a_v in ACHIEVEMENT_DEFS:
		if a_v is Dictionary and str((a_v as Dictionary).get("id", "")) == ach_id:
			return (a_v as Dictionary).duplicate(true)
	return {}


func is_zone_unlocked_for_profile(prof: PlayerProfile, zone_id: String) -> Dictionary:
	var req_idx: int = get_zone_unlock_quest_index(zone_id)
	var req_num: int = req_idx + 1
	if prof == null:
		return { "unlocked": true, "visited": false, "req_quest_index": req_idx, "req_quest_num": req_num, "reason": "" }

	var visited_val: Variant = prof.get("visited_zones")
	var visited_map: Dictionary = visited_val as Dictionary if visited_val is Dictionary else {}
	var is_visited: bool = visited_map.has(zone_id)

	# 1. Các Phó Bản / Bí Cảnh / Đấu Trường / Công Thành Chiến luôn mở theo cơ chế riêng
	if zone_id.begins_with("mem_") or zone_id.begins_with("story_") or zone_id.begins_with("tower_inst_") or zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("guild_boss_") or zone_id.begins_with("territory_war_"):
		return { "unlocked": true, "visited": is_visited, "req_quest_index": 0, "req_quest_num": 1, "reason": "" }

	# 2. Khu Trung Tâm Ô Thản Thành (Hub khởi đầu) luôn mở
	if zone_id == "mmo_o_than_thanh":
		return { "unlocked": true, "visited": is_visited, "req_quest_index": 0, "req_quest_num": 1, "reason": "" }

	# 3. Cờ GM chủ động (/unlock_maps) mở tự do toàn bộ bản đồ
	if bool(prof.story_flags.get("gm_unlock_all_maps", false)):
		return { "unlocked": true, "visited": is_visited, "req_quest_index": req_idx, "req_quest_num": req_num, "reason": "" }

	# 4. Đã từng đặt chân tới bản đồ này -> cho phép quay lại tự do vĩnh viễn
	if is_visited:
		return { "unlocked": true, "visited": true, "req_quest_index": req_idx, "req_quest_num": req_num, "reason": "" }

	# 5. Bản đồ đích của Nhiệm Vụ Chính hiện tại luôn được mở khóa để không kẹt mạch cốt truyện
	var plan: Dictionary = StoryQuestDirector.get_quest_plan(prof.main_quest_index)
	if not plan.is_empty():
		if str(plan.get("zone_id", "")) == zone_id or str(plan.get("grind_zone_id", "")) == zone_id or str(plan.get("turnin_zone_id", "")) == zone_id:
			return { "unlocked": true, "visited": false, "req_quest_index": req_idx, "req_quest_num": req_num, "reason": "" }

	# 6. Phương án 1 — Mở chặt theo đúng từng Mốc Nhiệm Vụ Chính (0..179)
	if prof.main_quest_index >= req_idx:
		return { "unlocked": true, "visited": false, "req_quest_index": req_idx, "req_quest_num": req_num, "reason": "" }

	var total_q: int = maxi(1, memory_quests_list.size())
	var q_title: String = get_zone_unlock_quest_title(zone_id)
	var zname: String = get_zone_display_name(zone_id).split(" —")[0]
	return {
		"unlocked": false,
		"visited": false,
		"req_quest_index": req_idx,
		"req_quest_num": req_num,
		"reason": "Cần đạt Nhiệm Vụ Chính Mốc %d/%d (%s) để khai mở %s!" % [req_num, total_q, q_title, zname]
	}
