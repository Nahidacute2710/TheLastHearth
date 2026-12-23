# Pixel art nguồn (Lô Art Thử Nghiệm, 2026-12-23)

Mỗi file `.pxl` là **nguồn sửa được từng pixel** của một asset (mã ASSET ở `@asset`, theo `ASSET_GUIDELINES.md` mục 8). Ảnh PNG trong `the-last-hearth/assets/` được sinh từ đây, đừng sửa PNG trực tiếp.

- Ký tự lưới: `.` trong suốt, `,` bóng chân (#19, 50 % alpha), `0`–`9` rồi `A`–`V` = màu #1–#32 của bảng màu ART_BIBLE 10.2 (`0` = #1 lõi lửa, `I` = #19 đen tro). Bảng đầy đủ: `tools/pixel_art/palette.py`; bảng màu GIMP/Aseprite: `the-last-hearth/assets/palette/the_last_hearth.gpl`.
- Sửa xong: `python3 tools/pixel_art/build_art.py [tên]` (từ gốc repo) để xuất lại PNG (và SpriteFrames cho nhân vật), rồi mở Godot để import.
- `tools/pixel_art/draw_*.py` chỉ dùng để **dựng lần đầu**; chạy lại với `--force` sẽ GHI ĐÈ chỉnh tay.
- Xem trước: `python3 tools/pixel_art/contact_sheet.py out.png <tên> --scale 4`.
