# Hướng Dẫn Đóng Gói & Triển Khai VPS — DauPhaMMO v2.3

Tài liệu này hướng dẫn đóng gói **Windows Client (`v2.3.0.0` Canon kèm biểu tượng `icon.ico`)** và **Linux Dedicated Server (Headless)** bằng Godot 4.7 từ bộ cấu hình có sẵn tại `export_presets.cfg`, cũng như vận hành, bảo mật (`--gm`, khóa chống brute-force, tùy chọn mã hóa **DTLS**), lưu trữ gom lô **dirty-flag**, sao lưu dữ liệu (`territories` trong `guilds.json`) và quản trị GM (`/unlock_maps`) trên VPS thực tế cho phiên bản **v2.3**.

---

## 1. Cấu Hình Đóng Gói (`export_presets.cfg`)

Dự án đã tích hợp sẵn 2 Export Preset chuẩn Godot 4.7 (phiên bản **`2.3.0.0`**):

| Preset | Tên | Đường dẫn xuất | Ghi chú |
|---|---|---|---|
| **0** | `Windows Client (x86_64)` | `builds/client/DauPhaMMO_Client.exe` | Tự nhúng `.pck` (`embed_pck=true`), gắn biểu tượng `res://icon.ico`, metadata **`v2.3.0.0`**, bao gồm `*.json` (phủ toàn bộ `data/canon_expansion/**/*.json`), loại trừ `tests/*`, `docs/*`, `builds/*`, `data_*/*` |
| **1** | `Linux Dedicated Server (Headless)` | `builds/server/dauphammo_server.x86_64` | Cờ `dedicated_server=true`, xuất bản nhẹ cho Linux x86_64, bao gồm `*.json` (phủ toàn bộ `data/canon_expansion/**/*.json`) |

> **Ghi chú đóng gói dữ liệu `v2.3` (`data/canon_expansion/` & `icon.ico`) trong `.pck`:**
> - Cả 2 preset trong `export_presets.cfg` đều có `*.json` trong `include_filter`, tự động đóng gói trọn bộ thư mục `data/canon_expansion/` (`maps/vol1_maps.json` → `vol5_maps.json`, `enemies/vol1_enemies.json` → `vol5_enemies.json`, `quests/vol1_quests.json` → `vol5_quests.json`, `pending_art_manifest.json`) cùng toàn bộ **86/86** tài nguyên mỹ thuật Phase P2 vào tệp `.pck`.
> - Giữ nguyên `exclude_filter="tests/*,docs/*,builds/*,data_*/*"` để không đóng gói mã kiểm thử, tài liệu thiết kế (`docs/story_canon/`, `PENDING_ART_ASSETS.md`), thư mục build và dữ liệu nháp ngoài `data/`.
> - Thông số Windows Client đã nâng lên: `application/icon="res://icon.ico"`, `file_version="2.3.0.0"`, `product_version="2.3.0.0"`, `file_description="Đấu Phá Thương Khung MMORPG Client v2.3 Canon"`, `copyright="DauPhaMMO v2.3"`.

### Xuất bản từ dòng lệnh (sau khi đã cài Export Templates 4.7 trong Godot Editor)

```powershell
# 1. Tạo thư mục đích
mkdir builds\client, builds\server -Force

# 2. Đóng gói Windows Client (v2.3.0.0 + icon.ico)
Godot_v4.7.2-stable_win64_console.exe --headless --path e:\Project\DauPhaMMO --export-release "Windows Client (x86_64)" builds/client/DauPhaMMO_Client.exe

# 3. Đóng gói Linux Dedicated Server (Headless)
Godot_v4.7.2-stable_win64_console.exe --headless --path e:\Project\DauPhaMMO --export-release "Linux Dedicated Server (Headless)" builds/server/dauphammo_server.x86_64
```

> Lưu ý: Nếu chạy trực tiếp qua Godot Editor, vào **Project → Export...** → chọn **Manage Export Templates** tải gói mẫu `4.7.2-stable`, sau đó bấm **Export Project** cho từng preset.

---

## 2. Triển Khai Linux Dedicated Server Trên VPS (Ubuntu 22.04 / 24.04)

### 2.1. Tải bản build lên VPS và cấp quyền thực thi

```bash
mkdir -p /opt/dauphammo/db /opt/dauphammo/certs
chmod +x /opt/dauphammo/dauphammo_server.x86_64
```

### 2.2. Mở cổng tường lửa UDP (ENet mặc định cổng `24560`)

```bash
sudo ufw allow 24560/udp
sudo ufw reload
```

### 2.3. Chạy thử thủ công với cờ GM tường minh, thư mục DB & tùy chọn DTLS

```bash
# Chạy tiêu chuẩn (bắt buộc khai báo --gm=<username> nếu cần tài khoản GM!)
/opt/dauphammo/dauphammo_server.x86_64 \
  --headless --server \
  --port=24560 \
  --max-players=128 \
  --db-dir=/opt/dauphammo/db \
  --gm=tieuvien_gm

# (Tùy chọn Production) Bật mã hóa DTLS cho kênh ENet/UDP với chứng chỉ X.509 & khóa riêng:
/opt/dauphammo/dauphammo_server.x86_64 \
  --headless --server \
  --port=24560 \
  --max-players=128 \
  --db-dir=/opt/dauphammo/db \
  --gm=tieuvien_gm \
  --dtls-cert=/opt/dauphammo/certs/server.crt \
  --dtls-key=/opt/dauphammo/certs/server.key
```

> **Tham số dòng lệnh hỗ trợ trên Dedicated Server (`v2.3`):**
> - `--server` / `--dedicated-server`: Khởi chạy chế độ Dedicated Server.
> - `--port=<1024..65535>`: Cổng UDP lắng nghe (mặc định `24560`).
> - `--max-players=<2..256>`: Giới hạn kết nối đồng thời (mặc định `64` / khuyến nghị `128`).
> - `--db-dir=<đường_dẫn>`: Thư mục lưu cơ sở dữ liệu Atomic JSON (mặc định `user://dauphammo_server_db`).
> - `--server-name=<tên_server>`: Tên hiển thị tầng **Server** cao nhất (mặc định `"Server 1"`).
> - `--khu-per-map=<1..50>`: Số **Khu** tối đa mặc định trên mỗi bản đồ (đếm từ `0`: `Khu 0 .. Khu X-1`, mặc định **`5`**; có thể ghi đè riêng từng map bằng khóa `max_khu` trong JSON bản đồ; mỗi World Boss khi xuất hiện/hồi sinh sẽ vào ngẫu nhiên 1 trong các Khu của map).
> - `--gm=<user1,user2>`: Cấp quyền GM tường minh cho danh sách tài khoản (lưu vào `admin.json`).
> - `--dtls-cert=<đường_dẫn>` & `--dtls-key=<đường_dẫn>`: Bật mã hóa **DTLS** trên ENet/UDP khi truyền đồng thời tệp chứng chỉ `.crt`/`.pem` và khóa riêng `.key` hợp lệ (nếu bỏ trống sẽ chạy UDP ENet thường cho LAN/dev).

### 2.4. Cài đặt dịch vụ chạy nền vĩnh viễn (`systemd`)

Tạo tệp `/etc/systemd/system/dauphammo.service`:

```ini
[Unit]
Description=DauPhaMMO Dedicated Server (v2.3 Canon)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=/opt/dauphammo
ExecStart=/opt/dauphammo/dauphammo_server.x86_64 --headless --server --port=24560 --max-players=128 --db-dir=/opt/dauphammo/db --gm=tieuvien_gm
# Nếu bật DTLS trên VPS công cộng, bổ sung 2 cờ sau vào cuối ExecStart:
# --dtls-cert=/opt/dauphammo/certs/server.crt --dtls-key=/opt/dauphammo/certs/server.key
Restart=always
RestartSec=3
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
```

Kích hoạt dịch vụ:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now dauphammo
sudo systemctl status dauphammo
journalctl -u dauphammo -f
```

---

## 3. Cơ Chế Tối Ưu Tải, Bảo Mật & Lưu Trữ `v2.3`

1. **AOI Spatial Hash Grid (`512×512 px`)**:
   - Máy chủ chia mỗi bản đồ thành lưới ô `512×512 px`, chỉ gửi Snapshot 20 Hz cho người chơi và quái trong phạm vi `5×5` ô (`AOI_RANGE_CELLS = 2`) quanh tầm nhìn.
   - Bản thân người chơi và **World Boss** luôn được giữ lại trong gói Snapshot để thanh máu Boss và chiến trường luôn chính xác.
2. **Phân Kênh Tự Động & Thủ Công (Channel 1 / 2 / 3)**:
   - Khi người chơi vào một khu vực thế giới mở, Server tự động chọn Kênh còn trống theo `max_players_per_channel` của khu vực đó.
   - Người chơi có thể chuyển đổi tức thời giữa **Kênh 1 / 2 / 3** ngay trên HUD góc phải trên (phó bản riêng luôn độc lập trên Kênh 1).
3. **Khóa Chống Brute-Force Đăng Nhập (Auth Lockout — `v2.3`)**:
   - Server theo dõi số lần xác thực sai mật khẩu trong cửa sổ trượt **120 giây**.
   - Nếu vượt quá **5 lần thất bại trong 120 giây**, tài khoản/kết nối đó tự động bị **khóa tạm thời trong 60 giây**, từ chối mọi yêu cầu đăng nhập kế tiếp cho đến khi hết hạn và ghi nhận cảnh báo vào `gm_audit.log`.
4. **Mã Hóa Kênh Truyền DTLS Tùy Chọn (`v2.3`)**:
   - Truyền đồng thời **`--dtls-cert=<path>`** và **`--dtls-key=<path>`** để kích hoạt lớp mã hóa DTLS trên ENet/UDP, bảo vệ mật khẩu đăng nhập và lưu lượng RPC trước nguy cơ nghe lén trên Internet công cộng.
5. **Chống Phá Hoại & Rate-Limit RPC**:
   - Giới hạn tốc độ gói tin RPC (`MAX_RPC_PER_SEC = 45/s`) và kiểm tra hợp lệ vector di chuyển (`NaN` / `Inf` / vượt biên độ).
   - Mọi vi phạm được ghi lại vào `gm_audit.log`; đạt 5 cảnh cáo (`MAX_SECURITY_STRIKES = 5`) Server tự động lưu nhân vật và ngắt kết nối client vi phạm.
6. **Lưu Trữ Gom Lô Theo Cờ Bẩn — Dirty-Flag Batched Persistence (`v2.3`)**:
   - Trên **Dedicated Server**, mọi thay đổi trạng thái nhân vật (EXP, Vàng, cường hóa, tiến độ nhiệm vụ, trang bị...) đánh dấu cờ `dirty` trong bộ nhớ và được xả ghi nguyên tử xuống `accounts.json` theo **chu kỳ gom lô 3 giây** thay vì ghi toàn bộ đĩa sau từng sự kiện nhỏ, giảm đáng kể tải I/O đĩa khi CCU cao.
   - Các sự kiện trọng yếu (người chơi thoát game, ngắt kết nối đột ngột, bị `/kick` hoặc `/ban`, tắt Server) vẫn **xả ghi xuống đĩa ngay lập tức** để bảo đảm không thất thoát dữ liệu.
7. **Auto-Reconnect Trên Client**:
   - Khi rớt mạng đột ngột không chủ ý, Client giữ trạng thái màn chơi, hiển thị bảng kết nối lại và tự thử tối đa **5 lần** (giãn cách tăng dần `2s → 4s → 6s → 8s → 10s`), đồng thời tự nâng cấp phiên mới đăng ký sang chế độ đăng nhập để vào lại an toàn.

---

## 4. Bộ Lệnh Quản Trị GM (Nhập Trực Tiếp Trên Khung Chat)

> ⚠️ **Lưu Ý Bảo Mật GM (`v2.3` — Thay Đổi Quan Trọng):**
> - **Đã GỠ BỎ hoàn toàn cơ chế tự động cấp quyền GM cho các tài khoản đặt tên `admin` hoặc `gm`!**
> - Trên **Dedicated Server**, quyền GM **chỉ** được cấp cho các tài khoản khai báo tường minh qua cờ khởi chạy **`--gm=user1,user2`** hoặc ghi trực tiếp trong mục `gm_accounts` của tệp `admin.json`.
> - Trong chế độ **Listen Server** (Tạo Phòng Host cục bộ), chỉ chủ phòng (`peer_id == 1`) có quyền GM mặc định (và vẫn phải tuân thủ luật mở map 180 mốc trừ khi tự gõ `/unlock_maps`).

| Lệnh | Quyền | Tác dụng |
|---|---|---|
| `/stats` | Mọi người | Hiển thị CCU, TPS, RAM (MB), Uptime, phân bố Kênh 1/2/3, thống kê AOI & DB |
| `/announce <nội dung>` | GM | Phát thông báo toàn máy chủ trên Kênh Thế Giới |
| `/spawn_boss [boss_id]` | GM | Triệu hồi World Boss sự kiện ngay cạnh GM (mặc định `tieu_tu_tinh_su_boss`) |
| `/tp <zone_id> [tên_người_chơi]` | GM | Dịch chuyển bản thân hoặc người chơi chỉ định sang Zone mục tiêu (bỏ qua khóa tiến độ) |
| `/unlock_maps [tên_người_chơi]` | GM | Bật/tắt chế độ mở khóa toàn bộ bản đồ (bỏ qua cổng tiến độ 180 Mốc Nhiệm Vụ Chính) cho GM hoặc Đấu Giả chỉ định |
| `/kick <tên_hoặc_tài_khoản> [lý do]` | GM | Lưu nhân vật ngay xuống đĩa và ngắt kết nối mục tiêu tức thì |
| `/ban <tài_khoản_hoặc_tên> [lý do]` | GM | Khóa tài khoản vĩnh viễn vào `admin.json` và đá khỏi máy chủ |
| `/unban <tài_khoản>` | GM | Mở khóa tài khoản đã bị cấm |

---

## 5. Sao Lưu Dữ Liệu (Persistence Backup)

Thư mục `--db-dir` chứa toàn bộ dữ liệu bền vững dạng Atomic JSON (ghi `.tmp → rename` kèm bản sao lưu `.bak` chống hỏng khi mất điện):

- **`accounts.json` / `accounts.json.bak`** — Tài khoản (SHA-256 + Salt) & toàn bộ nhân vật (gom lô dirty-flag chu kỳ **3 giây** trên Dedicated Server): trang bị 10 ô, túi đồ, `visited_zones`, tiến trình cốt truyện **180 mốc** (khởi đầu tại `v1_lang_tieu_gia`, 5 Quyển · 20 Arc · 52 bước `kill_mobs`), 35 Ủy Thác, 57 Đấu Kỹ 6 Hệ, 28 Hỏa Chủng, **8 Bạn Đồng Hành**, **12 Thành Tựu**, Danh Hiệu Động, **6 Khung Chân Dung**, kỷ lục Tháp / Boss Rush / ELO.
- **`market.json` / `market.json.bak`** — Sàn Đấu Giá Mễ Đặc Nhĩ (thuế 6%) & Hộp Thư Offline.
- **`guilds.json` / `guilds.json.bak`** — Tông Môn, quỹ bang, cấp 3 Phân Đường, số lượt hạ Boss Bang **và bản ghi `territories` (chủ quyền 4 Thành Trì Công Thành Chiến Q1–Q5 & thời điểm chiếm thành / Khiên Bảo Hộ)**.
- **`admin.json` / `admin.json.bak`** — Danh sách tài khoản bị khóa (`banned_accounts`) & danh sách tài khoản GM tường minh (`gm_accounts`).
- **`trade_audit.log` & `gm_audit.log`** — Nhật ký kiểm toán giao dịch 1-1, lệnh GM, khóa brute-force đăng nhập và vi phạm bảo mật.

Khuyến nghị cài `cron` nén thư mục `/opt/dauphammo/db` mỗi 6 giờ sang ổ lưu trữ dự phòng.
