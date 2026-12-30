---
name: asset-spec
description: "Viết spec từng asset (kích thước, tên file, mô tả, prompt PixelLab) cho một hệ thống, màn hình hoặc nhân vật của NAMES IN THE ASH, bổ sung vào ASSET_GUIDELINES.md và CREDITS.md có sẵn. Dùng sau art bible, trước khi sinh art."
argument-hint: "[system:<tên> | level:<tên> | character:<tên> | screen:<tên>]"
user-invocable: true
---

# Asset Spec

Chuyển thể từ skill `asset-spec` của Claude Code Game Studios (MIT, xem `.claude/CREDITS.md`).
`CLAUDE.md` thắng mọi chỗ mâu thuẫn với file này.

## Quy tắc cứng

- **Không tạo `design/assets/...` hay file spec riêng.** Spec ghi vào mục "Spec từng asset" của `the-last-hearth/docs/ASSET_GUIDELINES.md` (tạo mục này ở cuối, trước "Lịch sử thay đổi", nếu chưa có). Đọc file trước, chỉ thêm hoặc cập nhật dòng; không viết lại các mục khác.
- Nhật ký prompt và nguồn gốc của asset đã sinh ghi vào `the-last-hearth/assets/CREDITS.md` theo `ASSET_GUIDELINES.md` mục 5.1 (công cụ, prompt nguyên văn, tham số chính, ngày tạo, các bước chỉnh tay).
- Skill này **chỉ viết spec và prompt dạng chữ.** Gọi PixelLab (hay bất kỳ dịch vụ sinh ảnh nào) là thao tác ra ngoài: chỉ làm khi chủ dự án yêu cầu rõ cho đúng asset đó.
- Mọi spec phải bám `ART_BIBLE.md`. Spec trái art bible là sai; nếu art bible chưa có quy tắc cần thiết thì ghi "chưa có trong ART_BIBLE" và đề xuất chạy skill `art-bible`, không tự đặt ra.

## Quyết định art đã chốt (không hỏi lại)

- PixelLab qua MCP là nguồn chính; chưa dùng Retro Diffusion. Mọi asset sinh ra được chỉnh tay cho đúng palette, kích thước, góc nhìn.
- **Mockup 1 màn hình** (quán + nhân vật + HUD) được duyệt trước khi sinh hàng loạt. Khi chưa có mockup được duyệt, chỉ spec các asset của mockup.
- Ghi log prompt cho từng asset; khai báo nội dung AI trên Steam khi phát hành.
- **API key** chỉ ở biến môi trường. Không ghi key vào spec, prompt, CREDITS hay bất kỳ file nào trong git.

## Bước 1: Đọc nguồn

- `ART_BIBLE.md`: tầm nhìn, palette (mục 3), thông số kỹ thuật (mục 2), animation (mục 5), UI (mục 6), môi trường (mục 7).
- `ASSET_GUIDELINES.md`: tiền tố tên file (mục 2), nơi lưu (mục 3), định dạng/import (mục 4), trạng thái asset (mục 6), mục "Spec từng asset" nếu đã có (tránh trùng, tái dùng asset chung).
- Nguồn theo mục tiêu:
  - `system:` → `GAMEPLAY_SYSTEMS.md` và scene/script của hệ thống đó; placeholder hiện có trong `assets/`.
  - `level:` → scene trong `scenes/tavern/` hoặc `scenes/dungeon/`, `VERTICAL_SLICE_PLAN.md`.
  - `character:` → `STORY_BIBLE.md`, `GAME_DESIGN_DOCUMENT.md` mục 4, `data/characters/`, `data/enemies/`, `data/customers/`.
  - `screen:` → scene trong `scenes/ui/`, theme `resources/ui/main_theme.tres`.
- Liệt kê placeholder đang dùng (`*_placeholder.*`) mà asset thật sẽ thay: spec phải giữ đúng kích thước khung và gốc tọa độ mà scene đang dựa vào (ví dụ sprite người 32×32 có offset chân).

## Bước 2: Danh sách asset

Nhóm: Sprite nhân vật/quái · Môi trường/tile · Vật phẩm/icon · VFX · UI/HUD · Âm thanh (chỉ mô tả, không prompt sinh).
Trình bày danh sách và nguồn của từng asset cho chủ dự án trước khi viết spec chi tiết, trừ khi họ đã đưa danh sách.

## Bước 3: Spec từng asset

Mỗi asset một khối, đánh số `ASSET-NNN` liên tục trong toàn dự án (đọc số lớn nhất đã có trong ASSET_GUIDELINES).

```
#### ASSET-NNN — [tên]
| Trường | Giá trị |
|---|---|
| Loại | Sprite / Tile / Icon / VFX / UI / Âm thanh |
| Kích thước | ví dụ 16×24 trong canvas 32×32; 4 hướng × 6 frame |
| File | đúng tiền tố, ví dụ `chr_innkeeper_walk.png`; thay `chr_innkeeper_placeholder.png` |
| Thư mục | theo ASSET_GUIDELINES mục 3 |
| Import | Nearest, không mipmap (mục 4) |
| Trạng thái | Cần làm |

Mô tả: 2–3 câu đủ cụ thể để hai người vẽ ra kết quả giống nhau.
Bám ART_BIBLE: mục [x] — [quy tắc áp dụng]; màu: [vai trò màu].
Prompt PixelLab (bản nháp): [phong cách, góc nhìn top-down 3/4, kích thước, palette, ánh sáng, điều cần tránh]
Chỉnh tay sau khi sinh: [palette, viền, căn chân, kiểm tra ở 1×]
```

- Kích thước chỉ dùng các bậc đã có trong ART_BIBLE mục 2; không đặt thêm cỡ mới.
- Chưa có ngân sách hiệu năng thì ghi "chưa đặt ngân sách", không tự bịa.
- Nếu góc nhìn art và giới hạn kỹ thuật mâu thuẫn, nêu cả hai và để chủ dự án chọn.

## Bước 4: Ghi và báo cáo

- Thêm các khối spec vào mục "Spec từng asset" của `ASSET_GUIDELINES.md`, thêm dòng "Lịch sử thay đổi".
- Khi asset được sinh thật (theo yêu cầu riêng), ghi log vào `assets/CREDITS.md` và đổi trạng thái theo `ASSET_GUIDELINES.md` mục 6.
- Báo cáo: số asset đã spec, chỗ thiếu quy tắc trong ART_BIBLE, asset dùng chung, câu hỏi mở. Rồi dừng.
