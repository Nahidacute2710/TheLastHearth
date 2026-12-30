# NAMES IN THE ASH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-27T08:18:42. Lệnh: `run_bots.gd -- preset=demo jobs=2`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 4/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 40,2 (31,9–57,4) | 36,4 (33,7–52,5) | 47,3 (40,3–68,2) |
| Phút mỗi ngày (trung vị) | 5,8 | 5,9 | 5,5 |
| Lửa cấp 2: ngày / phút | 3,0 / 8,6 | 3,0 / 9,9 | 3,0 / 7,9 |
| Lửa cấp 3: ngày / phút | 3,5 / 12,5 | 3,5 / 12,5 | 3,5 / 10,9 |
| Lửa cấp 4: ngày / phút | 5,5 / 23,8 | 5,0 / 22,5 | 4,5 / 16,2 |
| Lửa cấp 5: ngày / phút | 7,5 / 34,8 | 7,0 / 32,6 | 7,5 / 36,1 |
| Chuyến xuống mỏ (tổng) | 50 | 44 | 56 |
| Chết mỗi chuyến | 12% (6/50) | 18% (8/44) | 25% (14/56) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 4,8 (168) | 4,8 (159) | 4,6 (210) |
| chain_overseer | 59,8 (18) | 58,3 (16) | 56,2 (11) |
| coal_beetle | 6,9 (65) | 7,6 (61) | 6,9 (64) |
| hollow_demolisher | 64,0 (11) | 71,0 (8) | 48,4 (6) |
| hollow_miner | 4,8 (402) | 4,8 (374) | 4,7 (464) |
| hollow_thrower | 8,7 (76) | 8,2 (67) | 8,5 (103) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 11 | 2,8 |
| 1-03 | 5 | 1,2 |
| 1-05 | 4 | 1,0 |
| 1-06 | 13 | 3,2 |
| 1-07 | 1 | 0,2 |
| 1-08 | 13 | 3,2 |
| 1-10 | 58 | 14,5 |
| 1-12 | 15 | 3,8 |
| 2-02 | 11 | 2,8 |
| 2-03 | 11 | 2,8 |
| 2-04 | 3 | 0,8 |
| 2-05 | 1 | 0,2 |
| 2-07 | 11 | 2,8 |
| 2-09 | 5 | 1,2 |
| 2-11 | 80 | 20,0 |
| 2-12 | 15 | 3,8 |
| hành lang / cửa | 28 | 7,0 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 40 lần, 12 ván (số đo, không tính là lỗi)

- good seed 1, ngày 2, phút 5,9: enemies 0.0, level tavern, ms 56.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 3, phút 11,4: enemies 0.0, level tavern, ms 69.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 6, phút 24,1: enemies 0.0, level tavern, ms 54.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 1, ngày 9, phút 40,3: enemies 0.0, level tavern, ms 50.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 2, ngày 3, phút 8,9: enemies 0.0, level tavern, ms 56.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 verbose=1`

### lost_player — 1 lần, 1 ván

- poor seed 3, ngày 7, phút 28,4: at (2211.129, 127.9973), goal walk @Area2D@7106 (2212.418, 142.5768), why can true, state 0, physics true, input true, speed (0.0, 80.0), keys [&"movement_down"], busy false. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=poor chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | 43,5 | 43,5 | 9 | 14 | 1 | 9 | 70 | 0 |
| good | 2 | 57,4 | 57,4 | 12 | 17 | 5 | 13 | 56 | 0 |
| good | 3 | 31,9 | 31,9 | 6 | 9 | 0 | 6 | 54 | 0 |
| good | 4 | 36,8 | 36,8 | 7 | 10 | 0 | 7 | 72 | 0 |
| normal | 1 | 33,7 | 33,7 | 7 | 9 | 3 | 7 | 189 | 0 |
| normal | 3 | 37,7 | 37,7 | 7 | 10 | 1 | 7 | 174 | 0 |
| normal | 2 | 52,5 | 52,5 | 10 | 15 | 3 | 10 | 189 | 0 |
| normal | 4 | 35,2 | 35,2 | 7 | 10 | 1 | 7 | 154 | 0 |
| poor | 1 | 68,2 | 68,2 | 15 | 21 | 6 | 12 | 165 | 0 |
| poor | 2 | 47,6 | 47,6 | 8 | 12 | 1 | 5 | 180 | 0 |
| poor | 3 | 46,9 | 46,9 | 10 | 12 | 3 | 6 | 189 | 1 |
| poor | 4 | 40,3 | 40,3 | 8 | 11 | 4 | 7 | 186 | 0 |
