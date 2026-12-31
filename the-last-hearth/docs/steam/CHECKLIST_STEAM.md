# Các bước người dùng tự làm trên Steam

Chưa có gì được gửi lên Steam. Thời hạn dưới đây đọc từ tài liệu Steamworks ngày 2026-12-27 và có thể đổi.
Ký hiệu: 🔑 = cần có App ID rồi mới làm được. 🧑 = chỉ người dùng làm được (giấy tờ, tiền, tài khoản).

## A. Trước khi tốn tiền
1. [ ] 🧑 Cho ít nhất 5 người lạ chơi zip demo, đọc 6 câu trả lời và đoạn tóm tắt họ dán lại.
2. [ ] 🧑 Nghe hết nhạc và âm thanh. Không ưng bản nào thì thay trước khi quay lại trailer.
3. [ ] 🧑 Nhờ một người bản ngữ đọc `docs/testers/english_review.csv`.
4. [ ] 🧑 Tra lại tên "Names in the Ash" và "Những Cái Tên Trong Tro" trên ô tìm kiếm của Steam, Google, YouTube và cơ sở dữ liệu nhãn hiệu trước khi trả phí. Tên cũ "The Last Hearth" đã bỏ vì trùng app 5345710. Claude tra trên mạng ngày 2026-12-31 không thấy game nào trùng tên mới; gần nhất là "The Ash Remembers" (app 4973460). Kết quả tìm kiếm không thay được việc tự tra trên Steam.
5. [ ] 🧑 Chọn tên người phát triển và người phát hành. Tên này đi khắp trang và phần cuối game.

## B. Mở tài khoản đối tác (2 tới 7 ngày làm việc)
6. [ ] 🧑 Đăng ký ở partner.steamgames.com, ký thỏa thuận bảo mật và thỏa thuận phân phối.
7. [ ] 🧑 Điền thông tin thuế, ngân hàng, giấy tờ tùy thân. Tên phải trùng khớp ở mọi nơi.
8. [ ] 🧑 Trả phí 100 USD cho mỗi sản phẩm. **Từ lúc trả phí tới lúc được phát hành phải đủ 30 ngày.** Lúc này có App ID.

## C. Trang cửa hàng 🔑
9. [ ] Dán chữ từ `STORE_TEXT.md`: mô tả ngắn, giới thiệu, tính năng, cấu hình, ngôn ngữ.
10. [ ] Điền thẻ bằng Tag Wizard (ít nhất 5, tối đa 20). Danh sách gợi ý ở `STORE_TEXT.md` mục 5.
11. [ ] Tải hình lên từ `art/`:

| Ô trong Steamworks | File |
|---|---|
| Header Capsule 920x430 | `store_header_920x430.png` |
| Small Capsule 462x174 | `store_small_462x174.png` |
| Main Capsule 1232x706 | `store_main_1232x706.png` |
| Vertical Capsule 748x896 | `store_vertical_748x896.png` |
| Page Background 1438x810 (không bắt buộc) | `store_page_background_1438x810.png` |
| Library Capsule 600x900 | `library_capsule_600x900.png` |
| Library Header 920x430 | `library_header_920x430.png` |
| Library Hero 3840x1240 | `library_hero_3840x1240.png` |
| Library Logo rộng 1280, nền trong | `library_logo_1280.png` |
| App Icon 184x184 | `icon_app_184.jpg` |
| Shortcut Icon 256x256 | `icon_shortcut_256.png` |

12. [ ] Tải 10 ảnh ở `screenshots/`. Đánh dấu ít nhất 4 ảnh "suitable for all ages".
13. [ ] Tải `names_in_the_ash_trailer.mp4` (thư mục báo cáo `d7-1\steam\`). Ảnh đại diện trailer: chọn một khung 1920x1080 trong video, không chữ.
14. [ ] Làm Content Survey: phần chung, nội dung người lớn, và phần AI theo `AI_DISCLOSURE.md`.
15. [ ] Đặt giá. **Claude không gợi ý giá.** Xem giá của vài game cùng độ dài.
16. [ ] Gửi duyệt trang cửa hàng. Duyệt mất khoảng 3 tới 5 ngày làm việc; gửi sớm ít nhất 7 ngày làm việc.
17. [ ] Bật "Coming Soon". **Phải hiện ít nhất 2 tuần trước ngày phát hành**; để càng lâu càng gom được wishlist.

## D. Nối game với Steam 🔑 (việc của Claude, cần duyệt vì phải thêm thư viện)
18. [ ] Duyệt thêm GodotSteam (hoặc tương đương). Game đã có sẵn lớp trung gian `scripts/save/achievement_platform.gd`.
19. [ ] Tạo 25 thành tựu theo `ACHIEVEMENTS.md`: tên API, chữ EN/VI, icon màu và icon xám trong `achievements/`.
20. [ ] Steam Cloud cho `slot_1.json` và `achievements.json` nếu muốn.
21. [ ] Điền liên kết wishlist vào khóa `DEMO_END_WISHLIST` (hiện đang ghi "link coming soon").

## E. Bản demo 🔑
22. [ ] Tạo demo từ trang của game chính. Demo có **App ID riêng**, depot riêng.
23. [ ] Hình demo có dải chữ DEMO: `art/demo_*.png`. Cần mô tả, trailer và ít nhất 5 ảnh chụp **từ bản demo** nếu làm trang riêng (ảnh 1 tới 5 trong `screenshots/` nằm trong phần demo).
24. [ ] Gửi duyệt rồi bấm "Release Demo".

## F. Bản dựng và phát hành 🔑
25. [ ] Tải bản `NamesInTheAsh_full.exe` (**không** dùng bản full_debug) lên bằng SteamPipe, đặt lệnh khởi chạy.
26. [ ] Cài từ Steam trên một máy khác, chơi tới hết tầng 1, thử tay cầm, thử tắt mạng.
27. [ ] Gửi duyệt bản dựng (sau khi trang được duyệt). Mọi tính năng và ngôn ngữ ghi trên trang phải chạy được.
28. [ ] 🧑 Bấm "Release App". Steam không tự phát hành thay.
