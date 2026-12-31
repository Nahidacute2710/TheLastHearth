# D7 — Hình, cảm giác, độ bền: tiến độ

Yêu cầu của chủ dự án 2026-12-31 12:01. Làm đúng thứ tự 1 tới 5, xong phần nào merge phần đó. Nội dung khóa, không đổi sát thương, máu, giá cả.

| Phần | Nội dung | Trạng thái | Bắt đầu | Kết thúc |
| --- | --- | --- | --- | --- |
| 1 | BUG-037 + test quét mọi phòng; khách ngồi lại rồi ra cửa; trailer | ✅ | 12:01 | 12:50 |
| 2 | Hoạt ảnh nhân vật | ✅ | 12:50 | 14:10 |
| 3 | Quán có sức sống | ✅ | 14:10 | 15:10 |
| 4 | Độ bền | ✅ | 15:10 | 15:57 |
| 5 | Nhạc bản B | ✅ | 15:57 | 16:27 |

## Phần 1

- `RoomDungeon`: lưới đường đi 9 px, thêm `_furniture_outlines()`; `Enemy._way_around()`, `_back_off()`, `step_in()`; `DoorShutter.let_in()`, `RoomLock._let_in()`.
- `HallRoads` (lưới đường trong quán, dùng chung), `GuestFigure` (người khách sau bữa ăn), `WorldText.hand_over()`.
- Test mới: `test_no_stuck_enemies` (mọi phòng của 14 tầng, hai cỡ quái, mọi hốc hẹp), `test_guest_leaves`.
- 957 + 24 test đạt, bot nhanh 3 ván 0 lỗi, phòng thử nghiệm đạt.

## Phần 2

- Maren: `rig.py`, `draw_maren_rig.py`, `draw_held_weapons.py`; trong game `MarenArt`, `HeldWeapon`. Quái: `acting.py`, `draw_acting.py`; trong game `EnemyArt`. Người trong quán: `draw_folk.py`. Hơi Thở: `draw_cellar_people.py breath`. Luật ở ART_BIBLE 10.16, kỹ thuật ở TECHNICAL_ARCHITECTURE 6.29.
- `CrackMeter` thắp sáng hình "nứt" của con quái thay cho mấy vệt sáng vẽ đè.
- `TimingLock` + `tests/fixtures/d7_timing.json`: giờ và vùng trúng đòn giống hệt bản 41749b1.
- `animation_audit.py`: 10,7 → 19,4 trên 25. 22 GIF trước/sau trong báo cáo.
- 965 + 24 test đạt, bot nhanh 3 ván 0 lỗi, phòng thử nghiệm đạt, bản demo cắt và kiểm tra đạt.
- Để sau phần 3: quay lại trailer (quán còn đổi hình).

## Phần 3

- `HallWalker`, `GuestVisit`, `TableDish`, `FolkPose`, `StoveLife`; `TavernDecor` theo cấp lửa; `draw_tavern_life.py`; 5 tiếng mới. Luật ở GAMEPLAY_SYSTEMS 5.28, kỹ thuật ở TECHNICAL_ARCHITECTURE 6.30.
- `test_living_tavern`: buổi sáng và buổi tối của ngày đông nhất, không ai tới gần ai dưới 7 px khi đang đi, không ai phải chịu thua chỗ.
- Quay lại 15 cảnh trailer với hình mới.
- 971 + 24 test đạt, bot nhanh 3 ván 0 lỗi, phòng thử nghiệm đạt, bản demo cắt và kiểm tra đạt.

## Phần 4

- `SafeFile`, `SaveCheck`, `SaveTrouble`, `ErrorLog`; `Main` lo tay cầm và cửa sổ; `ScreenFit` tự xem cỡ cửa sổ. Kỹ thuật ở TECHNICAL_ARCHITECTURE 6.31. Lỗi tìm ra: BUG-038 tới 042.
- Bot: `preset=wild` (20 ván bấm loạn, 0 lỗi), sự kiện `memory`, `tools/memory_trend.py`.
- 991 + 24 test đạt, bot nhanh 3 ván 0 lỗi, phòng thử nghiệm đạt, bản demo cắt và kiểm tra đạt, save thật của D4, D5, D6 mở được ở bản đã xuất.

## Phần 5

- `tools/audio/compose_b.py` (11 file, 7 bản), `compare_ab.py`; `music_version_b.tres`, phím B ở phòng thử nghiệm trang 6.
- Ba trùm khác nhau cả giọng, nhịp, tốc độ, hợp âm, nhạc cụ. Hơi Thở pha 1: thời gian hai bè cọ nhau nửa cung giảm từ 106 xuống 1 giây mỗi phút.

## Lịch sử thay đổi

| Ngày | Nội dung |
| --- | --- |
| 2026-12-31 | Tạo tài liệu, phần 1 |
| 2026-12-31 | Phần 2 |
| 2026-12-31 | Phần 3 |
| 2026-12-31 | Phần 4 |
| 2026-12-31 | Phần 5 |

## Lô nhỏ D7.1 (2026-12-31, từ 18:45)

- Phần 1 nhạc bản B (067b1db), phần 2 quán 8 cấp (9f00606, c9b6251), phần 3 cảnh kết (a489544, d18d105): đã lên `main`.
- Phần 4 hồ sơ Steam: `paint_steam.py` (`maren_with_lantern`), `film_director.gd` (cảnh `full`, `room=`, `spot=`, `toast=`), `bot_film.gd` (`hearth=`), `trailer_cut.py`.
- Phần 5, trên bản dựng từ f9ed8d0 (sau đó chỉ sửa tài liệu): 1.028 test, bot nhanh 3 ván, phòng thử nghiệm, trọn game 3 ván (195, 203, 217 phút), demo 6 ván (27 tới 81 phút; một ván sập vì TECH-016, chạy lại đúng seed thì xong ở 54 phút), save thật D4 tới D7.
- Hai ván demo dài khoảng 80 phút: đã có Chìa Sắt nhưng bot cứ thấy máu thấp là quay về thay vì đi tiếp hai phòng tới cầu thang. D6.1 cũng có một ván 77 phút.
