# NAMES IN THE ASH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-27T09:24:22. Lệnh: `run_bots.gd -- preset=ruins jobs=2`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 0/4 | 0/4 | 0/4 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 7,8 | 11,4 | 6,9 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 48 | 33 | 69 |
| Chết mỗi chuyến | 2% (1/48) | 0% (0/33) | 23% (16/69) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Tàn Tích: chuyến (tổng) | 16 | 9 | 29 |
| Tàn Tích: chết mỗi chuyến | 6% (1/16) | 0% (0/9) | 55% (16/29) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 4/4 · 1,0 (1,0–1,0) · 4,1 (4,1–4,3) | 4/4 · 1,0 (1,0–1,0) · 5,1 (4,9–10,4) | 4/4 · 1,0 (1,0–4,0) · 8,1 (5,3–16,0) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 10,2 (10,0–10,4) | 4/4 · 1,0 (1,0–1,0) · 11,6 (11,4–17,8) | 4/4 · 1,5 (1,0–2,0) · 20,6 (13,5–29,5) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 25,6 (24,1–25,7) | 4/4 · 1,0 (1,0–1,0) · 24,1 (14,3–29,6) | 4/4 · 1,0 (1,0–1,0) · 35,6 (26,5–46,4) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 28,9 (27,9–31,0) | 4/4 · 1,0 (1,0–1,0) · 27,6 (25,3–32,6) | 4/4 · 1,0 (1,0–1,0) · 38,6 (30,6–49,0) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 0/4 | 1/4 · 1,0 (1,0–1,0) · 35,8 (35,8–35,8) | 2/4 · 1,0 (1,0–1,0) · 56,3 (39,4–73,2) |
| Hạ Chủ Lễ Rỗng | 4/4 | 4/4 | 4/4 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) | 3,0 (2,0–4,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 37,5 (33,6–40,2) | 33,0 (30,7–37,9) | 62,2 (36,3–69,6) |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | – | – | 3,0 (12) |
| baker_couple | 60,7 (8) | 70,4 (4) | 76,3 (4) |
| baker_maeve | 60,5 (8) | 70,2 (4) | 76,1 (4) |
| blind_librarian | 58,2 (5) | 63,7 (4) | 74,9 (5) |
| brood_mother | – | – | 35,6 (1) |
| chain_overseer | – | – | 32,5 (1) |
| coal_beetle | – | – | 6,2 (3) |
| drift_lantern | 5,4 (69) | 4,0 (51) | 4,3 (79) |
| guard_captain | 43,7 (4) | 76,5 (4) | 57,8 (5) |
| hollow_keeper | 4,9 (60) | 5,5 (56) | 8,4 (91) |
| hollow_miner | – | – | 4,1 (28) |
| hollow_thrower | – | – | 8,6 (4) |
| hollow_townsfolk | 3,8 (199) | 4,1 (158) | 4,3 (311) |
| hollow_watchman | 5,1 (22) | 6,2 (11) | 3,1 (21) |
| lesser_scribe | 5,5 (60) | 5,5 (41) | 5,3 (51) |
| living_pages | 3,7 (78) | 3,0 (55) | 3,9 (65) |
| name_scribe | 59,5 (5) | 65,4 (5) | 74,4 (4) |
| shield_guard | 10,9 (90) | 9,2 (84) | 9,8 (112) |
| torchbearer | – | 63,4 (1) | 73,9 (2) |
| watching_statue | 6,0 (29) | 5,7 (31) | 5,4 (40) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 22 | 5,5 |
| V1-02 | 1 | 0,2 |
| V1-05 | 1 | 0,2 |
| V1-06 | 2 | 0,5 |
| V1-08 | 8 | 2,0 |
| V1-10 | 2 | 0,5 |
| V1-12 | 22 | 5,5 |
| V1-13 | 2 | 0,5 |
| V2-06 | 3 | 0,8 |
| V2-08 | 1 | 0,2 |
| V2-11 | 1 | 0,2 |
| V2-12 | 22 | 5,5 |
| V2-14 | 2 | 0,5 |
| V3-02 | 1 | 0,2 |
| V3-03 | 5 | 1,2 |
| V3-07 | 5 | 1,2 |
| V3-13 | 8 | 2,0 |
| V3-14 | 22 | 5,5 |
| V4-05 | 1 | 0,2 |
| V4-08 | 2 | 0,5 |
| V4-10 | 4 | 1,0 |
| V4-12 | 15 | 3,8 |
| V4-15 | 3 | 0,8 |
| V5-02 | 2 | 0,5 |
| V5-03 | 1 | 0,2 |
| V5-06 | 15 | 3,8 |
| V5-07 | 1 | 0,2 |
| V5-13 | 72 | 18,0 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 80 lần, 12 ván (số đo, không tính là lỗi)

- good seed 2, ngày 1, phút 0,9: enemies 0.0, level tavern, ms 51.9. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 1, phút 1,6: enemies 0.0, level tavern, ms 53.8. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 2, phút 6,5: enemies 0.0, level tavern, ms 61.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 3, phút 12,8: enemies 0.0, level tavern, ms 50.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 3, phút 12,9: enemies 0.0, level tavern, ms 56.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 2 | chưa | 35,2 | 5 | 10 | 0 | 1 | 62 | 0 |
| good | 1 | chưa | 39,2 | 6 | 12 | 0 | 1 | 78 | 0 |
| good | 3 | chưa | 38,7 | 6 | 12 | 0 | 1 | 96 | 0 |
| good | 4 | chưa | 41,8 | 7 | 14 | 1 | 1 | 74 | 0 |
| normal | 1 | chưa | 36,2 | 4 | 8 | 0 | 1 | 286 | 0 |
| normal | 2 | chưa | 33,3 | 4 | 8 | 0 | 1 | 191 | 0 |
| normal | 3 | chưa | 35,3 | 4 | 8 | 0 | 1 | 173 | 0 |
| normal | 4 | chưa | 40,3 | 5 | 9 | 0 | 1 | 169 | 0 |
| poor | 2 | chưa | 59,5 | 10 | 16 | 6 | 2 | 296 | 0 |
| poor | 1 | chưa | 73,6 | 13 | 23 | 5 | 1 | 184 | 0 |
| poor | 3 | chưa | 40,2 | 5 | 10 | 1 | 1 | 184 | 0 |
| poor | 4 | chưa | 71,7 | 11 | 20 | 4 | 2 | 285 | 0 |
