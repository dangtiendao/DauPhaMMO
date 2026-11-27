# TỪ ĐIỂN HỆ THỐNG CẢNH GIỚI, ĐAN DƯỢC (PHẨM 1 – ĐẾ PHẨM), LINH DƯỢC & ĐỊA LÝ ĐẤU KHÍ ĐẠI LỤC

> **Mã tài liệu**: `tu_dien_thuc_the/04_Tu_Dien_Dan_Duoc_Linh_Duoc_Va_Dia_Danh.md`  
> **Vai trò biên soạn**: Chuyên Gia Biên Tập Bách Khoa Toàn Thư Nguyên Tác Đấu Phá Thương Khung (*Canon Lore Archivist*)  
> **Phạm vi chuẩn hóa**: Đối chiếu 100% nguyên tác *Đấu Phá Thương Khung* của Thiên Tàm Thổ Đậu (bản chuẩn **1648 chương** mạng Việt Nam / Wuxiaworld, tương ứng bản gốc Qidian ~1623 chương) và đồng bộ tuyệt đối tên gọi, cảnh giới, khoảng chương với toàn bộ **20 hồ sơ Arc** (`Arc_01` → `Arc_20`) trong `e:\Project\DauPhaMMO\docs\story_canon\`.  
> **Kiến trúc song tầng bắt buộc**: Mỗi chuyên mục được trình bày song song hai lớp độc lập — **Tầng 1 (Nguyên Tác Tiêu Viêm — Chuẩn 100% Canon)** và **Tầng 2 (Điểm Chạm & Thiết Kế Trải Nghiệm MMO `DauPhaMMO` — Thuần Nội Dung, Không Code)** — kèm **Báo Cáo Soát Lỗi Canon Chéo** với dữ liệu hiện hành (`realms.json`, `alchemy_items.json`, `mmo_zones.json`, `world_maps/*.json` và hệ thống tài liệu cũ `DauPhaThuongKhung/docs/`).

---

## MỤC LỤC TRA CỨU NHANH

1. [PHẦN I — HỆ THỐNG TU LUYỆN CHUẨN NGUYÊN TÁC (ĐẤU KHÍ · LINH HỒN · LUYỆN DƯỢC SƯ)](#phần-i--hệ-thống-tu-luyện-chuẩn-nguyên-tác-đấu-khí--linh-hồn--luyện-dược-sư)
2. [PHẦN II — BÁCH KHOA ĐAN DƯỢC KINH ĐIỂN (NHẤT PHẨM → ĐẾ PHẨM)](#phần-ii--bách-khoa-đan-dược-kinh-điển-nhất-phẩm--đế-phẩm)
3. [PHẦN III — TỪ ĐIỂN LINH DƯỢC, THIÊN TÀI ĐỊA BẢO & HỆ THỐNG MA HẠCH](#phần-iii--từ-điển-linh-dược-thiên-tài-địa-bảo--hệ-thống-ma-hạch)
4. [PHẦN IV — BẢN ĐỒ ĐỊA LÝ ĐẤU KHÍ ĐẠI LỤC, BÁT TỘC KHÔNG GIAN & QUY HOẠCH ZONE MMO](#phần-iv--bản-đồ-địa-lý-đấu-khí-đại-lục-bát-tộc-không-gian--quy-hoạch-zone-mmo)
5. [PHẦN V — BÁO CÁO SOÁT LỖI CANON CHÉO (AUDIT REPORT)](#phần-v--báo-cáo-soát-lỗi-canon-chéo-audit-report)

---

## PHẦN I — HỆ THỐNG TU LUYỆN CHUẨN NGUYÊN TÁC (ĐẤU KHÍ · LINH HỒN · LUYỆN DƯỢC SƯ)

Thế giới *Đấu Phá Thương Khung* không có phép thuật hay ma pháp hoa mỹ; vạn vật cường thịnh đều xoay quanh ba trục tu luyện liên kết chặt chẽ: **Thập Nhị Đại Cảnh Giới Đấu Khí**, **Tứ Đại Cảnh Giới Linh Hồn**, và **Thập Phẩm Luyện Dược Sư**. Một cường giả có thể dựa vào Đấu Khí xé rách thương khung, nhưng chỉ khi kết hợp Linh Hồn lực và Dị Hỏa mới đủ tư cách bước lên đỉnh cao Đan Đạo, hiệu lệnh vạn tông.

### 1.1. Thập Nhị Đại Cảnh Giới Đấu Khí (12 Đại Cảnh Giới + Cửu Chuyển & Bán Thánh)

#### Tầng 1 — Nguyên Tác Tiêu Viêm (Chuẩn 100% Canon)

Toàn bộ con đường tu luyện Đấu Khí gồm **12 Đại Cảnh Giới**. Ngoại trừ **Đấu Chi Khí** (chia 1–9 Đoạn), **Bán Thánh** (chia 3 tiểu bậc Sơ – Trung – Cao Cấp) và **Đấu Đế** (cực hạn vị diện), các cảnh giới còn lại đều chia **Nhất Tinh → Cửu Tinh** (riêng **Đấu Tôn** sau Cửu Tinh Đỉnh Phong phải trải qua bước chuyển hóa sinh mệnh đặc biệt gọi là **Cửu Chuyển Đấu Tôn**, còn mỗi Tinh của **Đấu Thánh** chia tiếp thành *Sơ kỳ – Trung kỳ – Hậu kỳ* với khoảng cách thực lực một trời một vực).

```mermaid
flowchart TD
    R1["1. Đấu Chi Khí (1-9 Đoạn)"] -->|"Tụ Khí Tán (Tứ Phẩm) / Tự Ngưng Khí Toàn"| R2["2. Đấu Giả (1-9 Tinh)"]
    R2 -->|"Khí Hóa Dịch - Quán Thông Kinh Mạch"| R3["3. Đấu Sư (1-9 Tinh)"]
    R3 -->|"Dịch Ngưng Tinh - Tam Văn Thanh Linh Đan"| R4["4. Đại Đấu Sư (1-9 Tinh)"]
    R4 -->|"Tinh Hóa Cầu Gai - Địa Tâm Thối Thể Nhũ"| R5["5. Đấu Linh (1-9 Tinh)"]
    R5 -->|"Đấu Khí Hóa Dực - Thôn Phệ Dị Hỏa / Tích Lũy"| R6["6. Đấu Vương (1-9 Tinh)"]
    R6 -->|"Điều Động Thiên Địa Năng Lượng"| R7["7. Đấu Hoàng (1-9 Tinh)"]
    R7 -->|"Phá Tông Đan / Thiên Sơn Huyết Đàm"| R8["8. Đấu Tông (1-9 Tinh)"]
    R8 -->|"Chưởng Khống Không Gian / Âm Dương Huyền Long Đan"| R9["9. Đấu Tôn (1-9 Tinh)"]
    R9 -->|"Tán Khí Ngưng Tinh 9 Vòng"| R9B["9B. Cửu Chuyển Đấu Tôn (1-9 Chuyển)"]
    R9B -->|"Lột Xác Phàm Thai / Bồ Đề Đan"| R10["10. Bán Thánh (Sơ / Trung / Cao Cấp)"]
    R9B -.->|"Kỳ Tích Bồ Đề Tâm + Bách Thế Luân Hồi (Tiêu Viêm nhảy thẳng)"| R11
    R10 -->|"Ngưng Tụ Thánh Uy / Bồ Đề Đại Hoàn Đan"| R11["11. Đấu Thánh (1-9 Tinh · Sơ/Trung/Hậu)"]
    R11 -->|"Bản Nguyên Đế Khí / Truyền Thừa Cổ Đế / Đế Phẩm Sồ Đan"| R12["12. Đấu Đế (Cực Hạn Đấu Khí Đại Lục)"]
    R12 -.->|"Phá Toái Hư Không (Ngũ Đế Phá Không)"| GTW["Đại Thiên Thế Giới (Chí Tôn Cảnh)"]
```

##### Bảng Chi Tiết 12 Đại Cảnh Giới Đấu Khí (Kèm Lộ Trình Thực Chiến Chuẩn Canon Của Tiêu Viêm)

| Bậc | Đại Cảnh Giới | Phân Chia Tiểu Cảnh Giới Chuẩn Nguyên Tác | Hình Thái Đan Điền & Năng Lực Đặc Trưng | Tương Đương Ma Thú | Dấu Mốc Đột Phá Chuẩn Canon Của Tiêu Viêm |
| :---: | :--- | :--- | :--- | :---: | :--- |
| **1** | **Đấu Chi Khí** *(斗之气)* | 1 Đoạn → 9 Đoạn *(Khởi điểm, chưa tu Công Pháp)* | Tích tụ khí lưu sơ khai ôn dưỡng gân cốt. Chưa thể ngoại phóng hay tu luyện Công Pháp, chỉ có thể luyện Đấu Kỹ cấp thấp bổ trợ thân thể. | — *(Phàm thú)* | **Arc 01 (Ch.1–69)**: 11 tuổi từng đạt 10 Đoạn/Đấu Giả → tụt còn 3 Đoạn suốt 3 năm do Dược Lão hút khí → dùng *Trúc Cơ Linh Dịch* từ 3 Đoạn vọt 7 Đoạn (Lễ Thành Niên) → 9 Đoạn Đỉnh Phong. |
| **2** | **Đấu Giả** *(斗者)* | 1 – 9 Tinh | **Ngưng Tụ Đấu Khí Toàn (Khí Tuyền)** trong Đan Điền; chính thức mở **Nội Thị** và tu luyện Công Pháp (*Phần Quyết* khởi đầu Hoàng Giai Đê Cấp). Đấu Khí lưu chuyển trong kinh mạch cường hóa thân thể. | Nhất Giai Ma Thú | **Arc 01 (Ch.70–106) → Arc 02 (Ch.105–157)**: Nuốt **Tứ Phẩm Tụ Khí Tán** (Dược Lão luyện bằng Cốt Linh Lãnh Hỏa) lên Nhất Tinh Đấu Giả (Ch.70), rời Ô Thản Thành ở 1–2 Tinh Đấu Giả; khổ tu Ma Thú Sơn Mạch đạt Cửu Tinh Đấu Giả. |
| **3** | **Đấu Sư** *(斗师)* | 1 – 9 Tinh | Đấu Khí trong Khí Toàn nén lại **Hóa Lỏng (Khí Dịch)**; thi triển **Đấu Khí Sa Y** (lớp lụa khí bảo vệ quanh thân) và bắt đầu ngoại phóng Đấu Khí qua binh khí. | Nhị Giai Ma Thú | **Arc 02 (Ch.158) → Arc 04 (Ch.324)**: Nuốt **Tử Hỏa** (Tử Tinh Dực Sư Vương) tại Tiểu Sơn Cốc lên Nhất Tinh Đấu Sư (Phần Quyết lên Hoàng Giai Trung Cấp); sau khi nuốt `#19 Thanh Liên Địa Tâm Hỏa` (Arc 03) lên Tứ Tinh Đấu Sư; luyện hóa Lạc Độc (Arc 04) lên Đấu Sư Đỉnh Phong. |
| **4** | **Đại Đấu Sư** *(大斗师)* | 1 – 9 Tinh | Khí Dịch kết tinh thành **Đấu Tinh hình thoi** cứng rắn; ngưng tụ **Đấu Khí Khải Giáp** bao phủ toàn thân và **Đấu Khí Ngoại Phóng** thành kình khí, kiếm mang, xích mang tầm xa. | Tam Giai Ma Thú | **Arc 04–05 (Ch.325–385) → Arc 07 (Ch.515)**: Uống **Tam Văn Thanh Linh Đan** + Tử Tinh Nguyên đột phá Nhị Tinh Đại Đấu Sư trước Nhất Thượng Vân Lam Sơn; rời Gia Mã đạt 4–5 Tinh; Chung kết Ngoại Viện Già Nam lên Lục Tinh; vào Nội Viện đạt Đại Đấu Sư Đỉnh Phong. |
| **5** | **Đấu Linh** *(斗灵)* | 1 – 9 Tinh | Đấu Tinh lớn mạnh chuyển thành **cầu gai (hải đởm)** sắc nhọn; năng lực **Đấu Khí Ngưng Vật** (hóa đấu khí thành thực thể vũ khí, khiên chắn, thú ảnh), lượng Đấu Khí tăng gấp nhiều lần. | Tứ Giai Ma Thú | **Arc 07 (Ch.515–585) → Arc 08**: Luyện hóa **Địa Tâm Thối Thể Nhũ** đột phá Nhất Tinh Đấu Linh; tại Đại Thi Đấu Cường Bảng đạt Ngũ–Lục Tinh Đấu Linh (hòa Bá Thương Liễu Kình). |
| **6** | **Đấu Vương** *(斗王)* | 1 – 9 Tinh | **Đấu Khí Hóa Dực** — không cần Phi Hành Đấu Kỹ (*Tử Vân Dực*) vẫn tự ngưng tụ đôi cánh năng lượng bay lượn tự do; bước đầu cảm nhận và dẫn động một lượng nhỏ năng lượng thiên địa ngoại giới. | Ngũ Giai Ma Thú *(Biết nói tiếng người)* | **Arc 08 (Ch.600–665) → Arc 09 (Ch.751)**: Bị `#14 Vẫn Lạc Tâm Viêm` kéo xuống đáy Thiên Phần Tháp 2 năm, nhờ Địa Linh Đan + Âm Dương Huyền Long Đan (Phá Nhi Hậu Lập) đột phá thẳng lên Nhất Tinh Đấu Vương → củng cố Tam–Lục Tinh → Tam Thượng Vân Lam Sơn dùng Đấu Vương chém chết Tam Tinh Đấu Tông Vân Sơn! |
| **7** | **Đấu Hoàng** *(斗皇)* | 1 – 9 Tinh | **Điều Động Thiên Địa Năng Lượng** dồi dào từ ngoại giới bổ sung vào công kích và phòng ngự; có thể đứng lơ lửng ngắn trên không trung mà không cần vỗ cánh, uy áp áp chế tuyệt đối người dưới Đấu Vương. | Lục Giai Ma Thú *(Dùng Hóa Hình Đan hóa người)* | **Arc 09 (Ch.752–938) → Arc 10 (Ch.1005)**: Bế quan sơn cốc (Tử Nghiên hộ pháp) đột phá Nhất Tinh Đấu Hoàng (Ch.752); qua trận Độc Tông, Ma Viêm Cốc và Bắc Vực Trung Châu đạt Cửu Tinh Đấu Hoàng Đỉnh Phong. |
| **8** | **Đấu Tông** *(斗宗)* | 1 – 9 Tinh | **Đạp Hư Không** (đi đứng trên không như đất bằng không cần cánh) và **Điều Động & Phong Tỏa Không Gian** sơ bộ; có thể lưu giữ tinh thần lực tạo Không Gian Thuyền/Ấn. Mốc phân định *"Dưới Đấu Tông đều là kiến hôi"*. | Thất Giai Ma Thú *(Tự hóa hình nhân)* | **Arc 10 (Ch.1006) → Arc 12 (Ch.1211)**: Tẩy lễ đáy **Thiên Sơn Huyết Đàm** lên Nhất Tinh Đấu Tông; được Cổ Huân Nhi hóa giải Ma Độc Ban (Arc 11) lên Tứ–Ngũ Tinh; bế quan nửa năm luyện hóa `#9 Tam Thiên Diễm Viêm Hỏa` (Arc 12) nhảy vọt lên **Cửu Tinh Đấu Tông Đỉnh Phong**. |
| **9** | **Đấu Tôn** *(斗尊)* & **Cửu Chuyển Đấu Tôn** | • **1 – 9 Tinh Đấu Tôn**<br>• **Cửu Tinh Đỉnh Phong → Nhất Chuyển đến Cửu Chuyển Đấu Tôn** *(9 lần tán khí ngưng tinh trước khi hóa Thánh)* | **Chưởng Khống & Xé Rách Không Gian**, tự kiến tạo **Không Gian Trùng Động**, mở phòng ngự không gian và **Hóa Không Gian Chi Lực vi bản dụng**. Đạt Cửu Tinh Đỉnh Phong phải trải qua **Cửu Chuyển Thành Thánh**: mỗi "Chuyển" nén cô đặc toàn bộ Đấu Khí lên một tầm chất lượng mới, cực kỳ gian nan. | Bát Giai Ma Thú *(Sơ → Đỉnh)* | **Arc 13 (Ch.1230) → Arc 15 (Ch.1426)**: Bị Trích Tinh Lão Quỷ đánh trọng thương ở Vong Hồn Sơn Mạch, hôn mê 1 năm nhờ Âm Dương Huyền Long Đan đột phá Nhất Tinh Đấu Tôn; kế thừa `#11 Cốt Linh Lãnh Hỏa` lên Tứ Tinh; Thiên Mộ lần 1 (Arc 14, 1,5 năm Hoán Huyết) lên **Bát Tinh Đấu Tôn Đỉnh Phong**; Bách Thế Luân Hồi dưới Bồ Đề Cổ Thụ (Arc 15, Ch.1426) vọt lên **Cửu Chuyển Đấu Tôn Đỉnh Phong**. |
| **10** | **Bán Thánh** *(半圣)* | **Sơ Cấp · Trung Cấp · Cao Cấp** *(có vùng giao thoa gọi là Chuẩn Thánh)*<br>*(Lưu ý Canon: Không chia 1–9 Tinh; "Cửu Chuyển" thuộc bậc 9B ngay trước Bán Thánh!)* | Ngưỡng cửa lột xác từ Phàm sang Thánh; huyết nhục và Đấu Khí bắt đầu mang **Thánh Uy**, có thể áp chế tuyệt đối mọi Cửu Chuyển Đấu Tôn, miễn nhiễm hoàn toàn Không Gian Phong Tỏa của bậc dưới. Đại diện kinh điển: Dược Trần phục sinh (Cao Cấp Bán Thánh), Thanh Tiên Tử, Thiên Minh Lão Yêu, Cốt U Thánh Giả. | Bát Giai Đỉnh / Bán Thánh Thú | **Tiêu Viêm BỎ QUA HOÀN TOÀN BÁN THÁNH!** Tại hậu sơn Tinh Vẫn Giới (Arc 15, Ch.1433–1438), chàng hóa kén 2 năm luyện hóa **Bồ Đề Tâm**, nhảy vọt thẳng từ Cửu Chuyển Đấu Tôn Đỉnh Phong lên **Nhất Tinh Đấu Thánh Sơ Kỳ**! |
| **11** | **Đấu Thánh** *(斗圣)* | **1 – 9 Tinh** *(Mỗi Tinh chia rành mạch 3 tiểu bậc: **Sơ kỳ · Trung kỳ · Hậu kỳ**)* | **Cử Thủ Đầu Túc Hủy Thiên Diệt Địa**, một ý niệm mở ra **Tiểu Thế Giới Độc Lập** (như Cổ Giới, Hồn Giới, Dược Giới), thi triển **Hư Không Tạo Hóa**, cải thiên hoán địa. Chênh lệch dù chỉ 1 tiểu kỳ (như Sơ kỳ vs Hậu kỳ cùng Tinh) đã gần như không thể vượt qua nếu thiếu Dị Hỏa / Đế Tộc Huyết Mạch. Toàn đại lục trước Song Đế chỉ có **4 vị Cửu Tinh Đấu Thánh**: Cổ Nguyên (9★ đỉnh), Hồn Thiên Đế (9★ đỉnh), Chúc Khôn (9★ đỉnh), `#2 Hư Vô Thôn Viêm` (9★ sơ). | Cửu Giai Ma Thú *(Thánh Thú)* | **Arc 15 (Ch.1438) → Arc 19 (Ch.1639)**: Xuất quan **Nhất Tinh Sơ Kỳ** (Ch.1438) → Nhị Tinh (Cửu U Hoàng Tuyền, Arc 16) → 2 năm song tu `#3 Tịnh Liên Yêu Hỏa` lên **Ngũ Tinh Sơ Kỳ** (Ch.1525) → Hư Không Lôi Trì lên Ngũ Tinh Hậu Kỳ (Arc 17) → nuốt Cửu Phẩm Huyền Đan lên **Lục Tinh Trung Kỳ** (Ch.1585) → nuốt **Lôi Kiếp Đan** lên **Thất Tinh Sơ → Hậu Kỳ** (Ch.1613–1639). |
| **12** | **Đấu Đế** *(斗帝)* | **Chí Tôn Độc Tôn** *(Cực hạn của Đấu Khí Đại Lục — không chia Tinh)* | **Cải Biến Huyết Mạch Toàn Tộc** (*"Nhất nhân đắc đạo, toàn tộc thăng thiên"* — hậu duệ lập tức thức tỉnh Đế Tộc Huyết Mạch), chưởng khống **Bản Nguyên Đế Khí**, có quyền năng **Phá Toái Vị Diện** mở Đại Thiên Chi Môn phi thăng lên **Đại Thiên Thế Giới** (tương đương cấp độ đầu Chí Tôn / Thiên Chí Tôn sơ nhập khi tiếp tục tu luyện ở Thượng Vị Diện). | Đế Thú *(Chúc Khôn sau thành Đế)* | **Arc 19 (Ch.1640–1647) → Arc 20 (Ch.1648)**: Nhận **Truyền Thừa Đà Xá Cổ Đế (#1 Đế Viêm Bản Nguyên)** trong Thạch Tượng Cổ Đế, vượt thẳng từ Thất Tinh Đấu Thánh Hậu Kỳ lên **ĐẤU ĐẾ — VIÊM ĐẾ**, đánh bại và phong ấn Hồn Thiên Đế, khơi thông Nguyên Khí giúp Cổ Nguyên, Chúc Khôn, Cổ Huân Nhi, Thải Lân thành Đế (**Ngũ Đế Phá Không**). |

> **Ghi Chú Quan Trọng Về "Bán Thánh 3 Chuyển" vs "Cửu Chuyển Đấu Tôn"**: Trong nguyên tác *Đấu Phá Thương Khung*, quá trình **"Chuyển" (Nhất Chuyển → Cửu Chuyển)** diễn ra ở ngưỡng **Đấu Tôn Cửu Tinh Đỉnh Phong** (*Cửu Chuyển Thành Thánh*), gồm 9 lần tán khí cô đặc để chạm ngưỡng **Bán Thánh**; còn bản thân cảnh giới **Bán Thánh** được chia thành **3 tiểu bậc: Sơ Cấp · Trung Cấp · Cao Cấp** (với đỉnh Cao Cấp Bán Thánh đôi khi được gọi là *Chuẩn Thánh*). Bản thiết kế MMO cần phân tách rành mạch hai bước đệm này để vừa chính xác tuyệt đối nguyên tác, vừa giải thích thuyết phục kỳ tích Tiêu Viêm dùng Bồ Đề Tâm vượt thẳng Bán Thánh hóa Thánh!

#### Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`)

* **Triết Lý Tiến Giai 2 Tầng Không Lạm Phát Số**: Giữ cấu trúc **Áp Chế Cảnh Giới (`Realm Suppression`)** và **Xuyên Áp Chế (`Realm Penetration`)** để người chơi cảm nhận rõ uy áp *"Dưới Đấu Tông đều là kiến hôi"*, đồng thời vẫn đánh vượt cấp ngoạn mục nếu đầu tư vào Công Pháp bậc cao, Dị Hỏa/Thú Hỏa, Đấu Kỹ Địa–Thiên Giai và Tinh Thông Linh Hồn.
* **Mở Khóa Cơ Chế Chơi Thực Chiến Theo Từng Đại Cảnh Giới**:
  * **Đấu Giả (`Lv 10`)**: Mở bảng **Nội Thị Kinh Mạch** & hệ thống **Đan Đạo / Công Pháp**.
  * **Đấu Sư → Đại Đấu Sư (`Lv 20–39`)**: Mở khiên hấp thụ **Đấu Khí Sa Y** → **Đấu Khí Khải Giáp** & đòn đánh ngoại phóng tầm trung.
  * **Đấu Vương (`Lv 50`)**: Mở **Đấu Khí Hóa Dực** cho phép bay vượt vực thẳm, sông dung nham và tiếp cận các vách đá hái dược phẩm 4–6.
  * **Đấu Tông (`Lv 70`)**: Mở **Đạp Hư Không** (miễn nhiễm bẫy mặt đất) và kỹ năng khống chế vùng **Không Gian Phong Tỏa** trong PvP/PvE.
  * **Đấu Tôn & Cửu Chuyển (`Lv 80–94`)**: Mở quyền năng **Tự Dựng Không Gian Trùng Động** dịch chuyển nhanh giữa các thành trì đã mở khóa; giai đoạn `Lv 89–94` mở nghi thức **Tán Khí Ngưng Tinh (Cửu Chuyển)** rèn chỉ số Xuyên Áp Chế vĩnh viễn.
  * **Bán Thánh (3 Bậc Sơ/Trung/Cao, `Lv 95–99`) → Đấu Thánh (`Lv 100–119`)**: Mở tính năng **Tiểu Thế Giới Cá Nhân / Bang Hội** (nâng cấp từ Dược Viên), Lĩnh Vực chiến đấu (Domain) và cơ chế **Độ Kiếp Hộ Pháp Co-op** (người chơi bế quan đột phá từ Đấu Tông trở lên phải rủ Tổ đội / Đồng hành canh gác ngoài động trước sóng quái & người chơi đối địch trong Zone Contest/PK!).
  * **Đấu Đế (`Lv 120` — Endgame MMO)**: Không ép mọi người chơi đi cướp *Đế Phẩm Sồ Đan* (độc nhất của cốt truyện Hồn Thiên Đế), mà mở ra **Hậu Kỷ Nguyên Viêm Đế Khơi Thông Nguyên Khí** (sau Arc 19–20): người chơi đạt Đấu Thánh Cửu Tinh Đỉnh Phong hoàn thành chuỗi Raid *Cổ Đế Động Phủ + Tích Tụ Nguyên Khí Thượng Giới* để chứng đạo **Đấu Đế** (danh hiệu cá nhân tùy hệ Hỏa/Lôi/Băng/Độc/Kiếm, không cứng nhắc gọi chung là "Viêm Đế"), mở khóa chế độ chinh phạt liên giới **Đại Thiên Chi Môn**.

---

### 1.2. Tứ Đại Cảnh Giới Linh Hồn (Phàm · Linh · Thiên · Đế Cảnh)

#### Tầng 1 — Nguyên Tác Tiêu Viêm (Chuẩn 100% Canon)

Linh Hồn Lực là linh hồn của nghề Luyện Dược Sư và là vũ khí chí mạng khắc chế Hồn Điện / Hồn Tộc. Theo nguyên tác, Linh Hồn chia đúng **4 Đại Cảnh Giới**, mỗi đại cảnh giới chia thành **4 Tiểu Kỳ** (*Sơ kỳ · Trung kỳ · Hậu kỳ · Đại Viên Mãn*):

| Bậc | Cảnh Giới Linh Hồn | Hình Thái Bản Thể Linh Hồn | Trần Phẩm Cấp Luyện Đan Tương Ứng | Chiến Lực Hồn Kỹ & Tương Quan Cảnh Giới | Dấu Mốc Tu Luyện Của Tiêu Viêm |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **1** | **Phàm Cảnh** *(凡境)* | **Vô hình vô chất**, chỉ tỏa ra dưới dạng sóng cảm tri (Linh Hồn Cảm Tri Lực). Rời khỏi nhục thân sẽ suy yếu rất nhanh. | **Nhất Phẩm → Thất Phẩm Sơ/Trung Cấp** *(Phàm Cảnh Đại Viên Mãn chạm ngưỡng Thất Phẩm)* | Cảm ứng dược tính, điều khiển lò đan và Dị Hỏa sơ cấp; dễ bị xiềng xích Hồn Điện trói buộc. | **Arc 01 – Arc 11**: Rèn luyện nhờ thiên phú xuyên không *"hai kiếp linh hồn"* + Dược Lão chỉ điểm, đạt Phàm Cảnh Đại Viên Mãn trước khi tới Thánh Đan Thành. |
| **2** | **Linh Cảnh** *(灵境)* | **Hóa Hư Vi Thực**, linh hồn ngưng tụ hình dáng mờ ảo có thực chất, có thể ly thể trong thời gian dài và xuất chưởng công kích trực diện bằng hồn lực. | **Thất Phẩm Cao Cấp → Bát Phẩm (1–9 Sắc Đan Lôi)** | Miễn nhiễm uy áp Hộ Pháp Hồn Điện; đối kháng trực tiếp cường giả Đấu Tông – Đấu Tôn bằng Hồn Kỹ (*Thái Nhất Hồn Quyết*, *Hồn Thủ Ấn*). | **Arc 12 (Ch.1140–1175)**: Khảo hạch Ngũ Đại Gia Tộc tại Đan Tháp làm nổ tung Bia Trắc Hồn ở **Linh Cảnh Sơ Kỳ**, sau Đan Hội đạt **Linh Cảnh Trung Kỳ → Đại Viên Mãn** (Arc 13, nhờ Hồn Anh Quả & phục sinh Dược Trần). |
| **3** | **Thiên Cảnh** *(天境)* | **Ngưng Thực Như Chân Nhân**, linh hồn tách khỏi nhục thân vẫn tự do hành động, ẩn chứa uy năng thiên địa, có thể thi triển sóng âm chấn nát hồn phách bậc dưới. | • **Sơ – Hậu Kỳ**: **Cửu Phẩm Bảo Đan**<br>• **Đại Viên Mãn**: **Cửu Phẩm Huyền Đan** *(Dược Trần, Đan Tháp Lão Tổ, Hồn Hư Tử, Dược Đan)* | Sánh ngang cường giả **Bán Thánh → Đấu Thánh** về mặt tinh thần; lĩnh ngộ tuyệt học sóng âm Thiên Giai như **Hoàng Tuyền Thiên Nộ** (lấy tại Cửu U Hoàng Tuyền Huyết Đàm, Arc 16). | **Arc 14 (Ch.1364) → Arc 17 (Ch.1570)**: Lần 1 vào Thiên Mộ đột phá **Thiên Cảnh Sơ Kỳ**; sau khi hấp thụ linh hồn lực & luyện đan Cửu Phẩm đạt **Thiên Cảnh Đại Viên Mãn** (đánh bại Hồn Hư Tử tại Dược Điển). |
| **4** | **Đế Cảnh** *(帝境)* | **Bất Diệt Chi Hồn — Tái Tạo Nhục Thân**, mỗi sợi hồn lực đều mang Đế Uy chí cao, một ý niệm bao trùm cả một đại vực, chấn vỡ vạn tà trận của Hồn Tộc. | **Cửu Phẩm Kim Đan** *(cần thêm Nguyên Khí)* & **Đế Phẩm Đan Dược** | Toàn đại lục ngàn năm tuyệt tích! Tiêu Huyền năm xưa chạm ngưỡng nhưng thất bại; sau này chỉ có **Tiêu Viêm** và **Hồn Thiên Đế** đạt tới. Cho phép Tiêu Viêm tru sát Hồn Diệt Sinh trong nháy mắt và tái tụ Đế Thân sau khi tự thiêu phong ấn Hồn Đế! | **Arc 17–18 (Ch.1596–1600)**: Tái nhập **Thiên Mộ Tầng Ba lần 2**, hợp lực cùng tàn hồn tổ tiên **Tiêu Huyền** diệt Thiên Mộ Chi Hồn; Tiêu Huyền tự thiêu đốt nốt tia tàn niệm tinh luyện bản nguyên hồn lực giúp Tiêu Viêm chứng đạo **Đế Cảnh Linh Hồn**! |

#### Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`)

* **Trải Nghiệm Nhập Vai Linh Hồn Thực Chiến**:
  * **Radar Linh Hồn Cảm Tri**: Phóng sóng quét phát hiện mạch linh dược quý ẩn sau sương mù/vách núi, mật thất di hài tiền bối, và **Đặc Vụ Hồn Điện / Thích Khách tàng hình** trong Zone Contest & Free PK.
  * **Khắc Chế Tộc Hệ Hồn Điện**: Các Boss & Elite Hồn Điện sở hữu lớp *Hồn Giáp* kháng mạnh sát thương vật lý; tổ đội bắt buộc có Luyện Dược Sư hoặc người chơi tu **Linh Hồn Công Pháp** (cùng Dị Hỏa) phá vỡ Hồn Giáp và **Tịnh Hóa Túi Hồn** thu *Bản Nguyên Hồn Châu* tăng điểm Linh Hồn.
  * **Sự Kiện Khảo Hạch Bia Trắc Hồn (Đan Tháp)**: Bảng xếp hạng tuần (Weekly Leaderboard) tại Thánh Đan Thành cho phép người chơi đo cường độ Linh Hồn (Phàm / Linh / Thiên / Đế Cảnh) nhận danh hiệu và giảm phí đấu giá toàn máy chủ.

---

### 1.3. Thập Phẩm Luyện Dược Sư, Cơ Chế Đan Lôi, Đan Dược Hóa Hình & Thiên Đỉnh Bảng

#### Tầng 1 — Nguyên Tác Tiêu Viêm (Chuẩn 100% Canon)

Điều kiện tiên quyết để trở thành Luyện Dược Sư là sở hữu **Hỏa thuộc tính thể chất** kèm **một tia Mộc chi khí** làm chất xúc tác (Hỏa sinh từ Mộc) và **Linh Hồn Cảm Tri Lực** vượt trội phàm nhân. Luyện Dược Sư được chia từ **Nhất Phẩm đến Cửu Phẩm** (và **Đế Phẩm** trong truyền thuyết), nhận huy hiệu đặc trưng do Công Hội Luyện Dược Sư / Đan Tháp cấp phát (ví dụ: Nhất Phẩm 1 vạch gợn sóng vàng trên biểu tượng dược đỉnh → Cửu Phẩm 9 vạch / Tháp Ấn Đan Tháp).

##### A. Bảng Thập Phẩm Luyện Dược Sư, Đan Lôi & Hiện Tượng Thiên Địa Chuẩn Canon

| Phẩm Cấp | Phân Bậc Chi Tiết | Yêu Cầu Linh Hồn | Yêu Cầu Hỏa Chủng Tối Thiểu | Hiện Tượng Thành Đan / Đan Lôi / Hóa Hình Chuẩn Nguyên Tác | Vị Thế Trên Đại Lục & Ví Dụ Nhân Vật |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **Nhất – Tam Phẩm** | Sơ / Trung / Cao | Phàm Cảnh Sơ – Trung Kỳ | Đấu Khí Hỏa / Thú Hỏa sơ cấp | Tỏa đan hương dịu nhẹ; Tam Phẩm trở lên có thể xuất hiện quang trụ nhạt. Không có Đan Lôi. | Quý tộc địa phương kính trọng tại Tây Bắc (*Liễu Tịch* 1 Phẩm, *Tiêu Viêm* đậu 2 Phẩm tại Hắc Nham Thành Ch.166). |
| **Tứ – Ngũ Phẩm** | Sơ / Trung / Cao | Phàm Cảnh Trung – Hậu Kỳ | Đấu Khí Hỏa tinh thuần / Thú Hỏa / Dị Hỏa | Xuất hiện **Đan Văn** trên thân đan (đỉnh cao là *Tam Văn Thanh Linh Đan* Tứ Phẩm khắc 3 đường vân qua 3 loại lửa). | Đại Sư cấp Đế Quốc Tây Bắc (*Áo Thác, Phất Lan Khắc* 4 Phẩm; *Pháp Mã* 5 Phẩm; *Tiêu Viêm* lên 5 Phẩm ở Arc 07 thắng Hàn Nhàn). |
| **Lục Phẩm** | Sơ / Trung / Cao / Đỉnh | Phàm Cảnh Hậu Kỳ – Đại Viên Mãn | Thú Hỏa cao cấp / Hóa Sinh Hỏa / Dị Hỏa | Năng lượng thiên địa tụ hội tạo dị tượng mây tụ quanh lò; đan dược đạt cực phẩm có thể kích hoạt biến hóa nguyên tố mạnh. | **Đan Vương** cấp đế quốc Tây Bắc (*Cổ Hà* 6 Phẩm Đỉnh, *Hàn Phong* 6 Phẩm Đỉnh Quyển II, *Tiêu Viêm* lên 6 Phẩm ở Arc 08–09). |
| **Thất Phẩm** | Sơ / Trung / Cao / Đỉnh | Phàm Cảnh Đại Viên Mãn → Linh Cảnh Sơ Kỳ | Dị Hỏa hoặc Hỏa Chủng cực phẩm | **Bắt đầu xuất hiện Đan Lôi & Linh Trí Sơ Khai!**<br>• *Thất Phẩm Sơ–Trung*: Có thể dẫn động **Đan Lôi Đơn Sắc** (*Thiên Hồn Dung Huyết Đan* Ch.933, *Âm Dương Mệnh Hồn Đan* Ch.1077).<br>• *Thất Phẩm Cao Cấp*: Đan dược có linh tính biết bay trốn khỏi đỉnh, đan thân nhuốm sắc (*Hỏa Bồ Đan* Ch.1055). | Tông Sư danh chấn Trung Châu, được Đấu Tông – Đấu Tôn lễ kính (*Tiêu Viêm* luyện Thất Phẩm đầu tiên tại Viêm Minh Ch.933). |
| **Bát Phẩm** | **Phân hạng theo số sắc Đan Lôi (1 → 9 Sắc)** | **Linh Cảnh** (Sơ → Đại Viên Mãn)<br>*(9 Sắc cần Thiên Cảnh Sơ Kỳ)* | **Dị Hỏa** *(Bắt buộc cho sắc cao)* | **Cơ Chế Đan Lôi 1–9 Sắc & Đan Hóa Thú Hình**: Phẩm chất đan Bát Phẩm đo trực tiếp bằng số màu sắc của Đan Lôi (từ **Nhị Sắc → Ngũ Sắc → Bát Sắc → Cửu Sắc Đan Lôi**). Đan dược có linh trí mạnh, **hóa thành Linh Thú (Đan Thú)** biết phản kháng và chạy trốn! (*Tiêu Viêm* dùng *Thăng Linh Thuật* luyện *Sinh Cốt Dung Huyết Đan* dẫn **Ngũ Sắc Đan Lôi** đoạt Quán Quân Đan Hội, Arc 12). | Đại Tông Sư thượng đẳng tại Đan Vực Trung Châu (*Tam Cự Đầu Đan Tháp, Mộ Cốt, Tào Dĩnh, Đan Thần*, *Dược Trần* đỉnh phong 8 Phẩm Bát–Cửu Sắc trước khi phục sinh). |
| **Cửu Phẩm — Bậc 1: Bảo Đan** *(宝丹)* | Cửu Phẩm Sơ Giai | **Thiên Cảnh** (Sơ – Trung/Hậu Kỳ) | Dị Hỏa cấp cao / Đa Dị Hỏa | **Hắc Ma Lôi Kiếp (黑魔雷)**: Lôi kiếp màu đen hủy diệt vượt xa Cửu Sắc Đan Lôi! Đan dược mang linh trí cực cao, hóa hình linh thú hoặc hình nhân mờ ảo, có thể tự hấp thu năng lượng thiên địa. (*Bồ Đề Đại Hoàn Đan* Ch.1450, *Cửu Âm Hoàng Tuyền Đan* Arc 16). | **Cửu Phẩm Luyện Dược Tông Sư** — địa vị ngang Đấu Thánh sơ–trung giai (*Tiêu Viêm* tấn cấp tại Tiểu Đan Tháp Ch.1451). |
| **Cửu Phẩm — Bậc 2: Huyền Đan** *(玄丹)* | Cửu Phẩm Trung Giai | **Thiên Cảnh Đại Viên Mãn** | Đa Dị Hỏa / Dị Hỏa Top 5 | **Dị Tượng Đan Vũ (Mưa Đan — 丹雨) & Đan Dược Hóa Nhân Hình**: Hấp thu thiên địa năng lượng tới cực hạn tạo cơn mưa linh khí toàn phương viên vạn dặm; linh trí ngang con người, **hóa hình nhân thực thụ** và có thể tự tu luyện thành cường giả! Điển hình bất hủ: **Đan Tháp Lão Tổ** chính là một viên *Cửu Phẩm Huyền Đan* biến dị hóa hình, tu vi **Lục Tinh Đấu Thánh**! (*Cửu Phẩm Huyền Đan* tại Dược Điển Ch.1570 & *Lôi Kiếp Đan* Ch.1611). | Đỉnh phong Luyện Dược Sư đương đại toàn đại lục (*Dược Đan, Dược Vạn Hỏa, Hồn Hư Tử, Thần Nông Lão Nhân, Tiêu Viêm*). |
| **Cửu Phẩm — Bậc 3: Kim Đan** *(金丹)* | Cửu Phẩm Cao Giai | **Đế Cảnh Linh Hồn** + **Nguyên Khí** | Dị Hỏa cực phẩm / Đế Viêm | **Cửu Huyền Kim Lôi (九玄金雷) & Thiên Địa Triều Bái**: Đan kiếp tối cao dưới Đế Phẩm — tia sét vàng kim thuần túy hủy thiên diệt địa. Suốt vạn năm thiếu Nguyên Khí, gần như tuyệt tích trên đại lục (lõi *Cửu Huyền Kim Lôi* chỉ còn tích tụ trong Hư Không Lôi Trì). | Thần thoại Đan Đạo vạn năm hiếm gặp; chỉ tồn tại trong cổ tịch Viễn Cổ Bát Tộc & thời đại Viêm Đế khơi thông Nguyên Khí. |
| **Đế Phẩm (Thập Phẩm)** *(帝品)* | Đế Phẩm Sồ Đan → Đế Phẩm Hoàn Đan | **Đế Cảnh Linh Hồn** + **Bản Nguyên Đế Khí** | **#1 Đế Viêm** *(22 Dị Hỏa quy nhất)* | **Hóa Hình Độc Lập Cấp Bán Đế**: Viên duy nhất xuất hiện trong nguyên tác là **Đế Phẩm Sồ Đan** (phôi thai chưa viên mãn do **Đà Xá Cổ Đế** lưu lại trong Cổ Đế Động Phủ, Ch.1631–1634), hóa hình **lão giả tóc bạc mang chiến lực Bán Đế**, một mình áp đảo cả nhóm Cửu Tinh Đấu Thánh, sở hữu tuyệt kỹ *Hóa Đan Thần Quyết* biến vạn vật thành đan dược! | Đỉnh cao tuyệt đối vượt ngoài luân thường Đấu Khí Đại Lục — chìa khóa châm ngòi Song Đế Chi Chiến. |

##### B. Thiên Đỉnh Bảng (天鼎榜 — 13 Tuyệt Thế Dược Đỉnh Chuẩn Canon)

Song hành với *Dị Hỏa Bảng* (23 loại, trong đó `#1 Đế Viêm` là hợp thể của 22 loại `#2–#23`) là **Thiên Đỉnh Bảng** gồm **13 chiếc Dược Đỉnh hoàn mỹ nhất đại lục** do các luyện khí tông sư thượng cổ đúc nên. Khác với các bản fan-wiki hay tài liệu cũ tự điền đủ 13 tên, **nguyên tác Thiên Tàm Thổ Đậu chỉ chính thức công bố đúng 3 chiếc đỉnh** (10 vị trí còn lại hoàn toàn khuyết danh):

| Thứ Hạng Thiên Đỉnh Bảng | Tên Dược Đỉnh Chuẩn Canon | Chủ Sở Hữu & Dấu Mốc Nguyên Tác | Đặc Tính Nguyên Tác |
| :---: | :--- | :--- | :--- |
| **#1 – #7, #9, #10, #12** | *(Khuyết Danh Nguyên Tác)* | Chưa từng được nêu tên trong 1648 chương gốc. | *(Mọi tên như "Hỗn Nguyên Đế Đỉnh, Hư Vô Đỉnh, Thần Nông Đỉnh, Thiên Diễn Đỉnh..." ở tài liệu cũ đều là sáng tạo mở rộng của game, KHÔNG phải canon!)* |
| **#8** | **Hắc Ma Đỉnh** *(黑魔鼎)* | **Dược Trần** → tặng **Tiêu Viêm** (xuất hiện từ Đại Hội Luyện Dược Sư Gia Mã Ch.303, đồng hành tới tận cuối truyện). | Thân đỉnh đen tuyền trầm trọng, khắc họa đồ đằng hỏa diễm sống động như thật; chịu được sức thiêu đốt của đa Dị Hỏa, tăng mạnh tỷ lệ thành đan và ổn định dược lực cực phẩm. |
| **#11** | **Sơn Dung Đỉnh** *(山熔鼎)* | **Đường Chấn** (Cốc chủ Phần Viêm Cốc — xuất hiện Arc 11 Ch.1051 khi hợp luyện *Hỏa Bồ Đan*). | Thân đỉnh đỏ rực như nham thạch núi lửa, khắc phù văn sơn hỏa; chuyên khuếch đại uy lực hỏa diễm (đặc biệt tương thích `#12 Cửu Long Lôi Cương Hỏa`) và gia tăng độ bền chịu Đan Lôi. |
| **#13** | **Vạn Thú Đỉnh** *(万兽鼎)* | **Hàn Phong** (Dược Hoàng) → **Tiêu Viêm** thu làm chiến lợi phẩm sau khi diệt nhục thân Hàn Phong (Arc 08 Ch.653), sau dùng làm đỉnh phụ / truyền lại. | Thân đỉnh đồ sộ chạm khắc hình vạn thú giương nanh múa vuốt; khi luyện đan ẩn hiện tiếng thú rống chấn nhiếp tạp khí, đặc biệt thích hợp luyện hóa Ma Hạch và tinh huyết Ma Thú cao giai. |

> **Ghi Chú Về Khí Linh & Kỹ Pháp Luyện Đan Kinh Điển**:
> * **Thăng Linh Thuật (升灵术)**: Bí pháp cấm kỵ của Dược Trần — lấy một viên đan dược phụ hoặc tinh hoa dược lực làm "mồi lửa" đốt cháy ở phút cuối, cưỡng ép đẩy phẩm cấp viên đan chính tăng vọt (Tiêu Viêm dùng tại Vòng 3 Đan Hội Trung Châu nâng *Sinh Cốt Dung Huyết Đan* lên **Bát Phẩm Ngũ Sắc Đan Lôi**, Ch.1189).
> * **Luyện Đan Chống Đan Lôi Bằng Khôi Lỗi**: Tiêu Viêm biến hiểm họa Đan Lôi thành cơ duyên độc nhất — đặt **Địa Yêu Khôi / Thiên Yêu Khôi / Bắc Vương** cạnh lò đan để trực tiếp dùng nhục thân đón sét, hấp thụ lôi lực tiến hóa lên cảnh giới Đấu Tôn → Đấu Thánh!

#### Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`)

* **Tiến Trình Nghề Luyện Dược Sư Có Chiều Sâu Xã Hội**:
  * Người chơi chọn phân nhánh nghề **Luyện Dược Sư** phải tới **Phân Hội Công Hội Luyện Dược Sư** (Hắc Nham Thành, Gia Mã Thánh Thành) và sau này là **Đan Tháp (Thánh Đan Thành)** tham gia **Khảo Hạch Thăng Phẩm** thực sự (không tăng tự động theo level!) để nhận Huy Hiệu Luyện Dược Sư (giảm thuế đấu giá, mở khóa Đan Phương cao cấp, được NPC & người chơi thuê luyện đan nhận hoa hồng).
  * **Sự Kiện Thế Giới — Đại Hội Luyện Dược Sư (Gia Mã & Trung Châu)**: Tổ chức định kỳ theo mùa (Seasonal PvP Crafting Tournament) theo đúng 3 vòng canon: *Vòng 1 Linh Hồn Ảo Cảnh / Tốc Độ Tinh Luyện → Vòng 2 Săn Dược Trong Vạn Dặm Đan Giới (PvPvE sinh tồn) → Vòng 3 Chung Kết Thánh Đan Quảng Trường* (có cơ chế đỡ sóng âm/ám toán Linh Hồn và nút lật kèo *Thăng Linh Thuật*).
  * **Co-op Độ Đan Lôi & Săn Bắt Đan Thú Trên Bản Đồ Mở**: Khi một Luyện Dược Sư MMO luyện đan từ **Thất Phẩm trở lên**, bầu trời toàn Zone xuất hiện mây kiếp báo hiệu! Chủ lò có thể lập **Tổ Đội Hộ Đan (4–8 người)** cùng Khôi Lỗi đứng quanh Dược Đỉnh đánh tan các đợt Đan Lôi (1–9 Sắc / Hắc Ma Lôi) và rượt bắt **Đan Thú / Đan Linh Hóa Hình** phóng ra khỏi đỉnh trước khi nó độn không bỏ trốn (nếu luyện trong Free PK Zone như Hắc Giác Vực, người chơi khác có thể kéo tới cướp đan — tạo kịch tính sinh tử đúng chất giang hồ!).
  * **Kinh Tế "Hắc Bào Đấu Giá"**: Người chơi được phép mặc đạo cụ **Hắc Bào Ẩn Danh** ký gửi đan dược cực phẩm lên sàn Đấu Giá Mễ Đặc Nhĩ / Bát Phiến Môn / Đan Tháp để ẩn ID tránh bị bang phái thù địch truy sát ngoài thành!
  * **Quy Hoạch Dược Đỉnh Chuẩn Canon**: Giữ đúng 3 Danh Đỉnh canon (**#8 Hắc Ma Đỉnh**, **#11 Sơn Dung Đỉnh**, **#13 Vạn Thú Đỉnh**) làm trang bị Truyền Thuyết (Legendary Cauldron) gắn với cốt truyện chính; 10 vị trí khuyết danh trên Thiên Đỉnh Bảng nếu mở rộng cho Endgame Raid MMO phải gắn nhãn **[Bí Đỉnh Mở Rộng MMO — Nguyên Tác Khuyết Danh]** để giữ trọn tính liêm chính canon.

---

## PHẦN II — BÁCH KHOA ĐAN DƯỢC KINH ĐIỂN (NHẤT PHẨM → ĐẾ PHẨM)

### 2.1. Tầng 1 — Nguyên Tác Tiêu Viêm (Chuẩn 100% Canon: 35 Đan Dược & Dược Dịch Kinh Điển)

Trong nguyên tác *Đấu Phá Thương Khung*, phẩm cấp đan dược được định đoạt bởi **độ phức tạp dược lý, độ khó dung hợp và yêu cầu Linh Hồn Lực**, KHÔNG đơn thuần chỉ dựa vào cảnh giới người uống (điển hình nhất là **Tụ Khí Tán** tuy phục vụ Đấu Chi Khí 9 Đoạn nhưng lại thuộc hàng **Tứ Phẩm Đan Dược** do yêu cầu khống chế cuồng bạo đấu khí cực kỳ tinh vi để bảo vệ kinh mạch non nớt!).

#### A. Nhóm Phẩm 1 – Phẩm 4 (Nền Tảng Tây Bắc & Đế Quốc Gia Mã)

| STT | Tên Đan Dược (Hán – Việt) | Phẩm Cấp Chuẩn Canon | Chủ Dược & Nguyên Liệu Cốt Lõi | Công Dụng, Quy Tắc & Giới Hạn Nguyên Tác | Mốc Chương & Arc Tiêu Biểu |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **01** | **Hồi Xuân Tán** *(回春散)* | **Nhất Phẩm** *(Dược Tán)* | Thảo dược cầm máu sơ cấp. | Thuốc trị ngoại thương thông dụng nhất do Liễu Tịch luyện giúp Gia Liệt Gia độc chiếm Phường Thị Ô Thản Thành. | **Arc 01** (Ch.76–88) |
| **02** | **Ngưng Huyết Tán** *(凝血散)* | **Nhất Phẩm** *(Dược Tán)* | Ngưng Huyết Thảo và thảo dược cầm máu ôn hòa. | Dược tán trị thương **hiệu lực vượt trội Hồi Xuân Tán** do Dược Lão truyền phương cho Tiêu Gia sản xuất, trực tiếp đánh sập thế độc quyền kinh tế của Gia Liệt Gia. | **Arc 01** (Ch.78–95) |
| **03** | **Tăng Khí Tán** *(增气散)* | **Nhất Phẩm** *(Cấm/Hỗ trợ)* | Dược thảo kích phát Đấu Chi Khí. | Kích phát tạm thời 1–2 đoạn Đấu Chi Khí nhưng có hậu quả làm phù phiếm căn cơ. Tiêu Ninh từng cắn thuốc ép lực lượng sát Cửu Đoạn trong Lễ Thành Niên nhưng vẫn bại dưới tay Tiêu Viêm. | **Arc 01** (Ch.40–45) |
| **04** | **Trúc Cơ Linh Dịch** *(筑基灵液)* | **Nhị Phẩm** *(Dược Dịch)* | **Tử Diệp Lan Thảo** + **Tẩy Cốt Hoa (5 năm)** + **Nhất Giai Mộc Hệ Ma Hạch**. | Dược dịch ngọc bích đầu tiên Dược Lão luyện cho Tiêu Viêm ngâm mình tẩy kinh phạt tủy: tăng gấp bội tốc độ hấp thu Đấu Chi Khí (chỉ dùng hiệu quả nhất ở giai đoạn Đấu Chi Khí 1–9 Đoạn). Đấu giá Mễ Đặc Nhĩ bán giá cực cao. | **Arc 01** (Ch.10–24) |
| **05** | **Hồi Khí Đan** *(回气丹)* | **Nhị Phẩm** | Thảo dược hệ Thủy/Mộc sơ cấp + Ma Hạch Cấp 1–2. | Đan dược chiến đấu tiêu chuẩn giúp Đấu Giả – Đấu Sư nhanh chóng bổ sung Đấu Khí tiêu hao giữa trận. | **Arc 01 – Arc 02** |
| **06** | **Hộ Mạch Đan** *(护脉丹)* | **Tam Phẩm** | Thảo dược củng cố kinh mạch + Ma Hạch Cấp 3. | Bọc một lớp màng bảo vệ quanh kinh mạch khi đột phá bình cảnh hoặc cưỡng ép thi triển Đấu Kỹ quá tải, giảm thiểu tổn thương phản phệ. | **Arc 02 – Arc 04** |
| **07** | **Tụ Khí Tán** *(聚气散)* | **Tứ Phẩm!!** *(Rất hay bị ghi nhầm thành Nhị/Tam Phẩm)* | **Mặc Diệp Liên**, **Tụ Linh Thảo**, **Xà Đản Quả**... (yêu cầu khống hỏa cực kỳ chuẩn xác). | **100% giúp người ở Đấu Chi Khí Cửu Đoạn ngưng tụ thành công Đấu Khí Toàn, bước vào Nhất Tinh Đấu Giả** mà không tổn hại kinh mạch! Đan Vương Cổ Hà luyện tặng Nạp Lan Yên Nhiên đem tới từ hôn (Ch.5); Dược Lão đích thân dùng *Cốt Linh Lãnh Hỏa* luyện cho Tiêu Viêm đột phá (Ch.69–70). | **Arc 01** (Ch.5, Ch.69–70) |
| **08** | **Tử Tâm Phá Chướng Đan** *(紫心破障丹)* | **Tứ Phẩm Cao Cấp** | Tử Tâm Lan và linh dược tứ phẩm. | Giúp **Đại Đấu Sư** tăng trực tiếp 1 Tinh tu vi; đặc biệt **một người có thể uống liên tiếp 2 viên không sinh kháng dược** (phá lệ quy tắc mỗi đời 1 viên thông thường). | **Arc 05 – Arc 06** |
| **09** | **Tam Văn Thanh Linh Đan** *(三纹青灵丹)* | **Tứ Phẩm Đỉnh Phong** *(Tiềm lực sánh Ngũ Phẩm)* | **Thanh Linh Quả / Tam Văn Thanh Linh Thảo**, dược liệu Mộc–Hỏa cao cấp; **bắt buộc dùng 3 loại lửa chuyển hóa** khắc đủ 3 đường Đan Văn. | Tuyệt phẩm giúp Tiêu Viêm (hóa danh Nham Kiêu) đăng quang **Quán Quân Đại Hội Luyện Dược Sư Gia Mã** bằng *Tam Tầng Chuyển Hỏa* (Phàm Hỏa → Tử Hỏa → Thanh Liên Địa Tâm Hỏa). Giúp **Đại Đấu Sư** tăng vọt 1–3 Tinh (Tiêu Viêm uống cùng Tử Tinh Nguyên từ Cửu Tinh Đấu Sư đột phá thẳng **Nhị Tinh Đại Đấu Sư**, nén dư dược lực củng cố căn cơ). | **Arc 04** (Ch.307–312) & **Arc 05** (Ch.325–326) |

#### B. Nhóm Phẩm 5 – Phẩm 6 (Chí Bảo Gia Mã, Hắc Giác Vực & Đấu Vương – Đấu Hoàng)

| STT | Tên Đan Dược (Hán – Việt) | Phẩm Cấp Chuẩn Canon | Chủ Dược & Nguyên Liệu Cốt Lõi | Công Dụng, Quy Tắc & Giới Hạn Nguyên Tác | Mốc Chương & Arc Tiêu Biểu |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **10** | **Huyết Liên Đan** *(血莲丹)* | **Ngũ Phẩm** | **Huyết Liên Tinh** (hái tại Ma Thú Sơn Mạch Ch.108) + **Băng Linh Diễm Thảo** (Ch.115) + dược liệu Ngũ Phẩm. | **1 trong 3 bảo vật bắt buộc để thôn phệ Dị Hỏa** (cùng *Băng Linh Hàn Tuyền* và *Nạp Linh*): phủ lớp huyết giáp hộ tâm lên bề mặt kinh mạch và da thịt, cản sức thiêu đốt sơ khởi của `#19 Thanh Liên Địa Tâm Hỏa`. | **Arc 02** (Ch.108–116) & **Arc 03** (Ch.162, Ch.210–215) |
| **11** | **Long Lực Đan** *(龙力丹)* | **Ngũ Phẩm** | Long Huyết Thảo, linh dược tăng cường nhục thân + Ma Hạch Cấp 5. | Uống vào kích phát lực lượng cơ bắp cuồng bạo trong thời gian ngắn. Chính là đề thi vượt cấp trong trận **Đấu Đan giữa Tiêu Viêm và Hàn Nhàn (Dược Bang)** tại Nội Viện Già Nam (Tiêu Viêm dùng Thanh Liên Địa Tâm Hỏa thành đan trọn vẹn, tấn thăng Ngũ Phẩm LĐS). | **Arc 07** (Ch.485–492) |
| **12** | **Phá Ách Đan** *(破厄丹)* | **Lục Phẩm** | **Sa Chi Mạn Đà La** (trung tâm bão cát Sa Mạc Tháp Qua Nhĩ) + dược liệu giải ấn + **Dị Hỏa** luyện chế. | Chuyên phá giải cấm chế phong ấn tu vi cực mạnh. Tiêu Viêm dùng `#19 Thanh Liên Địa Tâm Hỏa` luyện chế cho **Băng Hoàng Hải Ba Đông** phá giải *Xà Chi Phong Ấn Chú* của Mỹ Đỗ Toa, khôi phục thực lực lên **Nhị Tinh Đấu Hoàng** (Ch.239–240). | **Arc 03** (Ch.177–181, Ch.239–240) |
| **13** | **Phục Linh Tử Đan** *(复灵紫丹)* | **Lục Phẩm** *(Một số bản trích dẫn xếp Ngũ Phẩm Đỉnh; đồng bộ hệ thống Arc 03–04 là Lục Phẩm)* | **Thất Huyễn Thanh Linh Diên (Tiên)** + Tử Tâm Thảo + dược liệu phục nguyên bản nguyên. | Phục hồi hoàn toàn thực lực bị suy thoái lâu năm do phong ấn hay ám thương. Tiêu Viêm hứa luyện cho Hải Ba Đông (giúp lão hồi phục đỉnh phong **Ngũ Tinh Đấu Hoàng**), là động cơ khiến Hải Ba Đông làm bảo tiêu cho chàng suốt 1 năm và trung thành tuyệt đối về sau. | **Arc 03** (Ch.240), **Arc 04** (Ch.324) & **Arc 09** |
| **14** | **Dung Linh Đan** *(融灵丹)* | **Lục Phẩm** | **Thiên Linh Hồn Thảo** (hoặc dược liệu dung hồn Lục Phẩm) + Ma Hạch Cấp 6. | **Đan Phương là phần thưởng Quán Quân Đại Hội Luyện Dược Sư Gia Mã**! Công dụng: dung hợp hoàn mỹ hai linh hồn cùng tồn tại trong một nhục thân. Chính là vật giao ước khiến **Mỹ Đỗ Toa (Thải Lân)** chấp nhận làm hộ vệ 1 năm cho Tiêu Viêm để hòa hợp trọn vẹn với linh hồn *Thất Thải Thôn Thiên Mãng*. | **Arc 04** (Ch.315), **Arc 05 – Arc 08** |
| **15** | **Địa Linh Đan** *(地灵丹)* | **Lục Phẩm** | **4 Đại Chủ Dược**: **Địa Tâm Hỏa Chi**, **Băng Hỏa Long Tu Quả**, **Thanh Mộc Tiên Đằng**, **Lục Giai Thủy Thuộc Tính Ma Hạch**. | Luyện thành bởi Dược Lão mượn thân xác Tiêu Viêm hiệp lực (gây dị tượng mây tụ khắp Nội Viện Già Nam). Ngưng kết màng năng lượng Địa Linh cực hàn bảo vệ lục phủ ngũ tạng và tâm thần khi thôn phệ `#14 Vẫn Lạc Tâm Viêm` dưới đáy Thiên Phần Luyện Khí Tháp. | **Arc 07** (Ch.530–550) & **Arc 08** (Ch.598–605) |
| **16** | **Đấu Linh Đan** *(斗灵丹)* | **Lục Phẩm** | Dược liệu Lục Phẩm + Ma Hạch Cấp 6. | **Chuyên dùng cho Đấu Vương** (KHÔNG phải Đấu Linh!): Uống vào giúp Đấu Vương **tăng thẳng 1 Tinh tu vi không hề có tác dụng phụ**, mỗi người cả đời chỉ có hiệu quả duy nhất 1 viên! Món hàng gây điên đảo tại Đấu Giá Hội Phong Thành & Hắc Giác Vực. | **Arc 08** (Ch.658–662) |
| **17** | **Hoàng Cực Đan** *(皇极丹)* | **Lục Phẩm Cao Cấp** | Linh dược Lục Phẩm quý hiếm + Ma Hạch Cấp 6 Đỉnh. | **Chuyên dùng cho Đấu Hoàng** (KHÔNG phải Đấu Vương!): Giúp Đấu Hoàng **tăng trực tiếp 1–2 Tinh** không tác dụng phụ (1 viên duy nhất trọn đời). Tiêu Viêm từng dùng để chiêu mộ Tam Đại Đấu Hoàng Hắc Giác Vực (Thiết Ô, Tô Mị, Âm Cốt Lão) và củng cố phe Viêm Minh. | **Arc 08 – Arc 09** |
| **18** | **Phá Tông Đan** *(破宗丹)* | **Lục Phẩm Đỉnh Phong** *(Không phải Thất Phẩm!)* | Linh dược Lục Phẩm cực phẩm + Ma Hạch Cấp 6 Đỉnh. | Tăng thêm khoảng **10% (một thành) xác suất đột phá đại cảnh giới từ Đấu Hoàng Đỉnh Phong lên Đấu Tông**, đồng thời giữ vững tu vi không bị tụt bậc nếu đột phá thất bại! Chí bảo khiến mọi Đấu Hoàng Tây Bắc điên cuồng tranh đoạt. | **Arc 08 – Arc 09** |
| **19** | **Phệ Sinh Đan** *(噬生丹)* | **Lục Phẩm Đỉnh / Tà Đan** | Phệ Sinh Hoa, độc dược đốt cháy sinh mệnh lực. | Cấm đan tàn độc: đốt cháy cạn kiệt sinh mệnh lực để cưỡng ép một Đại Đấu Sư nhảy vọt thẳng lên cảnh giới **Đấu Vương**, nhưng cái giá là **chỉ còn sống được 2–3 năm**! Nhị ca **Tiêu Lệ** vì tưởng Tiêu Viêm đã chết dưới đáy tháp mà uống để báo thù cho gia tộc. | **Arc 08** (Ch.625–630) |
| **20** | **Thanh Minh Thọ Đan** *(青冥寿丹)* | **Lục Phẩm Đỉnh Phong** | Thanh Minh Thảo, Diên Thọ Quả và dược liệu dưỡng sinh Lục Phẩm. | Kéo dài thêm **10 năm tuổi thọ** (mỗi người chỉ dùng hiệu lực 1 lần). Tiêu Viêm luyện chế giúp **Tiêu Lệ** áp chế phản phệ của *Phệ Sinh Đan*, kéo dài thêm 10 năm sinh mệnh để có cơ hội tu luyện lên Đấu Hoàng tự hóa giải tàn độc. | **Arc 08** (Ch.632) & **Arc 09** |

#### C. Nhóm Phẩm 7 – Phẩm 8 (Trọng Khí Trung Châu — Đan Lôi 1–9 Sắc & Đan Hóa Thú)

| STT | Tên Đan Dược (Hán – Việt) | Phẩm Cấp Chuẩn Canon | Chủ Dược & Nguyên Liệu Cốt Lõi | Công Dụng, Quy Tắc & Giới Hạn Nguyên Tác | Mốc Chương & Arc Tiêu Biểu |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **21** | **Hóa Hình Đan** *(化形丹)* | **Thất Phẩm** | Hóa Hình Thảo + Ma Hạch cao giai. | Giúp **Ma Thú Lục Giai** (ngang Đấu Hoàng) đột phá giới hạn chủng tộc, sớm hóa thành hình dáng con người mà không phải đợi tới Thất Giai (ngang Đấu Tông). | **Arc 08 – Arc 09** |
| **22** | **Âm Dương Huyền Long Đan** *(阴阳玄龙丹)* | **Thất Phẩm** *(Sơ – Trung Cấp)* | Tinh phách / Ma Hạch cặp Ma Thú Âm–Dương Long hệ + Long Hồn Thảo. | Kỳ đan sáng chế thời trẻ của Dược Trần (Hàn Phong cũng biết luyện). Không tăng tu vi tức thì mà ẩn phục **Long Khí** cùng cơ chế **"Phá Nhi Hậu Lập — Trí Chi Tử Địa Nhi Hậu Sinh"**: khi chủ nhân bị thương chí mạng cận kề cái chết, dược lực kích phát tái tạo sinh cơ và đẩy thực lực tăng vọt kinh hồn! Tiêu Viêm đoạt từ Phạm Lăng ở Hắc Ấn Thành và **nuốt sống ngay Ch.403** — chính nó cứu mạng chàng dưới đáy Thiên Phần Tháp (lên Đấu Vương) và sau trận Vong Hồn Sơn Mạch (hôn mê 1 năm lên **Nhất Tinh Đấu Tôn**)! | **Arc 06** (Ch.403), **Arc 08** & **Arc 13** (Ch.1230) |
| **23** | **Thiên Hồn Dung Huyết Đan** *(天魂融血丹)* | **Thất Phẩm Sơ Cấp** *(Dẫn Đan Lôi!)* | Dược liệu dưỡng huyết & hồn lực Thất Phẩm + Ma Hạch Cấp 7. | **Viên Thất Phẩm đầu tiên Tiêu Viêm tự tay luyện chế** (dẫn động Đan Lôi, phải dùng Địa Yêu Khôi nhảy lên đỡ sét!). Dùng cho **Thải Lân (Mỹ Đỗ Toa)** dung hòa huyết mạch và bồi bổ sinh cơ cho bào thai trong bụng, giúp **Tiêu Tiêu** khi chào đời đã sở hữu thiên phú kinh thế **bẩm sinh Đấu Tông** cộng sinh *Thất Thải Thôn Thiên Mãng*! | **Arc 09** (Ch.931–934) |
| **24** | **Âm Dương Mệnh Hồn Đan** *(阴阳命魂丹)* | **Thất Phẩm Trung Cấp** | Âm Dương Quả, Mệnh Hồn Hoa, Dung Hồn Thảo. | Đan dược bậc thấp hơn *Sinh Cốt Dung Huyết Đan* dùng để tái tạo liên kết linh hồn – nhục thân. Tiêu Viêm luyện tại Trung Châu kết hợp **nhục thân Vân Sơn** + **Tinh Huyết & Ma Hạch Thất Giai Thiên Hạt Độc Long Thú** để phục sinh **Thiên Hỏa Tôn Giả (Diệu Thiên Hỏa)**! | **Arc 11** (Ch.1060–1077) |
| **25** | **Hỏa Bồ Đan** *(火菩丹)* | **Thất Phẩm Cao Cấp** *(Dẫn Đan Lôi)* | Dược liệu Hỏa hệ thượng đẳng Phần Viêm Cốc + tinh hoa Hỏa Bồ Đề. | Đan phương bí truyền Phần Viêm Cốc giúp áp chế phản phệ cuồng bạo của `#12 Cửu Long Lôi Cương Hỏa`. Tiêu Viêm hợp lực cùng **Đường Chấn** (dùng `#11 Sơn Dung Đỉnh`) và Huyễn Đại Sư luyện thành cứu **Đường Hỏa Nhi**, nhân tiện tôi luyện Thiên Yêu Khôi và mở đường nhận trọn bộ *Thiên Hỏa Tam Huyền Biến*. | **Arc 11** (Ch.1050–1056) |
| **26** | **Phục Hồn Đan** *(复魂丹)* | **Thất Phẩm** | Dưỡng Hồn Thảo và linh dược bổ hồn Thất Phẩm. | Chuyên chữa trị thương thế nặng ở bản thể Linh Hồn (dùng cho cường giả bị Hồn Kỹ hoặc Đan Lôi đánh tổn thương thần trí). | **Arc 10 – Arc 12** |
| **27** | **Sinh Cốt Dung Huyết Đan** *(生骨融血丹)* | **Bát Phẩm (Ngũ Sắc Đan Lôi)** *(Gốc Thất Phẩm Đỉnh, thăng cấp nhờ Thăng Linh Thuật!)* | **Huyết Tinh Yêu Quả** (do Bát Giai Viễn Cổ Long Hùng Hùng Chiến canh giữ trong Đan Giới) + **Vạn Niên Thanh Linh Đằng** + **Bạch Cốt Linh Chi**... | **Thần đan giúp Tiêu Viêm đăng quang Quán Quân Đan Hội Trung Châu** (đánh bại Tứ Sắc Đan Lôi của Mộ Cốt Lão Nhân)! Công dụng tối thượng: tái sinh huyết nhục, dung hợp cốt tủy — là mảnh ghép cốt lõi cùng *Hài cốt Tứ Tinh Đấu Tôn + Cánh Tay Phải Đấu Thánh & Thánh Cốt Tủy + Tinh Huyết Thiên Yêu Hoàng* giúp phục sinh **Dược Trần** đạt thẳng **Cao Cấp Bán Thánh**! | **Arc 12** (Ch.1188–1192) & **Arc 13** (Ch.1274–1276) |
| **28** | **Bồ Đề Đan** *(菩提丹)* | **Bát Phẩm Đỉnh Phong** *(Bát / Cửu Sắc Đan Lôi)* | **Bồ Đề Tử** (kết từ Bồ Đề Cổ Thụ) + thiên tài địa bảo Bát Phẩm. | Chí bảo ngàn năm khó cầu: giúp **Cửu Chuyển Đấu Tôn Đỉnh Phong** tăng khoảng **20% (hai thành) tỷ lệ đột phá lên Bán Thánh**, đồng thời gia tăng cảm ngộ thiên địa đại đạo. | **Arc 15** (Ch.1425–1430) |

#### D. Nhóm Phẩm 9 (Bảo Đan · Huyền Đan · Kim Đan) & Đế Phẩm (Đỉnh Cao Thương Khung)

| STT | Tên Đan Dược (Hán – Việt) | Phẩm Cấp Chuẩn Canon | Chủ Dược & Nguyên Liệu Cốt Lõi | Dị Tượng / Đan Lôi & Công Dụng Nghịch Thiên Chuẩn Nguyên Tác | Mốc Chương & Arc Tiêu Biểu |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **29** | **Bồ Đề Đại Hoàn Đan** *(菩提大还丹)* | **Cửu Phẩm Bảo Đan** *(Tiêu Viêm tự sáng chế!)* | **Bồ Đề Tử** + kỹ pháp cải tiến từ *Bách Thế Luân Hồi* dưới gốc Bồ Đề Cổ Thụ + Đa Dị Hỏa. | Dẫn động **Hắc Ma Lôi** tại **Tiểu Đan Tháp** đánh bại Hầu Lão Quái, đưa Tiêu Viêm tấn thăng **Cửu Phẩm Luyện Dược Tông Sư**! Tăng tới **50% (năm thành) xác suất đột phá Bán Thánh / Đấu Thánh** — Tiêu Viêm tặng cho **Thải Lân** (kết hợp truyền thừa Cửu Thải Thôn Thiên Mãng đột phá Đấu Thánh). | **Arc 16** (Ch.1448–1451) |
| **30** | **Cửu Âm Hoàng Tuyền Đan** *(九阴黄泉丹)* | **Cửu Phẩm Bảo Đan** | **Hoàng Tuyền Huyết Tinh** (đáy Cửu U Hoàng Tuyền Huyết Đàm) + dược liệu Cực Âm Cửu Phẩm. | Do **Dược Trần** hiệp lực luyện chế với cái giá cực lớn; ẩn chứa Cực Âm chi lực nồng đậm khắc chế sức thiêu đốt hủy diệt của `#3 Tịnh Liên Yêu Hỏa`, trợ giúp tối đa cho chiến dịch thu phục Yêu Hỏa. | **Arc 16** (Ch.1465–1471) |
| **31** | **Cửu Phẩm Huyền Đan (Dược Điển)** *(九品玄丹)* | **Cửu Phẩm Huyền Đan** | Hơn trăm loại Thánh Dược tại Vạn Dược Sơn (Dược Giới) + Đa Dị Hỏa + Thiên Cảnh Đại Viên Mãn Linh Hồn. | Dẫn động dị tượng **Đan Vũ (Mưa Đan)** ngập trời Dược Giới! Tiêu Viêm dùng nó **đánh bại Đại Trưởng Lão Hồn Tộc Hồn Hư Tử** (dùng Tử Hỏa `#2 Hư Vô Thôn Viêm`), rửa sạch oan khuất trăm năm cho Dược Trần; sau này Tiêu Viêm phục dụng tại Cổ Giới đột phá từ Ngũ Tinh Hậu Kỳ lên **Lục Tinh Đấu Thánh Trung Kỳ**! | **Arc 17** (Ch.1570–1571, Ch.1585) |
| **32** | **Đan Tháp Lão Tổ** *(Bản Thể Biến Dị)* | **Cửu Phẩm Huyền Đan Đỉnh Phong Hóa Hình** | Biến dị từ viên Cửu Phẩm Huyền Đan do tiền bối Đan Tháp ngàn năm trước luyện thành (dung nhập tia tàn niệm người luyện). | Minh chứng tối thượng cho cơ chế **Đan Dược Hóa Hình**: mang hình dáng mục đồng áo xanh / lão giả, tự tu luyện đạt **Lục Tinh Đấu Thánh**, là trụ cột trấn giữ Đan Tháp và Thiên Phủ Liên Minh (từng bị Hồn Điện thèm khát muốn luyện hóa). | **Arc 16** (Ch.1453–1454), **Arc 19** |
| **33** | **Lôi Kiếp Đan** *(雷劫丹)* | **Cửu Phẩm Huyền Đan** *(Đẳng cấp phụ thuộc uy lực Lôi Kiếp nhập đan)* | Vạn loại thiên tài địa bảo + **Cửu Huyền Kim Lôi Bản Nguyên** (thu từ Hư Không Lôi Trì) dẫn thẳng vào đan thân. | Tiêu Viêm khai lò sau trận Táng Thiên Sơn Mạch (Ch.1611), dẫn *Cửu Huyền Kim Lôi* tôi luyện thành viên đan lôi điện cuồng bạo; trực tiếp nuốt vào giúp chàng phá vỡ bình cảnh lên **Thất Tinh Đấu Thánh Sơ Kỳ** (tạo bàn đạp đối đầu Bát Tinh Đấu Thánh và tiến vào Cổ Đế Động Phủ)! | **Arc 17–18** (Ch.1611–1614) |
| **34** | **Cửu Phẩm Kim Đan** *(九品金丹)* | **Cửu Phẩm Cao Giai Tuyệt Đỉnh** | Thánh dược đỉnh phong + **Đế Cảnh Linh Hồn** + **Nguyên Khí Thiên Địa**. | Dẫn động **Cửu Huyền Kim Lôi** & **Thiên Địa Triều Bái**; linh trí hoàn mỹ không thua cường giả nhân loại, chỉ đứng dưới Đế Phẩm. Do đại lục thiếu hụt Nguyên Khí suốt vạn năm nên chưa ai luyện thành trong chính truyện trước khi Viêm Đế khơi thông lại Nguyên Khí. | *Truyền thuyết cổ tịch & Hậu Kỷ Nguyên Arc 20* |
| **35** | **Đế Phẩm Sồ Đan** *(帝品雏丹)* | **Bán Đế Phẩm (Phôi Thai Đế Đan)** | Do **Đà Xá Cổ Đế** vạn năm trước gom tinh hoa thiên địa & tia **Bản Nguyên Đế Khí** luyện thành phôi thai. | Viên đan duy nhất tiệm cận Đế Phẩm! Đã **hóa hình lão giả tóc bạc mang chiến lực Bán Đế**, sở hữu tuyệt kỹ **Hóa Đan Thần Quyết** áp chế cả Cổ Nguyên, Chúc Khôn, Hồn Thiên Đế. Cuối cùng bị **Hồn Thiên Đế** dùng mưu nuốt sống rồi **huyết tế hàng triệu sinh linh Trung Châu + thôn phệ `#2 Hư Vô Thôn Viêm`** ép chín để bước lên cảnh giới Đấu Đế! | **Arc 18** (Ch.1631–1632) & **Arc 19** (Ch.1633–1642) |

### 2.2. Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`)

* **Tách Bạch Rạch Ròi Giữa "Đan Canon" và "Đan Tiêu Hao MMO"**:
  * **Nhóm Đan Đột Phá / Tăng Sao Vĩnh Viễn (Chuẩn Canon)**: Giữ đúng giới hạn *"Mỗi đời 1 viên"* của nguyên tác (như *Đấu Linh Đan* cho Đấu Vương, *Hoàng Cực Đan* cho Đấu Hoàng, *Tử Tâm Phá Chướng Đan* 2 viên cho Đại Đấu Sư, *Tụ Khí Tán* Tứ Phẩm cho Đấu Chi Khí 9 Đoạn), biến chúng thành **hàng hóa giá trị cao nhất trên Sàn Giao Dịch** giữa Luyện Dược Sư và Chiến Đấu Gia!
  * **Nhóm Đan Hồi Phục / Buff Chiến Đấu (Kinh Tế Hàng Ngày)**: Sử dụng *Ngưng Huyết Tán, Hồi Xuân Tán, Hồi Khí Đan, Hộ Mạch Đan, Long Lực Đan, Phục Hồn Đan* làm tiêu hao phẩm chủ lực cho Raid/PvP; đồng thời áp dụng cơ chế **Đan Độc (Pill Toxicity)** — uống dồn quá nhiều đan phẩm chất thấp làm giảm hiệu quả và buộc người chơi phải tìm mua đan có **Đan Văn / Độ Tinh Thuần Cao** từ các Luyện Dược Sư tay nghề giỏi.
  * **Gắn Nhãn Rõ Vật Phẩm Mở Rộng MMO**: Những viên đan sáng tạo thêm cho chuỗi nhiệm vụ phụ hoặc vòng lặp Endgame (như *Đan Hoàn Ngọt*, *Đường Đậu Đan*, *Viêm Minh Linh Đan*) phải được dán nhãn phụ `[Phiên Bản MMO]` trong tooltip để không bao giờ gây nhầm lẫn với 35 đan dược chuẩn canon, và **loại bỏ hoàn toàn** các đan dược bịa thay thế cốt truyện gốc (như *Băng Tâm Đan* thay *Huyết Liên Đan*, hay *Thanh Hồn Hóa Sinh Đan* thay *Thanh Minh Thọ Đan*).

---

## PHẦN III — TỪ ĐIỂN LINH DƯỢC, THIÊN TÀI ĐỊA BẢO & HỆ THỐNG MA HẠCH

### 3.1. Tầng 1 — Danh Mục 24 Linh Dược & Thiên Tài Địa Bảo Kinh Điển (Chuẩn 100% Canon)

| STT | Tên Linh Dược / Kỳ Vật | Phân Loại & Phẩm Cấp | Nơi Xuất Hiện Chuẩn Nguyên Tác | Công Dụng & Vai Trò Cốt Truyện (Kèm Mốc Arc) |
| :-: | :--- | :--- | :--- | :--- |
| **01** | **Tử Diệp Lan Thảo** *(紫叶兰草)* | Linh Dược Phẩm 1–2 | Tiệm thuốc / Đấu Giá Ô Thản Thành | Chủ dược luyện **Trúc Cơ Linh Dịch** (mua cùng Tẩy Cốt Hoa & Mộc Ma Hạch Cấp 1 bằng 1.000 Kim Tệ mượn của Huân Nhi — **Arc 01 Ch.10–12**). |
| **02** | **Tẩy Cốt Hoa (5 năm)** *(洗骨花)* | Linh Dược Phẩm 1–2 | Vách đá âm hàn / Chợ thuốc Ô Thản | Tẩy rửa tạp chất kinh mạch thiếu niên; chủ dược thứ 2 của **Trúc Cơ Linh Dịch** (**Arc 01**). |
| **03** | **Huyết Liên Tinh** *(血莲精)* | Kỳ Dược Ngũ Phẩm | Đầm lầy / Hang động Ma Thú Sơn Mạch (Ch.108) | Chủ dược luyện **Ngũ Phẩm Huyết Liên Đan** — 1 trong 3 bảo vật bắt buộc thôn phệ Dị Hỏa (**Arc 02–03**). |
| **04** | **Băng Linh Diễm Thảo** *(冰灵焰草)* | Kỳ Dược Ngũ Phẩm | Ma Thú Sơn Mạch (Ch.115–116) | Kỳ thảo Băng–Hỏa cộng sinh cực hiếm; dược liệu phối hợp luyện **Huyết Liên Đan** (**Arc 02–03**). |
| **05** | **Tử Tinh Nguyên** *(紫晶源)* | Thiên Địa Kỳ Vật | Hang **Tử Tinh Dực Sư Vương** (Nội Vi Ma Thú Sơn Mạch) | Tinh hoa tích tụ hàng trăm năm trong lõi Tử Tinh; Tiêu Viêm mượn *Tiểu Tử Tinh Sư* đánh tráo lấy được, giúp tinh luyện Đấu Khí và phối hợp *Tam Văn Thanh Linh Đan* lên Đại Đấu Sư (**Arc 02 Ch.137–140 & Arc 05**). |
| **06** | **Băng Linh Hàn Tuyền** *(冰灵寒泉)* | Thiên Địa Linh Dịch | Đấu trí với **Cổ Đặc** (đổi bằng dược liệu ở Hắc Nham Thành Ch.168) | Bôi khắp thân thể tạo lớp hàn khí chống sức thiêu đốt khi thôn phệ `#19 Thanh Liên Địa Tâm Hỏa` (**Arc 03 Ch.162, 168, 210**). |
| **07** | **Nạp Linh** *(纳灵)* | Kỳ Vật Không Gian | Giao dịch chuẩn bị thôn phệ Dị Hỏa | Viên ngọc không gian cấy vào Đan Điền làm vật chứa tạm thời để cô lập và dần luyện hóa Hỏa Chủng Dị Hỏa (**Arc 03 Ch.162**). |
| **08** | **Thanh Liên Tọa · 11 Thanh Liên Tử · Địa Tâm Hỏa Châu** | Chí Bảo Hệ Hỏa | Đáy sông dung nham **Sa Mạc Tháp Qua Nhĩ** (nơi `#19 Thanh Liên Địa Tâm Hỏa` sinh trưởng) | • **Thanh Liên Tọa**: Đài sen tụ hỏa tăng tốc tu luyện & cảnh báo đột kích.<br>• **11 Thanh Liên Tử**: Hạt sen ngọc bích chứa hỏa năng cực thuần.<br>• **Địa Tâm Hỏa Châu**: Bồi bổ Dị Hỏa (Dược Lão giữ lại bộ rễ Thanh Liên bảo tồn cơ duyên thiên địa — **Arc 03 Ch.205–208**). |
| **09** | **Sa Chi Mạn Đà La** *(沙之曼陀罗)* | Kỳ Hoa Lục Phẩm | Tâm bão cát **Sa Mạc Tháp Qua Nhĩ** | Chủ dược bắt buộc để luyện **Lục Phẩm Phá Ách Đan** giải phong ấn cho Hải Ba Đông (**Arc 03 Ch.177–181, 236–240**). |
| **10** | **Thất Huyễn Thanh Linh Diên (Tiên)** *(七幻青灵涎)* | Thánh Vật Dưỡng Hồn | Bảo khố **Nạp Lan Vương Phủ** (phần thưởng Tiêu Viêm khu Lạc Độc cho Nạp Lan Kiệt) | Bồi bổ linh hồn cực mạnh: **trực tiếp thức tỉnh Dược Lão** tại Nhị Thượng Vân Lam Sơn (**Arc 05 Ch.363**), đồng thời là chủ dược luyện **Phục Linh Tử Đan** cho Hải Ba Đông (**Arc 04 Ch.324**). |
| **11** | **Địa Tâm Thối Thể Nhũ** *(地心淬体乳)* | Thiên Địa Linh Dịch | Thạch bồn trong động phủ **Tuyết Ma Thiên Viên** (Hậu sơn Nội Viện Già Nam) | Dược dịch ngàn năm tẩy tủy gân cốt — có bí mật **"Thật – Giả Địa Tâm Nhũ"** (lớp lõi thật đọng dưới đáy bồn!). Giúp Tiêu Viêm từ Đại Đấu Sư đột phá **Nhất Tinh Đấu Linh** (**Arc 07 Ch.509–515**). |
| **12** | **Địa Tâm Hỏa Chi · Băng Hỏa Long Tu Quả · Thanh Mộc Tiên Đằng** | Bộ 3 Chủ Dược Lục Phẩm | Hậu sơn Nội Viện Già Nam (Tử Nghiên tìm *Băng Hỏa Long Tu Quả*; Lâm Diễm đổi *Thanh Mộc Tiên Đằng*) | Kết hợp **Lục Giai Thủy Thuộc Tính Ma Hạch** tạo trọn bộ 4 nguyên liệu luyện **Lục Phẩm Địa Linh Đan** (**Arc 07 Ch.530–548**). |
| **13** | **Bồ Đề Hóa Thể Tiên** *(菩提化体涎)* | Kỳ Vật Cổ Thụ | Đấu Giá Hội **Hắc Hoàng Thành** (Tiêu Viêm tranh đoạt kịch liệt với Ma Viêm Cốc & Kim Ngân Nhị Lão) | Nhựa kết tinh của Bồ Đề Cổ Thụ giúp cảm ngộ thiên địa, là phục bút kết nối trực tiếp nhân duyên với Bồ Đề Cổ Thụ tại Mãng Hoang Cổ Vực (**Arc 09 Ch.840–850 & Arc 15**). |
| **14** | **Thiên Sơn Huyết Đàm** *(天山血潭)* | Thiên Địa Linh Trì | Đỉnh **Thiên Mục Sơn Mạch** (Bắc Vực Trung Châu — Kim Thạch / Phệ Kim Thử Tộc canh giữ) | 3 năm mở 1 lần cho 10 thiên tài; đáy đầm chứa Huyết Năng tinh thuần hàng ngàn năm, giúp Tiêu Viêm lột xác đột phá từ Cửu Tinh Đấu Hoàng Đỉnh Phong lên **Nhất Tinh Đấu Tông** (**Arc 10 Ch.1000–1006**). |
| **15** | **Huyết Tinh Yêu Quả** *(血精妖果)* | Thánh Dược Bát Phẩm | Lõi **Vạn Dặm Đan Giới** (do Bát Giai Viễn Cổ Long Hùng *Hùng Chiến* canh giữ) | Chủ dược đệ nhất để luyện **Bát Phẩm Sinh Cốt Dung Huyết Đan** tại Đan Hội Trung Châu (**Arc 12 Ch.1165–1172**). |
| **16** | **Hồn Anh Quả** *(魂婴果)* | Thánh Quả Dưỡng Hồn Bát Phẩm | **Viễn Cổ Di Tích Tạo Hóa Thánh Giả** (Thú Vực) | Khôi phục Bản Nguyên Hồn Khí bị hao tổn cực nặng cho Dược Trần (kết hợp phục sinh Bán Thánh) và trợ đẩy Linh Hồn Tiêu Viêm chạm đỉnh Linh Cảnh (**Arc 13 Ch.1250–1275**). |
| **17** | **Thánh Cốt Tủy & Cánh Tay Phải Đấu Thánh** | Di Vật Đấu Thánh | Chủ Điện **Viễn Cổ Di Tích Tạo Hóa Thánh Giả** | Kết hợp *Bộ hài cốt Tứ Tinh Đấu Tôn (Phong Tôn Giả)* + *Tinh Huyết Thiên Yêu Hoàng* (từ Hắc Hoàng Tông Arc 09) + *Sinh Cốt Dung Huyết Đan* để đúc nhục thân **Cao Cấp Bán Thánh** cho Dược Trần (**Arc 13 Ch.1260–1276**). |
| **18** | **Long Hoàng Cổ Giáp & Long Hoàng Bản Nguyên Tinh Huyết** | Chí Bảo Long Tộc | **Đông Long Đảo** (Thái Hư Cổ Long Tộc — Tử Nghiên thức tỉnh Long Hoàng ban tặng) | Hộ giáp cấp Thánh bảo hộ Tiêu Viêm và cung cấp huyết mạch Long Hoàng (từng khiến Chúc Khôn hiểu nhầm Tiêu Viêm hại con gái mình ở đáy tháp — **Arc 14 Ch.1308 & Arc 18 Ch.1622**). |
| **19** | **Năng Lượng Hạch (Thiên Mộ)** *(能量核)* | Tinh Thể Hồn – Khí | Kết tụ từ **Năng Lượng Thể** bên trong 3 tầng **Thiên Mộ** (Cổ Giới) | Hấp thu trực tiếp không hề có tạp chất hay Đan Độc, đẩy tốc độ tu luyện Đấu Tôn tăng thần tốc (**Arc 14 Ch.1342–1355**). |
| **20** | **Bồ Đề Tử (12 Hạt) & Bồ Đề Tâm** *(菩提子 · 菩提心)* | Thánh Vật Vạn Năm | **Bồ Đề Cổ Thụ** tại lõi **Mãng Hoang Cổ Vực** | • **12 Hạt Bồ Đề Tử**: Chủ dược luyện *Bồ Đề Đan* & *Bồ Đề Đại Hoàn Đan* (Tiêu Viêm tặng Huân Nhi 1 hạt, giữ 11 hạt).<br>• **Bồ Đề Tâm**: Trái tim sinh cơ cổ thụ giúp Tiêu Viêm trải qua *Bách Thế Luân Hồi* (lên Cửu Chuyển Đấu Tôn) rồi hóa kén 2 năm nhảy thẳng lên **Nhất Tinh Đấu Thánh** (**Arc 15 Ch.1422–1438**). |
| **21** | **Hoàng Tuyền Huyết Tinh & Tinh Huyết Yêu Thánh** | Thánh Vật Cửu U | Đáy **Cửu U Hoàng Tuyền Huyết Đàm** (Thú Vực — truyền thừa Hoàng Tuyền Yêu Thánh) | Luyện **Cửu Phẩm Bảo Đan Cửu Âm Hoàng Tuyền Đan** và truyền thừa tuyệt học *Hoàng Tuyền Tam Tuyệt* (Chỉ – Chưởng – Thiên Nộ) (**Arc 16 Ch.1462–1471**). |
| **22** | **Cửu Huyền Kim Lôi Bản Nguyên** *(九玄金雷)* | Thiên Lôi Chí Tôn | Tầng sâu **Hư Không Lôi Trì** (Hư Vô Không Gian) | Tôi luyện Khôi Lỗi **Bắc Vương** lên chiến lực Lục Tinh Đấu Thánh, giúp Tiêu Viêm lên Ngũ Tinh Hậu Kỳ và làm chủ lực luyện **Lôi Kiếp Đan** đột phá Thất Tinh Đấu Thánh (**Arc 17 Ch.1554–1559, Ch.1611**). |
| **23** | **Đà Xá Cổ Đế Ngọc (8 Mảnh)** *(陀舍古帝玉)* | Chìa Khóa Cổ Đế | Phân tán cho **Viễn Cổ Bát Tộc** (Tiêu, Cổ, Hồn, Viêm, Lôi, Dược, Thạch, Linh — mỗi tộc 1 mảnh) | Ghép đủ 8 mảnh tại đáy Thế Giới Dung Nham dưới Thiên Phần Luyện Khí Tháp mới mở được cánh cửa **Đà Xá Cổ Đế Động Phủ** (**Xuyên suốt Arc 01 → Arc 18 Ch.1627**). |
| **24** | **Bản Nguyên Đế Khí (Nguyên Khí Thiên Địa)** | Năng Lượng Chứng Đạo | Tàn lưu trong **Thạch Tượng Đà Xá Cổ Đế (#1 Đế Viêm)** & **Đế Phẩm Sồ Đan**; sau được Viêm Đế khơi thông từ Thượng Vị Diện | Chất xúc tác tuyệt đối để Cửu Tinh Đấu Thánh (hoặc truyền nhân Cổ Đế) đột phá **Đấu Đế**; vạn năm thiếu hụt chính là nguyên nhân toàn đại lục tuyệt tích Đấu Đế (**Arc 19 Ch.1636–1647 & Arc 20**). |

### 3.2. Hệ Thống Phân Cấp Ma Thú & Ma Hạch Chuẩn Canon (Nhất Giai → Cửu Giai+)

Trong nguyên tác, **Ma Hạch (魔核)** kết tụ trong cơ thể Ma Thú là vật liệu không thể thiếu để dung hòa dược tính khi luyện đan, chế tạo vũ khí/phi hành đấu kỹ, hoặc luyện Yêu Khôi. Cấp bậc Ma Thú quy chiếu chặt chẽ với Nhân tộc:

| Cấp Ma Thú | Tương Đương Nhân Tộc | Đặc Trưng Sinh Học & Trí Tuệ Chuẩn Canon | Ma Thú / Nhân Vật Ma Thú Kinh Điển |
| :---: | :--- | :--- | :--- |
| **Nhất Giai** | Đấu Giả (1–9 Tinh) | Ma thú cấp thấp, bản năng hoang dã; Ma Hạch Mộc cấp 1 dùng luyện *Trúc Cơ Linh Dịch*. | *Tiểu Lam (Lam Ưng)* của Tiểu Y Tiên, dã thú ngoại vi Ma Thú Sơn Mạch. |
| **Nhị Giai** | Đấu Sư (1–9 Tinh) | Bắt đầu có dị năng nguyên tố rõ rệt (độc, lửa, băng). | *Xích Băng Xà*, Ma thú trung vi Ma Thú Sơn Mạch. |
| **Tam Giai** | Đại Đấu Sư (1–9 Tinh) | Có năng lực thống lĩnh bầy đàn nhỏ; cánh Hắc Diễm Tử Vân Điêu (Tam Giai) chế tạo *Tử Vân Dực*. | *Hắc Diễm Tử Vân Điêu*, *Sa Thiết Mãng*. |
| **Tứ Giai** | Đấu Linh (1–9 Tinh) | Trí tuệ khôn ngoan, biết đặt bẫy và nhận diện linh dược. | Ma thú nội vi Ma Thú Sơn Mạch & sa mạc. |
| **Ngũ Giai** | Đấu Vương (1–9 Tinh) | **Khẩu Thổ Nhân Ngôn** (bắt đầu nói được tiếng người!), sở hữu Vương Thú uy áp. | *Tử Tinh Dực Sư* sơ sinh trưởng thành, thú vương vùng biên. |
| **Lục Giai** | Đấu Hoàng (1–9 Tinh) | Trí tuệ ngang con người; **có thể uống Thất Phẩm Hóa Hình Đan để sớm hóa thành hình người**. | *Tử Tinh Dực Sư Vương* (Ch.131), *Tuyết Ma Thiên Viên* (Arc 07), *Yêu Xà Hạ Mãng* (Arc 10). |
| **Thất Giai** | Đấu Tông (1–9 Tinh) | **Tự Nhiên Hóa Hình Nhân** không cần đan dược; cường giả cấp bá chủ một phương! | *Thiên Hạt Độc Long Thú* (Thất Giai Đỉnh = 8★ Đấu Tông, Arc 11), *Kim Thạch* (Phệ Kim Thử Vương, 7★ Đấu Tông, Arc 10). |
| **Bát Giai** | Đấu Tôn – Bán Thánh | Huyết mạch Viễn Cổ cường hãn, nhục thân vượt xa nhân loại đồng cấp. | *Hùng Chiến* (Viễn Cổ Long Hùng, Arc 12–13), *Phượng Thanh Nhi* (Thiên Yêu Hoàng), *Viễn Cổ Thiên Ma Mãng* (Thanh Lân thu phục, Arc 15). |
| **Cửu Giai+** | Đấu Thánh (1–9 Tinh) → Đấu Đế | Huyết mạch Tam Đại Ma Thú Bá Tộc (Thái Hư Cổ Long, Thiên Yêu Hoàng, Cửu U Địa Minh Mãng). | *Lão Long Hoàng Chúc Khôn* (9★ Đấu Thánh Đỉnh → Đấu Đế), *Nữ Long Hoàng Tử Nghiên*, *Bắc/Tây/Nam Long Vương*, *Yêu Minh* (Cửu U Địa Minh Mãng Tộc trưởng). |

### 3.3. Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`)

* **Kỹ Thuật Hái Thuốc Chuẩn Luyện Dược Sư**: Trang bị **Bộ Dao Ngọc & Hộp Ngọc Hàn Băng** khi thu hoạch linh dược trên bản đồ mở để giữ trọn `100% Dược Tính` (dùng tay trần hay binh khí kim loại bị phạt giảm dược tính!).
* **Quy Luật "Thiên Tài Địa Bảo Tất Có Dị Thú Thủ Hộ" & Dược Linh Độn Thổ**: Linh dược từ Phẩm 4 trở lên luôn nằm cạnh điểm spawn Ma Thú Tinh Anh cùng cấp; riêng Thánh Dược Phẩm 8–9 trong *Đan Giới* và *Mãng Hoang Cổ Vực* có AI tự độn thổ bỏ chạy nếu người chơi lại gần không mở *Phong Tỏa Không Gian* hoặc *Linh Hồn Võng*.
* **Hệ Thống Dược Viên Thế Lực (Guild Herb Estate)**: Bang hội / Tông môn của người chơi mở khóa dần Linh Điền trồng hạt giống dược liệu thu được từ khám phá (theo 4 nấc chuẩn lore: *Trang Viên Bàn Môn → Dược Viên Viêm Minh → Linh Điền Tinh Vẫn Giới → Thánh Viên Thiên Phủ Liên Minh*).
* **Tái Chế Ma Hạch Đa Mục Đích**: Ngoài làm nguyên liệu luyện đan theo đúng thuộc tính (Mộc, Hỏa, Thủy, Băng, Lôi, Độc, Không Gian), Ma Hạch còn dùng để **Khảm Binh Khí**, chế tạo **Phi Hành Đấu Kỹ** giai đoạn dưới Đấu Vương, và làm lõi năng lượng vận hành **Địa/Thiên Yêu Khôi**.

---

## PHẦN IV — BẢN ĐỒ ĐỊA LÝ ĐẤU KHÍ ĐẠI LỤC, BÁT TỘC KHÔNG GIAN & QUY HOẠCH ZONE MMO

### 4.1. Sơ Đồ Kết Nối Địa Lý & Không Gian Trùng Động Toàn Đấu Khí Đại Lục

```mermaid
flowchart TD
    subgraph NW["1. TÂY BẮC ĐẠI LỤC (Biên Thùy Đấu Khí Loãng)"]
        GM["Gia Mã Đế Quốc · Viêm Minh\n(Ô Thản · Thanh Sơn · Ma Thú Sơn Mạch · Hắc Nham · Sa Mạc Tháp Qua Nhĩ · Diêm Thành · Gia Mã Thánh Thành · Vân Lam Sơn · Đại Lĩnh Thành · Trấn Quỷ Quan)"]
        XV["Xuất Vân Đế Quốc\n(Độc Tông · Vạn Hạt Môn)"]
        LN["Lạc Nhạn & Mộ Lan Đế Quốc\n(Kim Nhạn Tông · Mộ Lan Cốc · Huyền Hoàng Yếu Tắc)"]
        TXP["Thiên Xà Phủ\n(Siêu Thế Lực Tây Bắc)"]
        GM --- XV
        GM --- LN
        GM --- TXP
    end

    subgraph HGV["2. HẮC GIÁC VỰC (Hỗn Loạn Chi Địa · Pháp Ngoại)"]
        HG1["Hắc Vực Đại Bình Nguyên · Hắc Ấn Thành · Phong Thành (Tiêu Môn) · Hắc Hoàng Thành · Ma Viêm Cốc · Huyết Tông"]
        GN["Hòa Bình Trấn & Học Viện Già Nam\n(Ngoại Viện · Nội Viện · Thiên Phần Luyện Khí Tháp 9 Tầng)"]
        LAVA["Thế Giới Dung Nham Đáy Tháp\n(Đà Xá Cổ Đế Động Phủ · Dị Hỏa Quảng Trường 22 Cột)"]
        TNT["Thiên Nhai Thành\n(Không Gian Trùng Động Liên Lục Địa)"]
        HG1 --- GN
        GN -->|"Lặn sâu đáy tháp"| LAVA
        HG1 --- TNT
    end

    GM -->|"Vượt Trấn Quỷ Quan & Đại Bình Nguyên"| HG1

    subgraph ZC["3. TRUNG CHÂU NGŨ VỰC (Trái Tim Đấu Khí Đại Lục)"]
        BV["Bắc Vực Trung Châu\n(Vạn Xà Hạp · Thiên Bắc Thành · Thiên Mục Sơn / Huyết Đàm · Lôi Sơn Phong Lôi Các · Lạc Thần Giản · Băng Hà Cốc · Diệp Thành)"]
        TV["Trung Vực & Đan Vực\n(Thánh Đan Thành · Đan Tháp · Tiểu Đan Tháp · Vạn Dặm Đan Giới · Ngân Hà Tinh Vực · Phần Viêm Cốc · Hoa Tông · Hoàng Tuyền Các · Vạn Kiếm Các · Mãng Hoang Cổ Vực)"]
        NV["Nam Vực Trung Châu\n(Thiên Tinh Sơn Mạch · Tinh Vẫn Các / Tinh Giới · Thiên Phủ Thành)"]
        TAYV["Tây Vực Trung Châu\n(Vong Hồn Sơn Mạch · Nhân/Địa/Thiên Điện Hồn Điện · Táng Thiên Sơn Mạch · Song Đế Chi Uyên)"]
        DV["Đông Vực Trung Châu\n(Cổ Thánh Thành · Cửa Ngõ Bát Tộc)"]
        BV --- TV
        TV --- NV
        TV --- TAYV
        TV --- DV
    end

    TNT -->|"Trùng Động Không Gian (Bão Không Gian)"| BV

    subgraph BEAST["4. THÚ VỰC (Thập Vạn Đại Sơn · Tam Đại Ma Thú Bá Tộc)"]
        THU["Viễn Cổ Di Tích Tạo Hóa Thánh Giả · Thiên Yêu Hoàng Tộc · Cửu U Địa Minh Mãng (Hoàng Tuyền Huyết Đàm)"]
        LONG["Hư Vô Không Gian: Tứ Đại Long Đảo (Đông/Tây/Nam/Bắc) & Hư Không Lôi Trì\n(Thái Hư Cổ Long Tộc)"]
        THU -.->|"Khe Nứt Hư Không"| LONG
    end

    NV --- THU
    TV --- THU

    subgraph CLANS["5. VIỄN CỔ BÁT TỘC KHÔNG GIAN & BÍ CẢNH CHÍ TÔN"]
        CG["Cổ Giới (Cổ Tộc) -> Bí Cảnh Thiên Mộ 3 Tầng (Sụp đổ Ch.1601)"]
        HG["Hồn Giới (Hồn Tộc · Huyết Trì)"]
        DG["Dược Giới (Dược Tộc · Vạn Dược Sơn · Bị hủy Arc 17)"]
        VLT["Viêm Giới · Lôi Giới · Thạch Giới (Hủy) · Linh Giới (Hủy) · Tiêu Giới (Sụp ngàn năm)"]
        YHKG["Yêu Hỏa Không Gian (Yêu Hỏa Bình Nguyên · #3 Tịnh Liên)"]
    end

    DV -.->|"Trùng Động Bát Tộc"| CG
    TAYV -.->|"Hắc Vụ Không Gian"| HG
    TV -.->|"Trùng Động Đặc Biệt"| DG
    TV -.->|"Khe Nứt Không Gian"| VLT
    TV -.->|"Huyết Nguyệt 4 Mảnh Tàn Đồ"| YHKG

    subgraph UPPER["6. THƯỢNG VỊ DIỆN (Hậu Truyện Arc 20)"]
        GTW["Đại Thiên Chi Môn (Ngũ Đế Phá Không) -> Đại Thiên Thế Giới -> Vô Tận Hỏa Vực"]
    end

    TAYV -.->|"Đỉnh Song Đế Sơn (Vài thập kỷ sau Song Đế)"| GTW
```

---

### 4.2. Tầng 1 — Bách Khoa Địa Danh Đấu Khí Đại Lục (Chuẩn 100% Canon)

#### Cụm 1: Tây Bắc Đại Lục (Tây Bắc Địa Vực — Quyển I & Cuối Quyển II, IV)

Vùng biên thùy xa xôi của Đấu Khí Đại Lục, nơi mật độ Đấu Khí loãng hơn nhiều so với Trung Châu; cường giả **Đấu Hoàng** đã là đỉnh phong một nước, còn **Đấu Tông** là truyền thuyết trấn quốc.

| Địa Danh / Thế Lực | Thuộc Khu Vực | Đặc Trưng Địa Lý, Thế Lực & Sự Kiện Chuẩn Nguyên Tác | Mốc Arc |
| :--- | :--- | :--- | :---: |
| **Ô Thản Thành** *(乌坦城)* | Đông Nam Gia Mã Đế Quốc | Quê hương Tiêu Viêm; Tam Đại Gia Tộc (Tiêu Gia, Gia Liệt Gia, Áo Ba Gia) & Phòng Đấu Giá Mễ Đặc Nhĩ (Nhã Phi). Diễn ra Từ Hôn, Lễ Thành Niên, Thương Chiến Ngưng Huyết Tán, Học Viện Già Nam chiêu sinh, thảm án Vân Lam Tông tập kích và **Đại Hôn Song Hậu** ở đại kết cục! | Arc 01, 05, 20 |
| **Thanh Sơn Trấn & Ma Thú Sơn Mạch** | Giáp Ô Thản Thành (Gia Mã) | Thị trấn Dong Binh Đoàn (Lang Đầu, Huyết Chiến) và Vạn Dược Trai (Tiểu Y Tiên). Ngoại vi – Nội vi dãy núi rộng lớn chứa Huyền Nhai Sơn Động (1 thạch thất, 3 hộp đá, Tàn Đồ #1, *Tử Vân Dực*), hang **Tử Tinh Dực Sư Vương** (gặp Vân Chi) và **Tiểu Sơn Cốc** (nuốt Tử Hỏa, lên Đấu Sư). *(Lưu ý: KHÔNG có địa danh "Thác Nước Nghìn Trượng" hay "Thung Lũng U Lan")*. | Arc 02, 05 |
| **Hắc Nham Thành** *(黑岩城)* | Gia Mã Đế Quốc | Đặt **Phân Hội Công Hội Luyện Dược Sư** (Phất Lan Khắc, Áo Thác — sư phụ cũ của Liễu Tịch). Nơi Tiêu Viêm lấy hóa danh **Nham Kiêu**, thi vượt cấp đậu **Nhị Phẩm Luyện Dược Sư trẻ nhất Gia Mã** và đấu trí với Cổ Đặc đổi *Băng Linh Hàn Tuyền*. | Arc 03, 04 |
| **Sa Mạc Tháp Qua Nhĩ · Thạch Mạc Thành · Mạc Thành · Thánh Thành Xà Nhân** | Đông Gia Mã Đế Quốc | • **Mạc Thành**: Tiệm bản đồ cổ của **Băng Hoàng Hải Ba Đông** (Mảnh Tàn Đồ #2, luyện Phá Ách Đan).<br>• **Thạch Mạc Thành**: Tổng bộ **Mạc Thiết Dong Binh Đoàn** (Tiêu Đỉnh, Tiêu Lệ, Thanh Lân) & Sa Chi Đoàn (La Bố).<br>• **Thánh Thành Xà Nhân & Đáy Hồ Dung Nham**: Mỹ Đỗ Toa Nữ Vương tiến hóa *Thất Thải Thôn Thiên Mãng*, Cổ Hà tranh hỏa, Tiêu Viêm đoạt `#19 Thanh Liên Địa Tâm Hỏa` + Thanh Liên Tọa và thôn phệ trong **Hang Động Ngầm Sa Mạc** *(KHÔNG phải "Ốc Đảo Diêm Lệ")*. | Arc 03 |
| **Diêm Thành (Mặc Gia Trang)** | Đông Bắc Gia Mã Đế Quốc | Đại bản doanh Mặc Gia (Mặc Thừa dị biến bị chém chết); Tiêu Viêm giải cứu Thanh Lân và tung **Phật Nộ Hỏa Liên lần đầu tiên** đánh gãy 3 cánh *Bát Dực Hắc Xà Hoàng (Bạch Nha)* của Thiên Xà Phủ. | Arc 04 |
| **Gia Mã Thánh Thành (Đế Đô)** | Trung Tâm Gia Mã Đế Quốc | Thủ đô Hoàng Thất (Gia Hình Thiên, Yêu Dạ, Yêu Nguyệt), Tổng Bộ Mễ Đặc Nhĩ (Đằng Sơn, Hải Ba Đông), Nạp Lan Vương Phủ (khu Lạc Độc cho Nạp Lan Kiệt), Tổng Bộ Công Hội Luyện Dược Sư (Pháp Mã — Đại Hội Luyện Dược Sư), sau này là tổng đàn **Viêm Minh**. | Arc 04, 09 |
| **Vân Lam Sơn & Sinh Tử Môn** | Ngoại Ô Gia Mã Thánh Thành | Tổng đàn đệ nhất tông môn Gia Mã — Vân Lam Tông. Chứng kiến 3 trận kinh thiên: **Nhất Thượng** (Ước Hẹn Ba Năm), **Nhị Thượng** (Dược Lão thức tỉnh chiến Vân Sơn gần cấm địa *Sinh Tử Môn*), và **Tam Thượng** (chém Vân Sơn, giải tán Vân Lam Tông, Dược Lão bị Vụ Hộ Pháp bắt). | Arc 05, 09 |
| **Đại Lĩnh Thành · Trấn Quỷ Quan · Huyền Hoàng Yếu Tắc** | Biên Giới Gia Mã Đế Quốc | • **Đại Lĩnh Thành & Trấn Quỷ Quan**: Cửa ải Tiêu Viêm phá vây đào vong sang Hắc Giác Vực (Arc 05) và phòng tuyến chiến tranh Tam Tông (Arc 09).<br>• **Huyền Hoàng Yếu Tắc**: Phòng tuyến trọng yếu nơi Tiêu Viêm (8★ Đấu Tôn) từ Cổ Giới kịp trở về cứu Viêm Minh, diệt Cửu Thiên Tôn & đánh bại Tứ Thiên Tôn Huyết Hà (Arc 15). | Arc 05, 09, 15 |
| **Xuất Vân · Lạc Nhạn · Mộ Lan Đế Quốc & Thiên Xà Phủ** | Các Lân Bang Tây Bắc Đại Lục | • **Xuất Vân Đế Quốc**: Đế quốc độc sư — tổng đàn **Độc Tông** (Tiểu Y Tiên / Thiên Độc Nữ) và **Vạn Hạt Môn** (Hạt Tất Nham gieo Ma Độc Ban).<br>• **Lạc Nhạn Đế Quốc**: Tổng đàn **Kim Nhạn Tông** (Nhạn Lạc Thiên).<br>• **Mộ Lan Đế Quốc**: **Mộ Lan Cốc** (Mộ Lan Tam Lão — Tam Thú Man Hoang Quyết).<br>• **Thiên Xà Phủ**: Siêu thế lực ẩn thế Tây Bắc (Thanh Lân tu luyện thành Thánh Nữ với *Bích Xà Tam Hoa Đồng*). | Arc 04, 09, 13 |

#### Cụm 2: Hắc Giác Vực & Học Viện Già Nam (Quyển II & Cuối Quyển V)

Vùng đất tam bất quản nằm giao thoa giữa nhiều đế quốc Tây Bắc — hỗn loạn, tàn khốc nhưng cực kỳ phồn thịnh về giao dịch đan dược và đấu kỹ cấm; đồng thời ôm trọn thánh địa giáo dục bậc nhất đại lục: **Học Viện Già Nam**.

| Địa Danh / Thế Lực | Vị Trí & Đặc Thù | Sự Kiện & Vai Trò Chuẩn Nguyên Tác | Mốc Arc |
| :--- | :--- | :--- | :---: |
| **Hắc Vực Đại Bình Nguyên** | Cửa ngõ Hắc Giác Vực | Hoang mạc gió đen nguy hiểm chết người (**Hắc Phong Bão**), luật rừng *"Không cần từ bi ở Hỗn Loạn Vực"*. | Arc 06 |
| **Hắc Ấn Thành (Bát Phiến Môn)** | Đông Hắc Giác Vực | Tổ chức **Đại Đấu Giá Hội Hắc Ấn Thành** với 4 chí bảo (*Lôi Bức Thiên Dực, Mảnh Tàn Đồ #3, Tam Thiên Lôi Động, Thất Phẩm Âm Dương Huyền Long Đan*); ngoại ô là nơi Tiêu Viêm phản sát Phạm Lăng và nuốt sống Âm Dương Huyền Long Đan (Ch.403). | Arc 06 |
| **Hòa Bình Trấn & Học Viện Già Nam** | Khu vực độc lập được bảo hộ | • **Hòa Bình Trấn**: Thị trấn đệm do Chấp Pháp Đội Già Nam quản lý (uy danh Viện trưởng Mãng Thiên Xích).<br>• **Ngoại Viện & Tàng Thư Các**: Tuyển Bạt Tái Top 5, Thiên Bách Nhị Lão trấn giữ Tàng Thư Các (*Sư Hổ Toái Kim Ngâm*).<br>• **Nội Viện & Hậu Sơn**: Hỏa Năng Liệp Bộ Tái, **Bàn Môn**, Cường Bảng Đại Tái (Tử Nghiên #1, Lâm Tu Nhai #2, Liễu Kình #3, Nghiêm Hạo #4), động Tuyết Ma Thiên Viên (*Địa Tâm Thối Thể Nhũ*), ly biệt Huân Nhi (*Đế Ấn Quyết*). | Arc 06, 07, 18 |
| **Thiên Phần Luyện Khí Tháp & Thế Giới Dung Nham Đáy Tháp** | Trung tâm Nội Viện Già Nam | Kiến trúc **9 tầng** (2 tầng nổi + 7 tầng ngầm — Tầng 7 chỉ có 10 phòng cho Top 10 Cường Bảng), phong ấn `#14 Vẫn Lạc Tâm Viêm` làm lò gia tốc tu luyện (sinh Hỏa Độc).<br>**Đáy Dung Nham**: Phục bút xuyên hơn 1.000 chương — nơi sinh sống của *Hỏa Tích Dịch Nhân*, gặp tàn hồn **Thiên Hỏa Tôn Giả** (Arc 09), trùng phùng Lão Long Hoàng **Chúc Khôn** (Arc 18), và là vị trí thật của cánh cửa **Đà Xá Cổ Đế Động Phủ**! | Arc 07, 08, 09, 18, 19 |
| **Phong Thành (Tiêu Môn) · Huyết Tông · Hắc Hoàng Thành · Ma Viêm Cốc** | Lõi Hắc Giác Vực | • **Phong Thành**: Vốn là lãnh địa Dược Hoàng Hàn Phong, được Tiêu Viêm tiếp quản sáng lập **Tiêu Môn** (giao Nhị ca Tiêu Lệ làm Môn Chủ).<br>• **Huyết Tông**: Bị diệt sau khi Phạm Lao bị chém chết (Arc 08).<br>• **Hắc Hoàng Thành**: Đấu giá *Bồ Đề Hóa Thể Tiên*, *Lục Hợp Du Thân Xích* & *Xác Khô Thiên Yêu Hoàng* (Arc 09).<br>• **Ma Viêm Cốc**: Tổng đàn Địa Ma Lão Quỷ (7★ Đấu Tông) & tàn hồn Hàn Phong bị quét sạch (Arc 09). | Arc 08, 09 |
| **Thiên Nhai Thành** *(天涯城)* | Đông Bắc Hắc Giác Vực | Thành trì biên ải sở hữu **Không Gian Trùng Động** thông thẳng sang **Bắc Vực Trung Châu** (do La Gia kiểm soát); Tiêu Viêm trấn áp La Thành và dẫn Tiểu Y Tiên, Tử Nghiên, Diệp Hân Lam tiến vào Trùng Động nhưng gặp *Không Gian Phong Bão* (Ch.938). | Arc 09 |

#### Cụm 3: Trung Châu Ngũ Vực (Bắc · Trung/Đan Vực · Nam · Tây · Đông Vực — Quyển III, IV, V)

Trái tim phồn hoa và hùng mạnh nhất Đấu Khí Đại Lục, chia làm **Ngũ Vực** (*Bắc Vực, Trung Vực, Nam Vực, Tây Vực, Đông Vực*), với khoảng cách xa vạn dặm phải kết nối qua hệ thống **Không Gian Trùng Động**. Cục diện giang hồ Trung Châu nổi danh với **"Nhất Điện (Hồn Điện) · Nhất Tháp (Đan Tháp) · Nhị Tông (Hoa Tông, Thiên Minh Tông) · Tam Cốc (Phần Viêm Cốc, Băng Hà Cốc, Âm Hoàng Cốc) · Tứ Phương Các (Phong Lôi Các, Tinh Vẫn Các, Vạn Kiếm Các, Hoàng Tuyền Các)"**!

| Vực | Địa Danh & Thế Lực Trọng Điểm | Đặc Trưng Địa Lý & Sự Kiện Chuẩn Nguyên Tác | Mốc Arc |
| :--- | :--- | :--- | :---: |
| **Bắc Vực** | **Vạn Xà Hạp · Thiên Bắc Thành · Thiên Mục Sơn Mạch · Lôi Sơn (Phong Lôi Các) · Lạc Thần Giản · Băng Hà Cốc · Diệp Thành** | • **Vạn Xà Hạp**: Cứu thương đội Hàn Tuyết khỏi Yêu Xà Hạ Mãng *(KHÔNG phải "Vạn Phong Giản")*.<br>• **Thiên Bắc Thành**: Phủ Hàn Gia (Hàn Nguyệt, Hàn Trì), Hồng Gia, diệt phân thân Phí Thiên đoạt *Tam Thiên Lôi Huyễn Thân*.<br>• **Thiên Mục Sơn Mạch**: **Thiên Sơn Huyết Đàm** (đột phá Nhất Tinh Đấu Tông Ch.1006).<br>• **Lôi Sơn**: Tổng đàn Phong Lôi Các — **Tứ Phương Các Đại Hội** (cứu Lâm Diễm, thắng Phượng Thanh Nhi, Phong Tôn Giả xuất thủ hộ đồ đệ của Dược Trần).<br>• **Lạc Thần Giản · Băng Hà Cốc · Diệp Thành**: Săn Thiên Hạt Độc Long Thú, phục sinh Thiên Hỏa Tôn Giả, Tiểu Y Tiên ngưng Độc Đan tại **Dương Hỏa Cổ Đàn (Diệp Thành)**, **Cổ Huân Nhi giáng lâm** giải Ma Độc Ban. | Arc 10, 11 |
| **Trung Vực & Đan Vực** | **Thánh Đan Thành · Đan Tháp · Tiểu Đan Tháp · Vạn Dặm Đan Giới · Ngân Hà Tinh Vực · Phần Viêm Cốc · Hoa Tông · Mãng Hoang Cổ Vực** | • **Đan Vực (Thánh Đan Thành & Đan Tháp)**: Thánh địa Luyện Dược Sư với Ngũ Đại Gia Tộc (Đan, Tào, Bạch, Khâu, Diệp), Tam Đại Cự Đầu (Huyền Không Tử, Huyền Y, Thiên Lôi Tử), Đan Tháp Lão Tổ (6★ Đấu Thánh). Chứa 2 tiểu không gian độc lập: **Vạn Dặm Đan Giới** (vòng 2 Đan Hội, Hùng Chiến) & **Ngân Hà Tinh Vực** (phong ấn `#9 Tam Thiên Diễm Viêm Hỏa`), và **Tiểu Đan Tháp** (Tiêu Viêm luyện *Bồ Đề Đại Hoàn Đan* độ Hắc Ma Lôi).<br>• **Phần Viêm Cốc (Chích Hỏa Sơn Mạch — Tây Nam Trung Vực)**: Tổng đàn Đường Chấn (`#12 Cửu Long Lôi Cương Hỏa`), luyện *Hỏa Bồ Đan*, truyền trọn bộ *Thiên Hỏa Tam Huyền Biến*.<br>• **Hoa Tông (Hoa Giới)**: Tông môn nữ tu ẩn thế (Hoa Bà Bà, Thanh Tiên Tử), Vân Vận kế vị Tông Chủ.<br>• **Mãng Hoang Cổ Vực**: Rừng hồng hoang độc trùng cực hung hiểm (qua cửa ngõ *Mãng Hoang Trấn*), lõi chứa **Bồ Đề Cổ Thụ** (12 Bồ Đề Tử, Bồ Đề Tâm, Bách Thế Luân Hồi). | Arc 11, 12, 13, 15, 16 |
| **Nam Vực** | **Thiên Tinh Sơn Mạch · Tinh Vẫn Các (Tinh Giới) · Thiên Phủ Thành** | • **Tinh Vẫn Các (Tinh Giới)**: Do Dược Trần & Phong Nhàn đồng sáng lập; nơi Tiêu Viêm hóa kén 2 năm lên **Nhất Tinh Đấu Thánh** đánh tan Minh Hà Minh (sáng tạo *Phật Nộ Luân Hồi* diệt Thiên Minh Lão Yêu).<br>• **Thiên Phủ Thành**: Tổng bộ **Thiên Phủ Liên Minh** (liên minh Tinh Vẫn Các + Đan Tháp + Phần Viêm Cốc + Hoa Tông đối kháng Hồn Điện). | Arc 13, 15, 16 |
| **Tây Vực** | **Vong Hồn Sơn Mạch · Nhân / Địa / Thiên Điện (Hồn Điện) · Táng Thiên Sơn Mạch · Song Đế Chi Uyên** | • **Vong Hồn Sơn Mạch**: Phệ Hồn Mê Vụ & Tỏa Hồn Phân Điện (chiến dịch giải cứu Dược Trần).<br>• **Nhân Điện · Địa Điện · Thiên Điện**: Hệ thống pháo đài Hồn Điện tại Trung Châu (Huyết tẩy Nhân Điện diệt Mộ Cốt đoạt `#15 Hải Tâm Diễm`, Arc 16).<br>• **Vẫn Lạc Sơn Mạch**: Chiến trường 1v1 đánh nát xác Hồn Diệt Sinh, bản thể `#2 Hư Vô Thôn Viêm` giáng lâm (Arc 16).<br>• **Táng Thiên Sơn Mạch**: Trao Đế Ngọc cứu Phụ thân Tiêu Chiến, tru sát vĩnh viễn Hồn Diệt Sinh, cướp *Tử Tịch Chi Môn* (Arc 17–18).<br>• **Song Đế Chi Uyên & Song Đế Sơn**: Vết sẹo địa lý cắt đôi Trung Châu hình thành từ **Song Đế Chi Chiến** (Arc 19–20). | Arc 13, 16, 17, 18, 19, 20 |
| **Đông Vực** | **Cổ Thánh Thành** *(古圣城)* | Siêu cấp thành trì phồn hoa bậc nhất Đông Vực, nằm ngay trước vết nứt không gian dẫn vào **Cổ Giới** (đặt trụ sở tiếp đón khách khứa Bát Tộc tham dự Thành Nhân Lễ & Thiên Mộ). | Arc 14 |

#### Cụm 4: Thú Vực & Hư Vô Không Gian Ma Thú (Quyển III – V)

Nằm sâu trong **Thập Vạn Đại Sơn** giáp Trung Châu, quy tụ hơn 70% chủng tộc Ma Thú hùng mạnh nhất đại lục, đứng đầu bởi **Tam Đại Ma Thú Bá Tộc**:

1. **Thái Hư Cổ Long Tộc (Tứ Đại Long Đảo & Hư Không Lôi Trì)**: Tồn tại ẩn sâu trong **Hư Vô Không Gian**, chia làm **Đông · Tây · Nam · Bắc Long Đảo** do Lão Long Hoàng **Chúc Khôn** mất tích ngàn năm. Sau hai trận đại chiến (Arc 16 & Arc 17), Tiêu Viêm giúp **Nữ Long Hoàng Tử Nghiên** bình định Bắc Long Vương (luyện thành Khôi Lỗi *Bắc Vương*) và nhất thống Tứ Đại Long Đảo. Cấm địa **Hư Không Lôi Trì** liền kề chứa *Hắc Ma Lôi* và *Cửu Huyền Kim Lôi*.
2. **Thiên Yêu Hoàng Tộc (Thiên Yêu Sơn Mạch)**: Bá tộc ma thú kiêu ngạo hệ Phượng Hoàng (Phượng Thanh Nhi, Hoàng Thiên — Ngũ Tinh Đấu Thánh), truyền kiếp tử địch của Thái Hư Cổ Long.
3. **Cửu U Địa Minh Mãng Tộc (Cửu U Hoàng Tuyền Huyết Đàm)**: Bộ tộc rắn khổng lồ âm hàn; sở hữu thánh địa *Hoàng Tuyền Huyết Đàm* (chứa di chỉ **Hoàng Tuyền Yêu Thánh** — Hoàng Tuyền Tam Tuyệt & Hoàng Tuyền Huyết Tinh) và truyền thừa *Cửu Thải Thôn Thiên Mãng* cho Thải Lân (Arc 16). *(Lưu ý: Tuyệt đối KHÔNG nhầm với Hoàng Tuyền Các của Nhân tộc!)*.
4. **Viễn Cổ Di Tích Tạo Hóa Thánh Giả & Đầm Lầy Khô Cốt**: Di tích Đấu Thánh ẩn trong Thú Vực chứa *Hồn Anh Quả*, *Cánh Tay Phải Đấu Thánh*, *Thánh Cốt Tủy* và 3 chiếc xương sườn khắc Thiên Giai Đấu Kỹ *Đại Thiên Tạo Hóa Chưởng* (Arc 13).

#### Cụm 5: Viễn Cổ Bát Tộc Không Gian (8 Tiểu Thế Giới Đấu Đế) & Bí Cảnh Chí Tôn

Tám đại gia tộc mang huyết mạch Đấu Đế đều từng có **Tiểu Thế Giới Độc Lập** do Tiên Tổ Đấu Đế khai tịch ngoài không gian bề mặt Trung Châu:

| STT | Tên Không Gian | Chủ Tộc | Trạng Thái Trong Chính Truyện (Chuẩn 100% Canon) |
| :-: | :--- | :--- | :--- |
| **1** | **Cổ Giới** *(古界)* | **Cổ Tộc** (Cổ Nguyên — 9★ Đấu Thánh Đỉnh) | Cường thịnh bậc nhất minh diện; tổ chức Thành Nhân Lễ, giữ lối vào **Thiên Mộ**; bị nội gián *Cổ Dương* đánh cắp Đế Ngọc ở Arc 17–18 nhưng trụ vững tới hết truyện. |
| **2** | **Hồn Giới** *(魂界)* | **Hồn Tộc** (Hồn Thiên Đế — 9★ Đấu Thánh Đỉnh) | Tối tăm đầy tử khí, chứa **Huyết Trì** hiến tế đồng tộc trong Song Đế Chi Chiến (Arc 19); diệt vong & tàn quân quy hàng sau khi Hồn Đế bị phong ấn. |
| **3** | **Dược Giới** *(药界)* | **Dược Tộc** (Dược Đan — 7★ Trung Kỳ) | Thánh địa thảo dược **Vạn Dược Sơn** tổ chức **Dược Điển**; bị Hồn Tộc & `#2 Hư Vô Thôn Viêm` tập kích hủy diệt hoàn toàn ở **Arc 17** (Dược Đan & Dược Vạn Hỏa tự bạo mở khe cứu mầm non Dược Thiên, Dược Linh & Thần Nông Lão Nhân). |
| **4** | **Viêm Giới** *(炎界)* | **Viêm Tộc** (Viêm Tẫn — 8★ Hậu Kỳ) | Sở hữu nhiều Dị Hỏa nhất Bát Tộc (`#6, #7, #8, #17...`); liên minh Cổ Tộc & Lôi Tộc chống Hồn Tộc. |
| **5** | **Lôi Giới** *(雷界)* | **Lôi Tộc** (Lôi Doanh — 8★ Hậu Kỳ) | Chuyên tu Lôi thuộc tính cực bá đạo (Viện trưởng Già Nam *Mãng Thiên Xích* là trưởng lão Lôi Tộc); liên minh chống Hồn Tộc. |
| **6** | **Thạch Giới** *(石界)* | **Thạch Tộc** | Đột ngột mất tích và bị Hồn Tộc âm thầm diệt tộc trong 2 năm Tiêu Viêm – Huân Nhi song tu dưới đáy Yêu Hỏa Bình Nguyên (**Arc 16 Ch.1525**). |
| **7** | **Linh Giới** *(灵界)* | **Linh Tộc** | Sớm bị Hồn Tộc âm thầm đồ sát đoạt mảnh Đà Xá Cổ Đế Ngọc từ trước khi Tiêu Viêm tới Cổ Giới (**Arc 14–16**). |
| **8** | **Tiêu Giới** *(萧界)* | **Tiêu Tộc** (Tiêu Huyền — Bán Bộ Đấu Đế) | Đã sụp đổ từ ngàn năm trước sau khi Tiêu Huyền xung kích Đấu Đế thất bại và bị Hồn Thiên Đế đánh lén; tộc nhân suy tàn di dời về Ô Thản Thành Gia Mã Đế Quốc, tới **Arc 19–20** mới phục hưng thành Đế Tộc mới! |

* **Các Bí Cảnh Độc Lập Chí Tôn Khác**:
  * **Thiên Mộ (天墓)**: Không gian kỳ dị chứa tàn hồn & năng lượng thể cường giả viễn cổ (tỷ lệ thời gian **~5–6 lần** ngoại giới: nửa năm ngoài = 3 năm trong; 20 năm mở 1 lần). Gồm 3 tầng (Tầng 3 có Cổ Mộ Tiêu Huyền & Thiên Mộ Chi Hồn). **Đã sụp đổ vĩnh viễn tại Ch.1601 (Arc 17–18)** sau khi Tiêu Huyền đốt nốt tàn niệm giúp Tiêu Viêm đạt Đế Cảnh Linh Hồn!
  * **Yêu Hỏa Không Gian (妖火空间)**: Mở khi Huyết Nguyệt xuất hiện và có 4 Mảnh Tàn Đồ Tịnh Liên; chứa *Yêu Hỏa Bình Nguyên*, *Luyện Thiên Cổ Trận* và `#3 Tịnh Liên Yêu Hỏa` (Arc 16).
  * **Đà Xá Cổ Đế Động Phủ (陀舍古帝洞府)**: Nằm sâu dưới đáy Thế Giới Dung Nham Thiên Phần Tháp; gồm **Dị Hỏa Quảng Trường (22 Cột Đá Dị Hỏa)**, **Thạch Tượng Đà Xá Cổ Đế** và kho tàng cổ đan (Arc 18–19).
  * **Đại Thiên Thế Giới (大千世界) — Thượng Vị Diện**: Không gian vị diện cao hơn Đấu Khí Đại Lục; mở qua **Đại Thiên Chi Môn** trong Phiên Ngoại *Ngũ Đế Phá Không* (Arc 20), nơi Viêm Đế Tiêu Viêm sáng lập siêu thế lực **Vô Tận Hỏa Vực**.

---

### 4.3. Tầng 2 — Đề Xuất Quy Hoạch 12 Cụm Zone Toàn Đại Lục Cho `DauPhaMMO`

Để khắc phục hoàn toàn lỗi bản đồ phi địa lý hiện tại (đặt cổng Ô Thản Thành thông thẳng sang Hắc Giác Vực, hay nhét NPC Đan Tháp đứng tại biên giới Hắc Ấn), `DauPhaMMO` cần quy hoạch theo **12 Cụm Zone liền mạch địa lý + Cơ chế Phương Tiện Di Chuyển chuẩn nguyên tác**:

| Cụm Zone | Tên Cụm Bản Đồ & Khung Cảnh Giới | Loại Zone MMO | Cơ Chế Di Chuyển & Hoạt Động Trọng Tâm |
| :---: | :--- | :--- | :--- |
| **Z01** | **Ô Thản Thành & Hậu Sơn Tiêu Gia** *(Đấu Chi Khí – Đấu Giả)* | `Safe Hub` + `Instanced Story` | Đi bộ / Cưỡi thú sơ cấp. Ma Thạch Bi mở Kính Hồi Ức, Đấu Giá Mễ Đặc Nhĩ sơ cấp, Phường Thị Thương Chiến, Cọc gỗ khổ tu. |
| **Z02** | **Thanh Sơn Trấn & Ma Thú Sơn Mạch** *(Đấu Giả – Đấu Sư)* | `Safe Town` + `Contest PvE` | Đi bộ / Thú cưỡi. Săn Ma Thú Cấp 1–3, Vạn Dược Trai hái thuốc, Phó bản *Huyền Nhai Sơn Động*, World Boss *Tử Tinh Dực Sư Vương*. |
| **Z03** | **Hắc Nham Thành & Sa Mạc Tháp Qua Nhĩ** *(Đấu Sư – Đại Đấu Sư)* | `Safe Hub` + `Contest PvPvE` | Bắt buộc qua **Hắc Nham Thành** (thi Nhị Phẩm LĐS) → **Mạc Thành / Thạch Mạc Thành** → *Thánh Thành Xà Nhân* (Sự kiện lén lút/Raid *Thanh Liên Địa Tâm Hỏa*). |
| **Z04** | **Diêm Thành · Gia Mã Thánh Thành · Vân Lam Sơn** *(Đại Đấu Sư – Đấu Linh)* | `Safe Capital` + `Raid/Event` | Phi hành thú thương hội. **Sự kiện Đan Hội Gia Mã**, Phó bản *Mặc Gia Trang*, *Ước Hẹn Ba Năm* & *Tam Thượng Vân Lam* (Raid Co-op). |
| **Z05** | **Biên Ải Tây Bắc (Trấn Quỷ Quan · Xuất Vân · Lạc Nhạn)** *(Đấu Vương – Đấu Hoàng)* | `Faction War` + `Contest` | Cửa ngõ bắt buộc trước khi sang Hắc Giác Vực! Chiến trường phe phái **Viêm Minh vs Tam Tông**, cấm địa Độc Chướng Xuất Vân. |
| **Z06** | **Hắc Giác Vực (Hắc Ấn · Phong Thành · Hắc Hoàng · Ma Viêm Cốc)** *(Đại Đấu Sư – Đấu Hoàng)* | `Free PK` + `Black Market` | **Tự Do PK đúng chất Hỗn Loạn Chi Địa!** Đấu giá Bát Phiến Môn / Hắc Hoàng Các (bật Hắc Bào ẩn danh), chiếm đóng thành trì Bang hội, săn Boss *Phạm Lao / Hàn Phong / Địa Ma Lão Quỷ*. |
| **Z07** | **Học Viện Già Nam & Thiên Phần Luyện Khí Tháp** *(Đại Đấu Sư – Đấu Vương)* | `Safe Academy` + `Tower Climb` | Chế độ **Leo Tháp 9 Tầng** (quản lý thanh Hỏa Độc & Hỏa Năng), Đấu Trường Cường Bảng PvP 1v1, Raid *Vẫn Lạc Tâm Viêm*. |
| **Z08** | **Trung Châu — Bắc Vực (Thiên Bắc · Thiên Mục · Lôi Sơn · Diệp Thành)** *(Đấu Hoàng – Đấu Tông)* | `Contest` + `Seasonal PvP` | **Mở khóa qua Không Gian Trùng Động tại Thiên Nhai Thành!** Event *Thiên Sơn Huyết Đàm* (chọn Top 10 tranh suất), Đại Hội Tứ Phương Các, Raid Băng Hà Cốc. |
| **Z09** | **Trung Châu — Đan Vực, Phần Viêm Cốc, Hoa Tông & Mãng Hoang** *(Đấu Tông – Đấu Tôn)* | `Safe Metropolis` + `Dungeon` | **Thánh Đan Thành** (Thủ đô Luyện Dược Sư toàn server!), *Đan Hội Trung Châu* 3 vòng, *Vạn Dặm Đan Giới* PvPvE, Raid *Ngân Hà Tinh Vực* & *Bồ Đề Cổ Thụ*. |
| **Z10** | **Trung Châu — Nam Vực (Tinh Vẫn / Thiên Phủ) & Tây Vực (Hồn Điện)** *(Đấu Tôn – Bán Thánh)* | `Guild War` + `Siege Raid` | Căn cứ phe Chính Đạo (Tinh Vẫn Giới / Thiên Phủ Thành) đối đầu chiến dịch Công Thành *Vong Hồn Sơn Mạch → Nhân Điện → Táng Thiên Sơn Mạch*. |
| **Z11** | **Thú Vực & Viễn Cổ Bát Tộc Không Gian (Cổ · Hồn · Dược · Viêm · Lôi)** *(Bán Thánh – Đấu Thánh)* | `Cross-Realm Raid` | Di chuyển bằng **Tự Xé Không Gian / Trùng Động Bát Tộc**. Raid *Viễn Cổ Di Tích*, *Tứ Đại Long Đảo*, *Hư Không Lôi Trì*, *Thiên Mộ 3 Tầng* (Kính Hồi Ức vĩnh viễn sau khi sụp đổ), *Dược Điển & Huyết Tế Dược Giới*. |
| **Z12** | **Đà Xá Cổ Đế Động Phủ · Song Đế Sơn · Đại Thiên Chi Môn** *(Đấu Thánh Đỉnh – Đấu Đế)* | `Mythic Endgame` | Raid 24 người *Dị Hỏa Quảng Trường 22 Cột* & *Song Đế Chi Chiến*; hoàn thành mở khóa **Đại Thiên Chi Môn** (Seasonal Expansion Vô Tận Hỏa Vực & Ảo Cảnh Vượt Thời Không Non-Canon). |

---

## PHẦN V — BÁO CÁO SOÁT LỖI CANON CHÉO (AUDIT REPORT)

Bảng dưới đây ghi nhận đích danh **22 lỗi sai nguyên tác trọng yếu** được phát hiện khi đối chiếu trực tiếp dữ liệu hiện hành của `DauPhaMMO` và bộ tài liệu thiết kế cũ của `DauPhaThuongKhung` với nguyên tác *Đấu Phá Thương Khung* (1648 chương) cùng 20 hồ sơ Arc chuẩn hóa:

| STT | File Nguồn Bị Lỗi | Mục / ID / Dòng Cụ Thể | Sai Lệch Hiện Hành | Chuẩn 100% Nguyên Tác & Đề Xuất Hiệu Đính Nội Dung |
| :-: | :--- | :--- | :--- | :--- |
| **01** | `DauPhaMMO/data/realms.json` | `dau_ton` (L179–198) | Gộp `stage_unit: "Tinh / Chuyển"` với `max_stage: 9` làm chồng chéo 1–9 Tinh Đấu Tôn với Cửu Chuyển Đấu Tôn. | Tách rõ **Đấu Tôn (1–9 Tinh)** và bậc chuyển hóa **Cửu Chuyển Đấu Tôn (1–9 Chuyển)** diễn ra SAU Cửu Tinh Đỉnh Phong, trước Bán Thánh (3 Bậc Sơ/Trung/Cao). |
| **02** | `DauPhaMMO/data/realms.json` | `dau_de` (L242–261) | Đặt tên Đại Cảnh Giới bậc 12 là `"Viêm Đế (Đấu Đế)"` và gán `breakthrough_item: "pill_de_pham_so_dan"` (Đế Phẩm Sồ Đan) cho `dau_thanh → dau_de`. | Đổi tên cảnh giới chung thành **Đấu Đế** ("Viêm Đế" chỉ là Đế Hào riêng của Tiêu Viêm!). Tiêu Viêm thành Đế nhờ **Truyền Thừa Đà Xá Cổ Đế (#1 Đế Viêm)** từ Thất Tinh Hậu Kỳ — kẻ nuốt Đế Phẩm Sồ Đan là **Hồn Thiên Đế**! |
| **03** | `DauPhaMMO/data/realms.json` | `breakthrough_item` ở `dai_dau_su`, `dau_linh`, `dau_vuong`, `dau_hoang`, `dau_tong` | Gán sai hoàn toàn công dụng 5 viên đan đột phá (`Tam Văn Thanh Linh` đẩy lên Đấu Linh; `Đấu Linh Đan` đẩy lên Đấu Vương; `Hoàng Cực Đan` đẩy lên Đấu Hoàng; `Sinh Cốt Dung Huyết Đan` đẩy lên Đấu Tôn). | Chuẩn hóa: *Tam Văn Thanh Linh* (Đấu Sư → Đại Đấu Sư, tăng 1–3★ Đại Đấu Sư); *Địa Tâm Thối Thể Nhũ* (→ Đấu Linh); *Đấu Linh Đan* (tăng 1★ Đấu Vương); *Hoàng Cực Đan* (tăng 1–2★ Đấu Hoàng); *Phá Tông Đan* (Lục Phẩm Đỉnh, → Đấu Tông); *Âm Dương Huyền Long Đan* (Phá Nhi Hậu Lập → Đấu Tôn); *Sinh Cốt Dung Huyết Đan* là đan tái tạo nhục thân cho Dược Lão! |
| **04** | `DauPhaMMO/data/realms.json` | `soul_realms` (L263–292) | `linh_canh` bị khóa `alchemy_max_tier: 7`, còn `thien_canh` ghi thẳng `alchemy_max_tier: 9` (gộp luôn Kim Đan). | Chuẩn hóa: **Phàm Cảnh Đỉnh** chạm Thất Phẩm Sơ–Trung; **Linh Cảnh** luyện **Thất Phẩm Cao → Bát Phẩm (1–8 Sắc)**; **Thiên Cảnh** luyện **Bát Phẩm 9 Sắc → Cửu Phẩm Bảo Đan & Huyền Đan**; **Cửu Phẩm Kim Đan** & **Đế Phẩm** bắt buộc **Đế Cảnh Linh Hồn** + Nguyên Khí! |
| **05** | `DauPhaMMO/data/alchemy_items.json` | `recipe_truc_co_linh_dich` (L720–728) | Công thức dùng `core_hoa_1` (Hỏa Ma Hạch Cấp 1). | Nguyên tác (Ch.10–12, Arc 01) bắt buộc dùng **Nhất Giai Mộc Hệ Ma Hạch** cùng Tử Diệp Lan Thảo & Tẩy Cốt Hoa (5 năm). |
| **06** | `DauPhaMMO/data/alchemy_items.json` | `recipe_tu_khi_tan` (L730–738) | Cho người chơi Đấu Chi Khí (`req_soul: 12`) tự luyện **Tứ Phẩm Tụ Khí Tán** từ nguyên liệu của Trúc Cơ Linh Dịch! | Tụ Khí Tán là **Tứ Phẩm Đan Dược** (dược liệu: *Mặc Diệp Liên, Tụ Linh Thảo, Xà Đản Quả*...); đầu game do Dược Lão luyện hộ (hoặc mua/nhận nhiệm vụ), người chơi chỉ tự luyện được khi đạt Luyện Dược Sư Tứ Phẩm! |
| **07** | `DauPhaMMO/data/alchemy_items.json` | `pill_bang_tam_dan` (L68–76, L750–758) | Tạo đan tự chế *Băng Tâm Đan (Tứ Phẩm)* từ Sa Chi Mạn Đà La để thôn phệ Thanh Liên Địa Tâm Hỏa. | Loại bỏ thay thế sai canon: 3 bảo vật chuẩn nguyên tác (Ch.162, Arc 03) là **Ngũ Phẩm Huyết Liên Đan** (từ Huyết Liên Tinh + Băng Linh Diễm Thảo) + **Băng Linh Hàn Tuyền** + **Nạp Linh**. |
| **08** | `DauPhaMMO/data/alchemy_items.json` | `pill_tam_van_thanh_linh` & `recipe_tam_van_thanh_linh` (L137–152, L780–788) | Mâu thuẫn nội bộ (`item.tier: 4` vs `recipe.tier: 5`), ghi đột phá Đấu Linh, dùng `Thất Huyễn Thanh Linh Tiên` + `Sa Chi Mạn Đà La`. | Chuẩn hóa: **Tứ Phẩm Đỉnh Phong**, dùng *Thanh Linh Quả / Tam Văn Thanh Linh Thảo* + Tam Hỏa Chuyển Luyện, giúp Đại Đấu Sư tăng 1–3★; tách **Thất Huyễn Thanh Linh Diên** về đúng vai trò thức tỉnh Dược Lão & chủ dược **Phục Linh Tử Đan**! |
| **09** | `DauPhaMMO/data/alchemy_items.json` | `pill_pha_ach_dan` & `recipe_pha_ach_dan` (L161–168, L770–778) | Mâu thuẫn `item.tier: 6` vs `recipe.tier: 5`, dùng Ma Hạch Cấp 3. | Đồng bộ chuẩn **Lục Phẩm** (Sa Chi Mạn Đà La + Ma Hạch cao giai + Dị Hỏa), phá ấn cho Hải Ba Đông về Nhị Tinh Đấu Hoàng. |
| **10** | `DauPhaMMO/data/alchemy_items.json` | `pill_thien_hon_dung_huyet` (L326–334) & `pill_pha_tong_dan` (L344–351) | Đảo ngược phẩm cấp cả 2 viên: hạ *Thiên Hồn Dung Huyết Đan* xuống Lục Phẩm (`tier: 6`), nâng *Phá Tông Đan* lên Thất Phẩm (`tier: 7`)! | Trả về đúng nguyên tác: **Phá Tông Đan = Lục Phẩm Đỉnh Phong**, còn **Thiên Hồn Dung Huyết Đan = Thất Phẩm Sơ Cấp** (có Đan Lôi dùng Địa Yêu Khôi đỡ sét, Ch.931–934)! |
| **11** | `DauPhaMMO/data/alchemy_items.json` | `pill_thanh_hon_hoa_sinh` (L335–343) & `pill_hoa_lien_dan` (L252–260) | Dùng 2 tên đan tự chế thay thế nguyên tác (*Thanh Hồn Hóa Sinh Đan* chữa Tiêu Lệ; *Hỏa Liên Đan* Bàn Môn). | Đổi chuẩn nguyên tác: cứu Tiêu Lệ kéo dài 10 năm thọ nguyên là **Lục Phẩm Thanh Minh Thọ Đan**; đan đấu với Hàn Nhàn ở Bàn Môn là **Ngũ Phẩm Long Lực Đan**. |
| **12** | `DauPhaMMO/data/alchemy_items.json` | `pill_bo_de_dai_hoan` (L585–593) | Hạ *Bồ Đề Đại Hoàn Đan* xuống **Bát Phẩm Đỉnh · Cửu Sắc Lôi** (`tier: 8`). | Chuẩn nguyên tác (Ch.1450–1451, Arc 16): **Bồ Đề Đan** mới là Bát Phẩm Đỉnh; còn **Bồ Đề Đại Hoàn Đan** là **Cửu Phẩm Bảo Đan** dẫn **Hắc Ma Lôi** tại Tiểu Đan Tháp! |
| **13** | `DauPhaMMO/data/alchemy_items.json` | `pill_loi_kiep_huyen_dan` (L669–677) & `pill_da_xa_de_pham_hoan_dan` (L688–696) | Gộp *Lôi Kiếp Đan* với trận thắng Hồn Hư Tử tại Dược Điển; đưa crossover *"đối đầu Lâm Động & Mục Trần"* vào mô tả Đế Phẩm đan. | Tách bạch: tại Dược Điển (Ch.1570) Tiêu Viêm luyện **Cửu Phẩm Huyền Đan (Đan Vũ)** thắng Hồn Hư Tử; sau Táng Thiên (Ch.1611) mới luyện **Lôi Kiếp Đan (Cửu Huyền Kim Lôi)** lên 7★ Đấu Thánh. Tách toàn bộ nội dung Lâm Động / Mục Trần sang chế độ **Non-Canon Mythic Trial**. |
| **14** | `DauPhaMMO/data/alchemy_items.json` | `herb_thanh_tam_thao` (L352–359), `pill_cuu_duong_hoan_cot` (L576–584), `pill_duong_dau_dan`, `pill_tru_nhan_thanh_dan`... | Nhắc địa danh bịa `"Vạn Phong Giản"`; tự chế đan chữa chân Tiêu Đỉnh (trong truyện chân Tiêu Đỉnh khỏi nhờ huyết mạch Đấu Đế thức tỉnh ở Arc 20!). | Sửa địa danh thành **Vạn Xà Hạp**; gắn nhãn rõ `[Mở Rộng MMO — Phi Nguyên Tác]` cho các đan phụ phẩm game và giữ chuẩn lore phục hồi của Tiêu Đỉnh. |
| **15** | `DauPhaMMO/data/mmo_zones.json` | Toàn bộ 3 Zone (`mmo_o_than_thanh`, `mmo_ma_thu_son_mach`, `mmo_hac_giac_vuc`) | Cổng Nam Ô Thản Thành thông thẳng sang Hắc Giác Vực; đặt NPC *Huyền Không Tử (Đan Tháp Trung Châu)* và *Mỹ Đỗ Toa (Sa Mạc)* đứng sẵn ở Hắc Ấn Biên Giới! | Áp dụng quy hoạch **12 Cụm Zone liền mạch địa lý** (Mục 4.3): Ô Thản → Ma Thú Sơn Mạch → Hắc Nham / Sa Mạc → Đế Đô / Biên Ải → mới tới Hắc Giác Vực → Thiên Nhai Trùng Động → Trung Châu; đặt NPC đúng bản đồ quê hương/thế lực. |
| **16** | `DauPhaMMO/data/world_maps/maps.json` & `maps_ch04..11.json` | Các map `ch02`, `ch03`, `ch07`, `ch08`, `ch09`, `ch10`, `ch11` | Hàng loạt địa danh bịa & đảo trình tự: `Huyền Nhai Động (3 Thạch Thất)`, `Thác Nước Nghìn Trượng & U Lan`, `Ốc Đảo Diêm Lệ`, `Hẻm Núi Vạn Phong Giản`, đảo `Diệp Thành` trước `Phần Viêm Cốc`, đảo `Hoa Tông` trước `Viễn Cổ Di Tích`, đặt chiến trường Viêm Minh ở `Đế Đô Gia Mã` thay vì `Huyền Hoàng Yếu Tắc`, thiếu `Hắc Nham Thành`, `Mạc Thành`, `Tiểu Đan Tháp`, `Đông Long Đảo lần 2`, `Thiên Mộ lần 2`. | Đồng bộ tên địa danh & trình tự mở khóa map 100% theo **Mục 4.2** và **20 hồ sơ Arc** (`Arc_01` → `Arc_20`). |
| **17** | `DauPhaThuongKhung/docs/02_.../Canh_Gioi_Va_Linh_Hon.md` | Mục 5.2 (L222) & Mục 5.3 (L229) | Ghi `Hoàng Tuyền Thiên Nộ` lấy tại `"Hoàng Tuyền Các"`; ghi Tiêu Viêm lên **Đế Cảnh Linh Hồn** ở `"cuối Chương 9 tầng 3 Thiên Mộ"`. | Sửa chuẩn: *Hoàng Tuyền Thiên Nộ* thuộc **Cửu U Hoàng Tuyền Huyết Đàm** (Thú Vực, Arc 16), KHÔNG phải Hoàng Tuyền Các! Lần 1 Thiên Mộ (Arc 14) chỉ lên **Thiên Cảnh Sơ Kỳ**; lần 2 Thiên Mộ (**Arc 17–18, Ch.1596–1600**) mới chứng đạo **Đế Cảnh Linh Hồn**! |
| **18** | `DauPhaThuongKhung/docs/02_.../Bang_23_Di_Hoa_Va_Thu_Hoa.md` | Mục 3.1, 3.2, 4.1, 6 | Ghi sai nơi đoạt `#15 Hải Tâm Diễm` là Vong Hồn Sơn Mạch; nâng khống Phần Quyết sau Tử Hỏa lên *Hoàng Giai Cao Cấp*; tự đặt tên `#20 U Minh Độc Hỏa` & `#21 Âm Dương Song Viêm`; nhắc nhân vật bịa `"Dược Tinh Cực"` ở `#13 Quy Linh Địa Hỏa`; ghi `"hiệu triệu 23 Dị Hỏa"`. | Chuẩn hóa: `#15 Hải Tâm Diễm` đoạt tại trận **Huyết Tẩy Nhân Điện** (Arc 16 Ch.1487); Phần Quyết sau Tử Hỏa là **Hoàng Giai Trung Cấp** (Ch.157); `#20–#21` nguyên tác khuyết danh; xóa `"Dược Tinh Cực"`; `#1 Đế Viêm` là hợp nhất của **22 Dị Hỏa (`#2–#23`)**! |
| **19** | `DauPhaThuongKhung/docs/04_.../He_Thong_Luyen_Dan_Va_Duoc_Dinh.md` | Mục 4 — Thiên Đỉnh Bảng (L102–118) | Tự bịa 10 tên đỉnh chưa từng có trong truyện; ghi sai hạng **Vạn Thú Đỉnh** (`#12`) và **Sơn Dung Đỉnh** (`#10`, đoạt từ Mộ Cốt). | Chuẩn hóa đúng 3 danh đỉnh chính truyện (cùng **#7 Thánh Diệu Đỉnh** trong tiền truyện chính thức *Dược Lão Truyền Kỳ* = **4 danh đỉnh Canon**): **#8 Hắc Ma Đỉnh** (Dược Trần → Tiêu Viêm), **#11 Sơn Dung Đỉnh** (Đường Chấn — Phần Viêm Cốc), **#13 Vạn Thú Đỉnh** (Hàn Phong → Tiêu Viêm); 9 vị trí còn lại ghi rõ nguyên tác khuyết danh! |
| **20** | `DauPhaThuongKhung/docs/04_.../He_Thong_Luyen_Dan_Va_Duoc_Dinh.md` | Mục 5 — Bảng 36 Đan Dược (L128–163) | Hàng loạt sai lệch nặng: hạ *Trúc Cơ Linh Dịch* về Nhất Phẩm; hạ *Phục Linh Tử Đan* về Tứ Phẩm Cao & hoán đổi công dụng với *Phá Ách Đan*; ghi sai *Hỏa Bồ Đan* giải Ma Độc Ban; ghi sai *Cửu Âm Hoàng Tuyền Đan* là Huyền Đan tặng Thải Lân; nâng *Lôi Kiếp Đan* thành Cửu Phẩm Kim Đan; gộp *Đế Phẩm Sồ Đan* cho Tiêu Viêm mở Đấu Đế. | Thay thế hoàn toàn bằng **Bảng 35 Đan Dược Chuẩn 100% Canon (PHẦN II)** của bộ Từ Điển này làm nguồn chân lý duy nhất (*Single Source of Truth*) cho toàn bộ dự án `DauPhaMMO`. |
| **21** | `DauPhaThuongKhung/docs/04_.../He_Thong_Luyen_Dan_Va_Duoc_Dinh.md` | Mục 7.1 (L206) | Ghi Tiêu Viêm dùng Thăng Linh Thuật nâng *Sinh Cốt Dung Huyết Đan* lên **Bát Sắc Đan Lôi** đè bẹp Ngũ Sắc của Mộ Cốt. | Chuẩn nguyên tác (Arc 12, Ch.1188–1192): Mộ Cốt luyện ra **Tứ Sắc Đan Lôi**, còn Tiêu Viêm dùng Thăng Linh Thuật nâng *Sinh Cốt Dung Huyết Đan* lên **Ngũ Sắc Đan Lôi** đăng quang Quán Quân Đan Hội! |
| **22** | `DauPhaThuongKhung/docs/02_.../Canh_Gioi_Va_Linh_Hon.md` | Mục 1.1 & Mục 3 (L31–34, L109–120) | Cho *Tụ Khí Tán* không ghi rõ do Dược Lão luyện, ghi *Hoàng Cực Đan* lên Đấu Hoàng, *Âm Dương Huyền Long Đan* (đan Bát Phẩm 3 sắc) lên Đấu Tôn, *Bồ Đề Tâm + Cửu Phẩm Bảo Đan* từ Bán Thánh lên Đấu Thánh. | Đối chiếu đúng: Tiêu Viêm bỏ qua Bán Thánh nhảy thẳng từ Cửu Chuyển Đấu Tôn lên Nhất Tinh Đấu Thánh nhờ **Bồ Đề Tâm** (2 năm hóa kén); *Âm Dương Huyền Long Đan* là **Thất Phẩm** (không phải Bát Phẩm 3 sắc)! |

---

> **Tuyên Bố Đóng Bộ Hồ Sơ**: Toàn bộ hệ thống **12 Đại Cảnh Giới Đấu Khí + Cửu Chuyển + Tam Bậc Bán Thánh**, **4 Cảnh Giới Linh Hồn**, **10 Phẩm Luyện Dược Sư + Đan Lôi + Thiên Đỉnh Bảng**, **35 Đan Dược Kinh Điển**, **24 Linh Dược / Thiên Tài Địa Bảo + 9 Cấp Ma Thú**, **Bản Đồ Địa Lý 6 Đại Cụm (Tây Bắc → Hắc Giác Vực → Trung Châu Ngũ Vực → Thú Vực → Bát Tộc Không Gian → Đại Thiên Thế Giới)**, **Quy Hoạch 12 Cụm Zone MMO** và **22 Hạng Mục Soát Lỗi Canon** trong tài liệu này đã được xác minh chéo 100% theo nguyên tác *Đấu Phá Thương Khung* và đồng bộ nhất quán với toàn bộ `Arc_01` → `Arc_20`.
