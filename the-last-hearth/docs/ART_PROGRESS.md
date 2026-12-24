# Tiến độ art — Phong cách v2

Trạng thái các đợt art v2 (ART_BIBLE 10.11). Nguồn: lưới `source_art/pixel/**/*.pxl`, build bằng `python3 tools/pixel_art/build_art.py`.

## S1 khung phong cách ✅ ĐÃ DUYỆT (2026-12-24)

Maren, Thợ Mỏ Rỗng, Dơi Tro, Bọ Giáp Than, ánh sáng A1, tăng liều hiệu ứng. Báo cáo `2026-12-24_phong-cach-v2.md`.

## S2 ✅ LÀM XONG (2026-12-24, chờ duyệt)

| Phần | Nội dung | Script vẽ |
|---|---|---|
| Sửa sau S1 | Thợ Mỏ thẳng/lưng bất đối xứng + đi 8 khung lắc người; Maren nhún/vung tay/khăn trễ, thở; Mỏ "Thường" +15 % 🧪; Bọ Giáp hướng ngang riêng; TECH-011 | `draw_hollow_miner_v2.py`, `draw_maren_v2.py`, `draw_bat_beetle_v2.py`, `scene_light.gd` |
| Nhân vật demo | Lữ Khách, Thợ Mỏ Già, Người Đưa Thư (idle 4 khung) | `draw_npcs_v2.py` |
| Quái demo | Kẻ Ném Đá Rỗng, Đốm Tro (48), Đốc Công Xích, Kẻ Phá Đá Rỗng (64) | `draw_demo_enemies_v2.py` |
| A3 quán | `tls_tavern` + lò sưởi, bếp, lò rèn, bàn sổ trọ, bảng bản đồ, bàn, 2 giá vũ khí, cửa hầm | `draw_tavern_tiles.py`, `draw_tavern_props_v2.py` |
| A4 Mỏ tầng 2 | `tls_mine_f2` (chỉ v2), thùng thuốc nổ | `draw_mine_tiles_f2.py`, `draw_tavern_props_v2.py` |
| A7 icon | 12 icon món ăn / nguyên liệu / túi thư còn tạm | `draw_icons_s2.py` |
| A8 hiệu ứng | Lửa lò sưởi 6 khung, đá ném, thang mỏ | `draw_fx_s2.py` |

## Chưa vẽ (ngoài demo hoặc để sau)

- Bản đầy đủ: Thợ Săn Tro, 3 nhân viên (đang vẽ bằng code), quái và đồ vật Rừng Tro, tileset rừng, Quản Đốc Rỗng (boss 96), Lão Gạc Tro, 3 mini-boss rừng, lò than boss.
- Mỏ tầng 3 dùng tileset tầng 1.
- Quán chưa có đêm thật (ảnh "quán tối" trong báo cáo S2 là dàn dựng).

## Lịch sử thay đổi

| Ngày | Nội dung |
|---|---|
| 2026-12-24 | Tạo file: S1 duyệt, S2 làm xong |
