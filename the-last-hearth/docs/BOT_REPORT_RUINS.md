# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-25T16:21:05. Lệnh: `run_bots.gd -- preset=ruins jobs=4`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 0/4 | 0/4 | 0/4 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 7,8 | 7,9 | 4,7 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 48 | 47 | 141 |
| Chết mỗi chuyến | 2% (1/48) | 17% (8/47) | 35% (49/141) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Tàn Tích: chuyến (tổng) | 16 | 19 | 73 |
| Tàn Tích: chết mỗi chuyến | 6% (1/16) | 42% (8/19) | 67% (49/73) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 4/4 · 1,0 (1,0–1,0) · 4,4 (4,3–4,6) | 4/4 · 1,0 (1,0–3,0) · 5,1 (4,7–12,2) | 4/4 · 4,5 (1,0–5,0) · 17,8 (5,0–20,5) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 4/4 · 1,0 (1,0–2,0) · 10,1 (9,9–12,6) | 4/4 · 1,5 (1,0–3,0) · 18,0 (16,4–30,2) | 4/4 · 2,0 (1,0–9,0) · 30,0 (15,8–70,1) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 22,9 (19,3–26,3) | 4/4 · 1,0 (1,0–1,0) · 30,5 (27,1–42,1) | 3/4 · 1,0 (1,0–1,0) · 45,4 (41,2–80,5) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 31,3 (28,4–33,3) | 4/4 · 1,0 (1,0–1,0) · 33,2 (30,1–44,5) | 3/4 · 2,0 (1,0–3,0) · 58,5 (43,4–86,2) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 0/4 | 1/4 · 1,0 (1,0–1,0) · 45,5 (45,5–45,5) | 0/4 |
| Hạ Chủ Lễ Rỗng | 4/4 | 4/4 | 0/4 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–2,0) | – |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 37,7 (34,9–38,4) | 40,7 (35,6–50,2) | – |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | – | – | 2,4 (24) |
| baker_couple | 58,6 (8) | 75,7 (4) | 73,7 (7) |
| baker_maeve | 58,4 (8) | 75,5 (4) | 73,5 (7) |
| blind_librarian | 65,1 (5) | 66,2 (4) | 69,2 (3) |
| brood_mother | – | – | 34,8 (3) |
| chain_overseer | – | – | 26,5 (1) |
| coal_beetle | – | – | 3,5 (11) |
| drift_lantern | 6,2 (62) | 4,8 (67) | 4,3 (154) |
| guard_captain | 55,9 (4) | 56,5 (6) | 49,6 (4) |
| hollow_keeper | 5,1 (53) | 5,3 (57) | 6,6 (64) |
| hollow_miner | – | – | 4,4 (71) |
| hollow_thrower | – | – | 6,5 (11) |
| hollow_townsfolk | 3,6 (201) | 4,0 (261) | 4,0 (685) |
| hollow_watchman | 5,0 (27) | 5,1 (19) | 4,9 (50) |
| lesser_scribe | 4,7 (46) | 4,7 (45) | 4,9 (70) |
| living_pages | 3,5 (59) | 3,3 (53) | 3,5 (81) |
| name_scribe | 65,3 (8) | 71,0 (4) | 69,8 (3) |
| shield_guard | 11,4 (89) | 9,6 (92) | 9,1 (177) |
| torchbearer | – | 66,2 (1) | – |
| watching_statue | 7,2 (26) | 7,1 (33) | 6,6 (60) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 24 | 6,0 |
| V1-05 | 1 | 0,2 |
| V1-06 | 4 | 1,0 |
| V1-08 | 3 | 0,8 |
| V1-11 | 3 | 0,8 |
| V1-12 | 60 | 15,0 |
| V1-13 | 5 | 1,2 |
| V2-02 | 2 | 0,5 |
| V2-03 | 4 | 1,0 |
| V2-06 | 5 | 1,2 |
| V2-08 | 3 | 0,8 |
| V2-11 | 2 | 0,5 |
| V2-12 | 43 | 10,8 |
| V3-02 | 1 | 0,2 |
| V3-03 | 1 | 0,2 |
| V3-06 | 1 | 0,2 |
| V3-07 | 10 | 2,5 |
| V3-12 | 2 | 0,5 |
| V3-13 | 2 | 0,5 |
| V3-14 | 15 | 3,8 |
| V4-05 | 2 | 0,5 |
| V4-08 | 3 | 0,8 |
| V4-10 | 2 | 0,5 |
| V4-12 | 10 | 2,5 |
| V4-14 | 2 | 0,5 |
| V4-15 | 1 | 0,2 |
| V5-03 | 2 | 0,5 |
| V5-06 | 7 | 1,8 |
| V5-13 | 105 | 26,2 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 74 lần, 12 ván (số đo, không tính là lỗi)

- good seed 1, ngày 2, phút 6,6: enemies 0.0, level tavern, ms 61.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 2, phút 6,8: enemies 0.0, level tavern, ms 60.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 3, phút 12,6: enemies 0.0, level tavern, ms 64.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 4, phút 23,1: enemies 0.0, level tavern, ms 85.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 5, phút 31,6: enemies 0.0, level tavern, ms 66.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`

### Người chơi đứng yên > 20 s (không mở UI) — 2 lần, 2 ván

- good seed 1, ngày 3, phút 20,1: at (1447.271, 212.0977), goal fight, level ruins, seconds 20.0, target @CharacterBody2D@8746 (1590.611, 275.8631). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 4, ngày 3, phút 21,1: at (1454.317, 217.7889), goal fight, level ruins, seconds 20.0, target @CharacterBody2D@8720 (1591.009, 275.9836). Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=4 style=good chaos=0 trial=ruins verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | chưa | 39,8 | 6 | 12 | 0 | 1 | 86 | 1 |
| good | 2 | chưa | 38,3 | 6 | 12 | 0 | 1 | 66 | 0 |
| good | 3 | chưa | 36,1 | 6 | 12 | 1 | 1 | 70 | 0 |
| good | 4 | chưa | 39,3 | 6 | 12 | 0 | 1 | 83 | 1 |
| normal | 1 | chưa | 45,9 | 7 | 12 | 3 | 1 | 137 | 0 |
| normal | 2 | chưa | 50,8 | 9 | 15 | 3 | 1 | 163 | 0 |
| normal | 3 | chưa | 36,2 | 5 | 10 | 1 | 1 | 130 | 0 |
| normal | 4 | chưa | 40,4 | 6 | 10 | 1 | 1 | 134 | 0 |
| poor | 1 | chưa | 90,0 | 20 | 35 | 10 | 1 | 136 | 0 |
| poor | 2 | chưa | 89,9 | 20 | 35 | 12 | 3 | 224978 | 0 |
| poor | 3 | chưa | 89,9 | 19 | 35 | 12 | 3 | 224977 | 0 |
| poor | 4 | chưa | 89,9 | 22 | 36 | 15 | 1 | 224976 | 0 |
