# Chữ cho trang Steam

Mọi con số dưới đây đếm từ dữ liệu của bản D6. Đổi nội dung game thì sửa lại chữ này trước khi đăng.
Ô nào trong Steamworks thì ghi ở đầu mục. Phần giới thiệu dài không có liên kết ngoài, không nhắc game khác.

## 1. Mô tả ngắn (Short Description, chữ thường, vài trăm ký tự)

**EN** (237 ký tự)

> Keep the last lit inn in a land buried under ash. Cook by day, go down into the dark for coal and mushrooms, and fight what people became when they forgot their names. Crack the ash, raise your lantern, and bring them home to your table.

**VI**

> Giữ quán trọ cuối cùng còn sáng đèn ở vùng đất bị tro vùi. Ban ngày nấu ăn, rồi xuống bóng tối tìm than và nấm, chiến đấu với những người đã quên mất tên mình. Đập nứt lớp tro, giơ đèn lên và đưa họ về ngồi bên bàn ăn.

## 2. Giới thiệu (About This Game)

### EN

An inn with no light in its windows. A letter on the mantel. *Light the Hearth before anything else.*

You are Maren, and the inn is yours now. The road is grey, the travelers are few, and under the cellar the old mine never quite went to sleep. The people down there kept digging until they forgot what they were digging for, and then who they were. They are the Hollow. They are not dead. They are only cold.

**By day, keep the inn.** Cook what you brought back. Serve each guest the dish they asked for, get to know them, forge your tools, and feed the fire. A bigger Hearth opens guest rooms, better pay, hired help and the way further down.

**Then go down.** Explore more than 180 individually designed rooms in the Abandoned Mine, the Ash Forest and the Ruins of Vael. Open shortcuts, solve old locks, and decide when the bag is full enough. Climb back up and you keep it. Fall, and what you carried is gone.

**Fight with your hands and your head.** Two weapons on you at all times, a guard that turns blows if you raise it in time, and three embers on your keys. Gas, steam, powder kegs and rotten props hurt them as well as you.

**Bring them home.** Crack the ash, then raise your lantern. Some of them only thank you and go. Some still have a name, and in the evening they are sitting at your bar.

### VI

Một quán trọ không có ánh đèn trong cửa sổ. Một lá thư trên bệ lò. *Việc đầu tiên: nhóm lửa lên.*

Bạn là Maren, và quán này giờ là của bạn. Con đường phủ tro, khách thưa dần, còn dưới hầm rượu thì khu mỏ cũ chưa bao giờ ngủ hẳn. Những người dưới đó đào mãi tới khi quên mình đào để làm gì, rồi quên luôn mình là ai. Người ta gọi họ là Kẻ Rỗng. Họ chưa chết. Họ chỉ lạnh thôi.

**Ban ngày, trông quán.** Nấu những gì bạn mang về. Dọn cho mỗi khách đúng món họ gọi, làm quen với họ, rèn đồ nghề và giữ lửa. Lửa càng lớn thì càng có phòng trọ, tiền công, người phụ việc và đường xuống sâu hơn.

**Rồi đi xuống.** Hơn 180 căn phòng, mỗi phòng một bố cục riêng, ở Mỏ Bỏ Hoang, Rừng Tro và Tàn Tích Vael. Mở lối tắt, giải những ổ khóa cũ, tự quyết khi nào túi đã đủ đầy. Leo về được thì giữ được. Gục ngã thì mất những gì đang mang.

**Đánh bằng tay và bằng đầu.** Luôn mang hai vũ khí, một thế đỡ bật được đòn nếu giơ đúng lúc, và ba tàn lửa trên phím. Khí ga, hơi nước, thùng thuốc nổ và cột chống mục làm đau cả chúng lẫn bạn.

**Đưa họ về nhà.** Đập nứt lớp tro, rồi giơ đèn lên. Có người chỉ cảm ơn rồi đi. Có người vẫn còn một cái tên, và tối đó họ ngồi ở quầy của bạn.

## 3. Tính năng (danh sách trong phần giới thiệu)

| EN | VI | Đếm từ |
|---|---|---|
| Three areas with 12 floors and more than 180 individually designed rooms | Ba khu, 12 tầng, hơn 180 phòng, mỗi phòng một bố cục riêng | `tools/{mine,forest,ruins}/rooms.py`: 44 + 60 + 78 = 182 |
| 4 weapons, two carried at a time, each with its own finishers and a choice of two final forms | 4 vũ khí, mang hai món một lúc, mỗi món có đòn kết riêng và hai hướng rèn cuối | `data/items`, Lò Rèn |
| 16 fire skills with two branches each, and combinations to discover | 16 kỹ năng lửa, mỗi kỹ năng hai nhánh, và những kết hợp để tự tìm ra | `data/skills` |
| 11 dishes to cook, guests with names, tastes and something to say | 11 món để nấu, khách có tên, có khẩu vị và có chuyện để kể | `data/recipes` |
| 15 boss fights, many of them with someone who can be reached | 15 trận trùm, nhiều kẻ trong đó vẫn còn gọi về được | `tests/bot/boss_bot.gd` |
| Three difficulty levels you can change at any time, clearer attack warnings, reduced flashes and shake, larger text | Ba mức khó đổi được bất cứ lúc nào, báo đòn rõ hơn, giảm chớp và rung, chữ to hơn | Cài đặt |
| Full gamepad support in every menu, rebindable keys | Chơi trọn bằng tay cầm, đổi được phím | `tests/test_pad_panels.gd` |
| English and Vietnamese | Tiếng Anh và tiếng Việt | `localization/` |

**Không được viết trên trang:** "hand-made", "hand-drawn" (hình và phòng làm cùng AI, xem khai báo), nhiều người chơi, thế giới mở, phòng tạo ngẫu nhiên, lồng tiếng, nhiều cái kết, chơi vô tận. Game không có những thứ đó.
**Không để lộ:** khu cuối cùng, người viết lá thư, cái kết.

## 4. Thời lượng

Trang Steam không bắt buộc ghi. **Đừng ghi con số nào cho tới khi có ít nhất 5 người thật chơi hết.**
Số đang có: bot chơi từ đầu tới hết mất 3,3 đến 5,6 giờ giờ game; ước lượng cho người thật là 5 tới 8 giờ. Demo: bot 35 tới 90 phút.
Nếu cần một câu khi trả lời trong diễn đàn: "A complete story, around five hours or more. We will know better after the playtests."

## 5. Thẻ (Tags)

Steam cần ít nhất 5 thẻ, cho tối đa 20, năm thẻ đầu quan trọng nhất và 15 thẻ đầu được dùng cho nhiều bộ lọc.
Tên thẻ dưới đây là gợi ý theo thứ tự. Tài liệu của Steam không liệt kê đủ danh sách thẻ, nên khi điền hãy chọn thẻ có thật trong Tag Wizard; thẻ nào không có thì bỏ.

1. Action Roguelite *(xem ghi chú)* · 2. Management · 3. Dungeon Crawler · 4. Cooking · 5. Dark Fantasy
6. Pixel Graphics · 7. Action RPG · 8. Story Rich · 9. Atmospheric · 10. Top-Down
11. Hack and Slash · 12. Emotional · 13. Exploration · 14. Resource Management · 15. Female Protagonist
16. Fantasy · 17. Mystery · 18. Controller · 19. Singleplayer · 20. Indie

**Ghi chú thẻ số 1:** phòng trong game cố định, không tạo ngẫu nhiên, mỗi chuyến chỉ khác quái, tài nguyên và Lời Thì Thầm. Người mê roguelite có thể thấy bị hứa hẹn quá. Nên để người chơi thử trả lời "bạn gọi đây là loại game gì?" rồi mới quyết; nếu phân vân, thay bằng **Action-Adventure**.

**Genre (tối đa vài mục):** Action, Adventure, Indie, RPG.

## 6. Cấu hình

Đo được: file chạy khoảng 125 MB, xem `docs/PERFORMANCE_D6.md`. Chưa có máy yếu thật nào chạy thử, nên cột tối thiểu là **suy ra từ yêu cầu của Godot 4 (OpenGL 3.3) và số đo trên máy dựng**, phải thử lại trước khi đăng.

| | Tối thiểu / Minimum | Đề xuất / Recommended |
|---|---|---|
| OS | Windows 10 64-bit | Windows 10/11 64-bit |
| Processor | Dual-core 2.4 GHz | Quad-core 3.0 GHz |
| Memory | 4 GB RAM | 8 GB RAM |
| Graphics | OpenGL 3.3, 1 GB (Intel HD 520 class, Soft glow off) | GeForce GTX 750 Ti / Radeon RX 460 or better |
| Storage | 500 MB | 500 MB |
| Sound | any | any |
| Additional | 1280x720 display | Gamepad supported (Xbox, PlayStation) |

## 7. Ô còn lại

- **Developer / Publisher:** người dùng điền. Phải giống nhau ở mọi chỗ và ở phần cuối game (hiện ghi "Thanh").
- **Languages:** English: giao diện + phụ đề. Vietnamese: giao diện + phụ đề. Không ngôn ngữ nào có lồng tiếng.
- **Players:** Single-player. **Features:** Full controller support. Steam Achievements và Steam Cloud **chỉ tick khi đã nối Steam thật**.
- **Mature content:** bạo lực kiểu hoạt hình pixel, không máu me; nhắc tới mất mát và quên lãng. Không tình dục, không chất kích thích ngoài một món rượu mật ong ấm.
- **Legal line:** "© 2026 (tên người phát hành). Made with Godot Engine."
