# TỪ ĐIỂN BÁCH KHOA NGUYÊN TÁC: CÔNG PHÁP, ĐẤU KỸ, HỒN KỸ, VŨ KHÍ, DƯỢC ĐỈNH & KHÔI LỖI

> **Mã tài liệu**: `docs/story_canon/tu_dien_thuc_the/03_Tu_Dien_Cong_Phap_Dau_Ky_Va_Trang_Bi.md`  
> **Vai trò**: Tài liệu tham chiếu chuẩn **100% Nguyên Tác (Canon Lore Reference)** của tiểu thuyết *Đấu Phá Thương Khung* (Thiên Tàm Thổ Đậu) dành cho dự án **DauPhaMMO**, đồng bộ tuyệt đối với hệ thống **20 Arc Cốt Truyện Chuẩn** (`Quyển I – V`) và bản chuẩn **`1648` chương mạng Việt Nam / Wuxiaworld** *(tương ứng `~1623` chương Qidian gốc)*.  
> **Phạm vi**: (1) Hệ thống Phẩm Cấp, Công Pháp & Bí Pháp; (2) Toàn bộ Đấu Kỹ, Hồn Kỹ & Tuyệt Học Tự Sáng Tạo của Tiêu Viêm theo đúng trình tự thời gian; (3) Vũ Khí, Phòng Cụ, Phi Hành Đấu Dực, Nạp Giới, Thiên Đỉnh Bảng 13 Đỉnh & Hệ Thống Khôi Lỗi; (4) Thiết kế Điểm Chạm Trải Nghiệm MMORPG 2 Tầng (không code) và Bảng Đối Chiếu Soát Lỗi Canon toàn diện với dữ liệu cũ.

---

## Tổng Quan Kiến Trúc Thực Lực Đấu Khí Đại Lục

Trên Đấu Khí Đại Lục, thực lực của một cường giả không chỉ quyết định bởi **Cảnh Giới Đấu Khí** (`Đấu Chi Khí` → `Đấu Đế`) hay **Cảnh Giới Linh Hồn** (`Phàm` → `Linh` → `Thiên` → `Đế`), mà còn phụ thuộc sống còn vào **5 trụ cột ngoại vật và võ học**: **Công Pháp** (quyết định tốc độ tu luyện, dung lượng và độ tinh thuần Đấu Khí), **Đấu Kỹ & Hồn Kỹ** (quyết định khả năng chuyển hóa Đấu Khí / Linh Hồn thành uy lực thực chiến), **Vũ Khí & Phòng Cụ** (gia trì sát thương và bảo mệnh), **Dược Đỉnh** (trụ cột Đan Đạo), và **Khôi Lỗi** (trợ lực bất tử vượt cấp).

```mermaid
flowchart TB
    Root["HỆ SINH THÁI VÕ HỌC & TRANG BỊ\nĐẤU PHÁ THƯƠNG KHUNG (100% CANON)"]
    Root --> P1["I. CÔNG PHÁP & BÍ PHÁP\n(Nền Tảng Vận Chuyển Đấu Khí / Linh Hồn)"]
    Root --> P2["II. ĐẤU KỸ & HỒN KỸ\n(Thực Chiến, Thân Pháp, Âm Ba, Tự Sáng Tạo)"]
    Root --> P3["III. VŨ KHÍ, GIÁP & NẠP GIỚI\n(Trọng Binh, Nội Giáp, Cốt Dực, Kỳ Vật)"]
    Root --> P4["IV. DƯỢC ĐỈNH & KHÔI LỖI\n(Thiên Đỉnh Bảng 13 Đỉnh · Địa/Thiên Yêu Khôi · Bắc Vương)"]

    P1 --> P1A["Phần Quyết\n(Hoàng Đê → Đế Giai)"]
    P1 --> P1B["Thiên Hỏa Tam Huyền Biến\n(Tiêu Huyền · 3 Biến + Tộc Văn)"]
    P1 --> P1C["Thái Nhất Hồn Quyết &\nBí Pháp Luyện Đan/Độc Đan"]

    P2 --> P2A["Xích Pháp & Cận Chiến\n(Bát Cực Băng · Diễm Phân · Lục Hợp)"]
    P2 --> P2B["Thân Pháp & Phân Thân\n(Bạo Bộ · Tam Thiên Lôi Động/Huyễn Thân)"]
    P2 --> P2C["Thiên Giai & Hồn Kỹ\n(Đại Thiên Tạo Hóa · Hoàng Tuyền Tam Tuyệt · Hồn Thủ Ấn)"]
    P2 --> P2D["Tự Sáng Tạo Tối Thượng\n(Phật Nộ Hỏa Liên · Phật Nộ Luân Hồi · Hằng Cổ Xích)"]

    P3 --> P3A["Huyền Trọng Xích →\nDị Hỏa Hằng Cổ Xích"]
    P3 --> P3B["Hải Tâm Giáp &\nLong Hoàng Cổ Giáp"]
    P3 --> P3C["Tử Vân Dực →\nThiên Yêu Hoàng Cốt Dực"]

    P4 --> P4A["Thiên Đỉnh Bảng\n(#7 Thánh Diệu · #8 Hắc Ma · #11 Sơn Dung · #13 Vạn Thú)"]
    P4 --> P4B["Yêu Khôi Tiến Hóa\n(Địa Yêu → Thiên Yêu → 10 Kim Khôi → Bắc Vương)"]
```

---

# PHẦN I: HỆ THỐNG PHẨM CẤP, CÔNG PHÁP & BÍ PHÁP

## 1.1. Tầng 1 — Nguyên Tác: Thang Phân Cấp Công Pháp & Đấu Kỹ Chuẩn Canon

Toàn bộ **Công Pháp** (*Qi Methods — phương pháp tu luyện & chuyển hóa Đấu Khí*) và **Đấu Kỹ** (*Dou Techniques — chiêu thức thi triển chiến đấu*) trên Đấu Khí Đại Lục tuân theo thang chuẩn **Tứ Đại Giai × Tam Tiểu Cấp = 12 Bậc Cơ Bản**, cộng thêm **3 tầng đặc thù** vượt khung chuẩn:

| Cấp Bậc | Chữ Hán | Tiểu Cấp | Tầng Lớp Phổ Biến Trên Đại Lục | Đặc Trưng Nguyên Tác & Giá Trị Chiến Lược |
| :--- | :---: | :--- | :--- | :--- |
| **Hoàng Giai** | 黄阶 | Đê · Trung · Cao | Gia tộc nhỏ, lính đánh thuê, Đấu Giả – Đấu Sư *(Ô Thản Thành, Thanh Sơn Trấn)* | Dễ tìm, dễ tu luyện, công hiệu tích tụ Đấu Khí và sát thương ở mức nền tảng. |
| **Huyền Giai** | 玄阶 | Đê · Trung · Cao | Đại gia tộc Đế Quốc, tông môn khu vực *(Tiêu Gia có Huyền Trung; Vân Lam Tông, Gia Mã Hoàng Thất)* | Đủ trở thành bảo vật trấn tộc ở các đế quốc biên viễn; Huyền Cao đã có thể sinh ám kình hoặc phi hành. |
| **Địa Giai** | 地阶 | Đê · Trung · Cao | Siêu thế lực Hắc Giác Vực, Học Viện Già Nam, Tứ Phương Các – Tam Cốc Trung Châu | Cực kỳ khan hiếm; Địa Giai Cao Cấp đủ làm trấn tông chi bảo của đại tông môn Trung Châu *(như Phong Lôi Các, Phần Viêm Cốc)*. |
| **Chuẩn Thiên Giai** | 准天阶 | *(Ngưỡng chuyển tiếp)* | Trung gian giữa Địa Giai Cao Cấp và Thiên Giai Đê Cấp | Hiếm gặp; ví dụ *Phần Quyết* sau khi nuốt 4 Dị Hỏa, hoặc *Đế Ấn Quyết* khi dung hợp cả 5 ấn! |
| **Thiên Giai** | 天阶 | Đê · Trung · Cao | **Viễn Cổ Bát Tộc**, Tam Đại Ma Thú Gia Tộc, Đan Tháp, Di tích Đấu Thánh | Huy động trực tiếp **Thiên Địa Năng Lượng** và quy tắc Không Gian/Linh Hồn; một quyển Thiên Giai đủ gây chiến tranh diệt tông giữa các Đấu Tôn – Đấu Thánh! |
| **Đế Giai / Siêu Việt Thiên Giai** | 帝阶 | Chí Tôn | Duy nhất **Đấu Đế** *(Đà Xá Cổ Đế, Viêm Đế Tiêu Viêm, Hồn Thiên Đế)* | Can thiệp trực tiếp bản nguyên thiên địa và vạn hỏa/huyết tế; vượt hoàn toàn giới hạn Thiên Giai. |
| **Bí Pháp (Vô Phẩm Giai)** | 秘法 | Không phân giai | Truyền thừa cổ đại hoặc sáng tạo bởi cường giả đỉnh phong | Không đo bằng thang Hoàng–Thiên mà đo bằng cơ chế đặc dị: kích phát bạo tăng cảnh giới (*Thiên Hỏa Tam Huyền Biến*, *Tộc Văn*), khống chế thể chất (*Độc Đan Chi Pháp*), thăng phẩm đan dược (*Thăng Linh Thuật*). |
| **Linh Hồn Công Pháp & Hồn Kỹ** | 灵魂功法 / 魂技 | Tu luyện (Phàm–Đế) · Hồn Kỹ (Hoàng–Thiên) | Luyện Dược Sư cao giai, Đan Tháp, Dược Tộc, Hồn Tộc / Hồn Điện | Hiếm hơn cả Đấu Kỹ cùng cấp! Tách bạch rõ **Công Pháp Tu Hồn** (*Thái Nhất Hồn Quyết*) với **Hồn Kỹ Tấn Công** (*Hồn Thủ Ấn*, *Hoàng Tuyền Thiên Nộ*). |

> **Ghi chú Canon cực quan trọng**: Trên Đấu Khí Đại Lục, **Công Pháp luôn quý giá hơn Đấu Kỹ cùng phẩm cấp gấp nhiều lần** và gần như không thể đổi sau khi đã tu luyện thành hình (trừ phi phế bỏ tu vi hoặc dùng công pháp dị biến). Duy nhất **Phần Quyết** phá vỡ hoàn toàn định luật này bằng cơ chế **Tiến Hóa Vô Hạn**.

---

## 1.2. Tầng 1 — Nguyên Tác: Thần Công Cốt Lõi — Phần Quyết (焚诀)

* **Phẩm cấp**: **Hoàng Giai Đê Cấp → Tiến Hóa Vô Hạn → Siêu Việt Thiên Giai / Đế Giai (Đế Cấp)**.
* **Nguồn gốc chuẩn nguyên tác**: Do **Đà Xá Cổ Đế** *(vốn là một đóa Dị Hỏa vô danh mang linh trí, nhờ tu luyện công pháp thôn phệ đủ 21 ngọn Dị Hỏa còn lại mà ngưng thành #1 Đế Viêm và chứng đạo Đấu Đế)* lưu lại trong di tích cổ. Ngàn năm sau, **Dược Trần (Dược Lão)** vô tình đoạt được tàn quyển vô danh tại một cổ động/không gian quang ảnh viễn cổ, đặt tên là **Phần Quyết** rồi trao cho Tiêu Viêm ở **Chương 66 (Arc 01)**.
* **Cơ chế nguyên tác**:
  1. Cho phép thân thể phàm nhân dung nạp đồng thời **nhiều ngọn Dị Hỏa xung khắc** vào cùng một hệ kinh mạch và Đấu Khí Toàn mà không nổ tung.
  2. Mỗi khi thôn phệ thành công một ngọn lửa mạnh hơn (giai đoạn Hoàng Giai chấp nhận Thú Hỏa cao cấp; từ Huyền Giai trở lên bắt buộc phải là **Dị Hỏa** trên Dị Hỏa Bảng), *Phần Quyết* tự động **thăng giai**, gia tăng mạnh mẽ dung lượng Đấu Khí, tốc độ hấp thu thiên địa năng lượng và uy lực hỏa diễm dung hợp.
  3. **Rủi ro sinh tử**: *"Cửu tử nhất sinh"* — mỗi lần nuốt Dị Hỏa đều đòi hỏi chuẩn bị bảo vật hộ thân cực khắt khe (như *Băng Linh Hàn Tuyền + Huyết Liên Đan + Nạp Linh* ở Arc 03, *Địa Linh Đan + Âm Dương Huyền Long Đan* ở Arc 08, *Long Ấn* ở Arc 12, *Song tu Kim Đế Phần Thiên Viêm* ở Arc 16).
  4. **Biến thể tàn khuyết của Hàn Phong**: Nghiệt đồ **Hàn Phong** đánh cắp nửa bản *Phần Quyết* tàn khuyết từ Dược Trần, nhưng bản khuyết không thể dung hợp nhiều Dị Hỏa an toàn mà biến chất thành tà pháp đòi hỏi phương thức cực đoan — cuối cùng tàn quyển này rơi lại vào tay Tiêu Viêm ở Arc 08 (Ch. ~660).

### Sơ Đồ & Bảng Lộ Trình Tiến Hóa 9 Mốc Của Phần Quyết (100% Canon)

```mermaid
flowchart LR
    M0["1. Khởi Điểm\nHoàng Giai Đê Cấp\n(Ch.66 · Arc 01)"] -->|"Nuốt Tử Hỏa\n(Thú Hỏa Cấp 6)"| M1["2. Hoàng Giai Trung Cấp\n(Ch.157 · Arc 02)"]
    M1 -->|"Nuốt #19\nThanh Liên Địa Tâm Hỏa"| M2["3. Huyền Giai Trung Cấp\n(Ch.217–220 · Arc 03)"]
    M2 -->|"Nuốt #14\nVẫn Lạc Tâm Viêm"| M3["4. Địa Giai Đê Cấp\n(Lưu Ly Liên Tâm Hỏa)\n(Ch.630s · Arc 08)"]
    M3 -->|"Nuốt #9\nTam Thiên Diễm Viêm Hỏa"| M4["5. Địa Giai Cao Cấp\n(Tam Thiên Liên Tâm Hỏa)\n(Ch.1205 · Arc 12)"]
    M4 -->|"Nuốt #11\nCốt Linh Lãnh Hỏa"| M5["6. Chuẩn Thiên Giai\n(Tứ Hỏa Dung Hợp)\n(Ch.1301 · Arc 14)"]
    M5 -->|"Nuốt #15\nHải Tâm Diễm"| M6["7. Thiên Giai Đê Cấp\n(Ngũ Hỏa Dung Hợp)\n(Ch.1487 · Arc 16)"]
    M6 -->|"Nuốt #3\nTịnh Liên Yêu Hỏa"| M7["8. Thiên Giai Cao Cấp\n(Lục Hỏa + Tiểu Y)\n(Ch.1524 · Arc 16)"]
    M7 -->|"Đế Viêm Bản Nguyên\n22 Dị Hỏa = #1 Đế Viêm"| M8["9. ĐẾ GIAI CHÍ TÔN\n(Viêm Đế Chứng Đạo)\n(Ch.1640–1645 · Arc 19)"]
```

| Mốc | Cấp Độ Phần Quyết | Hỏa Chủng Thôn Phệ | Hạng Dị Hỏa | Arc & Khoảng Chương | Cảnh Giới Tiêu Viêm Sau Tiến Hóa | Hiệu Ứng & Biến Đổi Kèm Theo |
| :-: | :--- | :--- | :---: | :---: | :--- | :--- |
| **1** | **Hoàng Giai Đê Cấp** | *(Chưa nuốt lửa)* | — | Arc 01 · Ch. `66` | Nhất Tinh Đấu Giả | Đấu Khí Toàn cực nhỏ, yếu hơn công pháp phổ thông Tiêu Gia. |
| **2** | **Hoàng Giai Trung Cấp** | **Tử Hỏa** *(Tử Tinh Nguyên — Tử Tinh Dực Sư Vương)* | Thú Hỏa Cấp 6 | Arc 02 · Ch. `157–158` | Nhất Tinh Đấu Sư | Đấu Khí mang hỏa tính tím đậm; mở nền tảng luyện đan Nhị Phẩm. *(Đính chính: chỉ lên Hoàng Trung, không lên Hoàng Đỉnh!)* |
| **3** | **Huyền Giai Trung Cấp** | **Thanh Liên Địa Tâm Hỏa** | `#19` | Arc 03 · Ch. `217–220` | Tứ Tinh Đấu Sư | Bùng nổ hỏa lực xanh ngọc; đủ sức vượt cấp trảm Đại Đấu Sư La Bố & kích phát sơ hình Hỏa Liên. |
| **4** | **Địa Giai Đê Cấp** *(tiệm cận Trung)* | **Vẫn Lạc Tâm Viêm** | `#14` | Arc 08 · Ch. `628–636` | Nhất → Nhị Tinh Đấu Vương | Dung hợp `#19 + #14` thành **Lưu Ly Liên Tâm Hỏa** (xanh-tím trong suốt); mở nội tại *"Máy Gian Lận Tu Luyện"* tôi luyện Đấu Khí 24/7. |
| **5** | **Địa Giai Cao Cấp** | **Tam Thiên Diễm Viêm Hỏa** | `#09` | Arc 12 · Ch. `1200–1208` | Cửu Tinh Đấu Tông Đỉnh Phong | Dung hợp 3 Dị Hỏa thành **Tam Thiên Liên Tâm Hỏa** (tím đen ánh sao); luyện thành **Tam Thiên Tinh Thần Thể (Bất Tử Chi Thân)** hồi thương cực tốc nhờ tinh quang. |
| **6** | **Chuẩn Thiên Giai** | **Cốt Linh Lãnh Hỏa** *(Dược Trần truyền trọn bản nguyên)* | `#11` | Cuối Arc 13 / Đầu Arc 14 · Ch. `1300–1301` | Tứ Tinh Đấu Tôn Đỉnh Phong | Dung hợp 4 Dị Hỏa chân chính (hội tụ cực hàn lẫn cực nhiệt); nâng chất lượng Đấu Khí ngang thiên kiêu Cổ Tộc. |
| **7** | **Thiên Giai Đê Cấp** | **Hải Tâm Diễm** *(đoạt lại từ Mộ Cốt Lão Nhân tại Nhân Điện)* | `#15` | Arc 16 · Ch. `1487–1488` | Tam Tinh Đấu Thánh Sơ Kỳ | Dung hợp 5 Dị Hỏa; chính thức sánh ngang công pháp cốt lõi của Viễn Cổ Bát Tộc. |
| **8** | **Thiên Giai Cao Cấp** *(tiệm cận Đế Giai)* | **Tịnh Liên Yêu Hỏa** *(2 năm song tu cùng Cổ Huân Nhi)* | `#03` | Arc 16 · Ch. `1521–1524` | Ngũ Tinh Đấu Thánh Sơ Kỳ | Dung hợp 6 Dị Hỏa; sinh ra **Khí Linh Tiểu Y** mang chiến lực Đấu Thánh & khả năng điều động *Tịnh Liên Yêu Trận*. |
| **9** | **Đế Giai (Siêu Việt Thiên Giai)** | **Đế Viêm Bản Nguyên + Vạn Hỏa Triều Tông 22 Dị Hỏa** | `#01` *(hợp thể #2–#23)* | Arc 19 · Ch. `1640–1645` | **ĐẤU ĐẾ — VIÊM ĐẾ** | Toàn bộ 22 Dị Hỏa quy vị; mở khóa quyền năng hiệu triệu Vạn Hỏa, ngưng *Dị Hỏa Hằng Cổ Xích* & khơi thông Bản Nguyên Đế Khí đại lục! |

---

## 1.3. Tầng 1 — Nguyên Tác: Thiên Hỏa Tam Huyền Biến (天火三玄变)

* **Phẩm cấp**: **Viễn Cổ Bí Pháp (Vô Phẩm Giai)** — hiệu quả tăng phúc thực chiến mạnh bậc nhất toàn đại lục, ngang ngửa và thậm chí vượt xa nhiều bí thuật Thiên Giai.
* **Nguồn gốc chuẩn nguyên tác**: Được sáng tạo bởi **Tiên Tổ Tiêu Huyền** của Viễn Cổ Tiêu Tộc *(đệ nhất thiên tài Cửu Tinh Đấu Thánh Đỉnh Phong ngàn năm trước)*. Sau khi Tiêu Tộc suy vong, bí pháp lưu lạc và 3 tầng đầu trở thành **Trấn Cốc Chi Bảo của Phần Viêm Cốc** tại Trung Châu *(được cốc chủ Đường Chấn cực kỳ trân quý)*.
* **Nguyên lý vận hành**: Kích nổ đồng thời từ **1 đến 3 loại hỏa diễm** trong cơ thể (Thú Hỏa, Hóa Sinh Hỏa, hoặc Dị Hỏa — lửa càng cao cấp, biên độ bộc phát càng kinh khủng), cưỡng ép Đấu Khí sôi trào đẩy thực lực nhảy vọt trong thời gian ngắn. Điểm ưu việt hơn hẳn các bí pháp cấm kỵ khác là **hậu di chứng suy yếu rất thấp** (chỉ kiệt lực tạm thời, không tổn hại căn cơ hay thọ nguyên!).
* **Cấu trúc 3 Biến + Biến Thể Tộc Văn (Tầng 4 ẩn)**:
  1. **Đệ Nhất Biến — Thanh Liên Biến (第一变)**: Dược Lão chỉ nhớ được tầng đầu và truyền cho Tiêu Viêm sau Nhị Thượng Vân Lam Sơn (**Arc 05, Ch. 367**). Chỉ cần 1 loại lửa (ban đầu dùng Thanh Liên Địa Tâm Hỏa), giúp nhảy vọt `~1–2 Tinh` trong cùng đại cảnh giới (ví dụ Đại Đấu Sư bộc phát chém Phạm Lăng ở Arc 06!).
  2. **Đệ Nhị Biến (第二变)**: Lĩnh ngộ tại **Phần Viêm Cốc** (**Arc 11, Ch. 1055–1062**) sau khi giúp Đường Chấn hợp luyện *Hỏa Bồ Đan* cứu Đường Hỏa Nhi và dùng Tam Sắc Hỏa Liên thắng Tam Trưởng Lão Ngô Thần (Bát Tinh Đấu Tông). Kích phát 2 loại hỏa diễm liên tiếp, đẩy thực lực nhảy vọt từ `2–3 Tinh` trở lên.
  3. **Đệ Tam Biến (第三变)**: Cực hạn bản lưu truyền tại Phần Viêm Cốc (cùng nhận ở **Arc 11, Ch. 1062**). Đốt cháy cùng lúc **3 loại Dị Hỏa** (lần đầu thực chiến oanh liệt tại Đại Chiến Diệp Thành chống Nhị Tinh Đấu Tôn Thanh Hải, **Ch. 1100–1104**!), giúp Tiêu Viêm từ Đấu Tông sơ/trung giai vọt thẳng tiệm cận Đấu Tôn, hoặc ở Đấu Tôn/Đấu Thánh nhảy vượt `1–2 Tinh` đầy uy áp!
  4. **Cộng Hưởng Tầng 4 — Tộc Văn Đấu Đế Tiêu Tộc**: Tại Tầng 3 Thiên Mộ (**Arc 14, Ch. 1364**), Tiêu Huyền tiết lộ bản gốc của ông vốn thiết kế *Thiên Hỏa Tam Huyền Biến* để kết hợp cùng **Tộc Văn Tiêu Tộc**. Sau khi Hoán Huyết Tam Tộc, Tiêu Viêm có thể kích hoạt **cộng dồn Tộc Văn Tiêu Tộc + Thiên Hỏa Tam Huyền Biến Đệ Tam Biến** — tạo ra cú nhảy lực chiến vượt cấp kinh thiên (ví dụ Ngũ Tinh Đấu Tôn đối kháng Bát Tinh Đỉnh Phong Cổ Yêu, hay Nhất Tinh Đấu Thánh đánh chết Thiên Minh Lão Yêu!).

---

## 1.4. Tầng 1 — Nguyên Tác: Đính Chính Song Tên "Lộng Viêm / Lộng Diễm Quyết" & Phá Giải Truyền Thuyết "Kim Đế Phần Thiên Quyết"

Trong cộng đồng đọc truyện và các tài liệu game cũ thường xảy ra **hai sự nhầm lẫn kinh điển** cần đính chính tuyệt đối tại Từ Điển Canon này:

1. **Phân Biệt Rạch Ròi *Lộng Diễm Quyết* (`弄焰诀`) Với Quyển Công Pháp Tại Đấu Khí Các Ô Thản Thành**:
   * **Chân·Lộng Diễm Quyết (`弄焰诀` / `真·弄焰诀`) — Chuẩn Canon Địa Giai Trung Cấp**:
     * **Xuất xứ**: Tuyệt kỹ khống hỏa & luyện hỏa trấn phái của **Ma Viêm Cốc** (Hắc Giác Vực), do **Địa Ma Lão Quỷ** (Thất Tinh Đấu Tông) cải tiến thành bản *Chân·Lộng Diễm Quyết*; Tiêu Viêm thu được trong **Arc 09 (Ch. 844 — Dĩ Vật Hoán Vật & chiến lợi phẩm diệt Ma Viêm Cốc)**.
     * **Công dụng**: Cho phép nhanh chóng làm chủ mọi loại hỏa diễm và đặc biệt là **dung hợp 3 loại Thú Hỏa trở lên** tôi luyện thành một loại hỏa diễm nhân tạo có uy lực tiệm cận Dị Hỏa mang tên **Hóa Sinh Hỏa (化生火)**! Bản gốc Ma Viêm Cốc yêu cầu nhiều người hợp thi triển và tiêu hao sinh khí vĩnh viễn; bản *Chân·Lộng Diễm Quyết* cắt giảm hậu di chứng, cho phép một người tự ngưng kết Hóa Sinh Hỏa — chính nhờ Hóa Sinh Hỏa, Tiêu Viêm mới tạo ra được **Tứ Sắc Hủy Diệt Hỏa Liên** (3 Dị Hỏa + 1 Hóa Sinh Hỏa) đập nát phân điện Vong Hồn Sơn Mạch (Arc 13) trước khi luyện hóa Cốt Linh Lãnh Hỏa!
   * **Quyển Công Pháp Hỏa Hệ Tại Đấu Khí Các Tiêu Gia (Arc 01, Ch. 48–50)**:
     * Trong nguyên tác, khi vào hành lang Hỏa Đạo Đấu Khí Các Tiêu Gia, Tiêu Viêm từ chối quyển công pháp Hỏa hệ **Huyền Giai Cao Cấp** mà Huân Nhi định lén tặng, chỉ chọn bừa một quyển công pháp Hỏa hệ **Hoàng Giai Trung Cấp** mang ra ngoài làm bình phong che mắt trưởng lão (để giấu *Phần Quyết*). Một số bản dịch Việt cũ và *Arc 01* gọi quyển bình phong này là **"Lộng Viêm Quyết (Hoàng Giai Trung Cấp)"** — cần phân biệt tuyệt đối: quyển vỏ bọc Hoàng Trung ở Arc 01 **không hề có năng lực tạo Hóa Sinh Hỏa** và không phải **Chân·Lộng Diễm Quyết (Địa Giai Trung Cấp)** của Ma Viêm Cốc ở Arc 09!
2. **Đính Chính Về *"Kim Đế Phần Thiên Quyết"* (Và *"Kim Đế Phần Thiên Trảm"*)**:
   * **Xác minh 100% nguyên tác Qidian**: Trong chính văn *Đấu Phá Thương Khung* **KHÔNG hề tồn tại** công pháp nào tên *Kim Đế Phần Thiên Quyết*, cũng **không tồn tại** đấu kỹ nào tên *Kim Đế Phần Thiên Trảm*!
   * Đây là sự pha trộn đồng nhân/game hóa từ tên ngọn Dị Hỏa truyền thừa của Cổ Tộc: **#4 Kim Đế Phần Thiên Viêm (金帝焚天炎)** do **Cổ Huân Nhi** nắm giữ. Trong chính văn, Cổ Tộc sở hữu công pháp Thiên Giai trấn tộc (không nêu đích danh là *Kim Đế Phần Thiên Quyết*), cùng các tuyệt học có tên chính thức là **Đế Ấn Quyết** (Địa Giai Cao Cấp, 5 ấn hợp nhất tiệm cận Thiên Giai) và **Đại Tịch Diệt Chỉ** (Thiên Giai Đấu Kỹ do Cổ Yêu thi triển).

---

## 1.5. Tầng 1 — Nguyên Tác: Bảng Công Pháp, Hồn Quyết & Bí Pháp Tiêu Biểu Khác Trên Đại Lục

| Tên Công Pháp / Bí Pháp | Chữ Hán | Phẩm Cấp Chuẩn | Chủ Sở Hữu / Thế Lực | Mốc Xuất Hiện | Mô Tả Nguyên Tác & Vai Trò Cốt Lõi |
| :--- | :---: | :--- | :--- | :---: | :--- |
| **Thái Nhất Hồn Quyết** | 太一魂诀 | **Linh Hồn Công Pháp Thượng Cổ** *(Ngưỡng Linh → Thiên Cảnh)* | Đan Tháp *(thưởng Quán Quân Đan Hội)* / Dược Trần chỉ điểm → **Tiêu Viêm** | Arc 12–14 · Ch. `1292` *(Qidian)* / `1315` *(VN)* | Công pháp **tu luyện và củng cố Linh Hồn** hoàn chỉnh bậc nhất *(thay thế khẩu quyết tàn khuyết cũ của Dược Lão)*; giúp Tiêu Viêm ổn định Linh Cảnh Đại Viên Mãn và tạo tiền đề đột phá Thiên Cảnh tại Thiên Mộ! |
| **Nộ Sư Cuồng Cương** *(Cuồng Sư Nộ Cương)* | 怒狮狂罡 | **Huyền Giai Trung Cấp** *(Hệ Phong)* | **Tiêu Chiến** *(Trấn tộc công pháp Tiêu Gia)* | Arc 01 · Ch. `5` | Công pháp cao cấp nhất trong kho Đấu Khí Các Ô Thản Thành, chỉ Tộc trưởng Tiêu Gia được tu luyện; tạo sư tử phong cương cực cương mãnh. |
| **Thất Huyễn Độc Kinh** | 七彩毒经 *(Thất Thải Độc Kinh)* | **Độc Công Cổ Đại** | Khô cốt Độc Sư → **Tiểu Y Tiên** | Arc 02 · Ch. `117–120` | Tìm thấy trong Thạch Hộp #1 tại Huyền Nhai Sơn Động Ma Thú Sơn Mạch; kích hoạt năng lực dùng độc của *Ách Nan Độc Thể*, đưa Tiểu Y Tiên thành Thiên Độc Nữ ở Xuất Vân Đế Quốc! |
| **Độc Đan Chi Pháp** | 毒丹之法 | **Viễn Cổ Bí Pháp (Vô Phẩm)** | **Thiên Hỏa Tôn Giả** → **Tiểu Y Tiên** | Arc 11 · Ch. `1070–1085` | Cần dùng 3 loại Dị Hỏa (hoặc hỏa lực cực cao) + Bồ Đề Hóa Thể Tiên / Dương Hỏa Cổ Đàn nén toàn bộ độc khí *Ách Nan Độc Thể* kết thành **Bổn Mệnh Độc Đan**, chấm dứt nguy cơ bạo phát hủy diệt và đưa Tiểu Y Tiên lên Nhị Tinh Đấu Tôn! |
| **Thăng Linh Thuật** | 升灵术 | **Bí Pháp Đan Đạo Thượng Cổ** | **Dược Trần** → **Tiêu Viêm** | Arc 12 · Ch. `1186–1192` | Tuyệt kỹ áp đáy hòm của Dược Tôn Giả: nén linh lực và linh hồn cưỡng ép nâng phẩm chất đan dược ngay trong lò, giúp Tiêu Viêm kích phát **Ngũ Sắc Đan Lôi** đánh bại Mộ Cốt Lão Nhân đoạt Quán Quân Đan Hội Trung Châu! |
| **Phệ Huyết Công** | 噬血功 | **Tà Công Huyết Đạo (Cấp Cao Hồn Điện)** | **Tứ Thiên Tôn Huyết Hà** *(Hồn Điện)* | Arc 15 · Ch. `1382–1384` | Tà công hấp thụ huyết khí đối thủ tăng thực lực; bị Tiêu Viêm dùng uy lực Dị Hỏa khắc chế tuyệt đối tại trận cứu Viêm Minh (Huyền Hoàng Yếu Tắc). |
| **Hóa Đan Thần Quyết** | 化丹神诀 | **Cấm Thuật Chuẩn Đế** | **Đế Phẩm Sồ Đan** *(Lão giả tóc bạc Bán Đế)* | Arc 18 · Ch. `1631–1632` | Cưỡng ép luyện hóa cường giả Đấu Thánh xung quanh thành đan dược bổ sung năng lượng cho bản thể Đế Phẩm Sồ Đan. |

---

## 1.6. Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`) Cho Công Pháp & Bí Pháp

Để giữ nguyên sự tôn nghiêm của nguyên tác trong một thế giới MMORPG hàng ngàn người chơi, `DauPhaMMO` tách biệt rõ **Hai Tầng Trải Nghiệm**:

* **Tuyến Ký Ức Viêm Đế (`Memory Campaign — Instanced Story`)**:
  * Người chơi trực tiếp trải nghiệm các mốc sinh tử mang tính biểu tượng của **Phần Quyết**: *Hậu Sơn Bái Sư chọn Phần Quyết*, *Hấp thu Tử Hỏa trong Tiểu Sơn Cốc*, *3 Bảo Vật Thôn Phệ Thanh Liên Địa Tâm Hỏa*, *2 Năm Đáy Tháp Luyện Vẫn Lạc Tâm Viêm*, *Long Ấn Hàng Phục Tam Thiên Diễm Viêm Hỏa*, và *22 Tầng Hỏa Luyện Cổ Đế Tượng*.
  * Mọi mốc tiến hóa Phần Quyết trong tuyến Ký Ức phải bám chặt **9 bậc tiến hóa chuẩn Canon** ở Bảng 1.2 (tuyệt đối không nhảy cóc).
* **Thế Giới Mở MMORPG (`Open World Progression — Safe / Contest / Free PK`)**:
  * **Nguyên tắc Chống "Nhân Bản Phần Quyết"**: Trong thế giới mở, không phải mọi người chơi đều mặc định cầm *Phần Quyết*. Người chơi xuất phát tại **Đấu Khí Các Gia Tộc / Tông Môn (Safe Hub)** chọn **Công Pháp Thuộc Tính Chủ Tu** (*Hỏa · Mộc · Thủy/Băng · Phong · Lôi · Thổ · Độc*) từ Hoàng Giai → thăng cấp/chuyển tu bằng **Tẩy Tủy Đan / Cơ Duyên Bí Cảnh** lên Huyền → Địa → Thiên Giai.
  * **Nhánh Cơ Duyên Tiến Hóa (Tương Ứng Tinh Thần Phần Quyết & Chân·Lộng Diễm Quyết)**: Người chơi hệ Hỏa có thể truy tìm mảnh bí mật **Chân·Lộng Diễm Quyết** tại *Bí Cảnh Ma Viêm Cốc (Free PK)* để dung hợp 3 Thú Hỏa tạo **Hóa Sinh Hỏa**, hoặc nhận nhánh truyền thừa **Phần Quyết Tàn Ảo** trong sự kiện mùa giải để mở tối đa 2–3 khe Hỏa Chủng.
  * **Hoạt Động Tông Môn — Bí Pháp Trấn Phái**: Người chơi cày danh vọng phe **Phần Viêm Cốc** (giúp luyện *Hỏa Bồ Đan*, vượt thử thách Ngô Thần) được mở khóa học **Thiên Hỏa Tam Huyền Biến (1 → 3 Biến)**; gia nhập **Đan Tháp** mở khóa **Thái Nhất Hồn Quyết** (tăng tốc độ luyện *Linh Hồn Cảnh*) và **Thăng Linh Thuật** (mini-game nâng phẩm đan trong đấu trường Đan Hội liên server)!

---

# PHẦN II: TỪ ĐIỂN ĐẤU KỸ & HỒN KỸ TIÊU VIÊM (THEO TRÌNH TỰ NGUYÊN TÁC)

## 2.1. Bảng Chỉ Mục Nhanh 24 Tuyệt Kỹ Tiêu Viêm Đã Học & Sáng Tạo (Chương 1 – 1648)

| STT | Tên Đấu Kỹ / Hồn Kỹ | Chữ Hán | Loại Hình | Phẩm Cấp Chuẩn Canon | Arc & Chương Học | Nguồn Gốc Chính Xác |
| :-: | :--- | :---: | :--- | :--- | :---: | :--- |
| **01** | **Toái Thạch Chưởng** | 碎石掌 | Cận chiến | **Hoàng Giai Đê Cấp** | Arc 01 · Ch. `16 / 33` | Tàng thư phổ thông Tiêu Gia *(hạ Tiêu Khắc)* |
| **02** | **Hấp Chưởng** | 吸掌 | Cận chiến / Khống chế | **Huyền Giai Đê Cấp** | Arc 01 · Ch. `13–14` | Mảnh **Hắc Thiết Phiến** mua ở sạp cũ Phường Thị Tiêu Gia |
| **03** | **Xuy Hỏa Chưởng** | 吹火掌 | Đẩy lùi / Khống hỏa | **Huyền Giai Đê Cấp** | Arc 01 · Ch. `15–20` | **Dược Lão** truyền trực tiếp *(phối hợp Hấp Chưởng)* |
| **04** | **Bát Cực Băng** | 八极崩 | Cận chiến Ám Kình | **Huyền Giai Cao Cấp** *(8 ám kình ≈ Địa Đê)* | Arc 01 · Ch. `67–72` | **Dược Lão** truyền & rèn bằng thước gỗ trên Hậu Sơn |
| **05** | **Ưng Chi Dực (Tử Vân Dực)** | 鹰之翼 / 紫云翼 | Phi Hành Đấu Kỹ | **Huyền Giai Cao Cấp** | Arc 02 · Ch. `117–119` | Thạch Hộp #2 — **Huyền Nhai Sơn Động** Ma Thú Sơn Mạch |
| **06** | **Diễm Phân Phệ Lãng Xích** | 焰分噬浪尺 | Trọng Xích Công Kích | **Địa Giai Đê Cấp** | Arc 02 · Ch. `122` | **Dược Lão** truyền tại Ma Thú Sơn Mạch *(khổ tu thác nước)* |
| **07** | **Bạo Bộ** | 爆步 | Thân Pháp Bùng Nổ | **Huyền Giai Trung Cấp** | Arc 02 · Ch. `141–142` | **Vân Chi (Vân Vận)** tặng làm kỷ vật chia tay |
| **08** | **Phật Nộ Hỏa Liên** *(Tự Sáng Tạo)* | 佛怒火莲 | Dung Hợp Dị Hỏa | **Tiến Hóa: Huyền → Thiên → Đế Giai** | Arc 03–04 · Ch. `240s / 261` | **Tiêu Viêm tự sáng tạo** *(lần đầu thực chiến Song Dị Hỏa tại Mặc Gia)* |
| **09** | **Lạc Độc Ấn** *(Tạm Thời)* | 烙毒印 | Độc Ấn Ứng Dụng | *(Kỹ xảo nén dư độc)* | Arc 04 · Ch. `270s–324` | Chiết xuất **Lạc Độc** từ Nguyên Soái Nạp Lan Kiệt |
| **10** | **Tam Thiên Lôi Động** | 三千雷动 | Thân Pháp Lôi Tốc | **Địa Giai Đê Cấp** *(3 cảnh giới)* | Arc 06 · Ch. `396–403` | Phản sát **Phạm Lăng** đoạt sau Đấu Giá Bát Phiến Môn *(gốc Phong Lôi Các)* |
| **11** | **Sư Hổ Toái Kim Ngâm** | 狮虎碎金吟 | Âm Ba Đấu Kỹ | **Huyền Giai Cao Cấp** | Arc 06 · Ch. `426–430` | **Tàng Thư Các Ngoại Viện Già Nam** *(Huân Nhi phá màng sáng tặng)* |
| **12** | **Đế Ấn Quyết (Ngũ Ấn)** | 帝印诀 | Ấn Pháp Công Kích | **Địa Giai Cao Cấp** *(5 ấn hợp nhất ≈ Thiên Giai)* | Arc 07–08 (`2 ấn`) & Arc 11 (`3 ấn cuối`) | Trấn tộc bí kỹ Cổ Tộc — **Cổ Huân Nhi** tặng |
| **13** | **Lục Hợp Du Thân Xích** | 六合游身尺 | Trọng Xích Công – Thủ | **Địa Giai Trung Cấp** *(3 tầng)* | Arc 09 · Ch. `838–847` | Đấu giá **Hắc Hoàng Tông (Hắc Hoàng Thành)** *(gốc Lục Hợp Tôn Giả)* |
| **14** | **Chân·Lộng Diễm Quyết** | 真·弄焰诀 | Khống & Dung Hỏa | **Địa Giai Trung Cấp** | Arc 09 · Ch. `844+` | Chiến lợi phẩm **Ma Viêm Cốc / Địa Ma Lão Quỷ** *(tạo Hóa Sinh Hỏa)* |
| **15** | **Ngũ Luân Ly Hỏa Pháp** | 五轮离火法 | Khống Hỏa Ngũ Thú | **Địa Giai Cao Cấp** *(4 Dị Hỏa ≈ Thiên Giai)* | Arc 09 · Ch. `900–902` | **Thiên Hỏa Tôn Giả (Diệu Lão)** truyền dưới đáy Thế Giới Dung Nham |
| **16** | **Tam Thiên Lôi Huyễn Thân** | 三千雷幻身 | Phân Thân Lôi Đình | **Địa Giai Cao Cấp** *(thực dụng ≈ Thiên Giai)* | Arc 10 · Ch. `966–982` | Tàn quyển từ **Thẩm Vân** + Linh Hồn Tàn Ấn phân thân **Phí Thiên** |
| **17** | **Thiên Yêu Hoàng Cốt Dực** | 天妖凰骨翼 | Phi Hành Cốt Dực | **Cấp Đấu Tôn / Đấu Thánh** *(Vô Phẩm)* | Arc 09 (`Ch.845`) → Lột xác Arc 10 (`Ch.1034`) | Xác khô Thiên Yêu Hoàng (Hắc Hoàng Thành) + **Cổ Hoàng Tinh Huyết** |
| **18** | **Hồn Thủ Ấn (Hồn Ấn)** | 魂手印 / 魂印 | **Hồn Kỹ Tấn Công** | **Huyền Giai Cao Cấp Hồn Kỹ** *(3 ấn)* | Arc 12 · Ch. `1138–1160` | Học lỏm ấn 1 từ **Tào Dĩnh** + **Huyền Không Tử** tặng trọn quyển |
| **19** | **Đại Thiên Tạo Hóa Chưởng** | 大天造化掌 | Hủy Diệt Không Gian | **Thiên Giai Đê Cấp** | Arc 13 · Ch. `1265–1273` | Khắc trên **3 chiếc xương sườn Tạo Hóa Thánh Giả** *(Viễn Cổ Di Tích)* |
| **20** | **Kim Cương Lưu Ly Thân** | 金刚琉璃身 | Luyện Thể Phòng Ngự | **Thiên Giai Đê Cấp** *(Luyện Thể)* | Arc 15 · Ch. `1398–1403` | Đoạt từ **Tam Quỷ Hạt Ma** tại Không Gian Giao Dịch Hội *(gốc Lưu Ly Thánh Giả)* |
| **21** | **Phật Nộ Luân Hồi** *(Tự Sáng Tạo)* | 佛怒轮回 | Nghịch Chuyển Dị Hỏa | **Thiên Giai Trung Cấp → Cao Cấp+** | Arc 15 · Ch. `1439` | **Tiêu Viêm tự sáng tạo** khi đột phá Nhất Tinh Đấu Thánh *(diệt Thiên Minh Lão Yêu)* |
| **22** | **Hoàng Tuyền Tam Tuyệt** *(Chỉ · Chưởng · Thiên Nộ)* | 黄泉三绝 | Toàn Diện + **Hồn Kỹ** | **Thiên Đê** *(Chỉ)* · **Thiên Trung** *(Chưởng)* · **Thiên Cao** *(Thiên Nộ)* | Arc 16 · Ch. `1465–1471` | **Hoàng Tuyền Thạch Bia** (Cửu U Địa Minh Mãng) — truyền thừa Hoàng Tuyền Yêu Thánh |
| **23** | **Mộng Yểm Thiên Vụ & Tịnh Liên Yêu Trận** | 梦魇天雾 / 净莲妖阵 | Ảo Cảnh + Thánh Trận | **Thiên Giai Cao Cấp Đỉnh Phong** | Arc 16 · Ch. `1515–1518` | Tàn niệm **Tịnh Liên Yêu Thánh** truyền thừa trong Yêu Hỏa Không Gian |
| **24** | **Dị Hỏa Hằng Cổ Xích** *(Tự Sáng Tạo / Đế Kỹ)* | 异火恒古尺 | Thần Binh & Đế Kỹ | **Đế Giai Chí Tôn** *(22 Dị Hỏa)* | Arc 19 · Ch. `1645–1647` | **Viêm Đế** triệu hồi 22 Dị Hỏa (#1 Đế Viêm) ngưng tụ chém vỡ *Trảm Đế Quỷ Huyết Nhẫn* |

---

## 2.2. Tầng 1 — Nguyên Tác: Chi Tiết Nhóm I — Giai Đoạn Gia Mã Đế Quốc (Arc 01 – 05)

### 01. Toái Thạch Chưởng (碎石掌)
* **Phẩm cấp & Phân loại**: **Hoàng Giai Đê Cấp** — Cận chiến chưởng pháp phổ thông.
* **Nguồn gốc & Mốc chương**: Sách võ phổ thông trong Tiêu Gia (**Ch. 16** Tiêu Viêm xem phương pháp tu luyện; **Ch. 33 — *Chứng Thực*** thực chiến đánh bại Tiêu Khắc dùng *Phách Sơn Chưởng* Hoàng Giai Trung Cấp!).
* **Đặc tính & Đối chiếu Canon**: Dù chỉ là chưởng pháp cấp thấp nhất dùng để đánh lừa ánh nhìn tộc nhân, với nền tảng Đấu Chi Khí tinh thuần sau 3 năm rèn luyện và nhãn lực tinh chuẩn, Tiêu Viêm vẫn dùng chiêu Hoàng Đê đánh gục đối thủ dùng chiêu Hoàng Trung. *(Lưu ý đồng bộ đội ngũ: **Toái Thạch Chưởng** có thật trong bản Qidian gốc ở Ch. 16 & 33 với phẩm cấp **Hoàng Giai Đê Cấp** — cần đính chính lại cả `skills.json` nâng nhầm thành Hoàng Trung do Dược Lão dạy, `Kho_Cong_Phap` nâng thành Hoàng Cao, lẫn ghi chú loại bỏ quá tay ở bản soát lỗi sơ bộ Arc 01!)*.

### 02 & 03. Hấp Chưởng (吸掌) & Xuy Hỏa Chưởng (吹火掌)
* **Phẩm cấp & Phân loại**: Cùng đạt **Huyền Giai Đê Cấp** — Cặp đấu kỹ cận chiến hỗ trợ **Hút – Đẩy** bổ sung lẫn nhau.
* **Nguồn gốc & Mốc chương**:
  * **Hấp Chưởng**: Giấu trong mảnh **Hắc Thiết Phiến** cổ xưa Tiêu Viêm tình cờ mua được ở sạp đồ cũ **Phường Thị Tiêu Gia** (**Arc 01, Ch. 13–14** — không phải mua tại Phòng Đấu Giá Mễ Đặc Nhĩ hay shop Nhã Phi!).
  * **Xuy Hỏa Chưởng**: Do **Dược Lão** truyền trực tiếp ngay sau đó (**Ch. 15–20**); tương truyền vốn do một lão thợ rèn sáng tạo khi thổi bễ rèn sắt.
* **Cơ chế & Thực chiến tiêu biểu**: *Hấp Chưởng* luyện đại thành hút được đá nặng ngàn cân, thậm chí cưỡng ép hút máu kẻ địch từ cự ly gần; *Xuy Hỏa Chưởng* tạo áp suất gió nóng cực mạnh đẩy văng đối thủ hoặc thổi bùng hỏa lực. Kết hợp *"Nhất Hấp Nhất Xuy"* giúp Tiêu Viêm hạ Tiêu Ninh (cắn Tăng Khí Tán) tại Lễ Thành Niên, làm biểu tỷ Tiêu Ngọc ngã vào lòng ở Hậu Sơn, và phối hợp phá thế Thủy hệ của Nhược Lâm Đạo Sư (**Ch. 104**).

### 04. Bát Cực Băng (八极崩)
* **Phẩm cấp & Phân loại**: **Huyền Giai Cao Cấp** — Cận chiến bạo phát; **luyện đến đại thành uy lực sánh ngang Địa Giai Đê Cấp!**
* **Nguồn gốc & Mốc chương**: **Dược Lão** truyền dạy ngay sau khi Tiêu Viêm chọn *Phần Quyết* (**Arc 01, Ch. 67–72**), gắn liền với ký ức khổ tu bị Dược Lão cầm thước gỗ đen quất nát lưng mỗi ngày trên Hậu Sơn rồi ngâm dược dịch.
* **Cơ chế & Thực chiến tiêu biểu**: Nổi tiếng với **8 trọng Ám Kình (Bát Trọng Ám Kình)** ẩn giấu bên trong — bề ngoài tưởng như một cú đấm hoặc thúc chỏ gọn gàng, nhưng kình lực nổ liên hoàn từ trong nội tạng kẻ địch phá tan phòng ngự. Đây là đòn sát thủ giúp Tiêu Viêm hạ sát Nhất Phẩm Luyện Dược Sư **Liễu Tịch** trong đêm *Nguyệt Hắc Phong Cao* (**Ch. 89**), đánh ngang ngửa *Đại Liệt Phách Quan Trảo* của Bá Thương **Liễu Kình** tại Đại Thi Đấu Cường Bảng (**Arc 07, Ch. 575**), và dùng xuyên suốt cho tới tận giai đoạn Đấu Vương – Đấu Hoàng!

### 05. Ưng Chi Dực / Tử Vân Dực (鹰之翼 / 紫云翼)
* **Phẩm cấp & Phân loại**: **Huyền Giai Cao Cấp — Phi Hành Đấu Kỹ** *(cực hiếm trên đại lục, giá trị ngang Địa Giai vì cho phép bay trước cảnh giới Đấu Vương!)*.
* **Nguồn gốc & Mốc chương**: Đoạt từ **Thạch Hộp #2** trên bàn đá trong **Huyền Nhai Sơn Động** tại Ma Thú Sơn Mạch cùng Tiểu Y Tiên (**Arc 02, Ch. 117–119**). Chế tạo từ đôi cánh và tinh phách của Ma Thú phi hành Cấp 5 **Hắc Diễm Tử Vân Điêu**.
* **Cơ chế & Thực chiến tiêu biểu**: Luyện thành khắc ấn đôi cánh đen-tím vào xương bả vai; mỗi khi rót Đấu Khí sẽ bung ra đôi cánh thực thể **Tử Vân Dực** giúp bay lượn ở cảnh giới Đấu Giả – Đấu Linh, và khi lên Đấu Vương vẫn có thể **cộng hưởng chồng lên Đấu Khí Hóa Dực** để vượt tốc kẻ địch cùng cấp. Nhờ Tử Vân Dực, Tiêu Viêm thoát khỏi sự truy sát của Mục Xà, cứu Thanh Liên Địa Tâm Hỏa khỏi Đấu Vương Cổ Hà – Mặc Ba Tư, và trốn chạy khỏi Vân Lam Tông ở Arc 05.

### 06. Diễm Phân Phệ Lãng Xích (焰分噬浪尺)
* **Phẩm cấp & Phân loại**: **Địa Giai Đê Cấp** — Trọng Xích công kích phạm vi rộng.
* **Nguồn gốc & Mốc chương**: **Dược Lão** truyền thụ tại Ma Thú Sơn Mạch (**Arc 02, Ch. 122**) để phát huy tối đa sức nặng của **Huyền Trọng Xích**; Tiêu Viêm khổ tu chém đứt dòng thác nước cuộn xiết để luyện thành. *(Bắt lỗi: bị cắt khỏi doc cốt truyện cũ Ch.02, còn `Kho_Cong_Phap` lại đẩy muộn sang Ch.4 Vân Lam Tông!)*.
* **Cơ chế & Thực chiến tiêu biểu**: Lấy thế nặng ngàn cân của Huyền Trọng Xích bổ mạnh xuống kết hợp Hỏa Đấu Khí / Dị Hỏa, chém ra một làn sóng lửa cuồn cuộn cao mấy trượng càn quét diện rộng như sóng thần nuốt chửng chiến trường. Là chiêu thức thương hiệu gắn liền với Tiêu Viêm từ trận đánh **Mục Xà** (Arc 02), **Ước Hẹn 3 Năm vs Nạp Lan Yên Nhiên** (Arc 05) cho tới Ngoại Viện/Nội Viện Già Nam.

### 07. Bạo Bộ (爆步)
* **Phẩm cấp & Phân loại**: **Huyền Giai Trung Cấp** — Thân pháp bộc phát cự ly ngắn.
* **Nguồn gốc & Mốc chương**: Do **Vân Chi (Vân Vận)** tặng làm tín vật chia tay tại sơn động Nội Vi Ma Thú Sơn Mạch (**Arc 02, Ch. 141–142**), cùng với *Hải Tâm Giáp* và 1 quyển công pháp Hỏa hệ Huyền Giai Cao Cấp. *(Đính chính hoàn toàn lỗi `skills.json` cho mua tại shop Nhã Phi giá 85 Kim Tệ ở Chương 1 và đổi phẩm cấp thành Hoàng Cao!)*.
* **Cơ chế**: Cố tình dẫn nổ luồng Đấu Khí nén dưới lòng bàn chân, mượn phản lực vụ nổ để phóng vọt thân hình trong nháy mắt — trở thành thân pháp chủ lực của Tiêu Viêm trước khi đoạt được *Tam Thiên Lôi Động* ở Arc 06.

### 08. Lạc Độc Ấn (Ứng Dụng Độc Lực Đặc Biệt — Arc 04)
* **Bản chất Canon**: KHÔNG phải một quyển Đấu Kỹ cố định trong Tàng Thư Các *(như `skills.json` tự chế thành "Lạc Độc Ám Chưởng — Huyền Giai Đỉnh")*. Tại Đế Đô Gia Mã (**Arc 04, Ch. 270s–324**), trong nhiều đợt dùng Thanh Liên Địa Tâm Hỏa rút **Lạc Độc** từ cơ thể Nguyên Soái **Nạp Lan Kiệt**, Tiêu Viêm không bỏ phí mà luyện hóa tinh hoa độc năng thành Đấu Khí (giúp lên Đấu Sư Đỉnh Phong) đồng thời nén một phần dư độc thành **Lạc Độc Ấn** để đối địch bất ngờ khi cần thiết.

---

## 2.3. Tầng 1 — Nguyên Tác: Chi Tiết Nhóm II — Hắc Giác Vực, Già Nam & Xuất Vân (Arc 06 – 09)

### 09. Tam Thiên Lôi Động (三千雷动)
* **Phẩm cấp & Phân loại**: **Địa Giai Đê Cấp** — Thân pháp tốc độ đỉnh cao *(đặc sản hệ Lôi, quý hơn cả nhiều Đấu Kỹ Địa Giai Trung Cấp!)*.
* **Nguồn gốc & Mốc chương**: Vốn là tuyệt học thất lạc của **Phong Lôi Các** (một trong Tứ Phương Các Trung Châu). Tại Đại Đấu Giá Bát Phiến Môn ở Hắc Ấn Thành (**Arc 06, Ch. 396–403**), **Phạm Lăng** (thiếu tông chủ Huyết Tông) đấu giá thắng quyển trục này; ngay sau đấu giá, Tiêu Viêm phục kích phản sát Phạm Lăng và đoạt trọn quyển trục *(cùng Mảnh Tàn Đồ #3 và Thất Phẩm Âm Dương Huyền Long Đan)*.
* **3 Cảnh Giới Tu Luyện**:
  1. **Lôi Thiểm (雷闪)**: Tầng sơ cấp — tốc độ chớp giật kèm tiếng sấm rền.
  2. **Lôi Thuấn (雷瞬)**: Tầng trung cấp — bước chân để lại tàn ảnh điện quang, né đòn vượt cấp cực ảo diệu.
  3. **Tam Thiên Lôi (三千雷)**: Tầng đại thành — hóa thân lôi quang lao đi không dấu vết; là **điều kiện bắt buộc** để tu luyện *Tam Thiên Lôi Huyễn Thân*!
* **Phục bút cực đắt**: Chính việc Tiêu Viêm sử dụng *Tam Thiên Lôi Động* ở Bắc Vực Trung Châu (Arc 10) đã khiến **Phong Lôi Bắc Các (Thẩm Vân, Phí Thiên, Lôi Tôn Giả)** phát hiện và truy sát chàng ráo riết — mở ra toàn bộ đại chiến Lôi Sơn!

### 10. Sư Hổ Toái Kim Ngâm (狮虎碎金吟)
* **Phẩm cấp & Phân loại**: **Huyền Giai Cao Cấp** — **Âm Ba Đấu Kỹ** *(cực hiếm, công kích đồng thời thể xác lẫn tinh thần/màng nhĩ!)*.
* **Nguồn gốc & Mốc chương**: Cất giữ tại cấm địa **Tàng Thư Các Ngoại Viện Học Viện Già Nam** do **Thiên Bách Nhị Lão** trấn giữ (**Arc 06, Ch. 426–430**). Sau khi Tiêu Viêm lọt Top 5 Tuyển Bạt Tái Ngoại Viện, **Tiêu Huân Nhi** đã đích thân dùng sức mạnh ẩn giấu phá vỡ màng sáng năng lượng chụp lấy quyển trục này tặng chàng!
* **Phân biệt Canon quan trọng với *Cuồng Sư Ngâm***:
  * **Cuồng Sư Ngâm (狂狮吟)** cũng là Âm Ba Đấu Kỹ **Huyền Giai Cao Cấp**, nằm trong Thạch Hộp #3 tại Huyền Nhai Sơn Động (**Arc 02**), nhưng đã bị **Mục Xà** (Đoàn trưởng Lang Đầu) cướp mất và dùng để đánh Tiêu Viêm tại Thanh Sơn Trấn (**Ch. 148**) — Tiêu Viêm **KHÔNG học Cuồng Sư Ngâm**! *(Bắt lỗi hoàn toàn `skills.json` chế "Sư Tử Ngâm" cho Tiêu Viêm học ở Chương 2!)*.
  * **Sư Hổ Toái Kim Ngâm** mới là âm ba đấu kỹ chuẩn của Tiêu Viêm — gầm vang tiếng Sư Tử & Mãnh Hổ hòa quyện, phá giải sóng âm độc công và làm choáng tức thời cường giả cùng cấp.

### 11. Đế Ấn Quyết (帝印诀 — Ngũ Ấn Cổ Tộc)
* **Phẩm cấp & Phân loại**: **Địa Giai Cao Cấp** — Cổ Tộc Trấn Tộc Ấn Pháp; **khi dung hợp trọn vẹn cả 5 Ấn, uy lực bộc phát tiệm cận Thiên Giai!**
* **Nguồn gốc & Mốc chương**: Do một vị Đấu Đế viễn cổ sáng tạo, lưu truyền trong Cổ Tộc.
  * **Đợt 1 (2 Ấn đầu — Arc 07/08, Ch. 581–585)**: Kỷ vật chia tay **Cổ Huân Nhi** trao cho Tiêu Viêm trước khi nàng theo Linh Tuyền (Hắc Yên Quân) trở về Cổ Giới sau Đại Thi Đấu Cường Bảng. *(Đính chính: không trao ngay ngày đầu trùng phùng ở Ngoại Viện như `skills.json` viết sai!)*.
  * **Đợt 2 (3 Ấn cuối — Arc 11, Ch. 1106)**: Trao trọn bộ trong đêm trùng phùng tại đình viện Diệp Thành sau khi Huân Nhi giáng lâm phá Băng Hà Cốc & giải Ma Độc Ban cho Tiêu Viêm.
* **Chuẩn tên 5 Thức Ấn Pháp & Ngưỡng Cảnh Giới Yêu Cầu**:
  1. **Khai Sơn Ấn (开山印)** — Yêu cầu tối thiểu **Đấu Vương** *(Tiêu Viêm luyện thành ngay sau khi lên Đấu Vương tại Arc 08)*.
  2. **Phiên Hải Ấn (翻海印)** — Yêu cầu tối thiểu **Đấu Hoàng** *(luyện thành ở Arc 09, dùng đối kháng Đấu Tông tại Xuất Vân & Hắc Giác Vực)*.
  3. **Phúc Địa Ấn (覆地印)** — Yêu cầu tối thiểu **Đấu Tông** *(luyện thành ở Trung Châu)*.
  4. **Yên Thiên Ấn (湮天印)** — Yêu cầu **Đấu Tôn** *(đính chính lỗi `skills.json` gọi sai là "Nhân Hoàng Ấn" và `Kho_Cong_Phap` gọi sai là "Yểm Nhật Ấn"!)*.
  5. **Cổ Đế Ấn (古帝印)** — Thức tối hậu; yêu cầu thực lực đỉnh phong Đấu Tôn trở lên *(đính chính lỗi `Kho_Cong_Phap` gọi là "Cổ Đế Kính"!)*. Khi kết nối đủ 5 ấn chồng chất tạo thành **Ngũ Ấn Hợp Nhất**, uy thế ngang ngửa Đấu Kỹ Thiên Giai!

### 12. Lục Hợp Du Thân Xích (六合游身尺)
* **Phẩm cấp & Phân loại**: **Địa Giai Trung Cấp** — Xích pháp **Công Thủ Toàn Diện**.
* **Nguồn gốc & Mốc chương**: Thành danh tuyệt học của **Lục Hợp Tôn Giả** vài trăm năm trước. Tiêu Viêm đấu giá mua được quyển trục màu đỏ sẫm tại **Đại Đấu Giá Hội Hắc Hoàng Tông (Hắc Hoàng Thành)** (**Arc 09, Ch. 838–847**), sau đó lặn xuống đáy biển nham tương khổ tu luồn lách giữa sóng dung nham mà không dính một giọt lửa! *(Đính chính hoàn toàn lỗi `skills.json` hạ cấp thành Địa Đê & gắn cho Boss Gia Liệt Áo ở Ch.1, và `Kho_Cong_Phap` ghi sai là lấy ở Tàng Thư Các Già Nam!)*.
* **3 Tầng Cảnh Giới**:
  1. **Liệt Hỏa (烈火)**: Tầng 1 — Lấy công làm thủ, xích ảnh bao phủ hóa giải thế công.
  2. **Du Thân Hỏa (游身火)**: Tầng 2 — *"Lục hợp du thân, xích ảnh bất lộ"*, phòng ngự kín kẽ như tường lửa xoay quanh thân thể.
  3. **Lục Hợp Hỏa (六合火)**: Tầng 3 (Đại thành) — Ngưng tụ hỏa quang thành đại ấn phản chấn đánh bật ngược cường giả! Chính **Lục Hợp Hỏa** là chiêu Tiêu Viêm tung ra trên lôi đài **Tứ Phương Các Lôi Sơn** đánh bại Vương Trần để cứu bạn cũ Già Nam là **Lâm Diễm** (**Arc 10, Ch. 1022–1023**)!

### 13. Ngũ Luân Ly Hỏa Pháp (五轮离火法)
* **Phẩm cấp & Phân loại**: **Địa Giai Cao Cấp** — Đấu Kỹ Khống Hỏa Đỉnh Phong; **nếu dùng 4 loại Dị Hỏa (hoặc hỏa lực đỉnh cao) để kết trận, uy lực sánh ngang Thiên Giai!**
* **Nguồn gốc & Mốc chương**: Tuyệt học tâm huyết cả đời của **Thiên Hỏa Tôn Giả (Diệu Lão — Ngũ Tinh Đấu Tôn)**, truyền cho Tiêu Viêm khi cả hai lập ước dưới đáy Thế Giới Dung Nham Thiên Phần Luyện Khí Tháp (**Arc 09, Ch. 900–902**). *(Lưu ý: Bị bỏ sót hoàn toàn khỏi `skills.json` và `Kho_Cong_Phap` cũ!)*.
* **Cơ chế Ngũ Hỏa Chi Linh & Đại Trận**: Dùng Linh Hồn Lực cực mạnh khống chế hỏa diễm ngưng tụ thành **5 linh thú lửa có hình thái sống động**: **Hỏa Lang (Sói) — Hỏa Báo (Báo) — Hỏa Sư (Sư Tử) — Hỏa Hổ (Hổ) — Hỏa Giao (Giao Long)**. Khi cả 5 Hỏa Linh hợp thành một thể sẽ khai mở sát chiêu **Ly Hỏa Phần Thiên (离火焚天)** — từng giúp Tiêu Viêm đối đầu trực diện Nhị Tinh Đấu Tôn Thanh Hải tại Đại Chiến Diệp Thành (**Arc 11, Ch. 1102**)!

---

## 2.4. Tầng 1 — Nguyên Tác: Chi Tiết Nhóm III — Trung Châu Phong Vân & Viễn Cổ Di Tích (Arc 10 – 13)

### 14. Tam Thiên Lôi Huyễn Thân (三千雷幻身)
* **Phẩm cấp & Phân loại**: **Địa Giai Cao Cấp** — Tuyệt kỹ Phân Thân Lôi Đình *(tính thực chiến và giá trị sánh ngang Thiên Giai!)*.
* **Nguồn gốc & Mốc chương**: **Trấn Các Chi Bảo tối thượng của Phong Lôi Các** (Trung Châu), yêu cầu phải tu luyện *Tam Thiên Lôi Động* đến cực hạn mới học được. Tiêu Viêm đoạt phần tàn quyển từ trưởng lão **Thẩm Vân** (Tứ Tinh Đấu Tông) tại Thiên Bắc Thành rồi bóc nốt **Linh Hồn Tàn Ấn** khi phản sát Lôi Huyễn Phân Thân của Bắc Các Chủ **Phí Thiên** trên đường đào vong Bắc Vực (**Arc 10, Ch. 966–982**). *(Đính chính hoàn toàn lỗi `skills.json` gán nhầm là phần thưởng Quán Quân Đan Hội Trung Châu!)*.
* **3 Cấp Độ & Quy Tắc Bất Diệt**:
  * **Sơ Cấp / Trung Cấp / Đỉnh Phong (Tam Thiên Lôi Huyễn Thân Đại Thành)**: Ngưng tụ một phân thân thực thể bằng lôi đình có sức chiến đấu tiệm cận đến **100% bản thể** (và thậm chí phát huy cả các chiêu thức của bản thể).
  * **Đặc tính nghịch thiên**: Chỉ cần **bản thể không chết** và còn Đấu Khí/Lôi lực, dù phân thân bị đánh nát bao nhiêu lần vẫn có thể ngưng tụ hồi sinh trở lại! Góp công lớn trong trận chiến Lôi Sơn, Đan Giới, Vong Hồn Sơn Mạch và Viễn Cổ Di Tích.

### 15. Hồn Thủ Ấn / Hồn Ấn (魂手印 / 魂印) — Hồn Kỹ Tấn Công
* **Phẩm cấp & Phân loại**: **Huyền Giai Cao Cấp — Hồn Kỹ** *(gồm 3 đạo thủ ấn: Đệ Nhất Ấn → Đệ Tam Ấn)*.
* **Nguồn gốc & Mốc chương**: Viễn cổ Luyện Dược Sư bí kỹ bảo tồn tại Nội Vực **Đan Tháp** (**Arc 12, Ch. 1138–1160**). Tiêu Viêm lần đầu chứng kiến Yêu Nữ **Tào Dĩnh** (Tào Gia) thi triển khi giao phong Hồn Châu tại Nội Vực Đan Tháp, lập tức dùng Linh Cảnh Linh Hồn ghi nhớ học lỏm Đệ Nhất Ấn; sau đó Cự Đầu **Huyền Không Tử** tặng chàng trọn quyển toàn văn.
* **Cơ chế**: Ngưng tụ thực thể hóa Linh Hồn Lực thành các đạo thủ ấn vô hình đánh trực diện vào thức hải đối phương, bỏ qua giáp Đấu Khí vật lý — cực kỳ lợi hại trong khảo hạch Vòng 1 Đan Hội và đối đầu tu sĩ Hồn Điện.

### 16. Đại Thiên Tạo Hóa Chưởng (大天造化掌)
* **Phẩm cấp & Phân loại**: **Thiên Giai Đê Cấp** — **Đấu Kỹ Thiên Giai chân chính đầu tiên** của Tiêu Viêm!
* **Nguồn gốc & Mốc chương**: Do **Tạo Hóa Thánh Giả** thời viễn cổ dốc cả đời dung hợp bách gia võ học sáng tạo nên, ẩn giấu bí mật khắc trên **3 chiếc xương sườn** của bộ Thánh Cốt bên trong đại điện cuối **Viễn Cổ Di Tích** (**Arc 13, Ch. 1265–1273** — tách bạch với Cánh Tay Phải Đấu Thánh dùng luyện thân xác cho Dược Trần!).
* **Cơ chế & Thực chiến kinh điển**: Vận dụng ý cảnh *"Tạo Hóa — Dĩ Lực Toái Vạn Vật"*, lòng bàn tay ngưng tụ một chưởng ấn đen thẫm như **hố đen không gian** không ngừng bành trướng, nghiền nát quy tắc không gian và mọi kết giới phòng ngự. Tiêu Viêm dùng chiêu này **đánh chết tại chỗ Ngũ Tinh Đấu Tôn Trích Tinh Lão Quỷ** trước cổng Tinh Vẫn Các (**Ch. 1284**), đánh tan **Đại Tịch Diệt Chỉ** của Tu La Đô Thống Cổ Yêu (**Arc 14, Ch. 1335**), và chém gục **Cửu Thiên Tôn** tại Huyền Hoàng Yếu Tắc (**Arc 15, Ch. 1381**)!

---

## 2.5. Tầng 1 — Nguyên Tác: Chi Tiết Nhóm IV — Cổ Giới, Hóa Thánh & Song Đế Chi Chiến (Arc 14 – 20)

### 17. Kim Cương Lưu Ly Thân (金刚琉璃身)
* **Phẩm cấp & Phân loại**: **Thiên Giai Đê Cấp — Luyện Thể Đấu Kỹ** *(cực hiếm trên đại lục!)*.
* **Nguồn gốc & Mốc chương**: Tuyệt học của **Lưu Ly Thánh Giả** thời viễn cổ. Tiêu Viêm đoạt quyển trục này khi giao đấu đánh bại **Tam Quỷ Hạt Ma** sau phiên **Không Gian Giao Dịch Hội** của Bảo Sơn Lão Nhân (**Arc 15, Ch. 1398–1403** — cùng dịp đoạt Mảnh Tàn Đồ #4 Tịnh Liên Yêu Hỏa!). *(Bị bỏ sót khỏi `skills.json`!)*.
* **Cơ chế**: Khổ tu rèn luyện thân xác thành **Kim Cương Lưu Ly Thể** — khi kích hoạt toàn lực hóa thành kim thân lưu ly vàng óng rực rỡ cao **Cửu Trượng Cửu Xích (9 trượng 9 thước)**, phòng ngự nhục thân cứng rắn sánh ngang Thánh Khí, có thể dùng thân xác tay không đấu đối kháng cận chiến với cường giả Bán Thánh / Đấu Thánh và Ma Thú Viễn Cổ!

### 18. Hoàng Tuyền Tam Tuyệt (黄泉三绝) — Đỉnh Cao Công Kích & Hồn Kỹ Thiên Giai
* **Nguồn gốc & Mốc chương**: Truyền thừa trọn đời của **Hoàng Tuyền Yêu Thánh** *(cường giả Bán Bộ Đấu Đế thời viễn cổ)* lưu lại trong **Hoàng Tuyền Thạch Bia** dưới đáy **Cửu U Hoàng Tuyền Huyết Đàm** thuộc lãnh địa Cửu U Địa Minh Mãng Tộc (**Arc 16, Ch. 1465–1471**). Tiêu Viêm vượt 3 thử thách của tàn ảnh Yêu Thánh, tiếp nhận cả 3 tuyệt kỹ cùng **1 giọt Tinh Huyết Hoàng Tuyền Yêu Thánh** làm dẫn chất tu luyện!
* **Phân cấp chuẩn 3 Thức (Chú ý phân biệt chuẩn cấp bậc từng thức!)**:
  1. **Hoàng Tuyền Chỉ (黄泉指)** — **Thiên Giai Đê Cấp**: *"Hoàng Tuyền Chỉ, đoạn sinh tử!"* — Một ngón tay điểm ra chỉ kình vàng đục cực kỳ cương mãnh, xuyên thủng phòng ngự và phá hủy sinh cơ đối thủ.
  2. **Hoàng Tuyền Chưởng (黄泉掌)** — **Thiên Giai Trung Cấp**: Biến hóa cự chưởng mang Hoàng Tuyền tử khí và ý cảnh tạo hóa, từng phối hợp cùng Hoàng Tuyền Chỉ đánh nát nhục thân Nhị Tinh Đấu Thánh trung kỳ / Đại Thiên Tôn Hồn Điện và kết liễu Mộ Cốt Lão Nhân!
  3. **Hoàng Tuyền Thiên Nộ (黄泉天怒)** — **Thiên Giai Cao Cấp (Âm Ba Linh Hồn Đấu Kỹ / Hồn Kỹ)**: Sát chiêu mạnh nhất bộ Tam Tuyệt! Dựa vào **Linh Hồn Lực Thiên Cảnh / Đế Cảnh** kết hợp uy thế Hoàng Tuyền Yêu Thánh gầm lên sóng âm hủy diệt đánh thẳng vào linh hồn đối thủ, bỏ qua phòng ngự vật lý, chấn nát thần hồn cả cường giả Đấu Thánh *(là khắc tinh tuyệt đối của Hồn Điện / Mộ Cốt Lão Nhân / Hồn Diệt Sinh)*!

### 19. Yêu Thánh Truyền Thừa: Mộng Yểm Thiên Vụ (梦魇天雾) & Tịnh Liên Yêu Trận (净莲妖阵)
* **Phẩm cấp & Phân loại**: **Thiên Giai Cao Cấp Đỉnh Phong / Cổ Trận Cấp Thánh**.
* **Nguồn gốc & Mốc chương**: Tàn niệm của **Tịnh Liên Yêu Thánh** *(Cửu Tinh Đấu Thánh Đỉnh Phong)* truyền thẳng vào thức hải Tiêu Viêm sau khi ông xóa sạch tà trí của #3 Tịnh Liên Yêu Hỏa trong Yêu Hỏa Không Gian (**Arc 16, Ch. 1515–1518**).
* **Cơ chế**:
  * **Mộng Yểm Thiên Vụ**: Phóng làn sương mù hồng phấn tạo ảo cảnh luân hồi trăm kiếp, kéo tâm thần cường giả vào mộng yểm để luyện hóa.
  * **Tịnh Liên Yêu Trận**: Dùng sức mạnh #3 Tịnh Liên Yêu Hỏa *(thường giao cho **Khí Linh Tiểu Y** điều khiển hỗ trợ)* trải đại trận sen lửa trắng hồng khóa chết không gian, tịnh hóa tà khí Hồn Tộc và áp chế cả **Tử Hỏa #2 Hư Vô Thôn Viêm** của Hồn Diệt Sinh tại Vẫn Lạc Sơn Mạch (**Ch. 1535**)!

### 20. Ứng Dụng Đế Cảnh Linh Hồn & Tử Tịch Chi Môn (死寂之门)
* **Nguồn gốc & Mốc chương**: Trong chuyến **tái nhập Thiên Mộ Tầng 3 lần 2** (**Arc 17–18, Ch. 1596–1601**), Tiên Tổ **Tiêu Huyền** xả thân tự thiêu tàn hồn cuối cùng chắt lọc bản nguyên hồn lực **Thiên Mộ Chi Hồn**, giúp Tiêu Viêm đột phá cảnh giới linh hồn vạn cổ chưa ai chạm tới suốt ngàn năm: **ĐẾ CẢNH LINH HỒN**!
* **Uy lực thực chiến**: Đứng ở Đế Cảnh Linh Hồn, Tiêu Viêm tạo ra áp chế chiều không gian tuyệt đối lên mọi tồn tại dưới Đế Cảnh: tại trận **Táng Thiên Sơn Mạch** (**Ch. 1605–1608**), chàng chỉ cần vung một chỉ hồn lực liền **tru sát vĩnh viễn Thất Tinh Đấu Thánh Hồn Diệt Sinh** (vừa được Hư Vô Thôn Viêm hồi sinh), và trực tiếp **cướp ngược ấn ký Tử Tịch Chi Môn** từ tay Hồn Tộc Tứ Nguyên Lão (Hồn Nguyên Thiên — Bát Tinh Đấu Thánh), đảo ngược phá vỡ đại trận *Tử Vong Chi Giới*!

### 21. Nhánh Đấu Kỹ Tự Sáng Tạo Tối Thượng Của Tiêu Viêm (Signature Originals)

#### (A) Phật Nộ Hỏa Liên (佛怒火莲) — Đấu Kỹ Thương Hiệu Xuyên Suốt 1.648 Chương
* **Bản chất**: Kỹ năng tự sáng tạo hoàn toàn do Tiêu Viêm lấy cảm hứng từ việc cưỡng ép nén **nhiều loại ngọn lửa xung khắc** hòa quyện thành hình đóa hoa sen xoay tròn, kích phát phản ứng hủy diệt vượt xa giới hạn cảnh giới người thi triển! Không có phẩm cấp cố định — **uy lực tăng vọt theo số lượng và thứ hạng Dị Hỏa dung hợp**:

| Hình Thái Hỏa Liên | Tổ Hợp Hỏa Chủng Chuẩn Canon | Mốc Xuất Hiện & Chiến Tích Kinh Điển | Tầm Uy Lực Thực Chiến |
| :--- | :--- | :--- | :--- |
| **Sơ Hình / Song Sắc Hỏa Liên** | `#19 Thanh Liên` + `#11 Cốt Linh` *(Dược Lão tiếp lửa)* hoặc `#19 Thanh Liên` + `Tử Hỏa` | **Arc 04 Ch. 261** (đánh gãy 3 cánh **Bát Dực Hắc Xà Hoàng** tại Mặc Gia); **Arc 05 Ch. 342** (thắng Nạp Lan Yên Nhiên trên Vân Lam Sơn) | Uy lực ngang **Địa Giai Cao Cấp** → làm trọng thương Đấu Hoàng khi mới là Đấu Sư/Đại Đấu Sư! |
| **Tam Sắc Hỏa Liên** *(Phỉ Thúy / Lưu Ly)* | `#19 Thanh Liên` + `#14 Vẫn Lạc` + `Tử Hỏa / Hóa Sinh Hỏa` | **Arc 08 Ch. 660** (diệt nhục thân Bán Bộ Đấu Tông **Hàn Phong**); **Arc 09 Ch. 714** (giết Tam Tinh Đấu Tông **Vân Sơn**); **Arc 10 Ch. 1031** (phá Yêu Hoàng Chung của **Phượng Thanh Nhi**); **Arc 11 Ch. 1058** (thắng Bát Tinh Đấu Tông **Ngô Thần**) | Uy lực ngang **Địa Giai Đỉnh Phong / Sơ Thiên Giai**, trảm Đấu Tông vượt cả đại cảnh giới! |
| **Tứ Sắc Hủy Diệt Hỏa Liên** | *Đợt 1*: 3 Dị Hỏa (`#19, #14, #9`) + `Hóa Sinh Hỏa`<br>*Đợt 2*: 4 Dị Hỏa chân chính (`#19, #14, #9, #11`) | **Arc 13 Ch. 1221** (tàn phá phân điện Vong Hồn Sơn Mạch); **Arc 14 Ch. 1335** (phối hợp Đại Thiên Tạo Hóa Chưởng phá *Đại Tịch Diệt Chỉ* của **Cổ Yêu** tại Cổ Giới!) | Uy lực sánh ngang **Thiên Giai Trung Cấp**! |
| **Ngũ – Lục Sắc Hủy Diệt Hỏa Liên Cấp Thánh** | 5–6 Dị Hỏa (`#19, #14, #9, #11, #15, #3`) | **Arc 16 Ch. 1535** (đánh vỡ nhục thân **Ngũ Tinh Đấu Thánh Hậu Kỳ Hồn Diệt Sinh** tại Vẫn Lạc Sơn Mạch!) | Uy lực sánh ngang **Thiên Giai Cao Cấp Đỉnh Phong**! |
| **Đế Viêm Hỏa Liên (Vạn Hỏa)** | **22 Dị Hỏa** hợp thể `#1 Đế Viêm` | **Arc 19 Ch. 1645–1647** (Song Đế Chi Chiến trên Cửu Tiêu Thương Khung) | **Đế Giai Chí Tôn**! |

#### (B) Phật Nộ Luân Hồi (佛怒轮回)
* **Phẩm cấp**: **Thiên Giai Trung Cấp** *(tự sáng tạo — càng thêm Dị Hỏa uy lực càng vọt lên Thiên Giai Cao Cấp+)*.
* **Nguồn gốc & Mốc chương**: Sáng tạo ngay trong khoảnh khắc Tiêu Viêm kết thúc **2 năm hóa kén luyện Bồ Đề Tâm**, nhảy vọt từ Cửu Chuyển Đấu Tôn Đỉnh Phong lên thẳng **Nhất Tinh Đấu Thánh Sơ Kỳ** để phá vòng vây **Minh Hà Minh** bảo vệ Tinh Vẫn Các (**Arc 15, Ch. 1439**)! *(Đính chính tuyệt đối lỗi `skills.json` ghi sáng tạo lúc công phá Nhân Điện ở Arc 16 và `Kho_Cong_Phap` ghi ở Tứ–Ngũ Tinh Đấu Thánh!)*.
* **Cơ chế**: Khác với *Phật Nộ Hỏa Liên* nén lửa cho nổ tung, *Phật Nộ Luân Hồi* **nghịch chuyển ngược chiều** 4+ ngọn Dị Hỏa xoay cuồng tạo thành một **vòng tròn đĩa lửa viền đa sắc — lõi đen sâu hun hút rộng hàng trăm trượng** mang sức mạnh **phân giải vạn vật** đáng sợ hơn cả hố đen không gian! Ra mắt lần đầu đã trực tiếp **nghiền nát xóa sổ Cao Cấp Bán Thánh Thiên Minh Lão Yêu**!

#### (C) Dị Hỏa Hằng Cổ Xích (异火恒古尺)
* **Phẩm cấp**: **Đế Giai Thần Binh & Đế Kỹ Chí Tôn**.
* **Nguồn gốc & Mốc chương**: Đỉnh cao tối thượng trong **Song Đế Chi Chiến** (**Arc 19, Ch. 1645–1647**). Khi Tiêu Viêm chứng đạo **Viêm Đế**, gọi **Vạn Hỏa Triều Tông** khiến toàn bộ **22 ngọn Dị Hỏa** (#2 đến #23 — kể cả #2 Hư Vô Thôn Viêm vừa xé ngực Hồn Đế phản phệ!) bay về hợp nhất thành **#1 Đế Viêm**, ngưng tụ giữa hư không thành thanh cự xích 22 sắc rực rỡ mang tên **Dị Hỏa Hằng Cổ Xích**!
* **Uy lực**: Một xích bổ xuống chém vỡ **Trảm Đế Quỷ Huyết Nhẫn** của Hồn Thiên Đế, trước khi Viêm Đế triệu hồi **Dị Hỏa Quảng Trường (22 cột đá)** tự thiêu Đế Thân hóa 22 sắc lửa phong ấn vĩnh viễn Hồn Thiên Đế! *(Lưu ý toán học Canon: **22 ngọn Dị Hỏa `#2–#23` hợp thành `#1 Đế Viêm`**, tuyệt đối không ghi sai thành "23 cột đá" hay "23 sắc lửa"!)*.

---

## 2.6. Phụ Lục: Đấu Kỹ Danh Chấn Của Các Nhân Vật & Thế Lực Lớn (Đính Chính Chiêu Tiêu Viêm KHÔNG Học)

| Tên Đấu Kỹ / Tuyệt Học | Phẩm Cấp | Chủ Sở Hữu / Thế Lực | Mốc Arc | Ghi Chú Canon & Soát Lỗi |
| :--- | :--- | :--- | :---: | :--- |
| **Cuồng Sư Ngâm (狂狮吟)** | Huyền Giai Cao Cấp *(Âm Ba)* | **Mục Xà** *(Lang Đầu)* | Arc 02 · Ch. `148` | Rơi từ Thạch Hộp #3 vào tay Mục Xà; **Tiêu Viêm KHÔNG học chiêu này** *(bắt lỗi `skills.json`)*! |
| **Phong Chi Cực: Lạc Nhật Diệu / Vẫn Sát** | Huyền Giai Cao Cấp *(Kiếm)* | **Vân Vận & Nạp Lan Yên Nhiên** *(Vân Lam Tông)* | Arc 02 & 05 | Tuyệt kỹ kiếm tốc của Vân Lam Tông; chiêu cuối của Yên Nhiên tại Ước Hẹn 3 Năm. |
| **Đại Liệt Phách Quan Trảo (大裂劈棺爪)** | Địa Giai Đê/Trung Cấp | **Bá Thương Liễu Kình** *(Hạng 3 Cường Bảng)* | Arc 07 · Ch. `575` | Từng đánh hòa *Bát Cực Băng* của Tiêu Viêm; **Liễu Kình KHÔNG tặng chiêu này cho Tiêu Viêm** *(bắt lỗi `skills.json`)*! |
| **Đại Tịch Diệt Chỉ (大寂灭指)** | **Thiên Giai Đê/Trung Cấp** | **Cổ Yêu & Cổ Tộc** | Arc 14 · Ch. `1335` | Tuyệt học Cổ Tộc bị Tiêu Viêm phá bằng *Đại Thiên Tạo Hóa Chưởng + Tứ Sắc Hỏa Liên*; **Tiêu Viêm KHÔNG học chiêu này** *(bắt lỗi `Kho_Cong_Phap`)*! |
| **Huyết Phủ Phá Thiên** | Thiên Giai | **Huyết Phủ Tiêu Thần** *(Lão Tổ Tiêu Tộc)* | Arc 16–19 | Tuyệt học dùng cự phủ của đường đệ Tiêu Huyền (Ngũ Tinh Đấu Thánh trung kỳ). |
| **Trảm Đế Trận & Trảm Đế Quỷ Huyết Nhẫn** | **Đế Giai Cấm Thuật** | **Hồn Thiên Đế** *(Hồn Tộc)* | Arc 19 · Ch. `1646` | Hiến tế máu thịt toàn bộ tộc nhân Hồn Tộc đúc thành lưỡi huyết đao từng chém Đấu Đế cổ đại; bị *Dị Hỏa Hằng Cổ Xích* khắc chế. |

---

## 2.7. Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`) Cho Đấu Kỹ & Hồn Kỹ

* **Cấu Trúc Học & Nâng Bậc Kỹ Năng Chuẩn Thế Giới Mở**:
  * **Tàng Thư Các & Phái Hệ (Safe Hub / Faction Grind)**: Người chơi mở khóa Đấu Kỹ Hoàng – Huyền Giai qua Tàng Thư Các gia tộc/học viện, đấu giá tại **Bát Phiến Môn / Hắc Hoàng Thành (Safe Trade Hub)**, hoặc thám hiểm **Huyền Nhai Sơn Động / Viễn Cổ Di Tích (Contest / Co-op Dungeon)**.
  * **Cơ Chế Thông Thạo & Phân Tầng Thực Chiến**: Các kỹ năng có tầng tiến hóa chuẩn nguyên tác như **Tam Thiên Lôi Động** (*Lôi Thiểm → Lôi Thuấn → Tam Thiên Lôi*), **Lục Hợp Du Thân Xích** (*Liệt Hỏa → Du Thân Hỏa → Lục Hợp Hỏa*), **Đế Ấn Quyết** (*5 Ấn nối chuỗi*), và **Ngũ Luân Ly Hỏa Pháp** (*Lang–Báo–Sư–Hổ–Giao → Ly Hỏa Phần Thiên*) trở thành cây nâng cấp kỹ năng (Skill Mastery Tree) mở khóa dần theo đúng cảnh giới người chơi đạt được.
  * **Quy Tắc Vượt Cấp & Phản Phệ (Canon Over-Tier Cost)**: Cưỡng ép thi triển Đấu Kỹ cao hơn cảnh giới (như Đấu Vương gồng *Phiên Hải Ấn* hay Đấu Tôn gồng *Hoàng Tuyền Thiên Nộ*) tiêu hao lượng Đấu Khí khổng lồ và gây tự thương tạm thời — buộc người chơi phối hợp **Đan Dược Hộ Mạch** hoặc **Thiên Hỏa Tam Huyền Biến** trong các trận Boss Raid!
  * **Cân Bằng PvP & Raid Hồn Kỹ**: Các **Hồn Kỹ** (*Hồn Thủ Ấn*, *Hoàng Tuyền Thiên Nộ*) và **Âm Ba Công** (*Sư Hổ Toái Kim Ngâm*) quy đổi sát thương theo chỉ số **Linh Hồn Lực (`SOUL`)**, xuyên giáp Đấu Khí vật lý — tạo vai trò chiến thuật cực lớn cho **Luyện Dược Sư & Tu Sĩ Hồn Đạo** trong tổ đội công phá **Phân Điện Hồn Điện** và **Đấu Trường Cường Bảng**!

---

# PHẦN III: VŨ KHÍ, PHÒNG CỤ, NẠP GIỚI, DƯỢC ĐỈNH (THIÊN ĐỈNH BẢNG) & HỆ THỐNG KHÔI LỖI

Khác với nhiều bộ tiên hiệp nặng về pháp bảo thay đổi liên tục, *Đấu Phá Thương Khung* xây dựng một kho bảo vật **cô đọng nhưng giàu biểu tượng cảm xúc**: mỗi món vũ khí, nội giáp, dược đỉnh hay cỗ khôi lỗi của Tiêu Viêm đều gắn với một sư tôn, tri kỷ hoặc trận tử chiến bước ngoặt xuyên suốt hàng trăm chương truyện.

---

## 3.1. Tầng 1 — Nguyên Tác: Vũ Khí Biểu Tượng & Thần Binh Đấu Khí Đại Lục

### 1. Huyền Trọng Xích (玄重尺)
* **Phân loại & Chất liệu**: Trọng binh không lưỡi *(cây thước lớn bản rộng màu đen tuyền)*, đúc từ khoáng thạch cực hiếm **Diễm Vẫn Huyền Thiết (焰陨玄铁)** — vật liệu thiên ngoại mang độ cứng kinh người và chịu được sức nóng kinh khủng của Dị Hỏa.
* **Nguồn gốc & Mốc chương**: Do **Dược Lão** lấy ra từ Hắc Giới Chỉ trao tặng Tiêu Viêm ngay trước khi chàng rời Ô Thản Thành (**Arc 01, Ch. 105–106**).
* **Đặc tính nguyên tác (*"Trọng Xích Vô Phong, Đại Xảo Bất Công"*)**:
  1. **Trọng lượng kinh hoàng & Trận pháp áp chế Đấu Khí**: Thân xích chạm khắc các hoa văn kỳ dị có khả năng **hấp thu và áp chế Đấu Khí** trong cơ thể người đeo. Dược Lão bắt Tiêu Viêm cõng Huyền Trọng Xích ngày đêm suốt chặng đường tu luyện để rèn nhục thân, nén chặt Đấu Khí; mỗi khi tháo bỏ Trọng Xích giữa thực chiến, tốc độ và lực bộc phát của Tiêu Viêm tăng vọt vượt xa dự liệu kẻ thù!
  2. **Độ bền vạn cổ**: Dù chỉ xuất hiện từ Quyển I khi Tiêu Viêm là Nhất Tinh Đấu Giả, thân xích Diễm Vẫn Huyền Thiết chịu được cả lửa **#19 Thanh Liên, #14 Vẫn Lạc, #9 Tam Thiên, #11 Cốt Linh, #15 Hải Tâm** cho tới giai đoạn **Đấu Thánh** vẫn không sứt mẻ, làm điểm tựa cho toàn bộ Xích Pháp (*Diễm Phân Phệ Lãng Xích*, *Lục Hợp Du Thân Xích*).
* **Đính chính Canon quan trọng**: Trong nguyên tác, **Huyền Trọng Xích KHÔNG trải qua 10 lần rèn đổi tên và KHÔNG có 4 rãnh khảm Ma Hạch** *(đó là hệ thống gameplay game hóa trong `Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md`)*; đồng thời **Dị Hỏa Hằng Cổ Xích** ở Arc 19 KHÔNG phải rèn biến hình từ thân sắt của Huyền Trọng Xích!

### 2. Dị Hỏa Hằng Cổ Xích (异火恒古尺)
* **Phân loại & Phẩm cấp**: **Đế Giai Thần Binh Chí Tôn** — binh khí bản mệnh của **Viêm Đế Tiêu Viêm**.
* **Nguồn gốc & Mốc chương**: **Arc 19, Ch. 1645–1647** (Song Đế Chi Chiến). Khi Tiêu Viêm chứng đạo **Đấu Đế** và kích phát **Vạn Hỏa Triều Tông**, toàn bộ **22 ngọn Dị Hỏa** trên Dị Hỏa Bảng (`#2` → `#23`) bay tụ về hợp thành **#1 Đế Viêm**, hóa hình thuần năng lượng thành thanh cự xích 22 sắc cầu vồng rực rỡ mô phỏng hình dáng cây Huyền Trọng Xích thuở thiếu niên!
* **Chiến tích**: Trực diện chém gãy **Trảm Đế Quỷ Huyết Nhẫn** của Hồn Thiên Đế trên Cửu Tiêu Thương Khung!

### 3. Bảng Tham Chiếu Thần Binh & Vũ Khí Danh Tiếng Khác Trong Nguyên Tác

| Tên Vũ Khí / Bảo Vật | Chủ Sở Hữu | Mốc Xuất Hiện | Đặc Trưng Nguyên Tác |
| :--- | :--- | :---: | :--- |
| **Trảm Đế Quỷ Huyết Nhẫn** | **Hồn Thiên Đế** *(Hồn Tộc)* | Arc 19 · Ch. `1646` | Huyết đao Đế Giai đúc từ *Trảm Đế Trận* hiến tế toàn bộ tộc nhân Hồn Tộc; cuối trận Hồn Thiên Đế tự hóa Đế Thân vào đao liều chết đồng quy vu tận. |
| **Đồ Long Kiếm (屠龙剑)** | **Long Hoàng Tử Nghiên** *(Thái Hư Cổ Long)* | Arc 16 · Ch. `1482` | Thánh binh truyền thừa Cổ Long Hoàng; Tử Nghiên đốt tiềm lực triệu hồi tại trận Đông Long Đảo lần 1, một kiếm chém cụt cánh tay Nam Long Vương! |
| **Huyết Phủ (血斧)** | **Huyết Phủ Tiêu Thần** *(Tiêu Tộc)* | Arc 16–19 · Ch. `1505+` | Thanh cự phủ nhuốm huyết khí cổ đại của vị Ngũ Tinh Đấu Thánh Tiêu Tộc, từng bị kẹt làm Yêu Nô ngàn năm trong Yêu Hỏa Không Gian. |
| **Yêu Hoàng Chung (妖凰钟)** | **Phượng Thanh Nhi** *(Thiên Yêu Hoàng Tộc)* | Arc 10 · Ch. `1030–1031` | Pháp bảo phòng ngự huyết mạch Cổ Hoàng cực mạnh; bị Tiêu Viêm đập nát bằng *Tam Sắc Phật Nộ Hỏa Liên* trên Lôi Sơn! |
| **Bá Thương (霸枪)** | **Liễu Kình** *(Hạng 3 Cường Bảng)* | Arc 07 · Ch. `575` | Trường thương nặng uy mãnh của thiên tài Nội Viện Già Nam. |

---

## 3.2. Tầng 1 — Nguyên Tác: Phòng Cụ (Giáp), Phi Hành Cánh, Nạp Giới & Kỳ Vật

### 1. Hải Tâm Giáp (海心甲)
* **Phẩm cấp & Phân loại**: **Nội Giáp Phòng Ngự Huyền Giai** *(mỏng nhẹ màu xanh lam trong suốt, mặc sát thân dưới lớp hắc bào)*.
* **Nguồn gốc & Mốc chương**: Kỷ vật chia tay do **Vân Chi (Vân Vận — Tông chủ Vân Lam Tông)** tự tay cởi tặng Tiêu Viêm trong hang đá Nội Vi Ma Thú Sơn Mạch (**Arc 02, Ch. 141–142**) cùng *Bạo Bộ* và quyển công pháp Hỏa hệ Huyền Giai Cao Cấp. *(Bắt lỗi nặng `Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md` ghi nhầm do Gia Hình Thiên / Hải Ba Đông tặng ở Chương 4–6!)*.
* **Vai trò cốt truyện**: Đỡ vô số đòn tập kích chí mạng từ Quyển I tới Quyển II (Mục Xà, Xà Nhân Tộc, Mặc Gia, Vân Lam Tông), đồng thời là tín vật tình cảm sâu đậm nhưng đầy day dứt giữa Tiêu Viêm và Vân Vận.

### 2. Long Hoàng Cổ Giáp (龙凰古甲)
* **Phẩm cấp & Phân loại**: **Phòng Ngự Chí Bảo Cấp Cổ Long Hoàng** *(ngưng kết từ vảy rồng bản mệnh & tinh huyết Thái Hư Cổ Long Hoàng)*.
* **Nguồn gốc & Mốc chương**: Sau khi Tiêu Viêm dốc 4 Dị Hỏa luyện hóa *Long Hoàng Tinh Tầng* cứu **Tử Nghiên** thức tỉnh huyết mạch Long Hoàng tại **Đông Long Đảo** (**Arc 14, Ch. 1308**), Tử Nghiên trích ra **1 giọt Long Hoàng Bản Nguyên Tinh Huyết** hòa cùng long lân bản mệnh ban tặng, ẩn trực tiếp vào làn da Tiêu Viêm!
* **Công dụng kép cực đắt**:
  1. **Phòng ngự tuyệt đỉnh**: Kích hoạt phủ vảy rồng tử kim cứng ngang phòng ngự Đấu Tôn đỉnh phong / chống dư chấn Bán Thánh — giúp Tiêu Viêm trụ vững trong biển **Hắc Ma Lôi** tại Hư Không Lôi Trì!
  2. **Phục bút Hoán Huyết Tam Tộc**: Giọt **Long Hoàng Bản Nguyên Tinh Huyết** ẩn trong Long Hoàng Cổ Giáp chính là mảnh ghép thứ 3 bất ngờ nhất giúp Tiên Tổ **Tiêu Huyền** hoàn tất nghi thức **Hoán Huyết Tam Tộc** *(Tiêu Tộc + Cổ Tộc Huân Nhi + Long Hoàng Tử Nghiên)* tại Tầng 3 Thiên Mộ (**Arc 14, Ch. 1364**)!

### 3. Lộ Trình Phi Hành Cánh Chuẩn Canon (Tử Vân Dực → Đấu Khí Hóa Dực → Thiên Yêu Hoàng Cốt Dực)
1. **Ưng Chi Dực / Tử Vân Dực** (*Arc 02, Ch. 117–119*): Phi hành đấu kỹ Huyền Giai Cao Cấp từ Huyền Nhai Sơn Động, giúp bay trước cảnh giới Đấu Vương.
2. **Đấu Khí Hóa Dực** (*Arc 08, Ch. 636*): Năng lực bẩm sinh khi Tiêu Viêm đột phá **Đấu Vương** dưới đáy Thiên Phần Luyện Khí Tháp; có thể kết hợp chồng lực với Cánh vật lý.
3. **Thiên Yêu Hoàng Cốt Dực (天妖凰骨翼)** (*Arc 09, Ch. 845 → Lột xác Arc 10, Ch. 1034–1035*): Tại Đấu Giá Hội Hắc Hoàng Tông, nhờ trực giác Thái Hư Cổ Long của **Tử Nghiên**, Tiêu Viêm nhận diện và đoạt **Xác Khô Thiên Yêu Hoàng** (Lục/Thất Giai thượng cổ, một trong Tam Đại Ma Thú Gia Tộc), luyện đôi cánh xương thành **Thiên Yêu Hoàng Cốt Dực**! Trên Lôi Sơn (**Ch. 1032–1035**), sau khi chạm Cổ Hoàng Tinh Huyết và đánh thắng Phượng Thanh Nhi, đôi cánh lột xác mang trọn uy áp huyết mạch Thiên Yêu Hoàng, tốc độ xé không gian sánh ngang Đấu Tôn — nhưng cũng châm ngòi cho mối thù truy sát không đội trời chung với **Thiên Yêu Hoàng Tộc**!
*(Đính chính Canon: Tên gốc chuẩn là **Thiên Yêu Hoàng Cốt Dực** — bác bỏ hoàn toàn tên tự chế/lấy từ truyện khác là **"Thiên Nhạn Cửu Hành Dực"** trong `Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md` và **"Hắc Diễm Tử Vân Dực"** trong `equipment.json`!)*.

### 4. Nạp Giới & Kỳ Vật Hộ Thân Chuẩn Nguyên Tác
* **Hắc Giới Chỉ (Nhẫn Đen Của Dược Trần — Arc 01, Ch. 1)**: Di vật mẫu thân Tiêu Viêm để lại, thực chất là Nạp Giới cổ cao cấp nơi trú ngụ tàn hồn Dược Trần cùng kho cổ đan phương và Hắc Ma Đỉnh. *(Đính chính: Nguyên tác KHÔNG gọi là **"Cốt Viêm Giới"** — đó là tên gọi truyền miệng / game tự đặt!)*.
* **U Hải Nạp Giới (Arc 08, Ch. 660)**: Chiến lợi phẩm thu từ Dược Hoàng Hàn Phong sau trận chiến Hắc Giác Vực, bên trong chứa **#13 Vạn Thú Đỉnh**, nửa bản *Phần Quyết* tàn khuyết và vô số cổ đan phương.
* **Thanh Liên Tọa (Đài Sen Đá Xanh — Arc 03, Ch. 211)**: Tọa đài ngọc bích vạn năm dưới đáy nham tương Sa Mạc Tháp Qua Nhĩ (để lại bộ rễ bảo tồn cơ duyên thiên địa, mang theo đài sen + 11 hạt Thanh Liên Tử + Địa Tâm Hỏa Châu), giúp người ngồi thiền phía trên tăng mạnh tốc độ ngưng tụ Đấu Khí và giữ tâm cảnh thanh minh.
* **Đà Xá Cổ Đế Ngọc (8 Mảnh Cổ Ngọc — Xuyên Suốt Arc 01 – 18)**: Chìa khóa mở **Đà Xá Cổ Đế Động Phủ**, chia đều cho Viễn Cổ Bát Tộc (mỗi tộc 1 mảnh). *(Đính chính Canon cực nặng đối với `Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md`: Tiêu Viêm **KHÔNG hề** lần lượt sưu tập đủ 8 mảnh đeo lên ô Bội Sức tăng `+35% chỉ số`! Thực tế: Hồn Tộc thâu tóm diệt Thạch/Linh/Dược Tộc và nhờ nội gián **Cổ Dương** đánh cắp mảnh Cổ/Viêm/Lôi Tộc gom đủ **7/8 mảnh** ở Arc 17–18; tại **Táng Thiên Sơn Mạch Ch. 1604**, chính Tiêu Viêm tự tay giao mảnh cuối cùng thứ 8 của Tiêu Tộc cho **Hồn Thiên Đế** để đổi lấy mạng sống phụ thân Tiêu Chiến!)*

---

## 3.3. Tầng 1 — Nguyên Tác: Dược Đỉnh & Giải Mật Thiên Đỉnh Bảng (13 Đỉnh)

Trên Đấu Khí Đại Lục, sánh ngang với **Dị Hỏa Bảng (23 loại)** là **Thiên Đỉnh Bảng (天鼎榜)** — bảng xếp hạng **13 tôn Dược Đỉnh hoàn mỹ nhất** được các đại sư luyện khí thượng cổ rèn đúc từ kỳ kim dị thạch, giúp Luyện Dược Sư chịu trọn nhiệt độ Dị Hỏa, ngưng tụ hỏa lực, chống nổ lò và gia tăng cực lớn tỷ lệ thành đan Bát–Cửu Phẩm!

> **SỰ THẬT CANON QUAN TRỌNG NHẤT VỀ THIÊN ĐỈNH BẢNG (ĐÃ KIỂM CHỨNG 100% NGUYÊN TÁC QIDIAN)**:
> Tuy Thiên Đỉnh Bảng có tổng cộng **13 vị trí**, nhưng trong toàn bộ chính văn 1648 chương của *Đấu Phá Thương Khung*, tác giả Thiên Tàm Thổ Đậu **CHỈ ĐẶT TÊN VÀ MÔ TẢ CHÍNH THỨC ĐÚNG 3 CHIẾC ĐỈNH**, cộng thêm **1 chiếc đỉnh xuất hiện trong tiền truyện chính thức *Dược Lão Truyền Kỳ*** — tổng cộng chỉ có **4/13 danh đỉnh có tên Canon**! **9 vị trí còn lại hoàn toàn khuyết danh trong nguyên tác.** Mọi danh sách liệt kê đủ 13 cái tên trôi nổi trên mạng internet *(như Hỗn Nguyên Đế Đỉnh, Hư Vô Đỉnh, Thần Nông Đỉnh, Vạn Thọ Đỉnh...)* đều là **sản phẩm đồng nhân / "sơn trại"** do fan tự sáng tác!

### Bảng Tổng Hợp Đầy Đủ 13 Vị Trí Thiên Đỉnh Bảng (Tách Bạch 100% Canon vs Khuyết Danh)

| Hạng Thiên Đỉnh | Tên Dược Đỉnh (Chuẩn Canon) | Trạng Thái Nguyên Tác | Chủ Sở Hữu Chuẩn | Mốc Xuất Hiện | Mô Tả Chi Tiết & Giá Trị Nguyên Tác |
| :-: | :--- | :---: | :--- | :---: | :--- |
| **#01 – #06** | *(6 Danh Đỉnh — Khuyết Danh)* | **Chưa đặt tên trong chính văn** | Không rõ | — | Thiên Tàm Thổ Đậu không công bố tên; mọi tên gọi như *Hỗn Nguyên Đế Đỉnh, Hư Vô Đỉnh, Thần Nông Đỉnh, Vạn Thọ Đỉnh, Thánh Linh Đỉnh, Huyền Hoàng Đỉnh* đều là **phi nguyên tác**! |
| **#07** | **Thánh Diệu Đỉnh (圣耀鼎)** | **Canon Tiền Truyện** *(Dược Lão Truyền Kỳ)* | Xuất hiện trong *Dược Lão Truyền Kỳ* | Tiền truyện *Dược Lão Truyền Kỳ* | Kết tinh từ bản nguyên ánh sáng của Không Gian Quang Ảnh, là cực đối lập quang – ám với *#8 Hắc Ma Đỉnh*! |
| **#08** | **Hắc Ma Đỉnh (黑魔鼎)** | **100% Canon Chính Văn** | **Dược Trần (Dược Lão)** → cho **Tiêu Viêm** mượn sử dụng | Lần đầu **Arc 03 Ch. 239** *(luyện Phá Ách Đan)* · **Arc 04 Ch. 310+** *(Đan Hội Gia Mã)* | Toàn thân đen tuyền trầm ổn, thành đỉnh dày chắc, khắc đồ đằng hỏa diễm sống động; khi xoay chuyển tự hút tụ năng lượng hỏa diễm xung quanh tăng mạnh phẩm chất đan! *(Đính chính: Hắc Ma Đỉnh luôn nằm trong Hắc Giới Chỉ của Dược Lão, **KHÔNG bao giờ thuộc về Hàn Phong**!)* |
| **#09 – #10** | *(2 Danh Đỉnh — Khuyết Danh)* | **Chưa đặt tên trong chính văn** | Không rõ | — | Không có *Lôi Ngục Đỉnh*; **Sơn Dung Đỉnh** nằm ở hạng `#11`, không phải `#10`! |
| **#11** | **Sơn Dung Đỉnh (山熔鼎)** | **100% Canon Chính Văn** | **Đường Chấn** *(Cốc Chủ Phần Viêm Cốc)* | **Arc 11 Ch. 1046–1050** *(Hợp luyện Hỏa Bồ Đan)* | Khổng lồ cao hơn 1 trượng, toàn thân đỏ rực, vách đỉnh khắc họa tiết núi lửa phun trào cực kỳ cuồng bạo; cộng hưởng hoàn mỹ với **#12 Cửu Long Lôi Cương Hỏa** tăng vọt sức khống hỏa! *(Đính chính: Chủ nhân là **Đường Chấn**, tuyệt đối không phải Mộ Cốt Lão Nhân!)* |
| **#12** | *(1 Danh Đỉnh — Khuyết Danh)* | **Chưa đặt tên trong chính văn** | Không rõ | — | **Vạn Thú Đỉnh** đứng hạng `#13`, không phải `#12`! |
| **#13** | **Vạn Thú Đỉnh (万兽鼎)** | **100% Canon Chính Văn** | **Hàn Phong** *(chủ cũ)* → **Tiêu Viêm** *(chiến lợi phẩm)* | **Arc 08 Ch. 660** *(đoạt từ xác Hàn Phong)* · **Arc 09 Ch. 931** · **Arc 12–16** | Xếp cuối Thiên Đỉnh Bảng nhưng vẫn là tuyệt thế thần đỉnh! Thân đỉnh đỏ thẫm khắc hàng vạn hung thú dữ tợn, khi luyện đan ẩn hiện tiếng thú gầm giúp áp chế cuồng bạo của Dị Hỏa & khóa hương đan. Đây là chiếc đỉnh **đồng hành lâu nhất với Tiêu Viêm** suốt Trung Châu (luyện *Thiên Hồn Dung Huyết Đan*, *Sinh Cốt Dung Huyết Đan* đoạt Quán Quân Đan Hội, *Bồ Đề Đại Hoàn Đan*, *Lôi Kiếp Đan*!). |

> **Các Dược Đỉnh khác ngoài Thiên Đỉnh Bảng đáng lưu ý trong nguyên tác**:
> * **Dược Đỉnh Phổ Thông (Đỏ 2 miệng hỏa — Arc 01–04)**: Dược đỉnh thông thường Tiêu Viêm mua đầu truyện để luyện đan Phẩm 1–3; tại Chung kết Đan Hội Gia Mã (Arc 04), đỉnh công cộng không chịu nổi nhiệt độ Thanh Liên Địa Tâm Hỏa nên nổ tung ở lượt 1, buộc Tiêu Viêm phải rút **#8 Hắc Ma Đỉnh** mượn của Dược Lão ra lật kèo đúc *Tam Văn Thanh Linh Đan*!
> * **Dược Đỉnh & Khí Cụ Tà Đạo Hồn Điện**: Một số tài liệu tóm tắt Arc 16 nhắc tới *Thiên Hồn Dung Huyết Đỉnh* của Hồn Diệt Sinh ở Vẫn Lạc Sơn Mạch — cần chú ý phân biệt rõ đây **KHÔNG nằm trong Thiên Đỉnh Bảng** và tránh nhầm lẫn với **Thất Phẩm Thiên Hồn Dung Huyết Đan** mà Tiêu Viêm dùng **#13 Vạn Thú Đỉnh** luyện cho Thải Lân ở Ch. 931!

---

## 3.4. Tầng 1 — Nguyên Tác: Hệ Thống Khôi Lỗi (Puppets / 傀儡)

Kỹ thuật luyện chế **Thiên Yêu Khôi (天妖傀)** là một trong những nhánh kỳ ngộ độc đáo nhất của *Đấu Phá Thương Khung*, giúp Tiêu Viêm sở hữu lực lượng hộ vệ bất tử không sợ đau, không sợ độc, miễn nhiễm sát thương linh hồn và đặc biệt **có thể tiến hóa cảnh giới bằng cách hấp thụ Đan Lôi / Thiên Lôi**!

### Nguyên Lý & Công Thức Luyện Chế Thiên Yêu Khôi (Thu Từ Hàn Phong / Ma Viêm Cốc — Arc 09)
* **Phân 3 Phẩm Giai Chuẩn**: **Nhân Yêu Khôi** *(Đồng)* → **Địa Yêu Khôi** *(Bạc)* → **Thiên Yêu Khôi** *(Vàng Kim → Ám Kim → Tím Ám Kim)*.
* **4 Thành Phần Bắt Buộc**:
  1. **Nhục Thân Cường Giả** *(quyết định khung xương nền tảng — tối thiểu Đấu Hoàng/Đấu Tông, càng mạnh tiềm năng càng cao)*;
  2. **Linh Hồn Cường Giả** *(xóa sạch ký ức chỉ giữ bản năng chiến đấu — chủ yếu dùng tàn hồn kẻ thù Hồn Điện)*;
  3. **Ma Hạch Cao Giai** *(trái tim cung cấp năng lượng — Thất Giai trở lên)*;
  4. **Dị Hỏa + Kim Loại Đặc Biệt + Lôi Đình Tôi Luyện** *(nung đúc nhục thân thành kim loại sống bất hoại; hấp thụ **Đan Lôi** hoặc **Hắc Ma Lôi / Cửu Huyền Kim Lôi** để thăng cấp!)*.

### Sơ Đồ & Hồ Sơ Chi Tiết Lộ Trình Khôi Lỗi Của Tiêu Viêm (100% Canon)

```mermaid
flowchart TD
    K1["1. ĐỊA YÊU KHÔI (Bạc)\n(Arc 09 · Ch.890–934)\nThi thể Địa Ma Lão Quỷ (7★ Đấu Tông)\n+ Hồn Thiết Hộ Pháp + Ma Hạch Cấp 7"]
    K1 -->|"Đỡ Ngũ Sắc Đan Lôi tại Đan Hội (Arc 12)\n+ Tôi luyện Tam Thiên Diễm Viêm Hỏa"| K2["2. THIÊN YÊU KHÔI ĐẦU TIÊN (Vàng → Ám Kim)\nChiến lực: Đấu Tôn Sơ → Trung Giai"]
    K3["3. 10 CỖ ĐỊA YÊU KHÔI THƯỢNG CỔ\n(Arc 13 · Hành lang Đan Điện Viễn Cổ Di Tích)\nTiêu Viêm xóa ấn ký thu trọn 10 cỗ (Đấu Tông Đỉnh)"]

    K2 -->|"Cùng ném vào Hư Không Lôi Trì\nTắm Hắc Ma Lôi (Arc 14 · Ch.1309–1311)"| K4["4. ĐỘI HÌNH 10+1 KIM SẮC THIÊN YÊU KHÔI\n10 cỗ lột xác thành Thiên Yêu Khôi cấp Đấu Tôn\nHợp trận / Hợp thể hóa TÍM ÁM KIM ngang 9★ Đấu Tôn!"]
    K3 -->|"Cùng ném vào Hư Không Lôi Trì\nTắm Hắc Ma Lôi (Arc 14 · Ch.1309–1311)"| K4

    K5["5. SIÊU KHÔI LỖI: BẮC VƯƠNG (北王)\n(Arc 17 · Ch.1544–1555)\nThi thể Bắc Long Vương (đã nuốt Tây-Nam Long Vương)\n+ Tắm Hắc Ma Lôi & Cửu Huyền Kim Lôi\nChiến lực: LỤC TINH ĐẤU THÁNH + Sơ Khai Linh Trí!"]
```

| Tên / Nhóm Khôi Lỗi | Hình Thái & Màu Sắc | Arc & Mốc Chương | Nguyên Liệu & Phương Thức Tạo Thành Chuẩn Canon | Thực Lực Thực Chiến Chuẩn | Chiến Tích Tiêu Biểu |
| :--- | :--- | :---: | :--- | :--- | :--- |
| **Địa Yêu Khôi** *(Cỗ #1 Sơ Khởi)* | Toàn thân **Bạc Sáng Lạnh** | **Arc 09** · Ch. `890–934` | Thi thể **Địa Ma Lão Quỷ** *(Thất Tinh Đấu Tông)* + Linh hồn **Thiết Hộ Pháp** *(Hồn Điện)* + Ma Hạch Thất Giai + Dị Hỏa dung luyện. | **Đấu Tông Trung – Cao Giai** *(nhục thân bất hoại)* | Đỡ trọn **Thất Phẩm Đan Lôi** khi Tiêu Viêm luyện *Thiên Hồn Dung Huyết Đan* (Ch. 931–934); chặn đòn tại Thiên Bắc Thành & Lôi Sơn. |
| **Thiên Yêu Khôi** *(Cỗ #1 Tiến Hóa)* | **Vàng Kim** → **Ám Kim** | **Arc 12** · Ch. `1188–1205` | Cho Địa Yêu Khôi trực tiếp đỡ **Ngũ Sắc Đan Lôi** tại Chung kết Đan Hội Trung Châu *(khi luyện Sinh Cốt Dung Huyết Đan)*, tiếp tục tôi luyện bằng #9 Tam Thiên Diễm Viêm Hỏa. | **Đấu Tôn Sơ → Trung Giai** | Giành thế chủ động cho Tiêu Viêm tại Đan Hội, chiến đấu ác liệt ở Vong Hồn Sơn Mạch và Viễn Cổ Di Tích. |
| **10 Kim Sắc Yêu Khôi** *(+ 1 Cỗ Chính → 11 Cỗ)* | **10 Kim Sắc Thiên Yêu Khôi** *(cỗ chủ hợp lực hóa **Tím Ám Kim**)* | **Arc 13** *(thu)* → **Arc 14** · Ch. `1309–1311` *(tôi luyện)* | Thu phục **10 cỗ Địa Yêu Khôi** thượng cổ tại Đan Điện Viễn Cổ Di Tích *(tạo từ Đấu Tông đỉnh phong)*; đưa cả **10+1 = 11 cỗ** vào **Hư Không Lôi Trì** tắm **Hắc Ma Lôi** biến toàn bộ thành **Kim Sắc Thiên Yêu Khôi**! Về sau dùng trận pháp hợp nhất lực lượng 10 cỗ gia trì cho cỗ chủ hóa **Tím Ám Kim**. | Từng cỗ: **Đấu Tôn Sơ–Trung Giai**<br>Hợp trận / Hóa Tím: **Cửu Tinh Đấu Tôn Đỉnh Phong!** | Đánh bật cường giả Hồn Tộc bật Tộc Văn, hỗ trợ hộ giá tại Cổ Giới, Mãng Hoang Cổ Vực và Tinh Vẫn Các. |
| **Bắc Vương (北王)** *(Siêu Khôi Lỗi Đấu Thánh)* | **Hắc Kim Long Lân & Kim Lôi Văn** | **Arc 17** · Ch. `1544–1555` | Thi thể **Bắc Long Vương** *(3★ Đấu Thánh hậu kỳ đã dùng Hóa Long Ma Trận nuốt sống Tây & Nam Long Vương đẩy lực chiến lên 6★ Đấu Thánh, bị Tiêu Viêm thiêu chết tại Đông Long Đảo lần 2)* + tôi luyện **Hắc Ma Lôi & Cửu Huyền Kim Lôi** tại Hư Không Lôi Trì (`Ch.1555`)! | **Lục Tinh Đấu Thánh!** *(Nhục thân Thái Hư Cổ Long + Sơ khai linh trí)* | Đỉnh cao Khôi Lỗi Thuật toàn truyện! Trấn giữ tiền tuyến tại **Dược Giới**, **Táng Thiên Sơn Mạch** và tử thủ cùng Liên Quân Trung Châu chống quân Hồn Tộc trong **Song Đế Chi Chiến (Arc 19)**! *(Đính chính: KHÔNG phải xác vô danh trong Yêu Hỏa Không Gian và KHÔNG lên tới Cửu Tinh Đấu Thánh!)* |
| *(Tham chiếu)* **5 Cỗ Bán Thánh Khôi Lỗi** | Tượng cổ Bồ Đề tràn ngập tử khí | **Arc 15** · Ch. `1415–1418` | Các cường giả Bán Thánh cổ đại bị **Bồ Đề Cổ Thụ** luyện hóa làm hộ vệ thủ hộ Cổ Thụ tại Mãng Hoang Cổ Vực. | **Bán Thánh** *(Sơ–Cao Cấp — KHÔNG gọi là "Ngũ Tinh Bán Thánh"!)* | Tạo thành bức tường phòng vệ kinh hoàng thử thách quần hùng Viễn Cổ Bát Tộc & Tiêu Viêm. |

---

## 3.5. Tầng 2 — Điểm Chạm & Trải Nghiệm Người Chơi MMO (`DauPhaMMO`) Cho Trang Bị, Dược Đỉnh & Khôi Lỗi

* **Hệ Thống Vũ Khí & Trọng Khí Khổ Tu (Safe / Wilderness Training)**:
  * Trong tuyến *Ký Ức Viêm Đế*, người chơi sử dụng **Huyền Trọng Xích** nguyên bản với đúng 2 trạng thái **Phong Ấn Áp Chế** (`-Tốc độ`, `+EXP Tu Luyện & Độ Thông Thạo`) và **Giải Phong Bùng Nổ** (`+Tốc độ & Chí Mạng đột biến`).
  * Trong thế giới mở MMO, cơ chế *"Vũ Khí Áp Chế Diễm Vẫn"* được mở rộng cho mọi hệ vũ khí (*Trọng Xích · Trường Kiếm · Chiến Đao · Cự Phủ · Trường Thương*), cho phép người chơi tự chọn bật tắt Chế Độ Khổ Tu khi cày quái dã ngoại hoặc tháo chốt bùng nổ trong PvP / Boss Raid!
* **Hệ Thống Nghề Luyện Dược & Tranh Bá Dược Đỉnh (Safe Alchemy Hub + Contest Auction)**:
  * **Quy chuẩn tôn trọng Thiên Đỉnh Bảng Canon**: Chỉ 4 tôn danh đỉnh Canon (`#7 Thánh Diệu`, `#8 Hắc Ma`, `#11 Sơn Dung`, `#13 Vạn Thú`) mới được mang danh hiệu **Thiên Đỉnh Bảng** *(chỉ xuất hiện dưới dạng Ký Ức Truyền Thừa / Đỉnh Công Hội Tối Cao / Sự Kiện Mùa Giải)*; các lò đan người chơi tự rèn mua bán trên thị trường MMO được đặt hệ phẩm cấp riêng (**Phàm Đỉnh → Linh Đỉnh → Huyền Đỉnh → Địa Đỉnh → Thánh Đỉnh**) để không bịa đặt đè lên 9 ô khuyết danh của Thiên Đỉnh Bảng!
  * **Vòng Lặp Đan Hội & Độ Đan Lôi Co-op**: Khi một Luyện Dược Sư Thất/Bát/Cửu Phẩm trên server khai lò tại *Quảng Trường Thánh Đan Thành* hay *Đỉnh Núi Tinh Vẫn*, toàn khu vực chuyển sang **Sự Kiện Độ Đan Lôi Mở** — chủ lò có thể thuê tổ đội chiến đấu hoặc thả **Khôi Lỗi** ra hộ pháp đỡ sét đổi lấy chia thưởng đan dược & điểm rèn **Lôi Văn**!
* **Hệ Thống Luyện Khôi Lỗi (Free PK Material Hunt + Hư Không Lôi Trì Co-op Trial)**:
  * Người chơi mở khóa nghề phụ **Khôi Lỗi Sư** sau khi hoàn thành tuyến nhiệm vụ *Ma Viêm Cốc (Arc 09)*, thu thập 4 nguyên liệu (*Hài Cốt Boss Phó Bản + Tàn Hồn Hồn Điện + Ma Hạch Cao Giai + Tinh Kim*) để đúc **Nhân Yêu Khôi → Địa Yêu Khôi → Thiên Yêu Khôi**.
  * Bản đồ nguy hiểm cao **Hư Không Lôi Trì (`High-Hazard PvPvE Zone`)** trở thành điểm nóng tranh đoạt bãi tắm **Hắc Ma Lôi** để sạc tiến hóa Khôi Lỗi cho bang hội và người chơi Endgame!
  * **Bắc Vương** giữ nguyên vị thế **Thần Thú Khôi Lỗi Huyền Thoại Độc Bản** xuất hiện trong tuyến Ký Ức Arc 17–19 và vai trò NPC Đồng Minh Raid Boss tại chiến trường *Táng Thiên Sơn Mạch / Song Đế Chi Chiến*.

---

# PHẦN IV: BẢNG ĐỐI CHIẾU SOÁT LỖI CANON TOÀN DIỆN (AUDIT REPORT)

Phần này tổng hợp **toàn bộ sai lệch, nâng/hạ phẩm cấp, gán nhầm nguồn gốc và yếu tố tự chế ngoài nguyên tác** đã được kiểm chứng khi đối chiếu trực tiếp 5 file dữ liệu & tài liệu cũ của dự án:
1. [skills.json](file:///e:/Project/DauPhaMMO/data/skills.json)
2. [equipment.json](file:///e:/Project/DauPhaMMO/data/equipment.json)
3. [Kho_Cong_Phap_Va_Dau_Ky.md](file:///e:/Project/DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/Kho_Cong_Phap_Va_Dau_Ky.md)
4. [Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md](file:///e:/Project/DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md)
5. [He_Thong_Luyen_Dan_Va_Duoc_Dinh.md](file:///e:/Project/DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/He_Thong_Luyen_Dan_Va_Duoc_Dinh.md)

---

## 4.1. Soát Lỗi Canon Chi Tiết — `skills.json` (`e:\Project\DauPhaMMO\data\skills.json`)

| ID / Dòng Trong `skills.json` | Nội Dung Cũ Đang Sai Lệch | Chuẩn Nguyên Tác (100% Canon) | Mức Độ |
| :--- | :--- | :--- | :---: |
| `toai_thach_chuong` *(L5–21)* | Ghi **Hoàng Giai Trung Cấp**, mở khóa do *"Bái sư Dược Lão tại Vách Đá Hậu Sơn"*. | **Hoàng Giai Đê Cấp**; là đấu kỹ phổ thông của Tiêu Gia Tiêu Viêm tự đọc từ Ch. 16 và dùng hạ Tiêu Khắc ở Ch. 33 *(không phải Dược Lão dạy)*! | **Trung bình** |
| `bao_bo` *(L23–39)* | Ghi **Hoàng Giai Cao Cấp**, *"Mua tại Phòng Đấu Giá Nhã Phi (85 Kim Tệ)"* ở Chương 01. | **Huyền Giai Trung Cấp**; là quà chia tay của **Vân Chi (Vân Vận)** tặng tại Ma Thú Sơn Mạch (**Arc 02, Ch. 141–142**)! | **Cao** |
| `hap_xuy_chuong` *(L41–57)* | Gộp 2 chiêu và ghi *"Mua đấu giá tại Phòng Đấu Giá Mễ Đặc Nhĩ"*. | Là 2 chiêu riêng cùng **Huyền Giai Đê Cấp**: **Hấp Chưởng** từ mảnh *Hắc Thiết Phiến* mua ở sạp cũ Phường Thị Tiêu Gia (Ch. 13–14); **Xuy Hỏa Chưởng** do Dược Lão truyền trực tiếp! | **Cao** |
| `su_tu_ngam` *(L59–76)* | Ghi *"Sư Tử Ngâm — Huyền Giai Trung Cấp — Thạch Thất Trái Huyền Nhai Sơn Động (Hạ Thạch Khôi)"*. | **Sai hoàn toàn 3 điểm**: Tên chuẩn là **Cuồng Sư Ngâm (Huyền Giai Cao Cấp)**, không có Thạch Khôi ở Huyền Nhai Sơn Động, và quyển trục này rơi vào tay **Mục Xà** — Tiêu Viêm **KHÔNG học**! | **Rất Nghiêm Trọng** |
| `bat_cuc_bang` *(L78–94)* | Ghi *"Đánh bại Tiêu Ninh tại Lễ Thành Niên Tiêu Gia"*. | Do **Dược Lão** truyền và rèn bằng thước gỗ trên Hậu Sơn **SAU** khi Tiêu Viêm lên Đấu Giả & chọn Phần Quyết (**Ch. 67–72**). | **Trung bình** |
| `luc_hop_du_than_xich` *(L96–112)* | Hạ thành **Địa Giai Đê Cấp**, đặt ở *"Chương 01 — Hạ [BOSS] Gia Liệt Áo"*. | **Địa Giai Trung Cấp** (3 tầng: Liệt Hỏa → Du Thân Hỏa → Lục Hợp Hỏa); mua tại **Đấu Giá Hắc Hoàng Tông (Hắc Hoàng Thành)** ở **Arc 09, Ch. 838–847** — chênh lệch tới gần **800 chương**! | **Rất Nghiêm Trọng** |
| `diem_phan_phe_lang_xich` *(L114–131)* | Ghi *"Gặp Tiểu Y Tiên tại Vạn Dược Trai"*. | Do **Dược Lão** truyền ở Ch. 122 trong quá trình khổ tu tại Ma Thú Sơn Mạch *(sau khi rời Vạn Dược Trai/Huyền Nhai Sơn Động)*, không phải gặp Tiểu Y Tiên là có. | **Thấp – Trung bình** |
| `thien_hoa_tam_huyen_bien` *(L151–168)* | Đặt Sơ Biến ở *"Chương 02 — Đánh bại Mục Xà tại Thác Nước Nghìn Trượng"*; Nhị Biến ở *"Sinh Tử Môn Gia Mã Đế Đô"* *(L339–356)*. | **Đệ Nhất Biến** do Dược Lão truyền sau Nhị Thượng Vân Lam Sơn (**Arc 05, Ch. 367**); **Đệ Nhị & Đệ Tam Biến** đều học tại **Phần Viêm Cốc** (**Arc 11, Ch. 1055–1062**). Không có trận Mục Xà ở Thác Nước Nghìn Trượng! | **Rất Nghiêm Trọng** |
| `lac_doc_am_chuong` *(L170–186)* | Ghi là Đấu Kỹ cố định *"Huyền Giai Đỉnh · Độc Ấn"*. | Chỉ là ứng dụng tạm thời nén dư **Lạc Độc** rút từ Nạp Lan Kiệt thành *Lạc Độc Ấn*, không phải bí tịch Huyền Giai cố định. | **Thấp** |
| `de_an_quyet` / `phien_hai_an` / `de_an_co_de_an` *(L244–261, 320–337, 377–394)* | (1) Khai Sơn Ấn cho Huân Nhi tặng ở Ch.05 Ngoại Viện; (2) Ghi sai tên Ấn thứ 4 là **"Nhân Hoàng Ấn"**! | (1) Huân Nhi trao 2 ấn đầu khi chia tay rời **Nội Viện Già Nam** (**Arc 07–08, Ch. 581–585**), trao 3 ấn cuối tại **Diệp Thành** (**Arc 11, Ch. 1106**); (2) Tên chuẩn Ấn thứ 4 là **Yên Thiên Ấn (湮天印)**! | **Cao** |
| `hoa_lien_phan_than` *(L263–280)*, `dai_liet_phach_quan` *(L282–299)*, `luu_ly_lien_tam` *(L301–318)*, `kinh_hon_chuong` *(L415–432)* | 4 kỹ năng **tự chế / sai chủ sở hữu**: Tô Thiên tặng Thiên Giai *Hỏa Liên Phân Thân*; Liễu Kình tặng *Đại Liệt Phách Quan Trảo*; tự chế *Lưu Ly Liên Tâm Ấn* & *Kinh Hồn Chưởng* (nổ Trắc Hồn Bi đạt Linh Cảnh Đỉnh). | Hoàn toàn **phi nguyên tác**: Không có *Hỏa Liên Phân Thân* hay *Kinh Hồn Chưởng*; Liễu Kình KHÔNG tặng *Đại Liệt Phách Quan Trảo*; tại Bia Trắc Hồn Tiêu Viêm mới đạt **Linh Cảnh Sơ Kỳ** và Hồn Kỹ chuẩn học ở Đan Tháp là **Hồn Thủ Ấn (Huyền Giai Cao Cấp)**! | **Rất Nghiêm Trọng** |
| `tam_thien_loi_huyen_than` *(L434–451)* | Ghi *"Thánh Đan Quảng Trường: Đoạt Quán Quân Đan Hội Trung Châu"*. | Là trấn các chi bảo **Phong Lôi Các**, đoạt từ **Thẩm Vân** + Linh Hồn Tàn Ấn phân thân **Phí Thiên** tại Bắc Vực (**Arc 10, Ch. 966–982**) — hoàn toàn không liên quan Đan Hội! | **Rất Nghiêm Trọng** |
| `hoang_tuyen_chuong` *(L529–546)* | Gộp Hoàng Tuyền Chỉ & Chưởng chung bậc *Thiên Giai Trung Cấp*. | Tách chuẩn: **Hoàng Tuyền Chỉ = Thiên Giai Đê Cấp**, **Hoàng Tuyền Chưởng = Thiên Giai Trung Cấp**, **Hoàng Tuyền Thiên Nộ = Thiên Giai Cao Cấp**. | **Trung bình** |
| `phat_no_luan_hoi` *(L567–584)* | Ghi *"Công phá Pháo Đài Nhân Điện: Nghịch chuyển 4 Dị Hỏa chém Phó Điện Chủ"*. | Sáng tạo tại **Tinh Vẫn Giới** khi vừa đột phá **Nhất Tinh Đấu Thánh** phá **Minh Hà Minh** diệt **Thiên Minh Lão Yêu** (**Arc 15, Ch. 1439**), trước trận Nhân Điện! | **Cao** |
| `de_hon_phap_tuong` *(L606–624)* | Ghi đột phá Đế Cảnh Linh Hồn tại *"Táng Thiên Sơn Mạch"*. | Đột phá Đế Cảnh Linh Hồn tại **Thiên Mộ Tầng 3 lần 2** nhờ Tiên Tổ **Tiêu Huyền** đốt sạch tàn hồn (**Arc 17–18, Ch. 1596–1601**), rồi mới dùng Đế Cảnh Linh Hồn đi đánh Táng Thiên Sơn Mạch! | **Rất Nghiêm Trọng** |
| `van_hoa_phan_thuong_khung` *(L626–701)* & 3 chiêu cuối | Lặp đi lặp lại **"23 Dị Hỏa / 23 Cột Lửa / 23 Sắc"** và hồi máu bằng *Sinh Linh Chi Diễm*. | Dị Hỏa Bảng có 23 hạng nhưng **#1 Đế Viêm là hợp thể của đúng 22 ngọn Dị Hỏa (`#2–#23`)** → **Dị Hỏa Quảng Trường có 22 cột đá**, **Dị Hỏa Hằng Cổ Xích** ngưng tụ từ **22 Dị Hỏa**! | **Cao** |
| **Kỹ năng Canon bị THIẾU** | Thiếu hoàn toàn **4 tuyệt học trụ cột nguyên tác** của Tiêu Viêm! | Cần bổ sung vào danh mục chuẩn: **(1) Ngũ Luân Ly Hỏa Pháp** (Địa Cao, Thiên Hỏa Tôn Giả), **(2) Kim Cương Lưu Ly Thân** (Thiên Đê luyện thể), **(3) Chân·Lộng Diễm Quyết / Hóa Sinh Hỏa** (Địa Trung), **(4) Hồn Thủ Ấn & Thái Nhất Hồn Quyết**! | **Rất Nghiêm Trọng** |

---

## 4.2. Soát Lỗi Canon Chi Tiết — `equipment.json` (`e:\Project\DauPhaMMO\data\equipment.json`)

| ID / Nhóm Trong `equipment.json` | Nội Dung Cũ Đang Sai Lệch | Chuẩn Nguyên Tác (100% Canon) | Mức Độ |
| :--- | :--- | :--- | :---: |
| `ring_cot_viem_gioi` *(L756)* & `ring_cot_viem_ton_gioi` *(L1314)* | Đặt tên nhẫn Dược Lão là **"Cốt Viêm Giới / Cốt Viêm Tôn Giới"**. | Nguyên tác không có tên *Cốt Viêm Giới* — chỉ gọi là **Hắc Giới Chỉ / Cổ Giới** của Dược Trần. | **Trung bình** |
| `caul_hai_tam_dinh` *(L1196)* & `caul_thien_dinh_dan_thap` *(L1453)* | (1) Ghi đoạt *"Hải Tâm Đỉnh (Lục Phẩm)"* từ Hàn Phong; (2) Ghi *"Vạn Thú Thánh Đỉnh"* là phần thưởng Quán Quân Đan Hội Trung Châu! | **Đảo lộn hoàn toàn**: Chiếc đỉnh đoạt từ **Hàn Phong** ở Arc 08 chính là **#13 Vạn Thú Đỉnh (Thiên Đỉnh Bảng)**! Không hề tồn tại *"Hải Tâm Đỉnh"*, và Đan Hội Trung Châu KHÔNG thưởng Vạn Thú Đỉnh! | **Rất Nghiêm Trọng** |
| `caul_xich_duong_dinh`, `caul_song_long_huyet_dinh`, `caul_ban_thanh_tinh_than_dinh`, `caul_thien_phu_thanh_dinh`, `caul_duoc_de_bach_kim_dinh` | 5 Dược Đỉnh **tự chế hoàn toàn** ngoài nguyên tác; thiếu **#11 Sơn Dung Đỉnh** (Đường Chấn). | Toàn bộ chỉ được gắn nhãn là *Dược Đỉnh Mở Rộng Gameplay MMO* (không gắn mác nguyên tác); bổ sung hồ sơ chuẩn 4 danh đỉnh Canon (`#7 Thánh Diệu, #8 Hắc Ma, #11 Sơn Dung, #13 Vạn Thú`). | **Cao** |
| `pend_kim_viem_ho_hon_ngoc` *(L957)* & `pend_loi_de_to_phu_an` *(L1832)* | Tự chế *Kim Viêm Hộ Hồn Ngọc* hồi sinh ở Gia Mã; tự chế *Lôi Đế Tổ Phù Ấn* crossover **Võ Tổ Lâm Động & Mục Trần** ngay trong tiến trình chính. | **Phi nguyên tác**: Không có ngọc hồi sinh tại Gia Mã; tại thời điểm kết thúc *Đấu Phá Thương Khung*, Mục Trần thậm chí chưa ra đời — các yếu tố *Đại Thiên Thế Giới* chỉ thuộc Phiên Ngoại hậu truyện, không gộp vào trang bị chính truyện! | **Cao** |
| `wing_hac_diem_tu_van_duc` *(L1072)*, `wing_dap_hu_khong_anh` *(L1411)*, `wing_tinh_lien_song_phung_duc` *(L1667)*, `wing_van_hoa_thai_so_duc` *(L1808)* | Quá nhiều cánh tự chế và ghi sai *23 sắc cầu vồng*; đặt *Thiên Yêu Hoàng Cốt Dực* sớm tại set Viêm Minh Đấu Hoàng *(L1291)* trước khi lột xác ở Lôi Sơn. | Chuẩn Canon chỉ có chuỗi: **Ưng Chi Dực / Tử Vân Dực (Arc 02)** → **Đấu Khí Hóa Dực (Arc 08)** → **Thiên Yêu Hoàng Cốt Dực** *(lấy xác ở Arc 09, lột xác thực sự tại Lôi Sơn Arc 10 Ch. 1034–1035)*. | **Trung bình – Cao** |
| **Trang Bị Canon cực lớn bị THIẾU** | **Thiếu hoàn toàn Long Hoàng Cổ Giáp** (chí bảo do Tử Nghiên ban tặng ở Đông Long Đảo Arc 14)! | Phải bổ sung **Long Hoàng Cổ Giáp** (Ô Giáp/Nội Giáp Endgame) kèm cốt truyện *Long Hoàng Bản Nguyên Tinh Huyết* nối thẳng sang Thiên Mộ Hoán Huyết! | **Rất Nghiêm Trọng** |
| `wpn_di_hoa_hang_co_xich` *(L1744)* | Ghi *"Thần Binh 23 Dị Hỏa"*. | Đính chính chuẩn thành **22 Dị Hỏa (`#2–#23`) hợp thành `#1 Đế Viêm`**! | **Trung bình** |

---

## 4.3. Soát Lỗi Canon Chi Tiết — Bộ 3 Tài Liệu Cũ (`DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/`)

| File Tài Liệu Cũ | Sai Lệch Nghiêm Trọng Phát Hiện | Hiệu Đính Chuẩn Nguyên Tác |
| :--- | :--- | :--- |
| [Kho_Cong_Phap_Va_Dau_Ky.md](file:///e:/Project/DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/Kho_Cong_Phap_Va_Dau_Ky.md) | • **Toái Thạch Chưởng** nâng sai lên *Hoàng Cao* (L80, 111) và ghi dùng hạ Tiêu Ninh (thực tế hạ Tiêu Khắc ở Ch. 33).<br>• **Hấp Chưởng** ghi mua ở Mễ Đặc Nhĩ (L118).<br>• **Lục Hợp Du Thân Xích** hạ thành *Địa Đê* và nhét vào Tàng Thư Các Già Nam (L87, 155).<br>• **Diễm Phân Phệ Lãng Xích** đẩy muộn sang Ch. 4 Vân Lam Tông (L88, 160).<br>• **Đế Ấn Quyết** ghi sai Ấn 4–5 là *"Yểm Nhật Ấn & Cổ Đế Kính"* (L187–188).<br>• **Hoàng Tuyền Tam Tuyệt** gắn sai mốc Ch. 9 thay vì Arc 16.<br>• **Tự bịa** *"Kim Đế Phần Thiên Trảm"* và cho Tiêu Viêm học *"Đại Tịch Diệt Chỉ"* (L98, 207).<br>• **Phật Nộ Luân Hồi** ghi sáng tạo ở Tứ–Ngũ Tinh Đấu Thánh (L230).<br>• **Linh Hồn Pháp Tướng** ghi sai *"hấp thu Bản Nguyên Thôn Linh Tộc / Hoàng Tuyền"* (L238).<br>• **Dị Hỏa Hằng Cổ Xích** ghi sai *23 Dị Hỏa* (L244).<br>• **Bỏ sót** *Bạo Bộ, Ngũ Luân Ly Hỏa Pháp, Kim Cương Lưu Ly Thân, Hồn Thủ Ấn, Thái Nhất Hồn Quyết*. | • *Toái Thạch Chưởng* = **Hoàng Đê** (hạ Tiêu Khắc Ch. 33).<br>• *Hấp Chưởng* = sạp đồ cũ Phường Thị Tiêu Gia.<br>• *Lục Hợp Du Thân Xích* = **Địa Trung**, mua ở Đấu Giá Hắc Hoàng Tông (Arc 09).<br>• *Diễm Phân Phệ Lãng Xích* = Ch. 122 Ma Thú Sơn Mạch.<br>• *Đế Ấn Quyết* = **Khai Sơn · Phiên Hải · Phúc Địa · Yên Thiên · Cổ Đế Ấn**.<br>• Xóa *Kim Đế Phần Thiên Trảm*, không cho Tiêu Viêm học *Đại Tịch Diệt Chỉ*.<br>• *Phật Nộ Luân Hồi* = sáng tạo lúc lên **Nhất Tinh Đấu Thánh** (Ch. 1439).<br>• *Đế Cảnh Linh Hồn* = **Thiên Mộ Tầng 3 lần 2** nhờ Tiên Tổ **Tiêu Huyền**.<br>• *Hằng Cổ Xích* = **22 Dị Hỏa** (`#1 Đế Viêm`). |
| [Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md](file:///e:/Project/DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/Trang_Bi_Nap_Gioi_Va_Khoi_Loi.md) | • **Đổi tên sai hoàn toàn** *Thiên Yêu Hoàng Cốt Dực* thành **"Thiên Nhạn Cửu Hành Dực"** (L11, 24, 89–90).<br>• **Hải Tâm Nội Giáp** ghi sai do *"Gia Hình Thiên / Hải Ba Đông tặng ở Ch. 4–6"* (L104).<br>• **Huyền Trọng Xích** rèn 10 bậc + 4 rãnh Ma Hạch (L48–77) — là cơ chế RPG tự chế, không phải nguyên tác.<br>• **8 Mảnh Đà Xá Cổ Đế Ngọc** bịa thành Tiêu Viêm sưu tập đủ 8 mảnh đeo ô 6 tăng `+35% chỉ số` (L168–180).<br>• **Địa Ma Lão Quỷ** ghi nhầm là *Đấu Tông đỉnh phong* (L137) thay vì *Thất Tinh Đấu Tông*.<br>• **Bắc Vương** ghi nhầm đạt tới *Cửu Tinh Đấu Thánh / nhục thân Bán Đế* và dùng *Hắc Ma Lôi Cửu Phẩm* (L154, 296).<br>• Gọi nhẫn đen Dược Lão là *Cốt Viêm Giới*. | • Chuẩn hóa tên **Thiên Yêu Hoàng Cốt Dực** (bỏ tên *Thiên Nhạn Cửu Hành Dực*).<br>• **Hải Tâm Giáp** do **Vân Chi (Vân Vận)** tặng ở Arc 02 (Ch. 141–142).<br>• Tách rõ nâng cấp Xích / khảm Ma Hạch là lớp Gameplay MMO, không phải lore Canon.<br>• 7/8 mảnh Cổ Đế Ngọc bị Hồn Tộc gom trước, Tiêu Viêm tự trao mảnh #8 đổi cha Tiêu Chiến (Ch. 1604).<br>• **Địa Ma Lão Quỷ** = **Thất Tinh Đấu Tông**.<br>• **Bắc Vương** = thi thể Bắc Long Vương + **Hắc Ma Lôi & Cửu Huyền Kim Lôi** tại Hư Không Lôi Trì (Arc 17 Ch. 1555) → chiến lực **Lục Tinh Đấu Thánh**! |
| [He_Thong_Luyen_Dan_Va_Duoc_Dinh.md](file:///e:/Project/DauPhaThuongKhung/docs/04_Dau_Ky_Cong_Phap_Va_Trang_Bi/He_Thong_Luyen_Dan_Va_Duoc_Dinh.md) | • **LỖI NẶNG NHẤT VỀ THIÊN ĐỈNH BẢNG (L102–118)**: Bịa ra **10 cái tên sơn trại** cho Thiên Đỉnh Bảng (*Phong Lôi, Hải Hồn, Lôi Ngục, Thiên Diễn, Huyền Hoàng, Thánh Linh, Vạn Thọ, Thần Nông, Hư Vô, Hỗn Nguyên Đế Đỉnh*)!<br>• Xếp sai **Vạn Thú Đỉnh** lên `#12` (chuẩn `#13`); xếp sai **Sơn Dung Đỉnh** lên `#10` và gán nhầm cho **Mộ Cốt** (chuẩn `#11` của **Đường Chấn**)!<br>• Ghi sai lịch sử **#8 Hắc Ma Đỉnh** là *"Thu hồi vĩnh viễn từ Hàn Phong ở Chương 7"* (L111).<br>• Sai phụ phẩm/công dụng nhiều đan dược: *Tụ Khí Tán* ghi Nhất→Tứ Phẩm (chuẩn cố định Tứ Phẩm), *Phục Linh Tử Đan* hạ thành Tứ Phẩm (chuẩn Lục Phẩm, còn giải phong ấn Hải Ba Đông là Lục Phẩm Phá Ách Đan!), *Hỏa Bồ Đan* ghi sai là luyện hóa Ma Độc Ban (chuẩn dùng cứu Đường Hỏa Nhi, còn Ma Độc Ban do Huân Nhi dùng #4 Kim Đế hóa giải!), *Lôi Kiếp Đan* biến thành lựu đạn ném nổ `6,000% SOUL` (chuẩn là Cửu Phẩm Huyền Đan Tiêu Viêm uống đột phá Thất Tinh Đấu Thánh!). | • Chỉnh chuẩn 100% **Thiên Đỉnh Bảng**: Chỉ công nhận 4 danh đỉnh có tên Canon (**#7 Thánh Diệu Đỉnh** tiền truyện, **#8 Hắc Ma Đỉnh** của Dược Trần, **#11 Sơn Dung Đỉnh** của Đường Chấn, **#13 Vạn Thú Đỉnh** đoạt từ Hàn Phong); giữ nguyên 9 vị trí còn lại là **Khuyết Danh**!<br>• Khôi phục đúng lai lịch **Hắc Ma Đỉnh** luôn thuộc về Dược Lão (Hàn Phong giữ Vạn Thú Đỉnh).<br>• Đồng bộ toàn bộ phẩm cấp và công dụng đan dược với 20 Arc Cốt Truyện Chuẩn và Từ Điển Đan Dược. |

---

## 4.4. Quy Chuẩn Kiến Trúc Tách Lớp Cho Đội Ngũ `DauPhaMMO` (Canon Lore vs Gameplay Adaptation)

Để phát triển một tựa game MMORPG có chiều sâu cày cuốc lâu dài mà **tuyệt đối không phản bội nguyên tác**, mọi tính năng liên quan tới Công Pháp, Đấu Kỹ, Trang Bị, Dược Đỉnh và Khôi Lỗi trong `DauPhaMMO` cần tuân thủ **3 Nguyên Tắc Vàng**:

1. **Bất Khả Xâm Phạm Ở Tuyến Ký Ức (`Memory Campaign — Canon Tier`)**: Toàn bộ tên gọi, phẩm cấp, chương mốc mở khóa, chủ sở hữu và chiến tích của *Phần Quyết, 24 Đấu Kỹ/Hồn Kỹ Tiêu Viêm, Huyền Trọng Xích, Hải Tâm Giáp, Long Hoàng Cổ Giáp, 4 Danh Đỉnh Thiên Đỉnh Bảng, Địa/Thiên Yêu Khôi & Bắc Vương* phải giữ **chuẩn 100% theo Từ Điển này** — loại bỏ sạch mọi chiêu bịa (*Sư Tử Ngâm, Hỏa Liên Phân Thân, Kinh Hồn Chưởng, Kim Đế Phần Thiên Trảm*), sửa lại các tên sai (*Yên Thiên Ấn, Thiên Yêu Hoàng Cốt Dực, Hắc Giới Chỉ*), và sửa con số **22 Dị Hỏa hợp thành `#1 Đế Viêm`**.
2. **Đặt Nhãn Minh Bạch Ở Lớp Mở Rộng MMORPG (`Open World Progression — MMO Tier`)**: Các cơ chế cần thiết cho kinh tế MMORPG (như nhiều loại vũ khí/giáp cho người chơi đa phái, nhiều bậc Dược Đỉnh chế tác từ Phàm → Thánh, hệ thống khảm Ma Hạch rèn đồ hay tự luyện Nhân/Địa/Thiên Yêu Khôi) phải được đặt tên thuộc **hệ sinh thái đại lục mở rộng** — tuyệt đối **không điền bừa tên vào 9 ô khuyết danh của Thiên Đỉnh Bảng** và **không làm sai lệch cốt truyện gốc của nhân vật chính**.
3. **Đồng Bộ Hai Chiều Với 20 Arc Cốt Truyện**: Mọi nhiệm vụ nhận kỹ năng, phụ bản săn bí tịch, đấu giá trường (*Mễ Đặc Nhĩ · Bát Phiến Môn · Hắc Hoàng Thành · Không Gian Giao Dịch Hội*) và bãi rèn (*Thiên Phần Luyện Khí Tháp · Hư Không Lôi Trì · Hoàng Tuyền Huyết Đàm*) đều tra cứu trực tiếp theo bảng chỉ mục chương & Arc của Từ Điển này để bảo đảm mạch truyện xuyên suốt từ **Chương 1 (Ô Thản Thành)** tới **Chương 1648 (Ngũ Đế Phá Không)** không còn bất kỳ mâu thuẫn nào!
