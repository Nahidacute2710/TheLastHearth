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

## A9 ✅ ĐÃ DUYỆT có điều kiện (2026-12-24; các điểm phải sửa nằm ở A10)

| Phần | Nội dung | Script / file |
|---|---|---|
| Sửa C6 | Dải lời Maren, chữ báo trên đầu mục tiêu, camera đánh boss, pha 3 Chủ Lễ bớt cháy, đoàn rước giãn hàng, TECH-013 | `thought_band`, `fight_camera.gd`, `test_screen_text.gd` |
| Đồ vật còn tạm | Khoảng 53 hình: bàn thờ Lời Thì Thầm, tờ tài liệu, thang máy, cổng, công tắc, lò than boss, đồ vật Rừng Tro (đèn lồng, cây khô, lửa trại, nhựa, bụi quả) | `draw_a9_props.py` |
| 2a Mỏ tầng 3 | `tls_mine_f3`; Bọ Mẹ Than (80, có khung lật ngửa); Quản Đốc Rỗng (96, 3 pha, quét, húc) | `draw_a9_tiles.py`, `draw_mine3_bosses.py` |
| 2b Rừng Tro | `tls_forest_f1/f2/f3`; Sói Tro, Gốc Rễ Rỗng (48); Sói Đầu Đàn, Gốc Rễ Cổ Thụ, Mẹ Đốm Tro (80); Lão Gạc Tro (96, 3 pha, lao, gầm) | `draw_a9_tiles.py`, `draw_forest_beasts.py` |
| 2c Người | Thợ Săn Tro, Brenna, Pip, Lão Odo, thùng hàng của Odo | `draw_villagers_v2.py` |

## A10 ✅ ĐÃ DUYỆT (2026-12-24)

| Phần | Nội dung | Script / file |
|---|---|---|
| Rừng Tro | Tường thành bụi rậm mép lởm chởm, trên đó là cây rời 12 dáng mỗi tầng: tầng 1 cây tro cao trơ cành, tầng 2 cây lùn rễ chân nhện có nhựa, tầng 3 bạch dương mảnh rủ sợi xanh. Sương sáng màu hơn, có bóng cây trong tối | `draw_forest_trees.py`, `draw_a9_tiles.py`, `scenes/dungeon/forest/forest_trees.gd`, `ash_fog.gd` |
| Maren luôn thấy được | Viền ấm + hình mờ xuyên qua vật che, toàn game | `scenes/characters/player_glow.gd`, `scripts/core/figure_pixels.gd` |
| Ô chuột phải | 4 icon đòn đặc biệt | `draw_icons.py`, `scenes/ui/skill_hud.gd` |
| Boss đứng yên | Quản Đốc và Lão Gạc: 8 khung thở, khói, gạc cháy, cả 3 pha; pha 2–3 không còn đứng hình khi đi | `draw_mine3_bosses.py`, `draw_forest_beasts.py`, `build_sprite_frames.py` |

## D1 ✅ LÀM XONG (2026-12-25, chờ chơi thử)

- 44 phòng Mỏ có tranh nền riêng (`tools/mine/rooms.py` → `tools/pixel_art/paint_mine_rooms.py`): 38 điểm nhấn, tường có chiều cao và mép, sàn nhiều vật liệu, đèn có hướng, lớp tiền cảnh tối. Tầng 1 ấm (gỗ, đất), tầng 2 lạnh và ngập nước, tầng 3 đỏ (than cháy, sắt).
- Quản Đốc vẽ lại thành Kẻ Rỗng; 5 thợ có tên có dáng riêng; vật bẫy (giàn chống, xe goòng, vỉa nổ, ống hơi), cửa sập, Tường Tên, icon 6 kỹ năng mới, 7 hiệu ứng kết hợp.
- Vẽ bằng code: ô kỹ năng, thanh Thế, thanh Nứt, bản đồ nhỏ, băng lạnh trên cầu thang.

## Còn vẽ bằng code (cố ý, là hiệu ứng hoặc dấu hiệu, không phải đồ vật)

- Vùng cảnh báo đòn, vòng gọi bầy, đường rễ, vệt của Lão Gạc, vòng lửa, vùng cháy, bóng đá rơi.
- Số sát thương, dấu "mới", thanh tiến độ bếp, chữ khắc cửa Ấn Hội, vết nứt hầm, sương Rừng Tro, mặt trăng ở câu đố ánh trăng.

## Còn thiếu hoặc yếu

- Quán chưa có đêm thật.
- Âm thanh mới từ các lô trước vẫn là tạm.
- Nhân viên và khách chỉ có động tác đứng/làm việc; Pip đi 4 hướng nhưng không có khung cúi đặt món.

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
| 2026-12-24 | A9: sửa hiển thị C6, đồ vật còn tạm, Mỏ tầng 3, Rừng Tro, Thợ Săn Tro và nhân viên |
| 2026-12-24 | A9 duyệt có điều kiện; A10: Rừng Tro, Maren luôn thấy được, icon chuột phải, boss đứng yên |
| 2026-12-25 | Lô D1: phòng Mỏ vẽ tranh nền, Quản Đốc Rỗng, thợ có tên. |
