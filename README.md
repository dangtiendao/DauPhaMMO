# Đấu Phá Thương Khung Online — `DauPhaMMO` (v2.3 Canon Expansion · MMO UX · Endgame Liên Tông · Bảo Mật & Cân Bằng — Godot 4.7 Dedicated Server + Client)

Dự án **MMORPG Thế Giới Mở** độc lập hoàn chỉnh (**`mmo-v2.3`** — trọn bộ Sprint 1 → Sprint 7 **`v2.0` Canon Expansion** + **`v2.1` MMO UX** + **`v2.2` Endgame Liên Tông** + **`v2.2.1` Khởi Đầu & Mở Khóa 180 Mốc** + **`v2.3` Bảo Mật, Dirty-Save & Cân Bằng Endgame**: **5 Quyển · 20 Arc · 61 Bản Đồ Canon · 130 Quái/Boss · 180 Nhiệm Vụ Chính · 35 Ủy Thác · 57 Đấu Kỹ 6 Hệ · 8 Bạn Đồng Hành/Khôi Lỗi · 4 Thành Trì Công Thành GvG · 12 Thành Tựu & 6 Khung Chân Dung · 86/86 Mỹ Thuật P2**), tách hoàn toàn khỏi bản Offline Story RPG (`DauPhaThuongKhung` tag `v1.4.0`):

* **Bản Mở Rộng Nguyên Tác `v2.0 Canon Expansion` (Sprint 7 — 5 Quyển · 20 Arc · 1.648 Chương)**:
  * **61 Bản Đồ Thế Giới Mở Canon (`[M]` — 5 Quyển · 20 Arc)** chia 3 tầng rõ rệt từ *Gia Mã Đế Quốc → Hắc Giác Vực & Già Nam → Trung Châu Phong Vân → Viễn Cổ Bát Tộc & Bồ Đề Hóa Thánh → Cổ Đế Động Phủ & Song Đế Chi Chiến*:
    * **22 Map Làng An Toàn (`0 quái` · Safe Zone)**: Tích hợp đầy đủ **Dịch vụ NPC Làng** (Hồi Phục HP/Đấu Khí, Cửa Hàng Làng phân tầng Q1–Q5, Lò Luyện Đan, Phòng Đấu Giá & Hộp Thư, Bảng Ủy Thác, Truyền Tống & NPC cốt truyện) đảm bảo khu vực an toàn tuyệt đối cho giao thương và hồi sức.
    * **20 Map Up Quái (Dã Ngoại / Contest)**: Phân tầng cảnh giới liên hoàn xuyên suốt 5 Quyển cho luyện cấp, săn Ma Hạch, hái dược, hoàn thành chuỗi nhiệm vụ săn quái và hỗ trợ **Auto-Farm `[Z]`** độc quyền.
    * **19 Map Boss / PK (World Boss · Chiến Trường · Free PK)**: Nơi xuất hiện Boss nguyên tác, chiến trường tranh đoạt tài nguyên và khu vực PvP/PK căng thẳng.
  * **130 Quái & Boss Canon** (`data/canon_expansion/enemies/vol1_enemies.json` → `vol5_enemies.json`): Đồng bộ đầy đủ quái thường, Tinh Anh, World Boss & Boss Cốt Truyện (4×2 animation sheet, Aggro, Poise/Stagger, đa Phase & Boss Hazard trên Dedicated Server Authoritative).
  * **180 Nhiệm Vụ Chính Nguyên Tác (52 Bước Cày Cấp `kill_mobs`) & 35 Ủy Thác (`[J]` / `[V]`)**:
    * Xuyên suốt **5 Quyển · 20 Arc** (`data/canon_expansion/quests/vol1_quests.json` → `vol5_quests.json`), mỗi tài khoản mới xuất phát ngay tại **Map #1 Tiêu Gia Trạch Viện (`v1_lang_tieu_gia`)** và lưu tiến trình riêng vĩnh viễn trên Server (`main_quest_index`, `story_flags`, `completed_main_quests`).
    * Đan xen **52 bước cày cấp `kill_mobs`**, tương tác `[V]` với NPC nguyên tác có dấu **`!` / `?` / `✦`**, mở **Hộp Thoại Nguyên Tác** và khiêu chiến trực tiếp **Phó Bản Boss Cốt Truyện (`story_<quest_id>`)**.
    * Song song **35 Hợp Đồng Ủy Thác** trải đều 5 Quyển giúp cày Vàng, EXP, Đá Cường Hóa và chia sẻ tiến độ khi đi Tổ Đội.
  * **Mũi Tên Dẫn Đường Minimap & Dịch Vụ NPC Làng**:
    * **Mũi tên dẫn đường trên Tiểu Bản Đồ (`MmoMinimapWidget`)** tự động chỉ hướng tới NPC nhiệm vụ, bãi quái `kill_mobs` hoặc Cổng Không Gian mục tiêu của mốc cốt truyện hiện tại.
    * **Dịch vụ NPC Làng** chuẩn hóa trên toàn bộ 22 Map Làng giúp Đấu Giả hồi phục nhanh, mua sắm theo tầng Quyển, luyện đan, giao dịch, nhận/trả Ủy Thác và bám sát mạch truyện chỉ với phím `[V]`.
  * **Tiến Độ Tài Nguyên Mỹ Thuật Phase P2 (`PENDING_ART_ASSETS.md`)**: Đã hoàn thiện **`86/86` thực thể (`100%` hoàn thiện: `43/43` NPC + `43/43` Quái/Boss, `0` chờ vẽ)** — xem xác nhận tại [docs/story_canon/PENDING_ART_ASSETS.md](docs/story_canon/PENDING_ART_ASSETS.md) và `data/canon_expansion/pending_art_manifest.json`.

* **Nâng Cấp Trải Nghiệm MMO UX `v2.1` & Mở Khóa Bản Đồ Nguyên Tác `v2.2.1`**:
  * **Cửa Hàng Làng Phân Tầng Quyển 1–5 (`MmoVillageShopModal`)**: NPC Thương Nhân trên 22 Map Làng bán Đan Dược, nguyên liệu và vật phẩm phân cấp theo 5 Quyển (`VILLAGE_SHOP_TIERS` Q1–Q5), xác thực số lượng & trừ Vàng authoritative trên Dedicated Server.
  * **Xuất Phát Tại `v1_lang_tieu_gia` & Mở Khóa Bản Đồ Chặt Chẽ Theo 180 Mốc NV (`visited_zones`)**:
    * Tài khoản đăng ký mới xuất phát trực tiếp tại **Map #1 Tiêu Gia Trạch Viện (`v1_lang_tieu_gia`)** (đặt đầu tiên trên Bản Đồ `[M]`) và tự động ghi nhận vùng đất đã đặt chân (`visited_zones`).
    * Kiểm soát mở khóa bản đồ chặt chẽ theo đúng **180 Mốc Nhiệm Vụ Chính** (`is_zone_unlocked_for_profile`) đồng bộ xuyên suốt **Cổng Không Gian vật lý**, **Bản Đồ Thế Giới `[M]`**, **Bảng World Boss**, **HUD** và cả chế độ **Listen Server** — chỉ mở tự do khi đã đạt mốc truyện, đã khám phá (`visited_zones`), vào Phó Bản/Story Warp hoặc khi GM chủ động kích hoạt lệnh **`/unlock_maps`**.
  * **Bảng Theo Dõi World Boss 5 Quyển & Thông Báo Hồi Sinh**: Tab **`☠ World Boss 5 Quyển`** cập nhật trực tiếp trạng thái sống/đếm ngược hồi sinh của World Boss 5 Quyển và tự động phát **Respawn Broadcast** toàn máy chủ khi World Boss xuất hiện.
  * **Treo Máy Auto-Farm Thông Minh (`[Z]`)**: Tự động tìm quái, tung đánh thường & Đấu Kỹ duy trì cày cấp — **độc quyền chỉ hoạt động trên 20 Map Up Quái** (tự khóa tại Map Làng an toàn & Map Boss/PK để giữ cân bằng PvP và săn Boss).

* **Endgame Liên Tông `v2.2` & Cân Bằng Động / GvG Công Thành `v2.3`**:
  * **8 Bạn Đồng Hành & Khôi Lỗi Mở Khóa Từ Boss (`[C]` · 100% Không Bán Vàng)**: Chỉ mở khóa bằng cách đánh bại Boss nguyên tác tương ứng xuyên suốt 5 Quyển (*Thất Thải Thôn Thiên Mãng, Tiểu Tử Tinh Dực Sư, Địa Yêu Khôi, Kim Sắc Thiên Yêu Khôi, Ách Nan Độc Linh, Bắc Vương Khôi Lỗi, Tịnh Liên Hỏa Linh, Thái Hư Cổ Long Hoàng · Tử Nghiên*); trang bị cộng **Buff chỉ số bị động** (ATK/HP/DEF/SOUL/Crit), tự động tung **đòn hỗ trợ chiến đấu authoritative phía Server** và **đồng bộ ngoại hình đi theo nhân vật live** toàn Zone.
  * **Công Thành Lãnh Địa Tông Môn GvG (`[G]` · `zone_type = "territory_war"` · 4 Thành Trì Q1–Q5)**: Tông Môn tham chiến Phó Bản Công Thành (`territory_war_<id>`) tranh đoạt **4 Thành Trì biểu tượng** (*Gia Mã Thánh Thành · Hắc Ấn Thành · Tinh Vẫn Giới · Thiên Phủ Liên Minh Thành*); hỗ trợ **Guild-vs-Guild PvP** giữa các Tông Môn đối địch (**không tăng Sát Khí / PK Karma**), áp dụng **Khiên Bảo Hộ Chiếm Thành (Capture Shield)** sau khi chiếm lĩnh, lưu chủ quyền bền vững trong `guilds.json`, thưởng Quỹ Tông Môn và cộng **Buff Lãnh Địa toàn Tông Môn**.
  * **Cân Bằng Động Endgame `v2.3` & Chuẩn Hóa Cảnh Giới R10/R12**: Áp dụng hệ số tăng tiến động (**dynamic scaling**) cho **Thiên Phần Luyện Khí Tháp Co-op**, **Tâm Ma Boss Rush**, **Boss Tông Môn** và **4 Thủ Thành Hộ Thú Công Thành Chiến** theo sức mạnh/đội hình thực tế; chuẩn hóa giới hạn `max_stage` từ `data/realms.json` cho **Bán Thánh R10 (`3` Bậc)** và **Đấu Đế R12 (`1` Cực Hạn)**.
  * **12 Thành Tựu, Danh Hiệu Động & 6 Khung Chân Dung (`[C]` · `MmoCompanionAchieveModal`)**: Tự động chấm tiến độ trên Server, trao thưởng Vàng, Đá Cường Hóa, **Danh Hiệu Động** tùy chọn đeo và **6 Khung Chân Dung** đồng bộ ngoại hình toàn Zone (*Thanh Sam Sơ Khởi, Đấu Vương Hóa Dực, Thợ Săn Hung Thú, Ngự Thú Tôn Giả, Bá Chủ Công Thành, Viêm Đế Chi Tôn*).

* **Hệ Thống 57 Đấu Kỹ Phân Tách 6 Hệ (`v1.1 → v2.3`)**:
  * **27 Đấu Kỹ Dùng Chung (`shared`)**: Thể Thuật, Âm Ba, Cổ Tộc Đế Ấn Quyết, Quyền Năng Không Gian, Linh Hồn Kỹ, Bí Pháp Phần Viêm Cốc & trọn bộ **Tuyệt Kỹ Đế Giai / 23 Dị Hỏa**.
  * **Đúng 5 Đấu Kỹ Riêng / Hệ (`6 × 5 = 30` chiêu, kèm 20 icon pixel-art mới & VFX riêng)**: *Hỏa* (Hỏa Liên/Phân Thân/Hỏa Thuẫn), *Băng* (Làm Chậm/Băng Giáp/Vỡ Băng ×1.45/Băng Hà Trận), *Lôi* (Sét Nhảy Chuỗi/Lóe Biến/+35% Bạo/Kim Khôi Trận), *Phong* (Kiếm Khí/+35% SPD -30% CD/Đại Lốc Xoáy/Phong Cực Lạc Nhật), *Độc* (Chồng 5 tầng Độc/Độc Vụ/Kích Nổ Sát Thương Chuẩn/Ách Nan Độc Thể), *Mộc* (Trói Chân/Hồi Máu & Khiên Tổ Đội/Phản 30%/Trường Sinh Quyết).

* **Tối Ưu Tải, Bảo Mật, Dirty-Save, Công Cụ GM & Phát Hành Production (`v1.0 → v2.3`)**:
  * **AOI Spatial Hash Grid (`512×512 px`)**: Server chỉ gửi Snapshot 20 Hz cho người chơi/quái trong phạm vi `5×5` ô quanh tầm nhìn (luôn giữ bản thân & World Boss).
  * **Phân Cấp Server → Khu (`0..X-1`, mặc định `5` Khu/Map: `Khu 0..4`) & Boss Ngẫu Nhiên 1 Khu**: Tầng cao nhất là **Server** (`--server-name`), mỗi bản đồ có tối đa **`X` Khu** tùy cấu hình (`--khu-per-map=X` hoặc `max_khu` riêng từng map, mặc định `5` Khu đếm từ `0`), tự động cân bằng tải & đổi Khu 1 chạm trên HUD; **mỗi World Boss khi xuất hiện / hồi sinh chỉ xuất hiện tại đúng 1 Khu ngẫu nhiên trong map** (cô lập hoàn toàn chiến đấu, aggro, hazard & hiển thị theo Khu, cập nhật trực tiếp Khu xuất hiện trên bảng World Boss).
  * **Tăng Cường Bảo Mật `v2.3`**:
    * **Gỡ bỏ auto-GM mặc định** cho tên tài khoản `admin`/`gm` — quyền GM trên Dedicated Server bắt buộc cấp tường minh qua cờ **`--gm=<username>`** hoặc danh sách `gm_accounts` trong `admin.json`.
    * **Khóa chống brute-force đăng nhập**: Sai mật khẩu **5 lần trong 120 giây** tự động khóa đăng nhập tạm thời **60 giây** & ghi nhật ký `gm_audit.log`.
    * **Tùy chọn mã hóa DTLS**: Hỗ trợ chứng chỉ TLS/DTLS qua cờ **`--dtls-cert=<path>`** và **`--dtls-key=<path>`** cho kết nối ENet/UDP an toàn trên VPS công cộng.
    * **Rate-Limit RPC & Chống Phá Hoại**: Chặn spam gói tin (`45 RPC/s`), lọc vector di chuyển bất thường (`NaN`/`Inf`), ghi `gm_audit.log` & tự ngắt kết nối client vi phạm (`5` strikes).
  * **Lưu Trữ Gom Lô Dirty-Flag Persistence (`v2.3`)**: Trên Dedicated Server, thay đổi hồ sơ nhân vật được đánh dấu `dirty` và xả ghi nguyên tử xuống đĩa theo chu kỳ **3 giây** (giảm tải I/O đĩa đáng kể ở CCU cao, vẫn xả đĩa tức thì khi thoát game/kick/ban/tắt server).
  * **Bộ Lệnh GM & Giám Sát Real-Time**: `/stats`, `/announce`, `/spawn_boss`, `/tp`, **`/unlock_maps`**, `/kick`, `/ban`, `/unban` (lưu `admin.json` bền vững, cấp quyền qua `--gm=<username>`), kèm khung theo dõi **Server · CCU · TPS · RAM · Uptime · Phân Khu 0..X-1 · AOI** ngay trong bảng Hệ Thống (`📊 Server`).
  * **Auto-Reconnect & Đóng Gói VPS (`v2.3.0.0`)**: Tự động thử kết nối lại tối đa 5 lần khi rớt mạng đột ngột; tích hợp sẵn `export_presets.cfg` (**Windows Client `.exe` v2.3.0.0** kèm biểu tượng `res://icon.ico` + **Linux Headless Dedicated Server** đóng gói kèm trọn bộ `data/canon_expansion/**/*.json`) & hướng dẫn triển khai VPS Linux `systemd`.

* **Tông Môn `[G]`, Âm Thanh 22 BGM, Thời Tiết Động & Post-FX 3.0**:
  * **Tông Môn / Thế Lực (`[G]`)**: Khai tông lập phái, phân cấp *Tông Chủ · Trưởng Lão · Đệ Tử*, thẻ tên **`【Tên Tông Môn】`** live, kênh chat **`[Tông]`**, Quỹ Bang & nâng cấp **3 Phân Đường** (*Đan Đường · Võ Đường · Ám Đường* cấp 0→5 buff toàn bang) + **Phó Bản Boss Tông Môn** đánh chung.
  * **Đồng Bộ Vật Lý & Đánh Bóng Client**: Đồng bộ **va chạm Props/Tường trên Dedicated Server** trên toàn bộ 61 Bản Đồ; `MmoAudioManager` (**22 bản BGM ngũ cung + 24 SFX** tổng hợp trực tiếp), **Thời Tiết Động** theo vùng (*Bão Cát, Mưa Huyết, Tàn Lửa, Đom Đóm, Mây Vân Lam*) & **Post-FX 3.0** (*Vignette, Soft Bloom, Color Grading, Shockwave & Low-HP pulse*).

* **Phó Bản Co-op Tách Phòng, Cờ PK/Sát Khí, Lôi Đài 1v1 ELO & Cường Bảng (`[T]` / `[B]`)**:
  * **Thiên Phần Luyện Khí Tháp Co-op (`tower_inst_*`)**: Solo hoặc Tổ đội 2–4 người leo tầng vô tận trong phòng riêng (tăng tiến động theo cảnh giới/đội hình), chọn 1 trong 3 **Chúc Phúc cuối tầng** (từ 8 Chúc Phúc cộng dồn), săn **Tinh Hỏa Năng** đổi Đá Cường Hóa / Đan / Bảo Hộp Địa Phẩm.
  * **Tâm Ma Boss Rush Co-op (`bossrush_inst_*`)**: Tái đấu liên hoàn Boss ở 3 độ khó (*Thường / Ác Mộng / Đấu Tông*) có cân bằng động, chấm hạng **`C → SSS`** theo tốc độ, số lần ngã & HP còn lại.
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
1. Nhấp đúp **`CHAY_SERVER.bat`** để bật Dedicated Server headless (UDP/ENet cổng `24560`, 20 Hz Authoritative, tự động lưu gom lô dirty-flag chu kỳ 3s vào `user://dauphammo_server_db/`, có thể truyền `--gm=<username>` và tùy chọn `--dtls-cert`/`--dtls-key`).
2. Nhấp đúp **`CHAY_CLIENT.bat`** 2 lần để mở 2 cửa sổ Đấu Giả:
   * Chọn chế độ **Đăng Ký** (tạo tài khoản mới lưu vĩnh viễn, xuất phát ngay tại **Map #1 Tiêu Gia Trạch Viện `v1_lang_tieu_gia`**), **Đăng Nhập** (vào lại nhân vật đã lưu) hoặc **Chơi Nhanh (Khách)**, rồi bấm **Vào Server** (hoặc **Tạo Phòng Host** ở 1 máy, máy kia **Vào Server** `127.0.0.1:24560`).
3. **Phím điều khiển**:
   * `WASD` / Mũi tên: Di chuyển · `Space`: Lướt
   * `Chuột trái (LMB)`: Đánh thường Combo 3 nhịp hướng chuột
   * `Q / E / R / F`: 4 Đấu Kỹ đang lắp (tùy chỉnh trong bảng `[K]`)
   * `I`: Mở bảng **Túi Đồ & Trang Bị 10 Ô** (mặc/tháo 10 ô, cường hóa `+0→+15`, khảm **3 Ma Hạch** vào Vũ Khí, phân rã đồ lấy Đá Cường Hóa, uống đan dược) — Vũ Khí, Cánh, Giáp, Áo Choàng, Đỉnh Lô đồng bộ ngoại hình tức thì tới mọi người chơi cùng khu vực!
   * `K`: Mở bảng **Đấu Kỹ (57 chiêu · 6 Hệ)** để lọc kỹ năng Dùng Chung / Riêng Hệ & gán vào 4 phím `Q / E / R / F`
   * `1 / 2`: Phím nhanh uống **Hồi Khí Đan** (HP) / **Tụ Khí Tán** (Đấu Khí)
   * `J` (hoặc `V` gần NPC Làng / NPC có dấu `!`/`?`/`✦`): Mở bảng **Nhiệm Vụ Chính 180 Mốc (5 Quyển · 20 Arc · 52 bước `kill_mobs`) · 35 Ủy Thác · Tái Đấu Boss**, sử dụng **Dịch vụ NPC Làng & Cửa Hàng Làng phân tầng Q1–Q5** hoặc theo **Mũi tên dẫn đường trên Minimap** tới mục tiêu kế tiếp
   * `Z`: Bật/tắt **Auto-Farm Treo Máy** (độc quyền chỉ hoạt động trên **20 Map Up Quái**)
   * `C`: Mở bảng **Bạn Đồng Hành & Thành Tựu** (8 Đồng Hành/Khôi Lỗi mở khóa từ Boss · 12 Thành Tựu · Danh Hiệu Động · 6 Khung Chân Dung)
   * `L`: Mở **Lò Luyện Đan Sư** (Mini-game Khống Hỏa — nhấn `Space` đẩy nhiệt giữ trong vùng xanh chế 36 Đan Phương Phẩm 1–10)
   * `H`: Mở bảng **28 Dị Hỏa / Thú Hỏa** (tinh luyện Thú Hỏa từ Ma Hạch, chuyển đổi Hỏa Chủng tăng chỉ số & màu chiêu thức)
   * `P`: Mở bảng **Tổ Đội (2–4 người)** & **Giao Dịch 1-1** (mời Đấu Giả online, khóa đồ 2 chiều chống dupe)
   * `U`: Mở **Phòng Đấu Giá Mễ Đặc Nhĩ** (thuế 6%) & **Hộp Thư Offline** (nhận vàng bán hàng kể cả khi đã thoát game)
   * `T`: Mở bảng **Thiên Phần Tháp Co-op · Tâm Ma Boss Rush (C→SSS) · Lôi Đài 1v1 ELO · Cường Bảng Toàn Server**
   * `B`: Bật/tắt nhanh **Cờ PK** tại vùng Tranh Đoạt (hạ người không bật PK sẽ tăng Sát Khí / Tên Đỏ)
   * `G`: Mở bảng **Tông Môn & Công Thành** (thành lập/mời, phân cấp, Quỹ & 3 Phân Đường, Boss Tông Môn & **Công Thành GvG 4 Thành Trì Q1–Q5** kèm Khiên Bảo Hộ)
   * `M`: Mở **Bản Đồ Thế Giới 61 Vùng Canon (5 Quyển: 22 Làng · 20 Up Quái · 19 Boss/PK)** kèm **Khám Phá Bản Đồ (`visited_zones`) & Cổng Tiến Độ 180 Mốc**, Tab **World Boss 5 Quyển** & Cài đặt **Âm Thanh / Post-FX**
   * `Enter`: Mở / gửi Chat (`[Khu]`, `[Đội]`, `[Tông]` hoặc `[TG]`, có bong bóng chat trên đầu; GM dùng `/stats`, `/announce`, `/spawn_boss`, `/tp`, `/unlock_maps`, `/kick`, `/ban`, `/unban`)

## 2. Kiểm Thử Tự Động
* **`tests\run_mmo_smoke_test.bat`**: Kiểm thử tự động headless trọn bộ **Canon Expansion v2.0** (61 Bản Đồ Canon gồm 22 Làng / 20 Up Quái / 19 Boss/PK, 130 Quái/Boss, 180 Nhiệm Vụ Chính với 52 bước `kill_mobs`, 35 Ủy Thác, 57 Đấu Kỹ 6 Hệ), Persistence/Auth, Trang bị 10 ô + Cường hóa + Khảm Ma Hạch + Đồng bộ ngoại hình, Combat Authoritative, Boss Phase/Poise, Kinh tế/Tổ đội/Phó bản/PK/Lôi đài/Tông môn/AOI, toàn bộ **MMO UX v2.1** (Cửa Hàng Làng Q1–Q5, `visited_zones` & Cổng tiến độ 180 mốc `[M]`, World Boss Tracker, Auto-Farm 20 Map Up Quái), **Endgame Liên Tông v2.2** (8 Bạn Đồng Hành mở khóa từ Boss, Công Thành 4 Thành Trì lưu vĩnh viễn, 12 Thành Tựu / Danh Hiệu Động / 6 Khung Chân Dung), **Hotfix v2.2.1** (spawn `v1_lang_tieu_gia`, khóa cổng vật lý/HUD/Listen Server, `/unlock_maps`, Art P2 `86/86`) và **Bảo Mật / Cân Bằng v2.3** (gỡ auto-GM cứng, brute-force lockout, dirty-flag persistence, R10/R12 `max_stage`, dynamic endgame scaling & GvG Territory War).
* **`tests\run_mmo_live_test.bat`**: Kiểm thử tích hợp **Live Multi-Process ENet** (Dedicated Server + nhiều Client kết nối thực tế: kiểm chứng spawn `v1_lang_tieu_gia`, khóa map 180 mốc qua ENet, `/unlock_maps`, Dịch vụ NPC Làng, tiến độ `kill_mobs`, đồng bộ Đồng Hành/Khung Chân Dung & tương tác mạng thời gian thực).

Xem tài liệu kỹ thuật, Kinh Thánh Cốt Truyện, checklist & hướng dẫn triển khai VPS tại:
* [docs/01_Kien_Truc_MMORPG_DauPhaMMO.md](docs/01_Kien_Truc_MMORPG_DauPhaMMO.md) — Kiến trúc Client–Server **`v2.3`**, hợp đồng RPC đầy đủ, AOI, Bảo mật/DTLS, Dirty-Save & quy tắc 5 loại Zone
* [docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md](docs/02_Lo_Trinh_Trien_Khai_Va_Checklist.md) — Toàn bộ Checklist Sprint 1 → Sprint 7 + **`v2.1`**, **`v2.2`**, **`v2.2.1`** & **`v2.3`**
* [docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md](docs/03_Huong_Dan_Trien_Khai_VPS_Va_Dong_Goi.md) — Hướng dẫn đóng gói Client/Server (`export_presets.cfg` **`v2.3.0.0`** + `icon.ico`), chạy VPS `systemd`, DTLS, Brute-Force Lockout, Dirty-Save & lệnh GM (`/unlock_maps`)
* [docs/story_canon/00_Master_Index_Va_Timeline_1648_Chuong.md](docs/story_canon/00_Master_Index_Va_Timeline_1648_Chuong.md) — Kinh Thánh Cốt Truyện **5 Quyển · 20 Arc · 1.648 Chương**
* [docs/story_canon/PENDING_ART_ASSETS.md](docs/story_canon/PENDING_ART_ASSETS.md) — Tiến độ Mỹ Thuật Phase P2 (**`86/86` ready — `100%` hoàn thiện**: `43/43` NPC + `43/43` Quái/Boss, `0` chờ vẽ) (`data/canon_expansion/pending_art_manifest.json`)
