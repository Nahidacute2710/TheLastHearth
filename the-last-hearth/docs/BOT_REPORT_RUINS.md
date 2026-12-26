# THE LAST HEARTH — Báo cáo bot chơi thử

> Tạo tự động bởi `tests/bot/run_bots.gd` lúc 2026-12-26T16:55:06. Lệnh: `run_bots.gd -- preset=ruins jobs=2`.
> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.

## 1. Nhịp và độ khó theo kiểu chơi

| Chỉ số | Giỏi | Thường | Kém |
|---|---|---|---|
| Số ván | 4 | 4 | 4 |
| Tới màn hết demo | 0/4 | 0/4 | 0/4 |
| Phút tới hết demo (trung vị, min–max) | – | – | – |
| Phút mỗi ngày (trung vị) | 8,3 | 11,3 | 5,9 |
| Lửa cấp 2: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 3: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 4: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Lửa cấp 5: ngày / phút | 1,0 / 0,0 | 1,0 / 0,0 | 1,0 / 0,0 |
| Chuyến xuống mỏ (tổng) | 44 | 34 | 88 |
| Chết mỗi chuyến | 0% (0/44) | 3% (1/34) | 27% (24/88) |
| Lần đánh boss tới khi thắng (trung vị, max) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) | chưa thắng (4 ván có đánh) |
| Trận boss thắng dài (giây, trung vị, min–max) | – | – | – |
| Tàn Tích: chuyến (tổng) | 14 | 9 | 43 |
| Tàn Tích: chết mỗi chuyến | 0% (0/14) | 11% (1/9) | 56% (24/43) |
| Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút | 4/4 · 1,0 (1,0–1,0) · 4,2 (4,1–4,7) | 4/4 · 1,0 (1,0–1,0) · 4,8 (4,7–5,2) | 4/4 · 1,5 (1,0–2,0) · 12,0 (5,2–15,1) |
| Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 10,1 (9,8–10,3) | 4/4 · 1,0 (1,0–1,0) · 12,1 (11,7–12,5) | 4/4 · 1,0 (1,0–2,0) · 20,7 (18,1–22,0) |
| Hạ Kẻ Chép Tên: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 22,6 (18,2–26,3) | 4/4 · 1,0 (1,0–2,0) · 24,3 (14,5–25,7) | 4/4 · 1,0 (1,0–1,0) · 34,2 (25,7–44,3) |
| Hạ Thủ Thư Mù: ván / lần thử / phút | 4/4 · 1,0 (1,0–1,0) · 30,7 (27,4–33,2) | 4/4 · 1,0 (1,0–1,0) · 27,8 (25,0–28,9) | 4/4 · 1,0 (1,0–1,0) · 36,7 (31,7–47,7) |
| Hạ Người Rước Đuốc: ván / lần thử / phút | 0/4 | 0/4 | 0/4 |
| Hạ Chủ Lễ Rỗng | 4/4 | 4/4 | 4/4 |
| Lần đánh Chủ Lễ tới khi thắng (trung vị, max) | 1,0 (1,0–1,0) | 1,0 (1,0–1,0) | 5,5 (3,0–8,0) |
| Phút tới khi hạ Chủ Lễ (trung vị, min–max) | 36,3 (32,7–38,7) | 33,6 (30,4–34,8) | 64,7 (53,7–77,9) |

## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)

| Quái | Giỏi | Thường | Kém |
|---|---|---|---|
| baker_couple | 58,4 (8) | 78,1 (4) | 75,9 (5) |
| baker_maeve | 58,1 (8) | 77,9 (4) | 75,2 (5) |
| blind_librarian | 58,1 (4) | 65,2 (4) | 77,1 (4) |
| drift_lantern | 6,1 (62) | 4,1 (45) | 4,1 (94) |
| guard_captain | 50,7 (4) | 55,8 (4) | 45,6 (4) |
| hollow_keeper | 5,9 (50) | 5,9 (53) | 10,8 (110) |
| hollow_townsfolk | 3,5 (198) | 4,2 (141) | 4,1 (376) |
| hollow_watchman | 5,2 (26) | 5,3 (9) | 3,1 (19) |
| lesser_scribe | 5,1 (46) | 4,9 (44) | 5,7 (51) |
| living_pages | 3,2 (60) | 2,4 (53) | 3,5 (61) |
| name_scribe | 55,5 (8) | 61,1 (5) | 77,2 (4) |
| shield_guard | 11,7 (86) | 9,5 (79) | 9,6 (122) |
| watching_statue | 7,0 (25) | 5,8 (29) | 5,5 (46) |

## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)

| Phòng | Máu mất | Mỗi ván |
|---|---|---|
| hành lang / cửa | 20 | 5,0 |
| V1-06 | 1 | 0,2 |
| V1-08 | 4 | 1,0 |
| V1-10 | 1 | 0,2 |
| V1-11 | 3 | 0,8 |
| V1-12 | 19 | 4,8 |
| V1-13 | 4 | 1,0 |
| V2-03 | 2 | 0,5 |
| V2-06 | 1 | 0,2 |
| V2-08 | 4 | 1,0 |
| V2-12 | 25 | 6,2 |
| V2-14 | 5 | 1,2 |
| V3-02 | 1 | 0,2 |
| V3-03 | 4 | 1,0 |
| V3-07 | 8 | 2,0 |
| V3-12 | 2 | 0,5 |
| V3-13 | 6 | 1,5 |
| V3-14 | 22 | 5,5 |
| V4-05 | 1 | 0,2 |
| V4-08 | 2 | 0,5 |
| V4-10 | 5 | 1,2 |
| V4-11 | 2 | 0,5 |
| V4-12 | 17 | 4,2 |
| V4-14 | 1 | 0,2 |
| V4-15 | 1 | 0,2 |
| V5-02 | 2 | 0,5 |
| V5-03 | 1 | 0,2 |
| V5-06 | 6 | 1,5 |
| V5-07 | 2 | 0,5 |
| V5-13 | 101 | 25,2 |

## 4. Lỗi và vấn đề

### Khung hình > 50 ms — 17 lần, 11 ván (số đo, không tính là lỗi)

- good seed 2, ngày 1, phút 1,6: enemies 0.0, level tavern, ms 51.3. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 4, phút 23,1: enemies 0.0, level tavern, ms 55.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 2, ngày 4, phút 26,3: enemies 10.0, level ruins, ms 57.6. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=2 style=good chaos=0 trial=ruins verbose=1`
- good seed 1, ngày 4, phút 26,1: enemies 10.0, level ruins, ms 57.5. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=good chaos=0 trial=ruins verbose=1`
- good seed 3, ngày 5, phút 25,9: enemies 0.0, level tavern, ms 52.4. Lặp lại: `godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=3 style=good chaos=0 trial=ruins verbose=1`

## 5. Từng ván

| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |
|---|---|---|---|---|---|---|---|---|---|
| good | 2 | chưa | 36,5 | 5 | 10 | 0 | 1 | 58 | 0 |
| good | 1 | chưa | 39,9 | 6 | 12 | 0 | 1 | 58 | 0 |
| good | 4 | chưa | 34,3 | 5 | 10 | 0 | 1 | 41 | 0 |
| good | 3 | chưa | 39,0 | 6 | 12 | 0 | 1 | 52 | 0 |
| normal | 2 | chưa | 33,2 | 4 | 8 | 0 | 1 | 162 | 0 |
| normal | 1 | chưa | 36,8 | 4 | 8 | 0 | 1 | 163 | 0 |
| normal | 4 | chưa | 34,7 | 4 | 8 | 0 | 1 | 186 | 0 |
| normal | 3 | chưa | 36,5 | 5 | 10 | 1 | 1 | 177 | 0 |
| poor | 2 | chưa | 57,1 | 10 | 17 | 5 | 1 | 161 | 0 |
| poor | 1 | chưa | 67,3 | 11 | 19 | 4 | 1 | 169 | 0 |
| poor | 3 | chưa | 66,3 | 14 | 24 | 7 | 1 | 152 | 0 |
| poor | 4 | chưa | 81,4 | 16 | 28 | 8 | 1 | 151 | 0 |
