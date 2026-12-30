# Tiến độ Lô D1 — Cải tổ 2: chiến đấu + khu Mỏ

> Bắt đầu 2026-12-24 23:10 (giờ VN). Thiết kế: `redesign/COMBAT_V2.md`.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| A | Mọi bảng vừa màn hình và cuộn được; nhãn ô kỹ năng | ✅ 01f1759 |
| B1 | Phím mới, 3 ô tự do, chuyển save và cài đặt cũ | ✅ 9eb0751 |
| B2 | Đánh có bước tới, né hủy mọi đoạn, đòn sau né | ✅ |
| B3 | Đỡ, thanh Thế, phản đòn, đòn không đỡ được | ✅ |
| B4 | Hai vũ khí, đòn nối; hộp cơm | ✅ |
| C1 | Nứt, Thắp Lại, hạ gục, cháy, nửa trái tim | ✅ |
| C2 | Năm thợ có tên, Tường Tên; đổi tên Harl, Wenna và 4 mini-boss | ✅ |
| D1 | Nhánh kỹ năng, 6 kỹ năng mới | ✅ |
| D2 | Cháy và 7 kết hợp | ✅ |
| E1 | Luật quái chung, 4 quái thường | ✅ |
| E2–E4 | Đốc Công Xích, Kẻ Phá Đá Rỗng, Bọ Mẹ Than | ✅ |
| E5 | Quản Đốc Rỗng; bot biết đỡ, phản đòn, thắp lại, dùng kỹ năng | ✅ |
| F1 | Phòng một màn hình, camera khóa phòng, cửa sập, bản đồ nhỏ | ✅ |
| F2 | 44 phòng mới (`redesign/MINE_ROOMS.md`), hố và 6 loại bẫy | ✅ |
| F3 | Tranh nền 44 phòng, 38 điểm nhấn, đèn, tiền cảnh | ✅ |
| G | Tên gọi, Quản Đốc ra Kẻ Rỗng, tổ Bọ Mẹ, nguồn đủ 16 kỹ năng, bảng rà `redesign/STORY_AUDIT_D1.md` | ✅ |
| H | Bot, cân bằng, demo 45–70 phút, phòng thử nghiệm, trọn bộ test | ✅ 97e3d5a … f284736; demo thường 48–54 phút |

# Lô D2 — Sửa lõi theo chơi thử D1 + Rừng Tro 4 tầng

Bắt đầu 2026-12-25 09:00 (giờ VN) từ `d52cda6`. Thiết kế: `redesign/COMBAT_V2.md` mục 8, `redesign/FOREST_ROOMS.md`, `redesign/ECONOMY_V2.md`.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| 0 | Tài liệu thiết kế | ✅ |
| A | Khoảng hở của boss, Bung Tro, quỳ + Thắp Lại một lần, cảnh gục, thời lượng | ✅ b0cd3ad, 9d51357 |
| B | 12 đòn kết, 4 đặc biệt mới, nhánh rèn, danh sách chiêu | ✅ 2906fd2 |
| C | Hình báo đòn: tắt đúng lúc, đúng tâm; Bọ Mẹ Than; các boss Mỏ | ✅ 2906fd2 |
| D | Đo và chỉnh kinh tế (`redesign/ECONOMY_V2.md` mục 5) | ✅ 15af31a |
| E1–E3 | 60 phòng, 4 mini-boss, quái mới, 3 người giữ rừng, Lão Gạc | ✅ 15af31a, bc45345 |
| E4 | Bot chơi trọn rừng, sửa chỗ kẹt và quá khó | ✅ 5b8154c … d4b577a |
| F | Quán vẽ lại, chữ nút, Giá Vũ Khí, lời thoại, 2-02/2-03, TECH-012 | ✅ c6ef53e, 65b0e67 |
| Cuối | Trọn bộ test, bot, báo cáo, exe | ✅ báo cáo `2026-12-25_d2-rung-tro.md` |

Phòng quá khó, đo bằng bot kiểu thường (máu mất mỗi lần qua phòng): 2-02 từ 1,22 xuống 0,65; 2-03 từ khoảng 2 (bản D1) xuống 0,94.

Thời lượng trận với bot kiểu thường (chỉ tính ván thắng): Đốc Công Xích 57–73 s, Kẻ Phá Đá 59–72 s, Bọ Mẹ Than 56–66 s, Sói Đầu Đàn 56–68 s, Kẻ Tắt Đèn 57–78 s, Gốc Rễ Cổ Thụ 56–64 s, Mẹ Đốm Tro 55–69 s, Quản Đốc 139–154 s, Lão Gạc 126–152 s (chưa tính các đoạn chuyển pha, khoảng 25 s nữa).
Bot demo: hết demo ở 27–49 phút (giỏi), 34–48 (thường, 1 ván kẹt vì chết 10 lần liền), 32–80 (kém).

# Lô D2.1 — Sửa trước khi chơi thử

Bắt đầu 2026-12-25 14:39 (giờ VN) từ `6664ddd`. Không thêm nội dung mới.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| 1 | Ánh sáng 60 phòng rừng, test ngưỡng tương phản | ✅ 2a3883f |
| 2 | Cảnh kết của 9 trùm, Lão Gạc cúi đầu trọn vẹn | ✅ 171e402 |
| 3 | BUG-022: Súp Loãng | ✅ abcd359 |
| 4 | Chất của 4 vũ khí | ✅ c673444 |
| 5 | Rừng tự nuôi, BUG-023, BUG-024 | ✅ c673444, 0e670f8, 5b934d9, f027b26, 00d50c1 |
| Cuối | Trọn bộ test, bot, báo cáo, exe | ✅ báo cáo `2026-12-25_d2-1.md` |

# Lô D3 — Tàn Tích Vael 5 tầng

Bắt đầu 2026-12-25 18:38 (giờ VN) từ `34f5438`. Bản vẽ: `docs/redesign/RUINS_ROOMS.md`.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| A1 | Chế độ xem bot chơi, `xem_bot.bat` | ✅ |
| A2 | Rừng: bot thường chết 8 / 35 chuyến = **23 %** (đích dưới 25 %; đo đúng cách trước khi sửa là 14 / 20 = 70 %). Đo lại cuối lô trên 6 ván: 5 / 23 = **22 %** | ✅ 0a3cda6 |
| B | 5 tầng Tàn Tích, 78 phòng | ✅ 6d5bc32 |
| C1–C2 | 8 loại quái, 5 mini-boss | ✅ 6d5bc32 |
| C3 | Chủ Lễ Rỗng và sáu người giữ lửa | ✅ 9b4668a |
| C4 | 4 người cứu được, trang tên trên Tường Tên, ngọn đuốc cuối | ✅ d1542b9 |
| D | 3 món, 2 khách, 21 đoạn trò chuyện trong quán, kinh tế lửa 7–8 | ✅ 816d627 |
| E | Cốt truyện, cửa hầm, `CELLAR_DESIGN.md` (chưa code) | ✅ 97dbc6f, e611e00 |
| Cuối | Trọn bộ test (854), bot, báo cáo, exe | ✅ báo cáo `2026-12-25_d3-tan-tich.md` |

Bot chơi trọn Tàn Tích từ lúc mở khu (`BOT_REPORT_RUINS.md`): giỏi 4/4 hạ Chủ Lễ ở phút 35–38, thường 4/4 ở phút 36–50, kém 0/4 trong 90 phút (cả 4 ván qua Đội Trưởng và Vợ Chồng Thợ Bánh, 3 ván qua Kẻ Chép Tên và Thủ Thư Mù).

# Lô D4 — Sửa độ khó, Tầng Hầm và kết cục

Bắt đầu 2026-12-26 08:57 (giờ VN) từ `621d03c`. Bản vẽ: `docs/redesign/CELLAR_ROOMS.md`.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| A1 | 2-09, BUG-027, nhịp ba mini-boss | ✅ 0a6b0dc |
| A2 | Luật gục 3 lần, quán đông, bếp còn ấm ở Tàn Tích | ✅ 9b41c50 |
| B, C | Tầng Hầm 16 phòng, bản tro, Hồi Âm, Hơi Thở | ✅ a04fcc8, 9800f9e, 4360e3a |
| D | 6 cảnh kết, quán sau kết, bảng manh mối "Y." | ✅ abfdadb, 4360e3a |
| E | Bot trọn game, save ở mọi mốc, demo không lộ | ✅ Bot từ Chơi mới tới quán sau kết: 6/6 ván (197–336 phút), không phím cheat, thoát giữa cảnh kết rồi chơi tiếp được; demo 12/12; Tàn Tích 12/12. Sửa theo bot: than ấm trước mini-boss, BUG-028, BUG-029, Chủ Lễ chỉ xuất hiện sau khi đọc bức tường. Số liệu: `BOT_REPORT_STORY.md`, `BOT_REPORT_DEMO.md`, `BOT_REPORT_RUINS.md` |
| Cuối | Trọn bộ test, bot, báo cáo, ba bản exe | ✅ Trọn bộ test trên bản cuối, bot nhanh, bot phòng thử nghiệm; báo cáo `2026-12-26_d4-tang-ham.md`; ba bản: demo, full_debug, full (không cheat) |

# Lô D5 — Nhạc, âm thanh, đánh bóng

Bắt đầu 2026-12-26 15:25 (giờ VN) từ `cc73ea9`. Khóa nội dung.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| A1–A5 | Sói Đầu Đàn, Mẹ Đốm Tro, nhắc rèn, lửa cấp 8, trùm và vật cản | ✅ 51e2c0d |
| A6–A7 | Hàng bếp chia lửa, Maren ngồi, nền chữ HUD | ✅ 2162eec |
| B, C | 26 bản nhạc, 79 tiếng động, 6 tiếng nền, trộn âm đo được | ✅ 852dac1, cb4cadb |
| D | Độ khó, buổi tối, hai trang phòng thử nghiệm, danh sách người làm game | ✅ 91b9de7 |
| Cuối | 936 test, bot nhanh, demo 12/12, trọn game 8/8 (6 Bình Thường, kém ở Kể Chuyện, giỏi ở Khắc Nghiệt), Tàn Tích 12 ván; ba bản exe, báo cáo | ✅ 3cd5332 |

# Lô D6 — Chuẩn bị ra mắt

Bắt đầu 2026-12-27 11:36 (giờ VN) từ `5ed0fa3`. Nội dung vẫn khóa.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| A | Gợi ý độ khó, Chủ Lễ, Gốc Rễ, 66 tiếng tạm, HUD ở 4 cỡ màn hình | ✅ 532c455 |
| B | Menu sống và logo, thành tựu, tay cầm, báo đòn rõ hơn | ✅ d029515, 9703e58, 1e51e81 |
| C | Bộ hồ sơ Steam | ✅ `docs/steam/` |
| D | Tóm tắt ván, gói chơi thử, tiếng Anh, hiệu năng | ✅ `docs/testers/`, `docs/PERFORMANCE_D6.md` |
| E | 956/956 test; bot nhanh; demo 12/12 và 1 ván chỉ tay cầm; Tàn Tích 12/12 hạ Chủ Lễ; trọn game 6/6; ba bản exe, zip demo | ✅ code game 5ffdf91 |

# Lô nhỏ D6.1 — Đổi tên và dọn trước khi cho người lạ chơi

Bắt đầu 2026-12-30 23:27 (giờ VN) từ `2318aee`. Nội dung vẫn khóa.

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| 1–3 | Tên, logo, icon, chép save cũ, dọn mục debug khỏi bản thường | ✅ fcc059c |
| 5 | Quán hết khựng, bọ con tránh tường | ✅ 0eede87 |
| 6 | 1280×800 đầy màn hình | ✅ a1ab9b5 |
| 4 | Bản demo cắt, công cụ mở gói kiểm tra | ✅ 5bbf243 |
| 7–8 | Trailer dàn cảnh, ảnh chụp lại | ✅ `docs/steam/` |
| 9 | Hồ sơ Steam, tên trong tài liệu | ✅ |
| Cuối | Kiểm tra trên bản cuối (`c0cf428`) | ✅ 973/973 test, demo 6/6, trọn game 3/3, phòng thử nghiệm đạt |

Trọn game (seed 1): giỏi 228, thường 203, kém 199 phút. Hai cảnh báo: trận Quản Đốc của bot giỏi quá 5 phút, BUG-037. Demo trên bản đã cắt: giỏi 36 và 77, thường 41 và 43, kém 58 và 38 phút.
