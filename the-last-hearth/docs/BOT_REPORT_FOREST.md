# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-11T12:15:13. Lệnh: `run_bots.gd -- preset=forest`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 6 | 6 | 6 |
| Tới màn hết demo | 0/6 | 0/6 | 0/6 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 3,0 | 1,8 | 2,3 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 34 | 95 | 160 |
| Chết mỗi chuyến | 6% (2/34) | 3% (3/95) | 24% (38/160) |
| Lần đánh boss tới khi thắng (trung vị, max) | – | – | – |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Rừng Tro: chuyến (tổng) | 17 | 52 | 85 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 12% (2/17) | 2% (1/52) | 22% (19/85) |
| Hạ Lão Gạc Tro | 6/6 | 6/6 | 0/6 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 1,5 (1,0–2,0) | 5,0 (4,0–9,0) | – |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 74,3 (56,8–79,9) | 55,8 (45,5–62,4) | – |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 19,7 (13,0–22,5) | 29,9 (24,5–40,7) | – |
| Lửa cấp 6: ngày / phút | 4,0 / 11,0 (5/6 ván) | 6,0 / 10,1 (4/6 ván) | 21,0 / 43,8 (5/6 ván) |
| Lửa cấp 7: ngày / phút | chưa tới | chưa tới | chưa tới |
| Đêm Lửa Lớn (lần, tổng) | 0 | 0 | 0 |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 1,6 (108) | 1,5 (196) | 1,9 (368) |
| ash_wisp | 1,0 (67) | 1,0 (119) | 1,0 (236) |
| ash_wolf | 1,1 (209) | 1,2 (382) | 1,1 (597) |
| coal_beetle | 5,7 (33) | 5,4 (57) | 3,4 (98) |
| hollow_miner | 1,8 (43) | 1,7 (92) | 1,7 (139) |
| hollow_root | 17,7 (45) | 9,3 (67) | 7,3 (176) |
| hollow_thrower | 2,7 (48) | 2,2 (95) | 1,8 (146) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 32 | 5,3 |
| berry_hollow | 16 | 2,7 |
| boss | 87 | 14,5 |
| burnt_grove | 7 | 1,2 |
| cavern | 24 | 4,0 |
| coal_seam | 43 | 7,2 |
| crossroads | 17 | 2,8 |
| deadfall | 8 | 1,3 |
| glade | 7 | 1,2 |
| hall | 16 | 2,7 |
| nooks | 21 | 3,5 |
| pillars | 25 | 4,2 |
| ring | 14 | 2,3 |
| root_den | 53 | 8,8 |
| split | 18 | 3,0 |
| start | 10 | 1,7 |
| stump_ring | 20 | 3,3 |
| thicket | 31 | 5,2 |
| twin_paths | 25 | 4,2 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 1 lần, 1 ván (số đo, không tính là lỗi)

- normal seed 5, ngày 7, phút 10,7: enemies 0.0, level tavern, ms 54.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=normal chaos=0 trial=forest verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 4 | chưa | 14,8 | 6 | 4 | 0 | 0 | 18 | 0 |
| good | 2 | chưa | 20,3 | 8 | 6 | 1 | 0 | 28 | 0 |
| good | 3 | chưa | 22,8 | 8 | 6 | 0 | 0 | 27 | 0 |
| good | 1 | chưa | 23,7 | 10 | 8 | 1 | 0 | 41 | 0 |
| good | 5 | chưa | 15,2 | 6 | 4 | 0 | 0 | 37 | 0 |
| good | 6 | chưa | 23,2 | 8 | 6 | 0 | 0 | 25 | 0 |
| normal | 1 | chưa | 27,2 | 17 | 15 | 1 | 0 | 27 | 0 |
| normal | 2 | chưa | 39,4 | 22 | 20 | 1 | 0 | 31 | 0 |
| normal | 3 | chưa | 30,6 | 14 | 12 | 0 | 0 | 33 | 0 |
| normal | 4 | chưa | 25,0 | 10 | 8 | 0 | 0 | 24 | 0 |
| normal | 5 | chưa | 41,1 | 26 | 24 | 0 | 0 | 54 | 0 |
| normal | 6 | chưa | 29,7 | 18 | 16 | 1 | 0 | 29 | 0 |
| poor | 1 | chưa | 60,0 | 26 | 25 | 5 | 0 | 26 | 0 |
| poor | 2 | chưa | 60,0 | 31 | 30 | 5 | 0 | 25 | 0 |
| poor | 3 | chưa | 60,0 | 26 | 25 | 9 | 0 | 48 | 0 |
| poor | 4 | chưa | 60,0 | 25 | 24 | 5 | 0 | 41 | 0 |
| poor | 5 | chưa | 60,0 | 28 | 27 | 8 | 0 | 23 | 0 |
| poor | 6 | chưa | 60,0 | 30 | 29 | 6 | 0 | 44 | 0 |
