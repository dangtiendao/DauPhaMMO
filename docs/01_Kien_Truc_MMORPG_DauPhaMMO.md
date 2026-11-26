# Kiến Trúc Kỹ Thuật `DauPhaMMO` (Phiên Bản `v1.1` — Sprint 1 → Sprint 6 + Tách Đấu Kỹ 6 Hệ)

> Tài liệu chuẩn hóa kiến trúc Client–Server cho dự án MMORPG độc lập `e:\Project\DauPhaMMO` (tách từ bản Offline `DauPhaThuongKhung` tag `v1.4.0`).

---

## 1. Sơ Đồ Kiến Trúc Tổng Thể

```text
+-----------------------------------+       ENet UDP (20 Hz)        +----------------------------------------+
|       Godot 4.7 Client (GUI)      | <---------------------------> |     Godot 4.7 Dedicated Server         |
|  - Main (Auto-Reconnect 5x)       |   Client -> Server:           |     (--headless --server --port=24560  |
|  - LobbyScreen (Đăng Nhập/Đăng Ký)|     Auth, Input, Attack,      |      --gm=admin)                       |
|  - MmoZoneWorld + Weather +       |     Skill, Gear/Core/Pill,    |  - PersistenceStore (accounts.json,    |
|    MmoScreenFxOverlay (Post-FX)   |     Alchemy, Flame, Party,    |    market.json, guilds.json, admin.json|
|  - MmoAudioManager (22 BGM/24 SFX)|     Trade, Auction, Tower,    |    trade_audit.log, gm_audit.log)      |
|  - NetworkPlayer (10-Slot + Bang) |     BossRush, Arena, Guild,   |  - NetworkManager (ENet Auth, 20Hz +   |
|  - MmoHud (MOBA 9 nút, PK[B],     |     Channel 1/2/3, ServerStats|    Prop Collision + AOI + Channels)    |
|    Kênh 1-3, Chat, Minimap)       |   Server -> Client:           |  - ZoneCombatSim (37 Skills + Guards)  |
|  - Modals: [I][K][J][L][H][P][U]  |     AOI Snapshot, Appearance, |  - MmoEconomyPartyService (Sprint 3)   |
|            [T][G][M] + NPC [V]    |     Guild, Instance, Stats,   |  - MmoEndgamePvpService (Sprint 4)     |
|                                   |     Chat, VFX, GM Notices     |  - MmoGuildService (Sprint 5)          |
|                                   |                               |  - MmoServerOpsService (Sprint 6: AOI  |
|                                   |                               |    512×512, Ch1-3, Rate-Limit & GM)    |
+-----------------+-----------------+                               +-------------------+--------------------+
                  |                                                                     |
                  +---------------------------> data/ (Shared JSON) <-------------------+
                    • Shared Data: realms, flames (28), skills (37), equipment (64),
                      alchemy_items (36), enemies* (64 Boss), mmo_zones + 15 Volume I Maps
                    • Mạch Cốt Truyện Chính (11 Chương · 96 mốc): data/memory_campaign/
```

---

## 2. Nguyên Tắc Thiết Kế Cốt Lõi (Bắt Buộc Tuân Thủ Khi Mở Rộng)

1. **0% Singleton trạng thái nhân vật**: Mọi trạng thái Đấu Giả (HP, QI, Shield, Buffs, EXP, Vàng, 10 ô Trang Bị, Túi Nạp Giới, 3 Ma Hạch, Nhiệm vụ) nằm trong `PlayerProfile` gắn theo từng `peer_id` trên Server (`NetworkManager.server_players[peer_id]`).
2. **100% Server Authoritative cho dữ liệu quan trọng**:
   * Client chỉ gửi *ý định* (`rpc_server_auth`, `rpc_server_submit_input`, `rpc_server_basic_attack`, `rpc_server_cast_skill`, `rpc_server_equip_gear`, `rpc_server_enhance_slot`, `rpc_server_socket_core`, `rpc_server_use_item`, `rpc_server_set_skill_slot`, `rpc_server_request_zone_change`, `rpc_server_send_chat`).
   * Server tự kiểm tra sống/chết, cooldown, QI, di chuyển lướt/dịch chuyển của chiêu thức, khiên/buff/DoT, phạm vi đánh, luật PK của Zone, RNG rớt đồ rồi ghi bền vững qua `PersistenceStore`.
3. **Không bao giờ dùng thời gian toàn cục**: Cấm `Engine.time_scale` hitstop toàn cục và cấm `get_tree().paused = true` trong gameplay online.
4. **Kiến Trúc Đấu Kỹ 6 Hệ (`v1.1` — Tổng 57 Đấu Kỹ)**:
   * **27 Đấu Kỹ Dùng Chung (`element_scope = "shared"`)**: Bao gồm Thể Thuật nhập môn, Âm Ba, Cổ Tộc Đế Ấn Quyết, Quyền Năng Không Gian, Linh Hồn Kỹ, Bí Pháp Phần Viêm Cốc và **trọn bộ Tuyệt Kỹ Đế Giai & 23 Dị Hỏa (Chương 10–11)**.
   * **30 Đấu Kỹ Riêng 6 Hệ (đồng đều đúng 5 chiêu / Hệ · mở ở Cảnh Giới 1/2/4/6/8)**:
     - **Hỏa (`hoa`)**: Sóng Lửa, Hỏa Thuẫn 360°, Phật Nộ Hỏa Liên, Hỏa Liên Phân Thân, Lưu Ly Liên Tâm Ấn.
     - **Băng (`bang`)**: Huyền Băng Toái, Băng Chi Giáp, Huyền Băng Toàn Long Thứ, Băng Phong Vạn Lý (Vỡ Băng ×1.45), Thiên Sương Băng Hà Trận.
     - **Lôi (`loi`)**: Lôi Hồ Bạo Liệt (Sét nhảy chuỗi 4 mục tiêu), Tam Thiên Lôi Động, Lôi Đình Cuồng Kích (+35% Bạo Kích), Tam Thiên Lôi Huyễn Thân, Thập Tuyệt Kim Khôi Trận.
     - **Phong (`phong`)**: Thanh Phong Kiếm Khí, Tử Vân Dực Kích, Thanh Phong Độn (+35% SPD & -30% CD), Phong Quyển Tàn Vân, Phong Cực Lạc Nhật.
     - **Độc (`doc`)**: Bích Lục Độc Châm (chồng tầng Độc 1–5), Lạc Độc Ám Chưởng, Mạn Thiên Độc Vụ, Ách Nan Độc Bộc (kích nổ tầng Độc sát thương chuẩn), Ách Nan Độc Thể.
     - **Mộc (`moc`)**: Thanh Đằng Triền Nhiễu (Trói chân), Xuân Phong Hóa Vũ (Hồi máu Tổ Đội + HoT), Cổ Mộc Hộ Thân (Khiên Tổ Đội + Phản 30%), Kinh Cức Sinh Cơ Trận, Vạn Mộc Trường Sinh Quyết.
   * Server kiểm tra `element_scope` 2 lớp (`handle_set_skill_slot` + `handle_player_skill`) và tự động di trú các tài khoản lưu cũ trong `PlayerProfile.sync_unlocked_skills_for_realm()`.
5. **Hệ Thống Nhiệm Vụ Chính (Chạy Xuyên Suốt Mạch Cốt Truyện Chính — `v0.4.5`)**:
   * **Nhiệm Vụ Chính** luôn chạy xuyên suốt **11 Chương · 96 mốc nguyên tác** (`StoryQuestDirector` + `main_quest_index` + `story_flags` lưu riêng từng nhân vật trên Server), tương tác trực tiếp với **13 NPC** trên 3 vùng Thế Giới Mở qua `[V]` mở **Hộp Thoại Nguyên Tác (`MmoDialogueOverlay`)** và tự động mở **Phó Bản Boss Cốt Truyện động (`story_<quest_id>`)**.
   * **Nhiệm Vụ Phụ / Ủy Thác Lặp Lại** (`BOUNTY_CONTRACTS` + `mmo_open_quests.json`) chạy song song để cày tài nguyên MMO & tái đấu 11 Boss Chương Co-op.

---

## 3. Hợp Đồng Mạng Hiện Tại (`NetworkManager`)

### Client → Server RPCs
| RPC | Độ tin cậy | Ý nghĩa |
| :--- | :---: | :--- |
| `rpc_server_auth(auth_payload)` | Reliable | Xác thực `register` / `login` / `guest` qua `PersistenceStore` |
| `rpc_server_submit_input(input_vec, dash)` | Unreliable Ordered | Gửi vector di chuyển WASD & lệnh Lướt (~30 Hz) |
| `rpc_server_basic_attack(aim_dir)` | Reliable | Đánh thường **Combo 3 nhịp** hướng chuột (`LMB`) |
| `rpc_server_cast_skill(slot_key, aim_dir)` | Reliable | Thi triển 1 trong 4 Đấu Kỹ (`Q/E/R/F`) theo đủ 37 `behavior` |
| `rpc_server_equip_gear` / `unequip` / `enhance` / `salvage` / `socket_core` / `use_item` / `set_skill_slot` | Reliable | Toàn bộ thao tác Trang Bị 10 Ô, Cường Hóa, Ma Hạch, Đan Dược, Đổi Kỹ Năng |
| `rpc_server_request_zone_change(zone_id)` | Reliable | Chuyển khu vực mở, Phó Bản Boss Cốt Truyện (`story_*`) hoặc Hồi Ức (`mem_chXX`) |
| `rpc_server_interact_npc` / `dialogue_choice` | Reliable | Tương tác 13 NPC Thế Giới Mở (`[V]`) & lựa chọn Nhiệm Vụ Chính / Ủy Thác |
| `rpc_server_craft_alchemy` / `equip_flame` / `refine_flame` | Reliable | Luyện Đan Khống Hỏa (`[L]`), Trang bị & Tinh luyện 28 Hỏa Chủng (`[H]`) |
| `rpc_server_party_invite` / `respond` / `leave` / `kick` | Reliable | Quản lý Tổ Đội 2–4 người (`[P]`) |
| `rpc_server_trade_request` / `respond` / `update_offer` / `set_lock` / `confirm` / `cancel` | Reliable | Giao Dịch 1-1 khóa 2 chiều nguyên tử chống dupe + `trade_audit.log` |
| `rpc_server_auction_list` / `buy` / `cancel` / `mail_claim` / `market_refresh` | Reliable | Phòng Đấu Giá Online (`[U]`, thuế 6%) & Hộp Thư Offline |
| `rpc_server_start_tower` / `tower_pick_blessing` / `exchange_tinh_hoa` | Reliable | Thiên Phần Tháp Co-op (`tower_inst_*`), chọn 1/3 Chúc Phúc & Shop Tinh Hỏa Năng |
| `rpc_server_start_boss_rush` / `enter_memory_party` | Reliable | Tâm Ma Boss Rush (`bossrush_inst_*`, C→SSS) & Kính Hồi Ức riêng Tổ Đội (`mem_inst_*`) |
| `rpc_server_toggle_pk_flag` / `cleanse_karma` | Reliable | Bật/tắt Cờ PK (`[B]`) tại `contest` & rửa Sát Khí (Tên Đỏ) |
| `rpc_server_arena_challenge` / `respond` / `forfeit` / `get_leaderboards` | Reliable | Lôi Đài 1v1 (`arena_inst_*`, Equalized Stats + ELO) & Cường Bảng Toàn Server |
| `rpc_server_guild_create` / `invite` / `respond` / `leave` / `set_role` / `kick` / `donate` / `upgrade_hall` / `start_boss` | Reliable | Quản lý Tông Môn (`[G]`, `guilds.json`), 3 Phân Đường & Boss Tông Môn (`guild_boss_*`) |
| `rpc_server_switch_channel(target_channel)` / `get_server_stats()` | Reliable | Chuyển Kênh `1/2/3` & lấy thông số Giám Sát Máy Chủ (`CCU / TPS / RAM / AOI`) |
| `rpc_server_send_chat(channel, raw_text)` | Reliable | Gửi Chat `[Khu]`, `[Đội]`, `[Tông]`, `[TG]` hoặc lệnh GM (`/stats, /announce, /spawn_boss, /tp, /kick, /ban, /unban`) |

### Server → Client RPCs & Gói Tin Snapshot (20 Hz, Cô Lập Theo Zone + Channel + AOI 512×512)
* `rpc_client_zone_snapshot(zone_id, player_snaps, enemy_snaps)` (`unreliable_ordered`, lọc theo lưới **AOI 512×512 px** — luôn giữ bản thân & World Boss):
  * **Player Snapshot** (`peer_id -> Array[12]`): `[x, y, vx, vy, flip_h, hp, max_hp, qi, max_qi, is_dead, shield_hp, buff_flags]`
  * **Enemy Snapshot** (`Array[13]`): `[uid, enemy_id, x, y, hp, max_hp, poise, max_poise, phase, state_code, flip_h, alive, is_boss]`
* `rpc_client_player_appearance_updated(app_dict)`: đồng bộ tức thì ngoại hình 10 ô (Vũ Khí, Cánh, Giáp, Đỉnh Lô, Ma Hạch) cho mọi Client cùng Zone.
* `rpc_client_combat_vfx(zone_id, payload)`: phát đủ 37 hiệu ứng `SkillVfxBurst` (kèm `combo_idx`, `start→end` cho lướt/dịch chuyển, `follow_actor` cho khiên/buff) và `BossHazardVisual`.
* `rpc_client_floating_text(zone_id, pos, text, color_hex)`: số sát thương, bạo kích, cộng hưởng, phá thế, hồi máu, +EXP/+Vàng.
* `rpc_client_profile_updated(prof_dict)`: đồng bộ chỉ số, buff đếm ngược, trang bị, túi đồ, kỹ năng & nhiệm vụ cho chủ nhân.
* `rpc_client_roster_updated(roster)`: cập nhật bảng Đấu Giả Online toàn server.

---

## 4. Quy Tắc 4 Loại Khu Vực (`zone_type`)
* **`safe`** (*Ô Thản Thành, Thành Trì, Phó Bản PvE*): Cấm tuyệt đối PK; tự hồi 6% HP/s; **Thành Vệ Ô Thản Thành** chỉ tấn công người chơi mang **Sát Khí (Tên Đỏ)** và bỏ qua dân thường.
* **`contest`** (*Ma Thú Sơn Mạch, bản đồ dã ngoại*): Khu săn quái & World Boss chung; bấm `[B]` bật cờ PK để PvP — hạ người chơi **không bật cờ PK** sẽ tăng **Sát Khí (`pk_karma`, Tên Đỏ)**.
* **`free_pk`** (*Hắc Giác Vực*): Tự do PK (`0.35×` sát thương PvP, không đánh đồng đội trong Tổ Đội), không tăng Sát Khí.
* **`arena_pvp`** (*Lôi Đài Tỷ Thí 1v1 `arena_inst_*`*): Đấu trường tách phòng tính điểm **ELO (`K = 32`)**, hỗ trợ **Cân Bằng Cảnh Giới (Equalized Stats)**, không tăng Sát Khí.

---

## 5. Tài Liệu Liên Quan
* Xem danh sách toàn bộ Sprint 1 → Sprint 6 (`v1.0`) tại [02_Lo_Trinh_Trien_Khai_Va_Checklist.md](02_Lo_Trinh_Trien_Khai_Va_Checklist.md).
* Xem hướng dẫn đóng gói Client/Server & triển khai VPS Linux tại [03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md](03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md).
