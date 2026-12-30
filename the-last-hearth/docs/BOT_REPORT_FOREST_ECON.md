# NAMES IN THE ASH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-11T11:43:17. Lệnh: `run_bots.gd -- preset=forest_econ`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 3 | 3 | 3 |
| Tới màn hết demo | 0/3 | 0/3 | 0/3 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 2,9 | 2,8 | 2,7 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 59 | 84 | 139 |
| Chết mỗi chuyến | 3% (2/59) | 4% (3/84) | 28% (39/139) |
| Lần đánh boss tới khi thắng (trung vị, max) | – | – | – |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Rừng Tro: chuyến (tổng) | 27 | 45 | 72 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 7% (2/27) | 4% (2/45) | 21% (15/72) |
| Hạ Lão Gạc Tro | 3/3 | 2/3 | 0/3 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 2,0 (1,0–4,0) | 5,5 (5,0–6,0) | – |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 69,7 (59,0–70,8) | 48,7 (40,0–57,5) | – |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 17,2 (13,0–22,9) | 28,9 (28,4–29,5) | – |
| Lửa cấp 6: ngày / phút | 8,0 / 21,2 | 10,0 / 21,5 | 26,5 / 64,0 (2/3 ván) |
| Lửa cấp 7: ngày / phút | 21,0 / 57,2 | 23,5 / 57,3 (2/3 ván) | chưa tới |
| Đêm Lửa Lớn (lần, tổng) | 2 | 2 | 0 |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 1,3 (178) | 1,9 (208) | 1,9 (290) |
| ash_wisp | 1,4 (69) | 1,1 (98) | 1,2 (170) |
| ash_wolf | 1,1 (182) | 1,1 (290) | 1,3 (387) |
| coal_beetle | 6,7 (59) | 5,2 (54) | 3,0 (71) |
| hollow_miner | 1,7 (72) | 1,7 (82) | 1,7 (110) |
| hollow_root | 13,7 (41) | 8,4 (51) | 6,4 (137) |
| hollow_thrower | 2,6 (90) | 2,5 (77) | 1,8 (113) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 12 | 4,0 |
| berry_hollow | 10 | 3,3 |
| boss | 87 | 29,0 |
| burnt_grove | 5 | 1,7 |
| cavern | 26 | 8,7 |
| coal_seam | 41 | 13,7 |
| crossroads | 22 | 7,3 |
| deadfall | 2 | 0,7 |
| glade | 3 | 1,0 |
| hall | 15 | 5,0 |
| nooks | 16 | 5,3 |
| pillars | 15 | 5,0 |
| ring | 13 | 4,3 |
| root_den | 26 | 8,7 |
| split | 16 | 5,3 |
| start | 2 | 0,7 |
| stump_ring | 14 | 4,7 |
| thicket | 7 | 2,3 |
| twin_paths | 12 | 4,0 |

## 4. Lỗi và vấn đề

### Quái đuổi mà đứng yên > 8 s — 1 lần, 1 ván

- good seed 3, ngày 1, phút 2,1: at (184.0, 652.0), player (142.1125, 538.1028), who hollow_root. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=forest verbose=1`

### Nằm trong tường — 1 lần, 1 ván

- good seed 3, ngày 6, phút 16,6: at (759.474, -89.19388), level forest, who ash_wolf. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=forest verbose=1`

### Người chơi đứng yên > 20 s (không mở UI) — 36 lần, 9 ván

- good seed 3, ngày 6, phút 18,1: at (729.927, 234.2652), goal walk, level forest, seconds 20.0, target @Area2D@1570 (713.4866, 239.0509). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=forest verbose=1`
- good seed 1, ngày 1, phút 1,9: at (230.8172, 297.9983), goal walk, level forest, seconds 20.0, target Pickup (245.1441, 302.1544). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=forest verbose=1`
- good seed 1, ngày 14, phút 40,8: at (-74.11214, 234.0154), goal walk, level forest, seconds 20.0, target @Area2D@4092 (-58.27646, 237.7969). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=forest verbose=1`
- good seed 2, ngày 3, phút 7,3: at (261.9655, 553.8324), goal walk, level forest, seconds 20.0, target @Area2D@846 (246.1124, 557.9052). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=forest verbose=1`
- good seed 2, ngày 8, phút 22,5: at (-70.20341, 431.7084), goal walk, level forest, seconds 20.0, target Pickup (-56.69408, 437.6725). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=forest verbose=1`

### Khung hình > 50 ms — 3 lần, 2 ván (số đo, không tính là lỗi)

- good seed 1, ngày 11, phút 29,0: enemies 0.0, level tavern, ms 57.8. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=forest verbose=1`
- good seed 1, ngày 22, phút 57,2: enemies 0.0, level tavern, ms 64.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=forest verbose=1`
- normal seed 1, ngày 25, phút 65,0: enemies 0.0, level tavern, ms 67.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`

### Mất đồ khi về quán (không chết) — 3 lần, 3 ván

- good seed 2, ngày 19, phút 52,9: died false, expected 17.0, item ash_wood, now 15.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=forest verbose=1`
- normal seed 1, ngày 26, phút 70,7: died false, expected 7.0, item ash_wood, now 6.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=forest verbose=1`
- normal seed 3, ngày 23, phút 55,4: died false, expected 8.0, item ash_wood, now 6.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=normal chaos=0 trial=forest verbose=1`

### Một ngày kéo dài > 10 phút — 2 lần, 2 ván

- good seed 2, ngày 19, phút 62,9: seconds 600.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=forest verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 3 | chưa | 58,2 | 21 | 20 | 0 | 0 | 48 | 3 |
| good | 1 | chưa | 57,3 | 22 | 21 | 0 | 0 | 65 | 2 |
| good | 2 | chưa | 120,0 | 19 | 18 | 2 | 0 | 46 | 5 |
| normal | 1 | chưa | 70,8 | 26 | 25 | 0 | 0 | 68 | 5 |
| normal | 3 | chưa | 55,5 | 23 | 22 | 0 | 0 | 42 | 2 |
| poor | 1 | chưa | 120,0 | 51 | 50 | 14 | 0 | 46 | 6 |
| normal | 2 | chưa | 120,0 | 38 | 37 | 3 | 0 | 34 | 3 |
| poor | 2 | chưa | 120,0 | 46 | 45 | 14 | 0 | 37 | 6 |
| poor | 3 | chưa | 120,0 | 45 | 44 | 11 | 0 | 32 | 11 |
