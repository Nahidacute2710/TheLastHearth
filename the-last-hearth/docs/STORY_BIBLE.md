# THE LAST HEARTH — Story Bible

> Phiên bản: 0.7 · Cập nhật: 2026-12-04
> Quy ước nhãn giống GDD: **✅ ĐÃ CHỐT** · **ĐỀ XUẤT** · **❓** câu hỏi mở.
> Bối cảnh chung (Vael, Tro Lặng, Ngọn Lửa Gốc, Kẻ Rỗng) ở `GAME_DESIGN_DOCUMENT.md` mục 4. File này ghi chi tiết nhân vật và cốt truyện, bổ sung dần trong Vertical Slice.

---

## 1. Nhân vật chính: Maren

✅ **Bản đầu, chủ dự án chốt 2026-11-28. Còn sửa được đến hết VS-F.**

| Mục | Nội dung |
|---|---|
| Tên | Maren |
| Giới tính | Nữ |
| Tuổi | Khoảng 30 |
| Nghề cũ | Người đưa thư trên các tuyến đường của Vael |
| Lý do đến quán | Nhận chìa khóa quán qua một lá thư của người chủ cũ, người đã biến mất |

- Id trong code vẫn là `innkeeper` (vai trò, không phải tên), nên đổi tên nhân vật không phải đổi code.
- Tên hiển thị khi cần sẽ đi qua khóa dịch (ví dụ `CHAR_MAREN_NAME`), chưa tạo ở thời điểm này.

## 2. Lá thư của người chủ cũ (BẢN NHÁP, VS-E1)

✏️ **Bản nháp 2026-11-28, Claude viết, chờ chủ dự án duyệt. Còn sửa được đến hết VS-F.**

Mỗi lần nhóm Ngọn Lửa Gốc lên cấp, Maren đọc thêm 1–2 câu của lá thư. Giọng trầm, bí ẩn, gợi về Tro Lặng và tầng hầm, không giải thích hết. Người viết không ký tên. Khóa dịch nằm trong `localization/translations.csv`, cấp nào mở đoạn nào ghi ở `data/hearth/hearth_levels.tres`. Panel lò sưởi cho đọc lại mọi đoạn đã mở.

| Cấp | Khóa dịch | Tiếng Việt | English |
|---|---|---|---|
| 2 | `LETTER_HEARTH_2` | Maren. Nếu lửa đã bén lại, nghĩa là quán vẫn còn nhận ra cô. Đừng để nó tắt, kể cả những đêm cô mệt nhất. | Maren. If the fire has caught again, then the inn still knows you. Do not let it go out, not even on the nights you are tired. |
| 3 | `LETTER_HEARTH_3` | Khách sẽ đến nhiều hơn. Không phải vì bát súp. Ở đâu còn lửa, ở đó người ta còn nhớ tên mình. | More travelers will come. Not for the stew. Wherever a fire still burns, people still remember their own names. |
| 4 | `LETTER_HEARTH_4` | Tôi đã đào quá sâu dưới tầng hầm. Dưới đó tro vẫn rơi dù chẳng có ngọn lửa nào cháy. Nếu sự im lặng bắt đầu nghe như tiếng người, hãy quay lên. | I dug too deep beneath the cellar. Down there the ash falls with no fire to make it. If the silence starts to sound like a voice, come back up. |
| 5 | `LETTER_HEARTH_5` | Tro Lặng không sợ lửa. Nó sợ thứ mà ngọn lửa này đang canh giữ. Hãy tha lỗi cho tôi vì đã để lại chiếc chìa khóa cho cô. | The Hush does not fear fire. It fears what this fire is keeping. Forgive me for leaving you the key. |

| Boss (L4) | `LETTER_FOREMAN` | Quản đốc giữ chìa khóa các đường hầm dưới. Không chiếc nào mở được thứ gì trong mỏ. Hãy tìm dưới chân cầu thang tầng hầm, chỗ đá vẫn còn ấm. | The foreman kept the keys to the lower shafts. None of them opens anything in the mine. Look under the cellar stairs, where the stone stays warm. |

Đoạn `LETTER_FOREMAN` (bản nháp, L4 2026-12-04) mở khi hạ Quản Đốc Rỗng lần đầu, không theo cấp lửa; gợi tầng hầm cho phần sau.

Ý đồ: đoạn 3 nối với GDD (người nhiễm Tro Lặng quên tên nhau); đoạn 4 gợi nguồn Tro Lặng ở dưới sâu (GDD mục 4, câu hỏi mở); đoạn 5 gợi "Ngọn Lửa Gốc kháng cự vì đang canh giữ một thứ", để ngỏ cho VS-F.

## 2b. Lời thoại của khách (BẢN NHÁP, S1)

✏️ **Bản nháp 2026-12-04, Claude viết, chờ chủ dự án duyệt.** Bấm E vào khách mở hội thoại: lời chào (nhắc món họ muốn), rồi 3 lựa chọn: **Đưa món (có N)** (mờ khi kho không có), **Hỏi chuyện dưới mỏ** (một câu mẹo chơi, giọng nhân vật), **Thôi**. Đưa món xong khách nói một câu cảm ơn. Dữ liệu: `data/dialogue/customer_<id>.tres`, khóa `DIALOGUE_<ID>_GREET / _THANKS / _MINE`. `{dish}` là tên món.

| Khách | Lời chào | Cảm ơn | Chuyện dưới mỏ |
|---|---|---|---|
| Lữ Khách | Đường dài quá. Có gì nóng không? Một bát {dish} là đủ. | Ấm tới tận bụng. Cảm ơn cô. | Nấm mọc ở mấy góc tối dưới đó. Chúng chẳng ngại tro. Có lẽ chỉ có chúng là không ngại. |
| Thợ Mỏ Già | Hừm. Cho một {dish}, nếu hôm nay lũ dơi chịu thua cô. | Vị như mấy ca mỏ ngày xưa. Hồi chưa có tro. | Dơi Tro đậu chỗ trần cao. Đánh cả bầy, đừng đuổi một con. Hiếm con nào rơi lại nguyên cánh. |
| Người Đưa Thư Đường Tro | Tro lại phủ đường. Cho tôi {dish}, nó làm thông cổ. | Cô từng đưa thư phải không? Nhìn dáng đi là biết. | Rêu sáng mọc trên vách ẩm. Hái trước khi Kẻ Rỗng giẫm lên. |

Bản tiếng Anh ở `localization/translations.csv`. Câu cảm ơn của Người Đưa Thư nối với quá khứ Maren (từng đưa thư), mở đường cho nhiệm vụ túi thư (S3).

## 2c. Mốc thân thiết với khách (BẢN NHÁP, S2)

✏️ **Bản nháp 2026-12-04, Claude viết, chờ chủ dự án duyệt.** Mỗi khách có 3 mốc. Đưa đúng món khách thích +3 điểm, món khác +1 điểm (và chỉ trả nửa giá) 🧪. Tới mốc: nhận quà ngay (thông báo), rồi khách kể một đoạn ngay sau câu cảm ơn (nếu lỡ thì lần bấm E sau). Giọng trầm, gợi về Vael, Tro Lặng, người chủ cũ, không giải thích hết. Dữ liệu: `milestones` trong `data/customers/<id>.tres`, hội thoại `data/dialogue/bond_<id>_<n>.tres`, khóa `BOND_<ID>_<n>_<k>` (lựa chọn của Maren: `_C<k>`).

### Lữ Khách

**Mốc 6 điểm: 4 Nấm Hang.**

- Lạ thật. Ở các quán khác người ta hỏi tên tôi. Cô thì không bao giờ hỏi.
- ...Tôi từng biết. Nó nằm đâu đó trên con đường phía bắc, dưới lớp tro.
- Phải. Ở đây chỉ cần lửa.
- Maren chọn: “Tên anh là gì?” / “Ở đây không ai cần tên.” (mỗi lựa chọn dẫn tới một câu cuối khác ở trên, trừ khi cùng một câu).

**Mốc 18 điểm: 2 Súp Nấm.**

- Tôi đã đi qua Vael ba lần. Lần đầu, mỏ sáng đèn suốt đêm. Lần thứ hai, chỉ còn tiếng cuốc.
- Lần này chỉ có tro rơi. Không một tiếng động.
- Có những người trên đường cứ đứng yên, nhìn về phía núi. Như thể có ai đang gọi họ.

**Mốc 36 điểm: 30 vàng.**

- Người giữ quán trước cô cũng chưa bao giờ hỏi tên tôi.
- Đêm cuối tôi gặp ông, ông đứng ở đầu cầu thang tầng hầm rất lâu. Ông bảo lửa đang nói chuyện với ông.
- Ông không kể. Ông chỉ dặn: nếu có ai đến thay ông, hãy ở lại vài đêm. Để quán còn nghe tiếng người.
- Maren chọn: “Lửa nói gì?” / “Cảm ơn anh đã kể.” (mỗi lựa chọn dẫn tới một câu cuối khác ở trên, trừ khi cùng một câu).

### Thợ Mỏ Già

**Mốc 3 điểm: 6 Than Hồng.**

- Cái cuốc đó... nó từng treo trên giá kia, hồi chủ cũ còn ở đây.
- Ông ấy không phải thợ mỏ. Nhưng ông xuống mỏ nhiều hơn bất kỳ ai trong bọn tôi.

**Mốc 9 điểm: 3 Cánh Dơi.**

- Trước khi tro rơi, bọn tôi đào theo mạch than đỏ. Càng xuống sâu, than càng ấm. Ấm như có thứ gì dưới đó đang thở.
- Rồi một ca đêm, cả đội ở tầng dưới ngừng gõ cuốc. Không ai kêu. Chỉ là... im lặng.
- Có. Họ vẫn ở đó, tay vẫn cầm cuốc. Nhưng họ không còn nhận ra tôi là ai.
- Đừng. Cứ giữ lửa cháy là được.
- Maren chọn: “Ông có xuống tìm họ không?” / “Tôi rất tiếc.” (mỗi lựa chọn dẫn tới một câu cuối khác ở trên, trừ khi cùng một câu).

**Mốc 18 điểm: giá vàng ở lò rèn −15%.**

- Quản đốc của bọn tôi giữ chìa khóa mọi đường hầm. Nếu cô đã gặp hắn dưới đó... thì cô biết hắn giờ ra sao rồi.
- Cái lò rèn kia là tôi dựng cho chủ cũ. Cứ dùng. Tôi sẽ lo để cô được giá rèn nhẹ hơn.

### Người Đưa Thư Đường Tro

**Mốc 3 điểm: 4 Rêu Phát Sáng.**

- Tuyến phía nam đóng rồi. Tro phủ kín mọi biển chỉ đường. Tôi đi bằng trí nhớ.
- Cô cũng từng đi tuyến đó, phải không? Cô có nhớ lò bánh ở ngã ba Hollin không?
- Giờ nó không còn nữa. Nhưng tôi mừng là vẫn có người nhớ.
- Vậy là tro đã chạm tới cô rồi. Chỉ một chút thôi. Ở gần lửa đi.
- Maren chọn: “Tôi nhớ.” / “Không... tôi không nhớ.” (mỗi lựa chọn dẫn tới một câu cuối khác ở trên, trừ khi cùng một câu).

**Mốc 12 điểm: 2 Trà Rêu Sáng.**

- Có những lá thư tôi không giao được. Người nhận vẫn còn đó, nhưng khi tôi đọc tên họ, họ không quay lại.
- Tôi vẫn giữ hết. Phải có ai đó nhớ những cái tên ấy.

**Mốc 24 điểm: 40 vàng.**

- Có một lá thư gửi tới quán này trước khi cô đến. Không ghi tên người nhận. Chỉ ghi: “Cho người giữ lửa tiếp theo.”
- Chính tôi đã giao nó. Cô đang giữ nó, phải không?

Ý đồ: Lữ Khách quên tên mình (Tro Lặng làm người ta quên tên, GDD mục 4) và là người cuối cùng thấy chủ cũ đứng ở cầu thang tầng hầm. Thợ Mỏ Già biết mạch than ấm dưới sâu và đội thợ "im lặng" thành Kẻ Rỗng; ông dựng lò rèn cho chủ cũ. Người Đưa Thư thử trí nhớ của Maren (lựa chọn "không nhớ" gợi rằng tro đã chạm tới cô) và là người đã giao lá thư "cho người giữ lửa tiếp theo". Ngã ba Hollin là địa danh mới (bản nháp).

## 2d. Nhiệm vụ đầu tiên: Túi thư thất lạc (BẢN NHÁP, S3)

✏️ **Bản nháp 2026-12-04, Claude viết, chờ chủ dự án duyệt.** Người Đưa Thư Đường Tro (có từ cấp lửa 4). Trong hội thoại có lựa chọn "Anh có vẻ lo lắng." (chỉ hiện khi chưa nhận nhiệm vụ).

- Người Đưa Thư: Trên đường tới đây tôi đi tắt qua mỏ cũ. Có thứ gì đó bước ra từ bóng tối, và tôi chạy. Túi thư thì ở lại.
- Người Đưa Thư: Trong đó có thư của những người có lẽ vẫn đang chờ. Một lá gửi cho quán này.
- Maren chọn: "Tôi sẽ tìm nó." (nhận) / "Để sau." (để sau).
- Người Đưa Thư: Cảm ơn cô. Túi da nâu, có dấu niêm tro đỏ. Nó vẫn nằm chỗ tôi đánh rơi, không lẫn với đá đâu.

Túi thư nằm ở một phòng ngẫu nhiên trong mỏ (không phải phòng có thang, không phải phòng boss), là vật phẩm nhiệm vụ (chết không mất). Mang về, chọn "Trả túi thư":

- Người Đưa Thư: Cô tìm được rồi. Dấu niêm vẫn còn nguyên. Đây, tiền công của cô. Còn lá này là của cô.
- (dẫn truyện) Phong bì đã cũ. Nét chữ giống hệt lá thư bên lò sưởi.
- (lá thư) **Maren. Nếu lá thư này tới tay cô, nghĩa là tôi đã không kịp quay lại. Chiếc chìa khóa không mở cửa quán. Nó mở thứ nằm bên dưới ngọn lửa. Đừng xuống đó một mình, và đừng bao giờ xuống khi lửa còn yếu.**
- Maren: ...Ông ấy đã biết tên mình trước cả khi viết thư cho mình.

Khóa của lá thư: `LETTER_MAIL_BAG`, được thêm vào các đoạn thư ở lò sưởi (đọc lại được). Ý đồ: chủ cũ biết tên Maren từ trước (mở câu hỏi quan hệ giữa hai người, mục 3); chìa khóa "mở thứ nằm bên dưới ngọn lửa" nối với `LETTER_FOREMAN` (tầng hầm, đá ấm).

## 2e. Cảnh mở đầu (BẢN NHÁP, S4)

✏️ **Bản nháp 2026-12-04, Claude viết, chờ chủ dự án duyệt.** Phát khi bấm Chơi mới, trên nền quán thật (lò sưởi tắt, không lửa, không ánh sáng). Esc bỏ qua cả cảnh, lửa vẫn được nhóm. File `data/dialogue/intro.tres`, khóa `INTRO_*` và `LETTER_INTRO`.

- (dẫn truyện) Ba ngày trên Đường Tro. Cuối đường là một quán trọ không còn ánh đèn.
- (dẫn truyện) Cửa không hề khóa. Bên trong, lò sưởi lạnh tanh, và một lá thư nằm chờ trên bệ lò.
- Maren: Có người đã đi vội. Ghế còn kéo ra. Tro phủ lên mọi thứ.
- (lá thư) **Maren. Quán giờ là của cô. Trước mọi việc, hãy nhóm Ngọn Lửa Gốc và giữ cho nó cháy. Thứ ngủ bên dưới chỉ yên chừng nào lửa còn.**
- Maren: Không ký tên. Chỉ dặn phải làm gì.
- Maren chọn: "Nhóm lửa." / "Đọc lại lá thư." (quay lại đọc lá thư).
- (dẫn truyện) Củi bén lửa. Hơi ấm len dần vào căn phòng, và đâu đó dưới sàn, có thứ gì lặng đi. ← lửa bén ở đây (cờ `hearth_lit`)
- Maren: Được rồi. Một món vũ khí, một cái bếp, một tầng hầm. Xem quán này cần gì.

Lá thư mở đầu được giữ ở lò sưởi, là đoạn đầu tiên (đọc lại được). Ý đồ: "thứ ngủ bên dưới chỉ yên chừng nào lửa còn" là lời hứa của cả game (giữ lửa, xuống mỏ). Câu "có thứ gì lặng đi" dưới sàn nối với tầng hầm và Quản Đốc Rỗng. Cửa không khóa, khớp với `LETTER_MAIL_BAG` ("chiếc chìa khóa không mở cửa quán").

## 3. Câu hỏi mở (chốt dần đến VS-F)

- ❓ Duyệt bản nháp lá thư ở mục 2 (giọng văn, độ lộ bí ẩn, có ký tên hay không).
- ❓ Quan hệ giữa Maren và người chủ cũ (người quen, khách quen trên tuyến thư, hay người lạ?).
- ❓ Mạch nhiệm vụ ngắn của Vertical Slice (VS-F) gắn với Quản Đốc Rỗng thế nào.

## 4. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-04 | 0.7 | Cảnh mở đầu và lá thư `LETTER_INTRO` (bản nháp, S4) |
| 2026-12-04 | 0.6 | Nhiệm vụ túi thư và lá thư `LETTER_MAIL_BAG` (bản nháp, S3) |
| 2026-12-04 | 0.5 | Mốc thân thiết với khách (bản nháp, S2) |
| 2026-12-04 | 0.4 | Lời thoại khách (bản nháp, S1) |
| 2026-12-04 | 0.3 | Đoạn thư `LETTER_FOREMAN` (bản nháp) khi hạ boss lần đầu |
| 2026-11-28 | 0.2 | Bản nháp lá thư người chủ cũ (4 đoạn, mở theo cấp Ngọn Lửa Gốc) |
| 2026-11-28 | 0.1 | Bản khởi tạo: nhân vật chính Maren (bản đầu) |
