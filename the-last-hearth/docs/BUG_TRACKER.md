# NAMES IN THE ASH — Bug Tracker

> Theo dõi lỗi và vấn đề kỹ thuật. Khi dự án lớn hơn, nên chuyển sang GitHub Issues và giữ file này làm bản tóm tắt.

---

## Quy ước

**ID:** `BUG-<số 3 chữ số>` cho lỗi, `TECH-<số>` cho nợ kỹ thuật/vấn đề cấu hình.

**Mức độ (Severity):**

| Mức | Định nghĩa |
|---|---|
| Critical | Crash, mất save, không thể tiếp tục chơi |
| High | Tính năng chính hỏng, có cách tránh nhưng khó |
| Medium | Lỗi rõ ràng nhưng không cản trở tiến trình |
| Low | Lỗi hiển thị, chính tả, chi tiết nhỏ |

**Trạng thái:** `Open` → `In Progress` → `Fixed` (chờ kiểm tra) → `Verified` (đã kiểm tra lại) · hoặc `Won't Fix` / `Duplicate`.

**Quy tắc:**
- Mỗi lỗi phải có bước tái hiện. Không tái hiện được thì ghi rõ "không tái hiện được" và tần suất xảy ra.
- Chỉ chuyển sang `Verified` sau khi đã thực sự chạy lại và xác nhận.
- Ghi commit hash đã sửa lỗi.

---

## Đang mở

| ID | Tiêu đề | Mức | Trạng thái | Phát hiện | Ghi chú |
|---|---|---|---|---|---|
| BUG-001 | Chơi mới sau khi về menu chính: HUD vẫn hiện vàng và ngày của ván cũ | High | Verified | 2026-11-28 | Tái hiện: chơi tới vàng > 0, ngày > 1 → Esc → Về menu chính → Chơi mới → xác nhận. **Nguyên nhân:** file save và `GameState` trong bộ nhớ đều đúng (ngày 1, 0 vàng); `reset_session()` gán lại biến nhưng không phát `day_changed`/`gold_changed`/`weapon_equipped`, nên `DayGoldDisplay` (sống suốt game trong `Main`) giữ số cũ. **Sửa:** một hàm duy nhất `GameState.start_new_game()` xóa toàn bộ phiên và phát lại mọi signal; `from_dict()` dùng chung phần xóa + phát. Kèm sửa: về menu từ quán khi đang nấu thì lưu sau khi bếp nấu xong (trước đây save thiếu món, mất nguyên liệu). Test `test_new_game_reset.gd`. Commit `6eca180`. Chủ dự án chơi thử lại đạt 2026-11-28. |
| BUG-002 | Đánh Quản Đốc Rỗng: sau khi một Thợ Mỏ do boss gọi bị giết, mỗi khung hình báo lỗi và debugger dừng ở `hollow_foreman.gd:89` | High | Fixed (chờ chơi thử) | 2026-12-04 | Tái hiện: ngày 1, vào phòng boss, đợi boss gọi Thợ Mỏ, giết một con và đợi nó mờ hết. **Nguyên nhân (đã xác minh bằng test):** `_minions: Array[Node2D]` giữ tham chiếu tới Thợ Mỏ đã bị free (free sau hiệu ứng mờ khi chết). `get_alive_minions()` lọc bằng `filter(func(m: Node2D) ...)`: lambda có tham số khai kiểu không nhận được object đã free ("Cannot convert argument 1 from Object to Object"), nên `filter` thất bại và trả về `Array` không kiểu; gán vào `Array[Node2D]` báo lỗi tiếp. Lỗi lặp lại mỗi khung hình boss ở trạng thái đuổi. **Vì sao test cũ không bắt được:** `test_summon_brings_two_miners_without_loot` chỉ đếm minion còn sống ngay sau khi gọi; không test nào để minion bị free giữa trận rồi cho boss chạy tiếp. Nếu boss gọi `get_alive_minions()` trong lúc minion đang mờ (đã chết nhưng chưa free) thì nó bị lọc ra trước khi free, nên lỗi chỉ hiện khi boss đang bận đòn khác đúng lúc minion bị free. **Sửa:** minion tự gỡ khỏi danh sách qua `tree_exiting` (nối một lần khi gọi); `get_alive_minions()` dùng vòng lặp không khai kiểu, kiểm tra `is_instance_valid` trước, tạo mảng có kiểu bằng `append`; vòng giết minion khi boss chết cũng không khai kiểu. Test `test_boss_minions.gd` (6 test, 4 fail trước khi sửa) + test free-giữa-chừng cho `Interactor` và `HitboxComponent` (vốn đã an toàn). Rà toàn bộ codebase: không còn `filter`/`map` với lambda khai kiểu trên mảng node nào khác. Quy tắc mới trong skill checkpoint. |
| BUG-003 | Thanh máu boss tắt rồi hiện lại khi người chơi đứng sát tường phòng boss | Medium | Fixed (bot kiểm lại) | 2026-12-06 | **Bot tìm thấy** (B2: 19/28 ván). Tái hiện: trong phòng boss, đi sát tường trong (vd. khi né). **Nguyên nhân:** vùng giao chiến của boss (`arena`) là phòng thu vào 24 px, nhưng tường viền chỉ dày 16 px, nên dải sàn 8 px sát tường bị coi là "ngoài phòng": boss mất dấu sau 0,4 s, thanh máu ẩn, rồi hiện lại khi người chơi bước ra. **Sửa:** `ARENA_MARGIN` 24 → 16 (mọi ô sàn của phòng đều tính; ô cửa vẫn ở ngoài). Test `test_b3_fixes.gd::test_boss_keeps_a_player_who_hugs_the_room_wall` (fail trước khi sửa). |
| BUG-004 | Trận boss không bao giờ kết thúc: boss kẹt sát tường, lao lần nào cũng bị choáng ngay | High | Fixed (bot kiểm lại) | 2026-12-06 | **Bot tìm thấy** (normal seed 5: trận boss kéo dài hơn 30 phút, boss đứng một chỗ, chu kỳ lấy đà → choáng). Tái hiện: boss bị đẩy sát tường (thường sau khi gọi Thợ Mỏ ra sát nó), người chơi ở xa phía đối diện. **Nguyên nhân:** cú lao dừng và gây choáng khi có BẤT KỲ va chạm nào với tường, kể cả bức tường boss đang tựa lưng vào (Godot báo va chạm khi thân trượt ra khỏi tường). **Sửa:** chỉ tính va chạm khi tường ở phía trước hướng lao (pháp tuyến ngược hướng lao, tích vô hướng < −0,5). Test `test_charge_away_from_a_touching_wall_does_not_stun` (fail trước khi sửa: boss choáng, đi 0,1 px). |
| BUG-005 | Thợ Mỏ do boss gọi ra xuất hiện trong tường hoặc ngoài bản đồ | Medium | Fixed (bot kiểm lại) | 2026-12-06 | **Bot tìm thấy** (B2: 8 lần trong tường, 2 lần ngoài bản đồ, đều là `hollow_miner` hoặc boss ở phòng boss). Tái hiện: boss ở góc phòng, gọi Thợ Mỏ. **Nguyên nhân:** chỗ gọi bị chắn thì dùng chỗ dự phòng "14 px phía nam boss" mà không kiểm tra; sát tường nam thì chỗ đó nằm trong tường; Thợ Mỏ trong tường còn đẩy boss vào tường (góp phần gây BUG-004). **Sửa:** `_free_summon_spot()` thử 8 hướng × 2 khoảng cách quanh boss, chỉ nhận chỗ boss nhìn thẳng tới được và không trùng chỗ khác; không có chỗ thì gọi ít Thợ Mỏ hơn. Test `test_summoned_miners_never_start_inside_a_wall` (fail trước khi sửa). |
| BUG-006 | Chết nằm đè lên đồ rơi thì vẫn nhặt được, đồ đó không bị mất theo luật chết | Low | Fixed (bot kiểm lại) | 2026-12-06 | **Bot tìm thấy** (B2: 2 ván kiểu kém, kiểm tra "đồ tự sinh khi về quán"). Tái hiện: chết cùng lúc với con quái vừa rơi đồ, hoặc ngã đè lên đồ. **Nguyên nhân:** luật chết xóa túi ngay khi chết, nhưng `Pickup` vẫn cho người chơi đã chết nhặt trong lúc chờ về quán. **Sửa:** `Pickup` bỏ qua người chơi đã chết. Test `test_dead_player_does_not_pick_up` (fail trước khi sửa). |
| BUG-007 | Giao món xong mà game bị tắt ngang thì mất điểm thân thiết và quà mốc vừa nhận | Low | Fixed (bot kiểm lại) | 2026-12-06 | **Bot tìm thấy** (B2, kiểm tra file save ngay sau mỗi lần tự lưu: save thiếu `affinity/old_miner`). **Nguyên nhân:** `_serve` tự lưu (qua `mark_customer_served`) TRƯỚC khi cộng điểm thân thiết và trao quà; lần lưu sau mới có. Đóng cửa sổ bình thường vẫn lưu nên chỉ mất khi crash hoặc tắt ngang. **Sửa:** `GameState.add_affinity()` tự lưu sau khi cộng. Test `test_serving_saves_the_bond_points` (fail trước khi sửa). |
| BUG-008 | Đứng ở cửa phòng boss đánh Quản Đốc mãi mà nó không đánh lại | High | Fixed (bot kiểm lại) | 2026-12-06 | **Bot tìm thấy** (sau khi sửa BUG-003: 20 ván báo "người chơi đứng yên > 20 s", log cho thấy người chơi ở ô cửa, boss ngay trong phòng, máu boss giảm đều, thanh máu tắt/hiện mỗi nhát). **Nguyên nhân:** boss chỉ "thấy" người chơi khi người chơi ở trong phòng; người chơi đứng ở ô cửa (ngoài phòng) thì boss đi tới chỗ thấy lần cuối (chính cửa) rồi đứng đó, bị đánh mà không ra đòn. **Sửa:** boss cũng thấy người chơi trong tầm đập đất (56 px), nên đứng ở cửa đánh thì bị đập lại; lùi xa hơn thì boss thôi. Test `test_boss_strikes_back_at_a_player_in_the_doorway` (fail trước khi sửa). |
| BUG-009 | Bộ theo dõi của bot báo quái "nằm trong tường" khi quái chỉ đứng sát mép trên của tường (chỉ ở bot, không phải lỗi game) | Low | Fixed | 2026-12-09 | **Bot báo** 7 lần / 28 ván (Thợ Mỏ, Dơi Tro, Bọ Giáp Than), tọa độ chân đều đúng mép ô (y ≈ 496,0; 752,0; −80,0...). **Nguyên nhân:** bộ theo dõi tìm hình va chạm tên `CollisionShape2D`, nhưng của quái tên `BodyShape`, nên dùng chân thay cho thân; quái đứng sát tường phía dưới có chân nằm đúng trên hàng ô tường. Vật lý đúng, quái không xuyên tường. **Sửa:** lấy `CollisionShape2D` con trực tiếp bất kể tên. Test `test_enemy_flush_against_a_wall_is_not_in_the_wall` (fail trước khi sửa; thân thật sự trong tường vẫn bị báo). |
| BUG-010 | Bộ theo dõi của bot báo "quái đuổi mà đứng yên > 8 s" khi game đang tạm dừng (chỉ ở bot, không phải lỗi game) | Low | Fixed | 2026-12-09 | **Bot (CHAOS) báo** Dơi Tro / Thợ Mỏ đứng yên khi đuổi. Ghi thêm trạng thái vào báo cáo: cả 4 lần đều lúc `get_tree().paused = true` (CHAOS mở menu tạm dừng hoặc panel giữa trận), quái đứng yên vì game dừng. **Nguyên nhân:** bộ theo dõi chạy cả khi game dừng và đếm giờ thật. **Sửa:** đồng hồ riêng `_game_time` chỉ chạy khi game không dừng, dùng cho quái kẹt và thời gian giết quái. Chạy lại 4 ván CHAOS + 2 ván giỏi: 0 báo. Test `test_bot_monitor.gd::test_paused_game_does_not_count_as_an_enemy_stuck` (fail trước khi sửa). |
| BUG-011 | Bảng nấu ăn tràn ra ngoài màn hình (trên và dưới) khi có 8 công thức, không bấm được món đầu và món cuối | High | Fixed (bot kiểm lại) | 2026-12-11 | **Bot tìm thấy** (Lô Rừng Tro, bot rừng: bot đứng ở bếp mở bảng nấu mãi mà không nấu được). Tái hiện: mở Rừng Tro + hạ Lão Gạc Tro (8 công thức), mở bếp ở 640×360: khung cao 602 px, món đầu ở y = −76, món cuối ở y = 386. **Nguyên nhân:** danh sách món là VBox không giới hạn chiều cao; 2 món rừng + Hầm Thịt Sói đẩy nó quá màn hình. **Sửa:** danh sách nằm trong `ScrollContainer` cao tối đa 262 px, `follow_focus` (bàn phím/tay cầm cuộn theo nút đang chọn). Test `test_panels_fit.gd` (fail trước khi sửa: khung ở y = −121; mọi panel quán được kiểm tra nằm trong màn hình). |
| BUG-012 | Đồ rơi (Gỗ Tro, Quả Mọng, Thịt Sói...) có thể nằm lọt trong thân cây hoặc vách, không nhặt được | Medium | Fixed (bot kiểm lại) | 2026-12-11 | **Bot tìm thấy** (bot rừng đứng yên > 20 s cạnh một món đồ cách 14 px). Tái hiện: rừng seed 1497313467, hái bụi quả sát hàng cây ở phòng berry_hollow: quả rơi ở (−55, 177), trong vùng va chạm của cây. **Nguyên nhân:** đồ rơi lệch ngẫu nhiên 6–14 px quanh nguồn mà không xét tường; ở mỏ ít gặp vì phòng thoáng, ở rừng cây dày nên hay gặp. **Sửa:** `Pickup.clear_spot()` lùi điểm rơi về phía nguồn tới khi có 5 px trống (quái, vỉa/thân cây, bụi quả, phần thưởng boss). Test `test_drops_clear.gd` (fail trước khi sửa: 8 món nằm trong cây ở 3 seed). |
| TECH-001 | `export_presets.cfg` bị liệt kê trong `.gitignore` ở gốc repo | Low | Fixed | 2026-11-27 | Đã bỏ ignore (mốc 1.1, chưa commit). File chưa tồn tại nên chưa có gì để kiểm tra; khi tạo preset đầu tiên phải mở file kiểm tra trước khi commit. |
| TECH-002 | Có hai file `.gitignore` (gốc repo và `the-last-hearth/`) với nội dung chồng lấn | Low | Fixed | 2026-11-27 | Đã gộp về `.gitignore` gốc và xóa file con (mốc 1.1, chưa commit). Đã chạy `git check-ignore`: `.godot/` và `android/` vẫn bị ignore. |
| TECH-003 | Chưa đặt `stretch/scale_mode = integer` | Low | Verified | 2026-11-27 | Đã đặt `window/stretch/scale_mode="integer"` (mốc 1.1). Chủ dự án đã kiểm tra trong editor 2026-11-27. |
| TECH-006 | Phím Tab của `inventory` trùng `ui_focus_next` | Low | Fixed | 2026-11-27 | Khi một `Control` có focus, Tab chuyển focus thay vì mở inventory. **Đã sửa ở C3:** `InventoryPanel` đọc action `inventory` trong `_input` và gọi `set_input_as_handled()`, các ô không nhận focus. Có test `test_tab_and_i_keys_toggle_and_tab_does_not_move_focus`. |
| TECH-010 | `player_attack.gd` (~510 dòng), `enemy.gd` (~375 dòng), `game_state.gd` (~980 dòng) vượt mốc ~300 dòng | Low | Partly fixed (C2.0) | 2026-12-11 | C1.2 dồn bộ chạy combo, tụ lực Búa và phản hồi vào `PlayerAttack`; `Enemy` thêm mất giáp/choáng/hướng nhìn. Tách khi xong C1.3 (đặc biệt ở `scenes/characters/specials/`) hoặc C3 (tách trạng thái boss): dự kiến `ComboRunner` + `ChargeRunner`, `EnemyStatus`; `GameState` tách phần kinh tế/khách/kỹ năng sang các RefCounted như `InnBook`, `SkillLoadout` (C4). | **C2.0 (2026-12-12):** lưu/đọc save tách sang `GameStateCodec` (`scripts/save/game_state_codec.gd`), `game_state.gd` 990 → 871 dòng; tụ lực Búa tách sang `HammerCharge`, số của một nhát (sát thương, hiệu ứng, đánh sau lưng) sang `SwingStats` (`scripts/combat/`), `player_attack.gd` 559 → 524 dòng. Phần còn lại của `PlayerAttack` là máy trạng thái bước combo (một trách nhiệm). Phần lò rèn/vũ khí của `GameState` để C4 tách khi làm lại lò rèn bằng bản vẽ (tránh tách hai lần); `WorldFlags` (C2.1) là đối tượng thuần riêng ngay từ đầu. |
| TECH-011 | `test_screen_shake.gd::test_ground_slam_shakes_only_when_the_option_allows` trượt 1 lần khi máy bận | Low | Fixed | 2026-12-24 | **Sửa 2026-12-24 (sau duyệt S1):** `ScreenShake.peak_size` ghi cỡ rung lớn nhất đã tính; test so `peak_size` thay vì offset camera lấy mẫu ngẫu nhiên. Ghi chú gốc: lần chạy đầy đủ ở Phong cách v2 S1 (đang chụp GIF song song) báo "Strong shakes more (2.0 > 2.0 px)": `_max_offset()` lấy mẫu theo đồng hồ thật nên khi máy bận lấy ít khung, có thể bỏ lỡ đỉnh rung. Chạy lại riêng 3 lần đều đạt. Thử đổi sang đếm khung thì sai (headless chạy nhanh hơn 60 khung/giây, cửa sổ ngắn lại). Cách sửa đề xuất: so `ScreenShake` amplitude đã tính thay vì offset camera lấy mẫu. |
| TECH-009 | Bộ chạy test báo PASS cho test bị SCRIPT ERROR giữa chừng | Medium | Fixed | 2026-11-28 | Lỗi script dừng hàm test (coroutine) mà không thêm thất bại nào. **Sửa ở D3:** `tests/error_counter.gd` (`Logger`) đếm ERROR/SCRIPT ERROR trong lúc chạy; test có lỗi bị đánh trượt kèm nội dung lỗi. Rà lại: 75 test cũ không có lỗi ẩn nào ngoài test mới đang viết. |
| TECH-008 | Chưa bật physics interpolation; chuyển động có thể kém mượt trên màn hình 120/144 Hz | Low | Fixed (chờ chơi thử) | 2026-11-27 | Physics chạy 60 tick/giây, màn hình tần số cao vẽ nhiều frame hơn nên vị trí có thể bị giật. Cách xử lý dự kiến: bật `physics/common/physics_interpolation` (sửa `project.godot`). **2026-11-28: chủ dự án duyệt làm ở VS-A**, kèm bước kiểm tra camera có rung không. **Sửa ở VSA5:** bật `physics/common/physics_interpolation`; Camera2D của player chạy ở chế độ physics (Godot yêu cầu khi bật interpolation); gọi `reset_physics_interpolation()` khi đặt player vào điểm xuất hiện và khi đặt quái. Cần chơi thử trên màn hình 120/144 Hz. |
| TECH-007 | Quy tắc đuôi dòng chưa thống nhất (CRLF/LF lẫn lộn) | Low | Fixed | 2026-11-27 | Đã thêm `.gitattributes` ở gốc repo (`* text=auto eol=lf`) và chạy `git add --renormalize .`: không file nào trong index phải đổi (index vốn đã là LF). Commit `chore: normalize line endings`. |
| TECH-005 | Git LFS chưa được thiết lập | Low | Open (hoãn có chủ đích) | 2026-11-27 | **Quyết định 2026-11-27:** chưa thiết lập. Điều kiện xem xét lại ở ASSET_GUIDELINES.md mục 7 (file > 50 MB, tổng nhị phân > ~500 MB, hoặc bắt đầu commit file nguồn lớn). |
| BUG-016 | Vào Tàn Tích tầng 1 từ cổng thành: Maren xuất hiện trong tường, đứng kẹt | High | Fixed | 2026-12-24 | **Bot tìm thấy** (C6.6, trước khi phát hành). Phòng T1-01 dùng mẫu nền không chừa chỗ cổng. **Sửa:** mẫu nền "gate" trong `gen_ruins_floors.py`. Test `test_ruins_floors.gd::test_every_arrival_stands_free_and_can_walk_on` (fail trước khi sửa). |
| BUG-018 | Vết nứt, vết cháy, vùng lửa và vòng sưởi trên mặt đất vẽ dưới ô sàn nên không nhìn thấy | High | Fixed | 2026-12-24 | **Tìm thấy khi xem ảnh Quản Đốc (D1, E5).** Sàn và dấu đất cùng chuỗi z, dấu ở z -1 nằm dưới sàn z 0. **Sửa:** `Level.Z_FLOOR = -10` cho sàn, tường và mọi thứ trước `Entities`; test `test_marks_on_the_ground_lie_over_the_floor`. |
| BUG-019 | Vết Than, Đuốc Gốc, Cầu Than, Hơi Ấm Lan không có cách nào nhận được trong game | High | Fixed | 2026-12-25 | Tìm thấy khi rà nguồn kỹ năng (D1.G). UNLOCKS.md ghi nguồn từ lửa cấp 5–6, Thợ Mỏ Già mốc 2 và nhiệm vụ Đường Tro nhưng từ C4 chưa ai nối. **Sửa:** `SkillSources` + `GameState.pay_owed_skills()`; test bắt buộc mọi kỹ năng có nguồn. |
| BUG-020 | Đốm Tro con trong trận Mẹ Đốm Tro có lúc bay vào trong tường (R3-06) | Low | Open | 2026-12-25 | Bot rừng ở D1 báo 26 lần trong 1 ván; trận vẫn thắng được. Để làm cùng D2, khi trận này đổi sang dỗ bằng đèn. |
| BUG-017 | Lính Gác Khiên mắc vào bệ thờ và cột khi đuổi trong Tàn Tích | Medium | Fixed | 2026-12-24 | **Bot tìm thấy** (C6.6). Navigation không biết đồ vật tĩnh. **Sửa:** `Ruins._nav_obstacles()`. |
| TECH-012 | `fire_ring_skill.gd` `_ready` đôi khi báo "Can't change this state while flushing queries" | Low | Fixed | 2026-12-24 | Có từ trước C6. **Nguyên nhân:** nhát kết liễu boss mở kỹ năng ngay trong tín hiệu va chạm, kỹ năng dựng vùng va chạm của nó lúc đó. **Sửa (D2):** thêm vùng bằng `call_deferred`, bật bằng `set_deferred`. Ba câu đố Rừng gọi quái ra cũng đổi sang `call_deferred` (bot Rừng thấy cùng lỗi ở R2-04). Test `test_new_skills.gd::test_skills_learnt_in_the_middle_of_a_hit_build_quietly` (trượt trước khi sửa). |
| TECH-013 | Bọ Giáp Than ở phòng Bọ Mẹ (Mỏ 3-06) đôi khi có tâm thân nằm trong ô tường | Low | Fixed | 2026-12-24 | Bot thấy khi quay lại Mỏ tầng 3 bằng Ấn Hội (khoảng 2 lần mỗi ván). Phòng có từ C3, C6 không đụng. Con bọ vẫn di chuyển và chết bình thường. Vị trí luôn ở mép 4 cột đá: trứng của Bọ Mẹ đặt sát cột rồi nở. **Sửa (A9.1):** trứng chỉ đặt chỗ có 10 px sàn trống (`BroodMother._egg_spot`). Test `test_mini_bosses.gd::test_brood_mother_lays_eggs_on_open_floor`. |
| TECH-014 | Khi xuất .exe, 25 phòng Rừng báo "Parse Error: Busy" | High | Fixed | 2026-12-25 | Vòng nạp: đèn lồng → Đuốc Gốc → `AshForest` → phòng → đèn lồng. Bỏ kiểu `AshForest` ở `root_torch.gd`, `room_lock.gd`; có test. |
| TECH-015 | Quán ngày muộn khựng một khung (31–37 ms) quanh lúc bưng món, 51–53 ms khi đốt lửa cấp 8 | Low | Fixed | 2026-12-27 | Đo tách thời gian: do game, không do bot. Chưa tìm ra hàm nặng, chưa tối ưu. Xem `PERFORMANCE_D6.md` mục 1 **Sửa D6.1 (2026-12-31):** bảng đang đóng không dựng lại chữ khi đổi vàng, nhiều lần xin lưu trong một khung chỉ lưu một lần, bảng bếp / giá vũ khí / lò sưởi giữ dòng cũ và làm sẵn khi màn hình còn đen, script đòn đặc biệt đọc trước. Đo bằng bot ở save ngày 27: khung nặng nhất của quán khoảng 12 ms. Test `test_tavern_hitches.gd`. |
| BUG-021 | Đường rễ của Gốc Rễ Rỗng vẫn đánh xuống dù chiêu đã bị ngắt giữa lúc báo | Medium | Fixed | 2026-12-25 | `LaneStrike.tied_to`: vệt do lúc báo đòn vẽ ra thì tắt theo chiêu. Tìm ra từ một test lúc đạt lúc trượt. |
| BUG-022 | Chết liên tiếp khi quán hết nấm: mất túi, không có món ăn, khó gượng lại | Medium | Fixed | 2026-12-25 | **Bot tìm thấy** (demo thường seed 3 chết 10 chuyến liền). **Sửa (D2.1):** sáng nào kho không nấu nổi món nào thì có 1 phần Súp Loãng miễn phí (`ThinSoup`). Bot kiểu kém 6/6 ván tới hết demo, chết liên tiếp nhiều nhất 2 lần. |
| BUG-023 | Đốm Tro chớp ra sau Maren qua cả bức tường, kẹt bên ngoài phòng, không ai chạm tới được | Medium | Fixed | 2026-12-25 | **Bot đo vũ khí tìm thấy** (một lượt kéo hết 60 s). **Sửa (D2.1):** chỉ chớp khi từ Maren tới chỗ đó không có tường; test `test_a_wisp_does_not_blink_through_a_wall`. |
| BUG-024 | Đồ rơi có lúc nằm ở khoảng trống sau một vật cản, không đi tới nhặt được | Medium | Fixed | 2026-12-25 | **Bot rừng tìm thấy** (R3-10, sau Gốc Rễ Cổ Thụ, đứng kẹt 20 s). **Nguyên nhân:** `Pickup.clear_spot` dò từ ngoài vào nên nhận cả ô trống bên kia tường. **Sửa:** dò từ chỗ quái ra ngoài và dừng ở vật cản đầu tiên. |
| BUG-025 | Lối về quán ở tầng 1 Tàn Tích mới nằm sau bức tường, không đi bộ ra được | High | Fixed | 2026-12-25 | **Bot Tàn Tích tìm thấy** (đứng trước tường 40 phút). **Nguyên nhân:** chỗ đặt lối về còn là của phòng cũ. **Sửa:** lối về là cổng thành trong tranh. **Test:** `test_ruins_floors.gd::test_maren_can_walk_to_the_way_home` đi từ chỗ vào tới lối về ở cả 3 khu (trượt trước khi sửa). |
| BUG-026 | Ở Tàn Tích, cổng mở đúng lúc cửa sập còn đóng thì cửa sập ở lại mãi trong bản đồ tìm đường: quái không đi qua được nữa | Medium | Fixed | 2026-12-25 | **Bot Tàn Tích tìm thấy** (đi vòng ở V3-15 sau khi hạ Kẻ Chép Tên). **Sửa:** `VaelRuins._nav_obstacles` bỏ qua `DoorShutter`. **Test:** `test_ruins_floors.gd::test_a_gate_opening_during_a_fight_leaves_no_wall_in_the_paths`. |
| BUG-027 | Lão Gạc Tro có lúc đứng chồng lên vật cản của phòng R4-12 khoảng 2–3 giây giữa trận | Low | Fixed (D4) | 2026-12-25 | Bot Rừng thấy 1 lần trong 12 ván (kiểu thường, seed 2, `ash_antler` ở (1761, 1569)); trận vẫn đánh và thắng bình thường, ông tự ra được. **Nguyên nhân:** chiêu cây đổ dựng lại các cây cũ, kể cả cây đang có người đứng lên. Sửa ở D4: cây có người đứng thì nằm yên. |
| BUG-028 | Phụ bếp Brenna nấu hết Cánh Dơi / Rêu Phát Sáng mỗi sáng, nên vũ khí không lên nổi cấp 2 (vật liệu rèn bị nấu thành món) | Medium | Fixed (D4) | 2026-12-26 | Bot chơi trọn game: 3 trong 4 ván đánh Chủ Lễ với cuốc cấp 1, kho dư hơn 1000 vàng. Giờ Brenna chừa lại đủ cho bậc rèn kế tiếp của hai vũ khí đang mang (`StaffWork.forge_needs`). |
| BUG-029 | Vật của biến thể ngày rơi vào hố hoặc hồ: thân cây ở R4-02 nằm giữa hồ, không ai chặt tới | Low | Fixed (D4) | 2026-12-26 | Bot chơi trọn game đứng bờ hồ hơn 20 giây ở 3 trong 6 ván. `free_spot` chỉ tránh tường; giờ tránh cả `RoomPit` (chừa 14 px). `test_variant_spots.gd` thử mọi biến thể của mọi tầng và chỗ trống của mọi phòng. |
| BUG-030 | Lão Gạc Tro lùi vào hàng cây lúc bắt đầu cảnh thắp lại, đứng chồng vật cản | Low | Fixed (D5) | 2026-12-26 | Bot trọn game thấy. Bước lùi không hỏi chỗ trống; giờ đi qua `FreeSpot.near`. **Test:** `test_boss_ground.gd` (trước sửa: 22 khung hình nằm trong cây). |
| BUG-031 | Mẹ Đốm Tro và các con đánh dồn: Maren trúng đòn liên tiếp mà không kịp thở | Medium | Fixed (D5) | 2026-12-26 | Bot giỏi gục 5 lần trong một ván. Giờ sau mỗi đòn trúng, Mẹ nghỉ 0,9 s và các con nghỉ 2,2 s. **Test:** `test_d5_fixes.gd`. |
| BUG-032 | Bot kém kẹt ở Tàn Tích sau khi hạ Chủ Lễ với 1 máu: đi qua lại giữa phòng trùm và phòng thưởng tới hết giờ | Low (chỉ bot) | Fixed (D5) | 2026-12-26 | Luật "ít máu vẫn ở lại đánh" của bot áp dụng cả khi trùm đã gục. Người chơi không bị ảnh hưởng. Sửa ở `tests/bot/bot_player.gd`. |
| BUG-033 | Maeve (trận Thợ Bánh) còn đứng lọt trong tường dù các trùm khác đã được giữ trên sàn | Low | Fixed (D5) | 2026-12-26 | Bot trọn game thấy lúc cuối trận. Dữ liệu của Maeve là quái thường nên `GroundKeeper` không canh. **Test:** `test_boss_ground.gd` giờ thử đủ 17 trùm và mini-boss (trước sửa chỉ Maeve trượt). |
| BUG-034 | Chơi bằng tay cầm: không ăn hay gói được món nằm ở hàng trên của kho khi hàng dưới có đồ | Medium | Fixed (D6) | 2026-12-27 | Bot chỉ dùng tay cầm tìm ra. Tiêu điểm đi qua ô nào là chọn ô đó. **Sửa:** A trên món ăn nhảy thẳng tới nút. Test `test_eating_a_dish_from_a_full_stash` |
| BUG-035 | Giờ chơi vẫn chạy khi xem bảng Thành tựu mở từ menu tạm dừng | Low | Fixed (D6) | 2026-12-27 | Bot phá tìm ra khi đứng lâu trong bảng đó. **Sửa:** `play_clock.gd` dừng như với Cài đặt; bot biết đóng bảng. Test `test_one_is_told_once_and_shown_in_the_pause_menu` |
| BUG-036 | Bọ Giáp Than nở từ trứng của Bọ Mẹ Than (3-06) có lúc hiện ra lấn vào mép tường | Low | Fixed | 2026-12-27 | Bot trọn game thấy 1 lần trong 6 ván; con bọ vẫn đánh được và chết sau 1,3 giây. Hướng sửa: chọn chỗ đặt trứng qua `FreeSpot` **Sửa D6.1 (2026-12-31):** thân bọ nằm cao hơn chân nên chỗ trống ở trứng chưa đủ khi tường ở phía bắc; chỗ nở tìm bằng `SummonSpot.nearest` theo đúng thân bọ. Test `test_brood_mother.gd::test_what_hatches_beside_a_wall_stands_clear_of_it` (trượt trước khi sửa). |
| BUG-037 | Dân Thị Trấn Rỗng ở V2-11 (Tàn Tích) có lúc kẹt sau vật cản khoảng một phút, Maren đứng cách 24 px mà không đánh tới | Low | ✅ Đã sửa (D7, 2026-12-31) | 2026-12-31 | Bot trọn game kiểu kém thấy 1 lần trong 3 ván (seed 1, ngày 22, chỗ (934, 723)); con quái tự ra sau khoảng 50 giây rồi bị hạ, phòng mở bình thường. Nội dung đang khóa nên chưa sửa. **Sửa D7:** con quái đứng ngay ô cửa khi song sắt sập nên bị nhốt bên ngoài: giờ nó bước vào phòng. Quét mọi phòng của 14 tầng thấy thêm khoảng 170 chỗ quái đi bộ húc góc tường mãi: lưới đường đi tính cả rương, bàn, đèn; quái bị chặn thì lách sang bên. Cụm dương xỉ ở R3-06 dời khỏi cửa. Test `test_no_stuck_enemies` |
| BUG-038 | Đổi độ phân giải từ 1280×800 sang 1920×1080 thì hình giữ khung cũ, có dải đen | Medium | Fixed (D7) | 2026-12-31 | `size_changed` không phát khi cỡ gốc 640×400 → 640×360 và tỉ lệ đổi cùng lúc. **Sửa:** `ScreenFit` tự so cỡ cửa sổ mỗi khung. Test `test_interruptions.gd`. |
| BUG-039 | Save bị cụt hay sai kiểu làm mất cả ván (chỉ đổi tên thành `.bak`), và một save có con số rất lớn làm game hết bộ nhớ | High | Fixed (D7) | 2026-12-31 | `SafeFile` giữ hai bản dự phòng, `SaveCheck` kiểm mọi trường. Test `test_save_damage.gd`; tắt ngang lúc đang ghi 32 lần, mở lại được cả 32. |
| BUG-040 | Trận Hơi Thở khựng 70–95 ms mỗi khi một trùm cũ hiện ra lần đầu trong ngọn lửa | Medium | Fixed (D7) | 2026-12-31 | Bot bấm loạn thấy. Hình trùm được đọc từ đĩa ngay giữa trận. **Sửa:** `BreathFigure.learn()` nạp hết khi dựng phòng. Test `test_the_breath.gd`. |
| BUG-041 | Maren đứng ngay ngưỡng cửa quán thì không khách nào vào được, cũng không phục vụ được ai | High | Fixed (D7) | 2026-12-31 | Bot trọn game đứng chờ 20–45 giây, 3 lần trong 3 ván. Có từ phần 3 của D7. **Sửa:** `HallWalker` chờ Maren 1,2 giây rồi lách qua. Test `test_living_tavern.gd`. |
| BUG-042 | Mỗi sáng về quán sau khi đã phục vụ Maeve, hình chào tạm biệt của Dorrin bị lỗi `add_child` và bỏ rơi 3 node | Medium | Fixed (D7) | 2026-12-31 | Tìm ra nhờ đo số node mồ côi trong ván dài. **Sửa:** `dorrin.gd` không chào lúc quán còn đang dựng. Test `test_living_tavern.gd`. |
| BUG-043 | Quái bay bị hạ trên miệng hố thì đồ rơi nằm giữa hố, không nhặt được (Giếng Dơi 1-06) | Medium | Fixed (D7) | 2026-12-31 | **Bot demo tìm thấy** (bot kiểu kém đứng bên hố 27 giây với tới Cánh Dơi). Có từ khi có hố ở Mỏ. **Sửa:** `Pickup.ashore()` đưa đồ về mép hố gần Maren nhất, `clear_spot()` tránh cả hố. Test `test_drops_clear.gd`. |
| BUG-044 | Kho đầy thì phần đồ không cất được còn lại trong túi; thoát rồi "Tiếp tục" là mất phần đó | High | Fixed (D7) | 2026-12-31 | **Ván bot 4 giờ tìm thấy** (735 than, 192 nấm lấp hết 30 ô). Có từ khi có save: túi không được ghi vì tưởng về quán thì túi luôn trống. **Sửa:** save có thêm trường `bag`, chỉ ghi khi túi còn đồ; save cũ không có trường này vẫn mở được. Về quán mà kho đầy thì báo "Kho đã đầy". Test `test_save.gd`. |
| TECH-016 | Godot 4.7.2: luồng âm thanh có thể làm sập game khi đọc âm lượng của một tiếng đúng lúc luồng chính bỏ bản ghi đó | Low | Open (lỗi engine) | 2026-12-31 | Gặp 1 lần ở ván bot demo `good` seed 2 (D7.1), signal 11 trong `AudioServer`. **Đã tái hiện trong một dự án Godot trống**: dùng gdb giữ riêng luồng âm thanh 0,3 s ở chỗ sao chép đó thì sập đúng địa chỉ; không giữ thì không sập. Cần luồng âm thanh đứng lại trọn 2 khung hình trong vài nano giây: bot chạy hàng nghìn khung mỗi giây nên gặp được, người chơi 60 khung mỗi giây thì gần như không. Không sửa trong game. Bot báo CRASHED kiểu này thì chạy lại đúng seed đó |
| BUG-013 | Ctrl+F3 (debug) lần đầu: cổng Chìa Sắt trước phòng boss tầng 3 vẫn đóng, không vào được phòng Quản Đốc (lần sau thì mở) | Medium | Fixed | 2026-12-12 | **Bot boss tìm thấy** (C3.4: lượt đầu bot đứng mãi ngoài cổng). **Nguyên nhân:** cờ mở cổng được đặt sau khi cổng đã dựng; cổng chìa chỉ đọc cờ lúc vào cây. **Sửa:** đặt cờ trước khi dựng cổng (`AbandonedMine._after_build`); thêm `WorldProp.is_solid()`. Test `test_boss.gd::test_debug_start_at_boss_gate` (fail trước khi sửa). |
| BUG-014 | Quản Đốc Ném Đá luôn bay về một hướng cố định, không nhắm vào Maren | High | Fixed | 2026-12-12 | **Chủ dự án tìm thấy khi chơi thử C3.** **Nguyên nhân:** `_throw_rock` truyền *vị trí* của Maren vào `ThrownRock.launch()` trong khi hàm nhận *hướng*; vector vị trí chuẩn hóa = hướng từ gốc tọa độ, gần như cố định trong phòng boss. **Sửa:** `ThrownRock.aim_at()` (hướng tới Maren, đón trước theo vận tốc của cô × `throw_lead` 0,5 🧪); pha 3 ném quạt 3 hòn. Test `test_foreman_loops.gd::test_thrown_rocks_aim_at_maren_wherever_she_stands` (fail trước khi sửa) + `test_thrown_rocks_lead_a_running_maren`. |
| BUG-015 | 4 Thợ Mỏ Rỗng pha 2 Quản Đốc (và quái do mini-boss gọi ra) mọc quá xa, không thấy Maren nên đứng yên | High | Fixed | 2026-12-12 | **Chủ dự án tìm thấy khi chơi thử C3.** **Nguyên nhân:** quái gọi ra mọc ở cửa hầm/quanh boss rồi dùng tầm nhìn thường (`detection_radius`), Maren ở xa ngoài tầm nên chúng không đuổi. **Sửa:** `SummonSpot` tìm chỗ hợp lệ cách Maren 80–120 px (không trong tường, trong phòng boss), quái trồi lên 0,5 s rồi săn Maren ngay (`Enemy.hunts`); dùng cho mọi quái boss/mini-boss gọi ra (`BossEnemy._summon_minion`, trứng Bọ Mẹ). Test `test_foreman_loops.gd::test_called_miners_rise_near_maren_and_hunt_her_at_once` (fail trước khi sửa). |

## Đã đóng

| ID | Tiêu đề | Mức | Trạng thái | Sửa ở commit | Ghi chú |
|---|---|---|---|---|---|
| TECH-004 | Chưa có Main Scene | Low | Won't Fix (không phải lỗi) | — | Trạng thái bình thường ở Phase 0. Đã chuyển thành công việc của mốc MVP 1.1 (DEVELOPMENT_ROADMAP.md). |

### Chi tiết TECH-001: `export_presets.cfg`

- Từ Godot 4, mật khẩu keystore và khóa mã hóa export nằm ở `.godot/export_credentials.cfg` (đã bị ignore cùng `.godot/`). `export_presets.cfg` chỉ còn cấu hình build, nên thường **nên** commit để mọi máy build giống nhau.
- File có thể chứa đường dẫn tuyệt đối (ví dụ `export_path` có tên người dùng Windows) hoặc thông tin publisher. Phải đọc nội dung trước khi commit.
- **Việc cần làm khi tạo preset export đầu tiên:** đọc file → nếu sạch, bỏ dòng `export_presets.cfg` khỏi `.gitignore` gốc (thay đổi `.gitignore` cần được duyệt) → commit.

### Chi tiết TECH-002: hai file `.gitignore`

| File | Nội dung hiện tại | Đang được Git theo dõi |
|---|---|---|
| `.gitignore` (gốc repo) | `.godot/` · `.import/` · `export.cfg` · `export_presets.cfg` · `*.tmp` · `.DS_Store` | Có |
| `the-last-hearth/.gitignore` (Godot tự tạo) | `.godot/` · `/android/` | Có |

Phân tích:
- `.godot/` trong file gốc không có `/` ở đầu nên đã khớp `the-last-hearth/.godot/`. Dòng `.godot/` ở file con là trùng lặp.
- `/android/` ở file con neo vào `the-last-hearth/android/` (thư mục build template Android). Khi gộp lên gốc phải viết `/the-last-hearth/android/`.
- `.import/` là thư mục cache của Godot 3, không dùng ở Godot 4. Vô hại, có thể bỏ.
- `export.cfg` không phải file chuẩn của Godot 4. Vô hại.

**Đã thực hiện ở mốc 1.1** (chủ dự án duyệt 2026-11-27). Bản gộp thực tế giữ `.import/` và `export.cfg` (vô hại), bỏ `export_presets.cfg` (TECH-001). Đề xuất ban đầu:

```gitignore
# Godot 4
.godot/
/the-last-hearth/android/

# Export: export_presets.cfg sẽ được commit sau khi kiểm tra (TECH-001)
export_presets.cfg
export.cfg

# OS / tạm
*.tmp
.DS_Store
Thumbs.db
```

`the-last-hearth/.gitignore` đã được xóa sau khi xác nhận mọi quy tắc của nó đã có ở file gốc.

---

## Mẫu báo lỗi chi tiết

Copy mẫu này khi lỗi cần mô tả dài:

```markdown
### BUG-XXX: <Tiêu đề ngắn>
- **Mức độ:** Critical / High / Medium / Low
- **Trạng thái:** Open
- **Phiên bản / commit:**
- **Phát hiện ngày:**
- **Bước tái hiện:**
  1.
  2.
- **Kết quả mong đợi:**
- **Kết quả thực tế:**
- **Log / ảnh chụp:**
- **Nguyên nhân (nếu đã xác định):**
- **Cách sửa:**
```

---

## Lịch sử thay đổi

| Ngày | Nội dung |
|---|---|
| 2026-12-31 | Thêm TECH-016 (Lô D7.1) |
| 2026-11-27 | Bản khởi tạo: TECH-001 đến TECH-004 |
| 2026-11-28 | Sửa TECH-008 (VSA5), chờ chơi thử |
| 2026-11-27 | Thêm TECH-008 (physics interpolation) |
| 2026-11-27 | Sửa TECH-007 (`.gitattributes` gốc) |
| 2026-11-27 | Thêm TECH-007 (đuôi dòng CRLF/LF) |
| 2026-11-27 | Mốc 1.1: sửa TECH-001, TECH-002, TECH-003; thêm TECH-006 (Tab) |
| 2026-11-27 | Chốt quyết định TECH-001; phân tích và đề xuất TECH-002, TECH-003; đóng TECH-004; thêm TECH-005 (Git LFS) |
