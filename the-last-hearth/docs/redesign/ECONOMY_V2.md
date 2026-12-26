# ECONOMY V2 — Kinh tế sau Lô D2

> 2026-12-25. Viết trước khi chỉnh số; bảng "sau khi chỉnh" điền bằng số đo ở mục 5. Mọi con số 🧪.

## 1. Vấn đề
Chủ dự án chơi D1 thấy **thừa tài nguyên**. Bot D1 lại báo thiếu vàng. Hai điều cùng đúng: bot đi mua mọi thứ ngay khi đủ nên chỉ nhìn vàng, còn nguyên liệu chất đống trong kho thì không ai đo.

## 2. Mục tiêu
1. Mỗi loại tài nguyên: tồn kho không quá khoảng **1,5 lần giá nâng kế tiếp** cần loại đó.
2. Mỗi cấp lửa đạt được trong **2–3 chuyến thành công**.
3. Cầu thang cần lửa cấp 3 và 5 không được thành cày vàng: nếu lý do duy nhất còn thiếu là vàng thì giảm giá hoặc thêm nguồn vàng từ **chơi giỏi**.
4. Nguyên liệu khu cũ vẫn có chỗ dùng ở cấp cao; cấp cao cần thêm nguyên liệu của khu mới.

## 3. Cách đo
`tests/bot/` ghi mỗi sáng: với từng loại, **kiếm / tiêu / tồn** trong ngày hôm trước, và giá nâng kế tiếp. `tools/economy_table.py` gộp log thành bảng theo ngày. Người chơi thật nhặt nhiều hơn bot, nên bảng có thêm dòng "vét sạch phòng" = bot nhặt mọi thứ trong mọi phòng đi qua.

## 4. Đòn bẩy, theo thứ tự dùng
1. Số vỉa và cây nấm mỗi phòng (bớt ở phòng có 2 vỉa trở lên).
2. Tỉ lệ rơi của quái thường: Thắp Lại vẫn chắc chắn rơi nhưng chỉ **một** món.
3. Rương: đồ cốt truyện và bản vẽ giữ nguyên, than trong rương giảm.
4. Giá tăng dần theo cấp: lửa quán, rèn, chế tạo.
5. Vàng từ chơi giỏi: khách đúng món thích trả thêm, người được cứu gửi vàng một lần, mini-boss rơi vàng lần đầu.

## 5. Số đo
Bot demo, 3 ván kiểu giỏi + 3 ván kiểu thường, cùng seed trước và sau. Số là **trung vị / lớn nhất**; "tồn" = kho mỗi sáng chia cho giá lửa kế tiếp.

| | Trước (D1) | Sau (D2) |
|---|---|---|
| Than ở lửa 2 | 3,0 / 3,4 | 1,3 / 1,3 |
| Than ở lửa 3 | 0,9 / 2,3 | 0,6 / 2,2 |
| Than ở lửa 4 | 1,0 / 2,4 | 0,7 / 1,9 |
| Vàng ở lửa 2 | 0,6 / 0,8 | 1,4 / 1,4 |
| Vàng ở lửa 3 | 0,5 / 0,9 | 1,4 / 4,4 |
| Vàng ở lửa 4 | 0,5 / 1,0 | 1,6 / 3,2 |
| Số sáng chỉ còn thiếu vàng | 24 | 1 |
| Chuyến về an toàn tới lửa 2 / 3 / 4 / 5 | 2 / 0 / 2 / 2 | 2 / 0 / 4 / 1 |

**Thứ thừa là than**, không phải vàng: ở lửa 2 kho có sẵn gấp 3 lần giá, vì vỉa mọc lại mỗi ngày trong khi người chơi đợi vàng. Người nhặt kỹ hơn bot nên thấy thừa rõ hơn. Đã bớt vỉa và phần rơi than, hạ giá vàng, thêm vàng từ chơi giỏi (khách đúng món, mini-boss lần đầu, bàn đầy).

Các con số lớn nhất của vàng (3,2–4,4) đến từ một ván kiểu giỏi mắc kẹt nhiều ngày ở lửa 3 vì hết nấm và thiếu than. Vì thế sau lần đo này than của lửa 4 hạ tiếp từ 18 xuống 15; đo lại ở cuối lô.

**Đo lại ở cuối lô** (12 ván demo, 3 kiểu bot; trung vị / lớn nhất, tính theo giá nâng kế tiếp): than ở lửa 2 / 3 / 4 là 1,7 / 0,7 / 1,2 (lớn nhất 2,2 / 2,6 / 2,7); vàng là 1,0 / 1,0 / 0,7 (lớn nhất 1,4 / 2,3 / 1,6). Chuyến về an toàn cho lửa 2 / 3 / 4 / 5: 1 / 1 / 2 / 1, lớn nhất 4. Trung vị than ở lửa 2 còn hơi trên mức 1,5. Các số lớn nhất đến từ những ván chết liên tiếp. Rừng (4 ván): lửa 6 đạt ở ngày 4–5, một ván không đạt vì chết khi đang mang gỗ.

**Rừng tự nuôi (Lô D2.1)**, 9 ván bot từ lúc mở rừng, 60 phút mỗi ván. Trước: bot về Mỏ cách ngày vì gỗ chỉ bằng 0,2 giá nâng, nấm và than chỉ có ở Mỏ, trong khi quả mọng thừa 12–21. Đã thêm 8 thân cây đổ (mỗi thân còn 1–2 than đỏ), 21 cụm 2 nấm, gỗ từ Gốc Rễ Tro, than từ Người Đốt Rừng, Bánh Quả Mọng Đêm chỉ cần quả mọng và thành một bữa đủ (+2 máu tối đa). Sau: 48 chuyến Rừng / 24 chuyến Mỏ.

| Tồn / giá kế tiếp (trung vị / lớn nhất) | Lửa 5 | Lửa 6 | Lửa 7 |
|---|---|---|---|
| Gỗ Tro | 0,2 / 3,1 | 0,6 / 1,8 | 0,0 / 0,3 |
| Than Hồng | 1,5 / 3,7 | 0,8 / 1,6 | 0,0 / 0,7 |
| Vàng | 1,4 / 3,1 | 1,0 / 2,1 | 0,6 / 1,0 |

Trung vị không vượt mức 1,5. Các số lớn nhất đến từ ván kẹt lâu ở lửa 5 vì chết khi đang mang gỗ.

**Giá chốt 🧪** (vàng / than / gỗ tro): lửa 2 30/5 · lửa 3 100/16 · lửa 4 220/15 · lửa 5 320/20 · lửa 6 400/24/14 · lửa 7 460/28/24 · lửa 8 520/32/14 (Lô D3, trước là 560/34/34). Rèn: thêm Cánh Dơi (cấp 2), Nhựa Cây (cấp 3), nên nguyên liệu khu cũ vẫn có chỗ dùng.

**Tàn Tích và lửa 8 (Lô D3)**, 4 ván bot thường từ lúc khu 3 vừa mở (lửa 7) tới khi hạ Chủ Lễ Rỗng, khoảng 36–50 phút chơi mỗi ván:

| Tồn / giá lửa 8 (trung vị / lớn nhất) | Lửa 7 |
|---|---|
| Vàng | 1,4 / 2,4 |
| Than Hồng | 1,4 / 3,6 |
| Gỗ Tro | 0,1 / 0,8 |

Lửa 8 chỉ thắp được sau Chủ Lễ (cần Than Gốc Vỡ), nên vàng và than dồn lại vài ngày cuối; trung vị vẫn không vượt mức 1,5. Gỗ chỉ có ở Rừng và là lý do quay lại đó một hai chuyến, vì thế giá gỗ hạ từ 34 xuống 18. Tàn Tích tự nuôi người đi: Lúa Mạch Tro thành Bánh Mì Đèn (chỉ 4 lúa mạch, công thức trong rương V1-08), nên không phải về Mỏ hái nấm. Mật Đền là nguyên liệu dư ra một ít (tồn 6–10), dành cho Rượu Mật và rèn.

## Lịch sử thay đổi
| Ngày | Nội dung |
|---|---|
| 2026-12-25 | Bản đầu, trước khi đo |
| 2026-12-25 | Mục 5: bảng trước/sau và giá chốt |
| 2026-12-25 | Mục 5: Rừng tự nuôi (Lô D2.1) |
| 2026-12-25 | Mục 5: Tàn Tích và lửa 8 (Lô D3) |
| 2026-12-26 | Lửa 8: 520/32/14, bốn xà gỗ ở Tàn Tích, Cánh Dơi 35 % (Lô D5) |
