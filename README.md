# Đấu Phá Thương Khung Online — `DauPhaMMO` (v2.0 Canon Expansion — Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập hoàn chỉnh (**`mmo-v2.0 Canon Expansion`** — trọn bộ Sprint 1 → Sprint 7: **5 Quyển · 20 Arc · 61 Bản Đồ Canon · 130 Quái/Boss · 180 Nhiệm Vụ Chính · 35 Ủy Thác · 57 Đấu Kỹ 6 Hệ**), tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`):

* **Bản Mở Rộng Nguyên Tác `v2.0 Canon Expansion` (Sprint 7 — 5 Quyển · 20 Arc · 1.648 Chương)**:
  * **61 Bản Đồ Thế Giới Mở Canon (`[M]` — 5 Quyển · 20 Arc)** chia 3 tầng rõ rệt từ *Gia Mã Đế Quốc → Hắc Giác Vực & Già Nam → Trung Châu Phong Vân → Viễn Cổ Bát Tộc & Bồ Đề Hóa Thánh → Cổ Đế Động Phủ & Song Đế Chi Chiến*:
    * **22 Map Làng An Toàn (`0 quái` · Safe Zone)**: Tích hợp đầy đủ **Dịch vụ NPC Làng** (Hồi Phục HP/Đấu Khí, Thương Nhân/Đan Dược, Lò Luyện Đan, Phòng Đấu Giá & Hộp Thư, Bảng Ủy Thác, Truyền Tống & NPC cốt truyện) đảm bảo khu vực an toàn tuyệt đối cho giao thương và hồi sức.
    * **20 Map Up Quái (Dã Ngoại / Contest)**: Phân tầng cảnh giới liên hoàn xuyên suốt 5 Quyển cho luyện cấp, săn Ma Hạch, hái dược và hoàn thành chuỗi nhiệm vụ săn quái.
    * **19 Map Boss / PK (World Boss · Chiến Trường · Free PK)**: Nơi xuất hiện Boss nguyên tác, chiến trường tranh đoạt tài nguyên và khu vực PvP/PK căng thẳng.
  * **130 Quái & Boss Canon** (`data/canon_expansion/enemies/vol1_enemies.json` → `vol5_enemies.json`): Đồng bộ đầy đủ quái thường, Tinh Anh, World Boss & Boss Cốt Truyện (4×2 animation sheet, Aggro, Poise/Stagger, đa Phase & Boss Hazard trên Dedicated Server Authoritative).
  * **180 Nhiệm Vụ Chính Nguyên Tác (52 Bước Cày Cấp `kill_mobs`) & 35 Ủy Thác (`[J]` / `[V]`)**:
    * Xuyên suốt **5 Quyển · 20 Arc** (`data/canon_expansion/quests/vol1_quests.json` → `vol5_quests.json`), mỗi tài khoản lưu tiến trình riêng vĩnh viễn trên Server (`main_quest_index`, `story_flags`, `completed_main_quests`).
    * Đan xen **52 bước cày cấp `kill_mobs`**, tương tác `[V]` với NPC nguyên tác có dấu **`!` / `?` / `✦`**, mở **Hộp Thoại Nguyên Tác** và khiêu chiến trực tiếp **Phó Bản Boss Cốt Truyện (`story_<quest_id>`)**.
    * Song song **35 Hợp Đồng Ủy Thác** trải đều 5 Quyển giúp cày Vàng, EXP, Đá Cường Hóa và chia sẻ tiến độ khi đi Tổ Đội.
  * **Mũi Tên Dẫn Đường Minimap & Dịch Vụ NPC Làng**:
    * **Mũi tên dẫn đường trên Tiểu Bản Đồ (`MmoMinimapWidget`)** tự động chỉ hướng tới NPC nhiệm vụ, bãi quái `kill_mobs` hoặc Cổng Không Gian mục tiêu của mốc cốt truyện hiện tại.
    * **Dịch vụ NPC Làng** chuẩn hóa trên toàn bộ 22 Map Làng giúp Đấu Giả hồi phục nhanh, mua sắm, luyện đan, giao dịch, nhận/trả Ủy Thác và bám sát mạch truyện chỉ với phím `[V]`.
  * **Sổ Theo Dõi Tài Nguyên Mỹ Thuật (`PENDING_ART_ASSETS.md`)**: Toàn bộ thực thể mở rộng v2.0 đã có sprite fallback 100% hợp lệ trên đĩa (kèm tint/scale phân biệt) để vận hành ổn định không lỗi ảnh; danh sách quái/Boss & NPC chờ vẽ pixel-art riêng được quản lý tập trung tại [docs/story_canon/PENDING_ART_ASSETS.md](docs/story_canon/PENDING_ART_ASSETS.md) và `data/canon_expansion/pending_art_manifest.json`.

* **Hệ Thống 57 Đấu Kỹ Phân Tách 6 Hệ (`v1.1 → v2.0`)**:
  * **27 Đấu Kỹ Dùng Chung (`shared`)**: Thể Thuật, Âm Ba, Cổ Tộc Đế Ấn Quyết, Quyền Năng Không Gian, Linh Hồn Kỹ, Bí Pháp Phần Viêm Cốc & trọn bộ **Tuyệt Kỹ Đế Giai / 23 Dị Hỏa**.
  * **Đúng 5 Đấu Kỹ Riêng / Hệ (`6 × 5 = 30` chiêu, kèm 20 icon pixel-art mới & VFX riêng)**: *Hỏa* (Hỏa Liên/Phân Thân/Hỏa Thuẫn), *Băng* (Làm Chậm/Băng Giáp/Vỡ Băng ×1.45/Băng Hà Trận), *Lôi* (Sét Nhảy Chuỗi/Lóe Biến/+35% Bạo/Kim Khôi Trận), *Phong* (Kiếm Khí/+35% SPD -30% CD/Đại Lốc Xoáy/Phong Cực Lạc Nhật), *Độc* (Chồng 5 tầng Độc/Độc Vụ/Kích Nổ Sát Thương Chuẩn/Ách Nan Độc Thể), *Mộc* (Trói Chân/Hồi Máu & Khiên Tổ Đội/Phản 30%/Trường Sinh Quyết).

* **Tối Ưu Tải, Phân Kênh, Bảo Mật, Công Cụ GM & Phát Hành Production (`v1.0 → v2.0`)**:
  * **AOI Spatial Hash Grid (`512×512 px`)**: Server chỉ gửi Snapshot 20 Hz cho người chơi/quái trong phạm vi `5×5` ô quanh tầm nhìn (luôn giữ bản thân & World Boss).
  * **Phân Kênh (`Channel 1 / 2 / 3`)**: Tự động cân bằng tải kênh khi vào Zone & cho phép đổi kênh 1 chạm ngay trên góc phải HUD.
  * **Chống Phá Hoại & Rate-Limit RPC**: Chặn spam gói tin (`45 RPC/s`), lọc vector di chuyển bất thường (`NaN`/`Inf`), ghi `gm_audit.log` & tự ngắt kết nối client vi phạm.
  * **Bộ Lệnh GM & Giám Sát Real-Time**: `/stats`, `/announce`, `/spawn_boss`, `/tp`, `/kick`, `/ban`, `/unban` (lưu `admin.json` bền vững, hỗ trợ `--gm=<username>`), kèm khung theo dõi **CCU · TPS · RAM · Uptime · Kênh 1-3 · AOI** ngay trong bảng Hệ Thống (`📊 Server`).
  * **Auto-Reconnect & Đóng Gói VPS (`v2.0.0.0`)**: Tự động thử kết nối lại tối đa 5 lần khi rớt mạng đột ngột; tích hợp sẵn `export_presets.cfg` (**Windows Client `.exe` v2.0.0.0** + **Linux Headless Dedicated Server** đóng gói kèm trọn bộ `data/canon_expansion/**/*.json`) & hướng dẫn triển khai VPS Linux `systemd`.

* **Tông Môn `[G]`, Âm Thanh 22 BGM, Thời Tiết Động & Post-FX 3.0**:
  * **Tông Môn / Thế Lực (`[G]`)**: Khai tông lập phái, phân cấp *Tông Chủ · Trưởng Lão · Đệ Tử*, thẻ tên **`【Tên Tông Môn】`** live, kênh chat **`[Tông]`**, Quỹ Bang & nâng cấp **3 Phân Đường** (*Đan Đường · Võ Đường · Ám Đường* cấp 0→5 buff toàn bang) + **Phó Bản Boss Tông Môn** đánh chung.
  * **Đồng Bộ Vật Lý & Đánh Bóng Client**: Đồng bộ **va chạm Props/Tường trên Dedicated Server** trên toàn bộ 61 Bản Đồ; `MmoAudioManager` (**22 bản BGM ngũ cung + 24 SFX** tổng hợp trực tiếp), **Thời Tiết Động** theo vùng (*Bão Cát, Mưa Huyết, Tàn Lửa, Đom Đóm, Mây Vân Lam*) & **Post-FX 3.0** (*Vignette, Soft Bloom, Color Grading, Shockwave & Low-HP pulse*).

* **Phó Bản Co-op Tách Phòng, Cờ PK/Sát Khí, Lôi Đài 1v1 ELO & Cường Bảng (`[T]` / `[B]`)**:
  * **Thiên Phần Luyện Khí Tháp Co-op (`tower_inst_*`)**: Solo hoặc Tổ đội 2–4 người leo tầng vô tận trong phòng riêng, chọn 1 trong 3 **Chúc Phúc cuối tầng** (từ 8 Chúc Phúc cộng dồn), săn **Tinh Hỏa Năng** đổi Đá Cường Hóa / Đan / Bảo Hộp Địa Phẩm.
  * **Tâm Ma Boss Rush Co-op (`bossrush_inst_*`)**: Tái đấu liên hoàn Boss ở 3 độ khó (*Thường / Ác Mộng / Đấu Tông*), chấm hạng **`C → SSS`** theo tốc độ, số lần ngã & HP còn lại.
  * **Kính Hồi Ức Tách Phòng Tổ Đội (`mem_inst_*`)**: Mỗi Tổ Đội mở phòng riêng kèm Hộp Thoại nguyên tác đầu chương.
  * **Cờ PK (`[B]`), Sát Khí (Tên Đỏ) & Thành Vệ**: Tại vùng Tranh Đoạt bật cờ PK để PvP; hạ người không bật PK sẽ hóa **Tên Đỏ (`☠[SÁT KHÍ xN]`)** và bị **Thành Vệ** truy sát (có thể rửa Sát Khí).
  * **Lôi Đài 1v1 (`arena_inst_*`) & Cường Bảng Toàn Server**: Thách đấu 1v1 hỗ trợ **Cân Bằng Cảnh Giới (Equalized Stats)**, tính **ELO (`K=32`)**, kèm **Cường Bảng 4 hạng mục** (*Cảnh Giới · Thiên Phần Tháp · Chiến Lực · Lôi Đài ELO*) tổng hợp toàn bộ người chơi online & offline trên Server DB!

* **Nghề Luyện Đan `[L]`, 28 Hỏa Chủng `[H]`, Tổ Đội `[P]` & Kinh Tế Online `[U]`**:
  * **Lò Luyện Đan Authoritative (`[L]`)**: Mini-game Khống Hỏa chế **36 Đan Phương Phẩm 1–10**, đạt **Đan Văn Hoàn Mỹ** (`+1` sản lượng), tăng vĩnh viễn `SOUL` Luyện Đan Sư (*Nhất Phẩm → Đế Phẩm*).
  * **28 Dị Hỏa / Thú Hỏa (`[H]`)**: Tinh luyện Thú Hỏa từ Ma Hạch hoặc thu phục Bản Nguyên Dị Hỏa từ Boss, cộng ATK/Luyện Đan/EXP & nhuộm màu hiệu ứng Đấu Kỹ toàn Zone.
  * **Tổ Đội 2–4 Người (`[P]`)**: Mời/chấp nhận/rời/đá, thanh HP đồng đội real-time trên HUD, chia sẻ **+15% EXP**, Vàng & tiến độ săn quái cùng Zone, kênh chat **`[Đội]`**.
  * **Giao Dịch 1-1 & Phòng Đấu Giá Mễ Đặc Nhĩ (`[U]`)**: Giao dịch trực tiếp khóa 2 chiều nguyên tử chống tráo đồ/dupe (`trade_audit.log`); Phòng Đấu Giá ký gửi vật phẩm/trang bị (thuế sàn **6%** xả vàng) & **Hộp Thư Offline** nhận tiền bán hàng ngay cả khi đã thoát game.

* **Đấu Kỹ & Giao Diện Chuẩn MOBA**: Đánh thường `[LMB]` **Combo 3 nhịp** + trọn bộ **57 Đấu Kỹ 6 Hệ Authoritative**, HUD Tiên Hiệp có Chân Dung, thanh HP Delayed Trail + Hộ Thuẫn, Dải Buff đếm ngược, **Tiểu Bản Đồ Real-Time có Mũi Tên Dẫn Đường**, Thanh Chiêu Thức icon thật + Tooltip nổi, bảng `[I]` 10 ô trang bị đồng bộ ngoại hình live (Vũ Khí/Cánh/Giáp/Đỉnh Lô) & bảng `[K]` lọc kỹ năng theo Hệ.

## 1. Cách Chạy Thử 2 Người Chơi Trên Cùng 1 Máy
1. Nhấp đúp **`CHAY_SERVER.bat`** để bật Dedicated Server headless (UDP/ENet cổng `24560`, 20 Hz Authoritative, tự động lưu dữ liệu tài khoản vào `user://dauphammo_server_db/`).
2. Nhấp đúp **`CHAY_CLIENT.bat`** 2 lần để mở 2 cửa sổ Đấu Giả:
   * Chọn chế độ **Đăng Ký** (tạo tài khoản mới lưu vĩnh viễn), **Đăng Nhập** (vào lại nhân vật đã lưu) hoặc **Chơi Nhanh (Khách)**, rồi bấm **Vào Server** (hoặc **Tạo Phòng Host** ở 1 máy, máy kia **Vào Server** `127.0.0.1:24560`).
3. **Phím điều khiển**:
   * `WASD` / Mũi tên: Di chuyển · `Space`: Lướt
   * `Chuột trái (LMB)`: Đánh thường Combo 3 nhịp hướng chuột
   * `Q / E / R / F`: 4 Đấu Kỹ đang lắp (tùy chỉnh trong bảng `[K]`)
   * `I`: Mở bảng **Túi Đồ & Trang Bị 10 Ô** (mặc/tháo 10 ô, cường hóa `+0→+15`, khảm **3 Ma Hạch** vào Vũ Khí, phân rã đồ lấy Đá Cường Hóa, uống đan dược) — Vũ Khí, Cánh, Giáp, Áo Choàng, Đỉnh Lô đồng bộ ngoại hình tức thì tới mọi người chơi cùng khu vực!
   * `K`: Mở bảng **Đấu Kỹ (57 chiêu · 6 Hệ)** để lọc kỹ năng Dùng Chung / Riêng Hệ & gán vào 4 phím `Q / E / R / F`
   * `1 / 2`: Phím nhanh uống **Hồi Khí Đan** (HP) / **Tụ Khí Tán** (Đấu Khí)
   * `J` (hoặc `V` gần NPC Làng / NPC có dấu `!`/`?`/`✦`): Mở bảng **Nhiệm Vụ Chính 180 Mốc (5 Quyển · 20 Arc · 52 bước `kill_mobs`) · 35 Ủy Thác · Tái Đấu Boss**, sử dụng **Dịch vụ NPC Làng** hoặc theo **Mũi tên dẫn đường trên Minimap** tới mục tiêu kế tiếp
   * `L`: Mở **Lò Luyện Đan Sư** (Mini-game Khống Hỏa — nhấn `Space` đẩy nhiệt giữ trong vùng xanh chế 36 Đan Phương Phẩm 1–10)
   * `H`: Mở bảng **28 Dị Hỏa / Thú Hỏa** (tinh luyện Thú Hỏa từ Ma Hạch, chuyển đổi Hỏa Chủng tăng chỉ số & màu chiêu thức)
   * `P`: Mở bảng **Tổ Đội (2–4 người)** & **Giao Dịch 1-1** (mời Đấu Giả online, khóa đồ 2 chiều chống dupe)
   * `U`: Mở **Phòng Đấu Giá Mễ Đặc Nhĩ** (thuế 6%) & **Hộp Thư Offline** (nhận vàng bán hàng kể cả khi đã thoát game)
   * `T`: Mở bảng **Thiên Phần Tháp Co-op · Tâm Ma Boss Rush (C→SSS) · Lôi Đài 1v1 ELO · Cường Bảng Toàn Server**
   * `B`: Bật/tắt nhanh **Cờ PK** tại vùng Tranh Đoạt (hạ người không bật PK sẽ tăng Sát Khí / Tên Đỏ)
   * `G`: Mở bảng **Tông Môn** (thành lập/mời, phân cấp, Quỹ & 3 Phân Đường, Boss Tông Môn)
   * `M`: Mở **Bản Đồ Thế Giới 61 Vùng Canon (5 Quyển: 22 Làng · 20 Up Quái · 19 Boss/PK)** (truyền tống nhanh) & Cài đặt **Âm Thanh / Post-FX**
   * `Enter`: Mở / gửi Chat (`[Khu]`, `[Đội]`, `[Tông]` hoặc `[TG]`, có bong bóng chat trên đầu)

## 2. Kiểm Thử Tự Động
* **`tests\run_mmo_smoke_test.bat`**: Kiểm thử headless toàn bộ dữ liệu **Canon Expansion v2.0** (61 Bản Đồ Canon gồm 22 Làng / 20 Up Quái / 19 Boss/PK, 130 Quái/Boss, 180 Nhiệm Vụ Chính với 52 bước `kill_mobs`, 35 Ủy Thác, 57 Đấu Kỹ 6 Hệ), Persistence/Auth, Trang bị 10 ô + Cường hóa + Khảm Ma Hạch + Đồng bộ ngoại hình, Combat Authoritative, Boss Phase/Poise, PK & Bí Cảnh Hồi Ức.
* **`tests\run_mmo_live_test.bat`**: Kiểm thử tích hợp live Dedicated Server + Client (kết nối ENet thực tế, chuyển vùng giữa Map Làng / Up Quái / Boss, tương tác Dịch vụ NPC Làng, tiến độ `kill_mobs` & đồng bộ mạng thời gian thực).

Xem tài liệu kỹ thuật, Kinh Thánh Cốt Truyện, checklist & hướng dẫn triển khai VPS tại:
* [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md) — Kiến trúc Client–Server, hợp đồng RPC, AOI & quy tắc Zone/PK
* [docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md](docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Toàn bộ Checklist Sprint 1 → Sprint 7 (**`v2.0 Canon Expansion`**)
* [docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md](docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md) — Hướng dẫn đóng gói Client/Server `v2.0` (`export_presets.cfg`), chạy VPS `systemd` & lệnh GM
* [docs/story_canon/00_Master_Index_Va_Timeline_1648_Chuong.md](docs/story_canon/00_Master_Index_Va_Timeline_1648_Chuong.md) — Kinh Thánh Cốt Truyện **5 Quyển · 20 Arc · 1.648 Chương**
* [docs/story_canon/PENDING_ART_ASSETS.md](docs/story_canon/PENDING_ART_ASSETS.md) — Sổ theo dõi tài nguyên mỹ thuật chờ bổ sung (`data/canon_expansion/pending_art_manifest.json`)
