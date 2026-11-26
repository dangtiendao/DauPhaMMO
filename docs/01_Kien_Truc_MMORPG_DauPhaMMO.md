# Kiến Trúc & Lộ Trình Phát Triển `DauPhaMMO`

## 1. Kiến Trúc Hiện Tại (Mốc 1 — Walking Skeleton Đã Hoàn Tất)

```text
+---------------------------+          ENet UDP (20 Hz)          +-------------------------------+
|  Godot 4.7 Client (GUI)   | <--------------------------------> | Godot 4.7 Dedicated Server    |
|  - LobbyScreen (Tạo NV)   |   Client -> Server: Input, Chat,   | (--headless --server)         |
|  - MmoZoneWorld (View)    |     Zone Request                   | - Authoritative Simulation    |
|  - NetworkPlayer (Lerp)   |   Server -> Client: Zone Snapshot, | - Zone-isolated Broadcasts    |
|  - MmoHud (Roster + Chat) |     Spawn/Despawn, Chat, Roster    | - Portal & Speed Validation   |
+-------------+-------------+                                    +---------------+---------------+
              |                                                                  |
              +------------------------> data/ (Shared JSON) <-------------------+
              (realms, flames, skills, equipment, alchemy_items, enemies*, mmo_zones, world_maps)
```

## 2. Những Gì Đã Gỡ Bỏ Khi Tách Khỏi Bản Offline `v1.4.0`
* Gỡ bỏ hoàn toàn 20 file `data/dialogues_ch*.json` & `data/quests_ch*.json`.
* Gỡ bỏ toàn bộ khóa tiến trình theo cờ cốt truyện (`requires_flag`, `hide_if_flag`, `story_flag`) & 18 NPC cốt truyện trong 67 bản đồ (`data/world_maps/maps*.json`), gắn thêm `zone_type` (`safe` / `contest` / `free_pk`) và `max_players_per_channel`.
* Loại bỏ hoàn toàn Singleton `PlayerData`, `Engine.time_scale` hitstop toàn cục và `get_tree().paused`.

## 3. Lộ Trình 4 Mốc Tiếp Theo
1. **Mốc 2 — Combat & World Boss Authoritative**:
   * Đưa `MonsterSpawner` & AI Quái/Boss lên Server (`scripts/server/zone_combat_sim.gd`).
   * Client gửi `rpc_server_cast_skill(slot_idx, aim_dir)` -> Server kiểm tra QI/Cooldown/Hitbox -> broadcast `vfx_event` + `damage_event` + `hp_update`.
   * Chia sát thương & rơi đồ theo cá nhân / tổ đội.
2. **Mốc 3 — Persistence & Kinh Tế (Database)**:
   * Thêm dịch vụ lưu trữ (SQLite cho MVP nhỏ hoặc PostgreSQL + Redis cho >100 CCU) với tài khoản, mật khẩu hash, `item_uid` duy nhất chống nhân bản đồ.
   * Nâng cấp Phòng Đấu Giá & Lò Luyện Đan chạy xác thực 100% trên Server bằng Transaction.
3. **Mốc 4 — Social, Tổ Đội, Tông Môn & PK Hắc Giác Vực**:
   * Tổ đội 4 người đi **Thiên Phần Luyện Khí Tháp Co-op** & **Tâm Ma Boss Rush Co-op** (Instanced Dungeon).
   * Bật PK tại `contest` (tăng Sát Khí) và tự do PK tại `free_pk` (**Hắc Giác Vực**).
   * Spatial Hash Grid (AOI 512×512 px) khi số người/Zone vượt quá 50.
4. **Mốc 5 — Mở Rộng Quy Mô Lớn (1.000+ CCU)**:
   * Tách Zone Server sang đa tiến trình (mỗi cụm 3–5 Zone là 1 process headless hoặc viết lại bằng Go/C#) dùng chung bộ `data/` JSON hiện tại.
