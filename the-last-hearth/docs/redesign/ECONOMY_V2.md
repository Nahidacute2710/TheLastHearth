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
*(điền ở mốc D)*

## Lịch sử thay đổi
| Ngày | Nội dung |
|---|---|
| 2026-12-25 | Bản đầu, trước khi đo |
