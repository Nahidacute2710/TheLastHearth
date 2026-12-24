# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-24T21:31:42. Lệnh: `run_bots.gd -- preset=demo jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 4/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 46,4 (39,2–58,8) | 50,8 (45,3–55,6) | 49,3 (44,7–55,5) |
| Phút mỗi ngày (trung vị) | 5,3 | 5,1 | 5,2 |
| Lửa cấp 2: ngày / phút | 2,0 / 5,6 | 2,5 / 7,6 | 3,0 / 7,8 |
| Lửa cấp 3: ngày / phút | 3,5 / 13,4 | 3,5 / 13,7 | 3,5 / 14,4 |
| Lửa cấp 4: ngày / phút | 6,0 / 24,4 | 6,5 / 27,3 | 6,0 / 24,9 |
| Lửa cấp 5: ngày / phút | 10,0 / 42,3 | 9,0 / 41,5 | 10,0 / 42,2 |
| Chuyến xuống mỏ (tổng) | 61 | 66 | 60 |
| Chết mỗi chuyến | 18% (11/61) | 24% (16/66) | 33% (20/60) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 4,2 (246) | 4,6 (244) | 4,4 (222) |
| chain_overseer | 33,6 (19) | 34,9 (19) | 30,0 (15) |
| coal_beetle | 11,0 (106) | 10,4 (105) | 8,9 (95) |
| hollow_demolisher | 34,0 (9) | 31,2 (8) | 25,9 (5) |
| hollow_miner | 6,9 (502) | 6,6 (525) | 5,3 (519) |
| hollow_thrower | 11,4 (112) | 11,9 (112) | 11,0 (117) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 20 | 5,0 |
| 1-03 | 12 | 3,0 |
| 1-05 | 9 | 2,2 |
| 1-06 | 14 | 3,5 |
| 1-07 | 1 | 0,2 |
| 1-08 | 28 | 7,0 |
| 1-10 | 61 | 15,2 |
| 1-12 | 25 | 6,2 |
| 2-02 | 47 | 11,8 |
| 2-03 | 50 | 12,5 |
| 2-04 | 3 | 0,8 |
| 2-05 | 13 | 3,2 |
| 2-07 | 34 | 8,5 |
| 2-09 | 54 | 13,5 |
| 2-10 | 2 | 0,5 |
| 2-11 | 85 | 21,2 |
| 2-12 | 8 | 2,0 |
| hành lang / cửa | 36 | 9,0 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 25 lần, 12 ván (số đo, không tính là lỗi)

- good seed 2, ngày 5, phút 20,9: enemies 0.0, level tavern, ms 84.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 verbose=1`
- good seed 4, ngày 3, phút 10,6: enemies 0.0, level tavern, ms 56.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 6, phút 23,9: enemies 0.0, level tavern, ms 54.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 4, ngày 6, phút 24,9: enemies 0.0, level tavern, ms 66.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 verbose=1`
- good seed 3, ngày 4, phút 19,5: enemies 27.0, level dungeon, ms 51.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 2 | 39,2 | 39,2 | 8 | 13 | 0 | 7 | 84 | 0 |
| good | 4 | 45,0 | 45,0 | 10 | 16 | 3 | 10 | 66 | 0 |
| good | 3 | 47,8 | 47,8 | 10 | 14 | 3 | 9 | 143 | 0 |
| good | 1 | 58,8 | 58,8 | 12 | 18 | 5 | 12 | 67 | 0 |
| normal | 2 | 45,3 | 45,3 | 8 | 12 | 2 | 8 | 99 | 0 |
| normal | 1 | 54,5 | 54,5 | 11 | 15 | 5 | 11 | 118 | 0 |
| normal | 3 | 55,6 | 55,6 | 14 | 21 | 6 | 8 | 167 | 0 |
| normal | 4 | 47,2 | 47,2 | 11 | 18 | 3 | 10 | 137 | 0 |
| poor | 1 | 44,7 | 44,7 | 10 | 13 | 5 | 8 | 138 | 0 |
| poor | 2 | 55,5 | 55,5 | 13 | 19 | 7 | 11 | 83 | 0 |
| poor | 3 | 50,7 | 50,7 | 9 | 14 | 4 | 9 | 104 | 0 |
| poor | 4 | 48,0 | 48,0 | 10 | 14 | 4 | 7 | 151 | 0 |
