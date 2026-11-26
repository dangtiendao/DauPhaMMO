# Kiến Trúc Kỹ Thuật `DauPhaMMO` (Hiện Trạng `v0.4.5` — Sprint 2.6 Cốt Truyện 96 Mốc, 37 Đấu Kỹ & MOBA UI)

> Tài liệu chuẩn hóa kiến trúc Client–Server cho dự án MMORPG độc lập `e:\Project\DauPhaMMO` (tách từ bản Offline `DauPhaThuongKhung` tag `v1.4.0`).

---

## 1. Sơ Đồ Kiến Trúc Tổng Thể

```text
+-----------------------------------+       ENet UDP (20 Hz)        +----------------------------------------+
|       Godot 4.7 Client (GUI)      | <---------------------------> |     Godot 4.7 Dedicated Server         |
|  - LobbyScreen (Đăng Nhập/Đăng Ký)|   Client -> Server:           |     (--headless --server --port=24560) |
|  - MmoZoneWorld (60-144 FPS View) |     Auth, Input, Attack,      |  - PersistenceStore (Atomic JSON DB)   |
|  - NetworkPlayer (10-Slot + Aura) |     Skill, Gear/Core/Pill,    |  - NetworkManager (ENet Auth & Router) |
|  - NetworkEnemy (4x2 AI + Poise)  |     Chat, Zone/Story Request  |  - ZoneCombatSim (20 Hz Authoritative) |
|  - SkillVfxBurst (37 Đấu Kỹ 60FPS)|   Server -> Client:           |     • 37 Skill Behaviors + 3-Hit Combo |
|  - MmoHud (MOBA Dock, Minimap,    |     Zone Snapshot (P + E),    |     • Buffs/Shield/DoT/Summon Zones    |
|    Buff Strip, BossBar, Tooltip)  |     Appearance Sync, VFX,     |     • Multi-player Aggro Boss AI       |
|  - MmoGearSkillsModal ([I] & [K]) |     FloatingText, Profile,Chat|     • Personal Loot + Zone PK Rules    |
+-----------------+-----------------+                               +-------------------+--------------------+
                  |                                                                     |
                  +---------------------------> data/ (Shared JSON) <-------------------+
                    • Shared Data: realms, flames, skills (37 chiêu, có element_scope),
                      equipment (64 mẫu, 10 ô, 11 Set), alchemy_items, enemies*, mmo_zones,
                      mmo_open_quests, world_maps/ (67 map)
                    • Mạch Cốt Truyện Chính (11 Chương · 96 mốc): data/memory_campaign/
```

---

## 2. Nguyên Tắc Thiết Kế Cốt Lõi (Bắt Buộc Tuân Thủ Khi Mở Rộng)

1. **0% Singleton trạng thái nhân vật**: Mọi trạng thái Đấu Giả (HP, QI, Shield, Buffs, EXP, Vàng, 10 ô Trang Bị, Túi Nạp Giới, 3 Ma Hạch, Nhiệm vụ) nằm trong `PlayerProfile` gắn theo từng `peer_id` trên Server (`NetworkManager.server_players[peer_id]`).
2. **100% Server Authoritative cho dữ liệu quan trọng**:
   * Client chỉ gửi *ý định* (`rpc_server_auth`, `rpc_server_submit_input`, `rpc_server_basic_attack`, `rpc_server_cast_skill`, `rpc_server_equip_gear`, `rpc_server_enhance_slot`, `rpc_server_socket_core`, `rpc_server_use_item`, `rpc_server_set_skill_slot`, `rpc_server_request_zone_change`, `rpc_server_send_chat`).
   * Server tự kiểm tra sống/chết, cooldown, QI, di chuyển lướt/dịch chuyển của chiêu thức, khiên/buff/DoT, phạm vi đánh, luật PK của Zone, RNG rớt đồ rồi ghi bền vững qua `PersistenceStore`.
3. **Không bao giờ dùng thời gian toàn cục**: Cấm `Engine.time_scale` hitstop toàn cục và cấm `get_tree().paused = true` trong gameplay online.
4. **Kiến Trúc Đấu Kỹ (Dùng Chung Hiện Tại → Tách Chung/Riêng Theo Hệ Về Sau)**:
   * Hiện tại cả 6 Hệ (*Hỏa / Băng / Lôi / Phong / Độc / Mộc*) đều dùng chung kho 37 Đấu Kỹ (`element_scope = "shared"`).
   * Mọi dữ liệu & bộ lọc (`MmoDatabase.get_skills_for_element(element_id, scope_filter)`) đã thiết kế sẵn trường `element_scope` để về sau chỉ cần thêm kỹ năng mang `element_scope = "hoa" / "bang" / "loi" / ...` mà không cần sửa kiến trúc Combat hay UI `[K]`.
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
| `rpc_server_request_zone_change(zone_id)` | Reliable | Chuyển khu vực mở hoặc vào Phó Bản Chương (`mem_chXX`) |
| `rpc_server_send_chat(channel, raw_text)` | Reliable | Gửi Chat `[Khu Vực]` hoặc `[Thế Giới]` (rate-limit 0.35s) |

### Server → Client RPCs & Gói Tin Snapshot (20 Hz, Cô Lập Theo Zone)
* `rpc_client_zone_snapshot(zone_id, player_snaps, enemy_snaps)` (`unreliable_ordered`):
  * **Player Snapshot** (`peer_id -> Array[12]`): `[x, y, vx, vy, flip_h, hp, max_hp, qi, max_qi, is_dead, shield_hp, buff_flags]`
  * **Enemy Snapshot** (`Array[13]`): `[uid, enemy_id, x, y, hp, max_hp, poise, max_poise, phase, state_code, flip_h, alive, is_boss]`
* `rpc_client_player_appearance_updated(app_dict)`: đồng bộ tức thì ngoại hình 10 ô (Vũ Khí, Cánh, Giáp, Đỉnh Lô, Ma Hạch) cho mọi Client cùng Zone.
* `rpc_client_combat_vfx(zone_id, payload)`: phát đủ 37 hiệu ứng `SkillVfxBurst` (kèm `combo_idx`, `start→end` cho lướt/dịch chuyển, `follow_actor` cho khiên/buff) và `BossHazardVisual`.
* `rpc_client_floating_text(zone_id, pos, text, color_hex)`: số sát thương, bạo kích, cộng hưởng, phá thế, hồi máu, +EXP/+Vàng.
* `rpc_client_profile_updated(prof_dict)`: đồng bộ chỉ số, buff đếm ngược, trang bị, túi đồ, kỹ năng & nhiệm vụ cho chủ nhân.
* `rpc_client_roster_updated(roster)`: cập nhật bảng Đấu Giả Online toàn server.

---

## 4. Quy Tắc 3 Loại Khu Vực (`zone_type`)
* **`safe`** (*Ô Thản Thành, Thành Trì, Bí Cảnh Hồi Ức*): Cấm tuyệt đối PK; tự hồi 6% HP/s; tập trung giao dịch, luyện đan, lập tổ đội.
* **`contest`** (*Ma Thú Sơn Mạch, bản đồ dã ngoại*): Khu săn quái & World Boss chung; dự kiến bật cờ PK sẽ tăng **Sát Khí (Tên Đỏ)**.
* **`free_pk`** (*Hắc Giác Vực*): Tự do PK (đã bật ở `v0.2` với hệ số cân bằng PvP `0.35×` sát thương) không tăng Sát Khí, thưởng Boss/Ma Hạch cao hơn.

---

## 5. Tài Liệu Liên Quan
* Xem danh sách công việc chi tiết từng Sprint (đã làm & sắp làm) tại [02_Lo_Trinh_Trien_Khai_Va_Checklist.md](02_Lo_Trinh_Trien_Khai_Va_Checklist.md).
