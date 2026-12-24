# Tiến độ art — Phong cách v2

Trạng thái các đợt art v2 (ART_BIBLE 10.11). Nguồn: lưới `source_art/pixel/**/*.pxl`, build bằng `python3 tools/pixel_art/build_art.py`.

## S1 khung phong cách ✅ ĐÃ DUYỆT (2026-12-24)

Maren, Thợ Mỏ Rỗng, Dơi Tro, Bọ Giáp Than, ánh sáng A1, tăng liều hiệu ứng. Báo cáo `2026-12-24_phong-cach-v2.md`.

## S2 ✅ DUYỆT CÓ ĐIỀU KIỆN (2026-12-24, sửa ở S3)

| Phần | Nội dung | Script vẽ |
|---|---|---|
| Sửa sau S1 | Thợ Mỏ thẳng/lưng bất đối xứng + đi 8 khung lắc người; Maren nhún/vung tay/khăn trễ, thở; Mỏ "Thường" +15 % 🧪; Bọ Giáp hướng ngang riêng; TECH-011 | `draw_hollow_miner_v2.py`, `draw_maren_v2.py`, `draw_bat_beetle_v2.py`, `scene_light.gd` |
| Nhân vật demo | Lữ Khách, Thợ Mỏ Già, Người Đưa Thư (idle 4 khung) | `draw_npcs_v2.py` |
| Quái demo | Kẻ Ném Đá Rỗng, Đốm Tro (48), Đốc Công Xích, Kẻ Phá Đá Rỗng (64) | `draw_demo_enemies_v2.py` |
| A3 quán | `tls_tavern` + lò sưởi, bếp, lò rèn, bàn sổ trọ, bảng bản đồ, bàn, 2 giá vũ khí, cửa hầm | `draw_tavern_tiles.py`, `draw_tavern_props_v2.py` |
| A4 Mỏ tầng 2 | `tls_mine_f2` (chỉ v2), thùng thuốc nổ | `draw_mine_tiles_f2.py`, `draw_tavern_props_v2.py` |
| A7 icon | 12 icon món ăn / nguyên liệu / túi thư còn tạm | `draw_icons_s2.py` |
| A8 hiệu ứng | Lửa lò sưởi 6 khung, đá ném, thang mỏ | `draw_fx_s2.py` |

## S3 ✅ ĐÃ DUYỆT (2026-12-24)

| Phần | Nội dung | Script / file |
|---|---|---|
| Lỗi Đốc Công đỏ ở v2 | Nguyên nhân: nhấp nháy báo đòn (`WINDUP_COLOR` đỏ) nhân cả thân; v2 dùng sáng trung tính `WINDUP_COLOR_ART`. Test hồi quy | `scripts/enemies/enemy.gd`, `test_art_style.gd` |
| Quán bày biện | Quầy bar + kệ chai, 3 thảm, thùng, bao tải, hòm, kệ chén bát, 4 ghế, 2 cửa sổ ánh lạnh, đèn tường, nến trên bàn, tranh, gạc hươu, dây thảo mộc/tỏi; sàn ván ít vệt, tương phản thấp | `draw_tavern_decor.py`, `scenes/tavern/tavern_decor.gd`, `draw_tavern_tiles.py` |
| Mini-boss | Đốc Công Xích cao hết khung 64, đứng thẳng, mũ vành, xích gỉ chéo người có mắt xích sáng lạnh; Kẻ Phá Đá Rỗng vai u, đầu quấn khăn, thuốc nổ chéo ngực, 2 thùng hông ngòi cháy lập lòe | `draw_minibosses_v2.py` |
| Đốm Tro | Mặt đau khổ (hốc mắt trũng, miệng há), lửa lạnh rách mép, mẩu lửa bứt bay | `draw_demo_enemies_v2.py` |
| Mỏ tầng 2 | Đường ray goòng mỗi phòng, vũng nước phản sáng, hơi lạnh phả từ chân tường (tối đa 4 vòi gần camera), than lấp lánh ở vỉa và tường; vệt than trong tile sáng hơn | `scenes/dungeon/mine/mine_floor_dressing.gd`, `draw_mine_tiles_f2.py` |

## Chưa vẽ (ngoài demo hoặc để sau)

- Bản đầy đủ: Thợ Săn Tro, 3 nhân viên (đang vẽ bằng code), quái và đồ vật Rừng Tro, tileset rừng, Quản Đốc Rỗng (boss 96), Lão Gạc Tro, 3 mini-boss rừng, lò than boss.
- Mỏ tầng 3 dùng tileset tầng 1.
- Quán chưa có đêm thật (ảnh "quán tối" trong báo cáo S2 là dàn dựng).

## Để sau (chủ dự án ghi khi duyệt S3, 2026-12-24)

- Kẻ Phá Đá Rỗng còn thô như khối hộp, hướng ngang chưa rõ tay.
- Quán giữa phòng còn trống: thử đồ treo trần, bóng dầm trên sàn.
- Thử camera 1,25× trong hầm, sau khi chơi thử.

## Lịch sử thay đổi

| Ngày | Nội dung |
|---|---|
| 2026-12-24 | Tạo file: S1 duyệt, S2 làm xong |
| 2026-12-24 | S3: lỗi nhuộm đỏ, quán bày biện, mini-boss, Đốm Tro, Mỏ tầng 2 |
| 2026-12-24 | S3 duyệt; thêm danh sách để sau |
