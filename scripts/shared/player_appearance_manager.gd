class_name PlayerAppearanceManager
extends RefCounted
## Quản Lý Ngoại Hình Nhân Vật Toàn Diện Cho 10 Ô Trang Bị (v1.6.0):
## - Dùng chung cho Player ngoài bản đồ, Phòng Thử Đồ [I] và Avatar Trực Tiếp góc trái HUD.
## - 13 bộ Spritesheet ngoại hình thật (12 mẫu Áo/Giáp + 1 Thường phục khi tháo áo, 8-frame Idle & Run).
## - 11/11 Vũ Khí đeo sau lưng VÀ cầm vung trực tiếp trên tay (HeldWeaponSprite) kèm 3 Ma Hạch & hào quang +5/+10/+15.
## - 4 mẫu Áo Choàng riêng + 2 Phụ kiện đầu (Mũ Trùm Hắc Giác & Kim Quan Viêm Đế) đồng bộ xuyên suốt Cast/Dash/Attack.
## - 8 cặp Cánh đeo sau lưng (kèm hạt rơi theo màu cánh), 8 Dược Đỉnh (kèm trận pháp luyện đan mini),
##   10 Ngọc Bội & 3 Dây Chuyền hiển thị bằng chính sprite pixel art thật + hào quang đặc trưng, 7 Nạp Giới, Quần/Giày/Găng.

const TEX_OUTFIT_UNARMORED_IDLE: String = "res://assets/sprites/player/outfits/outfit_unarmored_idle.png"
const TEX_OUTFIT_UNARMORED_RUN: String = "res://assets/sprites/player/outfits/outfit_unarmored_run.png"
const TEX_OUTFIT_UNARMORED_ATTACK: String = "res://assets/sprites/player/outfits/outfit_unarmored_attack.png"
const TEX_MASK_UNARMORED_IDLE: String = "res://assets/sprites/player/masks/mask_unarmored_idle.png"
const TEX_MASK_UNARMORED_RUN: String = "res://assets/sprites/player/masks/mask_unarmored_run.png"
const TEX_MASK_UNARMORED_ATTACK: String = "res://assets/sprites/player/masks/mask_unarmored_attack.png"
const TEX_MASK_ATTACK_DYNAMIC: String = "res://assets/sprites/player/masks/mask_attack_dynamic.png"
const TEX_MASK_CAST_PALM: String = "res://assets/sprites/player/masks/mask_cast_palm.png"
const TEX_MASK_CAST_ULT: String = "res://assets/sprites/player/masks/mask_cast_ult.png"
const TEX_MASK_CAST_BUFF: String = "res://assets/sprites/player/masks/mask_cast_buff.png"
const TEX_MASK_DASH: String = "res://assets/sprites/player/masks/mask_dash.png"
const TEX_DEFAULT_IDLE: String = "res://assets/sprites/player/tieu_viem_idle.png"
const TEX_DEFAULT_RUN: String = "res://assets/sprites/player/tieu_viem_run.png"
const TEX_ATTACK_DYNAMIC: String = "res://assets/sprites/player/tieu_viem_attack_unarmed.png"
const TEX_BASE_IDLE: String = "res://assets/sprites/player/tieu_viem_base_idle.png"
const TEX_BASE_RUN: String = "res://assets/sprites/player/tieu_viem_base_run.png"
const TEX_BASE_ATTACK: String = "res://assets/sprites/player/tieu_viem_base_attack.png"
const TEX_BASE_CAST: String = "res://assets/sprites/player/tieu_viem_base_cast.png"
const TEX_CAPE_BASE: String = "res://assets/sprites/equipment/cape_base.png"
const TEX_WING_PLUME_FALLBACK: String = "res://assets/sprites/vfx/wing_plume.png"
const ARCHETYPES_JSON_PATH: String = "res://data/equipment_archetypes.json"

static var _archetype_db: Dictionary = {}
static var _archetype_loaded: bool = false


static func load_archetypes_db() -> Dictionary:
	if _archetype_loaded:
		return _archetype_db
	_archetype_loaded = true
	if not FileAccess.file_exists(ARCHETYPES_JSON_PATH):
		return _archetype_db
	var f := FileAccess.open(ARCHETYPES_JSON_PATH, FileAccess.READ)
	if f == null:
		return _archetype_db
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_archetype_db = parsed as Dictionary
	return _archetype_db


static func get_archetype_def(arch_id: String) -> Dictionary:
	var db: Dictionary = load_archetypes_db()
	var archs: Dictionary = db.get("archetypes", {}) as Dictionary
	return archs.get(arch_id, {}) as Dictionary


static func get_template_archetype_id(template_id: String, vis: Dictionary) -> String:
	var direct: String = str(vis.get("archetype", "")).strip_edges()
	if direct != "":
		return direct
	var db: Dictionary = load_archetypes_db()
	var tmap: Dictionary = db.get("template_archetypes", {}) as Dictionary
	return str(tmap.get(template_id, "vo_phuc"))


static func _resolve_pose_anchors(anim_mode: String, frame_idx: int, flip_h: bool) -> Dictionary:
	var db: Dictionary = load_archetypes_db()
	var anchors_by_state: Dictionary = db.get("pose_anchors", {}) as Dictionary
	var key: String = "idle"
	if anim_mode == "run":
		key = "run"
	elif anim_mode == "attack":
		key = "attack"
	var arr: Array = anchors_by_state.get(key, []) as Array
	if arr.is_empty():
		return {}
	var idx: int = clampi(frame_idx % arr.size(), 0, arr.size() - 1)
	var raw: Dictionary = arr[idx] as Dictionary
	var out: Dictionary = {}
	var f_sign: float = -1.0 if flip_h else 1.0
	for k_v in raw.keys():
		var k: String = str(k_v)
		var pt_arr: Variant = raw[k_v]
		if pt_arr is Array and (pt_arr as Array).size() >= 2:
			out[k] = Vector2(float(pt_arr[0]) * f_sign, float(pt_arr[1]))
	return out

# Tọa độ tâm khuôn mặt đo chính xác trên từng frame (local space, hướng nhìn phải, chân ở y = +11)
const ATTACK_FACE_ANCHORS: Array[Vector2] = [
	Vector2(2.7, -46.3), Vector2(4.2, -49.6), Vector2(13.6, -46.9), Vector2(12.1, -48.4),
	Vector2(5.1, -48.4), Vector2(8.2, -53.1), Vector2(15.7, -51.2), Vector2(3.2, -48.6)
]
const CAST_FACE_ANCHORS: Array[Vector2] = [
	Vector2(1.2, -45.0), Vector2(1.1, -45.0), Vector2(3.1, -47.3), Vector2(9.6, -48.5),
	Vector2(12.7, -48.8), Vector2(9.3, -50.1), Vector2(5.1, -47.6), Vector2(2.2, -45.5)
]
const CAST_PALM_FACE_ANCHORS: Array[Vector2] = [
	Vector2(2.0, -48.0), Vector2(2.0, -48.0), Vector2(3.0, -49.0), Vector2(4.0, -50.0),
	Vector2(6.0, -50.0), Vector2(8.0, -51.0), Vector2(9.0, -51.0), Vector2(9.0, -50.0),
	Vector2(8.0, -50.0), Vector2(7.0, -50.0), Vector2(6.0, -49.0), Vector2(5.0, -49.0),
	Vector2(4.0, -49.0), Vector2(3.0, -49.0), Vector2(2.0, -48.0), Vector2(2.0, -48.0)
]
const CAST_ULT_FACE_ANCHORS: Array[Vector2] = [
	Vector2(1.0, -49.0), Vector2(1.0, -51.0), Vector2(1.0, -53.0), Vector2(2.0, -55.0),
	Vector2(2.0, -56.0), Vector2(3.0, -56.0), Vector2(4.0, -55.0), Vector2(5.0, -54.0),
	Vector2(6.0, -53.0), Vector2(6.0, -52.0), Vector2(5.0, -51.0), Vector2(4.0, -50.0),
	Vector2(3.0, -49.0), Vector2(2.0, -49.0), Vector2(1.0, -48.0), Vector2(1.0, -48.0)
]
const CAST_BUFF_FACE_ANCHORS: Array[Vector2] = [
	Vector2(2.0, -46.0), Vector2(2.0, -45.0), Vector2(2.0, -45.0), Vector2(3.0, -46.0),
	Vector2(4.0, -48.0), Vector2(4.0, -50.0), Vector2(4.0, -51.0), Vector2(4.0, -52.0),
	Vector2(4.0, -52.0), Vector2(3.0, -51.0), Vector2(3.0, -50.0), Vector2(3.0, -49.0),
	Vector2(2.0, -49.0), Vector2(2.0, -48.0), Vector2(2.0, -48.0), Vector2(2.0, -48.0)
]
const DASH_FACE_ANCHORS: Array[Vector2] = [
	Vector2(10.0, -45.0), Vector2(12.0, -45.0), Vector2(14.0, -44.0), Vector2(14.0, -44.0),
	Vector2(14.0, -44.0), Vector2(13.0, -45.0), Vector2(12.0, -45.0), Vector2(11.0, -46.0),
	Vector2(10.0, -46.0), Vector2(9.0, -47.0), Vector2(8.0, -47.0), Vector2(7.0, -48.0),
	Vector2(6.0, -48.0), Vector2(5.0, -48.0), Vector2(4.0, -48.0), Vector2(3.0, -48.0)
]

static var _tex_cache: Dictionary = {}
static var _meta_cache: Dictionary = {}


static func get_face_anchor(anim_mode: String, frame_idx: int, flip_h: bool) -> Vector2:
	var p: Vector2 = Vector2(5.0, -50.0)
	if anim_mode == "attack":
		p = ATTACK_FACE_ANCHORS[clampi(frame_idx, 0, ATTACK_FACE_ANCHORS.size() - 1)]
	elif anim_mode == "cast_palm":
		p = CAST_PALM_FACE_ANCHORS[clampi(frame_idx, 0, CAST_PALM_FACE_ANCHORS.size() - 1)]
	elif anim_mode == "cast_ult":
		p = CAST_ULT_FACE_ANCHORS[clampi(frame_idx, 0, CAST_ULT_FACE_ANCHORS.size() - 1)]
	elif anim_mode == "cast_buff":
		p = CAST_BUFF_FACE_ANCHORS[clampi(frame_idx, 0, CAST_BUFF_FACE_ANCHORS.size() - 1)]
	elif anim_mode == "cast":
		p = CAST_FACE_ANCHORS[clampi(frame_idx, 0, CAST_FACE_ANCHORS.size() - 1)]
	elif anim_mode == "dash":
		p = DASH_FACE_ANCHORS[clampi(frame_idx, 0, DASH_FACE_ANCHORS.size() - 1)]
	elif anim_mode == "run":
		p = Vector2(7.0, -49.0)
	if flip_h:
		p.x = -p.x
	return p


static func _get_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path) as Texture2D
		if t != null:
			_tex_cache[path] = t
			return t
	return null


static func get_sheet_meta(path: String, tex: Texture2D, kind: String = "square", hc: int = 4, vc: int = 2) -> Dictionary:
	if tex == null:
		return {}
	var key: String = "%s|%s|%d|%d" % [path, kind, hc, vc]
	if _meta_cache.has(key):
		return _meta_cache[key] as Dictionary
	var m: Dictionary = SpriteAnimHelper.inspect_sheet(tex, kind, hc, vc)
	_meta_cache[key] = m
	return m


static func _get_slot_pair(pd: Object, slot_id: String) -> Dictionary:
	if pd == null or not ("equipped_gear" in pd):
		return {}
	var inst = pd.equipped_gear.get(slot_id, {})
	if not (inst is Dictionary) or (inst as Dictionary).is_empty():
		return {}
	var tid: String = str((inst as Dictionary).get("template_id", ""))
	var tdef: Dictionary = MmoDatabase.get_equipment_template(tid)
	if tdef.is_empty():
		return {}
	return { "inst": inst as Dictionary, "tdef": tdef, "vis": tdef.get("visual", {}) as Dictionary }


static func collect_state(pd: Object) -> Dictionary:
	var unarm_idle: Texture2D = _get_tex(TEX_OUTFIT_UNARMORED_IDLE)
	var unarm_run: Texture2D = _get_tex(TEX_OUTFIT_UNARMORED_RUN)
	var unarm_atk: Texture2D = _get_tex(TEX_OUTFIT_UNARMORED_ATTACK)
	var fb_idle_p: String = TEX_OUTFIT_UNARMORED_IDLE if unarm_idle != null else TEX_DEFAULT_IDLE
	var fb_run_p: String = TEX_OUTFIT_UNARMORED_RUN if unarm_run != null else TEX_DEFAULT_RUN
	var fb_atk_p: String = TEX_OUTFIT_UNARMORED_ATTACK if unarm_atk != null else TEX_ATTACK_DYNAMIC
	var fb_idle_t: Texture2D = unarm_idle if unarm_idle != null else _get_tex(TEX_DEFAULT_IDLE)
	var fb_run_t: Texture2D = unarm_run if unarm_run != null else _get_tex(TEX_DEFAULT_RUN)
	var fb_atk_t: Texture2D = unarm_atk if unarm_atk != null else _get_tex(TEX_ATTACK_DYNAMIC)

	var st: Dictionary = {
		# Armor + Real Outfit Spritesheets (mặc định tháo áo -> Thường phục thiếu niên cho cả Idle/Run/Attack)
		"has_armor": false,
		"armor_id": "",
		"outfit_idle_path": fb_idle_p,
		"outfit_run_path": fb_run_p,
		"outfit_attack_path": fb_atk_p,
		"outfit_idle_tex": fb_idle_t,
		"outfit_run_tex": fb_run_t,
		"outfit_attack_tex": fb_atk_t,
		"outfit_idle_mask_tex": _get_tex(TEX_MASK_UNARMORED_IDLE),
		"outfit_run_mask_tex": _get_tex(TEX_MASK_UNARMORED_RUN),
		"outfit_attack_mask_tex": _get_tex(TEX_MASK_UNARMORED_ATTACK) if unarm_atk != null else _get_tex(TEX_MASK_ATTACK_DYNAMIC),
		"outfit_idle_meta": get_sheet_meta(fb_idle_p, fb_idle_t, "square", 4, 2),
		"outfit_run_meta": get_sheet_meta(fb_run_p, fb_run_t, "square", 4, 2),
		"outfit_attack_meta": get_sheet_meta(fb_atk_p, fb_atk_t, "player_attack", 4, 2),
		"robe_col": Color("#C6BEB0"),
		"trim_col": Color("#8A7E6E"),
		"sash_col": Color("#5B4334"),
		"armor_sheen": 0.0,
		"rainbow_trim": false,
		"has_cape": false,
		"baked_cloak": false,
		"cape_tex": null,
		"cape_col": Color("#1E1B2E"),
		"cape_tint_col": Color.WHITE,
		"cape_trim_col": Color("#FFD166"),
		"head_overlay_tex": null,
		"head_overlay_mode": "",

		# Legs / Boots / Gloves
		"has_legs": false,
		"legs_col": Color("#232531"),
		"has_boots": false,
		"boots_col": Color("#1F242D"),
		"step_fx_col": Color("#74C0FC"),
		"has_gloves": false,
		"gloves_col": Color("#CBD5E1"),
		"strike_accent_col": Color("#E2E8F0"),

		# Weapon (11/11 đeo sau lưng & cầm tay động khi đánh)
		"has_weapon": false,
		"weapon_id": "",
		"weapon_tex": null,
		"weapon_grip_x": -20.0,
		"weapon_held_scale": 1.05,
		"use_dynamic_weapon_attack": false,
		"attack_sheet": fb_atk_p,
		"weapon_enhance": 0,
		"weapon_rarity_col": Color("#E0E1DD"),
		"weapon_tint_col": Color("#F59E0B"),
		"weapon_tint_strength": 0.0,
		"rainbow_weapon": false,
		"trail_core_col": Color("#FFFFFF"),
		"trail_mid_col": Color("#90D5FF"),
		"trail_outer_col": Color("#3A6EA5"),
		"core_colors": [],

		# Wings
		"has_equipped_wings": false,
		"wings_id": "",
		"wing_tex": null,
		"wing_scale": 0.62,
		"wing_glow_col": Color("#70D6FF"),
		"wing_particle_col": Color("#70D6FF"),
		"rainbow_wings": false,

		# Cauldron
		"has_cauldron": false,
		"cauldron_id": "",
		"cauldron_tex": null,
		"cauldron_flame_col": Color("#FF9F1C"),
		"rainbow_cauldron": false,

		# Pendant
		"has_pendant": false,
		"pendant_id": "",
		"pendant_col": Color("#6EE7B7"),
		"pendant_style": "",
		"pendant_tex": null,

		# Necklace
		"has_necklace": false,
		"necklace_id": "",
		"necklace_col": Color("#38BDF8"),
		"necklace_style": "",
		"necklace_tex": null,

		# Ring
		"has_ring": false,
		"ring_id": "",
		"ring_col": Color("#93C5FD"),
		"rainbow_ring": false,
		"ring_seal_tex": null,

		# Hybrid Modular Archetypes, Rarity Aura, Set Resonance & Cosmetic Prefs (Đợt 1)
		"armor_archetype": "vo_phuc",
		"legs_archetype": "",
		"boots_archetype": "",
		"gloves_archetype": "",
		"mod_chest_tex": null,
		"mod_legs_tex": null,
		"mod_boots_tex": null,
		"mod_gloves_tex": null,
		"material_metallic": 0.08,
		"rarity_aura_strength": 0.0,
		"rarity_aura_col": Color("#E0E1DD"),
		"set_aura_active": false,
		"set_aura_id": "",
		"set_aura_tier": 0,
		"set_aura_col": Color("#FFD166"),
		"set_glow_col": Color("#FFE599"),
		"set_pulse_speed": 3.0,
		"hide_head": false,
		"hide_cape": false,
		"hide_wings": false,
		"transmog_outfit_id": ""
	}

	if pd == null:
		return st

	var cos_prefs: Dictionary = {}
	if "cosmetic_prefs" in pd and pd.cosmetic_prefs is Dictionary:
		cos_prefs = pd.cosmetic_prefs as Dictionary
	st["hide_head"] = bool(cos_prefs.get("hide_head", false))
	st["hide_cape"] = bool(cos_prefs.get("hide_cape", false))
	st["hide_wings"] = bool(cos_prefs.get("hide_wings", false))
	st["transmog_outfit_id"] = str(cos_prefs.get("transmog_outfit_id", "")).strip_edges()

	var db: Dictionary = load_archetypes_db()
	var rar_auras: Dictionary = db.get("rarity_auras", {}) as Dictionary
	var set_auras: Dictionary = db.get("set_auras", {}) as Dictionary

	# 1. Áo / Nội Giáp (12 bộ Spritesheet thật + Archetype Modular + Áo Choàng + Mũ Trùm / Kim Quan)
	var arm: Dictionary = _get_slot_pair(pd, "armor")
	if not arm.is_empty():
		var v: Dictionary = arm["vis"]
		var arm_tid: String = str((arm["tdef"] as Dictionary).get("id", ""))
		st["has_armor"] = true
		st["armor_id"] = arm_tid
		var arch_id: String = get_template_archetype_id(arm_tid, v)
		st["armor_archetype"] = arch_id
		var adef: Dictionary = get_archetype_def(arch_id)
		var ov_paths: Dictionary = adef.get("overlay_paths", {}) as Dictionary
		var chest_ov_p: String = str(v.get("chest_overlay", ov_paths.get("armor", "")))
		if chest_ov_p != "":
			st["mod_chest_tex"] = _get_tex(chest_ov_p)
		st["material_metallic"] = float(v.get("material_metallic", adef.get("material_metallic", 0.12)))
		var use_mod_base: bool = bool(v.get("use_modular_base", false)) or (str(v.get("outfit_idle", "")) == "" and chest_ov_p != "")
		var fallback_i: String = TEX_BASE_IDLE if (use_mod_base and _get_tex(TEX_BASE_IDLE) != null) else TEX_DEFAULT_IDLE
		var fallback_r: String = TEX_BASE_RUN if (use_mod_base and _get_tex(TEX_BASE_RUN) != null) else TEX_DEFAULT_RUN
		var fallback_a: String = TEX_BASE_ATTACK if (use_mod_base and _get_tex(TEX_BASE_ATTACK) != null) else TEX_ATTACK_DYNAMIC
		var oi_p: String = fallback_i if use_mod_base else str(v.get("outfit_idle", fallback_i))
		var or_p: String = fallback_r if use_mod_base else str(v.get("outfit_run", fallback_r))
		var oa_p: String = fallback_a if use_mod_base else str(v.get("outfit_attack", fallback_a))
		var oi_t: Texture2D = _get_tex(oi_p)
		var or_t: Texture2D = _get_tex(or_p)
		var oa_t: Texture2D = _get_tex(oa_p)
		if oi_t != null:
			st["outfit_idle_path"] = oi_p
			st["outfit_idle_tex"] = oi_t
			st["outfit_idle_meta"] = get_sheet_meta(oi_p, oi_t, "square", 4, 2)
		if or_t != null:
			st["outfit_run_path"] = or_p
			st["outfit_run_tex"] = or_t
			st["outfit_run_meta"] = get_sheet_meta(or_p, or_t, "square", 4, 2)
		if oa_t != null:
			st["outfit_attack_path"] = oa_p
			st["outfit_attack_tex"] = oa_t
			st["outfit_attack_meta"] = get_sheet_meta(oa_p, oa_t, "player_attack", 4, 2)
			st["attack_sheet"] = oa_p
		var mi_p: String = str(v.get("outfit_idle_mask", ""))
		var mr_p: String = str(v.get("outfit_run_mask", ""))
		var ma_p: String = str(v.get("outfit_attack_mask", ""))
		if mi_p != "":
			st["outfit_idle_mask_tex"] = _get_tex(mi_p)
		if mr_p != "":
			st["outfit_run_mask_tex"] = _get_tex(mr_p)
		if ma_p != "":
			st["outfit_attack_mask_tex"] = _get_tex(ma_p)

		st["robe_col"] = Color(str(v.get("robe_hex", "#2A2B36")))
		st["trim_col"] = Color(str(v.get("trim_hex", "#D4C5A9")))
		st["sash_col"] = Color(str(v.get("sash_hex", "#6E232E")))
		st["armor_sheen"] = float(v.get("sheen_strength", adef.get("sheen_default", 0.0)))
		st["rainbow_trim"] = bool(v.get("rainbow_trim", false))
		st["has_cape"] = bool(v.get("has_cape", false))
		st["baked_cloak"] = bool(v.get("baked_cloak", false))
		var cp_p: String = str(v.get("cape_sprite", ""))
		var cp_t: Texture2D = _get_tex(cp_p) if cp_p != "" else _get_tex(TEX_CAPE_BASE)
		st["cape_tex"] = cp_t
		st["cape_col"] = Color(str(v.get("cape_hex", str(v.get("robe_hex", "#1E1B2E")))))
		st["cape_tint_col"] = Color(str(v.get("cape_tint_hex", "#FFFFFF"))) if cp_p != "" else (st["cape_col"] as Color)
		st["cape_trim_col"] = Color(str(v.get("cape_trim_hex", str(v.get("trim_hex", "#FFD166")))))

		var hd_p: String = str(v.get("head_overlay", ""))
		if hd_p != "":
			st["head_overlay_tex"] = _get_tex(hd_p)
			st["head_overlay_mode"] = str(v.get("head_overlay_mode", ""))

	# Khóa Thời Trang (Transmog Override — ưu tiên giữ skin yêu thích lên thân nhân vật)
	var tmog_id: String = str(st.get("transmog_outfit_id", ""))
	if tmog_id != "":
		var t_def: Dictionary = PlayerProfile.get_outfit_def(tmog_id)
		if not t_def.is_empty():
			var ti_p: String = str(t_def.get("idle", TEX_DEFAULT_IDLE))
			var tr_p: String = str(t_def.get("run", TEX_DEFAULT_RUN))
			var ta_p: String = str(t_def.get("attack", TEX_ATTACK_DYNAMIC))
			var ti_t: Texture2D = _get_tex(ti_p)
			var tr_t: Texture2D = _get_tex(tr_p)
			var ta_t: Texture2D = _get_tex(ta_p)
			if ti_t != null:
				st["outfit_idle_path"] = ti_p
				st["outfit_idle_tex"] = ti_t
				st["outfit_idle_meta"] = get_sheet_meta(ti_p, ti_t, "square", 4, 2)
			if tr_t != null:
				st["outfit_run_path"] = tr_p
				st["outfit_run_tex"] = tr_t
				st["outfit_run_meta"] = get_sheet_meta(tr_p, tr_t, "square", 4, 2)
			if ta_t != null:
				st["outfit_attack_path"] = ta_p
				st["outfit_attack_tex"] = ta_t
				st["outfit_attack_meta"] = get_sheet_meta(ta_p, ta_t, "player_attack", 4, 2)
				st["attack_sheet"] = ta_p
			st["mod_chest_tex"] = null
			st["baked_cloak"] = true

	# 2. Quần / Hộ Tối (+ Archetype Modular Overlay nếu có)
	var leg: Dictionary = _get_slot_pair(pd, "legs")
	if not leg.is_empty():
		var v: Dictionary = leg["vis"]
		var leg_tid: String = str((leg["tdef"] as Dictionary).get("id", ""))
		var l_arch: String = get_template_archetype_id(leg_tid, v)
		st["has_legs"] = true
		st["legs_archetype"] = l_arch
		st["legs_col"] = Color(str(v.get("legs_hex", "#232531")))
		var l_ov: String = str(v.get("legs_overlay", (get_archetype_def(l_arch).get("overlay_paths", {}) as Dictionary).get("legs", "")))
		if l_ov != "":
			st["mod_legs_tex"] = _get_tex(l_ov)

	# 3. Giày / Chiến Hài (+ Archetype Modular Overlay nếu có)
	var boot: Dictionary = _get_slot_pair(pd, "boots")
	if not boot.is_empty():
		var v: Dictionary = boot["vis"]
		var b_tid: String = str((boot["tdef"] as Dictionary).get("id", ""))
		var b_arch: String = get_template_archetype_id(b_tid, v)
		st["has_boots"] = true
		st["boots_archetype"] = b_arch
		st["boots_col"] = Color(str(v.get("boots_hex", "#0F766E")))
		st["step_fx_col"] = Color(str(v.get("step_fx_hex", "#5EEAD4")))
		var b_ov: String = str(v.get("boots_overlay", (get_archetype_def(b_arch).get("overlay_paths", {}) as Dictionary).get("boots", "")))
		if b_ov != "":
			st["mod_boots_tex"] = _get_tex(b_ov)

	# 4. Găng / Hộ Uyển (+ Archetype Modular Overlay nếu có)
	var glv: Dictionary = _get_slot_pair(pd, "gloves")
	if not glv.is_empty():
		var v: Dictionary = glv["vis"]
		var g_tid: String = str((glv["tdef"] as Dictionary).get("id", ""))
		var g_arch: String = get_template_archetype_id(g_tid, v)
		st["has_gloves"] = true
		st["gloves_archetype"] = g_arch
		st["gloves_col"] = Color(str(v.get("gloves_hex", "#CBD5E1")))
		st["strike_accent_col"] = Color(str(v.get("strike_accent_hex", "#E2E8F0")))
		var g_ov: String = str(v.get("gloves_overlay", (get_archetype_def(g_arch).get("overlay_paths", {}) as Dictionary).get("gloves", "")))
		if g_ov != "":
			st["mod_gloves_tex"] = _get_tex(g_ov)

	# 5. Vũ Khí + 3 Rãnh Ma Hạch (11/11 cầm vung thật bằng HeldWeaponSprite)
	var wpn: Dictionary = _get_slot_pair(pd, "weapon")
	if not wpn.is_empty():
		var td: Dictionary = wpn["tdef"]
		var inst: Dictionary = wpn["inst"]
		var v: Dictionary = wpn["vis"]
		st["has_weapon"] = true
		st["weapon_id"] = str(td.get("id", ""))
		var wp_path: String = str(td.get("weapon_sprite", str(td.get("icon", ""))))
		var wtex: Texture2D = _get_tex(wp_path)
		st["weapon_tex"] = wtex
		st["weapon_grip_x"] = float(v.get("weapon_grip_x", -20.0))
		st["weapon_held_scale"] = float(v.get("weapon_held_scale", 1.05))
		st["use_dynamic_weapon_attack"] = (wtex != null)
		# Khi dùng HeldWeaponSprite động -> giữ nguyên bộ Attack Spritesheet THẬT của bộ áo đang mặc (13/13 bộ) để áo/mũ/kim quan đồng bộ khi vung vũ khí!
		var outfit_atk_p: String = str(st.get("outfit_attack_path", TEX_ATTACK_DYNAMIC))
		st["attack_sheet"] = outfit_atk_p if wtex != null else str(td.get("attack_sheet", outfit_atk_p))
		st["weapon_enhance"] = int(inst.get("enhance", 0))
		st["weapon_rarity_col"] = EquipmentSystem.get_rarity_color(str(inst.get("rarity", "pham")))
		st["weapon_tint_col"] = Color(str(v.get("weapon_tint_hex", "#F59E0B")))
		st["weapon_tint_strength"] = float(v.get("weapon_tint_strength", 0.35))
		st["rainbow_weapon"] = bool(v.get("rainbow_weapon", false))
		st["trail_core_col"] = Color(str(v.get("trail_core_hex", "#FFFFFF")))
		st["trail_mid_col"] = Color(str(v.get("trail_mid_hex", "#FFD166")))
		st["trail_outer_col"] = Color(str(v.get("trail_outer_hex", "#9E2A2B")))

	if "weapon_core_sockets" in pd:
		var cc: Array = []
		for cid in pd.weapon_core_sockets:
			var cid_s: String = str(cid)
			if cid_s == "":
				continue
			var cdef: Dictionary = pd.get_core_socket_def(cid_s)
			if not cdef.is_empty():
				cc.append(cdef.get("color", Color("#FFD166")) as Color)
		st["core_colors"] = cc
		# Đổi màu lõi & vệt chém vũ khí theo Ma Hạch chủ đạo đang khảm!
		if not cc.is_empty():
			var lead_core_col: Color = cc[0] as Color
			st["weapon_tint_col"] = (st["weapon_tint_col"] as Color).lerp(lead_core_col, 0.58)
			st["weapon_tint_strength"] = maxf(float(st.get("weapon_tint_strength", 0.0)), 0.36)
			st["trail_mid_col"] = (st["trail_mid_col"] as Color).lerp(lead_core_col, 0.65)
			st["trail_outer_col"] = (st["trail_outer_col"] as Color).lerp(lead_core_col.darkened(0.28), 0.50)

	# 6. Phi Hành Đấu Dực
	var wg: Dictionary = _get_slot_pair(pd, "wings")
	if not wg.is_empty():
		var td: Dictionary = wg["tdef"]
		var v: Dictionary = wg["vis"]
		st["has_equipped_wings"] = true
		st["wings_id"] = str(td.get("id", ""))
		var wsp: String = str(v.get("wing_sprite", ""))
		st["wing_tex"] = _get_tex(wsp)
		st["wing_scale"] = float(v.get("wing_scale", 0.65))
		st["wing_glow_col"] = Color(str(v.get("wing_glow_hex", "#70D6FF")))
		st["wing_particle_col"] = Color(str(v.get("wing_particle_hex", str(v.get("wing_glow_hex", "#70D6FF")))))
		st["rainbow_wings"] = bool(v.get("rainbow_wings", false))

	# 7. Dược Đỉnh
	var caul: Dictionary = _get_slot_pair(pd, "cauldron")
	if not caul.is_empty():
		var td: Dictionary = caul["tdef"]
		var v: Dictionary = caul["vis"]
		st["has_cauldron"] = true
		st["cauldron_id"] = str(td.get("id", ""))
		st["cauldron_tex"] = _get_tex(str(td.get("icon", "")))
		st["cauldron_flame_col"] = Color(str(v.get("flame_hex", "#FF9F1C")))
		st["rainbow_cauldron"] = bool(v.get("rainbow_cauldron", false))

	# 8. Ngọc Bội (hiển thị chính sprite pixel art mini!)
	var pend: Dictionary = _get_slot_pair(pd, "pendant")
	if not pend.is_empty():
		var td: Dictionary = pend["tdef"]
		var v: Dictionary = pend["vis"]
		st["has_pendant"] = true
		st["pendant_id"] = str(td.get("id", ""))
		st["pendant_col"] = Color(str(v.get("accent_hex", "#6EE7B7")))
		st["pendant_style"] = str(v.get("aura_style", "jade_orb"))
		st["pendant_tex"] = _get_tex(str(td.get("icon", "")))

	# 9. Dây Chuyền (hiển thị chính sprite pixel art mini ở cổ áo!)
	var neck: Dictionary = _get_slot_pair(pd, "necklace")
	if not neck.is_empty():
		var td: Dictionary = neck["tdef"]
		var v: Dictionary = neck["vis"]
		st["has_necklace"] = true
		st["necklace_id"] = str(td.get("id", ""))
		st["necklace_col"] = Color(str(v.get("accent_hex", "#38BDF8")))
		st["necklace_style"] = str(v.get("neck_style", "spirit"))
		st["necklace_tex"] = _get_tex(str(td.get("icon", "")))

	# 10. Nạp Giới / Nhẫn
	var rng: Dictionary = _get_slot_pair(pd, "ring")
	if not rng.is_empty():
		var td: Dictionary = rng["tdef"]
		var v: Dictionary = rng["vis"]
		st["has_ring"] = true
		st["ring_id"] = str(td.get("id", ""))
		st["ring_col"] = Color(str(v.get("accent_hex", "#93C5FD")))
		st["rainbow_ring"] = bool(v.get("rainbow_ring", false))
		var r_seal_p: String = str(v.get("ring_seal", ""))
		if r_seal_p != "":
			st["ring_seal_tex"] = _get_tex(r_seal_p)

	# 11. Hào Quang Phẩm Chất (6 bậc: pham -> de) & Cộng Hưởng Đủ Bộ (11 Sets)
	if "equipped_gear" in pd and pd.equipped_gear is Dictionary:
		var best_rank: int = -1
		var set_counts: Dictionary = {}
		for slot_k in (pd.equipped_gear as Dictionary).keys():
			var inst_v: Variant = pd.equipped_gear[slot_k]
			if not (inst_v is Dictionary) or (inst_v as Dictionary).is_empty():
				continue
			var inst_d: Dictionary = inst_v as Dictionary
			var r_id: String = str(inst_d.get("rarity", "pham"))
			var ra_d: Dictionary = rar_auras.get(r_id, {}) as Dictionary
			var r_rank: int = int(ra_d.get("rank", 0))
			if r_rank > best_rank:
				best_rank = r_rank
				st["rarity_aura_col"] = Color(str(ra_d.get("aura_hex", "#E0E1DD")))
				st["rarity_aura_strength"] = float(ra_d.get("strength", 0.0))
				st["material_metallic"] = clampf(float(st.get("material_metallic", 0.08)) + float(ra_d.get("metallic_bonus", 0.0)), 0.0, 1.0)
			var td_s: Dictionary = MmoDatabase.get_equipment_template(str(inst_d.get("template_id", "")))
			var sid: String = str(td_s.get("set_id", ""))
			if sid != "":
				set_counts[sid] = int(set_counts.get(sid, 0)) + 1

		var best_set_cnt: int = 0
		var best_set_id: String = ""
		for s_k in set_counts.keys():
			var cnt: int = int(set_counts[s_k])
			if cnt >= 2 and cnt > best_set_cnt:
				best_set_cnt = cnt
				best_set_id = str(s_k)
		if best_set_id != "":
			var sa_d: Dictionary = set_auras.get(best_set_id, {}) as Dictionary
			st["set_aura_active"] = true
			st["set_aura_id"] = best_set_id
			st["set_aura_tier"] = best_set_cnt
			st["set_aura_col"] = Color(str(sa_d.get("aura_hex", "#FFD166")))
			st["set_glow_col"] = Color(str(sa_d.get("glow_hex", "#FFE599")))
			st["set_pulse_speed"] = float(sa_d.get("pulse_speed", 3.0))

	return st


## Tạo (nếu chưa có) toàn bộ lớp sprite ngoại hình gắn lên Player hoặc Preview Node.
static func ensure_gear_nodes(host: Node2D) -> Dictionary:
	var cape: Sprite2D = host.get_node_or_null("GearCapeSprite") as Sprite2D
	if cape == null:
		cape = Sprite2D.new()
		cape.name = "GearCapeSprite"
		cape.texture = _get_tex(TEX_CAPE_BASE)
		cape.centered = false
		cape.offset = Vector2(-32.0, -6.0)
		cape.position = Vector2(0.0, -47.0)
		cape.scale = Vector2(0.86, 0.90)
		cape.z_index = -2
		cape.visible = false
		host.add_child(cape)

	var head: Sprite2D = host.get_node_or_null("HeadOverlaySprite") as Sprite2D
	if head == null:
		head = Sprite2D.new()
		head.name = "HeadOverlaySprite"
		head.position = Vector2(2.0, -64.0)
		head.scale = Vector2(0.92, 0.92)
		head.z_index = 2
		head.visible = false
		host.add_child(head)

	var held_w: Sprite2D = host.get_node_or_null("HeldWeaponSprite") as Sprite2D
	if held_w == null:
		held_w = Sprite2D.new()
		held_w.name = "HeldWeaponSprite"
		held_w.centered = false
		held_w.offset = Vector2(-20.0, -18.0)
		held_w.position = Vector2(14.0, -34.0)
		held_w.scale = Vector2(1.05, 1.05)
		held_w.z_index = 2
		held_w.visible = false
		host.add_child(held_w)

	var neck: Sprite2D = host.get_node_or_null("GearNecklaceSprite") as Sprite2D
	if neck == null:
		neck = Sprite2D.new()
		neck.name = "GearNecklaceSprite"
		neck.position = Vector2(3.0, -44.0)
		neck.scale = Vector2(0.28, 0.28)
		neck.z_index = 1
		neck.visible = false
		host.add_child(neck)

	var pend: Sprite2D = host.get_node_or_null("GearPendantSprite") as Sprite2D
	if pend == null:
		pend = Sprite2D.new()
		pend.name = "GearPendantSprite"
		pend.position = Vector2(24.0, -52.0)
		pend.scale = Vector2(0.42, 0.42)
		pend.z_index = 2
		pend.visible = false
		host.add_child(pend)

	var caul: Sprite2D = host.get_node_or_null("GearCauldronSprite") as Sprite2D
	if caul == null:
		caul = Sprite2D.new()
		caul.name = "GearCauldronSprite"
		caul.position = Vector2(-34.0, -46.0)
		caul.scale = Vector2(0.56, 0.56)
		caul.z_index = 6
		caul.visible = false
		host.add_child(caul)

	var legs_layer: Sprite2D = _ensure_modular_sprite(host, "ModularLegsSprite", 1)
	var boots_layer: Sprite2D = _ensure_modular_sprite(host, "ModularBootsSprite", 1)
	var chest_layer: Sprite2D = _ensure_modular_sprite(host, "ModularChestSprite", 2)
	var gloves_layer: Sprite2D = _ensure_modular_sprite(host, "ModularGlovesSprite", 3)

	var ring_seal: Sprite2D = host.get_node_or_null("RingSealSprite") as Sprite2D
	if ring_seal == null:
		ring_seal = Sprite2D.new()
		ring_seal.name = "RingSealSprite"
		ring_seal.position = Vector2(14.0, -32.0)
		ring_seal.scale = Vector2(0.36, 0.36)
		ring_seal.z_index = 4
		ring_seal.visible = false
		host.add_child(ring_seal)

	return {
		"cape": cape,
		"head": head,
		"held_weapon": held_w,
		"necklace": neck,
		"pendant": pend,
		"cauldron": caul,
		"legs_layer": legs_layer,
		"boots_layer": boots_layer,
		"chest_layer": chest_layer,
		"gloves_layer": gloves_layer,
		"ring_seal": ring_seal
	}


static func _ensure_modular_sprite(host: Node2D, node_name: String, z_ord: int) -> Sprite2D:
	var sp: Sprite2D = host.get_node_or_null(node_name) as Sprite2D
	if sp == null:
		sp = Sprite2D.new()
		sp.name = node_name
		sp.z_index = z_ord
		sp.visible = false
		host.add_child(sp)
	return sp


## Cập nhật toàn bộ uniform đổi màu trang phục trên ShaderMaterial của BodySprite.
## - is_outfit_sheet = true (Idle / Run dùng 13 bộ spritesheet thật): giữ nguyên màu & chi tiết áo gốc, chỉ ánh kim + đổi màu Quần/Giày/Găng.
## - is_outfit_sheet = false (Cast / Dash / Attack dùng sheet chung): bật High-Luminance Palette Remap đồng bộ màu áo!
static func apply_body_shader(mat: ShaderMaterial, state: Dictionary, sheet_kind: String = "square", is_outfit_sheet: bool = true, is_idle: bool = true) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("gear_recolor_strength", 1.0)
	mat.set_shader_parameter("armor_body_recolor", 0.0 if is_outfit_sheet else 1.0)
	mat.set_shader_parameter("is_idle_stance", 1.0 if is_idle else 0.0)
	var pmask_tex: Texture2D = null
	if is_outfit_sheet:
		if sheet_kind == "player_attack":
			pmask_tex = state.get("outfit_attack_mask_tex", null) as Texture2D
		else:
			pmask_tex = (state.get("outfit_idle_mask_tex", null) if is_idle else state.get("outfit_run_mask_tex", null)) as Texture2D
	elif sheet_kind == "player_attack":
		pmask_tex = state.get("outfit_attack_mask_tex", _get_tex(TEX_MASK_ATTACK_DYNAMIC)) as Texture2D
	elif sheet_kind == "cast_palm":
		pmask_tex = _get_tex(TEX_MASK_CAST_PALM)
	elif sheet_kind == "cast_ult":
		pmask_tex = _get_tex(TEX_MASK_CAST_ULT)
	elif sheet_kind == "cast_buff":
		pmask_tex = _get_tex(TEX_MASK_CAST_BUFF)
	elif sheet_kind == "dash":
		pmask_tex = _get_tex(TEX_MASK_DASH)
	if pmask_tex != null:
		mat.set_shader_parameter("part_mask_tex", pmask_tex)
		mat.set_shader_parameter("use_part_mask", 1.0)
	else:
		mat.set_shader_parameter("use_part_mask", 0.0)
	if sheet_kind == "player_attack":
		mat.set_shader_parameter("body_uv_top", 0.36)
		mat.set_shader_parameter("body_uv_bottom", 0.95)
		mat.set_shader_parameter("body_uv_half_w", 0.21)
	elif sheet_kind == "cast_dash" or sheet_kind.begins_with("cast_") or sheet_kind == "dash":
		mat.set_shader_parameter("body_uv_top", 0.14)
		mat.set_shader_parameter("body_uv_bottom", 0.96)
		mat.set_shader_parameter("body_uv_half_w", 0.50)
	else:
		mat.set_shader_parameter("body_uv_top", 0.07)
		mat.set_shader_parameter("body_uv_bottom", 0.96)
		mat.set_shader_parameter("body_uv_half_w", 0.50)

	mat.set_shader_parameter("armor_robe_col", state.get("robe_col", Color("#C6BEB0")))
	mat.set_shader_parameter("armor_trim_col", state.get("trim_col", Color("#8A7E6E")))
	mat.set_shader_parameter("armor_sash_col", state.get("sash_col", Color("#5B4334")))
	mat.set_shader_parameter("armor_sheen", float(state.get("armor_sheen", 0.0)))
	mat.set_shader_parameter("armor_rainbow_trim", 1.0 if bool(state.get("rainbow_trim", false)) else 0.0)

	mat.set_shader_parameter("legs_enabled", 1.0 if bool(state.get("has_legs", false)) else 0.0)
	mat.set_shader_parameter("legs_col", state.get("legs_col", Color("#232531")))
	mat.set_shader_parameter("boots_enabled", 1.0 if bool(state.get("has_boots", false)) else 0.0)
	mat.set_shader_parameter("boots_col", state.get("boots_col", Color("#1F242D")))
	mat.set_shader_parameter("gloves_enabled", 1.0 if bool(state.get("has_gloves", false)) else 0.0)
	mat.set_shader_parameter("gloves_col", state.get("gloves_col", Color("#CBD5E1")))

	var w_col: Color = state.get("weapon_tint_col", Color("#F59E0B")) as Color
	if bool(state.get("rainbow_weapon", false)):
		var t_sec: float = float(Time.get_ticks_msec()) * 0.001
		w_col = Color.from_hsv(fmod(t_sec * 0.35, 1.0), 0.85, 1.0)
	mat.set_shader_parameter("weapon_tint_col", w_col)
	var use_dyn: bool = bool(state.get("use_dynamic_weapon_attack", false))
	mat.set_shader_parameter("weapon_tint_strength", 0.0 if use_dyn else (float(state.get("weapon_tint_strength", 0.0)) if bool(state.get("has_weapon", false)) else 0.0))
	mat.set_shader_parameter("material_metallic", float(state.get("material_metallic", 0.08)))
	mat.set_shader_parameter("rarity_aura_strength", float(state.get("rarity_aura_strength", 0.0)))
	mat.set_shader_parameter("rarity_aura_col", state.get("rarity_aura_col", Color("#E0E1DD")))


## Cập nhật Cánh (8 dáng riêng khi đeo cánh, hoặc Đấu Khí Hóa Dực mặc định khi Đấu Vương+).
static func update_wings(
	wing_left: Sprite2D,
	wing_right: Sprite2D,
	energy_mat: ShaderMaterial,
	state: Dictionary,
	pd: Object,
	is_dash: bool,
	t_sec: float
) -> void:
	if wing_left == null or wing_right == null:
		return

	if bool(state.get("hide_wings", false)):
		wing_left.visible = false
		wing_right.visible = false
		return

	var has_eq_wings: bool = bool(state.get("has_equipped_wings", false)) and (state.get("wing_tex", null) != null)
	var has_realm_wings: bool = (pd != null and int(pd.realm_index) >= 6)
	var show_w: bool = has_eq_wings or has_realm_wings
	wing_left.visible = show_w
	wing_right.visible = show_w
	if not show_w:
		return

	var flap: float = sin(t_sec * (13.0 if is_dash else 5.2))
	var rot_mag: float = (0.24 if is_dash else 0.13) * flap

	if has_eq_wings:
		var wtex: Texture2D = state["wing_tex"] as Texture2D
		var is_wing_strip: bool = (wtex != null and wtex.get_height() > 0 and float(wtex.get_width()) / float(wtex.get_height()) >= 2.6)
		if wing_left.texture != wtex:
			wing_left.texture = wtex
		if wing_right.texture != wtex:
			wing_right.texture = wtex
		if is_wing_strip:
			wing_left.hframes = 4
			wing_left.vframes = 1
			wing_right.hframes = 4
			wing_right.vframes = 1
			var wf: int = int(floor(t_sec * (11.0 if is_dash else 5.0))) % 4
			wing_left.frame = wf
			wing_right.frame = wf
		else:
			wing_left.hframes = 1
			wing_left.vframes = 1
			wing_right.hframes = 1
			wing_right.vframes = 1
		if wing_left.material != null:
			wing_left.material = null
		if wing_right.material != null:
			wing_right.material = null
		wing_left.centered = false
		wing_right.centered = false
		wing_left.flip_h = true
		wing_right.flip_h = false
		if is_wing_strip:
			wing_left.offset = Vector2(-118.0, -64.0)
			wing_right.offset = Vector2(-10.0, -64.0)
		else:
			wing_left.offset = Vector2(-90.0, -70.0)
			wing_right.offset = Vector2(-6.0, -70.0)
		wing_left.position = Vector2(-6.0, -34.0)
		wing_right.position = Vector2(6.0, -34.0)
		var strip_norm: float = 0.74 if is_wing_strip else 1.0
		var b_sc: float = float(state.get("wing_scale", 0.65)) * strip_norm * (1.18 if is_dash else 1.0)
		wing_left.scale = Vector2(b_sc, b_sc * (0.94 + 0.08 * flap))
		wing_right.scale = Vector2(b_sc, b_sc * (0.94 + 0.08 * flap))
		wing_left.rotation = rot_mag - (0.12 if is_dash else 0.03)
		wing_right.rotation = -rot_mag + (0.12 if is_dash else 0.03)
		var pulse_m: float = 1.08 + 0.08 * sin(t_sec * 4.5)
		var tint_c := Color(pulse_m, pulse_m, pulse_m, 1.0)
		if bool(state.get("rainbow_wings", false)):
			tint_c = Color.from_hsv(fmod(t_sec * 0.25, 1.0), 0.22, 1.12)
		wing_left.modulate = tint_c
		wing_right.modulate = tint_c
	else:
		var fallback_tex: Texture2D = _get_tex(TEX_WING_PLUME_FALLBACK)
		if fallback_tex != null:
			if wing_left.texture != fallback_tex:
				wing_left.texture = fallback_tex
			if wing_right.texture != fallback_tex:
				wing_right.texture = fallback_tex
		wing_left.hframes = 1
		wing_left.vframes = 1
		wing_left.frame = 0
		wing_right.hframes = 1
		wing_right.vframes = 1
		wing_right.frame = 0
		if energy_mat != null:
			if wing_left.material != energy_mat:
				wing_left.material = energy_mat
			if wing_right.material != energy_mat:
				wing_right.material = energy_mat
		else:
			if wing_left.material != null:
				wing_left.material = null
			if wing_right.material != null:
				wing_right.material = null
		wing_left.centered = false
		wing_right.centered = false
		wing_left.flip_h = true
		wing_right.flip_h = false
		wing_left.offset = Vector2(-88.0, -72.0)
		wing_right.offset = Vector2(-8.0, -72.0)
		wing_left.position = Vector2(-8.0, -34.0)
		wing_right.position = Vector2(8.0, -34.0)
		wing_left.modulate = Color.WHITE
		wing_right.modulate = Color.WHITE

		var is_dt: bool = pd != null and (int(pd.realm_index) >= 8)
		var is_dh: bool = pd != null and int(pd.realm_index) >= 7
		var base_sc: float = (0.76 if is_dt else (0.70 if is_dh else 0.62)) * (1.22 if is_dash else 1.0)
		wing_left.scale = Vector2(base_sc, base_sc * (0.94 + 0.08 * flap))
		wing_right.scale = Vector2(base_sc, base_sc * (0.94 + 0.08 * flap))
		wing_left.rotation = rot_mag - (0.14 if is_dash else 0.04)
		wing_right.rotation = -rot_mag + (0.14 if is_dash else 0.04)

		if energy_mat != null and pd != null:
			if false:
				energy_mat.set_shader_parameter("core_color", Color("#FFFFFF"))
				energy_mat.set_shader_parameter("mid_color", Color("#FFD166"))
				energy_mat.set_shader_parameter("outer_color", Color("#C77DFF"))
				energy_mat.set_shader_parameter("intensity", 1.72 if is_dash else 1.52)
			elif is_dt:
				energy_mat.set_shader_parameter("core_color", Color("#FFFFFF"))
				energy_mat.set_shader_parameter("mid_color", Color("#72EFDD"))
				energy_mat.set_shader_parameter("outer_color", Color("#A855F7"))
				energy_mat.set_shader_parameter("intensity", 1.62 if is_dash else 1.42)
			elif is_dh:
				energy_mat.set_shader_parameter("core_color", Color("#FFF8D6"))
				energy_mat.set_shader_parameter("mid_color", Color("#FFD166"))
				energy_mat.set_shader_parameter("outer_color", Color("#00F5D4"))
				energy_mat.set_shader_parameter("intensity", 1.55 if is_dash else 1.36)
			else:
				var has_vl: bool = (int(pd.realm_index) >= 6)
				energy_mat.set_shader_parameter("core_color", Color("#FFFFFF"))
				energy_mat.set_shader_parameter("mid_color", Color("#E0AAFF") if has_vl else Color("#48CAE4"))
				energy_mat.set_shader_parameter("outer_color", Color("#00F5D4") if has_vl else Color("#3A6EA5"))
				energy_mat.set_shader_parameter("intensity", 1.45 if is_dash else 1.28)


## Cập nhật Vũ Khí Cầm Tay Động (11/11 cây thật sự xuất hiện trên tay Tiêu Viêm khi chém!).
static func update_held_weapon(
	nodes: Dictionary,
	state: Dictionary,
	is_weapon_swing: bool,
	aim_dir: Vector2,
	progress: float,
	combo_step: int,
	flip_h: bool,
	body_frame: int = -1
) -> void:
	var hw: Sprite2D = nodes.get("held_weapon", null) as Sprite2D
	if hw == null:
		return
	var wtex: Texture2D = state.get("weapon_tex", null) as Texture2D
	var show_hw: bool = is_weapon_swing and bool(state.get("has_weapon", false)) and (wtex != null)
	hw.visible = show_hw
	if not show_hw:
		return
	if hw.texture != wtex:
		hw.texture = wtex

	var f_sign: float = -1.0 if flip_h else 1.0
	var base_ang: float = aim_dir.angle() if aim_dir.length_squared() > 0.01 else (PI if flip_h else 0.0)
	var swing_dir: float = -1.0 if (combo_step == 2) else 1.0
	var span: float = 2.45 if combo_step >= 3 else 1.85
	var p_clamped: float = clampf(progress, 0.0, 1.0)
	var ease_s: float = 0.0
	if p_clamped < 0.28:
		# Pha giương vũ khí lấy đà (windup)
		ease_s = -0.18 * sin((p_clamped / 0.28) * PI * 0.5)
	else:
		# Pha chém bùng tốc mượt (ease-out cubic)
		var st_t: float = (p_clamped - 0.28) / 0.72
		ease_s = 1.0 - pow(1.0 - st_t, 3.0)

	var ang: float = base_ang + f_sign * swing_dir * lerpf(-span * 0.54, span * 0.54, ease_s)
	var grip_x: float = float(state.get("weapon_grip_x", -20.0))
	var sc: float = float(state.get("weapon_held_scale", 1.05))
	hw.centered = false
	hw.offset = Vector2(grip_x, -18.0)
	hw.flip_h = false
	hw.flip_v = (cos(ang) < 0.0)
	var hand_base: Vector2 = Vector2(f_sign * 13.0, -34.0)
	if body_frame >= 0:
		var fa: Vector2 = get_face_anchor("attack", body_frame, flip_h)
		hand_base = Vector2(fa.x + f_sign * 6.0, fa.y + 14.0)
	hw.position = hand_base + Vector2(cos(ang), sin(ang)) * 10.0
	hw.rotation = ang
	var stretch: float = 1.10 if (p_clamped >= 0.28 and p_clamped <= 0.65) else 1.0
	hw.scale = Vector2(sc * stretch, sc)
	if bool(state.get("rainbow_weapon", false)):
		var t_sec: float = float(Time.get_ticks_msec()) * 0.001
		hw.modulate = Color.from_hsv(fmod(t_sec * 0.45, 1.0), 0.24, 1.15)
	else:
		hw.modulate = Color(1.08, 1.08, 1.08, 1.0)


## Cập nhật Áo Choàng (4 mẫu riêng), Mũ Trùm / Kim Quan (bám tọa độ đầu theo từng frame Cast/Dash), Dây Chuyền, Ngọc Bội & Dược Đỉnh.
static func update_overlays(
	nodes: Dictionary,
	state: Dictionary,
	flip_h: bool,
	is_moving: bool,
	is_dash: bool,
	t_sec: float,
	show_floating: bool,
	is_outfit_sheet: bool = true,
	anim_mode: String = "",
	body_frame: int = 0
) -> void:
	var f_sign: float = -1.0 if flip_h else 1.0
	var mode: String = anim_mode if anim_mode != "" else ("dash" if is_dash else ("run" if is_moving else "idle"))
	var face_pos: Vector2 = get_face_anchor(mode, body_frame, flip_h)
	var is_dynamic_pose: bool = (mode == "attack" or mode == "cast" or mode.begins_with("cast_") or mode == "dash")

	# 1. Áo Choàng (4 mẫu pixel art riêng)
	var cape: Sprite2D = nodes.get("cape", null) as Sprite2D
	if cape != null:
		var has_cape: bool = bool(state.get("has_cape", false)) and (not bool(state.get("hide_cape", false)))
		# Áo đã vẽ liền áo choàng trên 3 sheet thật Idle/Run/Attack (baked_cloak = true trong equipment.json) -> chỉ hiện cape rời khi Cast/Dash!
		var hide_baked_cloak: bool = (is_outfit_sheet and bool(state.get("baked_cloak", false)))
		var want_cape: bool = has_cape and (not hide_baked_cloak)
		cape.visible = want_cape
		if want_cape:
			var ctex: Texture2D = state.get("cape_tex", null) as Texture2D
			if ctex != null and cape.texture != ctex:
				cape.texture = ctex
			if ctex != null and ctex.get_height() > 0 and float(ctex.get_width()) / float(ctex.get_height()) >= 2.6:
				cape.hframes = 4
				cape.vframes = 1
				cape.frame = int(floor(t_sec * (10.5 if is_moving else 4.2))) % 4
				cape.offset = Vector2(-64.0, -14.0)
				cape.scale = Vector2(0.68, 0.70)
			else:
				cape.hframes = 1
				cape.vframes = 1
				cape.offset = Vector2(-32.0, -6.0)
				cape.scale = Vector2(0.86, 0.90)
			cape.flip_h = flip_h
			var sway: float = sin(t_sec * (10.5 if is_moving else 3.2)) * (0.14 if is_moving else 0.045)
			var trailing_rot: float = -f_sign * (0.34 if is_dash else (0.18 if is_moving else 0.05))
			cape.rotation = trailing_rot + sway
			if is_dynamic_pose:
				cape.position = Vector2(face_pos.x - f_sign * 9.0, face_pos.y + 2.0 + sin(t_sec * 3.5) * 1.0)
			else:
				cape.position = Vector2(-f_sign * (6.0 if is_moving else 3.0), -47.0 + sin(t_sec * 3.5) * 1.2)
			var ct: Color = state.get("cape_tint_col", Color.WHITE) as Color
			cape.modulate = Color(ct.r, ct.g, ct.b, 0.96)

	# 2. Mũ Trùm / Kim Quan bám đỉnh đầu từng frame chỉ trong các pha Cast / Dash (hoặc tôn trọng nút Ẩn Mũ)
	var head: Sprite2D = nodes.get("head", null) as Sprite2D
	if head != null:
		var htex: Texture2D = state.get("head_overlay_tex", null) as Texture2D
		var want_head: bool = (not bool(state.get("hide_head", false))) and (not is_outfit_sheet) and (htex != null)
		head.visible = want_head
		if want_head:
			if head.texture != htex:
				head.texture = htex
			head.flip_h = flip_h
			var hmode: String = str(state.get("head_overlay_mode", ""))
			var h_norm: float = clampf(48.0 / maxf(48.0, float(htex.get_height())), 0.45, 1.0)
			if hmode == "crown":
				head.position = Vector2(face_pos.x - f_sign * 2.0, face_pos.y - 23.0)
				head.scale = Vector2(0.76 * h_norm, 0.76 * h_norm)
			else:
				head.position = Vector2(face_pos.x - f_sign * 4.0, face_pos.y - 7.0)
				head.scale = Vector2(0.92 * h_norm, 0.92 * h_norm)

	# 3. Mặt Dây Chuyền pixel art mini trước cổ áo (bám cổ áo theo từng frame khi Attack/Cast/Dash!)
	var neck: Sprite2D = nodes.get("necklace", null) as Sprite2D
	if neck != null:
		var ntex: Texture2D = state.get("necklace_tex", null) as Texture2D
		var want_neck: bool = bool(state.get("has_necklace", false)) and (ntex != null)
		neck.visible = want_neck
		if want_neck:
			if neck.texture != ntex:
				neck.texture = ntex
			var n_sc: float = 0.28 * clampf(56.0 / maxf(56.0, float(ntex.get_height())), 0.45, 1.0)
			neck.scale = Vector2(n_sc, n_sc)
			if is_dynamic_pose:
				neck.position = Vector2(face_pos.x - f_sign * 2.0, face_pos.y + 8.0)
			else:
				neck.position = Vector2(f_sign * 3.0, -44.0 + sin(t_sec * 3.6) * 0.7)
			var np: float = 1.02 + 0.10 * sin(t_sec * 4.8)
			neck.modulate = Color(np, np, np, 0.95)

	# 4. Ngọc Bội pixel art mini bay nhẹ bên hông/vai (tắt cùng phụ kiện bay nếu người chơi chọn tắt trong [ESC])
	var pend: Sprite2D = nodes.get("pendant", null) as Sprite2D
	if pend != null:
		var ptex: Texture2D = state.get("pendant_tex", null) as Texture2D
		var want_pend: bool = show_floating and bool(state.get("has_pendant", false)) and (ptex != null)
		pend.visible = want_pend
		if want_pend:
			if pend.texture != ptex:
				pend.texture = ptex
			var p_sc: float = 0.42 * clampf(56.0 / maxf(56.0, float(ptex.get_height())), 0.45, 1.0)
			pend.scale = Vector2(p_sc, p_sc)
			var p_style: String = str(state.get("pendant_style", "jade_orb"))
			if p_style == "lotus_pad":
				pend.position = Vector2(f_sign * 23.0, -26.0 + sin(t_sec * 3.0) * 3.2)
			else:
				pend.position = Vector2(f_sign * 25.0, -52.0 + sin(t_sec * 3.1) * 3.8)
			pend.rotation = sin(t_sec * 2.4) * 0.10
			var pp: float = 1.04 + 0.10 * sin(t_sec * 4.5)
			pend.modulate = Color(pp, pp, pp, 0.96)

	# 5. Hư Ảnh Dược Đỉnh bay bên vai đối diện Tiểu Y
	var caul: Sprite2D = nodes.get("cauldron", null) as Sprite2D
	if caul != null:
		var want_caul: bool = show_floating and bool(state.get("has_cauldron", false)) and (state.get("cauldron_tex", null) != null)
		caul.visible = want_caul
		if want_caul:
			var ctex: Texture2D = state["cauldron_tex"] as Texture2D
			if caul.texture != ctex:
				caul.texture = ctex
			var c_sc: float = 0.56 * clampf(56.0 / maxf(56.0, float(ctex.get_height())), 0.45, 1.0)
			caul.scale = Vector2(c_sc, c_sc)
			var side_x: float = 34.0 if flip_h else -34.0
			caul.position = Vector2(side_x + cos(t_sec * 1.9) * 3.5, -48.0 + sin(t_sec * 2.8) * 5.0)
			caul.rotation = sin(t_sec * 2.1) * 0.06

	# 6. Ấn Phù Nạp Giới đeo tay (khi Đợt 2 bổ sung sprite ấn phù ring_seal_tex)
	var rseal: Sprite2D = nodes.get("ring_seal", null) as Sprite2D
	if rseal != null:
		var rtex: Texture2D = state.get("ring_seal_tex", null) as Texture2D
		var want_rs: bool = bool(state.get("has_ring", false)) and (rtex != null)
		rseal.visible = want_rs
		if want_rs:
			if rseal.texture != rtex:
				rseal.texture = rtex
			var r_sc: float = 0.36 * clampf(56.0 / maxf(56.0, float(rtex.get_height())), 0.45, 1.0)
			rseal.scale = Vector2(r_sc, r_sc)
			rseal.position = Vector2(f_sign * 16.0, -34.0 + sin(t_sec * 3.8) * 1.5)
			rseal.rotation = t_sec * 1.6
			var r_col: Color = state.get("ring_col", Color("#93C5FD")) as Color
			rseal.modulate = Color(r_col.r, r_col.g, r_col.b, 0.92)


## Đồng bộ các lớp Spritesheet Modular 4x4 (Legs / Boots / Chest / Gloves) bám khít theo khung hình của BodySprite!
static func update_modular_layers(nodes: Dictionary, state: Dictionary, body_sprite: Sprite2D, anim_mode: String = "idle", t_sec: float = 0.0) -> void:
	if body_sprite == null or nodes.is_empty():
		return
	var layers: Array = [
		["legs_layer", "mod_legs_tex", "legs_col"],
		["boots_layer", "mod_boots_tex", "boots_col"],
		["chest_layer", "mod_chest_tex", "robe_col"],
		["gloves_layer", "mod_gloves_tex", "gloves_col"]
	]
	for item_v in layers:
		var item: Array = item_v as Array
		var sp: Sprite2D = nodes.get(str(item[0]), null) as Sprite2D
		if sp == null:
			continue
		var tex: Texture2D = state.get(str(item[1]), null) as Texture2D
		if tex == null or body_sprite.texture == null:
			sp.visible = false
			continue
		# Tự chọn biến thể theo trạng thái (_run / _attack / _cast) nếu có trên đĩa; tránh đắp overlay Idle lên dáng Chạy/Đánh bị lệch!
		var base_rp: String = tex.resource_path
		if base_rp != "" and anim_mode != "idle":
			var p_suffix: String = "cast" if (anim_mode.begins_with("cast") or anim_mode == "dash") else anim_mode
			var cand_p: String = base_rp.get_basename() + "_" + p_suffix + ".png"
			var cand_t: Texture2D = _get_tex(cand_p)
			if cand_t != null:
				tex = cand_t
			else:
				sp.visible = false
				continue
		var body_sz: Vector2 = body_sprite.texture.get_size()
		var tex_sz: Vector2 = tex.get_size()
		if tex_sz.x <= 1.0 or tex_sz.y <= 1.0 or body_sz.x <= 1.0:
			sp.visible = false
			continue
		# Toàn bộ lớp Modular 4x4 (512x512: Legs / Boots / Chest / Gloves) chỉ khớp phôi Base 512x512 (4x4);
		# tránh đè trùng (và cắt nhầm vframes=2 thành 2 cặp chân xếp dọc!) lên 13 bộ Skin hoàn chỉnh / Transmog (384x192 4x2 vốn đã vẽ sẵn chân/giày/tay & nhuộm qua Shader).
		if tex_sz != body_sz or body_sprite.hframes != 4 or body_sprite.vframes != 4:
			sp.visible = false
			continue
		sp.visible = true
		if sp.texture != tex:
			sp.texture = tex
		sp.hframes = body_sprite.hframes
		sp.vframes = body_sprite.vframes
		sp.frame = clampi(body_sprite.frame, 0, maxi(0, sp.hframes * sp.vframes - 1))
		sp.flip_h = body_sprite.flip_h
		sp.centered = body_sprite.centered
		sp.offset = body_sprite.offset
		sp.position = body_sprite.position
		sp.scale = body_sprite.scale
		var tint_col: Color = state.get(str(item[2]), Color.WHITE) as Color
		sp.modulate = Color(tint_col.r, tint_col.g, tint_col.b, 1.0)
	var _unused_anim: String = anim_mode
	var _unused_t: float = t_sec


## Chuẩn hóa tỷ lệ hiển thị thế giới cho Hero (96px cũ = 1.0x; 128px mới = 0.75x để nét hơn nhưng đúng chiều cao nhân vật!).
static func get_normalized_body_scale(meta: Dictionary, kind: String = "square") -> float:
	var cell_h: int = maxi(1, int(meta.get("cell_h", 96)))
	if kind == "player_attack":
		if cell_h >= 184:
			return clampf(152.0 / float(cell_h), 0.55, 1.0)
		return 1.0
	if cell_h >= 120:
		return clampf(96.0 / float(cell_h), 0.55, 1.0)
	return 1.0


## Vẽ các chi tiết hào quang / trận pháp / Ma Hạch trực tiếp bằng 2D draw (60–144 FPS, an toàn không ghi đè transform của Preview):
static func draw_gear_details(
	canvas: CanvasItem,
	state: Dictionary,
	back_weapon_sprite: Sprite2D,
	cauldron_sprite: Sprite2D,
	flip_h: bool,
	is_moving: bool,
	is_attacking: bool,
	t_sec: float,
	show_floating: bool,
	held_weapon_sprite: Sprite2D = null,
	pendant_sprite: Sprite2D = null,
	necklace_sprite: Sprite2D = null
) -> void:
	var f_sign: float = -1.0 if flip_h else 1.0

	# 1. Hào quang cường hóa (+5/+10/+15) & 3 viên Ma Hạch trên Vũ Khí (cả khi đeo sau lưng LẪN khi cầm chém trên tay!)
	if bool(state.get("has_weapon", false)):
		var active_wpn: Sprite2D = null
		var along_sign: float = f_sign
		var blade_start: float = -28.0
		var blade_end: float = 28.0
		if held_weapon_sprite != null and held_weapon_sprite.visible:
			active_wpn = held_weapon_sprite
			along_sign = 1.0
			blade_start = 8.0
			blade_end = 68.0
		elif back_weapon_sprite != null and back_weapon_sprite.visible:
			active_wpn = back_weapon_sprite
		if active_wpn != null:
			var w_pos: Vector2 = active_wpn.position
			var w_rot: float = active_wpn.rotation
			var w_dir := Vector2(cos(w_rot), sin(w_rot))
			var enh: int = int(state.get("weapon_enhance", 0))
			if enh >= 5:
				var r_col: Color = state.get("weapon_rarity_col", Color("#FFD166")) as Color
				var glow_a: float = clampf(0.18 + float(enh) * 0.03, 0.22, 0.62) * (0.82 + 0.18 * sin(t_sec * 5.2))
				canvas.draw_line(w_pos + w_dir * blade_start, w_pos + w_dir * blade_end, Color(r_col.r, r_col.g, r_col.b, glow_a), 9.0 if enh >= 10 else 5.5)
			var cores: Array = state.get("core_colors", [])
			for ci in range(mini(3, cores.size())):
				var c_col: Color = cores[ci] as Color
				var offset_d: float = (22.0 + float(ci) * 14.0) if active_wpn == held_weapon_sprite else (along_sign * (-4.0 + float(ci) * 12.0))
				var gem_p: Vector2 = w_pos + w_dir * offset_d
				var p_glow: float = 0.78 + 0.22 * sin(t_sec * 6.0 + float(ci) * 1.7)
				canvas.draw_circle(gem_p, 4.6, Color(c_col.r, c_col.g, c_col.b, 0.42 * p_glow))
				canvas.draw_circle(gem_p, 2.3, Color(c_col.r, c_col.g, c_col.b, 0.96))
				canvas.draw_circle(gem_p, 1.0, Color(1.0, 1.0, 1.0, 0.95))

	# 2. Vầng lửa miệng đỉnh & Trận pháp luyện đan mini xoay bên dưới đáy Hư Ảnh Dược Đỉnh
	if show_floating and bool(state.get("has_cauldron", false)) and cauldron_sprite != null and cauldron_sprite.visible:
		var cp: Vector2 = cauldron_sprite.position + Vector2(0.0, -14.0)
		var fc: Color = state.get("cauldron_flame_col", Color("#FF9F1C")) as Color
		if bool(state.get("rainbow_cauldron", false)):
			fc = Color.from_hsv(fmod(t_sec * 0.45, 1.0), 0.85, 1.0)
		var fp: float = 0.80 + 0.20 * sin(t_sec * 7.2)
		# Trận pháp luyện đan elip dưới đáy đỉnh
		var base_p: Vector2 = cauldron_sprite.position + Vector2(0.0, 13.0)
		var rune_pts := PackedVector2Array()
		for ri in range(17):
			var ra: float = t_sec * 2.0 + float(ri) * (TAU / 16.0)
			rune_pts.append(base_p + Vector2(cos(ra) * 14.0, sin(ra) * 5.2))
		canvas.draw_polyline(rune_pts, Color(fc.r, fc.g, fc.b, 0.52 * fp), 1.4)
		# Lửa đỉnh
		canvas.draw_circle(cp, 9.0 * fp, Color(fc.r, fc.g, fc.b, 0.28))
		canvas.draw_circle(cp, 4.5 * fp, Color(fc.r, fc.g, fc.b, 0.75))
		canvas.draw_circle(cp + Vector2(0, 1), 2.0, Color(1.0, 1.0, 1.0, 0.92))

	# 3. Hào quang tinh tế quanh mặt Dây Chuyền ở cổ áo (bám vị trí GearNecklaceSprite)
	if bool(state.get("has_necklace", false)):
		var nc: Color = state.get("necklace_col", Color("#38BDF8")) as Color
		var n_style: String = str(state.get("necklace_style", "spirit"))
		var np: Vector2 = necklace_sprite.position if (necklace_sprite != null and necklace_sprite.visible) else Vector2(f_sign * 3.0, -44.0)
		var npulse: float = 0.76 + 0.24 * sin(t_sec * 5.0)
		canvas.draw_circle(np, 6.2, Color(nc.r, nc.g, nc.b, 0.28 * npulse))
		if n_style == "frost":
			canvas.draw_line(np + Vector2(-5.5, 0), np + Vector2(5.5, 0), Color(nc.r, nc.g, nc.b, 0.75 * npulse), 1.2)
			canvas.draw_line(np + Vector2(0, -5.5), np + Vector2(0, 5.5), Color(nc.r, nc.g, nc.b, 0.75 * npulse), 1.2)

	# 4. Quang tinh Nạp Giới ở tay trước
	if bool(state.get("has_ring", false)):
		var rc: Color = state.get("ring_col", Color("#93C5FD")) as Color
		if bool(state.get("rainbow_ring", false)):
			rc = Color.from_hsv(fmod(t_sec * 0.42, 1.0), 0.85, 1.0)
		var rp := Vector2(f_sign * 16.0, -34.0 + sin(t_sec * 3.8) * 1.5)
		var rpulse: float = 0.75 + 0.25 * sin(t_sec * 5.8)
		canvas.draw_arc(rp, 4.8, t_sec * 2.5, t_sec * 2.5 + TAU * 0.78, 12, Color(rc.r, rc.g, rc.b, 0.76 * rpulse), 1.6)
		canvas.draw_circle(rp, 1.8, Color(1.0, 1.0, 1.0, 0.88 * rpulse))

	# 5. Hào quang đặc trưng quanh sprite Ngọc Bội (10 kiểu)
	if show_floating and bool(state.get("has_pendant", false)):
		var pc: Color = state.get("pendant_col", Color("#6EE7B7")) as Color
		var p_style: String = str(state.get("pendant_style", "jade_orb"))
		var ppulse: float = 0.80 + 0.20 * sin(t_sec * 4.2)
		var op: Vector2 = pendant_sprite.position if (pendant_sprite != null and pendant_sprite.visible) else Vector2(f_sign * 25.0, -52.0)
		if p_style == "lotus_pad":
			var ring_pts := PackedVector2Array()
			for si in range(29):
				var sa: float = float(si) * (TAU / 28.0)
				ring_pts.append(Vector2(cos(sa) * 30.0, 12.0 + sin(sa) * 13.2))
			canvas.draw_polyline(ring_pts, Color(pc.r, pc.g, pc.b, 0.56 * ppulse), 2.0)
			for li in range(6):
				var la: float = t_sec * 0.9 + float(li) * (TAU / 6.0)
				canvas.draw_circle(Vector2(cos(la) * 30.0, 12.0 + sin(la) * 13.2), 3.0, Color(pc.r, pc.g, pc.b, 0.78 * ppulse))
		elif p_style == "thunder_seal":
			var hex_pts := PackedVector2Array()
			for hi in range(7):
				var ha: float = t_sec * 1.8 + float(hi) * (TAU / 6.0)
				hex_pts.append(op + Vector2(cos(ha), sin(ha)) * 11.0)
			canvas.draw_polyline(hex_pts, Color(pc.r, pc.g, pc.b, 0.85 * ppulse), 1.6)
		elif p_style == "soul_crescent":
			canvas.draw_arc(op, 11.5, -1.2 + sin(t_sec) * 0.25, 2.2 + sin(t_sec) * 0.25, 16, Color(pc.r, pc.g, pc.b, 0.82 * ppulse), 2.0)
		else:
			canvas.draw_circle(op, 11.0 * ppulse, Color(pc.r, pc.g, pc.b, 0.22))
			canvas.draw_arc(op, 11.5, t_sec * 1.8, t_sec * 1.8 + TAU * 0.65, 14, Color(pc.r, pc.g, pc.b, 0.58 * ppulse), 1.4)

	# 6. Cánh gió mini gắn gót Giày Phong Hành & vệt gió khi di chuyển
	if bool(state.get("has_boots", false)):
		var sc: Color = state.get("step_fx_col", Color("#5EEAD4")) as Color
		var wp_a: float = (0.58 + 0.30 * sin(t_sec * 14.0)) if is_moving else (0.36 + 0.14 * sin(t_sec * 4.5))
		var heel := Vector2(-f_sign * 7.0, 6.0)
		var wing_pts := PackedVector2Array([
			heel,
			heel + Vector2(-f_sign * 9.0, -5.0),
			heel + Vector2(-f_sign * 5.0, -1.0),
			heel + Vector2(-f_sign * 10.0, 1.0)
		])
		canvas.draw_polyline(wing_pts, Color(sc.r, sc.g, sc.b, wp_a), 1.8)
		if is_moving:
			var tail_x: float = -f_sign * 16.0
			canvas.draw_line(Vector2(0, 9), Vector2(tail_x, 7), Color(sc.r, sc.g, sc.b, wp_a), 2.2)
			canvas.draw_line(Vector2(-f_sign * 4.0, 12), Vector2(tail_x * 1.35, 11), Color(sc.r, sc.g, sc.b, wp_a * 0.7), 1.6)

	# 7. Ánh kình lực Hộ Uyển / Găng khi đang ra đòn
	if bool(state.get("has_gloves", false)) and is_attacking:
		var gc: Color = state.get("strike_accent_col", Color("#E2E8F0")) as Color
		var gp := Vector2(f_sign * 20.0, -34.0)
		canvas.draw_circle(gp, 9.5, Color(gc.r, gc.g, gc.b, 0.42))
		canvas.draw_circle(gp, 4.0, Color(1.0, 1.0, 1.0, 0.88))

	# 8. Vòng Cộng Hưởng Bộ Trang Bị (11 Sets — kích hoạt khi mang từ 2 hoặc 4 món cùng Set)
	if bool(state.get("set_aura_active", false)):
		var sac: Color = state.get("set_aura_col", Color("#FFD166")) as Color
		var sgc: Color = state.get("set_glow_col", Color("#FFE599")) as Color
		var stier: int = int(state.get("set_aura_tier", 2))
		var spulse: float = 0.72 + 0.28 * sin(t_sec * float(state.get("set_pulse_speed", 3.0)))
		var foot_c := Vector2(0.0, 11.0)
		var ring_r: float = 28.0 if stier >= 4 else 22.0
		var ring_pts := PackedVector2Array()
		for ri in range(25):
			var ang: float = t_sec * 1.1 + float(ri) * (TAU / 24.0)
			ring_pts.append(foot_c + Vector2(cos(ang) * ring_r, sin(ang) * (ring_r * 0.34)))
		canvas.draw_polyline(ring_pts, Color(sac.r, sac.g, sac.b, (0.58 if stier >= 4 else 0.36) * spulse), 1.8 if stier >= 4 else 1.2)
		if stier >= 4:
			for oi in range(3):
				var oa: float = t_sec * 2.2 + float(oi) * (TAU / 3.0)
				var op := foot_c + Vector2(cos(oa) * (ring_r + 3.0), sin(oa) * ((ring_r + 3.0) * 0.34))
				canvas.draw_circle(op, 2.4, Color(sgc.r, sgc.g, sgc.b, 0.90 * spulse))

