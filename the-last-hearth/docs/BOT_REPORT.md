# THE LAST HEARTH — Báo cáo bot chơi thử

> **Bản B2 = số liệu TRƯỚC khi sửa lỗi và chỉnh nhịp ở B3.** B3 chạy lại và ghi đè file này.

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-06T08:27:56. Lệnh: `run_bots.gd -- preset=full report=user://bot_runs/BOT_REPORT_before.md`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 8 | 8 | 8 |
| Tới màn hết demo | 7/8 | 8/8 | 3/8 |
| Phút tới hết demo (trung vị, min–max) | 16,0 (13,6–26,6) | 25,0 (20,5–34,0) | 49,4 (28,9–57,3) |
| Phút mỗi ngày (trung vị) | 1,6 | 1,3 | 1,2 |
| Lửa cấp 2: ngày / phút | 2,5 / 2,3 | 3,0 / 3,0 | 2,5 / 2,5 |
| Lửa cấp 3: ngày / phút | 4,0 / 5,2 | 4,5 / 5,5 | 5,0 / 5,5 |
| Lửa cấp 4: ngày / phút | 6,0 / 9,0 | 6,0 / 8,3 | 10,5 / 12,0 |
| Lửa cấp 5: ngày / phút | 11,0 / 16,6 (2/8 ván) | 8,0 / 14,5 (5/8 ván) | 27,5 / 30,6 |
| Chuyến xuống mỏ (tổng) | 117 | 148 | 356 |
| Chết mỗi chuyến | 15% (17/117) | 9% (14/148) | 41% (146/356) |
| Lần đánh boss tới khi thắng (trung vị, max) | 4,0 (max 12); 1 ván chưa thắng | 4,5 (max 11) | 5,0 (max 5); 5 ván chưa thắng |
| Trận boss thắng dài (giây, trung vị, min–max) | 23,9 (17,6–48,9) | 18,4 (16,7–26,2) | 18,3 (14,8–19,2) |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 1,6 (567) | 1,6 (657) | 1,6 (1647) |
| coal_beetle | 6,5 (105) | 5,9 (134) | 4,1 (374) |
| hollow_miner | 4,3 (228) | 3,6 (275) | 1,8 (654) |
| hollow_thrower | 2,6 (201) | 2,6 (278) | 2,3 (639) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 84 | 10,5 |
| boss | 104 | 13,0 |
| cavern | 99 | 12,4 |
| coal_seam | 141 | 17,6 |
| crossroads | 66 | 8,2 |
| hall | 52 | 6,5 |
| nooks | 57 | 7,1 |
| pillars | 56 | 7,0 |
| ring | 50 | 6,2 |
| split | 70 | 8,8 |
| start | 13 | 1,6 |

## 4. Lỗi và vấn đề

### Thanh máu boss ẩn khi người chơi còn trong phòng boss — 38 lần, 19 ván

- good seed 2, ngày 8, phút 12,9: at (206.3289, -244.0969). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 verbose=1`
- good seed 1, ngày 11, phút 15,2: at (1171.738, 621.4034). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 4, ngày 8, phút 17,0: at (2.787663, 666.1649). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 9, phút 19,0: at (393.7468, 646.584). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 3, ngày 14, phút 20,3: at (789.0662, 604.6255). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 verbose=1`

### Người chơi đứng yên > 20 s (không mở UI) — 3 lần, 3 ván

- good seed 1, ngày 11, phút 15,6: at (1171.738, 621.4034), level dungeon, seconds 20.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 5, ngày 10, phút 14,1: at (-575.8427, 530.5278), level dungeon, seconds 20.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=good chaos=0 verbose=1`
- good seed 8, ngày 9, phút 14,2: at (407.8843, 641.6951), level dungeon, seconds 20.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=8 style=good chaos=0 verbose=1`

### Nằm trong tường — 10 lần, 9 ván

- good seed 5, ngày 9, phút 13,1: at (1158.35, -351.6617), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=good chaos=0 verbose=1`
- good seed 6, ngày 8, phút 11,2: at (1158.471, 417.4093), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=6 style=good chaos=0 verbose=1`
- normal seed 5, ngày 27, phút 31,6: at (1167.246, 417.8835), level dungeon, who hollow_foreman. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=normal chaos=0 verbose=1`
- normal seed 5, ngày 27, phút 31,7: at (1161.901, 416.2742), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=normal chaos=0 verbose=1`
- normal seed 7, ngày 22, phút 28,3: at (774.9285, -89.7785), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=7 style=normal chaos=0 verbose=1`

### Khung hình > 50 ms — 2 lần, 2 ván (số đo, không tính là lỗi)

- normal seed 6, ngày 12, phút 17,4: enemies 30.0, level dungeon, ms 72.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=6 style=normal chaos=0 verbose=1`
- poor seed 3, ngày 3, phút 2,6: enemies 22.0, level dungeon, ms 51.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=poor chaos=0 verbose=1`

### Ra ngoài bản đồ — 2 lần, 1 ván

- normal seed 6, ngày 13, phút 18,3: at (1212.289, -291.0585), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=6 style=normal chaos=0 verbose=1`

### Một ngày kéo dài > 10 phút — 1 lần, 1 ván

- good seed 7, ngày 30, phút 44,6: seconds 600.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=7 style=good chaos=0 verbose=1`

### Đồ tự sinh khi về quán — 2 lần, 2 ván

- poor seed 3, ngày 11, phút 10,3: died true, expected 1.0, item cave_mushroom, now 2.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=poor chaos=0 verbose=1`
- poor seed 5, ngày 13, phút 15,6: died true, expected 1.0, item bat_wing, now 2.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=poor chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 2 | 13,6 | 13,6 | 9 | 8 | 0 | 3 | 16 | 1 |
| good | 1 | 16,0 | 16,0 | 12 | 11 | 2 | 3 | 14 | 2 |
| good | 4 | 20,2 | 20,2 | 10 | 9 | 1 | 4 | 30 | 2 |
| good | 3 | 24,5 | 24,5 | 18 | 17 | 0 | 5 | 20 | 3 |
| good | 5 | 14,9 | 14,9 | 11 | 10 | 2 | 5 | 29 | 5 |
| good | 8 | 14,6 | 14,6 | 10 | 9 | 0 | 3 | 33 | 3 |
| good | 6 | 26,6 | 26,6 | 25 | 24 | 7 | 12 | 14 | 5 |
| normal | 1 | 22,9 | 22,9 | 13 | 12 | 0 | 1 | 15 | 1 |
| normal | 3 | 23,1 | 23,1 | 12 | 11 | 0 | 2 | 18 | 0 |
| normal | 2 | 29,3 | 29,3 | 24 | 23 | 3 | 5 | 22 | 3 |
| normal | 4 | 23,7 | 23,7 | 20 | 19 | 3 | 4 | 30 | 1 |
| normal | 6 | 26,3 | 26,3 | 21 | 20 | 2 | 5 | 73 | 6 |
| normal | 5 | 34,0 | 34,0 | 30 | 29 | 4 | 11 | 31 | 5 |
| good | 7 | chưa | 60,0 | 30 | 29 | 5 | 15 | 31 | 4 |
| normal | 7 | 31,3 | 31,3 | 25 | 24 | 2 | 10 | 39 | 3 |
| normal | 8 | 20,5 | 20,5 | 11 | 10 | 0 | 1 | 30 | 1 |
| poor | 1 | 57,3 | 57,3 | 46 | 45 | 16 | 5 | 22 | 2 |
| poor | 2 | chưa | 60,0 | 42 | 41 | 18 | 6 | 22 | 0 |
| poor | 3 | chưa | 60,0 | 58 | 57 | 25 | 4 | 51 | 2 |
| poor | 4 | chưa | 60,0 | 52 | 51 | 20 | 8 | 25 | 0 |
| poor | 7 | 28,9 | 28,9 | 22 | 21 | 6 | 1 | 12 | 1 |
| poor | 5 | 49,4 | 49,4 | 40 | 39 | 16 | 5 | 17 | 2 |
| normal chaos | 101 | chưa | 26,9 | 24 | 27 | 5 | 3 | 12 | 2 |
| poor | 6 | chưa | 60,0 | 51 | 50 | 22 | 5 | 13 | 1 |
| normal chaos | 102 | chưa | 26,0 | 24 | 27 | 7 | 5 | 19 | 1 |
| poor | 8 | chưa | 60,0 | 53 | 52 | 23 | 4 | 15 | 0 |
| normal chaos | 103 | chưa | 25,7 | 23 | 29 | 7 | 2 | 17 | 0 |
| normal chaos | 104 | chưa | 27,6 | 23 | 26 | 3 | 0 | 25 | 0 |
