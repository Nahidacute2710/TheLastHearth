# AUDIO_CREDITS — nguồn và giấy phép của nhạc và âm thanh

Quy tắc: chỉ dùng thứ có giấy phép rõ ràng cho phép bán thương mại. Không rõ thì không dùng.

## Nhạc (`assets/audio/music/`, `assets/audio/music/story/`)

26 file OGG, soạn riêng cho game này bằng code: nốt nhạc nằm trong `tools/audio/compose.py`, bộ phát trong `tools/audio/score.py`. Không trích, không mô phỏng bản nhạc có sẵn nào. Chủ đề "bếp lửa" (La Rê Đô La Sol, nhịp 3/4) được viết mới.

### Bản B (`assets/audio/music/version_b/`, Lô D7)

11 file OGG của 7 bản (Quán ban ngày, Quán buổi tối, Mỏ, ba trùm khu, Hơi Thở pha 1), soạn để chủ dự án nghe và chọn. Soạn riêng cho game này bằng code trong `tools/audio/compose_b.py`, cùng bộ phát và cùng bộ tiếng nhạc cụ ở bảng dưới. Không dùng nguồn nào khác. **Chủ dự án chọn (D7.1):** bản B cho Quản Đốc, Lão Gạc, Chủ Lễ và Hơi Thở pha 1; bản A cho Quán ban ngày, Quán buổi tối và Mỏ. Bản không được chọn chỉ nghe ở phòng thử nghiệm trang 6 (phím B) của bản `full_debug`, hai bản phát hành không chứa.

Đổi lựa chọn của một bản nhạc: trong `music_demo.tres` / `music_story.tres` đổi đường dẫn `calm` (và `fight`) cùng `version`, đổi ngược lại ở `music_version_b.tres` (id thêm đuôi `_a` hoặc `_b`), rồi đổi tên file trong `exclude_filter` của bản `windows_full`. Test `test_music.gd` báo nếu ba chỗ không khớp.

## Âm thanh (`assets/audio/sfx/`, `assets/audio/ambience/`)

- `sfx_*_<số>.wav`: 416 file của 150 tiếng, tổng hợp bằng `tools/audio/sounds.py` và `sounds_more.py` (tiếng ồn, vật rung mô phỏng, vài nốt gõ của FluidR3).
- `amb_*.ogg`: 6 tiếng nền, tổng hợp bằng `tools/audio/ambience.py`.

## Tiếng nhạc cụ

| Nguồn | Tác giả | Giấy phép | Dùng ở đâu |
|---|---|---|---|
| FluidR3 GM (`FluidR3_GM.sf2`, gói Debian/Ubuntu `fluid-soundfont-gm`) | Frank Wen và những người góp mẫu; Toby Smithe đóng gói | **MIT**: được dùng, sửa, bán; phải giữ dòng bản quyền khi phân phối *bản sao của phần mềm* | Mọi nhạc cụ trong nhạc; vài nốt gõ trong âm thanh |

Bộ tiếng không nằm trong repo hay trong bản game, chỉ có âm thanh đã dựng. Dù vậy tên tác giả vẫn được ghi ở đây và trong danh sách người làm game.

> Copyright © 2000-2002, 2008 Frank Wen. Copyright © 2008 Toby Smithe. Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND.

## Công cụ dựng (không nằm trong game)

FluidSynth 2.3 (LGPL-2.1), FFmpeg với libvorbis (LGPL / BSD), NumPy (BSD). Giấy phép của công cụ không ràng buộc file âm thanh nó tạo ra.

## Thay bằng nhạc của người soạn

1. Chép file OGG vào `assets/audio/music/` (hoặc `story/` nếu chỉ nghe sau demo).
2. Mở `data/audio/music/music_demo.tres` hoặc `music_story.tres`, đổi đường dẫn `calm` / `fight` của bản đó. Hai lớp phải dài bằng nhau.
3. Ghi tác giả và giấy phép vào bảng trên.

Không phải sửa dòng code nào.

## Lịch sử thay đổi

| Ngày | Thay đổi |
|---|---|
| 2026-12-26 | Tạo file (lô D5) |
| 2026-12-27 | Lô D6: thay hết 66 tiếng còn tạm bằng `tools/audio/sounds_more.py` |
| 2026-12-31 | Lô D7: thêm 5 tiếng trong quán (cửa mở, kéo ghế, đặt đĩa, lau bàn, nồi sôi), cùng cách tổng hợp |
