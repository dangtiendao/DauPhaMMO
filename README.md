# Đấu Phá Thương Khung Online — `DauPhaMMO` (v1.1 — Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập hoàn chỉnh (**`mmo-v1.1`** — trọn bộ Sprint 1 → Sprint 6 + **Tách Đấu Kỹ Riêng 6 Hệ**), tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`):

* **Hệ Thống 57 Đấu Kỹ Phân Tách 6 Hệ (`v1.1`)**:
  * **27 Đấu Kỹ Dùng Chung (`shared`)**: Thể Thuật, Âm Ba, Cổ Tộc Đế Ấn Quyết, Quyền Năng Không Gian, Linh Hồn Kỹ, Bí Pháp Phần Viêm Cốc & trọn bộ **Tuyệt Kỹ Đế Giai / 23 Dị Hỏa (Chương 10–11)**.
  * **Đúng 5 Đấu Kỹ Riêng / Hệ (`6 × 5 = 30` chiêu, kèm 20 icon pixel-art mới & VFX riêng)**: *Hỏa* (Hỏa Liên/Phân Thân/Hỏa Thuẫn), *Băng* (Làm Chậm/Băng Giáp/Vỡ Băng ×1.45/Băng Hà Trận), *Lôi* (Sét Nhảy Chuỗi/Lóe Biến/+35% Bạo/Kim Khôi Trận), *Phong* (Kiếm Khí/+35% SPD -30% CD/Đại Lốc Xoáy/Phong Cực Lạc Nhật), *Độc* (Chồng 5 tầng Độc/Độc Vụ/Kích Nổ Sát Thương Chuẩn/Ách Nan Độc Thể), *Mộc* (Trói Chân/Hồi Máu & Khiên Tổ Đội/Phản 30%/Trường Sinh Quyết).

* **Tối Ưu Tải, Phân Kênh, Bảo Mật, Công Cụ GM & Phát Hành Production (`v1.0` — Sprint 6)**:
  * **AOI Spatial Hash Grid (`512×512 px`)**: Server chỉ gửi Snapshot 20 Hz cho người chơi/quái trong phạm vi `5×5` ô quanh tầm nhìn (luôn giữ bản thân & World Boss).
  * **Phân Kênh (`Channel 1 / 2 / 3`)**: Tự động cân bằng tải kênh khi vào Zone & cho phép đổi kênh 1 chạm ngay trên góc phải HUD.
  * **Chống Phá Hoại & Rate-Limit RPC**: Chặn spam gói tin (`45 RPC/s`), lọc vector di chuyển bất thường (`NaN`/`Inf`), ghi `gm_audit.log` & tự ngắt kết nối client vi phạm.
  * **Bộ Lệnh GM & Giám Sát Real-Time**: `/stats`, `/announce`, `/spawn_boss`, `/tp`, `/kick`, `/ban`, `/unban` (lưu `admin.json` bền vững, hỗ trợ `--gm=<username>`), kèm khung theo dõi **CCU · TPS · RAM · Uptime · Kênh 1-3 · AOI** ngay trong bảng Hệ Thống (`📊 Server`).
  * **Auto-Reconnect & Đóng Gói VPS**: Tự động thử kết nối lại tối đa 5 lần khi rớt mạng đột ngột; tích hợp sẵn `export_presets.cfg` (**Windows Client `.exe`** + **Linux Headless Dedicated Server**) & hướng dẫn triển khai VPS Linux `systemd`.

* **Tông Môn `[G]`, 15 Bản Đồ Quyển I `[M]`, Âm Thanh 22 BGM & Post-FX 3.0 (`v0.7`)**:
  * **Tông Môn / Thế Lực (`[G]`)**: Khai tông lập phái, phân cấp *Tông Chủ · Trưởng Lão · Đệ Tử*, thẻ tên **`【Tên Tông Môn】`** live, kênh chat **`[Tông]`**, Quỹ Bang & nâng cấp **3 Phân Đường** (*Đan Đường · Võ Đường · Ám Đường* cấp 0→5 buff toàn bang) + **Phó Bản Boss Tông Môn** đánh chung.
  * **15 Bản Đồ Thế Giới Mở Quyển I (`[M]`)**: *Ô Thản Thành · Tiêu Gia · Hậu Sơn · Phố Chợ Gia Liệt · Ma Thú Sơn Mạch · Huyền Nhai Động · Hang Sư Vương · Thác Mục Xà · Thạch Mạc Thành · Ốc Đảo Sa Mạc · Địa Huyệt Dung Nham · Thánh Thành Xà Nhân · Gia Mã Đế Đô · Đỉnh Vân Lam Sơn · Hắc Giác Vực* — đồng bộ **va chạm Props/Tường trên Dedicated Server**.
  * **Đánh Bóng Client**: `MmoAudioManager` (**22 bản BGM ngũ cung + 24 SFX** tổng hợp trực tiếp), **Thời Tiết Động** theo vùng (*Bão Cát, Mưa Huyết, Tàn Lửa, Đom Đóm, Mây Vân Lam*) & **Post-FX 3.0** (*Vignette, Soft Bloom, Color Grading, Shockwave & Low-HP pulse*).

* **Phó Bản Co-op Tách Phòng, Cờ PK/Sát Khí, Lôi Đài 1v1 ELO & Cường Bảng (`[T]` / `[B]` — `v0.6`)**:
  * **Thiên Phần Luyện Khí Tháp Co-op (`tower_inst_*`)**: Solo hoặc Tổ đội 2–4 người leo tầng vô tận trong phòng riêng, chọn 1 trong 3 **Chúc Phúc cuối tầng** (từ 8 Chúc Phúc cộng dồn), săn **Tinh Hỏa Năng** đổi Đá Cường Hóa / Đan / Bảo Hộp Địa Phẩm.
  * **Tâm Ma Boss Rush Co-op (`bossrush_inst_*`)**: Tái đấu liên hoàn từ kho **64 Boss** ở 3 độ khó (*Thường / Ác Mộng / Đấu Tông*), chấm hạng **`C → SSS`** theo tốc độ, số lần ngã & HP còn lại.
  * **Kính Hồi Ức Tách Phòng Tổ Đội (`mem_inst_*`)**: Mỗi Tổ Đội mở phòng riêng kèm Hộp Thoại nguyên tác đầu chương.
  * **Cờ PK (`[B]`), Sát Khí (Tên Đỏ) & Thành Vệ**: Tại Ma Thú Sơn Mạch bật cờ PK để PvP; hạ người không bật PK sẽ hóa **Tên Đỏ (`☠[SÁT KHÍ xN]`)** và bị **Thành Vệ Ô Thản Thành** truy sát (có thể rửa Sát Khí).
  * **Lôi Đài 1v1 (`arena_inst_*`) & Cường Bảng Toàn Server**: Thách đấu 1v1 hỗ trợ **Cân Bằng Cảnh Giới (Equalized Stats)**, tính **ELO (`K=32`)**, kèm **Cường Bảng 4 hạng mục** (*Cảnh Giới · Thiên Phần Tháp · Chiến Lực · Lôi Đài ELO*) tổng hợp toàn bộ người chơi online & offline trên Server DB!

* **Nghề Luyện Đan `[L]`, 28 Hỏa Chủng `[H]`, Tổ Đội `[P]` & Kinh Tế Online `[U]` (`v0.5`)**:
  * **Lò Luyện Đan Authoritative (`[L]`)**: Mini-game Khống Hỏa chế **36 Đan Phương Phẩm 1–10**, đạt **Đan Văn Hoàn Mỹ** (`+1` sản lượng), tăng vĩnh viễn `SOUL` Luyện Đan Sư (*Nhất Phẩm → Đế Phẩm*).
  * **28 Dị Hỏa / Thú Hỏa (`[H]`)**: Tinh luyện Thú Hỏa từ Ma Hạch hoặc thu phục Bản Nguyên Dị Hỏa từ Boss, cộng ATK/Luyện Đan/EXP & nhuộm màu hiệu ứng Đấu Kỹ toàn Zone.
  * **Tổ Đội 2–4 Người (`[P]`)**: Mời/chấp nhận/rời/đá, thanh HP đồng đội real-time trên HUD, chia sẻ **+15% EXP**, Vàng & tiến độ săn quái cùng Zone, kênh chat **`[Đội]`**.
  * **Giao Dịch 1-1 & Phòng Đấu Giá Mễ Đặc Nhĩ (`[U]`)**: Giao dịch trực tiếp khóa 2 chiều nguyên tử chống tráo đồ/dupe (`trade_audit.log`); Phòng Đấu Giá ký gửi vật phẩm/trang bị (thuế sàn **6%** xả vàng) & **Hộp Thư Offline** nhận tiền bán hàng ngay cả khi đã thoát game.
* **Nhiệm Vụ Chính Xuyên Suốt Mạch Cốt Truyện 11 Chương (96 Mốc Nguyên Tác)**: Mỗi tài khoản có tiến trình cốt truyện riêng lưu vĩnh viễn trên Server (`main_quest_index`, `story_flags`), tương tác `[V]` với **13 NPC nguyên tác** có dấu **`!` / `?`** trên bản đồ & Minimap (Tiêu Chiến, Huân Nhi, Nạp Lan Yên Nhiên, Dược Lão, Nhã Phi, Nhược Lâm, Tiểu Y Tiên, Vân Chi, Hải Ba Đông, Mỹ Đỗ Toa, Tô Thiên, Huyền Không Tử, Trưởng Lão Ủy Thác), mở **Hộp Thoại Nguyên Tác** & khiêu chiến trực tiếp **Phó Bản Boss Cốt Truyện (`story_<quest_id>`)**, song song **Bảng Ủy Thác lặp lại** cày Vàng & Đá Cường Hóa!
* **Đấu Kỹ & Giao Diện Chuẩn MOBA**: Đánh thường `[LMB]` **Combo 3 nhịp** + toàn bộ **37 cơ chế Đấu Kỹ Authoritative** (hiện 6 Hệ dùng chung, sẵn sàng tách chung/riêng từng Hệ), HUD Tiên Hiệp có Chân Dung, thanh HP Delayed Trail + Hộ Thuẫn, Dải Buff đếm ngược, Tiểu Bản Đồ Real-Time, Thanh Chiêu Thức icon thật + Tooltip nổi, bảng `[I]` 10 ô trang bị đồng bộ ngoại hình live (Vũ Khí/Cánh/Giáp/Đỉnh Lô) & bảng `[K]` lọc kỹ năng.

## 1. Cách Chạy Thử 2 Người Chơi Trên Cùng 1 Máy
1. Nhấp đúp **`CHAY_SERVER.bat`** để bật Dedicated Server headless (UDP/ENet cổng `24560`, 20 Hz Authoritative, tự động lưu dữ liệu tài khoản vào `user://dauphammo_server_db/`).
2. Nhấp đúp **`CHAY_CLIENT.bat`** 2 lần để mở 2 cửa sổ Đấu Giả:
   * Chọn chế độ **Đăng Ký** (tạo tài khoản mới lưu vĩnh viễn), **Đăng Nhập** (vào lại nhân vật đã lưu) hoặc **Chơi Nhanh (Khách)**, rồi bấm **Vào Server** (hoặc **Tạo Phòng Host** ở 1 máy, máy kia **Vào Server** `127.0.0.1:24560`).
3. **Phím điều khiển**:
   * `WASD` / Mũi tên: Di chuyển · `Space`: Lướt
   * `Chuột trái (LMB)`: Đánh thường hướng chuột
   * `Q / E / R / F`: 4 Đấu Kỹ đang lắp (tùy chỉnh trong bảng `[K]`)
   * `I`: Mở bảng **Túi Đồ & Trang Bị 10 Ô** (mặc/tháo 10 ô, cường hóa `+0→+15`, khảm **3 Ma Hạch** vào Vũ Khí, phân rã đồ lấy Đá Cường Hóa, uống đan dược) — Vũ Khí, Cánh, Giáp, Áo Choàng, Đỉnh Lô đồng bộ ngoại hình tức thì tới mọi người chơi cùng khu vực!
   * `K`: Mở bảng **Đấu Kỹ (37 chiêu)** để chọn & gán vào 4 phím `Q / E / R / F`
   * `1 / 2`: Phím nhanh uống **Hồi Khí Đan** (HP) / **Tụ Khí Tán** (Đấu Khí)
   * `J` (hoặc `V` gần NPC có dấu `!`/`?`): Mở bảng **Nhiệm Vụ Chính 96 Mốc · Ủy Thác · Tái Đấu Boss** hoặc trò chuyện trực tiếp với NPC nguyên tác
   * `L`: Mở **Lò Luyện Đan Sư** (Mini-game Khống Hỏa — nhấn `Space` đẩy nhiệt giữ trong vùng xanh chế 36 Đan Phương Phẩm 1–10)
   * `H`: Mở bảng **28 Dị Hỏa / Thú Hỏa** (tinh luyện Thú Hỏa từ Ma Hạch, chuyển đổi Hỏa Chủng tăng chỉ số & màu chiêu thức)
   * `P`: Mở bảng **Tổ Đội (2–4 người)** & **Giao Dịch 1-1** (mời Đấu Giả online, khóa đồ 2 chiều chống dupe)
   * `U`: Mở **Phòng Đấu Giá Mễ Đặc Nhĩ** (thuế 6%) & **Hộp Thư Offline** (nhận vàng bán hàng kể cả khi đã thoát game)
   * `T`: Mở bảng **Thiên Phần Tháp Co-op · Tâm Ma Boss Rush (C→SSS) · Lôi Đài 1v1 ELO · Cường Bảng Toàn Server**
   * `B`: Bật/tắt nhanh **Cờ PK** tại Ma Thú Sơn Mạch (hạ người không bật PK sẽ tăng Sát Khí / Tên Đỏ)
   * `G`: Mở bảng **Tông Môn** (thành lập/mời, phân cấp, Quỹ & 3 Phân Đường, Boss Tông Môn)
   * `M`: Mở **Bản Đồ Thế Giới 15 Vùng Quyển I** (truyền tống nhanh) & Cài đặt **Âm Thanh / Post-FX**
   * `Enter`: Mở / gửi Chat (`[Khu]`, `[Đội]`, `[Tông]` hoặc `[TG]`, có bong bóng chat trên đầu)

## 2. Kiểm Thử Tự Động
Chạy **`tests\run_mmo_smoke_test.bat`** để kiểm thử headless toàn bộ dữ liệu Hybrid A+B, Persistence/Auth, Trang bị 10 ô + Cường hóa + Khảm Ma Hạch + Đồng bộ ngoại hình Vũ Khí/Cánh, Combat Authoritative, Boss Phase/Poise, PK 3 vùng và Bí Cảnh Hồi Ức.

Xem tài liệu kỹ thuật, checklist & hướng dẫn triển khai VPS tại:
* [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md) — Kiến trúc Client–Server v1.0, hợp đồng RPC, AOI & quy tắc Zone/PK
* [docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md](docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Toàn bộ Checklist Sprint 1 → Sprint 6 (`v1.0`)
* [docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md](docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md) — Hướng dẫn đóng gói Client/Server (`export_presets.cfg`), chạy VPS `systemd` & lệnh GM
