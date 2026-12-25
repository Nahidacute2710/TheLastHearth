# Tàn Tích Vael — 5 tầng, 78 phòng (Lô D3)

> Phần đầu viết tay (`docs/redesign/RUINS_ROOMS_INTRO.md`); phần bảng và bản đồ sinh từ `tools/ruins/rooms.py` bởi `tools/gen_ruins_floors.py`, đừng sửa tay.

## Ý chung
- Khuôn D1, D2: một phòng một màn hình 40 × 22 ô, tối đa 4 cửa, camera khóa, một ý đồ và một điểm nhấn. Riêng lễ đài 56 × 32 ô.
- **Phải ra một kinh đô:** khác Mỏ (đá thô, gỗ chống) và Rừng (cây), ở đây mọi thứ do người xây: đường lát, mặt nhà, thảm, kệ, đá lễ. Đi từ nơi công cộng nhất (đường lễ) vào nơi riêng tư nhất (nhà dân), rồi tới nơi quyết định (Hội), nơi trả giá (Kho Tên) và nơi chuyện xảy ra (Đền).
- **78 phòng chứ không 80:** hai phòng "cho đủ số" ở Phố Tro và Đền bị bỏ vì không có ý đồ riêng.
- **Đèn đường** (chữ L) thắp bằng cách đứng cạnh bấm E, không tốn than: Đèn Rước Bay gần đó dịu lại và bay về đậu quanh cột.
- **Save cũ:** phòng mới mang mã `V` nên không đọc nhầm cửa của phòng cũ (`T`). Chìa, rương, câu đố, tài liệu, mini-boss, đèn rước giữ nguyên cờ. Ai đã thắp đèn nào thì đèn đó vẫn cháy ở tầng mới tương ứng (Sảnh Hội cũ là tầng 2, giờ là tầng 3; Đền cũ là tầng 3, giờ là tầng 5).

## Năm tầng
| Tầng | Cảm giác | Bảng màu | Mini-boss | Người cứu được |
|---|---|---|---|---|
| 1. **Đường Rước Lửa** | đại lộ đêm hội, đèn lồng giăng ngang, cờ đỏ, cánh hoa giấy | đá xanh đêm, đỏ, vàng đèn | Đội Trưởng Cấm Vệ | **Edda**, người thắp đèn cho đoàn rước |
| 2. **Phố Tro** | nhà dân, chợ, giếng; áo còn phơi, bữa tối còn trên bàn | vữa vàng đất, gỗ nâu, rêu | **Vợ Chồng Thợ Bánh** *(mới)* | **Joss**, phu canh phố |
| 3. **Sảnh Hội** | thảm đỏ rượu, gỗ sẫm, vàng, nền ca rô | đỏ rượu, vàng, đen trắng | Kẻ Chép Tên | |
| 4. **Kho Tên** | tường ngăn kéo cao tới trần, dải giấy treo, mực phát sáng | giấy ngà, xanh mực | **Thủ Thư Mù** *(mới)* | **Pell**, học việc chép tên |
| 5. **Đền Không Tắt** | đá đen, rãnh lửa chảy, lò khổng lồ | đen, cam nóng chảy | Người Rước Đuốc; boss Chủ Lễ Rỗng | **Anselm**, người giữ lửa già nhất |

## Quái thường (mỗi loại ít nhất 4 chiêu)
| Quái | Chiêu | Dùng được gì |
|---|---|---|
| Dân Phố Rỗng, đoàn rước | đập đèn · xô vai · ném đèn · níu áo *(tím, giật ra bằng né)* | **thắp lại một người thì cả hàng chậm lại, ngoái nhìn 4 s** |
| Lính Gác Khiên | đẩy khiên · đâm giáo · lao khiên · giậm chân dồn | vòng ra lưng, hoặc **phản đòn thì khiên mở 2,5 s** |
| Đèn Rước Bay | nhả lửa · lao cháy · mưa tàn lửa · chập chờn | **đèn đường dỗ được**; lao vào bụi bột, dầu là nổ |
| Kẻ Chép Nhỏ | vẩy mực · viết chữ dưới chân · gạch ngang · chép khiên | giấy: lửa làm nó khựng |
| Tượng Canh | đập tay · bước rung · quay mặt · đứng im giả | không thắp lại được, chỉ nứt vỡ: Hội dựng tượng theo dáng người bị gạch tên |
| Người Giữ Lửa Rỗng | thổi đường lửa · vẩy than · ôm lửa · bễ gió | né xéo |
| **Phu Canh Rỗng** *(mới)* | gõ sào · quét sào dài · **rung chuông gọi người** · soi đèn làm chậm | cắt chuông bằng một đòn trúng |
| **Trang Sống** *(mới)* | mưa giấy · cuốn tròn cắt · gập thành chim lao · tản ra rồi tụ sau lưng | không phải người, không thắp lại; lửa cháy lan cả bầy |

## Mini-boss
Đủ luật D1, D2: Nứt vỡ chỉ là khoảng hở 2 s, **E chỉ một lần khi đã gục**, không choáng vì húc hay kẹt, chiêu lặp thì lờn.
1. **Đội Trưởng Cấm Vệ Rỗng.** Khiên tháp. Khiên không còn kẹt cột: chỉ **phản đòn** hoặc đòn nặng đúng lúc mở được khiên. Pha 2 ông bỏ khiên, hai tay cầm giáo.
2. **Dorrin và Maeve, Vợ Chồng Thợ Bánh.** Hai người, một thanh máu. Dorrin nặng, dùng xẻng lò và khay bánh; Maeve nhanh, rải bột. **Bột gặp lửa của chồng thì nổ**: đứng cho xẻng than đi qua đám bột cạnh ông. Đánh một người thì người kia tới đỡ. Kết: Maren thắp Maeve, Maeve nắm tay Dorrin.
3. **Kẻ Chép Tên Rỗng.** Nhìn Maren rồi **chép lại vũ khí và kỹ năng cô vừa dùng**: chữ hiện trên sổ báo trước ông sắp đánh kiểu gì. Đổi vũ khí thì trang chép cũ hỏng.
4. **Thủ Thư Mù.** Bà không thấy, chỉ **nghe**: chạy, đánh, né đều có tiếng; đi chậm hoặc đứng yên thì bà mất dấu. Năm quả chuông treo quanh phòng: đánh chuông thì bà lao về phía đó và hở lưng.
5. **Người Rước Đuốc Rỗng** *(không bắt buộc)*. Ông giữ ngọn lửa cuối cùng cầm bằng tay. Hết trận, ông **trao đuốc cho Maren**. Ngọn đuốc ấy cháy ở quán.

## Chủ Lễ Rỗng
3 pha, 3–4 phút, trận khó nhất tới giờ. Quanh lễ đài có **sáu người giữ lửa** giữ vòng lửa. Mỗi pha hai người tỉnh dậy đánh cùng ông; làm nứt rồi thắp lại (E, vì họ là quái thường) thì họ buông vòng: ông mất một lớp che, chậm đi, và một ngọn lửa trong vòng lễ tắt, sàn có thêm chỗ đứng. Không thắp ai vẫn thắng được, chỉ lâu và khó hơn.

## Chuyện người chơi phải hiểu khi rời khu này
1. Lửa trong thành yếu dần. Hội muốn **một ngọn lửa không bao giờ tắt**, nuôi bằng tên của mọi người (bản tin V1-10, bốn cuốn biên niên V4-04).
2. Trong Hội có một người ký tên **Y.** nói không, bỏ phiếu một chống mười hai, rút tên mình và bỏ đi (biên bản V3-10, ngăn kéo V4-08, lá thư V5-S).
3. Đêm lễ, ngọn lửa ăn hết tên. Khi không còn tên nào, nó thổi ra **Tro Lặng** (nhật ký V5-12).
4. Y. mang mẩu lửa còn sót đi xa, tới một con đường có quán trọ. Vách ấm ở V5-14 có móc đèn giống hệt cửa quán.

Không ai nói Y. là gì của Maren.
