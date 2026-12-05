# Lộ Trình Triển Khai & Checklist Hoàn Thiện `DauPhaMMO` (v0.1 → v2.3)

Tài liệu theo dõi toàn bộ hạng mục đã hoàn tất từ **Mốc 0 → Sprint 7 (`v2.0 Canon Expansion`) + Nhóm 2 (`v2.1 MMO UX`) + Nhóm 3 (`v2.2 Endgame Liên Tông`) + Hotfix `v2.2.1` + Bản Nâng Cấp `v2.3` (Cân Bằng Endgame, Bảo Mật, Dirty-Save & Dữ Liệu Canon)**, đưa `DauPhaMMO` lên phiên bản MMORPG Thế Giới Mở hoàn chỉnh **5 Quyển · 20 Arc · 61 Bản Đồ Canon · 130 Quái/Boss · 180 Nhiệm Vụ Chính · 35 Ủy Thác · 57 Đấu Kỹ 6 Hệ · 8 Bạn Đồng Hành · 4 Thành Trì Công Thành GvG · 12 Thành Tựu & 6 Khung Chân Dung · 86/86 Mỹ Thuật P2**.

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

### ✅ Sprint 2 — Tài Khoản, Lưu Trữ Vĩnh Viễn & Trang Bị 10 Ô / Túi Đồ (`v0.3`)
**Mục tiêu**: Tắt Server hoặc tắt Client mở lại **không mất nhân vật**, quái rơi vật phẩm/trang bị thật có `item_uid` chống dupe, và mặc đồ đổi ngoại hình trực tiếp cho cả server cùng thấy.

1. **Đăng Nhập / Đăng Ký & Lưu Trữ Bền Vững Phía Server (`scripts/server/persistence_store.gd`)**
   - [x] Nâng cấp `LobbyScreen` thêm luồng **Đăng Ký / Đăng Nhập / Chơi Nhanh** (`username`, `password`) + tạo Đấu Giả.
   - [x] Băm mật khẩu bằng muối (salted SHA-256 lặp vòng) trên Server; chặn đăng nhập trùng tài khoản cùng lúc (lưu & ngắt phiên cũ an toàn).
   - [x] Tạo lớp trừu tượng `PersistenceStore`: lưu bền vững xuống `user://dauphammo_server_db/` (ghi nguyên tử `.tmp -> rename` + `.bak`).
   - [x] Tự động lưu (Auto-save) mỗi 60 giây + lưu ngay khi thoát game, chuyển vùng, hạ Boss, cường hóa, khảm Ma Hạch hoặc đổi trang bị.

2. **Loot Cá Nhân, Túi Nạp Giới & Trang Bị 10 Ô (`[I]`)**
   - [x] Quái & World Boss chết rớt **Loot Cá Nhân** (Dược Thảo, Ma Hạch, Trang Bị roll phẩm chất trên Server, gắn `uid` duy nhất; Boss rớt chí bảo đặc trưng *Tử Vân Dực*, *Huyền Trọng Xích*, *Hắc Ma Đỉnh*, *Hải Tâm Giáp*).
   - [x] Xây dựng RPC `rpc_server_equip_gear`, `rpc_server_unequip_slot`, `rpc_server_enhance_slot`, `rpc_server_salvage_gear`, `rpc_server_socket_core` và `rpc_server_use_item`.
   - [x] Port trọn bộ `PlayerAppearanceManager` & `EquipmentSystem` sang `DauPhaMMO`: đồng bộ ngoại hình **Vũ Khí đeo lưng/vung tay (+5/+10/+15 & 3 Ma Hạch), Áo Giáp 8-frame, Cánh, Áo Choàng, Dược Đỉnh, Ngọc Bội, Dây Chuyền** sang mọi Client khác trong cùng Zone.
   - [x] Dựng Panel `[I]` (`MmoGearSkillsModal`: 10 ô trang bị + Cường Hóa `+0→+15` + 3 rãnh Ma Hạch + Túi Đồ + Dùng Đan `[1]/[2]`).

3. **Kho 37 Đấu Kỹ (`[K]`)**
   - [x] Đấu Kỹ tự mở khóa dần theo Đại Cảnh Giới và gắn tự do vào 4 ô `[Q/E/R/F]` qua Panel `[K]`.

---

### ✅ Sprint 2.5 — Hệ Thống 37 Đấu Kỹ Toàn Diện & Nâng Cấp UI/UX Chuẩn MOBA (`v0.4`)
**Mục tiêu**: Lột xác toàn diện cảm giác chiến đấu và giao diện trước khi mở rộng kinh tế/tổ đội. Trước mắt **6 Hệ dùng chung kho 37 Đấu Kỹ**, thiết kế sẵn trường `element_scope` (`"shared"` / `"<element>"`) để sau này tách mượt Kỹ Năng Chung và Kỹ Năng Riêng từng Hệ.

1. **Skill Engine Authoritative Đủ 37 Cơ Chế & Combo 3 Nhịp (`ZoneCombatSim` + `SkillVfxBurst`)**
   - [x] Đánh thường `[LMB]` **Combo 3 nhịp** (nhịp 3 tăng sát thương, tầm chém, phá thế & góc vung vũ khí trên tay đồng bộ toàn Zone).
   - [x] Triển khai trọn bộ **37 `behavior` thực sự trên Server**: Lao lướt (`flame_dash`), Dịch chuyển sấm sét (`thunder_blink`), Phi hành xoáy (`wing_cyclone`), Hộ thuẫn & miễn thương (`flame_shield`), Buff đa tầng cộng dồn (`flame_buff`, `flame_buff_tier2`, `flame_buff_tier3`, `xiao_clan_crest`), Độc Ấn giảm DEF + DoT + nổ lan (`poison_palm`), Khóa không gian & cộng hưởng Khai Sơn → Phiên Hải (`mountain_seal`, `ocean_seal`, `space_lock`, `emperor_five_seals`), Phân Thân / Trận Pháp gây sát thương theo chu kỳ (`flame_clone`, `thunder_clone`, `ten_golden_puppets`, `purifying_lotus_array`, `flame_plaza_seal`), Hồn Kỹ xuyên giáp & Hút máu / Hồi máu đồng đội (`soul_shock_palm`, `yellow_springs_palm`, `yellow_springs_wrath`, `myriad_flames_meteor`), Tuyệt Kỹ Hỏa Liên (`fire_lotus_ult`, `reincarnation_fire_disc`, `eternal_ruler_cleave`, `genesis_fire_lotus`).
   - [x] Gắn nhãn kiến trúc `element_scope: "shared"` cho toàn bộ Đấu Kỹ hiện tại + hàm lọc `get_skills_for_element()` sẵn sàng tách kỹ năng riêng/chung từng Hệ về sau.
   - [x] Đồng bộ trọn bộ hiệu ứng `SkillVfxBurst` 60 FPS (bao gồm vệt lướt `start→end`, vòng khiên, hào quang Buff & thanh Hộ Thuẫn trên `NetworkPlayer`).

2. **Nâng Cấp Giao Diện UI/UX Tiên Hiệp Chuẩn MOBA (`v0.4`)**
   - [x] Port bộ mỹ thuật 9-slice cổ phong Ngọc Bích – Hắc Kim (`MmoUiStyle`), nút kỹ năng MOBA (`MmoSlotButton` với icon ảnh thật, quét hồi chiêu dọc, Ready Flash & Tooltip nổi) và con trỏ Crosshair.
   - [x] Dựng lại `MmoHud`: Khung Chân Dung Đấu Giả + Thanh HP/QI/EXP có **Delayed Damage Trail** + Thanh Hộ Thuẫn + **Dải Buff Đếm Ngược Real-Time**, Thanh Máu Boss khung `ui_panel_boss.png`, **Tiểu Bản Đồ (`MmoMinimapWidget`)** hiển thị bản thân, người chơi khác, Quái, World Boss & Cổng, Thanh Chiêu Thức MOBA đáy giữa (`[LMB] [Q] [E] [R] [F] [SPC] | [1] [2]`) và cụm nút hệ thống kèm chấm thông báo.
   - [x] Nâng cấp Bảng `[I]` Trang Bị 10 Ô & `[K]` Kho 37 Đấu Kỹ: hiển thị đầy đủ icon thật + khung màu 6 phẩm chất, **Tooltip so sánh chỉ số** với đồ đang mặc, chọn Ma Hạch tùy ý khi khảm 3 rãnh, bộ lọc kỹ năng theo phạm vi (*Tất Cả / Chung / Riêng Hệ*) và nhóm vai trò chiêu thức.

---

### ✅ Sprint 2.6 — Nhiệm Vụ Chính Theo Mạch Cốt Truyện 11 Chương & NPC Thế Giới Mở (`v0.4.5`)
**Mục tiêu**: **Nhiệm Vụ Chính luôn chạy xuyên suốt mạch cốt truyện chính Đấu Phá Thương Khung (11 Chương / 96 mốc nguyên tác)** trên nền MMO (tiến trình riêng từng tài khoản lưu trên Server), kết hợp Nhiệm Vụ Phụ / Ủy Thác Săn Quái Thế Giới Mở.

1. **Hệ Thống Nhiệm Vụ Chính Theo Mạch Cốt Truyện (Per-Player Story Spine)**
   - [x] Đưa trọn bộ mạch cốt truyện 11 Chương (96 mốc từ `data/memory_campaign/quests_ch*.json` & 143 role hội thoại từ `dialogues_ch*.json`) thành **Tuyến Nhiệm Vụ Chính** mặc định của mỗi Đấu Giả qua `StoryQuestDirector`, lưu `main_quest_index`, `story_flags` & `completed_main_quests` bền vững trong `PersistenceStore`.
   - [x] Đặt **13 NPC nguyên tác & Ủy Thác** (`MmoNpcNode`) trên 3 khu vực Thế Giới Mở kèm dấu **`!` / `?` / `✦`** động theo tiến trình riêng của từng người chơi (hiển thị cả trên Tiểu Bản Đồ), tương tác bằng `[V]` mở **Hộp Thoại Nguyên Tác Tương Tác (`MmoDialogueOverlay`)** có chân dung HD, chạy chữ Typewriter & nút lựa chọn hành động.
   - [x] Tự động điều phối toàn bộ các mốc Boss Cốt Truyện vào **Phó Bản Cốt Truyện động (`story_<quest_id>`)** (hỗ trợ Solo hoặc bạn bè vào cùng phòng Co-op), hạ Boss lập tức hoàn tất mốc, trao thưởng & nối tiếp mạch truyện mượt mà.
2. **Nhiệm Vụ Phụ & Ủy Thác Thế Giới Mở (Song Song)**
   - [x] Tích hợp **Bảng Ủy Thác & Truy Nã lặp lại** (5 hợp đồng săn Sơn Lang, Sơn Trư, World Boss Sư Vương, Ác Đồ Hắc Ấn, World Boss Phạm Lăng) qua NPC Trưởng Lão Ủy Thác và Tab 2 cửa sổ `[J]` bên cạnh 6 mốc Hành Trình Thế Giới Mở và Tab 3 Tái Đấu 11 Boss Chương Co-op.

---

### ✅ Sprint 3 — Nghề Luyện Đan, Dị Hỏa, Tổ Đội & Kinh Tế Online (`v0.5`)
**Mục tiêu**: Hình thành vòng lặp kinh tế người chơi ↔ người chơi và chơi nhóm đúng chất MMORPG.

1. **Lò Luyện Đan Authoritative (`[L]`) & Dị Hỏa (`[H]`)**
   - [x] Port Mini-game Khống Hỏa `[L]` (`MmoAlchemyFlamesModal` + `MmoEconomyPartyService`: Server kiểm tra nguyên liệu & `SOUL`, tính tỷ lệ thành công theo `SOUL` + Dược Đỉnh + Hỏa Chủng + điểm Khống Hỏa, chế tạo đủ **36 Đan Phương Phẩm 1–10** kèm **Đan Văn Hoàn Mỹ** `+1` sản lượng).
   - [x] Tạo sự nghiệp **Luyện Đan Sư** (tăng vĩnh viễn `alchemist_soul_bonus` & danh hiệu *Nhất Phẩm → Đế Phẩm* qua luyện đan, tự động hoàn tất mốc cốt truyện luyện đan `q03`/`q42`).
   - [x] Xây dựng Panel Dị Hỏa `[H]`: tách biệt **Phàm Hỏa / Thú Hỏa / Phân Hỏa** (tinh luyện từ Ma Hạch hoặc rớt từ Boss *Sư Vương*) và **23 Bản Nguyên Dị Hỏa** (`#23 → #1`, rớt từ World Boss / Boss cốt truyện), trang bị tăng ATK, tỷ lệ Luyện Đan, bonus EXP & nhuộm màu VFX chiêu thức toàn Zone.

2. **Hệ Thống Tổ Đội (Party 2–4 Người — `[P]`)**
   - [x] RPC mời/chấp nhận/rời/đá khỏi Tổ Đội (`handle_party_invite/respond/leave/kick`); hiển thị **Party HUD Panel** real-time (2 Hz đồng bộ thanh HP & khu vực đồng đội) ngay trên màn hình chiến đấu.
   - [x] Chia sẻ EXP (**+15% bonus tổ đội**) + Vàng và tính chung tiến độ Ủy Thác / Nhiệm Vụ Tuyến A khi săn quái trong cùng Zone.
   - [x] Thêm kênh chat **`[Đội]`** (chuyển vòng `[Khu]` → `[Đội]` → `[TG]`).

3. **Giao Dịch 1-1 & Phòng Đấu Giá Online (`[U]`)**
   - [x] Giao dịch trực tiếp giữa 2 Đấu Giả (**khóa đồ 2 chiều** → tự động mở khóa cả 2 nếu một bên sửa đề nghị chống lừa tráo đồ → xác nhận → thực thi nguyên tử trên Server, ghi nhật ký `trade_audit.log` chống dupe).
   - [x] **Phòng Đấu Giá Mễ Đặc Nhĩ Online (`market.json` nguyên tử)**: ký gửi Đan Dược, Thảo Dược, Ma Hạch, Trang Bị (`item_uid`), Mua Đứt, khấu trừ thuế sàn **6%** (van xả vàng chống lạm phát).
   - [x] **Hộp Thư Offline (`Mailbox`)**: nhận Vàng bán đấu giá thành công (sau thuế 6%) và vật phẩm hoàn trả khi gỡ bán ngay cả khi người bán đã thoát game, chống nhận đúp.

---

### ✅ Sprint 4 — Phó Bản Co-op, Hội Thoại Hồi Ức Sâu & PvP Lôi Đài (`v0.6`)
**Mục tiêu**: Đẩy chiều sâu Endgame Co-op và PvP cạnh tranh.

1. **Phó Bản Tổ Đội Tách Phòng (Instanced Dungeons — `MmoEndgamePvpService`)**
   - [x] **Thiên Phần Luyện Khí Tháp Co-op (`tower_inst_<id>`)**: Tổ đội 1–4 người leo tầng vô tận trong phòng riêng, chọn 1 trong 3 **Chúc Phúc cuối tầng** (từ 8 Chúc Phúc cộng dồn), săn **Tinh Hỏa Năng** đổi Đá Cường Hóa / Đan Dược / Bảo Hộp Địa Phẩm & lưu kỷ lục `tower_best_floor`.
   - [x] **Tâm Ma Boss Rush Co-op (`bossrush_inst_<id>`)**: Tái đấu liên hoàn Boss từ kho **64 Boss** ở **3 độ khó** (*Thường 3 Boss / Ác Mộng 4 Boss / Đấu Tông 5 Boss*), chấm hạng **`C → SSS`** theo tốc độ, số lần ngã & HP còn lại.
   - [x] Tách phòng riêng cho **Kính Hồi Ức Viêm Đế** theo từng Tổ Đội (`mem_inst_<group>__<chXX>`) thay vì dùng chung 1 phòng `mem_chXX` toàn server, kèm tự động mở **Hộp Thoại nguyên tác đầu chương** (`MmoDialogueOverlay`).

2. **Luật PK Hoàn Chỉnh, Lôi Đài 1v1 & Cường Bảng (`[T]` & `[B]`)**
   - [x] Tại vùng `contest` (*Ma Thú Sơn Mạch*): nút bật/tắt cờ PK (`[B]` trên HUD & bảng `[T]`); hạ người chơi không bật PK sẽ tăng **Sát Khí (Tên Đỏ `☠[SÁT KHÍ xN]`)** đồng bộ ngoại hình toàn Zone, bị **Thành Vệ Ô Thản Thành** truy sát (dân thường an toàn) và có thể rửa Sát Khí (150 Vàng hoặc tự tiêu giảm).
   - [x] **Lôi Đài Tỷ Thí 1v1 (`arena_inst_<id>`)**: Gửi chiến thư 1v1 với chế độ **Cân Bằng Cảnh Giới (Equalized Stats: 1200 HP / 115 ATK / 28 DEF)** hoặc Thực Chiến, tính điểm **ELO chuẩn (`K = 32`)**, khôi phục chỉ số & thưởng Vàng + Đá Cường Hóa.
   - [x] **Bảng Xếp Hạng Cường Bảng Toàn Server (`[T]` Tab 4)**: Tổng hợp cả người chơi online & offline từ `PersistenceStore.accounts` theo 4 hạng mục (*Top Cảnh Giới · Top Tầng Thiên Phần Tháp · Top Chiến Lực · Top Lôi Đài ELO*).

---

### ✅ Sprint 5 — Tông Môn (Guild), Âm Thanh, Thời Tiết & Mở Rộng 15 Bản Đồ Quyển I (`v0.7`)
**Mục tiêu**: Mở rộng quy mô thế giới & đánh bóng cảm giác chơi ngang bản Offline `v1.4.0`.

1. **Hệ Thống Tông Môn / Thế Lực (Guild — `[G]` · `MmoGuildService`)**
   - [x] Thành lập Tông Môn (200 Vàng), mời / gia nhập / rời / trục xuất, phân cấp **Tông Chủ / Trưởng Lão / Đệ Tử**, đồng bộ thẻ tên **`【Tên Tông Môn】`** toàn Zone, kênh chat **`[Tông]`**, lưu nguyên tử vào `guilds.json` + `.bak`.
   - [x] Quỹ Tông Môn (quyên góp Vàng + thưởng Boss Bang) & nâng cấp **3 Phân Đường (Cấp 0 → 5)**: **Đan Đường** (*+4% Luyện Đan & +6% HP/cấp*), **Võ Đường** (*+5% ATK & +4% DEF/cấp*), **Ám Đường** (*+3% Bạo Kích & +6% EXP/cấp*) + **Phó Bản Boss Tông Môn (`guild_boss_<id>`)** toàn bang đánh chung.
2. **Đánh Bóng Client & Đồng Bộ Vật Lý**
   - [x] Tích hợp **`MmoAudioManager`** (22 BGM Ngũ Cung procedural theo từng địa vực + 24 SFX chiến đấu, tự bỏ qua khi chạy Dedicated Server headless) kèm bảng chỉnh âm lượng & nút Mute nhanh.
   - [x] Tích hợp **Tiểu Bản Đồ (`MmoMinimapWidget`)**, **Hậu Kỳ Post-FX 3.0 (`MmoScreenFxOverlay`)** (Vignette, Soft Bloom, Color Grading, Shockwave & Low-HP heartbeat) và **Thời Tiết Động (`MmoRegionalWeather`)** theo từng vùng (Mưa Huyết, Bão Cát, Tàn Lửa Tháp, Đom Đóm Rừng, Mây Vân Lam).
   - [x] Đồng bộ **va chạm Props / Tường (`MmoDatabase.resolve_prop_collisions`)** trực tiếp trên Dedicated Server 20 Hz chống đi xuyên vật cản.
3. **Mở Rộng Bản Đồ Thế Giới Mở (Quyển I — 15 Bản Đồ · `[M]`)**
   - [x] Kích hoạt trọn cụm **15 bản đồ Quyển I** (`MmoDatabase.open_world_zones_order`: *Ô Thản Thành, Tiêu Gia, Hậu Sơn, Phố Chợ Gia Liệt, Ma Thú Sơn Mạch, Huyền Nhai Động, Hang Sư Vương, Thác Mục Xà, Thạch Mạc Thành, Ốc Đảo Sa Mạc, Địa Huyệt Dung Nham, Thánh Thành Xà Nhân, Gia Mã Đế Đô, Đỉnh Vân Lam Sơn, Hắc Giác Vực*) nối Cổng Không Gian liên hoàn + **Bản Đồ 15 Vùng `[M]`** truyền tống 1 chạm.

---

### ✅ Sprint 6 — Scaling, Chống Hack, Công Cụ GM & Phát Hành `v1.0`
**Mục tiêu**: Sẵn sàng mở máy chủ ổn định cho cộng đồng 100–500+ người chơi.

- [x] **AOI Spatial Hash Grid (`512×512 px`)**: `MmoServerOpsService` chia bản đồ thành lưới ô `512×512 px`, chỉ broadcast Snapshot 20 Hz cho người chơi/quái trong phạm vi `5×5` ô quanh tầm nhìn (luôn giữ bản thân và World Boss).
- [x] **Phân Kênh (Channel 1 / 2 / 3)**: Tự động tách kênh khi Zone vượt `max_players_per_channel`, cô lập hiện diện & Snapshot theo `(zone_id, channel_id)`, hỗ trợ đổi kênh tức thời ngay trên HUD (`OptionButton`).
- [x] **Bảo mật & Chống phá hoại**: Rate-limit RPC (`45/s`), kiểm tra hợp lệ gói tin vector (`NaN`/`Inf`/biên độ), ghi nhật ký `gm_audit.log` và tự động lưu + ngắt kết nối client vi phạm đạt ngưỡng cảnh cáo.
- [x] **Công cụ GM & Giám Sát**: Lệnh `/stats`, `/announce`, `/spawn_boss`, `/tp`, `/kick`, `/ban`, `/unban` (lưu bền vững `admin.json` + `.bak` + `gm_audit.log`, hỗ trợ cờ `--gm=<username>`), khung **Giám Sát Máy Chủ Real-Time** (`CCU / TPS / RAM MB / Uptime / Kênh 1-3 / AOI`) ngay trong bảng Hệ Thống và Audit Log cho giao dịch (`trade_audit.log`).
- [x] **Đóng gói & Phát hành**: Tích hợp sẵn `export_presets.cfg` (**Windows Client `.exe`** + **Linux Dedicated Server Headless**), **Auto-Reconnect** 5 lần tự động nâng cấp phiên khi rớt mạng trên `main.gd`, cùng hướng dẫn đóng gói & triển khai VPS `systemd` chi tiết tại `docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md`.

---

### ✅ Bản Cập Nhật `v1.1` — Tách Hệ Thống Đấu Kỹ Riêng Theo 6 Hệ (57 Đấu Kỹ)
- [x] **Phân tách đồng đều 6 Hệ (`data/skills.json`)**: **27 Đấu Kỹ Dùng Chung** (gồm toàn bộ Tuyệt Kỹ Đế Giai & 23 Dị Hỏa Chương 10–11) + **đúng 5 Đấu Kỹ Riêng cho mỗi Hệ** (`Hỏa · Băng · Lôi · Phong · Độc · Mộc`, tổng `30` chiêu riêng, mở ở Cảnh Giới `1 / 2 / 4 / 6 / 8`).
- [x] **20 Icon Pixel-Art 56×56 PNG mới**: Tạo mới toàn bộ 20 icon riêng cho các chiêu Băng (5), Lôi (2), Phong (4), Độc (4), Mộc (5) đúng phong cách cổ phong viền đậm nền trong suốt.
- [x] **Cơ chế chiến đấu đặc thù từng Hệ trên Dedicated Server (`ZoneCombatSim` + `SkillVfxBurst`)**: Vỡ Băng ×1.45 & Băng Giáp phản làm chậm (*Băng*), Sét Nhảy Chuỗi 4 mục tiêu & +35% Bạo Kích (*Lôi*), +35% Tốc Độ / -30% CD & Lốc Xoáy (*Phong*), Chồng 5 tầng Độc & Kích nổ Sát Thương Chuẩn (*Độc*), Trói Chân / Hồi Máu & Khiên Tổ Đội / Phản 30% (*Mộc*).
- [x] **Bảo vệ 2 lớp & Di trú Save cũ**: Chặn gắn + chặn thi triển chiêu trái Hệ trên Server, bộ 4 chiêu khởi đầu riêng cho từng Hệ, tự động dọn chiêu trái Hệ với save cũ, cập nhật Lobby xem trước 5 chiêu riêng & bộ đếm tab `[K]`.

---

### ✅ Sprint 7 — Canon Expansion v2.0 (5 Quyển · 61 Bản Đồ · 180 Nhiệm Vụ · P0–P3)
**Mục tiêu**: Mở rộng trọn bộ thế giới **Đấu Phá Thương Khung** xuyên suốt **5 Quyển · 20 Arc · 1.648 chương** nguyên tác lên nền MMORPG Authoritative với 61 Bản Đồ phân tầng Làng/Up Quái/Boss, 130 Quái/Boss, 180 Nhiệm Vụ Chính (52 bước `kill_mobs`), 35 Ủy Thác, Dịch vụ NPC Làng, Mũi tên dẫn đường Minimap và đóng gói phát hành `v2.0.0.0`.

1. **P0 — Kinh Thánh Cốt Truyện & Kiến Trúc Dữ Liệu Canon Expansion (`docs/story_canon/` + `data/canon_expansion/`)**
   - [x] Hoàn thiện bộ **Master Story Bible** (`docs/story_canon/`): trọn bộ **5 Quyển · 20 Arc** (`207` phân cảnh xuyên suốt `1.648` chương), **4 Từ Điển Thực Thể** & **Báo Cáo Soát Lỗi Canon** (`00_Master_Index_Va_Timeline_1648_Chuong.md`, `99_Bao_Cao_Soat_Loi_Canon_Toan_Bo.md`).
   - [x] Thiết lập kiến trúc dữ liệu mở rộng chuẩn hóa theo 5 Quyển tại `data/canon_expansion/` (`maps/vol1..5_maps.json`, `enemies/vol1..5_enemies.json`, `quests/vol1..5_quests.json`, `pending_art_manifest.json`) được `MmoDatabase` nạp trực tiếp cho cả Client & Dedicated Server.

2. **P1 — 61 Bản Đồ Canon, 130 Quái/Boss, 180 Nhiệm Vụ Chính & 35 Ủy Thác**
   - [x] Xây dựng **61 Bản Đồ Thế Giới Mở Canon** phân tầng rõ ràng theo 3 nhóm chức năng: **22 Map Làng An Toàn (`0 quái` · Safe Zone)** + **20 Map Up Quái (Dã Ngoại / Contest)** + **19 Map Boss / PK** nối Cổng Không Gian liên hoàn từ Ô Thản Thành đến Đà Xá Cổ Đế Động Phủ & Song Đế Chi Uyên.
   - [x] Hoàn thiện **130 Quái & Boss Canon** phân bổ đủ 5 Quyển (quái thường, Tinh Anh, World Boss & Boss Cốt Truyện 4×2 anim sheet) đồng bộ AI, Aggro, Poise & Boss Phase trên `ZoneCombatSim`.
   - [x] Mở rộng tuyến **180 Nhiệm Vụ Chính Nguyên Tác** (`StoryQuestDirector`) xuyên suốt 5 Quyển · 20 Arc với **52 bước cày cấp `kill_mobs`** đan xen hội thoại NPC & Phó Bản Boss Cốt Truyện (`story_<quest_id>`), lưu bền vững theo từng tài khoản trong `accounts.json`.
   - [x] Triển khai **35 Hợp Đồng Ủy Thác** trải đều 5 Quyển cho vòng lặp săn quái, chia sẻ Tổ Đội, cày EXP / Vàng / Đá Cường Hóa.
   - [x] Lập sổ theo dõi tài nguyên mỹ thuật chờ bổ sung tại **`docs/story_canon/PENDING_ART_ASSETS.md`** & `data/canon_expansion/pending_art_manifest.json` (gắn 100% sprite fallback hợp lệ có sẵn trên đĩa kèm tint/scale để chạy mượt không lỗi ảnh).

3. **P2 — Dịch Vụ NPC Làng, Mũi Tên Dẫn Đường Minimap & Nâng Cấp UI/UX v2.0**
   - [x] Chuẩn hóa **Dịch vụ NPC Làng** trên toàn bộ **22 Map Làng An Toàn** (Hồi phục HP/Đấu Khí, Thương Nhân/Đan Dược, Lò Luyện Đan, Phòng Đấu Giá & Hộp Thư, Bảng Ủy Thác, Cổng Truyền Tống & NPC cốt truyện tương tác `[V]`).
   - [x] Tích hợp **Mũi tên dẫn đường trên Tiểu Bản Đồ (`MmoMinimapWidget`)** tự động chỉ hướng tới NPC nhiệm vụ, bãi quái `kill_mobs` hoặc Cổng chuyển vùng mục tiêu của mốc cốt truyện đang làm.
   - [x] Mở rộng **Bản Đồ Thế Giới `[M]`** quản lý & truyền tống nhanh 61 bản đồ theo 5 Quyển, kết hợp trọn bộ **57 Đấu Kỹ 6 Hệ** (`v1.1`).

4. **P3 — Kiểm Thử Tự Động, Tài Liệu v2.0 & Đóng Gói Phát Hành (`export_presets.cfg` v2.0.0.0)**
   - [x] Chạy kiểm thử tự động headless **`tests\run_mmo_smoke_test.bat`** và kiểm thử tích hợp live Dedicated Server + Client **`tests\run_mmo_live_test.bat`** xác minh trọn bộ 61 bản đồ, 130 quái/boss, 180 nhiệm vụ chính, 35 ủy thác & vòng lặp mạng ENet.
   - [x] Nâng cấp **`export_presets.cfg`** lên **`v2.0.0.0`** (`file_version="2.0.0.0"`, `product_version="2.0.0.0"`, `file_description="Đấu Phá Thương Khung MMORPG Client v2.0 Canon"`, `copyright="DauPhaMMO v2.0"`), kiểm tra `include_filter` chứa `*.json` phủ trọn `data/canon_expansion/**/*.json` và giữ nguyên `exclude_filter="tests/*,docs/*,builds/*,data_*/*"`.
   - [x] Cập nhật đồng bộ toàn bộ tài liệu phát hành `v2.0`: `README.md`, `docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md` và `docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md`.

---

### ✅ Bản Cập Nhật `v2.1` — Nhóm 2: MMO UX (Cửa Hàng Làng Q1–Q5 · Khám Phá Bản Đồ · World Boss Tracker · Auto-Farm `[Z]`)
**Mục tiêu**: Hoàn thiện trải nghiệm cày cuốc & khám phá thế giới mở 5 Quyển theo đúng nhịp MMORPG.

1. **Cửa Hàng Làng Phân Tầng Q1–Q5 (`VILLAGE_SHOP_TIERS` · `MmoVillageShopModal`)**
   - [x] Khai báo danh mục thương phẩm phân tầng Quyển 1 → Quyển 5 trên `MmoDatabase` (`get_village_shop_catalog`, `get_village_shop_item`).
   - [x] Mở giao diện **`MmoVillageShopModal`** trực tiếp tại NPC Thương Nhân trên 22 Map Làng; xử lý mua vật phẩm authoritative qua RPC `request_shop_buy` / `rpc_server_shop_buy` → `ZoneCombatSim.handle_shop_buy()`.

2. **Khám Phá Bản Đồ (`visited_zones`) & Cổng Tiến Độ Truyền Tống `[M]`**
   - [x] Lưu trường `visited_zones` (khởi đầu với `mmo_o_than_thanh`) bền vững trong `PlayerProfile` (`to_dict` / `from_dict`) và tự ghi nhận khi người chơi đặt chân vào các vùng Thế Giới Mở (`on_player_entered_zone`).
   - [x] Kiểm soát truyền tống nhanh từ Bản Đồ Thế Giới `[M]` qua `MmoDatabase.is_zone_unlocked_for_profile()` trực tiếp trong `NetworkManager._server_move_player_to_zone()`; trả thông báo khóa khi chưa đủ tiến độ/chưa khám phá, đồng thời giữ ngoại lệ cho Cổng Không Gian, Phó Bản, Story Warp và lệnh GM `/tp`.

3. **Bảng Theo Dõi World Boss 5 Quyển & Thông Báo Hồi Sinh (Respawn Broadcast)**
   - [x] Xây dựng `ZoneCombatSim.get_world_boss_board()`, `_tick_world_boss_timers()` và RPC `request_world_boss_board` / `world_boss_board_updated` đồng bộ trạng thái sống/đếm ngược hồi sinh khi đăng nhập và theo thời gian thực.
   - [x] Phát **Respawn Broadcast** toàn máy chủ khi World Boss tái xuất và hiển thị trực quan trên Tab 2 **`☠ World Boss 5 Quyển`** trong `MmoGuildWorldModal`.

4. **Treo Máy Auto-Farm Thông Minh (`[Z]` — Độc Quyền 20 Map Up Quái)**
   - [x] Gắn phím tắt **`[Z]`** (`toggle_auto_farm`) với tín hiệu `auto_farm_state_changed(enabled, status_text)`.
   - [x] Khóa nghiêm ngặt phạm vi hoạt động **chỉ trên 20 Map Up Quái (Grind Maps)** — tự động từ chối / dừng Auto-Farm tại 22 Map Làng an toàn và 19 Map Boss/PK để giữ cân bằng săn Boss và PvP.

---

### ✅ Bản Cập Nhật `v2.2` — Nhóm 3: Endgame Liên Tông (8 Bạn Đồng Hành · Công Thành 4 Thành Trì · 12 Thành Tựu & 6 Khung Chân Dung)
**Mục tiêu**: Mở rộng chiều sâu sưu tầm Endgame, chiến tranh lãnh địa giữa các Tông Môn và hệ thống danh vọng lâu dài.

1. **8 Bạn Đồng Hành & Khôi Lỗi Mở Khóa 100% Từ Boss (`COMPANION_DEFS` · Phím `[C]`)**
   - [x] Thiết kế **8 Bạn Đồng Hành / Khôi Lỗi** xuyên suốt 5 Quyển (**tuyệt đối chỉ mở khóa khi hạ Boss tương ứng, không bán bằng Vàng**):
     * **Q1**: *Thất Thải Thôn Thiên Mãng* (`comp_that_thai_mang`), *Tiểu Tử Tinh Dực Sư* (`comp_tieu_tu_tinh_su`)
     * **Q2**: *Địa Yêu Khôi* (`comp_dia_yeu_khoi`)
     * **Q3**: *Kim Sắc Thiên Yêu Khôi* (`comp_thien_yeu_khoi`), *Ách Nan Độc Linh* (`comp_tieu_y_tien_doc`)
     * **Q4**: *Bắc Vương Khôi Lỗi* (`comp_bac_vuong_khoi`), *Tịnh Liên Hỏa Linh* (`comp_tinh_lien_hoa_linh`)
     * **Q5**: *Thái Hư Cổ Long Hoàng · Tử Nghiên* (`comp_tu_nghien_co_long`)
   - [x] Tự động mở khóa qua `ZoneCombatSim.on_boss_killed_companion_unlock()`, kiểm duyệt sở hữu nghiêm ngặt khi trang bị qua `handle_equip_companion()`, cộng **Buff chỉ số bị động** (`atk_pct`, `hp_pct`, `def_pct`, `soul_pct`, `crit_add`) trong `PlayerProfile.recalc_stats()`, tung **đòn hỗ trợ chiến đấu authoritative phía Server** (`_tick_companions`) và **đồng bộ ngoại hình bay/đi theo nhân vật live** toàn Zone (`to_appearance_dict()`).

2. **Công Thành Lãnh Địa Tông Môn (`TERRITORY_DEFS` · `MmoGuildService` · `[G]` Tab 0)**
   - [x] Khai báo **4 Thành Trì biểu tượng Q1–Q5**: *Gia Mã Thành* (`terr_gia_ma_thanh`), *Hắc Ấn Thành* (`terr_hac_an_thanh`), *Tinh Vẫn Giới* (`terr_tinh_van_gioi`) và *Thiên Phủ Thành* (`terr_thien_phu_thanh`) kèm Phó Bản chiến trường động `territory_war_<tid>` (tự đưa về vùng an toàn nếu thoát giữa trận khi đăng nhập lại).
   - [x] Triển khai luồng công thành authoritative (`request_enter_territory_war` → `handle_enter_territory_war` → `on_territory_boss_killed`), lưu **quyền sở hữu vĩnh viễn** vào `PersistenceStore.territories` trong `guilds.json`, thưởng Quỹ Tông Môn, cộng **Buff Lãnh Địa toàn Tông Môn** (`get_member_guild_bonuses`) và đồng bộ `territories_updated` lên Tab 0 **`🏯 Tông Môn & Công Thành [G]`**.

3. **12 Thành Tựu, Danh Hiệu Động & 6 Khung Chân Dung (`MmoCompanionAchieveModal` · Phím `[C]`)**
   - [x] Gắn phím tắt **`[C]`** (`toggle_companion_achieve`) mở **`MmoCompanionAchieveModal`** quản lý Bạn Đồng Hành, Thành Tựu, Danh Hiệu & Khung Chân Dung.
   - [x] Triển khai **12 Thành Tựu** (`ACHIEVEMENT_DEFS`, đánh giá tự động qua `ZoneCombatSim.evaluate_achievements()` theo các mốc cảnh giới, khám phá bản đồ, World Boss, đồng hành, công thành...), tự động trao Vàng, Đá Cường Hóa, **Danh Hiệu Động** (`request_equip_title`) và **6 Khung Chân Dung (`AVATAR_FRAME_DEFS`)** đồng bộ ngoại hình live (`active_frame_id` trong `to_appearance_dict()`, `request_equip_frame`): `frame_default`, `frame_dau_vuong`, `frame_boss_hunter`, `frame_companion_master`, `frame_guild_conqueror`, `frame_viem_de`.

---

### ✅ Kiểm Thử Tự Động (Suites 1–15 + Live Multi-Process ENet) & Hoàn Thiện Mỹ Thuật Phase P2
- [x] **Bộ Kiểm Thử Headless Suites 1–15 (`tests\run_mmo_smoke_test.bat`)**: Xác minh toàn bộ hợp đồng dữ liệu & logic Server từ Sprint 1 → v2.0 Canon Expansion + toàn bộ **v2.1** (Cửa Hàng Làng Q1–Q5, `visited_zones` & Cổng tiến độ `[M]`, World Boss Tracker, Auto-Farm) và **v2.2** (8 Bạn Đồng Hành mở khóa từ Boss, Công Thành 4 Thành Trì lưu bền vững, 12 Thành Tựu / Danh Hiệu / 6 Khung Chân Dung).
- [x] **Kiểm Thử Tích Hợp Live Multi-Process ENet (`tests\run_mmo_live_test.bat`)**: Xác minh thực chiến Dedicated Server + nhiều tiến trình Client kết nối UDP/ENet, chuyển vùng, Cổng tiến độ, Dịch vụ NPC Làng, `kill_mobs` và đồng bộ mạng thời gian thực.
- [x] **Hoàn Thiện 100% Mỹ Thuật Phase P2 (`docs/story_canon/PENDING_ART_ASSETS.md`, commit `c1c374a`)**: Đã hoàn thiện **`86/86` thực thể (`ready`: `43/43` NPC + `43/43` Quái/Boss, `0` chờ vẽ)**; `data/canon_expansion/pending_art_manifest.json` trống hoàn toàn (`0` pending).
- [x] **Đồng Bộ Tài Liệu `v2.2`**: Cập nhật đầy đủ `README.md` và `docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md` (phím `[Z]`, `[C]`, `[G]`, `[M]`, `[V]`, Suites 1–15 + Live ENet).

---

### ✅ Bản Cập Nhật `v2.2.1` — Hotfix & Đồng Bộ (Khởi Đầu Nguyên Tác · Khóa Bản Đồ 180 Mốc · Mỹ Thuật 86/86)
**Mục tiêu**: Đưa người chơi mới vào đúng điểm khởi đầu cốt truyện nguyên tác và đồng nhất tuyệt đối luật mở khóa bản đồ 180 mốc trên mọi giao diện lẫn cổng vật lý.

- [x] **Khởi đầu tài khoản mới tại Map #1 Tiêu Gia Trạch Viện (`v1_lang_tieu_gia`, commit `002c3f4`)**: `PlayerProfile` & `NetworkManager._create_fresh_profile()` đặt nhân vật mới lập vào trực tiếp `v1_lang_tieu_gia` (`0` quái, NPC Nạp Lan Yên Nhiên mang dấu `[!]`) và xếp `v1_lang_tieu_gia` đứng đầu trên Bản Đồ Thế Giới `[M]`.
- [x] **Mở khóa chặt 61+ Bản Đồ theo 180 Mốc Nhiệm Vụ Chính (Phương án 1, commit `3a8a3dc`)**: Đồng nhất quy tắc `is_zone_unlocked_for_profile()` trên **Cổng Không Gian vật lý** (chặn & đẩy nhẹ ra ngoài mép cổng), **Bản Đồ Thế Giới `[M]`**, **Bảng World Boss**, **HUD** và cả chế độ **Host Listen Server** (không tự miễn khóa khi chơi thường); mở khóa vĩnh viễn sau khi đã đặt chân (`visited_zones`).
- [x] **Bổ sung lệnh GM `/unlock_maps [tên_người_chơi]`**: Cho phép GM chủ động bật/tắt cờ `gm_unlock_all_maps` mở tự do toàn bộ bản đồ cho mục đích kiểm thử/sự kiện và ghi nhận `gm_audit.log`.
- [x] **Đóng sổ Mỹ Thuật Phase P2 (`86/86` ready, commit `c1c374a`)**: Hoàn thiện 100% `43/43` NPC + `43/43` Quái/Boss Canon (0 pending).

---

### ✅ Bản Cập Nhật `v2.3` — Cân Bằng Endgame, Bảo Mật, Dirty-Save & Dữ Liệu Canon
**Mục tiêu**: Gia cố bảo mật vận hành VPS công cộng, tối ưu hiệu năng ghi đĩa Dedicated Server ở CCU cao, chuẩn hóa dữ liệu cảnh giới R10/R12 và nâng cấp cân bằng Endgame + Công Thành Chiến GvG thực thụ.

1. **Tăng Cường Bảo Mật Vận Hành & Truyền Tải (`NetworkManager` · `MmoServerOpsService` · `main.gd`)**
   - [x] **Gỡ bỏ cơ chế tự động cấp quyền GM cho `admin`/`gm`**: Quyền GM trên Dedicated Server nay **bắt buộc** khai báo tường minh qua cờ **`--gm=<username>`** hoặc trường `gm_accounts` trong `admin.json` (Listen Server cục bộ chỉ giữ quyền Host `peer_id == 1`).
   - [x] **Khóa Chống Brute-Force Đăng Nhập (Auth Lockout)**: Chặn đoán mật khẩu liên tiếp — quá **5 lần sai trong 120 giây** tự động khóa tạm đăng nhập **60 giây** và ghi nhật ký bảo mật `gm_audit.log`.
   - [x] **Tùy Chọn Mã Hóa Kênh Truyền DTLS**: Hỗ trợ cờ khởi chạy **`--dtls-cert=<path>`** và **`--dtls-key=<path>`** mã hóa lưu lượng ENet/UDP khi triển khai Dedicated Server trên VPS công cộng.

2. **Tối Ưu Lưu Trữ & Chuẩn Hóa Dữ Liệu Cảnh Giới (`PersistenceStore` · `PlayerProfile` · `realms.json`)**
   - [x] **Dirty-Flag Batched Persistence (Chu Kỳ 3 Giây trên Dedicated Server)**: Đánh dấu bẩn (`dirty`) các tài khoản có thay đổi trạng thái và gom xả ghi nguyên tử xuống `accounts.json` định kỳ mỗi **3 giây** giảm áp lực I/O đĩa khi đông người chơi (vẫn xả đĩa ngay khi thoát game, kick/ban hoặc tắt Server).
   - [x] **Chuẩn Hóa `max_stage` Cảnh Giới R10/R12**: Sửa logic tăng cấp/đột phá tôn trọng đúng `max_stage` trong `data/realms.json` (**Bán Thánh R10** tối đa `3` Bậc, **Viêm Đế / Đấu Đế R12** tối đa `1` Cực Hạn).

3. **Cân Bằng Động Endgame & Công Thành Chiến GvG (`MmoEndgamePvpService` · `MmoGuildService` · `ZoneCombatSim`)**
   - [x] **Dynamic Scaling cho Endgame**: Tính toán độ khó & chỉ số động cho **Thiên Phần Luyện Khí Tháp Co-op**, **Tâm Ma Boss Rush**, **Boss Tông Môn** và **4 Thủ Thành Hộ Thú Công Thành Chiến** theo cảnh giới/đội hình tham chiến.
   - [x] **Công Thành Chiến GvG (`zone_type = "territory_war"`) & Khiên Bảo Hộ Chiếm Thành**: Cho phép **Guild-vs-Guild PvP** trực tiếp giữa các Tông Môn đối địch trong phó bản `territory_war_<id>` (**miễn sát thương đồng minh cùng Tông Môn/Tổ Đội**, **không tăng Sát Khí / PK Karma**) và kích hoạt **Khiên Bảo Hộ Chiếm Thành (Capture Shield)** sau khi chiếm lĩnh Thành Trì (lưu bền vững trong `guilds.json`).

4. **Đóng Gói Phát Hành & Đồng Bộ Tài Liệu `v2.3.0.0`**
   - [x] Nâng cấp **`export_presets.cfg`** lên **`v2.3.0.0`** (`file_version="2.3.0.0"`, `product_version="2.3.0.0"`, `file_description="Đấu Phá Thương Khung MMORPG Client v2.3 Canon"`, `copyright="DauPhaMMO v2.3"`) kèm biểu tượng `application/icon="res://icon.ico"`, giữ nguyên `include_filter` (`*.json`) & `exclude_filter="tests/*,docs/*,builds/*,data_*/*"`.
   - [x] Đồng bộ toàn diện 4 tài liệu chính lên **`v2.3`**: `README.md`, `docs/01_Kien_Truc_MMORPG_DauPhaMMO.md`, `docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md` và `docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md`.
