# NAMES IN THE ASH — Tiến độ Lô Hoàn Thiện (P1–P5)

> File này để làm tiếp nếu phiên bị ngắt hoặc hết lượt dùng. Yêu cầu gốc: chủ dự án, 2026-12-18 20:57 (giờ VN). Quy trình: skill `.claude/skills/checkpoint/SKILL.md`, chế độ lô (commit + test mỗi mốc, merge fast-forward, push, không dừng giữa mốc trừ điều kiện 1–4).

## Quy tắc cứng

- **KHÔNG đổi số liệu cân bằng** (máu, sát thương, giá, thời gian vòng lặp, hồi chiêu) và **KHÔNG đổi nội dung/nhịp demo**: buổi chơi thử sắp tới phải đánh giá đúng bản `6a4b8b6`.
- Không rung màn hình (ART_BIBLE).
- Làm theo thứ tự ưu tiên P1 → P5. Sắp hết lượt thì dừng ở mốc đang xong, ghi tiến độ ở đây.
- Cuối lô (hoặc khi dừng): báo cáo `D:\Thanh\Báo cáo TLH\<ngày>_hoan-thien.md`, đồng bộ máy, hash.

## Trạng thái

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| P1 | Cảm giác đánh: chớp trắng 2 khung, hạt theo hướng đòn, âm trúng theo vũ khí × giáp, quái tan tro + âm, Maren bị trúng (viền đỏ + âm riêng), ≤1 máu (viền đỏ nhẹ + nhịp tim), đồ bay về Maren + "ting" theo loại, chuyển cảnh mờ dần (đã có 0,25 s) | ✅ |
| P2 | Tay cầm: mọi action có nút mặc định, nhắm bằng cần phải, menu bằng focus, nhãn đổi theo thiết bị (Xbox/PS), đổi nút tay cầm trong Cài đặt | ✅ |
| P3 | Cài đặt: cỡ chữ Thường/Lớn, chớp sáng Đầy đủ/Giảm, âm lượng Giao diện riêng (bus UI), tạm dừng khi rời cửa sổ | ✅ |
| P4 | Bản xuất Windows: preset `windows_demo` (tính năng demo, release) và `windows_full_debug`; đã xuất thử được cả hai trong cloud bằng template 4.7.2 | ✅ |
| P5 | Tài liệu thiết kế Tàn Tích `docs/redesign/RUINS_DESIGN.md` (chỉ tài liệu, chờ duyệt) | ✅ |

## Nhật ký

- **P1:** `CombatFx` (`scripts/combat/combat_fx.gd`) tạo hạt một lần (tia khi trúng, tro khi chết), gắn vào cha của quái nên còn sau khi quái bị xóa. `Enemy.HURT_FLASH_TIME` 0,08 → 0,034 s (hình, không phải số cân bằng). `WeaponData.hit_sfx` / `armored_hit_sfx`; `Player.hit_sound_for()` chọn âm theo giáp đang còn. `HurtVignette` (`scenes/ui/hurt_vignette.gd`) trong UILayer. `ItemData.pickup_sfx` (rỗng = `pickup`, vật nhiệm vụ = `pickup_quest`). 15 âm placeholder mới (`tools/gen_placeholder_sfx.py <id...>` chỉ ghi các id đã nêu). Chuyển cảnh: `SceneRouter` đã mờ dần 0,25 s ra + 0,25 s vào; trong một tầng các phòng liền nhau, camera đi theo nên không có chỗ giật.
- **P2:** sửa `project.godot` Input Map (được yêu cầu). `InputGlyphs` + `InputWatcher`; `GameSettings` lưu bàn phím và tay cầm riêng; `SettingsMenu` bắt nút tay cầm khi đổi phím (Start/Options hoặc Esc để hủy), B đóng Cài đặt. **Cần kiểm tra thủ công với tay cầm thật** (headless chỉ giả lập sự kiện; tên tay cầm thật để nhận PS/Xbox).
- **P3:** `GameSettings` thêm `large_text`, `reduced_flashes` (static `flashes_reduced` cho hiệu ứng đọc), `pause_on_focus_loss`, bus `UI` (`default_bus_layout.tres`). Cỡ chữ Lớn chỉ đổi chữ HUD 10 px (Galmuri9) sang 12 px (Galmuri11) vì font pixel chỉ đẹp ở cỡ gốc. Chớp Giảm: quái trúng đòn ánh nhẹ, nhấp nháy báo đòn/choáng thành màu đứng yên, tia lóe báo đòn thành vòng viền cam (vẫn cùng thời điểm, cùng âm), viền đỏ nhẹ hơn, sao chí mạng chỉ là viền, Maren bất tử mờ đứng yên, chữ nổi và lò Quản Đốc không nhấp nháy. **Cần kiểm tra thủ công:** nhìn tia lóe kiểu viền trong trận boss có đủ rõ không.
- **P4:** `export_presets.cfg`; template tải từ GitHub release 4.7.2 (chỉ giải nén 4 file Windows). Chạy thử PCK của bản demo bằng Godot Linux headless: không lỗi, `OS.has_feature("demo")` = true, không có `res://tests`. **Chưa chạy được .exe thật** (cloud không có Windows): cần anh mở thử.
- **P5:** `docs/redesign/RUINS_DESIGN.md` 0.1: 3 tầng (38 phòng + 3 bí mật), 4 câu đố, 5 quái, 3 mini-boss 2 pha, boss Chủ Lễ Rỗng 3 pha vòng lặp, Ấn Hội + Thức Tỉnh để quay lại Mỏ tầng 3/Rừng, 10 đồ cốt truyện, nối tầng hầm, 12 câu hỏi (mục 10). Không có code.
