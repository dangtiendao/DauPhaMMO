class_name MmoMobileControls
extends Control
## Bộ Điều Khiển Cảm Ứng Đa Điểm ARPG/MOBA (Android / Mobile Preview) cho DauPhaMMO (v2.6 Cross-Play):
## - Trái: Virtual Joystick đa chạm (chế độ Động hoặc Cố Định), tách biệt hoàn toàn với ngón tay phải.
## - Phải: Cụm Đánh Thường (nhấn giữ ra Combo 3 nhịp), 4 Đấu Kỹ Q/E/R/F (chạm tự khóa mục tiêu HOẶC kéo định hướng Skillshot + hủy),
##   Lướt Thân Pháp, Uống Nhanh Đan HP/Đấu Khí, Đổi Mục Tiêu [🎯] và nút Tương Tác NPC/Bia nổi động.
## - Tự động ẩn & trả trạng thái khi mở Modal/Hội Thoại/Chat; tôn trọng Safe Area (tai thỏ/bo góc).

const JOY_BASE_RADIUS: float = 70.0
const JOY_KNOB_RADIUS: float = 29.0
const JOY_DEADZONE: float = 0.12
const SKILL_DRAG_AIM_THRESHOLD: float = 22.0
const SKILL_DRAG_CANCEL_DIST: float = 118.0
const SKILL_KEYS: Array[String] = ["Q", "E", "R", "F", "X"]
const REGULAR_SKILL_KEYS: Array[String] = ["Q", "E", "R", "F"]

var _hud: Node = null
var _ui_scale: float = 1.0
var _safe_insets: Dictionary = { "left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0 }

# Trạng thái Virtual Joystick (trái)
var _joy_touch_id: int = -999
var _joy_default_center: Vector2 = Vector2(138.0, 560.0)
var _joy_center: Vector2 = Vector2(138.0, 560.0)
var _joy_knob_offset: Vector2 = Vector2.ZERO
var _joy_vector: Vector2 = Vector2.ZERO
var _joy_zone_rect: Rect2 = Rect2(0, 340, 380, 380)

# Trạng thái các nút chiến đấu bên phải (hỗ trợ đa chạm đồng thời)
# id -> { "center": Vector2, "radius": float, "kind": String, "slot": String, "label": String, "color": Color,
#         "icon": Texture2D, "cd_rem": float, "cd_tot": float, "sub": String, "locked": bool, "low_qi": bool }
var _buttons: Dictionary = {}
var _active_touches: Dictionary = {}   # touch_id -> { "btn_id": String, "start": Vector2, "cur": Vector2, "aim_dir": Vector2, "dragging_aim": bool, "cancelled": bool }
var _attack_touch_id: int = -999

# Nút tương tác NPC / Bia động
var _nearby_interact: Dictionary = {}  # { "kind": "npc"|"stele", "id": String, "label": String }
var _nearby_poll_accum: float = 0.0
var _combo_step_hint: int = 0
var _best_hp_pill_id: String = "pill_ngung_huyet_tan"
var _best_qi_pill_id: String = "pill_hoi_khi_dan"
var _cached_font: Font = null


func _ready() -> void:
	name = "MmoMobileControls"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25
	_cached_font = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/dptk_pixel_font.tres"):
		var f: Font = load("res://assets/fonts/dptk_pixel_font.tres") as Font
		if f != null:
			_cached_font = f
	_init_button_defs()
	MmoClientPrefs.add_listener(_on_prefs_changed)
	_recompute_layout()


func _exit_tree() -> void:
	MmoClientPrefs.remove_listener(_on_prefs_changed)
	reset_all_touches()


func bind_hud(hud_node: Node) -> void:
	_hud = hud_node


func _on_prefs_changed(changed_key: String) -> void:
	if changed_key in ["mobile_ui_scale", "mobile_joystick_mode"]:
		_recompute_layout()
		queue_redraw()


func _init_button_defs() -> void:
	_buttons = {
		"attack": {
			"center": Vector2.ZERO, "radius": 50.0, "kind": "attack", "slot": "LMB",
			"label": "ĐÁNH", "sub": "", "color": Color("#FF9F1C"),
			"icon": MmoUiStyle.get_tex("res://assets/sprites/icons/skill_unarmed.png"),
			"cd_rem": 0.0, "cd_tot": 1.0, "locked": false, "low_qi": false, "visible": true
		},
		"Q": {
			"center": Vector2.ZERO, "radius": 32.0, "kind": "skill", "slot": "Q",
			"label": "Q", "sub": "", "color": Color("#FF9F1C"),
			"icon": MmoUiStyle.get_skill_icon_tex("toai_thach_chuong"),
			"cd_rem": 0.0, "cd_tot": 4.0, "locked": false, "low_qi": false, "visible": true
		},
		"E": {
			"center": Vector2.ZERO, "radius": 32.0, "kind": "skill", "slot": "E",
			"label": "E", "sub": "", "color": Color("#4CC9F0"),
			"icon": MmoUiStyle.get_skill_icon_tex("bat_cuc_bang"),
			"cd_rem": 0.0, "cd_tot": 4.0, "locked": false, "low_qi": false, "visible": true
		},
		"R": {
			"center": Vector2.ZERO, "radius": 32.0, "kind": "skill", "slot": "R",
			"label": "R", "sub": "", "color": Color("#C77DFF"),
			"icon": MmoUiStyle.get_skill_icon_tex("tu_van_duc_kich"),
			"cd_rem": 0.0, "cd_tot": 4.0, "locked": false, "low_qi": false, "visible": true
		},
		"F": {
			"center": Vector2.ZERO, "radius": 36.0, "kind": "skill", "slot": "F",
			"label": "TUYỆT", "sub": "", "color": Color("#FF4D6D"),
			"icon": MmoUiStyle.get_skill_icon_tex("phat_no_hoa_lien"),
			"cd_rem": 0.0, "cd_tot": 6.0, "locked": false, "low_qi": false, "visible": true
		},
		"X": {
			"center": Vector2.ZERO, "radius": 30.0, "kind": "skill", "slot": "X",
			"label": "HỎA", "sub": "", "color": Color("#FF6B35"),
			"icon": MmoUiStyle.get_skill_icon_tex("fskill_pham_hoa"),
			"cd_rem": 0.0, "cd_tot": 7.5, "locked": false, "low_qi": false, "visible": true
		},
		"dash": {
			"center": Vector2.ZERO, "radius": 30.0, "kind": "dash", "slot": "SPC",
			"label": "LƯỚT", "sub": "", "color": Color("#72EFDD"),
			"icon": MmoUiStyle.get_tex("res://assets/sprites/icons/skill_dash.png"),
			"cd_rem": 0.0, "cd_tot": 0.85, "locked": false, "low_qi": false, "visible": true
		},
		"pill_hp": {
			"center": Vector2.ZERO, "radius": 25.0, "kind": "pill_hp", "slot": "1",
			"label": "HP", "sub": "x0", "color": Color("#EF476F"),
			"icon": MmoUiStyle.get_tex("res://assets/sprites/icons/pill_hp_red.png"),
			"cd_rem": 0.0, "cd_tot": 1.0, "locked": false, "low_qi": false, "visible": true
		},
		"pill_qi": {
			"center": Vector2.ZERO, "radius": 25.0, "kind": "pill_qi", "slot": "2",
			"label": "KHÍ", "sub": "x0", "color": Color("#4CC9F0"),
			"icon": MmoUiStyle.get_tex("res://assets/sprites/icons/pill_qi_blue.png"),
			"cd_rem": 0.0, "cd_tot": 1.0, "locked": false, "low_qi": false, "visible": true
		},
		"target": {
			"center": Vector2.ZERO, "radius": 24.0, "kind": "target", "slot": "TGT",
			"label": "🎯", "sub": "MỤC", "color": Color("#FFD166"),
			"icon": null,
			"cd_rem": 0.0, "cd_tot": 1.0, "locked": false, "low_qi": false, "visible": true
		},
		"interact": {
			"center": Vector2.ZERO, "radius": 32.0, "kind": "interact", "slot": "V",
			"label": "💬", "sub": "NÓI", "color": Color("#80ED99"),
			"icon": null,
			"cd_rem": 0.0, "cd_tot": 1.0, "locked": false, "low_qi": false, "visible": false
		}
	}


func recompute_layout() -> void:
	_recompute_layout()


func _recompute_layout() -> void:
	var vp: Viewport = get_viewport()
	var vp_sz: Vector2 = vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	_ui_scale = MmoPlatform.get_mobile_ui_scale()
	_safe_insets = MmoPlatform.get_safe_area_insets(vp)
	var sl: float = float(_safe_insets.get("left", 0.0))
	var sr: float = float(_safe_insets.get("right", 0.0))
	var sb: float = float(_safe_insets.get("bottom", 0.0))

	# 1. Vùng Virtual Joystick góc Trái Dưới (rộng thoáng cho ngón cái trái)
	var joy_r: float = JOY_BASE_RADIUS * _ui_scale
	_joy_default_center = Vector2(sl + 118.0 * _ui_scale, vp_sz.y - sb - 110.0 * _ui_scale)
	if _joy_touch_id == -999:
		_joy_center = _joy_default_center
	_joy_zone_rect = Rect2(
		sl,
		maxf(190.0, vp_sz.y - sb - 285.0 * _ui_scale),
		minf(vp_sz.x * 0.34, 320.0 * _ui_scale + joy_r),
		285.0 * _ui_scale
	)

	# 2. Cụm chiến đấu MOBA/ARPG chuẩn công thái học ngón cái phải:
	# - Tâm: Đánh Thường to (r=50) sát góc phải dưới làm trụ xoay ngón cái
	# - Vòng cung chính (arc_r=148): 4 Đấu Kỹ Q/E/R (r=32) & Tuyệt Kỹ F (r=36) giãn đều khe hở >= 21px
	# - Lướt Thân Pháp (r=30): ngay ngang trái nút Q, quẹt né đòn tức thì
	# - Đổi Mục Tiêu (🎯) & 2 Bình Đan (HP / KHÍ): ôm gọn vòng ngoài trên-trái, không lấn vào giữa-dưới
	# - Tương Tác NPC/Bia nổi ngay đỉnh trên vòng cung (nửa phải trên đã trống vì Nhiệm Vụ chuyển sang trái!)
	var s: float = _ui_scale
	var atk_c := Vector2(vp_sz.x - sr - 96.0 * s, vp_sz.y - sb - 88.0 * s)
	_set_btn_geom("attack", atk_c, 50.0 * s)

	var arc_r: float = 148.0 * s
	var angles_deg: Dictionary = {
		"Q": 180.0,   # Ngang trái nút Đánh
		"E": 146.0,   # Chéo 34° lên trái
		"R": 112.0,   # Hướng 11 giờ
		"F": 77.0     # Tuyệt Kỹ hướng 12h30 (cách mép phải ~27px, cực vừa tầm đầu ngón cái)
	}
	for sk in REGULAR_SKILL_KEYS:
		var rad: float = deg_to_rad(float(angles_deg[sk]))
		var pos: Vector2 = atk_c + Vector2(cos(rad), -sin(rad)) * arc_r
		_set_btn_geom(sk, pos, (36.0 if sk == "F" else 32.0) * s)

	_set_btn_geom("X", atk_c + Vector2(-38.0 * s, -218.0 * s), 30.0 * s)
	_set_btn_geom("dash", atk_c + Vector2(-230.0 * s, 4.0 * s), 30.0 * s)
	_set_btn_geom("target", atk_c + Vector2(-206.0 * s, -74.0 * s), 24.0 * s)
	_set_btn_geom("pill_hp", atk_c + Vector2(-176.0 * s, -144.0 * s), 25.0 * s)
	_set_btn_geom("pill_qi", atk_c + Vector2(-112.0 * s, -196.0 * s), 25.0 * s)
	_set_btn_geom("interact", atk_c + Vector2(38.0 * s, -228.0 * s), 30.0 * s)


func _set_btn_geom(btn_id: String, center: Vector2, radius: float) -> void:
	if _buttons.has(btn_id):
		var d: Dictionary = _buttons[btn_id] as Dictionary
		d["center"] = center
		d["radius"] = radius


func sync_from_profile(prof_dict: Dictionary) -> void:
	if prof_dict.is_empty():
		return
	var slots_raw: Variant = prof_dict.get("skill_slots", prof_dict.get("equipped_skill_slots", PlayerProfile.DEFAULT_SKILL_SLOTS))
	var slots: Array = slots_raw as Array if slots_raw is Array else PlayerProfile.DEFAULT_SKILL_SLOTS
	var unlocked_raw: Variant = prof_dict.get("unlocked_skills", [])
	var unlocked: Array = unlocked_raw as Array if unlocked_raw is Array else []
	var sm_raw: Variant = prof_dict.get("skill_mastery", {})
	var skill_mastery: Dictionary = sm_raw as Dictionary if sm_raw is Dictionary else {}
	var cur_qi: float = float(prof_dict.get("qi", 100.0))

	var eq_raw: Variant = prof_dict.get("equipped_gear", {})
	var eq: Dictionary = eq_raw as Dictionary if eq_raw is Dictionary else {}
	var wpn_inst: Dictionary = eq.get("weapon", {}) as Dictionary
	if not wpn_inst.is_empty():
		(_buttons["attack"] as Dictionary)["icon"] = MmoUiStyle.get_equipment_icon_tex(str(wpn_inst.get("template_id", "")), "weapon")
	else:
		(_buttons["attack"] as Dictionary)["icon"] = MmoUiStyle.get_tex("res://assets/sprites/icons/skill_unarmed.png")

	for i in range(REGULAR_SKILL_KEYS.size()):
		var sk: String = REGULAR_SKILL_KEYS[i]
		var sid: String = str(slots[i]) if i < slots.size() else ""
		var sdef: Dictionary = MmoDatabase.get_skill_def(sid)
		var sk_lv: int = 1
		if sid != "" and skill_mastery.has(sid) and skill_mastery[sid] is Dictionary:
			sk_lv = clampi(int((skill_mastery[sid] as Dictionary).get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
		var eff_sdef: Dictionary = SkillProgression.get_effective_skill_stats(sdef, sk_lv) if not sdef.is_empty() else {}
		var is_locked: bool = (sid == "") or (not unlocked.has(sid))
		var qi_cost: float = float(eff_sdef.get("qi_cost", sdef.get("qi_cost", 0.0)))
		var bd: Dictionary = _buttons[sk] as Dictionary
		bd["icon"] = MmoUiStyle.get_skill_icon_tex(sid) if sid != "" else null
		bd["locked"] = is_locked
		bd["low_qi"] = (not is_locked) and (cur_qi < qi_cost)
		bd["lv"] = 0 if is_locked else sk_lv
		bd["sub"] = ("%d" % int(round(qi_cost))) if (not is_locked and qi_cost > 0.0) else ("KHÓA" if is_locked else "")

	var active_fid: String = str(prof_dict.get("active_flame_id", "pham_hoa"))
	if active_fid == "":
		active_fid = "pham_hoa"
	var fdef_m: Dictionary = MmoDatabase.get_flame_def(active_fid)
	var fsk_m: Dictionary = MmoDatabase.get_flame_skill_def(active_fid)
	if not fsk_m.is_empty() and _buttons.has("X"):
		var fsk_id_m: String = str(fsk_m.get("id", "fskill_%s" % active_fid))
		var f_lv_m: int = 1
		if skill_mastery.has(fsk_id_m) and skill_mastery[fsk_id_m] is Dictionary:
			f_lv_m = clampi(int((skill_mastery[fsk_id_m] as Dictionary).get("level", 1)), 1, SkillProgression.MAX_SKILL_LEVEL)
		var f_eff_m: Dictionary = SkillProgression.get_effective_skill_stats(fsk_m, f_lv_m)
		var f_qi_m: float = float(f_eff_m.get("qi_cost", fsk_m.get("qi_cost", 12.0)))
		var bd_x: Dictionary = _buttons["X"] as Dictionary
		bd_x["icon"] = MmoUiStyle.get_skill_icon_tex(fsk_id_m)
		bd_x["color"] = Color(str(fdef_m.get("mid_hex", "#FF6B35")))
		bd_x["locked"] = false
		bd_x["low_qi"] = (cur_qi < f_qi_m)
		bd_x["lv"] = f_lv_m
		bd_x["sub"] = "%d" % int(round(f_qi_m)) if f_qi_m > 0.0 else "HỎA"

	var inv_raw: Variant = prof_dict.get("inventory", {})
	var inv: Dictionary = inv_raw as Dictionary if inv_raw is Dictionary else {}
	var best_hp: String = MmoUiStyle.find_best_owned_pill(inv, "consumable_hp", "pill_ngung_huyet_tan")
	var best_qi: String = MmoUiStyle.find_best_owned_pill(inv, "consumable_qi", "pill_hoi_khi_dan")
	_best_hp_pill_id = best_hp if best_hp != "" else "pill_ngung_huyet_tan"
	_best_qi_pill_id = best_qi if best_qi != "" else "pill_hoi_khi_dan"
	var hp_cnt: int = int(inv.get(_best_hp_pill_id, 0))
	var qi_cnt: int = int(inv.get(_best_qi_pill_id, 0))
	(_buttons["pill_hp"] as Dictionary)["sub"] = "x%d" % hp_cnt
	(_buttons["pill_hp"] as Dictionary)["icon"] = MmoUiStyle.get_item_icon_tex(_best_hp_pill_id)
	(_buttons["pill_qi"] as Dictionary)["sub"] = "x%d" % qi_cnt
	(_buttons["pill_qi"] as Dictionary)["icon"] = MmoUiStyle.get_item_icon_tex(_best_qi_pill_id)
	queue_redraw()


func sync_cooldowns(cds: Dictionary, cd_totals: Dictionary, combo_step: int = 0) -> void:
	_combo_step_hint = combo_step
	for sk in SKILL_KEYS:
		var bd: Dictionary = _buttons[sk] as Dictionary
		bd["cd_rem"] = maxf(0.0, float(cds.get(sk, 0.0)))
		bd["cd_tot"] = maxf(0.1, float(cd_totals.get(sk, 4.0)))
	var dash_d: Dictionary = _buttons["dash"] as Dictionary
	dash_d["cd_rem"] = maxf(0.0, float(cds.get("SPC", 0.0)))
	dash_d["cd_tot"] = maxf(0.1, float(cd_totals.get("SPC", NetworkManager.PLAYER_DASH_COOLDOWN)))
	(_buttons["attack"] as Dictionary)["sub"] = ("C%d" % combo_step) if combo_step > 0 else ""


func get_joystick_vector() -> Vector2:
	return _joy_vector


func is_touch_in_control_zone(screen_pos: Vector2) -> bool:
	if not visible:
		return false
	if _find_button_at(screen_pos) != "":
		return true
	if _joy_touch_id != -999 and screen_pos.distance_to(_joy_center) <= (JOY_BASE_RADIUS * _ui_scale * 1.45):
		return true
	return false


func reset_all_touches() -> void:
	_joy_touch_id = -999
	_joy_knob_offset = Vector2.ZERO
	_joy_vector = Vector2.ZERO
	_joy_center = _joy_default_center
	_attack_touch_id = -999
	_active_touches.clear()
	var local_pl: Node = _get_local_player()
	if local_pl != null:
		if local_pl.has_method("set_virtual_move_input"):
			local_pl.call("set_virtual_move_input", Vector2.ZERO)
		if local_pl.has_method("set_virtual_attack_held"):
			local_pl.call("set_virtual_attack_held", false)
		if local_pl.has_method("set_mobile_aim_preview"):
			local_pl.call("set_mobile_aim_preview", false, "", Vector2.ZERO)
	queue_redraw()


func _get_local_player() -> Node:
	if not is_inside_tree():
		return null
	var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage != null and stage.has_method("get_local_player_node"):
		return stage.call("get_local_player_node") as Node
	if stage != null:
		var pnodes: Variant = stage.get("player_nodes")
		if pnodes is Dictionary and (pnodes as Dictionary).has(NetworkManager.local_peer_id):
			return (pnodes as Dictionary)[NetworkManager.local_peer_id] as Node
	return null


func _is_blocked_by_ui() -> bool:
	if _hud != null and _hud.has_method("is_blocking_world_input"):
		return bool(_hud.call("is_blocking_world_input"))
	return false


func _find_button_at(pos: Vector2) -> String:
	var best_id: String = ""
	var best_d2: float = INF
	for bid in _buttons.keys():
		var bd: Dictionary = _buttons[bid] as Dictionary
		if not bool(bd.get("visible", true)):
			continue
		var c: Vector2 = bd["center"] as Vector2
		var r: float = float(bd["radius"]) + 8.0
		var d2: float = pos.distance_squared_to(c)
		if d2 <= r * r and d2 < best_d2:
			best_d2 = d2
			best_id = str(bid)
	return best_id


func _process(delta: float) -> void:
	if not MmoPlatform.is_mobile():
		visible = false
		return

	var blocked: bool = _is_blocked_by_ui()
	visible = not blocked
	if blocked:
		if _joy_touch_id != -999 or _attack_touch_id != -999 or not _active_touches.is_empty():
			reset_all_touches()
		return

	_recompute_layout()

	# Đồng bộ nút tương tác NPC/Bia gần nhất (mỗi 0.15s)
	_nearby_poll_accum += delta
	if _nearby_poll_accum >= 0.15:
		_nearby_poll_accum = 0.0
		_poll_nearby_interactable()

	# Đẩy vector joystick đều đặn sang NetworkPlayer
	var local_pl: Node = _get_local_player()
	if local_pl != null and local_pl.has_method("set_virtual_move_input"):
		local_pl.call("set_virtual_move_input", _joy_vector)

	queue_redraw()


func _poll_nearby_interactable() -> void:
	_nearby_interact = {}
	if is_inside_tree():
		var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
		if stage != null and stage.has_method("get_nearby_interactable"):
			var res: Variant = stage.call("get_nearby_interactable")
			if res is Dictionary:
				_nearby_interact = res as Dictionary
	var ib: Dictionary = _buttons["interact"] as Dictionary
	var has_it: bool = not _nearby_interact.is_empty()
	ib["visible"] = has_it
	if has_it:
		var k: String = str(_nearby_interact.get("kind", "npc"))
		ib["label"] = "🔮" if k == "stele" else "💬"
		ib["sub"] = str(_nearby_interact.get("short_label", "TƯƠNG TÁC"))


func _input(event: InputEvent) -> void:
	if not visible or not MmoPlatform.is_mobile():
		return

	# 1. Đa chạm thật trên thiết bị cảm ứng Android / iOS
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _handle_pointer_down(st.index, st.position):
				get_viewport().set_input_as_handled()
		else:
			if _handle_pointer_up(st.index, st.position):
				get_viewport().set_input_as_handled()
		return
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _handle_pointer_move(sd.index, sd.position):
			get_viewport().set_input_as_handled()
		return

	# 2. Hỗ trợ chuột đơn khi bật --mobile-ui Preview trên PC Windows (không chạy trên thiết bị touch thật)
	if not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if _handle_pointer_down(-1, mb.position):
						get_viewport().set_input_as_handled()
				else:
					if _handle_pointer_up(-1, mb.position):
						get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			if _joy_touch_id == -1 or _active_touches.has(-1):
				if _handle_pointer_move(-1, mm.position):
					get_viewport().set_input_as_handled()


func _handle_pointer_down(tid: int, pos: Vector2) -> bool:
	# Ưu tiên cụm nút hành động bên phải trước
	var hit_btn: String = _find_button_at(pos)
	if hit_btn != "":
		var bd: Dictionary = _buttons[hit_btn] as Dictionary
		var kind: String = str(bd.get("kind", ""))
		_active_touches[tid] = {
			"btn_id": hit_btn,
			"start": pos,
			"cur": pos,
			"aim_dir": Vector2.ZERO,
			"dragging_aim": false,
			"cancelled": false
		}
		if kind == "attack":
			_attack_touch_id = tid
			var local_pl: Node = _get_local_player()
			if local_pl != null and local_pl.has_method("set_virtual_attack_held"):
				local_pl.call("set_virtual_attack_held", true)
			else:
				_fire_basic_attack_fallback()
		elif kind == "dash":
			_trigger_dash()
		elif kind == "pill_hp":
			NetworkManager.request_use_item(_best_hp_pill_id)
			MmoUiStyle.play_ui_sfx("ui_click", 0.05)
		elif kind == "pill_qi":
			NetworkManager.request_use_item(_best_qi_pill_id)
			MmoUiStyle.play_ui_sfx("ui_click", 0.05)
		elif kind == "target":
			_cycle_target()
		elif kind == "interact":
			_trigger_interact()
		queue_redraw()
		return true

	# Kiểm tra vùng Virtual Joystick bên trái (không chạm lên nút UI khác)
	if _joy_touch_id == -999 and _joy_zone_rect.has_point(pos):
		var vp: Viewport = get_viewport()
		var hovered: Control = vp.gui_get_hovered_control() if vp != null else null
		if hovered != null and (hovered is BaseButton or hovered is LineEdit or hovered is ScrollContainer or hovered is OptionButton):
			return false
		_joy_touch_id = tid
		if MmoPlatform.get_mobile_joystick_mode() == "dynamic":
			var jr: float = JOY_BASE_RADIUS * _ui_scale
			_joy_center = Vector2(
				clampf(pos.x, _joy_zone_rect.position.x + jr * 0.7, _joy_zone_rect.end.x - jr * 0.7),
				clampf(pos.y, _joy_zone_rect.position.y + jr * 0.7, _joy_zone_rect.end.y - jr * 0.7)
			)
		else:
			_joy_center = _joy_default_center
		_update_joystick_from_pos(pos)
		queue_redraw()
		return true

	return false


func _handle_pointer_move(tid: int, pos: Vector2) -> bool:
	if tid == _joy_touch_id:
		_update_joystick_from_pos(pos)
		queue_redraw()
		return true

	if _active_touches.has(tid):
		var td: Dictionary = _active_touches[tid] as Dictionary
		td["cur"] = pos
		var bid: String = str(td.get("btn_id", ""))
		var bd: Dictionary = _buttons.get(bid, {}) as Dictionary
		if str(bd.get("kind", "")) == "skill" and not bool(bd.get("locked", false)):
			var start_p: Vector2 = td["start"] as Vector2
			var delta_v: Vector2 = pos - start_p
			var dist: float = delta_v.length()
			if dist >= SKILL_DRAG_AIM_THRESHOLD * _ui_scale:
				td["dragging_aim"] = true
				td["aim_dir"] = delta_v / dist
				td["cancelled"] = dist >= SKILL_DRAG_CANCEL_DIST * _ui_scale
				var local_pl: Node = _get_local_player()
				if local_pl != null and local_pl.has_method("set_mobile_aim_preview"):
					local_pl.call("set_mobile_aim_preview", not bool(td["cancelled"]), str(bd["slot"]), td["aim_dir"])
			else:
				td["dragging_aim"] = false
				td["cancelled"] = false
				var local_pl2: Node = _get_local_player()
				if local_pl2 != null and local_pl2.has_method("set_mobile_aim_preview"):
					local_pl2.call("set_mobile_aim_preview", false, "", Vector2.ZERO)
		queue_redraw()
		return true

	return false


func _handle_pointer_up(tid: int, _pos: Vector2) -> bool:
	if tid == _joy_touch_id:
		_joy_touch_id = -999
		_joy_knob_offset = Vector2.ZERO
		_joy_vector = Vector2.ZERO
		_joy_center = _joy_default_center
		var local_pl: Node = _get_local_player()
		if local_pl != null and local_pl.has_method("set_virtual_move_input"):
			local_pl.call("set_virtual_move_input", Vector2.ZERO)
		queue_redraw()
		return true

	if _active_touches.has(tid):
		var td: Dictionary = _active_touches[tid] as Dictionary
		_active_touches.erase(tid)
		var bid: String = str(td.get("btn_id", ""))
		var bd: Dictionary = _buttons.get(bid, {}) as Dictionary
		var kind: String = str(bd.get("kind", ""))

		if tid == _attack_touch_id or kind == "attack":
			if tid == _attack_touch_id:
				_attack_touch_id = -999
			var local_pl2: Node = _get_local_player()
			if local_pl2 != null and local_pl2.has_method("set_virtual_attack_held"):
				local_pl2.call("set_virtual_attack_held", false)
		elif kind == "skill":
			var local_pl3: Node = _get_local_player()
			if local_pl3 != null and local_pl3.has_method("set_mobile_aim_preview"):
				local_pl3.call("set_mobile_aim_preview", false, "", Vector2.ZERO)
			if not bool(td.get("cancelled", false)) and not bool(bd.get("locked", false)):
				var slot_k: String = str(bd.get("slot", "Q"))
				var aim_override: Vector2 = td["aim_dir"] as Vector2 if bool(td.get("dragging_aim", false)) else Vector2.ZERO
				_trigger_skill(slot_k, aim_override)
		queue_redraw()
		return true

	return false


func _update_joystick_from_pos(pos: Vector2) -> void:
	var max_r: float = JOY_BASE_RADIUS * _ui_scale
	var diff: Vector2 = pos - _joy_center
	var dist: float = diff.length()
	if dist > max_r and dist > 0.001:
		diff = diff * (max_r / dist)
		dist = max_r
	_joy_knob_offset = diff
	var norm_mag: float = dist / maxf(1.0, max_r)
	if norm_mag < JOY_DEADZONE:
		_joy_vector = Vector2.ZERO
	else:
		var scaled_mag: float = clampf((norm_mag - JOY_DEADZONE) / (1.0 - JOY_DEADZONE), 0.0, 1.0)
		_joy_vector = (diff / maxf(0.001, dist)) * scaled_mag


func _fire_basic_attack_fallback() -> void:
	var aim: Vector2 = _get_smart_aim_dir()
	NetworkManager.submit_basic_attack(aim)


func _get_smart_aim_dir() -> Vector2:
	var local_pl: Node = _get_local_player()
	if local_pl != null and local_pl.has_method("get_aim_direction_for_hud"):
		var d: Variant = local_pl.call("get_aim_direction_for_hud")
		if d is Vector2 and (d as Vector2).length_squared() > 0.001:
			return (d as Vector2).normalized()
	if _joy_vector.length() > 0.1:
		return _joy_vector.normalized()
	return Vector2.RIGHT


func _trigger_skill(slot_key: String, aim_override: Vector2) -> void:
	var aim: Vector2 = aim_override.normalized() if aim_override.length_squared() > 0.01 else _get_smart_aim_dir()
	var local_pl: Node = _get_local_player()
	if local_pl != null and local_pl.has_method("trigger_virtual_skill"):
		local_pl.call("trigger_virtual_skill", slot_key, aim)
	elif slot_key == "X":
		NetworkManager.submit_flame_skill_cast(aim)
	else:
		NetworkManager.submit_skill_cast(slot_key, aim)
	if _hud != null and _hud.has_method("_mark_onboarding_step"):
		_hud.call("_mark_onboarding_step", 2)


func _trigger_dash() -> void:
	var dir: Vector2 = _joy_vector.normalized() if _joy_vector.length() > 0.1 else _get_smart_aim_dir()
	var local_pl: Node = _get_local_player()
	if local_pl != null and local_pl.has_method("trigger_virtual_dash"):
		local_pl.call("trigger_virtual_dash", dir)
	else:
		NetworkManager.submit_local_input(dir, true)
	if _hud != null and _hud.has_method("_mark_onboarding_step"):
		_hud.call("_mark_onboarding_step", 0)


func _cycle_target() -> void:
	if not is_inside_tree():
		return
	var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
	if stage != null and stage.has_method("cycle_nearest_enemy_target"):
		var ok: bool = bool(stage.call("cycle_nearest_enemy_target"))
		if ok:
			MmoUiStyle.play_ui_sfx("ui_click", 0.06)


func _trigger_interact() -> void:
	if _nearby_interact.is_empty():
		return
	var kind: String = str(_nearby_interact.get("kind", ""))
	MmoUiStyle.play_ui_sfx("ui_click", 0.04)
	if kind == "npc":
		var nid: String = str(_nearby_interact.get("id", ""))
		if nid != "":
			NetworkManager.request_interact_npc(nid)
	elif kind == "stele" and is_inside_tree():
		var stage: Node = get_tree().get_first_node_in_group("mmo_world_stage")
		if stage != null and stage.has_method("trigger_stele_interact"):
			stage.call("trigger_stele_interact")


func _draw() -> void:
	if not visible:
		return

	# 1. Vẽ Virtual Joystick trái (Ngọc bích – Kim sa)
	var jr: float = JOY_BASE_RADIUS * _ui_scale
	var kr: float = JOY_KNOB_RADIUS * _ui_scale
	var joy_active: bool = (_joy_touch_id != -999)
	var base_a: float = 0.56 if joy_active else 0.30
	draw_circle(_joy_center, jr, Color(0.04, 0.09, 0.14, base_a))
	draw_arc(_joy_center, jr, 0.0, TAU, 36, Color(0.32, 0.78, 0.68, 0.85 if joy_active else 0.42), 2.5, true)
	draw_arc(_joy_center, jr * 0.55, 0.0, TAU, 24, Color(1.0, 0.82, 0.40, 0.25 if joy_active else 0.12), 1.2, true)
	var knob_pos: Vector2 = _joy_center + _joy_knob_offset
	draw_circle(knob_pos, kr + 3.0, Color(0.32, 0.82, 0.68, 0.28 if joy_active else 0.14))
	draw_circle(knob_pos, kr, Color(0.10, 0.22, 0.28, 0.88 if joy_active else 0.58))
	draw_arc(knob_pos, kr, 0.0, TAU, 28, Color("#FFD166") if joy_active else Color(0.82, 0.72, 0.45, 0.65), 2.2, true)

	# 2. Vẽ cụm nút chiến đấu bên phải
	for bid in _buttons.keys():
		var bd: Dictionary = _buttons[bid] as Dictionary
		if not bool(bd.get("visible", true)):
			continue
		var c: Vector2 = bd["center"] as Vector2
		var r: float = float(bd["radius"])
		var accent: Color = bd["color"] as Color
		var is_locked: bool = bool(bd.get("locked", false))
		var sk_lv: int = int(bd.get("lv", 0))
		if sk_lv >= 5 and not is_locked:
			accent = SkillProgression.get_tier_border_color(sk_lv)
		var low_qi: bool = bool(bd.get("low_qi", false))
		var cd_rem: float = float(bd.get("cd_rem", 0.0))
		var cd_tot: float = maxf(0.1, float(bd.get("cd_tot", 1.0)))

		var is_pressed: bool = false
		var drag_aim_dir: Vector2 = Vector2.ZERO
		var drag_cancelled: bool = false
		for td_v in _active_touches.values():
			var td: Dictionary = td_v as Dictionary
			if str(td.get("btn_id", "")) == str(bid):
				is_pressed = true
				if bool(td.get("dragging_aim", false)):
					drag_aim_dir = td["aim_dir"] as Vector2
					drag_cancelled = bool(td.get("cancelled", false))
				break

		var bg_col: Color = Color(0.04, 0.07, 0.12, 0.86) if not is_locked else Color(0.08, 0.09, 0.12, 0.55)
		if is_pressed:
			bg_col = bg_col.lightened(0.18)
		var ring_col: Color = Color("#6C757D") if is_locked else (Color("#FF4D6D") if drag_cancelled else (Color("#FFFFFF") if is_pressed else accent))
		# Đổ bóng mềm & hào quang nhẹ cho nút Đánh Thường / Tuyệt Kỹ F
		draw_circle(c + Vector2(0.0, 3.0), r + 2.0, Color(0.0, 0.0, 0.0, 0.36))
		if (bid == "attack" or bid == "F") and not is_locked:
			draw_circle(c, r + 5.0 * _ui_scale, Color(accent.r, accent.g, accent.b, 0.16 if not is_pressed else 0.32))
		draw_circle(c, r, bg_col)
		draw_arc(c, r - 2.8, 0.0, TAU, 32, Color(1.0, 0.94, 0.76, 0.18), 1.2, true)
		draw_arc(c, r, 0.0, TAU, 36, ring_col, 3.2 if (bid == "attack" or bid == "F") else 2.4, true)

		var tex: Texture2D = bd.get("icon", null) as Texture2D
		if tex != null:
			var icon_sz: float = r * 1.18
			var icon_rect := Rect2(c - Vector2(icon_sz * 0.5, icon_sz * 0.5), Vector2(icon_sz, icon_sz))
			var mod_c: Color = Color(0.4, 0.42, 0.48, 0.5) if is_locked else (Color(0.55, 0.65, 0.85, 0.85) if low_qi else Color.WHITE)
			draw_texture_rect(tex, icon_rect, false, mod_c)
		elif _cached_font != null:
			var lbl_s: String = str(bd.get("label", ""))
			var fs_i: int = int(round(17.0 * _ui_scale))
			var t_sz: Vector2 = _cached_font.get_string_size(lbl_s, HORIZONTAL_ALIGNMENT_CENTER, -1, fs_i)
			draw_string(_cached_font, c + Vector2(-t_sz.x * 0.5, t_sz.y * 0.25), lbl_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_i, Color("#FFE599"))

		# Vòng quét hồi chiêu
		if cd_rem > 0.05:
			var ratio: float = clampf(cd_rem / cd_tot, 0.0, 1.0)
			draw_circle(c, r - 2.0, Color(0.02, 0.03, 0.07, 0.72))
			draw_arc(c, r - 2.5, -PI * 0.5, -PI * 0.5 + TAU * ratio, 32, Color("#72EFDD"), 3.2, true)
			if _cached_font != null:
				var cd_s: String = "%.1f" % cd_rem if cd_rem < 10.0 else "%d" % int(ceil(cd_rem))
				var cfs: int = int(round(15.0 * _ui_scale))
				var csz: Vector2 = _cached_font.get_string_size(cd_s, HORIZONTAL_ALIGNMENT_CENTER, -1, cfs)
				draw_string(_cached_font, c + Vector2(-csz.x * 0.5, csz.y * 0.28), cd_s, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, Color.WHITE)

		# Nhãn nhỏ có nền tối gọn phía đáy nút (số lượng đan, tốn QI, tên tương tác, combo)
		var sub_s: String = str(bd.get("sub", ""))
		if sub_s != "" and _cached_font != null:
			var sfs: int = int(round(10.0 * _ui_scale))
			var ssz: Vector2 = _cached_font.get_string_size(sub_s, HORIZONTAL_ALIGNMENT_CENTER, -1, sfs)
			var chip_w: float = maxf(ssz.x + 10.0, 22.0)
			var chip_h: float = ssz.y + 3.0
			var chip_rect := Rect2(c.x - chip_w * 0.5, c.y + r - chip_h * 0.72, chip_w, chip_h)
			draw_rect(chip_rect, Color(0.03, 0.05, 0.09, 0.88), true)
			draw_rect(chip_rect, Color(ring_col.r, ring_col.g, ring_col.b, 0.65), false, 1.0)
			draw_string(_cached_font, Vector2(c.x - ssz.x * 0.5, chip_rect.position.y + chip_h - 3.0), sub_s, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color("#FFE599"))

		if sk_lv >= 1 and not is_locked and _cached_font != null:
			var lfs: int = int(round(9.0 * _ui_scale))
			var lv_s: String = "Lv.%d" % sk_lv
			var lsz: Vector2 = _cached_font.get_string_size(lv_s, HORIZONTAL_ALIGNMENT_CENTER, -1, lfs)
			var lc: Color = SkillProgression.get_tier_border_color(sk_lv)
			draw_string(_cached_font, Vector2(c.x - lsz.x * 0.5, c.y - r + lsz.y + 1.0), lv_s, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs, lc)

		# Mũi tên chỉ hướng Skillshot khi kéo nút chiêu
		if drag_aim_dir.length_squared() > 0.01:
			var tip: Vector2 = c + drag_aim_dir * (r + 36.0 * _ui_scale)
			var line_col: Color = Color("#FF4D6D") if drag_cancelled else Color("#FFD166")
			draw_line(c + drag_aim_dir * r, tip, line_col, 3.2, true)
			draw_circle(tip, 6.0 * _ui_scale, line_col)
			if drag_cancelled and _cached_font != null:
				draw_string(_cached_font, c + Vector2(-24.0, -r - 10.0), "✖ HỦY", HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(11.0 * _ui_scale)), Color("#FF4D6D"))
