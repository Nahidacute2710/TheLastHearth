# NAMES IN THE ASH — Báo cáo bot chơi thử

> **Bản B3 = số liệu SAU khi sửa lỗi và chỉnh boss.** Bản trước (B2) ở lịch sử git (commit 51003f3).

## 0. Trước / sau B3 (kiểu Thường là mục tiêu)

| Chỉ số | Mục tiêu | Trước (B2) | Sau (B3) |
|---|---|---|---|
| Thường: phút tới hết demo (trung vị) | 20–30 | 25,0 | 26,4 ✅ |
| Thường: chết mỗi chuyến | < 20% | 9% | 9% ✅ |
| Thường: trận boss thắng (giây) | 60–120 | 18,4 (*) | 41,9 ⚠️ (bot là mức sàn) |
| Kém: lần đánh boss tới khi thắng | ≤ 3 | 5 ván chưa thắng | trung vị 2, max 3 ✅ |
| Kém: tới hết demo trong 60 phút | — | 3/8 | 6/8 |
| Giỏi: phút tới hết demo | — | 16,0 | 21,4 |
| Lỗi bot tìm thấy (ERROR, kẹt, mất đồ, save lệch) | 0 | 6 loại | 0 (còn: quái nằm mép tường 7 lần, dơi đứng yên khi CHAOS) |

(*) Số B2 bị lỗi BUG-008 làm sai: bot đứng ở cửa đánh boss mà boss không đánh lại.

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-06T11:16:24. Lệnh: `run_bots.gd -- preset=full report=user://bot_runs/BOT_REPORT_after.md`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 8 | 8 | 8 |
| Tới màn hết demo | 8/8 | 7/8 | 6/8 |
| Phút tới hết demo (trung vị, min–max) | 21,4 (11,8–33,8) | 26,4 (19,0–53,7) | 43,7 (20,3–57,8) |
| Phút mỗi ngày (trung vị) | 1,7 | 1,4 | 1,3 |
| Lửa cấp 2: ngày / phút | 3,5 / 2,4 | 3,0 / 2,9 | 4,0 / 3,6 |
| Lửa cấp 3: ngày / phút | 4,5 / 5,4 | 5,0 / 5,7 | 7,0 / 8,1 |
| Lửa cấp 4: ngày / phút | 6,0 / 10,6 | 7,0 / 11,3 | 11,5 / 14,3 |
| Lửa cấp 5: ngày / phút | 11,5 / 17,3 (2/8 ván) | 9,0 / 17,5 (5/8 ván) | 26,5 / 31,6 (6/8 ván) |
| Chuyến xuống mỏ (tổng) | 100 | 191 | 278 |
| Chết mỗi chuyến | 4% (4/100) | 9% (17/191) | 37% (104/278) |
| Lần đánh boss tới khi thắng (trung vị, max) | 4,0 (max 6) | 5,0 (max 12); 1 ván chưa thắng | 2,0 (max 3) |
| Trận boss thắng dài (giây, trung vị, min–max) | 61,8 (44,1–73,7) | 41,9 (36,4–47,8) | 31,3 (29,4–41,4) |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 1,5 (471) | 1,8 (822) | 1,6 (1200) |
| coal_beetle | 7,0 (107) | 5,8 (158) | 4,3 (269) |
| hollow_miner | 4,4 (234) | 3,5 (374) | 2,3 (504) |
| hollow_thrower | 2,7 (197) | 2,6 (330) | 2,3 (494) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 84 | 10,5 |
| boss | 115 | 14,4 |
| cavern | 129 | 16,1 |
| coal_seam | 160 | 20,0 |
| crossroads | 100 | 12,5 |
| hall | 61 | 7,6 |
| nooks | 59 | 7,4 |
| pillars | 78 | 9,8 |
| ring | 75 | 9,4 |
| split | 82 | 10,2 |
| start | 19 | 2,4 |

## 4. Lỗi và vấn đề

### Nằm trong tường — 7 lần, 7 ván

- good seed 1, ngày 11, phút 18,5: at (543.9946, 239.9998), level dungeon, who hollow_thrower. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 verbose=1`
- good seed 5, ngày 7, phút 11,8: at (-541.8395, 240.3836), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=5 style=good chaos=0 verbose=1`
- good seed 6, ngày 10, phút 17,0: at (234.2056, 496.015), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=6 style=good chaos=0 verbose=1`
- normal seed 1, ngày 19, phút 22,7: at (1185.097, -16.00039), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 verbose=1`
- normal seed 3, ngày 26, phút 39,4: at (0.954271, 671.9996), level dungeon, who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=normal chaos=0 verbose=1`

### Khung hình > 50 ms — 1 lần, 1 ván (số đo, không tính là lỗi)

- normal seed 6, ngày 10, phút 15,2: enemies 13.0, level dungeon, ms 61.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=6 style=normal chaos=0 verbose=1`

### Quái đuổi mà đứng yên > 8 s — 4 lần, 2 ván

- normal seed 101 chaos, ngày 17, phút 17,8: at (-119.0871, 116.4969), player (-253.2983, 161.9466), who ash_bat. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=101 style=normal chaos=1 verbose=1`
- normal seed 101 chaos, ngày 17, phút 17,8: at (-164.2227, 148.6852), player (-253.2983, 161.9466), who ash_bat. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=101 style=normal chaos=1 verbose=1`
- normal seed 101 chaos, ngày 18, phút 18,8: at (-173.7126, 465.006), player (-99.75114, 391.3714), who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=101 style=normal chaos=1 verbose=1`
- normal seed 103 chaos, ngày 1, phút 1,4: at (313.8641, 653.9655), player (340.7237, 687.925), who hollow_miner. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=103 style=normal chaos=1 verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 4 | 22,8 | 22,8 | 16 | 15 | 1 | 5 | 27 | 0 |
| good | 1 | 24,7 | 24,7 | 16 | 15 | 1 | 5 | 16 | 1 |
| good | 3 | 26,5 | 26,5 | 16 | 15 | 1 | 3 | 15 | 0 |
| good | 2 | 33,8 | 33,8 | 24 | 23 | 0 | 6 | 23 | 0 |
| good | 5 | 18,9 | 18,9 | 12 | 11 | 0 | 4 | 20 | 1 |
| good | 7 | 16,7 | 16,7 | 6 | 5 | 0 | 1 | 13 | 0 |
| good | 6 | 20,1 | 20,1 | 12 | 11 | 1 | 4 | 14 | 1 |
| good | 8 | 11,8 | 11,8 | 6 | 5 | 0 | 1 | 13 | 0 |
| normal | 1 | 26,4 | 26,4 | 22 | 21 | 1 | 3 | 20 | 1 |
| normal | 2 | 26,3 | 26,3 | 11 | 10 | 0 | 1 | 12 | 0 |
| normal | 4 | 24,7 | 24,7 | 19 | 18 | 2 | 5 | 12 | 0 |
| normal | 5 | 19,0 | 19,0 | 12 | 11 | 0 | 1 | 22 | 0 |
| normal | 3 | 53,7 | 53,7 | 39 | 38 | 2 | 12 | 15 | 1 |
| normal | 6 | 40,9 | 40,9 | 32 | 31 | 3 | 11 | 62 | 0 |
| normal | 8 | 31,1 | 31,1 | 25 | 24 | 3 | 7 | 19 | 0 |
| normal | 7 | chưa | 60,0 | 39 | 38 | 6 | 18 | 30 | 1 |
| poor | 1 | 39,7 | 39,7 | 31 | 30 | 11 | 2 | 22 | 0 |
| poor | 4 | 20,3 | 20,3 | 15 | 14 | 5 | 1 | 28 | 0 |
| poor | 3 | 47,7 | 47,7 | 43 | 42 | 17 | 1 | 37 | 0 |
| poor | 2 | 50,1 | 50,1 | 44 | 43 | 16 | 2 | 26 | 0 |
| poor | 5 | chưa | 60,0 | 41 | 40 | 16 | 0 | 18 | 0 |
| poor | 8 | 30,8 | 30,8 | 25 | 24 | 8 | 2 | 37 | 0 |
| poor | 6 | 57,8 | 57,8 | 52 | 51 | 21 | 3 | 14 | 1 |
| poor | 7 | chưa | 60,0 | 35 | 34 | 10 | 0 | 15 | 0 |
| normal chaos | 101 | chưa | 20,7 | 19 | 27 | 1 | 3 | 13 | 3 |
| normal chaos | 102 | chưa | 25,1 | 21 | 27 | 1 | 1 | 15 | 0 |
| normal chaos | 103 | chưa | 25,4 | 23 | 27 | 5 | 4 | 12 | 1 |
| normal chaos | 104 | chưa | 26,2 | 18 | 22 | 2 | 4 | 39 | 0 |
