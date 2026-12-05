class_name StoryQuestDirector
extends RefCounted
## Bộ Điều Phối Nhiệm Vụ Chính Theo Mạch Cốt Truyện 11 Chương (96 Mốc Nguyên Tác) — Sprint 2.6:
## - Đảm bảo TOÀN BỘ 96 nhiệm vụ cốt truyện (q01 → q96) đều chơi được trọn vẹn, không bao giờ kẹt (0 soft-lock) trên MMO!
## - Ánh xạ chính xác từng mốc sang: Chương (1..11), NPC phụ trách (!/?), Hộp Thoại nguyên tác (143 role),
##   Boss Cốt Truyện (64 Boss triệu hồi trong Phó Bản Riêng / Co-op `story_<qid>`), Cảnh Giới hoặc Luyện Đan hỗ trợ.
## - Quản lý song song Bảng Ủy Thác Thế Giới Mở lặp lại (Side Bounties).

const BOUNTY_CONTRACTS: Array[Dictionary] = [
	{
		"id": "bounty_son_lang",
		"title": "Ủy Thác: Thanh Trừ Bầy Sơn Lang",
		"objective": "Tiêu diệt 3 Hoang Dã Sơn Lang tại Ma Thú Sơn Mạch.",
		"zone_id": "mmo_ma_thu_son_mach",
		"enemy_id": "hoang_da_son_lang",
		"target_count": 3,
		"reward_exp": 260,
		"reward_gold": 220,
		"reward_stones": 2
	},
	{
		"id": "bounty_son_tru",
		"title": "Ủy Thác: Săn Thiết Bối Sơn Trư",
		"objective": "Tiêu diệt 3 Thiết Bối Sơn Trư tại Ma Thú Sơn Mạch.",
		"zone_id": "mmo_ma_thu_son_mach",
		"enemy_id": "thiet_boi_son_tru",
		"target_count": 3,
		"reward_exp": 340,
		"reward_gold": 280,
		"reward_stones": 3
	},
	{
		"id": "bounty_su_vuong",
		"title": "Truy Nã Boss: Tiểu Tử Tinh Dực Sư Vương",
		"objective": "Hợp lực hạ World Boss [Tiểu Tử Tinh Dực Sư Vương] tại Ma Thú Sơn Mạch.",
		"zone_id": "mmo_ma_thu_son_mach",
		"enemy_id": "tieu_tu_tinh_su_boss",
		"target_count": 1,
		"reward_exp": 750,
		"reward_gold": 620,
		"reward_stones": 6
	},
	{
		"id": "bounty_hac_giac_dao_khach",
		"title": "Ủy Thác Hắc Giác: Dẹp Ác Đồ Hắc Ấn",
		"objective": "Tiêu diệt 3 Ác Đồ Hắc Ấn hoặc Huyết Y Đạo Khách tại Hắc Giác Vực.",
		"zone_id": "mmo_hac_giac_vuc",
		"enemy_id": "ac_do_hac_an",
		"target_count": 3,
		"reward_exp": 580,
		"reward_gold": 480,
		"reward_stones": 4
	},
	{
		"id": "bounty_pham_lang",
		"title": "Truy Nã Boss: Thiếu Tông Chủ Phạm Lăng",
		"objective": "Hạ World Boss [Phạm Lăng] giữa chiến trường Tự Do PK Hắc Giác Vực.",
		"zone_id": "mmo_hac_giac_vuc",
		"enemy_id": "pham_lang_boss",
		"target_count": 1,
		"reward_exp": 1250,
		"reward_gold": 980,
		"reward_stones": 10
	}
]

# Ánh xạ trực tiếp các mốc cốt truyện tiêu biểu sang NPC, Dialogue Role và Boss Cốt Truyện tương ứng
const QUEST_OVERRIDES: Dictionary = {
	# === CHƯƠNG 01: Ô THẢN THÀNH ===
	"q01_dai_sanh_tu_hon": { "ch": 1, "npc": "npc_nap_lan", "zone": "mmo_o_than_thanh", "role": "story_tu_hon" },
	"q02_thuc_tinh_duoc_lao": { "ch": 1, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "story_duoc_lao" },
	"q03_luyen_truc_co_linh_dich": { "ch": 1, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "story_duoc_lao", "pill": "pill_truc_co_linh_dich" },
	"q04_dau_gia_me_dac_nhi": { "ch": 1, "npc": "npc_nha_phi", "zone": "mmo_o_than_thanh", "role": "shop_nha_phi" },
	"q05_ty_thi_tieu_ngoc": { "ch": 1, "npc": "npc_huan_nhi", "zone": "mmo_o_than_thanh", "role": "story_huan_nhi", "boss": "tieu_ngoc_boss" },
	"q06_le_thanh_nien_tieu_ninh": { "ch": 1, "npc": "npc_nhuoc_lam", "zone": "mmo_o_than_thanh", "role": "story_nhuoc_lam", "boss": "tieu_ninh_boss" },
	"q07_dot_pha_dau_gia": { "ch": 1, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "story_duoc_lao" },
	"q08_am_sat_lieu_tich": { "ch": 1, "npc": "npc_tieu_chien", "zone": "mmo_o_than_thanh", "role": "story_tieu_chien", "boss": "lieu_tich_boss" },
	"q09_diet_gia_liet_ao": { "ch": 1, "npc": "npc_tieu_chien", "zone": "mmo_o_than_thanh", "role": "story_tieu_chien", "boss": "gia_liet_ao_boss" },
	# === CHƯƠNG 02: MA THÚ SƠN MẠCH ===
	"q10_thanh_son_tieu_y_tien": { "ch": 2, "npc": "npc_tieu_y_tien", "zone": "mmo_ma_thu_son_mach", "role": "story_tieu_y_tien" },
	"q11_huyen_nhai_tu_van_duc": { "ch": 2, "npc": "npc_tieu_y_tien", "zone": "mmo_ma_thu_son_mach", "role": "story_tieu_y_tien", "boss": "thach_khoi_boss" },
	"q12_bo_suoi_van_chi": { "ch": 2, "npc": "npc_van_chi", "zone": "mmo_ma_thu_son_mach", "role": "story_van_chi" },
	"q13_hang_su_vuong_tu_hoa": { "ch": 2, "npc": "npc_van_chi", "zone": "mmo_ma_thu_son_mach", "role": "story_van_chi", "boss": "tieu_tu_tinh_su_boss" },
	"q14_giai_vay_muc_luc": { "ch": 2, "npc": "npc_tieu_y_tien", "zone": "mmo_ma_thu_son_mach", "role": "story_muc_luc_intro", "boss": "muc_luc_boss" },
	"q15_quyet_tu_muc_xa_u_lan": { "ch": 2, "npc": "npc_tieu_y_tien", "zone": "mmo_ma_thu_son_mach", "role": "story_tieu_y_tien_farewell", "boss": "muc_xa_boss" },
	# === CHƯƠNG 03: SA MẠC THÁP QUA NHĨ ===
	"q16_thach_mac_tieu_dinh_le": { "ch": 3, "npc": "npc_hai_ba_dong", "zone": "mmo_ma_thu_son_mach", "role": "story_tieu_dinh" },
	"q17_bang_hoang_hai_ba_dong": { "ch": 3, "npc": "npc_hai_ba_dong", "zone": "mmo_ma_thu_son_mach", "role": "story_hai_ba_dong", "boss": "hai_ba_dong_boss" },
	"q18_thanh_lan_dia_huyet": { "ch": 3, "npc": "npc_hai_ba_dong", "zone": "mmo_ma_thu_son_mach", "role": "story_thanh_lan", "boss": "hoa_linh_xa_boss" },
	"q19_thanh_thanh_xa_nhan": { "ch": 3, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "story_van_van_ch03", "boss": "mac_ba_tu_boss" },
	"q20_than_dien_my_do_toa": { "ch": 3, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "story_my_do_toa", "boss": "co_ha_boss" },
	"q21_thon_phe_di_hoa_lien": { "ch": 3, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "story_devour_thanh_lien" },
	# === CHƯƠNG 04: GIA MÃ ĐẾ ĐÔ & ƯỚC HẸN 3 NĂM ===
	"q22_dot_pha_dai_dau_su": { "ch": 4, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "ch04_duoc_lao_sleep" },
	"q23_mac_gia_pha_ach": { "ch": 4, "npc": "npc_hai_ba_dong", "zone": "mmo_ma_thu_son_mach", "role": "ch04_hai_ba_dong_mac_gia", "boss": "mac_thua_boss" },
	"q24_de_do_nham_kieu": { "ch": 4, "npc": "npc_nha_phi", "zone": "mmo_o_than_thanh", "role": "ch04_nha_phi_de_do", "boss": "moc_chien_boss" },
	"q25_nap_lan_khu_doc": { "ch": 4, "npc": "npc_hai_ba_dong", "zone": "mmo_ma_thu_son_mach", "role": "ch04_nap_lan_kiet" },
	"q26_dan_hoi_gia_ma": { "ch": 4, "npc": "npc_nha_phi", "zone": "mmo_o_than_thanh", "role": "ch04_phap_ma" },
	"q27_uoc_hen_ba_nam": { "ch": 4, "npc": "npc_nap_lan", "zone": "mmo_o_than_thanh", "role": "ch04_uoc_hen_reveal", "boss": "nap_lan_yen_nhien_boss" },
	"q28_van_yen_nu_vuong": { "ch": 4, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "ch04_medusa_break_array", "boss": "van_lang_boss" },
	"q29_bi_kich_tieu_gia": { "ch": 4, "npc": "npc_tieu_chien", "zone": "mmo_o_than_thanh", "role": "ch04_tieu_dinh_ruins" },
	"q30_huyet_nhiem_van_lam": { "ch": 4, "npc": "npc_van_chi", "zone": "mmo_ma_thu_son_mach", "role": "ch04_van_van_summit", "boss": "van_lang_boss" },
	"q31_tran_quy_quan": { "ch": 4, "npc": "npc_van_chi", "zone": "mmo_ma_thu_son_mach", "role": "ch04_van_van_summit", "boss": "van_son_phan_than_boss" },
	# === CHƯƠNG 05: HẮC GIÁC VỰC & NGOẠI VIỆN GIÀ NAM ===
	"q32_ch05_dot_pha_dau_linh": { "ch": 5, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "ch05_duoc_lao_hac_an" },
	"q33_ch05_hem_nui_hac_phong": { "ch": 5, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "ch05_hem_nui_guide", "boss": "van_phan_boss" },
	"q34_ch05_rung_dem_huyet_vu": { "ch": 5, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "ch05_thai_lan_huyet_vu", "boss": "pham_lang_boss" },
	"q35_ch05_hac_an_dau_gia": { "ch": 5, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "ch05_duoc_lao_hac_an" },
	"q36_ch05_hoa_binh_huan_nhi": { "ch": 5, "npc": "npc_huan_nhi", "zone": "mmo_o_than_thanh", "role": "ch06_huan_nhi_ban_mon" },
	"q37_ch05_ty_thi_ngo_hao": { "ch": 5, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_ngo_hao_ban_mon", "boss": "ngo_hao_boss" },
	"q38_ch05_tang_thu_cac": { "ch": 5, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_ngo_hao_ban_mon" },
	"q39_ch05_nhap_noi_vien": { "ch": 5, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_ngo_hao_ban_mon", "boss": "la_hau_boss" },
	# === CHƯƠNG 06: NỘI VIỆN & THIÊN PHẦN LUYỆN KHÍ THÁP ===
	"q40_ch06_lap_ban_mon": { "ch": 6, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_han_nhan_ban_mon", "boss": "bach_thanh_boss" },
	"q41_ch06_tu_nghien_dia_tam": { "ch": 6, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_huan_nhi_ban_mon", "boss": "tuyet_ma_thien_vien_boss" },
	"q42_ch06_luyen_dia_linh_dan": { "ch": 6, "npc": "npc_duoc_lao", "zone": "mmo_o_than_thanh", "role": "story_duoc_lao", "pill": "pill_dia_linh_dan" },
	"q43_ch06_cuong_bang_lieu_kinh": { "ch": 6, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_ngo_hao_ban_mon", "boss": "lieu_kinh_boss" },
	"q44_ch06_thien_phan_tinh_hoa": { "ch": 6, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_huan_nhi_ban_mon", "boss": "van_lac_tam_viem_boss" },
	"q45_ch06_van_lac_boi_phan": { "ch": 6, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_huan_nhi_ban_mon", "boss": "van_lac_tam_viem_boss" },
	"q46_ch06_dung_nham_luu_ly": { "ch": 6, "npc": "npc_my_do_toa", "zone": "mmo_hac_giac_vuc", "role": "story_my_do_toa" },
	"q47_ch06_han_phong_chot_ch06": { "ch": 6, "npc": "npc_to_thien", "zone": "mmo_hac_giac_vuc", "role": "ch06_ngo_hao_ban_mon", "boss": "han_phong_boss" }
}

# Các Boss gắn với các mốc Chương 07 → 11 (tự động nhận diện theo từ khóa ID/Title nếu không có trong QUEST_OVERRIDES)
const KEYWORD_BOSS_MAP: Array = [
	["van_son", "van_son_boss"],
	["vu_ho_phap", "vu_ho_phap_boss"],
	["nhan_lac_thien", "nhan_lac_thien_boss"],
	["hat_tat_nham", "hat_tat_nham_boss"],
	["han_phong_dau_tong", "han_phong_dau_tong_boss"],
	["dia_ma", "dia_ma_lao_quy_boss"],
	["phi_thien", "phi_thien_boss"],
	["vuong_tran", "vuong_tran_boss"],
	["phuong_thanh", "phuong_thanh_nhi_boss"],
	["bang_ha", "bang_ha_thanh_hai_boss"],
	["cuu_long", "cuu_long_loi_cuong_boss"],
	["mo_cot", "mo_cot_lao_nhan_boss"],
	["tam_thien", "tam_thien_diem_viem_boss"],
	["vong_hon", "trich_tinh_lao_quy_boss"],
	["hac_bach", "hac_bach_thien_ton_boss"],
	["hoa_tong", "yeu_hoa_ta_quan_boss"],
	["di_tich", "tan_hon_tao_hoa_boss"],
	["co_long", "bac_long_vuong_boss"],
	["co_yeu", "co_yeu_do_thong_boss"],
	["huyet_dao", "huyet_dao_thanh_gia_boss"],
	["viem_minh", "su_thien_cuu_thien_ton_boss"],
	["hon_ngoc", "hon_ngoc_ban_thanh_boss"],
	["ac_niem", "ac_niem_dau_de_boss"],
	["thien_minh", "thien_minh_lao_yeu_boss"],
	["hoang_tuyen", "hoang_tuyen_yeu_thanh_boss"],
	["nhan_dien", "pho_dien_chu_nhan_dien_boss"],
	["tinh_lien", "tinh_lien_yeu_hoa_boss"],
	["hon_diet_sinh", "hon_diet_sinh_boss"],
	["hon_hu_tu", "hon_hu_tu_boss"],
	["duoc_gioi", "hu_vo_thon_viem_boss"],
	["tang_thien", "tu_ma_thanh_boss"],
	["de_pham_so_dan", "de_pham_so_dan_boss"],
	["song_de", "hon_thien_de_boss"],
	["dai_thien", "vo_to_lam_dong_boss"]
]


static func get_chapter_for_quest(qdef: Dictionary, q_idx: int) -> int:
	if qdef.has("arc_num"):
		return int(qdef.get("arc_num", 1))
	var qid: String = str(qdef.get("id", ""))
	if QUEST_OVERRIDES.has(qid):
		return int((QUEST_OVERRIDES[qid] as Dictionary).get("ch", 1))
	for ch_i in range(4, 12):
		if qid.find("ch%02d" % ch_i) != -1:
			return ch_i
	if q_idx <= 8:
		return 1
	if q_idx <= 14:
		return 2
	if q_idx <= 20:
		return 3
	if q_idx <= 30:
		return 4
	if q_idx <= 38:
		return 5
	if q_idx <= 46:
		return 6
	if q_idx <= 55:
		return 7
	if q_idx <= 65:
		return 8
	if q_idx <= 75:
		return 9
	if q_idx <= 85:
		return 10
	return 11


static func strip_quest_number_prefix(title: String) -> String:
	var s: String = title.strip_edges()
	var dot_idx: int = s.find(". ")
	if dot_idx > 0 and dot_idx <= 4:
		var all_digits: bool = true
		for i in range(dot_idx):
			var ch: String = s.substr(i, 1)
			if ch < "0" or ch > "9":
				all_digits = false
				break
		if all_digits:
			return s.substr(dot_idx + 2).strip_edges()
	return s


static func get_volume_region_name(vol_num: int) -> String:
	match vol_num:
		1:
			return "Gia Mã Đế Quốc"
		2:
			return "Hắc Giác Vực · Già Nam"
		3:
			return "Trung Châu Đại Lục"
		4:
			return "Viễn Cổ Thánh Vực"
		5:
			return "Đấu Đế Cổ Đạo"
		_:
			return "Đấu Khí Đại Lục"


static func clean_boss_display_name(raw_name: String) -> String:
	var s: String = raw_name.strip_edges()
	if s.begins_with("["):
		var close_idx: int = s.find("]")
		if close_idx > 0 and s.substr(1, close_idx - 1).to_upper().find("BOSS") != -1:
			s = s.substr(close_idx + 1).strip_edges()
	s = s.replace(" (Boss)", "").replace("(Boss)", "").replace(" (BOSS)", "").replace("(BOSS)", "").strip_edges()
	return s if s != "" else raw_name


static func _polish_story_text(text: String) -> String:
	var s: String = text
	s = s.replace(" (Map Làng)", "").replace("(Map Làng)", "")
	s = s.replace(" (Map Up Quái)", "").replace("(Map Up Quái)", "")
	s = s.replace("Phó Bản Cốt Truyện", "Lôi Đài Quyết Đấu")
	s = s.replace("bãi up quái", "vùng hoang dã")
	s = s.replace("Cày Cấp ", "Rèn Luyện ")
	s = s.replace("Cày cấp ", "Rèn luyện ")
	return s.strip_edges()


static func get_quest_plan(q_idx: int) -> Dictionary:
	if q_idx < 0 or q_idx >= MmoDatabase.memory_quests_list.size():
		return {}
	var qdef: Dictionary = MmoDatabase.memory_quests_list[q_idx] as Dictionary
	var qid: String = str(qdef.get("id", ""))

	# Canon v2.0 Native Plan (5 Quyển · 20 Arc · 180 Mốc gồm dialogue / kill_mobs / visit_zone / craft_pill / reach_realm / boss_trial)
	if qdef.has("mode"):
		var vol_n: int = int(qdef.get("volume", 1))
		var arc_n: int = int(qdef.get("arc_num", 1))
		var arc_id_s: String = str(qdef.get("arc_id", "arc%02d" % arc_n))
		var mode_s: String = str(qdef.get("mode", "dialogue"))
		var z_id: String = str(qdef.get("zone_id", MmoDatabase.default_zone_id))
		var tz_id: String = str(qdef.get("turnin_zone_id", ""))
		if tz_id == "":
			tz_id = z_id
		var gz_id: String = str(qdef.get("grind_zone_id", ""))
		if gz_id == "" and mode_s == "kill_mobs":
			gz_id = z_id
		var n_id: String = str(qdef.get("npc_id", "npc_duoc_lao"))
		if n_id == "":
			n_id = "npc_duoc_lao"
		return {
			"index": q_idx,
			"quest_id": qid,
			"volume": vol_n,
			"arc_id": arc_id_s,
			"arc_num": arc_n,
			"chapter": arc_n,
			"title": str(qdef.get("title", qid)),
			"objective": str(qdef.get("objective", "")),
			"intro_log": str(qdef.get("intro_log", "")),
			"type": mode_s,
			"mode": mode_s,
			"flag_name": str(qdef.get("flag_name", "")),
			"target_realm_index": int(qdef.get("target_realm_index", 1)),
			"pill_id": str(qdef.get("pill_id", "")),
			"target_enemy_id": str(qdef.get("target_enemy_id", "")),
			"target_count": maxi(1, int(qdef.get("target_count", 1))),
			"npc_id": n_id,
			"zone_id": z_id,
			"turnin_zone_id": tz_id,
			"grind_zone_id": gz_id,
			"boss_id": str(qdef.get("boss_id", "")),
			"dialogue_role": str(qdef.get("dialogue_role", "")),
			"reward_exp": maxi(80, int(qdef.get("reward_exp", 150))),
			"reward_gold": maxi(50, int(qdef.get("reward_gold", 100))),
			"reward_stones": maxi(1, int(qdef.get("reward_stones", maxi(1, int(ceil(float(arc_n) * 0.7)))))),
			"reward_items": qdef.get("reward_items", {}) as Dictionary
		}

	var qtype: String = str(qdef.get("type", "story_flag"))
	var ch_num: int = get_chapter_for_quest(qdef, q_idx)
	var ov: Dictionary = QUEST_OVERRIDES.get(qid, {}) as Dictionary

	var npc_id: String = str(ov.get("npc", ""))
	var zone_id: String = str(ov.get("zone", ""))
	if npc_id == "":
		if ch_num <= 1:
			npc_id = "npc_duoc_lao"
			zone_id = "mmo_o_than_thanh"
		elif ch_num <= 3:
			npc_id = "npc_hai_ba_dong"
			zone_id = "mmo_ma_thu_son_mach"
		elif ch_num == 4:
			npc_id = "npc_nap_lan"
			zone_id = "mmo_o_than_thanh"
		elif ch_num <= 6:
			npc_id = "npc_to_thien"
			zone_id = "mmo_hac_giac_vuc"
		elif ch_num == 7:
			npc_id = "npc_van_chi"
			zone_id = "mmo_ma_thu_son_mach"
		else:
			npc_id = "npc_huyen_khong_tu"
			zone_id = "mmo_hac_giac_vuc"

	var boss_id: String = str(ov.get("boss", ""))
	if boss_id == "" and qtype == "kill_any":
		boss_id = str(qdef.get("target_id", ""))
	if boss_id == "":
		var low_id: String = qid.to_lower()
		for pair in KEYWORD_BOSS_MAP:
			if low_id.find(str(pair[0])) != -1 and not MmoDatabase.get_enemy_def(str(pair[1])).is_empty():
				boss_id = str(pair[1])
				break

	var role_key: String = str(ov.get("role", ""))
	if role_key == "":
		role_key = _find_matching_dialogue_role(ch_num, qdef)

	var mode: String = "dialogue"
	if qtype == "reach_realm":
		mode = "reach_realm"
	elif qtype == "craft_pill":
		mode = "craft_pill"
	elif boss_id != "":
		mode = "boss_trial"

	return {
		"index": q_idx,
		"quest_id": qid,
		"volume": 1,
		"arc_id": "ch%02d" % ch_num,
		"arc_num": ch_num,
		"chapter": ch_num,
		"title": str(qdef.get("title", qid)),
		"objective": str(qdef.get("objective", "")),
		"intro_log": str(qdef.get("intro_log", "")),
		"type": qtype,
		"mode": mode,
		"flag_name": str(qdef.get("flag_name", "")),
		"target_realm_index": int(qdef.get("target_realm_index", 1)),
		"pill_id": str(ov.get("pill", qdef.get("target_id", ""))),
		"target_enemy_id": "",
		"target_count": 1,
		"npc_id": npc_id,
		"zone_id": zone_id,
		"turnin_zone_id": zone_id,
		"grind_zone_id": "",
		"boss_id": boss_id,
		"dialogue_role": role_key,
		"reward_exp": maxi(80, int(qdef.get("reward_exp", 150))),
		"reward_gold": maxi(50, int(qdef.get("reward_gold", 100))),
		"reward_stones": maxi(1, int(ceil(float(ch_num) * 0.8))),
		"reward_items": qdef.get("reward_items", {}) as Dictionary
	}


static func _find_matching_dialogue_role(ch_num: int, qdef: Dictionary) -> String:
	var fn: String = str(qdef.get("flag_name", ""))
	if fn != "":
		for rk_v in MmoDatabase.memory_dialogues_by_role.keys():
			var rk: String = str(rk_v)
			var dd: Dictionary = MmoDatabase.memory_dialogues_by_role[rk] as Dictionary
			for br in dd.get("branches", []):
				if br is Dictionary:
					if str(br.get("action", "")) == ("flag:" + fn):
						return rk
	var ch_def: Dictionary = MmoDatabase.get_memory_chapter_def("ch%02d" % ch_num)
	return str(ch_def.get("story_role", "story_duoc_lao"))


static func get_all_bounties() -> Array:
	var out: Array = []
	for b in BOUNTY_CONTRACTS:
		var bc: Dictionary = b.duplicate(true)
		if not bc.has("volume"):
			bc["volume"] = 2 if str(bc.get("zone_id", "")) == "mmo_hac_giac_vuc" else 1
		out.append(bc)
	for cb in MmoDatabase.canon_bounties_list:
		if cb is Dictionary:
			out.append(cb)
	return out


static func get_bounty_def(bounty_id: String) -> Dictionary:
	for b in BOUNTY_CONTRACTS:
		if str(b.get("id", "")) == bounty_id:
			return b
	for cb in MmoDatabase.canon_bounties_list:
		if cb is Dictionary and str((cb as Dictionary).get("id", "")) == bounty_id:
			return cb as Dictionary
	return {}


static func build_npc_dialogue_payload(prof: PlayerProfile, npc_def: Dictionary) -> Dictionary:
	var npc_id: String = str(npc_def.get("id", ""))
	var npc_name: String = str(npc_def.get("name", "Tiền Bối"))
	var npc_sprite: String = str(npc_def.get("sprite", "res://assets/sprites/npcs/npc_duoc_lao.png"))
	var plan: Dictionary = get_quest_plan(prof.main_quest_index)

	# 1. NPC Ủy Thác Thế Giới Mở (Bounty Board — nhận diện cả Ô Thản Thành lẫn các Làng 5 Vùng)
	if npc_id == "npc_uy_thac" or npc_id.find("uy_thac") != -1 or str(npc_def.get("default_role", "")) == "bounty":
		return _build_bounty_npc_dialogue(prof, npc_def)

	# 2. Nếu NPC này là NPC nhiệm vụ chính hiện tại HOẶC là Sư Tôn Dược Lão (dẫn đường toàn mạch)
	var is_main_npc: bool = (not plan.is_empty()) and (str(plan.get("npc_id", "")) == npc_id)
	var is_guide_npc: bool = (not plan.is_empty()) and (npc_id == "npc_duoc_lao" or npc_id.find("duoc_lao") != -1)

	if is_main_npc or is_guide_npc:
		return _build_main_story_dialogue(prof, npc_def, plan, is_main_npc)

	# 3. Đối thoại nhân vật phụ (Tiêu Huân Nhi tặng quà khởi đầu, NPC hồi thể lực & trò chuyện)
	var default_role: String = str(npc_def.get("default_role", ""))
	var lines: Array = []
	var choices: Array = []
	if default_role != "" and MmoDatabase.memory_dialogues_by_role.has(default_role):
		var branch: Dictionary = _pick_dialogue_branch(prof, MmoDatabase.memory_dialogues_by_role[default_role] as Dictionary)
		lines = (branch.get("lines", []) as Array).duplicate()
		var act: String = str(branch.get("action", ""))
		if (act == "gift_huan_nhi" or npc_id == "npc_v1_huan_nhi") and not prof.story_flags.has("huan_nhi_gift"):
			choices.append({
				"label": "🎁 Cảm ơn Huân Nhi! Nhận Túi Thảo Dược & Ngưng Huyết Tán",
				"action": "story_gift_huan_nhi",
				"kind": "quest"
			})
	if lines.is_empty():
		if not plan.is_empty():
			var clean_q_title: String = _polish_story_text(strip_quest_number_prefix(str(plan.get("title", ""))))
			lines = ["%s: 'Chào %s! Đường tu luyện còn dài — trước mắt ngươi vẫn còn việc [%s] đang chờ, cứ dừng chân ở đây để ta giúp hồi đầy thể lực trước đã!'" % [npc_name, prof.display_name, clean_q_title]]
		else:
			lines = ["%s: 'Tham kiến %s — danh chấn Đại Lục! Cứ dừng chân nghỉ ngơi, ta sẽ điều tức hồi đầy thể lực cho ngươi!'" % [npc_name, prof.display_name]]
	_append_village_service_choices(choices, npc_def, prof.zone_id)
	choices.append({ "label": "💚 Hồi Thể Lực", "action": "npc_heal_full", "kind": "service" })
	choices.append({ "label": "Tạm Biệt", "action": "close", "kind": "close" })

	return {
		"npc_id": npc_id,
		"speaker": npc_name,
		"portrait": npc_sprite,
		"subtitle": str(npc_def.get("title", "Hào Kiệt Đại Lục")),
		"lines": lines,
		"choices": choices
	}


static func _build_main_story_dialogue(prof: PlayerProfile, npc_def: Dictionary, plan: Dictionary, is_exact_npc: bool) -> Dictionary:
	var npc_id: String = str(npc_def.get("id", ""))
	var npc_name: String = str(npc_def.get("name", "Dược Lão"))
	var npc_sprite: String = str(npc_def.get("sprite", "res://assets/sprites/npcs/npc_duoc_lao.png"))
	var qid: String = str(plan["quest_id"])
	var q_num: int = int(plan["index"]) + 1
	var total_q: int = maxi(1, MmoDatabase.memory_quests_list.size())
	var ch_num: int = int(plan["chapter"])
	var vol_num: int = int(plan.get("volume", 1))
	var mode: String = str(plan["mode"])
	var clean_title: String = _polish_story_text(strip_quest_number_prefix(str(plan.get("title", qid))))
	var clean_obj: String = _polish_story_text(str(plan.get("objective", "")))

	var tgt_z: String = str(plan.get("zone_id", ""))
	var tgt_z_short: String = MmoDatabase.get_zone_display_name(tgt_z).split(" —")[0] if tgt_z != "" else ""
	var tgt_npc_id: String = str(plan.get("npc_id", ""))
	var tgt_npc_def: Dictionary = MmoDatabase.get_npc_def_in_zone(tgt_z, tgt_npc_id) if (tgt_z != "" and tgt_npc_id != "") else {}
	if tgt_npc_def.is_empty():
		var turnin_z: String = str(plan.get("turnin_zone_id", ""))
		if turnin_z != "" and tgt_npc_id != "":
			tgt_npc_def = MmoDatabase.get_npc_def_in_zone(turnin_z, tgt_npc_id)
	var tgt_npc_name: String = str(tgt_npc_def.get("name", "Tiền Bối"))

	var lines: Array = []
	var role_k: String = str(plan.get("dialogue_role", ""))
	if is_exact_npc and role_k != "" and MmoDatabase.memory_dialogues_by_role.has(role_k):
		var br: Dictionary = _pick_dialogue_branch(prof, MmoDatabase.memory_dialogues_by_role[role_k] as Dictionary)
		for ln in br.get("lines", []):
			var txt: String = _polish_story_text(str(ln).replace("{quest_objective}", clean_obj))
			lines.append(txt)

	if not is_exact_npc:
		lines = [
			"Dược Lão (truyền âm chỉ điểm): 'Đồ nhi, việc cần làm lúc này là [%s].'" % clean_title,
			"Dược Lão: '%s'" % clean_obj
		]
	elif lines.is_empty():
		var intro_s: String = _polish_story_text(str(plan.get("intro_log", "")))
		if intro_s != "":
			lines.append(intro_s)
		lines.append("%s: '%s'" % [npc_name, clean_obj])

	var choices: Array = []
	if mode == "boss_trial":
		var bid: String = str(plan["boss_id"])
		var bdef: Dictionary = MmoDatabase.get_enemy_def(bid)
		var bname: String = clean_boss_display_name(str(bdef.get("name", bid)))
		choices.append({
			"label": "⚔ Bước Vào Trận Quyết Đấu — Khiêu Chiến %s!" % bname,
			"action": "story_enter_boss:" + qid,
			"kind": "quest"
		})
	elif mode == "kill_mobs":
		var teid: String = str(plan.get("target_enemy_id", ""))
		var tename: String = str(MmoDatabase.get_enemy_def(teid).get("name", teid))
		var req_c: int = maxi(1, int(plan.get("target_count", 1)))
		var g_zone: String = str(plan.get("grind_zone_id", plan.get("zone_id", "")))
		var g_zname: String = MmoDatabase.get_zone_display_name(g_zone).split(" —")[0]
		if prof.main_quest_progress >= req_c:
			choices.append({
				"label": "🏆 Bẩm Báo Chiến Công (%d/%d %s) & Lĩnh Thưởng" % [prof.main_quest_progress, req_c, tename],
				"action": "story_complete_current:" + qid,
				"kind": "quest"
			})
		else:
			if g_zone != "" and g_zone != prof.zone_id and MmoDatabase.has_zone(g_zone):
				choices.append({
					"label": "🧭 Lên Đường Tới %s (Săn %d/%d %s)" % [g_zname, prof.main_quest_progress, req_c, tename],
					"action": "story_warp_zone:" + g_zone,
					"kind": "quest"
				})
			else:
				lines.append("%s: 'Hãy tiêu diệt đủ %d/%d %s quanh vùng này rồi quay lại báo cho ta!'" % [npc_name, prof.main_quest_progress, req_c, tename])
	elif mode == "visit_zone":
		var vz: String = str(plan.get("zone_id", ""))
		var vzn_short: String = MmoDatabase.get_zone_display_name(vz).split(" —")[0]
		if prof.zone_id == vz:
			choices.append({
				"label": "✦ Xác Nhận Tới %s & Lĩnh Thưởng" % vzn_short,
				"action": "story_complete_current:" + qid,
				"kind": "quest"
			})
		elif vz != "" and MmoDatabase.has_zone(vz):
			choices.append({
				"label": "🧭 Khởi Hành Tới %s" % vzn_short,
				"action": "story_warp_zone:" + vz,
				"kind": "quest"
			})
	elif mode == "reach_realm":
		var req_r: int = int(plan["target_realm_index"])
		if prof.realm_index >= req_r:
			choices.append({
				"label": "✦ Chứng Minh Cảnh Giới & Lĩnh Thưởng",
				"action": "story_complete_current:" + qid,
				"kind": "quest"
			})
		else:
			choices.append({
				"label": "🔥 Thỉnh Giáo Dược Lão — Ngộ Đạo Tăng Tu Vi",
				"action": "story_realm_boost:" + qid,
				"kind": "quest"
			})
	elif mode == "craft_pill":
		var pid_s: String = str(plan["pill_id"])
		var pdef: Dictionary = MmoDatabase.get_item_def(pid_s)
		var pname: String = str(pdef.get("name", pid_s))
		choices.append({
			"label": "🔥 Cùng Sư Tôn Khống Hỏa Luyện [%s]" % pname,
			"action": "story_craft_milestone:" + qid,
			"kind": "quest"
		})
	else:
		# Đối thoại chính tuyến (gặp đúng nhân vật hoặc thỉnh giáo Dược Lão)
		if is_exact_npc:
			var dlg_label: String = "✦ Hoàn Thành & Lĩnh Thưởng"
			if qid.find("tu_hon") != -1:
				dlg_label = "✦ Lập Hưu Thư — Hoàn Thành"
			elif qid.find("bai_su") != -1 or role_k.find("bai_su") != -1:
				dlg_label = "✦ Hành Lễ Bái Sư — Hoàn Thành"
			choices.append({
				"label": dlg_label,
				"action": "story_complete_current:" + qid,
				"kind": "quest"
			})
		else:
			if tgt_z != "" and tgt_z != prof.zone_id and MmoDatabase.has_zone(tgt_z):
				choices.append({
					"label": "🧭 Lên Đường Tới %s (Gặp %s)" % [tgt_z_short, tgt_npc_name],
					"action": "story_warp_zone:" + tgt_z,
					"kind": "quest"
				})
			choices.append({
				"label": "✦ Bẩm Báo Sư Tôn — Hoàn Thành Chặng Này",
				"action": "story_complete_current:" + qid,
				"kind": "quest"
			})

	_append_village_service_choices(choices, npc_def, prof.zone_id)
	choices.append({ "label": "💚 Hồi Thể Lực", "action": "npc_heal_full", "kind": "service" })
	choices.append({ "label": "Tạm Biệt", "action": "close", "kind": "close" })

	var is_turnin_ready: bool = (
		(mode == "dialogue")
		or (mode == "craft_pill")
		or (mode == "kill_mobs" and prof.main_quest_progress >= maxi(1, int(plan.get("target_count", 1))))
		or (mode == "visit_zone" and prof.zone_id == str(plan.get("zone_id", "")))
		or (mode == "reach_realm" and prof.realm_index >= int(plan.get("target_realm_index", 1)))
	)
	var q_progress_txt: String = ""
	if mode == "kill_mobs":
		var te_nm: String = str(MmoDatabase.get_enemy_def(str(plan.get("target_enemy_id", ""))).get("name", "Yêu Thú"))
		q_progress_txt = "Tiến độ: %d / %d %s" % [prof.main_quest_progress, maxi(1, int(plan.get("target_count", 1))), te_nm]
	elif mode == "boss_trial":
		var bn_c: String = clean_boss_display_name(str(MmoDatabase.get_enemy_def(str(plan.get("boss_id", ""))).get("name", "Cường Địch")))
		q_progress_txt = "Đối thủ: %s" % bn_c
	elif mode == "reach_realm":
		q_progress_txt = "Yêu cầu đột phá cảnh giới kế tiếp"
	var quest_card: Dictionary = {
		"badge": "★ CHÍNH TUYẾN · CHƯƠNG %02d" % ch_num,
		"title": clean_title,
		"objective": clean_obj,
		"progress_text": q_progress_txt,
		"is_turnin": is_turnin_ready,
		"reward_exp": int(plan["reward_exp"]),
		"reward_gold": int(plan["reward_gold"]),
		"reward_stones": int(plan["reward_stones"]),
		"reward_items": (plan.get("reward_items", {}) as Dictionary).duplicate(true),
	}

	return {
		"npc_id": npc_id,
		"speaker": npc_name,
		"portrait": npc_sprite,
		"subtitle": "%s · Chương %02d (%d/%d)" % [get_volume_region_name(vol_num), ch_num, q_num, total_q],
		"lines": lines,
		"choices": choices,
		"quest_card": quest_card
	}


static func _build_bounty_npc_dialogue(prof: PlayerProfile, npc_def: Dictionary) -> Dictionary:
	var lines: Array = []
	var choices: Array = []
	var zdef: Dictionary = MmoDatabase.get_zone_def(prof.zone_id)
	var cur_vol: int = int(zdef.get("volume", 1))
	if cur_vol < 1 or cur_vol > 5:
		cur_vol = 1
	var region_name: String = get_volume_region_name(cur_vol)
	var npc_name: String = str(npc_def.get("name", "Trưởng Lão Bảng Ủy Thác"))
	var quest_card: Dictionary = {}

	if prof.active_bounty_id != "":
		var bdef: Dictionary = get_bounty_def(prof.active_bounty_id)
		var req: int = maxi(1, int(bdef.get("target_count", 1)))
		var btitle: String = str(bdef.get("title", "Lệnh Ủy Thác"))
		if prof.bounty_progress >= req:
			lines.append("%s: 'Xuất sắc! Ngươi đã hoàn thành [%s]. Hãy lĩnh thưởng ngay đi!'" % [npc_name, btitle])
			choices.append({
				"label": "🏆 Trả Lệnh Ủy Thác & Lĩnh Thưởng (+%d EXP · +%d Vàng · +%d Đá)" % [int(bdef.get("reward_exp", 0)), int(bdef.get("reward_gold", 0)), int(bdef.get("reward_stones", 0))],
				"action": "bounty_claim",
				"kind": "quest"
			})
			quest_card = {
				"badge": "📜 LỆNH ỦY THÁC · HOÀN THÀNH",
				"title": btitle,
				"objective": _polish_story_text(str(bdef.get("objective", ""))),
				"progress_text": "Tiến độ: %d / %d (Sẵn sàng lĩnh thưởng)" % [prof.bounty_progress, req],
				"is_turnin": true,
				"reward_exp": int(bdef.get("reward_exp", 0)),
				"reward_gold": int(bdef.get("reward_gold", 0)),
				"reward_stones": int(bdef.get("reward_stones", 0)),
				"reward_items": {},
			}
		else:
			var bz: String = str(bdef.get("zone_id", ""))
			lines.append("%s: 'Ngươi đang nhận lệnh [%s] (%d/%d). Hãy lên đường trừ họa hoặc chọn một tờ ủy thác khác phù hợp hơn!'" % [npc_name, btitle, prof.bounty_progress, req])
			if bz != "" and bz != prof.zone_id and MmoDatabase.has_zone(bz):
				choices.append({
					"label": "🧭 Lên Đường Tới %s" % MmoDatabase.get_zone_display_name(bz).split(" —")[0],
					"action": "story_warp_zone:" + bz,
					"kind": "quest"
				})
	else:
		lines.append("%s: 'Chào Đấu Giả! Đây là Bảng Lệnh Ủy Thác của Dong Binh Công Hội tại %s — nhận lệnh trừ yêu, trảm ác để rèn thực chiến và nhận hậu thưởng (xem toàn bộ lệnh tại [J]).'" % [npc_name, region_name])

	var shown: int = 0
	for b_v in get_all_bounties():
		var b: Dictionary = b_v as Dictionary
		if int(b.get("volume", 1)) != cur_vol:
			continue
		var bid: String = str(b["id"])
		if bid == prof.active_bounty_id:
			continue
		choices.append({
			"label": "📜 %s (+%d EXP · +%d Vàng)" % [str(b["title"]), int(b["reward_exp"]), int(b["reward_gold"])],
			"action": "bounty_accept:" + bid,
			"kind": "quest"
		})
		shown += 1
		if shown >= 8:
			break
	choices.append({ "label": "Tạm Biệt", "action": "close", "kind": "close" })

	var payload: Dictionary = {
		"npc_id": str(npc_def.get("id", "npc_uy_thac")),
		"speaker": npc_name,
		"portrait": str(npc_def.get("sprite", "res://assets/sprites/npcs/npc_thuong_nhan_gia_ma.png")),
		"subtitle": "Bảng Lệnh Ủy Thác · %s (Đã hoàn thành: %d)" % [region_name, prof.bounties_completed_count],
		"lines": lines,
		"choices": choices
	}
	if not quest_card.is_empty():
		payload["quest_card"] = quest_card
	return payload


static func _has_any_keyword(text: String, keywords: Array[String]) -> bool:
	for kw in keywords:
		if text.find(kw) != -1:
			return true
	return false


static func _append_unique_choice(choices: Array, label: String, action: String, kind: String = "service") -> void:
	for ch_v in choices:
		if ch_v is Dictionary and str((ch_v as Dictionary).get("action", "")) == action:
			return
	choices.append({ "label": label, "action": action, "kind": kind })


static func _append_village_service_choices(choices: Array, npc_def: Dictionary, zone_id: String) -> void:
	var npc_id: String = str(npc_def.get("id", "")).to_lower()
	var npc_title: String = str(npc_def.get("title", "")).to_lower()
	var npc_name: String = str(npc_def.get("name", "")).to_lower()
	var default_role: String = str(npc_def.get("default_role", "")).to_lower()
	var haystack: String = "%s %s %s %s" % [npc_id, npc_title, npc_name, default_role]

	var zdef: Dictionary = MmoDatabase.get_zone_def(zone_id)
	var map_role: String = str(zdef.get("map_role", "village" if str(zdef.get("zone_type", "")) == "safe" else "")).to_lower()

	var alchemy_kws: Array[String] = [
		"duoc_lao", "luyen_dan", "phap_ma", "dan_thap", "huyen_khong", "duoc_", "van_duoc", "alchemy",
		"dược lão", "luyện đan", "luyện dược", "dược sư", "pháp mã", "đan tháp", "huyền không", "vạn dược", "đan đường"
	]
	var market_kws: Array[String] = [
		"nha_phi", "dau_gia", "me_dac_nhi", "thuong_nhan", "auction", "shop",
		"nhã phi", "đấu giá", "mễ đặc nhĩ", "thương nhân", "thương hội", "phường thị", "chợ đen"
	]
	var guild_kws: Array[String] = [
		"tieu_chien", "viem_minh", "thien_phu", "co_nguyen", "tinh_van", "to_thien", "guild",
		"tiêu chiến", "viêm minh", "thiên phủ", "cổ nguyên", "tinh vẫn", "tô thiên", "tông môn", "tộc trưởng", "minh chủ"
	]

	var add_supply_pack: bool = (map_role == "village")

	if _has_any_keyword(haystack, alchemy_kws):
		_append_unique_choice(choices, "🔥 Lò Luyện Đan [L]", "client_open_modal:L", "service")
		add_supply_pack = true

	if _has_any_keyword(haystack, market_kws):
		_append_unique_choice(choices, "⚖ Đấu Giá [U]", "client_open_modal:U", "service")
		add_supply_pack = true

	if _has_any_keyword(haystack, guild_kws):
		_append_unique_choice(choices, "🏯 Tông Môn [G]", "client_open_modal:G", "service")

	if add_supply_pack:
		_append_unique_choice(choices, "🏪 Thương Điểm", "client_open_modal:SHOP", "service")
		_append_unique_choice(choices, "🛒 Túi Đan (60V)", "npc_buy_supply_pack", "service")


static func _pick_dialogue_branch(prof: PlayerProfile, ddef: Dictionary) -> Dictionary:
	var branches: Array = ddef.get("branches", [])
	for br_v in branches:
		if not (br_v is Dictionary):
			continue
		var br: Dictionary = br_v as Dictionary
		if bool(br.get("default", false)):
			continue
		var cond: Dictionary = br.get("when", {}) as Dictionary
		if cond.is_empty():
			continue
		if bool(cond.get("is_ng_plus", false)):
			continue
		if cond.has("missing_flag") and not prof.story_flags.has(str(cond["missing_flag"])):
			return br
		if cond.has("has_flag") and prof.story_flags.has(str(cond["has_flag"])):
			return br
	for br_v2 in branches:
		if br_v2 is Dictionary and bool((br_v2 as Dictionary).get("default", false)):
			return br_v2 as Dictionary
	if not branches.is_empty() and branches[0] is Dictionary:
		return branches[0] as Dictionary
	return {}
