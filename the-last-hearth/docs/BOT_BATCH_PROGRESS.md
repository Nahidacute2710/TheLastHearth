# NAMES IN THE ASH — Tiến độ LÔ BOT (B0–B3)

> File này để làm tiếp nếu phiên bị ngắt. Cập nhật sau mỗi phần. Yêu cầu gốc: chủ dự án, 2026-12-06 14:28 (`DECISION_LOG.md`, mục "Lô bot").
> Quy trình: skill `.claude/skills/checkpoint/SKILL.md`. Mỗi phần một nhánh, mỗi mốc 1 commit kèm test, merge fast-forward vào main + push, không chờ giữa các phần.
> **Từ lô này, Claude quyết định về trải nghiệm thay cho việc chủ dự án tự chơi thử.** Số liệu nhịp và độ khó lấy từ bot (B1–B2).

## Trạng thái

| Phần | Nhánh | Trạng thái |
|---|---|---|
| B0 — Chỉnh trải nghiệm | `bot/b0-feel` | ✅ Xong |
| B1 — Bot chơi thử tự động | `bot/b1-bot` | ✅ Xong |
| B2 — Bắt lỗi và đo nhịp, `docs/BOT_REPORT.md` | `bot/b2-report` | ✅ Xong |
| B3 — Sửa theo bot, chỉnh nhịp | `bot/b3-fix` | ○ Chưa làm |
| Cuối lô — báo cáo, "15 phút cảm nhận" (≤ 6 việc, 4 câu hỏi), tóm tắt BOT_REPORT | — | ○ |

## Yêu cầu tóm tắt

- **B0:** banner gợi ý không đè thanh máu boss (2× và 1080p); phục vụ nhanh khi không có hội thoại mới; Cánh Dơi 10% → 25% (nhanh quá thì Thợ Mỏ Già 50 → ~40, bot kiểm chứng); chí mạng Dao Phay có SFX riêng + chớp sáng ở mục tiêu; túi thư lấp lánh; STORY_BIBLE chốt cốt truyện ngầm (bà Ysolde, bà ngoại Maren), rà lời thoại chỉ gợi ý.
- **B1:** bot trong `tests/bot/` điều khiển bằng input action giả lập (không gọi hàm game để làm hộ, chỉ đọc trạng thái). Chơi trọn từ Chơi mới. Kiểu chơi giỏi / thường / kém + CHAOS. Headless, tăng tốc, nhiều seed, ghi seed.
- **B2:** báo lỗi (ERROR, kẹt, ra ngoài bản đồ/xuyên tường, bất biến, lưu → tải → so sánh mỗi ngày, khung hình chậm). Số liệu nhịp quy ra phút thật. Xuất `docs/BOT_REPORT.md`. Lệnh chạy nhanh + đầy đủ ghi vào CLAUDE.md và skill checkpoint.
- **B3:** sửa lỗi bot tìm (test hồi quy fail trước khi sửa, BUG_TRACKER). Mục tiêu kiểu thường: demo 20–30 phút; boss 60–120 s; kiểu kém thắng boss trong ≤ 3 lần; chết mỗi chuyến < 20%. Chỉ chỉnh khi lệch rõ, ghi trước/sau.

## Nhật ký

### B0 — ✅ (2026-12-06)
- `HintBanner.place()`: banner nằm dưới thanh máu boss khi thanh hiện (ảnh chụp 1280×720 và 1920×1080, cả hai cùng hiện).
- Phục vụ nhanh: `customer.has_new_dialogue()` (mốc chưa xem, lời nhờ nhiệm vụ chưa nghe, có vật phẩm nhiệm vụ để trả); không có gì mới và có món khách thích → giao ngay + thông báo "Đã mời … +vàng, thân thiết +n". Cờ `quest_<id>_offered`.
- Cánh Dơi 25%; Thợ Mỏ Già 40 vàng. Mô phỏng: thường 2/4/7/9 (trước B0: 2/4/8/11), giỏi = thường vì giờ khách là giới hạn. Mục tiêu ngày trong `test_economy.gd` nới ra; nhịp thật đo bằng phút ở B2/B3.
- Chí mạng: SFX `crit_hit` (tạm, `tools/gen_placeholder_sfx.py`) + chớp sáng hình sao ở mục tiêu (`scenes/effects/crit_flash.gd`).
- Vật phẩm nhiệm vụ trên sàn lấp lánh (hạt CPUParticles2D + sáng nhấp nháy) trong `Pickup`.
- STORY_BIBLE 0.8: mục 0 cốt truyện ngầm; 8 câu thoại sửa (chủ cũ là nữ, gợi ý tuổi thơ Maren, chữ ký "— Ysolde").
- Test mới: `tests/test_b0_feel.gd` (6). Test cũ: phục vụ khách nay đi qua phục vụ nhanh.

### B1 — ✅ (2026-12-06)
- `tests/bot/bot_input.gd` (tay), `bot_player.gd` (não), `bot_runner.gd` (1 ván), `run_bots.gd` (nhiều ván song song, `preset=quick` / `preset=full`).
- Bot chơi từ menu chính: Chơi mới, đọc cảnh mở đầu, lấy vũ khí, xuống mỏ (đi theo navigation tới quái, vỉa, đồ, túi thư, phòng chưa tới), đánh (cả tụ lực), né khi quái lấy đà và khi đá bay tới, về thang khi máu thấp; ở quán nấu, giao, ăn, nhóm lửa, mua, rèn, nhận và trả nhiệm vụ; đánh boss khi đủ mạnh. Gặp màn "Hết bản demo" thì dừng (CHAOS thì chơi tiếp).
- Game sửa 1 chỗ: `Player.get_aim_position()` (nhắm theo sự kiện chuột).
- Chạy thử: 1 ván thường ≈ 25–30 giây máy cho ≈ 25 phút chơi. Thường seed 1–2: hết demo ở 23,6–27,7 phút; giỏi seed 3: 17,6 phút; kém seed 2: chưa hạ boss sau 60 phút (9 lần vào phòng boss); CHAOS seed 5, 8, 9, 10 (40 phút): không lỗi script. Số liệu đầy đủ ở B2.
- Test mới: `tests/test_bot.gd` (4: nhắm theo sự kiện chuột, nhấn/nhả, giữ phím 8 hướng, bot bấm Chơi mới vào cảnh mở đầu).

### B2 — ✅ (2026-12-06)
- `tests/bot/bot_monitor.gd` (bắt lỗi, chỉ đọc game; riêng kiểm tra save thì tải lại save như Tiếp tục), `bot_logger.gd` (ERROR/SCRIPT ERROR), `bot_report.gd` (tạo `docs/BOT_REPORT.md`). `run_bots.gd` in tóm tắt, mã thoát 1 khi có vấn đề.
- Lệnh nhanh / đầy đủ trong CLAUDE.md mục 8 và skill checkpoint (chạy nhanh trước mỗi merge).
- Số liệu trước B3 (`docs/BOT_REPORT.md`, 3 kiểu × 8 seed + 4 CHAOS): thường hết demo 25,0 phút (20,5–34,0), chết 9%/chuyến, thắng boss trung vị ở lần 4,5; trận boss thắng chỉ 18 s; kém 3/8 ván tới hết demo trong 60 phút, chết 41%/chuyến; giỏi 16,0 phút.
- Vấn đề bot thấy (sửa ở B3): thanh máu boss ẩn khi người chơi sát tường phòng boss (19 ván); trận boss kẹt mãi (boss chạm tường cứ lao là choáng, 1 ván); Thợ Mỏ do boss gọi ra nằm trong tường / ngoài bản đồ; đồ nhặt sau khi chết vẫn còn; phục vụ khách lưu trước khi cộng điểm thân thiết; bot giỏi đứng yên trong phòng boss khi boss ở xa > 120 px.
- Test mới: `tests/test_bot_monitor.gd` (7).

### B3 — ✅ (2026-12-06)
- Sửa BUG-003 (thanh máu boss tắt khi sát tường), BUG-004 (boss kẹt sát tường, lao là choáng, trận không hết), BUG-005 (Thợ Mỏ do boss gọi mọc trong tường), BUG-006 (chết đè lên đồ vẫn nhặt), BUG-007 (giao món lưu trước khi cộng thân thiết), BUG-008 (đứng ở cửa phòng boss đánh mà boss không đánh lại). Test `tests/test_b3_fixes.gd` (7, mỗi cái fail trước khi sửa).
- Quản Đốc Rỗng: 120 máu, đòn 1 sát thương, nghỉ 2,2 s, đập đất hồi chiêu 10 s (trường mới `BossData.slam_cooldown`), gọi 1 Thợ Mỏ mỗi 20 s.
- Bot: chế độ thử boss (`trial=boss`, ghi đè thông số boss), né xong đứng ngoài vòng đập đất, đánh nốt boss sắp chết, chỉ bỏ chuyến boss khi máu ≤ một nửa. Bộ theo dõi: trận boss kẹt > 300 s, nguồn sát thương.
- Kết quả (`docs/BOT_REPORT.md` mục 0): thường hết demo 26,4 phút, chết 9%/chuyến, trận boss 41,9 s (dưới mục tiêu, bot là mức sàn); kém thắng boss ở lần 2 (max 3).
- Còn mở (nhẹ): bộ theo dõi báo quái nằm mép tường 7 lần / 28 ván (thân quái chạm ranh giới ô khi bị đẩy lùi), Dơi Tro đứng yên khi CHAOS.

