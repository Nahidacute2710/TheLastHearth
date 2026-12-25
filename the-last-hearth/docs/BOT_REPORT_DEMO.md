# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-25T09:11:25. Lệnh: `run_bots.gd -- preset=demo jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 4/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 57,0 (34,9–91,8) | 34,4 (26,5–41,6) | 54,6 (40,5–65,0) |
| Phút mỗi ngày (trung vị) | 5,2 | 6,3 | 5,0 |
| Lửa cấp 2: ngày / phút | 3,0 / 8,2 | 2,5 / 7,2 | 3,0 / 8,0 |
| Lửa cấp 3: ngày / phút | 3,5 / 11,9 | 3,0 / 9,8 | 3,5 / 10,8 |
| Lửa cấp 4: ngày / phút | 8,0 / 33,3 | 4,5 / 20,7 | 5,5 / 19,5 |
| Lửa cấp 5: ngày / phút | 12,0 / 53,7 | 6,0 / 30,6 | 8,0 / 33,6 |
| Chuyến xuống mỏ (tổng) | 84 | 38 | 62 |
| Chết mỗi chuyến | 24% (20/84) | 21% (8/38) | 35% (22/62) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 5,3 (276) | 4,1 (142) | 4,4 (264) |
| chain_overseer | 61,0 (16) | 61,7 (10) | 49,7 (12) |
| coal_beetle | 7,2 (125) | 6,1 (71) | 6,0 (82) |
| hollow_demolisher | 66,8 (14) | 68,7 (8) | 53,6 (4) |
| hollow_miner | 4,9 (628) | 4,9 (339) | 4,5 (536) |
| hollow_thrower | 9,8 (126) | 8,7 (57) | 9,2 (114) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 10 | 2,5 |
| 1-03 | 3 | 0,8 |
| 1-05 | 2 | 0,5 |
| 1-06 | 5 | 1,2 |
| 1-07 | 3 | 0,8 |
| 1-08 | 10 | 2,5 |
| 1-10 | 39 | 9,8 |
| 1-12 | 13 | 3,2 |
| 2-02 | 13 | 3,2 |
| 2-03 | 11 | 2,8 |
| 2-07 | 9 | 2,2 |
| 2-09 | 11 | 2,8 |
| 2-11 | 81 | 20,2 |
| 2-12 | 7 | 1,8 |
| hành lang / cửa | 16 | 4,0 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 19 lần, 11 ván (số đo, không tính là lỗi)

- good seed 4, ngày 4, phút 15,3: enemies 21.0, level dungeon, ms 53.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 5, phút 22,8: enemies 0.0, level tavern, ms 57.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 5, phút 23,2: enemies 0.0, level tavern, ms 53.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 7, phút 32,3: enemies 0.0, level tavern, ms 55.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- normal seed 1, ngày 1, phút 0,9: enemies 24.0, level dungeon, ms 141.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 4 | 34,9 | 34,9 | 7 | 10 | 0 | 7 | 57 | 0 |
| good | 3 | 45,9 | 45,9 | 10 | 15 | 4 | 10 | 44 | 0 |
| normal | 1 | 26,5 | 26,5 | 4 | 6 | 0 | 4 | 142 | 0 |
| good | 2 | 68,1 | 68,1 | 14 | 24 | 5 | 13 | 58 | 0 |
| normal | 2 | 37,3 | 37,3 | 7 | 11 | 2 | 6 | 124 | 0 |
| normal | 3 | 31,6 | 31,6 | 6 | 9 | 2 | 5 | 174 | 0 |
| good | 1 | 91,8 | 91,8 | 22 | 35 | 11 | 14 | 57 | 0 |
| normal | 4 | 41,6 | 41,6 | 8 | 12 | 4 | 9 | 172 | 0 |
| poor | 2 | 40,5 | 40,5 | 9 | 11 | 3 | 5 | 125 | 0 |
| poor | 1 | 65,0 | 65,0 | 14 | 20 | 8 | 13 | 158 | 0 |
| poor | 3 | 56,1 | 56,1 | 14 | 16 | 5 | 9 | 157 | 0 |
| poor | 4 | 53,1 | 53,1 | 11 | 15 | 6 | 10 | 164 | 0 |
