# NAMES IN THE ASH — Cân bằng kinh tế

> Phiên bản: 0.5 · Cập nhật: 2026-12-04 · Phạm vi: VS-E1 (Ngọn Lửa Gốc) + lô chiều sâu L0–L5 (mục 6) + Lò Rèn S0 (mục 7, bản mới nhất)
> Mọi con số ở đây là 🧪 (giá trị thử, chỉnh sau khi chơi thử).
> Số liệu lấy từ file dữ liệu thật; bảng nhịp do `scripts/debug/economy_sim.gd` tính.

---

## 1. Nguồn thu và chi

| Mục | Giá trị 🧪 | File |
|---|---|---|
| Lữ Khách trả cho 1 Súp Nấm | **30 vàng** (trước VS-E1: 15) | `data/customers/weary_traveler.tres` |
| Công thức Súp Nấm | 2 Nấm Hang → 1 bát, 1,5 s | `data/recipes/mushroom_stew.tres` |
| Nấm mọc sẵn trong mỏ | **5** (trước L0: 4) | `scenes/dungeon/abandoned_mine.tscn` |
| Thợ Mỏ Rỗng | 10 con, 50% rơi 1 Nấm Hang | `data/enemies/hollow_miner.tres` |
| Vỉa than mỗi chuyến | **3** vỉa (trước L0: 2–3; 4 chỗ có thể có, mỗi phòng 1, chọn ngẫu nhiên) | `abandoned_mine.gd` (`min_veins`, `max_veins`) |
| Than Hồng mỗi vỉa | 2–3, vỡ sau 3 cú Cuốc Chim | `scenes/dungeon/ore_vein.tscn` |
| Số khách mỗi ngày | 1, cấp lửa 3 trở lên: 2 | `data/hearth/hearth_levels.tres` |
| ~~Đổi vàng lấy Than Hồng (panel lò sưởi)~~ | **Đã bỏ ở S0** (chủ dự án quyết 2026-12-04), thay bằng Lò Rèn (mục 7) | — |

## 2. Các cấp Ngọn Lửa Gốc

| Cấp | Giá | Mở khóa | Tổng vàng / than đã tiêu |
|---|---|---|---|
| 1 | (bắt đầu) | Ngọn lửa le lói | 0 / 0 |
| 2 | 30 vàng + 5 Than Hồng | Bếp nấu 2 bát một lần (4 nấm ra 2 bát), thời gian nấu × 0,6 | 30 / 5 |
| 3 | **120 + 10** (D1; trước 80 + 10) | Thêm một Lữ Khách mỗi ngày (bàn thứ hai) | 150 / 15 |
| 4 | **250 + 18** (D1; trước 150 + 18) | +1 máu tối đa vĩnh viễn (cộng dồn với Súp Nấm) | 400 / 33 |
| 5 | **430 + 24** (D1; trước 250 + 25) | Né lướt xa hơn: tốc độ lướt × 1,45, cùng thời gian, cùng i-frame (khoảng 40 px thành 57 px) | 830 / 57 |

Giá cấp giữ nguyên như chủ dự án đặt. Chỉ chỉnh **giá Súp từ 15 lên 30 vàng** để khớp nhịp (xem mục 4).

## 3. Mô hình mô phỏng

Mô phỏng theo **giá trị trung bình**, không phải một ván ngẫu nhiên:

- Ngày 1 bắt đầu ở quán, không có gì. Mỗi ngày sau là sau một chuyến xuống mỏ.
- Mỗi chuyến mang về: `(4 nấm mọc sẵn + 10 quái × tỉ lệ giết × 0,5) × (1 − tỉ lệ chết)` nấm và `2,5 vỉa × tỉ lệ đập vỉa × 2,5 than × (1 − tỉ lệ chết)` than. Chết thì mất cả túi.
- Ở quán: nấu hết nấm thành súp, phục vụ đủ số khách, ăn 1 bát nếu còn dư, nhóm lửa ngay khi đủ cả vàng và than. Nếu chỉ thiếu than mà vàng còn dư sau khi trừ giá cấp tiếp theo, đổi vàng lấy than (tối đa 3 lần mỗi ngày).

| Cách chơi | Tỉ lệ giết quái | Tỉ lệ đập vỉa | Tỉ lệ chết | Nấm / chuyến | Than / chuyến |
|---|---|---|---|---|---|
| Bình thường (normal) | 60% | 100% | 10% | 7,2 | 6,75 |
| Chậm (slow) | 40% | 80% | 25% | 5,25 | 4,5 |
| Giỏi (skilled) | 90% | 100% | 0% | 9,5 | 7,5 |

## 4. Nhịp dự kiến (ngày đạt từng cấp)

| Cách chơi | Cấp 2 | Cấp 3 | Cấp 4 | Cấp 5 | Bị giới hạn bởi |
|---|---|---|---|---|---|
| **Mục tiêu** | 2–3 | khoảng 5 | khoảng 8 | khoảng 12 | |
| Bình thường | **2** | **5** | **8** | **12** | vàng (than dư khoảng 16 ở cấp 5) |
| Chậm | 3 | 5 | 8 | 13 | vàng; than được bù bằng đổi vàng ở ngày 8 và 13 |
| Giỏi | 2 | 5 | 8 | 12 | vàng (khách mỗi ngày là trần thu nhập) |

Trước L0 (2026-12-01): chậm đạt cấp 4 ngày 10, cấp 5 ngày 18 vì bị than chặn và vàng dồn tới 580 không có chỗ tiêu. Bình thường chỉ dư 0,9 than ở cấp 5.

Bảng ngày của cách chơi bình thường:

| Ngày | Thu trong ngày | Vàng còn | Than còn | Cấp |
|---|---|---|---|---|
| 1 | 0 | 0 | 0 | 1 |
| 2 | 30 | 0 | 1,8 | **2** |
| 3 | 30 | 30 | 8,5 | 2 |
| 4 | 30 | 60 | 15,2 | 2 |
| 5 | 30 | 10 | 12,0 | **3** |
| 6 | 60 | 70 | 18,8 | 3 |
| 7 | 60 | 130 | 25,5 | 3 |
| 8 | 60 | 40 | 14,2 | **4** |
| 9 | 60 | 100 | 21,0 | 4 |
| 10 | 60 | 160 | 27,8 | 4 |
| 11 | 60 | 220 | 34,5 | 4 |
| 12 | 60 | 30 | 16,2 | **5** |

**Vì sao giá Súp lên 30:** với 15 vàng, thu nhập là 15 vàng/ngày đến cấp 3 nên cấp 3 rơi vào khoảng ngày 9 (mục tiêu 5). Ở 30 vàng, cả 4 cấp khớp mục tiêu mà không phải đổi giá nâng cấp.

**Nhận xét:**
- Thu nhập bị chặn bởi số khách, nên chơi giỏi không lên cấp nhanh hơn chơi bình thường. Chơi giỏi chỉ có dư nấm và than. Muốn thưởng cho người chơi giỏi thì sau này cần chỗ bán thêm (VS-E2: thêm món, thêm loại khách).
- L0: người chơi chậm không còn bị than chặn lâu; vàng dư được đổi thành than (chỗ tiêu vàng). Cách chơi bình thường và giỏi giờ dư than, sẽ dùng cho các mục sau của lô chiều sâu (vũ khí, boss, món mới).
- Cấp 2 ở ngày 2 cần mang về ít nhất 5 than ngay chuyến đầu. Với 3 vỉa (6–9 than) gần như luôn đủ, trừ khi chết.

### Sau L1 (mỏ ghép ngẫu nhiên, 2026-12-04)

Mô phỏng giờ lấy trung bình 400 bố cục mỏ: 6,0 nấm mọc sẵn, 4,9 vỉa, 17 Thợ Mỏ mỗi chuyến. Bình thường mang về 10 nấm + 11 than, chậm 7 + 7,4, giỏi 13,6 + 12,3. Nhịp lửa vẫn 2/5/8/12 cho cả 3 cách chơi (vàng chặn, khách là trần thu nhập). Than và nấm dư nhiều: cân bằng lại ở cuối lô, khi đã có vũ khí, món và khách mới.

## 5. Kiểm tra tự động

- `tests/test_economy.gd`: chạy mô phỏng trên dữ liệu thật. Cách chơi bình thường phải đạt cấp 2 ở ngày 2–3, cấp 3 ở ngày 4–6, cấp 4 ở ngày 7–9, cấp 5 ở ngày 11–13; người giỏi đạt cấp 5 sớm hơn ít nhất 2 ngày; người chậm vẫn đạt cấp 5 trong 20 ngày; mô phỏng đọc đủ 3 loại khách và mua Búa. Đổi giá hay số rơi mà lệch nhịp thì test báo đỏ.
- In bảng đầy đủ (PowerShell):
  `& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Godot_v4.7.2\TheLastHearth\the-last-hearth" -s res://tests/economy_report.gd`

## 6. Cuối lô chiều sâu (2026-12-04) — bản hiện hành

Mục 1–4 ở trên là lịch sử VS-E1/L0. Từ L5 có thêm khách, món, vũ khí nên mô phỏng được viết lại (`scripts/debug/economy_sim.gd`).

### 6.1 Nguồn thu và chi hiện tại

| Mục | Giá trị 🧪 | File |
|---|---|---|
| Lữ Khách | Súp Nấm, **30 vàng**, từ cấp 1 (cấp 3: 2 Lữ Khách) | `data/customers/weary_traveler.tres` |
| Thợ Mỏ Già | Xiên Cánh Dơi, **50 vàng**, từ cấp lửa **2** | `data/customers/old_miner.tres` |
| Người Đưa Thư Đường Tro | Trà Rêu Sáng, **20 vàng**, từ cấp lửa **4** | `data/customers/ash_courier.tres` |
| Công thức | Súp 2 nấm · Xiên 2 cánh dơi + 1 nấm · Trà 2 rêu · Bánh 1 rêu + 2 nấm · Lẩu 2 nấm + 1 cánh dơi + 2 than (sau boss) | `data/recipes/` |
| Cánh Dơi | **10%** mỗi con Dơi Tro (trước: 60%) | `data/enemies/ash_bat.tres` |
| Rêu Phát Sáng | 4/8 phòng mẫu, **1 rêu mỗi bụi** (trung bình 2,5/chuyến) | `tools/gen_mine_rooms.py` (`ITEM_COUNTS`) |
| Vũ khí (chỗ tiêu vàng) | Dao Phay Bếp 60, Búa Thợ Rèn 150 (tổng 210) | `data/items/kitchen_cleaver.tres`, `smith_hammer.tres` |
| Cấp lửa | giữ nguyên như chủ dự án đặt: 30+5, 80+10, 150+18, 250+25 | `data/hearth/hearth_levels.tres` |

### 6.2 Mô hình

- Lấy trung bình 400 bố cục mỏ (không tính phòng boss): 6,0 nấm và 2,5 rêu trên sàn, 4,9 vỉa, 13,3 dơi, 5 Kẻ Ném, 4,4 Thợ Mỏ, 3,8 Bọ Giáp mỗi chuyến.
- Mỗi ngày ở quán: phục vụ khách trả nhiều nhất trước, nấu đúng món họ muốn nếu kho có đủ nguyên liệu (thiếu thì tính phần lẻ); sau đó ăn 1 Súp nếu còn nấm; từ cấp lửa 3 người chơi để dành mua **Búa Thợ Rèn** trước rồi mới nhóm lửa tiếp (cả 3 cách chơi như nhau để so cho công bằng); đổi vàng lấy than khi chỉ thiếu than.
- Cách chơi: bình thường giết 60% quái, nhặt 90% đồ trên sàn, chết 10%; chậm 40% / 70% / 25%; giỏi 90% / 100% / 0%.

| Cách chơi | Nấm / chuyến | Rêu | Cánh Dơi | Than | Cấp 2 | Cấp 3 | Cấp 4 | Cấp 5 | Mua Búa |
|---|---|---|---|---|---|---|---|---|---|
| **Mục tiêu** | | | | | 2–3 | khoảng 5 | khoảng 8 | khoảng 12 | |
| Bình thường | 7,4 | 2,0 | 0,72 | 16,2 | **2** | **4** | **8** | **11** | ngày 6 |
| Chậm | 4,6 | 1,3 | 0,40 | 10,2 | 2 | 4 | 9 | 12 | ngày 7 |
| Giỏi | 10,2 | 2,5 | 1,20 | 20,8 | 2 | 3 | 7 | **9** | ngày 5 |

Bảng ngày của cách chơi bình thường:

| Ngày | Thu | Vàng còn | Than còn | Cấp | Khách được phục vụ |
|---|---|---|---|---|---|
| 2 | 30 | 0 | 11 | **2** | Lữ Khách |
| 3 | 66 | 66 | 27 | 2 | Lữ Khách, Thợ Mỏ Già 0,72 |
| 4 | 48 | 34 | 34 | **3** | Lữ Khách, Thợ Mỏ Già 0,36 |
| 5–7 | 78/ngày | 112 → 40 (mua Búa ngày 6) → 118 | 50 → 82 | 3 | 2 Lữ Khách, Thợ Mỏ Già 0,36 |
| 8 | 78 | 46 | 80 | **4** | như trên |
| 9–10 | 98/ngày | 144 → 242 | 96 → 113 | 4 | + Người Đưa Thư |
| 11 | 98 | 90 | 104 | **5** | như trên |

### 6.3 Đã chỉnh và vì sao

- **Lần đầu chạy mô phỏng sau L5 (giá thử 45/40 vàng, Cánh Dơi 60%, 2 rêu mỗi bụi):** cả 3 cách chơi lên cấp 5 ở ngày 8, vì Thợ Mỏ Già và Người Đưa Thư luôn được phục vụ đủ. Giá cấp lửa là của chủ dự án nên không đổi; chỉnh phía khách và nguyên liệu.
- **Cánh Dơi 60% → 10%:** Xiên thành món "phải đánh giỏi mới có": bình thường đủ cho Thợ Mỏ Già khoảng 1 lần mỗi 3 ngày, giỏi 6 lần mỗi 10 ngày. Đây là chỗ duy nhất trong mô hình mà kỹ năng đổi ra vàng (khách mỗi ngày là trần thu nhập), nên người giỏi lên cấp 5 sớm hơn **2 ngày**.
- **Thợ Mỏ Già 50 vàng:** đủ lớn để chênh lệch Cánh Dơi thành chênh lệch ngày.
- **Người Đưa Thư 20 vàng, rêu 1 mỗi bụi:** rêu không phụ thuộc kỹ năng (chỉ cần nhặt), nên khách này phải rẻ để không kéo nhịp cấp 5 xuống dưới ngày 11.
- **Giá vũ khí giữ 60/150:** Búa là chỗ tiêu vàng giữa cấp 3 và 4 (làm cấp 4 rơi vào ngày 8 thay vì 6–7).

### 6.4 Còn lại (cần chủ dự án quyết)

- **Than dư rất nhiều:** bình thường còn khoảng 100 than khi đạt cấp 5 (giỏi khoảng 110). Nguyên nhân là các quyết định đã duyệt: ≥ 3 vỉa mỗi chuyến (riêng vỉa đã khoảng 12 than/chuyến) và Bọ Giáp rơi 2–3 than, trong khi 4 cấp lửa chỉ cần tổng 58 than. Hệ quả: nút đổi vàng lấy than ở lò sưởi gần như không bao giờ cần dùng. Hướng có thể chọn: (a) tăng than cho cấp lửa, (b) thêm chỗ dùng than (món, nâng cấp quán), (c) giảm than từ vỉa/Bọ Giáp. Chưa làm vì đụng quyết định đã duyệt.
- **Sau cấp 5 vàng không còn chỗ tiêu** ngoài Dao Phay Bếp (60). Hợp lý cho Vertical Slice (cấp 5 là đích), nhưng cần chỗ tiêu mới khi làm tiếp sau VS.
- **Cánh Dơi 10% có thể cảm thấy keo kiệt** khi chơi (đánh cả bầy dơi mà không rơi gì). Đây là câu hỏi cảm nhận trong lần chơi thử.
- Mô hình chưa tính boss (than lần đầu 10 + 4–5 mỗi lần, chỉ làm than dư thêm) và giá trị buff của món ăn.

### 6.5 Đã giải quyết ở S0

- Than dư và vàng sau cấp 5 không có chỗ tiêu: chủ dự án quyết bỏ nút đổi vàng lấy than, thêm **Lò Rèn** (mục 7).

## 7. Lò Rèn (S0, 2026-12-04)

### 7.1 Giá nâng cấp 🧪

Mỗi vũ khí rèn được 3 cấp. Cấp n cần Ngọn Lửa Gốc ≥ n + 2 (cấp 1 rèn từ lửa 3, cấp 3 rèn từ lửa 5), để việc rèn không giành vàng của các cấp lửa đầu. Giá lấy vàng + Than Hồng trong kho. Dữ liệu: `upgrades` trong `data/items/<vũ khí>.tres`.

| Vũ khí | Cấp 1 (lửa 3) | Cấp 2 (lửa 4) | Cấp 3 (lửa 5) | Tổng |
|---|---|---|---|---|
| Cuốc Chim (cân bằng) | 45 vàng + 10 than: +1 sát thương | 90 + 18: vung nhanh hơn 10%, +1 đào | 135 + 26: +1 sát thương, +2 tụ lực | 270 + 54 |
| Dao Phay Bếp (nhanh, chí mạng) | 45 + 10: 15% chí mạng (×2) | 90 + 18: vung nhanh hơn 15%, +10% chí mạng | 135 + 26: +1 sát thương, +10% chí mạng | 270 + 54 |
| Búa Thợ Rèn (sát thương, đẩy lùi) | 55 + 12: +1 sát thương, đẩy +60 | 110 + 20: +2 tụ lực, tụ lực đẩy +100 | 165 + 30: +1 sát thương, vòng đánh +2 px | 330 + 62 |
| **Cả 3 vũ khí** | | | | **870 vàng + 170 than** (+ 60 vàng mua Dao nếu chưa có) |

Chỉ số gốc của vũ khí (lô chiều sâu) không đổi; nâng cấp cộng thêm lên một bản sao (`GameState.get_active_weapon()`).

### 7.2 Mô phỏng

- Sau khi lên cấp lửa 5 và mua xong Búa, người chơi mua vũ khí còn thiếu (Dao Phay Bếp) rồi rèn hết 9 cấp, cấp rẻ trước (`EconomySim.forge_plan`). Mô hình giả định không rèn trước cấp lửa 5 (người chơi rèn sớm sẽ lên cấp lửa chậm hơn).
- Nhịp cấp lửa không đổi so với mục 6 (bình thường 2/4/8/11, giỏi 2/3/7/9, chậm 2/4/9/12).

| Cách chơi | Cấp lửa 5 | Rèn xong cả 3 | Số ngày sau cấp 5 | Giới hạn bởi | Than còn lúc xong |
|---|---|---|---|---|---|
| **Mục tiêu** | | | **8–10** | | |
| Bình thường | ngày 11 | ngày 20 | **9** | vàng (98/ngày) | khoảng 80 |
| Giỏi | ngày 9 | ngày 18 | **9** | vàng (110/ngày) | khoảng 125 |
| Chậm | ngày 12 | ngày 24 | 12 | than (10/chuyến) | khoảng 7 |

- Test: `tests/test_economy.gd::test_forging_everything_takes_8_to_10_days_after_level_5` (bình thường và giỏi trong 8–10 ngày, chậm cũng xong).
- **Than:** người bình thường vẫn dư khoảng 80 than khi rèn xong (lúc đạt cấp 5 có sẵn khoảng 100, mỗi chuyến thêm 16). Lò Rèn hút khoảng 170 than, nên than dư ngừng tăng trong 9 ngày rèn, nhưng không về 0. Người chơi chậm thì than là giới hạn. Muốn hút hết than của người bình thường cần giá than gần gấp đôi, khi đó người chậm mất khoảng 20 ngày; chưa làm, là câu hỏi cảm nhận khi chơi thử.

## 7b. Lô bot B0 (2026-12-06)

| Thay đổi | Trước | Sau |
|---|---|---|
| Cánh Dơi rơi | 10% | 25% |
| Thợ Mỏ Già trả | 50 | 40 |
| Nhịp thường (ngày lên lửa 2/3/4/5) | 2/4/8/11 | 2/4/7/9 |
| Nhịp chậm | 2/4/9/12 | 2/4/8/10 |
| Nhịp giỏi | 2/3/7/9 | 2/4/7/9 |
| Rèn hết (thường) | ngày 20 | ngày 17 |

Với 25% Cánh Dơi, số khách mỗi ngày giới hạn thu nhập, nên kỹ năng không còn rút ngắn số ngày. Nhịp tính bằng phút thật do bot đo (B2, `docs/BOT_REPORT.md`) là mục tiêu chính từ lô này.

## 7c. Lô Rừng Tro (2026-12-11)

Phần mỏ và demo **không đổi** (giá lửa 1–5, khách cũ, rèn 3 vũ khí cũ). Mục này chỉ tính phần mở sau khi hạ Quản Đốc.

### 7c.1 Nguồn thu mới

| Nguồn | Lượng | Ghi chú |
|---|---|---|
| Gỗ Tro (thân cây đổ) | 2–3 mỗi thân, trung bình ~1,25 thân/phòng | Chuyến dọn hết ≈ 17 gỗ; người chơi thường ≈ 10 |
| Lão Gạc Tro | lần đầu 10 + 4–6 gỗ, sau đó 4–6 | |
| Quả Mọng Đêm | 2–3 mỗi bụi, ~1,1 bụi/phòng | ≈ 15/chuyến dọn hết |
| Thịt Sói | 50 % mỗi con, ~0,9 đàn (2–3 con)/phòng | ≈ 6/chuyến |
| Nhựa Cây | Gốc Rễ Rỗng, ~0,75/phòng | ≈ 6/chuyến |
| Thợ Săn Tro | 45 vàng/ngày (Thịt Sói Nướng Nhựa) | thêm vào ~130 vàng/ngày của 4 khách mỏ |
| Phòng trọ | 12 vàng/phòng/đêm + 10 tiền ăn sáng; phòng sưởi +8 (đốt 1 gỗ) | cấp 6: 2 phòng ≈ 44/ngày; cấp 7: 3 phòng sưởi ≈ 90/ngày |
| Nhiệm vụ Đường Tro | 60 vàng một lần | |

### 7c.2 Chỗ tiêu

| Chỗ tiêu | Vàng | Gỗ | Than | Lặp lại? |
|---|---|---|---|---|
| Lửa cấp 6 | 460 (trước D1: 300) | 20 | 30 | một lần |
| Lửa cấp 7 | 490 (trước D1: 450) | 35 | 40 | một lần |
| Rìu Tiều Phu + rèn 3 cấp | 120 + 360 | – | 66 | một lần |
| Phòng sưởi (cấp 7) | – | ≤ 3/ngày | – | **mỗi ngày** (đổi lấy +8 vàng/phòng) |
| Hầm Thịt Sói Hun Khói | – | 2/món | – | mỗi lần nấu |
| **Đêm Lửa Lớn** (mới, cấp 7) | **80** 🧪 | **6** 🧪 | – | **mỗi chuyến**: +1 máu tối đa cho chuyến kế |

### 7c.3 Kết luận

- **Gỗ:** từ khi mở rừng tới cấp 7 cần 55 gỗ ≈ 5–6 chuyến rừng của người chơi thường. Sau cấp 7, mỗi ngày phòng sưởi tiêu ≤ 3, Đêm Lửa Lớn 6, Hầm Thịt Sói 2: ≈ 11 gỗ/ngày, xấp xỉ một chuyến rừng thường (≈ 10). Gỗ không dồn mãi.
- **Vàng:** trước cấp 7 có 750 vàng lửa + 480 rìu. Sau cấp 7 và rèn xong, thu ≈ 250 vàng/ngày (khách ≈ 165 + phòng trọ ≈ 90), Đêm Lửa Lớn lấy 80/chuyến. Vàng vẫn tăng chừng 170/ngày nhưng **luôn có chỗ tiêu** lặp lại được. Nếu muốn vàng không dồn, cần một chỗ tiêu lớn hơn ở lô sau (❓ câu hỏi cho chủ dự án).
- **Than:** rừng không có than. Lửa 6–7 (70 than) và rèn rìu (66 than) kéo người chơi về mỏ, nên hai khu bổ sung cho nhau thay vì khu mới thay thế khu cũ.

### 7c.4 Đo bằng bot (`preset=forest_econ`, `docs/BOT_REPORT_FOREST_ECON.md`)

Bot bắt đầu từ trạng thái "vừa hết demo" (lửa 5, Búa rèn 1, 150 vàng, 20 than), chơi tới khi lửa 7 + 1 Đêm Lửa Lớn hoặc hết 120 phút. Ngày và phút tính **từ lúc hết demo**.

| | Giỏi | Thường | Kém |
|---|---|---|---|
| Lửa 6: ngày / phút | 8 / 21 | 10 / 22 | 26 / 64 (2/3 ván) |
| Lửa 7: ngày / phút | 21 / 57 | 24 / 57 (2/3 ván) | chưa tới |
| Hạ Lão Gạc | 3/3 | 2/3 | 0/3 |
| Đêm Lửa Lớn | 2 | 2 | 0 |

- Lửa 7 sau khoảng một giờ chơi sau demo với người chơi giỏi/thường: đủ dài cho một "hậu demo", không cần chỉnh giá cấp 6–7.
- Kiểu Kém không tới cấp 7 vì chết 21 % mỗi chuyến rừng và mất túi đồ; đây là đúng hướng (rừng là khu thứ hai, khó hơn).
- Số lần Đêm Lửa Lớn thấp vì bot dừng ngay sau lần đầu (đó là điều kiện kết thúc), và một ván bị kẹt do lỗi bot (bấm nút Nhóm Lửa đã ẩn ở cấp tối đa, đã sửa bot và tắt nút ẩn).

## 7d. Demo mới (C4.4, 2026-12-12)

Đo bằng `preset=demo` (giỏi/thường/kém × 4 seed, từ Chơi mới tới màn hết demo ở cầu thang 2-13), sau C4.1–C4.3 (rèn vũ khí bằng vàng + than, Lò Rèn từ lửa 2, Lời Thì Thầm). Báo cáo đầy đủ: `docs/BOT_REPORT_DEMO.md`.

| Kiểu | Tới hết demo | Phút (trung vị, min–max) | Chết mỗi chuyến | Lửa 2 / 3 / 4 / 5 (phút) | Vàng còn lúc hết demo |
|---|---|---|---|---|---|
| Giỏi | 4/4 | 29,6 (17,6–66,7) | 0 % | 8,7 / 16,0 / 21,6 / 29,6 | 10–240 |
| Thường | 4/4 | **65,2 (46,1–82,9)** | 14 % | 5,4 / 11,1 / 16,1 / 23,9 | 200–555 |
| Kém | 4/4 | 38,0 (34,5–56,6) | 20 % | 5,2 / 10,7 / 15,0 / 23,0 | 55–323 |

- **Mục tiêu 45–70 phút cho kiểu thường: đạt** (3/4 ván trong khoảng, 1 ván 83 phút). Trước C4.1 (mua vũ khí ở giá, không tốn than) thường chỉ 24–41 phút.
- **Thử tăng giá lửa cấp 3–5** (120+14, 220+24, 300+30 thay 80+10, 150+18, 250+25) để lửa đi chậm như bảng UNLOCKS.md: kiểu thường 2/4 ván **không tới hết demo trong 100 phút**, 2 ván còn lại 74–76 phút. **Đã trả về giá cũ.** Lửa mạnh lên (máu, Hơi Ấm) là thứ giúp hạ mini-boss, nên làm chậm lửa kéo dài demo quá nhiều.
- Kiểu kém nhanh hơn thường là do luật của bot (bot kém đợi 2 chuyến sau khi thua mini-boss và về sớm hơn, nên ít chết mất túi), không phải game dễ hơn cho người kém.
- **Còn mở cho chủ dự án:** lửa cấp 5 tới ở khoảng phút 24, trước hết demo 40 phút; vàng dư 200–555 lúc hết demo (chỗ tiêu trong demo: rèn Dao 60, Búa 120, nâng cấp vũ khí). Bảng ngày của UNLOCKS.md (lửa 4 ở cuối demo) chưa khớp. Hướng có thể: thêm chỗ tiêu vàng trong demo (ví dụ đồ trang trí quán, trả tiền mở thang máy) thay vì đẩy giá lửa.

## 7e. Nhân viên (Lô Nhân Viên, 2026-12-18) 🧪

Đo bằng bot `trial=staff` (kiểu thường, 40 phút chơi): bắt đầu như người vừa hạ cả Quản Đốc lẫn Lão Gạc Tro, lửa cấp 7, có Chìa Sắt, đủ công thức rừng, +150 vàng + 10 Gỗ Tro. `staff=0` không thuê; `staff=3` thuê theo thứ tự Phụ Bếp → Chạy Bàn → Khuân Vác ngay khi có phí thuê + 60 vàng dự trữ. Bot vẫn đốt Đêm Lửa Lớn và rèn như bình thường.

| Số người | Lương/ngày | Ván | Ngày chơi trong 40 phút | Vàng tăng mỗi ngày (nửa sau) | Vàng cuối |
|---|---|---|---|---|---|
| 0 | 0 | 3 seed | 13–16 | **+75 … +97** (trung bình ~88) | 1031–1369 |
| 3 (Khuân Vác lương 30) | 65 | 2 seed | 16–17 | +17 … +20 | 195–220 |
| 3 (Khuân Vác lương 25, **chốt**) | 60 | 3 seed | 14–18 | **+15 … +53** (trung bình ~36) | 152–471 |

- **Không thuê:** vàng tăng đều ~88/ngày, không có chỗ tiêu nào đủ lớn sau lửa 7 (đúng như mục 7c: Đêm Lửa Lớn hút một phần).
- **Thuê đủ 3:** vàng tăng chậm hơn khoảng 2,5 lần nhưng **vẫn dương** (có lời). Có ngày vàng chạm 0–5 rồi hồi lại: khi thiếu tiền người cuối bảng nghỉ một ngày, nên quán tự điều chỉnh, không bao giờ âm.
- Ngoài vàng, nhân viên trả bằng **thời gian và hàng**: bot có nhân viên chơi được nhiều ngày hơn trong cùng 40 phút (14–18 so với 13–16) vì không phải đứng chờ bếp và bưng từng món; Khuân Vác mang 2 than + 2 nấm (+2 gỗ) mỗi sáng.
- Lương 30 cho Khuân Vác làm lãi chỉ còn ~+18/ngày và hay chạm 0 → hạ còn 25.
- Phí thuê (60 / 80 / 100) chỉ là cửa vào; chỗ tiêu chính là lương 60/ngày, ăn khoảng 2/3 số vàng dư sau lửa 7.
- Bot có giới hạn: không nói chuyện với khách, ít dùng phòng trọ; người thật có thể lời hơn (tiền phòng, boa ăn sáng).

## 7f. Demo sau cải tổ 2 (Lô D1, 2026-12-25) 🧪

- Hệ đánh mới mạnh hơn, bot lao thẳng xuống và xong demo ở phút 13–15 với lửa cấp 2. Vì vậy cầu thang cần lửa quán cấp 3 (xuống tầng 2) và cấp 5 (hết demo), và phần vàng của cấp 3–7 tăng.
- Đo kiểu thường, 4 seed mỗi lần:

| Bước | Phút tới hết demo |
|---|---|
| Không chặn cầu thang | 13–15 |
| Chặn ở cấp 2 và 4, giá cũ | 27–35 |
| Chặn ở cấp 3 và 5, giá cũ | 32–46 (3 ván xong) |
| Giá cuối 120 / 250 / 430 vàng, than 10 / 18 / 24 | **48–54, trung vị 51** |

- Tăng cả than (12 / 22 / 30) thì bot giỏi có hơn 600 vàng mà kẹt ở lửa cấp 4 tới phút 70, vì chết là mất than trong túi. Nên chỉ tăng vàng.
- Mô phỏng (`economy_report.gd`) giờ ra cấp 4 ngày 10, cấp 5 ngày 14 với cách chơi bình thường; mục tiêu ngày trong `test_economy.gd` dời theo (7–11 và 11–16). Bot thật nhanh hơn mô phỏng: cấp 5 ở ngày 8–11.
- Lượt 12 ván sau cùng (`BOT_REPORT_DEMO.md`), trung vị phút hết demo: giỏi 46 (39–59), thường 51 (45–56), kém 49 (45–56), 0 vấn đề. Ba kiểu gần bằng nhau vì vàng để nâng lửa quyết định nhịp, không phải tay đánh.

## 8. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.6 | Lô Rừng Tro: mục 7c (gỗ, phòng trọ, lửa 6–7, Đêm Lửa Lớn làm chỗ tiêu vàng + gỗ lặp lại) |
| 2026-12-12 | 0.8 | C4.4: mục 7d đo demo mới bằng bot, thử tăng giá lửa 3–5 rồi trả về |
| 2026-12-04 | 0.5 | S0: bỏ đổi vàng lấy than; Lò Rèn 3 cấp mỗi vũ khí, mô phỏng rèn sau cấp 5, mục 7 |
| 2026-12-04 | 0.4 | Cuối lô chiều sâu: mô phỏng có 3 khách, 5 món, rêu, Cánh Dơi, vũ khí; Cánh Dơi 10%, rêu 1/bụi, Thợ Mỏ Già 50, Người Đưa Thư 20; mục 7 |
| 2026-11-28 | 0.1 | Bản đầu (VS-E1): 5 cấp lửa, Than Hồng, giá Súp 30, mô phỏng 3 cách chơi |
| 2026-12-04 | 0.3 | L1: mô phỏng lấy trung bình 400 bố cục mỏ ngẫu nhiên |
| 2026-12-04 | 0.2 | L0: 3 vỉa mỗi chuyến, 5 nấm mọc sẵn, cấp 5 cần 25 than, đổi 15 vàng lấy 1 than (3 lần/ngày); mô phỏng có đổi than |
| 2026-12-18 | 0.9 | Lô Nhân Viên: mục 7e đo bằng bot `trial=staff`, lương Khuân Vác 30 → 25 |
| 2026-12-25 | 1.0 | Lô D1: giá vàng lửa cấp 3–7, cầu thang cần lửa quán, mục 7f |
