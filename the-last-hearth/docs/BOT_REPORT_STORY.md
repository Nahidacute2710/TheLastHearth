# NAMES IN THE ASH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-27T09:12:46. Lệnh: `run_bots.gd -- preset=story jobs=3`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 2 | 2 | 2 |
| Tới màn hết demo | 2/2 | 2/2 | 2/2 |
| Phút tới hết demo (trung vị, min–max) | 39,6 (38,8–40,5) | 40,9 (34,5–47,4) | 38,4 (37,1–39,6) |
| Phút mỗi ngày (trung vị) | 6,1 | 7,3 | 7,0 |
| Lửa cấp 2: ngày / phút | 2,5 / 7,0 | 2,0 / 6,4 | 3,0 / 7,2 |
| Lửa cấp 3: ngày / phút | 3,5 / 12,8 | 3,5 / 15,4 | 4,0 / 11,9 |
| Lửa cấp 4: ngày / phút | 5,5 / 25,4 | 5,0 / 26,7 | 6,0 / 28,4 |
| Lửa cấp 5: ngày / phút | 7,0 / 34,2 | 6,5 / 36,8 | 7,0 / 35,8 |
| Chuyến xuống mỏ (tổng) | 127 | 110 | 130 |
| Chết mỗi chuyến | 7% (9/127) | 4% (4/110) | 16% (21/130) |
| Lần đánh boss tới khi thắng (trung vị, max) | 10,5 (max 13) | 9,0 (max 11) | 9,0 (max 9) |
| Trận boss thắng dài (giây, trung vị, min–max) | 273,7 (251,7–295,6) | 241,4 (221,4–261,4) | 225,3 (215,0–235,5) |
| Rừng Tro: chuyến (tổng) | 14 | 15 | 18 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 0% (0/14) | 7% (1/15) | 39% (7/18) |
| Hạ Lão Gạc Tro | 2/2 | 2/2 | 2/2 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) | 1,5 (1,0–2,0) |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 179,2 (178,9–179,5) | 194,1 (188,9–199,2) | 120,4 (119,7–121,0) |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 114,1 (113,5–114,7) | 117,1 (104,5–129,7) | 162,8 (155,6–170,0) |
| Lửa cấp 6: ngày / phút | 15,5 / 81,5 | 12,0 / 74,7 | 15,5 / 86,2 |
| Lửa cấp 7: ngày / phút | 18,0 / 95,6 | 15,0 / 98,2 | 23,0 / 134,3 |
| Đêm Lửa Lớn (lần, tổng) | 12 | 20 | 17 |
| Tàn Tích: chuyến (tổng) | 16 | 10 | 10 |
| Tàn Tích: chết mỗi chuyến | 13% (2/16) | 0% (0/10) | 40% (4/10) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 2/2 · 1,0 (1,0–1,0) · 119,6 (119,3–119,9) | 2/2 · 1,0 (1,0–1,0) · 125,7 (111,0–140,4) | 2/2 · 1,5 (1,0–2,0) · 174,6 (163,7–185,5) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 131,8 (125,0–138,5) | 2/2 · 1,0 (1,0–1,0) · 132,5 (117,7–147,3) | 2/2 · 1,5 (1,0–2,0) · 184,5 (170,8–198,2) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 154,1 (153,8–154,4) | 2/2 · 1,0 (1,0–1,0) · 150,8 (141,9–159,8) | 2/2 · 1,0 (1,0–1,0) · 197,0 (184,1–209,8) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 2/2 · 1,5 (1,0–2,0) · 162,7 (161,4–164,0) | 2/2 · 1,0 (1,0–1,0) · 157,1 (145,2–169,0) | 2/2 · 1,0 (1,0–1,0) · 199,4 (186,5–212,2) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 0/2 | 1/2 · 1,0 (1,0–1,0) · 179,5 (179,5–179,5) | 1/2 · 1,0 (1,0–1,0) · 208,4 (208,4–208,4) |
| Hạ Chủ Lễ Rỗng | 2/2 | 2/2 | 2/2 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,5 (1,0–2,0) | 1,0 (1,0–1,0) | 2,0 (1,0–3,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 173,1 (170,8–175,5) | 165,5 (156,5–174,4) | 211,4 (204,3–218,4) |
| Chơi hết game (tới quán sau kết) | 2/2 | 2/2 | 2/2 |
| Phút từ Chơi mới tới hết (trung vị, min–max) | 193 (190–193) | 194 (193–194) | 239 (224–239) |
| Lần vào trận Hơi Thở (trung vị, min–max) | 1 (1–1) | 1 (1–1) | 2 (1–2) |
| Người đã cứu khi hết (trung vị, min–max) | 11 (10–11) | 9 (7–9) | 9 (7–9) |
| Mỏ: chuyến · chết · phút dưới đó | 31 · 23% (7) · 60 | 26 · 12% (3) · 60 | 36 · 25% (9) · 73 |
| Rừng Tro: chuyến · chết · phút dưới đó | 14 · 0% (0) · 32 | 15 · 7% (1) · 36 | 18 · 39% (7) · 39 |
| Tàn Tích: chuyến · chết · phút dưới đó | 16 · 13% (2) · 35 | 10 · 0% (0) · 27 | 10 · 40% (4) · 25 |
| Tầng Hầm: chuyến · chết · phút dưới đó | 2 · 0% (0) · 5 | 2 · 0% (0) · 6 | 2 · 0% (0) · 5 |
| Bắt đầu chặng Mỏ (phút, trung vị) | – | – | – |
| Bắt đầu chặng Rừng Tro (phút, trung vị) | 70 | 58 | 72 |
| Bắt đầu chặng Tàn Tích (phút, trung vị) | 116 | 132 | 175 |
| Bắt đầu chặng Gom cho lửa cấp 8 (phút, trung vị) | 177 | 158 | 221 |
| Bắt đầu chặng Tầng Hầm (phút, trung vị) | 184 | 183 | 229 |
| Bắt đầu chặng Sau kết (phút, trung vị) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_alpha | 86,0 (4) | 100,3 (3) | 93,0 (3) |
| ash_bat | 4,2 (123) | 3,8 (138) | 3,2 (168) |
| ash_guest | 1,0 (5) | 1,0 (7) | 1,0 (5) |
| ash_wisp | 2,8 (69) | 5,2 (102) | 4,2 (105) |
| ash_wolf | 5,1 (153) | 4,9 (156) | 4,8 (198) |
| baker_couple | 67,9 (5) | 86,7 (3) | 83,4 (2) |
| baker_maeve | 67,6 (5) | 86,7 (3) | 82,9 (2) |
| blind_librarian | 69,3 (4) | 73,6 (3) | 79,5 (2) |
| brood_mother | 76,8 (4) | 59,5 (10) | 64,2 (11) |
| chain_overseer | 57,9 (8) | 56,7 (8) | 60,1 (3) |
| coal_beetle | 6,2 (72) | 5,4 (75) | 6,2 (90) |
| drift_lantern | 6,3 (44) | 7,0 (33) | 4,5 (39) |
| elder_root | 89,6 (4) | 89,5 (3) | 52,5 (2) |
| grey_ember | 4,3 (26) | 5,5 (26) | 5,4 (26) |
| guard_captain | 111,4 (3) | 96,7 (2) | 70,2 (3) |
| hollow_burner | 5,0 (35) | 5,7 (37) | 4,6 (48) |
| hollow_demolisher | 75,8 (6) | 71,9 (4) | 67,6 (4) |
| hollow_keeper | 4,2 (30) | 4,1 (31) | 6,8 (34) |
| hollow_miner | 5,2 (467) | 4,9 (396) | 4,7 (546) |
| hollow_root | 6,7 (55) | 6,7 (60) | 6,4 (69) |
| hollow_thrower | 9,7 (67) | 8,6 (51) | 8,8 (87) |
| hollow_townsfolk | 4,2 (139) | 4,4 (99) | 4,4 (135) |
| hollow_watchman | 5,9 (16) | 9,1 (10) | 5,5 (11) |
| lamp_snuffer | 90,0 (5) | 110,4 (2) | 46,6 (5) |
| lesser_scribe | 3,4 (36) | 4,3 (32) | 5,0 (23) |
| living_pages | 5,0 (57) | 4,2 (48) | 4,1 (29) |
| mother_wisp | 76,0 (2) | 78,3 (5) | 45,6 (5) |
| name_scribe | 74,4 (4) | 97,6 (2) | 80,6 (2) |
| shield_guard | 12,3 (51) | 11,5 (48) | 9,2 (51) |
| torchbearer | – | 65,6 (1) | 85,6 (1) |
| watching_statue | 7,7 (11) | 7,2 (16) | 7,2 (18) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 5 | 2,5 |
| 1-03 | 1 | 0,5 |
| 1-05 | 1 | 0,5 |
| 1-06 | 3 | 1,5 |
| 1-07 | 1 | 0,5 |
| 1-08 | 4 | 2,0 |
| 1-10 | 25 | 12,5 |
| 1-12 | 10 | 5,0 |
| 2-02 | 2 | 1,0 |
| 2-03 | 6 | 3,0 |
| 2-04 | 1 | 0,5 |
| 2-05 | 3 | 1,5 |
| 2-07 | 4 | 2,0 |
| 2-09 | 2 | 1,0 |
| 2-11 | 51 | 25,5 |
| 2-12 | 7 | 3,5 |
| 3-02 | 12 | 6,0 |
| 3-03 | 10 | 5,0 |
| 3-05 | 7 | 3,5 |
| 3-06 | 74 | 37,0 |
| 3-08 | 2 | 1,0 |
| 3-11 | 6 | 3,0 |
| 3-12 | 45 | 22,5 |
| hành lang / cửa | 101 | 50,5 |
| H1-02 | 2 | 1,0 |
| H1-03 | 2 | 1,0 |
| H1-06 | 5 | 2,5 |
| H2-02 | 1 | 0,5 |
| H2-03 | 4 | 2,0 |
| H2-05 | 5 | 2,5 |
| H2-06 | 4 | 2,0 |
| H2-08 | 50 | 25,0 |
| R1-03 | 4 | 2,0 |
| R1-05 | 4 | 2,0 |
| R1-06 | 2 | 1,0 |
| R1-08 | 1 | 0,5 |
| R1-09 | 2 | 1,0 |
| R1-10 | 17 | 8,5 |
| R1-12 | 1 | 0,5 |
| R2-03 | 3 | 1,5 |
| R2-06 | 2 | 1,0 |
| R2-07 | 1 | 0,5 |
| R2-08 | 1 | 0,5 |
| R2-10 | 11 | 5,5 |
| R2-11 | 1 | 0,5 |
| R2-12 | 4 | 2,0 |
| R3-02 | 6 | 3,0 |
| R3-04 | 1 | 0,5 |
| R3-06 | 9 | 4,5 |
| R3-08 | 3 | 1,5 |
| R3-09 | 1 | 0,5 |
| R3-10 | 22 | 11,0 |
| R4-02 | 5 | 2,5 |
| R4-03 | 4 | 2,0 |
| R4-06 | 60 | 30,0 |
| R4-08 | 8 | 4,0 |
| R4-09 | 4 | 2,0 |
| R4-10 | 6 | 3,0 |
| R4-11 | 5 | 2,5 |
| R4-12 | 26 | 13,0 |
| V1-08 | 1 | 0,5 |
| V1-10 | 1 | 0,5 |
| V1-11 | 1 | 0,5 |
| V1-12 | 14 | 7,0 |
| V1-13 | 2 | 1,0 |
| V2-02 | 2 | 1,0 |
| V2-03 | 2 | 1,0 |
| V2-06 | 4 | 2,0 |
| V2-08 | 1 | 0,5 |
| V2-11 | 2 | 1,0 |
| V2-12 | 25 | 12,5 |
| V2-14 | 2 | 1,0 |
| V3-02 | 1 | 0,5 |
| V3-03 | 2 | 1,0 |
| V3-06 | 1 | 0,5 |
| V3-07 | 4 | 2,0 |
| V3-12 | 1 | 0,5 |
| V3-13 | 4 | 2,0 |
| V3-14 | 14 | 7,0 |
| V4-02 | 1 | 0,5 |
| V4-05 | 2 | 1,0 |
| V4-06 | 1 | 0,5 |
| V4-08 | 4 | 2,0 |
| V4-10 | 5 | 2,5 |
| V4-11 | 4 | 2,0 |
| V4-12 | 11 | 5,5 |
| V4-13 | 1 | 0,5 |
| V4-15 | 1 | 0,5 |
| V5-02 | 1 | 0,5 |
| V5-06 | 7 | 3,5 |
| V5-07 | 1 | 0,5 |
| V5-08 | 1 | 0,5 |
| V5-09 | 4 | 2,0 |
| V5-13 | 55 | 27,5 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 243 lần, 6 ván (số đo, không tính là lỗi)

- normal seed 1, ngày 1, phút 0,9: enemies 24.0, level dungeon, ms 191.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 1, phút 3,5: enemies 13.0, level dungeon, ms 56.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 5, phút 31,5: enemies 0.0, level tavern, ms 71.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 5, phút 31,7: enemies 0.0, level tavern, ms 56.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 6, phút 39,5: enemies 0.0, level tavern, ms 59.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`

### Nằm trong tường — 1 lần, 1 ván

- normal seed 1, ngày 5, phút 38,0: at (1748.572, 452.7261), level dungeon, who coal_beetle. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| normal | 1 | 34,5 | 192,8 | 27 | 55 | 1 | 11 | 192 | 1 |
| good | 2 | 38,8 | 189,8 | 31 | 61 | 3 | 14 | 146 | 0 |
| good | 1 | 40,5 | 193,5 | 34 | 66 | 6 | 16 | 118 | 0 |
| normal | 2 | 47,4 | 193,8 | 28 | 55 | 3 | 18 | 205 | 0 |
| poor | 1 | 37,1 | 224,1 | 32 | 62 | 10 | 14 | 175 | 0 |
| poor | 2 | 39,6 | 239,3 | 36 | 68 | 11 | 16 | 190 | 0 |

## 6. Tài nguyên mỗi ngày theo chặng (vào / ra, trung bình)

| Kiểu | Chặng | Ngày | vàng | than | gỗ | nấm |
|---|---|---|---|---|---|---|
| good | Mỏ | 20 | 120.9 / 97.0 | 14.5 / 13.2 | 0.0 / 0.0 | 11.4 / 10.1 |
| good | Rừng Tro | 19 | 145.4 / 148.9 | 12.3 / 13.1 | 8.0 / 5.6 | 8.3 / 9.1 |
| good | Tàn Tích | 20 | 130.2 / 77.3 | 15.5 / 6.3 | 1.3 / 3.4 | 2.9 / 3.5 |
| good | Gom cho lửa cấp 8 | 2 | 87.5 / 25.0 | 15.0 / 9.0 | 17.5 / 0.5 | 12.0 / 4.0 |
| good | Tầng Hầm | 2 | 197.5 / 561.5 | 3.0 / 32.0 | 0.0 / 18.5 | 1.5 / 6.0 |
| normal | Mỏ | 15 | 123.2 / 112.0 | 20.1 / 15.1 | 0.0 / 0.0 | 14.6 / 10.3 |
| normal | Rừng Tro | 20 | 156.0 / 128.3 | 12.3 / 9.7 | 10.9 / 5.7 | 8.8 / 10.2 |
| normal | Tàn Tích | 12 | 180.6 / 208.1 | 27.2 / 14.2 | 2.5 / 9.3 | 2.2 / 4.9 |
| normal | Gom cho lửa cấp 8 | 4 | 145.2 / 72.5 | 17.0 / 2.5 | 8.0 / 5.8 | 10.8 / 7.8 |
| normal | Tầng Hầm | 2 | 151.0 / 347.5 | 9.5 / 16.0 | 0.5 / 14.5 | 2.0 / 4.5 |
| poor | Mỏ | 23 | 105.6 / 83.5 | 15.7 / 13.9 | 0.0 / 0.0 | 12.2 / 11.2 |
| poor | Rừng Tro | 30 | 152.9 / 124.6 | 13.9 / 12.6 | 8.9 / 6.5 | 10.0 / 10.2 |
| poor | Tàn Tích | 10 | 165.1 / 90.5 | 30.9 / 5.9 | 4.6 / 6.6 | 0.0 / 1.8 |
| poor | Gom cho lửa cấp 8 | 1 | 55.0 / 35.0 | 18.0 / 9.0 | 18.0 / 0.0 | 10.0 / 4.0 |
| poor | Tầng Hầm | 2 | 137.5 / 607.5 | 7.0 / 32.0 | 1.5 / 22.0 | 1.5 / 4.0 |
