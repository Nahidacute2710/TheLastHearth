# NAMES IN THE ASH — Mở khóa dần (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). "Ngày 1 chỉ Súp Nấm + Cuốc Chim; chưa biết thì ẩn hẳn; công thức từ cuộn/khách/boss; vũ khí từ bản vẽ → Lò Rèn; giá vũ khí chỉ để chọn" là **✅ ĐÃ CHỐT**. Ngày và phút là 🧪, sẽ đo bằng bot ở C4.

## 1. Luật hiển thị

- **Ẩn hẳn** những gì chưa biết: không có dòng "???", ô khóa, hay bóng mờ.
  - Bếp: chỉ hiện món đã có công thức.
  - Lò Rèn: chỉ hiện vũ khí đã có bản vẽ (chưa rèn) hoặc đã rèn (nâng cấp). Lò Rèn **chỉ xuất hiện trong quán từ lửa cấp 2**.
  - Giá vũ khí: chỉ hiện vũ khí đã rèn. Ngày 1 chỉ có Cuốc Chim (giá vẫn ở đó, 1 ô).
  - Bàn Thờ Lửa (chọn kỹ năng): chỉ xuất hiện sau Tàn Lửa đầu tiên; chỉ hiện ô kỹ năng đã có ít nhất 1 kỹ năng.
  - **Thanh Hơi Ấm** trên HUD: chỉ hiện sau Tàn Lửa đầu tiên.
  - Bảng bản đồ: chỉ hiện khu đã biết. Tàn Tích **ẩn hẳn** (thay cho dòng "chưa mở" hiện tại).
  - Sổ Ký Ức: xuất hiện ở quán khi nhặt đồ cốt truyện đầu tiên.
  - Lửa cấp 6–7 cần Gỗ Tro: dòng chi phí gỗ chỉ hiện khi đã mở Rừng Tro (như hiện nay).
- Khi mở khóa: **thông báo nhỏ** (toast) "Công thức mới: Xiên Cánh Dơi" + biểu tượng chấm sáng trên đồ vật trong quán có thứ mới (bếp, lò rèn, giá, bàn thờ) tới khi mở xem.

### 1b. Đã làm ở C4.1 (2026-12-12)

- Lớp `Unlocks` (`scripts/core/unlocks.gd`): cuộn công thức = cờ thế giới `recipe_<id>` (`RecipeData.unlock_flag`), bản vẽ = `blueprint_<id>` (`WeaponData.blueprint_flag`), cho bởi rương / mini-boss qua `WorldProp.give_grants`. Món còn khóa (Lẩu Than trước Quản Đốc, Hầm Thịt Sói trước Lão Gạc) giờ **ẩn hẳn**.
- Vũ khí mới **rèn ở Lò Rèn** từ bản vẽ (`GameState.craft_weapon`; Dao Phay 60 vàng + 6 Than Hồng, Búa 120 + 12, Rìu 100 + 10 + 6 Gỗ Tro 🧪, Rìu không cần bản vẽ, mở theo Rừng Tro). Giá vũ khí chỉ chọn vũ khí đã rèn; bỏ hẳn nút mua.
- Lò Rèn hiện từ lửa cấp 2; lửa cấp 2 dạy **Nổ Than** (`HearthLevelData.grants_skill`). Thanh Hơi Ấm chỉ vẽ khi đã có kỹ năng.
- Dấu lấp lánh `NewMarker` (cờ `new_recipe` / `new_blueprint` / `new_skill`) trên bếp, lò rèn, bàn thờ; mở bảng thì tắt. Bảng bản đồ chỉ liệt kê khu đã mở.

## 2. Bảng mở khóa theo nhịp chơi

Giả định 🧪: một ngày = 1 chuyến 7–10 phút + 2–3 phút ở quán ≈ **10–12 phút**. Cột "Chuyến" đếm chuyến xuống hầm.

| Ngày | Phút (khoảng) | Chuyến | Mới mở | Nguồn |
|---|---|---|---|---|
| 1 | 0–12 | 1 | Cảnh mở đầu, **Súp Nấm**, **Cuốc Chim** (combo + Bổ Giáp), Mỏ tầng 1 (1-1…1-9), Lữ Khách | khởi đầu |
| 1→2 | ~12 | — | **Lửa cấp 2** (lần đầu nhóm) → **Lò Rèn**, **Tàn Lửa Nổ Than**, Thợ Mỏ Già | cấp lửa |
| 2 | 12–24 | 2 | **Bàn thờ** tầng 1, câu đố Đèn Ca (1-4) → Chìa Đồng Nhỏ → **Bản vẽ Dao Phay** (1-7); **Xiên Cánh Dơi** (rương 1-5); Sổ Ca trang 1 → **Sổ Ký Ức** | rương, câu đố |
| 3 | 24–36 | 3 | Rèn **Dao Phay**; mini-boss **Đốc Công** → **Bước Tro** + Chìa Đồng; quay lại 1-11; **1-S** bằng Nổ Than → **Mắt Lửa** | mini-boss, phòng bí mật |
| 4 | 36–48 | 4 | **Mỏ tầng 2**, thang máy 2-1; **Trà Rêu Sáng** (2-3); câu đố xe goòng; **lửa cấp 3** | khám phá |
| 5 | 48–60 | 5 | câu đố van → **Bánh Rêu** (2-8); **2-S** bằng Mắt Lửa → **Móc Xích**; Lữ Khách mốc 2 | phòng bí mật |
| 6 | 60–72 | 6 | mini-boss **Kẻ Phá Đá Rỗng** → **Bản vẽ Búa** + **Chìa Sắt**; **lửa cấp 4** → Người Đưa Thư + nhiệm vụ Túi Thư; mở cầu thang 2-13 → tiếng "ĐÀO TIẾP!" → **Hết bản demo** | mini-boss, cấp lửa |
| 7 | 72–84 | 7 | Rèn **Búa**; **Mỏ tầng 3**; mini-boss **Bọ Mẹ Than** → Mảnh Ký Ức Mỏ 2; **3-S** bằng Móc Xích → Di vật Ysolde | khám phá |
| 8 | 84–100 | 8–9 | câu đố huy hiệu → Bùa Đổi Lời; **Mảnh Ký Ức Mỏ 1**; **Quản Đốc Rỗng** → **Đỡ Lửa**, **Lẩu Than Hồng**, Mảnh Ký Ức Mỏ 3 (bản đầy đủ) | boss |
| 9 | ~100–112 | 10 | **Rừng Tro tầng 1**, Thợ Săn Tro, Sương Tro + Đèn Lồng | sau demo |
| 10 | ~112–124 | 11 | câu đố đèn lồng → **Bản vẽ Rìu**; **Bánh Quả Mọng Đêm** (Thợ Săn mốc 1); mini-boss Sói Đầu Đàn | |
| 11 | ~124–136 | 12 | nhiệm vụ Đường Tro xong → **Đuốc Gốc**; phòng bí mật rừng 1; **lửa cấp 5** → **Cầu Than** | |
| 12 | ~136–148 | 13 | Rừng tầng 2, **Thịt Phết Nhựa** (rương), Gốc Rễ Cổ Thụ; quay lại Mỏ: chỗ cần Đuốc Gốc / Cầu Than (mục 4) | |
| 13 | ~148–160 | 14 | Rừng tầng 3, Mẹ Đốm Tro; Thợ Mỏ Già mốc 2 → **Vết Than** | |
| 14 | ~160–175 | 15–16 | **Lão Gạc Tro** → **Vòng Lửa**, **Hầm Thịt Sói Hun Khói**; **lửa cấp 6** → phòng trọ, **Hơi Ấm Lan** | boss, cấp lửa |
| 15+ | 175+ | | lửa cấp 7, Đêm Lửa Lớn, nâng cấp vũ khí, Lời Thì Thầm còn lại, Tàn Tích (sau này) | |

- **Kiểm tra mục tiêu "mỗi 1–2 chuyến có thứ mới":** chuyến 1–16 chuyến nào cũng có ít nhất 1 dòng ở bảng. Chuyến 9 (đánh lại Quản Đốc nếu thua) là chỗ duy nhất có thể "không có gì mới"; bù bằng Lời Thì Thầm mới ở bàn thờ tầng 3.
- **Lời Thì Thầm:** bộ đầu 5 lời mở từ ngày 2; mỗi Tàn Lửa / vũ khí mới thêm 1–2 lời hợp với nó vào bàn thờ (xem [BLESSINGS.md](BLESSINGS.md) mục 3).

> **Demo (✅ chốt 2026-12-11)** dừng ở cuối ngày 6 (mục tiêu 45–70 phút, nhịp thực tế đo bằng bot ở C4). Ngày 7 trở đi là bản đầy đủ.

## 3. Bảng theo loại

### 3.1 Món ăn (8)

| Món | Nguồn | Khi nào |
|---|---|---|
| Súp Nấm | khởi đầu | ngày 1 |
| Xiên Cánh Dơi | cuộn ở rương thường 1-5 | ngày 2 |
| Trà Rêu Sáng | cuộn ở rương thường 2-3 | ngày 4 |
| Bánh Rêu | cuộn ở rương khóa 2-8 | ngày 5 |
| Lẩu Than Hồng | rơi từ Quản Đốc Rỗng (lần đầu) | ngày 8 |
| Bánh Quả Mọng Đêm | Thợ Săn Tro mốc thân thiết 1 | ngày 10 |
| Thịt Phết Nhựa | cuộn ở rương Rừng tầng 2 | ngày 12 |
| Hầm Thịt Sói Hun Khói | rơi từ Lão Gạc Tro (giữ như hiện nay) | ngày 14 |

> Nguồn từ khách thân thiết: hiện chỉ có Thợ Săn. Đề xuất các mốc quà khác của khách giữ nguyên quà hiện có (nguyên liệu, giảm giá Lò Rèn), riêng **Thợ Mỏ Già mốc 2** đổi thành Tàn Lửa Vết Than.

### 3.2 Vũ khí (4)

| Vũ khí | Bản vẽ ở | Rèn | Ngày |
|---|---|---|---|
| Cuốc Chim | có sẵn | — | 1 |
| Dao Phay Bếp | rương khóa 1-7 | 60 vàng + 6 Than Hồng | 2–3 |
| Búa Thợ Rèn | Kẻ Phá Đá Rỗng (2-11) | 120 vàng + 12 Than Hồng | 6–7 |
| Rìu Tiều Phu | rương sau câu đố đèn lồng, Rừng tầng 1 | 100 vàng + 10 Than + 6 Gỗ Tro | 10 |

### 3.3 Kỹ năng Tàn Lửa (10)

Xem [SKILLS.md](SKILLS.md) mục 5. Tóm tắt theo ngày: Nổ Than (2), Bước Tro (3), Mắt Lửa (3), Móc Xích (5), Đỡ Lửa (8), Đuốc Gốc (11), Cầu Than (11), Vết Than (13), Vòng Lửa (14), Hơi Ấm Lan (14).

### 3.4 Khu và tầng

| Khu / tầng | Mở bằng | Ngày |
|---|---|---|
| Mỏ tầng 1 | khởi đầu | 1 |
| Mỏ tầng 2 | Chìa Đồng (Đốc Công) | 3–4 |
| Mỏ tầng 3 | cầu thang 2-13 (không khóa); **cửa boss** cần Chìa Sắt (Kẻ Phá Đá Rỗng) | 6–7 |
| Rừng Tro tầng 1 | hạ Quản Đốc lần đầu (giữ luật hiện có) | 9 |
| Rừng tầng 2 / 3 | chìa từ mini-boss tầng trước | 12 / 13 |
| Tàn Tích | ẩn, sau này | — |

### 3.5 Khách và tiện ích quán

| Thứ | Mở bằng | Ngày |
|---|---|---|
| Lữ Khách | khởi đầu | 1 |
| Lò Rèn, Thợ Mỏ Già | lửa cấp 2 | 1→2 |
| Sổ Ký Ức | đồ cốt truyện đầu tiên | 2 |
| Bàn Thờ Lửa | Tàn Lửa đầu tiên | 2 |
| Người Đưa Thư | lửa cấp 4 | 6 |
| Thợ Săn Tro | mở Rừng Tro | 9 |
| Phòng trọ | lửa cấp 6 | 14 |
| Đêm Lửa Lớn | lửa cấp 7 | 15+ |

## 4. Nhịp mở theo chi phí lửa

- Giữ chi phí lửa hiện tại (`ECONOMY_BALANCING.md`) làm điểm xuất phát. Mục tiêu nhịp: cấp 2 cuối ngày 1, cấp 3 ngày 4, cấp 4 ngày 6, cấp 5 ngày 11, cấp 6 ngày 14. Do chuyến dài hơn và tài nguyên cố định theo ngày, **C4 phải cân bằng lại** bằng bot.
- Không có thứ nào chỉ mua được bằng vàng ngoài lửa, rèn, nâng cấp, Đêm Lửa Lớn (giữ chỗ tiêu vàng).

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: luật ẩn hẳn, bảng mở khóa theo ngày/phút, nguồn món/vũ khí/kỹ năng/khu |
| 2026-12-12 | 0.2 | C4.1 làm xong: mục 1b |
