# NAMES IN THE ASH — Quy chuẩn Asset

> Phiên bản: 0.6 · Cập nhật: 2026-12-09
> Quy ước nhãn: **✅ ĐÃ CHỐT** = chủ dự án đã xác nhận · **ĐỀ XUẤT** = gợi ý, chưa duyệt · **🧪 CẦN THỬ NGHIỆM** = chốt qua playtest/mockup · **❓** = câu hỏi mở.
> Áp dụng cho mọi file trong `assets/`, `scenes/`, `scripts/`, `data/`.

---

## 1. Quy tắc đặt tên chung

- **Chữ thường, `snake_case`**, chỉ dùng `a-z`, `0-9`, `_`. Không dấu tiếng Việt, không khoảng trắng, không viết hoa.
  - Lý do: Windows không phân biệt hoa/thường nhưng bản export và Linux/Steam Deck thì có. Sai hoa/thường gây lỗi chỉ xuất hiện sau khi export.
- Tên mô tả nội dung, đi từ chung đến riêng: `<loại>_<tên>_<biến thể>_<hành động>`.
- Không dùng tên kiểu `new`, `final`, `final2`, `test`, `copy`.

## 2. Tiền tố theo loại

| Loại | Mẫu | Ví dụ |
|---|---|---|
| Sprite nhân vật | `chr_<tên>_<hành động>.png` | `chr_innkeeper_walk.png` |
| Sprite quái | `enm_<tên>_<hành động>.png` | `enm_hollow_miner_attack.png` |
| Tileset | `tls_<khu vực>.png` | `tls_tavern_floor.png` |
| Môi trường / đạo cụ | `env_<tên>.png` | `env_hearth_fireplace.png` |
| Icon vật phẩm | `itm_<id>.png` | `itm_cave_mushroom.png` |
| UI | `ui_<thành phần>.png` | `ui_panel_wood.png` |
| Hiệu ứng | `vfx_<tên>.png` | `vfx_hit_spark.png` |
| Nhạc | `mus_<khu vực>_<tâm trạng>.ogg` | `mus_tavern_evening.ogg` |
| Âm thanh | `sfx_<nguồn>_<hành động>.wav` | `sfx_sword_swing_01.wav` |
| Font | `fnt_<tên>.ttf` | `fnt_hearth_pixel.ttf` |
| Shader | `<tác dụng>.gdshader` | `hit_flash.gdshader` |
| Scene | `<tên>.tscn` | `player.tscn`, `tavern_main_room.tscn` |
| Script | `<tên>.gd` | `health_component.gd` |
| Dữ liệu | `<id>.tres` | `data/items/cave_mushroom.tres` |

**Biến thể** đánh số 2 chữ số: `_01`, `_02`. **Placeholder** thêm hậu tố `_placeholder`: `enm_hollow_miner_placeholder.png`.

## 3. Nơi lưu trữ

| Loại | Thư mục |
|---|---|
| Nhân vật chính, NPC | `assets/characters/<tên>/` |
| Quái | `assets/enemies/<tên>/` |
| Tileset | `assets/tilesets/` |
| Đạo cụ, phông nền | `assets/environments/<khu vực>/` |
| Icon vật phẩm | `assets/items/` |
| UI | `assets/ui/` |
| Hiệu ứng | `assets/effects/` |
| Nhạc / SFX | `assets/audio/music/` · `assets/audio/sfx/` |
| Font | `assets/fonts/` |

Khi một nhân vật/quái có từ 3 file trở lên thì tạo thư mục con riêng cho nó.

**File nguồn** (`.aseprite`, `.psd`, `.kra`, project âm thanh) **không** để trong `res://` (✅ ĐÃ CHỐT 2026-11-27), vì Godot sẽ cố import chúng và làm nặng project.
- Vị trí đề xuất: thư mục `source_art/` ở gốc repo, ngang hàng `the-last-hearth/` (ĐỀ XUẤT, chưa tạo).
- ❓ Có commit `source_art/` lên Git hay lưu riêng ngoài repo: quyết định khi có file nguồn đầu tiên. Git LFS chưa được thiết lập (mục 7).
- Không đặt file nguồn cạnh asset trong `res://`, kể cả trong thư mục `.gdignore`.

## 4. Định dạng & thiết lập import

### 4.1 Hình ảnh
- Định dạng: **PNG** (RGBA, không nén có mất dữ liệu).
- Spritesheet: các frame xếp hàng ngang, kích thước frame đồng nhất, không padding (hoặc padding đều nếu cần tránh bleeding).
- Import: filter **Nearest** (mặc định project), **Mipmaps: tắt**, Compress mode: **Lossless**.
- Không chỉnh texture filter riêng lẻ trên từng node trừ khi có lý do và ghi chú.

### 4.2 Âm thanh
- SFX: **WAV** 16-bit 44,1 kHz (ngắn, cần độ trễ thấp).
- Nhạc: **OGG Vorbis** (dài, cần nén). Bật **Loop** trong import cho nhạc nền.
- Chuẩn hóa âm lượng: SFX đỉnh khoảng −3 dBFS, nhạc khoảng −14 LUFS.
- SFX gọi bằng id qua bảng `data/audio/sfx_library.tres` (swing, hit, enemy_windup, dodge, pickup, cook_done, coin, ui_click; VS-E1 thêm ore_hit, ore_break, hearth_kindle; L2 thêm bat_screech, thrower_aim, rock_throw, beetle_windup, beetle_crash; L3 thêm charge_up, charge_ready, swing_heavy; L4 thêm boss_slam_windup, boss_slam, boss_charge_windup, boss_summon, boss_roar, boss_warning). Thay âm thật: đặt file vào `assets/audio/sfx/`, đổi đường dẫn của id trong bảng, ghi giấy phép vào `CREDITS.md`; không sửa code.
- SFX tạm `sfx_<id>_placeholder.wav` sinh bằng `tools/gen_placeholder_sfx.py` (ở gốc repo, chỉ dùng thư viện chuẩn Python, kết quả cố định). Không phát hành.

### 4.3 Font
- TTF/OTF hoặc bitmap font. **Bắt buộc** kiểm tra hiển thị đủ ký tự tiếng Việt (ă â đ ê ô ơ ư và 5 dấu thanh) trước khi đưa vào.
- Với pixel font: tắt antialiasing, tắt hinting, `subpixel_positioning` tắt, `allow_system_fallback` tắt. Sửa import xong phải xóa cache `.godot/imported/fnt_*` để Godot import lại.
- Font đang dùng (VS-A): Galmuri11 12 px (chữ chính), Galmuri9 10 px (HUD), cắt bớt chỉ còn Latin + tiếng Việt + dấu câu.

## 5. Bản quyền & nguồn gốc (BẮT BUỘC cho game thương mại)

- Mọi asset không do đội tự làm phải được ghi vào `assets/CREDITS.md` (tạo khi có asset đầu tiên) với: tên file, tác giả, nguồn (URL), giấy phép, ngày tải.
- Chỉ dùng giấy phép cho phép **thương mại**: CC0, CC-BY (phải ghi công), SIL OFL 1.1 (chỉ cho font, kèm file giấy phép), hoặc giấy phép đã mua.
- Âm thanh và nhạc (✅ 2026-11-28): chỉ từ thư viện CC0 hoặc có giấy phép thương mại rõ ràng; ghi giấy phép **từng file** trong `CREDITS.md`.
- **Không** dùng asset có giấy phép NC (non-commercial), asset không rõ nguồn, hoặc asset lấy từ game khác.
- Asset tạo bằng AI: ghi rõ công cụ và cách tạo trong `CREDITS.md`. Steam yêu cầu khai báo nội dung AI khi phát hành.

### 5.1 Quy trình art bằng PixelLab (✅ ĐÃ CHỐT 2026-11-28)

- PixelLab qua MCP là nguồn art chính; chưa dùng Retro Diffusion.
- Mọi asset sinh ra đều được **chỉnh tay** cho đúng palette, kích thước và góc nhìn trong `ART_BIBLE.md` trước khi vào game.
- Làm **mockup 1 màn hình** (quán + nhân vật + HUD) và được duyệt trước khi làm hàng loạt.
- Ghi cho **từng asset** trong `CREDITS.md`: công cụ, prompt (nguyên văn), tham số chính, ngày tạo, các bước chỉnh tay.
- **API key** chỉ đặt trong biến môi trường. Không commit, không ghi vào bất kỳ file cấu hình nào có trong git (kể cả `.mcp.json`, `project.godot`, `.env` không có trong `.gitignore`).

## 6. Trạng thái asset

Theo dõi trong bảng ở `assets/ASSET_STATUS.md` (tạo khi có asset thật):

| Trạng thái | Ý nghĩa |
|---|---|
| `placeholder` | Hình tạm để code chạy được. Không bao giờ phát hành |
| `wip` | Đang vẽ |
| `review` | Chờ duyệt theo ART_BIBLE.md |
| `final` | Đã duyệt, dùng cho bản phát hành |

## 7. Quản lý trong Git

- **Có commit:** file asset, file `.import` đi kèm (chứa thiết lập import), `.tscn`, `.tres`, `.gd`, `.gdshader`.
- **Không commit:** thư mục `.godot/` (cache, đã nằm trong `.gitignore`).
- Đổi tên/di chuyển asset **phải làm trong Godot Editor** (FileSystem dock), không làm bằng Explorer, để Godot cập nhật tham chiếu và UID.
- **Git LFS: ✅ ĐÃ CHỐT chưa thiết lập.** Đánh giá lại khi xảy ra một trong các điều kiện: (1) có file đơn lẻ trên 50 MB (GitHub cảnh báo ở 50 MB, chặn ở 100 MB); (2) tổng dung lượng art/audio nhị phân vượt khoảng 500 MB; (3) bắt đầu commit file nguồn lớn (`.psd`, project âm thanh) hoặc file nhị phân sửa thường xuyên. Khi đó lập kế hoạch riêng, vì chuyển file đã có trong lịch sử sang LFS cần rewrite history. Theo dõi ở BUG_TRACKER.md (TECH-005).

## 8. Spec từng asset (VS-B, ĐỀ XUẤT 2026-12-09)

> Viết bằng skill `asset-spec`, bám `ART_BIBLE.md` mục 10. **Chưa sinh asset nào.** Prompt là bản nháp, chỉ gửi PixelLab khi chủ dự án yêu cầu cho đúng asset đó; prompt và tham số thật ghi vào `assets/CREDITS.md` khi sinh.
> **Ưu tiên:** **P1** = cần cho mockup 1 màn hình (quán + Maren + khách + HUD) · **P2** = cần cho bản demo · **P3** = sau demo.
> **Frame:** `hướng × frame`; 3 hướng = xuống, lên, ngang (trái = lật). Tên file thật bỏ hậu tố `_placeholder` và giữ đúng canvas (ART_BIBLE 10.4).

**Phần đầu chung của mọi prompt** (ghép trước mô tả riêng): `top-down 3/4 view pixel art, dark fantasy, low saturation, limited palette, 1px dark selective outline, light from top-left, no anti-aliasing, transparent background` (tile và nền: bỏ `outline` và `transparent background`). Tham số chung: cỡ đúng canvas, góc nhìn `high top-down`, `n_directions=4` cho nhân vật.

### 8.1 Nhân vật (P1/P2)

| Id | Asset | Canvas | Animation (hướng × frame) | Ưu tiên | Prompt PixelLab dự kiến (mô tả riêng) |
|---|---|---|---|---|---|
| ASSET-001 | `chr_innkeeper` Maren | 32×32 | idle 3×4, walk 3×6 | **P1** | `woman about 30, former road courier turned innkeeper, short dark hair tied back, dark red scarf, worn brown leather coat, satchel, sturdy boots, calm determined face` |
| ASSET-002 | `chr_innkeeper` Maren (đánh) | 32×32 | attack 3×3, charge 3×2, dodge 3×4, hurt 3×2, death 1×6 | P2 | cùng nhân vật ASSET-001; `swing a tool overhead`, `roll dodge`, `fall down` |
| ASSET-003 | `chr_weary_traveler` Lữ Khách | 32×32 | idle 1×4 (P1); walk 3×6 (P2) | **P1** | `tired traveler, hooded grey cloak with ash stains, walking staff, face half hidden, slouched` |
| ASSET-004 | `chr_old_miner` Thợ Mỏ Già | 32×32 | idle 1×4, walk 3×6 | P2 | `stocky old miner, grey beard, dented helmet with unlit lamp, pickaxe on back, kind tired eyes` |
| ASSET-005 | `chr_ash_courier` Người Đưa Thư Đường Tro | 32×32 | idle 1×4, walk 3×6 | P2 | `slim young courier, ash-grey travel coat, goggles on forehead, big leather mail bag` |

### 8.2 Quái và boss (P2)

| Id | Asset | Canvas | Animation | Ưu tiên | Prompt PixelLab dự kiến |
|---|---|---|---|---|---|
| ASSET-010 | `enm_hollow_miner` Thợ Mỏ Rỗng | 32×32 | idle 3×4, walk 3×6, windup 3×3, attack 3×3, hurt 3×2, death 1×6 | P2 | `hollowed miner, ash-grey cracked skin, torn mining clothes, glowing pale blue empty eyes, rusty pickaxe, hunched` |
| ASSET-011 | `enm_hollow_thrower` Kẻ Ném Đá Rỗng | 32×32 | idle 3×4, walk 3×6, windup 3×3, throw 3×2, hurt 3×2, death 1×6 | P2 | `gaunt hollowed figure, very long thin arms, holding a rock, ragged cloth, pale blue glowing eyes` |
| ASSET-012 | `enm_ash_bat` Dơi Tro | 32×32 | fly 1×4, windup 1×2, attack 1×2, hurt 1×2, death 1×4 | P2 | `bat made of ash and cinders, grey tattered wings, faint pale blue glow, small` |
| ASSET-013 | `enm_coal_beetle` Bọ Giáp Than | 32×32 | walk 3×4, windup 3×3, attack 3×2, stunned 1×2, hurt 3×2, death 1×5 | P2 | `large beetle with coal-black armored shell, glowing orange ember cracks, low and wide` |
| ASSET-014 | `vfx_thrown_rock` Đá ném | 8×8 | spin 1×4 | P2 | `small grey rock, rough` |
| ASSET-015 | `enm_hollow_foreman` Quản Đốc Rỗng (boss) | 64×64 | idle 3×4, walk 3×6, windup 3×3, attack 3×4; slam 1×4, summon 1×5, stunned 1×4, roar 1×6, hurt 1×2, death 1×10 | P2 | `huge hollowed mine foreman, broken iron helmet, glowing ember furnace inside the chest, heavy chains, giant fists, ash-grey body` |

### 8.3 Vũ khí (P2)

| Id | Asset | Canvas | Frame | Ưu tiên | Prompt |
|---|---|---|---|---|---|
| ASSET-020 | `itm_rusty_pickaxe` Cuốc Chim (icon) | 16×16 | 1 | P2 | `rusty pickaxe icon` |
| ASSET-021 | `itm_kitchen_cleaver` Dao Phay Bếp (icon) | 16×16 | 1 | P2 | `kitchen cleaver icon, bright steel` |
| ASSET-022 | `itm_smith_hammer` Búa Thợ Rèn (icon) | 16×16 | 1 | P2 | `heavy blacksmith hammer icon` |
| ASSET-023 | `vfx_swing_pickaxe` / `_cleaver` / `_hammer` vệt vung | 32×32 | 3 mỗi cái | P2 | `arc swing trail, white` (cleaver xanh thép, hammer cam) |

### 8.4 Tileset và môi trường

| Id | Asset | Cỡ | Frame | Ưu tiên | Prompt |
|---|---|---|---|---|---|
| ASSET-030 | `tls_tavern` sàn gỗ ↔ tường đá ấm (16 ô Wang) | 16×16 ×16 | 1 | **P1** | `lower: old wooden floor planks, warm; upper: warm stone and timber wall` |
| ASSET-031 | `tls_tavern_floor_variants` 4 biến thể sàn | 16×16 ×4 | 1 | **P1** | `wooden floor plank variations, worn, small stains` |
| ASSET-032 | `env_fireplace` Ngọn Lửa Gốc | 48×48 | 1 | **P1** | `large old stone hearth fireplace, soot-blackened, carved runes, warm` |
| ASSET-033 | `vfx_hearth_flame` lửa lò sưởi (cấp 1) | 16×24 | 1×6 | **P1** | `magical hearth flame, warm orange and yellow core` |
| ASSET-034 | `vfx_hearth_flame` cấp 2–5 (to dần) | 16×24→32×40 | 4 × (1×6) | P2 | như trên, `bigger, brighter` |
| ASSET-035 | `env_stove` bếp | 32×32 | 1 | **P1** | `iron cooking stove with pot, warm glow` |
| ASSET-036 | `env_forge` Lò Rèn | 32×32 | 1 | **P1** | `small anvil and forge, embers` |
| ASSET-037 | `env_weapon_rack` / `_wide` giá vũ khí | 16×24 / 40×24 | 1 | **P1** | `wooden weapon rack` |
| ASSET-038 | `env_cellar_hatch` cửa hầm | 32×16 | 1 | **P1** | `wooden cellar trapdoor with iron ring` |
| ASSET-039 | `env_table`, `env_bench`, `env_barrel`, `env_shelf` đồ quán | 32×16 / 32×16 / 16×16 / 32×32 | 1 | **P1** | `tavern table`, `wooden bench`, `barrel`, `shelf with jars and cups` |
| ASSET-040 | `tls_mine` sàn đá ↔ vách mỏ (16 ô Wang) | 16×16 ×16 | 1 | P2 | `lower: cold cave floor with ash dust; upper: damp rock mine wall with wooden beams` |
| ASSET-041 | `tls_mine_floor_variants` (tro, ray gỉ, đá vụn) | 16×16 ×6 | 1 | P2 | `cave floor with ash patches`, `rusty rail segment`, `rubble` |
| ASSET-042 | `env_coal_vein` vỉa than (nguyên, nứt, vỡ) | 32×32 | 3 trạng thái | P2 | `coal ore vein in rock, glowing ember specks` |
| ASSET-043 | `env_mine_ladder` thang | 16×32 | 1 | P2 | `wooden ladder going up, lantern` |
| ASSET-044 | `env_boss_brazier` lò lửa phòng boss | 16×24 | 1×4 | P2 | `iron brazier with weak fire` |
| ASSET-045 | `env_boss_gate` cổng phòng boss | 16×32 | 1 | P2 | `iron mine gate, chains, ash` |
| ASSET-046 | Đồ trang trí mỏ (giàn gỗ, tinh thể Tro Lặng, xe goòng) | 16–32 | 1 | P3 | `mine support beams`, `pale blue ash crystal`, `rusty mine cart` |

### 8.5 Vật phẩm và món ăn (16×16, 1 frame)

| Id | Asset | Ưu tiên | Prompt |
|---|---|---|---|
| ASSET-050 | `itm_cave_mushroom` Nấm Hang | **P1** | `pale cave mushroom` |
| ASSET-051 | `itm_mushroom_stew` Súp Nấm | **P1** | `bowl of mushroom stew, steam` |
| ASSET-052 | `itm_ember_coal` Than Hồng | **P1** | `glowing ember coal lump` |
| ASSET-053 | `itm_bat_wing` Cánh Dơi | P2 | `ash bat wing` |
| ASSET-054 | `itm_glow_moss` Rêu Phát Sáng | P2 | `clump of glowing green moss` |
| ASSET-055 | `itm_bat_wing_skewer` Xiên Cánh Dơi | P2 | `grilled skewer` |
| ASSET-056 | `itm_glow_moss_tea` Trà Rêu | P2 | `cup of faintly glowing tea` |
| ASSET-057 | `itm_moss_cake` Bánh Rêu | P2 | `small green moss cake` |
| ASSET-058 | `itm_ember_hotpot` Lẩu Than Hồng | P2 | `small hot pot over embers` |
| ASSET-059 | `itm_lost_mail_bag` Túi Thư Thất Lạc | P2 | `old leather mail bag, letters` |

### 8.6 UI (P1/P2)

| Id | Asset | Cỡ | Ưu tiên | Ghi chú / prompt |
|---|---|---|---|---|
| ASSET-060 | `ui_panel_wood` khung panel 9-slice | 48×48 (viền 8) | **P1** | `wooden panel frame with iron corners` |
| ASSET-061 | `ui_heart` ô máu (đầy, rỗng, buff) | 8×8 ×3 | **P1** | hình trái tim (tín hiệu phụ mù màu) |
| ASSET-062 | `ui_icon_gold`, `ui_icon_day` | 8×8 | **P1** | `gold coin`, `sun/moon` |
| ASSET-063 | `ui_slot` ô đồ | 20×20 | **P1** | |
| ASSET-064 | `ui_bubble` bong bóng món khách muốn 9-slice | 24×20 | **P1** | |
| ASSET-065 | `ui_key_prompt` khung phím (E) | 12×12 | **P1** | chữ do font vẽ |
| ASSET-066 | `ui_toast` khung thông báo 9-slice | 32×16 | **P1** | |
| ASSET-067 | `ui_boss_bar` khung thanh máu boss | 160×12 | P2 | `iron bar frame, chains` |
| ASSET-068 | `ui_dialogue_box` khung hội thoại 9-slice | 48×48 | P2 | |
| ASSET-069 | `ui_button` nút (thường, trỏ, bấm) | 48×16 ×3 | P2 | |
| ASSET-070 | `ui_cursor` tâm ngắm | 9×9 | P2 | |
| ASSET-071 | `ui_hint_banner` khung gợi ý | 9-slice | P2 | |
| ASSET-072 | `ui_menu_background` nền menu chính | 640×360 | P2 | `tavern at night in ash snowfall, warm window light` |
| ASSET-073 | Logo, chân dung hội thoại | | P3 | |

### 8.7 Hiệu ứng (P2/P3)

| Id | Asset | Canvas | Frame | Ưu tiên |
|---|---|---|---|---|
| ASSET-080 | `vfx_light_radial` vòng sáng | 128×128 | 1 | **P1**: giữ bản sinh bằng code, không cần PixelLab |
| ASSET-081 | `vfx_hit_spark` tia trúng đòn | 16×16 | 3 | P2 |
| ASSET-082 | `vfx_crit_flash` chớp chí mạng | 16×16 | 4 | P2 |
| ASSET-083 | `vfx_death_puff` khói tro khi quái chết | 16×16 | 5 | P2 |
| ASSET-084 | `vfx_dodge_dust` bụi né | 8×8 | 4 | P3 |
| ASSET-085 | `vfx_summon_circle`, `vfx_pickup_sparkle`, `vfx_ash_fall` | 16×16 | 4–6 | P3 |

Âm thanh không thuộc danh sách này (CC0, mục 5).

### 8.8 Ước tính số lượt tạo ảnh

Giả định (kiểm lại khi có tài khoản, PixelLab có thể tính theo credit/cỡ ảnh):
- Tạo nhân vật 4 hướng = 1 lượt. Mỗi animation = 1 lượt **mỗi hướng** (cận trên) hoặc 1 lượt cho cả 4 hướng (cận dưới).
- Ảnh đơn, icon, 1 bộ tileset 16 ô, 1 khung UI = 1 lượt.
- Chọn 1 trong 2–3 lần thử: nhân hệ số 2 (cận dưới) đến 3 (cận trên).

| Phạm vi | Lượt cơ bản | Có thử lại |
|---|---|---|
| **P1 mockup** (Maren idle+walk, Lữ Khách, tileset quán, 10 đồ quán + lửa, 3 món, 7 UI) | 28–32 | **~60–100** |
| **P2 phần còn lại của demo** (đòn Maren, 2 khách, 4 quái + đá ném + boss, mỏ, 7 vật phẩm, 3 vũ khí, VFX, UI) | 85–135 | **~170–400** |
| **Cả demo (P1 + P2)** | 113–167 | **~230–500** |

### 8.9 Lô Rừng Tro (ĐỀ XUẤT 2026-12-11)

> Placeholder vẽ bằng `tools/gen_forest_placeholders.py` (hình + màu palette 10.2, hậu tố `_placeholder`). Cột "Placeholder" nói cách phân biệt khi chưa có art. Ưu tiên theo 8: P2 = cần cho bản demo có rừng.

| Id | Asset | Canvas | Animation (hướng × frame) | Ưu tiên | Placeholder | Prompt PixelLab dự kiến (mô tả riêng) |
|---|---|---|---|---|---|---|
| ASSET-090 | `env_map_board` Bảng bản đồ (cạnh cửa quán) | 32×32 | 1 | P2 | Bảng gỗ 2 chân, giấy sáng, 3 dấu xám/xanh rêu/tím + ghim đỏ | `wooden notice board on two posts with a pinned hand-drawn map, three marked places, red pin, warm tavern light` |
| ASSET-091 | `tls_ash_forest` đất tro ↔ cây chết (16 ô Wang) | 16×16 ×16 | 1 | P2 | Ô 0: nền xanh đêm có đốm tro; ô 1: tán cây tròn tối viền sáng, gốc nâu | `lower: cold ash-covered forest ground, grey-blue; upper: dense dead trees seen from above, charred grey canopies, no leaves` |
| ASSET-092 | `tls_ash_forest_floor_variants` (lá tro, rễ, gốc cây nhỏ) | 16×16 ×6 | 1 | P3 | — | `forest floor with ash leaves`, `exposed roots`, `small burnt stump` |
| ASSET-093 | `env_lantern` Đèn Lồng (tắt / cháy) | 16×32 | tắt 1, cháy 1×4 | P2 | Cột nâu + đèn sắt; kính xám (tắt) / kính vàng cam (cháy) + quầng sáng | `old iron lantern on a wooden post, glass panes`; bản cháy: `warm flame inside, glow` |
| ASSET-094 | `env_forest_exit` Biển chỉ đường về quán | 16×32 | 1 | P2 | Cột nâu, tấm gỗ có mũi tên sáng | `wooden road sign with an arrow, worn, ash on top` |
| ASSET-095 | `vfx_ash_fog` hạt sương trôi (trang trí trên shader sương) | 32×32 | 1×8 | P3 | Chưa có (shader tự vẽ) | `drifting grey ash fog wisps, seamless, transparent` |
| ASSET-096 | `enm_ash_wolf` Sói Tro | 32×32 | 3 hướng × (đi 4, lấy đà 2, vồ 2, chết 4) | P2 | Thân dài thấp xám tro, mõm nhọn, mắt cam, đuôi | `lean grey wolf made of ash and cinders, glowing orange eyes, low hunting stance` |
| ASSET-097 | `enm_hollow_root` Gốc Rễ Rỗng | 32×32 | 1 × (đứng 4, lấy đà 3, chết 4) | P2 | Gốc cây nâu sẫm to, hốc mắt tím, rễ tỏa | `hollow tree stump creature, gnarled roots, dim purple glow in the hollow` |
| ASSET-098 | `vfx_root_eruption` rễ trồi lên trong vòng | 48×48 | 1×5 | P2 | Vòng báo trước dùng `GroundMarker` | `sharp dark roots bursting from the ground, dust` |
| ASSET-099 | `enm_ash_wisp` Đốm Tro | 32×32 | 1 × (bay 4, phồng 4, nổ 6) | P2 | Quả cầu tro xám nhạt, lõi cam, viền lửa | `floating ball of ash with an ember core, flickering` |
| ASSET-100 | `itm_ash_wolf_meat` Thịt Sói | 16×16 | 1 | P2 | Miếng thịt đỏ có xương trắng | `raw wolf meat with a bone, dark fantasy` |
| ASSET-101 | `itm_tree_sap` Nhựa Cây | 16×16 | 1 | P2 | Giọt hổ phách | `drop of amber tree sap, glossy` |
| ASSET-102 | `env_ash_trunk` Thân cây đổ (chặt được) | 32×32 | 1 + vỡ 1×4 | P2 | Khúc gỗ nằm ngang xám nâu, đầu cắt sáng có vòng gỗ | `fallen grey ash-covered tree trunk lying on its side, pale cut end with rings` |
| ASSET-103 | `env_berry_bush` Bụi Quả Mọng Đêm (đầy / đã hái) | 32×32 | 1 + 1 | P2 | Bụi xanh sẫm tròn có chấm quả xanh đêm / bụi trơ | `dark green round bush with deep blue glowing night berries`; bản đã hái: `bare dark bush, few leaves` |
| ASSET-104 | `itm_ash_wood` Gỗ Tro | 16×16 | 1 | P2 | Hai khúc gỗ chồng, đầu sáng | `two stacked logs of grey ash wood` |
| ASSET-105 | `itm_night_berry` Quả Mọng Đêm | 16×16 | 1 | P2 | Chùm 3 quả xanh đêm + lá xanh | `cluster of deep blue night berries with a leaf` |
| ASSET-106 | `itm_night_berry_tart` Bánh Quả Mọng Đêm | 16×16 | 1 | P2 | Bánh tròn viền vàng, nhân xanh đêm | `small round tart with golden crust and deep blue berry filling` |
| ASSET-107 | `itm_sap_glazed_meat` Thịt Sói Nướng Nhựa | 16×16 | 1 | P2 | Xiên chéo, thịt đỏ phủ lớp hổ phách | `skewer of roasted wolf meat glazed with amber sap` |
| ASSET-108 | `itm_woodcutter_axe` Rìu Tiều Phu | 16×16 | 1 | P2 | Cán dài nâu, lưỡi thép rộng một bên, mép xanh xám | `woodcutter axe, long wooden haft, wide single steel blade` |
| ASSET-109 | `enm_ash_antler` Lão Gạc Tro (boss) | 64×64 | 3 hướng × (đi 6, lấy đà quét 4, quét 4, lấy đà lao 3, lao 4, choáng 4, gầm 6, chết 8) | P1 | Hươu xám nâu chân dài, gạc nâu tỏa nhiều nhánh, đầu nhánh có lửa cam vàng | `giant ash-grey stag with huge branching antlers burning at the tips, embers, gaunt, dark fantasy boss` |
| ASSET-110 | `vfx_antler_sweep` vệt lửa quét gạc | 64×64 | 1×5 | P2 | Vùng quạt `GroundMarker` | `arc of fire and embers swept by antlers` |
| ASSET-111 | `itm_smoked_wolf_stew` Hầm Thịt Sói Hun Khói | 16×16 | 1 | P2 | Bát sẫm, thịt nâu, quả xanh, khói xám | `bowl of smoked wolf meat stew with dark berries, wisp of smoke` |
| ASSET-112 | `chr_hunter` Thợ Săn Tro (khách) | 32×32 | 4 hướng × (đứng 4, ăn 4) | P2 | Áo choàng da xanh rêu, mũ trùm, cung sau lưng, bao tên đỏ nâu | `weathered forest hunter, moss-green leather hood and cloak, bow on back, ash-stained, sitting at tavern table` |
| ASSET-113 | `env_inn_ledger` Sổ phòng trọ (bàn + chìa khóa phòng) | 32×32 | 1 | P2 | Bàn gỗ nhỏ, sổ mở màu kem, giá treo 3 chìa khóa đồng | `small wooden desk with open guest ledger and a rack of three brass room keys` |
| ASSET-114 | `itm_ash_road_tin` Hộp Thiếc Đưa Thư (vật phẩm nhiệm vụ) | 16×16 | 1 + lấp lánh 4 | P2 | Hộp thiếc xám móp, dây buộc đỏ | `dented grey tin mail box tied with a faded red cord` |

### 8.10 Lõi chiến đấu C1 (ĐỀ XUẤT 2026-12-11)

> Hiện tất cả là **hình vẽ tạm bằng code** (`_draw`, `Polygon2D`, `ColorRect`), không có file ảnh `_placeholder`. Cột "Placeholder" mô tả cách nhận ra khi chưa có art. Đòn đặc biệt và kỹ năng cần đọc được bằng hình dáng trước, màu sau.

| Id | Asset | Canvas | Animation (hướng × frame) | Ưu tiên | Placeholder | Prompt PixelLab dự kiến (mô tả riêng) |
|---|---|---|---|---|---|---|
| ASSET-115 | `env_fire_altar` Bàn Thờ Lửa (cạnh lò sưởi) | 32×32 | 1 + lửa 1×4 | P1 | Khối đá xám, đĩa lửa cam trên đỉnh | `small stone altar with a bowl of living ember fire, carved runes, warm glow` |
| ASSET-116 | `ui_skill_icons` 10 biểu tượng kỹ năng (Bước Tro, Móc Xích, Cầu Than, Đỡ Lửa, Nổ Than, Vết Than, Vòng Lửa, Mắt Lửa, Đuốc Gốc, Hơi Ấm Lan) | 16×16 ×10 | 1 | P1 | Chấm tròn theo `SkillData.icon_color` | mỗi icon một hình: `ash footprints dash`, `iron chain with hook`, `bridge of glowing coal`, `flaming shield`, `exploding coal lump`, `burning brand mark`, `ring of fire`, `fiery eye`, `torch planted in roots`, `warm hands over ember` |
| ASSET-117 | `ui_skill_slot` ô kỹ năng + ô đặc biệt (viền, nền, bóng hồi) | 20×20 | 1 + viền đỏ 1×2 | P1 | Ô tối viền đen; ô đặc biệt có hình vuông sáng | `dark iron frame slot for a skill icon, minimal, pixel UI` |
| ASSET-118 | `ui_warmth_bar` thanh Hơi Ấm | 100×4 | 1 | P1 | Thanh cam 4 vạch trên nền nâu đậm | `thin glowing ember bar, orange, segmented in four` |
| ASSET-119 | `env_ash_veil` màn tro / `env_cracked_wall` tường nứt / `env_illusory_wall` tường ảo | 16×16 ghép ô | 1 (+ tan 1×4) | P2 | Mảng xám nhạt / đá nâu có vết nứt / đá tối nhòe | `thin curtain of falling ash`, `cracked rock wall`, `rock wall that looks slightly wrong, faint shimmer` |
| ASSET-120 | `env_chasm` vực, `env_hook_ring` vòng móc sắt, `env_ash_pit` hố tro, `env_dry_roots` rễ khô (cháy) | 16×16 ghép ô; vòng 16×16 | rễ cháy 1×4 | P2 | Ô đen viền xám / vòng tròn sắt / ô xám mềm / rễ nâu vàng, cháy cam | `deep dark chasm edge`, `iron ring bolted into rock`, `pit of soft grey ash`, `tangle of dry roots` + `roots burning` |
| ASSET-121 | `vfx_skill_*` hiệu ứng kỹ năng (xích, cầu than, vòng lửa, đuốc, dấu than, nổ than, ánh đỡ) | 16–48 | 1×4–6 | P2 | Line2D, vòng, hình tròn màu theo kỹ năng | theo tên kỹ năng ở ASSET-116 |
| ASSET-122 | `vfx_special_*` đặc biệt vũ khí (Bổ Giáp, dao bay, sóng Nện Đất, Xoay Rìu) | 16–64 | 1×4–6 | P1 | Vệt trắng, dao xám, vòng sóng, vòng xoay | `heavy pick strike cracking armour`, `spinning cleaver`, `ground shockwave ring`, `whirling axe arc` |
| ASSET-123 | `enm_training_dummy` Hình nộm tập (chỉ phòng thử nghiệm, debug) | 32×32 | 1 + trúng 1×2 | P3 | Thân Thợ Mỏ màu nâu rơm, không di chuyển | `straw training dummy on a post with an iron breastplate` |
| ASSET-124 | `ui_damage_number` số sát thương nổi (chỉ phòng thử nghiệm) | font | — | P3 | Chữ font chung, trắng / vàng khi chí mạng | không cần art, dùng font Galmuri |

### 8.11 Mỏ cố định C2 (ĐỀ XUẤT 2026-12-12)

> Tất cả là **hình vẽ tạm bằng code** (`_draw` trong `scenes/dungeon/world/`), không có file ảnh. Âm tạm mới (sinh bằng `tools/gen_placeholder_sfx.py`): `sfx_chest_open`, `sfx_gate_open`, `sfx_lever`, `sfx_puzzle_solved`, `sfx_puzzle_fail`.

| Id | Asset | Canvas | Animation (hướng × frame) | Ưu tiên | Placeholder | Prompt PixelLab dự kiến (mô tả riêng) |
|---|---|---|---|---|---|---|
| ASSET-125 | `env_chest` rương gỗ thường / rương khóa (đai sắt, ổ khóa đồng) | 16×16 | đóng/mở 1×3 | P1 | Hộp nâu (khóa: viền vàng đồng), mở thì nắp sẫm | `small old wooden mine chest with iron bands, lid closed and open frames` |
| ASSET-126 | `env_mine_gate` cửa một chiều / cổng chìa đồng / cổng chìa sắt / hàng rào / đá sập | 32×64 | mở 1×4 | P1 | Khối chữ nhật màu theo loại (xám, cam đồng, xám thép, nâu gỗ, đá vụn) | `heavy iron mine gate with a lock plate, top-down` |
| ASSET-127 | `env_puzzle_lamp` đèn ca (4 hướng có ký hiệu), `env_pressure_plate` bậc huy hiệu Vael (5 ký hiệu) | 16×16 | tắt/sáng 1×2 | P2 | Ô tròn tối / sáng vàng; bậc đá có chữ ký hiệu | `miner's oil lamp on a post, unlit and lit`, `stone pressure plate carved with a crown badge` |
| ASSET-128 | `env_steam_valve` van + kim đồng hồ (xanh/đỏ), `env_mine_cart` xe goòng + cần gạt ray | 16×16 / 32×16 | van xoay 1×4, xe lăn 1×2 | P2 | Vòng xám có kim; khối nâu trên bánh; cần gạt que | `rusty steam valve wheel with a pressure gauge`, `iron mine cart on rails` |
| ASSET-129 | `env_mine_lift` thang máy, `env_mine_stairs` cầu thang lên/xuống, `env_story_note` giấy/khắc đá | 32×32 / 16×16 | 1 | P1 | Khung gỗ có dây; bậc thang tối; tờ giấy trắng nhỏ | `wooden mine lift cage with rope pulley`, `stone stairs leading down into darkness` |

### 8.12 Boss và mini-boss mỏ C3 (ĐỀ XUẤT 2026-12-12)
Hiện là hình khối tạm vẽ bằng code + 20 âm tạm `_placeholder` sinh bằng `tools/gen_placeholder_sfx.py` (boss_ding, furnace_*, boss_red_hot, boss_sweep*, boss_anvil, boss_bash*, rock_fall, whip_*, rope_snap, fuse_burn, barrel_blast, egg_*, beetle_flip). Chưa sinh art.

| ID | Asset | Kích thước | Khung | Ưu tiên | Placeholder | Prompt gợi ý |
|---|---|---|---|---|---|---|
| ASSET-130 | `vfx_attack_glint` tia lóe trắng trên vũ khí boss | 16×16 | 1×4 | P1 | Sao 4 cánh trắng + quầng sáng, sáng 0,35 s tới lúc ra đòn | `small white four-point sparkle glint, pixel art` |
| ASSET-131 | `env_foreman_furnace` lò than (thường / đỏ rực / vỡ), `env_mine_hatch` cửa hầm, `env_foreman_podium` bục | 48×32 / 16×16 / 32×16 | lò 3×2 | P1 | Khối xám đỏ; ô tối; bục nâu | `old iron coal furnace glowing red, top-down` |
| ASSET-132 | `vfx_falling_rock` bóng đá + đá rơi, `env_rubble` đá vụn, `vfx_burn_zone` vùng cháy, `itm_warmth_chunk` cục than ấm | 16×16 / 32×32 | 1×4 | P1 | Vòng đỏ dưới đất; khối xám; ô cam; hạt cam | `falling boulder shadow circle`, `burning coal patch on floor` |
| ASSET-133 | `enm_chain_overseer`, `enm_hollow_demolisher`, `enm_brood_mother` (mini-boss, to hơn quái gốc) | 24×24 / 32×24 | đi 4×4, đánh 4×3 | P1 | Quái gốc phóng to ×1,25 đổi màu | `hollow mine overseer with a long chain whip`, `hollow miner carrying dynamite barrels`, `giant armoured coal beetle mother` |
| ASSET-134 | `env_whip_snag` xích mắc cột, `env_fuse_line` dây cháy + thùng nổ, `env_coal_egg` trứng bọ | 16×16 | 1×2 | P2 | Vạch đỏ; chấm vàng chạy trên dây; ô đen viền cam | `chain caught on a wooden post`, `powder barrel with a burning fuse`, `black coal egg glowing cracks` |

### 8.13 Lô Nhân Viên (ĐỀ XUẤT 2026-12-18)
Hiện là hình khối vẽ bằng code (`HiringBoard`, `StaffMember`, `StaffServer`); chưa sinh art.

| ID | Asset | Kích thước | Khung | Ưu tiên | Placeholder | Prompt gợi ý |
|---|---|---|---|---|---|---|
| ASSET-135 | `env_hiring_board` Bảng Tuyển Người cạnh cửa quán | 24×32 | 1 | P2 | Tấm gỗ nâu dán 3 tờ giấy kem | `wooden notice board with three pinned paper notices, top-down, dark fantasy tavern` |
| ASSET-136 | `chr_staff_cook` Brenna, Phụ Bếp (khuấy nồi) | 16×32 | đứng 1×4, khuấy 1×4 | P2 | Thân kem, mũ trắng, vá khuấy xoay; hơi nước khi bếp đang nấu | `middle-aged tavern cook stirring a pot, white cap, apron, top-down pixel art` |
| ASSET-137 | `chr_staff_server` Pip, Chạy Bàn (đi + bưng khay) | 16×32 | đi 4×4, bưng 4×4 | P2 | Thân xanh nhạt, khay xám, chấm cam = món đang bưng | `young errand runner carrying a tray with a bowl, top-down pixel art` |
| ASSET-138 | `chr_staff_porter` Lão Odo + `env_supply_crate` thùng hàng | 16×32 / 24×16 | đứng 1×4 | P2 | Thân nâu đeo bao; thùng gỗ có khúc gỗ và than chất theo hàng sáng nay | `old porter with a sack on his back`, `wooden supply crate with logs and coal` |

### 8.14 Tàn Tích C6 (vẽ bằng code v2, 2026-12-24, 🧪 chờ duyệt)

Nguồn `source_art/pixel/**/*.pxl`, dựng bằng `tools/pixel_art/draw_ruins_*.py`.

| ID | Asset | Kích thước | Ghi chú |
|---|---|---|---|
| ASSET-139 | 3 tileset Tàn Tích (mỗi tầng một bộ) | 16×16/ô | Đá trắng / gạch xanh + thảm / đá đen vết lạnh |
| ASSET-140 | `env_ruins_*` (cột, cờ, tượng, lò, đèn, bia, cửa Ấn Hội...) | theo vật | 24 món |
| ASSET-141 | 5 quái Tàn Tích + Người Giữ Lửa Rỗng | 48×48 | Dân Rỗng, Lính Gác Khiên, Đèn Trôi, Thư Ký Tro, Tượng Canh |
| ASSET-142 | 3 mini-boss Tàn Tích | 80×80 | Đội Trưởng Cấm Vệ, Kẻ Chép Tên, Người Rước Đuốc |
| ASSET-143 | Boss Chủ Lễ Rỗng | 96×96 | 3 pha dùng chung một bộ khung |
| ASSET-144 | 6 SFX tạm (`sfx_rite_note_*`, `sfx_name_whisper`, `sfx_statue_scrape`) | wav | Placeholder tạo bằng code |

### 8.15 Khu cũ v2 (A9, vẽ bằng code, 2026-12-24, ✅ duyệt có điều kiện)

| ID | Asset | Kích thước | Ghi chú |
|---|---|---|---|
| ASSET-145 | `tls_mine_f3`, `tls_forest_f1/f2/f3` | 16×16/ô | Cùng bố cục atlas với `tls_mine` |
| ASSET-146 | Đồ vật còn hình tạm (`draw_a9_props.py`) | theo vật | Khoảng 53 hình, gồm bàn thờ, tờ tài liệu, đèn lồng, cây khô, lửa trại |
| ASSET-147 | `enm_ash_wolf_v2`, `enm_hollow_root_v2` | 48×48 | |
| ASSET-148 | `enm_brood_mother_v2`, `enm_ash_alpha_v2`, `enm_elder_root_v2`, `enm_mother_wisp_v2` | 80×80 | Bọ Mẹ có `flipped`, Sói Đầu Đàn có `howl` |
| ASSET-149 | `enm_hollow_foreman_v2`, `enm_ash_antler_v2` | 96×96 | 3 pha: hậu tố `_p2`, `_p3` |
| ASSET-150 | `chr_ash_hunter_v2`, `chr_brenna_v2`, `chr_pip_v2`, `chr_odo_v2`, `env_supply_crate_1..3` | 48×48 / theo vật | |

### 8.16 A10 (vẽ bằng code, 2026-12-24, ✅ đã duyệt)

| ID | Asset | Kích thước | Ghi chú |
|---|---|---|---|
| ASSET-151 | `env_forest_trees_f1/f2/f3` | atlas 6×2, ô 48×64 | 6 cây, gốc cụt, 2 bụi, 2 thân đổ, gốc cụt lật; chân ở y = 61 |
| ASSET-152 | `ui_special_armor_break/knife_throw/ground_slam/axe_spin` | 16×16 | Ô chuột phải trên HUD |

### 8.17 Lô D1 (vẽ bằng code, 2026-12-25, 🧪 chờ duyệt)

| ID | Asset | Kích thước | Ghi chú |
|---|---|---|---|
| ASSET-153 | `enm_worker_<tên>_v2` (harl, wenna, tam, ilse, corr) | 48×48 | Thợ có tên khi còn Rỗng |
| ASSET-154 | `chr_worker_<tên>_v2` | 48×48 | Cùng người khi đã được thắp lại, ở quán |
| ASSET-155 | `ui_skill_<id>` của 6 kỹ năng mới | 16×16 | calling, coal_leap, ash_pull, fire_chain, memory_shade, orbit_lantern |
| ASSET-156 | `env_*` đồ của mini-boss Mỏ, Tường Tên | theo vật | `tools/pixel_art/draw_props_d1.py` |
| ASSET-157 | `env_mine_room_<phòng>` và `_front` | 640×352 (3-12: 896×512) | Tranh nền và tiền cảnh 44 phòng; `tools/pixel_art/paint_mine_rooms.py`, không có nguồn `.pxl` |
| ASSET-158 | `env_mine_solid_<loại>_<cỡ>_<tầng>`, `env_mine_waterwheel` | theo vật | Vật rắn xếp theo y; guồng nước 8 khung |
| ASSET-159 | `env_push_cart`, `env_roof_prop`, `env_door_shutter`, `_side` | theo vật | Bẫy và cửa sập |
| ASSET-160 | `env_forest_room_<phòng>` và `_front`, `env_forest_solid_*` | 640×352 (R4-12 lớn hơn) | Tranh 60 phòng Rừng Tro; `tools/pixel_art/paint_forest_rooms.py` |
| ASSET-161 | `enm_lamp_snuffer`, `enm_hollow_burner`, tư thế quỳ của trùm người | 64×64, 48×48 | Kẻ Tắt Đèn, Người Đốt Rừng Rỗng, `knee`/`relit` của các trùm Mỏ |
| ASSET-162 | `env_tavern_hall`, `env_tavern_hall_front` | 768×480 | Tranh sảnh quán 5 góc và lớp đèn chùm; `tools/pixel_art/paint_tavern.py` |

BOSS-01 (`enm_hollow_foreman_v2`) vẽ lại ở D1: da tro, vết nứt lạnh rộng dần theo pha.

## 9. Quy trình import và thay placeholder (VS-B)

**Nguyên tắc:** thay ảnh không sửa code gameplay. Code chỉ biết node `Sprite` (Sprite2D) để tô màu (lấy đà, trúng đòn, choáng) và xoay (chết); art nằm ở **node con** của nó, nên thừa hưởng màu và góc xoay.

1. **Sinh và chỉnh tay** (ngoài repo): file nguồn ở `source_art/` (mục 3). Đúng palette, canvas, chân ở hàng pixel cuối (ART_BIBLE 10.4–10.5).
2. **Xuất sheet PNG:** `<tiền tố>_<tên>_<hành động>.png`, ví dụ `enm_hollow_miner_walk.png`. Cột = frame (trái → phải, không padding); hàng = hướng: **1 hàng** (một hướng) hoặc **3 hàng theo thứ tự xuống, lên, ngang-phải**. Đặt vào thư mục của mục 3 (`assets/enemies/hollow_miner/`).
3. **Import trong Godot:** mặc định project đã đúng cho pixel art (filter Nearest, không mipmap, Lossless). Kiểm tra trong tab Import: `Compress > Mode` Lossless, `Mipmaps > Generate` tắt, `Process > Fix Alpha Border` bật. Không chỉnh filter từng node.
4. **Cắt sheet thành SpriteFrames** (từ gốc repo):
   ```
   python tools/build_sprite_frames.py the-last-hearth/assets/enemies/hollow_miner --prefix enm_hollow_miner --frame 32x32
   ```
   Ra `enm_hollow_miner_frames.tres`, animation `walk_down`, `walk_up`, `walk_side`, `attack`... với FPS/lặp theo ART_BIBLE 10.6 (`--fps attack=14` để ghi đè). Chạy lại mỗi khi sheet đổi.
5. **Gắn vào scene** (trong Godot Editor): mở scene (vd `hollow_miner.tscn`), chọn node `Sprite`, xóa `Texture` (để trống), thêm con `AnimatedSprite2D`, gán script `res://scripts/components/sprite_animator.gd` và `Sprite Frames` vừa tạo, `Offset` giống `Sprite` cũ (vd (0, −16)). `SpriteAnimator` tự đọc trạng thái (đi, lấy đà, đánh, trúng đòn, choáng, chết) và chọn animation; thiếu animation nào thì lùi về cái gần nhất (vd chưa có `windup` thì dùng `attack`, chưa có `death` thì `hurt` rồi `idle`). Lấy đà và vung được kéo giãn đúng thời gian gameplay.
6. **Ảnh tĩnh** (đạo cụ, icon, UI): đặt file mới, rồi trong Godot đổi `Texture` của node / `icon` trong `.tres` sang file mới. Hoặc dùng **FileSystem dock → Rename** đè lên file placeholder để giữ UID (đổi tên bằng Explorer sẽ làm mất tham chiếu, mục 7).
7. **Tileset:** tạo `resources/tilesets/tavern_tileset.tres` mới với terrain "Match Corners". Riêng bước này **chạm tới code dựng màn** (`tools/gen_mine_rooms.py` và cách `abandoned_mine.gd` chép ô), vì placeholder hiện chỉ có 2 ô (sàn, tường) đặt theo tọa độ; sẽ làm như một mốc riêng của VS-B, không phải code gameplay.
8. **Kiểm tra:** chạy 3 lệnh headless + `test_sprite_animator.gd`; mở game ở 1× và 2×, chụp grayscale (ART_BIBLE 10.1). Ghi `assets/CREDITS.md` (prompt nguyên văn, tham số, ngày, chỉnh tay) và `assets/ASSET_STATUS.md`.

### 9b. Lô Art Thử Nghiệm: vẽ bằng code (2026-12-23, 🧪 chờ duyệt)

Không dùng PixelLab. Lưới pixel ở `source_art/pixel/**/*.pxl` (ngoài `res://`) là nguồn; mỗi ký tự là một màu của bảng 32 màu (`.` trong suốt, `,` bóng chân, `0-9A-V` = màu #1–#32, `tools/pixel_art/palette.py`). Sửa từng pixel trong file `.pxl` rồi chạy `python3 tools/pixel_art/build_art.py` để ra PNG (và SpriteFrames qua `build_sprite_frames.py`). Các `tools/pixel_art/draw_*.py` chỉ dựng bản đầu (cần `--force` mới ghi đè). Bảng ghép duyệt: `tools/pixel_art/contact_sheet.py`. Cách dùng chi tiết: `source_art/pixel/README.md`.

Đã vẽ (lát cắt thử): ASSET-040/041 `tls_mine` (32 ô: 4 sàn + 4 trang trí + ray + đống đá + bậu + 8 đỉnh tường + 8 mặt tường có/không giằng gỗ), ASSET-042 `env_coal_vein`, ASSET-125 `env_chest` (thường/khóa × đóng/mở), ASSET-126 `env_mine_gate` (6 loại), ASSET-127 `env_puzzle_lamp` (tắt + 4 ký hiệu sáng), ASSET-128 `env_mine_cart`, ASSET-129 `env_mine_stairs` (xuống/lên), ASSET-131 `env_foreman_furnace` (thường/đỏ rực/vỡ), ASSET-115 `env_fire_altar`, ASSET-001/002 `chr_innkeeper` (idle, walk, attack, pick1–3, dodge, hurt; 84 khung), ASSET-010 `enm_hollow_miner` (idle, walk, windup, attack, stunned, hurt, death; 66 khung), ASSET-020/021/022/108 icon vũ khí, ASSET-050/052/053/054/104/105 icon nguyên liệu, ASSET-116 10 icon kỹ năng, ASSET-061 `ui_heart` (4 trạng thái), ASSET-118 `ui_warmth_bar`, ASSET-130 `vfx_attack_glint`, `vfx_fire_small` (lửa lò/Bàn Thờ 4 khung), `vfx_ash_flake`. Mọi thứ khác vẫn là placeholder.

Gắn vào game không sửa scene: `ArtSwapper` (node trong Main) phủ art mới lên placeholder khi bật **Cài đặt → Đồ họa: Mới** (Ctrl+F11 khi debug). Xem TECHNICAL_ARCHITECTURE "Đồ họa Mới / Tạm".

## 10. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-23 | 0.13 | Mục 9b Lô Art Thử Nghiệm: vẽ bằng code từ lưới `.pxl`, danh sách ASSET đã vẽ |
| 2026-12-18 | 0.12 | Mục 8.13 Lô Nhân Viên (ASSET-135…138) |
| 2026-12-12 | 0.9 | Mục 8.11 Mỏ cố định C2 (ASSET-125…129, 5 âm tạm) |
| 2026-12-12 | 0.10 | Mục 8.12 boss + mini-boss mỏ C3 (ASSET-130…134, 20 âm tạm) |
| 2026-12-11 | 0.8 | C1: mục 8.10 ASSET-115…124 (Bàn Thờ Lửa, icon kỹ năng, ô HUD, chướng ngại, hiệu ứng, hình nộm, số sát thương) |
| 2026-12-11 | 0.7 | Lô Rừng Tro: ASSET-090…114 (rừng, quái, boss, tài nguyên, Thợ Săn, sổ phòng trọ) |
| 2026-12-09 | 0.6 | VS-B chuẩn bị: mục 8 spec toàn bộ asset (ASSET-001…085, ưu tiên P1/P2/P3, prompt PixelLab nháp, ước tính lượt tạo), mục 9 quy trình import + `tools/build_sprite_frames.py` + `SpriteAnimator` |
| 2026-11-28 | 0.5 | VS-E1: 3 SFX tạm mới; placeholder lò sưởi, lửa, ánh sáng, vỉa than, Than Hồng |
| 2026-11-28 | 0.4 | VS-A: bảng SFX theo id, script SFX tạm, ghi chú import pixel font |
| 2026-11-28 | 0.3 | Thêm OFL cho font, quy định giấy phép âm thanh, quy trình art PixelLab |
| 2026-11-27 | 0.1 | Bản khởi tạo |
| 2026-11-27 | 0.2 | Chốt file nguồn art ngoài `res://`; ghi nhận quyết định chưa dùng Git LFS và điều kiện xem xét lại |
| 2026-12-24 | — | Mục 8.14 Tàn Tích C6 (ASSET-139…144) |
| 2026-12-24 | — | Mục 8.15 khu cũ v2 (ASSET-145…150) |
| 2026-12-24 | — | Mục 8.16 A10 (ASSET-151, 152) |
