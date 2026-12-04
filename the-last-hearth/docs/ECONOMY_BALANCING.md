# THE LAST HEARTH — Cân bằng kinh tế

> Phiên bản: 0.2 · Cập nhật: 2026-12-04 · Phạm vi: VS-E1 (Ngọn Lửa Gốc) + L0 cân bằng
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
| Đổi vàng lấy Than Hồng (panel lò sưởi) | **15 vàng / 1 than, tối đa 3 lần mỗi ngày**, than vào thẳng kho; ẩn ở cấp tối đa | `hearth_levels.tres` (`trade_gold_per_ember`, `trade_max_per_day`) |

## 2. Các cấp Ngọn Lửa Gốc

| Cấp | Giá | Mở khóa | Tổng vàng / than đã tiêu |
|---|---|---|---|
| 1 | (bắt đầu) | Ngọn lửa le lói | 0 / 0 |
| 2 | 30 vàng + 5 Than Hồng | Bếp nấu 2 bát một lần (4 nấm ra 2 bát), thời gian nấu × 0,6 | 30 / 5 |
| 3 | 80 + 10 | Thêm một Lữ Khách mỗi ngày (bàn thứ hai) | 110 / 15 |
| 4 | 150 + 18 | +1 máu tối đa vĩnh viễn (cộng dồn với Súp Nấm) | 260 / 33 |
| 5 | 250 + **25** (trước L0: 28) | Né lướt xa hơn: tốc độ lướt × 1,45, cùng thời gian, cùng i-frame (khoảng 40 px thành 57 px) | 510 / 58 |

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

- `tests/test_economy.gd`: chạy mô phỏng trên dữ liệu thật. Cách chơi bình thường phải đạt cấp 2 ở ngày 2–3, cấp 3 ở ngày 4–6, cấp 4 ở ngày 7–9, cấp 5 ở ngày 11–13. Đổi giá hay số rơi mà lệch nhịp thì test báo đỏ.
- In bảng đầy đủ (PowerShell):
  `& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Godot_v4.7.2\TheLastHearth\the-last-hearth" -s res://tests/economy_report.gd`

## 6. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-11-28 | 0.1 | Bản đầu (VS-E1): 5 cấp lửa, Than Hồng, giá Súp 30, mô phỏng 3 cách chơi |
| 2026-12-04 | 0.3 | L1: mô phỏng lấy trung bình 400 bố cục mỏ ngẫu nhiên |
| 2026-12-04 | 0.2 | L0: 3 vỉa mỗi chuyến, 5 nấm mọc sẵn, cấp 5 cần 25 than, đổi 15 vàng lấy 1 than (3 lần/ngày); mô phỏng có đổi than |
