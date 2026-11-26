extends Node
## Bộ Kiểm Thử Tự Động Headless cho DauPhaMMO:
## - Chế độ mặc định: Kiểm tra sạch dữ liệu Shared Data (0 file kịch bản 11 chương, 67 map đã gỡ cờ),
##   tài nguyên ngoại hình, khởi tạo tất cả Scene UI/World và vòng lặp Listen Server Authoritative.
## - Chế độ --live-client: Kết nối thực tới Dedicated Server ENet, xác minh spawn nhiều người, đồng bộ di chuyển, Chat & chuyển Zone.

var passed: int = 0
var failed: int = 0

# Biến theo dõi cho chế độ --live-client
var _live_connected: bool = false
var _live_entered: bool = false
var _live_peer_seen_other: bool = false
var _live_got_snapshot: bool = false
var _live_got_chat: bool = false
var _live_warped_ok: bool = false
var _live_my_pos_after_move: Vector2 = Vector2.ZERO
var _live_initial_pos: Vector2 = Vector2.ZERO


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
	var warp_zone: String = ""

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
		elif a.begins_with("--warp="):
			warp_zone = a.substr(7)

	if is_live_client:
		await _run_live_client_mode(port, cname, say_msg, expect_other_chat, warp_zone)
		return

	await _run_offline_and_unit_suites()


func _run_offline_and_unit_suites() -> void:
	print("============================================================")
	print("  DAUPHAMMO — HEADLESS SMOKE & ARCHITECTURE TEST SUITE")
	print("============================================================")

	# Suite 1: Xác minh Shared Data sạch hoàn toàn kịch bản 11 chương
	print("[Suite 1] Shared Data & Story Decoupling...")
	var d := DirAccess.open("res://data")
	_assert(d != null, "Thư mục res://data phải tồn tại")
	var story_files_found: int = 0
	if d != null:
		d.list_dir_begin()
		var fn: String = d.get_next()
		while fn != "":
			if fn.begins_with("dialogues_") or fn.begins_with("quests_"):
				story_files_found += 1
			fn = d.get_next()
		d.list_dir_end()
	_assert(story_files_found == 0, "Không được còn file dialogues_*.json hoặc quests_*.json trong data/ (tìm thấy: %d)" % story_files_found)
	_assert(MmoDatabase.realms_list.size() == 12, "Phải nạp đủ 12 Đại Cảnh Giới")
	_assert(MmoDatabase.flames_by_id.size() >= 23, "Phải nạp đủ bảng Dị Hỏa (%d)" % MmoDatabase.flames_by_id.size())
	_assert(MmoDatabase.skills_by_id.size() >= 30, "Phải nạp đủ bảng Đấu Kỹ (%d)" % MmoDatabase.skills_by_id.size())
	_assert(MmoDatabase.enemies_by_id.size() >= 100, "Phải nạp đủ dữ liệu Ma Thú/Boss (%d)" % MmoDatabase.enemies_by_id.size())
	_assert(MmoDatabase.mmo_zones_by_id.size() == 3, "Phải nạp đủ 3 Khu Vực MMO mở rộng")
	_assert(MmoDatabase.world_maps_by_id.size() == 67, "Phải nạp đủ 67 bản đồ thế giới đã làm sạch (%d)" % MmoDatabase.world_maps_by_id.size())

	var flag_leaks: int = 0
	for mid in MmoDatabase.world_maps_by_id.keys():
		var mdef: Dictionary = MmoDatabase.world_maps_by_id[mid]
		if mdef.has("requires_flag") or mdef.has("hide_if_flag") or not mdef.has("zone_type"):
			flag_leaks += 1
		for pt in mdef.get("portals", []):
			if pt is Dictionary and (pt.has("requires_flag") or pt.has("hide_if_flag")):
				flag_leaks += 1
	_assert(flag_leaks == 0, "67 bản đồ trong world_maps không được còn requires_flag/hide_if_flag (rò rỉ: %d)" % flag_leaks)

	# Suite 2: Xác minh ngoại hình 8-frame & độc lập hóa PlayerProfile
	print("[Suite 2] PlayerProfile & 9 Outfits Verification...")
	_assert(PlayerProfile.OUTFITS.size() >= 9, "Phải có tối thiểu 9 bộ trang phục cho Đấu Giả")
	for od in PlayerProfile.OUTFITS:
		_assert(ResourceLoader.exists(str(od["idle"])), "Thiếu idle sheet: " + str(od["idle"]))
		_assert(ResourceLoader.exists(str(od["run"])), "Thiếu run sheet: " + str(od["run"]))
	var p1 := PlayerProfile.from_dict({ "peer_id": 10, "display_name": "  Viêm Khách  ", "element_id": "loi", "outfit_id": "outfit_viem_minh" })
	var p2 := PlayerProfile.from_dict({ "peer_id": 20, "display_name": "", "element_id": "invalid_el", "outfit_id": "bad_id" })
	_assert(p1.display_name == "Viêm Khách" and p1.element_id == "loi", "PlayerProfile 1 phải chuẩn hóa đúng")
	_assert(p2.display_name == "Đấu Giả #20" and p2.element_id == "hoa" and p2.outfit_id == "tieu_viem_default", "PlayerProfile 2 phải fallback an toàn")

	# Suite 3: Khởi tạo sạch toàn bộ Scene Client & Listen Server Simulation
	print("[Suite 3] Scene Instantiation & Authoritative Simulation...")
	var lobby_inst: Control = load("res://scenes/ui/lobby_screen.tscn").instantiate() as Control
	var world_inst: Node2D = load("res://scenes/world/mmo_zone_world.tscn").instantiate() as Node2D
	var hud_inst: CanvasLayer = load("res://scenes/ui/mmo_hud.tscn").instantiate() as CanvasLayer
	add_child(lobby_inst)
	add_child(world_inst)
	add_child(hud_inst)
	await get_tree().process_frame
	_assert(is_instance_valid(lobby_inst) and is_instance_valid(world_inst) and is_instance_valid(hud_inst), "Toàn bộ 3 scene giao diện/thế giới phải khởi tạo không lỗi")

	var got_zone: Array = []
	var got_chat: Array = []
	NetworkManager.zone_entered.connect(func(zid: String, plist: Array) -> void: got_zone.append([zid, plist]))
	NetworkManager.chat_received.connect(func(payload: Dictionary) -> void: got_chat.append(payload))

	var err: Error = NetworkManager.start_listen_server({ "display_name": "TestHost", "element_id": "hoa", "outfit_id": "outfit_tinh_van" }, 24568)
	_assert(err == OK, "Listen Server ENet phải khởi động thành công trên cổng 24568")
	await get_tree().process_frame
	_assert(got_zone.size() >= 1 and str(got_zone[0][0]) == "mmo_o_than_thanh", "Host phải tự động vào mmo_o_than_thanh")

	var host_prof: PlayerProfile = NetworkManager.server_players.get(1)
	var pos_before: Vector2 = host_prof.pos
	NetworkManager.submit_local_input(Vector2(1.0, 0.0), false)
	for _i in range(15):
		await get_tree().physics_frame
	_assert(host_prof.pos.x > pos_before.x + 25.0, "Server phải dịch chuyển nhân vật sang phải khi nhận input (%.1f -> %.1f)" % [pos_before.x, host_prof.pos.x])

	NetworkManager.send_chat_message("world", "Kiểm thử chat thế giới")
	await get_tree().process_frame
	var found_chat: bool = false
	for ch in got_chat:
		if str(ch.get("text", "")) == "Kiểm thử chat thế giới":
			found_chat = true
	_assert(found_chat, "Chat Thế Giới phải được server phát lại")

	NetworkManager.request_zone_change("mmo_hac_giac_vuc")
	await get_tree().process_frame
	_assert(host_prof.zone_id == "mmo_hac_giac_vuc", "Chuyển sang Hắc Giác Vực phải thành công")

	NetworkManager.stop_network()
	lobby_inst.queue_free()
	world_inst.queue_free()
	hud_inst.queue_free()

	print("============================================================")
	print("  RESULT: %d PASSED | %d FAILED" % [passed, failed])
	print("============================================================")
	get_tree().quit(0 if failed == 0 else 1)


func _run_live_client_mode(port: int, cname: String, say_msg: String, expect_other_chat: String, warp_zone: String) -> void:
	print("[LiveClient:%s] Connecting to 127.0.0.1:%d..." % [cname, port])
	_live_connected = false
	_live_entered = false

	NetworkManager.connected_to_server_ok.connect(func() -> void: _live_connected = true)
	NetworkManager.zone_entered.connect(func(zid: String, players_in_zone: Array) -> void:
		_live_entered = true
		if zid == warp_zone and warp_zone != "":
			_live_warped_ok = true
		for pd in players_in_zone:
			var pid: int = int(pd.get("peer_id", 0))
			if pid == NetworkManager.local_peer_id and _live_initial_pos == Vector2.ZERO:
				_live_initial_pos = Vector2(float(pd.get("pos_x", 0.0)), float(pd.get("pos_y", 0.0)))
			elif pid != NetworkManager.local_peer_id:
				_live_peer_seen_other = true
	)
	NetworkManager.player_entered_zone.connect(func(pd: Dictionary) -> void:
		if int(pd.get("peer_id", 0)) != NetworkManager.local_peer_id:
			_live_peer_seen_other = true
	)
	NetworkManager.zone_snapshot_received.connect(func(_zid: String, snaps: Dictionary) -> void:
		if snaps.has(NetworkManager.local_peer_id):
			var arr: Array = snaps[NetworkManager.local_peer_id]
			_live_my_pos_after_move = Vector2(float(arr[0]), float(arr[1]))
			_live_got_snapshot = true
	)
	NetworkManager.chat_received.connect(func(payload: Dictionary) -> void:
		var t: String = str(payload.get("text", ""))
		if expect_other_chat != "" and t.find(expect_other_chat) != -1:
			_live_got_chat = true
	)

	var err: Error = NetworkManager.connect_to_server("127.0.0.1", port, {
		"display_name": cname,
		"element_id": "loi" if cname.ends_with("B") else "hoa",
		"outfit_id": "outfit_viem_de" if cname.ends_with("B") else "outfit_luu_ly"
	})
	_assert(err == OK, "ENet client init OK")

	# Chờ kết nối và vào Zone (tối đa 5 giây)
	for _i in range(100):
		if _live_connected and _live_entered:
			break
		await get_tree().create_timer(0.05).timeout
	_assert(_live_connected and _live_entered, "Client %s phải kết nối và vào được Zone" % cname)

	# Chờ client còn lại cùng vào & gửi di chuyển + chat
	NetworkManager.submit_local_input(Vector2(1.0, 0.0), false)
	for tick in range(50):
		if tick == 18:
			NetworkManager.send_chat_message("zone", say_msg)
		if tick == 28:
			NetworkManager.submit_local_input(Vector2.ZERO, false)
		await get_tree().create_timer(0.06).timeout

	_assert(_live_peer_seen_other, "Client %s phải nhìn thấy Đấu Giả kia trong cùng Zone" % cname)
	_assert(_live_got_snapshot and _live_my_pos_after_move.x > _live_initial_pos.x + 15.0, "Client %s phải nhận được Snapshot 20Hz sau khi di chuyển (%.1f -> %.1f)" % [cname, _live_initial_pos.x, _live_my_pos_after_move.x])
	if expect_other_chat != "":
		_assert(_live_got_chat, "Client %s phải nhận được tin nhắn Chat '%s' từ Đấu Giả kia" % [cname, expect_other_chat])

	if warp_zone != "":
		NetworkManager.request_zone_change(warp_zone)
		for _w in range(40):
			if _live_warped_ok:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_warped_ok, "Client %s phải chuyển sang Zone %s thành công" % [cname, warp_zone])

	NetworkManager.stop_network()
	print("[LiveClient:%s] DONE: %d PASSED | %d FAILED" % [cname, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
