# NAMES IN THE ASH — Story Bible

> Phiên bản: 0.15 · Cập nhật: 2026-12-26
> Quy ước nhãn giống GDD: **✅ ĐÃ CHỐT** · **ĐỀ XUẤT** · **❓** câu hỏi mở.
> Bối cảnh chung (Vael, Tro Lặng, Ngọn Lửa Gốc, Kẻ Rỗng) ở `GAME_DESIGN_DOCUMENT.md` mục 4. File này ghi chi tiết nhân vật và cốt truyện, bổ sung dần trong Vertical Slice.

---

## 0. Cốt truyện ngầm (✅ ĐÃ CHỐT 2026-12-06, KHÔNG hé lộ trong demo; kết cục ✅ ĐÃ CHỐT 2026-12-26, mục 6)

- Người chủ cũ là **bà Ysolde**, bà ngoại của Maren.
- Maren lớn lên ở quán khi còn nhỏ, rời đi khi Tro Lặng xuất hiện lần đầu, và nhớ rất ít về thời đó.
- Ysolde đã xuống tầng hầm để dùng Ngọn Lửa Gốc giữ Tro Lặng bị phong ấn. Lửa trong quán là thứ giữ phong ấn đó.

**Luật viết trong demo:**
- Chỉ **gợi ý**, không nói thẳng. Không ai gọi Ysolde là "bà ngoại", Maren không tự nhận ra.
- Tên **Ysolde** chỉ xuất hiện ở **chữ ký cuối một lá thư** (`LETTER_MAIL_BAG`). Các lá thư khác không ký tên.
- Người chủ cũ là nữ: tiếng Anh dùng she/her, tiếng Việt gọi là "bà" (khách) hoặc "chủ cũ". Thư gửi Maren vẫn xưng "tôi", gọi "cô" để giữ bí ẩn.

**Luật viết từ Tầng Hầm trở đi (✅ chốt 2026-12-26):**
- Trong game không bao giờ có chữ "bà ngoại" (tiếng Anh: "grandmother"). Dưới hầm **chính Maren** nói mình là cháu (`ENDING_MEET_5`); Ysolde không nhớ, gọi Maren là "cô".
- Chữ "cháu" từ miệng Ysolde chỉ có **một lần**: `ENDING_LAST_ASK`, ở vĩ thanh, sau vài ngày ăn cùng nhau (tiếng Anh: "my girl"). `test_story_ending` canh cả hai luật này.
- Sau kết, bà không gọi tên ai và không giải thích gì (`YSOLDE_TALK_1..6`).

**Các gợi ý đang có** (bảng đầy đủ từ Mỏ tới Tầng Hầm ở mục 6)**:**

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
| 5 | `LETTER_HEARTH_5` | Tro Lặng không sợ lửa. Nó sợ thứ mà ngọn lửa này đang canh giữ. Hãy tha lỗi cho tôi vì đã để lại chiếc chìa khóa cho cô. | The Silent Ash does not fear fire. It fears what this fire is keeping. Forgive me for leaving you the key. |

| Boss (L4) | `LETTER_FOREMAN` | Quản đốc giữ chìa khóa các đường hầm dưới. Chiếc quan trọng nhất thì chưa bao giờ nằm trong tay ông ta. Hãy tìm dưới chân cầu thang tầng hầm, chỗ đá vẫn còn ấm. | The foreman kept the keys to the lower shafts. The one that matters was never his. Look under the cellar stairs, where the stone stays warm. |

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

## 5. Cải tổ C0: Lửa là Ký Ức (BẢN NHÁP, 2026-12-11)

> Trạng thái: chủ đề và mạch 4 khu là **✅ ĐÃ CHỐT** (chủ dự án 2026-12-11). Câu chữ dưới đây là **bản nháp** của Claude, chờ duyệt. Vị trí từng đồ vật ở `redesign/MINE_LEVEL_DESIGN.md` mục 6. Luật mục 0 vẫn giữ: chỉ gợi ý; **trước tầng hầm không ai gọi Ysolde là bà ngoại**.

### 5.1 Chủ đề: LỬA = KÝ ỨC, TRO = QUÊN

- **Tro Lặng xóa ký ức.** Nơi tro phủ, người ta quên tên nhau trước, rồi quên việc mình làm, rồi quên chính mình. **Kẻ Rỗng** là người đã quên mình là ai nhưng thân xác vẫn lặp lại thói quen cuối cùng (thợ vẫn đào, đốc công vẫn quát, thần rừng vẫn đi tuần).
- **Lửa giữ ký ức.** Ngồi quanh lửa, người ta kể chuyện và gọi tên nhau. Quán trọ còn lửa thì khách còn nhớ mình (nối với `LETTER_HEARTH_3`).
- **Maren** nhớ rất ít về tuổi thơ ở quán. Mỗi **Mảnh Ký Ức** nhặt được trả lại một cảnh; đọc lại ở **Sổ Ký Ức** trong quán.
- **Tàn Lửa** (kỹ năng) là mẩu lửa của người giữ lửa cũ, mỗi mẩu mang 1–2 câu ký ức của người đó (không phải của Maren).
- **Lời Thì Thầm** ở bàn thờ là giọng của Hội Người Giữ Lửa còn sót trong đá: câu ngắn, cổ, không xưng tên.
- Cách kể: **môi trường** trước, chữ sau. Đồ vật đặt đúng chỗ kể chuyện (khăn len trẻ con trong phòng ngủ thợ, bia tên thợ bị cào mất tên, móc đèn giống hệt móc đèn trên cửa quán).

### 5.2 Mạch 4 khu (dàn ý)

| Khu | Đã xảy ra | Maren tìm thấy | Dấu vết Ysolde |
|---|---|---|---|
| **Mỏ Bỏ Hoang** | Vương triều Vael đào tìm **Than Gốc** để nuôi một "Ngọn Lửa Không Tắt". Thợ mỏ ở dưới sâu gần tro nhất, thành **những Kẻ Rỗng đầu tiên**. Quản Đốc vẫn bắt đào, đã quên vì sao. | Sổ Ca thợ mỏ (4 trang, thợ quên dần), Lệnh Vael, 2 khắc đá, 3 Mảnh Ký Ức (tuổi thơ ở quán, đêm phải rời đi) | móc đèn khắc "Y." (3-S); mẩu thư xin cho thợ lên nghỉ (2-9, sau demo) |
| **Rừng Tro** | Người Vael **đốt rừng** để chặn tro lan. Lão Gạc là thần giữ rừng, dập lửa bằng gạc mình và bị lửa ăn vào. | biên bản đốt rừng, Mảnh Ký Ức Rừng (Maren đi theo ai đó dọc Đường Tro, đếm đèn) | **dấu đèn lồng** dọc Đường Tro, Đèn Lồng Vỡ |
| **Tàn Tích** (sau này) | Kinh đô cũ, **Hội Người Giữ Lửa**. Nghi lễ thắp Ngọn Lửa Không Tắt bằng Than Gốc **thất bại**: lửa "nuốt" ký ức người dự lễ, sinh ra Tro Lặng. | sổ của Hội, danh sách người giữ lửa (có một cái tên quen) | huy hiệu học trò của Hội, mặt sau chỉ khắc "Y." (chốt 2026-12-23; danh sách Hội ghi "Y—") |
| **Tầng hầm** (cuối) | Ngọn Lửa Gốc của quán là mẩu cuối của Ngọn Lửa Không Tắt, được nuôi hiền bằng tiếng người gọi tên nhau. Phần còn lại (**Hơi Thở**) lần theo đường Than Gốc về tìm nó. Ysolde ngồi giữa để hai ngọn không nhập lại. | Ysolde. Ở đây, và **chỉ ở đây**, quan hệ bà cháu được nói ra (Maren nói). | nhà cũ của hai người, bản nháp mọi lá thư, bàn ăn dọn cho hai người |

### 5.3 Câu ký ức của Tàn Lửa (bản nháp)

| Tàn Lửa | Khóa | Tiếng Việt | English |
|---|---|---|---|
| Nổ Than | `EMBER_COAL_BURST_MEM` | "Đá nứt thì cứ cho nó nứt. Than biết đường ra." | "If the stone cracks, let it. Coal knows the way out." |
| Bước Tro | `EMBER_ASH_STEP_MEM` | "Ca đêm, tôi đi xuyên qua tro để về nhà. Về tới nơi, tôi quên mất nhà ở đâu." | "Night shift, I walked through the ash to get home. When I arrived, I had forgotten where home was." |
| Mắt Lửa | `EMBER_FIRE_EYE_MEM` | "Có những chữ người ta cố đục đi. Lửa vẫn đọc được." | "Some words were chiselled away. Fire can still read them." |
| Móc Xích | `EMBER_CHAIN_HOOK_MEM` | "Kéo nhau lên. Một người rơi thì cả ca xuống theo." | "Pull each other up. When one falls, the whole shift follows." |
| Đỡ Lửa | `EMBER_FIRE_PARRY_MEM` | "Ta từng đỡ cho chúng nó từng đòn roi. Ta không nhớ vì sao ta thôi." | "I used to take the lash for them. I do not remember why I stopped." |
| Đuốc Gốc | `EMBER_ROOT_TORCH_MEM` | "Chúng tôi đốt cả cánh rừng để giữ lấy một cái tên." | "We burned the whole forest to keep a single name." |
| Cầu Than | `EMBER_COAL_BRIDGE_MEM` | "Đường tro không có đáy. Đặt than xuống, bước lên, đừng nhìn." | "The ash road has no bottom. Lay down coal, step on it, don't look." |
| Vết Than | `EMBER_EMBER_MARK_MEM` | "Đánh dấu chúng bằng than, để mai còn biết ai đã từng là ai." | "Mark them with coal, so tomorrow we still know who they were." |
| Vòng Lửa | `EMBER_FIRE_RING_MEM` | "Ta vẽ vòng lửa quanh khu rừng. Ta đứng trong đó và nhìn nó cháy." | "I drew a ring of fire around the wood. I stood inside and watched it burn." |
| Hơi Ấm Lan | `EMBER_SPREAD_WARMTH_MEM` | "Ngồi gần lại. Lửa nhỏ thôi, nhưng đủ cho tất cả." | "Sit closer. It is a small fire, but there is enough for everyone." |

### 5.4 Đồ cốt truyện trong Mỏ (bản nháp)

| Id | Tiếng Việt | English |
|---|---|---|
| `DOC_SHIFT_LOG_1` (1-8) | *Sổ Ca, trang 1.* Ca Sáng: Harl, Wenna, Tam. Ca Trưa: Ilse, Corr. Ca Tối: … Ca Khuya xong là hết ngày, đừng thắp đèn khuya trước đèn sáng, đốc công ghét thế. | *Shift Log, page 1.* Morning: Harl, Wenna, Tam. Noon: Ilse, Corr. Evening: … Night ends the day. Never light the night lamp before the morning one, the foreman hates it. |
| `DOC_SHIFT_LOG_2` (Đốc Công) | *Trang 2.* Tam gọi tôi là Harl. Tôi là Wenna. Hôm nay tro rơi cả trong hầm kín. Quản đốc bảo đào sâu thêm, dưới đó có Than Gốc, có Than Gốc là hết tro. | *Page 2.* Tam called me Harl. I am Wenna. Ash fell in the sealed shaft today. The overseer says dig deeper, there is Root Coal below, and Root Coal will end the ash. |
| `DOC_SHIFT_LOG_3` (2-9) | *Trang 3.* Không ai được lên. Quản đốc khóa cửa giếng. Corr hỏi chúng tôi đào để làm gì. Quản đốc không trả lời. Tôi nghĩ ông ấy cũng không nhớ. | *Page 3.* No one goes up. The overseer locked the shaft gate. Corr asked what we were digging for. The overseer did not answer. I think he no longer remembers. |
| `DOC_SHIFT_LOG_4` (3-10) | *Trang 4, chữ run.* Tôi không nhớ tên vợ tôi. Tôi viết chữ cái đầu lên tường để mai đọc lại. Chữ cái đó là … | *Page 4, shaky hand.* I cannot remember my wife's name. I wrote the first letter on the wall so I can read it tomorrow. The letter is … |
| `DOC_VAEL_DECREE` (2-S) | *Lệnh của nhà Vael.* Đào cho tới khi gặp Than Gốc. Than Gốc sẽ nuôi Ngọn Lửa Không Tắt, và Vael sẽ không bao giờ quên. Kẻ nào lên trước khi xong việc, xóa tên khỏi sổ. | *By order of House Vael.* Dig until the Root Coal is found. The Root Coal will feed the Undying Flame, and Vael shall never forget. Whoever surfaces before the work is done shall be struck from the rolls. |
| `DOC_VAEL_CARVING_1` (1-S) | *Khắc trên đá:* "Lửa giữ tên của …" (phần sau bị đục mất) | *Carved in stone:* "The flame keeps the names of …" (the rest is chiselled away) |
| `DOC_VAEL_CARVING_2` (3-7) | *Khắc đá:* Ngọn lửa ngồi trong vương miện. Dưới chân là búa và chìa. Kẻ nào mở mắt nhìn thẳng vào lửa thì lửa lấy đi những gì nó thấy. | *Carved:* The flame sits within the crown. At its feet, hammer and key. Whoever looks straight into the fire, the fire takes what they see. |
| `RELIC_YSOLDE_HOOK` (3-S) | *Móc đèn bằng sắt.* Khắc chữ "Y." bên dưới. Hình dáng giống hệt chiếc móc treo đèn trên cửa quán. Ai đó từng ngồi nghỉ ở đây, để lại một ngọn đèn cho người đi sau. | *An iron lamp hook.* Engraved "Y." underneath. It is the same shape as the hook above the inn door. Someone rested here once and left a lamp for whoever came next. |
| `RELIC_YSOLDE_NOTE` (3-R, sau demo; C5.3 dời từ 2-9) | *Mẩu thư cháy dở.* "…cho họ lên nghỉ một đêm thôi. Ở quán tôi còn lửa, còn súp. Họ sẽ nhớ lại tên mình. — Y." | *A half-burnt note.* "…let them up for one night. I still have a fire at the inn, and stew. They will remember their names. — Y." |

**Đồ cốt truyện trong Rừng Tro (C5.3, 2026-12-17, bản nháp; chờ góp ý):**

| Id | Tiếng Việt | English |
|---|---|---|
| `DOC_FOREST_BURNING` (R1-S, Đuốc Gốc) | *Biên bản, theo lệnh nhà Vael.* Tro lan nhanh hơn người giữ rừng kịp đếm. Rừng phía đông sẽ bị đốt từ con đường tới bờ sông, để tro không còn gì mà ăn. Thần giữ rừng đứng giữa lửa và không chịu rời đi. Hãy ghi lại rằng chúng ta đã không chờ nó. | *Record, by order of House Vael.* The ash spreads faster than the wardens can count. The eastern woods are to be burned from the road to the river, so the ash finds nothing left to feed on. The forest guardian stood in the flames and would not leave. Let it be written that we did not wait for it. |
| `RELIC_YSOLDE_LANTERN` (R2-S, hố tro) | *Đèn lồng vỡ khắc chữ Y.* Kính nứt, bấc đã cháy hết từ lâu. Dọc Đường Tro cũng có những ngọn đèn như thế, cứ trăm bước một cây. Ai đó đã thắp chúng cho người sẽ đi qua sau mình. | *Broken lantern marked Y.* Cracked glass, the wick long burned out. The same lanterns stand along the Ash Road, one every hundred steps. Someone lit them for whoever would walk this way next. |
| `DOC_RANGER_OATH` (R3-S, Móc Xích) | *Lời thề người giữ rừng* (khắc trong chòi gác): Ta sẽ đi con đường lúc chạng vạng và thắp lại những gì đã tắt. Ta sẽ không để rừng quên lối mòn của nó. Nếu tro mang ta đi, mong người giữ rừng kế tiếp thấy đèn của ta vẫn còn cháy. | *Forest Warden's Oath* (carved in a hut): I will walk the road at dusk and light what has gone out. I will not let the forest forget its paths. If the ash takes me, may the next warden find my lantern still burning. |

Tên Ysolde không xuất hiện trong tiêu đề di vật (chỉ chữ "Y"), giữ đúng luật "tên chỉ là chữ ký cuối thư".

### 5.5 Mảnh Ký Ức của Maren (bản nháp)

Mỗi mảnh là 3–4 dòng ngắn, hiện chậm từng dòng trên nền đen có ánh lửa (dùng `DialogueBox` với kiểu "ký ức"). Maren kể ở ngôi thứ nhất, câu cuối luôn là câu cô tự hỏi.

| Id | Tiếng Việt | English |
|---|---|---|
| `MEM_MINE_1` (3-11, khăn len) | Bếp quán. Mình ngủ gục trên bàn, tay còn cầm thìa. Ai đó đắp lên vai mình một chiếc khăn len, mùi khói và quế. Tiếng hát rất khẽ. — *Khăn này là của ai nhỉ?* | The inn kitchen. I fell asleep at the table, still holding a spoon. Someone laid a wool scarf over my shoulders, smelling of smoke and cinnamon. Very quiet singing. — *Whose scarf was this?* |
| `MEM_MINE_2` (Bọ Mẹ Than) | Hai bàn tay nhăn nheo đặt tay mình lên que củi. "Thổi nhẹ thôi, lửa cũng biết sợ." Mình thổi mạnh quá, tro bay đầy mặt. Có tiếng cười. — *Mình đã từng nhóm cái bếp này rồi sao?* | Two wrinkled hands placed mine on the kindling. "Blow gently, fire gets frightened too." I blew too hard and ash went everywhere. Someone laughed. — *Have I lit this hearth before?* |
| `MEM_MINE_3` (Quản Đốc) | Đêm tro rơi lần đầu. Không ai nói to. Ai đó quấn khăn cho mình, đặt mình lên xe thư, dặn: "Đừng quay lại cho tới khi nhận được thư." Xe chạy. Cửa quán sáng một ngọn đèn. — *Mình đã nhận được thư đó rồi.* | The first night of ash. No one spoke aloud. Someone wrapped me in a scarf, set me on the mail cart and said: "Don't come back until you get a letter." The cart moved. One lamp burned at the inn door. — *I did get that letter.* |
| `MEM_FOREST_1` (R3-03) | Tro phủ đường như tuyết không bao giờ tan. Một bàn tay nắm tay mình, ấm và chai sạn. Cứ vài bước lại có một ngọn đèn trên cột, mình đếm thành tiếng: một, hai, ba… Mỗi lần như thế bàn tay lại siết nhẹ, như đang cùng đếm với mình. — *Bàn tay đó là của ai?* | Ash on the road like snow that never melts. A hand holds mine, warm and rough. Every few steps there is a lantern on a post, and I count them out loud: one, two, three... At each one the hand squeezes mine, as if it is counting with me. — *Whose hand was it?* |
| `MEM_FOREST_2` (Mẹ Đốm Tro, R3-06) | Đêm trong rừng mà vẫn không tối. Những đốm sáng nhỏ trôi giữa các thân cây, mình cố bắt một con. "Để chúng yên," giọng nói phía trên bật cười. "Chúng chỉ đang tìm đường về nhà, như mình thôi." Mình mở tay ra. Đốm sáng đậu lên ngọn đèn chúng mình mang theo và ở yên đó. — *Mình đã đi con đường này cùng ai?* | Night in the forest, and still not dark. Little lights drift between the trees and I try to catch one. "Leave them be," the voice above me laughs. "They are only looking for the way home, same as us." I open my hands. The light settles on the lantern we carry and stays there. — *Who did I walk this road with?* |
| `MEM_FOREST_3` (rương đá trăng, R3-04) | Một khoảng trống đầy ánh trăng. Một con hươu lớn đứng đó, gạc nó sáng như ngọn đèn chẳng cần ai thắp. Mình nấp sau một vạt áo. Bàn tay buông tay mình, bước tới, nói khẽ với con hươu như với một người quen cũ. Con hươu cúi đầu. Mình không nhớ họ đã nói gì. Mình chỉ nhớ nó đã cho chúng mình đi qua. — *Sao nó lại nhận ra người ấy?* | A clearing full of moonlight. A great stag stands in it, and its antlers shine like a lantern nobody needs to light. I hide behind a coat. The hand lets go of mine, walks up to the stag and speaks to it softly, like to an old friend. The stag bows its head. I don't remember what was said. I remember it let us pass. — *Why did it know her?* |

### 5.6 Sổ Ký Ức (ở quán)

> C4.3 (2026-12-12) đã làm: giá sách `MemoryBook` cạnh Bàn Thờ Lửa, hiện khi nhặt đồ cốt truyện đầu tiên, lấp lánh khi có trang mới; bảng đọc 5 phần (Ký Ức, Tài Liệu, Di Vật, Tàn Lửa, Thư). Mảnh Ký Ức mở sổ ngay lúc nhặt (chưa có hiệu ứng hiện chậm từng dòng, để VS-B). Câu chữ mục 5.3–5.5 đã đưa vào `translations.csv`, vẫn là bản nháp chờ duyệt.

- Một cuốn sổ trên bàn gần lò sưởi, 3 phần: **Ký Ức** (Mảnh Ký Ức của Maren), **Tài Liệu** (sổ ca, lệnh, khắc đá, biên bản), **Di Vật** (đồ của Ysolde, có hình nhỏ). Chỉ hiện mục đã nhặt (luật ẩn hẳn).
- Có thêm các đoạn thư hiện có (`LETTER_*`) để mọi thứ đọc lại ở một chỗ; panel lò sưởi vẫn giữ phần thư như hiện nay.
- Gợi ý mới cho bảng mục 0: `MEM_MINE_1–3` (người đàn bà ở bếp, đêm rời quán), `RELIC_YSOLDE_HOOK` (móc đèn giống cửa quán + chữ "Y."). Không mục nào dùng chữ "bà ngoại".

### 5.7 Tàn Tích 5 tầng: điều người chơi phải hiểu (Lô D3, 2026-12-25, 🧪)

1. Lửa trong thành yếu dần. Hội muốn **một ngọn lửa không bao giờ tắt**, nuôi bằng tên của mọi người.
2. Một người trong Hội, chỉ ký **"Y."**, nói không: một phiếu chống mười hai, rút tên mình rồi bỏ đi.
3. Đêm lễ, lửa ăn hết tên. Khi không còn tên nào, nó thở ra **Tro Lặng**. Chủ Lễ tự nói điều này lúc được thắp lại.
4. Dưới quán có thứ giống vách ấm ở Vael. Vết nứt dưới cầu thang thở ra sau Chủ Lễ; thấy vách ấm rồi thì nhận ra đó là cánh cửa.

Không ai nói Y. là gì của Maren; không ai dùng tên đầy đủ. Người biết nhiều nhất là **Anselm**, và ông cũng chỉ nói "người nói không".

**Người của Vael ở quán:** Edda (thắp đèn cho đoàn rước), Joss (phu canh Phố Tro), Pell (học việc chép tên), Anselm (người giữ lửa già nhất); khách Maeve cùng Dorrin (vợ chồng thợ bánh) và Halden (người rước đuốc). Họ nói chuyện với thợ mỏ và người giữ rừng về việc cũ, không giải thích cốt truyện hộ người chơi.

Kết cục ở Tầng Hầm: ba phương án và câu hỏi cần chốt ở `redesign/CELLAR_DESIGN.md`.

## 6. Sự thật dưới hầm và bảng manh mối "Y." (Lô D4, 2026-12-26)

### 6.1 Thứ tự thật của mọi chuyện

1. **Hội Người Giữ Lửa** ở Vael. Y. là học trò, canh lò phía tây. Lửa trong thành yếu dần; Hội muốn một ngọn lửa không bao giờ tắt, ăn bằng tên người. Mười hai phiếu thuận, một phiếu chống.
2. Trước đêm lễ, Y. rạch nhãn tên mình khỏi ngăn kéo và "mượn" lại tên ở thư viện: **lửa không bao giờ ăn được tên bà**. Đêm lễ bà đứng dậy, lấy một cục than đỏ, quàng khăn xám, đi. Trên đường ra bà gõ cửa sau từng nhà, dặn giữ lửa nhỏ.
3. Bà tới một con đường có bếp lửa cũ và quán trọ, nuôi mẩu lửa ấy bằng tiếng người gọi tên nhau quanh bàn ăn. Ăn thứ đó, nó hiền đi: **Ngọn Lửa Gốc**.
4. Tro lan chậm, mất nhiều năm. Nhà Vael vẫn bắt mỏ đào Than Gốc để nuôi ngọn lửa lớn. Bà khăn xám mua than của thợ, luôn hỏi tên trước; viết thư xin cho họ lên nghỉ; treo móc đèn dọc đường. Bà có trở lại Vael một lần: treo chiếc móc đèn mới, để lại lá thư và **trả lại tấm huy hiệu học trò**.
5. Maren lớn lên ở quán. Đêm tro rơi tới quán lần đầu, Hơi Thở đã tìm ra đường. Ysolde quấn khăn đỏ cho Maren, đặt lên xe thư, rồi cầm đèn xuống hầm, cài then từ bên trong, ngồi giữa hai ngọn lửa.
6. Hơn hai mươi năm sau, lá thư đầu tiên cùng chìa khóa tới tay Maren. Hai lá thư ký hoặc niêm kín (`LETTER_MAIL_BAG`, `LETTER_ASH_ROAD`) được gửi đi từ trước khi bà xuống hầm và thất lạc trên đường; mọi đoạn thư khác được **đốt dưới hầm và hiện nguyên trên bệ lò** mỗi khi lửa quán đủ thức (`DOC_CELLAR_DRAFTS`).
7. Thư viết như viết cho người lạ vì thứ gì tro đọc được thì tro lấy được. Ngồi quá lâu giữa hai ngọn lửa, bà quên mất Maren. **Đó là cái giá** (K3, phương án 3).
8. Maren chia ngọn lửa ra nhiều bếp, đúng bản nháp `DOC_MANY_HEARTHS`. Đói là vì chỉ có một.

### 6.2 Bảng manh mối

Cột "Khớp với" là số ở mục 6.1.

| Khu | Khóa | Người chơi thấy | Khớp với |
|---|---|---|---|
| Quán | `INTRO_6`, `BOND_OLD_MINER_1_1` | Maren biết cái bếp nằm đâu; một đứa nhỏ hay ngồi dưới giá vũ khí | 5 |
| Quán | `LETTER_INTRO`, `LETTER_HEARTH_2..4` | quán "nhận ra cô"; thứ ngủ bên dưới; "tôi đã xuống quá sâu" | 5, 6 |
| Quán | `LETTER_HEARTH_5` | xin lỗi vì để lại chìa khóa | 6 (chìa đi cùng thư đầu, mở cửa hầm: `CELLAR_OPEN`) |
| Quán | `BOND_WEARY_TRAVELER_3_*` | đêm cuối bà đứng rất lâu ở đầu cầu thang hầm | 5 |
| Quán | `BOND_ASH_COURIER_3_*` | thư gửi "người giữ lửa tiếp theo" | 6 |
| Mỏ | `LETTER_MAIL_BAG` | chữ ký "— Ysolde" duy nhất trước hầm; chìa mở thứ dưới ngọn lửa | 6 (niêm kín nên dám ký tên) |
| Mỏ | `WORKER_CORR_TALK` | bà khăn xám mua than, hỏi tên trước khi hỏi giá | 4 |
| Mỏ | `RELIC_YSOLDE_HOOK`, `RELIC_YSOLDE_NOTE` | móc đèn chữ Y; xin cho thợ lên nghỉ một đêm | 4 |
| Mỏ | `MEM_MINE_1..3` | tấm khăn len, "thổi nhẹ thôi", xe thư trong đêm tro đầu | 5 |
| Mỏ | `LETTER_FOREMAN` | chìa quan trọng nhất chưa bao giờ ở tay Quản Đốc; đá ấm dưới cầu thang | 5, 6 |
| Rừng | `RELIC_YSOLDE_LANTERN`, `DOC_LAMPLIGHTER_LOG`, `LETTER_ASH_ROAD` | người thắp đèn đi trước, không ai thấy mặt | 4 |
| Rừng | `MEM_FOREST_1..3`, `DOC_CARVED_NAMES` (chữ M ngang tầm trẻ con) | bàn tay dắt đi, con hươu nhận ra bà | 4, 5 |
| Rừng | mốc 2 của Thợ Săn Tro | bà khăn xám để than hồng ở bìa rừng; "cô bước đi giống bà ấy" | 4 |
| Rừng | `LETTER_ANTLER` | "phải có người ngồi canh bên nó. Tôi vẫn còn ở dưới đó" | 5 |
| Tàn Tích | `RUINS_READ_SCHOOL`, `DOC_HEARTHKEEPER_ROSTER`, `RELIC_RUINS_BADGE`, `MEM_RUINS_1` | học trò Y, không dự lễ; huy hiệu Maren từng cầm | 1, 4 |
| Tàn Tích | `DOC_DEBATE_MINUTES`, `RUINS_READ_DRAWER_Y`, `DOC_LIBRARIAN_CARD`, `WORKER_PELL_TALK` | phiếu chống duy nhất; tự lấy lại tên | 1, 2 |
| Tàn Tích | `DOC_HIDDEN_CELLAR`, `WORKER_ANSELM_TALK`, `TALK_HALDEN_ANSELM_*` | áo khoác nâu gõ cửa sau; tiếng cửa đóng đêm lễ | 2 |
| Tàn Tích | `DOC_RUINS_LETTER_Y`, `DOC_MANY_HEARTHS`, `RELIC_RUINS_LAMPHOOK` | mang mẩu lửa tới đường có quán; "nhiều lửa nhỏ"; móc đèn mới hơn cái ở mỏ | 3, 4, 8 |
| Tàn Tích | `MEM_RUINS_2..4`, `RUINS_READ_WARM_WALL` | người xách đèn xuống hầm, "đừng để lửa tắt"; vách ấm có ổ khóa hình ngọn lửa | 5 |
| Hầm 1 | `CELLAR_READ_MARKS`, `_COATS`, `_RECIPE`, `CELLAR_LAMPS_NOTE` | vạch đo chiều cao tên Maren, "muối cho sau cùng", ghi chú ký Y. | 5 |
| Hầm 1 | `DOC_CELLAR_DRAFTS` | vì sao mọi lá thư xưng "tôi/cô"; thư lên quán bằng cách nào | 6, 7 |
| Hầm 1 | `CELLAR_READ_BOLT` | then cài phía trong: bà tự nhốt mình | 5 |
| Hầm 2 | `CELLAR_READ_STRIPS`, `CELLAR_READ_TABLE` | dải tên bay về phía quán; bàn dọn cho hai người | 3, 5 |
| Hầm 2 | `ENDING_*` | Maren nói mình là cháu; bà không nhớ; "đổi ca"; cuối cùng: "Cháu ăn gì chưa?" | 7, 8 |

### 6.3 Lỗ hổng đã vá khi rà (D4)

| Chỗ | Trước | Sau |
|---|---|---|
| Chìa cửa hầm | thư nói chìa của Maren mở thứ dưới lửa, bảng cửa hầm lại nói "chìa của Quản Đốc" | cửa mở bằng chiếc chìa đi cùng lá thư đầu; `LETTER_FOREMAN` nói thẳng chiếc quan trọng nhất không ở tay Quản Đốc |
| Thư tới bằng cách nào | không nơi nào giải thích vì sao thư hiện ra theo cấp lửa khi bà bị khóa dưới hầm | `DOC_CELLAR_DRAFTS`: đốt dưới hầm, trang giấy nằm nguyên trên bệ lò |
| Tên tiếng Anh của Tro Lặng | "The Hush" ở một thư, "the Silent Ash" ở mọi nơi khác | "the Silent Ash" khắp nơi |
| Tên tiếng Anh của Chủ Lễ | "High Keeper" trong biên bản, "Celebrant" ở mọi nơi khác | "the Celebrant" |

## 3. Câu hỏi mở (chốt dần đến VS-F)

- ❓ Duyệt bản nháp lá thư ở mục 2 (giọng văn, độ lộ bí ẩn, có ký tên hay không).
- ✅ Quan hệ giữa Maren và người chủ cũ: đã chốt ở mục 0 (2026-12-06), chưa hé lộ trong demo.
- ❓ Mạch nhiệm vụ ngắn của Vertical Slice (VS-F) gắn với Quản Đốc Rỗng thế nào.
- ❓ (C0) Duyệt câu chữ mục 5.3–5.5; Mảnh Ký Ức có nên kèm hình minh họa nhỏ (1 khung pixel) không.
- ❓ (C0) Tên tiếng Anh: Undying Flame (Ngọn Lửa Không Tắt), Root Coal (Than Gốc), Hearthkeepers (Hội Người Giữ Lửa), Memory Book (Sổ Ký Ức).

## 4. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-26 | 0.15 | Lô D4: luật viết từ Tầng Hầm trở đi, mục 6 (sự thật dưới hầm, bảng manh mối "Y.", 4 lỗ hổng đã vá) |
| 2026-12-25 | — | Mục 5.7: Tàn Tích 5 tầng, người của Vael ở quán (Lô D3) |
| 2026-12-23 | 0.14 | Mục 5.2: dấu vết Ysolde ở Tàn Tích là huy hiệu chỉ khắc "Y." (chủ dự án chốt) |
| 2026-12-17 | 0.13 | C5.3: 3 Mảnh Ký Ức rừng, biên bản đốt rừng, đèn lồng vỡ khắc chữ Y, lời thề người giữ rừng (bản nháp); mẩu thư ký "Y." dời sang 3-R |
| 2026-12-12 | 0.12 | C4.3: Sổ Ký Ức, chữ mục 5.3–5.5 vào game |
| 2026-12-11 | 0.11 | C0: mục 5 chủ đề Lửa = Ký Ức, mạch 4 khu, câu ký ức Tàn Lửa, đồ cốt truyện Mỏ (EN + VI), Mảnh Ký Ức Mỏ 1–3, Sổ Ký Ức (bản nháp) |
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
