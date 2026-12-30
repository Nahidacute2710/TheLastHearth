# NAMES IN THE ASH — Chuyển đổi code sang thiết kế mới (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). "Được phép phá save cũ: tăng `save_version`, save cũ báo phiên bản cũ, chơi mới" là **✅ ĐÃ CHỐT**.
> Mục đích: liệt kê code hiện có (main `18d7b50`) sẽ **bỏ**, **sửa**, **giữ**, để C1–C5 không phải đoán.

## 1. Bỏ

| Thứ bỏ | File | Thay bằng | Mốc |
|---|---|---|---|
| Ghép phòng mỏ ngẫu nhiên theo seed | `scripts/core/mine_layout.gd`, phần chọn mẫu của `room_dungeon.gd`, `tools/gen_mine_rooms.py`, `scenes/dungeon/rooms/mine_room_*.tscn` (10 mẫu) | phòng vẽ tay theo tầng (`scenes/dungeon/mine/floor_N/room_N_XX.tscn`) + `FloorData`/`RoomData` | C2 |
| Ghép phòng rừng ngẫu nhiên | `tools/gen_forest_rooms.py`, `scenes/dungeon/forest_rooms/*.tscn` (8 mẫu) | phòng rừng vẽ tay | C5 |
| Mua vũ khí ở giá | `weapon_panel.gd` (nút mua, giá), `WeaponData.price` | bản vẽ + rèn ở `forge_panel` | C4 |
| Tụ lực dùng chung mọi vũ khí | `player_attack.gd` (nhánh charge), `charge_indicator.gd` cho vũ khí khác Búa, `WeaponData.charged_*` của Cuốc/Dao/Rìu | Búa giữ tụ 3 cấp; vũ khí khác có combo + `special` | C1 |
| Nâng cấp vũ khí kiểu chỉ số chung | `WeaponUpgrade` dạng +sát thương/+tốc độ | nâng cấp theo tính cách vũ khí (WEAPONS.md mục 5) | C4 |
| "Tàn Tích (chưa mở)" trên bảng bản đồ | `map_panel.gd` | ẩn hẳn | C4 |
| Túi thư ở phòng ngẫu nhiên | `QuestBook` / chỗ đặt túi thư | phòng cố định 1-8 | C2 |
| Phím debug theo seed | Ctrl+F2 (vào lại mỏ cùng seed), Alt+F2 (rừng cùng seed); F2/Alt+F1 đổi nghĩa thành "vào tầng 1" | Ctrl+F2 → **chọn tầng/phòng** (mục 5) | C2 |
| Phím debug theo vũ khí mua | Shift+F5 "sở hữu mọi vũ khí" | đổi thành "có mọi bản vẽ + đã rèn" | C4 |

> Không xóa file nào trong C0. Mỗi file bị bỏ sẽ xóa ở mốc tương ứng, ghi trong DECISION_LOG, sau khi test thay thế đã có (CLAUDE.md mục 10: xóa file phải hỏi; danh sách này là để chủ dự án duyệt một lần).

## 2. Sửa

| Phần | File | Sửa gì | Mốc |
|---|---|---|---|
| Input | `project.godot` (input map), `GameSettings` (đổi phím) | thêm `special` (chuột phải), `skill_move` (Shift), `skill_combat` (Q), `skill_spell` (F). **Cần duyệt vì sửa `project.godot`** | C1 |
| Người chơi | `player.gd`, `player_attack.gd` | combo theo bước (startup/active/recovery), `special`, né hủy hồi chiêu, Hơi Ấm. `player_attack.gd` tách thành `WeaponMoveset` theo vũ khí (mỗi vũ khí một script nhỏ) | C1 |
| Dữ liệu vũ khí | `WeaponData` | thêm `combo: Array[AttackStep]`, `special_id`, `special_cooldown`, `blueprint_id`; bỏ `price` | C1, C4 |
| Quái có giáp | `EnemyData.super_armor`, `coal_beetle.gd`, `hollow_root` | thêm "mất giáp tạm thời" + "choáng" dùng chung (`StatusComponent` hoặc mở rộng `HealthComponent`) | C1 |
| Boss | `hollow_foreman.gd` (407 dòng), `ash_antler.gd`, `BossData` | tách: `BossLoop` (chu kỳ, cửa sổ, kết quả), `BossPhase` (bộ đòn), đòn giả; Quản Đốc thêm pha 3. File boss hiện đã dài, tách là bắt buộc | C3, C5 |
| Cửa boss | `boss_gate.gd` | khóa bằng chìa (cờ), không chỉ theo phòng | C2 |
| Dungeon | `room_dungeon.gd`, `abandoned_mine.gd`, `ash_forest.gd` | giữ chuyển phòng, camera, sương; đổi nguồn phòng từ mẫu ngẫu nhiên sang `FloorData`; thêm thang máy, cửa một chiều, mọc lại theo ngày, biến thể | C2 |
| Trạng thái game | `game_state.gd` (**906 dòng**, quá ngưỡng 300) | tách phần mới thành đối tượng thuần: `WorldFlags` (rương, câu đố, lối tắt, đồ cốt truyện), `SkillBook` (kỹ năng đã mở, đang lắp), `RecipeBook`, `BlueprintBook`. GameState chỉ giữ và gọi save | C1–C4 |
| Bếp, Lò Rèn, Giá vũ khí, Bản đồ | `cook_panel.gd`, `forge_panel.gd`, `weapon_panel.gd`, `map_panel.gd` | chỉ hiện thứ đã biết (UNLOCKS.md mục 1); chấm "có mới" | C4 |
| HUD | `hud.gd` | thanh Hơi Ấm, 3 ô kỹ năng với hồi chiêu, hồi chiêu `special` | C1 |
| Gợi ý lần đầu | `hint_banner.gd` | bỏ gợi ý "tụ lực" chung, thêm gợi ý "đặc biệt", "kỹ năng", "bàn thờ", "rương khóa" | C1, C4 |
| Lửa cấp | `hearth_levels.tres` | thêm mở khóa (Lò Rèn ở cấp 2, Tàn Lửa ở cấp 2/5/6); cân lại chi phí theo nhịp mới | C4 |
| Thân thiết | `affinity` mốc của Thợ Mỏ Già, Thợ Săn | quà đổi thành Tàn Lửa / công thức (UNLOCKS.md 3.1) | C4 |
| Hết demo | điều kiện hiện tại "hạ Quản Đốc + lửa ≥ 4" | đổi: hạ Thợ Nổ Mìn rồi mở cầu thang xuống tầng 3 (mục 6) | C3 |

## 3. Giữ nguyên (dùng lại)

- Component: `HealthComponent`, `HitboxComponent`, `HurtboxComponent`, `Interactable`, `Interactor`, `SpriteAnimator`.
- Quái thường và AI (tầm nhìn, tìm đường, tách nhóm): Thợ Mỏ, Dơi, Kẻ Ném Đá, Bọ Giáp, Sói, Gốc Rễ, Đốm Tro. Chỉ thêm phản ứng với mất giáp/choáng/đánh sau lưng.
- Kinh tế quán: khách, món, buff món mỗi chuyến, phòng trọ, Đêm Lửa Lớn, vàng, ngày.
- Hội thoại, thân thiết, nhiệm vụ, thư, cảnh mở đầu, `HintBanner`, màn hết demo, giờ chơi.
- Sương Tro, Đèn Lồng, Gỗ Tro, cây đổ, bụi Quả Mọng.
- Cài đặt, âm thanh, theme, localization, save JSON (ghi file tạm rồi thay).
- Bot: khung `bot_runner`, `bot_input`, `bot_monitor`, `bot_report`, `bot_logger` (input giả lập, bộ bắt lỗi, số liệu).

## 4. Save

- `SaveManager.SAVE_VERSION`: **1 → 2** ở mốc đầu tiên đổi dữ liệu save (dự kiến C1, khi thêm Hơi Ấm/kỹ năng; hoặc C2 khi thêm `world_flags`). Chỉ tăng **một lần** cho cả đợt cải tổ: giữ `2` trong suốt C1–C5 và chấp nhận save dev giữa các mốc có thể thiếu khóa (đọc khóa thiếu thành mặc định, như hiện nay).
- Save có `save_version` khác 2:
  - Menu chính: nút **Tiếp tục** đổi thành dòng mờ "Save của phiên bản cũ, hãy chơi mới" (khóa dịch `MENU_SAVE_OUTDATED`), **không** load.
  - **Chơi mới** ghi đè như bình thường. File cũ được đổi tên thành `save_v1_backup.json` trước khi ghi (đã có cơ chế đổi tên file không đọc được; dùng lại).
  - Không viết migration (được phép phá save, quyết định 2026-12-11).
- Dữ liệu mới trong save: `world_flags` (Dictionary id → bool/int), `skills_unlocked`, `skills_equipped` (3 slot), `recipes_known`, `blueprints_known`, `weapons_forged` (thay `owned_weapons`), `lift_stations`, `story_items`, `last_respawn_day`. Lời Thì Thầm và Hơi Ấm **không** lưu (chỉ sống trong chuyến).
- Test save: round-trip mọi khóa mới; save v1 → menu hiện dòng "phiên bản cũ" + HUD/UI đúng (quy tắc BUG-001).

## 5. Test và bot

### 5.1 Test

- Hiện có **328 test** trong 62 file. Dự kiến:
  - **Bỏ/viết lại** (khoảng 40–60 test): test bố cục mỏ/rừng ngẫu nhiên (`mine_layout`, duyệt mọi bố cục), test mua vũ khí, test tụ lực của Cuốc/Dao/Rìu, test phím debug theo seed, test nâng cấp chỉ số chung, test Quản Đốc 2 pha.
  - **Giữ** phần còn lại (kinh tế, hội thoại, save cơ bản, quái thường, UI).
  - **Thêm** cho mỗi mốc: moveset từng vũ khí (bước combo, cửa sổ nối, đánh sau lưng, dao bay về), Hơi Ấm (tăng/giảm), kỹ năng (tốn, hồi chiêu, chướng ngại), vòng lặp boss (thành/bại cho đúng hiệu ứng tạm thời và hết hạn đúng lúc), đồ thị phòng mỗi tầng + mọi biến thể (đi tới boss được), rương/câu đố giữ trạng thái qua save, mọc lại theo ngày, ẩn hẳn trong bếp/lò rèn/giá.
- Mọi test đổi trạng thái kiểm tra cả HUD/UI (BUG-001).

### 5.2 Bot

- Bot hiện chơi theo bố cục ngẫu nhiên (đi tìm cửa, đánh, khai thác). Bản đồ cố định **dễ hơn cho bot**: thêm "lộ trình" theo `FloorData` (đồ thị phòng) thay cho dò cửa.
- Bot phải học: dùng `special` theo vũ khí (Bổ Giáp vào quái giáp, Dao ném vào Kẻ Ném Đá…), dùng kỹ năng khi đủ Hơi Ấm, giải câu đố (bot đọc lời giải từ dữ liệu câu đố, không đoán), mở rương, chọn Lời Thì Thầm, xử lý vòng lặp boss (đập lò, hạ thợ mang than, dụ boss dưới đá rơi).
- `bot_player.gd` đã **1062 dòng**; tách theo việc: `bot_combat.gd`, `bot_navigation.gd`, `bot_tavern.gd`, `bot_puzzle.gd`, `bot_boss.gd`.
- Preset mới: `quick` (3 ván, tới hết tầng 1), `demo` (tới hết demo, 3 kiểu × 4 seed), `forest` (sau C5). Mục tiêu đo: số phút mỗi tầng, tỉ lệ thành công vòng lặp boss mỗi pha, chết mỗi chuyến, ngày mở mỗi thứ so với UNLOCKS.md.
- Trong C1–C4, bot quick có thể **tạm không đi hết vòng chơi** (chưa có bản đồ mới). Đề xuất: ở mỗi mốc, bot quick chạy phần đã có (C1: phòng thử vũ khí + tầng 1 tạm; C2 trở đi: tầng thật). Ghi rõ trong báo cáo mốc.

## 6. Hết bản demo sau cải tổ

- **✅ ĐÃ CHỐT (2026-12-11):** demo kết thúc sau khi **hạ Thợ Nổ Mìn Rỗng** (mini-boss tầng 2), lấy **Bản vẽ Búa + Chìa Sắt**. Khi Maren mở cầu thang 2-13 xuống tầng 3: tiếng Quản Đốc gào **"ĐÀO TIẾP!"** vọng lên (chữ + âm placeholder), rồi màn **Hết bản demo**.
- Mục tiêu thời lượng: **45–70 phút**.
- **Tầng 3 và Quản Đốc chỉ có ở bản đầy đủ.** Bản demo chặn cầu thang 2-13 sau màn hết demo; bản debug vẫn vào được để test (cờ build `demo_build`, phím debug).
- Rừng Tro không có trong demo. Điều kiện cũ "hạ Quản Đốc + lửa ≥ 4" bỏ.
- **Đã làm ở C4.0 (2026-12-12):** cầu thang xuống ở 2-13 (`MineStairs.ends_demo()`), có Chìa Sắt (cờ thế giới `key_iron`, rơi từ mini-boss tầng 2) và chưa đạt mục tiêu → tiếng gầm `boss_roar` + chữ "ĐÀO TIẾP!" nhấp nháy 2,5 s → cờ `demo_goal_reached` → màn Hết bản demo mở ngay trong mỏ (chỉ lưu khi ở quán). Bản demo = bản xuất có tính năng `demo` (`GameState.is_demo_build()`): cầu thang 2-13 chỉ hiện thông báo, không xuống. Bản debug/đầy đủ: sau màn hết demo đi tiếp xuống tầng 3. Ctrl+F1 = đạt mục tiêu demo ngay.

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-12 | 0.2 | C4.0: hết demo ở cầu thang 2-13 đã làm |
| 2026-12-11 | 0.1 | C0: danh sách bỏ/sửa/giữ, save v2, ảnh hưởng test và bot, điểm hết demo |
