# NAMES IN THE ASH — Lời Thì Thầm của Lửa (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). "Bàn thờ trong hầm, chọn 1 trong 3, chỉ có tác dụng chuyến đó, khoảng 15 lời hợp vũ khí và kỹ năng" là **✅ ĐÃ CHỐT**. Con số là 🧪.

## 1. Luật

- Mỗi tầng có **1 bàn thờ** (Mỏ: 1-9, 2-6, 3-7). Bấm E: 3 lá lời hiện ra, chọn 1. Mỗi bàn thờ dùng **1 lần mỗi chuyến**, tối đa **3 lời mỗi chuyến**.
- Lời mất khi chuyến kết thúc (về quán hoặc chết). Không có lời vĩnh viễn.
- 3 lá được rút từ **bể lời đã mở**, theo trọng số: lời hợp với **vũ khí đang mang** và **kỹ năng đang lắp** có trọng số ×2. Không ra lời đã có trong chuyến.
- Mỗi lời có **độ hiếm**: Thường (trọng số 3), Hiếm (1). Lá Hiếm có viền vàng.
- **Bùa Đổi Lời** (rương khóa 3-9): mỗi chuyến được đổi lại cả 3 lá ở 1 bàn thờ.
- Câu chữ: mỗi lời là một câu thì thầm ngắn của lửa (giọng người giữ lửa cũ, xem STORY_BIBLE mục 5.1), kèm dòng hiệu ứng rõ ràng.
- Ngày 1: bàn thờ tắt (đá nguội, gợi ý "có gì đó từng cháy ở đây"). Từ ngày 2 bể có 5 lời khởi đầu.

## 2. Danh sách 15 lời

| # | Lời | Hiếm | Hiệu ứng | Hợp với | Mở vào bể |
|---|---|---|---|---|---|
| 1 | **Than Âm Ỉ** | Thường | +1 máu tối đa chuyến này | mọi lối chơi | khởi đầu |
| 2 | **Bước Nhẹ** | Thường | hồi né −25 % | mọi lối chơi | khởi đầu |
| 3 | **Lửa Đói** | Thường | hạ quái +5 Hơi Ấm | kỹ năng | khởi đầu |
| 4 | **Tay Thợ** | Thường | mỗi nhát vào vỉa than thêm +1 sức khai thác; vỉa rơi thêm 1 Than Hồng 25 % | Cuốc | khởi đầu |
| 5 | **Mắt Đêm** | Thường | quái đánh trúng Maren lộ viền 5 s; trong sương thấy xa thêm 30 % | mọi lối chơi, Rừng | khởi đầu |
| 6 | **Vết Nứt Sâu** | Thường | Bổ Giáp: thời gian mất giáp +2 s | Cuốc | có Cuốc + đã hạ Đốc Công |
| 7 | **Lưỡi Ẩn** | Thường | đánh sau lưng: +1 sát thương nữa; Dao ném xuyên thêm 1 lần nảy | Dao | rèn Dao |
| 8 | **Đe Vang** | Thường | Búa tụ cấp 3 và Nện Đất để lại **vòng nóng** 2 s (1 sát thương/0,5 s) | Búa | rèn Búa |
| 9 | **Nhịp Rừng** | Thường | Rìu: cửa sổ nhịp rộng thêm 0,15 s; nhát 3 hồi 2 Hơi Ấm | Rìu | rèn Rìu |
| 10 | **Tro Dưới Chân** | Thường | dùng kỹ năng Di chuyển để lại vệt tro 2 s làm quái chậm 0,6× | Bước Tro, Móc Xích, Cầu Than | có kỹ năng Di chuyển |
| 11 | **Lửa Phản** | Hiếm | Đỡ Lửa thành công: phản sát thương ×2 và hồi 1 máu (1 lần mỗi phòng) | Đỡ Lửa | có Đỡ Lửa |
| 12 | **Tàn Rơi** | Thường | quái có **Vết Than** khi chết nổ nhỏ bán kính 24 (2 sát thương) | Vết Than | có Vết Than |
| 13 | **Lò Nung** | Hiếm | Hơi Ấm tối đa 150; kỹ năng Phép tốn −20 % | Nổ Than, Mắt Lửa, Đuốc Gốc, Hơi Ấm Lan | có 2 kỹ năng Phép |
| 14 | **Hơi Thở Cuối** | Hiếm | lần đầu trong chuyến máu về 0: còn 1 máu, bất tử 1,5 s, Hơi Ấm đầy | mọi lối chơi | hạ Quản Đốc |
| 15 | **Ký Ức Người Giữ Lửa** | Hiếm | đặc biệt của vũ khí hồi nhanh hơn 35 % | mọi vũ khí | phần thưởng rương 3-5 (Cầu Than) |

- Bể ở cuối demo (ngày 8): 1–8, 10, 11, 14 (khoảng 11 lời). Sau Rừng Tro: đủ 15.
- Không có lời nào tăng thẳng sát thương % chung cho mọi thứ: để mỗi lời đẩy người chơi vào một **cách chơi**, không chỉ "mạnh hơn".

### 2b. Đã làm ở C4.2 (2026-12-12)

- `BlessingData` + `BlessingTable` (`data/blessings/`), `RunModifiers` (`scripts/core/run_modifiers.gd`, ở `GameState.blessings`, xóa khi về quán / chết / chơi mới), bàn thờ `SilentAltar` ở 1-9, 2-6, 3-7, bảng `BlessingPanel` (3 lá, lá Hiếm chữ vàng, lá hợp vũ khí/kỹ năng chữ xanh).
- Khác bảng trên 🧪: **Lưỡi Ẩn** phần dao ném = +1 sát thương mỗi lượt bay (dao đã xuyên sẵn, chưa có nảy); **Lửa Phản** hồi máu tối đa 3 lần mỗi chuyến (thay "1 lần mỗi phòng"); **Tàn Rơi**: Vết Than vốn đã nổ khi quái chết, nên lời này làm vụ nổ rộng thêm 12 px và +1 sát thương; **Ký Ức Người Giữ Lửa** mở khi hạ Bọ Mẹ 3-6 (tầng 3 chưa có rương 3-5); **Bùa Đổi Lời** (rương 3-9) để C5 cùng nội dung tầng 3.
- Bot chơi thử ghé bàn thờ còn lửa và lấy lá đầu.

## 3. Ghi chú thiết kế

- **Kết hợp thú vị** (dùng để kiểm tra bể có chiều sâu): Lưỡi Ẩn + Bước Tro (lướt ra sau lưng rồi chém); Đe Vang + Vòng Lửa (vùng khống chế); Lửa Đói + Lò Nung (xả kỹ năng liên tục); Nhịp Rừng + Xoay Rìu.
- Lời hợp boss: Vết Nứt Sâu (lò của Quản Đốc), Lửa Phản (Đỡ Lửa đòn nạp lò), Mắt Đêm (Gạc Rực của Lão Gạc).
- Mở rộng sau: thêm "lời đôi" (cần 2 lời gốc) kiểu Hades, và lời "nguyền" có đổi chác cho chế độ khó tự chọn sau khi xong game (quyết định 7, để sau).

## 4. Ghi chú kỹ thuật

- `BlessingData` (Resource ở `data/blessings/`): `id`, `name_key`, `whisper_key`, `desc_key`, `rarity`, `tags` (weapon/skill), `unlock_condition` (StringName, ví dụ `forged:cleaver`, `skill:fire_parry`, `boss:hollow_foreman`).
- Hiệu ứng áp bằng `RunModifiers` (đối tượng thuần, không node) mà Player/Weapon/Skill đọc; xóa khi kết thúc chuyến. Save **không** lưu lời (chuyến không lưu giữa chừng), chỉ lưu bể đã mở (suy ra từ cờ là đủ).

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: luật bàn thờ, 15 lời, điều kiện mở bể |
| 2026-12-12 | 0.2 | C4.2 làm xong: mục 2b |
