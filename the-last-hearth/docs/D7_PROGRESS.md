# D7 — Hình, cảm giác, độ bền: tiến độ

Yêu cầu của chủ dự án 2026-12-31 12:01. Làm đúng thứ tự 1 tới 5, xong phần nào merge phần đó. Nội dung khóa, không đổi sát thương, máu, giá cả.

| Phần | Nội dung | Trạng thái | Bắt đầu | Kết thúc |
| --- | --- | --- | --- | --- |
| 1 | BUG-037 + test quét mọi phòng; khách ngồi lại rồi ra cửa; trailer | ✅ | 12:01 | 12:50 |
| 2 | Hoạt ảnh nhân vật | Đang làm | 12:50 | |
| 3 | Quán có sức sống | Chưa | | |
| 4 | Độ bền | Chưa | | |
| 5 | Nhạc bản B | Chưa | | |

## Phần 1

- `RoomDungeon`: lưới đường đi 9 px, thêm `_furniture_outlines()`; `Enemy._way_around()`, `_back_off()`, `step_in()`; `DoorShutter.let_in()`, `RoomLock._let_in()`.
- `HallRoads` (lưới đường trong quán, dùng chung), `GuestFigure` (người khách sau bữa ăn), `WorldText.hand_over()`.
- Test mới: `test_no_stuck_enemies` (mọi phòng của 14 tầng, hai cỡ quái, mọi hốc hẹp), `test_guest_leaves`.
- 957 + 24 test đạt, bot nhanh 3 ván 0 lỗi, phòng thử nghiệm đạt.

## Lịch sử thay đổi

| Ngày | Nội dung |
| --- | --- |
| 2026-12-31 | Tạo tài liệu, phần 1 |
