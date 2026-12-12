# Tiến độ đợt cải tổ gameplay (C1 → C5)

> Thiết kế: `docs/redesign/` (✅ ĐÃ DUYỆT 2026-12-11). Kế hoạch mốc: `redesign/PLAN.md`. Quyết định: `DECISION_LOG.md`.
> Cách làm: skill checkpoint; mỗi mốc 1 commit kèm test, merge fast-forward vào `main`, push, không dừng giữa mốc.

## C1 — Lõi chiến đấu (✅ làm xong 2026-12-11, chờ chủ dự án chơi thử phòng thử nghiệm trước C2)

| Mốc | Trạng thái | Commit | Ghi chú |
|---|---|---|---|
| C1.1 Input + save v2 | ✅ | xem git log | 4 action mới (`special` chuột phải, `skill_move` Shift, `skill_combat` Q, `skill_spell` F), đổi được trong Cài đặt; `save_version` 2, save cũ → `slot_1.v1.json` + dòng "phiên bản cũ, hãy chơi mới" |
| C1.2 Combo + Cuốc Chim + Bổ Giáp | ✅ | xem git log | Combo theo bước cho cả 4 vũ khí (làm sớm phần của C1.3), tụ lực 3 cấp chỉ của Búa, Bổ Giáp chuột phải, mất giáp/choáng/khựng, đánh lén Dao; còn lại C1.3: đặc biệt của Dao/Búa/Rìu |
| C1.3 Dao Phay, Búa, Rìu | ✅ | xem git log | Ném Dao, Nện Đất, Xoay Rìu; đá ném bị bắn rơi |
| C1.4 Hơi Ấm + khung kỹ năng + 4 kỹ năng | ✅ | xem git log | Thanh Hơi Ấm + HUD ô kỹ năng (làm sớm phần HUD của C1.6), Bàn Thờ Lửa, Bước Tro/Đỡ Lửa/Nổ Than/Mắt Lửa; né sát đòn |
| C1.5 6 kỹ năng còn lại + chướng ngại | ✅ | xem git log | Móc Xích, Cầu Than, Vết Than, Vòng Lửa, Đuốc Gốc, Hơi Ấm Lan; 6 scene chướng ngại (vẽ tạm) |
| C1.6 Phòng thử nghiệm + HUD + gợi ý + bot | ✅ | xem git log | Phím ` (trước là F8) phòng thử nghiệm (6 chướng ngại, hình nộm có giáp, phím 1–7/8/0/R/T, số sát thương nổi, chết thì hồi máu), ô đặc biệt trên HUD, 3 gợi ý mới, bot phòng thử nghiệm `tests/bot/test_room_bot.gd`, spec ASSET-115…124 |

## Lịch sử thay đổi

| Ngày | Nội dung |
|---|---|
| 2026-12-11 | Tạo file; C1.1 xong |
| 2026-12-11 | C1.2 xong |
| 2026-12-11 | C1.3 xong |
| 2026-12-11 | C1.4 xong |
| 2026-12-11 | C1.5 xong |
| 2026-12-11 | C1.6 xong, hết C1; dừng chờ chơi thử |
| 2026-12-12 | Chỉnh sau chơi thử C1: Hơi Ấm Lan, Đuốc Gốc, Bổ Giáp |
| 2026-12-12 | Sửa theo chơi thử: phím debug tránh phím editor (phòng thử nghiệm sang `), bộ nhớ bấm chuột phải |
