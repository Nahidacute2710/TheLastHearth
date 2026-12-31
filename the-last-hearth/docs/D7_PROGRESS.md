# D7 — Hình, cảm giác, độ bền: tiến độ

Yêu cầu của chủ dự án 2026-12-31 12:01. Làm đúng thứ tự 1 tới 5, xong phần nào merge phần đó. Nội dung khóa, không đổi sát thương, máu, giá cả.

| Phần | Nội dung | Trạng thái | Bắt đầu | Kết thúc |
| --- | --- | --- | --- | --- |
| 1 | BUG-037 + test quét mọi phòng; khách ngồi lại rồi ra cửa; trailer | ✅ | 12:01 | 12:50 |
| 2 | Hoạt ảnh nhân vật | ✅ | 12:50 | 14:10 |
| 3 | Quán có sức sống | Đang làm | 14:10 | |
| 4 | Độ bền | Chưa | | |
| 5 | Nhạc bản B | Chưa | | |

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

## Lịch sử thay đổi

| Ngày | Nội dung |
| --- | --- |
| 2026-12-31 | Tạo tài liệu, phần 1 |
| 2026-12-31 | Phần 2 |
