extends Node
## Điểm khởi chạy thống nhất cho cả Dedicated Server (--server) lẫn Client GUI của DauPhaMMO.

const LOBBY_SCENE: PackedScene = preload("res://scenes/ui/lobby_screen.tscn")
const WORLD_SCENE: PackedScene = preload("res://scenes/world/mmo_zone_world.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/mmo_hud.tscn")

var lobby_node: Control = null
var world_node: Node2D = null
var hud_node: CanvasLayer = null


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())

	var run_as_server: bool = false
	var port: int = NetworkManager.DEFAULT_PORT
	var max_players: int = NetworkManager.DEFAULT_MAX_PLAYERS
	var db_dir: String = ""

	for a in args:
		if a == "--server" or a == "--dedicated-server":
			run_as_server = true
		elif a.begins_with("--port="):
			port = clampi(int(a.substr(7)), 1024, 65535)
		elif a.begins_with("--max-players="):
			max_players = clampi(int(a.substr(14)), 2, 256)
		elif a.begins_with("--db-dir="):
			db_dir = a.substr(9)

	if run_as_server:
		var err: Error = NetworkManager.start_dedicated_server(port, max_players, db_dir)
		if err != OK:
			get_tree().quit(1)
		return

	NetworkManager.zone_entered.connect(_on_zone_entered)
	NetworkManager.disconnected_from_server.connect(_on_disconnected)
	NetworkManager.auth_failed_err.connect(_on_auth_failed)
	_show_lobby("")


func _show_lobby(notice: String) -> void:
	_clear_gameplay_nodes()
	if lobby_node == null or not is_instance_valid(lobby_node):
		lobby_node = LOBBY_SCENE.instantiate() as Control
		add_child(lobby_node)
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

	if world_node.has_method("load_zone"):
		world_node.load_zone(zone_id, players_in_zone, enemies_in_zone)
	if hud_node.has_method("set_zone_info"):
		hud_node.set_zone_info(zone_id)


func _on_stele_interacted() -> void:
	if hud_node != null and is_instance_valid(hud_node) and hud_node.has_method("open_memory_modal"):
		hud_node.open_memory_modal(2)


func _on_leave_world_requested() -> void:
	NetworkManager.stop_network()
	_show_lobby("Đã rời khỏi thế giới và quay lại Sảnh Đấu Giả.")


func _on_disconnected(reason: String) -> void:
	NetworkManager.stop_network()
	_show_lobby(reason)


func _on_auth_failed(reason: String) -> void:
	NetworkManager.stop_network()
	_show_lobby(reason)
