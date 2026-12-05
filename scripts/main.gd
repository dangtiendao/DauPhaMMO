extends Node
## Điểm khởi chạy thống nhất cho cả Dedicated Server (--server) lẫn Client GUI của DauPhaMMO (v1.0).
## Hỗ trợ --gm=<tài_khoản> cho Dedicated Server và Auto-Reconnect tự động thử kết nối lại khi rớt mạng!

const DemoAccountHelper = preload("res://scripts/shared/demo_account_helper.gd")
const LOBBY_SCENE: PackedScene = preload("res://scenes/ui/lobby_screen.tscn")
const WORLD_SCENE: PackedScene = preload("res://scenes/world/mmo_zone_world.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/mmo_hud.tscn")
const MAX_RECONNECT_ATTEMPTS: int = 5

var lobby_node: Control = null
var world_node: Node2D = null
var hud_node: CanvasLayer = null

var _reconnect_layer: CanvasLayer = null
var _reconnect_lbl: Label = null
var _is_reconnecting: bool = false
var _reconnect_attempt: int = 0
var _reconnect_timer: float = 0.0
var _reconnect_in_flight: bool = false

var _cli_host: String = ""
var _cli_port: int = 0
var _cli_has_dtls: bool = false
var _cli_dtls: bool = false
var _cli_dtls_ca: String = ""

var _mobile_exit_layer: CanvasLayer = null
var _mobile_exit_lbl: Label = null
var _mobile_exit_lobby_btn: Button = null
var _app_paused_unix: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())

	var run_as_server: bool = false
	var port: int = NetworkManager.DEFAULT_PORT
	var has_cli_port: bool = false
	var max_players: int = NetworkManager.DEFAULT_MAX_PLAYERS
	var db_dir: String = ""
	var dtls_cert: String = ""
	var dtls_key: String = ""
	var srv_name: String = NetworkManager.DEFAULT_SERVER_NAME
	var khu_per_map: int = MmoServerOpsService.DEFAULT_KHU_PER_MAP
	var gm_users: Array[String] = []
	var seed_demo: bool = false
	var reset_demo: bool = false
	var run_demo_preview: bool = false
	var cli_host: String = ""
	var cli_dtls: bool = false
	var has_cli_dtls: bool = false
	var cli_dtls_ca: String = ""

	for a in args:
		if a == "--server" or a == "--dedicated-server":
			run_as_server = true
		elif a.begins_with("--port="):
			port = clampi(int(a.substr(7)), 1024, 65535)
			has_cli_port = true
		elif a.begins_with("--max-players="):
			max_players = clampi(int(a.substr(14)), 2, 256)
		elif a.begins_with("--db-dir="):
			db_dir = a.substr(9)
		elif a.begins_with("--server-name="):
			var sn_raw: String = a.substr(14).strip_edges()
			if not sn_raw.is_empty():
				srv_name = sn_raw
		elif a.begins_with("--khu-per-map="):
			khu_per_map = clampi(int(a.substr(14)), 1, MmoServerOpsService.MAX_KHU_PER_MAP)
		elif a.begins_with("--dtls-cert="):
			dtls_cert = a.substr(12).strip_edges()
		elif a.begins_with("--dtls-key="):
			dtls_key = a.substr(11).strip_edges()
		elif a.begins_with("--gm="):
			for g in a.substr(5).split(",", false):
				var cg: String = PersistenceStore.sanitize_username(g)
				if cg != "":
					gm_users.append(cg)
		elif a == "--seed-demo":
			seed_demo = true
		elif a == "--reset-demo":
			seed_demo = true
			reset_demo = true
		elif a == "--demo" or a == "--demo-preview":
			run_demo_preview = true
		elif a == "--dtls":
			cli_dtls = true
			has_cli_dtls = true
		elif a.begins_with("--dtls-ca="):
			cli_dtls_ca = a.substr(10).strip_edges()
			if cli_dtls_ca != "":
				cli_dtls = true
				has_cli_dtls = true
		elif a.begins_with("--host="):
			cli_host = a.substr(7).strip_edges()
		elif a == "--mobile-ui":
			MmoPlatform.set_mobile_override(true)
		elif a == "--desktop-ui":
			MmoPlatform.set_mobile_override(false)

	if run_as_server:
		if (dtls_cert != "") != (dtls_key != ""):
			push_warning("[DauPhaMMO Server] Cần cung cấp đầy đủ cả --dtls-cert và --dtls-key để bật DTLS; tạm chạy ENet mặc định.")
		NetworkManager.set_server_config(srv_name, khu_per_map)
		var err: Error = NetworkManager.start_dedicated_server(port, max_players, db_dir, dtls_cert, dtls_key)
		if err != OK:
			get_tree().quit(1)
			return
		print("[DauPhaMMO Server] [%s] · Mặc định %d Khu/Map (Khu 0..%d)" % [
			NetworkManager.server_name, NetworkManager.get_default_khu_per_map(), maxi(0, NetworkManager.get_default_khu_per_map() - 1)
		])
		if NetworkManager.dtls_enabled:
			print("[DauPhaMMO Server] DTLS bảo mật ĐÃ BẬT (cert=%s)" % NetworkManager.dtls_cert_path)
		if not gm_users.is_empty() and NetworkManager.persistence != null:
			for g_acc in gm_users:
				NetworkManager.persistence.gm_accounts[g_acc] = true
			NetworkManager.persistence.save_admin()
			print("[DauPhaMMO Server] Đã cấp quyền GM cho: %s" % ", ".join(gm_users))
		if seed_demo and NetworkManager.persistence != null:
			var seeded_now: bool = DemoAccountHelper.ensure_demo_account_in_store(NetworkManager.persistence, reset_demo)
			print("[DauPhaMMO Server] Tài khoản Full Demo '%s' / '%s' (GM=%s) sẵn sàng (%s)." % [
				DemoAccountHelper.DEMO_USERNAME, DemoAccountHelper.DEMO_PASSWORD,
				str(bool(NetworkManager.persistence.gm_accounts.get(DemoAccountHelper.DEMO_USERNAME, false))),
				"mới tạo/cập nhật" if seeded_now else "đã có sẵn"
			])
		return

	_cli_host = cli_host
	_cli_port = port if has_cli_port else 0
	_cli_has_dtls = has_cli_dtls
	_cli_dtls = cli_dtls
	_cli_dtls_ca = cli_dtls_ca
	MmoClientPrefs.apply_custom_keybinds()
	MmoPlatform.apply_runtime_settings()
	if MmoPlatform.is_mobile():
		get_tree().set_quit_on_go_back(false)

	_build_reconnect_overlay()
	_build_mobile_exit_dialog()
	NetworkManager.zone_entered.connect(_on_zone_entered)
	NetworkManager.disconnected_from_server.connect(_on_disconnected)
	NetworkManager.connection_failed_err.connect(_on_connection_failed)
	NetworkManager.auth_failed_err.connect(_on_auth_failed)
	if run_demo_preview:
		_start_one_click_demo(port if has_cli_port else 24569)
	else:
		_show_lobby("")


func _start_one_click_demo(preferred_port: int = 24569) -> void:
	var demo_payload: Dictionary = { "auth_mode": "demo", "profile": {} }
	var err: Error = FAILED
	for p_off in range(10):
		var try_port: int = clampi(preferred_port + p_off, 1024, 65535)
		err = NetworkManager.start_listen_server(demo_payload, try_port)
		if err == OK:
			return
	_show_lobby("Không thể mở phòng Demo tự động (Error=%d)." % err)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_android_back_button()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if MmoPlatform.is_mobile() and not NetworkManager.is_dedicated_server:
			_app_paused_unix = int(Time.get_unix_time_from_system())
			if MmoAudioManager != null and MmoAudioManager.has_method("set_app_paused"):
				MmoAudioManager.set_app_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if MmoPlatform.is_mobile() and not NetworkManager.is_dedicated_server:
			if MmoAudioManager != null and MmoAudioManager.has_method("set_app_paused"):
				MmoAudioManager.set_app_paused(false)
			MmoPlatform.apply_runtime_settings()
			# Nếu kết nối rớt trong lúc chuyển app ra nền, chủ động kết nối lại ngay lập tức
			if _is_reconnecting and not _reconnect_in_flight:
				_reconnect_timer = minf(_reconnect_timer, 0.25)
			elif world_node != null and is_instance_valid(world_node) and not NetworkManager.is_connected_client and not NetworkManager.intentional_disconnect and not NetworkManager.is_running_server and NetworkManager.last_connect_host != "" and not NetworkManager.last_auth_payload.is_empty():
				_reconnect_attempt = 0
				_schedule_next_reconnect_or_abort("Kết nối lại sau khi trở về ứng dụng")
				_reconnect_timer = 0.25


func _handle_android_back_button() -> void:
	if _mobile_exit_layer != null and _mobile_exit_layer.visible:
		_mobile_exit_layer.visible = false
		return
	if hud_node != null and is_instance_valid(hud_node) and hud_node.has_method("handle_back_request"):
		if bool(hud_node.call("handle_back_request")):
			return
	if _mobile_exit_layer != null:
		var in_world: bool = (world_node != null and is_instance_valid(world_node))
		if _mobile_exit_lbl != null:
			_mobile_exit_lbl.text = "Bạn muốn rời thế giới về Sảnh hay thoát game?" if in_world else "Bạn có chắc muốn thoát Đấu Phá Thương Khung Online?"
		if _mobile_exit_lobby_btn != null:
			_mobile_exit_lobby_btn.visible = in_world
		_mobile_exit_layer.visible = true


func _build_mobile_exit_dialog() -> void:
	_mobile_exit_layer = CanvasLayer.new()
	_mobile_exit_layer.layer = 60
	_mobile_exit_layer.visible = false
	add_child(_mobile_exit_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.06, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_mobile_exit_layer.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -210
	card.offset_top = -95
	card.offset_right = 210
	card.offset_bottom = 95
	card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.06, 0.09, 0.14, 0.96), Color("#FFD166"), 2, 10, 16))
	_mobile_exit_layer.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_mobile_exit_lbl = Label.new()
	_mobile_exit_lbl.text = "Bạn có chắc muốn thoát game?"
	_mobile_exit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mobile_exit_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mobile_exit_lbl.add_theme_font_size_override("font_size", 14)
	_mobile_exit_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	vb.add_child(_mobile_exit_lbl)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)

	var cancel_b := Button.new()
	cancel_b.text = "Ở Lại"
	cancel_b.custom_minimum_size = Vector2(96, 40)
	cancel_b.pressed.connect(func() -> void: _mobile_exit_layer.visible = false)
	hb.add_child(cancel_b)

	_mobile_exit_lobby_btn = Button.new()
	_mobile_exit_lobby_btn.text = "Về Sảnh"
	_mobile_exit_lobby_btn.custom_minimum_size = Vector2(104, 40)
	_mobile_exit_lobby_btn.pressed.connect(func() -> void:
		_mobile_exit_layer.visible = false
		_on_leave_world_requested()
	)
	hb.add_child(_mobile_exit_lobby_btn)

	var quit_b := Button.new()
	quit_b.text = "Thoát Game"
	quit_b.custom_minimum_size = Vector2(116, 40)
	quit_b.add_theme_color_override("font_color", Color("#FF6B6B"))
	quit_b.pressed.connect(func() -> void:
		NetworkManager.stop_network(true)
		get_tree().quit(0)
	)
	hb.add_child(quit_b)


func _process(delta: float) -> void:
	if not _is_reconnecting or _reconnect_in_flight:
		return
	_reconnect_timer -= delta
	if _reconnect_lbl != null:
		_reconnect_lbl.text = "⚡ Mất kết nối tới Server (%s:%d)\nĐang tự động kết nối lại lần %d/%d sau %.1fs..." % [
			NetworkManager.last_connect_host, NetworkManager.last_connect_port,
			_reconnect_attempt, MAX_RECONNECT_ATTEMPTS, maxf(0.0, _reconnect_timer)
		]
	if _reconnect_timer <= 0.0:
		_reconnect_in_flight = true
		if _reconnect_lbl != null:
			_reconnect_lbl.text = "⚡ Đang kết nối lại tới %s:%d (Lần %d/%d)..." % [
				NetworkManager.last_connect_host, NetworkManager.last_connect_port,
				_reconnect_attempt, MAX_RECONNECT_ATTEMPTS
			]
		var err: Error = NetworkManager.attempt_reconnect()
		if err != OK:
			_schedule_next_reconnect_or_abort("Không thể khởi tạo lại kết nối.")


func _build_reconnect_overlay() -> void:
	_reconnect_layer = CanvasLayer.new()
	_reconnect_layer.layer = 50
	_reconnect_layer.visible = false
	add_child(_reconnect_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.06, 0.72)
	_reconnect_layer.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -240
	card.offset_top = -85
	card.offset_right = 240
	card.offset_bottom = 85
	card.add_theme_stylebox_override("panel", MmoUiStyle.make_flat_panel_style(Color(0.07, 0.09, 0.14, 0.96), Color("#FFD166"), 2, 8, 16))
	_reconnect_layer.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_reconnect_lbl = Label.new()
	_reconnect_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reconnect_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reconnect_lbl.add_theme_font_size_override("font_size", 13)
	_reconnect_lbl.add_theme_color_override("font_color", Color("#FFE599"))
	vb.add_child(_reconnect_lbl)

	var cancel_btn := Button.new()
	cancel_btn.text = "✖ Hủy & Quay Về Sảnh"
	cancel_btn.custom_minimum_size = Vector2(200, 34)
	cancel_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel_btn.pressed.connect(func() -> void:
		_stop_reconnecting()
		NetworkManager.stop_network(true)
		_show_lobby("Đã hủy kết nối lại và quay về Sảnh Đấu Giả.")
	)
	vb.add_child(cancel_btn)


func _stop_reconnecting() -> void:
	_is_reconnecting = false
	_reconnect_in_flight = false
	_reconnect_attempt = 0
	_reconnect_timer = 0.0
	if _reconnect_layer != null:
		_reconnect_layer.visible = false


func _schedule_next_reconnect_or_abort(reason: String) -> void:
	_reconnect_in_flight = false
	if _reconnect_attempt >= MAX_RECONNECT_ATTEMPTS:
		_stop_reconnecting()
		NetworkManager.stop_network(true)
		_show_lobby("Không thể tự động kết nối lại sau %d lần thử (%s)." % [MAX_RECONNECT_ATTEMPTS, reason])
		return
	_reconnect_attempt += 1
	_reconnect_timer = float(_reconnect_attempt) * 2.0
	_is_reconnecting = true
	if _reconnect_layer != null:
		_reconnect_layer.visible = true


func _show_lobby(notice: String) -> void:
	_stop_reconnecting()
	_clear_gameplay_nodes()
	if lobby_node == null or not is_instance_valid(lobby_node):
		lobby_node = LOBBY_SCENE.instantiate() as Control
		add_child(lobby_node)
		if (_cli_host != "" or _cli_port > 0 or _cli_has_dtls or _cli_dtls_ca != "") and lobby_node.has_method("apply_cli_defaults"):
			var dtls_opt: Variant = _cli_dtls if _cli_has_dtls else null
			lobby_node.apply_cli_defaults(_cli_host, _cli_port, dtls_opt, _cli_dtls_ca)
	lobby_node.visible = true
	if notice != "" and lobby_node.has_method("set_status_message"):
		lobby_node.set_status_message(notice, Color("#FF6B6B"))


func _clear_gameplay_nodes() -> void:
	if world_node != null and is_instance_valid(world_node):
		world_node.queue_free()
	world_node = null
	if hud_node != null and is_instance_valid(hud_node):
		hud_node.queue_free()
	hud_node = null


func _on_zone_entered(zone_id: String, players_in_zone: Array, enemies_in_zone: Array) -> void:
	_stop_reconnecting()
	if lobby_node != null and is_instance_valid(lobby_node):
		lobby_node.visible = false

	if world_node == null or not is_instance_valid(world_node):
		world_node = WORLD_SCENE.instantiate() as Node2D
		add_child(world_node)
		if world_node.has_signal("stele_interacted"):
			world_node.stele_interacted.connect(_on_stele_interacted)
	if hud_node == null or not is_instance_valid(hud_node):
		hud_node = HUD_SCENE.instantiate() as CanvasLayer
		add_child(hud_node)
		if hud_node.has_signal("leave_world_requested"):
			hud_node.leave_world_requested.connect(_on_leave_world_requested)

	if hud_node.has_method("bind_world_stage"):
		hud_node.bind_world_stage(world_node)
	if world_node.has_method("load_zone"):
		world_node.load_zone(zone_id, players_in_zone, enemies_in_zone)
	if hud_node.has_method("set_zone_info"):
		hud_node.set_zone_info(zone_id)


func _on_stele_interacted() -> void:
	if hud_node != null and is_instance_valid(hud_node) and hud_node.has_method("open_memory_modal"):
		hud_node.open_memory_modal(2)


func _on_leave_world_requested() -> void:
	_stop_reconnecting()
	NetworkManager.stop_network(true)
	_show_lobby("Đã rời khỏi thế giới và quay lại Sảnh Đấu Giả.")


func _on_disconnected(reason: String) -> void:
	if not NetworkManager.intentional_disconnect and not NetworkManager.is_running_server and world_node != null and is_instance_valid(world_node) and NetworkManager.last_connect_host != "" and not NetworkManager.last_auth_payload.is_empty():
		_reconnect_attempt = 0
		_schedule_next_reconnect_or_abort(reason)
		return
	NetworkManager.stop_network(true)
	_show_lobby(reason)


func _on_connection_failed(reason: String) -> void:
	if _is_reconnecting:
		_schedule_next_reconnect_or_abort(reason)


func _on_auth_failed(reason: String) -> void:
	_stop_reconnecting()
	NetworkManager.stop_network(true)
	_show_lobby(reason)
