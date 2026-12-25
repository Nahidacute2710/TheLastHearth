# Rừng Tro — 4 tầng, 60 phòng (Lô D2)

> Phần đầu viết tay (`docs/redesign/FOREST_ROOMS_INTRO.md`); phần bảng và bản đồ sinh từ `tools/forest/rooms.py` bởi `tools/gen_forest_floors.py`, đừng sửa tay.

## Ý chung
- Khuôn D1: một phòng một màn hình 40 × 22 ô, tối đa 4 cửa, camera khóa, bản đồ nhỏ, một ý đồ và một điểm nhấn.
- **Phải ra rừng:** không có tường thẳng. Rìa phòng là hàng cây với tán che lên phía trước, vách đất, bờ đầm. Lối đi là đường mòn. Trong phòng có tán cây che đầu, suối nhựa, gò cao, cầu gỗ, khoảng trống có ánh trăng.
- **Rừng tự nuôi (D2.1):** mỗi tầng có thân cây đổ (gỗ, và 1–2 than còn đỏ bên trong), cụm 2 nấm ở gốc cây, quả mọng; Gốc Rễ Tro rơi gỗ, Người Đốt Rừng rơi than.
- **Cửa là lối cây:** khi đánh, rễ từ hai bên khép lại; dọn xong rễ co về.
- **Sương Tro và đèn:** phòng nhỏ nên sương không che cả màn hình nữa mà chỉ là một lớp mỏng ở rìa (D2.1: không giấu quái; quái có viền sáng mảnh). Mỗi phòng có quái có **một cột đèn**; thắp bằng 1 Than Hồng thì cả phòng ấm và sáng hẳn, Đốm Tro dịu lại, và đèn sáng tới hết chuyến. Không thắp vẫn chơi được.

## Bốn tầng
| Tầng | Cảm giác | Bảng màu | Mini-boss |
|---|---|---|---|
| 1. **Bìa Rừng Cháy** | gốc cháy đen, than còn đỏ, dấu của người đi đốt rừng | đen than, cam tắt | Sói Đầu Đàn Mắt Tro (thú) |
| 2. **Đường Tro** | con đường có cột đèn cách đều, tro rơi như tuyết | xám tro, vàng đèn | **Kẻ Tắt Đèn** (người, mới) |
| 3. **Đầm Nhựa** | suối nhựa đặc màu hổ phách, rễ khổng lồ, cầu gỗ | xanh rêu, hổ phách | Gốc Rễ Cổ Thụ (rễ, ôm một người) |
| 4. **Lõi Rừng** | cây cổ thụ, đốm sáng, khoảng trống trăng | chàm, bạc | Mẹ Đốm Tro (đốm); boss Lão Gạc Tro |

## Ba người giữ rừng (lên Tường Tên)
| Tên | Tầng | Gặp thế nào | Quà |
|---|---|---|---|
| **Runa** | 1 | Rỗng, đi tuần đúng lối mòn, thổi còi gọi sói | 3 Gỗ Tro |
| **Osk** | 2 | Rỗng, vẫn vá con đường | 60 vàng |
| **Linnet** | 3 | bị Gốc Rễ Cổ Thụ quấn; hạ rễ là cứu được | 4 Nhựa Cây |

## Quái
Mỗi loại ít nhất 4 chiêu, đủ luật mục 5 và 8 của `COMBAT_V2.md`.
| Quái | Chiêu | Ghi chú |
|---|---|---|
| Sói Tro | cắn vồ · lướt cào ngang · vòng ra sau · tru gọi đàn | thú, đàn chia lượt |
| Gốc Rễ Rỗng → **Gốc Rễ Tro** | rễ đâm thẳng · rễ mọc dưới chân · quất vòng · phun bào tử | bỏ chữ "Rỗng" vì không phải người |
| Đốm Tro | bắn tia · lao nổ · chớp chỗ · hút đèn | **đèn dỗ được**: gần đèn sáng thì dịu, đi theo Maren tới đèn |
| **Người Đốt Rừng Rỗng** *(mới)* | quạt đuốc · ném bình dầu · châm vũng dầu · xô (tím) | người, thắp lại được. Lính của nhà Vael trong Lệnh Đốt Rừng |

## Kẻ Tắt Đèn (mini-boss mới, tầng 2)
Người từng đi thắp hàng đèn trên Đường Tro. Giờ ông đi tắt chúng. Cây sào dài có chụp đồng.
- Sân có 4 cột đèn. Ông dập từng cái; đèn tắt thì góc đó tối và ông biến vào bóng.
- Chiêu: chọc sào · quét sào vòng · **chụp đèn (tím)** · bước vào bóng rồi hiện ra ở đèn tắt · thổi tro (quạt) · ném chụp đồng rồi kéo về · giả dập đèn.
- Maren thắp lại đèn bằng cách đứng cạnh bấm E (không tốn than trong trận). Đủ 4 đèn sáng: ông che mắt, lộ khoảng hở.
- Kết: ông quỳ, Maren giơ đèn, ông tự thắp cột đèn cuối cùng. "Có đứa nhỏ hay đếm đèn của tôi. Một, hai, ba…" Không giải thích đứa nhỏ là ai.

## Mẹ Đốm Tro
Hai lối giải. **Dẫn về đèn:** đốm con bay theo Maren khi cô giơ đèn hoặc đứng gần; dẫn vào cột đèn sáng thì đốm con ở lại đó và mẹ mất một lớp. Hết đốm con thì mẹ tự tan, nhẹ nhàng. **Đánh thường** vẫn được.

## Lão Gạc Tro
- 3 pha, ít nhất 9 chiêu, 150–240 s. **Húc cây không còn choáng.**
- Đèn trong sân: đèn cháy liên tục 8 s gần ông thì ông **khựng lại**, cúi đầu, lộ khoảng hở. Ông dập đèn thì ông giận hơn trong một lúc.
- **Kết bằng đèn:** hết máu ông không ngã. Lửa trên gạc tàn dần, ông đứng thở. Maren bước tới, giơ đèn. Ông cúi đầu xuống ngang đèn, rất lâu. Rồi quay đi vào rừng, tro trên lông rơi thành đốm sáng. Không ai giải thích ông nhận ra ai.

## Save cũ
Khu có 3 tầng thành 4. Trại lửa, chìa, câu đố, tài liệu, kỹ năng giữ nguyên tên cờ. Khi mở save trước D2: trại tầng 2 cũ mở trại tầng 3 mới, trại tầng 3 cũ mở trại tầng 4 mới, và trại tầng 2 mới mở sẵn cho ai đã hạ Sói Đầu Đàn.
