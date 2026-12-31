# CLAUDE.md — NAMES IN THE ASH

Hướng dẫn cho Claude Code. **Đọc toàn bộ file này trước mỗi nhiệm vụ phát triển.**

## 1. Tổng quan

NAMES IN THE ASH (tiếng Việt: **Những Cái Tên Trong Tro**; tới lô D6 tên là "The Last Hearth", đổi ngày 2026-12-30 vì Steam đã có game trùng tên; tên repo và thư mục dự án giữ nguyên) là game indie thương mại cho PC/Steam: Dark Fantasy · Tavern Management · Action Roguelite · Dungeon Crawler. 2D pixel art, top-down, single-player. Người chơi vận hành quán trọ cuối cùng trong vùng đất bị nguyền và xuống dungeon tìm tài nguyên cho quán. Hai nửa game phải phụ thuộc nhau thật sự.

Tài liệu gốc nằm ở `the-last-hearth/docs/`:
- `GAME_DESIGN_DOCUMENT.md`: tầm nhìn, cốt truyện, vòng chơi
- `GAMEPLAY_SYSTEMS.md`: chi tiết từng hệ thống và liên kết
- `TECHNICAL_ARCHITECTURE.md`: kiến trúc, autoload, data, save, layers, input
- `MVP_SPECIFICATION.md`: phạm vi và tiêu chí chấp nhận của MVP
- `ART_BIBLE.md` · `ASSET_GUIDELINES.md`: chuẩn đồ họa và asset
- `DEVELOPMENT_ROADMAP.md`: giai đoạn phát triển
- `BUG_TRACKER.md`: lỗi và nợ kỹ thuật

## 2. Ngôn ngữ giao tiếp

- Trao đổi, giải thích, lập kế hoạch, báo cáo và tài liệu: **tiếng Việt**.
- Tên biến, hàm, class, file, signal, commit message: **tiếng Anh**.
- Comment trong code: tiếng Anh, ngắn gọn; chỉ comment khi giải thích *vì sao*, không giải thích *cái gì*.

## 3. Công nghệ

- **Godot 4.7.2 stable**, renderer **GL Compatibility**, ngôn ngữ **GDScript**
- Editor/CLI: `D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64.exe`
- Bản console (dùng cho headless): `D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe`
- Viewport 640×360, texture filter Nearest, stretch `canvas_items`
- Git + GitHub: `origin` = `github.com/Nahidacute2710/TheLastHearth`, nhánh chính `main`
- Chưa cài addon nào. Không có MCP nào được kết nối với Godot. **Không giả định** có công cụ nào chưa được xác nhận.

## 4. Cấu trúc repo

```
TheLastHearth/                 ← gốc repo Git (file này ở đây)
├── CLAUDE.md
├── .claude/                  ← skill cho Claude Code (checkpoint, balance-check, art-bible, asset-spec, gdscript-review); xem .claude/CREDITS.md
├── .gitignore
└── the-last-hearth/           ← PROJECT GODOT (res://), chứa project.godot
    ├── assets/  characters enemies environments tilesets items ui effects audio/{music,sfx} fonts
    ├── scenes/  main tavern dungeon characters enemies ui interactions
    ├── scripts/ core components data player combat enemies tavern inventory crafting quests dialogue economy save
    ├── data/    characters enemies items recipes quests dialogues   (.tres instances)
    ├── resources/ shaders/ localization/ tests/
    └── docs/    (có .gdignore)
```

- Mọi đường dẫn `res://` tính từ `the-last-hearth/`.
- Script riêng của một scene đặt **cạnh** file `.tscn`. Script tái sử dụng đặt trong `scripts/`.
- Class Resource (định nghĩa) ở `scripts/data/`; instance `.tres` ở `data/`.
- Thư mục rỗng có `.gitkeep`. Có thể xóa `.gitkeep` khi thư mục đã có file thật.

## 5. Quy tắc GDScript

- **Static typing bắt buộc:** `var speed: float = 80.0`, `func take_damage(amount: int) -> void:`. Dùng `:=` khi kiểu đã rõ ràng.
- Theo [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html): tab để thụt lề; `snake_case` cho biến/hàm/file; `PascalCase` cho `class_name` và node; `CONSTANT_CASE` cho hằng số; signal ở thì quá khứ (`died`, `item_added`).
- Thứ tự trong file: `class_name` → `extends` → doc comment → signals → enums → constants → `@export` → biến public → biến `_private` → `@onready` → `_init/_ready/_process` → hàm public → hàm `_private`.
- Thành viên private bắt đầu bằng `_`.
- Dùng `@export` cho mọi thông số cần chỉnh; không hard-code số cân bằng game, đặt chúng trong Resource ở `data/`.
- Tham chiếu node con bằng `@onready var x: Node = $X` hoặc `%UniqueName`. **Không** dùng `get_node("/root/...")` hay đường dẫn dài qua nhiều cấp.
- Một script một trách nhiệm. Script dài hơn khoảng 300 dòng là dấu hiệu cần tách.
- Dùng `TileMapLayer`, không dùng `TileMap` (deprecated).
- Không dùng `await` trong `_process`/`_physics_process`.
- Xử lý lỗi rõ ràng: `push_error()` / `push_warning()` khi dữ liệu sai, không âm thầm bỏ qua.
- **Không viết cứng văn bản hiển thị** cho người chơi trong script: dùng khóa dịch (`tr()`), file `localization/translations.csv`. Xem `TECHNICAL_ARCHITECTURE.md` mục 5.1.

## 6. Quy tắc kiến trúc

Các quy tắc dưới đây đã được chủ dự án chốt (2026-11-27).

- **Call down, signal up.** Cha gọi con; con phát signal. Hệ thống ngang hàng giao tiếp qua `EventBus`.
- **Composition:** hành vi dùng chung là component node (`HealthComponent`, `HitboxComponent`, `HurtboxComponent`, `Interactable`).
- **Autoload chỉ gồm:** `EventBus`, `GameState`, `SaveManager`, `SceneRouter`. Thêm autoload mới phải giải thích lý do và được duyệt.
- `EventBus` chỉ khai báo signal, không có logic.
- Chỉ số và dữ liệu định nghĩa game dùng Resource `.tres` ở `data/`, tham chiếu bằng `id: StringName` cố định; save chỉ lưu `id`.
- Save dùng **JSON** trong `user://saves/`, có `save_version`. **Không** load `.tres`/`.res` từ `user://` (nguy cơ thực thi code). Ghi vào file tạm trước rồi mới thay thế file save chính.
- Logic thuần (inventory, recipe, save serialize) không phụ thuộc vào node, để test được.
- Mỗi scene thực thể phải chạy được độc lập (F6).
- Localization tiếng Anh + tiếng Việt thiết kế ngay từ kiến trúc dữ liệu (Resource lưu khóa dịch, không lưu chuỗi).
- Collision layers và input actions theo bảng trong `TECHNICAL_ARCHITECTURE.md` mục 7 và 8 (đã chốt 2026-11-27).

## 7. Quy tắc asset

- Tên file `snake_case`, chỉ ASCII, có tiền tố theo loại (`chr_`, `enm_`, `tls_`, `itm_`, `ui_`, `vfx_`, `sfx_`, `mus_`). Chi tiết xem `ASSET_GUIDELINES.md`.
- **Không tạo asset giả rồi tuyên bố là hoàn thiện.** Asset tạm phải có hậu tố `_placeholder`, và báo cáo phải nói rõ đó là placeholder.
- Không thêm asset bên thứ ba khi chưa ghi nguồn và giấy phép vào `assets/CREDITS.md`. Chỉ dùng giấy phép cho phép thương mại.
- File nguồn art (`.aseprite`, `.psd`, `.kra`) lưu **ngoài** `res://` (ngoài thư mục `the-last-hearth/`).
- Commit cả file `.import`. Không commit `.godot/`.
- Git LFS: chưa dùng. Điều kiện xem xét lại ở `ASSET_GUIDELINES.md` mục 7.
- Đổi tên/di chuyển asset hoặc scene nên làm trong Godot Editor. Nếu Claude phải di chuyển file bằng terminal thì phải cảnh báo người dùng và kiểm tra lại tham chiếu/UID.

## 8. Quy trình kiểm thử

Chạy từ thư mục `the-last-hearth/`:

```bash
# Import + parse toàn bộ project, phát hiện lỗi script (không mở cửa sổ)
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import

# Chạy project headless vài frame rồi thoát (khi đã có main scene)
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 120
```

```bash
# Chạy toàn bộ test headless (không dùng addon). Mã thoát khác 0 khi có test fail
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_all.gd
```

Thêm `--fixed-fps 60` trước `--path` thì test chạy nhanh hơn nhiều lần với cùng kết quả; riêng `test_vfx` đo giờ thật nên chạy lại không có cờ đó. Đo tài nguyên theo ngày từ log bot: `python3 ../tools/economy_table.py <thư mục log>`.

PowerShell (từ `the-last-hearth/`): `& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_all.gd`

**Bot chơi thử (lô bot, 2026-12-06):** bot ở `tests/bot/` chơi từ menu chính bằng input giả lập (`--fixed-fps 60`: phút trong log là phút chơi thật, chạy nhanh hơn ~50 lần).

```bash
# Nhanh (~1 phút, 3 ván): BẮT BUỘC trước mỗi lần merge vào main. Mã thoát khác 0 = trượt.
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=quick
# Đầy đủ (giỏi/thường/kém × 8 seed + 4 CHAOS, vài phút): ghi docs/BOT_REPORT.md
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=full
# Demo mới (C4, 2026-12-12): giỏi/thường/kém × 4 seed từ Chơi mới tới màn hết demo ở cầu thang 2-13 (tối đa 100 phút) → docs/BOT_REPORT_DEMO.md
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=demo
# Rừng Tro (lô Rừng Tro, 2026-12-11): bắt đầu từ lúc hết demo, giỏi/thường/kém × 6 seed tới khi hạ Lão Gạc Tro → docs/BOT_REPORT_FOREST.md
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=forest
# Tàn Tích (C6, 2026-12-24): từ lúc vừa mở khu 3, giỏi/thường/kém × 4 seed tới khi hạ Chủ Lễ Rỗng → docs/BOT_REPORT_RUINS.md
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=ruins
# Kinh tế hậu demo: chơi tiếp tới lửa cấp 7 + 1 Đêm Lửa Lớn (tới 120 phút) → docs/BOT_REPORT_FOREST_ECON.md
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=forest_econ
# Từng vũ khí với từng nhóm quái (D2): in bảng giây hạ và máu mất
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=bench weapon=rusty_pickaxe seed=1
# Phòng thử nghiệm (C1.6, ~10 giây): 4 vũ khí × 7 loại quái + hình nộm, chạy cùng preset=quick trước merge trong đợt cải tổ
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . -s res://tests/bot/test_room_bot.gd
# Bot boss (C3.4, vài phút mỗi ván): Ctrl+F3 rồi đánh Quản Đốc theo vòng lặp, tối đa 5 lượt; in dòng BOSS_BOT {json}
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- style=normal seed=1
# Bot mini-boss (sau chơi thử C3; C5 thêm rừng, C6 thêm Tàn Tích): target=overseer|demolisher|brood|foreman|alpha|snuffer|elder|mother|antler|captain|scribe|torchbearer|celebrant, mặc định tối đa 3 lượt (antler: tries=5)
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=overseer style=normal seed=1
# Bấm loạn (D7, 2026-12-31): 20 ván, 4 ván mỗi khu, có Alt+Tab, đổi cỡ cửa sổ, đổi ngôn ngữ, rút tay cầm, lưu/nạp giữa chừng (~20 phút)
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=wild
# Bộ nhớ có tăng dần không: python3 ../tools/memory_trend.py <log ván trọn game>
# Trọn game (D4, 2026-12-26): Chơi mới tới quán sau kết, không phím tắt nào; mỗi ván 20–40 phút thật → docs/BOT_REPORT_STORY.md
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=story
# Chỉ Tầng Hầm và cái kết (~1 phút): bot_runner.gd -- trial=cellar seed=1 style=normal. Trận cuối: boss_bot.gd -- target=breath saved=6 (0–12 người đã cứu). Từng phòng: target=rooms
# Nhân viên (Lô Nhân Viên, 2026-12-18): bản đầy đủ từ lửa cấp 7 sau 2 boss, staff=0 (không thuê) hoặc staff=3 (thuê đủ), đo vàng mỗi ngày trong log
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal trial=staff staff=3 minutes=40
# Một ván, xem từng sự kiện (lệnh "Lặp lại" trong BOT_REPORT có sẵn seed)
"D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=1 style=normal verbose=1
```

Log từng ván: `user://bot_runs/<kiểu>_<seed>.jsonl` (Windows: `%APPDATA%/Godot/app_userdata/Names in the Ash/bot_runs/`). Bot dùng save riêng `user://bot_saves/`, không đụng save thật.

- **Sau MỖI mốc:** chạy `--import`, `--quit-after 120` và `run_all.gd`; đọc output tìm `ERROR` / `SCRIPT ERROR` / `Parse Error` / `WARNING` / `FAIL`.
- Mỗi mốc mới phải thêm test cho phần logic kiểm tra được.
- **Quy tắc từ BUG-001 (chủ dự án chốt 2026-11-28):** mọi test làm thay đổi trạng thái game (ngày, vàng, túi, kho, máu, buff, vũ khí, save/load, chơi mới...) phải kiểm tra **cả HUD/UI hiển thị đúng**, không chỉ kiểm tra dữ liệu trong bộ nhớ. Lý do: BUG-001 có dữ liệu và file save đúng nhưng HUD sai, test chỉ kiểm tra dữ liệu nên không bắt được.
- `run_all.gd` đánh trượt test có `ERROR` / `SCRIPT ERROR` (TECH-009). Lỗi engine cố ý gây ra trong test phải khai báo trong `allowed_errors` của test đó.
- Test không được đụng save thật: `test_case.gd` đặt `SaveManager.save_dir` về `user://test_saves/`.
- Test viết ở `tests/test_<đối tượng>.gd`, kế thừa `res://tests/test_case.gd`, mỗi hàm test tên `test_*`. Trong test, truy cập autoload qua `tree.root.get_node("SceneRouter")` (hàm `router()`), không dùng tên autoload trực tiếp.
- Unit test: bộ chạy tự viết `tests/run_all.gd` (không addon). GUT chưa cài; cài phải được duyệt.
- Những gì không kiểm chứng được qua headless (cảm giác điều khiển, hiển thị, animation) phải ghi rõ trong báo cáo là **"cần kiểm tra thủ công trong editor"**.
- **Không bao giờ tuyên bố đã test thành công nếu chưa thực sự chạy.** Báo cáo trung thực cả output lỗi.

## 9. Quy tắc Git

- Chỉ commit/push khi người dùng yêu cầu.
- Commit nhỏ, một mục đích. Message tiếng Anh theo Conventional Commits:
  `feat(combat): add hurtbox component` · `fix(save): handle missing save file` · `docs: update GDD` · `chore: ...` · `refactor: ...` · `test: ...`
- Tính năng lớn làm trên nhánh `feature/<tên>`, merge vào `main` khi đã kiểm thử.
- Tag cuối mỗi giai đoạn theo `DEVELOPMENT_ROADMAP.md`.
- Không force push, không rewrite lịch sử `main`, không commit secret hay file trong `.godot/`.

## 10. KHÔNG được tự ý làm (phải hỏi trước)

- Sửa `project.godot` (renderer, stretch mode, viewport, autoload, input map, layers) mà không giải thích và được duyệt
- Xóa hoặc đổi tên file/thư mục hiện có
- Thay đổi cấu trúc thư mục ở mục 4
- Cài addon/plugin, thêm dependency
- Thêm tính năng ngoài phạm vi giai đoạn hiện tại (xem mục 12)
- Thay đổi quyết định thiết kế đã chốt trong GDD
- Đổi định dạng save hoặc tăng `save_version` mà không có migration
- Sửa `.gitignore`, `.gitattributes`

Trước mọi thay đổi lớn (nhiều file, kiến trúc mới): **trình bày kế hoạch và chờ xác nhận.**

**Quy trình checkpoint:** làm theo `.claude/skills/checkpoint/SKILL.md` (chia mốc, mỗi mốc 1 commit kèm test, kiểm tra headless, DECISION_LOG, 5 điều kiện dừng, mẫu báo cáo cuối). Skill đó là chuẩn; không chép lại ở đây.

## 11. Cập nhật tài liệu

- Code thay đổi kiến trúc → cập nhật `TECHNICAL_ARCHITECTURE.md`.
- Thêm/sửa hệ thống gameplay → cập nhật `GAMEPLAY_SYSTEMS.md` (và GDD nếu ảnh hưởng tầm nhìn).
- Hoàn thành mốc → tick checklist trong `DEVELOPMENT_ROADMAP.md` và thêm mục vào `CHANGELOG.md`.
- Quyết định nhỏ tự chốt → `the-last-hearth/docs/DECISION_LOG.md` (ngày, mốc, quyết định, lý do).
- Phát hiện lỗi chưa sửa ngay → ghi vào `BUG_TRACKER.md`.
- Mỗi tài liệu có bảng "Lịch sử thay đổi" ở cuối: thêm dòng khi sửa nội dung đáng kể.
- Nhãn trạng thái: **✅ ĐÃ CHỐT** · **ĐỀ XUẤT** · **🧪 CẦN THỬ NGHIỆM** · **❓** câu hỏi mở.
- Mục đánh dấu ❓ là chưa chốt; chỉ bỏ dấu ❓ hoặc gắn ✅ khi chủ dự án xác nhận.
- Cập nhật mục 12 của file này khi chuyển giai đoạn.

## 12. Giai đoạn hiện tại

**Giai đoạn 0 — Khởi tạo nền tảng: ✅ HOÀN THÀNH** (2026-11-27), commit `docs: finalize phase 0 project foundation`.

**Giai đoạn 1 — MVP, mốc 1.1 (cấu hình project): ✅ HOÀN THÀNH** (2026-11-27, headless và editor đã kiểm tra). Đã có: 9 input action, 6 collision layer, 4 autoload rỗng, `scenes/main/main.tscn` làm main scene, integer scaling, cảnh báo `untyped_declaration` = Warn. Chưa có gameplay.

**Mốc 1.2 (player di chuyển trong phòng quán graybox): ✅ HOÀN THÀNH** (2026-11-27, không rung hình nên chưa cần `snap_2d_transforms_to_pixel`).

**CP-A (mốc 1.3 + 1.4): ✅ HOÀN THÀNH** (2026-11-27).

**CP-B (mốc 1.5): ✅ HOÀN THÀNH** (B1–B4: component combat, Cuốc Chim, Thợ Mỏ Rỗng, máu player, né, chết → về quán; đã chơi thử 2026-11-28).

**CP-C (mốc 1.6 + 1.7): ✅ HOÀN THÀNH** (C1–C5: túi và kho quán, luật chết, Nấm Hang, panel túi đồ, bếp và Súp Nấm, Lữ Khách, vàng và ngày; đã chơi thử 2026-11-28).

**CP-D (mốc 1.8 + 1.9): ✅ HOÀN THÀNH** (2026-11-28): D1 save JSON, D2 menu chính và menu tạm dừng (đã chơi thử), D3 buff Súp Nấm, lưu khi tắt bằng nút X, test trọn vòng (có test, chờ chơi thử).

**Giai đoạn 1 — MVP: ✅ HOÀN THÀNH** (2026-11-28). Nhìn lại ở `the-last-hearth/docs/PHASE1_RETROSPECTIVE.md`.

**Giai đoạn 2 — Vertical Slice: đang làm.** Phạm vi, thứ tự checkpoint và quyết định đã duyệt 2026-11-28 (`the-last-hearth/docs/VERTICAL_SLICE_PLAN.md` mục 9). **VS-A ✅ HOÀN THÀNH** (2026-11-28, đã chơi thử đạt): Galmuri11/Galmuri9 + theme chung, `user://settings.cfg`, menu cài đặt, bus âm thanh + SFX tạm, physics interpolation. **VS-E1 ✅ LÀM XONG** (2026-11-28, chờ chơi thử): Ngọn Lửa Gốc 5 cấp, Than Hồng, vỉa than, panel lò sưởi, lá thư bản nháp, giá Súp 30, `the-last-hearth/docs/ECONOMY_BALANCING.md`. **Lô chiều sâu L0–L5 (2026-12-04, đang làm, chơi thử 1 lần ở cuối):** tiến độ và yêu cầu ở `the-last-hearth/docs/DEPTH_BATCH_PROGRESS.md`. L0 ✅ (3 vỉa, 5 nấm, cấp 5 = 25 than, đổi vàng lấy than ở lò sưởi). L1 ✅ (mỏ ghép 4–6 phòng mẫu theo seed, quái có tầm nhìn + tìm đường; Ctrl+F2 vào lại mỏ cùng seed; Ctrl+F3 tới cửa phòng boss). L2 ✅ (Dơi Tro, Kẻ Ném Đá Rỗng, Bọ Giáp Than). L3 ✅ (đòn tụ lực, Dao Phay Bếp, Búa Thợ Rèn, giá vũ khí). L4 ✅ (boss Quản Đốc Rỗng ở phòng sâu nhất). L5 ✅ (Rêu Phát Sáng, bảng chọn 5 món ở bếp, buff theo món 1 lần mỗi chuyến, Thợ Mỏ Già từ cấp lửa 2, Người Đưa Thư Đường Tro từ cấp lửa 4). Cuối lô ✅ (cân bằng kinh tế, `ECONOMY_BALANCING.md` mục 6), **chờ chủ dự án chơi thử cả lô**. VS-B (art, cần connector PixelLab) để sau lô này. Phím debug: F1 đổi EN/VI, F2 xuống mỏ, F3 về quán, F4 hồi máu, Ctrl+2 bầy Dơi Tro, Ctrl+3 Kẻ Ném Đá, Ctrl+4 Bọ Giáp Than, Ctrl+0 chết, Ctrl+1 thêm Thợ Mỏ, Ctrl+` bất tử (2026-12-12: bỏ F5–F12 trơn vì trùng phím editor), Shift+F1/F2 +5 nấm túi/kho, Shift+F3 sang ngày, Shift+F4 +50 vàng, Shift+F5 sở hữu mọi vũ khí, Shift+F9 xóa save, Shift+F10 +10 Than Hồng vào kho, Shift+F11 lên cấp lửa tiếp theo, Shift+F6 +5 Cánh Dơi và +5 Rêu vào kho, Shift+F7 mỗi món 1 phần vào kho, Ctrl+F2 vào lại mỏ cùng seed, Ctrl+F3 tới cửa boss, Ctrl+F4 coi như đã hạ boss, Ctrl+F5 xóa buff món, Ctrl+F6 rèn vũ khí đang mang lên 1 cấp. **Lô câu chuyện & hậu kỳ S0–S5 (2026-12-04, đang làm, chơi thử gộp với lô chiều sâu ở cuối):** tiến độ ở `the-last-hearth/docs/STORY_BATCH_PROGRESS.md`. S0 ✅ (Lò Rèn thay nút đổi vàng lấy than; `ECONOMY_BALANCING.md` mục 7). S1 ✅ (hội thoại: `DialogueData` + `DialogueBox`, mở bằng `EventBus.dialogue_requested`, cờ ở `GameState.story_flags`; khách nói chuyện khi bấm E). S2 ✅ (thân thiết: `GameState.affinity`, 3 mốc mỗi khách có quà + hội thoại `bond_*`). S3 ✅ (nhiệm vụ: `QuestData` + `QuestBook`, túi thư ở phòng ngẫu nhiên, sổ nhiệm vụ trong panel túi đồ). Phím mới: Ctrl+F7 nhiệm vụ túi thư. S4 ✅ (cảnh mở đầu khi Chơi mới, `HintBanner` 8 gợi ý lần đầu, công tắc trong Cài đặt). Phím mới: Ctrl+F9 hiện lại gợi ý, Ctrl+F10 phát lại mở đầu. S5 ✅ (giờ chơi `GameState.play_time` ở menu tạm dừng, màn "Hết bản demo" khi hạ Quản Đốc + lửa ≥ 4). Phím mới: Ctrl+F1 đạt mục tiêu demo. **Lô bot B0–B3 (2026-12-06), tiến độ `the-last-hearth/docs/BOT_BATCH_PROGRESS.md`:** B0 ✅ (phục vụ nhanh, gợi ý dưới thanh boss, Cánh Dơi 25%, Thợ Mỏ Già 40, chí mạng có SFX + chớp sáng, túi thư lấp lánh, cốt truyện ngầm STORY_BIBLE mục 0). B1 ✅ (bot chơi thử bằng input giả lập ở `the-last-hearth/tests/bot/`, kiểu giỏi/thường/kém + CHAOS; `Player.get_aim_position()` nhắm theo sự kiện chuột). B2 ✅ (bộ bắt lỗi + số liệu `tests/bot/bot_monitor.gd`, `docs/BOT_REPORT.md`; lệnh ở mục 8). B3 ✅ (sửa BUG-003…008 do bot tìm; chỉnh Quản Đốc Rỗng theo số liệu bot, xem DECISION_LOG). **VS-B chuẩn bị (2026-12-09) ✅:** ART_BIBLE mục 10, spec asset ở `ASSET_GUIDELINES.md` mục 8–9, `docs/PIXELLAB_SETUP.md`, `SpriteAnimator` + `tools/build_sprite_frames.py`; chưa sinh asset, chờ chủ dự án duyệt và cài PixelLab. Nhân vật chính: `the-last-hearth/docs/STORY_BIBLE.md`. API key (PixelLab...) chỉ ở biến môi trường, không bao giờ commit.

**Lô Rừng Tro R0–R5 (2026-12-11, làm xong, chờ chơi thử):** tiến độ ở `the-last-hearth/docs/FOREST_BATCH_PROGRESS.md`. R0 ✅ (bảng bản đồ cạnh cửa quán: Mỏ / Rừng Tro mở khi hạ Quản Đốc / Tàn Tích chưa mở; `AreaData`, `GameState.unlocked_areas`, `SceneRouter.is_expedition()`). R1 ✅ (`RoomDungeon` dùng chung cho mỏ và rừng; `AshForest` 8 phòng từ `tools/gen_forest_rooms.py`; `AshFog` + Đèn Lồng; phím Alt+F1 vào rừng, Alt+F2 cùng seed, Alt+F3 cửa boss rừng, Alt+F5 +3 Than Hồng vào túi, Alt+F12 thắp mọi đèn). R2 ✅ (Sói Tro theo đàn, Gốc Rễ Rỗng, Đốm Tro; Thịt Sói, Nhựa Cây; Alt+F6/F7/F8 gọi từng loại). R3 ✅ (Gỗ Tro từ thân cây đổ, Quả Mọng Đêm, Rìu Tiều Phu nhát thứ 3 mạnh hơn, 2 món rừng; rìu/món chỉ hiện sau khi mở rừng; Alt+F9 +5 nguyên liệu rừng vào kho). R4 ✅ (boss Lão Gạc Tro kế thừa khung Quản Đốc: quét gạc, lao đâm cây bị choáng, gọi Sói Tro, gạc tỏa sáng, pha 2 sương dày; hạ lần đầu có thư `LETTER_ANTLER` + Hầm Thịt Sói Hun Khói; Alt+F10 coi như đã hạ). R5 ✅ (lửa cấp 6–7 cần Gỗ Tro, chỉ mở sau khi mở rừng; phòng trọ `InnBook` + Sổ phòng trọ, khách trả tiền phòng sáng hôm sau và gọi món ăn sáng, cấp 7 phòng sưởi đốt gỗ; khách Thợ Săn Tro; nhiệm vụ Đường Tro; Ctrl+F8 khách vào mọi phòng, Ctrl+F12 bước nhiệm vụ Đường Tro). **Cuối lô ✅ (2026-12-11):** bot chơi Rừng Tro (`preset=forest`, `preset=forest_econ`), Lão Gạc Tro 160 máu / gọi sói 20 s, Đêm Lửa Lớn ở lửa cấp 7 (chỗ tiêu vàng + gỗ), BUG-011 (bảng nấu ăn cuộn được), BUG-012 (đồ rơi không lọt vào cây), `ECONOMY_BALANCING.md` mục 7c. **Chờ chủ dự án chơi thử "15 phút cảm nhận"** (báo cáo `D:\Thanh\Báo cáo TLH\2026-12-11_rung-tro.md`).

**Đợt cải tổ gameplay C0–C5 (2026-12-11):** thiết kế ✅ ĐÃ DUYỆT ở `the-last-hearth/docs/redesign/` (kế hoạch `PLAN.md`), tiến độ `the-last-hearth/docs/REDESIGN_PROGRESS.md`. **C1 Lõi chiến đấu ✅ làm xong, chờ chủ dự án chơi thử phòng thử nghiệm trước C2:** C1.1 4 action mới (`special` chuột phải, `skill_move` Shift, `skill_combat` Q, `skill_spell` F) + save v2; C1.2–C1.3 combo theo bước, chỉ Búa tụ lực, đặc biệt mỗi vũ khí (Bổ Giáp, Ném Dao, Nện Đất, Xoay Rìu); C1.4–C1.5 Hơi Ấm + 10 kỹ năng Tàn Lửa + Bàn Thờ Lửa + 6 loại chướng ngại; C1.6 phòng thử nghiệm. Phím debug mới: **`** (dấu huyền) phòng thử nghiệm (bấm lần nữa dựng lại phòng; không dùng F5–F12 trơn cho phím debug vì game chạy từ editor chuyển F8/F9/F10 về editor); bộ nhớ bấm chuột phải 0,2 s; trong phòng: 1–7 gọi từng loại quái, 8 hình nộm, 0 xóa quái, R vũ khí kế tiếp, T mở mọi kỹ năng + Hơi Ấm 100. **Sau chơi thử C1 (2026-12-12):** Hơi Ấm Lan = vòng sưởi, Đuốc Gốc ném được, Bổ Giáp nhanh hơn. **C2 Mỏ cố định ✅ (2026-12-12):** 3 tầng vẽ tay (`data/floors/`, `scenes/dungeon/mine/floor_N/`, sinh bằng `tools/gen_mine_floors.py`), cổng/chìa/rương/câu đố/thang máy, cờ thế giới `GameState.world` (save `world_flags`), mọc lại theo ngày + biến thể; Quản Đốc ở 3-12. Ctrl+F2 giờ = sang tầng mỏ kế tiếp (1→2→3→1), Ctrl+F3 = tầng 3 trước cổng boss (mở sẵn). **C3 (đang làm):** C3.1–C3.2 khung boss vòng lặp (`BossEnemy`, `BossLoop`, tia lóe đòn thật 0,35 s) + Quản Đốc 3 pha 260 máu; C3.3 3 mini-boss thật (`scenes/enemies/minibosses/`); C3.4 bot boss. **C3 làm xong, chờ chủ dự án chơi thử.** **C4 ✅ (2026-12-12/13, chờ chủ dự án chơi thử demo mới):** C4.0 hết demo ở cầu thang 2-13 khi có Chìa Sắt (tiếng gầm "ĐÀO TIẾP!" → màn hết demo; bản xuất có tính năng `demo` chặn tầng 3); Ctrl+F1 = đạt mục tiêu demo. C4.1 mở khóa dần (`Unlocks`, cuộn công thức/bản vẽ, rèn vũ khí ở Lò Rèn từ lửa 2). C4.2 Lời Thì Thầm (`RunModifiers`, bàn thờ 1-9/2-6/3-7). C4.3 Sổ Ký Ức (giá sách trong quán). C4.4 nhịp demo đo bằng `preset=demo` (thường ~65 phút).

**C5 Rừng Tro theo chuẩn mới ✅ (2026-12-17, chờ chủ dự án chơi thử):** C5.1 3 tầng rừng vẽ tay (`FixedDungeon` chung với Mỏ, `tools/gen_forest_floors.py`), câu đố đèn lồng / dòng nhựa / ánh trăng, lửa trại thay thang máy. C5.2 3 mini-boss rừng (`scenes/enemies/minibosses/`: Sói Đầu Đàn, Gốc Rễ Cổ Thụ, Mẹ Đốm Tro; pha 2 ở 50 %, đòn giả) + Lão Gạc Tro 3 pha vòng lặp 290 máu (`scenes/enemies/antler/`). C5.3 đồ cốt truyện rừng (Sổ Ký Ức 17 trang); hốc 3-P / 3-R ở Mỏ tầng 3 (demo tầng 1–2 không đổi). Tiến độ `the-last-hearth/docs/REDESIGN_PROGRESS.md`.

**Lô Nhân Viên N1–N3 ✅ (2026-12-18, chờ chủ dự án chơi thử):** Bảng Tuyển Người cạnh cửa quán, chỉ bản đầy đủ (mở khi có Chìa Sắt, lấp lánh); Phụ Bếp Brenna (bếp ×2, nấu sẵn mỗi sáng), Chạy Bàn Pip (tự bưng món, boa 5), Khuân Vác Lão Odo (than + nấm, gỗ khi rừng mở); lương 15/20/25 trả mỗi sáng, thiếu vàng thì người cuối bảng nghỉ. `StaffRoster`/`StaffWork`, save khóa `staff`. Phím Alt+F11 = Chìa Sắt + thuê đủ 3 miễn phí. Số liệu bot `ECONOMY_BALANCING.md` 7e, tiến độ `the-last-hearth/docs/STAFF_BATCH_PROGRESS.md`. Cầu Đá và art vẫn hoãn.

**Lô Hoàn Thiện P1–P5 ✅ (2026-12-18, không đổi số cân bằng/nhịp demo, chờ chủ dự án chơi thử):** P1 cảm giác đánh (chớp trắng 2 khung, hạt văng theo hướng đòn `CombatFx`, âm trúng theo vũ khí + có giáp, chết thành tro, viền đỏ `HurtVignette` + nhịp tim khi ≤1 máu, đồ bay về Maren + "ting" theo loại). P2 tay cầm Xbox/PS cho mọi action (`InputGlyphs`, `InputWatcher`, nhắm bằng cần phải, nhãn nút đổi theo thiết bị, đổi nút tay cầm trong Cài đặt; `ui_accept`/`ui_cancel` có nút tay cầm). P3 Cài đặt: cỡ chữ HUD 2 mức, Chớp Giảm (tia lóe thành viền), bus `UI` riêng, tạm dừng khi rời cửa sổ. P4 `export_presets.cfg`: `windows_demo` (tính năng `demo`, release) + `windows_full_debug`; không commit .exe. P5 `docs/redesign/RUINS_DESIGN.md` (bản nháp Tàn Tích, chỉ tài liệu, chờ duyệt 12 câu hỏi). Tiến độ `the-last-hearth/docs/POLISH_PROGRESS.md`.

**Lô Art Thử Nghiệm ✅ (2026-12-23, chờ chủ dự án duyệt chất lượng):** pixel art tự vẽ bằng code, nguồn là lưới `source_art/pixel/**/*.pxl` (mỗi ký tự = 1 màu trong bảng 32 màu), build bằng `python3 tools/pixel_art/build_art.py`. Lát cắt: tileset Mỏ tầng 1, đồ vật mỏ, Maren, Thợ Mỏ Rỗng, icon, tim/Hơi Ấm, lửa/tia lóe/tro. `ArtStyle` + `ArtSwapper` phủ art lên placeholder, công tắc Cài đặt "Đồ họa: Mới / Tạm", phím Ctrl+F11. Quyết định Tàn Tích đã ghi (chưa code). Xem ASSET_GUIDELINES 9b.

**Lô Hiệu Ứng "WOW" V0–V8 ✅ (2026-12-23, chỉ hình/âm/cảm giác, không đổi số liệu/hitbox/thời gian đòn, chờ chủ dự án chơi thử):** rung màn hình **tùy chọn** (Cài đặt Tắt/Nhẹ/Mạnh, mặc định Nhẹ, chỉ đòn rất nặng; thay quyết định "không rung" cũ), glow HDR 2D (`hdr_2d=true` trong project.godot, chủ dự án yêu cầu), vệt chém theo vũ khí, chùm tia va chạm, mảnh giáp, chữ số chí mạng, đốm sáng ký ức khi quái chết, chậm hình boss chết/chuyển pha, vùng cảnh báo lan, vết sau đòn, 10 kỹ năng nhiều lớp, tro trôi/nước nhỏ giọt/quầng sáng, lớp âm nặng. Tất cả qua `Vfx` (`scripts/combat/vfx.gd`) và `scenes/effects/`, chỉ khi Đồ họa: Mới. Quy tắc: cảnh báo đòn (z 5) và tia lóe (z 6) luôn trên hiệu ứng (z 4); giới hạn 40 hạt / 10 đèn / 24 vết. Xem TECHNICAL_ARCHITECTURE mục 10, ART_BIBLE 10.10. Chụp hiệu ứng: `xvfb-run -a $G --fixed-fps 60 --path . -s res://tests/art/capture_vfx.gd -- out=DIR scene=all`.

**Phong cách v2, bước S1 (khung phong cách) ✅ (2026-12-24, chờ Claude chat duyệt trước S2):** khung 48×48 cho Maren, Thợ Mỏ Rỗng, Dơi Tro, Bọ Giáp Than (`tools/pixel_art/draw_*_v2.py` → `source_art/pixel/**/*_v2.pxl`), bảng màu 36 màu (+4 màu lạnh), `ArtStyle.version` (Cài đặt "Mới" = v2; Ctrl+F11 xoay Tạm → v1 → v2), `ArtSwapper.foot_shift()` giữ chân trên hitbox, `BodyFlakes` (tro bong / than hồng), `SceneLight` (Mỏ tối lạnh, quán ấm, đèn hông Maren, Cài đặt Độ tối), cảnh báo/lửa unshaded, `Vfx.dose()` tăng liều hiệu ứng. Xem ART_BIBLE 10.11. Chụp: `capture_art.gd` (3 cột Tạm/v1/v2), `capture_vfx.gd -- scene=maren|miner|coal_blast|combo styles=v1,v2`.

**Phong cách v2, S2 ✅ (2026-12-24, S1 đã duyệt; S2 chờ duyệt):** sửa 4 điểm sau duyệt S1 + TECH-011; v2 cho Lữ Khách, Thợ Mỏ Già, Người Đưa Thư, Kẻ Ném Đá, Đốm Tro, Đốc Công Xích và Kẻ Phá Đá (64 px, `ArtStyle.SCENE_FRAMES_V2` theo scene, không nhuộm đỏ elite ở v2); A3 quán (`tls_tavern` + 9 đồ vật), A4 Mỏ tầng 2 (`tls_mine_f2`, `TILESETS_BY_SCENE_V2`), A7 icon, A8 lửa lò sưởi/đá ném/thang/thùng nổ. Chụp: `capture_art.gd -- out=DIR set=s2`. Tiến độ `the-last-hearth/docs/ART_PROGRESS.md`.

**Phong cách v2, S3 ✅ (2026-12-24, ✅ ĐÃ DUYỆT, art demo coi như xong):** sửa nhuộm đỏ mini-boss khi báo đòn ở v2 (`WINDUP_COLOR_ART`); quán bày biện `TavernDecor` (không va chạm, test không cản đường); vẽ lại Đốc Công Xích / Kẻ Phá Đá Rỗng (`draw_minibosses_v2.py`); Đốm Tro mặt đau khổ; Mỏ tầng 2 `MineFloorDressing` (ray, vũng nước, hơi lạnh, than lấp lánh). Chụp: `capture_art.gd -- out=DIR set=s3`.

**Lô C6 Tàn Tích C6.1–C6.6 ✅ (2026-12-24, ✅ ĐÃ DUYỆT):** khu 3 chỉ bản đầy đủ, mở sau Lão Gạc + lửa 7; 3 tầng (`scenes/dungeon/ruins/`, `tools/gen_ruins_floors.py`), 4 câu đố ghi nhớ, 5 quái, 3 mini-boss 90/110/130, boss Chủ Lễ Rỗng 340 máu 3 pha (`scenes/enemies/celebrant/`), Ấn Hội / Thức Tỉnh kỹ năng / Tôi lửa / lửa cấp 8 / vết nứt hầm (Tầng Hầm chưa mở). Phím debug: Alt+1 vào khu, Alt+2 tầng kế, Alt+3 cửa boss, Alt+4…8 gọi quái, Alt+9 thắp đèn + chìa, Alt+0 coi như đã hạ boss + mọi phần thưởng. Xem `docs/redesign/RUINS_DESIGN.md`, GAMEPLAY_SYSTEMS 5.20, TECHNICAL_ARCHITECTURE 6.20. Nguyên liệu/món/khách Tàn Tích và Tầng Hầm để lô sau.

**Lô A9 ✅ (2026-12-24, ĐÃ DUYỆT có điều kiện; không đổi số liệu/hitbox/gameplay/demo):** sửa hiển thị toàn game (`ThoughtBand` lời Maren ở đáy màn hình, `WorldText.over`, `FightCamera` thấy trọn boss), pha 3 Chủ Lễ bớt cháy, TECH-013; art v2 cho Mỏ tầng 3, Rừng Tro, Thợ Săn Tro, nhân viên và đồ vật còn tạm. Boss đổi thân theo pha (`art_phase()`). Chụp: `tests/art/capture_a9.gd -- out=DIR only=<cảnh>`. Danh sách còn lại ở `the-last-hearth/docs/ART_PROGRESS.md`.

**Lô A10 ✅ (2026-12-24, ĐÃ DUYỆT; chỉ hình):** Rừng Tro có cây thật (`ForestTrees`, `tools/pixel_art/draw_forest_trees.py`) và sương theo tầng; `PlayerGlow` cho thấy Maren xuyên qua vật che ở mọi level (đồ tự vẽ dùng `ArtStyle.draw()`/`record()` để được tính); icon đòn đặc biệt `ui_special_<id>`; Quản Đốc / Lão Gạc đứng yên 8 khung. Chụp: `tests/art/capture_a10.gd -- out=DIR only=<cảnh>`.

**Lô D1 — Cải tổ 2: chiến đấu + khu Mỏ làm chuẩn mẫu ✅ (2026-12-25, chờ chủ dự án chơi thử):** thiết kế `docs/redesign/COMBAT_V2.md`, từng phòng `docs/redesign/MINE_ROOMS.md`, rà cốt truyện cho D2 `docs/redesign/STORY_AUDIT_D1.md`, tiến độ `docs/COMBAT_V2_PROGRESS.md`. Đỡ/phản đòn (Shift), 2 vũ khí (con lăn), hộp cơm (1), 3 ô kỹ năng Q/F/R, Nứt + Thắp Lại (E), 5 thợ có tên + Tường Tên, 16 kỹ năng × 2 nhánh, 7 kết hợp, quái chọn chiêu theo tình huống, 44 phòng Mỏ một màn hình có tranh nền. **Mục này thắng mọi mô tả cũ ở trên khi khác nhau** (phím, máu boss, "húc tường choáng", demo). Quy tắc: phòng Mỏ chỉ sửa ở `tools/mine/rooms.py` rồi chạy `gen_mine_floors.py` + `paint_mine_rooms.py`; kỹ năng mới phải có nguồn trong `SkillSources`; test vào Mỏ gọi `no_room_lock()` nếu không thử cửa sập. Phòng thử nghiệm đổi phím: X đổi trang (quái / trùm Mỏ + thợ có tên / bẫy), 2–9 gọi, 0 dọn, - hình nộm, G vũ khí, T kỹ năng, L hộp cơm. Chụp: `tests/art/capture_d1.gd -- out=DIR only=<cảnh>`. Rừng và Tàn Tích chỉ mới chạy được với hệ mới, làm lại ở D2.

**Lô D2 — Sửa lõi theo chơi thử D1 + Rừng Tro 4 tầng ✅ (2026-12-25, chờ chủ dự án chơi thử):** `docs/redesign/COMBAT_V2.md` mục 8, `ECONOMY_V2.md`, `FOREST_ROOMS.md`, tiến độ `docs/COMBAT_V2_PROGRESS.md`. **Mục này thắng D1 khi khác nhau.** Boss không có E giữa trận: Nứt vỡ chỉ là khoảng hở 2 s, E dùng một lần khi boss người đã gục. Chuột phải giữa combo = đòn kết theo số nhát; rèn cấp 3 có 2 nhánh. Rừng 4 tầng × 15 phòng: chỉ sửa ở `tools/forest/rooms.py` rồi chạy `gen_forest_floors.py` + `paint_forest_rooms.py`. Mini-boss mới Kẻ Tắt Đèn, quái mới Người Đốt Rừng Rỗng, 3 người giữ rừng (Runa, Osk, Linnet). Quán là một tranh: sửa ở `tools/pixel_art/paint_tavern.py`. Quái gọi ra trong lúc trúng đòn phải dùng `call_deferred`. Phòng thử nghiệm có trang 4 = mini-boss rừng. Tàn Tích chỉ mới chạy được với hệ mới, D3 dựng lại thành 5 tầng.

**Lô D2.1 — Sửa trước khi chơi thử ✅ (2026-12-25, chờ chủ dự án chơi thử):** D2 duyệt có điều kiện. Sương Tro không giấu quái (`EnemyRim`, `test_forest_light` giữ ngưỡng tương phản); cảnh kết trận giữ đồ rơi và HUD lại (`Level.begin_ending`/`after_ending`: thứ gì hiện ra lúc trùm gục phải đi qua đây); Súp Loãng miễn phí khi kho không nấu nổi món nào (`ThinSoup`); chất của vũ khí là dữ liệu trong `WeaponData` (quake, single_target, crowd, armor_crack_factor, wood_bonus); Rừng tự nuôi (gỗ, than, nấm). Đo vũ khí: `boss_bot.gd -- target=bench`.

**Lô D3 — Tàn Tích Vael 5 tầng ✅ (2026-12-25, chờ chủ dự án chơi thử):** 78 phòng, `docs/redesign/RUINS_ROOMS.md`; GAMEPLAY_SYSTEMS 5.24, TECHNICAL_ARCHITECTURE 6.24. **Mục này thắng C6 khi khác nhau.** Phòng Tàn Tích chỉ sửa ở `tools/ruins/rooms.py` rồi chạy `gen_ruins_floors.py` + `paint_ruins_rooms.py`. Phòng mã `V` (cờ save cũ giữ nguyên). Mini-boss mới: Vợ Chồng Thợ Bánh, Thủ Thư Mù; `boss_bot.gd` có thêm target `bakers`, `librarian`. Khách có thể chỉ tới sau một cờ (`CustomerData.requires_flag`, luôn hỏi `CustomerDB.comes_today()`). Trò chuyện trong quán ở `data/story/tavern_talks.tres`. **Xem bot chơi** (chỉ `windows_full_debug`): nút ở menu chính, save riêng `user://bot_watch/`, `tools/build/xem_bot.bat`. Tầng Hầm (kết cục) mới có tài liệu `docs/redesign/CELLAR_DESIGN.md`, **chưa được code khi chưa chốt câu hỏi**.

**Lô D4 — Sửa độ khó + Tầng Hầm và kết cục ✅ (2026-12-26, chờ chủ dự án chơi thử):** game chơi được từ Chơi mới tới hết. GAMEPLAY_SYSTEMS 5.25, TECHNICAL_ARCHITECTURE 6.25, `docs/redesign/CELLAR_ROOMS.md`, sự thật và bảng manh mối "Y." ở STORY_BIBLE mục 6. **Mục này thắng D3 khi khác nhau** (Tầng Hầm đã code và mở được). Phòng hầm chỉ sửa ở `tools/cellar/rooms.py` rồi chạy `gen_cellar_floors.py` + `pixel_art/paint_cellar_rooms.py`. Luật lời thoại: không bao giờ có chữ "bà ngoại"; Ysolde nói "cháu" đúng một lần (`ENDING_LAST_ASK`), có test. Đoạn kết lưu bằng cờ `ending_step` / `ending_done`. Gục 3 lần ở một phòng: `RoadAdvice`. Phím debug: Alt+H xuống hầm / tầng kế, Alt+B trước Hơi Thở, Alt+N coi như đã cứu đủ 12 người, Alt+E phát đoạn kết, Alt+M quán sau kết. Ba preset xuất: `windows_demo`, `windows_full_debug`, `windows_full` (đầy đủ, không cheat). Chụp cảnh kết: `tests/art/capture_ending.gd`.

**Lô D5 — Nhạc, âm thanh, đánh bóng ✅ (2026-12-26, chờ chủ dự án chơi thử):** GAMEPLAY_SYSTEMS 5.26, TECHNICAL_ARCHITECTURE 6.26, `docs/AUDIO_CREDITS.md`, tiến độ `docs/COMBAT_V2_PROGRESS.md`. **KHÓA NỘI DUNG:** không thêm khu, phòng, quái, vũ khí, kỹ năng, hệ mới. Nhạc và âm thanh dựng bằng `tools/audio/` (cần `fluidsynth` + `fluid-soundfont-gm`); thay nhạc = đổi file trong `data/audio/music/*.tres`; bản nhạc sau demo để ở `story/`. Tiếng báo đòn mới phải khai trong `warnings` của bảng tiếng; vùng nguy hiểm mới phải nhân hệ số `Difficulty`; trùm dịch chuyển phải qua `FreeSpot`. Phòng thử nghiệm trang 5 = Tầng Hầm, trang 6 = nghe thử. Bot theo độ khó: `run_bots.gd -- preset=story styles=poor seeds=1 difficulty=story`. Test bấm Chơi mới phải gọi `press_normal()`.

**Lô D6 — Chuẩn bị ra mắt ✅ (2026-12-27, chờ chủ dự án duyệt):** GAMEPLAY_SYSTEMS 5.27, TECHNICAL_ARCHITECTURE 6.27, bộ hồ sơ Steam `docs/steam/` (đọc `README.md` và `CHECKLIST_STEAM.md` ở đó), gói chơi thử `docs/testers/`. **Nội dung vẫn khóa, chưa đụng vào nhạc.** Không gửi gì lên Steam hay nơi công khai. Vùng nguy hiểm mới phải gọi `WarningPattern`; bảng mới phải đi được bằng phím mũi tên (`test_pad_panels.gd`); thành tựu mới khai ở `data/achievements/achievements.tres`, demo không được lộ tên phần sau. Hình Steam: `tools/pixel_art/paint_steam.py`, icon thành tựu: `make_achievement_icons.py`. Quay cảnh và dựng trailer: `tools/film/` (GODOT=... `film.sh`, `contact.py`, `make_trailer.py`). Bot chỉ dùng tay cầm: `bot_runner.gd -- pad=1`. Đo hiệu năng: thêm `perf=60` vào `boss_bot.gd`. Xuất tiếng Anh cho người bản ngữ: `tools/build/export_english.py`.

**Lô nhỏ D6.1 — Đổi tên và dọn ✅ (2026-12-31, chờ chủ dự án duyệt):** TECHNICAL_ARCHITECTURE 6.28. Game tên **Names in the Ash / Những Cái Tên Trong Tro**; repo và thư mục giữ tên cũ, "bếp lửa" trong truyện giữ nguyên. Save cũ được `OldFolder` chép sang, không bao giờ xóa bản cũ. **Demo không xuất thẳng từ dự án nữa:** dùng `tools/build/export_all.sh OUT` (cắt bằng `make_demo.py`, mở gói kiểm tra bằng `audit_demo.py`). Màn hình mới phải thử cả 1280×800 (`ScreenFit`, 640×400). Test đọc file save sau một signal phải chờ một khung. Cảnh trailer và ảnh Steam dàn trong `tests/bot/film_director.gd`. Thẻ Steam số 1 là Action-Adventure.

**Lô D7 — Hình, cảm giác, độ bền ✅ (2026-12-31, chờ chủ dự án duyệt):** ART_BIBLE 10.16, GAMEPLAY_SYSTEMS 5.28, TECHNICAL_ARCHITECTURE 6.29–6.31, `docs/D7_PROGRESS.md`. **Nội dung vẫn khóa.** Hoạt ảnh Maren vẽ bằng `tools/pixel_art/rig.py`, quái bằng `acting.py`; giờ và vùng trúng đòn do `TimingLock` giữ. Người trong quán đi bằng `HallWalker`/`HallRoads`. File game tự ghi phải qua `SafeFile`, trường save mới phải khai ở `SaveCheck`. Hình trùm hiện giữa trận phải nạp cùng phòng. Nhạc bản B (`compose_b.py`) chỉ nghe ở phòng thử nghiệm trang 6, phím B; game chơi bản A tới khi chủ dự án chọn.

**Lô nhỏ D7.1 — Hoàn thiện hình ✅ (2026-12-31, chờ chủ dự án duyệt):** ART_BIBLE 10.17–10.18, `docs/D7_PROGRESS.md`. **Nội dung vẫn khóa. Mục này thắng D7 khi khác nhau.** Nhạc bản B đã vào game cho Quản Đốc, Lão Gạc, Chủ Lễ và Hơi Thở pha 1; Quán và Mỏ giữ bản A; phòng thử nghiệm trang 6 phím B vẫn đổi được cả 7 bản. Quán có một tranh và một bộ đèn cho mỗi cấp lửa: sửa ở bảng `LOOKS` của `paint_tavern.py` và `TavernHallArt.LAMPS`, tranh cấp 6–8 không được vào demo. Người trong cảnh kết vẽ bằng `draw_ending_people.py`; đổi hình không được đổi một `hold` nào trong `EndingScenes`. Cả 10 ảnh Steam và mọi cảnh trailer dàn bằng `film_director.gd`, tham số ở `docs/steam/TRAILER.md`.

**Ghi chú kiến trúc VS-A:** cài đặt (ngôn ngữ, âm lượng, phím, toàn màn hình) nằm trong `GameSettings` (`scripts/save/game_settings.gd`), do `SaveManager` đọc/ghi ở `user://settings.cfg`, tách khỏi save ván chơi. Âm thanh: node `Audio` (`AudioDirector`) trong `Main`, phát theo id qua `EventBus.sfx_requested`; id → file ở `data/audio/sfx_library.tres`. Mọi UI lấy font/màu từ `resources/ui/main_theme.tres` (gán qua `gui/theme/custom`), dùng `theme_type_variation` thay vì LabelSettings. Test cố ý gây ERROR của engine phải khai báo `allowed_errors`. Dịch chuyển tức thời phải gọi `reset_physics_interpolation()`.

**Kiểm tra headless phía Claude:** dùng bản Godot 4.7.2 Linux chính thức trên bản sao repo ở cloud (chủ dự án cho phép 2026-11-27).

Lịch sử thay đổi theo mốc ghi ở `CHANGELOG.md` (gốc repo).
