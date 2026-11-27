# Hướng Dẫn Đóng Gói & Triển Khai VPS — DauPhaMMO v2.0

Tài liệu này hướng dẫn đóng gói **Windows Client (`v2.0.0.0` Canon)** và **Linux Dedicated Server (Headless)** bằng Godot 4.7 từ bộ cấu hình có sẵn tại `export_presets.cfg`, cũng như vận hành, bảo mật và quản trị GM trên VPS thực tế cho phiên bản **v2.0 Canon Expansion** (5 Quyển · 20 Arc · 61 Bản Đồ Canon · 130 Quái/Boss · 180 Nhiệm Vụ Chính · 35 Ủy Thác).

---

## 1. Cấu Hình Đóng Gói (`export_presets.cfg`)

Dự án đã tích hợp sẵn 2 Export Preset chuẩn Godot 4.7 (phiên bản **`2.0.0.0`**):

| Preset | Tên | Đường dẫn xuất | Ghi chú |
|---|---|---|---|
| **0** | `Windows Client (x86_64)` | `builds/client/DauPhaMMO_Client.exe` | Tự nhúng `.pck` (`embed_pck=true`), metadata `v2.0.0.0`, bao gồm `*.json` (phủ toàn bộ `data/canon_expansion/**/*.json`), loại trừ `tests/*`, `docs/*`, `builds/*`, `data_*/*` |
| **1** | `Linux Dedicated Server (Headless)` | `builds/server/dauphammo_server.x86_64` | Cờ `dedicated_server=true`, xuất bản nhẹ cho Linux x86_64, bao gồm `*.json` (phủ toàn bộ `data/canon_expansion/**/*.json`) |

> **Ghi chú đóng gói dữ liệu v2.0 (`data/canon_expansion/`) trong `.pck`:**
> - Cả 2 preset trong `export_presets.cfg` đều có `*.json` trong `include_filter`, tự động đóng gói trọn bộ thư mục `data/canon_expansion/` (`maps/vol1_maps.json` → `vol5_maps.json`, `enemies/vol1_enemies.json` → `vol5_enemies.json`, `quests/vol1_quests.json` → `vol5_quests.json` và `pending_art_manifest.json`) vào tệp `.pck` của cả Client lẫn Server.
> - Giữ nguyên `exclude_filter="tests/*,docs/*,builds/*,data_*/*"` để không đóng gói mã kiểm thử, tài liệu thiết kế (`docs/story_canon/`, `PENDING_ART_ASSETS.md`), thư mục build và dữ liệu nháp ngoài `data/`.
> - Thông số phiên bản Windows Client đã được nâng lên `file_version="2.0.0.0"`, `product_version="2.0.0.0"`, `file_description="Đấu Phá Thương Khung MMORPG Client v2.0 Canon"`, `copyright="DauPhaMMO v2.0"`.

### Xuất bản từ dòng lệnh (sau khi đã cài Export Templates 4.7 trong Godot Editor)

```powershell
# 1. Tạo thư mục đích
mkdir builds\client, builds\server -Force

# 2. Đóng gói Windows Client
Godot_v4.7.2-stable_win64_console.exe --headless --path e:\Project\DauPhaMMO --export-release "Windows Client (x86_64)" builds/client/DauPhaMMO_Client.exe

# 3. Đóng gói Linux Dedicated Server
Godot_v4.7.2-stable_win64_console.exe --headless --path e:\Project\DauPhaMMO --export-release "Linux Dedicated Server (Headless)" builds/server/dauphammo_server.x86_64
```

> Lưu ý: Nếu chạy trực tiếp qua Godot Editor, vào **Project → Export...** → chọn **Manage Export Templates** tải gói mẫu `4.7.2-stable`, sau đó bấm **Export Project** cho từng preset.

---

## 2. Triển Khai Linux Dedicated Server Trên VPS (Ubuntu 22.04 / 24.04)

### 2.1. Tải bản build lên VPS và cấp quyền thực thi

```bash
mkdir -p /opt/dauphammo/db
chmod +x /opt/dauphammo/dauphammo_server.x86_64
```

### 2.2. Mở cổng tường lửa UDP (ENet mặc định cổng `24560`)

```bash
sudo ufw allow 24560/udp
sudo ufw reload
```

### 2.3. Chạy thử thủ công với cờ GM & thư mục DB cố định

```bash
/opt/dauphammo/dauphammo_server.x86_64 \
  --headless --server \
  --port=24560 \
  --max-players=128 \
  --db-dir=/opt/dauphammo/db \
  --gm=admin,tieuvien_gm
```

### 2.4. Cài đặt dịch vụ chạy nền vĩnh viễn (`systemd`)

Tạo tệp `/etc/systemd/system/dauphammo.service`:

```ini
[Unit]
Description=DauPhaMMO Dedicated Server (v2.0 Canon)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=/opt/dauphammo
ExecStart=/opt/dauphammo/dauphammo_server.x86_64 --headless --server --port=24560 --max-players=128 --db-dir=/opt/dauphammo/db --gm=admin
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

## 3. Cơ Chế Tối Ưu Tải & Bảo Mật v2.0

1. **AOI Spatial Hash Grid (`512×512 px`)**:
   - Máy chủ chia mỗi bản đồ thành lưới ô `512×512 px`, chỉ gửi Snapshot 20 Hz cho người chơi và quái trong phạm vi `5×5` ô (`AOI_RANGE_CELLS = 2`) quanh tầm nhìn.
   - Bản thân người chơi và **World Boss** luôn được giữ lại trong gói Snapshot để thanh máu Boss và chiến trường luôn chính xác.
2. **Phân Kênh Tự Động & Thủ Công (Channel 1 / 2 / 3)**:
   - Khi người chơi vào một khu vực thế giới mở, Server tự động chọn Kênh còn trống theo `max_players_per_channel` của khu vực đó.
   - Người chơi có thể chuyển đổi tức thời giữa **Kênh 1 / 2 / 3** ngay trên HUD góc phải trên (phó bản riêng luôn độc lập trên Kênh 1).
3. **Chống Phá Hoại & Rate-Limit RPC**:
   - Giới hạn tốc độ gói tin RPC (`MAX_RPC_PER_SEC = 45/s`) và kiểm tra hợp lệ vector di chuyển (`NaN` / `Inf` / vượt biên độ).
   - Mọi vi phạm được ghi lại vào `gm_audit.log`; đạt 5 cảnh cáo (`MAX_SECURITY_STRIKES = 5`) Server tự động lưu nhân vật và ngắt kết nối client vi phạm.
4. **Auto-Reconnect Trên Client**:
   - Khi rớt mạng đột ngột không chủ ý, Client giữ trạng thái màn chơi, hiển thị bảng kết nối lại và tự thử tối đa **5 lần** (giãn cách tăng dần `2s → 4s → 6s → 8s → 10s`), đồng thời tự nâng cấp phiên mới đăng ký sang chế độ đăng nhập để vào lại an toàn.

---

## 4. Bộ Lệnh Quản Trị GM (Nhập Trực Tiếp Trên Khung Chat)

Quyền GM được cấp cho: Host trong chế độ Listen Server (`peer_id == 1`), tài khoản `admin` / `gm`, hoặc danh sách truyền qua cờ `--gm=user1,user2` (lưu vĩnh viễn trong `admin.json`).

| Lệnh | Quyền | Tác dụng |
|---|---|---|
| `/stats` | Mọi người | Hiển thị CCU, TPS, RAM (MB), Uptime, phân bố Kênh 1/2/3, thống kê AOI & DB |
| `/announce <nội dung>` | GM | Phát thông báo toàn máy chủ trên Kênh Thế Giới |
| `/spawn_boss [boss_id]` | GM | Triệu hồi World Boss sự kiện ngay cạnh GM (mặc định `tieu_tu_tinh_su_boss`) |
| `/tp <zone_id> [tên_người_chơi]` | GM | Dịch chuyển bản thân hoặc người chơi chỉ định sang Zone mục tiêu |
| `/kick <tên_hoặc_tài_khoản> [lý do]` | GM | Lưu nhân vật và ngắt kết nối mục tiêu ngay lập tức |
| `/ban <tài_khoản_hoặc_tên> [lý do]` | GM | Khóa tài khoản vĩnh viễn vào `admin.json` và đá khỏi máy chủ |
| `/unban <tài_khoản>` | GM | Mở khóa tài khoản đã bị cấm |

---

## 5. Sao Lưu Dữ Liệu (Persistence Backup)

Thư mục `--db-dir` chứa toàn bộ dữ liệu bền vững dạng Atomic JSON (kèm file `.bak` chống hỏng khi mất điện):

- `accounts.json` / `accounts.json.bak` — Tài khoản (SHA-256 + Salt) & toàn bộ nhân vật, trang bị, tiến trình cốt truyện **180 mốc** (5 Quyển · 20 Arc · 52 bước `kill_mobs`), 35 Ủy Thác, 57 Đấu Kỹ 6 Hệ, Dị Hỏa, ELO.
- `market.json` / `market.json.bak` — Sàn Đấu Giá & Hòm Thư Offline.
- `guilds.json` / `guilds.json.bak` — Tông Môn, quỹ bang & cấp 3 Phân Đường.
- `admin.json` / `admin.json.bak` — Danh sách tài khoản bị khóa & danh sách GM.
- `trade_audit.log` & `gm_audit.log` — Nhật ký kiểm toán giao dịch 1-1, lệnh GM và vi phạm bảo mật.

Khuyến nghị cài `cron` nén thư mục `/opt/dauphammo/db` mỗi 6 giờ sang ổ lưu trữ dự phòng.
