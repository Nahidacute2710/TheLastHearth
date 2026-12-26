# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-26T07:08:56. Lệnh: `run_bots.gd -- preset=demo jobs=3`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 4/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 35,6 (31,1–48,9) | 37,8 (33,8–42,6) | 45,8 (40,7–65,3) |
| Phút mỗi ngày (trung vị) | 5,9 | 5,9 | 5,6 |
| Lửa cấp 2: ngày / phút | 3,0 / 8,2 | 3,0 / 7,4 | 3,0 / 7,8 |
| Lửa cấp 3: ngày / phút | 4,0 / 13,9 | 3,5 / 11,8 | 4,0 / 12,3 |
| Lửa cấp 4: ngày / phút | 5,0 / 22,3 | 6,0 / 26,0 | 5,5 / 18,7 |
| Lửa cấp 5: ngày / phút | 7,0 / 33,6 | 7,5 / 34,5 | 8,5 / 35,4 |
| Chuyến xuống mỏ (tổng) | 44 | 43 | 52 |
| Chết mỗi chuyến | 14% (6/44) | 23% (10/43) | 33% (17/52) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 4,5 (156) | 4,3 (147) | 4,0 (234) |
| chain_overseer | 63,7 (14) | 60,9 (11) | 59,5 (7) |
| coal_beetle | 7,5 (56) | 6,3 (57) | 8,0 (51) |
| hollow_demolisher | 68,6 (10) | 63,2 (6) | 54,8 (4) |
| hollow_miner | 4,8 (372) | 4,7 (369) | 4,5 (478) |
| hollow_thrower | 8,7 (68) | 8,6 (65) | 8,9 (111) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 6 | 1,5 |
| 1-03 | 1 | 0,2 |
| 1-05 | 3 | 0,8 |
| 1-06 | 4 | 1,0 |
| 1-07 | 1 | 0,2 |
| 1-08 | 12 | 3,0 |
| 1-10 | 57 | 14,2 |
| 1-12 | 8 | 2,0 |
| 2-02 | 11 | 2,8 |
| 2-03 | 9 | 2,2 |
| 2-04 | 1 | 0,2 |
| 2-05 | 3 | 0,8 |
| 2-07 | 15 | 3,8 |
| 2-09 | 7 | 1,8 |
| 2-10 | 2 | 0,5 |
| 2-11 | 79 | 19,8 |
| 2-12 | 15 | 3,8 |
| hành lang / cửa | 21 | 5,2 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 37 lần, 12 ván (số đo, không tính là lỗi)

- good seed 1, ngày 4, phút 16,5: enemies 0.0, level tavern, ms 52.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 5, phút 21,4: enemies 0.0, level tavern, ms 61.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 5, phút 23,5: enemies 0.0, level tavern, ms 50.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 6, phút 28,4: enemies 0.0, level tavern, ms 65.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 6, phút 28,5: enemies 0.0, level tavern, ms 55.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | 31,1 | 31,1 | 6 | 9 | 1 | 6 | 65 | 0 |
| good | 2 | 39,6 | 39,6 | 8 | 12 | 2 | 8 | 60 | 0 |
| good | 3 | 48,9 | 48,9 | 10 | 15 | 3 | 10 | 62 | 0 |
| good | 4 | 31,6 | 31,6 | 6 | 8 | 0 | 6 | 51 | 0 |
| normal | 1 | 33,8 | 33,8 | 7 | 10 | 3 | 6 | 192 | 0 |
| normal | 2 | 37,5 | 37,5 | 7 | 10 | 1 | 5 | 209 | 0 |
| normal | 3 | 42,6 | 42,6 | 8 | 12 | 2 | 8 | 188 | 0 |
| normal | 4 | 38,0 | 38,0 | 8 | 11 | 4 | 8 | 234 | 0 |
| poor | 1 | 40,7 | 40,7 | 8 | 9 | 2 | 4 | 352 | 0 |
| poor | 2 | 46,1 | 46,1 | 9 | 12 | 4 | 7 | 199 | 0 |
| poor | 4 | 45,5 | 45,5 | 11 | 12 | 4 | 6 | 147 | 0 |
| poor | 3 | 65,3 | 65,3 | 13 | 19 | 7 | 11 | 150 | 0 |
