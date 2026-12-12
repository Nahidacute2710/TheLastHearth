# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-12T19:00:36. Lệnh: `run_bots.gd -- preset=demo`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 4/4 | 4/4 | 4/4 |
| Phút tới hết demo (trung vị, min–max) | 29,6 (17,6–66,7) | 65,2 (46,1–82,9) | 38,0 (34,5–56,6) |
| Phút mỗi ngày (trung vị) | 4,3 | 2,8 | 3,2 |
| Lửa cấp 2: ngày / phút | 4,0 / 8,7 | 3,0 / 5,4 | 3,0 / 5,2 |
| Lửa cấp 3: ngày / phút | 6,0 / 16,0 (3/4 ván) | 5,5 / 11,1 | 5,0 / 10,7 |
| Lửa cấp 4: ngày / phút | 7,0 / 21,6 (3/4 ván) | 7,5 / 16,1 | 6,5 / 15,0 |
| Lửa cấp 5: ngày / phút | 9,0 / 29,6 (2/4 ván) | 11,0 / 23,9 | 9,5 / 23,0 |
| Chuyến xuống mỏ (tổng) | 63 | 138 | 69 |
| Chết mỗi chuyến | 0% (0/63) | 14% (19/138) | 20% (14/69) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 1,9 (76) | 1,7 (193) | 1,8 (171) |
| chain_overseer | 55,7 (13) | 52,0 (9) | 30,8 (7) |
| coal_beetle | 4,9 (42) | 3,1 (55) | 3,8 (27) |
| hollow_demolisher | 78,6 (9) | 28,6 (14) | 31,3 (7) |
| hollow_miner | 2,0 (292) | 2,0 (586) | 2,0 (415) |
| hollow_thrower | 2,3 (62) | 1,9 (141) | 1,4 (98) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-03 | 3 | 0,8 |
| 1-06 | 20 | 5,0 |
| 1-08 | 60 | 15,0 |
| 1-09 | 13 | 3,2 |
| 1-10 | 169 | 42,2 |
| 1-12 | 1 | 0,2 |
| 2-02 | 66 | 16,5 |
| 2-03 | 2 | 0,5 |
| 2-04 | 6 | 1,5 |
| 2-05 | 7 | 1,8 |
| 2-07 | 12 | 3,0 |
| 2-09 | 29 | 7,2 |
| 2-10 | 8 | 2,0 |
| 2-11 | 78 | 19,5 |
| hành lang / cửa | 74 | 18,5 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 1 lần, 1 ván (số đo, không tính là lỗi)

- good seed 3, ngày 1, phút 1,9: enemies 10.0, level dungeon, ms 50.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | 17,6 | 17,6 | 4 | 4 | 0 | 5 | 39 | 0 |
| good | 2 | 30,2 | 30,2 | 9 | 14 | 0 | 10 | 30 | 0 |
| good | 3 | 29,1 | 29,1 | 7 | 8 | 0 | 8 | 50 | 0 |
| normal | 1 | 64,7 | 64,7 | 24 | 35 | 3 | 21 | 35 | 0 |
| normal | 3 | 46,1 | 46,1 | 16 | 16 | 3 | 13 | 32 | 0 |
| good | 4 | 66,7 | 66,7 | 22 | 37 | 0 | 21 | 34 | 0 |
| poor | 1 | 39,4 | 39,4 | 13 | 14 | 3 | 8 | 31 | 0 |
| normal | 2 | 82,9 | 82,9 | 33 | 54 | 7 | 25 | 39 | 0 |
| poor | 3 | 34,5 | 34,5 | 11 | 13 | 2 | 4 | 27 | 0 |
| poor | 2 | 36,7 | 36,7 | 13 | 14 | 4 | 7 | 22 | 0 |
| normal | 4 | 65,7 | 65,7 | 24 | 33 | 6 | 19 | 38 | 0 |
| poor | 4 | 56,6 | 56,6 | 20 | 28 | 5 | 13 | 23 | 0 |
