# Lộ Trình Triển Khai & Checklist Hoàn Thiện `DauPhaMMO` (v0.1 → v1.0)

Tài liệu theo dõi toàn bộ hạng mục đã hoàn tất và kế hoạch chi tiết từ **Sprint 2 → Sprint 6** để đưa `DauPhaMMO` lên phiên bản MMORPG Thế Giới Mở hoàn chỉnh (`v1.0`).

---

## Trạng Thái Hiện Tại

### ✅ Mốc 0 — Đóng Băng Offline & Tách Project (`v0.1`, commit `5f7553d`)
- [x] Đóng băng repo Offline `DauPhaThuongKhung` tại tag cục bộ `v1.4.0` (2.954/2.954 tests passed).
- [x] Khởi tạo repo độc lập `DauPhaMMO`, sao chép 1.121 tài nguyên `assets/` và Shared Data JSON.
- [x] Làm sạch 67 bản đồ vào `data/world_maps/` (gỡ `requires_flag`/`hide_if_flag` & 18 NPC cốt truyện, gắn `zone_type`).
- [x] Dựng Dedicated Server ENet 20 Hz, Listen Server, Lobby tạo Đấu Giả (6 Hệ, 9 Trang Phục 8-frame), đồng bộ vị trí, cổng chuyển vùng & Chat Khu Vực/Thế Giới.

### ✅ Sprint 1 — Combat Authoritative, Quái/Boss AI & Hybrid A+B (`v0.2`, commits `072b34a`, `5644ca2`)
- [x] Tách 20 file cốt truyện 11 Chương vào thư mục riêng `data/memory_campaign/`.
- [x] Xây dựng `ZoneCombatSim` trên Server: Đánh thường `[LMB]`, 4 Đấu Kỹ `[Q/E/R/F]` đọc từ `skills.json`, hồi QI & hồi sinh khi trọng thương.
- [x] Spawn Quái & 2 World Boss (*Tiểu Tử Tinh Dực Sư Vương*, *Phạm Lăng*) có **Bảng Thù Hận (Aggro)**, **Poise/Stagger (+35% DMG)**, **Phase 2**, **Boss Hazard (Cột Lửa/Lốc Xoáy)** và chia thưởng nhiều người.
- [x] Kích hoạt Luật PK thực tế (`safe` cấm PK / `free_pk` Hắc Giác Vực đánh PvP cân bằng 35%).
- [x] Xây dựng Nhiệm Vụ 2 Tuyến riêng từng người chơi: **Tuyến A** (6 quest Thế Giới Mở) & **Tuyến B** (**Kính Hồi Ức Viêm Đế** 11 Chương + Phó Bản Boss Chương Solo/Co-op).
- [x] Chuẩn hóa hiển thị 118/118 Quái & Boss lưới `4×2` (8-frame AI) + kiểm thử tự động 53 Unit assertions + E2E 3 tiến trình ENet (0 lỗi stderr).

---

## Kế Hoạch Triển Khai Tiếp Theo (Sprint 2 → Sprint 6)

### 🔜 Sprint 2 — Tài Khoản, Lưu Trữ Vĩnh Viễn & Trang Bị 10 Ô / Túi Đồ (`v0.3`) *(Ưu tiên tiếp theo)*
**Mục tiêu**: Tắt Server hoặc tắt Client mở lại **không mất nhân vật**, quái rơi vật phẩm/trang bị thật có `item_uid` chống dupe, và mặc đồ đổi ngoại hình trực tiếp cho cả server cùng thấy.

1. **Đăng Nhập / Đăng Ký & Lưu Trữ Bền Vững Phía Server (`scripts/server/persistence_store.gd`)**
   - [ ] Nâng cấp `LobbyScreen` thêm luồng **Đăng Ký / Đăng Nhập** (`username`, `password`) + chọn hoặc tạo Đấu Giả.
   - [ ] Băm mật khẩu bằng muối (salted SHA-256/PBKDF2) trên Server; chặn đăng nhập trùng tài khoản cùng lúc (đá phiên cũ an toàn sau khi lưu).
   - [ ] Tạo lớp trừu tượng `PersistenceStore`: lưu bền vững xuống `user://server_db/` (JSON atomic write + backup định kỳ cho MVP không cần cài thư viện ngoài; sẵn sàng chuyển sang SQLite/PostgreSQL mà không sửa gameplay).
   - [ ] Tự động lưu (Auto-save) mỗi 60 giây + lưu ngay khi thoát game, đột phá cảnh giới, nhặt đồ hiếm hoặc cường hóa.

2. **Loot Cá Nhân, Túi Nạp Giới & Trang Bị 10 Ô (`[I]`)**
   - [ ] Quái & World Boss chết rớt **Túi Chiến Lợi Phẩm Cá Nhân** (Dược Thảo, Ma Hạch, Đá Cường Hóa, Trang Bị roll phẩm chất trên Server, gắn **`item_uid` duy nhất**).
   - [ ] Xây dựng RPC `rpc_server_equip_item(item_uid)`, `rpc_server_unequip_slot(slot_id)`, `rpc_server_enhance_item(slot_id)`, `rpc_server_socket_core(slot_idx, core_id)` và `rpc_server_use_pill(item_id)`.
   - [ ] Port `PlayerAppearanceManager` sang `DauPhaMMO` (đọc từ `PlayerProfile.equipped_gear`): đồng bộ ngoại hình **Vũ Khí đeo lưng/vung tay, Áo Giáp, Cánh, Áo Choàng, Dược Đỉnh** sang mọi Client khác trong cùng Zone.
   - [ ] Dựng Panel `[I]` (Paper-Doll 10 ô + Túi Nạp Giới + Cường Hóa `+0→+15` + Khảm 3 Ma Hạch).

3. **Đột Phá Cảnh Giới (`[B]`) & Kho 37 Đấu Kỹ (`[K]`)**
   - [ ] Thêm cơ chế **Đột Phá Đại Cảnh Giới `[B]`** (đạt 9 Tinh + dùng Đan Đột Phá tương ứng hoặc EXP tích lũy để vượt Đại Cảnh Giới + hiệu ứng Thiên Lôi/Sóng xung kích).
   - [ ] Dựng Panel `[K]` cho phép học thêm và tự do gắn **4 Đấu Kỹ (`Q/E/R/F`)** từ kho 37 Đấu Kỹ trong `skills.json` (Server kiểm tra điều kiện mở khóa theo Cảnh Giới / Bí Tịch thay vì `story_flags`).

---

### Sprint 3 — Nghề Luyện Đan, Dị Hỏa, Tổ Đội & Kinh Tế Online (`v0.4`)
**Mục tiêu**: Hình thành vòng lặp kinh tế người chơi ↔ người chơi và chơi nhóm đúng chất MMORPG.

1. **Lò Luyện Đan Authoritative (`[L]`) & Dị Hỏa (`[H]`)**
   - [ ] Port Mini-game Khống Hỏa `[L]` (Server kiểm tra nguyên liệu, tính tỷ lệ thành công theo `SOUL` + Dược Đỉnh + Dị Hỏa, tạo Đan Dược Phẩm 1–10).
   - [ ] Tạo sự nghiệp **Luyện Đan Sư** (tăng `SOUL` qua luyện đan để chế Đan Đột Phá hiếm bán lấy Vàng).
   - [ ] Xây dựng Panel Dị Hỏa `[H]`: tách **Thú Hỏa / Phân Hỏa** (săn quái/Boss sở hữu vĩnh viễn) và **Bản Nguyên Dị Hỏa** (World Boss sự kiện tuần).

2. **Hệ Thống Tổ Đội (Party 2–4 Người)**
   - [ ] RPC mời/chấp nhận/rời/đá khỏi Tổ Đội; hiển thị danh sách & thanh HP đồng đội trên HUD.
   - [ ] Chia sẻ EXP (+15% bonus tổ đội) và tính chung tiến độ Nhiệm Vụ Tuyến A khi đánh quái trong cùng Zone.
   - [ ] Thêm kênh chat **`[Tổ Đội]`**.

3. **Giao Dịch 1-1 & Phòng Đấu Giá Liên Server**
   - [ ] Giao dịch trực tiếp giữa 2 Đấu Giả (khóa đồ 2 chiều → xác nhận → thực thi nguyên tử trên Server, ghi log chống dupe).
   - [ ] **Phòng Đấu Giá Mễ Đặc Nhĩ / Hắc Ấn Thành Online**: đăng bán Đan Dược, Ma Hạch, Trang Bị (`item_uid`), đặt giá hoặc Mua Đứt, thu thuế **5–8%** (van xả vàng chống lạm phát).
   - [ ] **Hộp Thư (Mail)**: nhận Vàng/Vật phẩm bán đấu giá thành công kể cả khi người chơi đang offline.

---

### Sprint 4 — Phó Bản Co-op, Hội Thoại Hồi Ức Sâu & PvP Lôi Đài (`v0.5`)
**Mục tiêu**: Đẩy chiều sâu Endgame Co-op và PvP cạnh tranh.

1. **Phó Bản Tổ Đội Tách Phòng (Instanced Dungeons)**
   - [ ] **Thiên Phần Luyện Khí Tháp Co-op**: Tổ đội 1–4 người leo tầng vô tận trong phòng riêng (`tower_inst_<id>`), chọn Chúc Phúc cuối tầng, săn Tinh Hỏa Năng.
   - [ ] **Tâm Ma Boss Rush Co-op**: Tái đấu 64 Boss ở 3 độ khó (*Thường / Ác Mộng / Đấu Tông*), chấm hạng `C → SSS`.
   - [ ] Tách phòng riêng cho **Kính Hồi Ức Viêm Đế** theo từng Tổ Đội (`mem_inst_<party_id>_chXX`) thay vì dùng chung 1 phòng `mem_chXX` toàn server, kèm chạy đối thoại phân nhánh đầy đủ (`StoryDialogueRunner`) trên Server.

2. **Luật PK Hoàn Chỉnh, Lôi Đài 1v1 & Cường Bảng**
   - [ ] Tại vùng `contest` (*Ma Thú Sơn Mạch*): nút bật/tắt cờ PK; hạ người chơi không bật PK sẽ tăng **Sát Khí (Tên Đỏ)** và bị lính gác Thành đánh.
   - [ ] **Lôi Đài Tỷ Thí 1v1 / 2v2**: Thách đấu với chế độ **Cân Bằng Cảnh Giới (Equalized Stats)**, tính điểm ELO.
   - [ ] **Bảng Xếp Hạng Cường Bảng Toàn Server**: Top Cảnh Giới, Top Tầng Thiên Phần Tháp, Top Chiến Lực, Top Lôi Đài PvP.

---

### Sprint 5 — Tông Môn (Guild), Âm Thanh, Bản Đồ Nhỏ & Mở Rộng 15+ Bản Đồ (`v0.6`)
**Mục tiêu**: Mở rộng quy mô thế giới & đánh bóng cảm giác chơi ngang bản Offline `v1.4.0`.

1. **Hệ Thống Tông Môn / Thế Lực (Guild)**
   - [ ] Thành lập Tông Môn, phân cấp Tông Chủ / Trưởng Lão / Đệ Tử, kênh chat **`[Tông Môn]`**.
   - [ ] Quỹ chung & nâng cấp 3 Phân Đường (*Đan Đường, Võ Đường, Ám Đường*) tăng buff toàn bang + Boss Tông Môn hàng tuần.
2. **Đánh Bóng Client & Đồng Bộ Vật Lý**
   - [ ] Tích hợp lại `AudioManager` (22 BGM ngũ cung + SFX chiến đấu phía Client).
   - [ ] Tích hợp `Minimap` (hiển thị bản thân, đồng đội, World Boss, Cổng Không Gian), `ScreenFxOverlay` (Post-FX 3.0) & `RegionalWeatherBuilder`.
   - [ ] Đồng bộ **va chạm Props/Tường (AABB/Circle)** lên Dedicated Server để chống đi xuyên vật cản.
3. **Mở Rộng Bản Đồ Thế Giới Mở (Quyển I — 15 Bản Đồ)**
   - [ ] Kích hoạt dần cụm 15 bản đồ Quyển I từ `data/world_maps/` (*Tiêu Gia, Hậu Sơn, Ô Thản Thành, Ma Thú Sơn Mạch, Huyền Nhai Động, Thạch Mạc Thành, Sa Mạc Tháp Qua Nhĩ, Gia Mã Đế Đô, Vân Lam Sơn...*), bố trí bãi quái & World Boss theo từng khung Cảnh Giới.

---

### Sprint 6 — Scaling, Chống Hack, Công Cụ GM & Phát Hành `v1.0`
**Mục tiêu**: Sẵn sàng mở máy chủ ổn định cho cộng đồng 100–500+ người chơi.

- [ ] **AOI Spatial Hash Grid (`512×512 px`)**: Chỉ broadcast Snapshot người chơi/quái trong phạm vi quanh màn hình thay vì toàn bộ Zone.
- [ ] **Phân Kênh (Channel 1 / 2 / 3)**: Tự động tách kênh khi 1 Zone vượt `max_players_per_channel` và cho phép người chơi chuyển kênh.
- [ ] **Bảo mật & Chống phá hoại**: Rate-limit mọi RPC, kiểm tra tính hợp lệ gói tin, tự động ngắt kết nối client gửi dữ liệu bất thường.
- [ ] **Công cụ GM & Giám Sát**: Lệnh `/announce`, `/spawn_boss`, `/kick`, `/ban`, `/tp`, thống kê CCU/TPS/RAM của Server và Audit Log cho mọi giao dịch vật phẩm hiếm.
- [ ] **Đóng gói & Phát hành**: Export preset **Linux Headless Dedicated Server** + **Windows Client `.exe`**, tự động kết nối lại (Reconnect) khi rớt mạng, hướng dẫn triển khai lên VPS.
