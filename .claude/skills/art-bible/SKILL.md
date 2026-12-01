---
name: art-bible
description: "Đọc rồi bổ sung the-last-hearth/docs/ART_BIBLE.md có sẵn (bản sắc thị giác, palette, hình khối, UI, chuẩn asset, tham khảo). Không tạo file art bible mới. Dùng trước khi làm art VS-B hoặc khi cần chốt một quy tắc thị giác."
argument-hint: "[số mục hoặc chủ đề, ví dụ: palette | shape | ui | 1-9]"
user-invocable: true
---

# Art Bible

Chuyển thể từ skill `art-bible` của Claude Code Game Studios (MIT, xem `.claude/CREDITS.md`).
`CLAUDE.md` thắng mọi chỗ mâu thuẫn với file này.

## Quy tắc cứng

- **File duy nhất:** `the-last-hearth/docs/ART_BIBLE.md`. Đọc nó trước, rồi **bổ sung vào đúng mục có sẵn** (hoặc thêm mục con). Không tạo `design/art/art-bible.md` hay file art bible nào khác, không viết lại toàn bộ file.
- Không xóa hay viết lại nội dung đã có nhãn **✅ ĐÃ CHỐT**. Nội dung mới mang nhãn **ĐỀ XUẤT** hoặc **🧪**; chỉ chủ dự án gắn ✅.
- Ghi một dòng vào bảng "Lịch sử thay đổi" cuối file và tăng số phiên bản ở đầu file.
- Thay đổi lớn (nhiều mục, đổi hướng thị giác) thì trình bày kế hoạch và chờ duyệt trước, theo `CLAUDE.md` mục 10.
- Không quyết định gameplay, cốt truyện hay âm thanh; với âm thanh chỉ nêu không khí thị giác cần khớp.

## Quyết định art đã chốt (phải tôn trọng, không hỏi lại)

Nguồn: `VERTICAL_SLICE_PLAN.md` mục 4 và 9, `ASSET_GUIDELINES.md` mục 5 và 5.1, `DECISION_LOG.md`.
- PixelLab qua MCP là nguồn art chính; chưa dùng Retro Diffusion.
- Mọi asset sinh ra đều **chỉnh tay** cho đúng palette, kích thước và góc nhìn trong ART_BIBLE trước khi vào game.
- Làm **mockup 1 màn hình** (quán + nhân vật + HUD) và được duyệt trước khi làm hàng loạt.
- Ghi prompt nguyên văn, tham số, ngày tạo và các bước chỉnh tay của **từng asset** (xem skill `asset-spec`).
- Asset tạo bằng AI phải được khai báo trên Steam khi phát hành.
- **API key** (PixelLab...) chỉ ở biến môi trường; không commit, không ghi vào file cấu hình có trong git.
- Pixel art 640×360, Nearest, chỉ phóng nguyên lần; font Galmuri11 12 px (chữ chính) và Galmuri9 10 px (HUD).
- Combat: không rung màn hình; đòn quái có lấy đà rõ (`DECISION_LOG`, CP-B).
- Asset tạm có hậu tố `_placeholder`, không bao giờ coi là hoàn thiện.

## Bước 1: Đọc và lập bảng trạng thái

1. Đọc `ART_BIBLE.md` theo heading (grep `^#`, đọc từng khoảng), cùng `GAME_DESIGN_DOCUMENT.md` mục 4 (bối cảnh Vael, Tro Lặng, Ngọn Lửa Gốc), `STORY_BIBLE.md`, `ASSET_GUIDELINES.md`.
2. Đối chiếu với 9 nội dung một art bible cần có. Lập bảng: nội dung → mục hiện tại trong ART_BIBLE → `Đủ / Thiếu một phần / Chưa có`.

| Nội dung cần có | Thường nằm ở mục |
|---|---|
| 1. Câu bản sắc thị giác + 2–3 nguyên tắc | 1 |
| 2. Không khí theo trạng thái game (quán, mỏ, menu, chết...) | 1, 4 |
| 3. Ngôn ngữ hình khối (silhouette, môi trường, UI) | thêm mục con |
| 4. Hệ màu (palette, nghĩa của màu, quy tắc theo khu vực, UI, an toàn mù màu) | 3 |
| 5. Hướng thiết kế nhân vật (Maren, khách, quái, phân biệt từ xa) | thêm mục con |
| 6. Ngôn ngữ môi trường | 7 |
| 7. Hướng thị giác UI/HUD | 6 |
| 8. Chuẩn asset (kích thước, định dạng, tên file) | 2, 5 + `ASSET_GUIDELINES.md` |
| 9. Tham khảo (lấy gì, tránh gì) | 9 |

3. Báo bảng cho chủ dự án và nói sẽ bổ sung những dòng nào. Chỉ làm những dòng trong phạm vi được yêu cầu (tham số của skill).

## Bước 2: Viết phần bổ sung

Mỗi phần bổ sung phải:
- **Thu hẹp lựa chọn.** "Tối và u ám" không loại trừ gì; "ánh cam 1 nguồn mỗi phòng, bóng đọc được ở 1×" thì có.
- **Gắn với tầm nhìn** "Ấm bên trong, lạnh bên ngoài" hoặc một trụ cột trong GDD. Nguyên tắc không phục vụ trụ cột nào là sở thích, bỏ đi.
- **Có phép thử:** "khi X chưa rõ, chọn Y".
- **Khớp với các mục đã có** (màu phục vụ không khí; nhân vật đọc được trên nền môi trường; UI hòa với thế giới hay tách biệt có chủ đích, nói rõ).

Kiểm tra riêng từng nội dung:
- **Màu (4):** 5–7 màu có vai trò; nghĩa từng màu trong thế giới này; **an toàn mù màu**: mỗi cặp màu ngữ nghĩa có thể nhầm (đỏ/xanh lá, đỏ/nâu, xanh/tím, xanh lá/vàng) phải có tín hiệu phụ (hình, icon, nhấp nháy, âm). Cặp đỏ/xanh lá không có tín hiệu phụ là lỗi. Ví dụ đang có: ô máu đỏ vs ô buff Súp vàng cam, chữ đỏ báo thiếu trong panel lò sưởi.
- **Nhân vật (5):** Maren đọc được ở 1× trong khung 16×24; quái/khách/NPC phân biệt bằng silhouette, không chỉ bằng màu; tư thế lấy đà của quái rõ.
- **UI (7):** thông tin quan trọng nổi nhất; chữ tiếng Việt có dấu không bị cắt; dùng được bằng bàn phím (tay cầm để sau VS). Ghi riêng góc nhìn art và góc nhìn dễ dùng; nếu mâu thuẫn thì nêu cả hai và để chủ dự án chọn.
- **Chuẩn asset (8):** chỉ dùng giới hạn đã ghi (640×360, tile 16 px, GL Compatibility, ánh sáng 2D có chọn lọc). Không có ngân sách thì ghi "chưa đặt ngân sách", không tự bịa số. Quy tắc đặt tên theo `ASSET_GUIDELINES.md` mục 1–2, không theo mẫu `char_..._01` của template.
- **Tham khảo (9):** 3–5 nguồn; mỗi nguồn nêu đúng một thứ để lấy (kỹ thuật, cách dùng màu, bố cục) và thứ cần tránh để không thành sao chép. Không sao chép nhân vật, art hay tên của game khác.

## Bước 3: Rà mâu thuẫn và đóng

- Tìm chỗ ART_BIBLE mâu thuẫn với quyết định đã chốt (ví dụ một dòng còn nói "rung camera nhẹ" trong khi combat đã chốt không rung). **Báo lại, không tự sửa** phần đó.
- Ghi quyết định nhỏ vào `DECISION_LOG.md` nếu chủ dự án duyệt.
- Báo cáo: bảng trạng thái trước/sau, các đoạn đã thêm, mâu thuẫn tìm được, câu hỏi còn mở. Rồi dừng.
