# Hướng Dẫn Phát Hành Đồng Thời PC & Android (Cross-Play) — DauPhaMMO v2.6

Tài liệu này hướng dẫn cách vận hành, kiểm thử và đóng gói **DauPhaMMO** đồng thời trên **Windows PC** và **Android (APK trực tiếp & Google Play AAB)** sử dụng **chung 1 mã nguồn (Single Codebase)** và **chung 1 Linux Dedicated Server (100% Cross-Play)** mà không làm thay đổi trải nghiệm bản PC.

---

## 1. Kiến Trúc Bảo Toàn PC 100% (`MmoPlatform`)

Toàn bộ hành vi dành riêng cho Android đều được cô lập sau lớp nhận diện nền tảng [scripts/shared/mmo_platform.gd](../scripts/shared/mmo_platform.gd):
* Trên **Windows / Linux Desktop** (không truyền cờ `--mobile-ui`): `MmoPlatform.is_mobile()` luôn trả về `false` → toàn bộ bố cục HUD PC, con trỏ pixel crosshair, chuột ngắm bắn, `WASD`, phím tắt tùy chỉnh, nút Host, Post-FX cao giữ nguyên 100%.
* Trên **Android** (hoặc khi chạy thử trên PC bằng `CHAY_CLIENT_MOBILE_PREVIEW.bat` với cờ `--mobile-ui`):
  * **Điều khiển cảm ứng đa chạm (`MmoMobileControls`)**:
    * Trái: **Virtual Joystick** (chế độ Động nổi theo ngón cái hoặc Cố Định).
    * Phải: Nút **Đánh Thường** (nhấn giữ ra Combo 3 nhịp), vòng cung **4 Đấu Kỹ `Q/E/R/F`** (chạm nhanh tự khóa mục tiêu, hoặc kéo ra ngoài để định hướng **Skillshot** và kéo xa để Hủy), **Lướt Thân Pháp**, **Uống nhanh Đan HP/Đấu Khí**, **Đổi mục tiêu `[🎯]`**, và nút **Tương tác NPC / Kính Hồi Ức nổi động**.
    * Cử chỉ bản đồ: Chạm khoảng trống để **tự chạy tới** (thay chuột phải PC), chạm NPC/Bia để tương tác, chạm quái để khóa mục tiêu, chạm người chơi khác mở menu Tổ Đội/Giao Dịch/Lôi Đài, **chụm 2 ngón (Pinch-to-Zoom)** phóng to/thu nhỏ camera.
  * **Giao diện thích ứng (`MmoMobileUiAdapter`)**:
    * Tự chừa vùng an toàn tai thỏ / camera đục lỗ (`DisplayServer.get_display_safe_area()`).
    * Tự co giãn toàn bộ 8 cửa sổ Modal & Hộp thoại nguyên tác vừa màn hình điện thoại.
    * Tự đẩy khung Chat và Sảnh đăng nhập lên trên **Bàn phím ảo** (`virtual_keyboard_get_height`).
    * Nhấn giữ (0.42s) lên ô kỹ năng/hệ thống để xem Tooltip; bắt nút **Back Android** để đóng Modal (thay `ESC`) hoặc mở hộp thoại xác nhận thoát.
  * **Tối ưu hiệu năng & Pin**:
    * **Âm thanh Lazy-Build + LRU Cache (`MmoAudioManager`)**: Chỉ tổng hợp SFX siêu nhẹ khi mở app và tổng hợp/nạp từng bản BGM khi vào bản đồ (giữ tối đa 4 bản trong RAM trên mobile), loại bỏ hoàn toàn nguy cơ treo khởi động / ANR. Hỗ trợ tự động nạp file nén `.ogg` nếu đặt tại `res://assets/audio/bgm/<ten_bai>.ogg`.
    * **Đồ họa tiết kiệm pin mặc định (`graphics_tier = "auto" -> "low"` trên Mobile)**: Tự động tắt 9-tap full-screen Bloom & Shockwave (`hint_screen_texture`), giảm 60% số hạt thời tiết, tắt sương mù toàn bản đồ và tắt nhấp nháy `PointLight2D`, giới hạn 60/30 FPS, bật `screen_set_keep_on(true)` khi đang chơi.
  * **Vòng đời ứng dụng & Mạng di động**:
    * Tạm dừng âm thanh khi chuyển app ra nền (`NOTIFICATION_APPLICATION_PAUSED`) và tự kiểm tra/kết nối lại tức thì (`Auto-Reconnect`) khi quay lại ứng dụng (`NOTIFICATION_APPLICATION_RESUMED`).
  * **Cross-Play Handshake & Danh sách Server (`data/servers.json`)**:
    * Sảnh đăng nhập tích hợp chọn nhanh Server từ [data/servers.json](../data/servers.json) (dễ cấu hình sẵn domain VPS & DTLS cho cả PC và Android).
    * `NetworkManager` tự gắn `protocol_version` (`260`), `client_version` (`2.6.0`) và `platform` (`windows` / `android` / ...) khi xác thực — Server tự từ chối bản Client quá cũ kèm thông báo cập nhật rõ ràng và thống kê số người chơi theo nền tảng trong `/stats`.

---

## 2. Cách Test Giao Diện Android Ngay Trên Máy Tính Windows

1. Khởi chạy Server như bình thường bằng `CHAY_SERVER.bat`.
2. Nhấp đúp **`CHAY_CLIENT_MOBILE_PREVIEW.bat`** (mở Client độ phân giải ngang `1280×640` kèm cờ `-- --mobile-ui`).
3. Bạn có thể mở đồng thời 1 cửa sổ `CHAY_CLIENT.bat` (PC) và 1 cửa sổ `CHAY_CLIENT_MOBILE_PREVIEW.bat` (Mobile) để kiểm thử **Cross-Play PC + Android trực tiếp**.

---

## 3. Thiết Lập Toolchain & Đóng Gói APK / AAB

Dự án đã cấu hình sẵn 2 Android Export Preset trong [export_presets.cfg](../export_presets.cfg):
* **Preset 2 — `Android Client (APK Direct)`**: Xuất `builds/android/DauPhaMMO_Android.apk` (`arm64-v8a` + `armeabi-v7a`, thích hợp cài trực tiếp / test qua `adb`).
* **Preset 3 — `Android Client (Google Play AAB)`**: Xuất `builds/android/DauPhaMMO_PlayStore.aab` (`arm64-v8a`, Gradle Build, chuẩn phát hành Google Play).

### Các bước chuẩn bị môi trường 1 lần trên Windows:
1. **Java JDK 17**: Đã sẵn sàng (`Microsoft OpenJDK 17`).
2. **Android SDK**: Cài đặt Android Studio (hoặc Android Command-Line Tools) vào `%LOCALAPPDATA%\Android\Sdk` (API 35, Build-Tools, Platform-Tools, NDK nếu dùng Gradle Build).
3. **Godot 4.7.2 Export Templates**: Mở Godot Editor → **Editor → Manage Export Templates... → Download and Install** cho `4.7.2.stable` (để tải các tệp `android_debug.apk` / `android_release.apk` / `android_source.zip`).
4. **Kiểm tra đường dẫn trong Godot Editor**: **Editor → Editor Settings → Export → Android**:
   * `Java SDK Path`: `C:\Program Files\Microsoft\jdk-17.0.21.21-hotspot\`
   * `Android SDK Path`: `C:\Users\<user>\AppData\Local\Android\Sdk`
   * `Debug Keystore`: `C:/Users/<user>/AppData/Roaming/Godot/keystores/debug.keystore`

### Chạy đóng gói tự động:
```powershell
# Xuất APK cài trực tiếp & test trên điện thoại
.\BUILD_ANDROID.bat apk

# Xuất AAB chuẩn nộp lên Google Play Console (cần cấu hình Release Keystore trong Preset 3)
.\BUILD_ANDROID.bat aab

# Cài đặt trực tiếp lên điện thoại Android đang cắm cáp USB Debugging
adb install -r builds\android\DauPhaMMO_Android.apk
```

---

## 4. Checklist Trước Khi Phát Hành Công Khai

- [ ] Cập nhật domain VPS thật & bật `"dtls": true` trong [data/servers.json](../data/servers.json) (nhúng chứng chỉ CA `.crt` vào `res://assets/certs/` nếu dùng self-signed CA).
- [ ] Khởi chạy Dedicated Server trên VPS với `--dtls-cert` và `--dtls-key`, mở tường lửa UDP cổng `24560` và khuyến nghị bật dual-stack IPv4/IPv6 cho mạng 4G/5G NAT64.
- [ ] Tạo **Release Keystore** riêng (`keytool -genkeypair ...`) cho Preset 3 (không dùng `debug.keystore` để lên Store) và lưu sao lưu an toàn.
- [ ] Chuẩn bị **Privacy Policy** & cơ chế xử lý yêu cầu **Xóa Tài Khoản** nếu phân phối trên Google Play Store (và xem xét vấn đề bản quyền tên/IP khi phát hành công khai).
- [ ] Khi CCU/số tài khoản vượt mốc vài nghìn, nâng cấp lớp lưu trữ bên trong [scripts/server/persistence_store.gd](../scripts/server/persistence_store.gd) từ `accounts.json` sang SQLite (WAL) hoặc PostgreSQL.
