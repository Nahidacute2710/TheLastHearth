# Pixel art nguồn (Lô Art Thử Nghiệm, 2026-12-23)

Mỗi file `.pxl` là **nguồn sửa được từng pixel** của một asset (mã ASSET ở `@asset`, theo `ASSET_GUIDELINES.md` mục 8). Ảnh PNG trong `the-last-hearth/assets/` được sinh từ đây, đừng sửa PNG trực tiếp.

- Ký tự lưới: `.` trong suốt, `,` bóng chân (#19, 50 % alpha), `0`–`9` rồi `A`–`Z` = màu #1–#36 (#33–#36 là 4 màu lạnh của Phong cách v2) của bảng màu ART_BIBLE 10.2 (`0` = #1 lõi lửa, `I` = #19 đen tro). Bảng đầy đủ: `tools/pixel_art/palette.py`; bảng màu GIMP/Aseprite: `the-last-hearth/assets/palette/the_last_hearth.gpl`.
- Sửa xong: `python3 tools/pixel_art/build_art.py [tên]` (từ gốc repo) để xuất lại PNG (và SpriteFrames cho nhân vật), rồi mở Godot để import.
- `tools/pixel_art/draw_*.py` chỉ dùng để **dựng lần đầu**; chạy lại với `--force` sẽ GHI ĐÈ chỉnh tay.
- Xem trước: `python3 tools/pixel_art/contact_sheet.py out.png <tên> --scale 4`.

## Phong cách v2 (2026-12-24)

Nhân vật/quái v2 vẽ trên khung 48×48 (`*_v2.pxl`), dựng lần đầu bằng `tools/pixel_art/draw_maren_v2.py`, `draw_hollow_miner_v2.py`, `draw_bat_beetle_v2.py`: các bộ phận vẽ tay ghép theo tư thế then chốt, rồi viền chọn lọc + rim light (`figure_v2.py`). Sửa tay trực tiếp trên `.pxl` sau đó.

## Hoạt ảnh (Lô D7, 2026-12-31)

- Trong một file quái, các ô `windup_<cử chỉ>`, `attack_<cử chỉ>`, `recover`, `reel`, `cracked`, `relit`, `breathe`, `stride` do `tools/pixel_art/draw_acting.py [id]` sinh ra và **bị ghi đè khi chạy lại**; các ô khác giữ nguyên. Dòng `@moves chiêu=cử chỉ …` cho game biết chiêu nào dùng dáng nào.
- `chr_innkeeper_v2.pxl` do `draw_maren_rig.py` sinh ra (dòng `@hold:` = chỗ của bàn tay); người trong quán do `draw_folk.py` sinh ra. Muốn sửa lâu dài thì sửa trong script.
