# Bộ hồ sơ trang Steam (lô D6, đổi tên và thẻ ở D6.1)

| File | Dùng cho |
|---|---|
| `STORE_TEXT.md` | Mô tả ngắn, dài, tính năng, thẻ, cấu hình (EN + VI) |
| `AI_DISCLOSURE.md` | Bản nháp khai báo AI |
| `CHECKLIST_STEAM.md` | Việc người dùng tự làm, theo thứ tự |
| `ACHIEVEMENTS.md` + `achievements/` | 25 thành tựu: tên API, chữ, icon |
| `TRAILER.md` | Bản dựng cảnh, cách làm lại. File phim nằm ở thư mục báo cáo, không ở trong repo |
| `art/` | Hình cửa hàng, thư viện, icon, demo. Vẽ lại: `python3 tools/pixel_art/paint_steam.py` |
| `art/page_hall_1_3_5.png` | Ảnh ghép quán ở cấp lửa 1, 3, 5, để đặt trong phần giới thiệu nếu muốn. Dừng ở cấp 5 để không lộ phần sau. Không phải hình bắt buộc |
| `screenshots/` | 10 ảnh chụp 1920x1080 từ game, tiếng Anh, chụp lại ở D7.1. Tham số ở `TRAILER.md` |

## Tài liệu Steamworks đã đọc (2026-12-27)

Tất cả đọc được, qua bản lưu gần nhất mà công cụ trả về. Kích thước và thời hạn trong bộ này lấy từ đây, không đoán.
Các đường dẫn đều bắt đầu bằng `partner.steamgames.com/doc/`:

`store/assets`, `store/assets/standard`, `store/assets/libraryassets`, `store/assets/rules`, `store/trailer`,
`store/tags`, `store/page/description`, `store/coming_soon`, `store/review_process`, `store/releasing`,
`store/application/demos`, `features/achievements/ach_guide`, `gettingstarted/contentsurvey`, `gettingstarted/onboarding`.

**Không tìm thấy trong tài liệu:** định dạng file và vùng an toàn của capsule cửa hàng (đang dùng PNG, tên game nằm trong 80% giữa);
danh sách đầy đủ tên thẻ. Hai chỗ này kiểm tra lại khi tải lên.
