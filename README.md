# Đấu Phá Thương Khung Online — `DauPhaMMO` (Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập, tách hoàn toàn khỏi bản Offline Story RPG 11 Chương (`DauPhaThuongKhung` tag `v1.4.0`).

## 1. Điểm Khác Biệt Kiến Trúc So Với Bản Offline `v1.4.0`
* **0% phụ thuộc kịch bản 11 Chương**: Đã loại bỏ toàn bộ 20 file `dialogues_ch*.json` & `quests_ch*.json`, `StoryProgressionHelper`, `HeroineAffectionManager` và toàn bộ cờ `story_flags`.
* **0% Singleton `PlayerData`**: Mỗi người chơi trên mạng là một instance `PlayerProfile` + `NetworkPlayer` độc lập, tự tạo Danh Xưng, Hệ Đấu Khí (Hỏa/Băng/Lôi/Phong/Độc/Mộc) và chọn 9 bộ trang phục 8-frame AI Pixel Art.
* **Authoritative Dedicated Server (Godot 4 ENet)**:
  * Server chạy headless 20 Hz, nắm toàn quyền tính di chuyển (chống speedhack), kiểm tra cổng chuyển khu vực, cô lập băng thông Snapshot theo từng Zone và định tuyến Chat (`[Khu Vực]` / `[Thế Giới]`).
  * Client dùng chung 100% tài nguyên `assets/` (1.121 file HD Pixel Art, 6 Shaders, UI NinePatch Theme) và `data/` Shared JSON (`realms`, `flames`, `skills`, `alchemy_items`, `equipment`, `enemies*`, 67 bản đồ đã gỡ cờ cốt truyện trong `data/world_maps/` + 3 khu vực MMO mở rộng trong `data/mmo_zones.json`).

## 2. Cách Chạy Thử 2 Người Chơi Trên Cùng 1 Máy
### Cách A — Dùng Dedicated Server (khuyên dùng)
1. Nhấp đúp **`CHAY_SERVER.bat`** để bật máy chủ headless tại cổng UDP `24560`.
2. Nhấp đúp **`CHAY_CLIENT.bat`** 2 lần để mở 2 cửa sổ game.
3. Đặt 2 tên Đấu Giả, chọn trang phục khác nhau rồi bấm **`⚔ Kết Nối Server (Join)`** (`127.0.0.1:24560`).
4. Dùng `WASD` di chuyển, `Space` lướt, `Enter` trò chuyện (hiện bong bóng chat trên đầu nhân vật), hoặc đi vào Cổng Không Gian / bấm nút chuyển giữa **Ô Thản Thành (An Toàn)**, **Ma Thú Sơn Mạch (Tranh Chấp)** và **Hắc Giác Vực (Tự Do PK)**.

### Cách B — Host nhanh không cần bật Server riêng
1. Mở cửa sổ 1 bằng **`CHAY_CLIENT.bat`** → bấm **`🏯 Tự Mở Phòng & Chơi (Host)`**.
2. Mở cửa sổ 2 bằng **`CHAY_CLIENT.bat`** → bấm **`⚔ Kết Nối Server (Join)`** vào `127.0.0.1:24560`.

## 3. Kiểm Thử Tự Động (Headless Smoke Test)
Chạy **`tests\run_mmo_smoke_test.bat`** để xác minh tự động:
1. Shared Data sạch 100% (không còn `dialogues_ch*` / `quests_ch*` hay `requires_flag` trên 67 bản đồ).
2. Dedicated Server ENet khởi động thành công, 2 Client kết nối loopback, đồng bộ di chuyển 20 Hz, gửi/nhận Chat Khu Vực & Thế Giới, chuyển Zone cô lập và ngắt kết nối sạch.

Xem lộ trình mở rộng MMORPG chi tiết tại [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md).
