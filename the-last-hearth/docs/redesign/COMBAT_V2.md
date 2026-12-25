# COMBAT V2 — Cải tổ 2 (Lô D1)

> Phiên bản 2.0 · 2026-12-25 (mục 8 của Lô D2 **thắng** các mục trước khi khác nhau)
> Phiên bản 1.0 · 2026-12-24 · Viết trước khi code theo yêu cầu của chủ dự án, làm luôn không chờ duyệt.
> Khu Mỏ là **chuẩn mẫu**. Rừng Tro và Tàn Tích chỉ cần chạy được với hệ mới; làm lại ở D2.
> Mọi con số là 🧪 trừ khi ghi khác. Tiến độ: `docs/COMBAT_V2_PROGRESS.md`. Ý đồ từng phòng Mỏ: `MINE_ROOMS.md`.

## 0. Ý chính

Maren không xuống mỏ để giết người. Kẻ Rỗng là thợ đã quên tên. Đánh giỏi làm lớp tro trên người họ **Nứt**; khi nứt vỡ, cô giơ đèn **thắp lại**. Mọi hệ mới đều đổ về một vòng:

`đọc đòn → né / đỡ / phản đòn → Nứt → Thắp Lại (hoặc hạ gục) → Hơi Ấm → kỹ năng → đọc đòn`

Ba câu phải trả lời được "có" ở mọi trận: *Tôi có thấy đòn sắp tới không? Tôi có nhiều hơn một cách đáp không? Lặp lại một mẹo có kém đi không?*

## 1. Điều khiển

| Việc | Bàn phím + chuột | Tay cầm (Xbox) |
|---|---|---|
| Đi / nhắm | WASD / chuột | cần trái / cần phải |
| Đánh · đòn đặc biệt | chuột trái · chuột phải | X · Y |
| Né | Space | B |
| **Đỡ** (`guard`) | **Shift** | **LB** |
| Kỹ năng 1 / 2 / 3 (`skill_1..3`) | **Q / F / R** | RB / RT / LT |
| **Đổi vũ khí** (`swap_weapon`) | **lăn chuột** | D-pad phải |
| **Ăn hộp cơm** (`lunch`) | **1** | D-pad lên |
| Tương tác, Thắp Lại | E | A |

- D-pad không còn dùng để đi (chỉ cần trái), nhường cho phím nhanh.
- Mọi phím đổi được trong Cài đặt. Gán phím cũ được chuyển: `skill_combat → skill_1`, `skill_spell → skill_2`, `skill_move → skill_3` (trừ khi trùng phím Đỡ mới).
- **Nhớ phím bấm sớm:** đánh, đặc biệt, né, đỡ, kỹ năng bấm sớm tối đa 0,25 s thì chạy ngay khi được phép.
- Gợi ý lần đầu mới: đỡ, phản đòn, thắp lại, đổi vũ khí, hộp cơm.

## 2. Maren

### 2.1 Đánh
- Mỗi nhát có **bước tới** (`AttackStep.lunge`, 5–14 px theo hướng nhắm, dừng trước quái, không lao xuống hố).
- Khi vung vẫn đi được **45 %** tốc độ (Dao 55 %, Búa 35 %). Trong lúc lấy đà còn xoay theo chuột.
- **Né hủy được mọi đoạn** của mọi vũ khí (lấy đà, đang trúng, thu đòn). Đỡ hủy được lấy đà và thu đòn.

### 2.2 Đỡ và thanh Thế
- Giữ Đỡ: đi 50 % tốc độ, quay mặt theo chuột, đỡ được đòn từ cung **200°** phía trước.
- Đòn thường: sát thương 1 → 0, từ 2 trở lên → còn một nửa làm tròn xuống. Tốn Thế: `15 + 15 × sát thương gốc`. Thanh Thế 100, hồi 30/giây sau 0,8 s không đỡ trúng.
- Hết Thế: **vỡ thế**, đứng khựng 0,8 s, đòn đó ăn đủ.
- **Phản đòn:** đòn chạm trong 0,16 s đầu sau khi bấm. Không mất máu, +25 Thế, +10 Hơi Ấm, kẻ đánh khựng và Nứt mạnh; đạn bị đánh bật ngược về phía chủ nó. Bấm liên tục không ăn: phải nhả ít nhất 0,3 s mới có cửa sổ phản đòn mới.
- **Đòn không đỡ được:** vùng báo và tia lóe màu **tím hồng**, có hình **đầu lâu gạch chéo** phía trên quái. Đỡ vào thì mất hết Thế và vẫn ăn đòn. Phải né.
- **Đỡ Lửa** (từ Quản Đốc) là nâng cấp của Đỡ: cửa sổ phản đòn +0,05 s, phản đòn đốt 3 máu. Không chiếm ô kỹ năng.

### 2.3 Đòn riêng theo vũ khí

| Vũ khí | Sau né (0,4 s) | Sau phản đòn (0,7 s) | Nối khi đổi vũ khí |
|---|---|---|---|
| Cuốc Chim | **Đâm Mỏ**: thọc xa, xuyên giáp ngắn | **Bổ Sọ**: bổ một điểm, giáp vỡ 2 s, Nứt 35 | Móc ngang kéo quái lại gần |
| Dao Phay | **Xoáy Lưng**: chém vòng 2 lần quanh mình | **Ba Nhát**: 3 nhát cực nhanh cùng chỗ | Lao chém, luôn chí mạng |
| Búa | **Húc Cán**: đẩy bật, ngắt đòn quái nhẹ | **Giáng Đe**: vòng rộng, choáng 1 s | Nện ngay ở mức tụ 1 |
| Rìu | **Quét Gót**: quét thấp vòng 220° | **Đốn Ngược**: hất lên, đánh dấu nhịp hoàn hảo | Xoay một vòng |

### 2.4 Hai vũ khí
- Giá vũ khí chọn vũ khí **chính** và **phụ**. Lăn chuột để đổi, 0,12 s, đổi được giữa combo. Trong 0,5 s sau một nhát trúng, nhát đầu của vũ khí mới là **đòn nối**.
- Cả hai vũ khí giữ hồi chiêu đặc biệt riêng. Rèn vẫn theo từng vũ khí.

### 2.5 Hộp cơm
- Mang tối đa **2 món** từ kho (mở túi trong quán, chọn món, "Bỏ vào hộp cơm"). Về quán món chưa ăn trả lại kho; chết thì mất như đồ trong túi.
- Phím 1: ăn món đầu trong **1 s**, đi 35 % tốc độ; bị đánh thì ngắt, món còn nguyên.
- **Khớp hệ buff cũ:** mỗi lúc chỉ có một món đang có tác dụng. Ăn ở quán = bữa chính của chuyến. Ăn hộp cơm = **thay** buff đang có bằng buff của món đó tới hết chuyến, và hồi ngay 2 máu.

## 3. Nứt và Thắp Lại

### 3.1 Thanh Nứt
| Nguồn | Nứt |
|---|---|
| Đòn thường | 6 × sát thương |
| Đánh lén (sau lưng) hoặc đánh lúc quái đang lấy đà | ×2 |
| Đúng khắc chế (`EnemyData.weak_to`) | ×2 |
| Đòn sau né 14 · sau phản đòn 30 · đặc biệt 18 · đòn nối 14 | cộng thêm |
| Phản đòn | 45 |
| Kỹ năng | 10–35, xem mục 4 |

- Không bị ép 2,5 s thì tụt 10/giây (boss 6/giây).
- Sức chứa: Thợ Mỏ 50, Kẻ Ném Đá 36, Dơi 18, Bọ 90, mini-boss 240–300, boss 360 (mỗi lần vỡ +20 %). Mốc chọn: chỉ đánh thường thì quái chết trước khi nứt vỡ; chen được một đòn lén, đòn ngắt lấy đà hay phản đòn thì nó nứt vỡ trước.
- Đòn vừa giết vừa làm vỡ thì tính là vỡ (quái còn 1 máu), để người chơi giỏi luôn có cơ hội thắp lại.
- Thanh mảnh xanh lạnh trên đầu quái, vết nứt lan dần trên thân; boss có thanh riêng dưới thanh máu.

### 3.2 Nứt vỡ
Đứng yên: quái thường 4 s, mini-boss 3,5 s, boss 3 s, ăn thêm 50 % sát thương. Hiện phím E.
- **Người Rỗng** (`EnemyData.hollow`): bấm E, Maren giơ đèn **0,7 s**, bất tử. Thân nứt sáng lên, tro bay ngược, còn lại một đốm ký ức và một câu nói nhỏ. Thưởng: +25 Hơi Ấm, đồ rơi chắc chắn, một **mảnh tim** (hai mảnh = hồi 1 máu).
- **Giết bình thường** vẫn được: 8 Hơi Ấm, đồ rơi theo tỉ lệ, không có mảnh tim.
- **Boss và mini-boss người:** thắp lại gây 12 % máu tối đa và lộ một câu ký ức, không bao giờ kết liễu (để lại tối thiểu 1 máu). Sau đó miễn Nứt 6 s.
- **Không phải người** (dơi, bọ, sói...): bấm E là **đòn hạ gục**: quái thường chết ngay, mini-boss mất 12 % máu. Không thắp lại, không có mảnh tim.

### 3.3 Năm người trong Sổ Ca
Một phòng cố định mỗi người. Không tấn công trước khi Maren tới gần. Chỉ thắp lại mới cứu được; lỡ giết thì hôm khác gặp lại. Cứu rồi lên quán làm khách, có thoại, tặng một lần, tên sáng trên **Tường Tên**.

| Thợ | Phòng | Dáng / đồ riêng | Quà |
|---|---|---|---|
| **Harl** (ca Sáng) | 1-07 | to vai, mũ có đèn nến | 6 Than Hồng |
| **Wenna** (ca Sáng) | 1-08 | khăn đỏ buộc tóc, ném đá theo nhịp hát | 3 Súp Nấm |
| **Tam** (ca Sáng) | 2-04 | nhỏ, hai cuốc ngắn, nhanh | 40 vàng |
| **Ilse** (ca Trưa) | 2-09 | thước dây và bản đồ cuộn sau lưng | bản đồ nhỏ hiện phòng bí mật |
| **Corr** (ca Trưa) | 3-03 | già, râu dài, vai khoác tấm ván | 10 Than Hồng và câu trả lời của ông |

**Tường Tên** trong quán: 5 tên trong Sổ Ca và số người vô danh đã được thắp lại.

## 4. Kỹ năng: 16 Tàn Lửa

- 3 ô tự do, kỹ năng nào vào ô nào cũng được. Đỡ Lửa là nâng cấp, không vào ô.
- Mỗi kỹ năng có **2 nhánh loại trừ nhau**, chọn ở Bàn Thờ Lửa. Chọn lần đầu 2 Than Hồng, đổi nhánh 1 Than Hồng. Thức Tỉnh ở Tàn Tích cộng thêm trên nhánh đang chọn.

| # | Kỹ năng | Gốc | Nhánh A | Nhánh B | Nơi nhận |
|---|---|---|---|---|---|
| 1 | Tiếng Gọi *(mới)* | hô tên, ngắt đòn quanh 80 px, Rỗng chần chừ 1,2 s | **Gọi Đích Danh**: một con, Nứt 35 | **Cả Ca Nghe**: rất rộng, Rỗng lùi ra xa | 1-04 (câu đố) |
| 2 | Bước Tro | lướt xuyên quái | **Tro Nổ**: chỗ xuất phát nổ | **Xuyên Tim**: đi qua là chém | Đốc Công Xích |
| 3 | Mắt Lửa | thấy thứ ẩn | **Nhìn Thấu**: quái bị thấy ăn Nứt ×1,5 | **Chớp Lòa**: lóe sáng làm khựng | 1-S |
| 4 | Bật Than *(mới)* | nhảy bổ xuống nổ | **Nhún Đôi**: bấm lần nữa nhảy tiếp | **Miệng Lò**: để lại vùng cháy | 2-08 |
| 5 | Nổ Than | ném than nổ | **Than Dính**: bám rồi bấm để nổ | **Than Chùm**: tách 3 | Lửa quán cấp 2 |
| 6 | Móc Xích | kéo / đu | **Kéo Sập**: kéo cả quái nặng | **Bám Đà**: tới nơi là đạp | 2-S |
| 7 | Kéo Tro *(mới)* | hút quái về một chỗ | **Mắt Bão**: giữ lâu, làm chậm | **Nén Tro**: kết thúc bằng một cú ép | Kẻ Phá Đá Rỗng |
| 8 | Bóng Ký Ức *(mới)* | để lại bóng nhử quái | **Bóng Vỡ**: bóng nổ khi bị đánh | **Đổi Chỗ**: bấm để tráo với bóng | 3-09 |
| 9 | Xích Lửa *(mới)* | nối 2 quái, chia 50 % sát thương và Nứt | **Xích Ba**: nối 3 | **Siết**: co lại, đập vào nhau | Bọ Mẹ Than |
| 10 | Đỡ Lửa | nâng cấp Đỡ | **Tường Than**: đỡ là đốt kẻ đánh | **Phản Lửa**: phản đòn phóng quạt lửa | Quản Đốc Rỗng |
| 11 | Đèn Bay *(mới)* | 3 đèn lượn quanh, bấm để phóng | **Năm Đèn**: nhiều đèn hơn | **Đèn Về**: phóng rồi quay lại | Rừng Tro, Sói Đầu Đàn |
| 12 | Cầu Than | bắc cầu | **Đường Than**: cầu cháy quái | **Bệ Than**: dựng tường chắn đạn | như cũ |
| 13 | Vết Than | đánh dấu | **Dấu Lan**: nổ thì lan 2 con | **Dấu Nợ**: gom sát thương rồi trả | như cũ |
| 14 | Vòng Lửa | vòng quanh mình | **Sóng Lửa**: vòng nở ra đẩy quái | **Áo Lửa**: vòng đi theo người | như cũ |
| 15 | Đuốc Gốc | ném đuốc | **Ba Đuốc**: ba đuốc nhỏ | **Cầm Đuốc**: đòn đánh gây cháy | như cũ |
| 16 | Hơi Ấm Lan | vòng sưởi | **Bếp Nhỏ**: hồi nhiều, Thế hồi nhanh | **Gọi Về**: Rỗng trong vòng Nứt dần | như cũ |

Demo có 7 kỹ năng (1–7), trong đó 4 chắc chắn gặp trên đường chính: 1, 2, 5, 7.

**Cháy:** trạng thái mới, 1 sát thương mỗi giây, tối đa 4 giây.

### 4.1 Kết hợp
Lần đầu gặp: tên hiện lên, ghi vào Sổ Ký Ức mục "Kết hợp".

| Tên | Cách làm | Kết quả |
|---|---|---|
| **Bão Than** | Kéo Tro + Nổ Than (hoặc Bật Than) | vụ nổ rộng ×1,6, +2 sát thương, mưa tàn lửa |
| **Cháy Lan** | Xích Lửa + một con đang Cháy | cả hai đầu cùng cháy, lửa chạy dọc xích |
| **Dấu Bùng** | Vết Than + nổ | dấu nổ ngay gấp đôi |
| **Bóng Lửa** | Bóng Ký Ức + lửa (đuốc, vòng lửa, vùng cháy) | bóng bốc cháy, ai đánh bóng thì cháy |
| **Nhớ Ra** | Tiếng Gọi khi Nứt ≥ 60 % | Người Rỗng nứt vỡ ngay |
| **Đèn Xuyên Tro** | Đèn Bay + Bước Tro | đèn bắn thành chùm theo hướng lướt |
| **Quây Quần** | Thắp Lại trong Hơi Ấm Lan | hồi 1 máu, Rỗng gần đó Nứt 25 |

## 5. Quái và boss: luật chung

1. **Lượt đánh:** tối đa 2 quái cùng lấy đà/đánh (`AttackDirector`). Số còn lại vây vòng 60–90 px và đổi chỗ.
2. **Chọn chiêu** theo khoảng cách, góc, địa hình và **việc Maren vừa làm** (đang đỡ lâu, vừa né, đang ăn, đang đứng xa), có trọng số ngẫu nhiên, không lặp một chiêu quá 2 lần (`MovePicker`).
3. **Nhớ mẹo** (`HabitMemory`): cùng một mẹo trúng liên tiếp thì hiệu quả Nứt/choáng còn 100 → 60 → 30 → 0 %. Từ lần 3 mắt quái lóe **vòng xanh** và nó dùng đòn đáp (đòn trễ khi Maren quen phản đòn, quét sau lưng khi quen vòng ra sau, đẩy không đỡ được khi giữ đỡ mãi). Đổi mẹo hoặc sau 12 s thì quên.
4. **Húc tường không còn choáng**, trừ Bọ Giáp Than: choáng 0,8 s, lần sau nó phanh lại.
5. Báo đòn: lấy đà đọc được bằng dáng; tia lóe 0,35 s trước mọi đòn thật; đòn giả không bao giờ lóe; đòn không đỡ được lóe tím hồng.
6. Phối hợp: Kẻ Ném Đá đứng sau đồng đội; dơi bổ khi Maren đang đỡ; Bọ cuộn làm khiên cho thợ phía sau; thợ xô người đang giữ đỡ.

### 5.1 Quái thường
| Quái | Chiêu | Khắc chế |
|---|---|---|
| Thợ Mỏ Rỗng | bổ · quét rộng · lao đâm cán · **xô (tím)** | Rìu |
| Kẻ Ném Đá Rỗng | ném thẳng · ném cầu vồng · ba viên thấp · đá gần rồi lùi | Dao |
| Dơi Tro | bổ nhào · lượn ra sau · rít làm rung Thế · bầy tỏa quạt | Dao |
| Bọ Giáp Than | húc (biết phanh) · dậm mai · nhổ than · cuộn mình | Cuốc, Búa |

### 5.2 Mini-boss
**Đốc Công Xích — kiểm soát khoảng cách.** Giữ Maren ở 60–110 px, tới gần thì lùi, đi xa thì kéo. Chiêu: quất thẳng · quét vòng (an toàn sát người hắn) · **móc kéo** · **quấn chân (tím)** · quật cột (đá rơi) · quất hai nhịp (nhịp hai trễ) · giật ngược từ sau lưng · giả quất. Phản đòn móc kéo hoặc quất thẳng: **xích quấn ngược**, Nứt +70, trói 2 s.
**Kẻ Phá Đá Rỗng — bày trận thuốc nổ.** Đặt thùng · ném thỏi có ngòi · đá thùng về Maren · **châm chuỗi** · búa sập khi gần · gài dây mìn · **nổ vách (tím)** đổi địa hình · giả châm ngòi. Đánh vào thùng là đá nó theo hướng nhắm; phản thỏi thuốc là trả lại. Nổ trúng hắn: Nứt +50.
**Bọ Mẹ Than — con vật giữ tổ.** Đào hầm trồi lên · bò trần rơi xuống · phun than quạt · húc rồi phanh · quét chân · **nuốt vỉa** hồi giáp · đẻ trứng · dậm giả. Có 4 chân: gãy 2 chân thì **lật ngửa**. Ép nó húc không còn là lời giải.
### 5.3 Quản Đốc Rỗng — người chỉ huy
17 chiêu và đòn nối, trong đó 2 đòn giả. Nện gậy chuông (và bản nện trễ, nện cuối) · quét xẻng lò · quét ngược sau lưng · hất than (quạt) · **hơi lò (tím)** · lao vai · ném ba cục than · xe goòng chạy ngang phòng · lệnh "Đào!" · lệnh "Chắn!" · chất than vào lò · đòn ca đêm · **chuông đổi ca** · chuông giả · lao giả. Máu 380.
- **Chuông đổi ca** đổi luật trận, có biển ca trên tường: *Sáng* thợ đào hàng ngang; *Trưa* thợ khiêng than nuôi lò; *Tối* đèn tắt bớt, thợ vây; *Khuya* trần rơi.
- Ba pha giữ tinh thần cũ: **Lò Than** (100–70 %), **Ca Đêm** (70–35 %), **Sập Trần** (35–0 %).
- **Thắp lại một người thợ của ông làm ông dao động**: đứng khựng, Nứt +60, quên mất một mệnh lệnh.
- Câu cuối giữ nguyên: "…ta đào… để làm gì nhỉ?"

## 6. Phòng Mỏ
- Cầu thang xuống tầng dưới bị cái lạnh chặn: cần lửa quán cấp 3 (xuống tầng 2) và cấp 5 (cầu thang 2-13). Bàn thờ phòng nghỉ sưởi lại 2 máu mỗi chuyến.
- Phòng 40 × 22 ô (640 × 352 px): đúng một màn hình. Camera khóa theo phòng, trượt 0,25 s khi qua cửa. Phòng boss 56 × 32 ô, camera theo Maren trong phòng.
- Cửa ở giữa cạnh Bắc/Đông/Nam/Tây, chỉ mở nơi có lối. Vào phòng còn quái thì **cửa sập**, dọn xong thì mở; trong ngày đi lại tự do.
- **Bản đồ nhỏ** góc trên phải: phòng đã tới, phòng thấy cửa mà chưa vào, cửa khóa, thang máy, chỗ đang đứng.
- Bẫy dùng được cho cả hai bên: giàn chống sập, xe goòng, vũng nước (làm chậm, dập cháy), vỉa nổ, ống hơi.
- Ba tầng: **T1 Mỏ của thợ** (gỗ, đèn dầu, đồ dùng còn đó) · **T2 Mạch sâu** (đá xanh ướt, đường ray, guồng nước, giếng nhiều lớp) · **T3 Than cháy** (đá đen, mạch than đỏ, tượng Vael, lò).

## 7. Kỹ thuật
- Save giữ `save_version` 2 với khóa mới có mặc định; save cũ mở được ngay: 3 ô lấy theo thứ tự chiến đấu, phép, di chuyển; Đỡ Lửa rút khỏi ô. Trước khi ghi đè save cũ lần đầu, `SaveManager` chép một bản `…_before_d1.json`.
- Chỗ để trong mã: `scenes/characters/player_guard.gd`, `player_lunch.gd`, `player_relight.gd`; `scripts/combat/crack_meter.gd`, `habit_memory.gd`, `move_picker.gd`, `attack_director.gd`, `reactions.gd`; `scenes/dungeon/room_camera.gd`, `room_lock.gd`; `scenes/ui/minimap.gd`.

## 8. Lô D2 — sửa lõi theo chơi thử D1 (2026-12-25)

Chủ dự án đã chơi D1. Kiểu phòng Mỏ giữ nguyên và áp dụng cho mọi khu. Mục này thay các đoạn cùng chủ đề ở trên.

### 8.1 Nứt của boss: khoảng hở, không phải nút E

| | Quái thường | Boss và mini-boss |
|---|---|---|
| Nứt vỡ | đứng yên 4 s, +50 % sát thương, hiện E | **khoảng hở 2 s, +20 %, không có E, không mất máu** |
| E | Thắp Lại 0,5 s (trước là 0,7) | chỉ một lần, lúc boss **người** hết máu |
| Sau đó | hết choáng | **Bung Tro**: vòng báo 0,6 s có tia lóe rồi đẩy bật quanh thân. Đỡ được, né được, không vô hiệu được bằng đứng im đánh tiếp |
| Sức chứa Nứt | như cũ | đo để vỡ khoảng một lần mỗi pha; vỡ xong miễn Nứt tới khi Bung Tro xong |

### 8.2 Kết trận
**Boss người** (Đốc Công Xích, Kẻ Phá Đá Rỗng, Quản Đốc Rỗng, Kẻ Tắt Đèn, các boss người ở Tàn Tích): hết máu thì **quỳ xuống**. Trận dừng hẳn: lính gọi ra tan thành tro, bẫy và đạn biến mất, Maren không thể mất máu. Phím E hiện không giới hạn thời gian. Bấm E: Maren giơ đèn, ánh ấm lan ra, tro bay ngược khỏi người họ, một câu ký ức, rồi phần thưởng. Khoảng 3 giây, chỉ xảy ra một lần mỗi trận.

**Thú, bọ, rễ, đốm:** không có E, mỗi con một cảnh gục.
| Con | Cảnh gục |
|---|---|
| Bọ Mẹ Than | lật ngửa, chân co dần, than trong bụng nguội từ đỏ sang đen, mai nứt làm đôi |
| Sói Đầu Đàn Mắt Tro | loạng choạng, nằm xuống như đi ngủ, cả đàn ngồi lại quanh nó rồi tan |
| Gốc Rễ Cổ Thụ | rễ khô từ ngọn về gốc, mở ra, người giữ rừng bên trong ngã xuống và tỉnh |
| Mẹ Đốm Tro | vỡ thành nhiều đốm nhỏ bay về các đèn |
| Lão Gạc Tro | **kết bằng đèn**, xem `FOREST_ROOMS.md` |

### 8.3 Thời lượng
Mục tiêu với bot kiểu thường: mini-boss 60–90 s, boss khu 150–240 s. Nguồn thời gian, theo thứ tự ưu tiên: (1) nhịp chuyển pha đổi sân đấu, (2) nhiều lượt chiêu hơn và hơi nghỉ rõ giữa các chuỗi, (3) máu tăng vừa phải. Không có giai đoạn miễn sát thương dài quá 4 s mà không có việc để làm.

### 8.4 Đòn kết: chuột phải giữa combo
Bấm chuột phải trong lúc combo đang chạy. Đòn kết tùy theo vừa ra **mấy nhát**. Không có hồi chiêu, nhưng kết thúc combo và thu đòn dài hơn. Đứng riêng thì chuột phải vẫn là đòn đặc biệt.

| | Sau nhát 1: di chuyển | Sau nhát 2: diện rộng | Sau nhát 3: một mục tiêu |
|---|---|---|---|
| **Cuốc** | **Móc Lui**: móc một nhát rồi bật lùi | **Quạt Than**: quạt nửa vòng, tàn lửa gây cháy | **Đóng Cọc**: bổ thẳng, phá giáp, Nứt lớn |
| **Dao** | **Lướt Cắt**: lao xuyên qua, ra sau lưng | **Xoáy Lá**: xoay cắt quanh mình 3 lần | **Lóc Xương**: 5 nhát cực nhanh, nhát cuối chí mạng |
| **Búa** | **Húc Vai**: lao vai, ủi quái theo | **Quay Búa**: quay trọn vòng, hất tung | **Giáng Đỉnh**: nhấc cao, giáng một điểm |
| **Rìu** | **Bổ Nhào**: nhảy bổ về phía trước | **Gặt Vòng**: quét vòng kéo quái vào | **Đốn Gốc**: bổ hai nhịp, nhịp hai nặng |

Búa gõ nhanh giờ có combo 3 nhát chậm (tụ lực vẫn chỉ Búa có).

### 8.5 Đòn đặc biệt làm lại
- **Cuốc — Cắm Mỏ:** phóng cuốc, cắm vào quái, vách hoặc đất. Bấm lại trong 3 s: Maren bay tới bổ xuống, phá giáp và khựng. Không bấm thì cuốc tự về. Trong lúc cuốc đi vắng cô vẫn né, đỡ, dùng kỹ năng, đổi vũ khí được.
- **Dao — Ba Lưỡi:** mỗi lần bấm ném một dao con, tối đa 3, cắm lại ở quái hoặc đất. **Bấm giữ** thì gọi tất cả về, cắt mọi thứ trên đường về. Dao chính vẫn trong tay.
- **Búa — Nện Đất:** giữ để tụ, thả ra một **vết nứt chạy thẳng** 70 / 110 / 150 px, phun than dọc đường, tụ càng lâu càng nhiều.
- **Rìu — Xoay Rìu:** giữ để xoay và đi được (70 % tốc độ), thả ra thì **ném rìu bay vòng** rồi về tay. Bấm đánh đúng lúc rìu chạm tay (cửa sổ 0,25 s): **bắt nhịp**, đánh tiếp ngay từ nhát 2 và mạnh hơn.

### 8.6 Rèn cấp 3: hai nhánh
Chọn một, có hình riêng, đổi lại ở Lò Rèn với 40 vàng. Save cũ đã rèn cấp 3 được chọn miễn phí lần đầu.

| Vũ khí | Nhánh A | Nhánh B |
|---|---|---|
| Cuốc | **Mũi Than**: bay tới nơi cuốc cắm thì nổ, đòn kết để lại lửa | **Móc Neo**: bấm lại thì kéo quái về phía mình (quái nặng thì mình bay tới), mở nhát chí mạng |
| Dao | **Năm Lưỡi**: 5 dao con, dao đang cắm làm quái chảy tro mỗi giây | **Lưỡi Bóng**: né xong ném tự động 1 dao con, đánh lén hồi 1 dao |
| Búa | **Búa Lò**: vết nứt và đòn tụ để lại lửa | **Búa Vang**: mọi cú nện có dư chấn thứ hai sau 0,45 s |
| Rìu | **Rìu Gió**: rìu bay đứng xoáy ở điểm xa 1 s, hút quái | **Rìu Nhịp**: mỗi lần bắt nhịp tăng tốc đánh 12 %, tối đa 3 bậc, trúng đòn thì mất |

### 8.7 Mỗi vũ khí một cảm giác
| | Nhịp | Khựng khi trúng | Âm | Vệt chém | Giỏi với | Kém với |
|---|---|---|---|---|---|---|
| Cuốc | đều, trung bình | 0,05 s | kim loại trên đá | cung cam, tia lửa | bọ giáp, boss | bầy nhỏ |
| Dao | rất nhanh | 0,03 s | xoẹt mảnh | 3 vệt bạc mỏng | ném đá, đốm, một con lẻ | bọ giáp |
| Búa | chậm, nặng | 0,09 s | trầm, đất rung | mảng đá, bụi, nứt sàn | bọ giáp, nhóm đứng sát | dơi, sói |
| Rìu | quét, lấy đà dài | 0,06 s | gió | vòng tro | bầy, sói | một mục tiêu nhanh |

Đo bằng bot: 4 vũ khí × từng loại quái. Không vũ khí nào nhanh nhất quá nửa số loại quái.

### 8.8 Hình báo đòn
1. Mọi hình báo thuộc về **một chiêu**; chiêu xong, bị ngắt, đổi pha, chết thì tắt. Việc tắt nằm ở một chỗ chung (`Enemy._clear_warnings()`), không phó cho từng chiêu.
2. Tâm và tầm của hình báo lấy từ **đúng vùng gây sát thương**.
3. Mỗi loại chiêu một hình: vệt đất chạy (đào hầm), bóng lớn dần (rơi), quạt (phun), làn (húc), vòng quanh thân (quét chân).
4. `tests/test_warnings.gd` rà mọi quái và boss: không còn hình báo nào khi không có chiêu.

### 8.9 Máu trùm sau khi đo 🧪
Mỏ: Đốc Công Xích 255, Kẻ Phá Đá Rỗng 285, Bọ Mẹ Than 350, Quản Đốc Rỗng 820. Rừng: Sói Đầu Đàn 280, Kẻ Tắt Đèn 290, Gốc Rễ Cổ Thụ 360, Mẹ Đốm Tro 260, Lão Gạc Tro 680.

### 8.10 Vũ khí với từng nhóm quái
Bot kiểu thường, giây trung bình để hạ cả nhóm. Đậm là nhanh nhất.

| | Thợ mỏ | Dơi | Ném đá | Bọ giáp | Sói | Gốc rễ | Đốm tro | Hỗn hợp |
|---|---|---|---|---|---|---|---|---|
| Dao | **4,5** | 4,6 | **4,1** | 8,2 | **3,9** | 4,9 | **4,5** | 12,6 |
| Cuốc | **4,5** | 4,1 | 6,3 | **4,3** | 7,0 | **3,8** | 6,1 | 14,7 |
| Búa | 7,4 | 6,4 | 6,8 | 6,2 | 9,3 | 5,1 | 7,1 | **12,0** |
| Rìu | 5,1 | **3,1** | 4,3 | 7,1 | 5,1 | 4,6 | 5,0 | 16,9 |

Không vũ khí nào nhanh nhất quá nửa số loại quái.

### 8.8 Hình báo đòn
1. Mọi hình báo thuộc về **một chiêu**; chiêu xong, bị ngắt, đổi pha, chết thì tắt. Việc tắt nằm ở một chỗ chung (`Enemy._clear_warnings()`), không phó cho từng chiêu.
2. Tâm và tầm của hình báo lấy từ **đúng vùng gây sát thương**.
3. Mỗi loại chiêu một hình: vệt đất chạy (đào hầm), bóng lớn dần (rơi), quạt (phun), làn (húc), vòng quanh thân (quét chân).
4. `tests/test_warnings.gd` rà mọi quái và boss: không còn hình báo nào khi không có chiêu.

### 8.9 Máu trùm sau khi đo 🧪
Mỏ: Đốc Công Xích 255, Kẻ Phá Đá Rỗng 285, Bọ Mẹ Than 350, Quản Đốc Rỗng 820. Rừng: Sói Đầu Đàn 280, Kẻ Tắt Đèn 290, Gốc Rễ Cổ Thụ 360, Mẹ Đốm Tro 260, Lão Gạc Tro 680.

### 8.10 Vũ khí với từng nhóm quái
Bot kiểu thường, giây trung bình để hạ cả nhóm. Đậm là nhanh nhất.

| | Thợ mỏ | Dơi | Ném đá | Bọ giáp | Sói | Gốc rễ | Đốm tro | Hỗn hợp |
|---|---|---|---|---|---|---|---|---|
| Dao | **4,1** | 4,4 | **3,1** | 5,2 | **2,7** | 6,2 | 2,3 | 11,7 |
| Cuốc | 4,3 | 3,7 | 5,9 | 4,3 | 3,2 | **4,0** | **2,1** | 11,9 |
| Búa | 5,7 | 5,6 | 5,0 | **4,1** | 4,3 | 6,2 | 2,4 | **11,6** |
| Rìu | 4,8 | **3,0** | 4,8 | 6,0 | 3,5 | 5,7 | 2,5 | 13,7 |

Mỗi vũ khí nhanh nhất ở ít nhất một nhóm. Dao mạnh nhất với quái mềm và yếu nhất với Bọ giáp; Búa chậm khi đánh lẻ nhưng nhanh nhất với nhóm đông lẫn lộn. Đo trên bản gần cuối lô, 3 seed × 2 lượt.

## Lịch sử thay đổi
| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-24 | 1.0 | Bản đầu cho Lô D1 |
| 2026-12-25 | 1.1 | Khớp với bản đã code: chiêu Quản Đốc, máu trùm 96 / 120 / 145 / 380, nguồn đủ 16 kỹ năng (`SkillSources`) |
| 2026-12-25 | 2.0 | Lô D2: mục 8 (boss không có E giữa trận, đòn kết, đặc biệt mới, nhánh rèn, hình báo) |
| 2026-12-25 | 2.1 | Mục 8.9–8.10: máu trùm và bảng vũ khí đo bằng bot |
