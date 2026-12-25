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

**Giá chốt 🧪** (vàng / than / gỗ tro): lửa 2 30/5 · lửa 3 100/16 · lửa 4 220/15 · lửa 5 320/23 · lửa 6 400/30/20 · lửa 7 460/36/35 · lửa 8 560/46/45. Rèn: thêm Cánh Dơi (cấp 2), Nhựa Cây (cấp 3), nên nguyên liệu khu cũ vẫn có chỗ dùng.

## Lịch sử thay đổi
| Ngày | Nội dung |
|---|---|
| 2026-12-25 | Bản đầu, trước khi đo |
| 2026-12-25 | Mục 5: bảng trước/sau và giá chốt |
