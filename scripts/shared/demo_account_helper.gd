extends RefCounted
## Trình khởi tạo Tài khoản & Chế độ Demo Full Tính Năng cho DauPhaMMO:
## - Tạo hồ sơ Viêm Đế [DEMO] mở khóa 100% tính năng để test hiệu ứng 57 Đấu Kỹ, 28 Dị Hỏa,
##   61+ Bản Đồ, 130 Quái/Boss, 8 Bạn Đồng Hành, 10 Trang Bị Đế Phẩm +15, Ngoại Trang & Thành Tựu.
## - Seed an toàn tài khoản `demo` / `demo1234` vào PersistenceStore khi chạy Server với `--seed-demo`.

const DEMO_USERNAME: String = "demo"
const DEMO_PASSWORD: String = "demo1234"
const DEMO_DISPLAY_NAME: String = "Viêm Đế [DEMO]"

const TOP_GEAR_BY_SLOT: Dictionary = {
	"weapon": "wpn_di_hoa_hang_co_xich",
	"armor": "arm_vinh_hang_viem_de_bao",
	"legs": "leg_bi_giap_kho",
	"boots": "boot_phong_hanh_hai",
	"gloves": "glv_ho_thu_am_thiet",
	"necklace": "neck_bang_hoang_tam",
	"pendant": "pend_loi_de_to_phu_an",
	"ring": "ring_da_xa_co_de_gioi",
	"wings": "wing_van_hoa_thai_so_duc",
	"cauldron": "caul_duoc_de_bach_kim_dinh"
}

const EXTRA_BAG_TEMPLATES: Array[String] = [
	"wpn_xich_tinh_lien_luan_hoi",
	"wpn_xich_tao_hoa_thien_mo",
	"wpn_thanh_thiet_kiem",
	"wpn_tinh_cuong_dao",
	"arm_thien_phu_thong_soai_bao",
	"arm_tinh_van_thieu_cac_bao",
	"arm_hai_tam_giap",
	"wing_tinh_lien_song_phung_duc",
	"wing_xe_rach_hu_khong",
	"wing_tu_van_duc",
	"caul_thien_phu_thanh_dinh",
	"caul_ban_thanh_tinh_than_dinh"
]


static func build_full_demo_profile(peer_id: int = 1, zone_id_override: String = "") -> PlayerProfile:
	var prof := PlayerProfile.new()
	prof.peer_id = peer_id
	prof.account_name = DEMO_USERNAME
	prof.display_name = DEMO_DISPLAY_NAME
	prof.element_id = "hoa"
	prof.outfit_id = "outfit_viem_de"
	apply_demo_kit(prof, zone_id_override)
	return prof


static func apply_demo_kit(prof: PlayerProfile, zone_id_override: String = "") -> void:
	if prof == null:
		return

	# 1. Cảnh giới Viêm Đế + Đế Cảnh Linh Hồn + Tài nguyên test không giới hạn
	prof.realm_index = 12
	prof.stage = PlayerProfile.get_realm_max_stage(12)
	prof.exp = 0
	prof.alchemist_soul_bonus = 3500.0
	prof.pills_crafted_count = 36
	prof.gold = maxi(prof.gold, 999999999)
	prof.enhance_stones = maxi(prof.enhance_stones, 9999)
	prof.tinh_hoa_nang = maxi(prof.tinh_hoa_nang, 99999)
	prof.tower_best_floor = maxi(prof.tower_best_floor, 99)
	prof.boss_rush_best_rank = "SSS"
	prof.boss_rush_clears = maxi(prof.boss_rush_clears, 20)
	prof.world_boss_kills_count = maxi(prof.world_boss_kills_count, 50)
	prof.territory_captures_count = maxi(prof.territory_captures_count, 10)
	prof.arena_elo = maxi(prof.arena_elo, 2400)

	# 2. Cờ Sandbox / GM: mở full 57 skill, full 61+ map, mặc định bật 0s CD & Free Khí để test nhanh
	prof.story_flags["demo_sandbox"] = true
	prof.story_flags["demo_all_skills"] = true
	prof.story_flags["gm_unlock_all_maps"] = true
	if not prof.story_flags.has("gm_no_cd"):
		prof.story_flags["gm_no_cd"] = true
	if not prof.story_flags.has("gm_god_mode"):
		prof.story_flags["gm_god_mode"] = false

	# 3. Toàn bộ 28 Dị Hỏa / Thú Hỏa
	prof.owned_flames.clear()
	for fl_v in MmoDatabase.flames_ordered:
		if fl_v is Dictionary:
			var fid: String = str((fl_v as Dictionary).get("id", ""))
			if fid != "" and not prof.owned_flames.has(fid):
				prof.owned_flames.append(fid)
	if prof.owned_flames.is_empty():
		prof.owned_flames = ["pham_hoa"]
	prof.active_flame_id = "di_hoa_01_de_viem" if prof.owned_flames.has("di_hoa_01_de_viem") else str(prof.owned_flames[0])

	# 4. Toàn bộ 8 Bạn Đồng Hành / Khôi Lỗi
	prof.owned_companions.clear()
	for c_v in MmoDatabase.COMPANION_DEFS:
		if c_v is Dictionary:
			var cid: String = str((c_v as Dictionary).get("id", ""))
			if cid != "" and not prof.owned_companions.has(cid):
				prof.owned_companions.append(cid)
	if prof.owned_companions.has("comp_tu_nghien_co_long"):
		prof.active_companion_id = "comp_tu_nghien_co_long"
	elif not prof.owned_companions.is_empty():
		prof.active_companion_id = str(prof.owned_companions[0])

	# 5. Toàn bộ 12 Thành Tựu, Danh Hiệu & 6 Khung Chân Dung
	prof.unlocked_frames.clear()
	for f_v in MmoDatabase.AVATAR_FRAME_DEFS:
		if f_v is Dictionary:
			var fr_id: String = str((f_v as Dictionary).get("id", ""))
			if fr_id != "" and not prof.unlocked_frames.has(fr_id):
				prof.unlocked_frames.append(fr_id)
	if prof.unlocked_frames.has("frame_viem_de"):
		prof.active_frame_id = "frame_viem_de"
	elif not prof.unlocked_frames.is_empty():
		prof.active_frame_id = str(prof.unlocked_frames[0])

	for a_v in MmoDatabase.ACHIEVEMENT_DEFS:
		if a_v is Dictionary:
			var ad: Dictionary = a_v as Dictionary
			var aid: String = str(ad.get("id", ""))
			if aid != "":
				prof.unlocked_achievements[aid] = true
			var trew: String = str(ad.get("title_reward", ""))
			if trew != "" and not prof.unlocked_titles.has(trew):
				prof.unlocked_titles.append(trew)
	if prof.active_title == "" and not prof.unlocked_titles.is_empty():
		prof.active_title = str(prof.unlocked_titles[prof.unlocked_titles.size() - 1])

	# 6. Trang bị 10 Ô Đế Phẩm +15 & Khảm 3 Ma Hạch cấp cao + Đồ phụ đổi ngoại hình
	prof.equipped_gear.clear()
	for slot_id in TOP_GEAR_BY_SLOT.keys():
		var tid: String = str(TOP_GEAR_BY_SLOT[slot_id])
		var inst: Dictionary = EquipmentSystem.roll_equipment_instance(tid, "de")
		if not inst.is_empty():
			inst["enhance"] = EquipmentSystem.MAX_ENHANCE_LEVEL
			prof.equipped_gear[slot_id] = inst

	prof.weapon_core_sockets = ["core_hoa_1", "core_hoa_3", "core_moc_2"]
	var top_cores: Array[String] = []
	for item_k in MmoDatabase.items_by_id.keys():
		var idef: Dictionary = MmoDatabase.items_by_id[item_k] as Dictionary
		if str(idef.get("type", "")) == "monster_core":
			top_cores.append(str(item_k))
	top_cores.sort_custom(func(a: String, b: String) -> bool:
		var ta: int = int((MmoDatabase.items_by_id[a] as Dictionary).get("tier", 1))
		var tb: int = int((MmoDatabase.items_by_id[b] as Dictionary).get("tier", 1))
		return ta > tb
	)
	for s_i in range(mini(3, top_cores.size())):
		prof.weapon_core_sockets[s_i] = top_cores[s_i]

	prof.gear_bag.clear()
	for extra_tid in EXTRA_BAG_TEMPLATES:
		if prof.gear_bag.size() >= PlayerProfile.MAX_GEAR_BAG:
			break
		var e_inst: Dictionary = EquipmentSystem.roll_equipment_instance(extra_tid, "de")
		if not e_inst.is_empty():
			e_inst["enhance"] = EquipmentSystem.MAX_ENHANCE_LEVEL
			prof.gear_bag.append(e_inst)

	# 7. Toàn bộ Đan Dược, Thảo Dược & Ma Hạch x99
	for item_id_v in MmoDatabase.items_by_id.keys():
		var iid: String = str(item_id_v)
		prof.inventory[iid] = maxi(int(prof.inventory.get(iid, 0)), 99)

	# 8. Mở khóa toàn bộ 61+ Bản Đồ Canon & Đánh dấu đã khám phá
	for zid_v in MmoDatabase.mmo_zone_order:
		var zid: String = str(zid_v)
		if zid != "":
			prof.visited_zones[zid] = true
	prof.main_quest_index = maxi(0, MmoDatabase.memory_quests_list.size())
	for q_v in MmoDatabase.memory_quests_list:
		if q_v is Dictionary:
			var qid: String = str((q_v as Dictionary).get("id", ""))
			if qid != "":
				prof.completed_main_quests[qid] = true

	# 9. Mở khóa toàn bộ 57 Đấu Kỹ (cả 6 Hệ) & Gắn sẵn 4 tuyệt kỹ Đế Giai lên Q/E/R/F
	prof.sync_unlocked_skills_for_realm()
	var demo_slots: Array[String] = [
		"hang_co_di_hoa_lien",
		"hang_co_xich_tram",
		"van_hoa_phan_thuong_khung",
		"di_hoa_quang_truong"
	]
	for i in range(4):
		if MmoDatabase.skills_by_id.has(demo_slots[i]):
			prof.skill_slots[i] = demo_slots[i]

	# 10. Đặt vị trí xuất phát
	var target_zone: String = zone_id_override if (zone_id_override != "" and MmoDatabase.has_zone(zone_id_override)) else MmoDatabase.get_starter_zone_id()
	prof.zone_id = target_zone
	prof.channel_id = 0
	prof.pos = MmoDatabase.resolve_prop_collisions(target_zone, MmoDatabase.get_zone_spawn(target_zone), 20.0)
	prof.recalc_stats(true)


static func ensure_demo_account_in_store(store: PersistenceStore, overwrite_character: bool = false) -> bool:
	if store == null:
		return false
	var uname: String = PersistenceStore.sanitize_username(DEMO_USERNAME)
	if uname.is_empty():
		return false
	var changed: bool = false
	if not store.accounts.has(uname):
		var prof: PlayerProfile = build_full_demo_profile(0)
		var res: Dictionary = store.register_account(uname, DEMO_PASSWORD, prof)
		changed = bool(res.get("ok", false))
	elif overwrite_character:
		var existing_rec: Dictionary = store.accounts[uname] as Dictionary
		var prof_ow: PlayerProfile = build_full_demo_profile(0)
		existing_rec["character"] = prof_ow.to_dict()
		store.accounts[uname] = existing_rec
		store.save_accounts()
		changed = true

	if not bool(store.gm_accounts.get(uname, false)):
		store.gm_accounts[uname] = true
		store.save_admin()
		changed = true
	return changed
