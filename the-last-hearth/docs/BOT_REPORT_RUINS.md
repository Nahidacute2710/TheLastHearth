# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-26T07:41:36. Lệnh: `run_bots.gd -- preset=ruins jobs=3`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 0/4 | 0/4 | 0/4 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 8,6 | 11,7 | 10,8 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 42 | 34 | 57 |
| Chết mỗi chuyến | 0% (0/42) | 3% (1/34) | 16% (9/57) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Tàn Tích: chuyến (tổng) | 13 | 9 | 22 |
| Tàn Tích: chết mỗi chuyến | 0% (0/13) | 11% (1/9) | 41% (9/22) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 4/4 · 1,0 (1,0–1,0) · 4,2 (4,1–4,5) | 4/4 · 1,0 (1,0–1,0) · 5,2 (4,8–5,8) | 4/4 · 1,0 (1,0–1,0) · 5,5 (5,1–10,6) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 9,8 (9,7–9,9) | 4/4 · 1,0 (1,0–1,0) · 11,6 (11,4–12,2) | 4/4 · 1,0 (1,0–1,0) · 13,2 (9,9–17,3) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 19,2 (18,7–25,2) | 4/4 · 1,0 (1,0–1,0) · 24,7 (23,5–24,9) | 4/4 · 1,0 (1,0–2,0) · 30,9 (29,7–39,1) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 27,5 (27,4–28,2) | 4/4 · 1,0 (1,0–1,0) · 27,6 (26,9–28,3) | 4/4 · 1,0 (1,0–1,0) · 36,7 (33,1–41,2) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 0/4 | 1/4 · 1,0 (1,0–1,0) · 36,6 (36,6–36,6) | 2/4 · 1,0 (1,0–1,0) · 51,6 (42,5–60,8) |
| Hạ Chủ Lễ Rỗng | 4/4 | 4/4 | 4/4 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–2,0) | 3,0 (1,0–4,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 33,6 (33,1–38,2) | 33,4 (32,5–34,4) | 53,5 (39,1–57,1) |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| ash_bat | – | – | 2,1 (3) |
| baker_couple | 50,9 (8) | 64,7 (4) | 79,3 (5) |
| baker_maeve | 50,7 (8) | 64,5 (4) | 79,2 (5) |
| blind_librarian | 61,5 (5) | 63,8 (4) | 69,2 (4) |
| chain_overseer | – | – | 28,9 (1) |
| drift_lantern | 6,5 (61) | 4,0 (52) | 4,5 (67) |
| guard_captain | 51,5 (4) | 73,1 (4) | 55,1 (4) |
| hollow_keeper | 5,6 (48) | 5,3 (57) | 9,1 (76) |
| hollow_miner | – | – | 4,6 (9) |
| hollow_thrower | – | – | 5,9 (2) |
| hollow_townsfolk | 3,5 (184) | 4,1 (156) | 4,0 (231) |
| hollow_watchman | 5,3 (24) | 6,2 (11) | 5,1 (15) |
| lesser_scribe | 5,0 (48) | 5,0 (42) | 5,4 (57) |
| living_pages | 3,3 (59) | 3,1 (54) | 3,9 (73) |
| name_scribe | 56,4 (7) | 72,7 (4) | 69,3 (4) |
| shield_guard | 8,8 (81) | 9,2 (81) | 9,2 (104) |
| torchbearer | – | 71,4 (1) | 78,0 (2) |
| watching_statue | 6,6 (25) | 6,5 (30) | 6,0 (40) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 21 | 5,2 |
| V1-02 | 1 | 0,2 |
| V1-05 | 1 | 0,2 |
| V1-06 | 1 | 0,2 |
| V1-08 | 4 | 1,0 |
| V1-11 | 1 | 0,2 |
| V1-12 | 35 | 8,8 |
| V1-13 | 3 | 0,8 |
| V1-15 | 1 | 0,2 |
| V2-03 | 7 | 1,8 |
| V2-08 | 1 | 0,2 |
| V2-11 | 3 | 0,8 |
| V2-12 | 19 | 4,8 |
| V2-13 | 1 | 0,2 |
| V2-14 | 2 | 0,5 |
| V3-02 | 1 | 0,2 |
| V3-03 | 5 | 1,2 |
| V3-07 | 6 | 1,5 |
| V3-08 | 1 | 0,2 |
| V3-12 | 5 | 1,2 |
| V3-13 | 4 | 1,0 |
| V3-14 | 21 | 5,2 |
| V4-05 | 1 | 0,2 |
| V4-08 | 1 | 0,2 |
| V4-10 | 4 | 1,0 |
| V4-12 | 13 | 3,2 |
| V4-14 | 2 | 0,5 |
| V4-15 | 1 | 0,2 |
| V5-02 | 2 | 0,5 |
| V5-03 | 6 | 1,5 |
| V5-06 | 8 | 2,0 |
| V5-13 | 101 | 25,2 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 21 lần, 12 ván (số đo, không tính là lỗi)

- good seed 1, ngày 1, phút 1,3: enemies 0.0, level tavern, ms 55.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 1, phút 1,6: enemies 0.0, level tavern, ms 53.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 4, phút 22,5: enemies 0.0, level tavern, ms 63.2. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 3, phút 13,1: enemies 0.0, level tavern, ms 76.1. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 3, phút 13,5: enemies 0.0, level tavern, ms 50.7. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`

### Một ngày kéo dài > 10 phút — 1 lần, 1 ván

- poor seed 2, ngày 8, phút 71,6: seconds 1200.0. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=poor chaos=0 trial=ruins verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 1 | chưa | 34,3 | 5 | 10 | 0 | 1 | 63 | 0 |
| good | 2 | chưa | 35,0 | 5 | 10 | 0 | 1 | 76 | 0 |
| good | 3 | chưa | 39,2 | 6 | 12 | 0 | 1 | 53 | 0 |
| good | 4 | chưa | 34,3 | 5 | 10 | 0 | 1 | 64 | 0 |
| normal | 1 | chưa | 34,7 | 4 | 8 | 0 | 1 | 158 | 0 |
| normal | 2 | chưa | 37,0 | 4 | 8 | 0 | 1 | 148 | 0 |
| normal | 3 | chưa | 35,7 | 4 | 8 | 0 | 1 | 148 | 0 |
| normal | 4 | chưa | 37,0 | 5 | 10 | 1 | 1 | 148 | 0 |
| poor | 1 | chưa | 42,8 | 4 | 7 | 0 | 1 | 152 | 0 |
| poor | 3 | chưa | 54,4 | 10 | 18 | 4 | 2 | 224 | 0 |
| poor | 4 | chưa | 61,1 | 8 | 15 | 3 | 1 | 153 | 0 |
| poor | 2 | chưa | 90,0 | 8 | 17 | 2 | 1 | 148 | 1 |
