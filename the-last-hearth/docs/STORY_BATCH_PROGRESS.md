# NAMES IN THE ASH — Tiến độ Lô Câu Chuyện & Hậu Kỳ (S0–S5)

> File này để làm tiếp nếu phiên bị ngắt. Cập nhật sau mỗi S. Yêu cầu gốc: chủ dự án, 2026-12-04 22:00 (`DECISION_LOG.md`, mục "Lô câu chuyện").
> Quy trình: skill `.claude/skills/checkpoint/SKILL.md`. Như lô chiều sâu: mỗi S một nhánh, merge fast-forward vào main + push sau mỗi S, không chờ giữa các S; tự chốt thông số cảm giác (🧪, DECISION_LOG); chỉ dừng với điều kiện 1–4.
> **Không sửa thông số combat của lô chiều sâu** (sát thương, tốc độ, tụ lực, máu boss, hành vi quái): chủ dự án chưa chơi thử lô đó. Chơi thử **gộp** cả lô chiều sâu và lô này ở cuối.

## Trạng thái

| Phần | Nhánh | Trạng thái |
|---|---|---|
| S0 — Lò Rèn (bỏ đổi vàng lấy than) | `story/s0-forge` | ✅ Xong |
| S1 — Hệ thống hội thoại | `story/s1-dialogue` | ✅ Xong |
| S2 — Thân thiết với khách | `story/s2-affinity` | ✅ Xong |
| S3 — Nhiệm vụ đầu tiên (túi thư) | `story/s3-quest` | ✅ Xong |
| S4 — Mở đầu + gợi ý lần đầu | `story/s4-intro` | ✅ Xong |
| S5 — Hết bản demo + đếm giờ chơi | `story/s5-demo-end` | ✅ Xong |
| Cuối lô — báo cáo, 1 danh sách chơi thử ≤ 20 bước (gộp 13 bước lô chiều sâu), ≤ 6 câu hỏi cảm nhận, danh sách phím debug | — | ○ |

## Yêu cầu tóm tắt (để không phải đọc lại tin nhắn)

- Mọi chữ mới qua khóa dịch EN + VI. Lời thoại là bản nháp, ghi vào `STORY_BIBLE.md`.
- **S0:** trạm Lò Rèn trong quán (Interactable); mỗi vũ khí 3 cấp hợp tính cách (Cuốc Chim cân bằng; Dao Phay Bếp tốc độ/chí mạng; Búa Thợ Rèn sát thương/đẩy lùi); giá vàng + Than Hồng tăng dần 🧪; mục tiêu: than dư và vàng sau cấp lửa 5 có chỗ tiêu, nâng hết cả 3 vũ khí khoảng 8–10 ngày sau cấp lửa 5. Lưu cấp, reset khi Chơi mới, test cả UI. Chạy lại balance, cập nhật ECONOMY_BALANCING.
- **S1:** dữ liệu hội thoại trong Resource + khóa dịch; hộp thoại có tên người nói, chữ chạy, click để tiếp/bỏ qua, 2–3 lựa chọn, đặt được cờ (flag). Không thêm autoload. Bấm E vào khách mở hội thoại thay câu ngắn, vẫn có lựa chọn "đưa món".
- **S2:** điểm thân thiết mỗi khách (món yêu thích cộng nhiều, món khác cộng ít); 3 mốc mỗi khách, mỗi mốc mở hội thoại riêng (gợi về Vael, Tro Lặng, chủ quán cũ; giọng trầm, không giải thích hết) + thưởng nhỏ (công thức, nguyên liệu, giảm giá lò rèn…). Lưu, reset, test.
- **S3:** Người Đưa Thư nhờ tìm túi thư bị mất trong mỏ; ở phòng ngẫu nhiên (không phải phòng đầu); là vật phẩm nhiệm vụ (không mất khi chết). Mang về: thưởng + một lá thư về chủ quán cũ hoặc Maren. Sổ nhiệm vụ tối giản (trong panel túi đồ hoặc tab riêng). Hệ thống nhiệm vụ dùng lại được.
- **S4:** cảnh mở đầu ngắn khi Chơi mới (dùng hệ hội thoại, art tạm): Maren tới quán lạnh, đọc thư, nhóm Ngọn Lửa lần đầu. Bỏ qua được. Gợi ý ngữ cảnh lần đầu (lấy vũ khí, xuống mỏ, nhặt, về, nấu, nhóm lửa, tụ lực, né), mỗi cái 1 lần, có công tắc tắt trong cài đặt.
- **S5:** lần đầu hạ Quản Đốc VÀ cấp lửa ≥ 4 → màn "Hết bản demo" (cảm ơn, tóm tắt số ngày + thời gian chơi, dòng wishlist tạm), sau đó chơi tiếp bình thường. Bộ đếm giờ chơi thật, lưu, hiện ở menu tạm dừng (mục tiêu demo 20–30 phút).

## Nhật ký

### S0 — ✅ (2026-12-04)
- Bỏ đổi vàng lấy than: panel lò sưởi, `GameState.buy_ember`, `HearthTable.trade_*`, chữ, `tests/test_ember_trade.gd`, phần đổi than trong mô phỏng. Save cũ có `ember_trade_*` vẫn tải được.
- `WeaponUpgrade` + `WeaponData.upgrades/crit_chance/crit_multiplier`; `GameState.weapon_levels`, `get_upgrade_block`, `upgrade_weapon`, `get_active_weapon`, `forged_weapon`; `PlayerAttack` đọc vũ khí đã rèn, có chí mạng.
- Lò Rèn ở (592, 384) trong quán + `ForgePanel`. Giá 45/90/135 + 10/18/26 than (Búa 55/110/165 + 12/20/30), cấp n cần lửa n + 2.
- Mô phỏng: rèn hết 9 ngày sau cấp 5 (bình thường, giỏi), chậm 12. `ECONOMY_BALANCING.md` mục 7.
- Test mới: `tests/test_forge.gd` (7), `test_economy.gd` +1. Phím debug Ctrl+F6.

### S1 — ✅ (2026-12-04)
- `DialogueData/Line/Choice` (`scripts/data/`), `DialogueBox` trong `Main/UILayer`, `EventBus.dialogue_requested/finished`, `GameState.story_flags` (lưu, reset).
- 3 hội thoại khách `data/dialogue/customer_*.tres` (chào, Đưa món, Hỏi chuyện dưới mỏ, Thôi, cảm ơn). Bản nháp ở STORY_BIBLE mục 2b.
- Test mới: `tests/test_dialogue.gd` (5); test cũ phục vụ khách dùng `serve_in_dialogue()` (`test_case.gd`).

### S2 — ✅ (2026-12-04)
- `AffinityMilestone`, `CustomerData.milestones` (3 mỗi khách), `GameState.affinity/add_affinity/forge_discount_percent`, lựa chọn "Mời món khác" (nửa giá, +1).
- 9 hội thoại mốc `data/dialogue/bond_*.tres` (STORY_BIBLE mục 2c). Lò rèn dùng `get_upgrade_gold_cost` (giảm giá từ Thợ Mỏ Già).
- Test mới: `tests/test_affinity.gd` (6).

### S3 — ✅ (2026-12-04)
- `QuestData`, `QuestBook`, `GameState.quest_states/start_quest/complete_quest`, `CustomerData.quest`, hội thoại Người Đưa Thư có nhận/trả nhiệm vụ.
- Túi Thư Thất Lạc (`data/items/lost_mail_bag.tres`, vật phẩm nhiệm vụ) đặt ở phòng ngẫu nhiên (`AbandonedMine._place_quest_items`). Thưởng 40 vàng, +3 thân thiết, lá thư `LETTER_MAIL_BAG`.
- Sổ nhiệm vụ trong panel túi đồ. Ctrl+F7. Test mới: `tests/test_quest.gd` (5).

### S4 — ✅ (2026-12-04)
- Cảnh mở đầu `data/dialogue/intro.tres` (STORY_BIBLE mục 2e), `Main.start_new_game(with_intro)`, `play_intro()`, `GameState.mark_intro_seen`, lò sưởi tối tới khi lửa bén (`HearthFlame.is_lit()`), `EventBus.story_flag_set`.
- `HintBanner` 8 gợi ý, `GameSettings.show_hints` + công tắc trong Cài đặt. Ctrl+F9, Ctrl+F10.
- Test mới: `tests/test_intro.gd` (4), `tests/test_hints.gd` (4); `test_full_loop` bỏ qua cảnh mở đầu, `test_dialogue` sửa kiểm tra cờ.

### S5 — ✅ (2026-12-04)
- `GameState.play_time` (lưu, reset), `Main/PlayClock`, dòng giờ chơi ở `PauseMenu`.
- `DemoEndScreen` (cờ `demo_end_seen`, chờ lúc yên trong quán), `GameState.should_show_demo_end/format_play_time`. Ctrl+F1.
- Test mới: `tests/test_demo_end.gd` (4).
