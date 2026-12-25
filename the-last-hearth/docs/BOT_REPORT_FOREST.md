# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-25T10:15:46. Lệnh: `run_bots.gd -- preset=forest seeds=1,2,3 jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

> **Ghi chú (Lô D2.1):** ván kém seed 3 bị dừng tay ở phút 46/60. Sau lượt này sửa thêm BUG-024 (đồ rơi sau vật cản) và luật chết giữa cảnh kết; cả hai do chính các ván này tìm ra. Rừng 48 chuyến, Mỏ 24 chuyến: hai phần ba số chuyến ở lại Rừng (trước D2.1: cách ngày lại về Mỏ). Tồn kho xem `redesign/ECONOMY_V2.md` mục 5.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 3 | 3 | 3 |
| Tới màn hết demo | 0/3 | 0/3 | 0/3 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 7,9 | 6,0 | 5,7 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 36 | 57 | 45 |
| Chết mỗi chuyến | 14% (5/36) | 28% (16/57) | 38% (17/45) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (3 ván có đánh) | chưa thắng (3 ván có đánh) | chưa thắng (3 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Rừng Tro: chuyến (tổng) | 30 | 40 | 30 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 17% (5/30) | 35% (14/40) | 57% (17/30) |
| Hạ Lão Gạc Tro | 3/3 | 1/3 | 0/3 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 1,0 (1,0–4,0) | 1,0 (1,0–1,0) | – |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 118,4 (109,7–139,5) | 146,0 (146,0–146,0) | – |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 30,6 (24,3–58,7) | 59,3 (59,3–59,3) | – |
| Lửa cấp 6: ngày / phút | 3,0 / 11,4 | 5,0 / 28,1 (2/3 ván) | chưa tới |
| Lửa cấp 7: ngày / phút | 6,0 / 31,9 (1/3 ván) | chưa tới | chưa tới |
| Đêm Lửa Lớn (lần, tổng) | 1 | 0 | 0 |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_alpha | 50,6 (6) | 48,1 (6) | 60,4 (4) |
| ash_bat | 3,7 (18) | 3,0 (48) | 4,0 (51) |
| ash_wisp | 2,9 (89) | 4,1 (111) | 3,0 (74) |
| ash_wolf | 4,2 (163) | 4,2 (196) | 4,8 (199) |
| brood_mother | 37,3 (2) | 36,7 (4) | 37,3 (3) |
| chain_overseer | 36,7 (2) | 33,2 (3) | 33,0 (6) |
| coal_beetle | 6,7 (6) | 3,6 (17) | 6,6 (13) |
| elder_root | 54,7 (6) | 64,7 (4) | – |
| hollow_burner | 4,2 (38) | 4,5 (59) | 3,5 (58) |
| hollow_miner | 4,5 (51) | 4,4 (135) | 4,3 (144) |
| hollow_root | 6,6 (58) | 6,0 (85) | 5,8 (53) |
| hollow_thrower | 8,0 (8) | 8,8 (28) | 8,5 (32) |
| lamp_snuffer | 51,7 (5) | 52,0 (4) | 48,9 (5) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 4 | 1,3 |
| 1-03 | 3 | 1,0 |
| 1-06 | 5 | 1,7 |
| 1-08 | 10 | 3,3 |
| 1-10 | 4 | 1,3 |
| 1-12 | 4 | 1,3 |
| 3-02 | 5 | 1,7 |
| 3-03 | 6 | 2,0 |
| 3-05 | 3 | 1,0 |
| 3-06 | 21 | 7,0 |
| 3-08 | 3 | 1,0 |
| 3-11 | 2 | 0,7 |
| hành lang / cửa | 18 | 6,0 |
| R1-03 | 2 | 0,7 |
| R1-05 | 2 | 0,7 |
| R1-06 | 5 | 1,7 |
| R1-08 | 4 | 1,3 |
| R1-09 | 2 | 0,7 |
| R1-10 | 28 | 9,3 |
| R1-11 | 3 | 1,0 |
| R1-12 | 2 | 0,7 |
| R2-03 | 3 | 1,0 |
| R2-08 | 1 | 0,3 |
| R2-10 | 9 | 3,0 |
| R2-12 | 1 | 0,3 |
| R3-02 | 3 | 1,0 |
| R3-06 | 7 | 2,3 |
| R3-08 | 9 | 3,0 |
| R3-09 | 1 | 0,3 |
| R3-10 | 43 | 14,3 |
| R3-11 | 1 | 0,3 |
| R4-02 | 4 | 1,3 |
| R4-06 | 31 | 10,3 |
| R4-08 | 8 | 2,7 |
| R4-09 | 9 | 3,0 |
| R4-10 | 12 | 4,0 |
| R4-11 | 7 | 2,3 |
| R4-12 | 27 | 9,0 |

## 4. Lỗi và vấn đề

- **Ván dừng giữa chừng** (không có dòng kết thúc): kiểu poor seed 3, ở phút 45,9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=poor chaos=0 trial=forest verbose=1`.
### Khung hình > 50 ms — 13 lần, 7 ván (số đo, không tính là lỗi)

- good seed 3, ngày 3, phút 17,4: enemies 0.0, level tavern, ms 61.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=forest verbose=1`
- good seed 3, ngày 3, phút 17,5: enemies 0.0, level tavern, ms 50.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=forest verbose=1`
- normal seed 1, ngày 1, phút 1,5: enemies 20.0, level forest, ms 124.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`
- normal seed 1, ngày 6, phút 37,9: enemies 14.0, level dungeon, ms 104.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`
- normal seed 1, ngày 6, phút 37,9: enemies 14.0, level dungeon, ms 156.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`

### Người chơi đứng yên > 20 s (không mở UI) — 2 lần, 2 ván

- normal seed 1, ngày 3, phút 23,1: at (1660.272, 1389.083), goal walk, level forest, seconds 20.0, target Pickup (1660.275, 1415.827). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`
- normal seed 2, ngày 1, phút 4,8: at (1189.843, 809.3849), goal fight, level forest, seconds 20.0, target . Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 trial=forest verbose=1`

### Đồ tự sinh khi về quán — 1 lần, 1 ván

- normal seed 1, ngày 11, phút 57,8: died true, expected 6.0, item ember_coal, now 9.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`

### Nằm trong tường — 1 lần, 1 ván

- normal seed 2, ngày 9, phút 59,2: at (1748.99, 1555.035), level forest, who ash_antler. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 trial=forest verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 3 | chưa | 25,9 | 4 | 7 | 1 | 1 | 61 | 0 |
| good | 1 | chưa | 31,7 | 5 | 8 | 0 | 2 | 38 | 0 |
| good | 2 | chưa | 59,9 | 12 | 21 | 4 | 4 | 42 | 0 |
| normal | 1 | chưa | 59,9 | 11 | 20 | 6 | 5 | 156 | 2 |
| normal | 2 | chưa | 59,9 | 9 | 17 | 4 | 3 | 136 | 2 |
| normal | 3 | chưa | 59,9 | 11 | 20 | 6 | 4 | 155 | 0 |
| poor | 1 | chưa | 59,9 | 12 | 16 | 6 | 5 | 123 | 0 |
| poor | 2 | chưa | 59,9 | 11 | 16 | 6 | 5 | 164 | 0 |
| poor | 3 | dừng | 45,9 | 0 | 13 | 5 | 3 | 0 | 0 |
