# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-25T06:45:19. Lệnh: `run_bots.gd -- preset=demo jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 3/4 | 3/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 39,0 (27,2–49,2) | 40,1 (34,4–47,7) | 53,8 (31,8–79,7) |
| Phút mỗi ngày (trung vị) | 5,9 | 5,5 | 4,9 |
| Lửa cấp 2: ngày / phút | 3,0 / 8,5 | 2,5 / 6,8 | 3,0 / 7,7 |
| Lửa cấp 3: ngày / phút | 3,0 / 10,6 | 3,5 / 13,2 | 4,0 / 11,9 |
| Lửa cấp 4: ngày / phút | 6,0 / 24,6 | 5,0 / 22,3 | 5,0 / 19,0 |
| Lửa cấp 5: ngày / phút | 7,5 / 33,7 | 7,5 / 34,0 | 8,5 / 34,4 |
| Chuyến xuống mỏ (tổng) | 44 | 63 | 59 |
| Chết mỗi chuyến | 20% (9/44) | 38% (24/63) | 39% (23/59) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 4,7 (159) | 5,2 (242) | 4,3 (235) |
| chain_overseer | 60,7 (14) | 57,0 (17) | 53,8 (13) |
| coal_beetle | 6,1 (70) | 7,2 (84) | 7,6 (56) |
| hollow_demolisher | 62,1 (8) | 59,6 (7) | 62,4 (5) |
| hollow_miner | 5,1 (372) | 5,0 (538) | 4,6 (523) |
| hollow_thrower | 8,9 (66) | 10,0 (111) | 9,4 (123) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 15 | 3,8 |
| 1-03 | 4 | 1,0 |
| 1-05 | 8 | 2,0 |
| 1-06 | 21 | 5,2 |
| 1-07 | 1 | 0,2 |
| 1-08 | 31 | 7,8 |
| 1-10 | 125 | 31,2 |
| 1-12 | 14 | 3,5 |
| 2-02 | 24 | 6,0 |
| 2-03 | 21 | 5,2 |
| 2-04 | 1 | 0,2 |
| 2-05 | 3 | 0,8 |
| 2-07 | 15 | 3,8 |
| 2-09 | 20 | 5,0 |
| 2-10 | 1 | 0,2 |
| 2-11 | 89 | 22,2 |
| 2-12 | 14 | 3,5 |
| hành lang / cửa | 23 | 5,8 |

## 4. Lỗi và vấn đề

### Một ngày kéo dài > 10 phút — 1 lần, 1 ván

- good seed 2, ngày 6, phút 40,5: seconds 600.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 verbose=1`

### Khung hình > 50 ms — 18 lần, 9 ván (số đo, không tính là lỗi)

- good seed 4, ngày 11, phút 46,0: enemies 0.0, level tavern, ms 53.8. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- normal seed 1, ngày 1, phút 0,9: enemies 24.0, level dungeon, ms 156.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 verbose=1`
- normal seed 1, ngày 10, phút 44,3: enemies 18.0, level dungeon, ms 60.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 verbose=1`
- normal seed 2, ngày 1, phút 0,9: enemies 24.0, level dungeon, ms 172.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 verbose=1`
- normal seed 2, ngày 8, phút 35,7: enemies 0.0, level tavern, ms 53.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 verbose=1`

### Người chơi đứng yên > 20 s (không mở UI) — 1 lần, 1 ván

- normal seed 3, ngày 23, phút 99,0: at (937.2739, 122.3389), goal mine, level dungeon, seconds 20.0, target Vein1 (920.0, 108.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=normal chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 3 | 27,2 | 27,2 | 5 | 7 | 0 | 5 | 44 | 0 |
| good | 1 | 39,0 | 39,0 | 9 | 13 | 4 | 8 | 42 | 0 |
| good | 2 | chưa | 100,0 | 6 | 8 | 0 | 6 | 46 | 1 |
| good | 4 | 49,2 | 49,2 | 11 | 16 | 5 | 11 | 54 | 0 |
| normal | 1 | 47,7 | 47,7 | 10 | 14 | 5 | 10 | 157 | 0 |
| normal | 2 | 40,1 | 40,1 | 8 | 12 | 3 | 8 | 173 | 0 |
| normal | 4 | 34,4 | 34,4 | 6 | 8 | 0 | 6 | 157 | 0 |
| poor | 3 | 44,9 | 44,9 | 11 | 11 | 3 | 6 | 137 | 0 |
| poor | 1 | 79,7 | 79,7 | 17 | 20 | 10 | 14 | 136 | 0 |
| poor | 2 | 62,6 | 62,6 | 14 | 19 | 8 | 12 | 173 | 0 |
| normal | 3 | chưa | 99,9 | 23 | 29 | 16 | 22 | 128 | 1 |
| poor | 4 | 31,8 | 31,8 | 7 | 9 | 2 | 5 | 131 | 0 |
