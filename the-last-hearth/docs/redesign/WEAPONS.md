# NAMES IN THE ASH — Vũ khí (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). Khung cơ chế (bỏ tụ lực chung, thêm `special`, 4 lối đánh) là **✅ ĐÃ CHỐT** bởi chủ dự án ngày 2026-12-11; mọi con số là 🧪.
> Đọc cùng: `SKILLS.md` (thanh Hơi Ấm, ô kỹ năng), `BOSSES.md` (vũ khí nào phá cơ chế nào), `UNLOCKS.md` (khi nào có từng vũ khí).

## 1. Nguyên tắc

- **Bỏ tụ lực chung.** Giữ chuột trái chỉ còn ý nghĩa với Búa Thợ Rèn.
- **Action mới `special`**: chuột phải, đổi phím được trong Cài đặt, tay cầm: nút vai phải (RB). Mỗi vũ khí một đòn đặc biệt, có cooldown riêng, **không tốn Hơi Ấm** (Hơi Ấm dành cho kỹ năng). Đánh trúng bằng đòn đặc biệt vẫn nạp Hơi Ấm như đòn thường.
- Mỗi vũ khí **giỏi với một kiểu quái** và kém rõ với kiểu khác. Không có vũ khí "tốt nhất"; người chơi đổi vũ khí ở giá theo tầng/boss định đi.
- Đơn vị: máu Maren 5 ô (như hiện tại). Sát thương là số nguyên. Thời gian là giây ở 60 fps. Tầm (reach) tính từ tâm Maren tới tâm vùng đánh, bán kính vùng đánh ghi riêng.
- Mỗi nhát chia 3 đoạn: **lấy đà** (startup, chưa gây sát thương), **trúng** (active), **thu** (recovery, chưa đánh tiếp được trừ khi nối combo). Né (Space) hủy được đoạn thu, không hủy được đoạn lấy đà, trừ Dao Phay.
- **Giáp** (super armor) của quái và boss: khi còn giáp, đòn thường không làm khựng/đẩy lùi. Chỉ một số đòn phá giáp (bảng mục 6).

## 2. Bảng tóm tắt

| Vũ khí | Vai trò | Giỏi với | Kém với | Đặc biệt (chuột phải) | Có từ |
|---|---|---|---|---|---|
| Cuốc Chim | cân bằng, phá giáp | quái trâu có giáp: Bọ Giáp Than, Gốc Rễ Rỗng, giáp boss | bầy nhanh (Dơi Tro) | **Bổ Giáp** | ngày 1 |
| Dao Phay Bếp | rất nhanh, đánh lén | quái giữ khoảng cách và bầy yếu: Kẻ Ném Đá Rỗng, Dơi Tro, Đốm Tro | quái có giáp (chỉ gây 1) | **Ném Dao Rồi Gọi Về** | bản vẽ Mỏ tầng 1 |
| Búa Thợ Rèn | chậm, nặng, tụ lực 3 cấp | đám đông chậm và mục tiêu đứng yên: Thợ Mỏ Rỗng, Gốc Rễ Rỗng | quái nhanh né được (Sói, Dơi) | **Nện Đất** | bản vẽ Mỏ tầng 2 |
| Rìu Tiều Phu | giữ nhịp, bao vây | bầy vây sườn: Sói Tro, nhóm Thợ Mỏ | quái bay xa, quái đánh từ xa | **Xoay Rìu** | bản vẽ Rừng Tro tầng 1 |

## 3. Bộ đòn chi tiết (🧪 toàn bộ)

### 3.1 Cuốc Chim — "Người thợ"

Combo 3 nhát. Bấm trong **cửa sổ nối 0,45 s** sau đoạn trúng thì sang nhát kế; bấm muộn hơn thì quay về nhát 1.

| Nhát | Lấy đà | Trúng | Thu | Tầm / bán kính | Sát thương | Đẩy lùi | Ghi chú |
|---|---|---|---|---|---|---|---|
| 1 — bổ ngang | 0,10 | 0,08 | 0,18 | 14 / 11 | 2 | 140 | |
| 2 — bổ ngược | 0,10 | 0,08 | 0,18 | 14 / 11 | 2 | 140 | |
| 3 — bổ xuống | 0,18 | 0,10 | 0,30 | 16 / 13 | 3 | 260 | khựng cả quái có giáp 0,15 s (không làm choáng) |

- Đào vỉa than: 2 / nhát (nhát 3: 3).
- **Đặc biệt — Bổ Giáp:** giơ cuốc qua đầu (lấy đà **0,2 s** — sửa 2026-12-12 từ 0,35 s sau chơi thử, ánh cam ở mũi cuốc + tiếng kim loại rít), bổ xuống phía trước tầm 18, bán kính 12. Sát thương 3. Dùng được giữa đoạn thu của nhát thường (hủy đoạn thu) và có bộ nhớ bấm 0,2 s; trúng có hit-stop 0,08 s (nhát thường 0,05 s) và hình quái có giáp rung nhẹ 0,2 s (không rung màn hình).
  - Quái **có giáp** trúng đòn: **mất giáp 4 s** (viền giáp vỡ, tiếng "cạch"), **choáng 1,2 s**.
  - Boss: trúng vào **chỗ yếu đang mở** của cơ chế vòng lặp (lò than của Quản Đốc, gạc tắt của Lão Gạc) thì tính là "đập lò/phá gạc" thành công (xem `BOSSES.md`). Trúng boss lúc khác: chỉ 3 sát thương + mất giáp 1,5 s.
  - Cooldown **6 s**. Lấy đà bị trúng đòn thì hủy và tính cooldown 2 s.
- Né hủy được đoạn thu của mọi nhát.

### 3.2 Dao Phay Bếp — "Người đầu bếp"

Chuỗi 4 nhát liên tục, không cần nhịp: giữ chuột trái là chém liên tục.

| Nhát | Lấy đà | Trúng | Thu | Tầm / bán kính | Sát thương | Đẩy lùi |
|---|---|---|---|---|---|---|
| 1–4 | 0,05 | 0,05 | 0,10 | 11 / 8 | 1 | 60 |

- **Đánh lén:** trúng quái từ **sau lưng** (Maren ở trong nón 120° phía sau hướng quái đang nhìn) thì **luôn chí mạng: +2 sát thương** (tổng 3), chớp trắng + tiếng "xoẹt" riêng (đã có SFX chí mạng từ B0). Đánh trước mặt không có chí mạng ngẫu nhiên nữa.
- Quái có giáp: dao chỉ gây 1, không chí mạng (giáp che lưng).
- Né của Dao Phay ngắn hơn 20 % nhưng hồi nhanh hơn (0,45 s thay vì 0,6 s), và **hủy được cả đoạn lấy đà** để lách ra sau lưng quái.
- Đào vỉa: 1 / nhát (đào chậm, như hiện tại).
- **Đặc biệt — Ném Dao Rồi Gọi Về:** ném dao về hướng chuột, bay 260 px/s, xa tối đa 120 px, **xuyên** mọi quái trên đường (1 sát thương mỗi quái, đánh lén thì 3). Hết tầm hoặc chạm tường thì dừng 0,2 s rồi **tự bay về tay** Maren, chém lần nữa mọi quái trên đường về. Bấm chuột phải lần 2 khi dao đang bay để gọi về sớm.
  - Khi dao không ở trong tay: **không đánh thường được**, nhưng chạy nhanh hơn 10 %.
  - Dao bay **cắt được dây cháy chậm** (mini-boss Kẻ Phá Đá Rỗng), **hạ Đốm Tro từ xa trước khi nó nổ**, và **bắn rơi** đá ném của Kẻ Ném Đá.
  - Cooldown **3 s** tính từ lúc dao về tay.

### 3.3 Búa Thợ Rèn — "Người thợ rèn"

Đòn thường một nhát nặng. **Chỉ Búa có tụ lực**, 3 cấp.

| Đòn | Lấy đà | Trúng | Thu | Tầm / bán kính | Sát thương | Đẩy lùi | Ghi chú |
|---|---|---|---|---|---|---|---|
| Nện thường | 0,30 | 0,12 | 0,40 | 16 / 15 | 4 | 300 | |
| Tụ cấp 1 (giữ ≥ 0,5 s) | — | 0,12 | 0,45 | 17 / 18 | 6 | 380 | |
| Tụ cấp 2 (giữ ≥ 1,0 s) | — | 0,12 | 0,50 | 18 / 21 | 8 | 450 | phá giáp 2 s |
| Tụ cấp 3 (giữ ≥ 1,6 s) | — | 0,14 | 0,60 | 19 / 24 | 11 | 520 | phá giáp 3 s + choáng 1,5 s |

- Khi đang giữ: đi chậm còn 35 %. Mỗi cấp có tiếng "keng" cao dần và vòng sáng trên búa (cấp 1 vàng, cấp 2 cam, cấp 3 đỏ + rung sprite, **không rung màn hình**). Giữ quá 2,4 s thì tự nện ở cấp 3.
- Bị trúng đòn khi đang giữ: mất tụ lực (rơi về cấp 0) nhưng không bị khựng nếu đang ở cấp 3.
- Đào vỉa: 3 / nhát, tụ cấp 2 trở lên phá vỉa ngay.
- **Đặc biệt — Nện Đất:** lấy đà 0,5 s (búa giơ cao, vòng tròn đỏ trên đất), nện xuống tạo **sóng chấn hình vòng** lan từ 0 tới bán kính 48 px trong 0,25 s. Sát thương 3, đẩy mọi quái ra ngoài, **làm rơi đạn đá** trong vòng. Trong suốt lấy đà và đoạn trúng, Maren **không bị ngắt đòn** (vẫn mất máu). Cooldown **7 s**.

### 3.4 Rìu Tiều Phu — "Người giữ nhịp"

Combo 3 nhát **theo nhịp**: nhát kế phải bấm trong **cửa sổ nhịp 0,30–0,80 s** sau nhát trước. Bấm sớm hơn 0,30 s là "vồ vập": nhát đó thành nhát 1 và có thêm 0,1 s thu. Nhịp đúng có tiếng "cốc" nhỏ ở nhát 2 và tiếng gỗ vỡ ở nhát 3.

| Nhát | Lấy đà | Trúng | Thu | Tầm / bán kính | Sát thương | Đẩy lùi | Ghi chú |
|---|---|---|---|---|---|---|---|
| 1 | 0,12 | 0,10 | 0,16 | 14 / 12 | 2 | 170 | |
| 2 | 0,12 | 0,10 | 0,16 | 14 / 12 | 2 | 170 | |
| 3 — chém vòng nửa | 0,16 | 0,12 | 0,28 | 15 / 16, cung 200° | 4 | 290 | trúng nhiều quái hai bên |

- Chặt thân cây: 4 / nhát (như R3). Đào vỉa: 1.
- **Đặc biệt — Xoay Rìu:** **giữ** chuột phải để xoay quanh mình: mỗi 0,25 s gây 1 sát thương cho mọi quái trong bán kính 22 px, đẩy nhẹ ra ngoài. Đi chậm còn 40 %. Xoay tối đa 2,5 s; thả ra thì dừng và đứng loạng choạng 0,3 s. Cooldown **8 s** tính từ lúc thả. Xoay chặn được Sói Tro vồ vào (Sói đang vồ chạm vào vòng xoay thì bị hất ngược và choáng 0,8 s).

## 4. Vũ khí nào hợp quái nào

| Quái | Vũ khí hợp nhất | Vì sao |
|---|---|---|
| Thợ Mỏ Rỗng (đám chậm) | Búa (Nện Đất), Rìu | đám đông chậm, đứng gần nhau |
| Dơi Tro (bầy, lượn) | Dao Phay | dao ném xuyên cả bầy; nhát nhanh bắt kịp |
| Kẻ Ném Đá Rỗng (giữ khoảng cách) | Dao Phay | ném dao bắn rơi đá và đuổi kịp khi nó lùi |
| Bọ Giáp Than (trâu, có giáp) | Cuốc Chim | Bổ Giáp làm mất giáp + choáng, nhát 3 khựng được |
| Sói Tro (đàn, vây sườn) | Rìu | nhát 3 chém vòng, Xoay Rìu hất cú vồ |
| Gốc Rễ Rỗng (đứng yên, nhiều máu, có giáp) | Búa (tụ cấp 3), Cuốc | đứng yên cho thời gian tụ; giáp cần phá |
| Đốm Tro (tự nổ) | Dao Phay | hạ từ xa trước khi nổ |

## 5. Nâng cấp ở Lò Rèn

Lò Rèn có 2 việc: **chế tạo** vũ khí từ bản vẽ, và **rèn** 3 cấp theo chất riêng của từng vũ khí (thay cho các nâng cấp chung chung hiện có). Giá 🧪, đặt sao cho rèn hết một vũ khí ≈ 3–4 ngày thu nhập ở thời điểm có vũ khí đó.

| Vũ khí | Chế tạo | Rèn 1 | Rèn 2 | Rèn 3 |
|---|---|---|---|---|
| Cuốc Chim | có sẵn | **Lưỡi Tôi**: nhát 3 +1 sát thương (40 vàng, 8 than) | **Cán Ngắn**: Bổ Giáp cooldown 6 → 4,5 s (90, 16) | **Vết Nứt**: quái vừa bị Bổ Giáp nhận +50 % sát thương từ 3 nhát kế (150, 24) |
| Dao Phay Bếp | 60 vàng, 6 than | **Mài Bén**: đánh lén +1 nữa (45, 8) | **Dây Buộc**: ném xa 120 → 160 px, dao về nhanh hơn 30 % (90, 16) | **Bếp Trưởng**: hạ quái bằng đòn đánh lén thì hồi ngay cooldown ném (150, 24) |
| Búa Thợ Rèn | 120 vàng, 12 than | **Cán Sắt**: thời gian tụ mỗi cấp −15 % (60, 12) | **Đe Vọng**: Nện Đất bán kính 48 → 64 (110, 20) | **Than Nung**: tụ cấp 3 để lại vùng than cháy 2 s (1 sát thương/0,5 s) (170, 30) |
| Rìu Tiều Phu | 100 vàng, 10 than, 6 Gỗ Tro | **Nhịp Chắc**: cửa sổ nhịp 0,30–0,80 → 0,25–0,95 s (60, 12, 4 gỗ) | **Chân Vững**: đi được 60 % khi xoay, xoay tối đa 3,5 s (120, 22, 8 gỗ) | **Mùn Cưa**: nhát 3 trúng ≥ 2 quái thì +10 Hơi Ấm (180, 32, 12 gỗ) |

- Cấp rèn vẫn cần cấp Ngọn Lửa tối thiểu (rèn 1: lửa 2, rèn 2: lửa 3, rèn 3: lửa 4) để nhịp không vỡ.
- Rèn chỉ hiện ở Lò Rèn khi đã có vũ khí. Vũ khí chưa có bản vẽ **không hiện** ở đâu cả (UNLOCKS mục 1).

## 6. Giáp và các đòn phá giáp

| Đòn | Hiệu ứng lên giáp |
|---|---|
| Cuốc — Bổ Giáp | mất giáp 4 s + choáng 1,2 s (boss: 1,5 s, hoặc phá cơ chế nếu trúng chỗ yếu) |
| Cuốc — nhát 3 | khựng 0,15 s, không mất giáp |
| Búa — tụ cấp 2 / 3 | mất giáp 2 s / 3 s (+ choáng 1,5 s ở cấp 3) |
| Búa — Nện Đất | không phá giáp, chỉ đẩy quái không giáp |
| Kỹ năng Đỡ Lửa thành công | choáng 1,5 s cả quái có giáp (SKILLS.md) |
| Dao, Rìu | không phá giáp |

## 7. Bản vẽ nằm ở đâu

| Vũ khí | Bản vẽ | Chỗ | Điều kiện |
|---|---|---|---|
| Cuốc Chim | — | có sẵn từ cảnh mở đầu (giá vũ khí) | |
| Dao Phay Bếp | Bản vẽ "Dao Bếp Quán Cũ" | **Mỏ tầng 1, rương khóa phòng 1-7** (chìa nhỏ từ giải đố đèn phòng 1-4) | ngày 2–3 |
| Búa Thợ Rèn | Bản vẽ "Búa Lò Vael" | **Mỏ tầng 2, rơi từ mini-boss Kẻ Phá Đá Rỗng Rỗng** | ngày 5–6 |
| Rìu Tiều Phu | Bản vẽ "Rìu Người Giữ Rừng" | **Rừng Tro tầng 1, rương sau giải đố đèn lồng** | sau demo |

Giá vũ khí ở quán **chỉ để chọn vũ khí mang theo** (không bán gì).

## 8. Ảnh hưởng tới code hiện tại (tóm tắt, chi tiết ở `MIGRATION.md`)

- `WeaponData`: bỏ các trường `charge_*` chung, thêm `combo: Array[AttackStep]`, `special: SpecialData`, `charge_levels` (chỉ Búa), `backstab_bonus`, `rhythm_window`.
- `player_attack.gd`: viết lại thành máy trạng thái combo; tách `special` ra node riêng mỗi loại (`ArmorBreak`, `ThrownCleaver`, `GroundSlam`, `AxeSpin`).
- Input mới: `special` (chuột phải). Cần chủ dự án duyệt sửa `project.godot` ở C1.

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: bản đầu, 4 vũ khí với combo, đặc biệt, rèn theo chất riêng, bản vẽ |
