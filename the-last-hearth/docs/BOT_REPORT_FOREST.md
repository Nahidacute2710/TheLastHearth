# NAMES IN THE ASH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-25T17:19:02. Lệnh: `run_bots.gd -- preset=forest jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 6 | 6 | 6 |
| Tới màn hết demo | 0/6 | 0/6 | 0/6 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 7,0 | 7,5 | 6,0 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 62 | 63 | 100 |
| Chết mỗi chuyến | 3% (2/62) | 8% (5/63) | 19% (19/100) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (6 ván có đánh) | chưa thắng (6 ván có đánh) | chưa thắng (6 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Rừng Tro: chuyến (tổng) | 21 | 23 | 48 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 10% (2/21) | 22% (5/23) | 38% (18/48) |
| Hạ Lão Gạc Tro | 6/6 | 6/6 | 2/6 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 145,1 (132,9–170,8) | 160,5 (123,2–186,8) | 123,3 (97,7–149,0) |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 34,6 (24,8–43,2) | 37,5 (30,3–46,5) | 48,1 (42,9–53,3) |
| Lửa cấp 6: ngày / phút | 3,0 / 13,9 | 3,0 / 18,2 | 3,5 / 14,9 |
| Lửa cấp 7: ngày / phút | 6,0 / 29,9 (3/6 ván) | 6,0 / 33,4 (3/6 ván) | 7,5 / 38,8 |
| Đêm Lửa Lớn (lần, tổng) | 2 | 4 | 14 |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_alpha | 57,3 (9) | 55,1 (8) | 50,9 (10) |
| ash_bat | 2,3 (12) | 3,6 (12) | 3,8 (30) |
| ash_wisp | 2,2 (164) | 3,6 (177) | 3,7 (220) |
| ash_wolf | 4,2 (315) | 4,1 (323) | 4,4 (424) |
| brood_mother | 37,1 (4) | 43,5 (2) | 44,7 (3) |
| chain_overseer | – | 34,1 (1) | 33,3 (3) |
| coal_beetle | 6,7 (6) | 4,4 (5) | 1,7 (19) |
| elder_root | 65,3 (9) | 58,4 (10) | 65,1 (4) |
| hollow_burner | 4,4 (82) | 4,8 (80) | 4,8 (120) |
| hollow_miner | 4,1 (45) | 4,8 (32) | 4,0 (85) |
| hollow_root | 6,4 (118) | 6,5 (137) | 6,7 (179) |
| hollow_thrower | 7,7 (4) | 8,2 (5) | 8,8 (13) |
| lamp_snuffer | 62,8 (10) | 62,1 (6) | 54,6 (9) |
| mother_wisp | 64,1 (1) | – | – |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 1 | 0,2 |
| 1-06 | 1 | 0,2 |
| 1-10 | 3 | 0,5 |
| 3-02 | 3 | 0,5 |
| 3-03 | 3 | 0,5 |
| 3-05 | 2 | 0,3 |
| 3-06 | 9 | 1,5 |
| 3-08 | 1 | 0,2 |
| 3-11 | 2 | 0,3 |
| hành lang / cửa | 41 | 6,8 |
| R1-05 | 2 | 0,3 |
| R1-06 | 8 | 1,3 |
| R1-08 | 4 | 0,7 |
| R1-09 | 7 | 1,2 |
| R1-10 | 40 | 6,7 |
| R1-11 | 3 | 0,5 |
| R1-12 | 1 | 0,2 |
| R1-13 | 2 | 0,3 |
| R2-06 | 6 | 1,0 |
| R2-07 | 1 | 0,2 |
| R2-08 | 1 | 0,2 |
| R2-10 | 9 | 1,5 |
| R2-11 | 2 | 0,3 |
| R2-12 | 7 | 1,2 |
| R3-02 | 3 | 0,5 |
| R3-03 | 7 | 1,2 |
| R3-04 | 1 | 0,2 |
| R3-06 | 11 | 1,8 |
| R3-07 | 1 | 0,2 |
| R3-08 | 18 | 3,0 |
| R3-09 | 3 | 0,5 |
| R3-10 | 57 | 9,5 |
| R3-11 | 7 | 1,2 |
| R3-12 | 2 | 0,3 |
| R4-02 | 4 | 0,7 |
| R4-06 | 35 | 5,8 |
| R4-08 | 5 | 0,8 |
| R4-09 | 11 | 1,8 |
| R4-10 | 8 | 1,3 |
| R4-11 | 9 | 1,5 |
| R4-12 | 71 | 11,8 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 111 lần, 18 ván (số đo, không tính là lỗi)

- good seed 4, ngày 3, phút 14,0: enemies 0.0, level tavern, ms 97.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 trial=forest verbose=1`
- good seed 4, ngày 3, phút 14,1: enemies 0.0, level tavern, ms 69.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 trial=forest verbose=1`
- good seed 4, ngày 4, phút 21,7: enemies 0.0, level tavern, ms 67.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 trial=forest verbose=1`
- good seed 4, ngày 4, phút 21,9: enemies 0.0, level tavern, ms 64.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 trial=forest verbose=1`
- good seed 2, ngày 2, phút 5,9: enemies 0.0, level tavern, ms 65.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=forest verbose=1`

### Nằm trong tường — 1 lần, 1 ván

- normal seed 2, ngày 7, phút 46,4: at (1761.672, 1569.819), level forest, who ash_antler. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 trial=forest verbose=1`

### lost_player — 1 lần, 1 ván

- poor seed 3, ngày 8, phút 47,6: at (288.9516, 809.9105), goal use Interactable (320.0, 726.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=poor chaos=0 trial=forest verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 4 | chưa | 29,6 | 5 | 8 | 0 | 1 | 97 | 0 |
| good | 2 | chưa | 33,5 | 5 | 8 | 0 | 2 | 127 | 0 |
| good | 3 | chưa | 43,8 | 8 | 14 | 1 | 2 | 108 | 0 |
| good | 1 | chưa | 45,5 | 8 | 14 | 0 | 2 | 114 | 0 |
| good | 6 | chưa | 25,6 | 4 | 6 | 0 | 1 | 98 | 0 |
| good | 5 | chưa | 37,3 | 7 | 12 | 1 | 2 | 138 | 0 |
| normal | 1 | chưa | 32,5 | 5 | 8 | 0 | 1 | 176 | 0 |
| normal | 2 | chưa | 48,2 | 8 | 14 | 1 | 2 | 155 | 1 |
| normal | 4 | chưa | 34,6 | 5 | 8 | 0 | 1 | 172 | 0 |
| normal | 3 | chưa | 42,5 | 7 | 11 | 2 | 2 | 145 | 0 |
| normal | 5 | chưa | 45,2 | 8 | 14 | 1 | 2 | 122 | 0 |
| normal | 6 | chưa | 31,8 | 5 | 8 | 1 | 1 | 221174 | 0 |
| poor | 1 | chưa | 44,4 | 6 | 10 | 0 | 1 | 221185 | 0 |
| poor | 2 | chưa | 59,9 | 11 | 16 | 4 | 3 | 221166 | 0 |
| poor | 3 | chưa | 54,2 | 10 | 15 | 1 | 2 | 221173 | 1 |
| poor | 4 | chưa | 59,9 | 11 | 20 | 4 | 3 | 169 | 0 |
| poor | 5 | chưa | 60,0 | 12 | 22 | 4 | 1 | 125 | 0 |
| poor | 6 | chưa | 59,9 | 13 | 17 | 6 | 3 | 136 | 0 |
