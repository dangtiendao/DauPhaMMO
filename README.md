# Đấu Phá Thương Khung Online — `DauPhaMMO` (Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập (`mmo-v0.4.5` — hoàn thành Sprint 2.5 Skill/UI & Sprint 2.6 Mạch Cốt Truyện 96 Mốc), tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`):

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
   * `J` (hoặc `V` gần Ma Thạch Bi ở Ô Thản Thành): Mở bảng **Nhiệm Vụ 2 Tuyến (Thế Giới Mở & Kính Hồi Ức 11 Chương)**
   * `Enter`: Mở / gửi Chat (`[Khu Vực]` hoặc `[Thế Giới]`, có bong bóng chat trên đầu)

## 2. Kiểm Thử Tự Động
Chạy **`tests\run_mmo_smoke_test.bat`** để kiểm thử headless toàn bộ dữ liệu Hybrid A+B, Persistence/Auth, Trang bị 10 ô + Cường hóa + Khảm Ma Hạch + Đồng bộ ngoại hình Vũ Khí/Cánh, Combat Authoritative, Boss Phase/Poise, PK 3 vùng và Bí Cảnh Hồi Ức.

Xem tài liệu kỹ thuật & checklist chi tiết tại:
* [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md) — Kiến trúc Client–Server, hợp đồng RPC & quy tắc Zone/PK
* [docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md](docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Tiến độ hiện tại & Checklist chi tiết từ Sprint 2 → Sprint 6 (v1.0)
