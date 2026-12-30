---
name: gdscript-review
description: "Review GDScript/scene của NAMES IN THE ASH theo CLAUDE.md mục 5–8 và các lỗi Godot 4.7 thường gặp. Chỉ đọc và báo cáo phát hiện kèm file:dòng; không sửa code."
argument-hint: "[đường-dẫn file hoặc thư mục | (trống) = thay đổi chưa commit]"
user-invocable: true
---

# GDScript Review

Chuyển thể từ skill `code-review` và `references/lens-engine.md` của Claude Code Game Studios (MIT, xem `.claude/CREDITS.md`). Đổi tên để không trùng lệnh có sẵn `/code-review`.
`CLAUDE.md` thắng mọi chỗ mâu thuẫn với file này.

**Chỉ đọc.** Không sửa file, không commit. Sửa là việc riêng, sau khi chủ dự án (hoặc mốc checkpoint đang làm) yêu cầu.

## 1. Phạm vi

- Có tham số: review đúng file/thư mục đó (đường dẫn tính từ gốc repo, code ở `the-last-hearth/`).
- Không tham số: `git diff` + `git diff --cached` + file mới chưa track (`git status --short`) dưới `the-last-hearth/`.
- Đọc cả `.tscn` liên quan (node, script gắn, `unique_name_in_owner`, signal nối trong scene) và test tương ứng `tests/test_<x>.gd`.

## 2. Kiểm tra theo CLAUDE.md

**Mục 5 — GDScript:**
- Static typing ở mọi biến, tham số, giá trị trả về (`:=` khi kiểu rõ).
- Thụt lề bằng **tab**, không trộn space.
- Thứ tự trong file: `class_name` → `extends` → doc comment → signals → enums → constants → `@export` → biến public → `_private` → `@onready` → `_init/_ready/_process` → hàm public → hàm `_private`.
- Tên: `snake_case`, `PascalCase` cho class/node, `CONSTANT_CASE`, signal thì quá khứ, private có `_`.
- Node con qua `@onready var x: T = $X` hoặc `%Unique`; không `get_node("/root/...")`, không đường dẫn dài nhiều cấp.
- Không hard-code số cân bằng: đặt trong `.tres` ở `data/` hoặc `@export`.
- Không `TileMap` (dùng `TileMapLayer`); không `await` trong `_process`/`_physics_process`.
- Dữ liệu sai thì `push_error`/`push_warning`, không im lặng.
- Chữ hiển thị cho người chơi qua `tr()` với khóa có trong `localization/translations.csv` (cả EN và VI).
- Script > ~300 dòng: ghi nhận, đề xuất tách.

**Mục 6 — Kiến trúc:**
- Call down, signal up; hệ ngang hàng qua `EventBus` (chỉ khai báo signal, không logic).
- Autoload chỉ `EventBus`, `GameState`, `SaveManager`, `SceneRouter`. Thêm autoload là phát hiện mức chặn (cần duyệt).
- Hành vi dùng chung là component (`HealthComponent`, `Hitbox/HurtboxComponent`, `Interactable`).
- Save: JSON trong `user://saves/`, có `save_version`, ghi file tạm rồi thay; không load `.tres/.res` từ `user://`. Đổi định dạng save mà không migration là phát hiện mức chặn.
- Logic thuần không phụ thuộc node; scene thực thể chạy được độc lập (F6).
- Collision layer và input action đúng bảng `TECHNICAL_ARCHITECTURE.md` mục 7–8.

**Mục 8 — Test:**
- Mốc mới có test; test đổi trạng thái game phải kiểm tra **cả HUD/UI** (quy tắc BUG-001).
- Lỗi cố ý trong test được khai báo trong `allowed_errors`, không để `ERROR` lọt ra.
- Test không đụng save thật; autoload truy cập qua `tree.root.get_node(...)`.
- Test hồi quy cho bug phải được thấy **fail trước khi sửa**.

## 3. Kiểm tra Godot

- Chuyển động/hẹn giờ trong `_process`/`_physics_process` nhân `delta`; vật lý trong `_physics_process`.
- Không cấp phát mỗi frame (tạo Array/Dictionary/String lớn, `load()` trong vòng lặp; dùng `preload` hoặc cache).
- Signal nối một lần (`_ready`), không nối lại mỗi lần mở panel; kiểm tra `is_connected` nếu cần; ngắt khi node sống lâu hơn nguồn.
- `is_instance_valid()` trước khi dùng node có thể đã `queue_free()`; không giữ tham chiếu node sau khi đổi scene. Mảng giữ node: không `filter`/`map`/vòng `for x: T` có khai kiểu trên phần tử có thể đã free, không gán kết quả `filter` vào `Array[T]` (BUG-002).
- `get_node` / `$` trong `_process` → chuyển sang `@onready`.
- Dịch chuyển tức thời (đổi phòng, hồi sinh) gọi `reset_physics_interpolation()` (physics interpolation đang bật).
- `Tween`/`Timer` không bị tạo chồng khi hành động lặp lại; tween cũ được kill.
- UI: `process_mode` đúng khi game pause; focus bàn phím hợp lý.
- API đã bỏ hoặc đổi tên ở Godot 4.x (ví dụ `TileMap`, `yield`, `instance()`, `connect("sig", obj, "method")`).

## 4. Riêng dự án

- Phím debug chỉ chạy khi `OS.is_debug_build()`; không dùng phím đã gán (xem `CLAUDE.md` mục 12). **Không gán F11 cho việc khác** (đang là bất tử).
- Placeholder có hậu tố `_placeholder`; asset mới có dòng trong `assets/CREDITS.md`.
- Không có API key, token hay đường dẫn máy cá nhân trong code, scene, `project.godot`.
- Không sửa `project.godot` khi chưa giải thích (mục 10).

## 5. Báo cáo (tiếng Việt)

Mỗi phát hiện:

```
[CHẶN | NÊN SỬA | GỢI Ý] path/to/file.gd:LINE — mô tả ngắn
  Bằng chứng: dòng code hoặc hành vi cụ thể
  Kiểm chứng: ĐÃ KIỂM (đã đọc/chạy) | CHƯA KIỂM (suy luận, cần chạy thử)
  Cách sửa đề xuất: ...
```

- **CHẶN:** sai kiến trúc đã chốt, lỗi crash/mất save, test thiếu cho logic mới, chữ cứng không qua `tr()`.
- **NÊN SỬA:** vi phạm quy tắc mục 5, lỗi hiệu năng hoặc rò signal có khả năng xảy ra.
- **GỢI Ý:** dễ đọc hơn, tách script.

Cuối báo cáo: **Kết luận** `ĐẠT` / `ĐẠT KÈM GÓP Ý` / `CẦN SỬA`, và danh sách điểm "cần kiểm tra thủ công trong editor" (cảm giác điều khiển, hiển thị, animation). Không tuyên bố đã chạy test nếu chưa chạy.
