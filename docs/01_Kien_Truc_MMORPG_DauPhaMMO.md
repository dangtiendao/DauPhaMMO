# Kiến Trúc Kỹ Thuật `DauPhaMMO` (Hiện Trạng `v0.2` — Hybrid A + B)

> Tài liệu chuẩn hóa kiến trúc Client–Server cho dự án MMORPG độc lập `e:\Project\DauPhaMMO` (tách từ bản Offline `DauPhaThuongKhung` tag `v1.4.0`).

---

## 1. Sơ Đồ Kiến Trúc Tổng Thể

```text
+-----------------------------------+       ENet UDP (20 Hz)        +----------------------------------------+
|       Godot 4.7 Client (GUI)      | <---------------------------> |     Godot 4.7 Dedicated Server         |
|  - LobbyScreen (Tạo Đấu Giả)      |   Client -> Server:           |     (--headless --server --port=24560) |
|  - MmoZoneWorld (60-144 FPS View) |     Input, Attack, Skill,     |  - NetworkManager (ENet Auth & Router) |
|  - NetworkPlayer (Lerp + 8-frame) |     Chat, Zone/Memory Request |  - ZoneCombatSim (20 Hz Authoritative) |
|  - NetworkEnemy (4x2 AI + Poise)  |   Server -> Client:           |     • Multi-player Aggro Boss AI       |
|  - SkillVfxBurst & BossHazardVis  |     Zone Snapshot (P + E),    |     • Poise/Stagger, Phase 2, Hazards  |
|  - MmoHud (BossBar, 4 Skills, [J])|     Combat VFX, FloatingText, |     • Zone PK Rules (Safe/Free PK)     |
+-----------------+-----------------+     Profile Sync, Chat, Roster|     • Per-Player Quests (Route A + B)  |
                  |                                                 +-------------------+--------------------+
                  +---------------------------> data/ (Shared JSON) <-------------------+
                    • Thế Giới Mở (Tuyến A): realms, flames, skills, equipment,
                      alchemy_items, enemies*, mmo_zones, mmo_open_quests, world_maps/ (67 map sạch)
                    • Kính Hồi Ức (Tuyến B): data/memory_campaign/ (20 JSON · 11 Chương · 96 mốc)
```

---

## 2. Nguyên Tắc Thiết Kế Cốt Lõi (Bắt Buộc Tuân Thủ Khi Mở Rộng)

1. **0% Singleton trạng thái nhân vật**: Mọi trạng thái Đấu Giả (HP, QI, EXP, Vàng, Túi đồ, Nhiệm vụ Tuyến A & Tuyến B) nằm trong `PlayerProfile` gắn theo từng `peer_id` trên Server (`NetworkManager.server_players[peer_id]`).
2. **100% Server Authoritative cho dữ liệu quan trọng**:
   * Client chỉ gửi *ý định* (`rpc_server_submit_input`, `rpc_server_basic_attack`, `rpc_server_cast_skill`, `rpc_server_request_zone_change`, `rpc_server_send_chat`).
   * Server tự kiểm tra điều kiện sống/chết, cooldown, QI, phạm vi đánh, luật PK của Zone, RNG rớt đồ/luyện đan rồi mới cập nhật trạng thái và gửi kết quả xuống Client.
3. **Không bao giờ dùng thời gian toàn cục**: Cấm `Engine.time_scale` hitstop toàn cục và cấm `get_tree().paused = true` trong gameplay online. Mọi hiệu ứng hitstop/slow đều xử lý cục bộ trên sprite Client hoặc debuff theo từng entity trên Server.
4. **Tách biệt rạch ròi Tuyến A và Tuyến B (Phương Án Kết Hợp)**:
   * **Tuyến A (Thế Giới Mở)**: `data/mmo_zones.json`, `data/mmo_open_quests.json`, `data/world_maps/` — Đấu Giả tự do, săn Quái/World Boss, giao dịch, PK Hắc Giác Vực.
   * **Tuyến B (Kính Hồi Ức Viêm Đế)**: `data/memory_campaign/` — 11 Chương cốt truyện nguyên tác chạy trong Phó Bản Riêng / Co-op (`mem_ch01`..`mem_ch11`), thưởng EXP, Vàng, Đá Cường Hóa & Danh Hiệu mang ra Thế Giới Mở.

---

## 3. Hợp Đồng Mạng Hiện Tại (`NetworkManager`)

### Client → Server RPCs
| RPC | Độ tin cậy | Ý nghĩa |
| :--- | :---: | :--- |
| `rpc_server_register_player(profile_dict)` | Reliable | Đăng ký hồ sơ Đấu Giả sau khi kết nối ENet |
| `rpc_server_submit_input(input_vec, dash)` | Unreliable Ordered | Gửi vector di chuyển WASD & lệnh Lướt (~30 Hz) |
| `rpc_server_basic_attack(aim_dir)` | Reliable | Đánh thường hướng chuột (`LMB`) |
| `rpc_server_cast_skill(slot_key, aim_dir)` | Reliable | Thi triển 1 trong 4 Đấu Kỹ (`Q/E/R/F`) |
| `rpc_server_request_zone_change(zone_id)` | Reliable | Chuyển khu vực mở hoặc vào Bí Cảnh Hồi Ức (`mem_chXX`) |
| `rpc_server_send_chat(channel, raw_text)` | Reliable | Gửi Chat `[Khu Vực]` hoặc `[Thế Giới]` (có rate-limit 0.35s) |

### Server → Client RPCs & Gói Tin Snapshot (20 Hz, Cô Lập Theo Zone)
* `rpc_client_zone_snapshot(zone_id, player_snaps, enemy_snaps)` (`unreliable_ordered`):
  * **Player Snapshot** (`peer_id -> Array[10]`): `[x, y, vx, vy, flip_h, hp, max_hp, qi, max_qi, is_dead]`
  * **Enemy Snapshot** (`Array[13]`): `[uid, enemy_id, x, y, hp, max_hp, poise, max_poise, phase, state_code, flip_h, alive, is_boss]`
* `rpc_client_combat_vfx(zone_id, payload)`: phát hiệu ứng `slash`, `skill` (`SkillVfxBurst`) và `boss_hazard` (`BossHazardVisual`).
* `rpc_client_floating_text(zone_id, pos, text, color_hex)`: số sát thương, bạo kích, phá thế, +EXP/+Vàng, đột phá.
* `rpc_client_profile_updated(prof_dict)`: đồng bộ chỉ số, EXP, Vàng, Đá, tiến độ Tuyến A & Tuyến B cho riêng chủ nhân.
* `rpc_client_roster_updated(roster)`: cập nhật bảng Đấu Giả Online toàn server.

---

## 4. Quy Tắc 3 Loại Khu Vực (`zone_type`)
* **`safe`** (*Ô Thản Thành, Thành Trì, Bí Cảnh Hồi Ức*): Cấm tuyệt đối PK; tự hồi 6% HP/s; tập trung giao dịch, luyện đan, lập tổ đội.
* **`contest`** (*Ma Thú Sơn Mạch, bản đồ dã ngoại*): Khu săn quái & World Boss chung; dự kiến bật cờ PK sẽ tăng **Sát Khí (Tên Đỏ)**.
* **`free_pk`** (*Hắc Giác Vực*): Tự do PK (đã bật ở `v0.2` với hệ số cân bằng PvP `0.35×` sát thương) không tăng Sát Khí, thưởng Boss/Ma Hạch cao hơn.

---

## 5. Tài Liệu Liên Quan
* Xem danh sách công việc chi tiết từng Sprint (đã làm & sắp làm) tại [02_Lo_Trinh_Trien_Khai_Va_Checklist.md](02_Lo_Trinh_Trien_Khai_Va_Checklist.md).
