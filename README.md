# Đấu Phá Thương Khung Online — `DauPhaMMO` (Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập, tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`), triển khai theo **Phương Án Kết Hợp (A + B)**:

* **Tuyến A — Thế Giới Mở Đấu Giả Tự Do**: Tự đặt danh xưng, chọn 6 Hệ Đấu Khí (Hỏa/Băng/Lôi/Phong/Độc/Mộc), 9 bộ trang phục 8-frame, chiến đấu bằng chuột trái `[LMB]` + 4 Đấu Kỹ `[Q/E/R/F]`, hợp lực săn Quái & World Boss (*Tiểu Tử Tinh Dực Sư Vương*, *Phạm Lăng*), tự do PK tại **Hắc Giác Vực** và làm chuỗi Nhiệm Vụ Thế Giới Mở (`data/mmo_open_quests.json`).
* **Tuyến B — Bí Cảnh Hồi Ức Viêm Đế (`data/memory_campaign/`)**: Tách riêng trọn bộ **20 file kịch bản 11 Chương (96 mốc nguyên tác)** vào **Kính Hồi Ức Viêm Đế** (bấm `[J]` hoặc chạm Ma Thạch Bi `[V]` ở Ô Thản Thành). Hỗ trợ đọc trích đoạn nguyên tác & vào **Phó Bản Hồi Ức (Solo / Co-op)** đánh 11 Boss Chương (Phase 2, Poise/Stagger, Boss Hazard) mang thưởng EXP, Vàng, Đá Cường Hóa & Danh Hiệu ra Thế Giới Mở!

## 1. Cách Chạy Thử 2 Người Chơi Trên Cùng 1 Máy
1. Nhấp đúp **`CHAY_SERVER.bat`** để bật Dedicated Server headless (UDP/ENet cổng `24560`, 20 Hz Authoritative).
2. Nhấp đúp **`CHAY_CLIENT.bat`** 2 lần để mở 2 cửa sổ Đấu Giả (hoặc mở 1 cửa sổ bấm **Host**, cửa sổ kia bấm **Join** `127.0.0.1:24560`).
3. **Phím điều khiển**:
   * `WASD` / Mũi tên: Di chuyển · `Space`: Lướt
   * `Chuột trái (LMB)`: Đánh thường hướng chuột
   * `Q / E / R / F`: 4 Đấu Kỹ (*Toái Thạch Chưởng, Hấp Chưởng, Sư Tử Ngâm, Diễm Phân Phệ Lãng Xích*)
   * `J` (hoặc `V` gần Ma Thạch Bi ở Ô Thản Thành): Mở bảng **Nhiệm Vụ 2 Tuyến (Thế Giới Mở & Kính Hồi Ức 11 Chương)**
   * `Enter`: Mở / gửi Chat (`[Khu Vực]` hoặc `[Thế Giới]`, có bong bóng chat trên đầu)

## 2. Kiểm Thử Tự Động
Chạy **`tests\run_mmo_smoke_test.bat`** để kiểm thử headless toàn bộ dữ liệu Hybrid A+B, Combat Authoritative, Boss Phase/Poise, PK 3 vùng và Bí Cảnh Hồi Ức.

Xem tài liệu kỹ thuật & checklist chi tiết tại:
* [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md) — Kiến trúc Client–Server, hợp đồng RPC & quy tắc Zone/PK
* [docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md](docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Tiến độ hiện tại & Checklist chi tiết từ Sprint 2 → Sprint 6 (v1.0)
