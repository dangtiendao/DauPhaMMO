extends Node2D
## Trình hiển thị Khu Vực MMO Thế Giới Mở (Client View):
## - Dựng nền gạch, bóng đổ 2.5D, vật thể môi trường, bảng hiệu và Cổng Chuyển Vùng từ MmoDatabase.
## - Quản lý đồng thời nhiều NetworkPlayer (Local + Remote) theo các sự kiện từ NetworkManager.

const NET_PLAYER_SCENE: PackedScene = preload("res://scenes/entities/network_player.tscn")
const TEX_LIGHT_RADIAL: Texture2D = preload("res://assets/sprites/vfx/light_radial_128.png")

var current_zone_id: String = ""
var map_size: Vector2 = Vector2(2560.0, 1600.0)
var map_rect: Rect2 = Rect2(64.0, 64.0, 2432.0, 1472.0)

var sub_zone_specs: Array = []
var portal_specs: Array = []
var player_nodes: Dictionary = {}   # peer_id -> NetworkPlayer
var _anim_time: float = 0.0

@onready var backdrop_root: Node2D = $MapBackdrop
@onready var entities_root: Node2D = $Entities
@onready var overlay_root: Node2D = $MapOverlay


func _ready() -> void:
	NetworkManager.player_entered_zone.connect(_on_player_entered_zone)
	NetworkManager.player_left_zone.connect(_on_player_left_zone)
	NetworkManager.zone_snapshot_received.connect(_on_zone_snapshot_received)
	NetworkManager.chat_received.connect(_on_chat_received)


func _process(delta: float) -> void:
	_anim_time += delta
	if not portal_specs.is_empty():
		queue_redraw()


func load_zone(zone_id: String, players_in_zone: Array) -> void:
	current_zone_id = zone_id
	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var sz: Array = zdef.get("size", [2560, 1600])
	map_size = Vector2(float(sz[0]), float(sz[1]))
	map_rect = Rect2(64.0, 64.0, map_size.x - 128.0, map_size.y - 128.0)

	_clear_scene_children()
	_build_ground(zdef)
	_build_ambient(zdef)
	_build_props(zdef)
	_build_signs(zdef)
	_build_portals(zdef)

	for p_dict in players_in_zone:
		if p_dict is Dictionary:
			_spawn_or_update_player(p_dict)
	queue_redraw()


func _clear_scene_children() -> void:
	for parent_nd in [backdrop_root, entities_root, overlay_root]:
		for ch in parent_nd.get_children():
			parent_nd.remove_child(ch)
			ch.queue_free()
	player_nodes.clear()
	sub_zone_specs.clear()
	portal_specs.clear()


func _build_ground(zdef: Dictionary) -> void:
	var bg_void := ColorRect.new()
	bg_void.color = Color("#080B10")
	bg_void.position = Vector2(-600, -600)
	bg_void.size = map_size + Vector2(1200, 1200)
	bg_void.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_root.add_child(bg_void)

	var base_tile: String = str(zdef.get("base_tile", "res://assets/sprites/tiles/courtyard_stone.png"))
	_add_tiled_rect(map_rect, base_tile)

	var subs: Array = zdef.get("sub_zones", zdef.get("zones", []))
	for s in subs:
		if not (s is Dictionary):
			continue
		var r_arr: Array = s.get("rect", [0, 0, 128, 128])
		if r_arr.size() < 4:
			continue
		var rc := Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		var tp: String = str(s.get("tile", ""))
		if tp != "":
			_add_tiled_rect(rc, tp)
		sub_zone_specs.append({
			"rect": rc,
			"border_hex": str(s.get("border_hex", "")),
			"arena_circle": bool(s.get("arena_circle", false))
		})


func _add_tiled_rect(rect_area: Rect2, tex_path: String) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tex: Texture2D = load(tex_path)
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.position = rect_area.position
	tr.size = rect_area.size
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	WorldVisualPolish.apply_surface_shader_if_matching(tr, tex_path)
	backdrop_root.add_child(tr)


func _build_ambient(zdef: Dictionary) -> void:
	var mod := CanvasModulate.new()
	mod.color = Color(str(zdef.get("ambient_hex", "#cbd6ea")))
	overlay_root.add_child(mod)


func _build_props(zdef: Dictionary) -> void:
	var prop_defs: Dictionary = {
		"gate": { "path": "res://assets/sprites/props/grand_hall_gate.png", "offset": Vector2(0, -96), "sx": 3.1, "sy": 1.4 },
		"stele": { "path": "res://assets/sprites/props/testing_stele.png", "offset": Vector2(0, -64), "sx": 1.35, "sy": 1.0, "light": Color("#FFD166") },
		"forge_cauldron": { "path": "res://assets/sprites/props/forge_cauldron.png", "offset": Vector2(0, -56), "sx": 1.5, "sy": 1.0, "light": Color("#FF9F1C") },
		"ancient_altar": { "path": "res://assets/sprites/props/ancient_altar.png", "offset": Vector2(0, -58), "sx": 1.6, "sy": 1.05, "light": Color("#70D6FF") },
		"soul_tower": { "path": "res://assets/sprites/props/soul_tower.png", "offset": Vector2(0, -70), "sx": 1.4, "sy": 1.0, "light": Color("#9D4EDD") },
		"lava_crystal": { "path": "res://assets/sprites/props/lava_crystal.png", "offset": Vector2(0, -54), "sx": 1.4, "sy": 1.0, "light": Color("#FF4D6D") },
		"pine": { "path": "res://assets/sprites/props/ancient_pine.png", "offset": Vector2(0, -82), "sx": 1.75, "sy": 1.15 },
		"bamboo": { "path": "res://assets/sprites/props/bamboo_cluster.png", "offset": Vector2(0, -64), "sx": 1.35, "sy": 0.95 },
		"boulder": { "path": "res://assets/sprites/props/mountain_boulder.png", "offset": Vector2(0, -54), "sx": 1.85, "sy": 1.15 },
		"lantern": { "path": "res://assets/sprites/props/stone_lantern.png", "offset": Vector2(0, -48), "sx": 0.95, "sy": 0.8, "light": Color("#FFA94D") }
	}
	var tex_cache: Dictionary = {}
	for pr in zdef.get("props", []):
		if not (pr is Dictionary):
			continue
		var ptype: String = str(pr.get("type", ""))
		if not prop_defs.has(ptype):
			continue
		var spec: Dictionary = prop_defs[ptype]
		var tp: String = str(spec["path"])
		if not tex_cache.has(tp) and ResourceLoader.exists(tp):
			tex_cache[tp] = load(tp)
		var tx: Texture2D = tex_cache.get(tp, null)
		if tx == null:
			continue
		var pos_arr: Array = pr.get("pos", [200, 200])
		var sp := Sprite2D.new()
		sp.texture = tx
		sp.position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
		sp.offset = spec["offset"] as Vector2
		entities_root.add_child(sp)
		WorldVisualPolish.attach_contact_shadow(sp, float(spec["sx"]), float(spec["sy"]), 2.0, 0.82)
		if spec.has("light"):
			var pl := PointLight2D.new()
			pl.texture = TEX_LIGHT_RADIAL
			pl.texture_scale = 3.0
			pl.energy = 1.10
			pl.color = spec["light"] as Color
			pl.position = (spec["offset"] as Vector2) * 0.85
			sp.add_child(pl)


func _build_signs(zdef: Dictionary) -> void:
	for s in zdef.get("signs", []):
		if not (s is Dictionary):
			continue
		var p_arr: Array = s.get("pos", [200, 200])
		var lbl := Label.new()
		lbl.position = Vector2(float(p_arr[0]), float(p_arr[1]))
		lbl.text = str(s.get("text", ""))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color(str(s.get("color", "#FFE599"))))
		lbl.add_theme_color_override("font_outline_color", Color("#0B090A"))
		lbl.add_theme_constant_override("outline_size", 4)
		overlay_root.add_child(lbl)


func _build_portals(zdef: Dictionary) -> void:
	for pt in zdef.get("portals", []):
		if not (pt is Dictionary):
			continue
		var p_arr: Array = pt.get("pos", [200, 200])
		var p_pos := Vector2(float(p_arr[0]), float(p_arr[1]))
		var col := Color(str(pt.get("color_hex", "#4CC9F0")))
		var rad: float = float(pt.get("radius", 74.0))
		portal_specs.append({
			"pos": p_pos,
			"radius": rad,
			"color": col,
			"label": str(pt.get("label", "Cổng Không Gian"))
		})
		var lbl := Label.new()
		lbl.text = "✦ %s ✦" % str(pt.get("label", "Cổng Không Gian"))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.custom_minimum_size = Vector2(260.0, 0.0)
		lbl.position = p_pos + Vector2(-130.0, -rad - 24.0)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", col)
		lbl.add_theme_color_override("font_outline_color", Color("#05060A"))
		lbl.add_theme_constant_override("outline_size", 4)
		overlay_root.add_child(lbl)


func _spawn_or_update_player(prof_dict: Dictionary) -> void:
	var pid: int = int(prof_dict.get("peer_id", 0))
	if pid <= 0:
		return
	if player_nodes.has(pid) and is_instance_valid(player_nodes[pid]):
		return
	var p_inst: Node2D = NET_PLAYER_SCENE.instantiate() as Node2D
	entities_root.add_child(p_inst)
	var is_local_player: bool = (pid == NetworkManager.local_peer_id)
	p_inst.setup_from_profile(prof_dict, is_local_player)
	if is_local_player:
		p_inst.set_camera_limits(int(map_size.x), int(map_size.y))
	player_nodes[pid] = p_inst


func _on_player_entered_zone(prof_dict: Dictionary) -> void:
	if str(prof_dict.get("zone_id", "")) != current_zone_id:
		return
	_spawn_or_update_player(prof_dict)


func _on_player_left_zone(left_peer_id: int) -> void:
	if player_nodes.has(left_peer_id):
		var nd: Node = player_nodes[left_peer_id]
		player_nodes.erase(left_peer_id)
		if is_instance_valid(nd):
			nd.queue_free()


func _on_zone_snapshot_received(zone_id: String, snapshots: Dictionary) -> void:
	if zone_id != current_zone_id:
		return
	for pid_v in snapshots.keys():
		var pid: int = int(pid_v)
		if player_nodes.has(pid) and is_instance_valid(player_nodes[pid]):
			player_nodes[pid].apply_server_snapshot(snapshots[pid_v] as Array)


func _on_chat_received(payload: Dictionary) -> void:
	var sender_id: int = int(payload.get("sender_id", 0))
	if sender_id <= 0:
		return
	if player_nodes.has(sender_id) and is_instance_valid(player_nodes[sender_id]):
		player_nodes[sender_id].show_chat_bubble(str(payload.get("text", "")))


func _draw() -> void:
	# Viền bản đồ và vòng đấu trường
	draw_rect(map_rect, Color(0.88, 0.72, 0.34, 0.35), false, 3.0)
	for s in sub_zone_specs:
		var rc: Rect2 = s["rect"] as Rect2
		var b_hex: String = str(s.get("border_hex", ""))
		if b_hex != "":
			draw_rect(rc, Color(b_hex), false, 2.5)
		if bool(s.get("arena_circle", false)):
			var c: Vector2 = rc.get_center()
			var r: float = minf(rc.size.x, rc.size.y) * 0.42
			draw_arc(c, r, 0.0, TAU, 48, Color(0.95, 0.78, 0.32, 0.45), 2.5)
			draw_arc(c, r * 0.62, 0.0, TAU, 36, Color(0.95, 0.78, 0.32, 0.25), 1.5)

	# Trận pháp Cổng Chuyển Vùng xoay động
	for pt in portal_specs:
		var pos: Vector2 = pt["pos"] as Vector2
		var rad: float = float(pt["radius"])
		var col: Color = pt["color"] as Color
		var pulse: float = 1.0 + sin(_anim_time * 3.2) * 0.08
		draw_circle(pos, rad * 0.72 * pulse, Color(col.r, col.g, col.b, 0.16))
		draw_arc(pos, rad * 0.88 * pulse, _anim_time * 1.6, _anim_time * 1.6 + TAU * 0.72, 32, Color(col.r, col.g, col.b, 0.85), 3.0)
		draw_arc(pos, rad * 0.56, -_anim_time * 2.2, -_anim_time * 2.2 + TAU * 0.65, 24, Color(1.0, 1.0, 1.0, 0.65), 2.0)
