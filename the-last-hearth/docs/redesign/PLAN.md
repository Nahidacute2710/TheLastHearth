# NAMES IN THE ASH — Kế hoạch cải tổ C1 → C5

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). Làm theo quy trình checkpoint (`.claude/skills/checkpoint/SKILL.md`): mỗi mốc 1 commit kèm test, kiểm tra headless, bot quick trước khi merge, DECISION_LOG cho số 🧪.
> Đơn vị ước lượng: **S** ≈ nửa phiên làm việc, **M** ≈ 1 phiên, **L** ≈ 2 phiên (một phiên ≈ một lô như Rừng Tro R1). Art vẫn là placeholder phân biệt bằng hình + màu; mọi asset mới có spec trong `ASSET_GUIDELINES.md`.

## 1. Thứ tự và lý do

1. **C1 Lõi chiến đấu** trước: vũ khí và kỹ năng là thứ người chơi cảm nhận đầu tiên, và boss/bản đồ mới dựa vào `special`, giáp, choáng, Hơi Ấm.
2. **C2 Bản đồ Mỏ cố định** sau: cần kỹ năng (để đặt chướng ngại) và cần lưu trạng thái thế giới.
3. **C3 Boss + mini-boss Mỏ**: cần bản đồ (phòng boss, chìa) và lõi chiến đấu.
4. **C4 Mở khóa + kinh tế + cốt truyện**: khi đã có đủ nội dung để rải; cân bằng lại nhịp bằng bot.
5. **C5 Rừng Tro**: làm lại theo chuẩn mới, sau khi Mỏ đã chứng minh công thức.

## 2. Các mốc

### C1 — Lõi chiến đấu (L + L)

| Mốc | Nội dung | Cỡ |
|---|---|---|
| C1.1 | Input mới (`special`, 3 phím kỹ năng; **cần duyệt sửa `project.godot`**), đổi phím trong Cài đặt; save v2 + màn "phiên bản cũ" | S |
| C1.2 | `AttackStep` + combo theo bước, né hủy hồi chiêu; Cuốc Chim combo + **Bổ Giáp**; trạng thái mất giáp/choáng dùng chung cho quái | M |
| C1.3 | Dao Phay (chuỗi nhanh, đánh sau lưng, **ném và gọi về**), Búa (tụ 3 cấp, **Nện Đất**), Rìu (nhịp, **Xoay Rìu**); bỏ tụ lực chung | L |
| C1.4 | Thanh Hơi Ấm + khung kỹ năng (3 ô, hồi chiêu, Bàn Thờ Lửa ở quán để lắp); 4 kỹ năng đầu: Nổ Than, Bước Tro, Mắt Lửa, Đỡ Lửa | M |
| C1.5 | 6 kỹ năng còn lại (Móc Xích, Cầu Than, Vết Than, Vòng Lửa, Đuốc Gốc, Hơi Ấm Lan) + chướng ngại tương ứng (màn tro, vách nứt, tường ảo, vực móc, hố tro, rễ khô) dạng scene dùng lại | M |
| C1.6 | Phòng thử nghiệm debug (mọi quái + chướng ngại) để kiểm và cho bot quick chạy tạm; HUD; gợi ý lần đầu mới | S |

### C2 — Mỏ cố định (L + M)

| Mốc | Nội dung | Cỡ |
|---|---|---|
| C2.1 | `FloorData`/`RoomData`, `WorldFlags`; `RoomDungeon` đọc tầng cố định; bỏ ghép ngẫu nhiên Mỏ | M |
| C2.2 | Tầng 1 (12 + 1 phòng) vẽ tay bằng placeholder; rương thường/khóa, chìa, cửa một chiều, câu đố Đèn Ca | L |
| C2.3 | Tầng 2 và 3 (25 + 2 phòng), câu đố xe goòng, van hơi, huy hiệu; thang máy | L |
| C2.4 | Mọc lại theo ngày + biến thể nhỏ; test đồ thị mọi biến thể; bot đi theo lộ trình tầng | M |

### C3 — Boss và mini-boss Mỏ (L)

| Mốc | Nội dung | Cỡ |
|---|---|---|
| C3.1 | Khung `BossLoop` / `BossPhase` / `TimedEffect` / đòn giả; tách `hollow_foreman.gd` | M |
| C3.2 | Quản Đốc 3 pha (lò than + thợ mang than, gọi ca, sập trần) | L |
| C3.3 | 3 mini-boss (Đốc Công Xích, Kẻ Phá Đá Rỗng, Bọ Mẹ) + rơi đồ | M |
| C3.4 | Bot đánh boss theo vòng lặp; đo thời gian trận, tỉ lệ thành công mỗi pha; chỉnh số | S |

### C4 — Mở khóa, kinh tế, cốt truyện (L)

| Mốc | Nội dung | Cỡ |
|---|---|---|
| C4.1 | `RecipeBook`, `BlueprintBook`; bếp/lò rèn/giá/bản đồ ẩn hẳn; rèn từ bản vẽ; nâng cấp theo tính cách vũ khí | M |
| C4.2 | Bàn thờ Lời Thì Thầm + 15 lời (`BlessingData`, `RunModifiers`) | M |
| C4.3 | Đồ cốt truyện, Mảnh Ký Ức, Sổ Ký Ức; câu ký ức Tàn Lửa; chữ EN + VI | M |
| C4.4 | Cân bằng lại nhịp (lửa, vàng, than) bằng bot preset `demo`; so với UNLOCKS.md; `ECONOMY_BALANCING.md` | M |
| C4.5 | Báo cáo + danh sách chơi thử demo mới | S |

### C5 — Rừng Tro theo chuẩn mới (L + L)

| Mốc | Nội dung | Cỡ |
|---|---|---|
| C5.1 | 3 tầng rừng vẽ tay, câu đố đèn lồng/dòng nhựa/ánh trăng, lối tắt; bỏ ghép rừng ngẫu nhiên | L |
| C5.2 | 3 mini-boss rừng; Lão Gạc Tro 3 pha (đèn lồng, cây khô, rừng cháy) | L |
| C5.3 | Đồ cốt truyện rừng, Mảnh Ký Ức Rừng; chỗ quay lại Mỏ bằng Đuốc Gốc/Cầu Than; bot preset `forest` mới | M |

**Tổng:** khoảng **11–13 phiên** (C1 ≈ 3, C2 ≈ 3, C3 ≈ 2, C4 ≈ 2, C5 ≈ 3). Có thể làm theo lô như trước (mỗi C một lô, chơi thử ở cuối mỗi C).

## 3. Rủi ro

| Rủi ro | Mức | Giảm thiểu |
|---|---|---|
| **Khối lượng nội dung** (37 phòng Mỏ + ~35 phòng rừng vẽ tay bằng placeholder) | cao | dựng phòng bằng script sinh từ mô tả ASCII/JSON (giống `gen_*_rooms.py` nhưng cố định), chỉnh tay sau; tái dùng "mảnh phòng" |
| Cảm giác đánh chỉ kiểm được bằng tay (headless không thấy) | cao | mỗi C có "15 phút cảm nhận" cho chủ dự án; bot đo được nhịp và tỉ lệ thắng, không đo được "đã tay" |
| Placeholder không đủ để đọc đòn boss (hình + âm) | trung bình | vùng đỏ trên đất + tư thế bằng hình khối + âm riêng từng đòn; đòn giả khác âm. Cân nhắc làm VS-B (PixelLab) cho boss sớm hơn |
| Bot phức tạp lên nhiều (câu đố, kỹ năng, vòng lặp boss) | trung bình | bot đọc lời giải từ dữ liệu; tách `bot_player.gd`; chấp nhận bot quick tạm chạy phạm vi hẹp ở C1 |
| Demo dài hơn nhiều (20–30 → ~90 phút) | trung bình | chốt điểm hết demo (câu hỏi 1); phương án dừng ở tầng 2 |
| Phá save cũ | thấp | đã được phép; màn "phiên bản cũ" + giữ bản sao `save_v1_backup.json` |
| `game_state.gd` (906 dòng) và file boss dài | thấp | tách đối tượng thuần ngay ở mốc đụng tới |
| Sửa `project.godot` (input) | thấp | trình bày ở C1.1, chờ duyệt |

## 4. Câu hỏi đã chốt (chủ dự án 2026-12-11)

> Trả lời: 1 demo dừng sau Kẻ Phá Đá Rỗng + mở cầu thang tầng 3 (45–70 phút, MIGRATION mục 6); 2 đồng ý (25, 40 từ lửa 4); 3 chuột phải + Shift/Q/F, đổi được, **được sửa `project.godot`** thêm 4 action, chưa làm tay cầm nhưng đặt tên action sẵn; 4 đồng ý (gồm vàng dư sau lửa 7); 5 đồng ý; 6 đồng ý; 7 đồng ý; 8 dựng phòng bằng script, **không** làm art boss sớm, placeholder đọc đòn rõ; 9 giữ 260/320 làm điểm xuất phát; 10 duyệt danh sách xóa. Bổ sung: đòn thật/giả khác cả hình (lóe trắng 0,15 s), BOSSES.md mục 1.

Câu hỏi gốc:

1. **Điểm hết demo:** hạ Quản Đốc cuối tầng 3 (~90 phút) hay dừng sau tầng 2 (~45 phút)?
2. **Hơi Ấm:** về 0 sau mỗi chuyến (đề xuất) hay giữ lại một phần?
3. **Phím:** Chuột phải = đặc biệt; Shift/Q/F = 3 kỹ năng (Shift trùng thói quen "chạy" ở nhiều game). Có muốn có tay cầm ngay từ C1 không?
4. **Mọc lại theo ngày + rương không mọc lại:** vàng/than chủ yếu đến từ quái + vỉa mọc lại. Đồng ý để C4 cân lại toàn bộ kinh tế?
5. **Luật chết:** mất túi như cũ; chìa, bản vẽ, công thức, Tàn Lửa, đồ cốt truyện **giữ**. Đồng ý?
6. **Dao ném:** khi dao đang bay Maren **tay không** (+10 % tốc chạy) hay vẫn đánh được yếu hơn?
7. **Đuốc Gốc với đèn lồng Lão Gạc:** cho thắp đèn từ xa (dễ hơn) hay chỉ cho đốt sương?
8. **Lửa cấp 6–7** vẫn cần Gỗ Tro, và vàng vẫn dư sau cấp 7: để C4 xử lý chung?

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: 5 checkpoint, 22 mốc, ước lượng, rủi ro, 8 câu hỏi |
