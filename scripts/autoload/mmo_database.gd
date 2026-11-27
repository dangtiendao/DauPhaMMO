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
var _zone_colliders_cache: Dictionary = {}
var default_zone_id: String = "mmo_o_than_thanh"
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
	for entry in f_data.get("flames", []):
		if entry is Dictionary:
			flames_ordered.append(entry)
			flames_by_id[str(entry.get("id", ""))] = entry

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
				"label": "Khởi Hành Cốt Truyện: Tiêu Gia Trạch Viện (Q1)",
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
		portals_out.append({
			"id": "portal_home_" + mid,
			"label": "Về Ô Thản Thành",
			"pos": [150.0, mh * 0.5],
			"radius": 72.0,
			"target_zone": "mmo_o_than_thanh",
			"target_spawn": [1280.0, 860.0],
			"color_hex": "#70D6FF"
		})
		var next_z: String = str(sp.get("next", ""))
		if next_z != "":
			portals_out.append({
				"id": "portal_next_" + mid,
				"label": "Tiến Tới Vùng Tiếp Theo",
				"pos": [mw - 150.0, mh * 0.5],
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
	"gate": 42.0,
	"stele": 28.0,
	"forge_cauldron": 30.0,
	"ancient_altar": 36.0,
	"soul_tower": 32.0,
	"lava_crystal": 26.0,
	"pine": 24.0,
	"bamboo": 20.0,
	"boulder": 34.0,
	"lantern": 14.0,
	"pillar": 26.0,
	"statue": 34.0,
	"blood_pool_altar": 36.0,
	"dragon_core_orb": 30.0,
	"ice_pillar": 26.0,
	"poison_totem": 26.0,
	"star_obelisk": 30.0,
	"chest_closed": 22.0,
	"chest_open": 22.0
}


func get_zone_colliders(zone_id: String) -> Array:
	if _zone_colliders_cache.has(zone_id):
		return _zone_colliders_cache[zone_id] as Array
	var zdef: Dictionary = get_zone_def(zone_id)
	var out: Array = []
	for pr in zdef.get("props", []):
		if not (pr is Dictionary):
			continue
		var ptype: String = str(pr.get("type", ""))
		var rad: float = float(PROP_COLLIDER_RADII.get(ptype, 0.0))
		if rad <= 0.0:
			continue
		var parr: Array = pr.get("pos", [])
		if parr.size() < 2:
			continue
		out.append({ "pos": Vector2(float(parr[0]), float(parr[1])), "radius": rad, "type": ptype })
	_zone_colliders_cache[zone_id] = out
	return out


func resolve_prop_collisions(zone_id: String, pos: Vector2, actor_radius: float = 20.0) -> Vector2:
	var cols: Array = get_zone_colliders(zone_id)
	if cols.is_empty():
		return pos
	var cur: Vector2 = pos
	for _pass in range(2):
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
	var bounds: Rect2 = get_zone_bounds(zone_id)
	cur.x = clampf(cur.x, bounds.position.x, bounds.end.x)
	cur.y = clampf(cur.y, bounds.position.y, bounds.end.y)
	return cur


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


func build_memory_instance_zone_def(chapter_id: String) -> Dictionary:
	var ch: Dictionary = get_memory_chapter_def(chapter_id)
	if ch.is_empty():
		ch = memory_chapters[0]
	var boss_id: String = str(ch.get("boss_id", "gia_liet_ao_boss"))
	var bdef: Dictionary = get_enemy_def(boss_id)
	var bname: String = str(bdef.get("name", boss_id))
	return {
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
	}


func get_enemy_def(enemy_id: String) -> Dictionary:
	return enemies_by_id.get(enemy_id, {}) as Dictionary


func get_skill_def(skill_id: String) -> Dictionary:
	return skills_by_id.get(skill_id, {}) as Dictionary


func _infer_skill_category(behavior: String) -> String:
	match behavior:
		"flame_dash", "thunder_blink", "wing_cyclone", "wind_haste_buff":
			return "mobility"
		"pull_pulse", "sonic_stun", "golden_roar", "space_lock", "spatial_giant_palm", "yellow_springs_wrath", "ice_shards", "ice_dragon_lance", "frost_shatter_nova", "wood_vine_root":
			return "control"
		"flame_shield", "flame_buff", "flame_buff_tier2", "flame_buff_tier3", "xiao_clan_crest", "emperor_soul_avatar", "ice_shield", "thunder_overdrive", "wood_party_heal", "wood_bark_shield":
			return "buff_shield"
		"poison_palm", "glazed_lotus_vortex", "yellow_springs_palm", "poison_needles", "poison_detonate":
			return "dot_debuff"
		"flame_clone", "thunder_clone", "ten_golden_puppets", "purifying_lotus_array", "flame_plaza_seal", "glacier_domain", "wind_cyclone_zone", "poison_fog_zone", "wood_thorn_domain":
			return "summon_zone"
		"fire_lotus_ult", "reincarnation_fire_disc", "myriad_flames_meteor", "eternal_ruler_cleave", "genesis_fire_lotus", "wind_sword_storm", "woeful_poison_body", "wood_genesis_bloom":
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
		var ch_id: String = zone_id.substr(sep_i + 2) if sep_i >= 0 else "ch01"
		var zd: Dictionary = build_memory_instance_zone_def(ch_id)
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
	if mmo_zones_by_id.has(zone_id):
		return mmo_zones_by_id[zone_id] as Dictionary
	if world_maps_by_id.has(zone_id):
		return world_maps_by_id[zone_id] as Dictionary
	return mmo_zones_by_id.get(default_zone_id, {}) as Dictionary


func build_tower_instance_zone_def(zone_id: String) -> Dictionary:
	return {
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
	}


func build_boss_rush_instance_zone_def(zone_id: String) -> Dictionary:
	return {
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
	}


func build_arena_instance_zone_def(zone_id: String) -> Dictionary:
	return {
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
	}


func build_guild_boss_zone_def(zone_id: String) -> Dictionary:
	return {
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
		"default_spawn": [320, 480],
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
	}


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
	var bname: String = str(bdef.get("name", boss_id))
	var ret_zone: String = str(plan.get("turnin_zone_id", ""))
	if ret_zone == "" or not mmo_zones_by_id.has(ret_zone):
		ret_zone = str(plan.get("zone_id", default_zone_id))
	if not mmo_zones_by_id.has(ret_zone):
		ret_zone = default_zone_id
	var hp_val: float = float(bdef.get("max_hp", float(ch_def.get("hp_scale", 1200.0)) * 0.72))
	var atk_val: float = float(bdef.get("atk", float(ch_def.get("atk_scale", 15.0)) * 0.85))
	var total_q: int = maxi(1, memory_quests_list.size())
	return {
		"id": "story_" + quest_id,
		"story_quest_id": quest_id,
		"is_story_instance": true,
		"is_memory_instance": true,
		"name": "Phó Bản Cốt Truyện · Arc %02d: %s" % [ch_num, bname],
		"region": "Mạch Cốt Truyện Chính (5 Quyển · 20 Arc)",
		"zone_type": "safe",
		"zone_badge": "Phó Bản Cốt Truyện Chính (Solo / Co-op · Cấm PK)",
		"bgm": "bgm_boss",
		"max_players_per_channel": 4,
		"size": [1440, 960],
		"ambient_hex": "#c4cbe4",
		"base_tile": str(ch_def.get("tile", "res://assets/sprites/tiles/arena_violet.png")),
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
				"text": "NHIỆM VỤ CHÍNH (%d/%d) — %s\n(Đánh bại [%s] để tiếp tục mạch cốt truyện!)" % [q_idx + 1, total_q, str(plan.get("title", quest_id)), bname],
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
	}


func has_zone(zone_id: String) -> bool:
	if zone_id.begins_with("mem_inst_"):
		var sep_i: int = zone_id.find("__")
		return sep_i >= 0 and not get_memory_chapter_def(zone_id.substr(sep_i + 2)).is_empty()
	if zone_id.begins_with("mem_"):
		return not get_memory_chapter_def(zone_id.substr(4)).is_empty()
	if zone_id.begins_with("story_"):
		return find_story_quest_index(zone_id.substr(6)) >= 0
	if zone_id.begins_with("tower_inst_") or zone_id.begins_with("bossrush_inst_") or zone_id.begins_with("arena_inst_") or zone_id.begins_with("guild_boss_"):
		return true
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
