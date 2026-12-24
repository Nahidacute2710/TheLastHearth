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

## C2 — Mỏ cố định (✅ làm xong 2026-12-12)

| Mốc | Trạng thái | Commit | Ghi chú |
|---|---|---|---|
| C2.0 Tách TECH-010 | ✅ | 520be53 | `GameStateCodec` (save), `HammerCharge`, `SwingStats`; phần lò rèn để C4 |
| C2.1 Khung tầng cố định | ✅ | xem git log | `FloorData`/`RoomData`/`FloorLink` (`data/floors/`), `WorldFlags` (save `world_flags`), `FloorGraph`, `MineLayout.from_floor`; bỏ ghép mỏ ngẫu nhiên (xóa 10 mẫu phòng + `gen_mine_rooms.py`); phòng sinh bằng `tools/gen_mine_floors.py` |
| C2.2 Tầng 1 | ✅ | cùng commit | 12 + 1 phòng; rương thường/khóa, Chìa Đồng Nhỏ, cửa một chiều 1-08 → 1-02, câu đố Đèn Ca, mini-boss tạm Đốc Công (Chìa Đồng + Bước Tro), cổng Chìa Đồng, Sổ Ca |
| C2.3 Tầng 2–3 + thang máy | ✅ | cùng commit | 13 + 1 và 12 + 1 phòng; xe goòng, van hơi, huy hiệu Vael; trạm thang máy 2-1, 3-1; cầu thang lên/xuống; boss Quản Đốc ở 3-12 sau cổng Chìa Sắt |
| C2.4 Mọc lại theo ngày + biến thể | ✅ | cùng commit | bộ nhớ trong ngày, 3 loại biến thể có luật an toàn (test duyệt đồ thị mọi biến thể), bot bỏ qua phòng chưa vào được |

## C3 — Boss và mini-boss mỏ (✅ làm xong 2026-12-12, chờ chủ dự án chơi thử)

| Mốc | Trạng thái | Commit | Ghi chú |
|---|---|---|---|
| C3.1 Khung boss vòng lặp | ✅ | b7299ea | `BossEnemy`, `BossLoop`, `TimedEffects`, `BossPhase`, `AttackGlint` (tia lóe 0,15 s, đòn giả không lóe), vạch pha + đồng hồ vòng lặp trên thanh boss |
| C3.2 Quản Đốc 3 pha | ✅ | b7299ea | 260 máu; Lò Than / Thợ Ca Đêm / Sập Trần; phần thưởng hạ lần đầu (Đỡ Lửa, Mảnh Ký Ức Mỏ 3, công thức Lẩu Than Hồng) |
| C3.3 3 mini-boss thật | ✅ | xem git log | Đốc Công Xích, Kẻ Phá Đá Rỗng, Bọ Mẹ Than; thanh máu boss khi đánh |
| C3.4 Bot đánh boss theo vòng lặp | ✅ | xem git log | `tests/bot/boss_bot.gd`; Húc qua bóng đá làm đá rơi ngay; Quét Xích/combo chậm hơn; BUG-013 (cổng Ctrl+F3) |
| C3.6 Pha 2 mini-boss (D) + máu boss | ✅ | xem git log | Pha 2 ở 50 % cho 3 mini-boss (đòn mới + đòn giả); máu mini-boss +40 %, Quản Đốc 300; bot mini-boss `target=` |
| C3.5 Sửa sau chơi thử (A+B+C) | ✅ | xem git log | Lò Than dạy bằng hình (thanh 3 nấc, bao than, vệt đường, "ĐẬP LÒ!", âm báo riêng, câu gợi ý Maren); BUG-014 Ném Đá nhắm Maren + đón đầu, quạt 3 ở pha 3; BUG-015 quái gọi ra mọc gần Maren, trồi 0,5 s, thấy ngay |

## C4 — Mở khóa dần, phúc lành, cốt truyện, kinh tế (✅ xong 2026-12-13, chờ chơi thử)

| Mốc | Trạng thái | Commit | Ghi chú |
|---|---|---|---|
| C4.0 Hết demo ở 2-13 | ✅ | 841851f | Chìa Sắt + cầu thang 2-13 → "ĐÀO TIẾP!" → màn hết demo trong mỏ; bản `demo` chặn tầng 3 |
| C4 bot nhiều tầng | ✅ | d2e2820 | Bot mở cổng/rương/đồ cốt truyện, giải 3 câu đố, đánh mini-boss, bật thang máy, xuống cầu thang; `preset=demo` |
| C4.1 Mở khóa dần | ✅ | 5da838d | `Unlocks`, món/vũ khí ẩn hẳn tới khi có cuộn/bản vẽ, rèn vũ khí ở Lò Rèn (lửa 2), lửa 2 dạy Nổ Than, dấu lấp lánh, thanh Hơi Ấm sau kỹ năng đầu, bảng bản đồ chỉ khu đã mở |
| C4.2 Lời Thì Thầm của Lửa | ✅ | e04ac34 | 15 lời, bàn thờ 1-9/2-6/3-7 sáng từ ngày 2, chọn 1/3, tối đa 3 lời mỗi chuyến, mất khi hết chuyến; bot ghé bàn thờ |
| C4.3 Sổ Ký Ức | ✅ | 1d74931 | `StoryBook` 10 trang Mỏ, giá sách trong quán, bảng đọc 5 phần, Mảnh Ký Ức mở sổ ngay, câu ký ức Tàn Lửa ở Bàn Thờ Lửa |
| C4.4 Cân bằng nhịp demo | ✅ | b09e3a3 | Bot `preset=demo`: thường 65 phút (46–83), đạt mục tiêu 45–70; thử tăng giá lửa 3–5 quá chậm → giữ giá; vàng dư cuối demo còn mở (ECONOMY_BALANCING 7d) |
| C4.5 Báo cáo | ✅ | xem git log | `D:\Thanh\Báo cáo TLH\2026-12-13_c4-demo-moi.md`; chờ chủ dự án chơi thử demo mới |

## C5 — Rừng Tro theo chuẩn mới (làm xong 2026-12-17, chờ chơi thử)

| Mốc | Trạng thái | Commit | Ghi chú |
|---|---|---|---|
| C5.1 3 tầng rừng vẽ tay | ✅ | xem git log | `FixedDungeon` dùng chung cho Mỏ và Rừng; 3 tầng 13/13/12 phòng (`tools/gen_forest_floors.py` → `data/floors/forest_floor_N.tres`, `scenes/dungeon/forest/floor_N/`); câu đố đèn lồng dấu Ysolde (R1-04 → Bản vẽ Rìu), dòng nhựa (R2-04 → cuộn Thịt Sói Nướng Nhựa), ánh trăng (R3-04 → Mảnh Ký Ức Rừng 3); cầu treo/thang dây một chiều; lửa trại thay thang máy; phòng bí mật rễ khô / đầm (Cầu Than) / vực móc; bỏ ghép rừng ngẫu nhiên. Mini-boss tạm (quái thường nhân máu) tới C5.2 |
| C5.2 Mini-boss rừng + Lão Gạc Tro 3 pha | ✅ | xem git log | Sói Đầu Đàn Mắt Tro (R1-10, 70 máu, vòng vây sói), Gốc Rễ Cổ Thụ (R2-10, 100, tim rễ + đường rễ đuổi), Đom Đóm Mẹ (R3-06, 84, tách 5 đốm có lõi trắng): pha 2 ở 50 %, đòn giả không lóe. Lão Gạc Tro 290 máu, 3 pha vòng lặp: đèn lồng (gầm tắt 2 đèn → thắp lại → gạc tối, ≥ 4 tắt → Gạc Rực), cây khô (dụ Húc vào cây → choáng), vòng lửa (lăn qua / đứng đảo đèn → mất giáp; trúng → Hơi Ấm đóng băng). 18 âm báo tạm mới. Bot boss thường: mini-boss 2/3, 2/3, 3/3 (≤ 3 lượt), Lão Gạc 3/6 (≤ 5 lượt, trận thắng 82–86 s) |
| C5.3 Đồ cốt truyện rừng | ✅ | xem git log | 3 Mảnh Ký Ức rừng, biên bản đốt rừng, đèn lồng vỡ khắc chữ Y, lời thề người giữ rừng vào Sổ Ký Ức (17 trang); mẩu thư ký "Y." và hố tro dời sang hốc 3-R / 3-P của Mỏ tầng 3 (không sửa demo tầng 1–2). Bot chơi thử đi rừng cố định (cổng, rương, câu đố đèn lồng/nhựa/ánh trăng, lửa trại, mini-boss) |

## C6 — Khu 3 Tàn Tích ✅ (2026-12-24, chờ chủ dự án chơi thử)

| Mốc | Trạng thái | Commit | Ghi chú |
|---|---|---|---|
| C6.1 Khung khu | ✅ | xem git log | 3 tầng 13+1 / 13+1 / 12+1 phòng (`tools/gen_ruins_floors.py` → `data/floors/ruins_floor_N.tres`); mở sau Lão Gạc + lửa 7 kèm thư; Đèn Rước; câu đố Tượng Hướng Lửa, Sổ Tên, Gương Lửa, Bài Đếm; 10 trang Sổ Ký Ức; phím Alt+1…0 |
| C6.2 Quái và art khu | ✅ | xem git log | 5 loại quái (Dân Rỗng rước lễ, Lính Gác Khiên, Đèn Trôi, Thư Ký Tro, Tượng Canh) vẽ thẳng v2; 3 tileset mỗi tầng một bộ, 23 đồ vật, `RuinsDressing`; `ShieldGuard`/`AshGlyph`/`DangerLane` dùng lại cho mini-boss |
| C6.3 Mini-boss | ✅ | xem git log | `RuinsMiniBoss` chung; Đội Trưởng Cấm Vệ (90 máu, khiên kẹt), Kẻ Chép Tên (110, cuốn sổ, bản sao không bóng), Người Rước Đuốc (130, xô đổ cột đuốc); 2 pha ở 50 %, art 80×80; bot thường (6 seed, tối đa 3 lượt): 5/6, 6/6, 6/6 |
| C6.4 Boss Chủ Lễ Rỗng | ✅ | xem git log | 340 máu, 3 pha vòng lặp (Bốn Lò / Tro Nuốt Tên / Gọi Lại Tên), Dấu Tro + ô kỹ năng bị quên 3 s có báo trước trên HUD, Người Giữ Lửa Rỗng, art 96×96; 13 test; bot thường (8 seed, tối đa 5 lượt): 3/8 (Lão Gạc: 6/22) |
| C6.5 Phần thưởng nối về khu cũ | ✅ | xem git log | Ấn Hội mở 3 cửa (Mỏ 3-V, Rừng R2-V, R3-V có lửa trại thứ hai); 4 lần Thức Tỉnh chọn ở Bàn Thờ Lửa, mở 3-C / R1-G / R2-W và 2 bia chữ cổ; tôi lửa vũ khí (chỉ đổi hình); lửa cấp 8; vết nứt hầm + màn "chưa mở"; 4 trang Sổ Ký Ức; 11 test |
| C6.6 Bot và cân bằng | ✅ | xem git log | `preset=ruins` đi trọn 3 tầng (`BOT_REPORT_RUINS.md`); sửa 2 lỗi bot tìm ra (BUG-016, BUG-017); nới Chủ Lễ Rỗng và hai phòng đầu; test không có hốc kẹt |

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
| 2026-12-12 | C2.0–C2.4 xong (Mỏ cố định 3 tầng) |
| 2026-12-12 | Sửa theo chơi thử: phím debug tránh phím editor (phòng thử nghiệm sang `), bộ nhớ bấm chuột phải |
| 2026-12-12 | C3.1–C3.3 xong |
| 2026-12-12 | C3.4 xong, C3 chờ chơi thử |
| 2026-12-17 | C5.1 xong (Rừng Tro cố định 3 tầng) |
| 2026-12-17 | C5.2 + C5.3 xong, hết C5; dừng chờ chơi thử |
| 2026-12-24 | C6.1 xong (khung Tàn Tích) |
| 2026-12-24 | C6.2, C6.3 xong (quái, mini-boss Tàn Tích) |
| 2026-12-24 | C6.4 xong (boss Chủ Lễ Rỗng) |
| 2026-12-24 | C6.5 xong (phần thưởng nối về Mỏ, Rừng, quán) |
| 2026-12-24 | C6.6 xong (bot, cân bằng, tài liệu) |
