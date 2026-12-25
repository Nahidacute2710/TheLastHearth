# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-25T17:35:55. Lệnh: `run_bots.gd -- preset=demo jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 3/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 35,5 (31,7–36,4) | 38,8 (32,7–80,9) | 41,6 (32,5–58,7) |
| Phút mỗi ngày (trung vị) | 6,0 | 6,2 | 5,5 |
| Lửa cấp 2: ngày / phút | 3,0 / 8,9 | 3,0 / 8,0 | 3,0 / 7,8 |
| Lửa cấp 3: ngày / phút | 3,5 / 12,5 | 3,0 / 10,0 | 3,5 / 12,0 |
| Lửa cấp 4: ngày / phút | 6,0 / 26,7 | 5,5 / 23,2 | 5,5 / 20,5 |
| Lửa cấp 5: ngày / phút | 7,0 / 33,2 | 7,0 / 35,6 | 8,0 / 35,3 |
| Chuyến xuống mỏ (tổng) | 70 | 58 | 44 |
| Chết mỗi chuyến | 26% (18/70) | 26% (15/58) | 27% (12/44) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 5,2 (225) | 5,8 (204) | 4,5 (171) |
| chain_overseer | 65,5 (19) | 59,5 (11) | 57,2 (9) |
| coal_beetle | 7,4 (97) | 7,8 (88) | 6,3 (55) |
| hollow_demolisher | 77,0 (6) | 63,5 (9) | 52,0 (5) |
| hollow_miner | 5,1 (549) | 4,9 (480) | 4,6 (401) |
| hollow_thrower | 10,7 (107) | 9,7 (95) | 9,3 (92) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 10 | 2,5 |
| 1-03 | 3 | 0,8 |
| 1-05 | 6 | 1,5 |
| 1-06 | 13 | 3,2 |
| 1-07 | 2 | 0,5 |
| 1-08 | 31 | 7,8 |
| 1-10 | 68 | 17,0 |
| 1-12 | 5 | 1,2 |
| 2-02 | 19 | 4,8 |
| 2-03 | 17 | 4,2 |
| 2-04 | 5 | 1,2 |
| 2-05 | 6 | 1,5 |
| 2-07 | 24 | 6,0 |
| 2-09 | 41 | 10,2 |
| 2-10 | 1 | 0,2 |
| 2-11 | 74 | 18,5 |
| 2-12 | 17 | 4,2 |
| hành lang / cửa | 27 | 6,8 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 138 lần, 12 ván (số đo, không tính là lỗi)

- good seed 4, ngày 2, phút 3,9: enemies 0.0, level tavern, ms 56.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 3, phút 8,4: enemies 0.0, level tavern, ms 89.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 3, phút 8,6: enemies 0.0, level tavern, ms 78.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 3, phút 9,0: enemies 0.0, level tavern, ms 61.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 5, phút 21,9: enemies 0.0, level tavern, ms 58.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 4 | 31,7 | 31,7 | 6 | 8 | 0 | 5 | 124 | 0 |
| good | 1 | 35,5 | 35,5 | 7 | 9 | 2 | 7 | 90 | 0 |
| good | 2 | 36,4 | 36,4 | 7 | 11 | 1 | 7 | 112 | 0 |
| normal | 1 | 32,7 | 32,7 | 6 | 8 | 1 | 5 | 136 | 0 |
| normal | 3 | 36,2 | 36,2 | 6 | 9 | 0 | 5 | 116 | 0 |
| normal | 2 | 41,4 | 41,4 | 8 | 12 | 2 | 7 | 125 | 0 |
| poor | 1 | 40,8 | 40,8 | 9 | 11 | 3 | 5 | 130 | 0 |
| good | 3 | chưa | 99,9 | 26 | 42 | 15 | 14 | 147 | 0 |
| poor | 2 | 58,7 | 58,7 | 11 | 15 | 4 | 9 | 160 | 0 |
| poor | 4 | 32,5 | 32,5 | 6 | 8 | 1 | 4 | 160 | 0 |
| normal | 4 | 80,9 | 80,9 | 19 | 29 | 12 | 14 | 165 | 0 |
| poor | 3 | 42,4 | 42,4 | 10 | 10 | 4 | 7 | 207 | 0 |
