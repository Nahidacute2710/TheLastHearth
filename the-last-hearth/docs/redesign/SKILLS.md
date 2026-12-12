# THE LAST HEARTH — Kỹ năng "Tàn Lửa" (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). Khung (thanh Hơi Ấm, 3 ô Di chuyển / Chiến đấu / Phép, mở bằng boss, mini-boss, nhiệm vụ, phòng bí mật, cấp lửa, kỹ năng di chuyển mở lối mới) là **✅ ĐÃ CHỐT**. Con số là 🧪.
> Gắn với chủ đề: Tàn Lửa là những mẩu lửa của Ngọn Lửa Gốc mà Maren nhặt lại được, mỗi mẩu mang theo một mảnh ký ức của người từng giữ nó (xem `STORY_BIBLE.md` mục 5).

## 1. Thanh Hơi Ấm

- Thanh 0–100, hiện dưới hàng ô máu (màu cam, chia 4 vạch 25). Chỉ có trong chuyến đi (mỏ, rừng); ở quán ẩn.
- **Đầu chuyến:** 25 (lửa cấp 4 trở lên: 40).
- **Tăng:**

| Nguồn | Hơi Ấm |
|---|---|
| Đánh trúng quái bằng đòn thường | +4 (Dao Phay +2 vì đánh nhanh gấp đôi) |
| Đánh trúng bằng đòn đặc biệt | +6 mỗi quái |
| Hạ quái | +8 (tinh nhuệ/mini-boss +25) |
| Né sát đòn ("né đẹp": đòn trúng vào khoảng bất tử của né) | +10 |
| Thắp đèn lồng, đốt lò/đuốc trong hầm | +15 |

- **Giảm:** chỉ khi dùng kỹ năng. Bị đánh trúng **không** mất Hơi Ấm (đã mất máu là đủ phạt). Không tự giảm theo thời gian, nên không ép người chơi đánh liên tục; nhưng không có nguồn nào ngoài chiến đấu và lửa, nên không "cày" được ở phòng trống.
- **Hết chuyến** (về quán hoặc chết): về 0.
- Không đủ Hơi Ấm: ô kỹ năng tối màu, bấm thì có tiếng "xịt" và ô nhấp nháy.

## 2. Ô kỹ năng và phím

| Ô | Phím mặc định | Tay cầm | Chọn ở đâu |
|---|---|---|---|
| Di chuyển | Shift trái | LB | |
| Chiến đấu | Q | X / Square | |
| Phép | F | Y / Triangle | |

- Chọn kỹ năng cho từng ô ở **Bàn Thờ Lửa trong quán** (bên cạnh lò sưởi, xuất hiện khi mở kỹ năng đầu tiên) hoặc ở bàn thờ Lời Thì Thầm trong hầm (`BLESSINGS.md`). Không đổi được giữa trận.
- Mỗi ô chỉ nhận kỹ năng thuộc loại của ô. Chưa mở kỹ năng nào ở loại đó thì ô ẩn hẳn.
- Action mới: `skill_move`, `skill_combat`, `skill_spell` (đổi phím được). Cùng với `special` là 4 action mới, cần duyệt sửa `project.godot` ở C1.

## 3. Danh sách kỹ năng (10)

| # | Tên | Ô | Tác dụng | Hơi Ấm | Cooldown | Mở ở đâu | Mở lối gì |
|---|---|---|---|---|---|---|---|
| 1 | **Bước Tro** | Di chuyển | Hóa tro lướt 56 px theo hướng đi, **xuyên qua màn tro mỏng** và quái, bất tử trong 0,2 s | 20 | 2 s | Hạ mini-boss Mỏ tầng 1 (Đốc Công Roi Xích) | **Màn tro** (tường tro mỏng, lấp lánh xám) ở cả 3 khu; nhảy qua khe hở ≤ 2 ô |
| 2 | **Móc Xích** | Di chuyển | Phóng xích tới 112 px: trúng **vòng móc sắt** thì kéo Maren qua; trúng quái nhẹ thì kéo quái lại gần (quái nặng/có giáp: kéo Maren tới quái) | 15 | 3 s | Phòng bí mật Mỏ tầng 2 (2-S, cần Mắt Lửa) | **Vực có vòng móc** (giếng mỏ sập, khe núi rừng) |
| 3 | **Cầu Than** | Di chuyển | Đặt một dải than nóng dài tối đa 4 ô qua **hố tro/vũng nhựa**, đi được trong 6 s rồi nguội vỡ | 25 | 8 s | Ngọn Lửa cấp 5 | **Hố tro sâu** ở Mỏ tầng 3, **đầm nhựa** ở Rừng Tro |
| 4 | **Đỡ Lửa** | Chiến đấu | Giơ tay lửa 0,2 s. Đòn cận chiến trúng trong khoảng đó bị **đỡ**: kẻ đánh **choáng 1,5 s** (kể cả có giáp) và Maren **phản đòn** 3 sát thương. Đỡ trượt: 0,4 s thu | 10 (đỡ trúng hoàn 15) | 1,5 s | **Hạ Quản Đốc Rỗng** | — (chiến đấu) |
| 5 | **Vết Than** | Chiến đấu | Ném một hòn than in dấu lên quái gần chuột nhất trong 96 px: 3 đòn kế trúng nó +1 sát thương; sau 4 s hoặc khi quái chết, dấu nổ 2 sát thương bán kính 24 | 20 | 6 s | Mốc thân thiết 2 của Thợ Mỏ Già | — |
| 6 | **Vòng Lửa** | Chiến đấu | Vòng lửa bán kính 40 quanh Maren 3 s: quái chạm vào mất 1 máu mỗi 0,5 s, **đạn bay vào bị đốt rụng** | 40 | 12 s | Hạ Lão Gạc Tro | — |
| 7 | **Nổ Than** | Phép | Ném một cục than nổ (bay 160 px/s, tối đa 96 px), nổ bán kính 28, 3 sát thương; **phá tường nứt** | 30 | 5 s | Ngọn Lửa cấp 2 (lá thư cấp 2 kèm "mẩu than biết nổ") | **Tường nứt** (vệt nứt cam mờ) → phòng bí mật ở mọi tầng |
| 8 | **Mắt Lửa** | Phép | 8 s: hiện **công tắc ẩn, tường ảo, chữ khắc mờ**; quái trong Sương Tro hiện viền | 15 | 10 s | Phòng bí mật Mỏ tầng 1 (1-S, cần Nổ Than) | **Tường ảo** (đi xuyên được khi Mắt Lửa sáng), công tắc ẩn của giải đố |
| 9 | **Đuốc Gốc** | Phép | (Sửa 2026-12-12 sau chơi thử C1) **Ném** đuốc theo hướng nhắm, xa tối đa 96 px (tường chặn, bay qua quái), cắm xuống cháy 8 s, vùng lửa bán kính 40: quái trong vùng mất 1 máu mỗi 0,5 s và bị đẩy nhẹ; **Dơi Tro và Đốm Tro không bay vào** (quay đầu ở mép). Vẫn **đốt tan Sương Tro** bán kính 96, thắp đèn lồng/lò trong vùng lửa, **đốt rễ khô** | 25 | 14 s 🧪 | Nhiệm vụ Đường Tro (Người Đưa Thư) | **Rễ khô chắn lối** ở Rừng Tro; vùng sương dày |
| 10 | **Hơi Ấm Lan** | Phép | (Sửa 2026-12-12 sau chơi thử C1) Đặt **vòng sưởi** bán kính 48 tại chỗ đứng, 6 s (vòng sáng cam, hạt lửa bay lên, tiếng lách tách). Maren trong vòng hồi 1 máu mỗi 1,5 s, tối đa 4 máu mỗi lần dùng, hiện số hồi máu xanh ấm; không cần đứng yên, bị đánh không hủy. Quái Rỗng trong vòng chậm 40 %, lấy đà dài thêm 30 %; boss chỉ chậm 15 % | 50 | 25 s 🧪 | Ngọn Lửa cấp 6 | — |

- Tổng: Di chuyển 3, Chiến đấu 3, Phép 4.
- Mở kỹ năng = nhặt một **Tàn Lửa** (vật phẩm cốt truyện, không mất khi chết). Mỗi Tàn Lửa có 2–3 câu ký ức (STORY_BIBLE mục 5.3).

## 4. Chướng ngại cần kỹ năng (bảng cho thiết kế màn)

| Chướng ngại | Hình (placeholder) | Âm | Kỹ năng | Có ở |
|---|---|---|---|---|
| Màn tro | tường xám mờ lấp lánh, hạt tro bay lên | xì xào nhỏ khi lại gần | Bước Tro | Mỏ 1–3, Rừng 1–3 |
| Khe hở ≤ 2 ô | rìa vực có đá vụn | gió hú | Bước Tro | Mỏ 2 (2-4), Rừng 2 |
| Vực có vòng móc | vòng sắt gắn vách bên kia | xích lách cách khi tới gần | Móc Xích | Mỏ 2–3, Rừng 2–3 |
| Hố tro sâu / đầm nhựa | ô đen sủi bọt cam / nâu bóng | lục bục | Cầu Than | Mỏ 3 (3-5), Rừng 2–3 |
| Tường nứt | vệt nứt cam mờ trên đá | — | Nổ Than | mọi tầng |
| Tường ảo / công tắc ẩn | không thấy; Mắt Lửa hiện viền vàng | ngân nhỏ khi Mắt Lửa sáng | Mắt Lửa | Mỏ 2 (2-6), Mỏ 3 (3-10); Rừng 2 |
| Rễ khô chắn lối | bụi rễ đen khô | răng rắc | Đuốc Gốc (hoặc Vòng Lửa đứng sát 3 s) | Rừng 1–3, Mỏ 2 (2-9) |

Quy tắc: lối **chính** để qua mỗi tầng tới mini-boss và boss **không** cần kỹ năng mở sau tầng đó. Kỹ năng chỉ mở **phòng bí mật, lối tắt, rương, vật phẩm cốt truyện**, và quay lại tầng cũ thì có thêm thứ để lấy.

## 5. Thứ tự mở dự kiến

Ngày dự kiến theo [UNLOCKS.md](UNLOCKS.md); chỗ dùng cụ thể ở [MINE_LEVEL_DESIGN.md](MINE_LEVEL_DESIGN.md) mục 5–6.

1. Nổ Than (lửa 2, ngày 2) → vách nứt 1-5 → phòng bí mật 1-S
2. Bước Tro (mini-boss tầng 1, ngày 3) → màn tro 1-9 → 1-11, 3-9 → 3-11; khe hở 2-4
3. Mắt Lửa (phòng 1-S, ngày 3) → tường ảo 2-6 → phòng bí mật 2-S; công tắc ẩn 3-10
4. Móc Xích (phòng 2-S, ngày 5) → vực 3-4 → phòng bí mật 3-S
5. Đỡ Lửa (Quản Đốc, ngày 8)
6. Đuốc Gốc (nhiệm vụ Đường Tro, ngày 11) → rễ khô Rừng 1; quay lại Mỏ: rễ khô 2-9
7. Cầu Than (lửa 5, ngày 11) → đầm nhựa Rừng 2; quay lại Mỏ: hố tro 3-5
8. Vết Than (Thợ Mỏ Già mốc 2, ngày 13), Vòng Lửa (Lão Gạc, ngày 14), Hơi Ấm Lan (lửa 6, ngày 14)

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: thanh Hơi Ấm, 3 ô, 10 kỹ năng, chướng ngại theo kỹ năng |
