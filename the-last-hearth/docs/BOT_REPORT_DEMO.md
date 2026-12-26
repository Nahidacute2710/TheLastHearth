# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-26T14:56:33. Lệnh: `run_bots.gd -- preset=demo jobs=2`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 4/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 33,2 (27,2–40,6) | 35,3 (34,8–39,0) | 47,9 (39,8–54,0) |
| Phút mỗi ngày (trung vị) | 6,1 | 6,4 | 5,3 |
| Lửa cấp 2: ngày / phút | 3,0 / 8,4 | 3,0 / 8,5 | 3,0 / 8,2 |
| Lửa cấp 3: ngày / phút | 3,5 / 12,5 | 3,0 / 11,9 | 4,0 / 13,0 |
| Lửa cấp 4: ngày / phút | 5,0 / 21,8 | 5,0 / 22,3 | 5,5 / 19,0 |
| Lửa cấp 5: ngày / phút | 6,5 / 30,8 | 6,5 / 32,2 | 8,5 / 34,6 |
| Chuyến xuống mỏ (tổng) | 36 | 40 | 51 |
| Chết mỗi chuyến | 6% (2/36) | 15% (6/40) | 31% (16/51) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 5,1 (126) | 5,2 (135) | 4,6 (216) |
| chain_overseer | 62,9 (16) | 58,8 (12) | 48,8 (8) |
| coal_beetle | 5,6 (46) | 7,4 (56) | 6,7 (52) |
| hollow_demolisher | 64,2 (8) | 65,3 (8) | 50,5 (5) |
| hollow_miner | 4,7 (321) | 4,8 (323) | 4,5 (444) |
| hollow_thrower | 8,8 (60) | 9,5 (61) | 8,7 (96) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 5 | 1,2 |
| 1-03 | 2 | 0,5 |
| 1-05 | 2 | 0,5 |
| 1-06 | 6 | 1,5 |
| 1-07 | 1 | 0,2 |
| 1-08 | 11 | 2,8 |
| 1-10 | 43 | 10,8 |
| 1-12 | 12 | 3,0 |
| 2-02 | 15 | 3,8 |
| 2-03 | 10 | 2,5 |
| 2-04 | 2 | 0,5 |
| 2-05 | 3 | 0,8 |
| 2-07 | 9 | 2,2 |
| 2-09 | 6 | 1,5 |
| 2-11 | 71 | 17,8 |
| 2-12 | 9 | 2,2 |
| hành lang / cửa | 20 | 5,0 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 77 lần, 12 ván (số đo, không tính là lỗi)

- good seed 1, ngày 1, phút 0,7: enemies 0.0, level tavern, ms 54.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 2, phút 5,5: enemies 0.0, level tavern, ms 69.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 3, phút 11,0: enemies 0.0, level tavern, ms 58.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 3, phút 11,4: enemies 0.0, level tavern, ms 95.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 5, phút 21,3: enemies 0.0, level tavern, ms 80.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | 31,5 | 31,5 | 6 | 8 | 0 | 6 | 95 | 0 |
| good | 2 | 40,6 | 40,6 | 8 | 11 | 2 | 8 | 98 | 0 |
| good | 3 | 27,2 | 27,2 | 5 | 7 | 0 | 5 | 108 | 0 |
| good | 4 | 35,0 | 35,0 | 7 | 10 | 0 | 7 | 106 | 0 |
| normal | 1 | 34,8 | 34,8 | 6 | 9 | 1 | 6 | 295 | 0 |
| normal | 2 | 39,0 | 39,0 | 8 | 12 | 2 | 7 | 275 | 0 |
| normal | 3 | 35,6 | 35,6 | 7 | 10 | 2 | 7 | 291 | 0 |
| normal | 4 | 35,0 | 35,0 | 6 | 9 | 1 | 6 | 208 | 0 |
| poor | 1 | 49,7 | 49,7 | 10 | 13 | 4 | 8 | 160 | 0 |
| poor | 2 | 39,8 | 39,8 | 9 | 10 | 3 | 5 | 172 | 0 |
| poor | 4 | 46,1 | 46,1 | 9 | 13 | 4 | 7 | 208 | 0 |
| poor | 3 | 54,0 | 54,0 | 12 | 15 | 5 | 9 | 161 | 0 |
