# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-26T16:16:32. Lệnh: `run_bots.gd -- preset=story styles=poor,normal,good jobs=3`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 2 | 2 | 2 |
| Tới màn hết demo | 2/2 | 2/2 | 2/2 |
| Phút tới hết demo (trung vị, min–max) | 31,3 (28,2–34,4) | 36,6 (34,9–38,2) | 38,5 (35,7–41,3) |
| Phút mỗi ngày (trung vị) | 6,2 | 6,9 | 5,7 |
| Lửa cấp 2: ngày / phút | 2,5 / 7,2 | 3,0 / 8,5 | 2,5 / 6,9 |
| Lửa cấp 3: ngày / phút | 3,0 / 10,0 | 3,5 / 12,2 | 4,0 / 12,5 |
| Lửa cấp 4: ngày / phút | 4,0 / 19,1 | 4,5 / 21,1 | 6,5 / 24,2 |
| Lửa cấp 5: ngày / phút | 5,5 / 28,5 | 6,5 / 33,4 | 8,0 / 33,1 |
| Chuyến xuống mỏ (tổng) | 144 | 113 | 173 |
| Chết mỗi chuyến | 5% (7/144) | 9% (10/113) | 25% (44/173) |
| Lần đánh boss tới khi thắng (trung vị, max) | 7,0 (max 7) | 8,5 (max 9) | 10,5 (max 13) |
| Trận boss thắng dài (giây, trung vị, min–max) | 267,2 (240,5–293,8) | 229,0 (205,0–252,9) | 188,9 (163,5–214,3) |
| Rừng Tro: chuyến (tổng) | 22 | 16 | 17 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 18% (4/22) | 31% (5/16) | 41% (7/17) |
| Hạ Lão Gạc Tro | 2/2 | 2/2 | 2/2 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) | 1,5 (1,0–2,0) |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 182,4 (177,5–187,3) | 204,4 (186,7–222,1) | 119,2 (108,1–130,2) |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 119,4 (96,0–142,7) | 110,1 (105,9–114,3) | 148,8 (148,5–149,1) |
| Lửa cấp 6: ngày / phút | 11,0 / 65,4 | 12,0 / 74,0 | 16,5 / 84,7 |
| Lửa cấp 7: ngày / phút | 15,5 / 90,6 | 16,0 / 94,3 | 18,5 / 98,1 |
| Đêm Lửa Lớn (lần, tổng) | 13 | 17 | 24 |
| Tàn Tích: chuyến (tổng) | 19 | 13 | 38 |
| Tàn Tích: chết mỗi chuyến | 16% (3/19) | 15% (2/13) | 63% (24/38) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 2/2 · 1,0 (1,0–1,0) · 124,0 (100,6–147,5) | 2/2 · 1,0 (1,0–1,0) · 122,4 (121,4–123,4) | 2/2 · 1,5 (1,0–2,0) · 157,8 (156,0–159,7) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 2/2 · 1,5 (1,0–2,0) · 138,3 (113,5–163,0) | 2/2 · 1,5 (1,0–2,0) · 137,4 (134,9–139,9) | 2/2 · 1,0 (1,0–1,0) · 163,8 (163,0–164,6) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 159,8 (138,1–181,6) | 2/2 · 1,0 (1,0–1,0) · 151,9 (150,9–153,0) | 2/2 · 1,0 (1,0–1,0) · 175,3 (175,1–175,6) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 179,9 (175,6–184,2) | 2/2 · 1,0 (1,0–1,0) · 163,3 (159,4–167,3) | 2/2 · 1,0 (1,0–1,0) · 178,0 (177,3–178,7) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 0/2 | 1/2 · 1,0 (1,0–1,0) · 178,2 (178,2–178,2) | 1/2 · 1,0 (1,0–1,0) · 198,2 (198,2–198,2) |
| Hạ Chủ Lễ Rỗng | 2/2 | 2/2 | 2/2 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 2,0 (2,0–2,0) | 1,5 (1,0–2,0) | 11,0 (3,0–19,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 192,9 (190,0–195,8) | 169,0 (164,3–173,7) | 241,0 (193,6–288,4) |
| Chơi hết game (tới quán sau kết) | 2/2 | 2/2 | 2/2 |
| Phút từ Chơi mới tới hết (trung vị, min–max) | 227 (210–227) | 196 (185–196) | 319 (212–319) |
| Lần vào trận Hơi Thở (trung vị, min–max) | 1 (1–1) | 1 (1–1) | 1 (1–1) |
| Người đã cứu khi hết (trung vị, min–max) | 10 (9–10) | 11 (10–11) | 7 (5–7) |
| Mỏ: chuyến · chết · phút dưới đó | 28 · 0% (0) · 59 | 24 · 13% (3) · 55 | 39 · 33% (13) · 71 |
| Rừng Tro: chuyến · chết · phút dưới đó | 22 · 18% (4) · 47 | 16 · 31% (5) · 37 | 17 · 41% (7) · 35 |
| Tàn Tích: chuyến · chết · phút dưới đó | 19 · 16% (3) · 41 | 13 · 15% (2) · 31 | 38 · 63% (24) · 68 |
| Tầng Hầm: chuyến · chết · phút dưới đó | 2 · 0% (0) · 6 | 2 · 0% (0) · 6 | 2 · 0% (0) · 6 |
| Bắt đầu chặng Mỏ (phút, trung vị) | – | – | – |
| Bắt đầu chặng Rừng Tro (phút, trung vị) | 47 | 56 | 86 |
| Bắt đầu chặng Tàn Tích (phút, trung vị) | 144 | 118 | 153 |
| Bắt đầu chặng Gom cho lửa cấp 8 (phút, trung vị) | 197 | 179 | 292 |
| Bắt đầu chặng Tầng Hầm (phút, trung vị) | 216 | 185 | 308 |
| Bắt đầu chặng Sau kết (phút, trung vị) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_alpha | 115,3 (5) | 106,7 (3) | 87,2 (2) |
| ash_bat | 3,8 (120) | 3,7 (134) | 3,5 (173) |
| ash_guest | 1,0 (6) | 1,0 (7) | 4,5 (6) |
| ash_wisp | 4,0 (121) | 4,4 (87) | 4,8 (107) |
| ash_wolf | 4,8 (221) | 4,8 (142) | 4,9 (162) |
| baker_couple | 79,0 (5) | 84,9 (3) | 78,4 (2) |
| baker_maeve | 78,8 (5) | 84,7 (3) | 77,7 (2) |
| blind_librarian | 81,0 (3) | 78,1 (2) | 69,2 (2) |
| brood_mother | 75,2 (11) | 78,5 (7) | 66,5 (9) |
| chain_overseer | 62,1 (6) | 58,3 (6) | 48,4 (7) |
| coal_beetle | 5,7 (76) | 5,7 (74) | 5,4 (75) |
| drift_lantern | 6,8 (45) | 5,2 (34) | 4,2 (66) |
| elder_root | 115,2 (4) | 96,8 (2) | 46,4 (3) |
| grey_ember | 4,9 (26) | 5,1 (26) | 5,9 (26) |
| guard_captain | 95,5 (3) | 122,7 (2) | 60,5 (3) |
| hollow_burner | 6,4 (54) | 5,3 (44) | 4,9 (41) |
| hollow_demolisher | 71,8 (4) | 59,8 (5) | 60,3 (2) |
| hollow_keeper | 7,0 (33) | 6,0 (34) | 10,2 (96) |
| hollow_miner | 4,8 (433) | 5,1 (361) | 4,5 (545) |
| hollow_root | 7,1 (76) | 7,5 (61) | 6,4 (67) |
| hollow_thrower | 8,5 (60) | 8,6 (54) | 8,7 (87) |
| hollow_townsfolk | 4,4 (137) | 5,0 (104) | 4,3 (258) |
| hollow_watchman | 7,5 (18) | 8,1 (10) | 5,8 (8) |
| lamp_snuffer | 96,8 (6) | 90,3 (4) | 69,4 (2) |
| lesser_scribe | 4,2 (39) | 4,1 (36) | 7,7 (31) |
| living_pages | 5,5 (54) | 4,1 (49) | 3,9 (32) |
| mother_wisp | 96,4 (3) | 63,6 (2) | 58,0 (4) |
| name_scribe | 94,8 (6) | 94,6 (3) | 82,4 (2) |
| shield_guard | 15,1 (57) | 12,0 (51) | 8,5 (84) |
| torchbearer | – | 88,9 (1) | 80,8 (1) |
| watching_statue | 7,6 (16) | 7,0 (17) | 4,1 (26) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-01 | 1 | 0,5 |
| 1-02 | 8 | 4,0 |
| 1-03 | 1 | 0,5 |
| 1-05 | 2 | 1,0 |
| 1-06 | 3 | 1,5 |
| 1-07 | 2 | 1,0 |
| 1-08 | 9 | 4,5 |
| 1-10 | 34 | 17,0 |
| 1-12 | 2 | 1,0 |
| 2-02 | 2 | 1,0 |
| 2-03 | 7 | 3,5 |
| 2-04 | 2 | 1,0 |
| 2-05 | 1 | 0,5 |
| 2-07 | 9 | 4,5 |
| 2-09 | 8 | 4,0 |
| 2-11 | 36 | 18,0 |
| 2-12 | 7 | 3,5 |
| 3-02 | 12 | 6,0 |
| 3-03 | 5 | 2,5 |
| 3-05 | 6 | 3,0 |
| 3-06 | 87 | 43,5 |
| 3-11 | 4 | 2,0 |
| 3-12 | 49 | 24,5 |
| hành lang / cửa | 93 | 46,5 |
| H1-02 | 2 | 1,0 |
| H1-03 | 3 | 1,5 |
| H1-06 | 3 | 1,5 |
| H2-03 | 2 | 1,0 |
| H2-04 | 1 | 0,5 |
| H2-05 | 2 | 1,0 |
| H2-06 | 3 | 1,5 |
| H2-08 | 49 | 24,5 |
| R1-02 | 2 | 1,0 |
| R1-03 | 4 | 2,0 |
| R1-05 | 5 | 2,5 |
| R1-06 | 2 | 1,0 |
| R1-08 | 2 | 1,0 |
| R1-09 | 5 | 2,5 |
| R1-10 | 28 | 14,0 |
| R1-11 | 1 | 0,5 |
| R1-12 | 2 | 1,0 |
| R1-13 | 4 | 2,0 |
| R2-03 | 7 | 3,5 |
| R2-06 | 5 | 2,5 |
| R2-07 | 2 | 1,0 |
| R2-10 | 16 | 8,0 |
| R2-11 | 2 | 1,0 |
| R2-12 | 7 | 3,5 |
| R3-02 | 1 | 0,5 |
| R3-03 | 2 | 1,0 |
| R3-06 | 7 | 3,5 |
| R3-08 | 8 | 4,0 |
| R3-09 | 1 | 0,5 |
| R3-10 | 46 | 23,0 |
| R3-11 | 1 | 0,5 |
| R3-12 | 2 | 1,0 |
| R4-02 | 1 | 0,5 |
| R4-03 | 2 | 1,0 |
| R4-06 | 25 | 12,5 |
| R4-08 | 2 | 1,0 |
| R4-09 | 6 | 3,0 |
| R4-10 | 3 | 1,5 |
| R4-11 | 2 | 1,0 |
| R4-12 | 25 | 12,5 |
| V1-05 | 1 | 0,5 |
| V1-08 | 1 | 0,5 |
| V1-11 | 2 | 1,0 |
| V1-12 | 17 | 8,5 |
| V1-13 | 2 | 1,0 |
| V2-06 | 5 | 2,5 |
| V2-08 | 3 | 1,5 |
| V2-11 | 1 | 0,5 |
| V2-12 | 32 | 16,0 |
| V2-14 | 1 | 0,5 |
| V3-02 | 2 | 1,0 |
| V3-06 | 2 | 1,0 |
| V3-07 | 4 | 2,0 |
| V3-11 | 2 | 1,0 |
| V3-13 | 6 | 3,0 |
| V3-14 | 29 | 14,5 |
| V4-02 | 1 | 0,5 |
| V4-03 | 1 | 0,5 |
| V4-05 | 3 | 1,5 |
| V4-06 | 5 | 2,5 |
| V4-08 | 1 | 0,5 |
| V4-10 | 7 | 3,5 |
| V4-11 | 1 | 0,5 |
| V4-12 | 9 | 4,5 |
| V4-14 | 2 | 1,0 |
| V5-02 | 2 | 1,0 |
| V5-06 | 7 | 3,5 |
| V5-13 | 61 | 30,5 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 153 lần, 6 ván (số đo, không tính là lỗi)

- normal seed 1, ngày 1, phút 0,9: enemies 24.0, level dungeon, ms 348.8. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 2, phút 4,6: enemies 0.0, level tavern, ms 59.8. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 4, phút 20,1: enemies 0.0, level tavern, ms 65.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 5, phút 25,6: enemies 0.0, level tavern, ms 107.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 6, phút 32,1: enemies 0.0, level tavern, ms 51.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`

### Trận boss kéo dài > 5 phút (kẹt) — 1 lần, 1 ván

- good seed 2, ngày 37, phút 223,7: boss (200.235, 524.419), boss_hp 123.0, player (225.5026, 536.0781), state CHASE. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| normal | 1 | 34,9 | 185,4 | 27 | 54 | 5 | 13 | 349 | 0 |
| poor | 2 | 35,7 | 212,3 | 35 | 62 | 10 | 13 | 532 | 0 |
| poor | 1 | 41,3 | 319,1 | 63 | 111 | 34 | 19 | 344 | 0 |
| normal | 2 | 38,2 | 195,6 | 30 | 59 | 5 | 11 | 253 | 0 |
| good | 1 | 28,2 | 210,0 | 35 | 69 | 3 | 12 | 85 | 0 |
| good | 2 | 34,4 | 226,6 | 38 | 75 | 4 | 14 | 96 | 1 |

## 6. Tài nguyên mỗi ngày theo chặng (vào / ra, trung bình)

| Kiểu | Chặng | Ngày | vàng | than | gỗ | nấm |
|---|---|---|---|---|---|---|
| good | Mỏ | 13 | 157.2 / 147.7 | 20.3 / 14.8 | 0.0 / 0.0 | 13.6 / 6.8 |
| good | Rừng Tro | 26 | 140.7 / 128.2 | 9.8 / 10.5 | 7.0 / 6.7 | 6.8 / 9.7 |
| good | Tàn Tích | 26 | 96.7 / 54.3 | 12.8 / 4.7 | 0.9 / 1.2 | 3.9 / 4.2 |
| good | Gom cho lửa cấp 8 | 4 | 60.0 / 26.2 | 15.2 / 9.5 | 17.8 / 6.8 | 13.5 / 7.8 |
| good | Tầng Hầm | 2 | 150.0 / 617.5 | 1.5 / 32.0 | 1.5 / 21.0 | 2.0 / 13.0 |
| normal | Mỏ | 17 | 126.9 / 119.4 | 19.4 / 15.2 | 0.0 / 0.0 | 13.2 / 9.4 |
| normal | Rừng Tro | 17 | 158.4 / 152.9 | 12.8 / 14.7 | 12.8 / 7.1 | 8.5 / 11.1 |
| normal | Tàn Tích | 17 | 161.9 / 114.1 | 21.2 / 5.9 | 1.7 / 6.2 | 3.2 / 4.4 |
| normal | Gom cho lửa cấp 8 | 2 | 87.5 / 25.0 | 22.5 / 7.5 | 24.5 / 0.5 | 11.0 / 4.5 |
| normal | Tầng Hầm | 2 | 212.5 / 600.0 | 7.0 / 32.0 | 1.5 / 22.5 | 1.5 / 5.0 |
| poor | Mỏ | 27 | 103.9 / 67.0 | 13.3 / 10.7 | 0.0 / 0.0 | 11.3 / 10.7 |
| poor | Rừng Tro | 26 | 149.3 / 137.7 | 12.8 / 13.3 | 9.5 / 7.1 | 9.3 / 9.3 |
| poor | Tàn Tích | 38 | 55.4 / 72.4 | 14.7 / 4.2 | 1.9 / 3.3 | 0.0 / 0.4 |
| poor | Gom cho lửa cấp 8 | 3 | 60.3 / 23.3 | 13.0 / 3.0 | 7.0 / 0.7 | 8.3 / 6.0 |
| poor | Tầng Hầm | 2 | 85.0 / 365.0 | 12.0 / 16.0 | 0.5 / 13.5 | 2.0 / 4.0 |
