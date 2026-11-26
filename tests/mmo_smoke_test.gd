extends Node
## Bộ Kiểm Thử Tự Động Headless cho DauPhaMMO (Sprint 2 — Auth/Persistence + 10-Slot Gear + Live Appearance + Hybrid A+B):
## - Mặc định: Kiểm tra sạch dữ liệu, PersistenceStore (đăng ký/sai mật khẩu/lưu & tải lại đĩa),
##   EquipmentSystem (64 mẫu, 10 ô, cường hóa, khảm Ma Hạch, dùng đan, đổi Đấu Kỹ), PlayerAppearanceManager (Vũ Khí + Cánh + Áo),
##   Boss Phase/Poise & Nhiệm Vụ Tuyến A + Hồi Ức Tuyến B.
## - --live-client: Kiểm tra thực 3 tiến trình ENet (1 Dedicated Server + Client A đăng ký -> cường hóa -> thoát -> đăng nhập lại kiểm tra lưu vĩnh viễn + Client B thấy đồng bộ ngoại hình real-time & PvP Hắc Giác Vực).

var passed: int = 0
var failed: int = 0

var _live_connected: bool = false
var _live_entered: bool = false
var _live_peer_seen_other: bool = false
var _live_got_snapshot: bool = false
var _live_got_enemies: bool = false
var _live_got_vfx: bool = false
var _live_got_chat: bool = false
var _live_got_appearance_sync: bool = false
var _live_warped_ok: bool = false
var _live_took_pvp_dmg: bool = false
var _live_memory_boss_seen: bool = false
var _live_my_pos_after_move: Vector2 = Vector2.ZERO
var _live_initial_pos: Vector2 = Vector2.ZERO
var _live_last_hp: float = 9999.0
var _live_accepted_profile: Dictionary = {}


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("[FAIL] " + msg)
		print("  [FAIL] " + msg)


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	var is_live_client: bool = false
	var port: int = 24572
	var cname: String = "ClientA"
	var say_msg: String = "Xin chao Dai Luc Dau Khi"
	var expect_other_chat: String = ""
	var role: String = "A"
	var auth_mode: String = "register"
	var username: String = "test_user_a"
	var password: String = "pass1234"

	for a in args:
		if a == "--live-client":
			is_live_client = true
		elif a.begins_with("--port="):
			port = int(a.substr(7))
		elif a.begins_with("--name="):
			cname = a.substr(7)
		elif a.begins_with("--say="):
			say_msg = a.substr(6)
		elif a.begins_with("--expect-chat="):
			expect_other_chat = a.substr(14)
		elif a.begins_with("--role="):
			role = a.substr(7)
		elif a.begins_with("--auth-mode="):
			auth_mode = a.substr(12)
		elif a.begins_with("--user="):
			username = a.substr(7)
		elif a.begins_with("--pass="):
			password = a.substr(7)

	if is_live_client:
		await _run_live_client_mode(port, cname, say_msg, expect_other_chat, role, auth_mode, username, password)
		return

	await _run_offline_and_unit_suites()


func _run_offline_and_unit_suites() -> void:
	print("============================================================")
	print("  DAUPHAMMO v0.3 — SPRINT 2 PERSISTENCE, GEAR & COMBAT SUITE")
	print("============================================================")

	# Suite 1: Shared Data & Tách Biệt Tuyến A / Tuyến B
	print("[Suite 1] Hybrid A+B Data & 64 Equipment Templates...")
	var d := DirAccess.open("res://data")
	var story_files_in_root: int = 0
	if d != null:
		d.list_dir_begin()
		var fn: String = d.get_next()
		while fn != "":
			if fn.begins_with("dialogues_") or fn.begins_with("quests_"):
				story_files_in_root += 1
			fn = d.get_next()
		d.list_dir_end()
	_assert(story_files_in_root == 0, "Thư mục gốc data/ không được trộn file dialogues_*/quests_*")
	_assert(MmoDatabase.open_quests_list.size() >= 6, "Tuyến A phải có >= 6 Nhiệm Vụ Thế Giới Mở")
	_assert(MmoDatabase.memory_chapters.size() == 11, "Tuyến B phải đủ 11 Chương Hồi Ức")
	_assert(MmoDatabase.equipment_slots.size() == 10, "Phải nạp đủ 10 ô trang bị (%d)" % MmoDatabase.equipment_slots.size())
	_assert(MmoDatabase.equipment_templates.size() >= 60, "Phải nạp đủ 64 mẫu trang bị (%d)" % MmoDatabase.equipment_templates.size())
	_assert(MmoDatabase.equipment_sets.size() >= 10, "Phải nạp đủ bộ Set trang bị (%d)" % MmoDatabase.equipment_sets.size())

	# Suite 2: PersistenceStore (Đăng Ký, Sai Mật Khẩu, Lưu & Tải Lại Đĩa)
	print("[Suite 2] PersistenceStore Auth & Atomic Disk Roundtrip...")
	var tmp_db: String = "user://dauphammo_unit_test_db_%d" % Time.get_ticks_msec()
	var store1 := PersistenceStore.new(tmp_db)
	var test_prof := PlayerProfile.new()
	test_prof.display_name = "Viêm Khách Test"
	test_prof.element_id = "hoa"
	test_prof.grant_starter_kit()

	var reg_ok: Dictionary = store1.register_account("Tester_01", "secret99", test_prof)
	_assert(bool(reg_ok.get("ok", false)), "Đăng ký tài khoản mới phải thành công")
	var reg_dup: Dictionary = store1.register_account("tester_01", "other99", test_prof)
	_assert(not bool(reg_dup.get("ok", false)), "Không được cho đăng ký trùng tài khoản")
	var bad_pw: Dictionary = store1.authenticate_account("tester_01", "wrongpass")
	_assert(not bool(bad_pw.get("ok", false)), "Sai mật khẩu phải bị từ chối")

	test_prof.gold = 7777
	var wing_inst: Dictionary = EquipmentSystem.roll_equipment_instance("wing_tu_van_duc", "dia")
	test_prof.equipped_gear["wings"] = wing_inst
	test_prof.weapon_core_sockets[0] = "core_hoa_1"
	_assert(store1.save_character(test_prof, true), "Lưu nhân vật xuống đĩa phải thành công")

	# Khởi tạo PersistenceStore mới đọc lại từ đĩa để xác minh dữ liệu sống sót sau restart!
	var store2 := PersistenceStore.new(tmp_db)
	var login_ok: Dictionary = store2.authenticate_account("tester_01", "secret99")
	_assert(bool(login_ok.get("ok", false)), "Đăng nhập lại từ PersistenceStore mới phải thành công")
	var loaded_p := PlayerProfile.from_dict(login_ok.get("character", {}) as Dictionary)
	_assert(loaded_p.gold == 7777, "Vàng sau tải lại phải giữ nguyên 7777 (%d)" % loaded_p.gold)
	_assert(str((loaded_p.equipped_gear.get("wings", {}) as Dictionary).get("template_id", "")) == "wing_tu_van_duc", "Cánh Tử Vân Dực phải còn nguyên sau tải lại")
	_assert(str(loaded_p.weapon_core_sockets[0]) == "core_hoa_1", "Ma Hạch Rãnh 1 phải còn nguyên sau tải lại")

	# Suite 3: 4x2 Enemy Grid + Live 10-Slot PlayerAppearanceManager trên NetworkPlayer
	print("[Suite 3] Enemy 4x2 Grid & Live 10-Slot PlayerAppearanceManager...")
	var enemy_scene: PackedScene = load("res://scenes/entities/network_enemy.tscn")
	for check_eid in ["moc_nhan", "hoang_da_son_lang", "tieu_tu_tinh_su_boss", "gia_liet_ao_boss"]:
		var ne: Node2D = enemy_scene.instantiate() as Node2D
		add_child(ne)
		ne.setup_from_snapshot([999, check_eid, 100.0, 100.0, 100.0, 100.0, 0.0, 60.0, 1, 0, 0, 1, 1 if check_eid.ends_with("_boss") else 0])
		var sp: Sprite2D = ne.get_node("BodySprite") as Sprite2D
		_assert(sp.hframes == 4 and sp.vframes == 2, "Quái %s phải cắt chuẩn 4x2" % check_eid)
		ne.queue_free()

	var np_scene: PackedScene = load("res://scenes/entities/network_player.tscn")
	var np: Node2D = np_scene.instantiate() as Node2D
	add_child(np)
	loaded_p.equipped_gear["armor"] = EquipmentSystem.roll_equipment_instance("arm_hai_tam_giap", "dia")
	np.setup_from_profile(loaded_p.to_dict(), true)
	await get_tree().process_frame
	_assert(bool(np.gear_visual_state.get("has_weapon", false)), "NetworkPlayer phải nhận diện Vũ Khí từ equipped_gear")
	_assert(bool(np.gear_visual_state.get("has_equipped_wings", false)), "NetworkPlayer phải nhận diện Cánh Tử Vân Dực")
	_assert(bool(np.gear_visual_state.get("has_armor", false)), "NetworkPlayer phải nhận diện Áo Hải Tâm Giáp 8-frame")
	_assert(np.wing_left_sprite != null and np.wing_left_sprite.visible, "Sprite Cánh trái trên NetworkPlayer phải hiển thị")
	_assert(np.back_weapon_sprite != null and np.back_weapon_sprite.visible, "Sprite Vũ Khí đeo lưng trên NetworkPlayer phải hiển thị")
	np.queue_free()

	# Suite 4: Authoritative Combat, Boss Loot, 10-Slot Gear/Enhance/Core/Pill/Skill RPCs
	print("[Suite 4] Server Authoritative Loot, Gear, Enhance, Core, Pill & Hybrid Quests...")
	var world_inst: Node2D = load("res://scenes/world/mmo_zone_world.tscn").instantiate() as Node2D
	var hud_inst: CanvasLayer = load("res://scenes/ui/mmo_hud.tscn").instantiate() as CanvasLayer
	add_child(world_inst)
	add_child(hud_inst)
	await get_tree().process_frame

	var err: Error = NetworkManager.start_listen_server({
		"auth_mode": "register",
		"username": "host_sprint2",
		"password": "password123",
		"profile": { "display_name": "KiemThuHost", "element_id": "hoa", "outfit_id": "outfit_viem_de" }
	}, 24568, 16, tmp_db)
	_assert(err == OK, "Listen Server với PersistenceStore phải khởi động thành công")
	await get_tree().process_frame

	var host: PlayerProfile = NetworkManager.server_players.get(1)
	_assert(host != null and host.equipped_gear.has("weapon"), "Đấu Giả đăng ký mới phải được cấp sẵn Vũ Khí khởi đầu")

	# Kiểm thử Cường Hóa + Khảm Ma Hạch + Dùng Đan + Gắn Đấu Kỹ trên Server
	var atk_before_enh: float = host.atk
	NetworkManager.request_enhance_slot("weapon")
	_assert(int((host.equipped_gear["weapon"] as Dictionary).get("enhance", 0)) == 1, "Cường hóa Vũ Khí +1 phải thành công trên Server")
	_assert(host.atk > atk_before_enh, "Cường hóa Vũ Khí phải tăng ATK thực sự")

	var atk_before_core: float = host.atk
	NetworkManager.request_socket_core(0, "core_hoa_1")
	_assert(str(host.weapon_core_sockets[0]) == "core_hoa_1", "Khảm Hỏa Ma Hạch Cấp 1 vào Rãnh 1 phải thành công")
	_assert(host.atk > atk_before_core, "Khảm Hỏa Ma Hạch phải tăng thêm ATK")

	host.hp = 50.0
	NetworkManager.request_use_item("pill_ngung_huyet_tan")
	_assert(host.hp > 100.0, "Dùng Ngưng Huyết Tán phải hồi HP trên Server")

	var second_skill: String = str(host.unlocked_skills[mini(4, host.unlocked_skills.size() - 1)])
	NetworkManager.request_set_skill_slot("Q", second_skill)
	_assert(host.skill_slots[0] == second_skill, "Đổi Đấu Kỹ ô Q phải cập nhật thành công trên Server")

	# Kiểm thử Boss Hồi Ức Ch.01 rớt Huyền Trọng Xích (uid duy nhất) + mặc trực tiếp đổi ngoại hình!
	NetworkManager.request_enter_memory_chapter("ch01")
	await get_tree().process_frame
	var mem_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("mem_ch01", [])
	for _k in range(60):
		if not bool(mem_enemies[0]["alive"]):
			break
		host.pos = (mem_enemies[0]["pos"] as Vector2) + Vector2(-50.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(host.completed_memory_chapters.has("ch01"), "Hạ Gia Liệt Áo hoàn tất Hồi Ức Ch.01")
	var dropped_uid: String = ""
	for g in host.gear_bag:
		if str((g as Dictionary).get("template_id", "")) == "wpn_huyen_trong_xich":
			dropped_uid = str((g as Dictionary).get("uid", ""))
			break
	_assert(dropped_uid != "", "Boss Gia Liệt Áo phải rớt Huyền Trọng Xích có uid duy nhất vào Túi Nạp Giới")
	NetworkManager.request_equip_gear(dropped_uid)
	_assert(str((host.equipped_gear.get("weapon", {}) as Dictionary).get("template_id", "")) == "wpn_huyen_trong_xich", "Mặc Huyền Trọng Xích từ túi phải cập nhật ô weapon thành công")

	NetworkManager.stop_network()
	world_inst.queue_free()
	hud_inst.queue_free()

	# Dọn thư mục DB test tạm
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_db)
	DirAccess.remove_absolute(abs_tmp.path_join("accounts.json"))
	DirAccess.remove_absolute(abs_tmp.path_join("accounts.json.bak"))
	DirAccess.remove_absolute(abs_tmp)

	print("============================================================")
	print("  RESULT: %d PASSED | %d FAILED" % [passed, failed])
	print("============================================================")
	get_tree().quit(0 if failed == 0 else 1)


func _run_live_client_mode(port: int, cname: String, say_msg: String, expect_other_chat: String, role: String, auth_mode: String, username: String, password: String) -> void:
	print("[LiveClient:%s] Connecting 127.0.0.1:%d (role=%s, mode=%s, user=%s)..." % [cname, port, role, auth_mode, username])
	_live_connected = false
	_live_entered = false

	NetworkManager.connected_to_server_ok.connect(func() -> void: _live_connected = true)
	NetworkManager.local_profile_accepted.connect(func(pd: Dictionary) -> void: _live_accepted_profile = pd.duplicate(true))
	NetworkManager.player_appearance_updated.connect(func(app_d: Dictionary) -> void:
		if int(app_d.get("peer_id", 0)) != NetworkManager.local_peer_id:
			_live_got_appearance_sync = true
	)
	NetworkManager.zone_entered.connect(func(zid: String, players_in_zone: Array, enemies_in_zone: Array) -> void:
		_live_entered = true
		if not enemies_in_zone.is_empty():
			_live_got_enemies = true
		if zid == "mem_ch01":
			for es in enemies_in_zone:
				if es is Array and es.size() >= 2 and str(es[1]) == "gia_liet_ao_boss":
					_live_memory_boss_seen = true
		if zid == "mmo_hac_giac_vuc":
			_live_warped_ok = true
		for pd in players_in_zone:
			var pid: int = int(pd.get("peer_id", 0))
			if pid == NetworkManager.local_peer_id and _live_initial_pos == Vector2.ZERO:
				_live_initial_pos = Vector2(float(pd.get("pos_x", 0.0)), float(pd.get("pos_y", 0.0)))
				_live_last_hp = float(pd.get("hp", 360.0))
			elif pid != NetworkManager.local_peer_id:
				_live_peer_seen_other = true
	)
	NetworkManager.player_entered_zone.connect(func(pd: Dictionary) -> void:
		if int(pd.get("peer_id", 0)) != NetworkManager.local_peer_id:
			_live_peer_seen_other = true
	)
	NetworkManager.zone_snapshot_received.connect(func(zid: String, p_snaps: Dictionary, e_snaps: Array) -> void:
		if not e_snaps.is_empty():
			_live_got_enemies = true
		if p_snaps.has(NetworkManager.local_peer_id):
			var arr: Array = p_snaps[NetworkManager.local_peer_id]
			_live_my_pos_after_move = Vector2(float(arr[0]), float(arr[1]))
			_live_got_snapshot = true
			if arr.size() >= 10:
				var cur_hp_v: float = float(arr[5])
				if zid == "mmo_hac_giac_vuc" and cur_hp_v < _live_last_hp - 1.0:
					_live_took_pvp_dmg = true
				_live_last_hp = cur_hp_v
	)
	NetworkManager.combat_vfx_received.connect(func(_zid: String, _payload: Dictionary) -> void:
		_live_got_vfx = true
	)
	NetworkManager.chat_received.connect(func(payload: Dictionary) -> void:
		var t: String = str(payload.get("text", ""))
		if expect_other_chat != "" and t.find(expect_other_chat) != -1:
			_live_got_chat = true
	)

	var err: Error = NetworkManager.connect_to_server("127.0.0.1", port, {
		"auth_mode": auth_mode,
		"username": username,
		"password": password,
		"profile": {
			"display_name": cname,
			"element_id": "loi" if role == "B" else "hoa",
			"outfit_id": "outfit_viem_de" if role == "B" else "outfit_luu_ly"
		}
	})
	_assert(err == OK, "ENet client init OK")

	for _i in range(100):
		if _live_connected and _live_entered:
			break
		await get_tree().create_timer(0.05).timeout
	_assert(_live_connected and _live_entered, "Client %s xác thực & vào Zone thành công" % cname)

	# Chế độ kiểm chứng đăng nhập lại sau khi thoát (role=A_RELOGIN)
	if role == "A_RELOGIN":
		var wpn_d: Dictionary = (_live_accepted_profile.get("equipped_gear", {}) as Dictionary).get("weapon", {}) as Dictionary
		_assert(int(wpn_d.get("enhance", 0)) >= 1, "Đăng nhập lại phải còn nguyên Vũ Khí đã cường hóa +1 trên Server DB")
		_assert(str((_live_accepted_profile.get("weapon_core_sockets", [""]) as Array)[0]) == "core_hoa_1", "Đăng nhập lại phải còn nguyên Hỏa Ma Hạch đã khảm")
		NetworkManager.stop_network()
		print("[LiveClient:%s] DONE: %d PASSED | %d FAILED" % [cname, passed, failed])
		get_tree().quit(0 if failed == 0 else 1)
		return

	# Pha 1: Tại Ô Thản Thành — A cường hóa Vũ Khí +1 & khảm Ma Hạch -> B phải nhận sự kiện đồng bộ ngoại hình live!
	NetworkManager.submit_local_input(Vector2(1.0, 0.0), false)
	for tick in range(42):
		if tick == 14:
			NetworkManager.send_chat_message("zone", say_msg)
			NetworkManager.submit_skill_cast("Q", Vector2.RIGHT)
		if tick == 20 and role == "A":
			NetworkManager.request_enhance_slot("weapon")
			NetworkManager.request_socket_core(0, "core_hoa_1")
		if tick == 26:
			NetworkManager.submit_local_input(Vector2.ZERO, false)
		await get_tree().create_timer(0.06).timeout

	_assert(_live_peer_seen_other, "Client %s thấy Đấu Giả kia trong Zone" % cname)
	_assert(_live_got_snapshot and _live_got_enemies, "Client %s nhận Snapshot 20Hz của cả Người Chơi & Quái" % cname)
	_assert(_live_got_vfx, "Client %s nhận được VFX Đấu Kỹ từ Server" % cname)
	if expect_other_chat != "":
		_assert(_live_got_chat, "Client %s nhận Chat '%s'" % [cname, expect_other_chat])
	if role == "B":
		_assert(_live_got_appearance_sync, "Client B phải nhận đồng bộ ngoại hình Vũ Khí/Ma Hạch real-time từ Client A")

	# Pha 2: Sang Hắc Giác Vực (free_pk) kiểm chứng PvP & Hồi Ức Ch.01
	NetworkManager.request_zone_change("mmo_hac_giac_vuc")
	for _w in range(40):
		if _live_warped_ok:
			break
		await get_tree().create_timer(0.05).timeout
	_assert(_live_warped_ok, "Client %s sang Hắc Giác Vực thành công" % cname)

	for t2 in range(30):
		if role == "A" and t2 == 14:
			NetworkManager.submit_skill_cast("R", Vector2.RIGHT)
		await get_tree().create_timer(0.06).timeout

	if role == "B":
		_assert(_live_took_pvp_dmg, "Client B phải nhận sát thương PvP từ Client A tại Hắc Giác Vực")
	else:
		NetworkManager.request_enter_memory_chapter("ch01")
		for _m in range(40):
			if _live_memory_boss_seen:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_memory_boss_seen, "Client A vào Hồi Ức Ch.01 thấy Boss Gia Liệt Áo")

	NetworkManager.stop_network()
	print("[LiveClient:%s] DONE: %d PASSED | %d FAILED" % [cname, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
