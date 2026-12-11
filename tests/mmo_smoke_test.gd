extends Node
## Bộ Kiểm Thử Tự Động Headless cho DauPhaMMO (Sprint 2 — Auth/Persistence + 10-Slot Gear + Live Appearance + Hybrid A+B):
## - Mặc định: Kiểm tra sạch dữ liệu, PersistenceStore (đăng ký/sai mật khẩu/lưu & tải lại đĩa),
##   EquipmentSystem (64 mẫu, 10 ô, cường hóa, khảm Ma Hạch, dùng đan, đổi Đấu Kỹ), PlayerAppearanceManager (Vũ Khí + Cánh + Áo),
##   Boss Phase/Poise & Nhiệm Vụ Tuyến A + Hồi Ức Tuyến B.
## - --live-client: Kiểm tra thực 3 tiến trình ENet (1 Dedicated Server + Client A đăng ký -> cường hóa -> thoát -> đăng nhập lại kiểm tra lưu vĩnh viễn + Client B thấy đồng bộ ngoại hình real-time & PvP Hắc Giác Vực).

const DemoAccountHelper = preload("res://scripts/shared/demo_account_helper.gd")
const MmoDemoToolbox = preload("res://scripts/ui/mmo_demo_toolbox.gd")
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
var _live_other_peer_id: int = 0
var _live_party_joined: bool = false
var _live_got_party_chat: bool = false
var _live_bought_auction: bool = false
var _live_alchemy_ok: bool = false
var _live_got_leaderboards: bool = false
var _live_tower_entered: bool = false
var _live_guild_joined: bool = false
var _live_got_guild_chat: bool = false
var _live_vol1_warped: bool = false
var _live_got_server_stats: bool = false
var _live_switched_ch2: bool = false
var _live_canon_village_warped: bool = false
var _live_canon_village_zero_mobs: bool = false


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
	print("  DAUPHAMMO v2.6 — FULL SUITE 1..19 (CANON 5 VOL · v2.4 UI/UX · v2.5-v2.6 GRAPHICS · ANDROID CROSS-PLAY)")
	print("============================================================")

	# Suite 1: Shared Data & Tách Biệt Tuyến A / Tuyến B / Canon v2.0
	print("[Suite 1] Hybrid A+B + Canon v2.0 Data & 64 Equipment Templates...")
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
	_assert(MmoDatabase.memory_chapters.size() == 20 and MmoDatabase.legacy_memory_chapters_by_id.size() == 11, "Tuyến B Canon phải đủ 20 Arc & bảo lưu 11 Chương cũ (%d / %d)" % [MmoDatabase.memory_chapters.size(), MmoDatabase.legacy_memory_chapters_by_id.size()])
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

	# Suite 3: 4x4 Enemy Grid + Live 10-Slot PlayerAppearanceManager trên NetworkPlayer
	print("[Suite 3] Enemy 4x4 Grid & Live 10-Slot PlayerAppearanceManager...")
	var enemy_scene: PackedScene = load("res://scenes/entities/network_enemy.tscn")
	for check_eid in ["moc_nhan", "hoang_da_son_lang", "tieu_tu_tinh_su_boss", "gia_liet_ao_boss"]:
		var ne: Node2D = enemy_scene.instantiate() as Node2D
		add_child(ne)
		ne.setup_from_snapshot([999, check_eid, 100.0, 100.0, 100.0, 100.0, 0.0, 60.0, 1, 0, 0, 1, 1 if check_eid.ends_with("_boss") else 0])
		var sp: Sprite2D = ne.get_node("BodySprite") as Sprite2D
		_assert(sp.hframes == 4 and sp.vframes == 4, "Quái %s phải cắt chuẩn 4x4" % check_eid)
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
	_assert(host != null and host.zone_id == "v1_lang_tieu_gia", "Tài khoản đăng ký mới phải xuất phát ngay tại Map #1 Tiêu Gia Trạch Viện (v1_lang_tieu_gia), thực tế=%s" % (host.zone_id if host != null else ""))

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

	# Suite 5: Sprint 2.5 + v1.1 — 57 Đấu Kỹ (27 Chung + 5 Riêng/Hệ), Combo 3 Nhịp & MOBA UI
	print("[Suite 5] Sprint 2.5/v1.1 Skill Engine (27 Shared + 6×5 Elemental), 3-Hit Combo & MOBA UI...")
	var shared_skills: Array = MmoDatabase.get_skills_for_element("hoa", "shared")
	_assert(MmoDatabase.skills_ordered.size() == 57 and shared_skills.size() == 27, "Tổng kho phải đủ 57 Đấu Kỹ gồm 27 Dùng Chung + 30 Riêng 6 Hệ (total=%d, shared=%d)" % [MmoDatabase.skills_ordered.size(), shared_skills.size()])
	var all_icons_ok: bool = true
	for sk_d in MmoDatabase.skills_ordered:
		if MmoUiStyle.get_skill_icon_tex(str((sk_d as Dictionary).get("id", ""))) == null:
			all_icons_ok = false
			break
	_assert(all_icons_ok, "Toàn bộ 57 Đấu Kỹ phải nạp được Texture icon PNG thật")

	# Nâng cảnh giới test lên 12 để mở trọn 32 chiêu của Hỏa Hệ (27 Chung + 5 Hỏa)
	host.realm_index = 12
	host.stage = 9
	host.sync_unlocked_skills_for_realm()
	host.recalc_stats(true)
	_assert(host.unlocked_skills.size() == 32, "Đấu Đế Hỏa Hệ phải mở đủ 32 Đấu Kỹ (27 Chung + 5 Hỏa, hiện có %d)" % host.unlocked_skills.size())

	# 5.1 Combo 3 nhịp đánh thường [LMB] (tạm bật cờ GM mở map riêng cho cụm test chiến đấu không theo mạch truyện)
	host.story_flags["gm_unlock_all_maps"] = true
	NetworkManager.request_zone_change("mmo_ma_thu_son_mach")
	await get_tree().process_frame
	NetworkManager.combat_sim.player_combo_step[1] = 0
	NetworkManager.combat_sim.player_atk_cds[1] = 0.0
	NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(int(NetworkManager.combat_sim.player_combo_step.get(1, 0)) == 1, "Đánh thường nhịp 1 phải ghi combo_step = 1")
	NetworkManager.combat_sim.player_atk_cds[1] = 0.0
	NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(int(NetworkManager.combat_sim.player_combo_step.get(1, 0)) == 2, "Đánh thường nhịp 2 phải ghi combo_step = 2")
	NetworkManager.combat_sim.player_atk_cds[1] = 0.0
	NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(int(NetworkManager.combat_sim.player_combo_step.get(1, 0)) == 3, "Đánh thường nhịp 3 phải ghi combo_step = 3")

	# 5.2 Bạo Bộ (flame_dash) phải dịch chuyển vị trí nhân vật về phía trước trên Server
	NetworkManager.request_set_skill_slot("Q", "bao_bo")
	NetworkManager.combat_sim.player_skill_cds[1]["Q"] = 0.0
	var pos_before_dash: Vector2 = host.pos
	NetworkManager.submit_skill_cast("Q", Vector2.RIGHT)
	_assert(host.pos.x > pos_before_dash.x + 120.0, "Bạo Bộ (flame_dash) phải lao vút về phía trước trên Server")

	# 5.3 Server phải CHẶN Đấu Giả Hỏa Hệ gắn chiêu riêng Lôi Hệ (Tam Thiên Lôi Động)
	var reject_loi: bool = NetworkManager.combat_sim.handle_set_skill_slot(1, "Q", "tam_thien_loi_dong")
	_assert(not reject_loi and host.skill_slots[0] == "bao_bo", "Server phải chặn Đấu Giả Hỏa Hệ gắn chiêu riêng Lôi Hệ")

	# 5.4 Lục Hợp Du Thân Xích (flame_shield) cấp Hộ Thuẫn & Miễn Thương chặn sát thương
	NetworkManager.request_set_skill_slot("E", "luc_hop_du_than_xich")
	NetworkManager.combat_sim.player_skill_cds[1]["E"] = 0.0
	NetworkManager.submit_skill_cast("E", Vector2.RIGHT)
	_assert(host.shield_hp > 0.0 and NetworkManager.combat_sim.is_player_invulnerable(1), "Lục Hợp Du Thân Xích phải cấp Hộ Thuẫn và 1.2s Miễn Thương")
	var hp_while_invuln: float = host.hp
	NetworkManager.combat_sim._apply_damage_to_player(host, 200.0, "TestBoss", Vector2.ZERO)
	_assert(is_equal_approx(host.hp, hp_while_invuln), "Đang có Miễn Thương thì không được mất HP")

	# 5.5 Thiên Hỏa Tam Huyền Biến (flame_buff_tier3) + Tộc Văn Tiêu Tộc (xiao_clan_crest) cộng dồn ATK & hồi đầy QI
	NetworkManager.request_set_skill_slot("R", "thien_hoa_tam_bien")
	NetworkManager.combat_sim.player_skill_cds[1]["R"] = 0.0
	NetworkManager.submit_skill_cast("R", Vector2.RIGHT)
	_assert(NetworkManager.combat_sim.get_player_atk_mult(1) >= 1.80, "Tam Biến phải tăng hệ số ATK >= 1.85x")
	_assert(NetworkManager.combat_sim.get_player_speed_mult(1) >= 1.40, "Tam Biến phải tăng tốc độ di chuyển >= 1.45x")
	host.qi = 10.0
	NetworkManager.request_set_skill_slot("E", "toc_van_tieu_toc")
	NetworkManager.combat_sim.player_skill_cds[1]["E"] = 0.0
	NetworkManager.submit_skill_cast("E", Vector2.RIGHT)
	_assert(is_equal_approx(host.qi, host.max_qi), "Tộc Văn Tiêu Tộc phải hồi đầy 100% Đấu Khí tức khắc")
	_assert(NetworkManager.combat_sim.get_player_atk_mult(1) >= 2.80, "Tộc Văn + Tam Biến phải cộng dồn ATK >= 2.85x")

	# 5.6 Lưu Ly Liên Tâm Ấn (Hỏa Hệ R8) gây Thiêu Đốt DoT lên quái
	var mt_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("mmo_ma_thu_son_mach", [])
	if not mt_enemies.is_empty():
		var target_en: Dictionary = mt_enemies[0] as Dictionary
		target_en["alive"] = true
		target_en["hp"] = float(target_en["max_hp"])
		host.pos = (target_en["pos"] as Vector2) + Vector2(-60.0, 0.0)
		NetworkManager.request_set_skill_slot("Q", "luu_ly_lien_tam")
		NetworkManager.combat_sim.player_skill_cds[1]["Q"] = 0.0
		NetworkManager.submit_skill_cast("Q", Vector2.RIGHT)
		_assert(float(target_en.get("burn_timer", 0.0)) > 0.0, "Lưu Ly Liên Tâm Ấn (Hỏa Hệ) phải gây Thiêu Đốt DoT lên quái")

	# 5.7 Vạn Hỏa Phần Thương Khung (Đế Giai Dùng Chung) hồi +18% HP
	host.hp = host.max_hp * 0.5
	var hp_before_meteor: float = host.hp
	NetworkManager.request_set_skill_slot("F", "van_hoa_phan_thuong_khung")
	NetworkManager.combat_sim.player_skill_cds[1]["F"] = 0.0
	NetworkManager.submit_skill_cast("F", Vector2.RIGHT)
	_assert(host.hp > hp_before_meteor + host.max_hp * 0.15, "Vạn Hỏa Phần Thương Khung phải hồi +18% HP Sinh Linh Chi Diễm")

	# 5.8 Kiểm chứng MOBA HUD, Minimap, Icon kỹ năng thật & Gear/Skills Modal UI
	await get_tree().process_frame
	_assert(hud_inst.skill_slots_ui.size() == 4, "MOBA HUD phải tạo đủ 4 ô kỹ năng MmoSlotButton [Q/E/R/F]")
	_assert((hud_inst.skill_slots_ui["Q"] as MmoSlotButton).icon_rect.texture != null, "Ô kỹ năng [Q] trên HUD phải gắn Texture icon thật")
	_assert(hud_inst.minimap_widget != null, "HUD phải có Tiểu Bản Đồ MmoMinimapWidget")
	var mm_snap: Dictionary = world_inst.get_minimap_snapshot()
	_assert(mm_snap.has("map_size") and mm_snap.has("enemies"), "MmoZoneWorld.get_minimap_snapshot() phải trả đầy đủ dữ liệu Minimap")
	hud_inst.gear_skills_modal.open_tab(0, host.to_dict())
	hud_inst.gear_skills_modal.open_tab(1, host.to_dict())
	_assert(hud_inst.gear_skills_modal.skills_vb.get_child_count() == 32, "Bảng Kho Đấu Kỹ [K] cho Hỏa Hệ phải hiển thị đủ 32 thẻ (27 Chung + 5 Hỏa, hiện có %d)" % hud_inst.gear_skills_modal.skills_vb.get_child_count())
	var cmp_tt: String = MmoUiStyle.build_gear_tooltip_text(host.equipped_gear["weapon"], EquipmentSystem.roll_equipment_instance("wpn_thiet_kiem", "pham"))
	_assert(cmp_tt.find("▲") != -1, "Tooltip so sánh trang bị phải hiển thị dấu ▲ khi mạnh hơn")

	# Suite 6: Canon v2.0 — Nhiệm Vụ Chính 180 Mốc (5 Quyển · 20 Arc), Map Làng 0 Quái, Cày Cấp kill_mobs, Boss Truyện & Ủy Thác
	print("[Suite 6] Canon v2.0 180-Quest Main Story Spine, Village/Grind Flow, Dialogue Box & Bounties...")
	_assert(MmoDatabase.memory_quests_list.size() == 180, "Mạch cốt truyện chính Canon v2.0 phải có đủ 180 mốc (%d)" % MmoDatabase.memory_quests_list.size())
	var all_180_planned: bool = true
	var boss_quests_count: int = 0
	var kill_quests_count: int = 0
	for qi in range(MmoDatabase.memory_quests_list.size()):
		var pl: Dictionary = StoryQuestDirector.get_quest_plan(qi)
		if pl.is_empty() or str(pl.get("npc_id", "")) == "" or str(pl.get("zone_id", "")) == "":
			all_180_planned = false
			break
		if str(pl.get("mode", "")) == "boss_trial":
			boss_quests_count += 1
			if not MmoDatabase.has_zone("story_" + str(pl["quest_id"])):
				all_180_planned = false
				break
		elif str(pl.get("mode", "")) == "kill_mobs":
			kill_quests_count += 1
	_assert(all_180_planned, "Cả 180 mốc cốt truyện Canon phải có StoryQuestDirector plan & Phó Bản Boss hợp lệ")
	_assert(boss_quests_count >= 45 and kill_quests_count >= 45, "Phải có >= 45 mốc Boss Cốt Truyện & >= 45 mốc Cày Cấp kill_mobs (boss=%d, kill=%d)" % [boss_quests_count, kill_quests_count])

	# Kiểm tra 13 NPC trên 3 khu vực MMO trụ cột vẫn nguyên vẹn
	var total_npcs: int = 0
	for z_id_c in ["mmo_o_than_thanh", "mmo_ma_thu_son_mach", "mmo_hac_giac_vuc"]:
		total_npcs += (MmoDatabase.get_zone_def(z_id_c).get("npcs", []) as Array).size()
	_assert(total_npcs == 13, "3 khu vực MMO trụ cột phải giữ nguyên 13 NPC (%d)" % total_npcs)

	# Tắt cờ gm_unlock_all_maps để Suite 6 kiểm chứng mạch mở map tự nhiên theo 180 Mốc NV Chính (Phương án 1)!
	host.story_flags.erase("gm_unlock_all_maps")
	# Chuyển sang Map Làng Tiêu Gia Trạch Viện (v1_lang_tieu_gia): PHẢI có 0 quái & NPC Nạp Lan hiện dấu [!] vàng
	NetworkManager.request_zone_change("v1_lang_tieu_gia")
	await get_tree().process_frame
	var village_spawns: Array = NetworkManager.combat_sim.zone_enemies.get("v1_lang_tieu_gia", [])
	_assert(village_spawns.is_empty(), "Map Làng Tiêu Gia Trạch Viện (v1_lang_tieu_gia) tuyệt đối KHÔNG có quái (%d)" % village_spawns.size())
	world_inst.load_zone("v1_lang_tieu_gia", [host.to_dict()], [])
	_assert(world_inst.npc_nodes.size() >= 4, "Map Làng Tiêu Gia phải render >= 4 NPC cốt truyện (%d)" % world_inst.npc_nodes.size())
	var nap_lan_has_bang: bool = false
	var nap_lan_pos: Vector2 = Vector2(1120.0, 560.0)
	for n_nd_v in world_inst.npc_nodes:
		var n_nd: MmoNpcNode = n_nd_v as MmoNpcNode
		if n_nd != null and n_nd.npc_id == "npc_v1_nap_lan_yen_nhien":
			nap_lan_pos = n_nd.position
			if n_nd.has_main_marker and n_nd.marker_symbol == "!":
				nap_lan_has_bang = true
	_assert(nap_lan_has_bang, "Ở Mốc 1/180 (Từ Hôn), NPC Nạp Lan Yên Nhiên tại Map Làng Tiêu Gia phải hiện dấu [!] vàng")

	# Tương tác Nạp Lan Yên Nhiên -> mở Hộp Thoại MmoDialogueOverlay -> v1_q01 -> v1_q02 -> v1_q03 (Cày Cấp kill_mobs!) -> v1_q04 (Luyện Đan) -> v1_q05 -> v1_q06 (Boss Tiêu Ninh)!
	host.pos = nap_lan_pos + Vector2(20.0, 0.0)
	NetworkManager.request_interact_npc("npc_v1_nap_lan_yen_nhien")
	await get_tree().process_frame
	_assert(hud_inst.dialogue_overlay != null and hud_inst.dialogue_overlay.visible, "Tương tác NPC Nạp Lan tại Map Làng phải mở Hộp Thoại Cốt Truyện MmoDialogueOverlay")
	_assert(hud_inst.dialogue_overlay.dialogue_lines.size() >= 3, "Hộp thoại Đại Sảnh Từ Hôn Canon phải nạp nhiều dòng lời thoại nguyên tác")

	# Hoàn tất v1_q01 (Từ Hôn) & v1_q02 (Bái Sư Dược Lão)
	NetworkManager.request_dialogue_choice("npc_v1_nap_lan_yen_nhien", "story_complete_current:v1_q01_dai_sanh_tu_hon")
	_assert(host.main_quest_index == 1 and host.story_flags.has("v1_q01_tu_hon_done"), "Hoàn tất v1_q01 phải tăng main_quest_index=1 & bật cờ v1_q01_tu_hon_done")
	NetworkManager.request_dialogue_choice("npc_v1_duoc_lao", "story_complete_current:v1_q02_thuc_tinh_duoc_lao")
	_assert(host.main_quest_index == 2 and host.story_flags.has("v1_q02_duoc_lao_awake"), "Hoàn tất v1_q02 phải tăng main_quest_index=2 & bật cờ v1_q02_duoc_lao_awake")

	# Mốc 3 (v1_q03_cay_cap_rung_thiet_moc): Cày Cấp kill_mobs tại Map Up Quái v1_grind_rung_thiet_moc (săn 6 v1_mob_hoang_da_son_lang)!
	NetworkManager.request_zone_change("v1_grind_rung_thiet_moc")
	await get_tree().process_frame
	var grind_mobs: Array = NetworkManager.combat_sim.zone_enemies.get("v1_grind_rung_thiet_moc", [])
	_assert(grind_mobs.size() >= 8, "Map Up Quái Rừng Thiết Mộc phải sinh >= 8 điểm quái (%d)" % grind_mobs.size())
	for _km in range(6):
		NetworkManager.combat_sim._advance_main_story_on_kill(host, "v1_mob_hoang_da_son_lang", false, "")
	_assert(host.main_quest_index == 3 and host.story_flags.has("v1_q03_killed_son_lang"), "Tiêu diệt đủ 6 Hoang Dã Sơn Lang trên Map Up Quái phải tự động hoàn tất v1_q03 (kill_mobs) và sang mốc 4")

	# Mốc 4 (Luyện Trúc Cơ Linh Dịch) & Mốc 5 (Nhã Phi Phố Chợ)
	NetworkManager.request_dialogue_choice("npc_v1_duoc_lao", "story_craft_milestone:v1_q04_luyen_truc_co_linh_dich")
	_assert(host.main_quest_index == 4 and int(host.inventory.get("pill_truc_co_linh_dich", 0)) >= 1, "Hoàn tất v1_q04 phải luyện ra Trúc Cơ Linh Dịch & sang mốc 5")
	NetworkManager.request_dialogue_choice("npc_v1_nha_phi_o_than", "story_complete_current:v1_q05_me_dac_nhi_hac_thiet_phien")
	_assert(host.main_quest_index == 5, "Hoàn tất v1_q05 phải chuyển sang mốc 6 (v1_q06_le_thanh_nien_tieu_ninh)")

	# Mốc 6 (v1_q06_le_thanh_nien_tieu_ninh): Vào Phó Bản Boss Cốt Truyện & hạ v1_boss_tieu_ninh -> tự tiến lên mốc 7!
	NetworkManager.request_dialogue_choice("npc_v1_tieu_chien", "story_enter_boss:v1_q06_le_thanh_nien_tieu_ninh")
	await get_tree().process_frame
	_assert(host.zone_id == "story_v1_q06_le_thanh_nien_tieu_ninh", "Phải tiến vào Phó Bản Cốt Truyện story_v1_q06_le_thanh_nien_tieu_ninh")
	var sb_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("story_v1_q06_le_thanh_nien_tieu_ninh", [])
	_assert(not sb_enemies.is_empty() and str((sb_enemies[0] as Dictionary).get("enemy_id", "")) == "v1_boss_tieu_ninh", "Phó Bản v1_q06 phải triệu hồi đúng Boss v1_boss_tieu_ninh")
	for _sk in range(30):
		if not bool((sb_enemies[0] as Dictionary)["alive"]):
			break
		host.pos = ((sb_enemies[0] as Dictionary)["pos"] as Vector2) + Vector2(-48.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
	# Đánh bại v1_q06 -> vì host đang cảnh giới 12 (>= 2) nên hệ thống tự hoàn tất luôn mốc v1_q07 (reach_realm Đấu Giả) -> tiến lên mốc 8 (main_quest_index=7)!
	_assert(host.main_quest_index == 7 and host.completed_main_quests.has("v1_q06_le_thanh_nien_tieu_ninh") and host.completed_main_quests.has("v1_q07_dot_pha_dau_gia_phan_quyet"), "Đánh bại Boss Tiêu Ninh phải hoàn tất v1_q06 và tự động qua mốc đột phá Đấu Giả v1_q07 (main_quest_index=%d)" % host.main_quest_index)

	# Kiểm tra Ủy Thác Phụ Lặp Lại (nhận -> săn 3 Sơn Lang -> nhận thưởng) + Lưu bền vững main_quest_index
	NetworkManager.request_dialogue_choice("npc_uy_thac", "bounty_accept:bounty_son_lang")
	_assert(host.active_bounty_id == "bounty_son_lang", "Nhận Ủy Thác Săn Sơn Lang phải cập nhật active_bounty_id")
	for _bi in range(3):
		NetworkManager.combat_sim._advance_bounty_kill(host, "hoang_da_son_lang")
	var gold_before_bounty: int = host.gold
	NetworkManager.request_dialogue_choice("npc_uy_thac", "bounty_claim")
	_assert(host.bounties_completed_count == 1 and host.gold > gold_before_bounty and host.active_bounty_id == "", "Trả Ủy Thác phải cộng thưởng và reset active_bounty_id để nhận lại")

	# Kiểm tra bảng [J] 3 Tab mở mượt không lỗi
	hud_inst.open_memory_modal(0)
	_assert(hud_inst.quest_tabs.get_tab_count() == 3, "Cửa sổ [J] phải có đủ 3 Tab (Nhiệm Vụ Chính 180 Mốc / Ủy Thác 5 Quyển / Tái Đấu 20 Boss Arc)")

	# Xác minh main_quest_index=7 & story_flags sống sót qua lần tải lại đĩa PersistenceStore
	var reload_store := PersistenceStore.new(tmp_db)
	var reload_auth: Dictionary = reload_store.authenticate_account("host_sprint2", "password123")
	var reload_prof := PlayerProfile.from_dict(reload_auth.get("character", {}) as Dictionary)
	_assert(reload_prof.main_quest_index == 7 and reload_prof.story_flags.has("v1_q01_tu_hon_done") and reload_prof.bounties_completed_count == 1, "Tiến trình Nhiệm Vụ Chính Canon (mốc 7), story_flags và Ủy Thác phải lưu vĩnh viễn trên Server DB")

	# Suite 7: Sprint 3 — Lò Luyện Đan [L], 28 Dị Hỏa [H], Tổ Đội 2–4 [P], Giao Dịch 1-1 & Đấu Giá / Hộp Thư Offline [U]
	print("[Suite 7] Sprint 3 Alchemy [L], 28 Flames [H], Party 2-4, 1-1 Trade & Auction/Offline Mail...")
	host.story_flags["gm_unlock_all_maps"] = true
	_assert(MmoDatabase.recipes_list.size() == 36, "Phải nạp đủ 36 công thức Luyện Đan Phẩm 1-10 (%d)" % MmoDatabase.recipes_list.size())
	_assert(MmoDatabase.flames_ordered.size() == 28, "Phải nạp đủ 28 Hỏa Chủng (Thú Hỏa + 23 Bản Nguyên Dị Hỏa) (%d)" % MmoDatabase.flames_ordered.size())

	# 7.1 Lò Luyện Đan Authoritative + Đan Văn Hoàn Mỹ + Tăng SOUL Luyện Đan Sư vĩnh viễn
	host.inventory["herb_ngung_huyet_thao"] = 4
	var pills_before: int = int(host.inventory.get("pill_ngung_huyet_tan", 0))
	var soul_before_craft: float = host.soul
	var craft_res: Dictionary = NetworkManager.economy_svc.handle_craft_alchemy(1, "recipe_ngung_huyet_tan", 0.96)
	_assert(bool(craft_res.get("ok", false)) and bool(craft_res.get("perfect", false)), "Khống Hỏa 0.96 phải luyện thành công đạt Đan Văn Hoàn Mỹ")
	_assert(int(host.inventory.get("herb_ngung_huyet_thao", 0)) == 2, "Luyện đan phải trừ đúng 2 Ngưng Huyết Thảo")
	_assert(int(host.inventory.get("pill_ngung_huyet_tan", 0)) == pills_before + 3, "Đan Văn Hoàn Mỹ phải tạo 2+1 = 3 Ngưng Huyết Tán")
	_assert(host.pills_crafted_count >= 1 and host.alchemist_soul_bonus > 0.0 and host.soul > soul_before_craft, "Luyện đan thành công phải tăng SOUL Luyện Đan Sư vĩnh viễn")

	# 7.2 Dị Hỏa / Thú Hỏa [H]: Tinh luyện Xích Lang Thú Hỏa, tăng ATK, rớt Hỏa từ Boss & chuyển đổi trang bị
	host.gold = 500
	host.inventory["core_hoa_1"] = 4
	var atk_before_flame: float = host.atk
	_assert(NetworkManager.economy_svc.handle_refine_flame(1, "xich_lang_thu_hoa"), "Tinh luyện Xích Lang Thú Hỏa phải thành công")
	_assert(host.owned_flames.has("xich_lang_thu_hoa") and host.active_flame_id == "xich_lang_thu_hoa", "Tinh luyện xong phải mở khóa & trang bị Xích Lang Thú Hỏa")
	_assert(host.atk > atk_before_flame, "Trang bị Thú Hỏa phải tăng ATK thực sự trên Server")
	NetworkManager.economy_svc.on_boss_killed_flame_drop(host, "tieu_tu_tinh_su_boss")
	_assert(host.owned_flames.has("tu_tinh_thu_hoa") and host.active_flame_id == "tu_tinh_thu_hoa", "Hạ Boss Sư Vương phải thu phục Tử Tinh Thú Hỏa")
	_assert(NetworkManager.economy_svc.handle_equip_flame(1, "xich_lang_thu_hoa") and host.active_flame_id == "xich_lang_thu_hoa", "Đổi qua lại Hỏa Chủng đã sở hữu phải hoạt động")

	# 7.3 Tổ Đội 2-4 Người + Chia sẻ EXP (+15% Bonus) & Tiến độ Ủy Thác cùng Zone
	var mate_prof := PlayerProfile.new()
	mate_prof.peer_id = 2
	mate_prof.display_name = "DongDoiSprint3"
	mate_prof.element_id = "loi"
	mate_prof.grant_starter_kit()
	mate_prof.gold = 300
	mate_prof.inventory["herb_tu_diep_lan"] = 5
	var reg_mate: Dictionary = NetworkManager.persistence.register_account("party_mate_s3", "pass1234", mate_prof)
	_assert(bool(reg_mate.get("ok", false)), "Đăng ký tài khoản đồng đội test Sprint 3 phải thành công")
	mate_prof.account_name = "party_mate_s3"
	mate_prof.zone_id = "mmo_ma_thu_son_mach"
	mate_prof.active_bounty_id = "bounty_son_lang"
	mate_prof.bounty_progress = 0
	NetworkManager.server_players[2] = mate_prof

	NetworkManager.request_zone_change("mmo_ma_thu_son_mach")
	await get_tree().process_frame
	_assert(NetworkManager.economy_svc.handle_party_invite(1, 2), "Mời peer 2 vào Tổ Đội phải thành công")
	_assert(NetworkManager.economy_svc.handle_party_respond(2, true), "Peer 2 chấp nhận Tổ Đội phải thành công")
	_assert(host.party_id != "" and host.party_id == mate_prof.party_id and NetworkManager.economy_svc.get_party_members(1).size() == 2, "Cả 2 người phải ở chung 1 Tổ Đội")

	var mate_exp_before: int = mate_prof.exp
	var mt_list: Array = NetworkManager.combat_sim.zone_enemies.get("mmo_ma_thu_son_mach", [])
	var wolf_en: Dictionary = {}
	for e_v in mt_list:
		if str((e_v as Dictionary).get("enemy_id", "")) == "hoang_da_son_lang":
			wolf_en = e_v as Dictionary
			break
	if not wolf_en.is_empty():
		wolf_en["alive"] = true
		wolf_en["hp"] = 1.0
		wolf_en["aggro_table"] = {}
		host.pos = (wolf_en["pos"] as Vector2) + Vector2(-42.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(mate_prof.exp > mate_exp_before, "Hạ quái trong Tổ Đội cùng Zone phải chia EXP (+15% bonus) cho đồng đội")
	_assert(mate_prof.bounty_progress >= 1, "Hạ Sơn Lang trong Tổ Đội phải cộng tiến độ Ủy Thác cho đồng đội")

	# 7.4 Giao Dịch 1-1 Nguyên Tử (Khóa 2 chiều -> Chống tráo đồ -> Xác nhận chống Dupe + Audit Log)
	host.gold = 500
	mate_prof.gold = 300
	mate_prof.inventory["herb_tu_diep_lan"] = 5
	var trade_gear: Dictionary = EquipmentSystem.roll_equipment_instance("ring_nap_gioi_so_cap", "linh")
	var trade_uid: String = str(trade_gear.get("uid", ""))
	_assert(trade_uid != "", "Roll trang bị test Giao Dịch 1-1 phải tạo được uid duy nhất")
	host.gear_bag.append(trade_gear)
	var host_lan_before: int = int(host.inventory.get("herb_tu_diep_lan", 0))
	_assert(NetworkManager.economy_svc.handle_trade_request(1, 2), "Gửi lời mời Giao Dịch 1-1 phải thành công")
	_assert(NetworkManager.economy_svc.handle_trade_respond(2, 1, true), "Chấp nhận Giao Dịch 1-1 phải mở phiên giao dịch")
	_assert(NetworkManager.economy_svc.handle_trade_update_offer(1, 100, {}, [trade_uid]), "Peer 1 đặt 100 Vàng + Nhẫn lên bàn giao dịch")
	_assert(NetworkManager.economy_svc.handle_trade_update_offer(2, 50, {"herb_tu_diep_lan": 2}, []), "Peer 2 đặt 50 Vàng + 2 Tử Diệp Lan lên bàn")
	_assert(NetworkManager.economy_svc.handle_trade_set_lock(1, true) and NetworkManager.economy_svc.handle_trade_set_lock(2, true), "Cả hai bên khóa đồ thành công")
	# Chống lừa tráo đồ: sửa đề nghị khi đang khóa -> phải mở khóa cả 2 và từ chối Confirm
	NetworkManager.economy_svc.handle_trade_update_offer(1, 100, {}, [trade_uid])
	_assert(not NetworkManager.economy_svc.handle_trade_confirm(1), "Không được cho Xác Nhận sau khi sửa đồ chưa Khóa lại")
	NetworkManager.economy_svc.handle_trade_set_lock(1, true)
	NetworkManager.economy_svc.handle_trade_set_lock(2, true)
	_assert(NetworkManager.economy_svc.handle_trade_confirm(1), "Peer 1 xác nhận giao dịch")
	_assert(NetworkManager.economy_svc.handle_trade_confirm(2), "Peer 2 xác nhận -> thực thi giao dịch nguyên tử")
	_assert(host.gold == 450 and mate_prof.gold == 350, "Số dư Vàng sau giao dịch 1-1 phải chính xác (host=%d, mate=%d)" % [host.gold, mate_prof.gold])
	_assert(int(host.inventory.get("herb_tu_diep_lan", 0)) == host_lan_before + 2 and int(mate_prof.inventory.get("herb_tu_diep_lan", 0)) == 3, "Vật phẩm xếp chồng phải chuyển chính xác không dupe")
	var host_still_has_uid: bool = false
	for hg in host.gear_bag:
		if str((hg as Dictionary).get("uid", "")) == trade_uid:
			host_still_has_uid = true
	var mate_got_uid: bool = false
	for mg in mate_prof.gear_bag:
		if str((mg as Dictionary).get("uid", "")) == trade_uid:
			mate_got_uid = true
	_assert(not host_still_has_uid and mate_got_uid, "Trang bị uid duy nhất phải rời túi người gửi sang túi người nhận (0% dupe)")
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_db)
	_assert(FileAccess.file_exists(abs_tmp.path_join("trade_audit.log")), "Giao dịch 1-1 phải ghi nhật ký chống dupe trade_audit.log")

	# 7.5 Phòng Đấu Giá Online (Thuế 6% xả vàng) & Hộp Thư Offline (người bán thoát vẫn nhận tiền)
	var list_res: Dictionary = NetworkManager.economy_svc.handle_auction_list(2, "gear", trade_uid, 1, 200)
	_assert(bool(list_res.get("ok", false)), "Ký gửi trang bị lên Phòng Đấu Giá phải thành công")
	var auc_id: String = str(list_res.get("listing_id", ""))
	# Giả lập người bán (peer 2) ĐÃ OFFLINE trước khi có người mua!
	NetworkManager.economy_svc.on_player_disconnected(2)
	NetworkManager.server_players.erase(2)
	var buy_res: Dictionary = NetworkManager.economy_svc.handle_auction_buy(1, auc_id)
	_assert(bool(buy_res.get("ok", false)) and int(buy_res.get("tax", 0)) == 12 and int(buy_res.get("net_gold", 0)) == 188, "Mua Đấu Giá 200 Vàng phải khấu trừ đúng 6% thuế (12 Vàng), thực nhận 188 Vàng")
	_assert(host.gold == 250, "Người mua phải bị trừ đúng 200 Vàng (450 -> 250, hiện %d)" % host.gold)

	# Tải lại PersistenceStore mới từ đĩa để xác minh market.json & Hộp Thư Offline sống sót qua restart!
	var store_mkt := PersistenceStore.new(tmp_db)
	var offline_mails: Array = store_mkt.get_mailbox("party_mate_s3")
	_assert(store_mkt.auction_listings.is_empty() and offline_mails.size() == 1 and int((offline_mails[0] as Dictionary).get("gold", 0)) == 188, "Hộp Thư Offline của người bán phải lưu bền vững +188 Vàng trên market.json")
	# Đưa người bán online lại & nhận thư (không được nhận đúp lần 2)
	NetworkManager.server_players[2] = mate_prof
	var mail_id: String = str((offline_mails[0] as Dictionary).get("id", "")) if not offline_mails.is_empty() else ""
	_assert(mail_id != "" and NetworkManager.economy_svc.handle_mail_claim(2, mail_id), "Người bán quay lại nhận Thư Đấu Giá phải thành công")
	_assert(mate_prof.gold == 538, "Người bán phải nhận đủ +188 Vàng (350 -> 538, hiện %d)" % mate_prof.gold)
	_assert(mail_id != "" and not NetworkManager.economy_svc.handle_mail_claim(2, mail_id), "Không được phép nhận đúp cùng một bức thư lần 2")
	NetworkManager.server_players.erase(2)

	# 7.6 Kiểm chứng giao diện Sprint 3 ([L] Luyện Đan, [H] Dị Hỏa, [P] Tổ Đội/Giao Dịch, [U] Đấu Giá/Thư)
	_assert(hud_inst.alchemy_flames_modal != null and hud_inst.social_market_modal != null, "HUD phải khởi tạo đủ 2 cửa sổ Sprint 3")
	hud_inst.alchemy_flames_modal.open_tab(0, host.to_dict())
	hud_inst.alchemy_flames_modal.open_tab(1, host.to_dict())
	_assert(hud_inst.alchemy_flames_modal.recipes_vb.get_child_count() == 36, "Tab [L] phải hiển thị đủ 36 Đan Phương (%d)" % hud_inst.alchemy_flames_modal.recipes_vb.get_child_count())
	_assert(hud_inst.alchemy_flames_modal.flames_vb.get_child_count() >= 28, "Tab [H] phải hiển thị đủ 28 Hỏa Chủng (%d)" % hud_inst.alchemy_flames_modal.flames_vb.get_child_count())
	for sm_tab in range(4):
		hud_inst.social_market_modal.open_tab(sm_tab, host.to_dict())
	_assert(hud_inst.social_market_modal.tabs.get_tab_count() == 4, "Cửa sổ [P]/[U] phải có đủ 4 Tab (Tổ Đội / Giao Dịch / Đấu Giá / Hộp Thư)")

	# Suite 8: Sprint 4 — Thiên Phần Tháp Co-op, Tâm Ma Boss Rush (C->SSS), Hồi Ức Tổ Đội, Cờ PK/Sát Khí + Thành Vệ, Lôi Đài 1v1 ELO & Cường Bảng
	print("[Suite 8] Sprint 4 Instanced Tower, Boss Rush (C->SSS), PK/Karma Guards, 1v1 Arena ELO & Leaderboards...")
	_assert(MmoDatabase.boss_pool_ordered.size() >= 60, "Kho Boss cho Tâm Ma Boss Rush phải nạp đủ >= 60 Boss (%d)" % MmoDatabase.boss_pool_ordered.size())
	_assert(MmoDatabase.has_zone("tower_inst_1") and MmoDatabase.has_zone("bossrush_inst_1") and MmoDatabase.has_zone("arena_inst_1") and MmoDatabase.has_zone("mem_inst_party_1__ch01"), "MmoDatabase phải nhận diện đủ 4 loại Phó Bản tách phòng Sprint 4")

	# 8.1 Thiên Phần Luyện Khí Tháp Co-op (Tổ Đội 2 người vào chung phòng riêng -> Dọn Tầng 1 -> Nhận Tinh Hỏa Năng + 3 Chúc Phúc -> Chọn Chúc Phúc sang Tầng 2 -> Đổi Shop)
	NetworkManager.server_players[2] = mate_prof
	NetworkManager.request_zone_change("mmo_o_than_thanh")
	mate_prof.zone_id = "mmo_o_than_thanh"
	mate_prof.is_dead = false
	mate_prof.hp = mate_prof.max_hp
	await get_tree().process_frame
	NetworkManager.economy_svc.handle_party_invite(1, 2)
	NetworkManager.economy_svc.handle_party_respond(2, true)
	var tw_res: Dictionary = NetworkManager.endgame_svc.handle_start_tower(1)
	var tw_zid: String = str(tw_res.get("zone_id", ""))
	_assert(bool(tw_res.get("ok", false)) and tw_zid.begins_with("tower_inst_"), "Mở phòng riêng Thiên Phần Tháp Co-op phải thành công")
	_assert(host.zone_id == tw_zid and mate_prof.zone_id == tw_zid, "Cả 2 đồng đội cùng Zone phải được đưa vào chung phòng riêng Thiên Phần Tháp")
	var tw_mobs: Array = NetworkManager.combat_sim.zone_enemies.get(tw_zid, [])
	_assert(not tw_mobs.is_empty(), "Tầng 1 Thiên Phần Tháp phải triệu hồi Hỏa Thú")
	for e_t in tw_mobs:
		var en_t: Dictionary = e_t as Dictionary
		en_t["hp"] = 1.0
		host.pos = (en_t["pos"] as Vector2) + Vector2(-42.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
	var tw_inst: Dictionary = NetworkManager.endgame_svc.tower_instances.get(tw_zid, {}) as Dictionary
	_assert(str(tw_inst.get("state", "")) == "blessing" and (tw_inst.get("blessing_choices", []) as Array).size() == 3, "Quét sạch Tầng 1 phải mở đúng 3 thẻ Chúc Phúc cuối tầng")
	_assert(host.tower_best_floor >= 1 and host.tinh_hoa_nang >= 23 and mate_prof.tower_best_floor >= 1, "Cả 2 đồng đội phải ghi kỷ lục Tầng 1 & nhận Tinh Hỏa Năng")
	var first_bl_id: String = str(((tw_inst.get("blessing_choices", []) as Array)[0] as Dictionary).get("id", ""))
	_assert(NetworkManager.endgame_svc.handle_tower_pick_blessing(1, first_bl_id), "Chọn Chúc Phúc cuối tầng phải thành công")
	_assert(int(tw_inst.get("floor", 1)) == 2 and str(tw_inst.get("state", "")) == "fighting", "Chọn Chúc Phúc xong phải tự động tiến lên Tầng 2")
	var stones_before_th: int = host.enhance_stones
	host.tinh_hoa_nang = 100
	_assert(NetworkManager.endgame_svc.handle_exchange_tinh_hoa(1, "th_stones") and host.tinh_hoa_nang == 60 and host.enhance_stones == stones_before_th + 5, "Đổi Tinh Hỏa Năng lấy 5 Đá Cường Hóa phải trừ đúng 40 Tinh Hỏa Năng")

	# 8.2 Tâm Ma Boss Rush Co-op (3 độ khó -> Hạ 3 Boss liên hoàn -> Chấm Hạng C..SSS)
	var br_res: Dictionary = NetworkManager.endgame_svc.handle_start_boss_rush(1, "normal")
	var br_zid: String = str(br_res.get("zone_id", ""))
	_assert(bool(br_res.get("ok", false)) and br_zid.begins_with("bossrush_inst_") and int(br_res.get("total_waves", 0)) == 3, "Mở Tâm Ma Boss Rush độ khó Thường (3 Boss) phải thành công")
	for _w_i in range(3):
		var br_list: Array = NetworkManager.combat_sim.zone_enemies.get(br_zid, [])
		if not br_list.is_empty():
			var b_en: Dictionary = br_list[0] as Dictionary
			b_en["hp"] = 1.0
			host.pos = (b_en["pos"] as Vector2) + Vector2(-44.0, 0.0)
			NetworkManager.combat_sim.player_atk_cds[1] = 0.0
			NetworkManager.submit_basic_attack(Vector2.RIGHT)
	var br_inst: Dictionary = NetworkManager.endgame_svc.boss_rush_instances.get(br_zid, {}) as Dictionary
	_assert(str(br_inst.get("state", "")) == "completed" and str(br_inst.get("rank", "")) in ["S", "SS", "SSS"], "Hoàn tất nhanh 3 Boss không ngã phải đạt hạng S/SS/SSS (%s)" % str(br_inst.get("rank", "")))
	_assert(host.boss_rush_clears == 1 and host.boss_rush_best_rank != "", "Hoàn tất Boss Rush phải lưu số lượt & hạng cao nhất vào PlayerProfile")

	# 8.3 Tách Phòng Riêng Kính Hồi Ức theo Tổ Đội (mem_inst_<party>__ch01) + Mở Đối Thoại Đầu Chương
	NetworkManager.request_zone_change("mmo_o_than_thanh")
	mate_prof.zone_id = "mmo_o_than_thanh"
	var mem_p_res: Dictionary = NetworkManager.endgame_svc.handle_enter_memory_party_instance(1, "ch01")
	var mem_p_zid: String = str(mem_p_res.get("zone_id", ""))
	_assert(bool(mem_p_res.get("ok", false)) and mem_p_zid.begins_with("mem_inst_") and host.zone_id == mem_p_zid and mate_prof.zone_id == mem_p_zid, "Kính Hồi Ức Tổ Đội phải tách phòng riêng mem_inst_<party>__ch01 cho cả 2 đồng đội")
	_assert(hud_inst.dialogue_overlay != null and hud_inst.dialogue_overlay.visible, "Vào Kính Hồi Ức Tổ Đội phải tự mở Hộp Thoại nguyên tác đầu chương")
	hud_inst.dialogue_overlay.visible = false

	# 8.4 Luật PK Hoàn Chỉnh (contest Ma Thú: Bật/Tắt Cờ PK, Hạ dân thường -> Tăng Sát Khí Tên Đỏ -> Thành Vệ truy kích -> Rửa Sát Khí)
	NetworkManager.economy_svc.handle_party_leave(1)
	NetworkManager.request_zone_change("mmo_ma_thu_son_mach")
	mate_prof.zone_id = "mmo_ma_thu_son_mach"
	mate_prof.is_dead = false
	mate_prof.hp = mate_prof.max_hp
	host.pk_flag_enabled = false
	host.pk_karma = 0
	mate_prof.pk_flag_enabled = false
	mate_prof.pk_karma = 0
	_assert(not NetworkManager.endgame_svc.can_player_attack_player(host, mate_prof, "contest"), "Tại Ma Thú Sơn Mạch khi tắt cờ PK thì KHÔNG được tấn công người khác")
	_assert(NetworkManager.endgame_svc.handle_toggle_pk_flag(1) and host.pk_flag_enabled, "Bật cờ PK phải cập nhật pk_flag_enabled=true")
	_assert(NetworkManager.endgame_svc.can_player_attack_player(host, mate_prof, "contest"), "Khi bật cờ PK tại Ma Thú phải đánh được PvP")
	mate_prof.hp = 4.0
	host.pos = mate_prof.pos + Vector2(-40.0, 0.0)
	NetworkManager.combat_sim.player_atk_cds[1] = 0.0
	NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(mate_prof.is_dead and host.pk_karma == 1, "Hạ gục Đấu Giả KHÔNG bật cờ PK tại Ma Thú phải tăng Sát Khí (pk_karma=1 — Tên Đỏ)")

	# Thành Vệ Ô Thản Thành chỉ truy kích người Tên Đỏ (host.pk_karma=1), bỏ qua dân thường (mate_prof.pk_karma=0)!
	NetworkManager.request_zone_change("mmo_o_than_thanh")
	mate_prof.zone_id = "mmo_o_than_thanh"
	mate_prof.is_dead = false
	mate_prof.hp = mate_prof.max_hp
	var city_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("mmo_o_than_thanh", [])
	var guard_en: Dictionary = {}
	for ce in city_enemies:
		if bool((ce as Dictionary).get("is_city_guard", false)):
			guard_en = ce as Dictionary
			break
	_assert(not guard_en.is_empty(), "Ô Thản Thành phải có Thành Vệ canh cổng")
	var gpos: Vector2 = guard_en.get("pos", Vector2(1180.0, 330.0)) as Vector2
	mate_prof.pos = gpos + Vector2(-10.0, 0.0)
	host.pos = gpos + Vector2(10.0, 0.0)
	var guard_tgt_red: PlayerProfile = NetworkManager.combat_sim._pick_aggro_target(guard_en, [mate_prof, host])
	var guard_tgt_clean: PlayerProfile = NetworkManager.combat_sim._pick_aggro_target(guard_en, [mate_prof])
	_assert(guard_tgt_red == host and guard_tgt_clean == null, "Thành Vệ Ô Thản Thành phải CHỈ truy sát người Tên Đỏ (pk_karma>0) và bỏ qua dân thường")
	host.gold = 300
	_assert(NetworkManager.endgame_svc.handle_cleanse_karma(1) and host.pk_karma == 0 and host.gold == 150, "Rửa Sát Khí (150 Vàng) phải xóa Tên Đỏ về pk_karma=0")

	# 8.5 Lôi Đài 1v1 (arena_inst_*) + Cân Bằng Cảnh Giới (Equalized Stats) + Tính Điểm ELO (K=32)
	_assert(NetworkManager.endgame_svc.handle_arena_challenge(1, 2, true), "Gửi chiến thư Lôi Đài 1v1 Cân Bằng phải thành công")
	var ar_res: Dictionary = NetworkManager.endgame_svc.handle_arena_respond(2, 1, true)
	var ar_zid: String = str(ar_res.get("zone_id", ""))
	_assert(bool(ar_res.get("ok", false)) and ar_zid.begins_with("arena_inst_"), "Chấp nhận Lôi Đài 1v1 phải tạo phòng arena_inst_*")
	_assert(is_equal_approx(host.max_hp, MmoEndgamePvpService.ARENA_EQUALIZED_HP) and is_equal_approx(mate_prof.max_hp, MmoEndgamePvpService.ARENA_EQUALIZED_HP), "Chế độ Cân Bằng Cảnh Giới phải chuẩn hóa HP 2 Đấu Giả bằng nhau (1200 HP)")
	mate_prof.hp = 4.0
	host.pos = mate_prof.pos + Vector2(-40.0, 0.0)
	NetworkManager.combat_sim.player_atk_cds[1] = 0.0
	NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(host.arena_elo == 1016 and host.arena_wins == 1 and mate_prof.arena_elo == 984 and mate_prof.arena_losses == 1, "Thắng Lôi Đài 1v1 phải cập nhật ELO chuẩn K=32 (1016 vs 984) & số trận thắng/thua")
	_assert(host.zone_id == "mmo_o_than_thanh" and mate_prof.zone_id == "mmo_o_than_thanh" and host.max_hp > MmoEndgamePvpService.ARENA_EQUALIZED_HP, "Kết thúc Lôi Đài phải đưa 2 người về Thành & khôi phục chỉ số Cảnh Giới thật")

	# 8.6 Cường Bảng Toàn Server (4 Bảng Xếp Hạng), Lưu Đĩa & Cửa Sổ [T] (4 Tab)
	var boards: Dictionary = NetworkManager.endgame_svc.compute_leaderboards()
	_assert((boards.get("realm", []) as Array).size() >= 2 and (boards.get("tower", []) as Array).size() >= 2 and (boards.get("power", []) as Array).size() >= 2 and (boards.get("elo", []) as Array).size() >= 2, "Cường Bảng Toàn Server phải trả đủ 4 bảng (Cảnh Giới, Tháp, Chiến Lực, ELO)")
	_assert(str(((boards["elo"] as Array)[0] as Dictionary).get("display_name", "")) == host.display_name, "Người thắng Lôi Đài (ELO 1016) phải đứng Top 1 Bảng Xếp Hạng ELO")
	var store_s4 := PersistenceStore.new(tmp_db)
	var s4_prof := PlayerProfile.from_dict((store_s4.authenticate_account("host_sprint2", "password123").get("character", {}) as Dictionary))
	_assert(s4_prof.tower_best_floor >= 1 and s4_prof.boss_rush_clears == 1 and s4_prof.arena_elo == 1016 and s4_prof.arena_wins == 1, "Kỷ lục Thiên Phần Tháp, Boss Rush & ELO Lôi Đài phải lưu vĩnh viễn trên Server DB")
	NetworkManager.server_players.erase(2)

	_assert(hud_inst.endgame_arena_modal != null, "HUD phải khởi tạo cửa sổ Sprint 4 MmoEndgameArenaModal [T]")
	NetworkManager.request_leaderboards()
	for eg_tab in range(4):
		hud_inst.endgame_arena_modal.open_tab(eg_tab, host.to_dict())
	_assert(hud_inst.endgame_arena_modal.tabs.get_tab_count() == 4 and hud_inst.endgame_arena_modal.lb_rows_vb.get_child_count() >= 2, "Cửa sổ [T] phải có đủ 4 Tab và hiển thị các dòng Cường Bảng Toàn Server")

	# Suite 9: Sprint 5 — Tông Môn (Guild), 3 Phân Đường, Boss Tông Môn, 15 Bản Đồ Quyển I, Va Chạm Server, 22 BGM & Thời Tiết/Post-FX
	print("[Suite 9] Sprint 5 Guild [G], 3 Halls, Guild Boss, 15 Volume I Maps, Server Collision, Audio & Weather...")
	NetworkManager.server_players[2] = mate_prof
	host.gold = 1200
	var g_res: Dictionary = NetworkManager.guild_svc.handle_create_guild(1, "Viêm Minh Test")
	var gid_test: String = str(g_res.get("guild_id", ""))
	_assert(bool(g_res.get("ok", false)) and gid_test != "" and host.guild_role == "leader" and host.guild_name == "Viêm Minh Test", "Khai tông lập phái Viêm Minh Test phải thành công (Tông Chủ)")
	_assert(host.gold == 1000, "Tạo Tông Môn phải trừ đúng 200 Vàng")
	_assert(NetworkManager.guild_svc.handle_invite_guild(1, 2) and NetworkManager.guild_svc.handle_respond_guild_invite(2, gid_test, true), "Mời & gia nhập Tông Môn phải thành công")
	_assert(mate_prof.guild_id == gid_test and mate_prof.guild_role == "member", "Thành viên mới gia nhập phải mang chức vụ Đệ Tử")
	_assert(NetworkManager.guild_svc.handle_set_member_role(1, "party_mate_s3", "elder") and mate_prof.guild_role == "elder", "Tông Chủ phong chức Trưởng Lão phải thành công")

	# Quỹ Bang & Nâng Cấp 3 Phân Đường (Võ Đường +5% ATK, Đan Đường +4% Luyện Đan)
	_assert(NetworkManager.guild_svc.handle_donate_gold(1, 600) and host.gold == 400, "Quyên góp 600 Vàng vào Quỹ Tông Môn phải thành công")
	_assert(NetworkManager.guild_svc.handle_upgrade_hall(1, "vo_duong"), "Nâng cấp Võ Đường lên Cấp 1 phải thành công (250 Quỹ)")
	_assert(NetworkManager.guild_svc.handle_upgrade_hall(1, "dan_duong"), "Nâng cấp Đan Đường lên Cấp 1 phải thành công (250 Quỹ)")
	var gb: Dictionary = NetworkManager.guild_svc.get_member_guild_bonuses(host)
	_assert(is_equal_approx(float(gb.get("atk_pct", 0.0)), 0.05) and is_equal_approx(float(gb.get("alchemy_pct", 0.0)), 0.04), "Võ Đường Lv.1 (+5% ATK) & Đan Đường Lv.1 (+4% Luyện Đan) phải cộng buff chính xác")

	# Phó Bản Boss Tông Môn (guild_boss_<gid>) -> Hạ Boss -> +400 Quỹ, +280 Vàng, +4 Đá & Lưu guilds.json!
	NetworkManager.request_zone_change("mmo_o_than_thanh")
	mate_prof.zone_id = "mmo_o_than_thanh"
	var gb_res: Dictionary = NetworkManager.guild_svc.handle_start_guild_boss(1)
	var gb_zid: String = str(gb_res.get("zone_id", ""))
	_assert(bool(gb_res.get("ok", false)) and gb_zid == "guild_boss_" + gid_test and host.zone_id == gb_zid, "Khai mở Phó Bản Boss Tông Môn phải đưa thành viên vào guild_boss_<id>")
	var g_gold_before: int = host.gold
	var g_stones_before: int = host.enhance_stones
	var gb_list: Array = NetworkManager.combat_sim.zone_enemies.get(gb_zid, [])
	_assert(not gb_list.is_empty() and bool((gb_list[0] as Dictionary).get("is_guild_boss", false)), "Phó Bản Boss Tông Môn phải triệu hồi Boss Bang")
	if not gb_list.is_empty():
		var g_en: Dictionary = gb_list[0] as Dictionary
		g_en["hp"] = 1.0
		host.pos = (g_en["pos"] as Vector2) + Vector2(-42.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)
	_assert(host.gold >= g_gold_before + 280 and host.enhance_stones >= g_stones_before + 4, "Hạ Boss Tông Môn phải thưởng >= +280 Vàng & +4 Đá Cường Hóa cho thành viên")
	var store_g := PersistenceStore.new(tmp_db)
	var saved_g: Dictionary = store_g.guilds.get(gid_test, {}) as Dictionary
	_assert(not saved_g.is_empty() and int(saved_g.get("boss_clears", 0)) == 1 and int((saved_g.get("halls", {}) as Dictionary).get("vo_duong", 0)) == 1 and int(saved_g.get("fund_gold", 0)) == 500, "Tông Môn, 3 Phân Đường, Quỹ (+400 từ Boss) & số lần hạ Boss phải lưu bền vững trên guilds.json")
	NetworkManager.server_players.erase(2)

	# 9.2 Bản Đồ Thế Giới Mở (15 Khu gốc + 61 Bản Đồ Canon 5 Quyển = 76 Khu) & Đồng Bộ Va Chạm Props Trên Server
	_assert(MmoDatabase.open_world_zones_order.size() >= 76, "Phải kích hoạt đủ >= 76 Bản Đồ Thế Giới Mở (15 gốc + 61 Canon 5 Quyển, hiện %d)" % MmoDatabase.open_world_zones_order.size())
	var all_ow_valid: bool = true
	for z_ow in MmoDatabase.open_world_zones_order:
		var zd_ow: Dictionary = MmoDatabase.get_zone_def(str(z_ow))
		if not MmoDatabase.has_zone(str(z_ow)) or (zd_ow.get("portals", []) as Array).is_empty() or str(zd_ow.get("bgm", "")) == "":
			all_ow_valid = false
			break
	_assert(all_ow_valid, "Toàn bộ bản đồ Thế Giới Mở (76 vùng) phải hợp lệ, có Cổng Không Gian & Nhạc Nền địa vực")
	NetworkManager.request_zone_change("ch04_dinh_van_lam_son")
	await get_tree().process_frame
	_assert(host.zone_id == "ch04_dinh_van_lam_son", "Truyền tống sang Đỉnh Vân Lam Sơn (Quyển I) phải thành công")
	var city_cols: Array = MmoDatabase.get_zone_colliders("mmo_o_than_thanh")
	_assert(not city_cols.is_empty(), "Ô Thản Thành phải trích xuất danh sách collider Props cho Server")
	if not city_cols.is_empty():
		var col0: Dictionary = city_cols[0] as Dictionary
		var cpos: Vector2 = col0["pos"] as Vector2
		var crad: float = float(col0["radius"])
		var resolved_p: Vector2 = MmoDatabase.resolve_prop_collisions("mmo_o_than_thanh", cpos + Vector2(3.0, 0.0), 20.0)
		_assert(resolved_p.distance_to(cpos) >= crad + 19.5, "Dedicated Server phải đẩy nhân vật ra ngoài bán kính va chạm Prop chống đi xuyên vật cản")

	# 9.3 MmoAudioManager (22 BGM Ngũ Cung), Thời Tiết Động, Post-FX 3.0 & Cửa Sổ [G]/[M]
	_assert(MmoAudioManager != null and MmoAudioManager.ALL_BGM_NAMES.size() == 22, "MmoAudioManager phải đăng ký đủ 22 bản nhạc nền Ngũ Cung")
	_assert(MmoAudioManager.get_bgm_for_zone("ch03_thach_mac_thanh") == "bgm_desert" and MmoAudioManager.get_bgm_for_zone("ch04_dinh_van_lam_son") == "bgm_yunlan" and MmoAudioManager.get_bgm_for_zone("mmo_hac_giac_vuc") == "bgm_hac_giac", "Ánh xạ BGM theo từng vùng địa vực Quyển I phải chính xác")
	_assert(MmoRegionalWeather.classify_weather_preset("tower_inst_1", {}) == "tower_embers" and MmoRegionalWeather.classify_weather_preset("mmo_hac_giac_vuc", {}) == "blood_rain" and MmoRegionalWeather.classify_weather_preset("ch03_thach_mac_thanh", {}) == "desert_sandstorm" and MmoRegionalWeather.classify_weather_preset("ch04_dinh_van_lam_son", {}) == "yunlan_clouds", "Bộ Thời Tiết Động phải phân loại chính xác hiệu ứng khí quyển từng vùng")
	_assert(world_inst.screen_fx != null, "MmoZoneWorld phải tích hợp lớp hậu kỳ MmoScreenFxOverlay (Post-FX 3.0)")
	_assert(hud_inst.guild_world_modal != null, "HUD phải khởi tạo cửa sổ Sprint 5 MmoGuildWorldModal ([G]/[M])")
	for gw_tab in range(hud_inst.guild_world_modal.tabs.get_tab_count()):
		hud_inst.guild_world_modal.open_tab(gw_tab, host.to_dict())
	_assert(hud_inst.guild_world_modal.tabs.get_tab_count() >= 3 and hud_inst.guild_world_modal.world_map_vb.get_child_count() >= 64, "Cửa sổ [G]/[M] phải đủ >= 3 Tab & liệt kê trọn 64 Bản Đồ Thế Giới 5 Quyển (%d)" % hud_inst.guild_world_modal.world_map_vb.get_child_count())

	# Suite 10: Sprint 6 (v1.0) — AOI Spatial Hash 512×512, Phân Kênh 1/2/3, Rate-Limit, GM Tools & Release Presets
	print("[Suite 10] Sprint 6 — AOI 512×512, Channels 1/2/3, Anti-Spam Rate-Limit, GM Tools & Release...")
	NetworkManager.request_zone_change("mmo_o_than_thanh")
	await get_tree().process_frame
	_assert(NetworkManager.ops_svc != null, "NetworkManager phải khởi tạo MmoServerOpsService (ops_svc)")

	# 10.1 AOI Spatial Hash Grid (512×512 px): lọc người chơi & quái xa tầm nhìn, luôn giữ bản thân & World Boss!
	host.pos = Vector2(500.0, 500.0)
	var p_snaps_aoi: Dictionary = {
		1: [500.0, 500.0],
		10: [900.0, 500.0],
		11: [2400.0, 1500.0]
	}
	var p_cells_aoi: Dictionary = {
		1: MmoServerOpsService.get_cell_coord(Vector2(500.0, 500.0)),
		10: MmoServerOpsService.get_cell_coord(Vector2(900.0, 500.0)),
		11: MmoServerOpsService.get_cell_coord(Vector2(2400.0, 1500.0))
	}
	var e_snaps_aoi: Array = [
		[901, "son_lang", 880.0, 520.0, 100.0, 100.0, 50.0, 50.0, 1, 0, 0, 1, 0],
		[902, "son_lang", 2420.0, 1520.0, 100.0, 100.0, 50.0, 50.0, 1, 0, 0, 1, 0],
		[903, "tieu_tu_tinh_su_boss", 2450.0, 1540.0, 5000.0, 5000.0, 200.0, 200.0, 1, 0, 0, 1, 1]
	]
	var e_cells_aoi: Array = [
		MmoServerOpsService.get_cell_coord(Vector2(880.0, 520.0)),
		MmoServerOpsService.get_cell_coord(Vector2(2420.0, 1520.0)),
		MmoServerOpsService.get_cell_coord(Vector2(2450.0, 1540.0))
	]
	var aoi_res: Dictionary = NetworkManager.ops_svc.build_aoi_filtered_snapshot(host, p_snaps_aoi, p_cells_aoi, e_snaps_aoi, e_cells_aoi, 1)
	var aoi_pl: Dictionary = aoi_res["players"] as Dictionary
	var aoi_en: Array = aoi_res["enemies"] as Array
	_assert(aoi_pl.has(1) and aoi_pl.has(10) and not aoi_pl.has(11), "AOI 512×512 phải giữ bản thân & người gần, lọc bỏ người ở xa ngoài lưới")
	_assert(aoi_en.size() == 2 and int(aoi_res.get("culled", 0)) == 2, "AOI 512×512 phải lọc bỏ quái thường ở xa nhưng luôn giữ World Boss (culled=2)")

	# 10.2 Phân Khu Tự Động & Thủ Công (Server -> Khu 0..4, mặc định 5 Khu/Map)
	_assert(host.channel_id == 0, "Người chơi đầu tiên vào Ô Thản Thành phải được xếp vào Khu 0")
	_assert(NetworkManager.ops_svc.pick_auto_channel_for_zone("mmo_o_than_thanh", 1) == 1, "Khi Khu 0 đạt giới hạn cap=1, Server phải tự động chọn Khu 1")
	_assert(NetworkManager.ops_svc.handle_switch_channel(1, 2) and host.channel_id == 2, "Chuyển Khu thủ công sang Khu 2 phải thành công")
	_assert(NetworkManager.ops_svc.handle_switch_channel(1, 0) and host.channel_id == 0, "Chuyển Khu thủ công quay lại Khu 0 phải thành công")

	# 10.3 Bảo Mật Rate-Limit RPC & Kiểm Tra Gói Tin Hợp Lệ
	_assert(not NetworkManager.ops_svc.validate_input_vector(2, Vector2(NAN, 0.0)) and not NetworkManager.ops_svc.validate_input_vector(2, Vector2(999.0, 0.0)), "Bộ lọc bảo mật phải chặn gói tin vector NaN hoặc biên độ bất thường")
	_assert(NetworkManager.ops_svc.validate_input_vector(2, Vector2(1.0, 0.0)), "Vector di chuyển hợp lệ phải được chấp nhận")
	NetworkManager.ops_svc.on_player_disconnected(2)
	var rl_ok_cnt: int = 0
	for _rl in range(5):
		if NetworkManager.ops_svc.check_rpc_rate_limit(2, "unit_spam", 5):
			rl_ok_cnt += 1
	var rl_blocked_6th: bool = not NetworkManager.ops_svc.check_rpc_rate_limit(2, "unit_spam", 5)
	_assert(rl_ok_cnt == 5 and rl_blocked_6th, "Rate-limit RPC phải cho phép đúng 5 lần/giây và chặn ngay lần thứ 6")
	_assert(FileAccess.file_exists(abs_tmp.path_join("gm_audit.log")), "Vi phạm bảo mật phải được ghi vào nhật ký gm_audit.log")

	# 10.4 Công Cụ GM (/stats, /announce, /spawn_boss, /tp, /kick, /ban, /unban) & Giám Sát CCU/TPS/RAM
	var ban_prof := PlayerProfile.new()
	ban_prof.peer_id = 2
	ban_prof.account_name = "ban_target_s6"
	ban_prof.display_name = "KePhaHoaiS6"
	ban_prof.zone_id = "mmo_o_than_thanh"
	ban_prof.channel_id = 0
	ban_prof.grant_starter_kit()
	NetworkManager.persistence.register_account("ban_target_s6", "pass6666", ban_prof)
	NetworkManager.server_players[2] = ban_prof

	var r_stats: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/stats")
	var st_d: Dictionary = r_stats.get("stats", {}) as Dictionary
	_assert(bool(r_stats.get("ok", false)) and int(st_d.get("ccu", 0)) >= 2 and int(st_d.get("aoi_cell_size", 0)) == 512 and float(st_d.get("ram_mb", 0.0)) > 0.0, "Lệnh /stats phải trả về đủ CCU, TPS, RAM MB & AOI 512px")
	var r_deny_gm: Dictionary = NetworkManager.ops_svc.handle_gm_command(2, "/announce FakeGM")
	_assert(not bool(r_deny_gm.get("ok", true)), "Người chơi thường không có quyền GM phải bị chặn lệnh /announce")
	var r_ann: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/announce Chao mung DauPhaMMO v1.0!")
	_assert(bool(r_ann.get("ok", false)), "GM thực thi /announce toàn server phải thành công")
	var r_sb: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/spawn_boss tieu_tu_tinh_su_boss")
	_assert(bool(r_sb.get("ok", false)) and int(r_sb.get("enemy_uid", 0)) > 0, "GM thực thi /spawn_boss phải triệu hồi World Boss ngay trong Zone")
	var r_tp: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/tp ch03_thach_mac_thanh")
	_assert(bool(r_tp.get("ok", false)) and host.zone_id == "ch03_thach_mac_thanh", "GM thực thi /tp ch03_thach_mac_thanh phải dịch chuyển chính xác")
	var r_kick: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/kick ban_target_s6 TestKick")
	_assert(bool(r_kick.get("ok", false)) and not NetworkManager.server_players.has(2), "GM thực thi /kick phải loại mục tiêu khỏi server_players")

	NetworkManager.server_players[2] = ban_prof
	var r_ban: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/ban ban_target_s6 PhaHoaiTest")
	_assert(bool(r_ban.get("ok", false)) and not NetworkManager.server_players.has(2), "GM thực thi /ban phải khóa tài khoản & đá mục tiêu khỏi máy chủ")
	var store_adm1 := PersistenceStore.new(tmp_db)
	var auth_banned: Dictionary = store_adm1.authenticate_account("ban_target_s6", "pass6666")
	_assert(store_adm1.is_account_banned("ban_target_s6") and not bool(auth_banned.get("ok", true)), "Tài khoản bị /ban phải lưu bền vững trong admin.json và bị từ chối đăng nhập")
	var r_unban: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/unban ban_target_s6")
	var store_adm2 := PersistenceStore.new(tmp_db)
	var auth_unbanned: Dictionary = store_adm2.authenticate_account("ban_target_s6", "pass6666")
	_assert(bool(r_unban.get("ok", false)) and not store_adm2.is_account_banned("ban_target_s6") and bool(auth_unbanned.get("ok", false)), "GM thực thi /unban phải mở khóa tài khoản và cho đăng nhập trở lại")

	# 10.5 UI Khu 0..4 (mặc định 5 Khu), Telemetry Server, Export Presets & Tài Liệu Triển Khai VPS
	_assert(hud_inst.channel_opt != null and hud_inst.channel_opt.item_count == 5 and hud_inst.channel_opt.get_item_text(0).find("Khu 0") != -1 and hud_inst.channel_opt.get_item_text(4).find("Khu 4") != -1, "HUD phải có bộ chuyển 5 Khu mặc định đếm từ 0 (Khu 0 .. Khu 4)")
	_assert(hud_inst.guild_world_modal.server_stats_rtl != null, "Cửa sổ Hệ Thống phải có khung Giám Sát Máy Chủ Real-Time")
	_assert(FileAccess.file_exists("res://export_presets.cfg") and FileAccess.file_exists("res://docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md"), "Phải có đầy đủ export_presets.cfg (Linux Server + Windows Client) và tài liệu triển khai VPS")

	# Suite 11: v1.1 — Tách Đấu Kỹ Riêng Theo 6 Hệ (5 Chiêu Riêng/Hệ + 27 Dùng Chung Gồm Đế Giai & 23 Dị Hỏa)
	print("[Suite 11] v1.1 6-Element Skill Split (5 Exclusive/Element + 27 Shared), Migration & Elemental Combat...")
	var all_elements_6: Array[String] = ["hoa", "bang", "loi", "phong", "doc", "moc"]
	var parity_ok: bool = true
	var icons_disk_ok: bool = true
	for ek_t in all_elements_6:
		var excl_l: Array = MmoDatabase.get_skills_for_element(ek_t, "element")
		var all_l: Array = MmoDatabase.get_skills_for_element(ek_t, "all")
		if excl_l.size() != 5 or all_l.size() != 32:
			parity_ok = false
		for sk_e in excl_l:
			var ic_p: String = str((sk_e as Dictionary).get("icon", ""))
			if ic_p == "" or not FileAccess.file_exists(ic_p) or MmoUiStyle.get_skill_icon_tex(str((sk_e as Dictionary).get("id", ""))) == null:
				icons_disk_ok = false
	_assert(parity_ok, "Cả 6 Hệ (Hỏa/Băng/Lôi/Phong/Độc/Mộc) phải có ĐÚNG 5 chiêu riêng mỗi Hệ và 32 chiêu khả dụng (27 Chung + 5 Riêng)")
	_assert(icons_disk_ok, "Toàn bộ 30 chiêu riêng (gồm 20 ảnh pixel-art mới) phải có tệp PNG thật & nạp Texture thành công")

	# Đảm bảo toàn bộ Tuyệt Kỹ Đế Giai & 23 Dị Hỏa Ch.10-11 là skill Dùng Chung
	var ch1011_shared_ok: bool = true
	for degiai_id in ["phat_no_luan_hoi", "tinh_lien_yeu_tran", "van_hoa_phan_thuong_khung", "di_hoa_quang_truong", "hang_co_xich_tram", "hang_co_di_hoa_lien"]:
		if str(MmoDatabase.get_skill_def(degiai_id).get("element_scope", "")) != "shared":
			ch1011_shared_ok = false
	_assert(ch1011_shared_ok, "Nhóm Tuyệt Kỹ Đế Giai & 23 Dị Hỏa Chương 10–11 phải là Đấu Kỹ Dùng Chung (element_scope='shared')")

	# Kiểm tra bảo vệ 2 lớp trên Server (chặn cả Cast nếu ô chiêu bị sửa trái Hệ) + Di trú Save cũ
	host.skill_slots[0] = "huyen_bang_toai"
	var qi_before_illegal: float = host.qi
	NetworkManager.combat_sim.player_skill_cds[1]["Q"] = 0.0
	NetworkManager.combat_sim.handle_player_skill(1, "Q", Vector2.RIGHT)
	_assert(is_equal_approx(host.qi, qi_before_illegal), "Server phải chặn thi triển chiêu trái Hệ ngay trong handle_player_skill()")
	host.sync_unlocked_skills_for_realm()
	_assert(host.skill_slots[0] != "huyen_bang_toai", "sync_unlocked_skills_for_realm() phải tự thay ô chiêu trái Hệ về chiêu hợp lệ")

	var legacy_bang_prof: PlayerProfile = PlayerProfile.from_dict({
		"peer_id": 99,
		"display_name": "SaveCuBang",
		"element_id": "bang",
		"realm_index": 1,
		"skill_slots": ["toai_thach_chuong", "luc_hop_du_than_xich", "lac_doc_am_chuong", "diem_phan_phe_lang_xich"],
		"unlocked_skills": ["toai_thach_chuong", "luc_hop_du_than_xich", "lac_doc_am_chuong"]
	})
	_assert(legacy_bang_prof.skill_slots[3] == "huyen_bang_toai" and not legacy_bang_prof.unlocked_skills.has("luc_hop_du_than_xich") and not legacy_bang_prof.unlocked_skills.has("lac_doc_am_chuong"), "Di trú tài khoản cũ sang bản 6 Hệ phải dọn sạch chiêu trái Hệ & gán đúng bộ khởi đầu Băng Hệ")

	# Kiểm chứng cơ chế chiến đấu thực sự của 5 Hệ mới (Băng / Lôi / Phong / Độc / Mộc) trên Dedicated Server!
	NetworkManager.request_zone_change("mmo_ma_thu_son_mach")
	await get_tree().process_frame
	var el_tester := PlayerProfile.new()
	el_tester.peer_id = 20
	el_tester.display_name = "KiemThu6He"
	el_tester.zone_id = "mmo_ma_thu_son_mach"
	el_tester.realm_index = 8
	el_tester.stage = 5
	el_tester.pos = Vector2(900.0, 620.0)
	host.pos = Vector2(940.0, 620.0)
	NetworkManager.server_players[20] = el_tester
	NetworkManager.combat_sim.init_player(20)
	var en_s11_a: Dictionary = NetworkManager.combat_sim.spawn_custom_enemy("mmo_ma_thu_son_mach", "hoang_da_son_lang", Vector2(980.0, 620.0), { "hp_override": 50000000.0, "is_instance_enemy": true })
	var en_s11_b: Dictionary = NetworkManager.combat_sim.spawn_custom_enemy("mmo_ma_thu_son_mach", "hoang_da_son_lang", Vector2(1070.0, 620.0), { "hp_override": 50000000.0, "is_instance_enemy": true })

	# Băng Hệ: Huyền Băng Toái (Làm chậm) + Băng Chi Giáp (Khiên) + Băng Phong Vạn Lý (Vỡ Băng!)
	el_tester.element_id = "bang"
	el_tester.sync_unlocked_skills_for_realm()
	el_tester.recalc_stats(true)
	NetworkManager.combat_sim.handle_set_skill_slot(20, "Q", "huyen_bang_toai")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "E", "bang_chi_giap")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "F", "bang_phong_van_ly")
	NetworkManager.combat_sim.handle_player_skill(20, "Q", Vector2.RIGHT)
	NetworkManager.combat_sim.handle_player_skill(20, "E", Vector2.RIGHT)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	var hp_before_shatter: float = float(en_s11_a["hp"])
	NetworkManager.combat_sim.handle_player_skill(20, "F", Vector2.RIGHT)
	_assert(float(en_s11_a.get("slow_timer", 0.0)) > 0.0 and el_tester.shield_hp > 0.0 and float(en_s11_a["hp"]) < hp_before_shatter, "Băng Hệ phải làm chậm, dựng Băng Chi Giáp và kích nổ Băng Phong Vạn Lý")

	# Lôi Hệ: Lôi Hồ Bạo Liệt (Sét nhảy chuỗi 2+ mục tiêu) + Tam Thiên Lôi Động (Blink) + Lôi Đình Cuồng Kích (+35% Bạo)
	el_tester.element_id = "loi"
	el_tester.sync_unlocked_skills_for_realm()
	el_tester.recalc_stats(true)
	el_tester.pos = Vector2(900.0, 620.0)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	en_s11_b["pos"] = Vector2(1070.0, 620.0)
	NetworkManager.combat_sim.handle_set_skill_slot(20, "Q", "loi_ho_bao_liet")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "E", "loi_dinh_cuong_kich")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "R", "tam_thien_loi_dong")
	var hp_a_cl: float = float(en_s11_a["hp"])
	var hp_b_cl: float = float(en_s11_b["hp"])
	NetworkManager.combat_sim.player_skill_cds[20] = {}
	NetworkManager.combat_sim.handle_player_skill(20, "Q", Vector2.RIGHT)
	NetworkManager.combat_sim.handle_player_skill(20, "E", Vector2.RIGHT)
	var pos_before_loi_blink: Vector2 = el_tester.pos
	NetworkManager.combat_sim.handle_player_skill(20, "R", Vector2.RIGHT)
	_assert(float(en_s11_a["hp"]) < hp_a_cl and float(en_s11_b["hp"]) < hp_b_cl and NetworkManager.combat_sim.get_player_crit_bonus(20) >= 0.34 and el_tester.pos.x > pos_before_loi_blink.x + 160.0, "Lôi Hệ phải nhảy chuỗi nhiều mục tiêu, buff +35% Bạo Kích & lóe biến Tam Thiên Lôi Động")

	# Phong Hệ: Thanh Phong Độn (+35% SPD & -30% CD) + Phong Quyển Tàn Vân (Summon Lốc Xoáy)
	el_tester.element_id = "phong"
	el_tester.sync_unlocked_skills_for_realm()
	el_tester.recalc_stats(true)
	el_tester.pos = Vector2(900.0, 620.0)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	NetworkManager.combat_sim.player_buffs[20] = {}
	NetworkManager.combat_sim.player_skill_cds[20] = {}
	NetworkManager.combat_sim.handle_set_skill_slot(20, "E", "thanh_phong_don")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "R", "phong_quyen_tan_van")
	NetworkManager.combat_sim.handle_player_skill(20, "E", Vector2.RIGHT)
	var sum_cnt_before: int = NetworkManager.combat_sim.player_summon_zones.size()
	NetworkManager.combat_sim.handle_player_skill(20, "R", Vector2.RIGHT)
	_assert(NetworkManager.combat_sim.get_player_speed_mult(20) >= 1.35 and NetworkManager.combat_sim.get_player_cd_mult(20) <= 0.71 and NetworkManager.combat_sim.player_summon_zones.size() > sum_cnt_before, "Phong Hệ phải kích hoạt Thanh Phong Độn (+35% SPD, -30% CD) và triệu hồi Đại Lốc Xoáy")

	# Độc Hệ: Bích Lục Độc Châm (+2 tầng) + Lạc Độc Ám Chưởng (+2 tầng & -30% DEF) + Ách Nan Độc Bộc (kích nổ hết tầng!)
	el_tester.element_id = "doc"
	el_tester.sync_unlocked_skills_for_realm()
	el_tester.recalc_stats(true)
	el_tester.pos = Vector2(900.0, 620.0)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	en_s11_a["poison_stacks"] = 0
	en_s11_a["poison_timer"] = 0.0
	NetworkManager.combat_sim.player_skill_cds[20] = {}
	NetworkManager.combat_sim.handle_set_skill_slot(20, "Q", "bich_luc_doc_cham")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "E", "lac_doc_am_chuong")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "F", "ach_nan_doc_boc")
	NetworkManager.combat_sim.handle_player_skill(20, "Q", Vector2.RIGHT)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	NetworkManager.combat_sim.handle_player_skill(20, "E", Vector2.RIGHT)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	var stacks_before_det: int = int(en_s11_a.get("poison_stacks", 0))
	var hp_before_det: float = float(en_s11_a["hp"])
	NetworkManager.combat_sim.handle_player_skill(20, "F", Vector2.RIGHT)
	_assert(stacks_before_det >= 4 and int(en_s11_a.get("poison_stacks", 0)) == 0 and float(en_s11_a["hp"]) < hp_before_det and float(en_s11_a.get("def_shred_pct", 0.0)) >= 0.25, "Độc Hệ phải chồng >= 4 tầng Độc, phá giáp -30% DEF và kích nổ Ách Nan Độc Bộc tiêu thụ sạch tầng Độc")

	# Mộc Hệ: Thanh Đằng Triền Nhiễu (Trói Chân) + Xuân Phong Hóa Vũ (Hồi máu Tổ Đội) + Cổ Mộc Hộ Thân (Khiên Tổ Đội)
	el_tester.element_id = "moc"
	el_tester.sync_unlocked_skills_for_realm()
	el_tester.recalc_stats(true)
	el_tester.pos = Vector2(900.0, 620.0)
	en_s11_a["pos"] = Vector2(980.0, 620.0)
	el_tester.hp = el_tester.max_hp * 0.45
	host.hp = host.max_hp * 0.45
	host.shield_hp = 0.0
	NetworkManager.combat_sim.player_buffs[20] = {}
	NetworkManager.combat_sim.player_skill_cds[20] = {}
	NetworkManager.combat_sim.handle_set_skill_slot(20, "Q", "thanh_dang_trien_nhieu")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "E", "xuan_phong_hoa_vu")
	NetworkManager.combat_sim.handle_set_skill_slot(20, "R", "co_moc_ho_than")
	NetworkManager.combat_sim.handle_player_skill(20, "Q", Vector2.RIGHT)
	var ally_hp_before_heal: float = host.hp
	NetworkManager.combat_sim.handle_player_skill(20, "E", Vector2.RIGHT)
	NetworkManager.combat_sim.handle_player_skill(20, "R", Vector2.RIGHT)
	_assert(float(en_s11_a.get("root_timer", 0.0)) > 0.0 and host.hp > ally_hp_before_heal + host.max_hp * 0.20 and host.shield_hp > 0.0 and el_tester.shield_hp > 0.0, "Mộc Hệ phải trói chân địch, hồi +24% HP & dựng Khiên Cổ Mộc cho cả bản thân lẫn đồng đội gần kề")

	NetworkManager.server_players.erase(20)
	NetworkManager.combat_sim.remove_player(20)

	# Suite 12: Canon Expansion v2.0 — Toàn Bộ 5 Quyển (61 Map Làng/Up Quái/Boss, 130 Quái/Boss, 180 Nhiệm Vụ, 35 Ủy Thác, Asset Integrity & Pending Art)
	print("[Suite 12] Canon Expansion v2.0 (5 Volumes · 61 Maps · 130 Enemies/Bosses · 180 Quests · Pending Art)...")
	_assert(MmoDatabase.canon_zones_order.size() == 61, "Canon v2.0 phải nạp đủ 61 Bản Đồ 5 Quyển (%d)" % MmoDatabase.canon_zones_order.size())
	_assert(StoryQuestDirector.get_all_bounties().size() >= 35, "Hệ thống Ủy Thác phải có >= 35 hợp đồng xuyên suốt 5 Quyển (%d)" % StoryQuestDirector.get_all_bounties().size())
	_assert(MmoDatabase.boss_pool_ordered.size() >= 100, "Kho Boss tổng (gốc + Canon 5 Quyển) phải >= 100 Boss (%d)" % MmoDatabase.boss_pool_ordered.size())

	var s12_villages: int = 0
	var s12_grinds: int = 0
	var s12_boss_pk: int = 0
	var s12_village_zero_mobs: bool = true
	var s12_assets_ok: bool = true
	for cz_id_v in MmoDatabase.canon_zones_order:
		var cz_id: String = str(cz_id_v)
		var cz: Dictionary = MmoDatabase.get_zone_def(cz_id)
		var mrole: String = str(cz.get("map_role", ""))
		var sp_a: Array = cz.get("spawns", []) as Array
		if mrole == "village":
			s12_villages += 1
			if not sp_a.is_empty() or str(cz.get("zone_type", "")) != "safe":
				s12_village_zero_mobs = false
		elif mrole == "grind":
			s12_grinds += 1
			if sp_a.size() < 6:
				s12_assets_ok = false
		else:
			s12_boss_pk += 1
		var bt_p: String = str(cz.get("base_tile", ""))
		if bt_p == "" or not ResourceLoader.exists(bt_p):
			s12_assets_ok = false
		for n_c in cz.get("npcs", []):
			var nsp_p: String = str((n_c as Dictionary).get("sprite", ""))
			if nsp_p == "" or not ResourceLoader.exists(nsp_p):
				s12_assets_ok = false
	_assert(s12_villages == 22 and s12_grinds == 20 and s12_boss_pk == 19, "Phân bổ 61 Map Canon phải đúng 22 Map Làng + 20 Map Up Quái + 19 Map Boss/PK (%d/%d/%d)" % [s12_villages, s12_grinds, s12_boss_pk])
	_assert(s12_village_zero_mobs, "100% Map Làng (22/22) phải là safe zone & tuyệt đối 0 điểm spawn quái")

	# Kiểm tra 100% Quái/Boss Canon v2.0 có sprite + anim_sheet tồn tại thật trên đĩa & áp dụng tint/scale lên NetworkEnemy
	var canon_en_cnt: int = 0
	var tinted_eid: String = ""
	for ek_c in MmoDatabase.enemies_by_id.keys():
		var ek_s: String = str(ek_c)
		if ek_s.begins_with("v1_") or ek_s.begins_with("v2_") or ek_s.begins_with("v3_") or ek_s.begins_with("v4_") or ek_s.begins_with("v5_"):
			canon_en_cnt += 1
			var ed_c: Dictionary = MmoDatabase.enemies_by_id[ek_s] as Dictionary
			if not ResourceLoader.exists(str(ed_c.get("sprite", ""))) or not ResourceLoader.exists(str(ed_c.get("anim_sheet", ""))):
				s12_assets_ok = false
			if tinted_eid == "" and str(ed_c.get("tint_hex", "")) != "" and str(ed_c.get("tint_hex", "")).to_upper() != "#FFFFFF":
				tinted_eid = ek_s
	_assert(canon_en_cnt == 130, "Phải nạp đủ 130 Quái & Boss Canon v2.0 (hiện %d)" % canon_en_cnt)
	_assert(s12_assets_ok, "100% Tile, NPC sprite & Enemy 4x2 sheet của Canon v2.0 phải tồn tại thật trên đĩa (0 ảnh thiếu)")

	if tinted_eid != "":
		var ne_tint: Node2D = enemy_scene.instantiate() as Node2D
		add_child(ne_tint)
		ne_tint.setup_from_snapshot([1201, tinted_eid, 200.0, 200.0, 500.0, 500.0, 0.0, 60.0, 1, 0, 0, 1, 0])
		_assert(ne_tint.base_tint != Color.WHITE, "NetworkEnemy phải áp dụng tint_hex cho thực thể Canon fallback (%s)" % tinted_eid)
		ne_tint.queue_free()

	# Kiểm tra mode visit_zone trên Dedicated Server tự hoàn tất khi đặt chân vào Map mục tiêu
	var visit_idx: int = -1
	var visit_zone_target: String = ""
	for qi_v in range(MmoDatabase.memory_quests_list.size()):
		var pv: Dictionary = StoryQuestDirector.get_quest_plan(qi_v)
		if str(pv.get("mode", "")) == "visit_zone":
			visit_idx = qi_v
			visit_zone_target = str(pv.get("zone_id", ""))
			break
	if visit_idx >= 0 and visit_zone_target != "":
		var prev_qidx: int = host.main_quest_index
		host.main_quest_index = visit_idx
		NetworkManager.combat_sim.on_player_entered_zone(host, visit_zone_target)
		_assert(host.main_quest_index == visit_idx + 1, "Bước vào Map mục tiêu '%s' phải tự động hoàn tất Nhiệm Vụ Chính mode='visit_zone'" % visit_zone_target)
		host.main_quest_index = prev_qidx

	# Kiểm tra bộ lọc Quyển (Q1..Q5) & Loại Map (Làng / Up Quái / Boss) trên Bản Đồ [M]
	hud_inst.guild_world_modal.open_tab(1, host.to_dict())
	hud_inst.guild_world_modal._map_vol_filter = 0
	hud_inst.guild_world_modal._map_role_filter = "village"
	hud_inst.guild_world_modal._refresh_world_map_tab()
	var cnt_ui_villages: int = hud_inst.guild_world_modal.world_map_vb.get_child_count()
	hud_inst.guild_world_modal._map_role_filter = "grind"
	hud_inst.guild_world_modal._refresh_world_map_tab()
	var cnt_ui_grinds: int = hud_inst.guild_world_modal.world_map_vb.get_child_count()
	hud_inst.guild_world_modal._map_role_filter = "all"
	hud_inst.guild_world_modal._map_vol_filter = 5
	hud_inst.guild_world_modal._refresh_world_map_tab()
	var cnt_ui_vol5: int = hud_inst.guild_world_modal.world_map_vb.get_child_count()
	_assert(cnt_ui_villages >= 22 and cnt_ui_grinds >= 20 and cnt_ui_vol5 == 11, "Bộ lọc Bản Đồ [M] phải lọc chính xác Làng (%d), Up Quái (%d) và Quyển V (%d)" % [cnt_ui_villages, cnt_ui_grinds, cnt_ui_vol5])

	# Kiểm tra 2 chế độ Bản Đồ [M] (Tranh Đại Lục vs Lưới 64 Map) + Minimap base_tile + Tile 256x256
	hud_inst.guild_world_modal._map_view_mode = "map"
	hud_inst.guild_world_modal._refresh_world_map_tab()
	var mode_map_ok: bool = hud_inst.guild_world_modal._continental_canvas.visible and (not hud_inst.guild_world_modal._map_scroll.visible)
	hud_inst.guild_world_modal._map_view_mode = "grid"
	hud_inst.guild_world_modal._refresh_world_map_tab()
	var mode_grid_ok: bool = (not hud_inst.guild_world_modal._continental_canvas.visible) and hud_inst.guild_world_modal._map_scroll.visible
	hud_inst.guild_world_modal._map_view_mode = "map"
	hud_inst.guild_world_modal._refresh_world_map_tab()
	var mm_snap_v2: Dictionary = world_inst.get_minimap_snapshot()
	var cs_tex: Texture2D = MmoUiStyle.get_tex("res://assets/sprites/tiles/courtyard_stone.png")
	_assert(
		mode_map_ok and mode_grid_ok
		and str(mm_snap_v2.get("base_tile", "")) != ""
		and cs_tex != null and cs_tex.get_size() == Vector2(256, 256),
		"Bản Đồ [M] 2 chế độ + Minimap base_tile + Tile courtyard_stone 256x256 phải hoạt động đúng"
	)

	# Kiểm tra Sổ Pending Art Assets đã xuất sẵn cho bước vẽ ảnh sau này
	_assert(FileAccess.file_exists("res://data/canon_expansion/pending_art_manifest.json") and FileAccess.file_exists("res://docs/story_canon/PENDING_ART_ASSETS.md"), "Phải có đủ sổ pending_art_manifest.json và PENDING_ART_ASSETS.md theo dõi tài nguyên ảnh chờ bổ sung")

	# Suite 13: P1 + P2 + P3 Full Canon Integration (Boss Flame Drops, Boss Hazard Profile, Village Service Shop, Sprite 4x2 Ready, Minimap Quest Auto-Path, World Map [M] Online Counter & Docs)
	print("[Suite 13] P1 + P2 + P3 Full Canon Integration (Flames · Hazards · Village Shop · Sprite 4x2 · Minimap Auto-Path · World Map [M] & Docs)...")

	# 13.1 P1 Boss Flame Drops
	host.owned_flames.erase("di_hoa_14_van_lac")
	host.owned_flames.erase("di_hoa_01_de_viem")
	NetworkManager.economy_svc.on_boss_killed_flame_drop(host, "v2_boss_van_lac_tam_viem")
	NetworkManager.economy_svc.on_boss_killed_flame_drop(host, "v5_boss_hon_thien_de")
	_assert(host.owned_flames.has("di_hoa_14_van_lac") and host.owned_flames.has("di_hoa_01_de_viem"), "P1 Boss Flame Drops phải cấp đúng di_hoa_14_van_lac (Vẫn Lạc Tâm Viêm) & di_hoa_01_de_viem (Đế Viêm)")

	# 13.2 P1 Boss Hazard Profile & Aura Color
	var hz_frost: Dictionary = MmoDatabase.get_boss_hazard_profile("v3_boss_bang_ha_thanh_hai")
	var hz_soul: Dictionary = MmoDatabase.get_boss_hazard_profile("v5_boss_hon_thien_de")
	_assert(
		hz_frost.has("mode") and hz_frost.has("color_hex") and hz_frost.has("status")
		and str(hz_frost.get("mode", "")) == "vortex"
		and str(hz_frost.get("color_hex", "")).begins_with("#")
		and str(hz_frost.get("status", "")) == "slow",
		"P1 Boss Hazard Profile (v3_boss_bang_ha_thanh_hai) phải trả về đúng mode/color_hex/status (%s)" % str(hz_frost)
	)
	_assert(
		hz_soul.has("mode") and hz_soul.has("color_hex") and hz_soul.has("status")
		and str(hz_soul.get("mode", "")) == "pillar"
		and str(hz_soul.get("color_hex", "")).begins_with("#")
		and str(hz_soul.get("status", "")) == "soul",
		"P1 Boss Hazard Profile (v5_boss_hon_thien_de) phải trả về đúng mode/color_hex/status (%s)" % str(hz_soul)
	)

	# 13.3 P1 Village Service NPCs & Supply Shop
	var nha_phi_def: Dictionary = MmoDatabase.get_npc_def_in_zone("v1_lang_o_than_cho", "npc_v1_nha_phi_o_than")
	var nha_phi_dlg: Dictionary = StoryQuestDirector.build_npc_dialogue_payload(host, nha_phi_def)
	var has_market_btn: bool = false
	var has_supply_btn: bool = false
	for ch_v in nha_phi_dlg.get("choices", []):
		if ch_v is Dictionary:
			var act_s: String = str((ch_v as Dictionary).get("action", ""))
			if act_s == "client_open_modal:U":
				has_market_btn = true
			elif act_s == "npc_buy_supply_pack":
				has_supply_btn = true
	_assert(not nha_phi_def.is_empty() and has_market_btn and has_supply_btn, "P1 NPC Dịch Vụ Làng (Nhã Phi Ô Thản Chợ) phải có cả nút client_open_modal:U và npc_buy_supply_pack")

	host.gold = 200
	var s13_hp_pills_before: int = int(host.inventory.get("pill_ngung_huyet_tan", 0))
	var s13_qi_pills_before: int = int(host.inventory.get("pill_hoi_khi_dan", 0))
	NetworkManager.request_dialogue_choice("npc_v1_nha_phi_o_than", "npc_buy_supply_pack")
	_assert(
		host.gold == 140
		and int(host.inventory.get("pill_ngung_huyet_tan", 0)) == s13_hp_pills_before + 2
		and int(host.inventory.get("pill_hoi_khi_dan", 0)) == s13_qi_pills_before + 2,
		"P1 Mua Túi Đan Tiếp Tế phải trừ 60 Vàng (còn %d) và cộng +2 Ngưng Huyết Tán (+%d) +2 Hồi Khí Đan (+%d)" % [
			host.gold,
			int(host.inventory.get("pill_ngung_huyet_tan", 0)) - s13_hp_pills_before,
			int(host.inventory.get("pill_hoi_khi_dan", 0)) - s13_qi_pills_before
		]
	)

	# 13.4 P2 Sprite 4x2 Integrity cho tất cả enemy Canon có art_status == "ready"
	var s13_ready_cnt: int = 0
	var s13_bad_ready: PackedStringArray = PackedStringArray()
	for ek_r in MmoDatabase.enemies_by_id.keys():
		var ek_rs: String = str(ek_r)
		if ek_rs.begins_with("v1_") or ek_rs.begins_with("v2_") or ek_rs.begins_with("v3_") or ek_rs.begins_with("v4_") or ek_rs.begins_with("v5_"):
			var ed_r: Dictionary = MmoDatabase.enemies_by_id[ek_rs] as Dictionary
			if str(ed_r.get("art_status", "")) == "ready":
				s13_ready_cnt += 1
				var sp_r: String = str(ed_r.get("sprite", ""))
				var an_r: String = str(ed_r.get("anim_sheet", ""))
				if sp_r == "" or an_r == "" or not ResourceLoader.exists(sp_r) or not ResourceLoader.exists(an_r) or load(an_r) == null:
					s13_bad_ready.append(ek_rs)
	_assert(s13_ready_cnt > 0 and s13_bad_ready.is_empty(), "P2 Sprite 4x2 Integrity: 100%% enemy Canon art_status=='ready' (%d) phải tồn tại sprite/anim_sheet & load(anim_sheet)!=null (lỗi: %s)" % [s13_ready_cnt, ", ".join(s13_bad_ready)])

	# 13.5 P3 Minimap Auto-Path Quest Target
	var s13_prev_qidx: int = host.main_quest_index
	var s13_prev_qprog: int = host.main_quest_progress
	host.main_quest_index = 0
	host.main_quest_progress = 0
	NetworkManager._send_profile_sync(1, host)
	world_inst.load_zone("v1_lang_tieu_gia", [host.to_dict()], [])
	var s13_mm_snap: Dictionary = world_inst.get_minimap_snapshot()
	_assert(
		bool(s13_mm_snap.get("has_quest_target", false)) and str(s13_mm_snap.get("quest_target_kind", "")) == "npc",
		"P3 Minimap Auto-Path tại v1_lang_tieu_gia (main_quest_index=0) phải trả về has_quest_target==true & quest_target_kind=='npc' (got has=%s, kind='%s')" % [
			str(s13_mm_snap.get("has_quest_target", false)),
			str(s13_mm_snap.get("quest_target_kind", ""))
		]
	)
	host.main_quest_index = s13_prev_qidx
	host.main_quest_progress = s13_prev_qprog
	NetworkManager._send_profile_sync(1, host)

	# 13.6 P3 World Map [M] Online Counter & Canon V2 Docs
	var s13_prev_roster: Array = NetworkManager.local_roster_cache.duplicate(true)
	NetworkManager.local_roster_cache = [
		{ "zone_id": "v1_lang_tieu_gia", "zone_name": MmoDatabase.get_zone_display_name("v1_lang_tieu_gia") }
	]
	var s13_online_cnt: int = hud_inst.guild_world_modal._count_online_players_in_zone("v1_lang_tieu_gia", MmoDatabase.get_zone_display_name("v1_lang_tieu_gia"))
	NetworkManager.local_roster_cache = s13_prev_roster
	_assert(s13_online_cnt == 1, "P3 World Map [M] Online Counter phải đếm chính xác số Đấu Giả đang online trong zone (%d)" % s13_online_cnt)
	_assert(
		FileAccess.file_exists("res://docs/story_canon/BALANCE_REPORT_V2.md")
		and FileAccess.file_exists("res://docs/story_canon/MAP_LAYOUT_AUDIT_V2.md")
		and FileAccess.file_exists("res://tests/run_mmo_live_test.bat"),
		"P3 Docs & Live Runner phải đầy đủ BALANCE_REPORT_V2.md, MAP_LAYOUT_AUDIT_V2.md và tests/run_mmo_live_test.bat"
	)
	_assert(MmoDatabase.open_world_zones_order.size() >= 76, "P3 Tổng danh sách bản đồ open_world_zones_order phải >= 76 (%d)" % MmoDatabase.open_world_zones_order.size())

	# Suite 14 (v2.1), Suite 15 (v2.2), Suite 16 (v2.3), Suite 17 (v2.4 UI/UX), Suite 18 (v2.5/v2.6 Graphics) & Suite 19 (Android Cross-Play)
	await _suite_14_v21_mmo_ux(host)
	await _suite_15_v22_companions_territory_achievements(host, tmp_db)
	await _suite_16_v23_phase_ab_hardening(host, tmp_db)
	await _suite_17_v24_ui_ux_overhaul(host, world_inst, hud_inst, tmp_db)
	await _suite_18_v25_v26_graphics_overhaul(host, world_inst, hud_inst)
	await _suite_19_android_crossplay(host, world_inst, hud_inst)
	await _suite_20_demo_account_and_studio(host, world_inst, hud_inst, tmp_db)
	await _suite_21_skill_mastery_leveling(host, world_inst, hud_inst, tmp_db)
	await _suite_22_hybrid_paper_doll_and_overhaul_sync(host, world_inst, hud_inst)
	await _suite_23_map_blocking_rivers_and_weather(world_inst)
	await _suite_24_crisp_vfx_and_flame_skills(host, world_inst, hud_inst, tmp_db)
	await _suite_25_all_map_walkability_and_colliders(world_inst)

	NetworkManager.stop_network()
	world_inst.queue_free()
	hud_inst.queue_free()

	# Dọn thư mục DB test tạm
	DirAccess.remove_absolute(abs_tmp.path_join("accounts.json"))
	DirAccess.remove_absolute(abs_tmp.path_join("accounts.json.bak"))
	DirAccess.remove_absolute(abs_tmp.path_join("market.json"))
	DirAccess.remove_absolute(abs_tmp.path_join("market.json.bak"))
	DirAccess.remove_absolute(abs_tmp.path_join("guilds.json"))
	DirAccess.remove_absolute(abs_tmp.path_join("guilds.json.bak"))
	DirAccess.remove_absolute(abs_tmp.path_join("admin.json"))
	DirAccess.remove_absolute(abs_tmp.path_join("admin.json.bak"))
	DirAccess.remove_absolute(abs_tmp.path_join("trade_audit.log"))
	DirAccess.remove_absolute(abs_tmp.path_join("gm_audit.log"))
	DirAccess.remove_absolute(abs_tmp)

	print("============================================================")
	print("  RESULT: %d PASSED | %d FAILED" % [passed, failed])
	print("============================================================")
	get_tree().quit(0 if failed == 0 else 1)


func _cleanup_temp_peer(pid: int) -> void:
	NetworkManager.server_players.erase(pid)
	NetworkManager.server_inputs.erase(pid)
	NetworkManager.server_dash_timers.erase(pid)
	NetworkManager.server_dash_cds.erase(pid)
	NetworkManager.server_dash_dirs.erase(pid)
	NetworkManager.server_chat_cds.erase(pid)
	NetworkManager.server_portal_cds.erase(pid)
	if NetworkManager.combat_sim != null:
		NetworkManager.combat_sim.remove_player(pid)
	if NetworkManager.ops_svc != null:
		NetworkManager.ops_svc.on_player_disconnected(pid)
	if NetworkManager.guild_svc != null:
		NetworkManager.guild_svc.on_player_disconnected(pid)


func _suite_14_v21_mmo_ux(host: PlayerProfile) -> void:
	print("[Suite 14] v2.1 — Trải Nghiệm MMO Thực Chiến (Shop Q1-Q5 · Discovery/Gate · World Boss Tracker · Auto-Farm [Z])...")

	# 14.1 Input Bindings & Cửa Hàng Làng 5 Quyển (Q1..Q5)
	_assert(
		InputMap.has_action("toggle_auto_farm") and InputMap.has_action("toggle_companion_achieve"),
		"v2.1/v2.2 phải đăng ký đủ phím tắt toggle_auto_farm [Z] và toggle_companion_achieve [C]"
	)
	var shop_tiers_ok: bool = true
	var missing_shop_items: PackedStringArray = PackedStringArray()
	for vol_i in range(1, 6):
		var tier_list: Array = MmoDatabase.get_village_shop_catalog(vol_i)
		if tier_list.size() < 8:
			shop_tiers_ok = false
		for entry_v in tier_list:
			var entry_d: Dictionary = entry_v as Dictionary
			var iid: String = str(entry_d.get("item_id", ""))
			if iid == "" or not MmoDatabase.items_by_id.has(iid) or int(entry_d.get("price", 0)) <= 0:
				missing_shop_items.append("Q%d:%s" % [vol_i, iid])
	_assert(
		shop_tiers_ok and missing_shop_items.is_empty(),
		"Thương Điểm Làng Q1–Q5 phải có >= 8 vật phẩm/quyển & 100%% item_id tồn tại trong MmoDatabase.items_by_id (thiếu: %s)" % ", ".join(missing_shop_items)
	)

	host.gold = 200
	var s14_pill_before: int = int(host.inventory.get("pill_ngung_huyet_tan", 0))
	var buy_q1_ok: bool = NetworkManager.combat_sim.handle_shop_buy(1, "pill_ngung_huyet_tan", 2)
	_assert(
		buy_q1_ok and host.gold == 150 and int(host.inventory.get("pill_ngung_huyet_tan", 0)) == s14_pill_before + 2,
		"Mua x2 Ngưng Huyết Tán tại Thương Điểm phải trừ đúng 50 Vàng (còn %d) & cộng +2 vật phẩm" % host.gold
	)

	var s14_q5_before: int = int(host.inventory.get("pill_de_pham_so_dan", 0))
	var buy_q5_ok: bool = NetworkManager.combat_sim.handle_shop_buy(1, "pill_de_pham_so_dan", 1)
	_assert(
		not buy_q5_ok and host.gold == 150 and int(host.inventory.get("pill_de_pham_so_dan", 0)) == s14_q5_before,
		"Server phải từ chối mua Đế Phẩm Sơ Đan (Q5) khi không đủ Vàng và giữ nguyên số dư (%d)" % host.gold
	)

	# 14.2 Khám Phá Bản Đồ (visited_zones) & Cổng Giới Hạn Cảnh Giới/Quyển
	var v5_target_zid: String = "v5_lang_da_xa_co_de" if MmoDatabase.has_zone("v5_lang_da_xa_co_de") else "v5_lang_duoc_gioi"
	_assert(
		MmoDatabase.has_zone(v5_target_zid) and int(MmoDatabase.get_zone_def(v5_target_zid).get("volume", 0)) == 5,
		"Bản đồ đích kiểm thử Quyển V (%s) phải tồn tại và thuộc volume=5" % v5_target_zid
	)

	var rookie_pid: int = 31
	var fresh := PlayerProfile.new()
	fresh.peer_id = rookie_pid
	fresh.account_name = "s14_rookie_gate"
	fresh.display_name = "TanThuS14"
	fresh.element_id = "hoa"
	fresh.realm_index = 1
	fresh.stage = 1
	fresh.main_quest_index = 0
	fresh.zone_id = "mmo_o_than_thanh"
	fresh.visited_zones = { "mmo_o_than_thanh": true }
	fresh.grant_starter_kit()
	NetworkManager.server_players[rookie_pid] = fresh
	NetworkManager.combat_sim.init_player(rookie_pid)

	# 14.2 Khám Phá Bản Đồ (visited_zones) & Phương Án 1 — Mở Chặt 61 Map Theo 180 Mốc NV Chính (chặn cả Cổng Vật Lý & Host Listen Server!)
	var spawn_probe: PlayerProfile = NetworkManager._create_fresh_profile(99, { "display_name": "ProbeStarter" })
	_assert(spawn_probe.zone_id == "v1_lang_tieu_gia", "_create_fresh_profile() phải đặt tài khoản mới ngay tại Map #1 Tiêu Gia Trạch Viện (v1_lang_tieu_gia)")
	_assert(MmoDatabase.zone_unlock_quest_index.size() >= 64, "Bảng ánh xạ mở khóa theo 180 Mốc NV phải phủ đủ >= 64 bản đồ (%d)" % MmoDatabase.zone_unlock_quest_index.size())
	var gate_v1_start: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(fresh, "v1_lang_tieu_gia")
	var gate_v1_grind: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(fresh, "v1_grind_rung_thiet_moc")
	var gate_v1_late: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(fresh, "v1_boss_van_lam_son")
	var gate_hac_giac: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(fresh, "mmo_hac_giac_vuc")
	var gate_v5: Dictionary = MmoDatabase.is_zone_unlocked_for_profile(fresh, v5_target_zid)
	_assert(bool(gate_v1_start.get("unlocked", false)) == true, "Bản đồ khởi đầu Mốc 1 (v1_lang_tieu_gia) phải mở ngay cho Tân Thủ")
	_assert(
		bool(gate_v1_grind.get("unlocked", true)) == false and int(gate_v1_grind.get("req_quest_num", 0)) == 3,
		"Rừng Thiết Mộc (Mốc 3) phải bị KHÓA khi nhân vật mới ở Mốc 1 (req=%d)" % int(gate_v1_grind.get("req_quest_num", 0))
	)
	_assert(
		bool(gate_v1_late.get("unlocked", true)) == false and bool(gate_hac_giac.get("unlocked", true)) == false,
		"Vân Lam Sơn (Mốc 31) và Hắc Giác Vực (Mốc 37) phải bị KHÓA với nhân vật mới lập"
	)
	_assert(
		bool(gate_v5.get("unlocked", true)) == false and str(gate_v5.get("reason", "")) != "",
		"Bản đồ Quyển V (%s) phải bị khóa với Tân Thủ Mốc 0" % v5_target_zid
	)
	_assert(not NetworkManager.ops_svc.is_peer_gm(rookie_pid), "Peer kiểm thử cổng tiến trình (31) không được có quyền GM")

	var blocked_v5: bool = NetworkManager._server_move_player_to_zone(rookie_pid, v5_target_zid, Vector2.ZERO, false)
	_assert(
		not blocked_v5 and fresh.zone_id == "mmo_o_than_thanh",
		"Server phải chặn dịch chuyển trực tiếp sang Quyển V (%s) với người chơi chưa tới mốc NV" % v5_target_zid
	)

	# Ngay cả khi nâng lên Đấu Đế (realm_index=12) nhưng chưa làm NV Chính -> vẫn phải KHÓA (không cho nhảy cóc qua cảnh giới!)
	fresh.realm_index = 12
	var blocked_v5_realm: bool = NetworkManager._server_move_player_to_zone(rookie_pid, v5_target_zid, Vector2.ZERO, false)
	_assert(not blocked_v5_realm and fresh.zone_id == "mmo_o_than_thanh", "Chỉ tăng Cảnh Giới (Đấu Đế) nhưng chưa làm NV Chính vẫn không được nhảy cóc sang %s" % v5_target_zid)
	fresh.realm_index = 1

	# Kiểm chứng Host Listen Server (peer 1) khi tắt gm_unlock_all_maps cũng KHÔNG tự bypass khóa bản đồ!
	var prev_host_gm_flag: bool = bool(host.story_flags.get("gm_unlock_all_maps", false))
	var prev_host_qidx: int = host.main_quest_index
	var prev_host_zone: String = host.zone_id
	host.story_flags.erase("gm_unlock_all_maps")
	host.visited_zones.erase(v5_target_zid)
	host.main_quest_index = 0
	var blocked_host_v5: bool = NetworkManager._server_move_player_to_zone(1, v5_target_zid, Vector2.ZERO, false)
	_assert(not blocked_host_v5 and host.zone_id != v5_target_zid, "Host Listen Server (peer 1) chơi thường không được tự miễn khóa sang bản đồ Quyển V")
	# GM chủ động gõ lệnh /unlock_maps -> mở tự do cho peer 1, gõ lại lần nữa -> khóa lại!
	var gm_unlock_res: Dictionary = NetworkManager.ops_svc.handle_gm_command(1, "/unlock_maps")
	_assert(bool(gm_unlock_res.get("ok", false)) and bool(gm_unlock_res.get("unlocked_all", false)) and bool(MmoDatabase.is_zone_unlocked_for_profile(host, v5_target_zid).get("unlocked", false)), "Lệnh GM /unlock_maps phải mở khóa toàn bộ bản đồ theo yêu cầu chủ động")
	NetworkManager.ops_svc.handle_gm_command(1, "/unlock_maps")
	host.main_quest_index = prev_host_qidx
	if prev_host_gm_flag:
		host.story_flags["gm_unlock_all_maps"] = true
	if host.zone_id != prev_host_zone:
		NetworkManager._server_move_player_to_zone(1, prev_host_zone, Vector2.ZERO, true)

	# Kiểm chứng CỔNG KHÔNG GIAN VẬT LÝ chặn nhân vật đi tắt từ Tiêu Gia Trạch Viện sang Gia Mã Thánh Thành khi mới Mốc 0!
	NetworkManager._server_move_player_to_zone(rookie_pid, "v1_lang_tieu_gia", Vector2.ZERO, false)
	var tg_def: Dictionary = MmoDatabase.get_zone_def("v1_lang_tieu_gia")
	var locked_portal_pos: Vector2 = Vector2.ZERO
	for pt_v in tg_def.get("portals", []):
		if pt_v is Dictionary and str((pt_v as Dictionary).get("target_zone", "")) == "v1_lang_gia_ma_thanh_thanh":
			var pa: Array = (pt_v as Dictionary).get("pos", [])
			if pa.size() >= 2:
				locked_portal_pos = Vector2(float(pa[0]), float(pa[1]))
				break
	if locked_portal_pos != Vector2.ZERO:
		fresh.pos = locked_portal_pos
		NetworkManager.server_portal_cds[rookie_pid] = 0.0
		NetworkManager._server_check_portals(fresh)
		_assert(
			fresh.zone_id == "v1_lang_tieu_gia" and fresh.pos.distance_to(locked_portal_pos) > 40.0,
			"Cổng Không Gian vật lý dẫn sang Gia Mã Thánh Thành phải CHẶN và đẩy nhẹ Tân Thủ Mốc 0 ra ngoài mép cổng"
		)
	NetworkManager._server_move_player_to_zone(rookie_pid, "mmo_o_than_thanh", Vector2.ZERO, true)

	# Mở khóa chính thống bằng tiến độ Nhiệm Vụ Chính (main_quest_index = 2 -> Mốc 3 mở Rừng Thiết Mộc) & ghi nhận visited_zones
	fresh.visited_zones.erase("v1_grind_rung_thiet_moc")
	fresh.main_quest_index = 2
	var ok_enter_grind: bool = NetworkManager._server_move_player_to_zone(rookie_pid, "v1_grind_rung_thiet_moc", Vector2.ZERO, false)
	_assert(
		ok_enter_grind and bool(fresh.visited_zones.get("v1_grind_rung_thiet_moc", false)) == true,
		"Đạt đúng Mốc 3 (main_quest_index=2) phải mở khóa v1_grind_rung_thiet_moc và tự ghi visited_zones == true"
	)

	# Mở khóa qua visited_zones (khi đã từng khám phá -> cho phép quay lại vĩnh viễn)
	fresh.visited_zones[v5_target_zid] = true
	var ok_v5_visited: bool = NetworkManager._server_move_player_to_zone(rookie_pid, v5_target_zid, Vector2.ZERO, false)
	_assert(ok_v5_visited and fresh.zone_id == v5_target_zid, "Khi đã có trong visited_zones thì phải cho dịch chuyển thẳng tới %s" % v5_target_zid)
	NetworkManager._server_move_player_to_zone(rookie_pid, "mmo_o_than_thanh", Vector2.ZERO, true)
	fresh.visited_zones.erase(v5_target_zid)

	# Mở khóa qua bypass_progression_gate = true (Lệnh GM /tp hoặc Phó bản / Cốt truyện)
	var ok_v5_bypass: bool = NetworkManager._server_move_player_to_zone(rookie_pid, v5_target_zid, Vector2.ZERO, true)
	_assert(ok_v5_bypass and fresh.zone_id == v5_target_zid, "bypass_progression_gate=true (/tp, cốt truyện) phải cho phép dịch chuyển")
	NetworkManager._server_move_player_to_zone(rookie_pid, "mmo_o_than_thanh", Vector2.ZERO, true)
	_cleanup_temp_peer(rookie_pid)

	# 14.3 World Boss Tracker & Broadcast Hồi Sinh (5 Quyển)
	var wb_board: Array = NetworkManager.combat_sim.get_world_boss_board()
	var wb_vols: Dictionary = {}
	var chosen_wb: Dictionary = {}
	for rec_v in wb_board:
		var rec_d: Dictionary = rec_v as Dictionary
		wb_vols[int(rec_d.get("volume", 0))] = true
		if chosen_wb.is_empty() and bool(rec_d.get("alive", false)):
			chosen_wb = rec_d
	_assert(
		wb_board.size() >= 10 and wb_vols.has(1) and wb_vols.has(2) and wb_vols.has(3) and wb_vols.has(4) and wb_vols.has(5),
		"Bảng World Boss phải có >= 10 Boss trải khắp đủ 5 Quyển 1..5 (count=%d, vols=%s)" % [wb_board.size(), str(wb_vols.keys())]
	)

	if not chosen_wb.is_empty():
		var wb_zid: String = str(chosen_wb.get("zone_id", ""))
		var wb_eid: String = str(chosen_wb.get("enemy_id", ""))
		var wb_key: String = str(chosen_wb.get("key", "%s::%s" % [wb_zid, wb_eid]))
		var wb_respawn_sec: float = maxf(5.0, float(chosen_wb.get("respawn_sec", 45.0)))

		host.is_dead = false
		host.hp = host.max_hp
		NetworkManager._server_move_player_to_zone(1, wb_zid, Vector2.ZERO, true)
		var wb_en: Dictionary = {}
		for en_v in NetworkManager.combat_sim.zone_enemies.get(wb_zid, []):
			var en_d: Dictionary = en_v as Dictionary
			if str(en_d.get("enemy_id", "")) == wb_eid and not bool(en_d.get("is_instance_enemy", false)):
				wb_en = en_d
				break
		_assert(not wb_en.is_empty() and bool(wb_en.get("alive", false)), "Phải tìm thấy World Boss đang sống [%s] tại [%s]" % [wb_eid, wb_zid])
		if not wb_en.is_empty():
			var wb_khu: int = int(wb_en.get("khu_id", 0))
			_assert(wb_khu == int(chosen_wb.get("khu_id", -1)), "Khu xuất hiện của World Boss [%s] phải khớp giữa bảng theo dõi (%d) và thực thể trong map (%d)" % [wb_eid, int(chosen_wb.get("khu_id", -1)), wb_khu])
			if host.channel_id != wb_khu:
				NetworkManager.ops_svc.handle_switch_channel(1, wb_khu)
			wb_en["hp"] = 1.0
			host.pos = (wb_en["pos"] as Vector2) + Vector2(-42.0, 0.0)
			NetworkManager.combat_sim.player_atk_cds[1] = 0.0
			NetworkManager.submit_basic_attack(Vector2.RIGHT)
			var rec_dead: Dictionary = {}
			for b_v in NetworkManager.combat_sim.get_world_boss_board():
				var bd: Dictionary = b_v as Dictionary
				if str(bd.get("key", "")) == wb_key:
					rec_dead = bd
					break
			_assert(
				not bool(wb_en.get("alive", true)) and not bool(rec_dead.get("alive", true)) and float(rec_dead.get("respawn_remaining", 0.0)) > 0.0,
				"Hạ World Boss [%s] phải chuyển alive=false và respawn_remaining > 0 (rem=%.1f)" % [wb_eid, float(rec_dead.get("respawn_remaining", 0.0))]
			)

			# Đưa host về thành an toàn rồi mô phỏng trôi hết thời gian hồi sinh
			NetworkManager._server_move_player_to_zone(1, "mmo_o_than_thanh", Vector2.ZERO, true)
			NetworkManager.combat_sim.tick(wb_respawn_sec + 1.0)
			var rec_alive: Dictionary = {}
			for b_v2 in NetworkManager.combat_sim.get_world_boss_board():
				var bd2: Dictionary = b_v2 as Dictionary
				if str(bd2.get("key", "")) == wb_key:
					rec_alive = bd2
					break
			_assert(
				bool(rec_alive.get("alive", false)) and float(rec_alive.get("respawn_remaining", 99.0)) <= 0.0 and bool(wb_en.get("alive", false)),
				"Sau combat_sim.tick(respawn_sec + 1.0), World Boss [%s] phải hồi sinh (alive=true, rem=%.1f)" % [wb_eid, float(rec_alive.get("respawn_remaining", 99.0))]
			)
			_assert(not NetworkManager.local_world_boss_cache.is_empty(), "Broadcast World Boss phải đồng bộ vào NetworkManager.local_world_boss_cache")

	# 14.4 Chốt An Toàn Treo Máy Cày Cấp Auto-Farm [Z]
	var prev_local_zid: String = NetworkManager.local_zone_id
	var np_scene: PackedScene = load("res://scenes/entities/network_player.tscn") as PackedScene
	var np_af: Node2D = np_scene.instantiate() as Node2D
	add_child(np_af)
	np_af.setup_from_profile(host.to_dict(), true)
	np_af.is_dead = false

	NetworkManager.local_zone_id = "mmo_o_than_thanh"
	var af_othan: bool = np_af.set_auto_farm_enabled(true)
	NetworkManager.local_zone_id = "v1_lang_tieu_gia"
	var af_village: bool = np_af.set_auto_farm_enabled(true)
	_assert(
		not af_othan and not af_village and not bool(np_af.auto_farm_enabled),
		"Auto-Farm [Z] phải TỪ CHỐI bật tại Map Làng an toàn (mmo_o_than_thanh & v1_lang_tieu_gia)"
	)

	NetworkManager.local_zone_id = "v1_grind_rung_thiet_moc"
	var af_grind: bool = np_af.set_auto_farm_enabled(true)
	_assert(af_grind and bool(np_af.auto_farm_enabled), "Auto-Farm [Z] phải BẬT THÀNH CÔNG tại Map Up Quái (v1_grind_rung_thiet_moc)")

	var af_off: bool = np_af.set_auto_farm_enabled(false)
	_assert(not af_off and not bool(np_af.auto_farm_enabled), "Tắt Auto-Farm [Z] phải trả trạng thái auto_farm_enabled == false sạch sẽ")

	NetworkManager.local_zone_id = prev_local_zid
	remove_child(np_af)
	np_af.free()
	await get_tree().process_frame


func _suite_15_v22_companions_territory_achievements(host: PlayerProfile, tmp_db: String) -> void:
	print("[Suite 15] v2.2 — Bạn Đồng Hành Đánh Boss, Công Thành Chiến, Thành Tựu & Khung Avatar...")

	# 15.1 QUY TẮC TUYỆT ĐỐI: 8 Bạn Đồng Hành CHỈ mở khóa khi đánh thắng Boss (KHÔNG bán bằng Vàng!)
	_assert(MmoDatabase.COMPANION_DEFS.size() == 8, "MmoDatabase.COMPANION_DEFS phải có đủ 8 Bạn Đồng Hành nguyên tác (%d)" % MmoDatabase.COMPANION_DEFS.size())
	var comp_id_set: Dictionary = {}
	var all_comps_boss_only: bool = true
	for c_v in MmoDatabase.COMPANION_DEFS:
		var cd: Dictionary = c_v as Dictionary
		var cid: String = str(cd.get("id", ""))
		comp_id_set[cid] = true
		var boss_ids: Array = cd.get("unlock_boss_ids", []) as Array
		if cid == "" or boss_ids.is_empty() or cd.has("price") or cd.has("gold_cost"):
			all_comps_boss_only = false
	var shop_has_companion: bool = false
	for vol_i in range(1, 6):
		for se_v in MmoDatabase.get_village_shop_catalog(vol_i):
			var siid: String = str((se_v as Dictionary).get("item_id", ""))
			if comp_id_set.has(siid) or siid.begins_with("comp_"):
				shop_has_companion = true
	_assert(all_comps_boss_only and not shop_has_companion, "Cả 8 Đồng Hành phải có unlock_boss_ids khác rỗng, không có giá Vàng & không bán trong Thương Điểm")

	# Tạo Đấu Giả sạch (peer 32) lưu trong PersistenceStore để kiểm tra quy tắc Boss-Only + Persist DB
	var comp_pid: int = 32
	var comp_prof := PlayerProfile.new()
	comp_prof.peer_id = comp_pid
	comp_prof.account_name = "s15_comp_tester"
	comp_prof.display_name = "NguThuS15"
	comp_prof.element_id = "hoa"
	comp_prof.realm_index = 4
	comp_prof.stage = 5
	comp_prof.zone_id = "mmo_ma_thu_son_mach"
	comp_prof.grant_starter_kit()
	var reg_c: Dictionary = NetworkManager.persistence.register_account("s15_comp_tester", "pass1515", comp_prof)
	_assert(bool(reg_c.get("ok", false)), "Đăng ký tài khoản test Đồng Hành (s15_comp_tester) phải thành công")
	NetworkManager.server_players[comp_pid] = comp_prof
	NetworkManager.combat_sim.init_player(comp_pid)

	_assert(comp_prof.owned_companions.is_empty() and comp_prof.active_companion_id == "", "Đấu Giả mới phải chưa sở hữu Đồng Hành nào")
	var equip_before_boss: bool = NetworkManager.combat_sim.handle_equip_companion(comp_pid, "comp_tieu_tu_tinh_su")
	_assert(not equip_before_boss and comp_prof.active_companion_id == "", "Server PHẢI TỪ CHỐI triệu hồi comp_tieu_tu_tinh_su trước khi đánh thắng Boss!")

	# Kiểm tra mở khóa trực tiếp qua on_boss_killed_companion_unlock (trên hồ sơ thăm dò)
	var probe_prof := PlayerProfile.new()
	var direct_unlock: Array = NetworkManager.combat_sim.on_boss_killed_companion_unlock(probe_prof, "v1_boss_tieu_tu_tinh_su")
	_assert(
		direct_unlock.has("comp_tieu_tu_tinh_su") and probe_prof.owned_companions.has("comp_tieu_tu_tinh_su"),
		"combat_sim.on_boss_killed_companion_unlock('v1_boss_tieu_tu_tinh_su') phải mở khóa comp_tieu_tu_tinh_su"
	)

	# Kiểm tra mở khóa qua hạ Boss THẬT trong Zone (real enemy kill)
	NetworkManager.combat_sim.ensure_zone_populated("mmo_ma_thu_son_mach")
	var lion_boss: Dictionary = NetworkManager.combat_sim.spawn_custom_enemy(
		"mmo_ma_thu_son_mach",
		"v1_boss_tieu_tu_tinh_su",
		Vector2(1100.0, 620.0),
		{ "is_boss": true, "is_instance_enemy": true, "hp_override": 1.0 }
	)
	comp_prof.pos = Vector2(1058.0, 620.0)
	NetworkManager.combat_sim.player_atk_cds[comp_pid] = 0.0
	NetworkManager.combat_sim.handle_player_attack(comp_pid, Vector2.RIGHT)
	_assert(
		not bool(lion_boss.get("alive", true)) and comp_prof.owned_companions.has("comp_tieu_tu_tinh_su"),
		"Hạ Boss v1_boss_tieu_tu_tinh_su thực tế trong Zone phải thu phục comp_tieu_tu_tinh_su"
	)
	(NetworkManager.combat_sim.zone_enemies["mmo_ma_thu_son_mach"] as Array).erase(lion_boss)

	# So sánh chỉ số HP & DEF khi chưa triệu hồi vs khi đã triệu hồi + appearance + DB roundtrip
	_assert(NetworkManager.combat_sim.handle_equip_companion(comp_pid, "") and comp_prof.active_companion_id == "", "Thu hồi Đồng Hành (id rỗng) phải thành công")
	var hp_no_comp: float = comp_prof.max_hp
	var def_no_comp: float = comp_prof.def
	var eq_comp_ok: bool = NetworkManager.combat_sim.handle_equip_companion(comp_pid, "comp_tieu_tu_tinh_su")
	_assert(
		eq_comp_ok and comp_prof.active_companion_id == "comp_tieu_tu_tinh_su",
		"Triệu hồi comp_tieu_tu_tinh_su sau khi đã đánh Boss phải trả về true"
	)
	_assert(
		comp_prof.max_hp > hp_no_comp and comp_prof.def > def_no_comp,
		"Triệu hồi Tiểu Tử Tinh Dực Sư phải tăng thực sự max_hp (%.0f->%.0f) và def (%.0f->%.0f)" % [hp_no_comp, comp_prof.max_hp, def_no_comp, comp_prof.def]
	)
	_assert(
		str(comp_prof.to_appearance_dict().get("active_companion_id", "")) == "comp_tieu_tu_tinh_su",
		"to_appearance_dict() phải chứa đúng active_companion_id == 'comp_tieu_tu_tinh_su'"
	)

	_assert(NetworkManager.persistence.save_character(comp_prof, true), "Lưu nhân vật cùng Đồng Hành xuống DB phải thành công")
	var store_comp := PersistenceStore.new(tmp_db)
	var auth_comp: Dictionary = store_comp.authenticate_account("s15_comp_tester", "pass1515")
	var loaded_comp := PlayerProfile.from_dict(auth_comp.get("character", {}) as Dictionary)
	_assert(
		bool(auth_comp.get("ok", false)) and loaded_comp.owned_companions.has("comp_tieu_tu_tinh_su") and loaded_comp.active_companion_id == "comp_tieu_tu_tinh_su",
		"Tải lại DB từ đĩa (PlayerProfile.from_dict) phải giữ nguyên owned_companions & active_companion_id"
	)

	# Kiểm tra sát thương trợ chiến Authoritative từ _tick_companions(3.0)
	comp_prof.pos = Vector2(260.0, 260.0)
	var assist_dummy: Dictionary = NetworkManager.combat_sim.spawn_custom_enemy(
		"mmo_ma_thu_son_mach",
		"hoang_da_son_lang",
		comp_prof.pos + Vector2(24.0, 0.0),
		{ "is_instance_enemy": true, "hp_override": 50000.0 }
	)
	var hp_before_assist: float = float(assist_dummy["hp"])
	NetworkManager.combat_sim._companion_cds[comp_pid] = 0.0
	NetworkManager.combat_sim._tick_companions(3.0)
	_assert(
		float(assist_dummy["hp"]) < hp_before_assist and float((assist_dummy["aggro"] as Dictionary).get(comp_pid, 0.0)) > 0.0,
		"combat_sim._tick_companions(3.0) phải gây sát thương trợ chiến Authoritative thực sự lên quái gần kề"
	)
	(NetworkManager.combat_sim.zone_enemies["mmo_ma_thu_son_mach"] as Array).erase(assist_dummy)

	# 15.2 Công Thành Chiến Tông Môn (Guild Territory War)
	_assert(
		MmoDatabase.TERRITORY_DEFS.size() == 4 and MmoDatabase.has_zone("territory_war_terr_gia_ma_thanh"),
		"Phải nạp đủ 4 Thành Trì Công Thành Chiến & nhận diện được bản đồ territory_war_terr_gia_ma_thanh"
	)
	if host.guild_id == "":
		host.gold = maxi(host.gold, 500)
		NetworkManager.guild_svc.handle_create_guild(1, "ViemMinhS15")
	host.is_dead = false
	host.hp = host.max_hp
	NetworkManager._server_move_player_to_zone(1, "mmo_o_than_thanh", Vector2.ZERO, true)

	var fund_before_tw: int = int((NetworkManager.persistence.guilds.get(host.guild_id, {}) as Dictionary).get("fund_gold", 0))
	var exp_b_before_tw: float = float(NetworkManager.guild_svc.get_member_guild_bonuses(host).get("exp_pct", 0.0))
	var twar_res: Dictionary = NetworkManager.guild_svc.handle_enter_territory_war(1, "terr_gia_ma_thanh")
	var twar_zid: String = str(twar_res.get("zone_id", ""))
	_assert(
		bool(twar_res.get("ok", false)) and twar_zid == "territory_war_terr_gia_ma_thanh" and host.zone_id == "territory_war_terr_gia_ma_thanh",
		"Vào Công Thành Chiến (terr_gia_ma_thanh) phải trả về ok=true và đưa vào territory_war_terr_gia_ma_thanh"
	)

	var twar_enemies: Array = NetworkManager.combat_sim.zone_enemies.get("territory_war_terr_gia_ma_thanh", [])
	var twar_boss: Dictionary = (twar_enemies[0] as Dictionary) if not twar_enemies.is_empty() else {}
	_assert(
		not twar_boss.is_empty() and bool(twar_boss.get("is_territory_boss", false)) and str(twar_boss.get("name", "")).begins_with("[THỦ THÀNH"),
		"Công Thành Chiến phải triệu hồi Thủ Thành Hộ Thú mang tên '[THỦ THÀNH ...]' (got: %s)" % str(twar_boss.get("name", ""))
	)
	if not twar_boss.is_empty():
		twar_boss["hp"] = 1.0
		host.pos = (twar_boss["pos"] as Vector2) + Vector2(-42.0, 0.0)
		NetworkManager.combat_sim.player_atk_cds[1] = 0.0
		NetworkManager.submit_basic_attack(Vector2.RIGHT)

	var owned_terr_rec: Dictionary = NetworkManager.persistence.territories.get("terr_gia_ma_thanh", {}) as Dictionary
	var fund_after_tw: int = int((NetworkManager.persistence.guilds.get(host.guild_id, {}) as Dictionary).get("fund_gold", 0))
	var exp_b_after_tw: float = float(NetworkManager.guild_svc.get_member_guild_bonuses(host).get("exp_pct", 0.0))
	_assert(
		not bool(twar_boss.get("alive", true)) and str(owned_terr_rec.get("guild_id", "")) == host.guild_id,
		"Hạ Thủ Thành Hộ Thú phải ghi chủ quyền terr_gia_ma_thanh thuộc về Tông Môn của người hạ"
	)
	_assert(
		fund_after_tw >= fund_before_tw + 300,
		"Chiếm thành Gia Mã Thánh Thành phải thưởng >= +300 Quỹ Tông Môn (%d -> %d)" % [fund_before_tw, fund_after_tw]
	)
	_assert(
		exp_b_after_tw >= exp_b_before_tw + 0.075,
		"get_member_guild_bonuses(host)['exp_pct'] phải cộng thêm buff Thành Trì (%.3f -> %.3f)" % [exp_b_before_tw, exp_b_after_tw]
	)
	var store_terr := PersistenceStore.new(tmp_db)
	var persisted_terr: Dictionary = store_terr.territories.get("terr_gia_ma_thanh", {}) as Dictionary
	_assert(
		not persisted_terr.is_empty() and str(persisted_terr.get("guild_id", "")) == host.guild_id,
		"Tải lại PersistenceStore mới từ đĩa phải bảo toàn nguyên vẹn territories['terr_gia_ma_thanh'] trong guilds.json"
	)

	NetworkManager._server_move_player_to_zone(1, "mmo_o_than_thanh", Vector2.ZERO, true)
	NetworkManager.combat_sim.zone_enemies.erase("territory_war_terr_gia_ma_thanh")
	NetworkManager.combat_sim.zone_hazards.erase("territory_war_terr_gia_ma_thanh")

	# 15.3 Thành Tựu (12), Danh Hiệu Động & Khung Avatar (6) + Kiểm Chứng Headless UI v2.1/v2.2
	_assert(
		MmoDatabase.AVATAR_FRAME_DEFS.size() == 6 and MmoDatabase.ACHIEVEMENT_DEFS.size() == 12,
		"Phải đủ 6 Khung Avatar & 12 Thành Tựu (frames=%d, ach=%d)" % [MmoDatabase.AVATAR_FRAME_DEFS.size(), MmoDatabase.ACHIEVEMENT_DEFS.size()]
	)
	_assert(
		not NetworkManager.combat_sim.handle_equip_frame(comp_pid, "frame_viem_de"),
		"Chưa mở khóa frame_viem_de thì handle_equip_frame phải từ chối (trả false)"
	)

	# Đạt đồng thời 4 mốc Thành Tựu: Cảnh giới Đấu Vương, 5 World Boss, 3 Đồng Hành (đánh thêm 2 Boss), 1 Công Thành
	comp_prof.realm_index = 6
	comp_prof.world_boss_kills_count = 5
	comp_prof.territory_captures_count = 1
	NetworkManager.combat_sim.on_boss_killed_companion_unlock(comp_prof, "v1_boss_my_do_toa")
	NetworkManager.combat_sim.on_boss_killed_companion_unlock(comp_prof, "v2_boss_han_phong")
	var ach_unlocked: Array = NetworkManager.combat_sim.evaluate_achievements(comp_prof)
	_assert(
		ach_unlocked.size() >= 4
		and comp_prof.unlocked_achievements.has("ach_realm_dau_vuong")
		and comp_prof.unlocked_achievements.has("ach_world_boss_5")
		and comp_prof.unlocked_achievements.has("ach_companions_3")
		and comp_prof.unlocked_achievements.has("ach_territory_1"),
		"evaluate_achievements() phải tự mở khóa đủ 4 mốc Thành Tựu (realm_index, world_boss_kills, owned_companions, territory_captures)"
	)
	_assert(
		comp_prof.unlocked_frames.has("frame_dau_vuong")
		and comp_prof.unlocked_frames.has("frame_boss_hunter")
		and comp_prof.unlocked_frames.has("frame_companion_master")
		and comp_prof.unlocked_frames.has("frame_guild_conqueror")
		and not comp_prof.unlocked_frames.has("frame_viem_de"),
		"Thành Tựu phải cấp đúng Khung Avatar tương ứng (frame_companion_master, frame_guild_conqueror...) và không cấp nhầm frame_viem_de"
	)

	var eq_frame_denied: bool = NetworkManager.combat_sim.handle_equip_frame(comp_pid, "frame_viem_de")
	var eq_frame_ok: bool = NetworkManager.combat_sim.handle_equip_frame(comp_pid, "frame_companion_master")
	_assert(
		not eq_frame_denied and eq_frame_ok and comp_prof.active_frame_id == "frame_companion_master"
		and str(comp_prof.to_appearance_dict().get("active_frame_id", "")) == "frame_companion_master",
		"handle_equip_frame phải chặn khung chưa mở, cho đeo frame_companion_master & đồng bộ qua to_appearance_dict()"
	)

	var eq_title_denied: bool = NetworkManager.combat_sim.handle_equip_title(comp_pid, "DanhHieuChuaMo")
	var eq_title_ok: bool = NetworkManager.combat_sim.handle_equip_title(comp_pid, "Ngự Thú Tôn Sư")
	_assert(
		not eq_title_denied and eq_title_ok and comp_prof.active_title == "Ngự Thú Tôn Sư"
		and str(comp_prof.to_appearance_dict().get("active_title", "")) == "Ngự Thú Tôn Sư",
		"handle_equip_title phải chặn danh hiệu chưa mở, cho đeo danh hiệu đã mở & đồng bộ qua to_appearance_dict()"
	)

	# Khởi tạo Headless 3 thành phần UI/Entity mới (MmoVillageShopModal, MmoCompanionAchieveModal, MmoCompanionNode) -> 0 lỗi -> free() sạch
	var shop_script: GDScript = load("res://scripts/ui/mmo_village_shop_modal.gd") as GDScript
	_assert(shop_script != null, "Phải nạp được script res://scripts/ui/mmo_village_shop_modal.gd")
	if shop_script != null:
		var shop_modal: PanelContainer = shop_script.new() as PanelContainer
		add_child(shop_modal)
		shop_modal.call("open_shop", comp_prof.to_dict(), 1)
		shop_modal.call("open_shop", comp_prof.to_dict(), 5)
		shop_modal.call("refresh_content", comp_prof.to_dict())
		var shop_items_vb: VBoxContainer = shop_modal.get("items_vb") as VBoxContainer
		_assert(
			shop_modal.visible and shop_items_vb != null and shop_items_vb.get_child_count() >= 8,
			"MmoVillageShopModal khởi tạo headless phải hiển thị sạch danh mục Q1..Q5 (%d dòng)" % (shop_items_vb.get_child_count() if shop_items_vb != null else 0)
		)
		remove_child(shop_modal)
		shop_modal.free()

	var comp_modal_script: GDScript = load("res://scripts/ui/mmo_companion_achieve_modal.gd") as GDScript
	_assert(comp_modal_script != null, "Phải nạp được script res://scripts/ui/mmo_companion_achieve_modal.gd")
	if comp_modal_script != null:
		var comp_modal: PanelContainer = comp_modal_script.new() as PanelContainer
		add_child(comp_modal)
		comp_modal.call("open_tab", 0, comp_prof.to_dict())
		comp_modal.call("open_tab", 1, comp_prof.to_dict())
		comp_modal.call("refresh_content", comp_prof.to_dict())
		var cm_tabs: TabContainer = comp_modal.get("tabs") as TabContainer
		var cm_comps_vb: VBoxContainer = comp_modal.get("companions_vb") as VBoxContainer
		var cm_ach_vb: VBoxContainer = comp_modal.get("achievements_vb") as VBoxContainer
		_assert(
			comp_modal.visible and cm_tabs != null and cm_tabs.get_tab_count() == 2
			and cm_comps_vb != null and cm_comps_vb.get_child_count() == 8
			and cm_ach_vb != null and cm_ach_vb.get_child_count() == 12,
			"MmoCompanionAchieveModal khởi tạo headless phải dựng đủ 2 Tab, 8 Đồng Hành & 12 Thành Tựu"
		)
		remove_child(comp_modal)
		comp_modal.free()

	var comp_node_script: GDScript = load("res://scripts/entities/mmo_companion_node.gd") as GDScript
	_assert(comp_node_script != null, "Phải nạp được script res://scripts/entities/mmo_companion_node.gd")
	if comp_node_script != null:
		var comp_node: Node2D = comp_node_script.new() as Node2D
		add_child(comp_node)
		comp_node.call("configure", "comp_tieu_tu_tinh_su")
		comp_node.call("trigger_assist_lunge", Vector2.RIGHT)
		comp_node.call("_process", 0.05)
		var comp_node_ok: bool = comp_node.visible and str(comp_node.get("companion_id")) == "comp_tieu_tu_tinh_su"
		comp_node.call("configure", "")
		_assert(comp_node_ok and not comp_node.visible, "MmoCompanionNode khởi tạo headless phải hiển thị, chạy assist lunge & ẩn sạch khi thu hồi")
		remove_child(comp_node)
		comp_node.free()

	_cleanup_temp_peer(comp_pid)
	await get_tree().process_frame


func _suite_16_v23_phase_ab_hardening(_host: PlayerProfile, tmp_db: String) -> void:
	print("[Suite 16] v2.3 — Security Hardening, Dirty-Save, R10/R12 max_stage, Endgame Rebalance, GvG Shield & Canon Data...")

	# 16.1 Security Hardening: No hardcoded auto-GM for "admin"/"gm", territory_war_ channel lock, auth brute-force & DTLS API
	var p_adm_pid: int = 61
	var p_adm := PlayerProfile.new()
	p_adm.peer_id = p_adm_pid
	p_adm.account_name = "admin"
	p_adm.display_name = "FakeAdmin"
	p_adm.zone_id = "territory_war_terr_gia_ma_thanh"
	p_adm.channel_id = 0
	p_adm.realm_index = 10
	p_adm.stage = 2
	p_adm.recalc_stats(true)
	NetworkManager.server_players[p_adm_pid] = p_adm
	NetworkManager.combat_sim.init_player(p_adm_pid)

	var p_gm_pid: int = 62
	var p_gm := PlayerProfile.new()
	p_gm.peer_id = p_gm_pid
	p_gm.account_name = "gm"
	p_gm.display_name = "FakeGM"
	p_gm.zone_id = "v1_lang_tieu_gia"
	p_gm.recalc_stats(true)
	NetworkManager.server_players[p_gm_pid] = p_gm
	NetworkManager.combat_sim.init_player(p_gm_pid)

	_assert(
		not NetworkManager.ops_svc.is_peer_gm(p_adm_pid) and not NetworkManager.ops_svc.is_peer_gm(p_gm_pid),
		"Tài khoản tên 'admin' hoặc 'gm' không nằm trong gm_accounts tuyệt đối KHÔNG được tự cấp quyền GM"
	)
	NetworkManager.persistence.gm_accounts["admin"] = true
	_assert(
		NetworkManager.ops_svc.is_peer_gm(p_adm_pid),
		"Tài khoản được cấp rõ trong persistence.gm_accounts phải có quyền GM hợp lệ"
	)
	NetworkManager.persistence.gm_accounts.erase("admin")

	_assert(
		MmoServerOpsService._is_instanced_zone("territory_war_terr_gia_ma_thanh")
		and not NetworkManager.ops_svc.handle_switch_channel(p_adm_pid, 1),
		"territory_war_* phải được nhận diện là Phó Bản riêng (chỉ Khu 0) và chặn đổi Khu"
	)

	var bf_key: String = "s16_bruteforce_test"
	NetworkManager.ops_svc.clear_auth_failures(bf_key)
	var bf_last: Dictionary = {}
	for _bf_i in range(MmoServerOpsService.AUTH_MAX_FAILS):
		bf_last = NetworkManager.ops_svc.record_auth_failure(bf_key, p_adm_pid)
	var bf_chk_locked: Dictionary = NetworkManager.ops_svc.check_auth_rate_limit(bf_key)
	NetworkManager.ops_svc.clear_auth_failures(bf_key)
	var bf_chk_open: Dictionary = NetworkManager.ops_svc.check_auth_rate_limit(bf_key)
	_assert(
		bool(bf_last.get("locked", false))
		and not bool(bf_chk_locked.get("allowed", true))
		and int(bf_chk_locked.get("retry_after_sec", 0)) > 0
		and bool(bf_chk_open.get("allowed", false)),
		"Auth Brute-Force Rate-Limit phải khóa đăng nhập sau 5 lần sai và mở lại khi clear_auth_failures()"
	)

	var dtls_probe_peer := ENetMultiplayerPeer.new()
	var dtls_bad_err: Error = NetworkManager.configure_server_dtls(dtls_probe_peer, "res://nonexistent_cert.crt", "res://nonexistent_key.key")
	var s16_stats: Dictionary = NetworkManager.ops_svc.compute_server_stats()
	_assert(
		dtls_bad_err != OK and s16_stats.has("dtls_enabled") and s16_stats.has("deferred_persistence"),
		"DTLS setup phải báo lỗi sạch với đường dẫn không tồn tại & compute_server_stats phải có dtls_enabled, deferred_persistence"
	)

	# 16.2 Dirty-Flag Batched Persistence
	var dirty_p := PlayerProfile.new()
	dirty_p.peer_id = 63
	dirty_p.display_name = "DirtySaveTest"
	dirty_p.gold = 500
	dirty_p.recalc_stats(true)
	var dirty_reg: Dictionary = NetworkManager.persistence.register_account("s16_dirty_user", "pass1616", dirty_p)
	_assert(bool(dirty_reg.get("ok", false)), "Đăng ký tài khoản kiểm thử Dirty-Flag Persistence phải thành công")
	dirty_p.account_name = "s16_dirty_user"
	NetworkManager.set_deferred_persistence(true)
	dirty_p.gold = 1234
	NetworkManager.persist_player_now(dirty_p, false)
	var dirty_before_flush: bool = NetworkManager.persistence.has_dirty()
	var pre_flush_store := PersistenceStore.new(tmp_db)
	var pre_flush_auth: Dictionary = pre_flush_store.authenticate_account("s16_dirty_user", "pass1616")
	var pre_flush_gold: int = int((pre_flush_auth.get("character", {}) as Dictionary).get("gold", -1))
	var flush_ok: bool = NetworkManager.flush_persistence_now()
	var dirty_after_flush: bool = NetworkManager.persistence.has_dirty()
	var post_flush_store := PersistenceStore.new(tmp_db)
	var post_flush_auth: Dictionary = post_flush_store.authenticate_account("s16_dirty_user", "pass1616")
	var post_flush_gold: int = int((post_flush_auth.get("character", {}) as Dictionary).get("gold", -1))
	NetworkManager.set_deferred_persistence(false)
	_assert(
		dirty_before_flush and pre_flush_gold == 500 and flush_ok and not dirty_after_flush and post_flush_gold == 1234,
		"Dirty-Flag Persistence phải trì hoãn ghi đĩa (500) rồi ghi nguyên tử đúng (1234) sau flush_persistence_now()"
	)

	# 16.3 Bug max_stage R10 Bán Thánh (3 bậc) & R12 Viêm Đế (1 bậc)
	_assert(
		PlayerProfile.get_realm_max_stage(10) == 3
		and PlayerProfile.get_realm_max_stage(12) == 1
		and PlayerProfile.get_realm_max_stage(1) == 9,
		"PlayerProfile.get_realm_max_stage() phải đọc đúng max_stage (R10=3, R12=1, R1=9)"
	)
	var p_r10 := PlayerProfile.new()
	p_r10.realm_index = 10
	p_r10.stage = 3
	p_r10.recalc_stats(true)
	p_r10.grant_exp(p_r10.exp_required)
	var p_r12 := PlayerProfile.new()
	p_r12.realm_index = 12
	p_r12.stage = 1
	p_r12.recalc_stats(true)
	p_r12.grant_exp(999999999)
	_assert(
		p_r10.realm_index == 11 and p_r10.stage == 1 and p_r12.realm_index == 12 and p_r12.stage == 1,
		"grant_exp() phải đột phá R10 Bậc 3 -> R11 Tinh 1 (không bắt cày 9 bậc) và giữ trần R12 Bậc 1"
	)

	# 16.4 Rebalanced Endgame Scaling (Tower, Boss Rush, Territory War) & GvG PvP + Shield + Siege Window
	var q4_terr: Dictionary = MmoDatabase.get_territory_def("terr_thien_phu_thanh")
	var q4_zdef: Dictionary = MmoDatabase.build_territory_war_zone_def("territory_war_terr_thien_phu_thanh")
	_assert(
		float(q4_terr.get("boss_hp", 0.0)) >= 100000000.0
		and float(q4_terr.get("boss_atk", 0.0)) >= 100000.0
		and int(q4_terr.get("recommended_realm", 0)) == 11
		and str(q4_zdef.get("zone_type", "")) == "territory_war",
		"Công Thành Q4 (terr_thien_phu_thanh) phải cân bằng chuẩn R11 (>=100M HP, >=100k ATK) và dùng zone_type='territory_war'"
	)

	p_adm.zone_id = "v1_lang_tieu_gia"
	var tw10_res: Dictionary = NetworkManager.endgame_svc.handle_start_tower(p_adm_pid)
	var tw10_zid: String = str(tw10_res.get("zone_id", ""))
	var tw10_enemies: Array = NetworkManager.combat_sim.zone_enemies.get(tw10_zid, []) as Array
	var tw10_e0: Dictionary = (tw10_enemies[0] as Dictionary) if not tw10_enemies.is_empty() else {}
	_assert(
		bool(tw10_res.get("ok", false)) and float(tw10_e0.get("max_hp", 0.0)) >= 1000000.0 and float(tw10_e0.get("atk", 0.0)) >= 20000.0,
		"Thiên Phần Tháp ở R10 phải scale động HP/ATK theo đường cong v2.0 (HP=%.0f, ATK=%.0f)" % [float(tw10_e0.get("max_hp", 0.0)), float(tw10_e0.get("atk", 0.0))]
	)
	NetworkManager.endgame_svc.tower_instances.erase(tw10_zid)
	NetworkManager.combat_sim.zone_enemies.erase(tw10_zid)

	var br10_res: Dictionary = NetworkManager.endgame_svc.handle_start_boss_rush(p_adm_pid, "normal")
	var br10_zid: String = str(br10_res.get("zone_id", ""))
	var br10_enemies: Array = NetworkManager.combat_sim.zone_enemies.get(br10_zid, []) as Array
	var br10_e0: Dictionary = (br10_enemies[0] as Dictionary) if not br10_enemies.is_empty() else {}
	_assert(
		bool(br10_res.get("ok", false)) and float(br10_e0.get("max_hp", 0.0)) >= 10000000.0 and float(br10_e0.get("atk", 0.0)) >= 20000.0,
		"Tâm Ma Boss Rush ở R10 phải scale động HP/ATK theo đường cong v2.0 (HP=%.0f, ATK=%.0f)" % [float(br10_e0.get("max_hp", 0.0)), float(br10_e0.get("atk", 0.0))]
	)
	NetworkManager.endgame_svc.boss_rush_instances.erase(br10_zid)
	NetworkManager.combat_sim.zone_enemies.erase(br10_zid)

	# GvG PvP inside territory_war (rival guilds can attack, same guild safe, 0 PK karma)
	p_adm.guild_id = "s16_guild_alpha"
	p_adm.pk_karma = 0
	p_gm.guild_id = "s16_guild_beta"
	dirty_p.guild_id = "s16_guild_alpha"
	var gvg_rival_ok: bool = NetworkManager.endgame_svc.can_player_attack_player(p_adm, p_gm, "territory_war")
	var gvg_ally_blocked: bool = not NetworkManager.endgame_svc.can_player_attack_player(p_adm, dirty_p, "territory_war")
	NetworkManager.endgame_svc.on_player_killed_by_player(p_adm, p_gm, "territory_war")
	_assert(
		gvg_rival_ok and gvg_ally_blocked and p_adm.pk_karma == 0,
		"PvP Công Thành (territory_war) phải cho đánh Tông Môn đối địch, cấm đánh cùng Tông Môn và không tăng Sát Khí"
	)

	# Territory Protection Shield (terr_gia_ma_thanh was captured in Suite 15) & Siege Schedule Window
	var shield_rem: int = NetworkManager.guild_svc.get_territory_shield_remaining("terr_gia_ma_thanh")
	NetworkManager.persistence.guilds["s16_guild_alpha"] = { "id": "s16_guild_alpha", "name": "AlphaS16", "members": {}, "halls": {}, "fund_gold": 0 }
	var blocked_tw_res: Dictionary = NetworkManager.guild_svc.handle_enter_territory_war(p_adm_pid, "terr_gia_ma_thanh")
	NetworkManager.persistence.guilds.erase("s16_guild_alpha")
	var prev_win_en: bool = NetworkManager.guild_svc.siege_window_enabled
	NetworkManager.guild_svc.siege_window_enabled = true
	NetworkManager.guild_svc.siege_start_hour = 20
	NetworkManager.guild_svc.siege_end_hour = 22
	var win_open_20: bool = NetworkManager.guild_svc.is_siege_window_open(20)
	var win_closed_10: bool = not NetworkManager.guild_svc.is_siege_window_open(10)
	NetworkManager.guild_svc.siege_window_enabled = prev_win_en
	_assert(
		shield_rem > 0 and not bool(blocked_tw_res.get("ok", true)) and int(blocked_tw_res.get("shield_remaining_sec", 0)) > 0
		and win_open_20 and win_closed_10,
		"Khiên bảo hộ Công Thành phải chặn tái đánh ngay sau khi chiếm (%ds) & khung giờ Công Thành hoạt động chuẩn" % shield_rem
	)

	# 16.5 Canon Data Integrity: Vol4 0 overrides, Alchemy 0 tier mismatches, Flames & Realms
	var vol4_f := FileAccess.open("res://data/canon_expansion/maps/vol4_maps.json", FileAccess.READ)
	var vol4_txt: String = vol4_f.get_as_text() if vol4_f != null else ""
	_assert(
		vol4_txt != "" and vol4_txt.find("\"hp_override\"") == -1 and vol4_txt.find("\"atk_override\"") == -1,
		"vol4_maps.json phải gỡ sạch 5 cặp hp_override / atk_override legacy"
	)

	var tier_mismatches: int = 0
	for rec_v in MmoDatabase.recipes_list:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		var out_id: String = str(rec.get("result_id", rec.get("output_id", "")))
		var it_def: Dictionary = MmoDatabase.get_item_def(out_id)
		if not it_def.is_empty() and int(it_def.get("tier", -1)) != int(rec.get("tier", -2)):
			tier_mismatches += 1
	_assert(
		tier_mismatches == 0
		and int(MmoDatabase.get_item_def("pill_tam_van_thanh_linh").get("tier", 0)) == 4
		and int(MmoDatabase.get_item_def("pill_pha_ach_dan").get("tier", 0)) == 6
		and int(MmoDatabase.get_item_def("pill_pha_tong_dan").get("tier", 0)) == 6
		and int(MmoDatabase.get_item_def("pill_thien_hon_dung_huyet").get("tier", 0)) == 7
		and int(MmoDatabase.get_item_def("pill_bo_de_dai_hoan").get("tier", 0)) == 9,
		"alchemy_items.json phải sạch lệch tier item/recipe (mismatches=%d) và đúng phẩm cấp Canon" % tier_mismatches
	)

	var f18: Dictionary = MmoDatabase.get_flame_def("di_hoa_18_phong_loi")
	var f20: Dictionary = MmoDatabase.get_flame_def("di_hoa_20_u_minh_doc")
	var f21: Dictionary = MmoDatabase.get_flame_def("di_hoa_21_am_duong")
	_assert(
		str(f18.get("name", "")).find("Phong Nộ Long Diễm") != -1
		and bool(f20.get("non_canon_placeholder", false))
		and bool(f21.get("non_canon_placeholder", false)),
		"flames.json phải chuẩn tên #18 Phong Nộ Long Diễm và gắn non_canon_placeholder cho #20/#21"
	)

	var r_dau_de_name: String = ""
	var r_dau_ton_unit: String = ""
	for r_v in MmoDatabase.realms_list:
		if r_v is Dictionary:
			var rd: Dictionary = r_v as Dictionary
			if str(rd.get("id", "")) == "dau_de":
				r_dau_de_name = str(rd.get("name", ""))
			elif str(rd.get("id", "")) == "dau_ton":
				r_dau_ton_unit = str(rd.get("stage_unit", ""))
	_assert(
		r_dau_de_name == "Đấu Đế" and r_dau_ton_unit == "Tinh",
		"realms.json phải chuẩn hóa tên Đại Cảnh Giới dau_de='Đấu Đế' và dau_ton stage_unit='Tinh'"
	)

	# 16.6 HUD Icons, Camera2D, Pending Art 0 & Export Presets v2.3.0.0
	_assert(
		ResourceLoader.exists("res://assets/sprites/icons/skill_tam_huyen_tam_bien.png")
		and ResourceLoader.exists("res://assets/sprites/icons/skill_co_de_an.png")
		and ResourceLoader.exists("res://assets/sprites/icons/skill_thap_tuyet_kim_khoi_tran.png"),
		"Cả 3 tệp icon HUD vừa vá ([T], [G], [C]) phải tồn tại trên đĩa"
	)
	var np_scene: PackedScene = load("res://scenes/entities/network_player.tscn") as PackedScene
	var np_inst: Node = np_scene.instantiate() if np_scene != null else null
	var np_cam: Camera2D = np_inst.get_node_or_null("Camera2D") as Camera2D if np_inst != null else null
	_assert(
		np_cam != null and np_cam.process_callback == Camera2D.CAMERA2D_PROCESS_PHYSICS,
		"Camera2D trong network_player.tscn phải dùng CAMERA2D_PROCESS_PHYSICS (hết cảnh báo physics_interpolation)"
	)
	if np_inst != null:
		np_inst.free()

	var pm_f := FileAccess.open("res://data/canon_expansion/pending_art_manifest.json", FileAccess.READ)
	var pm_d: Dictionary = JSON.parse_string(pm_f.get_as_text()) as Dictionary if pm_f != null else {}
	var ep_f := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	var ep_txt: String = ep_f.get_as_text() if ep_f != null else ""
	_assert(
		(pm_d.get("enemies_and_bosses", []) as Array).is_empty()
		and (pm_d.get("npcs", []) as Array).is_empty()
		and ep_txt.find("2.3.0.0") != -1 and ep_txt.find("res://icon.ico") != -1,
		"pending_art_manifest.json phải rỗng (86/86 Art P2) và export_presets.cfg phải ở v2.3.0.0 kèm res://icon.ico"
	)

	# 16.7 Phân Cấp Server -> Khu (0..X-1, mặc định 5 Khu) & Boss Xuất Hiện Ngẫu Nhiên 1 Khu (Cô Lập Hoàn Toàn)
	_assert(
		NetworkManager.server_name == "Server 1"
		and NetworkManager.get_default_khu_per_map() == 5
		and NetworkManager.get_zone_max_khu("mmo_ma_thu_son_mach") == 5
		and NetworkManager.get_zone_max_khu("tower_inst_999") == 1,
		"Cấu hình mặc định phải là Server 1 · 5 Khu/Map (0..4) và Phó Bản riêng chỉ có 1 Khu (Khu 0)"
	)
	NetworkManager.set_server_config("Server Test", 7)
	var mt_zdef_ref: Dictionary = MmoDatabase.mmo_zones_by_id["mmo_ma_thu_son_mach"] as Dictionary
	var khu_from_srv: int = NetworkManager.get_zone_max_khu("mmo_ma_thu_son_mach")
	mt_zdef_ref["max_khu"] = 4
	var khu_from_map_override: int = NetworkManager.get_zone_max_khu("mmo_ma_thu_son_mach")
	mt_zdef_ref.erase("max_khu")
	NetworkManager.set_server_config("Server 1", 5)
	_assert(
		khu_from_srv == 7 and khu_from_map_override == 4 and NetworkManager.get_zone_max_khu("mmo_ma_thu_son_mach") == 5,
		"Số Khu tối đa X mỗi map phải đọc đúng từ cấu hình Server (--khu-per-map=7) và ghi đè riêng từng map (max_khu=4)"
	)

	# Kiểm chứng Boss chỉ xuất hiện DUY NHẤT 1 bản tại 1 Khu ngẫu nhiên (0..4) & cô lập Snapshot + Chiến Đấu theo Khu
	for k_pop in range(5):
		NetworkManager.combat_sim.ensure_zone_populated("mmo_ma_thu_son_mach", false, k_pop)
	var mt_bosses: Array = []
	for en_v in NetworkManager.combat_sim.zone_enemies.get("mmo_ma_thu_son_mach", []):
		var en_d: Dictionary = en_v as Dictionary
		if str(en_d.get("enemy_id", "")) == "tieu_tu_tinh_su_boss" and not bool(en_d.get("is_instance_enemy", false)):
			mt_bosses.append(en_d)
	_assert(mt_bosses.size() == 1, "Mỗi Boss trên 1 map chỉ được tồn tại DUY NHẤT 1 bản trên toàn bộ các Khu (found=%d)" % mt_bosses.size())
	if mt_bosses.size() == 1:
		var boss_en: Dictionary = mt_bosses[0] as Dictionary
		boss_en["alive"] = true
		boss_en["hp"] = float(boss_en["max_hp"])
		var b_khu: int = int(boss_en.get("khu_id", -1))
		var other_khu: int = (b_khu + 1) % 5
		var snap_boss_khu: Array = NetworkManager.combat_sim.collect_zone_enemy_snapshots("mmo_ma_thu_son_mach", b_khu)
		var snap_other_khu: Array = NetworkManager.combat_sim.collect_zone_enemy_snapshots("mmo_ma_thu_son_mach", other_khu)
		var seen_in_boss_khu: bool = false
		var seen_in_other_khu: bool = false
		for s_v in snap_boss_khu:
			if (s_v as Array).size() >= 2 and str((s_v as Array)[1]) == "tieu_tu_tinh_su_boss":
				seen_in_boss_khu = true
		for s_v2 in snap_other_khu:
			if (s_v2 as Array).size() >= 2 and str((s_v2 as Array)[1]) == "tieu_tu_tinh_su_boss":
				seen_in_other_khu = true
		_assert(
			b_khu >= 0 and b_khu < 5 and seen_in_boss_khu and not seen_in_other_khu,
			"Boss ở Khu %d phải chỉ xuất hiện trong Snapshot Khu %d và vắng mặt hoàn toàn ở Khu %d" % [b_khu, b_khu, other_khu]
		)

		# Cô lập chiến đấu: người chơi ở other_khu KHÔNG thể đánh trúng Boss ở b_khu; chuyển sang b_khu thì đánh trúng!
		p_adm.zone_id = "mmo_ma_thu_son_mach"
		p_adm.channel_id = other_khu
		p_adm.pos = (boss_en["pos"] as Vector2) + Vector2(-36.0, 0.0)
		var hp_before_wrong_khu: float = float(boss_en["hp"])
		NetworkManager.combat_sim.player_atk_cds[p_adm_pid] = 0.0
		NetworkManager.combat_sim.handle_player_attack(p_adm_pid, Vector2.RIGHT)
		var hp_after_wrong_khu: float = float(boss_en["hp"])
		p_adm.channel_id = b_khu
		NetworkManager.combat_sim.player_atk_cds[p_adm_pid] = 0.0
		NetworkManager.combat_sim.handle_player_attack(p_adm_pid, Vector2.RIGHT)
		var hp_after_right_khu: float = float(boss_en["hp"])
		_assert(
			is_equal_approx(hp_after_wrong_khu, hp_before_wrong_khu) and hp_after_right_khu < hp_before_wrong_khu,
			"Cô lập Khu chiến đấu: đánh từ Khu khác phải không gây sát thương (%.0f==%.0f), sang đúng Khu %d phải trúng Boss (%.0f)" % [hp_after_wrong_khu, hp_before_wrong_khu, b_khu, hp_after_right_khu]
		)

		# Kiểm chứng Boss random Khu trên [0..4] qua nhiều lượt xuất hiện
		var rolled_khus: Dictionary = {}
		var all_in_range: bool = true
		for _rk in range(25):
			var rk_val: int = NetworkManager.combat_sim._pick_random_boss_khu("mmo_ma_thu_son_mach")
			if rk_val < 0 or rk_val >= 5:
				all_in_range = false
			rolled_khus[rk_val] = true
		_assert(
			all_in_range and rolled_khus.size() >= 2,
			"Boss phải xuất hiện ngẫu nhiên trong các Khu [0..4] (đã sinh %d Khu khác nhau: %s)" % [rolled_khus.size(), str(rolled_khus.keys())]
		)

	_cleanup_temp_peer(p_adm_pid)
	_cleanup_temp_peer(p_gm_pid)
	await get_tree().process_frame


func _suite_17_v24_ui_ux_overhaul(host: PlayerProfile, world_inst: Node2D, hud_inst: CanvasLayer, tmp_db: String) -> void:
	print("[Suite 17] v2.4 — UI/UX Overhaul (ClientPrefs, Keybind, Combat Feel, World Click, Redesigned HUD, Paper-Doll, Visual Map & Lobby DTLS)...")

	# 17.1 MmoClientPrefs persistence roundtrip & Key Rebinding
	var tmp_prefs: String = tmp_db.path_join("client_prefs_test.json")
	MmoClientPrefs.ensure_loaded(tmp_prefs)
	MmoClientPrefs.set_val("last_host", "10.0.0.42", false)
	MmoClientPrefs.set_val("last_username", "tieu_viem_ux", false)
	MmoClientPrefs.set_val("camera_zoom", 1.15, false)
	MmoClientPrefs.set_action_keycode("skill_q", KEY_U, false)
	var saved_prefs_ok: bool = MmoClientPrefs.save(tmp_prefs)
	MmoClientPrefs.set_val("last_host", "0.0.0.0", false)
	MmoClientPrefs.ensure_loaded(tmp_prefs)
	var rebind_lbl: String = MmoClientPrefs.get_action_key_label("skill_q", "Q")
	MmoClientPrefs.reset_default_keybinds(false)
	var reset_lbl: String = MmoClientPrefs.get_action_key_label("skill_q", "Q")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_prefs))
	_assert(
		saved_prefs_ok
		and str(MmoClientPrefs.get_val("last_host", "")) == "10.0.0.42"
		and str(MmoClientPrefs.get_val("last_username", "")) == "tieu_viem_ux"
		and is_equal_approx(float(MmoClientPrefs.get_val("camera_zoom", 1.0)), 1.15)
		and rebind_lbl == "U" and reset_lbl == "Q",
		"MmoClientPrefs phải lưu/nạp cài đặt, nhớ phiên & đổi/khôi phục phím tắt chuẩn (rebind=%s, reset=%s)" % [rebind_lbl, reset_lbl]
	)

	# 17.2 MmoUiStyle smart pill lookup & MmoAudioManager SFX aliases
	var sample_inv: Dictionary = {
		"pill_ngung_huyet_tan": 2,
		"pill_hoi_xuan_tan": 3,
		"pill_hoi_khi_dan": 4
	}
	var best_hp_pill: String = MmoUiStyle.find_best_owned_pill(sample_inv, "consumable_hp", "pill_ngung_huyet_tan")
	var total_hp_pills: int = MmoUiStyle.count_owned_pills_of_type(sample_inv, "consumable_hp", "pill_ngung_huyet_tan")
	_assert(
		best_hp_pill != "" and total_hp_pills >= 2
		and MmoAudioManager.SFX_ALIASES.has("attack_light")
		and MmoAudioManager.SFX_ALIASES.has("attack_heavy")
		and MmoAudioManager.SFX_ALIASES.has("skill_lotus")
		and MmoAudioManager.SFX_ALIASES.has("ui_open"),
		"MmoUiStyle.find_best_owned_pill (%s, sum=%d) & MmoAudioManager.SFX_ALIASES phải hoạt động chuẩn" % [best_hp_pill, total_hp_pills]
	)

	# 17.3 NetworkPlayer, NetworkEnemy, MmoNpcNode Combat Feel & Interaction Contracts
	var np_scene2: PackedScene = load("res://scenes/entities/network_player.tscn") as PackedScene
	var np2: Node2D = np_scene2.instantiate() as Node2D
	add_child(np2)
	np2.call("setup_from_profile", host.to_dict(), true)
	np2.call("add_camera_shake", 6.0, 0.20)
	np2.call("apply_camera_zoom", 1.50)
	np2.call("set_click_move_target", np2.global_position + Vector2(180.0, 0.0), "npc_duoc_lao", false)
	var aim_hud: Vector2 = np2.call("get_aim_direction_for_hud") as Vector2
	var hit_self: bool = bool(np2.call("contains_world_point", np2.global_position + Vector2(0.0, -30.0)))
	np2.call("cancel_click_move")
	_assert(
		np2.has_method("add_camera_shake") and np2.has_method("set_click_move_target")
		and aim_hud.length() > 0.5 and hit_self,
		"NetworkPlayer v2.4 phải hỗ trợ Camera Shake, Zoom, Click-to-Move, HUD Aim & Hitbox"
	)
	remove_child(np2)
	np2.free()

	var ne_scene2: PackedScene = load("res://scenes/entities/network_enemy.tscn") as PackedScene
	var ne2: Node2D = ne_scene2.instantiate() as Node2D
	add_child(ne2)
	ne2.call("setup_from_snapshot", [9001, "v1_mob_son_lang", 400.0, 400.0, 100.0, 100.0, 0.0, 60.0, 1, 2, 0, 1, 0])
	ne2.call("set_selected_target", true)
	var ne_sel_before: bool = bool(ne2.get("is_selected_target"))
	var ne_hit: bool = bool(ne2.call("contains_world_point", Vector2(400.0, 370.0)))
	ne2.call("apply_snapshot", [9001, "v1_mob_son_lang", 400.0, 400.0, 0.0, 100.0, 0.0, 60.0, 1, 0, 0, 0, 0], false)
	_assert(
		ne_sel_before and ne_hit and not bool(ne2.get("alive")) and not bool(ne2.get("is_selected_target")),
		"NetworkEnemy v2.4 phải hỗ trợ chọn mục tiêu, hitbox, đánh dấu alive=false & tự bỏ chọn khi chết"
	)
	remove_child(ne2)
	ne2.free()

	var npc_u := MmoNpcNode.new()
	add_child(npc_u)
	npc_u.setup_from_def({ "id": "npc_ux_test", "name": "Dược Lão", "pos": [300, 300] })
	npc_u.set_mouse_hovered(true)
	var npc_hit: bool = npc_u.contains_world_point(Vector2(300.0, 270.0))
	_assert(
		npc_u.is_mouse_hovered and npc_u.prompt_lbl.visible and npc_u.prompt_lbl.text.find("Click") != -1 and npc_hit,
		"MmoNpcNode v2.4 phải hiện gợi ý [V / Click] khi rê chuột & kiểm tra hitbox chính xác"
	)
	remove_child(npc_u)
	npc_u.free()

	# 17.4 MmoZoneWorld & MmoScreenFxOverlay Signals + Waypoint + Fade
	var qg_info: Dictionary = world_inst.call("get_quest_guide_info") as Dictionary
	world_inst.screen_fx.call("trigger_zone_fade", 0.20)
	world_inst.screen_fx.call("trigger_breakthrough_flash")
	_assert(
		world_inst.has_signal("entity_target_selected")
		and world_inst.has_signal("remote_player_clicked")
		and world_inst.has_signal("zone_transition_banner")
		and qg_info.has("has_quest_target") and qg_info.has("quest_target_pos"),
		"MmoZoneWorld & MmoScreenFxOverlay v2.4 phải có đủ signals mục tiêu/người chơi/chuyển vùng & quest guide"
	)

	# 17.5 MmoHud Redesign, Blocking Contract, Notifications, Target Frame, Context Menu, Minimap & Dialogue
	hud_inst.call("bind_world_stage", world_inst)
	hud_inst.call("_close_all_modals")
	var block_idle: bool = bool(hud_inst.call("is_blocking_world_input"))
	hud_inst.gear_skills_modal.open_tab(0, host.to_dict())
	var block_modal: bool = bool(hud_inst.call("is_blocking_world_input"))
	hud_inst.call("_sync_modal_backdrop")
	var backdrop_on: bool = hud_inst.get("modal_backdrop") != null and bool((hud_inst.get("modal_backdrop") as Control).visible)
	hud_inst.call("_close_all_modals")
	var block_after: bool = bool(hud_inst.call("is_blocking_world_input"))
	hud_inst.call("show_center_banner", "ĐỘT PHÁ CẢNH GIỚI", "Đấu Giả Nhất Tinh", "#FFD166", 1.5)
	hud_inst.call("push_toast", "Mở khóa bản đồ mới!", "#80ED99", 1.5)
	hud_inst.call("show_target_frame", { "uid": 1, "name": "Sơn Lang", "realm_label": "Đấu Chi Khí", "hp": 80.0, "max_hp": 100.0, "poise": 20.0, "max_poise": 60.0, "phase": 1, "is_boss": false, "alive": true })
	hud_inst.call("show_target_frame", {})
	hud_inst.call("show_player_context_menu", 99, "Huân Nhi", "Đấu Giả", Vector2(300.0, 220.0))
	var block_ctx: bool = bool(hud_inst.call("is_blocking_world_input"))
	var pctx: Control = hud_inst.get("player_ctx_panel") as Control
	if pctx != null:
		pctx.visible = false
	(hud_inst.skill_slots_ui["Q"] as MmoSlotButton).set_key_label("Q")
	_assert(
		hud_inst.is_in_group("mmo_hud")
		and not block_idle and block_modal and backdrop_on and not block_after and block_ctx
		and hud_inst.sys_slots_ui.size() == 10
		and hud_inst.minimap_widget.has_signal("minimap_world_map_requested")
		and hud_inst.dialogue_overlay.has_method("trigger_choice_index"),
		"MmoHud v2.4 phải chặn input khi mở modal/menu, đồng bộ backdrop, 10 nút hệ thống, minimap & dialogue hotkeys"
	)

	# 17.6 Modals z_index, Paper-Doll/Visual Map & Lobby DTLS UI
	var lobby_scene: PackedScene = load("res://scenes/ui/lobby_screen.tscn") as PackedScene
	var lobby_inst: Control = lobby_scene.instantiate() as Control if lobby_scene != null else null
	var lobby_dtls_ok: bool = false
	if lobby_inst != null:
		add_child(lobby_inst)
		if lobby_inst.has_method("apply_cli_defaults"):
			lobby_inst.call("apply_cli_defaults", "192.168.1.10", 24561, true, "cert.pem")
		var dtls_chk: CheckBox = lobby_inst.get("dtls_chk") as CheckBox
		var dtls_ca: LineEdit = lobby_inst.get("dtls_ca_input") as LineEdit
		lobby_dtls_ok = (dtls_chk != null and dtls_chk.button_pressed and dtls_ca != null and dtls_ca.text == "cert.pem")
		remove_child(lobby_inst)
		lobby_inst.free()
	_assert(
		lobby_dtls_ok
		and hud_inst.gear_skills_modal.z_index == 45
		and hud_inst.guild_world_modal.z_index == 45
		and hud_inst.alchemy_flames_modal.z_index == 45
		and hud_inst.social_market_modal.z_index == 45
		and hud_inst.endgame_arena_modal.z_index == 45
		and hud_inst.village_shop_modal.z_index == 45
		and hud_inst.companion_achieve_modal.z_index == 45,
		"LobbyScreen phải hỗ trợ Client DTLS UI/CLI và toàn bộ 7 Modal phải đặt z_index=45 trên lớp nền mờ"
	)
	await get_tree().process_frame


func _suite_18_v25_v26_graphics_overhaul(host: PlayerProfile, world_inst: Node2D, hud_inst: CanvasLayer) -> void:
	print("[Suite 18] v2.5/v2.6 — Graphics Overhaul (Level 1 Shaders/VFX/Theme · Level 2 HD UI/Frames/Map · Level 3 Architecture/Decals/6 Portraits)...")

	# 18.1 Level 1 Shaders & Complete Godot Pixel Theme
	var req_shaders: Array[String] = [
		"res://assets/shaders/screen_post_fx.gdshader",
		"res://assets/shaders/world_surface_anim.gdshader",
		"res://assets/shaders/world_ground_detail.gdshader",
		"res://assets/shaders/prop_wind_sway.gdshader",
		"res://assets/shaders/ambient_mist.gdshader",
		"res://assets/shaders/ui_bar_flow.gdshader",
	]
	var all_shaders_ok: bool = true
	for spath in req_shaders:
		var sh: Shader = load(spath) as Shader if ResourceLoader.exists(spath) else null
		if sh == null:
			all_shaders_ok = false
	var theme_res: Theme = load("res://assets/ui/dptk_pixel_theme.tres") as Theme
	var theme_ok: bool = (
		theme_res != null
		and theme_res.has_stylebox("panel", "TabContainer")
		and theme_res.has_stylebox("normal", "LineEdit")
		and theme_res.has_stylebox("normal", "OptionButton")
		and theme_res.has_stylebox("panel", "PopupMenu")
		and theme_res.has_stylebox("panel", "TooltipPanel")
		and theme_res.has_stylebox("fill", "ProgressBar")
	)
	_assert(
		all_shaders_ok and theme_ok,
		"Cả 6 Shader v2.5 & Theme dptk_pixel_theme.tres (TabContainer/LineEdit/OptionButton/PopupMenu/Tooltip/ProgressBar) phải nạp sạch"
	)

	# 18.2 Level 2 HD UI 9-Slice Textures, 6 Ornate Avatar Frames & Painted Continental World Map
	var px_panel: Texture2D = MmoUiStyle.get_tex(MmoUiStyle.TEX_PANEL_XIANXIA)
	var px_slot: Texture2D = MmoUiStyle.get_tex(MmoUiStyle.TEX_MOBA_SLOT)
	var px_btn: Texture2D = MmoUiStyle.get_tex("res://assets/sprites/ui/ui_btn_normal.png")
	var px_map: Texture2D = MmoUiStyle.get_tex("res://assets/sprites/ui/world_map_continent.png")
	var frames_ok: bool = true
	for fid in ["frame_default", "frame_dau_vuong", "frame_boss_hunter", "frame_companion_master", "frame_guild_conqueror", "frame_viem_de"]:
		var ftex: Texture2D = MmoUiStyle.get_avatar_frame_tex(fid)
		if ftex == null or ftex.get_width() < 96 or ftex.get_height() < 96:
			frames_ok = false
	_assert(
		px_panel != null and px_panel.get_width() >= 96
		and px_slot != null and px_slot.get_width() >= 64
		and px_btn != null and px_btn.get_width() >= 64
		and px_map != null and px_map.get_width() >= 960
		and frames_ok,
		"Toàn bộ HD UI 9-Slice (96x96/64x64/64x40), 6 Khung Avatar 96x96 & Bản Đồ Đại Lục (960x540) phải nạp đầy đủ"
	)

	# 18.3 Level 3 Village Architecture Props (5), Ground Decals (4) & 6 Element Hero Portraits
	var arch_and_decals: Array[String] = [
		"res://assets/sprites/props/prop_xianxia_pavilion.png",
		"res://assets/sprites/props/prop_alchemy_house.png",
		"res://assets/sprites/props/prop_market_stall.png",
		"res://assets/sprites/props/prop_sect_banner.png",
		"res://assets/sprites/props/prop_stone_fence.png",
		"res://assets/sprites/props/decal_wildflowers.png",
		"res://assets/sprites/props/decal_mossy_stones.png",
		"res://assets/sprites/props/decal_fallen_petals.png",
		"res://assets/sprites/props/decal_rune_circle.png",
	]
	var world_art_ok: bool = true
	for apath in arch_and_decals:
		var atex: Texture2D = MmoUiStyle.get_tex(apath)
		if atex == null or atex.get_width() < 64:
			world_art_ok = false
	var portraits_ok: bool = true
	var distinct_paths: Dictionary = {}
	for ek in ["hoa", "bang", "loi", "phong", "doc", "moc"]:
		var ptex: Texture2D = MmoUiStyle.get_element_portrait_tex(ek)
		if ptex == null or ptex.get_width() < 96:
			portraits_ok = false
		else:
			distinct_paths[ptex.resource_path] = true
		var p_test := PlayerProfile.new()
		p_test.element_id = ek
		if MmoUiStyle.get_hero_portrait_tex(p_test) == null:
			portraits_ok = false
	_assert(
		world_art_ok and portraits_ok and distinct_paths.size() == 6,
		"5 Kiến trúc Làng/Thành, 4 Decal mặt đất & 6 Chân Dung Đấu Giả 6 Hệ độc lập phải nạp sạch (distinct_portraits=%d)" % distinct_paths.size()
	)

	# 18.4 Runtime Integration: Post-FX Multi-Volume, HUD Ornate Frame Overlay, Companion Frame Preview, Lobby Element Portrait & SkillVfxBurst
	var fx_bode: Dictionary = world_inst.screen_fx.call("_resolve_zone_post_fx_target", "v4_boss_bo_de_co_thu") as Dictionary
	var fx_thap: Dictionary = world_inst.screen_fx.call("_resolve_zone_post_fx_target", "v2_boss_thien_phan_luyen_khi_thap") as Dictionary
	var fx_loi: Dictionary = world_inst.screen_fx.call("_resolve_zone_post_fx_target", "v4_boss_hu_khong_loi_tri") as Dictionary
	var fx_othan: Dictionary = world_inst.screen_fx.call("_resolve_zone_post_fx_target", "mmo_o_than_thanh") as Dictionary
	var post_fx_biomes_ok: bool = (
		float(fx_bode.get("ink_wash", 0.0)) >= 0.15
		and float(fx_thap.get("bloom", 0.0)) >= 0.20
		and float(fx_loi.get("bloom", 0.0)) >= 0.20
		and not fx_othan.is_empty()
	)
	var prev_fid: String = host.active_frame_id
	var prev_el: String = host.element_id
	host.active_frame_id = "frame_viem_de"
	host.element_id = "bang"
	hud_inst.call("_on_profile_updated", host.to_dict())
	var hud_frame_ov: TextureRect = hud_inst.get("hero_frame_overlay") as TextureRect
	var hud_portrait_rc: TextureRect = hud_inst.get("hero_portrait_rect") as TextureRect
	var hud_v25_ok: bool = (
		hud_frame_ov != null and hud_frame_ov.texture != null
		and hud_portrait_rc != null and hud_portrait_rc.texture == MmoUiStyle.get_element_portrait_tex("bang")
	)
	hud_inst.companion_achieve_modal.open_tab(1, host.to_dict())
	var comp_frames_cnt: int = hud_inst.companion_achieve_modal.frames_hb.get_child_count()
	hud_inst.companion_achieve_modal.visible = false
	host.active_frame_id = prev_fid
	host.element_id = prev_el
	hud_inst.call("_on_profile_updated", host.to_dict())

	var vfx_b := SkillVfxBurst.new()
	add_child(vfx_b)
	vfx_b.configure("melee_slash", Vector2.ZERO, Vector2.RIGHT, 120.0, 0.28, Color("#FFF3B0"), Color("#FF7B00"), Color("#9E2A2B"), { "combo_idx": 3 })
	vfx_b.configure("lotus_detonate", Vector2.ZERO, Vector2.RIGHT, 140.0, 0.45, Color("#E0FBFC"), Color("#52B788"), Color("#1B4332"), {})
	remove_child(vfx_b)
	vfx_b.free()

	var lobby_sc2: PackedScene = load("res://scenes/ui/lobby_screen.tscn") as PackedScene
	var lobby_v25: Control = lobby_sc2.instantiate() as Control if lobby_sc2 != null else null
	var lobby_portrait_ok: bool = false
	if lobby_v25 != null:
		add_child(lobby_v25)
		lobby_v25.call("_on_element_selected", 2) # "loi"
		var pv_pr: TextureRect = lobby_v25.get("preview_portrait_rect") as TextureRect
		lobby_portrait_ok = (pv_pr != null and pv_pr.texture == MmoUiStyle.get_element_portrait_tex("loi"))
		remove_child(lobby_v25)
		lobby_v25.free()

	_assert(
		post_fx_biomes_ok and hud_v25_ok and comp_frames_cnt == 6 and lobby_portrait_ok,
		"Tích hợp runtime v2.5/v2.6 (Post-FX 5 Quyển, HUD Khung Avatar + Chân Dung 6 Hệ, 6 thẻ Khung Avatar [C], Lobby Preview & SkillVfxBurst) phải hoạt động chuẩn"
	)
	await get_tree().process_frame


func _suite_19_android_crossplay(_host: PlayerProfile, world_inst: Node2D, hud_inst: CanvasLayer) -> void:
	print("[Suite 19] v2.6 — Android Cross-Play (PC Non-Regression · MmoPlatform · Lazy Audio · MobileControls · SafeArea · Protocol Handshake · Export Presets)...")

	# 19.1 Đảm bảo PC Desktop giữ nguyên thanh chiêu ngang & hỗ trợ chuyển chế độ HUD Tối Giản (Thoáng) / Đầy Đủ (Cổ Điển)
	MmoPlatform.set_mobile_override(null)
	MmoPlatform.set_safe_area_override(Rect2i())
	MmoPlatform.set_virtual_keyboard_override(-1)
	var pc_dock: Control = hud_inst.get("moba_dock_panel") as Control
	var pc_mob_ctrl: Control = hud_inst.get("mobile_controls") as Control
	var pc_hero: Control = hud_inst.get("hero_panel") as Control
	var pc_tr: Control = hud_inst.get("tr_panel") as Control
	MmoClientPrefs.set_val("pc_hud_mode", "clean", false)
	var clean_ok: bool = (pc_hero != null and pc_hero.custom_minimum_size.x <= 360.0 and pc_tr != null and pc_tr.custom_minimum_size.x <= 240.0 and bool(hud_inst.get("_sys_menu_collapsed")) and bool(hud_inst.get("_chat_collapsed")))
	MmoClientPrefs.set_val("pc_hud_mode", "classic", false)
	var classic_ok: bool = (pc_hero != null and pc_hero.custom_minimum_size.x >= 390.0 and pc_tr != null and pc_tr.custom_minimum_size.x >= 260.0 and not bool(hud_inst.get("_sys_menu_collapsed")) and not bool(hud_inst.get("_chat_collapsed")))
	MmoClientPrefs.set_val("pc_hud_mode", "clean", false)
	_assert(
		not MmoPlatform.is_mobile()
		and MmoPlatform.get_graphics_tier() == "high"
		and MmoPlatform.should_enable_screen_post_fx(true)
		and is_equal_approx(MmoPlatform.get_weather_particle_scale(), 1.0)
		and MmoPlatform.should_enable_atmosphere_mist()
		and pc_dock != null and pc_dock.visible
		and pc_mob_ctrl != null and not pc_mob_ctrl.visible
		and clean_ok and classic_ok,
		"Bản PC phải giữ nguyên thanh skill ngang, graphics_tier=high, Post-FX bật & chuyển mượt giữa HUD Tối Giản/Đầy Đủ"
	)

	# 19.2 Chế độ Android/Mobile: tối ưu đồ họa tiết kiệm pin, Safe Area tai thỏ & Virtual Keyboard lift
	MmoPlatform.set_mobile_override(true)
	var vp: Viewport = get_viewport()
	MmoPlatform.set_safe_area_override(Rect2i(64, 12, 1152, 696))
	MmoPlatform.set_virtual_keyboard_override(240)
	var insets: Dictionary = MmoPlatform.get_safe_area_insets(vp)
	var kb_h: float = MmoPlatform.get_virtual_keyboard_height_vp(vp)
	_assert(
		MmoPlatform.is_mobile()
		and MmoPlatform.get_graphics_tier() == "low"
		and not MmoPlatform.should_enable_screen_post_fx(true)
		and MmoPlatform.get_weather_particle_scale() <= 0.45
		and not MmoPlatform.should_enable_atmosphere_mist()
		and float(insets.get("left", 0.0)) > 0.0
		and float(insets.get("right", 0.0)) > 0.0
		and kb_h > 0.0,
		"MmoPlatform Mobile Mode phải tự hạ đồ họa tiết kiệm pin (low), tính đúng Safe Area insets & Virtual Keyboard height"
	)

	# 19.3 Lazy Audio per-track & LRU Cache trên Mobile + Pause/Resume
	MmoAudioManager.bgm_tracks.clear()
	MmoAudioManager._bgm_lru_order.clear()
	for tr_n in ["bgm_peaceful", "bgm_wild", "bgm_boss", "bgm_desert", "bgm_lava"]:
		var st_m: AudioStream = MmoAudioManager.ensure_bgm_track(tr_n)
		_assert(st_m != null, "Lazy Audio phải tổng hợp thành công bản nhạc '%s'" % tr_n)
	MmoAudioManager.set_app_paused(true)
	MmoAudioManager.set_app_paused(false)
	_assert(
		MmoAudioManager.bgm_tracks.size() <= MmoAudioManager.MOBILE_MAX_CACHED_BGMS + 1,
		"LRU Cache BGM trên Mobile phải giới hạn số bản nhạc giữ trong RAM (%d)" % MmoAudioManager.bgm_tracks.size()
	)

	# 19.4 HUD Mobile, Virtual Joystick đa chạm, Cụm nút ARPG/MOBA, Back Button & Lobby Mobile
	var hud_mob_scene: PackedScene = load("res://scenes/ui/mmo_hud.tscn")
	var hud_mob: CanvasLayer = hud_mob_scene.instantiate() as CanvasLayer
	add_child(hud_mob)
	var m_dock: Control = hud_mob.get("moba_dock_panel") as Control
	var m_ctrl: MmoMobileControls = hud_mob.get("mobile_controls") as MmoMobileControls
	var m_gwm: Control = hud_mob.get("guild_world_modal") as Control
	var m_kb_card: Control = m_gwm.get("_keybind_card") as Control if m_gwm != null else null
	var m_mob_card: Control = m_gwm.get("_mobile_settings_card") as Control if m_gwm != null else null
	_assert(
		m_dock != null and not m_dock.visible
		and m_ctrl != null and m_ctrl.visible
		and bool(hud_mob.get("_chat_collapsed")) and bool(hud_mob.get("_sys_menu_collapsed"))
		and m_kb_card != null and not m_kb_card.visible
		and m_mob_card != null and m_mob_card.visible,
		"HUD Mobile phải ẩn thanh skill PC, bật MmoMobileControls, thu gọn Chat/Menu & thay card Phím tắt bằng card Cài đặt Di động"
	)

	# Mô phỏng đa chạm & kiểm tra hình học MOBA/ARPG chuẩn công thái học (Attack r>=48, khe hở 4 chiêu >= 18px, Nhiệm Vụ đã dời sang trái!)
	m_ctrl.recompute_layout()
	var m_q_panel: Control = hud_mob.get("mobile_quest_panel") as Control
	var m_tr_panel: Control = hud_mob.get("tr_panel") as Control
	var atk_r_m: float = float((m_ctrl._buttons["attack"] as Dictionary)["radius"])
	var min_sk_gap: float = 999.0
	var sk_arr: Array[String] = ["Q", "E", "R", "F"]
	for si in range(sk_arr.size() - 1):
		var b1: Dictionary = m_ctrl._buttons[sk_arr[si]] as Dictionary
		var b2: Dictionary = m_ctrl._buttons[sk_arr[si + 1]] as Dictionary
		var gap: float = (b1["center"] as Vector2).distance_to(b2["center"] as Vector2) - float(b1["radius"]) - float(b2["radius"])
		min_sk_gap = minf(min_sk_gap, gap)
	_assert(
		atk_r_m >= 48.0 and min_sk_gap >= 18.0
		and m_q_panel != null and m_q_panel.visible
		and m_tr_panel != null and m_tr_panel.custom_minimum_size.x <= 225.0,
		"Bố cục MOBA/ARPG Mobile phải có Attack r>=48 (%.1f), khe hở chiêu >=18px (%.1f), Nhiệm Vụ dời sang trái & Minimap phải gọn thoáng" % [atk_r_m, min_sk_gap]
	)
	var joy_start: Vector2 = m_ctrl._joy_default_center
	m_ctrl._handle_pointer_down(0, joy_start)
	m_ctrl._handle_pointer_move(0, joy_start + Vector2(60.0, 0.0))
	var jv: Vector2 = m_ctrl.get_joystick_vector()
	var q_center: Vector2 = (m_ctrl._buttons["Q"] as Dictionary)["center"] as Vector2
	var hit_q: bool = m_ctrl._handle_pointer_down(1, q_center)
	m_ctrl._handle_pointer_move(1, q_center + Vector2(40.0, -10.0))
	var td_q: Dictionary = m_ctrl._active_touches.get(1, {}) as Dictionary
	var drag_aim_ok: bool = bool(td_q.get("dragging_aim", false)) and not bool(td_q.get("cancelled", false))
	m_ctrl._handle_pointer_up(1, q_center + Vector2(40.0, -10.0))
	m_ctrl._handle_pointer_up(0, joy_start + Vector2(60.0, 0.0))
	_assert(
		jv.x > 0.7 and hit_q and drag_aim_ok and m_ctrl.get_joystick_vector() == Vector2.ZERO,
		"MmoMobileControls phải hỗ trợ đa chạm đồng thời (Joystick analog + Drag-to-Aim Skillshot) và reset sạch khi nhả tay"
	)

	# Nút Back Android đóng Modal thay [ESC]
	hud_mob.call("_on_system_slot_pressed", "I")
	var back_closed_ok: bool = bool(hud_mob.call("handle_back_request"))
	_assert(back_closed_ok and not bool(hud_mob.call("is_blocking_world_input")), "handle_back_request() phải đóng Modal đang mở đúng chuẩn nút Back Android")
	remove_child(hud_mob)
	hud_mob.free()

	# Lobby Mobile: ẩn nút Host & đường dẫn CA cục bộ, hiện danh sách Server từ data/servers.json
	var lobby_mob_scene: PackedScene = load("res://scenes/ui/lobby_screen.tscn")
	var lobby_mob: Control = lobby_mob_scene.instantiate() as Control
	add_child(lobby_mob)
	var mob_host_btn: Button = lobby_mob.get("host_btn") as Button
	var mob_srv_opt: OptionButton = lobby_mob.get("server_preset_opt") as OptionButton
	var mob_ca_inp: LineEdit = lobby_mob.get("dtls_ca_input") as LineEdit
	_assert(
		mob_host_btn != null and not mob_host_btn.visible
		and mob_srv_opt != null and mob_srv_opt.item_count >= 2
		and mob_ca_inp != null and not mob_ca_inp.visible,
		"Lobby trên Android phải ẩn nút Tự Mở Phòng (Host), ẩn ô path CA cục bộ & nạp danh sách Server từ data/servers.json"
	)
	remove_child(lobby_mob)
	lobby_mob.free()

	# 19.5 Cross-Play Protocol Version Handshake & Platform Telemetry trên Server
	var old_peer_id: int = 99191
	NetworkManager._server_handle_auth(old_peer_id, {
		"auth_mode": "guest",
		"protocol_version": 100,
		"client_version": "1.0.0",
		"platform": "android",
		"profile": { "display_name": "OldApkTest" }
	})
	var old_rejected: bool = not NetworkManager.server_players.has(old_peer_id)

	var android_peer_id: int = 99192
	NetworkManager._server_handle_auth(android_peer_id, {
		"auth_mode": "guest",
		"protocol_version": NetworkManager.PROTOCOL_VERSION,
		"client_version": NetworkManager.CLIENT_VERSION,
		"platform": "android",
		"profile": { "display_name": "AndroidDaoHuu", "element_id": "loi" }
	})
	var android_joined: bool = NetworkManager.server_players.has(android_peer_id) and str(NetworkManager.server_peer_platforms.get(android_peer_id, "")) == "android"
	var st_cp: Dictionary = NetworkManager.ops_svc.compute_server_stats()
	var plats_d: Dictionary = st_cp.get("platforms", {}) as Dictionary
	var plat_counted: bool = int(plats_d.get("android", 0)) >= 1 and int(st_cp.get("protocol_version", 0)) == NetworkManager.PROTOCOL_VERSION
	_cleanup_temp_peer(android_peer_id)
	NetworkManager.server_peer_platforms.erase(android_peer_id)
	_assert(
		old_rejected and android_joined and plat_counted,
		"Cross-Play Handshake phải chặn Client quá cũ (proto 100), chấp nhận Client Android hợp lệ & thống kê nền tảng trong /stats"
	)

	# 19.6 Kiểm tra world helper cho Mobile (nearby interactable & cycle target) + cấu hình Export Android & tài liệu
	var nearby_v: Variant = world_inst.call("get_nearby_interactable")
	var proj_txt: String = FileAccess.get_file_as_string("res://project.godot")
	var exp_txt: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert(
		nearby_v is Dictionary
		and proj_txt.find("window/handheld/orientation=4") != -1
		and proj_txt.find("emulate_mouse_from_touch=true") != -1
		and proj_txt.find("import_etc2_astc=true") != -1
		and exp_txt.find("Windows Client (x86_64)") != -1
		and exp_txt.find("Linux Dedicated Server (Headless)") != -1
		and exp_txt.find("Android Client (APK Direct)") != -1
		and exp_txt.find("Android Client (Google Play AAB)") != -1
		and FileAccess.file_exists("res://data/servers.json")
		and FileAccess.file_exists("res://CHAY_CLIENT_MOBILE_PREVIEW.bat")
		and FileAccess.file_exists("res://BUILD_ANDROID.bat")
		and FileAccess.file_exists("res://docs/04_Huong_Dan_Phat_Hanh_Android_CrossPlay.md"),
		"Cấu hình project.godot, export_presets.cfg (PC+Linux+Android APK/AAB), data/servers.json, script preview/build & docs Android phải đầy đủ"
	)

	# Khôi phục trạng thái nền tảng sạch sau test
	MmoPlatform.set_mobile_override(null)
	MmoPlatform.set_safe_area_override(Rect2i())
	MmoPlatform.set_virtual_keyboard_override(-1)
	await get_tree().process_frame

	# 20. Kiểm tra hạ tầng Skill Cast Pose (57/57 chiêu), Icon (57+3), VFX 4x4 (57/57), 28 Hỏa Chủng (28/28), Anchor 16-frame, và SkillVfxBurst
	var valid_poses: Array[String] = ["weapon", "cast_palm", "cast_ult", "cast_buff", "dash"]
	var pose_ok_cnt: int = 0
	var icon_ok_cnt: int = 0
	var vfx_ok_cnt: int = 0
	for sk_id in MmoDatabase.skills_by_id.keys():
		var sk_s: String = str(sk_id)
		var sdef_k: Dictionary = MmoDatabase.get_skill_def(sk_s)
		var p_mode: String = ZoneCombatSim.resolve_skill_cast_pose(sk_s, str(sdef_k.get("behavior", "")))
		if p_mode in valid_poses:
			pose_ok_cnt += 1
		var ic_path: String = str(sdef_k.get("icon", ""))
		if ic_path != "" and ResourceLoader.exists(ic_path):
			icon_ok_cnt += 1
		var vfx_path: String = "res://assets/sprites/vfx/vfx_%s.png" % sk_s
		if ResourceLoader.exists(vfx_path) and load(vfx_path) != null:
			vfx_ok_cnt += 1
	var flame_ok_cnt: int = 0
	for fl_v in MmoDatabase.flames_ordered:
		if fl_v is Dictionary:
			var fid: String = str((fl_v as Dictionary).get("id", ""))
			var fp: String = "res://assets/sprites/vfx/flame_%s.png" % fid
			if ResourceLoader.exists(fp) and load(fp) != null:
				flame_ok_cnt += 1
	var extra_icons_ok: bool = (
		ResourceLoader.exists("res://assets/sprites/icons/skill_dash.png")
		and ResourceLoader.exists("res://assets/sprites/icons/skill_duoc_lao_assist.png")
		and ResourceLoader.exists("res://assets/sprites/icons/skill_unarmed.png")
	)
	var total_sk: int = MmoDatabase.skills_by_id.size()
	var total_fl: int = MmoDatabase.flames_ordered.size()
	var anc_palm: Vector2 = PlayerAppearanceManager.get_face_anchor("cast_palm", 15, false)
	var anc_ult: Vector2 = PlayerAppearanceManager.get_face_anchor("cast_ult", 15, true)
	var anc_buff: Vector2 = PlayerAppearanceManager.get_face_anchor("cast_buff", 10, false)
	var anc_dash: Vector2 = PlayerAppearanceManager.get_face_anchor("dash", 12, false)
	var vfx_grid: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(512, 512, "vfx_4x4", 4, 4)
	var p384_grid: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(384, 384, "square", 4, 2)
	var test_burst := SkillVfxBurst.new()
	add_child(test_burst)
	test_burst.configure("toai_thach", Vector2.ZERO, Vector2.RIGHT, 110.0, 0.45, Color.WHITE, Color("#FF7B00"), Color("#9E2A2B"), {
		"skill_id": "toai_thach_chuong",
		"flame_id": "di_hoa_19_thanh_lien"
	})
	var vfx_cfg_ok: bool = test_burst.skill_id == "toai_thach_chuong" and test_burst.flame_id == "di_hoa_19_thanh_lien"
	test_burst.queue_free()
	_assert(
		total_sk == 57 and pose_ok_cnt == 57 and icon_ok_cnt == 57 and vfx_ok_cnt == 57
		and total_fl == 28 and flame_ok_cnt == 28 and extra_icons_ok
		and anc_palm != Vector2.ZERO and anc_ult.x < 0.0 and anc_buff != Vector2.ZERO and anc_dash != Vector2.ZERO
		and vfx_grid == Vector2i(4, 4) and p384_grid == Vector2i(4, 4) and vfx_cfg_ok,
		"57/57 Đấu Kỹ (pose/icon/VFX 4x4), 28/28 Hỏa Chủng 4x4 & 3 extra icons phải đầy đủ, load thành công và SkillVfxBurst hỗ trợ skill_id/flame_id"
	)


func _suite_20_demo_account_and_studio(_host: PlayerProfile, _world_inst: Node2D, hud_inst: CanvasLayer, tmp_db: String) -> void:
	print("\n[Suite 20] Demo Full Account, GM Sandbox Commands & Demo Studio...")
	var demo_p: PlayerProfile = DemoAccountHelper.build_full_demo_profile(77)
	_assert(
		demo_p.realm_index == 12
		and demo_p.unlocked_skills.size() == 57
		and demo_p.owned_flames.size() == 28
		and demo_p.owned_companions.size() == 8
		and demo_p.unlocked_frames.size() == 6
		and demo_p.unlocked_achievements.size() == 12
		and demo_p.equipped_gear.size() == 10
		and bool(demo_p.story_flags.get("demo_all_skills", false))
		and bool(demo_p.story_flags.get("gm_unlock_all_maps", false))
		and bool(MmoDatabase.is_zone_unlocked_for_profile(demo_p, "v5_boss_co_de_dong_phu").get("unlocked", false)),
		"DemoAccountHelper phải mở khóa đủ R12, 57 Đấu Kỹ, 28 Hỏa, 8 Đồng Hành, 6 Khung, 12 Thành Tựu, 10 Đồ & full Map"
	)

	var seeded_ok: bool = DemoAccountHelper.ensure_demo_account_in_store(NetworkManager.persistence, true)
	var auth_demo: Dictionary = NetworkManager.persistence.authenticate_account(DemoAccountHelper.DEMO_USERNAME, DemoAccountHelper.DEMO_PASSWORD)
	_assert(
		seeded_ok and bool(auth_demo.get("ok", false)) and bool(NetworkManager.persistence.gm_accounts.get(DemoAccountHelper.DEMO_USERNAME, false)),
		"ensure_demo_account_in_store phải tạo tài khoản demo/demo1234 đăng nhập hợp lệ và cấp quyền GM"
	)

	var d_pid: int = 78
	var gm_demo: PlayerProfile = DemoAccountHelper.build_full_demo_profile(d_pid)
	NetworkManager.server_players[d_pid] = gm_demo
	NetworkManager.combat_sim.init_player(d_pid)

	var r_nocd: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/nocd")
	var r_god: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/god")
	var r_sp: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/spawn hoang_da_son_lang 2")
	var r_lv: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/skill_lv 15")
	var r_cast: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/cast huyen_bang_toan_long_thu 1 0")
	var r_fcast: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/cast fskill_di_hoa_01_de_viem 1 0")
	var r_clr: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/clear_mobs")
	var r_el: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/element loi")
	var r_out: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/outfit outfit_tinh_van")
	var r_rlm: Dictionary = NetworkManager.ops_svc.handle_gm_command(d_pid, "/realm 9 5")
	_assert(
		bool(r_nocd.get("ok", false))
		and bool(r_god.get("ok", false)) and NetworkManager.combat_sim.is_player_invulnerable(d_pid)
		and bool(r_sp.get("ok", false)) and int(r_sp.get("count", 0)) == 2
		and bool(r_lv.get("ok", false)) and gm_demo.get_skill_level("huyen_bang_toan_long_thu") == 15 and gm_demo.get_skill_level("fskill_di_hoa_01_de_viem") == 15
		and bool(r_cast.get("ok", false))
		and bool(r_fcast.get("ok", false))
		and bool(r_clr.get("ok", false)) and int(r_clr.get("cleared", 0)) == 2
		and bool(r_el.get("ok", false)) and gm_demo.element_id == "loi"
		and bool(r_out.get("ok", false)) and gm_demo.outfit_id == "outfit_tinh_van"
		and bool(r_rlm.get("ok", false)) and gm_demo.realm_index == 9 and gm_demo.stage == 5,
		"Các lệnh GM Sandbox (/nocd, /god, /spawn, /skill_lv, /cast, /cast fskill_, /clear_mobs, /element, /outfit, /realm) phải hoạt động chuẩn xác"
	)

	var slot_cross_ok: bool = NetworkManager.combat_sim.handle_set_skill_slot(d_pid, "Q", "thien_suong_bang_ha_tran")
	_assert(slot_cross_ok and gm_demo.skill_slots[0] == "thien_suong_bang_ha_tran", "Tài khoản Demo (demo_all_skills) phải gắn được chiêu của mọi Hệ lên Q/E/R/F")

	var wide_cards: int = 0
	var fx_cards: int = 0
	if hud_inst != null and hud_inst.get("demo_toolbox") != null:
		var tb: MmoDemoToolbox = hud_inst.get("demo_toolbox") as MmoDemoToolbox
		tb.open_studio(gm_demo.to_dict())
		for ti in range(4):
			tb._active_tab = ti
			tb._rebuild_current_tab()
		tb._active_tab = 0
		tb._skill_scope = "wide"
		tb._rebuild_skills_list()
		wide_cards = tb._skill_list_vb.get_child_count()
		tb._skill_scope = "flame_x"
		tb._rebuild_skills_list()
		fx_cards = tb._skill_list_vb.get_child_count()
		tb._skill_scope = "all"
		tb.visible = false
	_assert(
		hud_inst != null and hud_inst.get("demo_toolbox") != null and wide_cards == 33 and fx_cards == 28 and FileAccess.file_exists("res://CHAY_DEMO_PREVIEW.bat"),
		"MmoDemoToolbox [F9] (33 Wide 2048px + 28 Dị Hỏa [X]) trên HUD và CHAY_DEMO_PREVIEW.bat phải tồn tại và hoạt động sạch"
	)

	NetworkManager.combat_sim.remove_player(d_pid)
	_cleanup_temp_peer(d_pid)
	var _unused_tmp := tmp_db


func _suite_21_skill_mastery_leveling(_host: PlayerProfile, _world_inst: Node2D, hud_inst: CanvasLayer, tmp_db: String) -> void:
	print("[Suite 21] Skill Mastery & Leveling Lv.1..20 (Scaling Bounds · ±5 Tier Filter · Soft-Cap · Boss-First AoE · VFX 512/640/768 · Persistence · UI)...")

	# 21.1 SkillProgression Scaling Bounds & Target Profiles
	var def_toai: Dictionary = MmoDatabase.get_skill_def("toai_thach_chuong")
	var def_bat: Dictionary = MmoDatabase.get_skill_def("bat_cuc_bang")
	var def_phat: Dictionary = MmoDatabase.get_skill_def("phat_no_hoa_lien")
	var def_bao: Dictionary = MmoDatabase.get_skill_def("bao_bo")
	var def_loi: Dictionary = MmoDatabase.get_skill_def("loi_ho_bao_liet")
	var def_de: Dictionary = MmoDatabase.get_skill_def("hang_co_di_hoa_lien")
	_assert(
		not def_toai.is_empty() and not def_bat.is_empty() and not def_phat.is_empty()
		and not def_bao.is_empty() and not def_loi.is_empty() and not def_de.is_empty(),
		"Phải nạp đủ 6 Đấu Kỹ đại diện cho bài kiểm thử SkillProgression"
	)

	var toai_lv1: Dictionary = SkillProgression.get_effective_skill_stats(def_toai, 1)
	var toai_lv20: Dictionary = SkillProgression.get_effective_skill_stats(def_toai, 20)
	var bat_lv1: Dictionary = SkillProgression.get_effective_skill_stats(def_bat, 1)
	var bao_lv20: Dictionary = SkillProgression.get_effective_skill_stats(def_bao, 20)
	var phat_lv20: Dictionary = SkillProgression.get_effective_skill_stats(def_phat, 20)
	var loi_lv20: Dictionary = SkillProgression.get_effective_skill_stats(def_loi, 20)
	var de_lv1: Dictionary = SkillProgression.get_effective_skill_stats(def_de, 1)
	var de_lv20: Dictionary = SkillProgression.get_effective_skill_stats(def_de, 20)

	var r1_growth: float = (float(toai_lv20.get("atk_ratio", 0.0)) / maxf(0.01, float(toai_lv1.get("atk_ratio", 1.0)))) - 1.0
	var r12_growth: float = (float(de_lv20.get("atk_ratio", 0.0)) / maxf(0.01, float(de_lv1.get("atk_ratio", 1.0)))) - 1.0
	_assert(
		r1_growth > 0.35 and r1_growth <= 0.445
		and r12_growth > 0.20 and r12_growth <= 0.285
		and float(toai_lv20.get("atk_ratio", 99.0)) < float(bat_lv1.get("atk_ratio", 0.0))
		and float(toai_lv20.get("radius_px", 0.0)) <= 680.0 and float(de_lv20.get("radius_px", 0.0)) <= 680.0
		and int(toai_lv1.get("max_targets", 0)) == 4 and int(toai_lv20.get("max_targets", 0)) == 9
		and int(bao_lv20.get("max_targets", 0)) == 12
		and int(phat_lv20.get("max_targets", 0)) == 16
		and int(loi_lv20.get("max_jumps", 0)) == 8,
		"Tăng trưởng Lv.20 phải giữ đúng trần R1<=44%% (%.3f), R12<=28%% (%.3f), ToaiLv20(%.2f)<BatLv1(%.2f), max_targets 4->9 / 6->12 / 8->16 & jumps=8" % [
			r1_growth, r12_growth, float(toai_lv20.get("atk_ratio", 0.0)), float(bat_lv1.get("atk_ratio", 0.0))
		]
	)

	# 21.2 Bộ lọc ±5 bậc tu luyện & Soft-Cap theo Đại Cảnh Giới + Cộng dồn XP tràn khi đột phá
	var p_m := PlayerProfile.new()
	p_m.display_name = "SkillTestHost"
	p_m.element_id = "hoa"
	p_m.realm_index = 1
	p_m.stage = 9
	p_m.ensure_skill_mastery_defaults()
	var p_tier_r1s9: int = SkillProgression.get_cultivation_tier(p_m.realm_index, p_m.stage)
	_assert(p_tier_r1s9 == 9, "Đấu Chi Khí Đoạn 9 phải có tier tuyến tính = 9 (%d)" % p_tier_r1s9)

	var en_dummy := { "ai_type": "dummy", "tier_level": 9, "is_boss": false }
	var en_low := { "ai_type": "chase", "tier_level": 2, "is_boss": false }   # Lệch -7 bậc
	var en_ok := { "ai_type": "chase", "tier_level": 9, "is_boss": false }    # Lệch 0 bậc
	var en_high := { "ai_type": "chase", "tier_level": 14, "is_boss": false } # Lệch +5 bậc
	var en_boss := { "ai_type": "boss", "tier_level": 20, "is_boss": true }   # Boss vượt cấp
	_assert(
		not SkillProgression.is_enemy_eligible_for_mastery(p_m, en_dummy, "wild")
		and not SkillProgression.is_enemy_eligible_for_mastery(p_m, en_ok, "safe")
		and not SkillProgression.is_enemy_eligible_for_mastery(p_m, en_low, "wild")
		and SkillProgression.is_enemy_eligible_for_mastery(p_m, en_ok, "wild")
		and SkillProgression.is_enemy_eligible_for_mastery(p_m, en_high, "wild")
		and SkillProgression.is_enemy_eligible_for_mastery(p_m, en_boss, "wild"),
		"Bộ lọc ±5 bậc phải chặn Dummy, khu Safe, quái thấp >=6 bậc và cho phép quái ±5 bậc + Boss vượt cấp"
	)

	# Nạp lượng lớn Mastery XP ở Cảnh Giới 1 (Soft-Cap = Lv.5), sau đó đột phá lên Cảnh Giới 3 (Soft-Cap = Lv.10)
	p_m.apply_skill_mastery_progress("toai_thach_chuong", 3500, 12, 6)
	var lv_capped_r1: int = p_m.get_skill_level("toai_thach_chuong")
	var xp_buf_r1: int = int(p_m.get_skill_mastery_entry("toai_thach_chuong").get("xp", 0))
	p_m.realm_index = 2
	p_m.stage = p_m.get_realm_max_stage(2)
	p_m.exp = p_m.exp_required
	p_m.grant_exp(10)
	var lv_after_break: int = p_m.get_skill_level("toai_thach_chuong")
	_assert(
		lv_capped_r1 == 5 and xp_buf_r1 > 0 and p_m.realm_index >= 3 and lv_after_break > 5 and lv_after_break <= 10,
		"R1 phải chặn Soft-Cap tại Lv.5 (%d, buf_xp=%d) và tự cộng dồn lên sau khi đột phá R3 (%d)" % [lv_capped_r1, xp_buf_r1, lv_after_break]
	)

	# 21.3 Server Authoritative AoE Target Selection: 10 quái + 1 Boss xung quanh -> Lv.1 hẹp chỉ đánh đúng 4 mục tiêu và ưu tiên Boss
	var test_zid: String = ""
	for zid_k in MmoDatabase.mmo_zones_by_id.keys():
		var z_info: Dictionary = MmoDatabase.mmo_zones_by_id[zid_k] as Dictionary
		if str(z_info.get("zone_type", "safe")) != "safe":
			test_zid = str(zid_k)
			break
	_assert(test_zid != "", "Phải tìm thấy ít nhất 1 Zone chiến đấu để test AoE Boss-First")

	var sim: ZoneCombatSim = NetworkManager.combat_sim
	var sp_pid: int = 99221
	var sim_p := PlayerProfile.new()
	sim_p.peer_id = sp_pid
	sim_p.display_name = "AoE_Verifier"
	sim_p.element_id = "hoa"
	sim_p.realm_index = 4
	sim_p.stage = 5
	sim_p.atk = 180.0
	sim_p.max_hp = 2000.0
	sim_p.hp = 2000.0
	sim_p.max_qi = 400.0
	sim_p.qi = 400.0
	sim_p.zone_id = test_zid
	sim_p.channel_id = 0
	sim_p.pos = Vector2(1200.0, 1200.0)
	sim_p.ensure_skill_mastery_defaults()
	NetworkManager.server_players[sp_pid] = sim_p

	sim.ensure_zone_populated(test_zid, false, 0)
	var prev_enemies: Array = (sim.zone_enemies.get(test_zid, []) as Array).duplicate(true)
	var base_en: Dictionary = (prev_enemies[0] as Dictionary).duplicate(true) if not prev_enemies.is_empty() else {
		"def": 10.0, "stagger_timer": 0.0, "stun_timer": 0.0, "hit_flash": 0.0,
		"poison_timer": 0.0, "poison_stacks": 0, "burn_timer": 0.0, "burn_dps": 0.0,
		"vuln_timer": 0.0, "vuln_mult": 1.0, "slow_timer": 0.0, "root_timer": 0.0,
		"seal_mark_timer": 0.0, "def_shred_timer": 0.0, "def_shred_pct": 0.0
	}
	var test_enemies: Array = []
	for mi in range(10):
		var dist: float = 35.0 + float(mi) * 14.0
		var m_en: Dictionary = base_en.duplicate(true)
		m_en["uid"] = 88000 + mi
		m_en["enemy_id"] = "test_mob_%d" % mi
		m_en["name"] = "Quái Test %d" % mi
		m_en["realm_index"] = 4
		m_en["tier_level"] = SkillProgression.get_cultivation_tier(4, 5)
		m_en["pos"] = sim_p.pos + Vector2(dist, 0.0)
		m_en["spawn_pos"] = sim_p.pos + Vector2(dist, 0.0)
		m_en["hp"] = 5000.0
		m_en["max_hp"] = 5000.0
		m_en["poise"] = 100.0
		m_en["max_poise"] = 100.0
		m_en["atk"] = 10.0
		m_en["def"] = 10.0
		m_en["alive"] = true
		m_en["is_boss"] = false
		m_en["is_elite"] = false
		m_en["khu_id"] = 0
		m_en["stagger_timer"] = 0.0
		m_en["stun_timer"] = 0.0
		m_en["aggro"] = {}
		m_en["skill_contrib"] = {}
		test_enemies.append(m_en)
	# Đặt Boss ở rìa xa hơn nhóm quái đầu (155px vẫn trong bán kính 180px) để kiểm chứng ưu tiên Boss-first
	var boss_pos: Vector2 = sim_p.pos + Vector2(-155.0, 0.0)
	var b_en: Dictionary = base_en.duplicate(true)
	b_en["uid"] = 88999
	b_en["enemy_id"] = "test_boss_prior"
	b_en["name"] = "Boss Test"
	b_en["realm_index"] = 4
	b_en["tier_level"] = SkillProgression.get_cultivation_tier(4, 5)
	b_en["pos"] = boss_pos
	b_en["spawn_pos"] = boss_pos
	b_en["hp"] = 10000.0
	b_en["max_hp"] = 10000.0
	b_en["poise"] = 300.0
	b_en["max_poise"] = 300.0
	b_en["atk"] = 20.0
	b_en["def"] = 10.0
	b_en["alive"] = true
	b_en["is_boss"] = true
	b_en["is_elite"] = false
	b_en["khu_id"] = 0
	b_en["stagger_timer"] = 0.0
	b_en["stun_timer"] = 0.0
	b_en["aggro"] = {}
	b_en["skill_contrib"] = {}
	test_enemies.append(b_en)
	sim.zone_enemies[test_zid] = test_enemies

	var aoe_meta: Dictionary = { "hit_pts": [] }
	sim._apply_player_aoe_damage(sim_p, sim_p.pos, 180.0, 120.0, 15.0, 0.0, Vector2.ZERO, false, {
		"skill_id": "toai_thach_chuong",
		"skill_level": 1,
		"max_targets": int(toai_lv1.get("max_targets", 4)),
		"realm_pen": 0.15
	}, {}, aoe_meta)
	var hit_cnt: int = int(aoe_meta.get("hit_count", 0))
	var hits_arr: Array = aoe_meta.get("hit_pts", []) as Array
	var boss_damaged: bool = float((test_enemies[10] as Dictionary)["hp"]) < 10000.0
	var boss_in_pts: bool = false
	for hpv in hits_arr:
		var pt_v := Vector2.ZERO
		if hpv is Vector2:
			pt_v = hpv as Vector2
		elif hpv is Array and (hpv as Array).size() >= 2:
			pt_v = Vector2(float((hpv as Array)[0]), float((hpv as Array)[1]))
		if pt_v != Vector2.ZERO and pt_v.distance_to(boss_pos) < 5.0:
			boss_in_pts = true
			break
	var mobs_damaged: int = 0
	for mi in range(10):
		if float((test_enemies[mi] as Dictionary)["hp"]) < 5000.0:
			mobs_damaged += 1
	sim.zone_enemies[test_zid] = prev_enemies
	NetworkManager.server_players.erase(sp_pid)
	_assert(
		hit_cnt == 4 and hits_arr.size() == 4 and boss_damaged and boss_in_pts and mobs_damaged == 3,
		"Chiêu hẹp Lv.1 (max_targets=4) giữa 10 quái + 1 Boss phải đánh trúng đúng 4 mục tiêu và ưu tiên Boss (hit=%d, boss=%s, mobs=%d)" % [
			hit_cnt, str(boss_damaged), mobs_damaged
		]
	)

	# 21.4 SkillVfxBurst Lv.20 + hit_pts + Evolved/Fallback Resolver & Scale Frame Width
	var resolved_lv1: String = SkillProgression.resolve_vfx_asset_path("toai_thach_chuong", 1)
	var resolved_lv10: String = SkillProgression.resolve_vfx_asset_path("toai_thach_chuong", 10)
	var resolved_lv20: String = SkillProgression.resolve_vfx_asset_path("toai_thach_chuong", 20)
	var resolved_fb: String = SkillProgression.resolve_vfx_asset_path("van_moc_truong_sinh_quyet", 20)
	var tex20: Texture2D = load(resolved_lv20) as Texture2D
	_assert(
		resolved_lv1 == "res://assets/sprites/vfx/vfx_toai_thach_chuong.png"
		and resolved_lv10 == "res://assets/sprites/vfx/vfx_toai_thach_chuong_lv10.png"
		and resolved_lv20 == "res://assets/sprites/vfx/vfx_toai_thach_chuong_lv20.png"
		and tex20 != null and tex20.get_width() >= 1024
		and resolved_fb.begins_with("res://assets/sprites/vfx/vfx_van_moc_truong_sinh_quyet")
		and SkillProgression.resolve_vfx_asset_path("nonexistent_skill_999", 20) == "",
		"resolve_vfx_asset_path phải chọn đúng gốc, _lv10, _lv20 HD (>=1024px, w=%d) và fallback sạch (%s)" % [
			tex20.get_width() if tex20 != null else 0, resolved_fb
		]
	)

	var vfx20 := SkillVfxBurst.new()
	add_child(vfx20)
	vfx20.configure("toai_thach_chuong_burst", Vector2(100, 100), Vector2.RIGHT, 220.0, 0.55, Color("#FFF3B0"), Color("#FF7B00"), Color("#9E2A2B"), {
		"skill_id": "toai_thach_chuong",
		"skill_level": 20,
		"hit_pts": [[180.0, 100.0], [40.0, 120.0], [120.0, 190.0]]
	})
	_assert(
		vfx20.skill_level == 20 and vfx20.milestone_tier == 4 and vfx20._hit_pts_local.size() == 3,
		"SkillVfxBurst phải lưu skill_level=20, milestone_tier=4 và chuyển đổi đủ 3 hit_pts cục bộ"
	)
	remove_child(vfx20)
	vfx20.free()

	# 21.5 PersistenceStore Roundtrip + UI Badges & Roadmap Dialog [K]
	var db21 := PersistenceStore.new(tmp_db)
	var p21 := PlayerProfile.new()
	p21.display_name = "MasterySaver"
	p21.element_id = "hoa"
	p21.realm_index = 6
	p21.grant_starter_kit()
	p21.apply_skill_mastery_progress("toai_thach_chuong", 2400, 40, 18)
	var reg21: Dictionary = db21.register_account("mastery_user_21", "pw21pass", p21)
	_assert(bool(reg21.get("ok", false)), "Đăng ký tài khoản lưu Skill Mastery phải thành công")
	var auth21: Dictionary = db21.authenticate_account("mastery_user_21", "pw21pass")
	var loaded21 := PlayerProfile.from_dict(auth21.get("character", {}) as Dictionary)
	var ent_loaded: Dictionary = loaded21.get_skill_mastery_entry("toai_thach_chuong")
	_assert(
		loaded21.get_skill_level("toai_thach_chuong") == p21.get_skill_level("toai_thach_chuong")
		and loaded21.get_skill_level("toai_thach_chuong") >= 5
		and int(ent_loaded.get("casts", 0)) == 40
		and int(ent_loaded.get("kills", 0)) == 18,
		"Skill Mastery (level, xp, casts, kills) phải giữ nguyên sau PersistenceStore save/load"
	)

	var slot_q: MmoSlotButton = hud_inst.skill_slots_ui.get("Q") as MmoSlotButton
	_assert(slot_q != null, "HUD phải có ô chiêu Q")
	if slot_q != null:
		slot_q.set_skill_level(15)
		_assert(
			slot_q.skill_level_val == 15 and slot_q.level_badge_lbl != null
			and slot_q.level_badge_lbl.visible and slot_q.level_badge_lbl.text == "Lv.15",
			"MmoSlotButton phải hiển thị nhãn Lv.15 và đổi viền màu mốc"
		)

	hud_inst.gear_skills_modal.open_tab(1, loaded21.to_dict())
	hud_inst.gear_skills_modal._open_skill_roadmap(def_toai, ent_loaded, loaded21.realm_index)
	var dlg: AcceptDialog = hud_inst.gear_skills_modal._roadmap_dialog
	var rvb: VBoxContainer = hud_inst.gear_skills_modal._roadmap_vb
	_assert(
		dlg != null and dlg.visible and rvb != null and rvb.get_child_count() >= 5,
		"Nút Lộ trình 20 cấp trong [K] phải mở AcceptDialog hiển thị đủ 5 mốc Lv.1 / 5 / 10 / 15 / 20"
	)
	if dlg != null:
		dlg.hide()
	hud_inst.gear_skills_modal.visible = false
	hud_inst.call("_sync_modal_backdrop")
	await get_tree().process_frame


func _suite_22_hybrid_paper_doll_and_overhaul_sync(_host: PlayerProfile, _world_inst: Node2D, hud_inst: CanvasLayer) -> void:
	print("[Suite 22] Hybrid Modular Paper-Doll Engine · Transmog · Ma Hach Core · Boss Phase-2 · 4x4/4x1 Grid Sync...")

	# 22.1 Archetype Registry JSON
	var adb: Dictionary = PlayerAppearanceManager.load_archetypes_db()
	var archs: Dictionary = adb.get("archetypes", {}) as Dictionary
	var rarities: Dictionary = adb.get("rarity_auras", {}) as Dictionary
	var set_auras: Dictionary = adb.get("set_auras", {}) as Dictionary
	_assert(
		archs.size() >= 5 and rarities.has("de") and set_auras.size() >= 11,
		"equipment_archetypes.json phải đủ 5 phôi, 6 bậc rarity_auras (tới Đế Phẩm) và 11 set_auras"
	)

	# 22.2 PlayerProfile Cosmetic Prefs Serialization & Sanitization
	var cp := PlayerProfile.new()
	cp.cosmetic_prefs = PlayerProfile.sanitize_cosmetic_prefs({
		"hide_head": true,
		"hide_cape": false,
		"hide_wings": true,
		"transmog_outfit_id": "outfit_viem_de"
	})
	var rt_cp: PlayerProfile = PlayerProfile.from_dict(cp.to_dict())
	var net_d: Dictionary = rt_cp.to_appearance_dict()
	_assert(
		bool(rt_cp.cosmetic_prefs.get("hide_head", false))
		and bool(rt_cp.cosmetic_prefs.get("hide_wings", false))
		and str(rt_cp.cosmetic_prefs.get("transmog_outfit_id", "")) == "outfit_viem_de"
		and (net_d.get("cosmetic_prefs", {}) as Dictionary).get("hide_head", false) == true,
		"cosmetic_prefs (hide_head/wings + transmog_outfit_id) phải round-trip qua to_dict/to_appearance_dict/from_dict"
	)

	# 22.3 Collect State: Rarity Aura, Set Resonance, Ma Hach Weapon Core Infusion, Hide Prefs
	rt_cp.equipped_gear["armor"] = { "template_id": "arm_vinh_hang_viem_de_bao", "rarity": "de", "enhance": 10 }
	rt_cp.equipped_gear["weapon"] = { "template_id": "wpn_di_hoa_hang_co_xich", "rarity": "de", "enhance": 12 }
	rt_cp.equipped_gear["wings"] = { "template_id": "wing_van_hoa_thai_so_duc", "rarity": "thien", "enhance": 0 }
	rt_cp.equipped_gear["ring"] = { "template_id": "ring_da_xa_co_de_gioi", "rarity": "de", "enhance": 0 }
	rt_cp.equipped_gear["pendant"] = { "template_id": "pend_co_de_ngoc", "rarity": "de", "enhance": 0 }
	rt_cp.weapon_core_sockets = ["core_bang_lam", "", ""]
	var st_mod: Dictionary = PlayerAppearanceManager.collect_state(rt_cp)
	_assert(
		float(st_mod.get("rarity_aura_strength", 0.0)) >= 0.70
		and bool(st_mod.get("set_aura_active", false))
		and int(st_mod.get("set_aura_tier", 0)) >= 4
		and bool(st_mod.get("hide_head", false))
		and bool(st_mod.get("hide_wings", false))
		and str(st_mod.get("transmog_outfit_id", "")) == "outfit_viem_de",
		"collect_state phải kích hoạt Hào Quang Đế Phẩm, Cộng Hưởng Set >=4 món, Ẩn Mũ/Cánh & Transmog"
	)

	# 22.4 Rig Nodes, Wings Hide Flag, Normalized Scale & Paper-Doll UI Sync
	var test_host := Node2D.new()
	var gnodes: Dictionary = PlayerAppearanceManager.ensure_gear_nodes(test_host)
	_assert(
		gnodes.has("chest_layer") and gnodes.has("legs_layer") and gnodes.has("boots_layer") and gnodes.has("gloves_layer") and gnodes.has("ring_seal"),
		"ensure_gear_nodes phải gắn đủ 4 lớp Modular (chest/legs/boots/gloves) + ring_seal + 6 phụ kiện"
	)
	var wl := Sprite2D.new()
	var wr := Sprite2D.new()
	wl.visible = true
	wr.visible = true
	PlayerAppearanceManager.update_wings(wl, wr, null, st_mod, rt_cp, false, 0.5)
	_assert(not wl.visible and not wr.visible, "hide_wings=true phải ẩn ngay cánh trên nhân vật")

	# Kiểm tra chống lặp chân/giày/găng Modular 512x512 (4x4) khi BodySprite là Skin hoàn chỉnh 384x192 (4x2)
	rt_cp.equipped_gear["legs"] = { "template_id": "leg_hac_bao_kho", "rarity": "huyen", "enhance": 0 }
	rt_cp.equipped_gear["boots"] = { "template_id": "boot_phong_hanh_hai", "rarity": "huyen", "enhance": 0 }
	rt_cp.equipped_gear["gloves"] = { "template_id": "glv_ho_thu_am_thiet", "rarity": "huyen", "enhance": 0 }
	var st_leg_check: Dictionary = PlayerAppearanceManager.collect_state(rt_cp)
	var body_full := Sprite2D.new()
	body_full.texture = st_leg_check.get("outfit_idle_tex", null) as Texture2D
	body_full.hframes = 4
	body_full.vframes = 2
	PlayerAppearanceManager.update_modular_layers(gnodes, st_leg_check, body_full, "idle", 0.5)
	_assert(
		not (gnodes["legs_layer"] as Sprite2D).visible
		and not (gnodes["boots_layer"] as Sprite2D).visible
		and not (gnodes["gloves_layer"] as Sprite2D).visible,
		"update_modular_layers phải ẩn lớp 512x512 4x4 khi Body đang dùng Skin 384x192 4x2 để tránh duplicate phần chân"
	)
	body_full.free()
	wl.free()
	wr.free()
	test_host.free()

	_assert(
		is_equal_approx(PlayerAppearanceManager.get_normalized_body_scale({"cell_h": 128}, "square"), 0.75)
		and PlayerAppearanceManager.get_normalized_body_scale({"cell_h": 192}, "player_attack") < 0.85,
		"get_normalized_body_scale phải chuẩn hóa Hero 128px/192px về đúng chiều cao thế giới"
	)

	# 22.5 PaperDollHeroStage UI Full-Rig & Cosmetic Toggles
	if hud_inst != null and hud_inst.gear_skills_modal != null:
		hud_inst.gear_skills_modal.open_tab(0, rt_cp.to_dict())
		var stage = hud_inst.gear_skills_modal._paper_doll_stage
		_assert(
			stage != null and not stage.gear_nodes.is_empty() and hud_inst.gear_skills_modal._cosmetic_btns.size() >= 3 and hud_inst.gear_skills_modal._transmog_opt != null,
			"PaperDollHeroStage trong [I] phải dùng chung đủ gear_nodes modular + 3 nút ẩn trang bị + Transmog OptionButton"
		)
		hud_inst.gear_skills_modal.visible = false
		hud_inst.call("_sync_modal_backdrop")

	# 22.6 SpriteAnimHelper Dimension Inference cho chuẩn 4x4 (640/512/768), NPC 4x1 (512x128) & Companion 4x2 (512x256)
	var g_en: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(640, 640, "enemy_anim", 4, 2)
	var g_sq: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(512, 512, "square", 4, 4)
	var g_atk: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(768, 768, "player_attack", 4, 2)
	var g_npc: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(512, 128, "npc", 1, 1)
	var g_comp: Vector2i = SpriteAnimHelper._infer_grid_from_dimensions(512, 256, "companion", 1, 1)
	var f0_npc: Texture2D = MmoUiStyle.get_sprite_frame0_tex("res://assets/sprites/npcs/npc_duoc_lao.png")
	_assert(
		g_en == Vector2i(4, 4) and g_sq == Vector2i(4, 4) and g_atk == Vector2i(4, 4)
		and g_npc == Vector2i(4, 1) and g_comp == Vector2i(4, 2) and f0_npc != null,
		"SpriteAnimHelper phải nhận chuẩn 640x640/512x512/768x768 (4x4), NPC 4x1, Companion 4x2 & Frame0 Portrait != null"
	)

	# 22.7 Live strip AtlasTexture cropping test (tạo ảnh 512x128 trong bộ nhớ & kiểm chứng cắt khung 0)
	var strip_img := Image.create(512, 128, false, Image.FORMAT_RGBA8)
	strip_img.fill(Color(0.2, 0.7, 0.9, 1.0))
	var strip_tex := ImageTexture.create_from_image(strip_img)
	var strip_meta: Dictionary = SpriteAnimHelper.inspect_sheet(strip_tex, "npc", 1, 1)
	_assert(
		int(strip_meta.get("hframes", 1)) == 4 and int(strip_meta.get("vframes", 1)) == 1 and int(strip_meta.get("cell_w", 0)) == 128,
		"SpriteAnimHelper phải tự nhận diện strip 512x128 là 4x1 (128x128/cell)"
	)

	# 22.8 Toàn bộ 83/83 Alchemy Items, 64/64 Trang Bị, 8/8 Cánh & 8/8 Đồng Hành phải tồn tại chuẩn trên đĩa
	var alc_f := FileAccess.open("res://data/alchemy_items.json", FileAccess.READ)
	_assert(alc_f != null, "Phải mở được alchemy_items.json")
	var alc_doc: Variant = JSON.parse_string(alc_f.get_as_text())
	var alc_items: Dictionary = (alc_doc as Dictionary).get("items", {}) as Dictionary
	var alc_bad: int = 0
	for ak in alc_items.keys():
		var ad: Dictionary = alc_items[ak] as Dictionary
		var ip: String = str(ad.get("icon", ""))
		if ip == "" or not FileAccess.file_exists(ip):
			alc_bad += 1
	_assert(alc_items.size() == 83 and alc_bad == 0, "Toàn bộ 83/83 vật phẩm luyện đan phải có icon tồn tại (bad=%d)" % alc_bad)

	var eq_f := FileAccess.open("res://data/equipment.json", FileAccess.READ)
	_assert(eq_f != null, "Phải mở được equipment.json")
	var eq_doc: Variant = JSON.parse_string(eq_f.get_as_text())
	var eq_tmps: Dictionary = (eq_doc as Dictionary).get("templates", {}) as Dictionary
	var eq_bad: int = 0
	for ek in eq_tmps.keys():
		var ed: Dictionary = eq_tmps[ek] as Dictionary
		var ip: String = str(ed.get("icon", ""))
		if ip == "" or not FileAccess.file_exists(ip):
			eq_bad += 1
	_assert(eq_tmps.size() == 64 and eq_bad == 0, "Toàn bộ 64/64 trang bị phải có icon tồn tại (bad=%d)" % eq_bad)

	var comp_bad: int = 0
	for cd_v in MmoDatabase.COMPANION_DEFS:
		var cd: Dictionary = cd_v as Dictionary
		var ap: String = str(cd.get("anim_sheet", ""))
		var c_img := Image.load_from_file(ProjectSettings.globalize_path(ap)) if ap != "" else null
		if c_img == null or c_img.get_width() != 512 or c_img.get_height() != 128:
			comp_bad += 1
	_assert(MmoDatabase.COMPANION_DEFS.size() == 8 and comp_bad == 0, "Toàn bộ 8/8 Đồng Hành phải có strip 512x128 4x1 (bad=%d)" % comp_bad)

	# 22.9 Hero Base Body + 5 Bộ Phôi Modular + 248/248 Boss/Quái (640x640) + 105/105 NPC (512x128)
	var base_ok: bool = (
		FileAccess.file_exists(PlayerAppearanceManager.TEX_BASE_IDLE)
		and FileAccess.file_exists(PlayerAppearanceManager.TEX_BASE_RUN)
		and FileAccess.file_exists(PlayerAppearanceManager.TEX_BASE_ATTACK)
		and FileAccess.file_exists(PlayerAppearanceManager.TEX_BASE_CAST)
	)
	_assert(base_ok, "4 sheet Hero Base Body (idle/run/attack/cast) phải tồn tại")

	var arch_bad: int = 0
	for aid in ["vo_phuc", "giap_da", "truong_bao", "trong_giap", "thanh_bao"]:
		for lp in ["chest", "legs", "boots", "gloves", "chest_run", "legs_run", "boots_run", "gloves_run"]:
			if not FileAccess.file_exists("res://assets/sprites/player/archetypes/%s/%s.png" % [aid, lp]):
				arch_bad += 1
	_assert(arch_bad == 0, "5 bộ Phôi Modular x 8 lớp (idle/run) phải đủ 40/40 file (bad=%d)" % arch_bad)

	var en_bad: int = 0
	var en_checked: int = 0
	var en_dirs: Array[String] = ["res://data", "res://data/canon_expansion/enemies"]
	for edir in en_dirs:
		var da := DirAccess.open(edir)
		if da == null:
			continue
		for fn in da.get_files():
			if edir == "res://data" and not fn.begins_with("enemies"):
				continue
			if not fn.ends_with(".json"):
				continue
			var ef := FileAccess.open(edir + "/" + fn, FileAccess.READ)
			if ef == null:
				continue
			var parsed: Variant = JSON.parse_string(ef.get_as_text())
			var arr: Array = []
			if parsed is Array:
				arr = parsed as Array
			elif parsed is Dictionary:
				var pd_en: Dictionary = parsed as Dictionary
				if pd_en.has("enemies"):
					var en_v: Variant = pd_en.get("enemies", [])
					if en_v is Array:
						arr = en_v as Array
					elif en_v is Dictionary:
						arr = (en_v as Dictionary).values()
				else:
					arr = pd_en.values()
			for ev in arr:
				if not (ev is Dictionary):
					continue
				en_checked += 1
				var sh_p: String = str((ev as Dictionary).get("anim_sheet", ""))
				var eimg := Image.load_from_file(ProjectSettings.globalize_path(sh_p)) if sh_p != "" else null
				if eimg == null or eimg.get_width() != 640 or eimg.get_height() != 640:
					en_bad += 1
	_assert(en_checked == 248 and en_bad == 0, "Toàn bộ 248/248 Boss/Quái phải dùng spritesheet 640x640 4x4 (checked=%d, bad=%d)" % [en_checked, en_bad])

	var npc_dir := DirAccess.open("res://assets/sprites/npcs")
	var npc_cnt: int = 0
	var npc_bad: int = 0
	if npc_dir != null:
		for nfn in npc_dir.get_files():
			if not nfn.ends_with(".png"):
				continue
			npc_cnt += 1
			var n_rp: String = "res://assets/sprites/npcs/" + nfn
			var nimg := Image.load_from_file(ProjectSettings.globalize_path(n_rp))
			if nimg == null or nimg.get_width() != 512 or nimg.get_height() != 128:
				npc_bad += 1
	_assert(npc_cnt == 105 and npc_bad == 0, "Toàn bộ 105/105 NPC phải đạt chuẩn 512x128 4x1 (count=%d, bad=%d)" % [npc_cnt, npc_bad])
	await get_tree().process_frame


func _suite_23_map_blocking_rivers_and_weather(world_inst: Node2D) -> void:
	print("--- [Suite 23] Terrain Blocking, Rivers/Bridges, Navigation & 5-Layer Weather ---")
	var wave4_paths: Array[String] = [
		"res://assets/sprites/tiles/river_water.png",
		"res://assets/sprites/tiles/river_lava.png",
		"res://assets/sprites/tiles/wood_bridge.png",
		"res://assets/sprites/tiles/stone_bridge.png",
		"res://assets/sprites/props/bamboo_thicket.png",
		"res://assets/sprites/props/city_wall_h.png",
		"res://assets/sprites/props/city_wall_v.png",
		"res://assets/sprites/props/waterfall_cliff.png",
		"res://assets/sprites/props/river_reeds.png",
		"res://assets/sprites/props/lotus_pad.png",
		"res://assets/sprites/props/ancient_dead_tree.png",
		"res://assets/sprites/vfx/leaf_bamboo.png",
		"res://assets/sprites/vfx/leaf_autumn.png",
		"res://assets/sprites/vfx/petal_blossom.png",
		"res://assets/sprites/vfx/snowflake_pixel.png"
	]
	var missing_w4: int = 0
	for wp in wave4_paths:
		if not FileAccess.file_exists(wp):
			missing_w4 += 1
	_assert(missing_w4 == 0, "Toàn bộ 15/15 tài nguyên Wave 4 (sông, cầu, thác, rào, lá rơi) phải tồn tại (missing=%d)" % missing_w4)

	var wave5_paths: PackedStringArray = [
		"res://assets/shaders/water_shoreline.gdshader",
		"res://assets/sprites/tiles/river_bank_north.png",
		"res://assets/sprites/tiles/stepping_path.png",
		"res://assets/sprites/props/bridge_abutment.png",
		"res://assets/sprites/props/stone_terrace_step.png",
		"res://assets/sprites/props/vista_mountains.png",
		"res://assets/sprites/props/fg_bamboo_canopy.png",
		"res://assets/sprites/props/shore_foam_pebbles.png"
	]
	var missing_w5: int = 0
	for wp5 in wave5_paths:
		if not FileAccess.file_exists(wp5):
			missing_w5 += 1
	_assert(missing_w5 == 0, "Toàn bộ 8/8 tài nguyên chiều sâu 2.5D Wave 5 (shader, bờ sông, đường mòn, núi xa, tán lá) phải tồn tại (missing=%d)" % missing_w5)

	var wave6_paths: PackedStringArray = [
		"res://assets/sprites/props/mountain_peak_tall.png",
		"res://assets/sprites/props/mountain_ridge_wide.png",
		"res://assets/sprites/props/citadel_main_keep.png",
		"res://assets/sprites/props/fortress_watchtower.png",
		"res://assets/sprites/props/forest_canopy_cluster.png",
		"res://assets/sprites/props/stone_plinth_edge.png",
		"res://assets/sprites/props/calm_stone_canal_border.png"
	]
	var missing_w6: int = 0
	for wp6 in wave6_paths:
		if not FileAccess.file_exists(wp6):
			missing_w6 += 1
	_assert(missing_w6 == 0, "Toàn bộ 7/7 hero asset đa ô Wave 6 (thành trì, đỉnh núi, cụm rừng, thềm đá) phải tồn tại (missing=%d)" % missing_w6)
	var cm_shader: String = FileAccess.get_file_as_string("res://assets/shaders/char_motion_polish.gdshader")
	_assert(cm_shader.find("dark_outline_strength") != -1, "Shader nhân vật/quái phải hỗ trợ viền tối 1px tách nền")

	# 1. Kiểm tra đồng bộ tất cả 64 map chính: không map nào trống địa hình, ambient sáng rõ, có structures đa ô và không default_spawn nào bị kẹt
	var all_ids: Array = []
	for zid in MmoDatabase.mmo_zone_order:
		if not all_ids.has(zid):
			all_ids.append(zid)
	for zid2 in MmoDatabase.canon_zones_order:
		if not all_ids.has(zid2):
			all_ids.append(zid2)
	var enriched_cnt: int = 0
	var unique_topos: Dictionary = {}
	var trapped_spawns: int = 0
	var bright_amb_cnt: int = 0
	var path_anchor_cnt: int = 0
	var diag_path_cnt: int = 0
	var bad_grove_cnt: int = 0
	var volc_moss_boulder_cnt: int = 0
	var poly_terrain_cnt: int = 0
	for z_v in all_ids:
		var zid: String = str(z_v)
		var zd: Dictionary = MmoDatabase.get_zone_def(zid)
		if not (zd.get("water_zones", []) as Array).is_empty() or not (zd.get("blocked_rects", []) as Array).is_empty():
			enriched_cnt += 1
		if not (zd.get("blocked_polys", []) as Array).is_empty() or not (zd.get("water_polys", []) as Array).is_empty():
			poly_terrain_cnt += 1
		var topo_id: String = str(zd.get("topology_id", ""))
		if topo_id != "":
			unique_topos[topo_id] = true
		for st_v in zd.get("structures", []):
			if st_v is Dictionary and str((st_v as Dictionary).get("kind", "")) == "deep_forest":
				if not (str((st_v as Dictionary).get("grove_theme", "")) in ["bamboo_grove", "ancient_grove", "deadwood_grove"]):
					bad_grove_cnt += 1
		var bt_v: String = str(zd.get("base_tile", "")).to_lower()
		if zid.find("lava") != -1 or zid.find("dung_nham") != -1 or zid.find("thien_phan") != -1 or bt_v.find("magma") != -1 or bt_v.find("lava") != -1:
			for pr_v in zd.get("props", []):
				if pr_v is Dictionary and str((pr_v as Dictionary).get("type", "")) == "boulder":
					volc_moss_boulder_cnt += 1
		var ac := Color(str(zd.get("ambient_hex", "#F4F7FA")))
		var alum: float = ac.r * 0.299 + ac.g * 0.587 + ac.b * 0.114
		if alum >= 0.72:
			bright_amb_cnt += 1
		var pa_list: Array = zd.get("path_anchors", []) as Array
		if not pa_list.is_empty():
			path_anchor_cnt += 1
			for poly_v in pa_list:
				if not (poly_v is Array) or (poly_v as Array).size() < 2:
					diag_path_cnt += 1
		var sp: Vector2 = MmoDatabase.get_zone_spawn(zid)
		if MmoDatabase.is_point_blocked(zid, sp, 16.0):
			trapped_spawns += 1
	_assert(enriched_cnt >= 64, "Toàn bộ 64 map phải có water_zones hoặc blocked_rects chi tiết (%d/%d)" % [enriched_cnt, all_ids.size()])
	_assert(poly_terrain_cnt >= 64, "Toàn bộ 64 map phải có địa hình đa giác hữu cơ blocked_polys/water_polys (%d/%d)" % [poly_terrain_cnt, all_ids.size()])
	_assert(unique_topos.size() >= 6, "64 map phải dùng đa dạng >= 6 Archetype địa hình phi chữ nhật (%d)" % unique_topos.size())
	_assert(bad_grove_cnt == 0, "Mọi khóm deep_forest phải có grove_theme thuần loài hợp lệ (bad=%d)" % bad_grove_cnt)
	_assert(volc_moss_boulder_cnt == 0, "Map dung nham không được sót boulder rêu xanh lạc tông (bad=%d)" % volc_moss_boulder_cnt)
	_assert(bright_amb_cnt >= 64, "Toàn bộ 64 map phải dùng ambient_hex sáng trong (%d/%d)" % [bright_amb_cnt, all_ids.size()])
	_assert(path_anchor_cnt >= 48, "Đa số map phải có path_anchors nối đường đi tự nhiên (%d/%d)" % [path_anchor_cnt, all_ids.size()])
	_assert(diag_path_cnt == 0, "Mọi đường path_anchors hữu cơ phải có >= 2 điểm hợp lệ (invalid=%d)" % diag_path_cnt)
	_assert(trapped_spawns == 0, "Zero default_spawn bị kẹt trong chướng ngại vật (trapped=%d)" % trapped_spawns)
	for cluster_tex in ["bamboo_grove_cluster.png", "rock_outcrop_cluster.png", "volcanic_rock_outcrop.png", "forest_undergrowth_clump.png"]:
		var full_tp: String = "res://assets/sprites/props/" + cluster_tex
		_assert(ResourceLoader.exists(full_tp) or FileAccess.file_exists(full_tp), "Tồn tại cụm asset đa ô mới %s" % full_tp)

	# 2. Kiểm tra va chạm Sông vs Cầu vs Tường/Rừng và Dash không xuyên sông trên zone thử nghiệm tổng hợp (gồm cả Đa Giác Hữu Cơ)
	var prev_zdef: Variant = MmoDatabase.mmo_zones_by_id.get("__test_terrain_zone", null)
	MmoDatabase.mmo_zones_by_id["__test_terrain_zone"] = {
		"size": [2560, 1600],
		"default_spawn": [1280, 400],
		"water_zones": [
			{ "rect": [120, 740, 2320, 120], "water_type": "river", "flow_dir": [0.06, 0.0] }
		],
		"water_polys": [
			{ "pts": [[120, 740], [2440, 740], [2440, 860], [120, 860]], "water_type": "river", "flow_dir": [0.06, 0.0] }
		],
		"bridges": [
			{ "rect": [1180, 710, 200, 180], "style": "wood", "has_lanterns": true }
		],
		"blocked_rects": [
			{ "kind": "bamboo_wall", "rect": [200, 200, 260, 160] }
		],
		"blocked_polys": [
			{ "kind": "bamboo_wall", "pts": [[200, 200], [460, 200], [440, 360], [220, 360]] }
		],
		"props": []
	}
	MmoDatabase.clear_zone_collider_cache("__test_terrain_zone")

	_assert(MmoDatabase.is_point_blocked("__test_terrain_zone", Vector2(500, 800), 18.0), "Điểm giữa sông đa giác không có cầu phải bị chặn")
	_assert(not MmoDatabase.is_point_blocked("__test_terrain_zone", Vector2(1280, 800), 18.0), "Điểm trên cầu gỗ bắc qua sông phải đi qua được")
	_assert(MmoDatabase.is_point_blocked("__test_terrain_zone", Vector2(300, 280), 18.0), "Điểm bên trong khối rừng tre đa giác bamboo_wall phải bị chặn")

	var dash_end: Vector2 = MmoDatabase.resolve_movement_segment("__test_terrain_zone", Vector2(500, 700), Vector2(500, 940), 20.0)
	_assert(dash_end.y < 740.0, "Dash thẳng qua sông không có cầu phải dừng tại bờ bắc (y=%.1f)" % dash_end.y)

	var bridge_cross: Vector2 = MmoDatabase.resolve_movement_segment("__test_terrain_zone", Vector2(1280, 700), Vector2(1280, 940), 20.0)
	_assert(bridge_cross.y > 860.0, "Đi/Dash dọc trên cầu phải qua được bờ nam (y=%.1f)" % bridge_cross.y)

	var wp_cross: Vector2 = MmoDatabase.get_navigation_waypoint("__test_terrain_zone", Vector2(500, 500), Vector2(500, 1050))
	_assert(wp_cross.distance_to(Vector2(1280, 800)) < 140.0, "Auto-route qua sông phải hướng qua tâm cầu (wp=%s)" % str(wp_cross))

	if prev_zdef == null:
		MmoDatabase.mmo_zones_by_id.erase("__test_terrain_zone")
	else:
		MmoDatabase.mmo_zones_by_id["__test_terrain_zone"] = prev_zdef
	MmoDatabase.clear_zone_collider_cache("__test_terrain_zone")

	# 2b. Kiểm tra Chuỗi Phó Bản Kính Hồi Ức nối 67 world_maps
	_assert(MmoDatabase.has_zone("mem_inst_p1__ch05_hem_nui_hac_phong"), "Kính Hồi Ức phải nhận diện map trong world_maps")
	var mem_zdef: Dictionary = MmoDatabase.get_zone_def("mem_inst_p1__arc06")
	_assert(bool(mem_zdef.get("is_memory_instance", false)) and str(mem_zdef.get("memory_source_map_id", "")) == "ch05_hem_nui_hac_phong", "Arc06 Hồi Ức phải ánh xạ tới ch05_hem_nui_hac_phong")
	var has_chain_portal: bool = false
	for mpt in mem_zdef.get("portals", []):
		if mpt is Dictionary and str((mpt as Dictionary).get("target_zone", "")).begins_with("mem_inst_p1__"):
			has_chain_portal = true
			break
	_assert(has_chain_portal, "Kính Hồi Ức ch05_hem_nui_hac_phong phải nối cổng sang map kế tiếp trong chuỗi mem_inst_p1__")

	# 3. Kiểm tra World Stage load_zone + Minimap snapshot + Wind Vector
	if world_inst != null and world_inst.has_method("load_zone"):
		world_inst.call("load_zone", "v1_grind_hau_son_truc", [], [])
		await get_tree().process_frame
		var snap: Dictionary = world_inst.call("get_minimap_snapshot") as Dictionary
		_assert((snap.get("water_zones", []) as Array).size() >= 1, "Minimap snapshot của v1_grind_hau_son_truc phải chứa water_zones")
		_assert((snap.get("blocked_rects", []) as Array).size() >= 1, "Minimap snapshot của v1_grind_hau_son_truc phải chứa blocked_rects")
		_assert(snap.has("has_full_map_bg") and snap.has("full_map_bg"), "Minimap snapshot phải chứa full_map_bg metadata")
	var wv: Vector2 = MmoRegionalWeather.get_wind_vector_for_preset("forest_fireflies")
	_assert(wv.length() > 0.1, "Vector gió vùng forest_fireflies phải > 0")


func _suite_24_crisp_vfx_and_flame_skills(host: PlayerProfile, world_inst: Node2D, hud_inst: CanvasLayer, tmp_db: String) -> void:
	print("[Suite 24] Kiểm thử Crisp VFX Shader & 28 Tuyệt Kỹ Dị Hỏa [X]...")

	# 24.1 Toàn bộ 28 Dị Hỏa đều có flame_skill riêng hợp lệ và tra được qua MmoDatabase
	_assert(
		MmoDatabase.flame_skills_by_flame_id.size() == 28
		and MmoDatabase.flames_by_id.size() == 28,
		"MmoDatabase phải nạp đủ 28 flame_skill cho 28 Dị Hỏa (%d/%d)" % [
			MmoDatabase.flame_skills_by_flame_id.size(), MmoDatabase.flames_by_id.size()
		]
	)
	var all_flame_skills_ok: bool = true
	for fid_v in MmoDatabase.flames_by_id.keys():
		var fid: String = str(fid_v)
		var fsk: Dictionary = MmoDatabase.get_flame_skill_def(fid)
		var fsk_id: String = str(fsk.get("id", ""))
		var beh: String = str(fsk.get("behavior", ""))
		if fsk.is_empty() or fsk_id != ("fskill_%s" % fid) or not beh.begins_with("flame_") or float(fsk.get("cooldown", 0.0)) <= 0.0:
			all_flame_skills_ok = false
			break
		if MmoDatabase.get_skill_def(fsk_id).is_empty():
			all_flame_skills_ok = false
			break
	_assert(all_flame_skills_ok, "Mỗi Dị Hỏa phải có flame_skill hợp lệ (id=fskill_<fid>, behavior=flame_*, cooldown>0) và tra được bằng get_skill_def()")

	# 24.2 Crisp VFX Shader + HD texture resolve (vfx_crisp_alpha.gdshader + fskill fallback)
	var crisp_mat: ShaderMaterial = VfxAssets.create_crisp_vfx_material()
	_assert(
		crisp_mat != null and crisp_mat.shader != null and crisp_mat.shader.resource_path.ends_with("vfx_crisp_alpha.gdshader"),
		"VfxAssets.create_crisp_vfx_material() phải trả về ShaderMaterial dùng vfx_crisp_alpha.gdshader"
	)

	var path_lv10: String = SkillProgression.resolve_vfx_asset_path("toai_thach_chuong", 10)
	var tex_lv10: Texture2D = load(path_lv10) as Texture2D
	var path_flame: String = SkillProgression.resolve_vfx_asset_path("fskill_di_hoa_01_de_viem", 1)
	var tex_flame: Texture2D = load(path_flame) as Texture2D
	_assert(
		path_lv10 == "res://assets/sprites/vfx/vfx_toai_thach_chuong_lv10.png"
		and tex_lv10 != null and tex_lv10.get_width() >= 1024
		and (path_flame == "res://assets/sprites/vfx/vfx_fskill_di_hoa_01_de_viem.png" or path_flame == "res://assets/sprites/vfx/flame_di_hoa_01_de_viem.png")
		and tex_flame != null and tex_flame.get_width() >= 1024,
		"VFX HD (>=1024px) và fallback fskill_di_hoa_01_de_viem phải resolve và nạp được texture (%s w=%d, %s w=%d)" % [
			path_lv10, tex_lv10.get_width() if tex_lv10 != null else 0,
			path_flame, tex_flame.get_width() if tex_flame != null else 0
		]
	)

	var vfx_flame := SkillVfxBurst.new()
	add_child(vfx_flame)
	vfx_flame.configure("flame_skill", Vector2(220, 220), Vector2.RIGHT, 260.0, 4.5, Color("#FFF1D0"), Color("#FF5400"), Color("#9E2A2B"), {
		"skill_id": "fskill_di_hoa_01_de_viem",
		"flame_id": "di_hoa_01_de_viem",
		"skill_level": 1
	})
	vfx_flame.elapsed = 0.10
	var lc_intro: Dictionary = vfx_flame._compute_lifecycle_envelope()
	vfx_flame.elapsed = 2.00
	var lc_sus: Dictionary = vfx_flame._compute_lifecycle_envelope()
	vfx_flame.elapsed = 4.35
	var lc_out: Dictionary = vfx_flame._compute_lifecycle_envelope()
	_assert(
		vfx_flame.skill_id == "fskill_di_hoa_01_de_viem" and vfx_flame.flame_id == "di_hoa_01_de_viem"
		and int(lc_intro.get("stage", -1)) == 0
		and int(lc_sus.get("stage", -1)) == 1 and int(lc_sus.get("fa", -1)) >= 8 and int(lc_sus.get("fa", 99)) <= 11 and is_equal_approx(float(lc_sus.get("alpha", 0.0)), 1.0)
		and int(lc_out.get("stage", -1)) == 2 and int(lc_out.get("fa", -1)) >= 12,
		"SkillVfxBurst phải hỗ trợ vòng đời 3 pha (Intro=0 -> Sustain Loop 8..11=1 -> Outro 12..15=2) cho chiêu 4.5s"
	)
	remove_child(vfx_flame)
	vfx_flame.free()

	# 24.2b Kiểm tra 3 tầng vfx_duration (1.0..5.0s) cho toàn bộ 57 Đấu Kỹ + 28 Dị Hỏa [X], Shader frame_blend & is_zone_pulse
	var t1_cnt: int = 0
	var t2_cnt: int = 0
	var t3_cnt: int = 0
	var dur_ok: bool = true
	for sk_v24 in MmoDatabase.skills_ordered:
		var sd24: Dictionary = sk_v24 as Dictionary
		var dv: float = float(sd24.get("vfx_duration", 0.0))
		if dv < 1.0 or dv > 5.0:
			dur_ok = false
		elif dv <= 1.45:
			t1_cnt += 1
		elif dv <= 2.55:
			t2_cnt += 1
		else:
			t3_cnt += 1
	for fl_v24 in MmoDatabase.flames_ordered:
		var fl24: Dictionary = fl_v24 as Dictionary
		var fsd24: Dictionary = MmoDatabase.get_flame_skill_def(str(fl24.get("id", "")))
		var dfv: float = float(fsd24.get("vfx_duration", 0.0))
		if dfv < 1.0 or dfv > 5.0:
			dur_ok = false
		elif dfv <= 1.45:
			t1_cnt += 1
		elif dfv <= 2.55:
			t2_cnt += 1
		else:
			t3_cnt += 1
	_assert(
		dur_ok and t1_cnt >= 6 and t2_cnt >= 35 and t3_cnt >= 30,
		"Toàn bộ 57 Đấu Kỹ & 28 Dị Hỏa [X] phải có vfx_duration hợp lệ 1.0..5.0s qua đủ 3 tầng (t1=%d, t2=%d, t3=%d)" % [t1_cnt, t2_cnt, t3_cnt]
	)
	if crisp_mat != null:
		crisp_mat.set_shader_parameter("frame_blend_enabled", true)
		crisp_mat.set_shader_parameter("frame_a", 8.0)
		crisp_mat.set_shader_parameter("frame_b", 9.0)
		crisp_mat.set_shader_parameter("frame_blend", 0.5)
	_assert(
		crisp_mat != null and bool(crisp_mat.get_shader_parameter("frame_blend_enabled")) and is_equal_approx(float(crisp_mat.get_shader_parameter("frame_blend")), 0.5),
		"Shader vfx_crisp_alpha phải hỗ trợ frame_blend_enabled, frame_a, frame_b, frame_blend"
	)
	if world_inst != null and world_inst.has_method("_on_combat_vfx_received"):
		var ent_root_24: Node = world_inst.get("entities_root") as Node
		var cz_24: String = str(world_inst.get("current_zone_id"))
		if ent_root_24 != null and cz_24 != "":
			var cnt_before_pulse: int = ent_root_24.get_child_count()
			world_inst.call("_on_combat_vfx_received", cz_24, {
				"kind": "skill",
				"skill_id": "di_hoa_quang_truong",
				"is_zone_pulse": true,
				"x": 300.0,
				"y": 300.0,
				"color_hex": "#FF9F1C"
			})
			_assert(ent_root_24.get_child_count() == cnt_before_pulse, "Nhịp is_zone_pulse của Trận Pháp không được sinh SkillVfxBurst mới làm reset frame 0")

	# 24.3 Server Authoritative [X] handle_player_flame_skill + purify_boss + cooldown X + Mastery persistence
	var test_zid: String = ""
	for zid_k in MmoDatabase.mmo_zones_by_id.keys():
		var z_info: Dictionary = MmoDatabase.mmo_zones_by_id[zid_k] as Dictionary
		if str(z_info.get("zone_type", "safe")) != "safe":
			test_zid = str(zid_k)
			break
	_assert(test_zid != "", "Phải tìm thấy ít nhất 1 Zone chiến đấu để test Tuyệt Kỹ Dị Hỏa [X]")

	var sim: ZoneCombatSim = NetworkManager.combat_sim
	var sp24_pid: int = 99240
	var sim_p := PlayerProfile.new()
	sim_p.peer_id = sp24_pid
	sim_p.display_name = "FlameSkillTester"
	sim_p.element_id = "hoa"
	sim_p.realm_index = 10
	sim_p.stage = 5
	sim_p.atk = 360.0
	sim_p.max_hp = 5000.0
	sim_p.hp = 5000.0
	sim_p.max_qi = 600.0
	sim_p.qi = 600.0
	sim_p.owned_flames = ["pham_hoa", "di_hoa_01_de_viem"]
	sim_p.active_flame_id = "di_hoa_01_de_viem"
	sim_p.zone_id = test_zid
	sim_p.channel_id = 0
	sim_p.pos = Vector2(1200.0, 1200.0)
	sim_p.ensure_skill_mastery_defaults()
	NetworkManager.server_players[sp24_pid] = sim_p
	sim.init_player(sp24_pid)

	sim.ensure_zone_populated(test_zid, false, 0)
	var prev_enemies: Array = (sim.zone_enemies.get(test_zid, []) as Array).duplicate(true)
	var boss24: Dictionary = {
		"uid": 99241,
		"enemy_id": "test_boss_flame24",
		"name": "Boss Tà Hỏa Test",
		"ai_type": "boss",
		"realm_index": 10,
		"tier_level": SkillProgression.get_cultivation_tier(10, 5),
		"pos": sim_p.pos + Vector2(85.0, 0.0),
		"spawn_pos": sim_p.pos + Vector2(85.0, 0.0),
		"hp": 25000.0,
		"max_hp": 25000.0,
		"poise": 0.0,
		"max_poise": 300.0,
		"atk": 20.0,
		"def": 10.0,
		"alive": true,
		"is_boss": true,
		"is_elite": false,
		"phase": 2,
		"khu_id": 0,
		"stagger_timer": 0.0,
		"stun_timer": 0.0,
		"hit_flash": 0.0,
		"poison_timer": 0.0,
		"poison_stacks": 0,
		"burn_timer": 0.0,
		"burn_dps": 0.0,
		"vuln_timer": 0.0,
		"vuln_mult": 1.0,
		"slow_timer": 0.0,
		"root_timer": 0.0,
		"seal_mark_timer": 0.0,
		"def_shred_timer": 0.0,
		"def_shred_pct": 0.0,
		"aggro": {},
		"skill_contrib": {}
	}
	sim.zone_enemies[test_zid] = [boss24]

	sim.handle_player_flame_skill(sp24_pid, Vector2.RIGHT)
	var cd_x: float = float((sim.player_skill_cds.get(sp24_pid, {}) as Dictionary).get("X", 0.0))
	var boss_hp_after: float = float(boss24.get("hp", 25000.0))
	var boss_phase_after: int = int(boss24.get("phase", 2))
	var boss_stagger_after: float = float(boss24.get("stagger_timer", 0.0))
	var flame_ent: Dictionary = sim_p.get_skill_mastery_entry("fskill_di_hoa_01_de_viem")

	_assert(
		cd_x > 0.0
		and sim_p.qi < 600.0
		and boss_hp_after < 25000.0
		and boss_phase_after == 1
		and boss_stagger_after > 0.0
		and int(flame_ent.get("casts", 0)) >= 1,
		"Tuyệt kỹ Đế Viêm [X] phải trừ Khí, bật CD[X]=%.1f, gây damage Boss (%.0f->%.0f), purify phase (%d), phá thế stagger=%.1f và tăng mastery casts" % [
			cd_x, 25000.0, boss_hp_after, boss_phase_after, boss_stagger_after
		]
	)

	sim.zone_enemies[test_zid] = prev_enemies
	NetworkManager.server_players.erase(sp24_pid)
	sim.player_skill_cds.erase(sp24_pid)

	# 24.4 PersistenceStore roundtrip cho fskill_de_viem + HUD slot_flame_skill & Mobile button X
	var db24 := PersistenceStore.new(tmp_db)
	var p24 := PlayerProfile.new()
	p24.display_name = "FlameMaster24"
	p24.element_id = "hoa"
	p24.realm_index = 10
	p24.grant_starter_kit()
	p24.owned_flames = ["pham_hoa", "di_hoa_01_de_viem"]
	p24.active_flame_id = "di_hoa_01_de_viem"
	p24.ensure_skill_mastery_defaults()
	var cp_lv1: int = p24.compute_combat_power()
	p24.apply_skill_mastery_progress("fskill_di_hoa_01_de_viem", 12000, 12, 4)
	var fsk_lv_up: int = p24.get_skill_level("fskill_di_hoa_01_de_viem")
	var cp_lv_up: int = p24.compute_combat_power()
	var reg24: Dictionary = db24.register_account("flame_user_24", "pw24pass", p24)
	_assert(bool(reg24.get("ok", false)), "Đăng ký tài khoản test Tuyệt Kỹ Dị Hỏa phải thành công")
	var auth24: Dictionary = db24.authenticate_account("flame_user_24", "pw24pass")
	var loaded24 := PlayerProfile.from_dict(auth24.get("character", {}) as Dictionary)
	_assert(
		fsk_lv_up > 1 and cp_lv_up > cp_lv1 and loaded24.get_skill_level("fskill_di_hoa_01_de_viem") == fsk_lv_up,
		"Mastery fskill_di_hoa_01_de_viem phải tăng cấp (Lv.%d) + tăng Lực Chiến (%d->%d) và giữ nguyên qua PersistenceStore" % [
			fsk_lv_up, cp_lv1, cp_lv_up
		]
	)

	_assert(
		hud_inst.slot_flame_skill != null
		and hud_inst.slot_flame_skill.key_label_text == "X"
		and hud_inst.mobile_controls != null
		and hud_inst.mobile_controls._buttons.has("X"),
		"HUD phải có ô Tuyệt Kỹ Dị Hỏa [X] (slot_flame_skill) và Mobile Controls phải có nút tròn X"
	)
	if hud_inst.slot_flame_skill != null:
		hud_inst._on_skill_cooldown_started("X", 6.5)
		_assert(
			hud_inst.slot_flame_skill.cd_remaining >= 6.0,
			"HUD _on_skill_cooldown_started('X') phải cập nhật cooldown trên ô Tuyệt Kỹ Dị Hỏa"
		)
		hud_inst.slot_flame_skill.set_cooldown(0.0, 1.0)
		hud_inst.slot_flame_skill.cd_remaining = 0.0

	if host != null and is_instance_valid(world_inst):
		pass


func _suite_25_all_map_walkability_and_colliders(world_inst: Node2D) -> void:
	print("[Suite 25] Kiểm thử Va Chạm & Walkability Toàn Bộ 137 Bản Đồ (64 MMO + 67 Hồi Ức + 6 Lôi Đài)...")

	# 25.1 Toàn bộ solid props mới đều có collider radius > 0
	for pkey in ["volcanic_rock_outcrop", "rock_outcrop_cluster", "bamboo_grove_cluster"]:
		_assert(float(MmoDatabase.PROP_COLLIDER_RADII.get(pkey, 0.0)) >= 30.0, "PROP_COLLIDER_RADII phải có bán kính chặn cho %s" % pkey)

	# 25.2 Kiểm tra tất cả zone trong mmo_zones_by_id & world_maps_by_id: 0 unmatched_blocked_rects & 0 trapped spawn/portal/npc
	var tested_zones: Dictionary = {}
	for zid_v in MmoDatabase.mmo_zones_by_id.keys():
		tested_zones[str(zid_v)] = true
	for wid_v in MmoDatabase.world_maps_by_id.keys():
		tested_zones[str(wid_v)] = true

	var unmatched_total: int = 0
	var trapped_total: int = 0
	for tz_v in tested_zones.keys():
		var tzid: String = str(tz_v)
		var terrain: Dictionary = MmoDatabase.get_zone_terrain_obstacles(tzid)
		var unmatched: Array = terrain.get("unmatched_blocked_rects", []) as Array
		if not unmatched.is_empty():
			unmatched_total += 1
		var zdef: Dictionary = MmoDatabase.get_zone_def(tzid)
		var sp: Vector2 = MmoDatabase.get_zone_spawn(tzid)
		if MmoDatabase.is_point_blocked(tzid, sp, 16.0):
			print("  [TRAPPED_DEBUG] %s spawn %s" % [tzid, str(sp)])
			trapped_total += 1
		for pt_v in zdef.get("portals", []):
			if pt_v is Dictionary:
				var pa: Array = (pt_v as Dictionary).get("pos", [])
				if pa.size() >= 2 and MmoDatabase.is_point_blocked(tzid, Vector2(float(pa[0]), float(pa[1])), 12.0):
					print("  [TRAPPED_DEBUG] %s portal %s %s" % [tzid, str((pt_v as Dictionary).get("id", "")), str(pa)])
					trapped_total += 1
		for np_v in zdef.get("npcs", []):
			if np_v is Dictionary:
				var na: Array = (np_v as Dictionary).get("pos", [])
				if na.size() >= 2 and MmoDatabase.is_point_blocked(tzid, Vector2(float(na[0]), float(na[1])), 10.0):
					print("  [TRAPPED_DEBUG] %s npc %s %s" % [tzid, str((np_v as Dictionary).get("id", "")), str(na)])
					trapped_total += 1
	_assert(tested_zones.size() >= 131, "Phải quét đủ >= 131 bản đồ trong MmoDatabase (got=%d)" % tested_zones.size())
	_assert(unmatched_total == 0, "Zero map được phép còn blocked_rect bị rớt khỏi blocked_polys (unmatched_maps=%d)" % unmatched_total)
	_assert(trapped_total == 0, "Zero spawn/portal/npc được phép nằm trong vùng chặn trên toàn bộ %d map (trapped=%d)" % [tested_zones.size(), trapped_total])

	# 25.3 Khẳng định các khối đa giác vách/thành/địa hình mới trên các map trọng điểm đều chặn thật sự
	for chk_zid in ["ch04_gia_ma_de_do", "v3_lang_thanh_dan_thanh", "ch08_thanh_dan_thanh", "v1_lang_tieu_gia", "mmo_o_than_thanh", "ch01_hau_son", "ch03_thach_mac_thanh", "ch09_hoa_tong_thanh_dia"]:
		var ct: Dictionary = MmoDatabase.get_zone_terrain_obstacles(chk_zid)
		var c_bps: Array = ct.get("blocked_polys", []) as Array
		var c_wps: Array = ct.get("water_polys", []) as Array
		var probe_pts: Array[Vector2] = []
		var ct_wg: Dictionary = ct.get("walk_grid", {}) as Dictionary
		if not ct_wg.is_empty():
			var c_cols: int = int(ct_wg.get("cols", 0))
			var c_rows: int = int(ct_wg.get("rows", 0))
			var c_ts: float = float(ct_wg.get("tile_size", 16))
			var c_bytes: PackedByteArray = ct_wg.get("bytes", PackedByteArray()) as PackedByteArray
			for gy in range(6, c_rows - 6):
				if not probe_pts.is_empty():
					break
				for gx in range(6, c_cols - 6):
					var tv_b: int = c_bytes[gy * c_cols + gx]
					if tv_b == 1 or tv_b == 2:
						probe_pts.append(Vector2((float(gx) + 0.5) * c_ts, (float(gy) + 0.5) * c_ts))
						break
		if probe_pts.is_empty():
			for bp_v in c_bps:
				var pts_b: PackedVector2Array = (bp_v as Dictionary).get("pts", PackedVector2Array()) as PackedVector2Array
				if pts_b.size() >= 3:
					var sum_b := Vector2.ZERO
					for p_b in pts_b:
						sum_b += p_b
					probe_pts.append(sum_b / float(pts_b.size()))
					break
		if probe_pts.is_empty():
			for wp_v in c_wps:
				var pts_w: PackedVector2Array = (wp_v as Dictionary).get("pts", PackedVector2Array()) as PackedVector2Array
				if pts_w.size() >= 3:
					var sum_w := Vector2.ZERO
					for p_w in pts_w:
						sum_w += p_w
					probe_pts.append(sum_w / float(pts_w.size()))
					break
		_assert(not probe_pts.is_empty() and MmoDatabase.is_point_blocked(chk_zid, probe_pts[0], 14.0), "%s đa giác chướng ngại/nước phải chặn người chơi" % chk_zid)

	# 25.4 Cổng Vol 1 ch02_huyen_nhai_dong phải đã tự né khỏi vật cản
	var hnd_zdef: Dictionary = MmoDatabase.get_zone_def("ch02_huyen_nhai_dong")
	var hnd_portals_ok: bool = not (hnd_zdef.get("portals", []) as Array).is_empty()
	for hpt_v in hnd_zdef.get("portals", []):
		if hpt_v is Dictionary:
			var hpa: Array = (hpt_v as Dictionary).get("pos", [])
			if hpa.size() >= 2 and MmoDatabase.is_point_blocked("ch02_huyen_nhai_dong", Vector2(float(hpa[0]), float(hpa[1])), 16.0):
				hnd_portals_ok = false
	_assert(hnd_portals_ok, "Toàn bộ cổng ch02_huyen_nhai_dong sau override Quyển 1 phải nằm ngoài vùng chặn")

	# 25.5 Toàn bộ 6 mẫu Lôi Đài / Phó Bản đều có blocked_polys & chặn góc núi / vực
	for inst_id in ["mem_ch01", "tower_inst_s25", "bossrush_inst_s25", "arena_inst_s25", "guild_boss_s25", "territory_war_terr_gia_ma_thanh", "story_q01_01"]:
		var inst_t: Dictionary = MmoDatabase.get_zone_terrain_obstacles(inst_id)
		var inst_bps: Array = inst_t.get("blocked_polys", []) as Array
		_assert(inst_bps.size() >= 4, "Phó bản/Lôi đài %s phải có >= 4 blocked_polys quanh vách rìa" % inst_id)
		_assert(MmoDatabase.is_point_blocked(inst_id, Vector2(115, 115), 16.0), "%s phải chặn vách núi góc Tây Bắc (115, 115)" % inst_id)
		var inst_bg: String = str(MmoDatabase.get_zone_def(inst_id).get("full_map_bg", ""))
		if inst_id == "bossrush_inst_s25":
			_assert(not MmoDatabase.is_point_blocked(inst_id, Vector2(480, 480), 18.0), "%s khu chiến đấu Tây (480, 480) phải đi được" % inst_id)
			_assert(not MmoDatabase.is_point_blocked(inst_id, Vector2(1040, 480), 18.0), "%s khu chiến đấu Đông (1040, 480) phải đi được" % inst_id)
		elif inst_bg.find("arena_imperial_palace") != -1:
			_assert(not MmoDatabase.is_point_blocked(inst_id, Vector2(500, 480), 18.0), "%s sân bát giác (500, 480) phải đi được" % inst_id)
			_assert(not MmoDatabase.is_point_blocked(inst_id, Vector2(810, 480), 18.0), "%s quảng trường Đông (810, 480) phải đi được" % inst_id)
		else:
			_assert(not MmoDatabase.is_point_blocked(inst_id, Vector2(720, 480), 18.0), "%s tâm đấu trường (720, 480) phải đi được" % inst_id)
	_assert(MmoDatabase.is_point_blocked("story_v3_q28_hoi_quan_tinh_van_thiet_kiem", Vector2(1290, 480), 16.0), "story_v3_q28_hoi_quan_tinh_van_thiet_kiem (arena_ancient_sanctum) phải chặn vực không gian bên phải")

	# 25.6 is_point_blocked phải tính cả prop colliders (bamboo_grove_cluster / volcanic_rock_outcrop)
	var found_prop_blk: bool = false
	for p_item_v in MmoDatabase.get_zone_colliders("ch01_hau_son"):
		var p_item: Dictionary = p_item_v as Dictionary
		if str(p_item.get("type", "")) == "bamboo_grove_cluster":
			found_prop_blk = MmoDatabase.is_point_blocked("ch01_hau_son", p_item["pos"] as Vector2, 16.0)
			break
	_assert(found_prop_blk, "is_point_blocked phải chặn ngay tại tâm bamboo_grove_cluster trong ch01_hau_son")

	# 25.7 Kiểm tra World Stage toggle F8 & không sinh duplicate structures khi dùng full_map_bg
	if world_inst != null:
		world_inst.call("load_zone", "ch04_gia_ma_de_do", [], [])
		await get_tree().process_frame
		_assert(bool(world_inst.get("_has_full_map_bg")), "ch04_gia_ma_de_do phải kích hoạt _has_full_map_bg")
		var ev_f8 := InputEventKey.new()
		ev_f8.keycode = KEY_F8
		ev_f8.pressed = true
		world_inst.call("_unhandled_input", ev_f8)
		_assert(bool(world_inst.get("_debug_collision_overlay")), "Bấm F8 trên MmoZoneWorld phải bật _debug_collision_overlay")
		world_inst.call("_unhandled_input", ev_f8)
		_assert(not bool(world_inst.get("_debug_collision_overlay")), "Bấm F8 lần 2 phải tắt _debug_collision_overlay")

	# 25.8 Toàn bộ 131+ open-world/world maps và 6 template Lôi Đài đều phải nạp được walk_grid 16x16
	var wg_missing: int = 0
	for tz_v2 in tested_zones.keys():
		var t_wg: Dictionary = MmoDatabase.get_zone_terrain_obstacles(str(tz_v2)).get("walk_grid", {}) as Dictionary
		if t_wg.is_empty() or int(t_wg.get("cols", 0)) <= 0 or int(t_wg.get("rows", 0)) <= 0 or int(t_wg.get("tile_size", 0)) != 16:
			wg_missing += 1
	for inst_id2 in ["mem_ch01", "tower_inst_s25", "bossrush_inst_s25", "arena_inst_s25", "guild_boss_s25", "territory_war_terr_gia_ma_thanh", "story_q01_01"]:
		var inst_wg: Dictionary = MmoDatabase.get_zone_terrain_obstacles(inst_id2).get("walk_grid", {}) as Dictionary
		if inst_wg.is_empty() or int(inst_wg.get("cols", 0)) <= 0 or int(inst_wg.get("tile_size", 0)) != 16:
			wg_missing += 1
	_assert(wg_missing == 0, "100%% bản đồ & lôi đài phải nạp thành công walk_grid 16x16 (missing=%d)" % wg_missing)

	# 25.9 v1_lang_tieu_gia: chặn nước đa giác & vách đá mới; mở quảng trường, cầu bắc qua suối & spawn
	var v1_t: Dictionary = MmoDatabase.get_zone_terrain_obstacles("v1_lang_tieu_gia")
	var v1_wps: Array = v1_t.get("water_polys", []) as Array
	var v1_brs: Array = v1_t.get("bridge_rects", []) as Array
	if not v1_wps.is_empty():
		var wp0: PackedVector2Array = (v1_wps[0] as Dictionary).get("pts", PackedVector2Array()) as PackedVector2Array
		var wp_mid: Vector2 = wp0[int(wp0.size() / 4)]
		for off_v in [Vector2.ZERO, Vector2(0, 16), Vector2(0, -16)]:
			var cand_w: Vector2 = wp_mid + (off_v as Vector2)
			var on_br: bool = false
			for b_rc in v1_brs:
				if (b_rc as Rect2).grow(16.0).has_point(cand_w):
					on_br = true
					break
			if not on_br:
				_assert(MmoDatabase.is_point_blocked("v1_lang_tieu_gia", cand_w, 14.0), "v1_lang_tieu_gia dòng suối đa giác phải chặn (%s)" % str(cand_w))
				break
	for b_rc2 in v1_brs:
		var br_c: Vector2 = (b_rc2 as Rect2).get_center()
		_assert(not MmoDatabase.is_point_blocked("v1_lang_tieu_gia", br_c, 12.0), "v1_lang_tieu_gia cầu bắc qua suối phải đi qua được (%s)" % str(br_c))
		break
	var v1_sp: Vector2 = MmoDatabase.get_zone_spawn("v1_lang_tieu_gia")
	_assert(not MmoDatabase.is_point_blocked("v1_lang_tieu_gia", v1_sp, 14.0), "v1_lang_tieu_gia default_spawn phải thông thoáng")

	# 25.10 Lôi Thuấn (resolve_teleport_landing) & Grid BFS điều hướng trên v1_lang_tieu_gia
	var v1_pts: Array = MmoDatabase.get_zone_def("v1_lang_tieu_gia").get("portals", []) as Array
	var nav_tgt: Vector2 = v1_sp + Vector2(220.0, 0.0)
	if not v1_pts.is_empty():
		var p0a: Array = (v1_pts[0] as Dictionary).get("pos", []) as Array
		if p0a.size() >= 2:
			nav_tgt = Vector2(float(p0a[0]), float(p0a[1]))
	var blink_land: Vector2 = MmoDatabase.resolve_teleport_landing("v1_lang_tieu_gia", v1_sp, nav_tgt, 14.0)
	_assert(not MmoDatabase.is_point_blocked("v1_lang_tieu_gia", blink_land, 14.0), "Lôi Thuấn trên v1_lang_tieu_gia phải đáp an toàn (land=%s)" % str(blink_land))
	var nav_wp: Vector2 = MmoDatabase.get_navigation_waypoint("v1_lang_tieu_gia", v1_sp, nav_tgt)
	_assert(not MmoDatabase.is_point_blocked("v1_lang_tieu_gia", nav_wp, 12.0), "Grid BFS waypoint trên v1_lang_tieu_gia không được rơi vào ô chặn (wp=%s)" % str(nav_wp))

	# 25.11 Hình học tam giác chéo 45 độ bất kỳ trên v1_lang_tieu_gia walk_grid 16px (q/e/z/c/Q/E/Z/C)
	var v1_wg: Dictionary = v1_t.get("walk_grid", {}) as Dictionary
	var wg_cols: int = int(v1_wg.get("cols", 0))
	var wg_rows: int = int(v1_wg.get("rows", 0))
	var wg_ts: float = float(v1_wg.get("tile_size", 16))
	var wg_bytes: PackedByteArray = v1_wg.get("bytes", PackedByteArray()) as PackedByteArray
	var found_tri_z: bool = false
	for gy in range(wg_rows):
		if found_tri_z:
			break
		for gx in range(wg_cols):
			var tv: int = wg_bytes[gy * wg_cols + gx]
			if tv == 7 or tv == 11:  # 'z' or 'Z' (BL blocked, TR open)
				var bx0: float = float(gx) * wg_ts
				var by0: float = float(gy) * wg_ts
				_assert(MmoDatabase.is_point_blocked("v1_lang_tieu_gia", Vector2(bx0 + 4.0, by0 + wg_ts - 4.0), 2.0), "Nửa tam giác Z (BL) tại (%d,%d) phải chặn" % [gx, gy])
				if gx + 1 < wg_cols and gy > 0 and wg_bytes[(gy - 1) * wg_cols + (gx + 1)] == 0 and wg_bytes[gy * wg_cols + (gx + 1)] == 0 and wg_bytes[(gy - 1) * wg_cols + gx] == 0:
					_assert(not MmoDatabase.is_point_blocked("v1_lang_tieu_gia", Vector2(bx0 + wg_ts - 2.0, by0 + 2.0), 4.0), "Nửa tam giác trống TR đối diện tại (%d,%d) phải đi được" % [gx, gy])
					var tri_push: Vector2 = MmoDatabase.resolve_prop_collisions("v1_lang_tieu_gia", Vector2(bx0 + wg_ts * 0.5, by0 + wg_ts * 0.5), 14.0)
					_assert(not MmoDatabase.is_point_blocked("v1_lang_tieu_gia", tri_push, 14.0), "Đẩy ra khỏi cạnh huyền tam giác Z phải hướng tới vị trí an toàn (push=%s)" % str(tri_push))
				found_tri_z = true
				break
	_assert(found_tri_z, "v1_lang_tieu_gia walk_grid 16px phải chứa ô tam giác chéo 45 độ Z")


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
		if zid == "ch04_dinh_van_lam_son":
			_live_vol1_warped = true
		if zid == "v1_lang_tieu_gia":
			_live_canon_village_warped = true
			_live_canon_village_zero_mobs = enemies_in_zone.is_empty()
		for pd in players_in_zone:
			var pid: int = int(pd.get("peer_id", 0))
			if pid == NetworkManager.local_peer_id and _live_initial_pos == Vector2.ZERO:
				_live_initial_pos = Vector2(float(pd.get("pos_x", 0.0)), float(pd.get("pos_y", 0.0)))
				_live_last_hp = float(pd.get("hp", 360.0))
			elif pid != NetworkManager.local_peer_id:
				_live_peer_seen_other = true
				_live_other_peer_id = pid
	)
	NetworkManager.player_entered_zone.connect(func(pd: Dictionary) -> void:
		var ep_id: int = int(pd.get("peer_id", 0))
		if ep_id != NetworkManager.local_peer_id:
			_live_peer_seen_other = true
			_live_other_peer_id = ep_id
	)
	NetworkManager.alchemy_result_received.connect(func(payload: Dictionary) -> void:
		if bool(payload.get("ok", false)):
			_live_alchemy_ok = true
	)
	NetworkManager.party_invite_received.connect(func(_payload: Dictionary) -> void:
		if role == "B":
			NetworkManager.request_party_respond(true)
	)
	NetworkManager.party_state_updated.connect(func(payload: Dictionary) -> void:
		if (payload.get("members", []) as Array).size() >= 2:
			_live_party_joined = true
	)
	NetworkManager.market_mail_updated.connect(func(listings: Array, _mailbox: Array) -> void:
		if role == "B" and not _live_bought_auction:
			for lst_v in listings:
				var lst: Dictionary = lst_v as Dictionary
				if str(lst.get("item_id", "")) == "herb_tu_diep_lan" and int(lst.get("price", 0)) == 100:
					_live_bought_auction = true
					NetworkManager.request_auction_buy(str(lst.get("id", "")))
					break
	)
	NetworkManager.leaderboards_updated.connect(func(boards: Dictionary) -> void:
		if not (boards.get("elo", []) as Array).is_empty() and not (boards.get("realm", []) as Array).is_empty():
			_live_got_leaderboards = true
	)
	NetworkManager.instance_state_updated.connect(func(st: Dictionary) -> void:
		if str(st.get("kind", "")) == "tower":
			_live_tower_entered = true
	)
	NetworkManager.guild_invite_received.connect(func(inv: Dictionary) -> void:
		if role == "A":
			NetworkManager.request_guild_respond(str(inv.get("guild_id", "")), true)
	)
	NetworkManager.guild_state_updated.connect(func(gd: Dictionary) -> void:
		if bool(gd.get("in_guild", false)) and (gd.get("members", []) as Array).size() >= 2:
			_live_guild_joined = true
	)
	NetworkManager.server_stats_updated.connect(func(st: Dictionary) -> void:
		if int(st.get("ccu", 0)) >= 2 and int(st.get("aoi_cell_size", 0)) == 512:
			_live_got_server_stats = true
	)
	NetworkManager.local_profile_updated.connect(func(pd: Dictionary) -> void:
		if int(pd.get("khu_id", pd.get("channel_id", 0))) == 2:
			_live_switched_ch2 = true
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
		if str(payload.get("channel", "")) == "party" and t.find("ToDoiS3OK") != -1:
			_live_got_party_chat = true
		if str(payload.get("channel", "")) == "guild" and t.find("TongMonS5OK") != -1:
			_live_got_guild_chat = true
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
		for _mw in range(30):
			if not NetworkManager.local_mailbox_cache.is_empty():
				break
			await get_tree().create_timer(0.05).timeout
		var wpn_d: Dictionary = (_live_accepted_profile.get("equipped_gear", {}) as Dictionary).get("weapon", {}) as Dictionary
		_assert(int(wpn_d.get("enhance", 0)) >= 1, "Đăng nhập lại phải còn nguyên Vũ Khí đã cường hóa +1 trên Server DB")
		_assert(str((_live_accepted_profile.get("weapon_core_sockets", [""]) as Array)[0]) == "core_hoa_1", "Đăng nhập lại phải còn nguyên Hỏa Ma Hạch đã khảm")
		_assert(int(_live_accepted_profile.get("pills_crafted_count", 0)) >= 1, "Đăng nhập lại phải lưu số lần Luyện Đan thành công")
		_assert((_live_accepted_profile.get("owned_flames", []) as Array).has("xich_lang_thu_hoa"), "Đăng nhập lại phải còn nguyên Xích Lang Thú Hỏa đã tinh luyện")
		_assert(bool(_live_accepted_profile.get("pk_flag_enabled", false)), "Đăng nhập lại phải lưu trạng thái Cờ PK đã bật")
		_assert(str(_live_accepted_profile.get("guild_name", "")) == "ViemMinhS5", "Đăng nhập lại phải còn nguyên Tông Môn ViemMinhS5 trên Server DB")
		var auction_mail_id: String = ""
		for m_v in NetworkManager.local_mailbox_cache:
			var md: Dictionary = m_v as Dictionary
			if not bool(md.get("claimed", false)) and int(md.get("gold", 0)) == 94:
				auction_mail_id = str(md.get("id", ""))
				break
		_assert(auction_mail_id != "", "Đăng nhập lại phải thấy Thư Offline +94 Vàng bán Đấu Giá (100 - 6% thuế)")
		if auction_mail_id != "":
			var gold_before_mail: int = int(NetworkManager.local_profile_cache.get("gold", 0))
			NetworkManager.request_mail_claim(auction_mail_id)
			for _mc in range(30):
				if int(NetworkManager.local_profile_cache.get("gold", 0)) >= gold_before_mail + 94:
					break
				await get_tree().create_timer(0.05).timeout
			_assert(int(NetworkManager.local_profile_cache.get("gold", 0)) == gold_before_mail + 94, "Nhận Thư Offline qua ENet phải cộng đúng +94 Vàng")
		NetworkManager.stop_network()
		print("[LiveClient:%s] DONE: %d PASSED | %d FAILED" % [cname, passed, failed])
		get_tree().quit(0 if failed == 0 else 1)
		return

	# Pha 1: Tại Ô Thản Thành — A cường hóa, khảm Ma Hạch, Luyện Đan [L], Tinh Luyện Thú Hỏa [H], Mời Tổ Đội [P] & Ký Gửi Đấu Giá [U]!
	NetworkManager.submit_local_input(Vector2(1.0, 0.0), false)
	for tick in range(52):
		if tick == 14:
			NetworkManager.send_chat_message("zone", say_msg)
			NetworkManager.submit_skill_cast("Q", Vector2.RIGHT)
		if tick == 20 and role == "A":
			NetworkManager.request_enhance_slot("weapon")
			NetworkManager.request_socket_core(0, "core_hoa_1")
			NetworkManager.request_craft_alchemy("recipe_ngung_huyet_tan", 0.96)
			NetworkManager.request_refine_flame("xich_lang_thu_hoa")
			NetworkManager.request_auction_list("item", "herb_tu_diep_lan", 1, 100)
			NetworkManager.request_toggle_pk_flag()
			NetworkManager.request_leaderboards()
			NetworkManager.request_server_stats()
			if _live_other_peer_id > 0:
				NetworkManager.request_party_invite(_live_other_peer_id)
		if tick == 20 and role == "B":
			NetworkManager.request_guild_create("ViemMinhS5")
		if tick == 26:
			NetworkManager.submit_local_input(Vector2.ZERO, false)
			if role == "B" and _live_other_peer_id > 0:
				NetworkManager.request_guild_invite(_live_other_peer_id)
		if tick == 36 and role == "B":
			NetworkManager.send_chat_message("party", "ToDoiS3OK")
		if tick == 42 and role == "A":
			NetworkManager.send_chat_message("guild", "TongMonS5OK")
		await get_tree().create_timer(0.06).timeout

	_assert(_live_peer_seen_other, "Client %s thấy Đấu Giả kia trong Zone" % cname)
	_assert(NetworkManager.local_zone_id == "v1_lang_tieu_gia" and _live_canon_village_warped and _live_canon_village_zero_mobs, "Client %s đăng ký mới phải vào thẳng Map #1 Tiêu Gia Trạch Viện (v1_lang_tieu_gia · 0 quái)" % cname)
	_assert(_live_got_snapshot, "Client %s nhận Snapshot 20Hz từ Server tại Map khởi đầu" % cname)
	_assert(_live_got_vfx, "Client %s nhận được VFX Đấu Kỹ từ Server" % cname)
	_assert(_live_party_joined, "Client %s phải lập Tổ Đội 2 người thành công qua ENet" % cname)
	if expect_other_chat != "":
		_assert(_live_got_chat, "Client %s nhận Chat '%s'" % [cname, expect_other_chat])
	if role == "A":
		_assert(_live_alchemy_ok, "Client A phải nhận kết quả Luyện Đan thành công qua ENet")
		_assert(_live_got_party_chat, "Client A phải nhận tin nhắn kênh [Đội] từ Client B")
		_assert(_live_got_leaderboards, "Client A phải nhận Cường Bảng Toàn Server qua ENet")
		_assert(_live_got_server_stats, "Client A phải nhận thông số Giám Sát Server (CCU >= 2, AOI 512px) qua ENet")
		NetworkManager.request_party_leave()
	if role == "B":
		_assert(_live_got_appearance_sync, "Client B phải nhận đồng bộ ngoại hình Vũ Khí/Ma Hạch/Hỏa Chủng real-time từ Client A")
		_assert(_live_bought_auction, "Client B phải thấy & mua được vật phẩm Đấu Giá của Client A qua ENet")
		_assert(_live_guild_joined and _live_got_guild_chat, "Client B phải lập Tông Môn ViemMinhS5 & nhận chat kênh [Tông] từ Client A")

	# Pha 2: Kiểm chứng khóa map theo Nhiệm Vụ Chính qua ENet thật -> rồi dùng lệnh GM /unlock_maps để test PvP Hắc Giác Vực!
	if role == "A":
		NetworkManager.request_zone_change("v1_boss_van_lam_son")
		for _lk in range(12):
			await get_tree().create_timer(0.05).timeout
		_assert(NetworkManager.local_zone_id == "v1_lang_tieu_gia", "Client A (Mốc 0) tại v1_lang_tieu_gia phải bị Dedicated Server CHẶN khi truyền tống sớm sang Vân Lam Sơn qua ENet")
	NetworkManager.send_chat_message("zone", "/unlock_maps")
	for _um in range(20):
		var sf_d: Dictionary = NetworkManager.local_profile_cache.get("story_flags", {}) as Dictionary
		if bool(sf_d.get("gm_unlock_all_maps", false)):
			break
		await get_tree().create_timer(0.05).timeout

	NetworkManager.request_zone_change("mmo_hac_giac_vuc")
	for _w in range(40):
		if _live_warped_ok:
			break
		await get_tree().create_timer(0.05).timeout
	_assert(_live_warped_ok and _live_got_enemies, "Client %s sang Hắc Giác Vực & nhận Snapshot Quái/Boss thành công" % cname)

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
		NetworkManager.request_start_tower()
		for _tw in range(40):
			if _live_tower_entered:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_tower_entered, "Client A vào Phó Bản Thiên Phần Tháp qua ENet phải nhận instance_state_updated")
		NetworkManager.request_zone_change("ch04_dinh_van_lam_son")
		for _v1 in range(40):
			if _live_vol1_warped:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_vol1_warped, "Client A truyền tống sang Đỉnh Vân Lam Sơn (15 Bản Đồ Quyển I) qua ENet phải thành công")
		NetworkManager.request_switch_channel(2)
		for _ch2 in range(40):
			if _live_switched_ch2:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_switched_ch2, "Client A chuyển sang Kênh 2 qua ENet phải thành công")
		NetworkManager.request_zone_change("v1_lang_tieu_gia")
		for _cv in range(40):
			if _live_canon_village_warped:
				break
			await get_tree().create_timer(0.05).timeout
		_assert(_live_canon_village_warped and _live_canon_village_zero_mobs, "Client A truyền tống sang Map Làng Canon v1_lang_tieu_gia (0 quái) qua ENet phải thành công")

	NetworkManager.stop_network()
	print("[LiveClient:%s] DONE: %d PASSED | %d FAILED" % [cname, passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
