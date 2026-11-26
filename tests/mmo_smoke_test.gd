extends Node
## Bộ Kiểm Thử Tự Động Headless cho DauPhaMMO (Hybrid A+B + Combat Authoritative + Boss AI + PK):
## - Chế độ mặc định: Kiểm tra sạch dữ liệu, Tuyến A (6 quest) & Tuyến B (11 Chương / 96 mốc), Scene & Combat Authoritative.
## - Chế độ --live-client: Kiểm tra thực 3 tiến trình (1 Dedicated Server + 2 Live Clients) về Combat, Quái/Boss, PK Hắc Giác Vực, Chat & Hồi Ức Ch.01!

var passed: int = 0
var failed: int = 0

var _live_connected: bool = false
var _live_entered: bool = false
var _live_peer_seen_other: bool = false
var _live_got_snapshot: bool = false
var _live_got_enemies: bool = false
var _live_got_vfx: bool = false
var _live_got_chat: bool = false
var _live_warped_ok: bool = false
var _live_took_pvp_dmg: bool = false
var _live_memory_boss_seen: bool = false
var _live_my_pos_after_move: Vector2 = Vector2.ZERO
var _live_initial_pos: Vector2 = Vector2.ZERO
var _live_last_hp: float = 9999.0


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
	var port: int = 24569
	var cname: String = "ClientA"
	var say_msg: String = "Xin chao Dai Luc Dau Khi"
	var expect_other_chat: String = ""
	var role: String = "A"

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

	if is_live_client:
		await _run_live_client_mode(port, cname, say_msg, expect_other_chat, role)
		return

	await _run_offline_and_unit_suites()


func _run_offline_and_unit_suites() -> void:
	print("============================================================")
	print("  DAUPHAMMO — HYBRID A+B & COMBAT AUTHORITATIVE TEST SUITE")
	print("============================================================")

	# Suite 1: Shared Data & Tách Biệt Tuyến A / Tuyến B
	print("[Suite 1] Hybrid A+B Data Separation...")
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
	_assert(MmoDatabase.open_quests_list.size() >= 6, "Tuyến A phải có ít nhất 6 Nhiệm Vụ Thế Giới Mở (%d)" % MmoDatabase.open_quests_list.size())
	_assert(MmoDatabase.memory_chapters.size() == 11, "Tuyến B phải đủ 11 Chương Hồi Ức Viêm Đế (%d)" % MmoDatabase.memory_chapters.size())
	_assert(MmoDatabase.memory_quests_list.size() >= 90, "Tuyến B phải nạp trọn bộ mốc truyện từ memory_campaign (%d)" % MmoDatabase.memory_quests_list.size())
	_assert(not MmoDatabase.get_memory_preview_lines("ch01").is_empty(), "Trích đoạn hội thoại nguyên tác Chương 01 phải nạp được")
	_assert(MmoDatabase.world_maps_by_id.size() == 67, "67 bản đồ thế giới sạch phải nạp đủ")

	# Suite 2: PlayerProfile, 9 Outfits & 8-Frame Enemy Spritesheet Grid (4x2)
	print("[Suite 2] PlayerProfile, Stats, 9 Outfits & Enemy 4x2 Sheets...")
	for od in PlayerProfile.OUTFITS:
		_assert(ResourceLoader.exists(str(od["idle"])), "Thiếu idle: " + str(od["idle"]))
		_assert(ResourceLoader.exists(str(od["run"])), "Thiếu run: " + str(od["run"]))
		_assert(ResourceLoader.exists(str(od["attack"])), "Thiếu attack: " + str(od["attack"]))

	var enemy_scene: PackedScene = load("res://scenes/entities/network_enemy.tscn")
	for check_eid in ["moc_nhan", "hoang_da_son_lang", "thiet_boi_son_tru", "tieu_tu_tinh_su_boss", "pham_lang_boss", "gia_liet_ao_boss"]:
		var ne: Node2D = enemy_scene.instantiate() as Node2D
		add_child(ne)
		ne.setup_from_snapshot([999, check_eid, 100.0, 100.0, 100.0, 100.0, 0.0, 60.0, 1, 0, 0, 1, 1 if check_eid.ends_with("_boss") else 0])
		var sp: Sprite2D = ne.get_node("BodySprite") as Sprite2D
		_assert(sp.hframes == 4 and sp.vframes == 2, "Quái %s phải cắt chuẩn lưới 4x2 (hiện là %dx%d)" % [check_eid, sp.hframes, sp.vframes])
		ne.queue_free()

	# Suite 3: Combat Authoritative, Quái/Boss AI, Tuyến A & Tuyến B trên Listen Server
	print("[Suite 3] Server Combat, Boss Phase/Poise & Route A/B Quests...")
	var world_inst: Node2D = load("res://scenes/world/mmo_zone_world.tscn").instantiate() as Node2D
	var hud_inst: CanvasLayer = load("res://scenes/ui/mmo_hud.tscn").instantiate() as CanvasLayer
	add_child(world_inst)
	add_child(hud_inst)
	await get_tree().process_frame

	var err: Error = NetworkManager.start_listen_server({ "display_name": "KiemThuHost", "element_id": "hoa", "outfit_id": "outfit_viem_de" }, 24568)
	_assert(err == OK, "Listen Server khởi động thành công")
	await get_tree().process_frame

	var host: PlayerProfile = NetworkManager.server_players.get(1)
	_assert(host != null and host.open_quest_id == "ow_q01_tap_luyen_quang_truong", "Đấu Giả mới phải bắt đầu ở Nhiệm Vụ Tuyến A #1")

	# Di chuyển sát Mộc Nhân (1120, 660) và tung chiêu tiêu diệt để hoàn thành Tuyến A #1!
	var moc_nhan_list: Array = NetworkManager.combat_sim.zone_enemies.get("mmo_o_than_thanh", [])
	_assert(moc_nhan_list.size() == 2, "Ô Thản Thành phải có 2 Mộc Nhân Cơ Quan")
	host.pos = Vector2(1070.0, 660.0)
	var exp_start: int = host.exp
	var gold_start: int = host.gold
	for _atk in range(12):
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(not bool(moc_nhan_list[0]["alive"]), "Mộc Nhân phải bị đánh gục trên Server")
	_assert(host.completed_open_quests.has("ow_q01_tap_luyen_quang_truong"), "Hạ Mộc Nhân phải hoàn tất Nhiệm Vụ Tuyến A #1")
	_assert(host.open_quest_id == "ow_q02_du_hanh_ma_thu", "Tuyến A phải tự chuyển sang Nhiệm Vụ #2")
	_assert(host.gold > gold_start and (host.exp != exp_start or host.stage > 3), "Hạ quái + hoàn tất quest phải cộng Vàng & EXP")

	# Chuyển sang Ma Thú Sơn Mạch -> tự hoàn tất Tuyến A #2 & thấy World Boss Sư Vương!
	NetworkManager.request_zone_change("mmo_ma_thu_son_mach")
	await get_tree().process_frame
	_assert(host.completed_open_quests.has("ow_q02_du_hanh_ma_thu"), "Vào Ma Thú Sơn Mạch phải hoàn tất Nhiệm Vụ Tuyến A #2")
	var ma_thu_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("mmo_ma_thu_son_mach", [])
	var has_wb: bool = false
	for en in ma_thu_enemies:
		if str(en["enemy_id"]) == "tieu_tu_tinh_su_boss" and bool(en["is_boss"]):
			has_wb = true
	_assert(has_wb, "Ma Thú Sơn Mạch phải có World Boss Tiểu Tử Tinh Dực Sư Vương")

	# Vào Bí Cảnh Hồi Ức Chương 01 (Tuyến B) & đánh bại Boss Hồi Ức Gia Liệt Áo!
	NetworkManager.request_enter_memory_chapter("ch01")
	await get_tree().process_frame
	_assert(host.zone_id == "mem_ch01", "Phải vào được Bí Cảnh Hồi Ức Chương 01")
	var mem_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("mem_ch01", [])
	_assert(mem_enemies.size() == 1 and str(mem_enemies[0]["enemy_id"]) == "gia_liet_ao_boss", "Hồi Ức Ch.01 phải sinh Boss Gia Liệt Áo")
	# Kéo lại gần Boss Hồi Ức (đi theo Boss khi bị đẩy lùi) và hạ để kiểm chứng Phase 2 + thưởng Danh Hiệu Tuyến B
	var saw_phase2: bool = false
	for _k in range(60):
		if not bool(mem_enemies[0]["alive"]):
			break
		host.pos = (mem_enemies[0]["pos"] as Vector2) + Vector2(-50.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
		if int(mem_enemies[0]["phase"]) == 2:
			saw_phase2 = true
	_assert(saw_phase2, "Boss Hồi Ức Gia Liệt Áo phải chuyển sang Giai Đoạn II ở <=55% HP")
	_assert(host.completed_memory_chapters.has("ch01"), "Hạ Boss Hồi Ức Ch.01 phải ghi nhận hoàn tất Chương 01")
	_assert(host.unlocked_titles.has("Nhân Chứng Ô Thản Thành"), "Hoàn tất Hồi Ức Ch.01 phải mở khóa Danh Hiệu")

	NetworkManager.stop_network()
	world_inst.queue_free()
	hud_inst.queue_free()

	print("============================================================")
	print("  RESULT: %d PASSED | %d FAILED" % [passed, failed])
	print("============================================================")
	get_tree().quit(0 if failed == 0 else 1)


func _run_live_client_mode(port: int, cname: String, say_msg: String, expect_other_chat: String, role: String) -> void:
	print("[LiveClient:%s] Connecting to 127.0.0.1:%d (role=%s)..." % [cname, port, role])
	_live_connected = false
	_live_entered = false

	NetworkManager.connected_to_server_ok.connect(func() -> void: _live_connected = true)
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
		"display_name": cname,
		"element_id": "loi" if role == "B" else "hoa",
		"outfit_id": "outfit_viem_de" if role == "B" else "outfit_luu_ly"
	})
	_assert(err == OK, "ENet client init OK")

	for _i in range(100):
		if _live_connected and _live_entered:
			break
		await get_tree().create_timer(0.05).timeout
	_assert(_live_connected and _live_entered, "Client %s kết nối và vào Zone thành công" % cname)

	# Pha 1: Tại Ô Thản Thành — di chuyển, gửi Chat & tung Đấu Kỹ Q (xác minh VFX + thấy quái Mộc Nhân)
	NetworkManager.submit_local_input(Vector2(1.0, 0.0), false)
	for tick in range(36):
		if tick == 14:
			NetworkManager.send_chat_message("zone", say_msg)
			NetworkManager.submit_skill_cast("Q", Vector2.RIGHT)
		if tick == 24:
			NetworkManager.submit_local_input(Vector2.ZERO, false)
		await get_tree().create_timer(0.06).timeout

	_assert(_live_peer_seen_other, "Client %s thấy Đấu Giả kia trong Zone" % cname)
	_assert(_live_got_snapshot and _live_got_enemies, "Client %s nhận Snapshot 20Hz của cả Người Chơi & Quái" % cname)
	_assert(_live_got_vfx, "Client %s nhận được sự kiện VFX Đấu Kỹ từ Server" % cname)
	if expect_other_chat != "":
		_assert(_live_got_chat, "Client %s nhận Chat '%s'" % [cname, expect_other_chat])

	# Pha 2: Cả 2 sang Hắc Giác Vực (free_pk) -> A đánh chiêu R (AoE rộng 185px) trúng B để chứng minh Luật PK hoạt động!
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
		_assert(_live_took_pvp_dmg, "Client B phải nhận sát thương PvP từ Client A tại Hắc Giác Vực (free_pk)")
	else:
		# Pha 3: Client A bước vào Bí Cảnh Hồi Ức Chương 01 (Tuyến B) & thấy Boss Gia Liệt Áo!
		NetworkManager.request_enter_memory_chapter("ch01")
		for _m in range(40):
			if _live_memory_boss_seen:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_memory_boss_seen, "Client A vào Bí Cảnh Hồi Ức Chương 01 phải thấy Boss Gia Liệt Áo")

	NetworkManager.stop_network()
	print("[LiveClient:%s] DONE: %d PASSED | %d FAILED" % [cname, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
