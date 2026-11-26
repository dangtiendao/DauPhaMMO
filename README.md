# Đấu Phá Thương Khung Online — `DauPhaMMO` (Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập (`mmo-v0.4` — hoàn thành Sprint 2.5 Skill Engine & MOBA UI), tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`):

* **Đấu Kỹ & Giao Diện Chuẩn MOBA (`v0.4`)**: Đánh thường `[LMB]` **Combo 3 nhịp** + toàn bộ **37 cơ chế Đấu Kỹ Authoritative** (Lướt, Dịch chuyển, Hộ Thuẫn/Miễn thương, Buff cộng dồn, Độc Ấn nổ lan, Cộng hưởng Khai Sơn → Phiên Hải, Phân Thân & Trận Pháp, Hồi máu đồng đội, Tuyệt Kỹ Hỏa Liên) với hiệu ứng `SkillVfxBurst` 60 FPS; hiện tại 6 Hệ dùng chung 37 chiêu (sẵn kiến trúc tách chung/riêng từng Hệ). HUD Tiên Hiệp gồm Chân Dung, thanh HP có Delayed Trail + Hộ Thuẫn, Dải Buff đếm ngược, Tiểu Bản Đồ Real-Time, Thanh Chiêu Thức icon thật + Tooltip nổi và bảng `[I]`/`[K]` có Tooltip so sánh chỉ số.
* **Thế Giới Mở & Mạch Cốt Truyện 11 Chương**: Đăng ký/Đăng nhập vĩnh viễn trên Server, 10 ô trang bị đồng bộ ngoại hình live (Vũ Khí/Cánh/Giáp/Đỉnh Lô), săn World Boss, tự do PK Hắc Giác Vực, và 11 Chương nguyên tác (`data/memory_campaign/`, sẽ được nâng cấp làm Nhiệm Vụ Chính xuyên suốt ở Sprint 2.6).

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
   * `J` (hoặc `V` gần Ma Thạch Bi ở Ô Thản Thành): Mở bảng **Nhiệm Vụ 2 Tuyến (Thế Giới Mở & Kính Hồi Ức 11 Chương)**
   * `Enter`: Mở / gửi Chat (`[Khu Vực]` hoặc `[Thế Giới]`, có bong bóng chat trên đầu)

## 2. Kiểm Thử Tự Động
Chạy **`tests\run_mmo_smoke_test.bat`** để kiểm thử headless toàn bộ dữ liệu Hybrid A+B, Persistence/Auth, Trang bị 10 ô + Cường hóa + Khảm Ma Hạch + Đồng bộ ngoại hình Vũ Khí/Cánh, Combat Authoritative, Boss Phase/Poise, PK 3 vùng và Bí Cảnh Hồi Ức.

Xem tài liệu kỹ thuật & checklist chi tiết tại:
* [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md) — Kiến trúc Client–Server, hợp đồng RPC & quy tắc Zone/PK
* [docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md](docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Tiến độ hiện tại & Checklist chi tiết từ Sprint 2 → Sprint 6 (v1.0)
