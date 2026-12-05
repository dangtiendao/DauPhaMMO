# Kiến Trúc Kỹ Thuật `DauPhaMMO` (Phiên Bản `v2.3` — Canon Expansion 5 Quyển · MMO UX · Endgame Liên Tông · Bảo Mật & Cân Bằng)

> Tài liệu chuẩn hóa kiến trúc Client–Server cho dự án MMORPG độc lập `e:\Project\DauPhaMMO` (tách từ bản Offline `DauPhaThuongKhung` tag `v1.4.0`, phát triển trọn bộ Sprint 1 → Sprint 7 `v2.0 Canon Expansion`, `v2.1` MMO UX, `v2.2` Endgame Liên Tông, `v2.2.1` Khởi Đầu & Khóa Bản Đồ 180 Mốc và **`v2.3` Bảo Mật · Dirty-Save · Cân Bằng Endgame**).

---

## 1. Sơ Đồ Kiến Trúc Tổng Thể (`v2.3`)

```text
+------------------------------------------+    ENet UDP / Optional DTLS (20 Hz)    +----------------------------------------------+
|          Godot 4.7 Client (GUI)          | <------------------------------------> |         Godot 4.7 Dedicated Server           |
|  - Main (Auto-Reconnect 5x, DTLS opt.)   |   Client -> Server:                    |  (--headless --server --port=24560           |
|  - LobbyScreen (Đăng Nhập/Đăng Ký/Khách) |     Auth, Input, BasicAtk (3-Hit),     |   --gm=<user> [--dtls-cert=.. --dtls-key=..])|
|  - MmoZoneWorld + MmoRegionalWeather +   |     57 Skills (6 Hệ), Gear/Core/Pill,  |  - PersistenceStore (Dirty-Flag Batch 3s:    |
|    MmoScreenFxOverlay (Post-FX 3.0)      |     Shop Q1-5, Alchemy, 28 Flames,     |    accounts.json, market.json, guilds.json   |
|  - MmoAudioManager (22 BGM / 24 SFX)     |     Party, Trade, Auction/Mail,        |    [kèm territories], admin.json + .bak,     |
|  - NetworkPlayer (10-Slot + Bang + Frame |     Tower, BossRush, Arena, Guild,     |    trade_audit.log, gm_audit.log)            |
|    + Danh Hiệu + MmoCompanionNode live)  |     TerritoryWar GvG, Companion,       |  - NetworkManager (ENet/DTLS Auth + Brute-   |
|  - MmoHud (MOBA HUD, PK[B], Auto-Farm[Z],|     Title/Frame, WorldBossBoard,       |    Force Lock 5/120s->60s, 20Hz + Prop Col.  |
|    Kênh 1-3, Chat, Minimap Auto-Path)    |     Channel 1/2/3, ServerStats, GM     |    + AOI 512×512 + Channels + 180-Quest Gate)|
|  - Modals: [I][K][J][L][H][P][U][T][G]   |   Server -> Client:                    |  - ZoneCombatSim (57 Skills · 130 Canon Mobs |
|            [M][C] + NPC [V] + Shop Q1-5  |     AOI Snapshot, Live Appearance,     |    · Companions · Achievements · Shop · WB)  |
|                                          |     WorldBossBoard, Territories,       |  - StoryQuestDirector (180 NV · 35 Ủy Thác)  |
|                                          |     Guild, Instance, Stats, VFX, Chat  |  - MmoEconomyPartyService (Luyện Đan/Chợ)    |
|                                          |                                        |  - MmoEndgamePvpService (Dynamic Scaling     |
|                                          |                                        |    Tower/BossRush · 1v1 ELO · PK/Karma)      |
|                                          |                                        |  - MmoGuildService (Guild Boss · 4 Territory |
|                                          |                                        |    War GvG + Capture Shield · 3 Phân Đường)  |
|                                          |                                        |  - MmoServerOpsService (AOI 512px · Ch 1-3   |
|                                          |                                        |    · Rate-Limit 45/s · Explicit GM Tools)    |
+--------------------+---------------------+                                        +----------------------+-----------------------+
                     |                                                                                       |
                     +-----------------------------------> data/ (Shared JSON) <-----------------------------+
                       • Core Shared Data: realms.json (R1-R12; R10=3, R12=1), flames.json (28),
                         skills.json (57 · 6 Hệ), equipment.json (64 mẫu · 10 ô), alchemy_items.json (36),
                         enemies*.json + mmo_zones.json + world_maps/ (15 khu Quyển I)
                       • Canon Expansion v2.0 (data/canon_expansion/): 5 Quyển · 20 Arc · 61 Bản Đồ Canon
                         (22 Map Làng 0 quái · 20 Map Up Quái · 19 Map Boss/PK) · 130 Quái/Boss ·
                         180 Nhiệm Vụ Chính (52 kill_mobs) · 35 Ủy Thác · Art P2 86/86 (100% ready)
                       • Bảo lưu Hồi Ức gốc: data/memory_campaign/ (11 Chương nguyên tác)
```

---

## 2. Nguyên Tắc Thiết Kế & Trụ Cột Hệ Thống (`v1.0 → v2.3`)

1. **0% Singleton trạng thái nhân vật**: Mọi trạng thái Đấu Giả (HP, QI, Shield, Buffs, EXP, Vàng, 10 ô Trang Bị, Túi Nạp Giới, 3 Ma Hạch, Nhiệm vụ 180 mốc, `visited_zones`, Đồng Hành, Thành Tựu, Danh Hiệu, Khung Chân Dung, Tông Môn, ELO, PK/Sát Khí) nằm trong `PlayerProfile` gắn theo từng `peer_id` trên Server (`NetworkManager.server_players[peer_id]`).
2. **100% Server Authoritative cho dữ liệu quan trọng**:
   * Client chỉ gửi *ý định* (input, attack, cast skill, thao tác trang bị/cửa hàng/luyện đan/đồng hành/công thành/chat).
   * Server tự kiểm tra sống/chết, cooldown, QI, va chạm Props/Tường (`resolve_prop_collisions`), tầm đánh, luật PK của 5 loại Zone, cổng tiến độ 180 mốc (`is_zone_unlocked_for_profile`), RNG rớt đồ, mở khóa Đồng Hành/Thành Tựu rồi ghi bền vững qua `PersistenceStore`.
   * Chuẩn hóa `max_stage` đọc trực tiếp từ `data/realms.json` (Bán Thánh R10 tối đa `3` Bậc, Viêm Đế/Đấu Đế R12 tối đa `1` Cực Hạn — không vượt ngưỡng).
3. **Không bao giờ dùng thời gian toàn cục**: Cấm `Engine.time_scale` hitstop toàn cục và cấm `get_tree().paused = true` trong gameplay online.
4. **Kiến Trúc 57 Đấu Kỹ 6 Hệ (`v1.1 → v2.3`)**:
   * **27 Đấu Kỹ Dùng Chung (`element_scope = "shared"`)**: Thể Thuật nhập môn, Âm Ba, Cổ Tộc Đế Ấn Quyết, Quyền Năng Không Gian, Linh Hồn Kỹ, Bí Pháp Phần Viêm Cốc và **trọn bộ Tuyệt Kỹ Đế Giai & 23 Dị Hỏa**.
   * **30 Đấu Kỹ Riêng 6 Hệ (đồng đều đúng 5 chiêu / Hệ · mở ở Cảnh Giới 1/2/4/6/8)**:
     - **Hỏa (`hoa`)**: Sóng Lửa, Hỏa Thuẫn 360°, Phật Nộ Hỏa Liên, Hỏa Liên Phân Thân, Lưu Ly Liên Tâm Ấn.
     - **Băng (`bang`)**: Huyền Băng Toái, Băng Chi Giáp, Huyền Băng Toàn Long Thứ, Băng Phong Vạn Lý (Vỡ Băng ×1.45), Thiên Sương Băng Hà Trận.
     - **Lôi (`loi`)**: Lôi Hồ Bạo Liệt (Sét nhảy chuỗi 4 mục tiêu), Tam Thiên Lôi Động, Lôi Đình Cuồng Kích (+35% Bạo Kích), Tam Thiên Lôi Huyễn Thân, Thập Tuyệt Kim Khôi Trận.
     - **Phong (`phong`)**: Thanh Phong Kiếm Khí, Tử Vân Dực Kích, Thanh Phong Độn (+35% SPD & -30% CD), Phong Quyển Tàn Vân, Phong Cực Lạc Nhật.
     - **Độc (`doc`)**: Bích Lục Độc Châm (chồng tầng Độc 1–5), Lạc Độc Ám Chưởng, Mạn Thiên Độc Vụ, Ách Nan Độc Bộc (kích nổ tầng Độc sát thương chuẩn), Ách Nan Độc Thể.
     - **Mộc (`moc`)**: Thanh Đằng Triền Nhiễu (Trói chân), Xuân Phong Hóa Vũ (Hồi máu Tổ Đội + HoT), Cổ Mộc Hộ Thân (Khiên Tổ Đội + Phản 30%), Kinh Cức Sinh Cơ Trận, Vạn Mộc Trường Sinh Quyết.
   * Server kiểm tra `element_scope` 2 lớp (`handle_set_skill_slot` + `handle_player_skill`) và tự động di trú các tài khoản lưu cũ trong `PlayerProfile.sync_unlocked_skills_for_realm()`.
5. **Thế Giới Mở Canon `v2.0` & Cổng Tiến Độ Chặt 180 Mốc (`v2.2.1`)**:
   * **61 Bản Đồ Canon 5 Quyển · 20 Arc** (`data/canon_expansion/maps/vol1..5_maps.json` kết hợp 15 bản đồ Quyển I gốc): gồm **22 Map Làng An Toàn (`0 quái` · Safe Zone)** có đầy đủ Dịch vụ NPC Làng, **20 Map Up Quái** và **19 Map Boss/PK**.
   * **130 Quái & Boss Canon** (`data/canon_expansion/enemies/vol1..5_enemies.json`) với bộ mỹ thuật Phase P2 đã hoàn thiện **`86/86` (`43/43` NPC + `43/43` Quái/Boss, `0` chờ vẽ)** và Boss Hazard Profile riêng.
   * **180 Nhiệm Vụ Chính (`StoryQuestDirector` · 52 bước `kill_mobs`) & 35 Hợp Đồng Ủy Thác**: Tài khoản mới khởi đầu ngay tại **Map #1 Tiêu Gia Trạch Viện (`v1_lang_tieu_gia`)**; mọi Cổng Không Gian vật lý, Bản Đồ Thế Giới `[M]`, Bảng World Boss, HUD và cả chế độ Listen Server đều áp dụng luật mở khóa bản đồ chặt chẽ theo đúng mốc nhiệm vụ (`is_zone_unlocked_for_profile`), chỉ mở tự do khi đã khám phá (`visited_zones`), vào Phó Bản/Story Warp hoặc khi GM bật `/unlock_maps`.
6. **Trải Nghiệm MMO UX `v2.1`**:
   * **Cửa Hàng Làng Phân Tầng Q1–Q5 (`VILLAGE_SHOP_TIERS` · `MmoVillageShopModal`)**: Mua vật phẩm/đan dược phân cấp 5 Quyển authoritative qua `rpc_server_shop_buy`.
   * **Bảng Theo Dõi World Boss 5 Quyển & Respawn Broadcast**: Đồng bộ trạng thái sống/hồi sinh của World Boss toàn lục địa (`get_world_boss_board`) và phát thông báo toàn server khi World Boss hồi sinh.
   * **Auto-Farm `[Z]` Có Kiểm Soát**: Độc quyền chỉ hoạt động trên **20 Map Up Quái** (tự khóa trên 22 Map Làng & 19 Map Boss/PK).
7. **Endgame Liên Tông `v2.2` & Cân Bằng Động `v2.3`**:
   * **8 Bạn Đồng Hành / Khôi Lỗi (`COMPANION_DEFS`)**: Mở khóa **100% từ hạ Boss nguyên tác** (không bán Vàng), cộng Buff chỉ số bị động trong `recalc_stats()`, tung đòn trợ chiến authoritative (`_tick_companions`) và đồng bộ ngoại hình đi theo live (`MmoCompanionNode`).
   * **Công Thành Chiến 4 Thành Trì (`TERRITORY_DEFS` · `territory_war_<id>`)**: *Gia Mã Thánh Thành*, *Hắc Ấn Thành*, *Tinh Vẫn Giới*, *Thiên Phủ Liên Minh Thành* — lưu chủ quyền bền vững trong `guilds.json` (`territories`), thưởng Quỹ Bang, cộng Buff Lãnh Địa toàn Tông Môn; bản **`v2.3`** nâng cấp chiến trường sang **`zone_type = "territory_war"`** hỗ trợ **GvG PvP không tăng Sát Khí**, **Khiên Bảo Hộ Chiếm Thành (Capture Shield)** và **dynamic scaling** cho Thủ Thành Hộ Thú.
   * **Cân Bằng Động Endgame `v2.3`**: Hệ số tăng tiến động theo cảnh giới/đội hình cho **Thiên Phần Luyện Khí Tháp Co-op**, **Tâm Ma Boss Rush**, **Boss Tông Môn** và **4 Thủ Thành Hộ Thú**.
   * **12 Thành Tựu, Danh Hiệu Động & 6 Khung Chân Dung (`ACHIEVEMENT_DEFS` · `AVATAR_FRAME_DEFS`)**: Tự đánh giá trên Server (`evaluate_achievements`), đồng bộ Danh Hiệu & Khung Avatar live toàn Zone.
8. **Bảo Mật Vận Hành & Dirty-Flag Batched Persistence (`v2.3`)**:
   * **Quyền GM tường minh**: Đã gỡ bỏ cơ chế tự cấp GM cho tài khoản đặt tên cứng `admin`/`gm`; trên Dedicated Server bắt buộc cấp qua **`--gm=<username>`** hoặc `gm_accounts` trong `admin.json` (Listen Server giữ quyền Host cục bộ `peer_id == 1`).
   * **Khóa chống Brute-Force Đăng Nhập**: Sai mật khẩu **5 lần trong 120 giây** → tự động khóa tạm **60 giây** + ghi nhận `gm_audit.log`.
   * **Tùy chọn Mã Hóa DTLS**: Hỗ trợ cờ `--dtls-cert=<path>` và `--dtls-key=<path>` mã hóa gói tin ENet/UDP khi triển khai VPS công cộng.
   * **Dirty-Flag Batched Persistence (Chu kỳ 3 giây)**: Trên Dedicated Server, các cập nhật dữ liệu nhân vật đánh dấu cờ `dirty` và gom ghi nguyên tử xuống `accounts.json` theo chu kỳ **3 giây** (giảm I/O đĩa khi CCU cao; vẫn xả đĩa tức thì khi thoát game/kick/ban/tắt server).

---

## 3. Hợp Đồng Mạng Đầy Đủ (`NetworkManager` — `v2.3`)

### Client → Server RPCs
| RPC | Độ tin cậy | Ý nghĩa |
| :--- | :---: | :--- |
| `rpc_server_auth(auth_payload)` | Reliable | Xác thực `register` / `login` / `guest` qua `PersistenceStore` (kiểm tra khóa brute-force 5/120s→60s & danh sách ban) |
| `rpc_server_submit_input(input_vec, dash)` | Unreliable Ordered | Gửi vector di chuyển WASD & lệnh Lướt (~30 Hz, lọc `NaN`/`Inf`) |
| `rpc_server_basic_attack(aim_dir)` | Reliable | Đánh thường **Combo 3 nhịp** hướng chuột (`LMB`) |
| `rpc_server_cast_skill(slot_key, aim_dir)` | Reliable | Thi triển 1 trong 4 Đấu Kỹ (`Q/E/R/F`) thuộc kho **57 Đấu Kỹ 6 Hệ** (kiểm tra `element_scope` 2 lớp) |
| `rpc_server_equip_gear` / `unequip_slot` / `enhance_slot` / `salvage_gear` / `socket_core` / `use_item` / `set_skill_slot` | Reliable | Toàn bộ thao tác Trang Bị 10 Ô (`[I]`), Cường Hóa `+0→+15`, 3 Ma Hạch, Đan Dược, Đổi Kỹ Năng (`[K]`) |
| `rpc_server_request_zone_change(zone_id)` | Reliable | Chuyển khu vực trong 61+ bản đồ (kiểm tra cổng tiến độ 180 mốc/`visited_zones`), Phó Bản Boss Cốt Truyện (`story_*`) hoặc Hồi Ức (`mem_chXX`) |
| `rpc_server_interact_npc(npc_id)` / `rpc_server_dialogue_choice(npc_id, action_id)` | Reliable | Tương tác NPC Làng & NPC Cốt Truyện (`[V]`), Hộp Thoại Nguyên Tác, 180 Nhiệm Vụ Chính & 35 Ủy Thác |
| `rpc_server_shop_buy(item_id, qty)` | Reliable | Mua vật phẩm/đan dược tại **Cửa Hàng Làng phân tầng Q1–Q5** (`MmoVillageShopModal`, authoritative) |
| `rpc_server_world_boss_board()` | Reliable | Yêu cầu đồng bộ **Bảng World Boss 5 Quyển** (trạng thái sống & đếm ngược hồi sinh) |
| `rpc_server_craft_alchemy` / `equip_flame` / `refine_flame` | Reliable | Luyện Đan Khống Hỏa (`[L]`, 36 Đan Phương), Trang bị & Tinh luyện 28 Hỏa Chủng (`[H]`) |
| `rpc_server_party_invite` / `respond` / `leave` / `kick` | Reliable | Quản lý Tổ Đội 2–4 người (`[P]`) |
| `rpc_server_trade_request` / `respond` / `update_offer` / `set_lock` / `confirm` / `cancel` | Reliable | Giao Dịch 1-1 khóa 2 chiều nguyên tử chống dupe + `trade_audit.log` |
| `rpc_server_auction_list` / `buy` / `cancel` / `mail_claim` / `market_refresh` | Reliable | Phòng Đấu Giá Online (`[U]`, thuế 6%) & Hộp Thư Offline |
| `rpc_server_start_tower` / `tower_pick_blessing` / `exchange_tinh_hoa` | Reliable | Thiên Phần Tháp Co-op (`tower_inst_*`, dynamic scaling), chọn 1/3 Chúc Phúc & Shop Tinh Hỏa Năng |
| `rpc_server_start_boss_rush` / `enter_memory_party` | Reliable | Tâm Ma Boss Rush (`bossrush_inst_*`, dynamic scaling, C→SSS) & Kính Hồi Ức riêng Tổ Đội (`mem_inst_*`) |
| `rpc_server_toggle_pk_flag` / `cleanse_karma` | Reliable | Bật/tắt Cờ PK (`[B]`) tại `contest` & rửa Sát Khí (Tên Đỏ) |
| `rpc_server_arena_challenge` / `respond` / `forfeit` / `get_leaderboards` | Reliable | Lôi Đài 1v1 (`arena_inst_*`, Equalized Stats + ELO `K=32`) & Cường Bảng 4 Hạng Mục |
| `rpc_server_guild_create` / `invite` / `respond` / `leave` / `set_role` / `kick` / `donate` / `upgrade_hall` / `start_boss` / `refresh` | Reliable | Quản lý Tông Môn (`[G]`, `guilds.json`), 3 Phân Đường & Boss Tông Môn (`guild_boss_*`, dynamic scaling) |
| `rpc_server_enter_territory_war(territory_id)` | Reliable | Tham chiến **Công Thành Chiến GvG** (`territory_war_<id>`) tranh đoạt 4 Thành Trì Q1–Q5 |
| `rpc_server_equip_companion(companion_id)` | Reliable | Triệu hồi / thu hồi **8 Bạn Đồng Hành & Khôi Lỗi** mở khóa từ Boss (`[C]`, xác thực quyền sở hữu) |
| `rpc_server_equip_title(title_str)` / `rpc_server_equip_frame(frame_id)` | Reliable | Trang bị **Danh Hiệu Động** & **6 Khung Chân Dung** từ 12 Thành Tựu (`[C]`, đồng bộ ngoại hình toàn Zone) |
| `rpc_server_switch_channel(target_channel)` / `get_server_stats()` | Reliable | Chuyển Kênh `1/2/3` & lấy thông số Giám Sát Máy Chủ (`CCU / TPS / RAM / AOI`) |
| `rpc_server_send_chat(channel, raw_text)` | Reliable | Gửi Chat `[Khu]`, `[Đội]`, `[Tông]`, `[TG]` hoặc lệnh GM (`/stats, /announce, /spawn_boss, /tp, /unlock_maps, /kick, /ban, /unban`) |

### Server → Client RPCs & Gói Tin Snapshot (20 Hz, Cô Lập Theo Zone + Channel + AOI 512×512)
* `rpc_client_zone_snapshot(zone_id, player_snaps, enemy_snaps)` (`unreliable_ordered`, lọc theo lưới **AOI 512×512 px** — luôn giữ bản thân & World Boss):
  * **Player Snapshot** (`peer_id -> Array[12]`): `[x, y, vx, vy, flip_h, hp, max_hp, qi, max_qi, is_dead, shield_hp, buff_flags]`
  * **Enemy Snapshot** (`Array[13]`): `[uid, enemy_id, x, y, hp, max_hp, poise, max_poise, phase, state_code, flip_h, alive, is_boss]`
* `rpc_client_player_appearance(app_dict)`: đồng bộ tức thì ngoại hình 10 ô (Vũ Khí, Cánh, Giáp, Đỉnh Lô, Ma Hạch), thẻ Tông Môn, Sát Khí, **Bạn Đồng Hành (`active_companion_id`)**, **Danh Hiệu (`active_title`)** và **Khung Chân Dung (`active_frame_id`)** cho mọi Client cùng Zone.
* `rpc_client_world_boss_board(board)`: cập nhật trạng thái sống & đếm ngược hồi sinh của World Boss 5 Quyển lên Tab `☠ World Boss 5 Quyển`.
* `rpc_client_territories_state(territories)`: đồng bộ chủ quyền, trạng thái giao chiến & Khiên Bảo Hộ của **4 Thành Trì Công Thành Chiến** lên bảng `[G]`.
* `rpc_client_combat_vfx(zone_id, payload)`: phát hiệu ứng `SkillVfxBurst` cho trọn **57 Đấu Kỹ 6 Hệ** (kèm `combo_idx`, `start→end`, `follow_actor`), đòn trợ chiến Bạn Đồng Hành và `BossHazardVisual` theo hồ sơ Boss Hazard Profile.
* `rpc_client_floating_text(zone_id, pos, text, color_hex)`: số sát thương, bạo kích, cộng hưởng, phá thế, hồi máu, +EXP/+Vàng/thành tựu.
* `rpc_client_profile_updated(prof_dict)` / `rpc_client_local_accepted(prof_dict)` / `rpc_client_auth_failed(reason)`: đồng bộ toàn bộ hồ sơ nhân vật, tiến độ 180 mốc, `visited_zones`, đồng hành, thành tựu & phản hồi xác thực.
* `rpc_client_zone_entered` / `player_entered_zone` / `player_left_zone` / `roster_updated` / `server_stats` / `chat_received` / `npc_dialogue` / `alchemy_result` / `party_*` / `trade_*` / `market_mail` / `instance_state` / `arena_invite` / `leaderboards` / `guild_*` / `skill_cooldown`: đồng bộ đầy đủ toàn bộ các phân hệ MMO.

---

## 4. Quy Tắc 5 Loại Khu Vực (`zone_type`)

1. **`safe`** (*22 Map Làng Canon `0 quái`, Ô Thản Thành, Thành Trì & Phó Bản PvE*):
   * Cấm tuyệt đối PK; tự hồi 6% HP/s; tích hợp **Dịch vụ NPC Làng** & **Cửa Hàng Làng Q1–Q5**; khóa **Auto-Farm `[Z]`**.
   * **Thành Vệ Ô Thản Thành** chỉ tấn công người chơi mang **Sát Khí (Tên Đỏ · `pk_karma > 0`)** và bỏ qua dân thường.
2. **`contest`** (*20 Map Up Quái, Ma Thú Sơn Mạch & bản đồ dã ngoại 5 Quyển*):
   * Khu vực cày cấp, săn Ma Hạch/thảo dược & World Boss chung; **độc quyền bật Auto-Farm `[Z]` trên 20 Map Up Quái**.
   * Bấm `[B]` bật cờ PK để PvP — hạ người chơi **không bật cờ PK** sẽ tăng **Sát Khí (`pk_karma`, Tên Đỏ)**.
3. **`free_pk`** (*Hắc Giác Vực & các chiến trường Free PK*):
   * Tự do PK (`0.35×` sát thương PvP, không đánh đồng đội trong Tổ Đội), **không tăng Sát Khí**, khóa Auto-Farm `[Z]`.
4. **`arena_pvp`** (*Lôi Đài Tỷ Thí 1v1 `arena_inst_*`*):
   * Đấu trường tách phòng tính điểm **ELO (`K = 32`)**, hỗ trợ **Cân Bằng Cảnh Giới (Equalized Stats)** hoặc Thực Chiến, **không tăng Sát Khí**.
5. **`territory_war`** (*Công Thành Chiến `territory_war_<id>` — 4 Thành Trì Q1–Q5*):
   * Chiến trường **Guild-vs-Guild (GvG) PvP**: thành viên thuộc các **Tông Môn khác nhau** được phép giao chiến trực tiếp để tranh đoạt Thủ Thành Hộ Thú (**miễn sát thương đồng đội cùng Tông Môn / Tổ Đội**, **không tăng Sát Khí / PK Karma**).
   * Áp dụng **Khiên Bảo Hộ Chiếm Thành (Capture Shield)** sau khi Tông Môn giành thắng lợi chiếm lĩnh Thành Trì và tăng tiến sức mạnh động (**dynamic scaling**) cho Thủ Thành Hộ Thú.

---

## 5. Tài Liệu Liên Quan
* [02_Lo_Trinh_Trien_Khai_Va_Checklist.md](02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Toàn bộ Checklist Sprint 1 → Sprint 7 + `v2.1`, `v2.2`, `v2.2.1` & **`v2.3`**.
* [03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md](03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md) — Hướng dẫn đóng gói Client/Server (`export_presets.cfg` **`v2.3.0.0`**), VPS Linux `systemd`, DTLS, Brute-Force Lockout, Dirty-Save & lệnh GM.
* [story_canon/00_Master_Index_Va_Timeline_1648_Chuong.md](story_canon/00_Master_Index_Va_Timeline_1648_Chuong.md) — Kinh Thánh Cốt Truyện **5 Quyển · 20 Arc · 1.648 Chương**.
* [story_canon/PENDING_ART_ASSETS.md](story_canon/PENDING_ART_ASSETS.md) — Sổ theo dõi Mỹ Thuật Phase P2 (**`86/86` ready — `0` chờ vẽ**).
