# BÁO CÁO MÔ PHỎNG & CÂN BẰNG ĐƯỜNG CONG EXP / HP / ATK — CANON EXPANSION V2.0 (12 CẢNH GIỚI · QUYỂN I → V)

- **Agent phụ trách:** P1-C (Mô Phỏng & Cân Bằng Hệ Số Chiến Đấu / Tiến Trình 12 Cảnh Giới)
- **Phạm vi chỉnh sửa (10 tệp JSON):**
  - `data/canon_expansion/enemies/vol1_enemies.json` → `vol5_enemies.json` *(chỉ hiệu chỉnh 5 trường số: `max_hp`, `atk`, `def`, `exp_reward`, `gold_reward`; giữ nguyên 100% ID, sprite, drops, gear_pool, cấu trúc)*
  - `data/canon_expansion/quests/vol1_quests.json` → `vol5_quests.json` *(chỉ hiệu chỉnh `reward_exp`, `reward_gold` trên `main_quests`, `bounties`, `arcs`; giữ nguyên 100% quest ID, mode, NPC, dialogue)*
- **Không chỉnh sửa:** Toàn bộ `.gd` và `maps/*.json` được giữ nguyên 100%.

---

## 1. Tóm Tắt Kết Quả Kiểm Định (Executive Summary)

| Hạng Mục Kiểm Định | Trước Khi Cân Bằng (Baseline) | Sau Khi Cân Bằng (V2.0) | Mục Tiêu Chuẩn | Kết Quả |
|---|---:|---:|---:|---|
| **Tỷ lệ đạt chuẩn TTK & Sát thương (130 Quái/Boss)** | `0 / 130` (0.0%) | **`130 / 130` (100.0%)** | 100% | **PASS** |
| **Kiểm định chéo 6 Hệ × 2 Mốc Stage (`min(5,max)` & `stage=5`)** | `0 / 1,560` (0.0%) | **`1,560 / 1,560` (100.0%)** | 100% | **PASS** |
| **TTK Quái thường (`mob`, 51 con)** | `0.0 – 1.3s` (bốc hơi 1 đòn) | **`3.6 – 5.6s`** | `3.0 – 7.0s` | **PASS** |
| **TTK Tinh Anh (`elite`, 20 con)** | `0.1 – 2.6s` | **`10.4 – 12.4s`** | `8.0 – 15.0s` | **PASS** |
| **TTK Boss (`story_boss` + `world_boss`, 59 con)** | `0.2 – 4.1s` | **`24.0 – 44.5s`** | `20.0 – 50.0s` | **PASS** |
| **Quái/Boss bị "gãi ngứa" (`net_dmg ≤ 3 HP`)** | `125 / 130` (96.2%) | **`0 / 130` (0.0%)** | 0 | **PASS** |
| **Độ nguy hiểm Raw ATK / Max HP người chơi cùng cảnh giới** | `0.1% – 5.3%` | **`6.8% – 15.5%`** | `≤ 18.0%` | **PASS** |
| **Đòn đặc biệt Boss Phase 2 Hazard (`1.85× ATK`, sau DEF)** | `≤ 3 dmg` (R2–R12) | **`16.2% – 26.8% HP`** | Không one-shot | **PASS** |
| **Tích lũy EXP R1 → R12 (Q1..Q170, Q+KM+B4× / 146.35M)** | `15.80M` (**10.8%**) | **`138.44M` (94.6%)** | ~85–100% + cày nhẹ | **PASS** |
| **Số Ủy Thác cần thêm trên toàn trình 180 NV (kèm Dị Hỏa)** | Hàng trăm lượt | **`0 – 2 Ủy Thác` / cảnh giới** | Đúng nhịp `reach_realm` | **PASS** |
| **Kiểm tra cú pháp JSON & bảo toàn schema (10/10 file)** | — | **10/10 sạch, `0` lỗi drift** | 0 lỗi | **PASS** |

### Chẩn đoán 4 lỗi nghiêm trọng ở Baseline (Trước khi cân bằng)
1. **Lạm phát lực chiến người chơi vs Quái bị tụt hậu cấp số nhân:** Công thức `PlayerProfile.recalc_stats()` + `realms.json` nhân chỉ số người chơi ~`2.1×–2.3×` mỗi Đại Cảnh Giới, cộng thêm `skills.json` có hệ số `atk_ratio` nhảy từ `1.6–3.0×` (R1) lên `19.5–42.0×` (R10–R12). Trong khi đó `max_hp` Boss Quyển V chỉ dừng ở `1.15M–3.5M` (so với DPS R11–R12 là `3.18M–13.18M/s`), khiến **100% quái & Boss Quyển III–V chết trong `0.04s – 0.8s`**!
2. **Hiện tượng "3 sát thương" (`TICKLE`):** Công thức giảm thương người chơi ở `zone_combat_sim.gd:1772` là `max(3.0, raw_dmg - player.def * 0.35)`. Ở R2–R12, `0.35 * player.def` đạt `38 → 40,265`, lớn hơn `atk` của **125/130 quái & boss** (ví dụ Boss cuối `Hồn Thiên Đế` chỉ có `ATK = 3,950` so với ngưỡng giáp `40,265` → đánh trúng Viêm Đế mất đúng **3 HP**!).
3. **Đứt gãy đường cong EXP ở Quyển II–V (từ R5 → R12):** Tổng EXP cần theo `data/realms.json` (từ R1 Đoạn 3 → R12 Viêm Đế) là **`146,347,752 EXP`**, riêng R11 → R12 cần **`108,816,061 EXP`**. Bản cũ chỉ cấp tổng cộng `15.80M EXP` trước mốc `v5_q27` (thiếu **89.2%**, riêng R10→R11 chỉ đạt `2.8%` và R11→R12 chỉ đạt `8.4%`!).
4. **Sụt gãy phần thưởng Quyển III → IV → V:** Quyển IV khởi đầu ở `22,000 EXP / 10,200 Vàng` trong khi cuối Quyển III đang ở `210,000 EXP / 98,000 Vàng` (tụt gần **10×**!). Tương tự Vàng Quyển V khởi đầu ở `16,500` rồi kết thúc ở `95,000` (thấp hơn cả cuối Quyển III).

---

## 2. Phương Pháp Mô Phỏng Sát Engine Thực Tế

Script Python mô phỏng tái hiện chính xác 100% logic từ mã nguồn server/shared:
1. **`PlayerProfile.recalc_stats()`** (`scripts/shared/player_profile.gd`, dòng 297–356):
   - Nền cơ bản: `HP = 280`, `QI = 110`, `ATK = 34`, `DEF = 8`, `SOUL = 14`.
   - Cộng dồn qua từng Đại Cảnh Giới `1..realm_index` với hệ số `HP × 1.15`, `QI × 0.90`, `ATK × 1.10`, `DEF × 0.85`, `SOUL × 1.00`.
   - Trang bị trung bình (`EquipmentSystem.compute_total_bonuses()`): sử dụng bộ trang bị đúng cảnh giới từ `data/equipment.json` (tăng dần từ 4 món Phàm +1 ở R1 → 10 món Thiên +12 ở R12), tính đủ cường hóa `(1 + enh × 0.12)`, kích hoạt Set Bonus và 1–3 rãnh Ma Hạch từ `data/alchemy_items.json`.
   - Hỏa Chủng đúng mạch nguyên tác từ `data/flames.json`: `flame_atk_mult = 1.0 + max(0, atk_mult - 1.0) × 0.45`.
   - Hệ mặc định mô phỏng chuẩn: **Hỏa Hệ (`hoa`)** (`HP × 1.00`, `ATK × 1.10`), đồng thời kiểm định chéo toàn bộ **6 Hệ** (`hoa`, `bang`, `loi`, `phong`, `doc`, `moc` — chênh lệch DPS giữa Hỏa và Mộc chỉ `1.10×–1.12×`) và cả 2 mốc stage (`min(5, max_stage)` vs `stage = 5` tuyệt đối cho R10/R12).
2. **`ZoneCombatSim` DPS & Sát Thương Nhận Vào** (`scripts/server/zone_combat_sim.gd`, dòng 628–632, 764, 845–927, 1649–1674, 1772, 1816):
   - Đánh thường Combo 3 nhịp (`BASIC_ATK_CD = 0.30s`, hệ số trung bình `1.167×`), giả định nhịp đánh thực chiến Action RPG (vừa né đòn vừa xen chiêu) đạt **`2.0 đòn/giây`** (60% tốc độ lý thuyết).
   - 3 Đấu Kỹ tấn công mạnh nhất đã mở khóa theo cảnh giới ở hiệu suất xoay chiêu thực chiến **`70%`**, cộng 1 ô tăng ích `Thiên Hỏa Tam Huyền Biến` (R3/R7/R8+) ở uptime thực chiến **`50%`**.
   - Bạo kích chính xác `1.55×` (`1 + 0.55 × crit_chance`); giảm giáp kẻ địch `eff_def = enemy_def × (1 - realm_pen × 0.75) × 0.45` (hoặc `0` với chiêu `ignore_def`). *Không tính thêm buff Tông Môn, Tháp Thiên Phần, Phá Thế `+35%`, hay Co-op Tổ Đội để giữ ước lượng solo thận trọng.*
   - Sát thương Quái/Boss lên người chơi: `net_dmg = max(3.0, raw_dmg - player_def × 0.35)`, trong đó đòn thường Boss Phase 2 là `1.25× ATK` và vòng nguy hiểm Boss Hazard Phase 2 (`pillar`) là `1.85× ATK` (có cảnh báo `0.85s`).
   - Thưởng hạ Boss trong server: `zone_combat_sim.gd:1816` nhân **`4×`** `exp_reward` và `gold_reward` đối với mọi mục tiêu `is_boss == true`, sau đó nhân thêm `flame.exp_bonus_pct` trên từng lượt hạ quái/boss.

---

## 3. Bảng Lực Chiến Người Chơi Trung Bình Xuyên Suốt 12 Cảnh Giới (Stage 5 Giữa Cảnh Giới)

| CG | Tên Đại Cảnh Giới | Stage | Trang Bị TB & Hỏa Chủng Nguyên Tác | Max HP (`hoa`) | ATK (`hoa`) | DEF | SOUL | Crit / CDR | DPS Thực Chiến (`hoa`) | DPS (`moc`) | EXP Cần Lên CG Kế (`realms.json`) |
|---:|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **R1** | Đấu Chi Khí | 5 | 4 món Phàm +1 · Phàm Hỏa (`+0%`) | 490 | 101 | 29 | 20 | 23% / 0% | **335** | 298 | 5,212 *(từ Đoạn 3)* |
| **R2** | Đấu Giả | 5 | 6 món Linh +2 · Tử Tinh Thú Hỏa (`+10%`) | 1,318 | 255 | 108 | 56 | 39% / 29% | **914** | 813 | 22,242 |
| **R3** | Đấu Sư | 5 | 8 món Linh +3 · #19 Thanh Liên (`+18%`) | 2,915 | 625 | 215 | 221 | 52% / 45% | **3,722** | 3,313 | 63,477 |
| **R4** | Đại Đấu Sư | 5 | 9 món Huyền +4 · #19 Thanh Liên (`+18%`) | 6,030 | 1,298 | 464 | 437 | 75% / 45% | **8,706** | 7,784 | 170,025 |
| **R5** | Đấu Linh | 5 | 10 món Huyền +5 · #19 Thanh Liên (`+18%`) | 13,609 | 3,021 | 883 | 730 | 75% / 45% | **20,905** | 18,881 | 374,381 |
| **R6** | Đấu Vương | 5 | 10 món Huyền +6 · #14 Vẫn Lạc (`+40%`) | 28,713 | 6,763 | 1,748 | 1,329 | 75% / 45% | **49,301** | 44,551 | 873,553 |
| **R7** | Đấu Hoàng | 5 | 10 món Địa +7 · #14 Vẫn Lạc (`+40%`) | 61,790 | 13,717 | 3,627 | 2,589 | 75% / 45% | **105,809** | 95,641 | 2,287,879 |
| **R8** | Đấu Tông | 5 | 10 món Địa +8 · #9 Tam Thiên (`+35%`) | 120,375 | 28,817 | 7,164 | 4,560 | 75% / 45% | **241,513** | 218,548 | 5,407,714 |
| **R9** | Đấu Tôn | 5 | 10 món Địa +9 · #9 Tam Thiên (`+35%`) | 250,195 | 58,839 | 14,475 | 8,705 | 75% / 45% | **573,364** | 519,605 | 14,975,208 |
| **R10** | Bán Thánh | 2 *(3 Bậc)* | 10 món Thiên +10 · #9 Tam Thiên (`+35%`) | 388,583 | 91,711 | 23,008 | 11,834 | 75% / 45% | **1,196,424** | 1,085,808 | 13,352,000 |
| **R11** | Đấu Thánh | 5 | 10 món Thiên +11 · #3 Tịnh Liên (`+60%`) | 884,675 | 245,303 | 50,526 | 22,226 | 75% / 45% | **3,182,655** | 2,886,764 | 108,816,061 |
| **R12** | Viêm Đế | 1 *(Cực Hạn)* | 10 món Thiên +12 · #1 Đế Viêm (`+100%`) | 2,196,236 | 700,192 | 115,043 | 76,650 | 75% / 45% | **13,184,046** | 11,981,613 | *(Max — Tổng tích lũy 146,347,752)* |

> *Ghi chú R10 & R12:* Nếu mô phỏng `stage = 5` tuyệt đối (bỏ qua `max_stage`), R10 đạt `HP = 485k / DPS = 1.49M` (`1.25×`) và R12 đạt `HP = 3.35M / DPS = 20.4M` (`1.55×`). Toàn bộ quái/boss R10 và R12 đã được căn giữa vùng mục tiêu nên **đạt 100% PASS ở cả hai mốc Stage** (`mid` và `stage=5` tuyệt đối).

---

## 4. Thống Kê Trước vs Sau Theo Từng Quyển (Quyển I → V)

### 4.1. Cân Bằng Chiến Đấu (130 Quái / Tinh Anh / Boss)

| Quyển | Số Quái Đạt Chuẩn (Trước → Sau) | TTK Quái Thường `mob` (Trước → Sau) | TTK Tinh Anh `elite` (Trước → Sau) | TTK Boss `story/world` (Trước → Sau) | Quái Gãi Ngứa `≤3 dmg` (Trước → Sau) | Max Raw ATK% (Trước → Sau) | Max Boss P2 Hazard% (Sau) |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Quyển I** (Arc 01–05) | `0/26` → **`26/26`** | `0.2–1.3s` → **`3.6–5.5s`** | `0.6–2.6s` → **`10.4–12.4s`** | `0.2–4.1s` → **`24.9–37.8s`** | `21` → **`0`** | `5.3%` → **`14.4%`** | `24.2%` |
| **Quyển II** (Arc 06–09) | `0/26` → **`26/26`** | `0.1–0.5s` → **`3.9–5.4s`** | `0.3–0.9s` → **`11.4s`** | `0.2–1.6s` → **`24.0–37.7s`** | `26` → **`0`** | `2.3%` → **`14.5%`** | `24.8%` |
| **Quyển III** (Arc 10–13) | `0/26` → **`26/26`** | `0.1–0.2s` → **`4.3–5.4s`** | `0.2–0.5s` → **`10.4–12.4s`** | `0.3–0.8s` → **`26.5–41.5s`** | `26` → **`0`** | `0.6%` → **`15.5%`** | `26.7%` |
| **Quyển IV** (Arc 14–16) | `0/26` → **`26/26`** | `0.0–0.2s` → **`4.3–5.5s`** | `0.1–0.3s` → **`10.4–12.4s`** | `0.2–0.7s` → **`30.0–39.5s`** | `26` → **`0`** | `0.4%` → **`15.4%`** | `26.5%` |
| **Quyển V** (Arc 17–20) | `0/26` → **`26/26`** | `0.0–0.1s` → **`4.3–5.6s`** | `0.2–0.3s` → **`10.4–12.4s`** | `0.2–0.8s` → **`30.0–44.5s`** | `26` → **`0`** | `0.4%` → **`15.5%`** | `26.8%` |
| **TỔNG 5 QUYỂN** | `0/130` → **`130/130`** | **`3.6–5.6s`** *(3–7s)* | **`10.4–12.4s`** *(8–15s)* | **`24.0–44.5s`** *(20–50s)* | `125` → **`0`** | **`≤ 15.5%`** *(≤ 18%)* | **`≤ 26.8%`** |

### 4.2. Tổng EXP & Vàng Theo Từng Quyển (180 NV Chính + `kill_mobs` + Boss + 30 Ủy Thác)

| Quyển | EXP 36 NV Chính (Trước → Sau) | EXP Quái `kill_mobs` (Trước → Sau) | EXP Boss `boss_trial` 4× (Trước → Sau) | EXP 6 Ủy Thác (Trước → Sau) | Vàng 36 NV Chính (Trước → Sau) |
|---|---:|---:|---:|---:|---:|
| **Quyển I** | `125,030` → **`97,260`** | `7,926` → **`16,130`** | `31,200` → **`23,720`** | `8,680` → **`38,480`** | `73,520` → **`25,175`** |
| **Quyển II** | `411,100` → **`1,833,000`** | `39,110` → **`239,020`** | `187,920` → **`430,600`** | `41,700` → **`658,900`** | `216,710` → **`162,700`** |
| **Quyển III** | `3,258,500` → **`5,710,500`** | `119,020` → **`1,328,900`** | `631,600` → **`2,384,400`** | `232,500` → **`4,308,000`** | `1,516,000` → **`704,200`** |
| **Quyển IV** | `2,008,500` → **`34,850,000`** | `337,700` → **`7,647,000`** | `1,610,000` → **`10,446,000`** | `336,000` → **`23,025,000`** | `918,900` → **`2,292,100`** |
| **Quyển V** | `5,614,000` → **`76,200,000`** | `907,400` → **`26,138,000`** | `5,372,000` → **`26,420,000`** | `1,020,000` → **`61,270,000`** | `1,503,000` → **`5,086,000`** |
| **TỔNG CỘNG** | `11.42M` → **`118.69M`** | `1.41M` → **`35.37M`** | `7.83M` → **`39.70M`** | `1.64M` → **`89.30M`** | `4.23M` → **`8.27M`** *(tăng mượt)* |

---

## 5. Thống Kê Trước vs Sau Theo Từng Cảnh Giới (Cảnh Giới 1 → 12)

| CG | Cảnh Giới | Đạt Chuẩn (Trước → Sau) | Mob TTK (Trước → Sau) | Elite TTK (Trước → Sau) | Boss TTK (Trước → Sau) | Tickle ≤3 (T→S) | Max Raw ATK% (Sau) | Max Net Hit% (Sau) | Max Boss P2 Haz% (Sau) |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **R1** | Đấu Chi Khí | `0/4` → **`4/4`** | `0.7–1.3s` → **`3.6–5.5s`** | — | `4.1s` → **`33.8s`** | `0→0` | `13.3%` | `11.2%` | `22.5%` |
| **R2** | Đấu Giả | `0/7` → **`7/7`** | `0.7–1.0s` → **`4.3–5.4s`** | `1.2–2.6s` → **`10.4–12.4s`** | `1.8–2.4s` → **`33.6–37.7s`** | `6→0` | `14.4%` | `11.5%` | `23.8%` |
| **R3** | Đấu Sư | `0/5` → **`5/5`** | `0.3–0.4s` → **`4.3–5.4s`** | `1.0s` → **`11.4s`** | `1.0s` → **`28.4s`** | `5→0` | `11.7%` | `9.1%` | `19.0%` |
| **R4** | Đại Đấu Sư | `0/13` → **`13/13`** | `0.2–0.5s` → **`3.9–5.4s`** | `0.6–0.9s` → **`11.4s`** | `0.5–1.6s` → **`25.0–37.7s`** | `13→0` | `14.4%` | `11.7%` | `24.0%` |
| **R5** | Đấu Linh | `0/7` → **`7/7`** | `0.3s` → **`3.9–4.3s`** | `0.7s` → **`11.4s`** | `0.3–1.1s` → **`24.9–37.8s`** | `7→0` | `14.3%` | `12.1%` | `24.2%` |
| **R6** | Đấu Vương | `0/6` → **`6/6`** | `0.2s` → **`3.9–5.4s`** | `0.4s` → **`11.4s`** | `0.2–0.5s` → **`25.0–26.3s`** | `6→0` | `10.6%` | `8.5%` | `17.2%` |
| **R7** | Đấu Hoàng | `0/9` → **`9/9`** | `0.1–0.2s` → **`4.3–5.4s`** | `0.3–0.5s` → **`11.4s`** | `0.3–0.4s` → **`24.0–30.0s`** | `9→0` | `12.5%` | `10.4%` | `21.0%` |
| **R8** | Đấu Tông | `0/19` → **`19/19`** | `0.1–0.2s` → **`4.3–5.4s`** | `0.3–0.4s` → **`10.4–12.4s`** | `0.2–0.8s` → **`24.0–41.5s`** | `19→0` | `15.5%` | `13.5%` | `26.7%` |
| **R9** | Đấu Tôn | `0/19` → **`19/19`** | `0.1–0.2s` → **`4.3–5.4s`** | `0.2–0.3s` → **`11.4s`** | `0.3–0.7s` → **`26.5–37.8s`** | `19→0` | `14.6%` | `12.6%` | `25.0%` |
| **R10** | Bán Thánh | `0/7` → **`7/7`** | `0.1s` → **`5.0–5.5s`** | `0.2s` → **`11.8s`** | `0.3–0.4s` → **`31.0–39.5s`** | `7→0` | `15.4%` | `13.4%` | `26.5%` |
| **R11** | Đấu Thánh | `0/30` → **`30/30`** | `0.0–0.1s` → **`4.3–5.4s`** | `0.1–0.3s` → **`10.4–12.4s`** | `0.2–0.8s` → **`30.0–41.5s`** | `30→0` | `15.5%` | `13.5%` | `26.7%` |
| **R12** | Viêm Đế | `0/4` → **`4/4`** | `0.0s` → **`5.6s`** | — | `0.2–0.3s` → **`42.0–44.5s`** | `4→0` | `15.5%` | `13.6%` | `26.8%` |

---

## 6. Kiểm Định Đường Cong EXP Qua 11 Chặng Đột Phá (`R1 → R12`)

### 6.1. So Sánh Trước vs Sau Từng Chặng Đột Phá

| Chặng Đột Phá | Mốc `reach_realm` Kết Chặng | EXP Cần (`realms.json`) | Trước: Q+KM (`+B4×`) | Sau: Q+KM | Sau: Q+KM+B4× | Quái Cày Thêm (không Dị Hỏa) | Tích Lũy Cộng Dồn (Sau, `+B4×`) |
|---|---|---:|---:|---:|---:|---:|---:|
| **R1 → R2** | Q07 `v1_q07_dot_pha_dau_gia_phan_quyet` | 5,212 | `40.3%` (`62.5%`) | **85.7%** | **88.0%** | ~31 quái *(~2.5 phút)* | `88.0%` |
| **R2 → R3** | Q17 `v1_q17_tieu_son_coc_tan_giai_dau_su` | 22,242 | `62.0%` (`93.5%`) | **81.5%** | **95.2%** | ~14 quái *(~1.2 phút)* | `93.8%` |
| **R3 → R4** | Q30 `v1_q30_dot_pha_dai_dau_su` | 63,477 | `89.6%` (`107.7%`) | **78.8%** | **95.0%** | ~16 quái *(~1.3 phút)* | `94.7%` |
| **R4 → R5** | Q50 `v2_q14_tay_tuy_dot_pha_dau_linh` | 170,025 | `70.0%` (`93.7%`) | **77.6%** | **94.9%** | ~17 quái *(~1.4 phút)* | `94.8%` |
| **R5 → R6** | Q57 `v2_q21_dot_pha_dau_vuong_pha_thap` | 374,381 | `17.6%` (`25.4%`) | **86.0%** | **91.9%** | ~26 quái *(~2.0 phút)* | `93.1%` |
| **R6 → R7** | Q65 `v2_q29_lap_viem_minh_dot_pha_dau_hoang` | 873,553 | `15.6%` (`24.7%`) | **74.4%** | **94.9%** | ~16 quái *(~1.3 phút)* | `94.2%` |
| **R7 → R8** | Q79 `v3_q07_huyet_dam_dot_pha_dau_tong` | 2,287,879 | `14.8%` (`18.5%`) | **81.9%** | **95.0%** | ~16 quái *(~1.3 phút)* | `94.7%` |
| **R8 → R9** | Q103 `v3_q31_mot_nam_niet_ban_hoa_dau_ton` | 5,407,714 | `38.7%` (`45.9%`) | **72.0%** | **97.2%** | ~9 quái *(~1.0 phút)* | `96.2%` |
| **R9 → R10** | Q129 `v4_q21_bach_the_luan_hoi_nguo_dao` | 14,975,208 | `13.6%` (`18.7%`) | **78.3%** | **95.0%** | ~17 quái *(~1.4 phút)* | `95.4%` |
| **R10 → R11** | Q132 `v4_q24_chung_dao_dau_thanh` | 13,352,000 | `1.7%` (`2.8%`) | **86.0%** | **89.7%** | ~18 quái *(~1.5 phút)* | `93.4%` |
| **R11 → R12** | Q171 `v5_q27_chung_dao_viem_de` | 108,816,061 | `4.6%` (`8.4%`) | **73.3%** | **95.0%** | ~18 quái *(~1.5 phút)* | **`94.6%`** |

### 6.2. Mô Phỏng Thực Chiến Xuyên Suốt 180 Nhiệm Vụ (Có Cộng Dị Hỏa EXP Bonus)

Khi người chơi trang bị Dị Hỏa đúng tiến độ nguyên tác (`+10% → +60% EXP` khi hạ quái/boss), kết quả chạy mô phỏng từng nhiệm vụ `Q1 → Q180`:
- **Q07 (Đột phá R2):** Đạt `R2 Tinh 1` sau **2 Ủy Thác** Quyển I (hoặc ~30 quái Rừng Thiết Mộc).
- **Q17 (Đột phá R3):** Đạt `R3 Tinh 1` sau **1 Ủy Thác** Ma Thú Sơn Mạch.
- **Q30 (R4), Q50 (R5):** Đạt đúng **`R4 Tinh 1` & `R5 Tinh 1`** với **0 Ủy Thác bắt buộc**.
- **Q57 (Đột phá R6):** Đạt `R6 Tinh 1` sau **1 Ủy Thác** (hoặc ~20 quái Đáy Tháp).
- **Q65 (R7), Q79 (R8), Q103 (R9):** Đạt đúng **`R7 Tinh 1` → `R8 Tinh 1` → `R9 Tinh 2`** tự nhiên!
- **Q118 (`v4_q10_hoan_huyet_tam_toc`, kiểm tra R9):** Người chơi đạt **`R9 Tinh 7`** — khớp hoàn hảo nguyên tác Đấu Tôn Đỉnh Phong trước khi vào Cổ Giới!
- **Q129 (R10 Bán Thánh) & Q132 (R11 Đấu Thánh):** Nhờ thưởng ngộ đạo đặc biệt từ `v4_q21_bach_the_luan_hoi_nguo_dao` (Bách Thế Luân Hồi dưới Bồ Đề Cổ Thụ), người chơi chạm đúng **`R10 Bậc 1`** tại Q129 và **`R11 Tinh 1`** tại Q132!
- **Q163 (`v5_q19_dot_pha_that_tinh_dau_thanh`):** Người chơi đạt **`R11 Tinh 9`** — khớp giai đoạn Đấu Thánh hậu kỳ trước Cổ Đế Động Phủ!
- **Q171 (`v5_q27_chung_dao_viem_de`):** Chạm đúng **`R12 Viêm Đế`** để bước vào trận Song Đế Chi Chiến (`v5_boss_hon_thien_de`) và Ngoại Truyện Đại Chúa Tể (`Q172..Q180`)!

---

## 7. Tiêu Điểm Boss Cốt Truyện / World Boss (Trước vs Sau)

| Boss ID | CG | HP (Trước → Sau) | ATK (Trước → Sau) | DEF (Trước → Sau) | TTK (Trước → Sau) | Net Hit% (T→S) | P2 Hazard% (Sau) |
|---|---:|---:|---:|---:|---:|---:|---:|
| `v1_boss_tieu_ninh` | R1 | `1,500` → **`10,700`** | `26` → **`65`** | `12` → **`50`** | `4.1s` → **`33.8s`** | `3.2%` → **`11.2%`** | `22.5%` |
| `v1_boss_nap_lan_yen_nhien` | R4 | `9,600` → **`312,000`** | `100` → **`870`** | `54` → **`700`** | `1.0s` → **`37.5s`** | `0.1%` → **`11.7%`** | `24.0%` |
| `v1_boss_van_lang` | R6 | `11,800` → **`1,210,000`** | `114` → **`2,850`** | `64` → **`3,000`** | `0.2s` → **`25.0s`** | `0.0%` → **`7.8%`** | `16.2%` |
| `v2_boss_pham_lang` | R5 | `17,800` → **`550,000`** | `152` → **`1,500`** | `58` → **`1,200`** | `0.8s` → **`26.6s`** | `0.0%` → **`8.8%`** | `18.1%` |
| `v2_boss_han_phong` | R7 | `45,500` → **`3,090,000`** | `276` → **`7,700`** | `112` → **`6,600`** | `0.4s` → **`30.0s`** | `0.0%` → **`10.4%`** | `21.0%` |
| `v2_boss_dia_ma_lao_quy` | R8 | `65,000` → **`7,090,000`** | `340` → **`15,000`** | `145` → **`13,800`** | `0.2s` → **`30.0s`** | `0.0%` → **`10.4%`** | `21.0%` |
| `v3_boss_phi_thien` | R8 | `102,000` → **`6,350,000`** | `455` → **`13,200`** | `265` → **`11,500`** | `0.4s` → **`26.5s`** | `0.0%` → **`8.9%`** | `18.2%` |
| `v3_boss_tam_thien_diem_viem` | R8 | `205,000` → **`8,760,000`** | `670` → **`17,500`** | `425` → **`15,600`** | `0.8s` → **`37.5s`** | `0.0%` → **`12.4%`** | `24.8%` |
| `v3_boss_yeu_hoa_ta_quan` | R9 | `258,000` → **`20,900,000`** | `775` → **`36,500`** | `500` → **`32,000`** | `0.4s` → **`37.5s`** | `0.0%` → **`12.6%`** | `25.0%` |
| `v4_boss_ac_niem_dau_de` | R10 | `495,000` → **`40,000,000`** | `1,190` → **`46,500`** | `525` → **`39,500`** | `0.4s` → **`31.0s`** | `0.0%` → **`9.0%`** | `18.4%` |
| `v4_boss_tinh_lien_yeu_hoa` | R11 | `850,000` → **`117,000,000`** | `1,620` → **`128,000`** | `730` → **`132,000`** | `0.3s` → **`37.5s`** | `0.0%` → **`12.5%`** | `24.8%` |
| `v4_boss_hon_diet_sinh` | R11 | `810,000` → **`105,700,000`** | `1,650` → **`119,000`** | `710` → **`123,000`** | `0.2s` → **`33.7s`** | `0.0%` → **`11.4%`** | `22.9%` |
| `v5_boss_hu_vo_thon_viem` | R11 | `2,250,000` → **`113,300,000`** | `3,180` → **`125,000`** | `1,120` → **`129,000`** | `0.7s` → **`36.2s`** | `0.0%` → **`12.1%`** | `24.1%` |
| `v5_boss_de_pham_so_dan` | R11 | `2,680,000` → **`117,000,000`** | `3,580` → **`128,000`** | `1,300` → **`132,000`** | `0.8s` → **`37.5s`** | `0.0%` → **`12.5%`** | `24.8%` |
| `v5_boss_hon_thien_de` | R12 | `3,200,000` → **`548,100,000`** | `3,950` → **`296,000`** | `1,500` → **`350,000`** | `0.2s` → **`42.0s`** | `0.0%` → **`11.6%`** | `23.1%` |
| `v5_wb_ao_anh_muc_tran` | R12 | `3,500,000` → **`579,100,000`** | `4,200` → **`340,000`** | `1,650` → **`378,000`** | `0.3s` → **`44.5s`** | `0.0%` → **`13.7%`** | `26.8%` |

---

## 8. Ghi Chú Chuyên Sâu & Khuyến Nghị Kỹ Thuật Ngoài Phạm Vi P1-C

Trong quá trình kiểm định mã nguồn thực tế (chỉ đọc, không sửa `.gd` hay `maps/*.json`), phát hiện **3 điểm quan trọng** để nhóm Engine / Map theo dõi ở bước kế tiếp:

1. **Bug `max_stage` của Bán Thánh (R10) trong `PlayerProfile.grant_exp()` (`scripts/shared/player_profile.gd:372`):**
   - Trong `data/realms.json`, Bán Thánh (R10) có `"max_stage": 3` (`base_exp = 3,200,000`, `exp_growth = 1.35`, tổng cần **`13,352,000 EXP`**).
   - Tuy nhiên `player_profile.gd:372` đang hardcode `if stage > 9:` thay vì đọc `max_stage` của cảnh giới hiện tại! Nếu giữ `stage > 9`, người chơi ở R10 sẽ phải cày `9 bậc` = **`127,028,526 EXP`** (~10× thiết kế `realms.json`).
   - **Khuyến nghị sửa 1 dòng (P1 Engine):** Thay `if stage > 9:` thành `var cur_max_st: int = _get_realm_max_stage(realm_index); if stage > cur_max_st:`.
2. **5 spawn legacy override trong `data/canon_expansion/maps/vol4_maps.json`:**
   - Có 5 điểm spawn vẫn giữ `hp_override` / `atk_override` cũ (2 điểm `v4_mob_hu_khong_loi_giao` ở `v4_grind_hu_khong_loi_tri` với `hp_ov=148k/152k`, và 3 điểm `v4_elite_nhan_dien_ton_lao` ở `v4_grind_hoang_tuyen_huyet_dam` với `hp_ov=330k..350k`).
   - **Khuyến nghị (Map Pass):** Gỡ bỏ 5 cặp `hp_override` / `atk_override` này trong `vol4_maps.json` để server tự đọc đúng chỉ số mới đã cân bằng từ `vol4_enemies.json`.
3. **Nhóm Boss "Vượt Cấp Nguyên Tác" (`boss.realm_index > story_player_realm`):**
   - Theo nguyên tác, có 13 Boss `DIFF=+1` (như Mục Xà R3 vs R2, Phạm Lăng R5 vs R4, Phí Thiên R8 vs R7, Ác Niệm Đấu Đế R10 vs R9) và 7 Boss `DIFF=+2` (như Tiểu Tử Tinh Sư R4 vs R2, Mặc Thừa R5 vs R3, Vân Lăng R6 vs R4, Vân Sơn R8 vs R6).
   - P1-C đã chủ động ghim nhóm này về **mép dưới mượt mà** (`TTK 24.0–28.4s` & `ATK 9.5–11.5%` đối với người chơi cùng cảnh giới) để vừa đạt 100% chuẩn cùng cảnh giới, vừa giúp người chơi vượt cấp đánh solo kịch tính (~65–85s với `DIFF=+1`, hoặc **22–85s khi lập Tổ Đội Co-op 3 người** trong Phó Bản Cốt Truyện 4 người với `DIFF=+2`!).
