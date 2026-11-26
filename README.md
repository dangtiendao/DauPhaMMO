# Đấu Phá Thương Khung Online — `DauPhaMMO` (Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập (`mmo-v0.3` — hoàn thành Sprint 2), tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`), triển khai theo **Phương Án Kết Hợp (A + B)**:

* **Tuyến A — Thế Giới Mở Đấu Giả Tự Do**: Đăng ký / Đăng nhập tài khoản vĩnh viễn trên Server (hoặc chơi thử Khách), tự đặt danh xưng, chọn 6 Hệ Đấu Khí (Hỏa/Băng/Lôi/Phong/Độc/Mộc), 9 bộ trang phục 8-frame, chiến đấu bằng chuột trái `[LMB]` + 4 Đấu Kỹ tùy chỉnh trong kho 37 chiêu `[K]`, săn Quái & World Boss (*Tiểu Tử Tinh Dực Sư Vương*, *Phạm Lăng*) rơi **Loot Cá Nhân**, trang bị **10 Ô Đồ** `[I]` đồng bộ ngoại hình Vũ Khí / Cánh / Giáp / Đỉnh Lô trực tiếp qua mạng, tự do PK tại **Hắc Giác Vực** và làm chuỗi Nhiệm Vụ Thế Giới Mở (`data/mmo_open_quests.json`).
* **Tuyến B — Bí Cảnh Hồi Ức Viêm Đế (`data/memory_campaign/`)**: Tách riêng trọn bộ **20 file kịch bản 11 Chương (96 mốc nguyên tác)** vào **Kính Hồi Ức Viêm Đế** (bấm `[J]` hoặc chạm Ma Thạch Bi `[V]` ở Ô Thản Thành). Hỗ trợ đọc trích đoạn nguyên tác & vào **Phó Bản Hồi Ức (Solo / Co-op)** đánh 11 Boss Chương (Phase 2, Poise/Stagger, Boss Hazard) mang thưởng EXP, Vàng, Đá Cường Hóa, Trang Bị đặc trưng Boss & Danh Hiệu ra Thế Giới Mở!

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
