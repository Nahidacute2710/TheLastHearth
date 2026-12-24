# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-24T12:46:26. Lệnh: `run_bots.gd -- preset=ruins`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 0/4 | 0/4 | 0/4 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 4,1 | 3,6 | 2,5 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 83 | 61 | 181 |
| Chết mỗi chuyến | 8% (7/83) | 23% (14/61) | 35% (63/181) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Tàn Tích: chuyến (tổng) | 57 | 57 | 114 |
| Tàn Tích: chết mỗi chuyến | 12% (7/57) | 25% (14/57) | 40% (46/114) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 4/4 · 1,0 (1,0–2,0) · 3,8 (3,1–5,8) | 4/4 · 2,0 (1,0–3,0) · 5,8 (3,9–7,2) | 4/4 · 5,0 (3,0–13,0) · 10,5 (7,5–20,9) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 4/4 · 1,0 (1,0–2,0) · 21,5 (15,2–28,2) | 4/4 · 2,5 (1,0–9,0) · 23,9 (14,5–37,0) | 4/4 · 2,0 (1,0–2,0) · 23,5 (19,0–39,5) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 2/4 · 1,0 (1,0–1,0) · 36,4 (31,4–41,4) | 1/4 · 1,0 (1,0–1,0) · 17,7 (17,7–17,7) | 1/4 · 2,0 (2,0–2,0) · 32,1 (32,1–32,1) |
| Hạ Chủ Lễ Rỗng | 4/4 | 4/4 | 3/4 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,5 (1,0–3,0) | 1,0 (1,0–1,0) | 1,0 (1,0–2,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 47,0 (39,5–53,3) | 30,2 (21,8–41,1) | 54,0 (43,2–58,7) |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | 0,9 (45) | – | 1,4 (72) |
| brood_mother | 36,7 (9) | – | 23,4 (9) |
| coal_beetle | 3,1 (49) | 2,6 (2) | 2,6 (41) |
| drift_lantern | 5,2 (75) | 3,8 (60) | 3,2 (127) |
| guard_captain | 52,4 (12) | 58,3 (8) | 46,3 (5) |
| hollow_keeper | 0,1 (15) | 0,1 (5) | 0,1 (12) |
| hollow_miner | 1,4 (92) | 1,4 (10) | 1,4 (170) |
| hollow_thrower | 0,8 (14) | 0,7 (1) | 0,8 (30) |
| hollow_townsfolk | 0,6 (249) | 0,6 (242) | 0,6 (591) |
| lesser_scribe | 5,2 (122) | 2,8 (129) | 2,1 (90) |
| name_scribe | 20,5 (9) | 27,1 (4) | 22,0 (4) |
| shield_guard | 9,0 (112) | 8,2 (94) | 8,9 (207) |
| torchbearer | 45,2 (3) | 48,4 (1) | 23,4 (4) |
| watching_statue | 2,7 (49) | 2,6 (45) | 2,7 (64) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 3-02 | 4 | 1,0 |
| 3-06 | 4 | 1,0 |
| hành lang / cửa | 28 | 7,0 |
| T1-03 | 5 | 1,2 |
| T1-08 | 22 | 5,5 |
| T1-10 | 10 | 2,5 |
| T1-11 | 4 | 1,0 |
| T1-12 | 52 | 13,0 |
| T2-06 | 2 | 0,5 |
| T2-10 | 24 | 6,0 |
| T2-11 | 7 | 1,8 |
| T2-12 | 39 | 9,8 |
| T2-13 | 13 | 3,2 |
| T3-01 | 3 | 0,8 |
| T3-02 | 5 | 1,2 |
| T3-03 | 1 | 0,2 |
| T3-06 | 7 | 1,8 |
| T3-11 | 14 | 3,5 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 53 lần, 12 ván (số đo, không tính là lỗi)

- good seed 1, ngày 4, phút 10,5: enemies 7.0, level ruins, ms 56.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 4, phút 10,6: enemies 6.0, level ruins, ms 52.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 5, phút 18,3: enemies 13.0, level ruins, ms 52.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 5, phút 19,3: enemies 5.0, level ruins, ms 54.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 14, phút 50,1: enemies 11.0, level ruins, ms 55.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`

### Nằm trong tường — 11 lần, 5 ván

- good seed 1, ngày 7, phút 27,4: at (852.076, 331.0575), level dungeon, who coal_beetle. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 7, phút 35,5: at (1020.467, 516.6741), level dungeon, who coal_beetle. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 3, ngày 5, phút 24,6: at (1067.868, 438.126), level dungeon, who coal_beetle. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=ruins verbose=1`
- good seed 3, ngày 7, phút 31,3: at (1068.096, 438.8959), level dungeon, who coal_beetle. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=ruins verbose=1`
- good seed 3, ngày 7, phút 31,5: at (1067.494, 336.8791), level dungeon, who coal_beetle. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=ruins verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | chưa | 54,2 | 15 | 25 | 3 | 5 | 71 | 1 |
| good | 2 | chưa | 39,6 | 9 | 13 | 0 | 2 | 62 | 1 |
| good | 3 | chưa | 47,5 | 13 | 23 | 3 | 5 | 67 | 4 |
| good | 4 | chưa | 51,5 | 13 | 22 | 1 | 5 | 65 | 3 |
| normal | 1 | chưa | 22,1 | 4 | 6 | 0 | 1 | 88 | 0 |
| normal | 2 | chưa | 43,0 | 15 | 25 | 9 | 1 | 81 | 0 |
| normal | 3 | chưa | 35,4 | 13 | 19 | 5 | 2 | 99 | 0 |
| normal | 4 | chưa | 28,8 | 8 | 11 | 0 | 2 | 80 | 0 |
| poor | 1 | chưa | 45,2 | 18 | 28 | 12 | 5 | 83 | 0 |
| poor | 2 | chưa | 59,0 | 23 | 29 | 15 | 3 | 82 | 0 |
| poor | 3 | chưa | 89,9 | 39 | 76 | 17 | 18 | 83 | 2 |
| poor | 4 | chưa | 60,8 | 26 | 48 | 19 | 11 | 74 | 0 |
