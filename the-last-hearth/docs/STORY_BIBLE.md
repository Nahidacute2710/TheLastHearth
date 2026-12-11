# THE LAST HEARTH — Story Bible

> Phiên bản: 0.8 · Cập nhật: 2026-12-06
> Quy ước nhãn giống GDD: **✅ ĐÃ CHỐT** · **ĐỀ XUẤT** · **❓** câu hỏi mở.
> Bối cảnh chung (Vael, Tro Lặng, Ngọn Lửa Gốc, Kẻ Rỗng) ở `GAME_DESIGN_DOCUMENT.md` mục 4. File này ghi chi tiết nhân vật và cốt truyện, bổ sung dần trong Vertical Slice.

---

## 0. Cốt truyện ngầm (✅ ĐÃ CHỐT 2026-12-06, KHÔNG hé lộ trong demo)

- Người chủ cũ là **bà Ysolde**, bà ngoại của Maren.
- Maren lớn lên ở quán khi còn nhỏ, rời đi khi Tro Lặng xuất hiện lần đầu, và nhớ rất ít về thời đó.
- Ysolde đã xuống tầng hầm để dùng Ngọn Lửa Gốc giữ Tro Lặng bị phong ấn. Lửa trong quán là thứ giữ phong ấn đó.

**Luật viết trong demo:**
- Chỉ **gợi ý**, không nói thẳng. Không ai gọi Ysolde là "bà ngoại", Maren không tự nhận ra.
- Tên **Ysolde** chỉ xuất hiện ở **chữ ký cuối một lá thư** (`LETTER_MAIL_BAG`). Các lá thư khác không ký tên.
- Người chủ cũ là nữ: tiếng Anh dùng she/her, tiếng Việt gọi là "bà" (khách) hoặc "chủ cũ". Thư gửi Maren vẫn xưng "tôi", gọi "cô" để giữ bí ẩn.

**Các gợi ý đang có:**

| Chỗ | Gợi ý |
|---|---|
| `INTRO_6` | Maren biết cái bếp nằm đâu trước khi nhìn thấy (từng sống ở đây) |
| `LETTER_HEARTH_2` | "quán vẫn còn nhận ra cô" |
| `LETTER_HEARTH_4`, `_5` | bà xuống tầng hầm; lửa đang "canh giữ" một thứ (phong ấn) |
| `BOND_OLD_MINER_1_1` | một đứa nhỏ hay ngồi dưới giá vũ khí nhìn lửa (Maren lúc nhỏ) |
| `BOND_ASH_COURIER_1_*` | lựa chọn "không nhớ": tro đã chạm tới trí nhớ của Maren |
| `BOND_WEARY_TRAVELER_3_*` | bà đứng ở đầu cầu thang tầng hầm, "lửa đang nói chuyện với bà" |
| `LETTER_MAIL_BAG` + `QUEST_LOST_MAIL_BAG_RETURN_3` | chữ ký "— Ysolde"; Maren thấy quen tên nhưng không nhớ từ đâu |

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

Mỗi lần nhóm Ngọn Lửa Gốc lên cấp, Maren đọc thêm 1–2 câu của lá thư. Giọng trầm, bí ẩn, gợi về Tro Lặng và tầng hầm, không giải thích hết. Người viết không ký tên, trừ lá thư trong túi thư (S3) ký "— Ysolde" (mục 0). Khóa dịch nằm trong `localization/translations.csv`, cấp nào mở đoạn nào ghi ở `data/hearth/hearth_levels.tres`. Panel lò sưởi cho đọc lại mọi đoạn đã mở.

| Cấp | Khóa dịch | Tiếng Việt | English |
|---|---|---|---|
| 2 | `LETTER_HEARTH_2` | Maren. Nếu lửa đã bén lại, nghĩa là quán vẫn còn nhận ra cô. Đừng để nó tắt, kể cả những đêm cô mệt nhất. | Maren. If the fire has caught again, then the inn still knows you. Do not let it go out, not even on the nights you are tired. |
| 3 | `LETTER_HEARTH_3` | Khách sẽ đến nhiều hơn. Không phải vì bát súp. Ở đâu còn lửa, ở đó người ta còn nhớ tên mình. | More travelers will come. Not for the stew. Wherever a fire still burns, people still remember their own names. |
| 4 | `LETTER_HEARTH_4` | Tôi đã xuống quá sâu dưới tầng hầm. Dưới đó tro vẫn rơi dù chẳng có ngọn lửa nào cháy. Nếu sự im lặng bắt đầu nghe như tiếng người, hãy quay lên. | I dug too deep beneath the cellar. Down there the ash falls with no fire to make it. If the silence starts to sound like a voice, come back up. |
| 5 | `LETTER_HEARTH_5` | Tro Lặng không sợ lửa. Nó sợ thứ mà ngọn lửa này đang canh giữ. Hãy tha lỗi cho tôi vì đã để lại chiếc chìa khóa cho cô. | The Hush does not fear fire. It fears what this fire is keeping. Forgive me for leaving you the key. |

| Boss (L4) | `LETTER_FOREMAN` | Quản đốc giữ chìa khóa các đường hầm dưới. Không chiếc nào mở được thứ gì trong mỏ. Hãy tìm dưới chân cầu thang tầng hầm, chỗ đá vẫn còn ấm. | The foreman kept the keys to the lower shafts. None of them opens anything in the mine. Look under the cellar stairs, where the stone stays warm. |

| Boss rừng (R4) | `LETTER_ANTLER` | Ngọn lửa dưới tầng hầm đã cháy từ trước khi có quán. Phải có người ngồi canh bên nó. Chừng nào gạc hươu trong rừng còn cháy, nghĩa là tôi vẫn còn ở dưới đó, giữ lửa. | The fire beneath the cellar was burning long before the inn was built. Someone has to sit beside it. As long as the antlers in the forest still burn, I am still down there, keeping it. |

✏️ `LETTER_ANTLER` (bản nháp, R4 2026-12-11, Claude viết): mở khi hạ Lão Gạc Tro lần đầu, trang thư cháy sém mắc trên gạc. Cùng giọng và cách xưng "tôi/cô" của các đoạn thư khác, **không ký tên, không nhắc "bà"**. Ý đồ: gợi người chủ cũ vẫn còn sống dưới tầng hầm và đang giữ ngọn lửa (mục 0); ngọn lửa trên gạc là "dấu hiệu" ngọn lửa dưới hầm còn cháy, nối rừng với tầng hầm mà không nói thẳng.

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
- Đêm cuối tôi gặp bà, bà đứng ở đầu cầu thang tầng hầm rất lâu. Bà bảo lửa đang nói chuyện với bà.
- Bà không kể. Bà chỉ dặn: nếu có ai đến thay bà, hãy ở lại vài đêm. Để quán còn nghe tiếng người.
- Maren chọn: “Lửa nói gì?” / “Cảm ơn anh đã kể.” (mỗi lựa chọn dẫn tới một câu cuối khác ở trên, trừ khi cùng một câu).

### Thợ Mỏ Già

**Mốc 3 điểm: 6 Than Hồng.**

- Cái cuốc đó... nó từng treo trên giá kia, hồi chủ cũ còn ở đây. Có một đứa nhỏ hay ngồi dưới giá, nhìn lửa.
- Bà ấy không phải thợ mỏ. Nhưng bà xuống mỏ nhiều hơn bất kỳ ai trong bọn tôi.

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

Ý đồ: Lữ Khách quên tên mình (Tro Lặng làm người ta quên tên, GDD mục 4) và là người cuối cùng thấy chủ cũ (bà Ysolde, mục 0) đứng ở cầu thang tầng hầm. Thợ Mỏ Già nhớ "một đứa nhỏ" ngồi dưới giá vũ khí (Maren lúc nhỏ), biết mạch than ấm dưới sâu và đội thợ "im lặng" thành Kẻ Rỗng; ông dựng lò rèn cho chủ cũ. Người Đưa Thư thử trí nhớ của Maren (lựa chọn "không nhớ" gợi rằng tro đã chạm tới cô) và là người đã giao lá thư "cho người giữ lửa tiếp theo". Ngã ba Hollin là địa danh mới (bản nháp).

## 2d. Nhiệm vụ đầu tiên: Túi thư thất lạc (BẢN NHÁP, S3)

✏️ **Bản nháp 2026-12-04, Claude viết, chờ chủ dự án duyệt.** Người Đưa Thư Đường Tro (có từ cấp lửa 4). Trong hội thoại có lựa chọn "Anh có vẻ lo lắng." (chỉ hiện khi chưa nhận nhiệm vụ).

- Người Đưa Thư: Trên đường tới đây tôi đi tắt qua mỏ cũ. Có thứ gì đó bước ra từ bóng tối, và tôi chạy. Túi thư thì ở lại.
- Người Đưa Thư: Trong đó có thư của những người có lẽ vẫn đang chờ. Một lá gửi cho quán này.
- Maren chọn: "Tôi sẽ tìm nó." (nhận) / "Để sau." (để sau).
- Người Đưa Thư: Cảm ơn cô. Túi da nâu, có dấu niêm tro đỏ. Nó vẫn nằm chỗ tôi đánh rơi, không lẫn với đá đâu.

Túi thư nằm ở một phòng ngẫu nhiên trong mỏ (không phải phòng có thang, không phải phòng boss), là vật phẩm nhiệm vụ (chết không mất). Mang về, chọn "Trả túi thư":

- Người Đưa Thư: Cô tìm được rồi. Dấu niêm vẫn còn nguyên. Đây, tiền công của cô. Còn lá này là của cô.
- (dẫn truyện) Phong bì đã cũ. Nét chữ giống hệt lá thư bên lò sưởi.
- (lá thư) **Maren. Nếu lá thư này tới tay cô, nghĩa là tôi đã không kịp quay lại. Chiếc chìa khóa không mở cửa quán. Nó mở thứ nằm bên dưới ngọn lửa. Đừng xuống đó một mình, và đừng bao giờ xuống khi lửa còn yếu. — Ysolde**
- Maren: ...Ysolde. Mình biết cái tên này. Chỉ không nhớ là từ đâu.

Khóa của lá thư: `LETTER_MAIL_BAG`, được thêm vào các đoạn thư ở lò sưởi (đọc lại được). Ý đồ: chữ ký "— Ysolde" là lần duy nhất tên chủ cũ xuất hiện; Maren thấy quen mà không nhớ (gợi quan hệ, mục 0, không nói thẳng); chìa khóa "mở thứ nằm bên dưới ngọn lửa" nối với `LETTER_FOREMAN` (tầng hầm, đá ấm).

## 2e. Cảnh mở đầu (BẢN NHÁP, S4)

✏️ **Bản nháp 2026-12-04, Claude viết, chờ chủ dự án duyệt.** Phát khi bấm Chơi mới, trên nền quán thật (lò sưởi tắt, không lửa, không ánh sáng). Esc bỏ qua cả cảnh, lửa vẫn được nhóm. File `data/dialogue/intro.tres`, khóa `INTRO_*` và `LETTER_INTRO`.

- (dẫn truyện) Ba ngày trên Đường Tro. Cuối đường là một quán trọ không còn ánh đèn.
- (dẫn truyện) Cửa không hề khóa. Bên trong, lò sưởi lạnh tanh, và một lá thư nằm chờ trên bệ lò.
- Maren: Có người đã đi vội. Ghế còn kéo ra. Tro phủ lên mọi thứ.
- (lá thư) **Maren. Quán giờ là của cô. Trước mọi việc, hãy nhóm Ngọn Lửa Gốc và giữ cho nó cháy. Thứ ngủ bên dưới chỉ yên chừng nào lửa còn.**
- Maren: Không ký tên. Chỉ dặn phải làm gì.
- Maren chọn: "Nhóm lửa." / "Đọc lại lá thư." (quay lại đọc lá thư).
- (dẫn truyện) Củi bén lửa. Hơi ấm len dần vào căn phòng, và đâu đó dưới sàn, có thứ gì lặng đi. ← lửa bén ở đây (cờ `hearth_lit`)
- Maren: Lạ thật. Mình biết cái bếp nằm đâu trước cả khi nhìn thấy. Vũ khí, bếp, tầng hầm. Xem quán này cần gì.

Lá thư mở đầu được giữ ở lò sưởi, là đoạn đầu tiên (đọc lại được). Ý đồ: "thứ ngủ bên dưới chỉ yên chừng nào lửa còn" là lời hứa của cả game (giữ lửa, xuống mỏ). Câu "có thứ gì lặng đi" dưới sàn nối với tầng hầm và Quản Đốc Rỗng. Cửa không khóa, khớp với `LETTER_MAIL_BAG` ("chiếc chìa khóa không mở cửa quán").

## 2f. Thợ Săn Tro và nhiệm vụ Đường Tro (BẢN NHÁP, R5)

✏️ **Bản nháp 2026-12-11, Claude viết, chờ chủ dự án duyệt.** Không nêu tên chủ cũ, không ai nói "bà" theo nghĩa họ hàng (Thợ Săn chỉ tả "một bà khoác khăn xám").

**Thợ Săn Tro** (khi đã mở Rừng Tro, thích Thịt Sói Nướng Nhựa):
- Chào: Thịt sói phết nhựa cây. Một {món}, nếu cô có. Hôm nay rừng chẳng cho tôi gì khác.
- Cảm ơn: Ngon. Có vị khói, không phải vị tro.
- Hỏi chuyện trong rừng: Sói đi săn theo bầy ba con. Coi chừng những con cô không thấy. Và giữ một ngọn đèn cháy, sương ăn mất mọi thứ khác.
- Mốc 1 (quà 4 Thịt Sói): Hồi trước tôi săn hươu trong khu rừng đó. Hươu thật, gạc màu nâu. / Cầm lấy chỗ thịt này. Lũ sói còn nợ tôi nhiều hơn thế.
- Mốc 2 (quà 6 Quả Mọng Đêm): Con hươu đực già đã đi trong rừng từ trước khi tro rơi. Giờ gạc nó cháy, và nó chẳng chạy trước thứ gì. / Từng có người từ quán này đi lên, để than hồng ở bìa rừng. Con hươu chưa bao giờ đụng vào. → "Người đó là ai?": Một bà khoác khăn xám. Tôi chưa từng hỏi tên. Cô bước đi giống bà ấy. / "Sao lại là than hồng?": Bà ấy bảo rừng nhớ ai là người giữ lửa. Tôi tưởng bà điên.
- Mốc 3 (quà 60 vàng): Từ khi lửa của cô lớn lên, sương dừng lại ở hàng rào quán. Giờ tôi ngủ ở đây, không ngủ trên cây nữa. / Đây. Hết số tiền bán bộ da cuối cùng. Giữ lửa cho cao vào.

**Nhiệm vụ "Đường Tro"** (sau Túi thư thất lạc, khi đã mở Rừng Tro; lựa chọn "Còn thư nào nữa không?"):
- Người Đưa Thư: Đường Tro giờ chạy xuyên qua rừng. Người đưa thư trước tôi đi lối đó và không bao giờ tới làng kế tiếp.
- Người Đưa Thư: Ông ấy mang một hộp thiếc đựng những lá thư không ai giao được. Nếu nó còn ngoài đó, nó nên quay về với con đường.
- Maren chọn: "Tôi sẽ đi tìm." / "Chưa phải lúc."
- Người Đưa Thư: Hộp thiếc xám, móp méo. Cẩn thận sương. Ông ấy thì không.
- Trả hộp: Hộp của ông ấy. Vẫn đóng kín. Phần lớn tôi mang đi tiếp được. Lá này không có địa chỉ, chỉ có dấu của quán.
- (lá thư `LETTER_ASH_ROAD`) **Nếu con đường tới chỗ cô trước tôi: rừng là nơi im lặng đầu tiên, tầng hầm sẽ là nơi cuối cùng. Tôi để đèn lồng cháy cho người đến sau. Hãy để chúng cháy cho tôi.** / *If the road reaches you before I do: the forest was the first to go quiet, the cellar will be the last. I left the lanterns lit for whoever comes after. Leave them lit for me.*
- Maren: Lần này không ký tên. Vẫn nét chữ đó. Run hơn.

Ý đồ: đèn lồng trong rừng là do chủ cũ thắp (nối cơ chế R1 với cốt truyện); "tầng hầm sẽ là nơi cuối cùng" gợi bà vẫn giữ lửa dưới hầm (cùng hướng `LETTER_ANTLER`); nét chữ "run hơn" gợi thời gian và sức lực cạn dần, không nói thẳng.

## 3. Câu hỏi mở (chốt dần đến VS-F)

- ❓ Duyệt bản nháp lá thư ở mục 2 (giọng văn, độ lộ bí ẩn, có ký tên hay không).
- ✅ Quan hệ giữa Maren và người chủ cũ: đã chốt ở mục 0 (2026-12-06), chưa hé lộ trong demo.
- ❓ Mạch nhiệm vụ ngắn của Vertical Slice (VS-F) gắn với Quản Đốc Rỗng thế nào.

## 4. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.10 | R5: mục 2f Thợ Săn Tro (3 mốc) và nhiệm vụ Đường Tro, đoạn thư `LETTER_ASH_ROAD` (bản nháp) |
| 2026-12-11 | 0.9 | R4: đoạn thư `LETTER_ANTLER` (bản nháp) khi hạ Lão Gạc Tro lần đầu |
| 2026-12-06 | 0.8 | B0: mục 0 cốt truyện ngầm (Ysolde, bà ngoại Maren); rà lời thoại: chủ cũ là nữ, gợi ý tuổi thơ Maren, chữ ký "— Ysolde" |
| 2026-12-04 | 0.7 | Cảnh mở đầu và lá thư `LETTER_INTRO` (bản nháp, S4) |
| 2026-12-04 | 0.6 | Nhiệm vụ túi thư và lá thư `LETTER_MAIL_BAG` (bản nháp, S3) |
| 2026-12-04 | 0.5 | Mốc thân thiết với khách (bản nháp, S2) |
| 2026-12-04 | 0.4 | Lời thoại khách (bản nháp, S1) |
| 2026-12-04 | 0.3 | Đoạn thư `LETTER_FOREMAN` (bản nháp) khi hạ boss lần đầu |
| 2026-11-28 | 0.2 | Bản nháp lá thư người chủ cũ (4 đoạn, mở theo cấp Ngọn Lửa Gốc) |
| 2026-11-28 | 0.1 | Bản khởi tạo: nhân vật chính Maren (bản đầu) |
