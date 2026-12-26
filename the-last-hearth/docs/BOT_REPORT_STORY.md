# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-26T07:33:24. Lệnh: `run_bots.gd -- preset=story jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 2 | 2 | 2 |
| Tới màn hết demo | 2/2 | 2/2 | 2/2 |
| Phút tới hết demo (trung vị, min–max) | 30,9 (29,2–32,5) | 42,0 (35,8–48,3) | 39,5 (37,7–41,3) |
| Phút mỗi ngày (trung vị) | 6,2 | 6,3 | 6,1 |
| Lửa cấp 2: ngày / phút | 2,5 / 7,0 | 3,0 / 8,4 | 2,5 / 7,0 |
| Lửa cấp 3: ngày / phút | 3,0 / 10,3 | 3,5 / 12,0 | 3,5 / 11,1 |
| Lửa cấp 4: ngày / phút | 4,0 / 18,5 | 5,5 / 24,8 | 5,0 / 20,7 |
| Lửa cấp 5: ngày / phút | 5,5 / 28,2 | 8,5 / 38,3 | 7,0 / 35,1 |
| Chuyến xuống mỏ (tổng) | 135 | 137 | 193 |
| Chết mỗi chuyến | 7% (9/135) | 16% (22/137) | 21% (40/193) |
| Lần đánh boss tới khi thắng (trung vị, max) | 7,0 (max 8) | 14,5 (max 21) | 9,5 (max 10) |
| Trận boss thắng dài (giây, trung vị, min–max) | 359,0 (350,6–367,5) | 251,3 (227,8–274,7) | 215,2 (213,9–216,6) |
| Rừng Tro: chuyến (tổng) | 21 | 17 | 32 |
| Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %) | 29% (6/21) | 24% (4/17) | 59% (19/32) |
| Hạ Lão Gạc Tro | 2/2 | 2/2 | 2/2 |
| Lần đánh Lão Gạc tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) | 2,0 (1,0–3,0) |
| Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120) | 200,6 (170,7–230,5) | 213,0 (197,5–228,5) | 123,5 (121,0–126,0) |
| Phút tới khi hạ Lão Gạc (trung vị, min–max) | 129,5 (119,5–139,5) | 138,1 (113,3–163,0) | 191,8 (140,9–242,7) |
| Lửa cấp 6: ngày / phút | 16,0 / 88,1 | 20,5 / 107,1 | 14,0 / 78,3 |
| Lửa cấp 7: ngày / phút | 20,5 / 111,7 | 25,0 / 131,8 | 20,5 / 113,4 |
| Đêm Lửa Lớn (lần, tổng) | 11 | 14 | 21 |
| Tàn Tích: chuyến (tổng) | 16 | 13 | 21 |
| Tàn Tích: chết mỗi chuyến | 6% (1/16) | 31% (4/13) | 52% (11/21) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 2/2 · 1,0 (1,0–1,0) · 134,2 (123,7–144,8) | 2/2 · 2,0 (2,0–2,0) · 151,3 (123,7–178,9) | 2/2 · 2,0 (2,0–2,0) · 202,9 (151,1–254,6) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 142,2 (129,3–155,1) | 2/2 · 1,0 (1,0–1,0) · 156,9 (128,9–184,9) | 2/2 · 1,0 (1,0–1,0) · 209,8 (158,6–261,0) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 167,1 (149,4–184,9) | 2/2 · 1,0 (1,0–1,0) · 181,7 (160,2–203,2) | 2/2 · 1,5 (1,0–2,0) · 230,7 (187,2–274,3) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 2/2 · 1,0 (1,0–1,0) · 173,6 (156,0–191,3) | 2/2 · 1,5 (1,0–2,0) · 199,9 (194,1–205,7) | 2/2 · 1,0 (1,0–1,0) · 235,8 (191,1–280,4) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 1/2 · 1,0 (1,0–1,0) · 204,0 (204,0–204,0) | 0/2 | 1/2 · 1,0 (1,0–1,0) · 306,4 (306,4–306,4) |
| Hạ Chủ Lễ Rỗng | 2/2 | 2/2 | 2/2 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,5 (1,0–2,0) | 4,0 (4,0–4,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 182,8 (165,5–200,1) | 207,5 (200,2–214,8) | 257,3 (211,6–303,0) |
| Chơi hết game (tới quán sau kết) | 2/2 | 2/2 | 2/2 |
| Phút từ Chơi mới tới hết (trung vị, min–max) | 221 (197–221) | 227 (227–227) | 336 (286–336) |
| Lần vào trận Hơi Thở (trung vị, min–max) | 2 (1–2) | 1 (1–1) | 1 (1–1) |
| Người đã cứu khi hết (trung vị, min–max) | 11 (11–11) | 11 (7–11) | 9 (6–9) |
| Mỏ: chuyến · chết · phút dưới đó | 29 · 7% (2) · 62 | 41 · 34% (14) · 81 | 48 · 21% (10) · 95 |
| Rừng Tro: chuyến · chết · phút dưới đó | 21 · 29% (6) · 43 | 17 · 24% (4) · 35 | 32 · 59% (19) · 63 |
| Tàn Tích: chuyến · chết · phút dưới đó | 16 · 6% (1) · 36 | 13 · 31% (4) · 32 | 21 · 52% (11) · 46 |
| Tầng Hầm: chuyến · chết · phút dưới đó | 2 · 0% (0) · 6 | 2 · 0% (0) · 6 | 2 · 0% (0) · 6 |
| Bắt đầu chặng Mỏ (phút, trung vị) | – | – | – |
| Bắt đầu chặng Rừng Tro (phút, trung vị) | 46 | 102 | 80 |
| Bắt đầu chặng Tàn Tích (phút, trung vị) | 141 | 172 | 247 |
| Bắt đầu chặng Gom cho lửa cấp 8 (phút, trung vị) | 205 | 203 | 307 |
| Bắt đầu chặng Tầng Hầm (phút, trung vị) | 210 | 217 | 325 |
| Bắt đầu chặng Sau kết (phút, trung vị) | – | – | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_alpha | 91,1 (4) | 81,1 (4) | 53,5 (6) |
| ash_bat | 3,6 (117) | 4,2 (171) | 3,0 (273) |
| ash_guest | 1,0 (5) | 1,0 (6) | 8,1 (5) |
| ash_wisp | 2,5 (85) | 4,3 (93) | 4,4 (147) |
| ash_wolf | 4,9 (257) | 4,8 (201) | 4,7 (333) |
| baker_couple | 58,0 (6) | 99,2 (4) | 80,0 (2) |
| baker_maeve | 57,7 (6) | 99,1 (4) | 79,8 (2) |
| blind_librarian | 80,0 (3) | 77,5 (2) | 74,9 (2) |
| brood_mother | 71,1 (11) | 79,1 (6) | 53,3 (15) |
| chain_overseer | 65,1 (7) | 60,6 (11) | 56,1 (6) |
| coal_beetle | 6,1 (71) | 6,0 (81) | 5,0 (106) |
| drift_lantern | 5,7 (50) | 6,1 (36) | 4,6 (47) |
| elder_root | 73,8 (5) | 109,2 (2) | 50,4 (2) |
| grey_ember | 5,1 (26) | 4,8 (26) | 5,8 (26) |
| guard_captain | 83,9 (3) | 87,6 (2) | 65,3 (3) |
| hollow_burner | 6,0 (43) | 5,3 (37) | 4,2 (82) |
| hollow_demolisher | 71,0 (5) | 68,8 (4) | 83,8 (2) |
| hollow_keeper | 6,0 (34) | 6,2 (28) | 7,4 (52) |
| hollow_miner | 4,9 (479) | 5,1 (575) | 4,7 (749) |
| hollow_root | 6,8 (69) | 6,7 (66) | 6,5 (107) |
| hollow_thrower | 9,1 (66) | 9,9 (92) | 8,6 (123) |
| hollow_townsfolk | 3,9 (149) | 4,3 (133) | 4,6 (176) |
| hollow_watchman | 5,8 (19) | 8,7 (14) | 7,8 (6) |
| lamp_snuffer | 87,7 (7) | 79,9 (3) | 48,1 (3) |
| lesser_scribe | 4,3 (39) | 4,3 (27) | 5,3 (35) |
| living_pages | 5,2 (61) | 3,9 (47) | 4,0 (42) |
| mother_wisp | 39,6 (1) | 42,5 (1) | 41,7 (4) |
| name_scribe | 91,3 (3) | 96,7 (3) | 78,4 (3) |
| shield_guard | 14,3 (59) | 13,0 (52) | 9,5 (72) |
| torchbearer | 68,6 (1) | – | 74,7 (1) |
| watching_statue | 6,9 (16) | 7,7 (14) | 6,7 (31) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| 1-02 | 11 | 5,5 |
| 1-03 | 2 | 1,0 |
| 1-05 | 7 | 3,5 |
| 1-06 | 9 | 4,5 |
| 1-08 | 25 | 12,5 |
| 1-10 | 62 | 31,0 |
| 1-12 | 10 | 5,0 |
| 2-02 | 14 | 7,0 |
| 2-03 | 5 | 2,5 |
| 2-04 | 1 | 0,5 |
| 2-05 | 4 | 2,0 |
| 2-07 | 5 | 2,5 |
| 2-09 | 1 | 0,5 |
| 2-11 | 60 | 30,0 |
| 2-12 | 7 | 3,5 |
| 3-02 | 12 | 6,0 |
| 3-03 | 11 | 5,5 |
| 3-05 | 10 | 5,0 |
| 3-06 | 93 | 46,5 |
| 3-08 | 3 | 1,5 |
| 3-11 | 2 | 1,0 |
| 3-12 | 82 | 41,0 |
| hành lang / cửa | 99 | 49,5 |
| H1-02 | 2 | 1,0 |
| H1-03 | 2 | 1,0 |
| H1-06 | 3 | 1,5 |
| H2-02 | 2 | 1,0 |
| H2-03 | 4 | 2,0 |
| H2-04 | 2 | 1,0 |
| H2-05 | 3 | 1,5 |
| H2-06 | 4 | 2,0 |
| H2-08 | 50 | 25,0 |
| R1-03 | 1 | 0,5 |
| R1-05 | 1 | 0,5 |
| R1-06 | 6 | 3,0 |
| R1-08 | 4 | 2,0 |
| R1-09 | 3 | 1,5 |
| R1-10 | 51 | 25,5 |
| R1-13 | 1 | 0,5 |
| R2-03 | 4 | 2,0 |
| R2-06 | 3 | 1,5 |
| R2-07 | 2 | 1,0 |
| R2-10 | 11 | 5,5 |
| R2-12 | 5 | 2,5 |
| R3-02 | 5 | 2,5 |
| R3-03 | 1 | 0,5 |
| R3-06 | 9 | 4,5 |
| R3-08 | 12 | 6,0 |
| R3-09 | 2 | 1,0 |
| R3-10 | 18 | 9,0 |
| R3-11 | 4 | 2,0 |
| R4-02 | 4 | 2,0 |
| R4-03 | 1 | 0,5 |
| R4-06 | 16 | 8,0 |
| R4-08 | 4 | 2,0 |
| R4-09 | 3 | 1,5 |
| R4-10 | 5 | 2,5 |
| R4-11 | 5 | 2,5 |
| R4-12 | 31 | 15,5 |
| V1-06 | 2 | 1,0 |
| V1-11 | 4 | 2,0 |
| V1-12 | 34 | 17,0 |
| V1-13 | 3 | 1,5 |
| V1-15 | 2 | 1,0 |
| V2-02 | 4 | 2,0 |
| V2-03 | 3 | 1,5 |
| V2-06 | 1 | 0,5 |
| V2-08 | 3 | 1,5 |
| V2-11 | 2 | 1,0 |
| V2-12 | 39 | 19,5 |
| V2-14 | 5 | 2,5 |
| V3-02 | 1 | 0,5 |
| V3-03 | 2 | 1,0 |
| V3-06 | 1 | 0,5 |
| V3-07 | 8 | 4,0 |
| V3-08 | 1 | 0,5 |
| V3-10 | 1 | 0,5 |
| V3-12 | 3 | 1,5 |
| V3-13 | 1 | 0,5 |
| V3-14 | 29 | 14,5 |
| V4-05 | 1 | 0,5 |
| V4-06 | 3 | 1,5 |
| V4-08 | 3 | 1,5 |
| V4-10 | 3 | 1,5 |
| V4-11 | 1 | 0,5 |
| V4-12 | 25 | 12,5 |
| V4-14 | 1 | 0,5 |
| V4-15 | 2 | 1,0 |
| V5-02 | 3 | 1,5 |
| V5-07 | 1 | 0,5 |
| V5-13 | 57 | 28,5 |

## 4. Lỗi và vấn đề

### Trận boss kéo dài > 5 phút (kẹt) — 3 lần, 2 ván

- good seed 2, ngày 5, phút 34,9: boss (1121.543, 1439.151), boss_hp 140.0, player (1117.291, 1425.024), state CHASE. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- good seed 2, ngày 31, phút 193,6: boss (185.571, 500.8274), boss_hp 145.0, player (176.477, 508.7362), state STUNNED. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- good seed 1, ngày 7, phút 43,2: boss (1247.675, 1430.755), boss_hp 121.0, player (1214.436, 1433.831), state STUNNED. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=story verbose=1`

### Khung hình > 50 ms — 80 lần, 6 ván (số đo, không tính là lỗi)

- good seed 2, ngày 20, phút 111,4: enemies 0.0, level tavern, ms 66.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- good seed 2, ngày 21, phút 120,3: enemies 0.0, level tavern, ms 54.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- good seed 2, ngày 22, phút 125,5: enemies 0.0, level tavern, ms 52.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- good seed 2, ngày 23, phút 131,5: enemies 0.0, level tavern, ms 54.8. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- good seed 2, ngày 25, phút 145,2: enemies 0.0, level tavern, ms 64.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`

### Nằm trong tường — 3 lần, 3 ván

- good seed 2, ngày 24, phút 140,0: at (1804.797, 794.9254), level ruins, who baker_maeve. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- normal seed 2, ngày 32, phút 163,0: at (1787.808, 1761.525), level forest, who ash_antler. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 trial=story verbose=1`
- poor seed 1, ngày 26, phút 158,5: at (1322.231, 852.7128), level ruins, who baker_maeve. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=poor chaos=0 trial=story verbose=1`

### lost_player — 5 lần, 3 ván

- good seed 2, ngày 28, phút 170,9: at (288.938, 809.9149), goal use Interactable (320.0, 726.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- normal seed 1, ngày 32, phút 207,2: at (1018.997, 483.1862), goal mine @StaticBody2D@89027 (1117.668, 502.4501). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- normal seed 1, ngày 32, phút 212,6: at (288.9516, 809.9105), goal walk  (299.7778, 666.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal chaos=0 trial=story verbose=1`
- poor seed 1, ngày 37, phút 232,5: at (288.938, 809.9149), goal walk  (308.3307, 666.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=poor chaos=0 trial=story verbose=1`
- poor seed 1, ngày 37, phút 233,2: at (288.9516, 809.9105), goal walk  (308.3307, 666.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=poor chaos=0 trial=story verbose=1`

### Người chơi đứng yên > 20 s (không mở UI) — 4 lần, 4 ván

- good seed 2, ngày 30, phút 183,0: at (1029.913, 183.2248), goal mine, level forest, seconds 20.0, target AshTrunk (992.0, 184.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=story verbose=1`
- normal seed 2, ngày 23, phút 103,5: at (400.379, 625.0831), goal mine, level dungeon, seconds 20.0, target @StaticBody2D@42008 (424.0, 620.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=normal chaos=0 trial=story verbose=1`
- poor seed 1, ngày 43, phút 270,8: at (1030.002, 184.9912), goal mine, level forest, seconds 20.0, target AshTrunk (992.0, 184.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=poor chaos=0 trial=story verbose=1`
- poor seed 2, ngày 30, phút 169,5: at (1030.058, 184.1106), goal mine, level forest, seconds 20.0, target AshTrunk (992.0, 184.0). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=poor chaos=0 trial=story verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 2 | 29,2 | 196,7 | 32 | 62 | 4 | 13 | 66 | 5 |
| normal | 2 | 48,3 | 226,9 | 41 | 73 | 15 | 24 | 156 | 2 |
| normal | 1 | 35,8 | 227,2 | 34 | 64 | 7 | 15 | 255 | 2 |
| good | 1 | 32,5 | 220,7 | 38 | 73 | 5 | 17 | 80 | 1 |
| poor | 1 | 41,3 | 285,5 | 45 | 83 | 18 | 18 | 147 | 4 |
| poor | 2 | 37,7 | 335,9 | 60 | 110 | 22 | 23 | 143 | 1 |

## 6. Tài nguyên mỗi ngày theo chặng (vào / ra, trung bình)

| Kiểu | Chặng | Ngày | vàng | than | gỗ | nấm |
|---|---|---|---|---|---|---|
| good | Mỏ | 12 | 137.7 / 121.7 | 13.4 / 11.2 | 0.0 / 0.0 | 11.4 / 8.4 |
| good | Rừng Tro | 32 | 119.2 / 115.3 | 9.9 / 10.5 | 5.0 / 3.6 | 8.6 / 9.0 |
| good | Tàn Tích | 18 | 126.2 / 71.4 | 13.8 / 3.2 | 1.2 / 3.3 | 1.3 / 2.6 |
| good | Gom cho lửa cấp 8 | 4 | 36.2 / 26.2 | 18.0 / 7.8 | 15.2 / 5.0 | 11.2 / 6.5 |
| good | Tầng Hầm | 2 | 190.0 / 607.5 | 10.5 / 40.0 | 1.0 / 23.0 | 2.0 / 7.0 |
| normal | Mỏ | 29 | 84.7 / 66.2 | 13.1 / 11.5 | 0.0 / 0.0 | 11.7 / 10.8 |
| normal | Rừng Tro | 22 | 146.8 / 117.1 | 10.8 / 10.9 | 8.7 / 4.2 | 8.5 / 9.0 |
| normal | Tàn Tích | 19 | 142.2 / 101.7 | 16.7 / 8.8 | 1.2 / 4.9 | 4.0 / 4.6 |
| normal | Gom cho lửa cấp 8 | 1 | 175.0 / 15.0 | 37.0 / 12.0 | 35.0 / 1.0 | 18.0 / 4.0 |
| normal | Tầng Hầm | 2 | 125.0 / 657.5 | 2.0 / 40.0 | 1.0 / 25.0 | 1.5 / 6.0 |
| poor | Mỏ | 24 | 128.6 / 84.6 | 14.6 / 11.0 | 0.0 / 0.0 | 10.8 / 10.0 |
| poor | Rừng Tro | 44 | 126.1 / 93.7 | 10.5 / 8.9 | 6.3 / 5.3 | 9.0 / 9.0 |
| poor | Tàn Tích | 21 | 102.9 / 57.8 | 21.1 / 7.0 | 1.2 / 3.3 | 0.0 / 0.8 |
| poor | Gom cho lửa cấp 8 | 12 | 54.8 / 26.2 | 16.9 / 10.1 | 14.1 / 10.0 | 13.3 / 11.6 |
| poor | Tầng Hầm | 2 | 172.5 / 647.5 | 10.0 / 40.0 | 1.0 / 26.0 | 2.5 / 7.0 |
