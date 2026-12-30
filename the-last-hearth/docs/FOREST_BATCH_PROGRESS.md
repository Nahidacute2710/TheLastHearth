# NAMES IN THE ASH — Tiến độ LÔ RỪNG TRO (R0–R5)

> File này để làm tiếp nếu phiên bị ngắt. Cập nhật sau mỗi phần. Yêu cầu gốc: chủ dự án, 2026-12-11 13:15 (`DECISION_LOG.md`, mục "Lô Rừng Tro").
> Quy trình: skill `.claude/skills/checkpoint/SKILL.md`. Mỗi phần một nhánh `forest/r<n>-...`, mỗi mốc 1 commit kèm test, merge fast-forward vào main + push, chạy bot nhanh trước mỗi merge, không chờ giữa các phần. Claude tự chốt cảm giác chơi (🧪, DECISION_LOG); chỉ dừng với điều kiện 1–4.
> **Không sửa** thông số combat, kinh tế hay nội dung của Mỏ và demo hiện tại. Mốc "Hết bản demo" giữ nguyên. **Art hoãn:** không PixelLab; placeholder khác nhau bằng hình và màu (`tools/gen_forest_placeholders.py`); mọi asset mới có spec ở `ASSET_GUIDELINES.md` mục 8.9.

## Trạng thái

| Phần | Nhánh | Trạng thái |
|---|---|---|
| R0 — Bảng bản đồ | `forest/r0-map-board` | ✅ Xong |
| R1 — Rừng Tro: phòng, Sương Tro, Đèn Lồng | `forest/r1-forest` | ✅ Xong |
| R2 — Sói Tro, Gốc Rễ Rỗng, Đốm Tro | `forest/r2-enemies` | ✅ Xong |
| R3 — Gỗ Tro, Quả Mọng Đêm, Nhựa Cây, Rìu Tiều Phu, món mới | `forest/r3-resources` | ✅ Xong |
| R4 — Boss Lão Gạc Tro | `forest/r4-boss` | ✅ Xong |
| R5 — Lửa cấp 6–7, phòng trọ, Thợ Săn, nhiệm vụ 2 | `forest/r5-inn` | ✅ Xong |
| Cuối lô — bot rừng, balance-check, báo cáo, đồng bộ máy | `forest/end-bot` | ✅ Xong |

## Nhật ký

### R0 — ✅ (2026-12-11)
- `AreaData` (`scripts/data/area_data.gd`), 3 khu ở `data/areas/`: Mỏ Bỏ Hoang (mở từ đầu), Rừng Tro (`locked_hint_key`, mở khi hạ Quản Đốc lần đầu), Tàn Tích (chưa có level → "Chưa mở").
- `MapBoard` (`scenes/interactions/map_board.tscn`) cạnh cửa trước của quán (480, 456); `MapPanel` (`scenes/ui/map_panel.tscn`) trong Main, mở bằng `EventBus.map_board_requested`. Nắp hầm giữ nguyên.
- `GameState.unlocked_areas` (lưu `"unlocked_areas"`, save cũ đã hạ Quản Đốc tự mở rừng, không đổi `save_version`), `unlock_area()` + `EventBus.area_unlocked` + thông báo; `pack_for_area()` lấy Than Hồng từ kho vào túi khi lên đường (dùng ở R1).
- `SceneRouter.has_level()`, `is_expedition()`, `in_expedition()`: luật chết, mang đồ, sang ngày, buff món ăn áp cho mọi khu (trước đây chỉ `DUNGEON`).
- Test: `tests/test_map_board.gd` (5).

### R1 — ✅ (2026-12-11)
- Tách phần ghép phòng của mỏ thành `RoomDungeon` (`scripts/core/room_dungeon.gd`): ghép theo seed, cửa, ô trống thành tường, phòng boss + cổng, đồ nhiệm vụ, navigation. `AbandonedMine` chỉ còn seed và chọn vỉa (hành vi mỏ không đổi, test mỏ vẫn đạt). `QuestData.area_level_id` (mặc định mỏ) để nhiệm vụ đặt đồ đúng khu.
- `AshForest` (`scenes/dungeon/ash_forest.tscn`): 8 phòng mẫu + phòng đầu (đường về) + khoảng trống boss, sinh bằng `tools/gen_forest_rooms.py` (cây là ô tường của tileset rừng, có lối hẹp và khoảng trống; script tự kiểm mọi ô đi được). Biển chỉ đường ở phòng đầu đưa về cửa trước quán (spawn `front_door`).
- Sương Tro: `AshFog` (`scenes/dungeon/ash_fog.gd` + `resources/shaders/ash_fog.gdshader`). Bán kính nhìn 88 px 🧪, viền mờ 28 px 🧪, độ đặc 0,9 🧪. Quái ngoài vùng sáng bị ẩn; quái đang lấy đà hiện lên trên sương (âm lấy đà vẫn phát). Đường ngắm, vật bay, vạch báo đòn vẽ trên sương (z ≥ 4).
- Đèn Lồng (`scenes/dungeon/lantern.tscn`): 1 Than Hồng trong túi, cả phòng sáng tới hết chuyến, luôn thấy qua sương. Phòng đầu sáng sẵn. Chọn Rừng Tro ở bảng bản đồ mang theo tối đa 3 Than Hồng.
- Phím debug: Alt+F1 mở và vào rừng, Alt+F2 vào lại rừng cùng seed, Alt+F3 tới cửa boss rừng, Alt+F5 +3 Than Hồng vào túi, Alt+F12 thắp mọi đèn. (`scenes/main/forest_debug_tools.gd`; không dùng Alt+F4 và F11.)
- Test: `tests/test_ash_forest.gd` (7: 40 seed đi được, cùng seed, bảng → rừng → về quán, chết mất túi, sương, đèn, phím debug).
- Ảnh chụp (xvfb, 1280×720): vùng sáng quanh Maren và phòng có đèn thắp hiện rõ; phần còn lại tối, đèn chưa thắp vẫn thấy. **Cần kiểm tra thủ công trong editor:** độ đặc sương và cảm giác tìm đường.

### R2 — ✅ (2026-12-11)
- 3 quái mới dùng chung `Enemy` + component (Health/Hitbox/Hurtbox), số liệu trong `EnemyData` (`data/enemies/ash_wolf.tres`, `hollow_root.tres`, `ash_wisp.tres`), đều 🧪.
- **Sói Tro** (`AshWolf`, đàn 2–3 con qua `AshWolfPack`): mỗi con giữ một vị trí quanh Maren (sau lưng, hai bên, tính theo hướng Maren đang nhìn), lấy đà 0,5 s có vạch hướng vồ + tiếng gầm rồi vồ tới. 5 máu, nhanh. Rơi Thịt Sói 50 %.
- **Gốc Rễ Rỗng** (`HollowRoot`): không bao giờ di chuyển; khi Maren trong tầm 104 px thì vẽ vòng tròn ngay chỗ Maren đứng (1 s, tiếng kẽo kẹt), rễ trồi lên trong vòng. 16 máu, giáp cứng (đánh không ngắt). Rơi 1–2 Nhựa Cây.
- **Đốm Tro** (`AshWisp`): bay chậm lại gần, phồng lên 1 s (vòng nổ + tiếng xì) rồi tự nổ bán kính 32 px, 2 sát thương. Đánh nhẹ không ngắt; chỉ giết kịp (3 máu: tụ lực hoặc đòn nặng) hoặc né ra. Tự nổ không tính là giết, không rơi đồ.
- Vạch vồ, vòng rễ, vòng nổ vẽ trên sương; quái đang lấy đà hiện lên trên sương.
- Phím debug: Alt+F6 đàn Sói Tro, Alt+F7 Gốc Rễ Rỗng, Alt+F8 Đốm Tro (cạnh Maren, ở bất kỳ khu nào).
- Test: `tests/test_forest_enemies.gd` (10: hình/âm/tên khác nhau, phòng rừng có quái mới, đàn 2–3 con khác vị trí, sói vồ, rễ né được/đứng yên, giáp cứng + rơi nhựa, đốm nổ, giết kịp thì không nổ, sương + quái bị giải phóng giữa danh sách, phím debug).
- **Cần kiểm tra thủ công trong editor:** cảm giác bị đàn sói vây, thời gian né vòng rễ, độ dễ đọc vòng nổ.

### R3 — ✅ (2026-12-11)
- **Gỗ Tro:** thân cây đổ (`scenes/dungeon/ash_trunk.tscn`, dùng lại `OreVein` với âm gỗ) 8 máu, rơi 2–3 Gỗ Tro. Sát thương chặt riêng (`WeaponData.chopping_damage`, mặc định = sát thương đào): Dao Phay 8 nhát, Cuốc Chim 4, Búa 3, Rìu 2 (tụ lực 1).
- **Quả Mọng Đêm:** bụi quả (`BerryBush`, `scenes/dungeon/berry_bush.tscn`), bấm E hái 1 lần mỗi chuyến, rơi 2–3 quả, bụi trơ cành. **Nhựa Cây** rơi từ Gốc Rễ Rỗng (R2).
- **Rìu Tiều Phu** (`data/items/woodcutter_axe.tres`): 2 sát thương, vung 0,4 s, chặt 4, đào 1 (kém ở mỏ), tụ lực 5. Chuỗi: cứ nhát thường thứ 3 liên tiếp (mỗi nhát cách nhát trước ≤ 0,8 s) +2 sát thương, đẩy lùi mạnh hơn, vệt sáng và âm riêng; tụ lực hoặc ngừng tay thì chuỗi về 0. Giá 120 vàng. Rèn 3 cấp (60/12, 120/22, 180/32 vàng/than; cấp lửa 4/5/5). Mọi số 🧪.
- **Món mới** (bếp, cần mở Rừng Tro): Bánh Quả Mọng Đêm (3 Quả Mọng + 1 Nấm → nhìn xa thêm 40 px ≈ 3 ô trong Sương Tro), Thịt Sói Nướng Nhựa (2 Thịt Sói + 1 Nhựa → vụ nổ trừ 1 sát thương, tối thiểu 1). Món thứ 3 (hồi máu khi giết quái) để làm phần thưởng hạ Lão Gạc Tro ở R4.
- Rìu và 2 món chỉ hiện ở giá vũ khí, Lò Rèn và bếp **sau khi mở Rừng Tro** (`ItemData/RecipeData.requires_area`), nên demo trước đó không đổi (giá vũ khí vẫn 3 món, bếp vẫn 5 món).
- Phím debug: Alt+F9 +5 Gỗ Tro, Quả Mọng Đêm, Thịt Sói, Nhựa Cây vào kho.
- Test: `tests/test_forest_resources.gd` (11).
- **Cần kiểm tra thủ công trong editor:** nhịp chuỗi 3 nhát của rìu (cửa sổ 0,8 s có dễ giữ không), cảm giác chặt gỗ.

### R4 — ✅ (2026-12-11)
- **Lão Gạc Tro** (`AshAntler`, `scenes/enemies/ash_antler.tscn`, `data/enemies/ash_antler.tres`): hươu khổng lồ gạc cháy, sprite placeholder 64×64. Phòng boss cố định ở cuối rừng (phòng sâu nhất, có cổng cảnh báo như mỏ), 4 gốc cây trong phòng.
- Dùng lại khung boss của Quản Đốc (`AshAntler extends HollowForeman`): vùng đấu, giáp cứng, thanh máu boss, pha 2 dưới 50 %. Quản Đốc được tách vài hàm móc (`_setup_slam_shape`, `_show_slam_telegraph`, `_enter_phase2`, `_prepare_minion`, `_record_kill`) và âm thanh/câu thông báo thành trường của `BossData` với mặc định cũ, **hành vi và số liệu Quản Đốc không đổi** (test boss cũ vẫn đạt).
- Đòn: **quét gạc** theo hình quạt 140° bán kính 56 px hướng về Maren (vùng quạt đỏ trên đất + âm lửa); **lao tới** theo đường thẳng (vạch đỏ), đâm vào cây hoặc vách thì choáng 2 s (nhận gấp đôi sát thương); **gọi 2 Sói Tro** (vòng tròn báo chỗ, mỗi con một hướng vây, không rơi đồ).
- Ánh lửa trên gạc là một nguồn sáng của Sương Tro (bán kính 84 px), nên boss luôn thấy được trong phòng tối. **Pha 2:** gầm, sương dày lên (tầm nhìn của Maren × 0,6), ánh gạc thu lại 64 px, nhanh hơn, lấy đà ngắn hơn, lao xong quét liền.
- Số liệu (🧪): 140 máu, tốc độ 36, lao 250 px/s, quét 1 sát thương (hồi 6 s), lao 2 sát thương, gọi sói mỗi 16 s (tối đa 3).
- **Hạ lần đầu:** đoạn thư mới `LETTER_ANTLER` (gợi người chủ cũ vẫn ở dưới tầng hầm giữ lửa, không nêu tên), công thức **Hầm Thịt Sói Hun Khói** (2 Thịt Sói + 2 Quả Mọng + 2 Gỗ Tro → hồi 1 máu mỗi 3 quái hạ được), 4–6 + 10 Gỗ Tro. Các lần sau: 4–6 Gỗ Tro. Lưu `antler_defeated` (save cũ không có trường này vẫn đọc được, không đổi `save_version`).
- Phím debug: Alt+F10 coi như đã hạ Lão Gạc Tro. (Alt+F3 tới cửa boss rừng có từ R1.)
- Test: `tests/test_ash_antler.gd` (12).
- **Cần kiểm tra thủ công trong editor:** độ dễ đọc vùng quạt trong sương pha 2, cảm giác né đòn lao giữa các gốc cây.

### R5 — ✅ (2026-12-11)
- **Ngọn Lửa Gốc cấp 6–7** (chỉ có sau khi mở Rừng Tro; trước đó cấp tối đa vẫn là 5): cấp 6 = 300 vàng + 30 Than Hồng + 20 Gỗ Tro; cấp 7 = 450 vàng + 40 Than Hồng + 35 Gỗ Tro (🧪). Panel lò sưởi có dòng Gỗ Tro. `HearthLevelData.wood_cost / requires_area / inn_rooms / warm_rooms`.
- **Phòng trọ** (`InnBook`, logic thuần trong `GameState.inn`): cấp 6 mở 2 phòng, cấp 7 thêm phòng thứ 3 và **phòng sưởi**. Khách được mời đúng hoặc khác món sẽ thuê phòng nếu còn trống (mỗi khách 1 phòng). Sáng hôm sau trả 12 vàng tiền phòng (phòng sưởi đốt 1 Gỗ Tro trong kho để thu thêm 8), rồi gọi **món ăn sáng** riêng: Lữ Khách = Trà Rêu Sáng, Thợ Mỏ Già = Súp Nấm, Người Đưa Thư = Bánh Rêu, Thợ Săn = Bánh Quả Mọng Đêm. Mang món lên từ **Sổ phòng trọ** (bàn mới cạnh quầy, ẩn đến cấp 6): +10 vàng, +2 thân thiết. Không mang thì sáng sau khách rời đi. Lưu trong save (`inn_rooms`), không đổi `save_version`.
- **Thợ Săn Tro** (khách mới, xuất hiện khi đã mở Rừng Tro): thích Thịt Sói Nướng Nhựa (45 vàng), 3 mốc thân thiết (3/9/18: 4 Thịt Sói, 6 Quả Mọng Đêm, 60 vàng) với hội thoại gợi người chủ cũ ("một bà khoác khăn xám… cô bước đi giống bà ấy"), không nói tên.
- **Nhiệm vụ 2 "Đường Tro"**: nối sau "Túi thư thất lạc" (`QuestData.next_quest`), chỉ mở khi đã mở Rừng Tro. Người Đưa Thư nhờ tìm hộp thiếc của người đưa thư cũ trong Rừng Tro (phòng ngẫu nhiên, không phải phòng đầu/boss). Trả: 60 vàng, +4 thân thiết, đoạn thư `LETTER_ASH_ROAD` (không ký tên).
- Phím debug: **Ctrl+F8** cho khách vào mọi phòng trống; **Ctrl+F12** đi từng bước nhiệm vụ Đường Tro (xong túi thư → nhận nhiệm vụ → hộp thiếc vào túi).
- Test: `tests/test_inn.gd` (7), `tests/test_hunter_quest.gd` (5); `test_hearth_levels` sửa mốc kẹp cấp từ 5 lên 7.
- **Cần kiểm tra thủ công trong editor:** chỗ đứng của Thợ Săn và Sổ phòng trọ trong sảnh (không che lối đi), panel phòng trọ ở 2x/1080p.

### Cuối lô — ✅ (2026-12-11)
- **Bot rừng** (`tests/bot/`): `trial=forest` bắt đầu từ trạng thái vừa hết demo (lửa 5, Búa rèn 1, 150 vàng, 20 than). Bot chọn khu ở bảng bản đồ, thắp đèn lồng của phòng đang đứng (nếu túi có than), hái bụi quả gần, chặt thân cây, đánh 3 quái rừng (bỏ qua quái đang ẩn trong sương), thử Lão Gạc sau 2 chuyến; khi kẹt ở Lão Gạc thì xen chuyến mỏ lấy than/nấm. Ở quán: mang món ăn sáng, mua Rìu, đốt Đêm Lửa Lớn khi dư vàng. `preset=forest` (3 kiểu × 6 seed, `docs/BOT_REPORT_FOREST.md`), `preset=forest_econ` (chơi tiếp tới lửa 7, `docs/BOT_REPORT_FOREST_ECON.md`).
- **Lão Gạc Tro** 140 → 160 máu, gọi sói 16 → 20 s (DECISION_LOG, số trước/sau).
- **Đêm Lửa Lớn** (lò sưởi cấp 7): 80 vàng + 6 Gỗ Tro → +1 máu tối đa cho chuyến kế. Chỗ tiêu vàng + gỗ lặp lại. `ECONOMY_BALANCING.md` mục 7c.
- **Lỗi bot tìm ra:** BUG-011 (bảng nấu ăn tràn màn hình khi có 8 món → cuộn được), BUG-012 (đồ rơi lọt vào cây → `Pickup.clear_spot`). Nút Nhóm Lửa ẩn ở cấp tối đa không còn để bật (bot bấm nút ẩn mãi).
- Test: `test_panels_fit.gd` (2), `test_bonfire.gd` (3), `test_drops_clear.gd` (2). Tổng 328.
- **Cần kiểm tra thủ công trong editor:** cuộn danh sách món bằng chuột/bàn phím, chỗ hàng Đêm Lửa Lớn trong panel lò sưởi.

