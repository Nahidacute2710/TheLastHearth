# THE LAST HEARTH — Boss và mini-boss (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). Nguyên tắc ở mục 1 là **✅ ĐÃ CHỐT** bởi chủ dự án. Con số là 🧪.

## 1. Nguyên tắc chung

- **Vòng lặp:** mỗi pha có một **cơ chế chạy theo chu kỳ** suốt pha. Mỗi chu kỳ người chơi được một **cửa sổ** để làm thành công. Thành công hay thất bại chỉ tạo **hiệu ứng tạm thời tới chu kỳ sau**. Không có buff/debuff giữ cho cả trận.
- **Nhiều pha:** boss cuối khu có 3 pha, đổi pha ở 70 % và 35 % máu. Mỗi pha **đổi cơ chế vòng lặp và bộ đòn**. Đổi pha có đoạn chuyển 2 s: boss bất tử, đẩy Maren ra, một câu thoại ngắn, căn phòng biến đổi.
- **Bộ đòn:** đòn đơn, **combo 3–5 nhát** có nhịp cố định để học, **đòn giả** (lấy đà rồi khựng 0,4 s, rồi đòn khác hoặc cùng đòn), **kết hợp** đòn với cơ chế (ví dụ lao vào vùng cháy).
- **Đọc đòn:** mọi đòn có **hình** (vùng đỏ trên đất, tư thế bằng khối hình rõ) và **âm** riêng cho từng đòn. Placeholder phải đọc được, không làm art boss sớm (✅ chốt 2026-12-11).
- **Đòn thật và đòn giả phân biệt bằng cả HÌNH lẫn ÂM** (✅ chốt 2026-12-11, áp dụng mọi boss và mini-boss): đòn thật có **tia lóe trắng ở vũ khí 0,35 s trước khi ra đòn** (chủ dự án đổi 0,15 → 0,35 s 🧪 ngày 2026-12-12, tia to và sáng hơn) và tiếng "đinh" cuối lấy đà; đòn giả có cùng tư thế nhưng **không lóe, không "đinh"**.
- **Không rung màn hình** (quyết định 2026-12-10). Cảm giác lực dùng hit-stop, chớp, âm.
- **Cửa phòng boss bị khóa**, chìa lấy từ mini-boss tầng trước (Mỏ: tầng 2). Không đánh boss được ngày 1.
- Thanh máu boss có **vạch pha** (2 vạch dọc). Dưới thanh máu: biểu tượng cơ chế đang chạy (lò, đèn) và đồng hồ vòng tròn của chu kỳ.
- Chết trong trận: về quán, mất túi như luật thường. Mở lại trận từ đầu pha 1 (không lưu pha).

## 2. Quản Đốc Rỗng (boss Mỏ, tầng 3)

> Ngày xưa là người đốc công của vương triều Vael. Hắn đã quên lý do đào, chỉ còn nhớ lệnh "đào sâu nữa". Lò than sau lưng là thứ cuối cùng hắn còn giữ ấm.

- Máu 260 (🧪, đòn thường của Cuốc 2–3). Tốc độ 30. Giáp: có, trừ khi cơ chế làm mất.
- Phòng: 20 × 14 ô. Giữa phòng phía sau boss là **Lò Than Cổ** (gắn với boss bằng xích). Hai bên có **2 cửa hầm** Thợ Mỏ Rỗng chui ra. Trần có **3 đà gỗ nứt** (pha 3).

### 2.1 Đòn dùng chung

| Đòn | Hình | Âm | Lấy đà | Sát thương | Né |
|---|---|---|---|---|---|
| **Nện Xẻng** | vòng đỏ bán kính 40 quanh boss | tiếng xẻng cào đất | 0,8 s | 1 | ra khỏi vòng / né |
| **Húc** | vạch đỏ thẳng dài 140 | tiếng thở hắt + bước chân dồn | 0,7 s | 1 | né ngang |
| **Quét Xích** | quạt 160° phía trước, 56 px | xích rít | 0,6 s | 1 | né ra sau |
| **Combo "Ca Đêm"** (3 nhát) | Quét Xích → Quét Xích ngược → Nện Xẻng | 3 tiếng rít rồi tiếng cào | 0,6 / 0,4 / 0,7 s | 1 mỗi nhát | né theo nhịp tách – tách – dài |
| **Đòn giả "Gọi Ca"** | boss giơ xẻng như Nện Xẻng, **không có tiếng cào**, khựng 0,4 s rồi Húc | — | 0,8 + 0,4 s | 1 | đợi đòn thật |

### 2.2 Pha 1 (100–70 %) — Lò Than

**Vòng lặp "nạp lò"** (sửa sau chơi thử C3, 2026-12-12: pha 1 phải **tự dạy bằng hình**):
1. Trên lò có **thanh nhiên liệu 3 nấc**. Boss đánh bình thường; cứ 3 s một **Thợ Mỏ Mang Than** chui ra từ cửa hầm (chỉ khi số nấc + số thợ đang đi < 3), **vác bao than to trên đầu**, đi chậm về phía lò (máu 3, không đánh trả, viền cam), để lại **vệt chấm mờ** chỉ đường tới lò.
2. Mỗi thợ tới lò: **+1 nấc**. Hạ thợ trên đường: bao than rơi xuống sàn, **không lên nấc**.
3. Đủ 3 nấc: boss lùi về lò, **nạp than** (2,5 s). Lò **nhấp nháy cam**, chữ **"ĐẬP LÒ!"** nhấp nháy trên lò, có **âm báo riêng** (3 tiếng chuông cao). **Cửa sổ thành công** = 2,5 s này. Không đủ nấc thì boss không nạp (đồng hồ vòng lặp chờ).
4. Lần đầu gặp pha 1 trong một save, Maren nghĩ thành tiếng trên đầu: *"Hắn lấy sức từ cái lò đó…"*.
5. Kết quả (cả hai trường hợp thanh nhiên liệu về 0):

| | Cách làm | Hiệu ứng tạm thời (tới chu kỳ sau) |
|---|---|---|
| **Thành công** | đập lò bằng Bổ Giáp, Búa tụ cấp 2+, hoặc 3 nhát thường bất kỳ vào lò; hoặc Đỡ Lửa đòn boss lúc nạp | lò tắt khói đen: boss **mất giáp + choáng 2 s, nhận +50 % sát thương 6 s** |
| **Thất bại** | để boss nạp xong | **Nung Đỏ 8 s**: boss nhanh 1,3×, mỗi Nện Xẻng để lại **vùng cháy** bán kính 24 tồn tại 4 s (1 sát thương khi đứng trong) |

- Đập lò thành công: lò **vỡ tung tia lửa** (vòng sáng + 10 tia), khói đen, thanh về 0.
- Hạ thợ trước khi tới lò làm boss **nạp chậm lại** (không có cửa sổ, nhưng cũng không Nung Đỏ). Đây là nơi Rìu/Búa/Dao tỏa sáng. (Bỏ "nạp nhanh 1,5 s khi thợ tới lò" của bản C3: giờ thợ tới lò = lên nấc.)
- Bộ đòn pha 1: Nện Xẻng, Húc, Quét Xích. Không combo.

### 2.3 Pha 2 (70–35 %) — Thợ Ca Đêm

Chuyển pha: boss gào "CA ĐÊM! ĐÀO TIẾP!", 2 cửa hầm mở rộng, lò bị kéo sát tường (không đập được nữa).

**Vòng lặp "gọi ca"**, chu kỳ **20 s**:
1. Boss gõ xẻng 3 lần vào đe (âm báo), **4 Thợ Mỏ Rỗng** ra từ 2 cửa, đi theo hàng về phía Maren.
2. Trong 8 s sau khi gọi, boss đứng ở bục chỉ huy, **lưng hở** (giáp chỉ che phía trước, có viền giáp sáng ở trước ngực).
3. Kết quả:

| | Cách làm | Hiệu ứng tạm thời |
|---|---|---|
| **Thành công** | hạ cả 4 thợ trong 8 s, **hoặc** đánh vào lưng boss 3 lần (Dao Phay đánh lén là cách nhanh nhất) | boss "quên lệnh": đứng ngơ ngác 3 s, mất giáp; chu kỳ sau chỉ gọi 2 thợ |
| **Thất bại** | còn thợ sống sau 8 s | các thợ còn lại **nhập vào hàng của boss**: boss có thêm combo "Ca Đêm" và Húc 2 lần liền tới chu kỳ sau |

- Bộ đòn pha 2: thêm **Combo Ca Đêm** và **Đòn giả Gọi Ca**.

### 2.4 Pha 3 (35–0 %) — Sập Trần

Chuyển pha: boss đập lò vỡ, ôm một khối than đỏ (Than Gốc giả) vào ngực; trần rung, bụi rơi.

**Vòng lặp "đá rơi"**, chu kỳ **15 s**:
1. Mỗi chu kỳ boss làm **Đập Vách** (lấy đà 1 s, vòng đỏ lớn + tiếng đá kêu): 3 **bóng tròn** hiện trên sàn ở chỗ đà trần nứt, đá rơi sau 2,5 s.
2. **Cửa sổ:** 2,5 s đó, dụ boss **Húc** qua hoặc đứng trong bóng tròn (boss luôn Húc về phía Maren sau Đập Vách).
3. Kết quả:

| | Cách làm | Hiệu ứng tạm thời |
|---|---|---|
| **Thành công** | đá rơi trúng boss | boss **choáng 3 s, mất giáp, nhận ×2 sát thương** trong lúc choáng; khối than trên ngực rơi ra 1 cục (Maren nhặt được: +20 Hơi Ấm) |
| **Thất bại** | đá rơi trượt | đá vỡ thành **3 mảnh đá chắn** trên sàn (vật cản 10 s), boss dùng chúng để nấp và Ném Đá (đạn, 1 sát thương) tới chu kỳ sau. Ném Đá **nhắm vào Maren, đón trước nửa quãng** theo hướng cô đang chạy 🧪; ở pha 3 ném **quạt 3 hòn** (lệch 16°) |

- Bộ đòn pha 3: tất cả đòn trước + **Combo "Đào Sâu" 5 nhát** (Quét – Quét – Nện – Húc – Nện, nhịp 0,5/0,5/0,8/0,7/0,9) + **Đòn giả Húc** (lấy đà Húc, khựng, rồi Nện Xẻng ngay chỗ đứng).
- Hạ boss: than trên ngực tắt, hắn ngồi xuống, nói câu cuối ("…ta đào… để làm gì nhỉ?"). Rơi: **Tàn Lửa Đỡ Lửa**, **Mảnh Ký Ức Mỏ 3**, công thức Lẩu Than Hồng, Than Hồng ×15, chìa thang máy tầng 3 → tầng 1.

## 3. Lão Gạc Tro (boss Rừng Tro, tầng 3) — chi tiết hơn ở C5

> Thần giữ rừng. Khi người ta đốt rừng để chặn tro, nó cố dập lửa bằng chính gạc mình, và lửa ăn vào gạc. Nó vẫn đi tuần, nhưng đã quên mình giữ rừng khỏi cái gì.

- Máu 320 🧪 (C5.2: **290** sau bot boss, xem DECISION_LOG). Phòng: khoảng trống tròn 24 × 18 ô, viền là **6 đèn lồng** cắm trên cột đá (dấu đèn của Ysolde), và **4 cây khô** nghiêng.

| Pha | Vòng lặp | Chu kỳ / cửa sổ | Thành công | Thất bại |
|---|---|---|---|---|
| 1 (100–70 %) **Đèn Lồng** | boss **Gầm Tắt Đèn**: 2 đèn tắt mỗi chu kỳ | 16 s; cửa sổ 6 s sau tiếng gầm | thắp lại cả 2 đèn (E, tốn 1 Than Hồng, hoặc Đuốc Gốc từ xa) → **gạc tối 6 s**: boss chậm 0,7×, mất giáp, mỗi đòn trúng +1 | để ≥ 4 đèn tắt cùng lúc → **Gạc Rực 8 s**: sương dày (tầm nhìn ×0,6), gạc bắn tàn lửa (đạn chậm 3 hướng) |
| 2 (70–35 %) **Cây Khô** | boss **Húc** theo đường thẳng; 4 cây khô có vệt nứt | 14 s; cửa sổ = lúc boss lấy đà Húc (0,9 s) | đứng sao cho boss Húc vào cây khô → cây đổ đè: **choáng 3 s, ×2 sát thương** | Húc trượt: cây không đổ, boss quay đầu Húc lần 2 ngay (combo Húc kép) |
| 3 (35–0 %) **Rừng Cháy** | boss đốt cỏ thành **vòng lửa lan** từ tâm ra ngoài | 18 s; cửa sổ = 3 s khi vòng lửa đi qua chỗ đứng | Bước Tro xuyên qua vòng lửa, hoặc đứng trong "đảo" chưa cháy (bóng đèn lồng còn sáng) → boss bị lửa của chính nó liếm: mất giáp 5 s | trúng lửa: mất 1 máu, Hơi Ấm của Maren bị **đóng băng** 5 s (không nạp) |

- Đòn chung: **Quét Gạc** (quạt 140°), **Húc**, **Gọi Sói** (2 Sói Tro), **Giẫm** (vòng nhỏ). Combo pha 2: Quét – Quét – Húc. Combo pha 3 (4 nhát): Giẫm – Quét – Quét ngược – Húc. **Đòn giả:** cúi gạc như Húc, khựng, rồi Quét Gạc (âm thật có tiếng gạc kêu "rắc" cuối).

**Đã làm ở C5.2 (2026-12-17, số 🧪):** `scenes/enemies/ash_antler.gd` (`AshAntler` kế thừa `BossEnemy`), dữ liệu `data/enemies/ash_antler.tres` (`AntlerData`), sân `scenes/enemies/antler/` (`AntlerArena`, `DeadTree`, `FireRing`). Khác bảng trên:
- 6 đèn lồng của sân **không tốn Than Hồng** khi thắp lại (E là đủ; Đuốc Gốc thắp từ xa vẫn được). Tiếng gầm tắt **2 đèn đứng cạnh nhau** để chạy thắp kịp trong 6 s.
- Gạc tối: đòn trúng boss **×2** (thay "+1": cùng mức với choáng, để thắp đèn đáng công). Gạc Rực bắn 3 tàn lửa nhắm vào Maren mỗi 1,6 s.
- Pha 2: cây đổ thì nằm đó; đầu chu kỳ nếu còn dưới 2 cây đứng thì cây mọc lại. Có vệt chấm từ boss qua từng cây ("DỤ NÓ HÚC VÀO CÂY KHÔ!").
- Pha 3: vòng lửa có **dải cảnh báo** chạy trước 16 px; "đảo" = vùng quanh đèn lồng còn sáng. Lăn (bất tử) qua vòng cũng tính là thành công. Trúng lửa: −1 máu, Hơi Ấm đóng băng 5 s (thanh Hơi Ấm hiện màu xanh lạnh).
- Mỗi vòng lặp lần đầu xuất hiện có chữ báo trên đầu + câu gợi ý của Maren (1 lần mỗi save). Đòn thật lóe 0,35 s; đòn giả (cúi gạc như Húc) không lóe. Sói gọi ra mọc cạnh Maren và thấy cô ngay.
- Hạ lần đầu: mở Tàn Lửa **Vòng Lửa** (`fire_ring`), thắp lại mọi đèn trong sân.

## 4. Mini-boss

Mỗi tầng một mini-boss: **quái tinh nhuệ** to hơn quái thường, có thanh máu riêng nhỏ, một chiêu riêng và một vòng lặp đơn giản (chu kỳ ngắn, 1 cửa sổ). Hạ lần đầu rơi vật phẩm quan trọng; các ngày sau mọc lại yếu hơn (70 % máu), rơi tài nguyên.

### 4.1 Mỏ

| Tầng | Mini-boss | Máu | Chiêu riêng | Vòng lặp | Vũ khí hợp | Rơi lần đầu |
|---|---|---|---|---|---|---|
| 1 | **Đốc Công Roi Xích** — đốc công cũ, roi xích dài | 40 | **Roi Kéo**: quất xích thẳng 96 px (vạch đỏ, tiếng xích rít 0,6 s), trúng thì kéo Maren lại gần rồi Đạp (1) | chu kỳ 10 s: sau 2 lần Roi Kéo, roi **mắc vào cột gỗ** 2 s → Bổ Giáp/3 nhát vào roi làm đứt: choáng 3 s, mất giáp. Trượt: roi gỡ ra, hắn quay roi vòng (quạt 360° nhỏ) | Cuốc Chim | **Tàn Lửa Bước Tro**, **Chìa Đồng** (cổng xuống tầng 2), Sổ Ca Thợ Mỏ trang 2 |
| 2 | **Thợ Nổ Mìn Rỗng** — vác thùng thuốc nổ | 55 | **Dây Cháy**: thả 3 thùng nối bằng dây cháy chậm sáng đỏ, cháy dần tới thùng (4 s) rồi nổ bán kính 32 (2 sát thương) | chu kỳ 14 s: cắt dây (Dao ném, Nổ Than làm nổ sớm từ xa, hoặc đứng giẫm dập 1 s) → thùng không nổ, hắn hoảng loạn 3 s không giáp. Không cắt: nổ, để lại hố cháy 5 s | Dao Phay | **Bản vẽ Búa Lò Vael**, **Chìa Sắt** (cửa phòng boss tầng 3) |
| 3 | **Bọ Mẹ Giáp Than** — bọ than khổng lồ | 70 | **Ủ Trứng**: đẻ 3 trứng than; 6 s sau nở Bọ Giáp Than con (máu 4) | chu kỳ 12 s: sau mỗi lần Húc vào vách, bọ mẹ **lật ngửa** 2,5 s → Búa tụ cấp 2+ hoặc Bổ Giáp vào bụng: mất 25 % máu hiện tại, trứng vỡ hết. Trượt: trứng nở | Búa (Cuốc) | **Mảnh Ký Ức Mỏ 2**, Than Hồng ×8, công thức Xiên Cánh Dơi |

**Pha 2 mini-boss mỏ** (sau chơi thử C3, 2026-12-12; số 🧪 đã chỉnh theo bot):

| Mini-boss | Máu (+40 %) | Pha 2 ở 50 % (gầm + bất tử 1 s) | Đòn giả (không lóe) |
|---|---|---|---|
| Đốc Công Roi Xích | 40 → 56 | Quất 2 lần liền (nhắm lại), mắc xích sau mỗi cặp; **Xoay Xích** vòng đỏ quanh người khi Maren sát (né bằng lăn/chạy ra); gọi 2 Thợ Mỏ Rỗng mỗi 15 s | giả quất: khựng 0,4 s rồi Xoay Xích (gần) hoặc quất thật |
| Thợ Nổ Mìn Rỗng | 55 → 77 | **Chuỗi 5 thùng**, 1 **dây chính** khác màu: cắt dây chính → tắt cả chuỗi + choáng; cắt dây nhánh → tắt 1 thùng. Ném quạt 3 hòn; nhảy lùi khi Maren áp sát. (Cả 2 pha: đá văng khi Maren sát người) | giả ném: có vạch ngắm, không đá, rồi ném thật |
| Bọ Mẹ Giáp Than | 70 → 98 | Húc 2 lần liền (nhắm lại giữa 2 lần); trứng nở 6 → 4 s thành bọ con tự nổ khi chạm Maren (1 sát thương, lóe trước) | giả húc: vạch húc, không lóe, khựng rồi húc thật |

### 4.2 Rừng Tro (chi tiết ở C5)

| Tầng | Mini-boss | Chiêu riêng | Vòng lặp | Vũ khí hợp |
|---|---|---|---|---|
| 1 | **Sói Đầu Đàn Mắt Tro** | Hú gọi đàn, vồ 3 lần liền | sau tiếng hú, đàn vây thành vòng; phá vòng (hạ 1 con trong 4 s) → đầu đàn mất tinh thần 3 s | Rìu |
| 2 | **Gốc Rễ Cổ Thụ** | rễ trồi theo đường thẳng đuổi Maren | 3 "tim rễ" sáng lần lượt; đánh tim đang sáng → rễ rút 3 s | Búa |
| 3 | **Đom Đóm Mẹ** | tách thành 5 Đốm Tro nhỏ rồi nhập lại | lúc tách, 1 đốm có lõi sáng; hạ nó trước khi nhập → không hồi máu | Dao Phay |

**Đã làm ở C5.2 (2026-12-17, `scenes/enemies/minibosses/`, số 🧪 chỉnh theo bot boss):**

| Mini-boss (phòng) | Máu | Vòng lặp như đã làm | Pha 2 ở 50 % (gầm + bất tử 1 s) | Đòn giả (không lóe) | Rơi lần đầu |
|---|---|---|---|---|---|
| Sói Đầu Đàn Mắt Tro (R1-10) | 70 | mỗi 13 s hú (vòng vàng lan ra), 3 Sói Tro trồi thành vòng quanh Maren nối bằng vạch cam, "PHÁ VÒNG VÂY!" + đồng hồ: hạ 1 con trong 4 s → choáng 3 s, mất giáp; không phá → cuồng 5 s | luôn vồ 3 lần (nhắm lại giữa mỗi lần), hú thường hơn | cúi + vạch vồ, khựng, rồi vồ thật từ góc khác | Chìa Vỏ Tro (cổng R1-12) |
| Gốc Rễ Cổ Thụ (R2-10) | 100 | 3 tim rễ quanh phòng, mỗi 9 s một tim sáng 3 s nối với boss bằng tia sáng, "CHÉM TIM RỄ ĐANG SÁNG!": trúng → rễ rút, choáng 3 s; trượt → 2 đường rễ cùng lúc. Chiêu riêng: đường rễ đuổi theo Maren, mỗi điểm đánh dấu 0,35 s trước khi trồi | đường rễ đi thành cặp (xòe), tim sáng ngắn hơn | rít + ngẩng, không lóe, không rễ; rồi rễ thật | Chìa Gạc (cửa boss tầng 3) |
| Đom Đóm Mẹ (R3-06) | 84 | mỗi 12 s tách 5 đốm, 1 đốm có lõi trắng "DẬP ĐỐM TRẮNG!"; 5 s sau đốm bay về theo vạch chấm rồi nhập: lõi chết trước → về mờ, không hồi máu, choáng 2,5 s; lõi sống → hồi máu | loạt tàn lửa rộng hơn, tách thường hơn | phồng lên, không lóe, xì hơi; rồi loạt thật | Mảnh Ký Ức Rừng 2 |


## 5. Ghi chú kỹ thuật

- **Quái do boss/mini-boss gọi ra** (sau chơi thử C3, 2026-12-12; áp dụng cho mọi boss và mini-boss): mọc ở chỗ hợp lệ cách Maren **80–120 px** (không trong tường, trong phòng boss, có đường thẳng tới Maren), **trồi lên từ đất 0,5 s** (không đánh, không bị đẩy lúc trồi), rồi **thấy Maren ngay** bất kể tầm nhìn (`SummonSpot`, `Enemy.hunts`). Thợ Mang Than vẫn ra ở cửa hầm (chúng đi về lò, không săn Maren) nhưng cũng trồi lên.

- Khung boss hiện có (`HollowForeman`, `BossData`, thanh máu, pha 2, minion) dùng lại được; cần thêm **trạng thái pha 3**, **BossLoop** (node con chạy chu kỳ, phát signal `window_opened/closed`, `loop_succeeded/failed`), **hiệu ứng tạm thời** có thời hạn (`TimedEffect`), và **đòn giả** (một `AttackStep` có cờ `feint`).
- Mọi danh sách minion/đá rơi/đèn phải có test "node bị free giữa chừng" (quy tắc BUG-002).

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: Quản Đốc 3 pha (lò than, gọi ca, sập trần), Lão Gạc 3 pha (đèn lồng, cây khô, rừng cháy), 6 mini-boss |
| 2026-12-12 | 0.2 | Sau chơi thử C3: pha 1 Lò Than có thanh 3 nấc, bao than, vệt đường, "ĐẬP LÒ!", câu gợi ý Maren; Ném Đá nhắm + đón đầu, quạt 3 ở pha 3; quái gọi ra mọc gần Maren, trồi lên 0,5 s, thấy ngay |
| 2026-12-12 | 0.3 | Sau chơi thử C3: pha 2 cho 3 mini-boss mỏ (đòn mới, đòn giả, chuỗi thùng dây chính, bọ con tự nổ), máu +40 %; Quản Đốc 260 → 300 |
| 2026-12-17 | 0.4 | C5.2: Lão Gạc Tro 3 pha vòng lặp đã làm (đèn sân không tốn than, gầm tắt 2 đèn cạnh nhau, gạc tối ×2, cây mọc lại, dải cảnh báo vòng lửa), 290 máu, Húc 1 sát thương; 3 mini-boss rừng đã làm, máu 70/100/84 |
