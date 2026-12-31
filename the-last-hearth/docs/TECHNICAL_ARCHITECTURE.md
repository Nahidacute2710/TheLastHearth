# NAMES IN THE ASH — Kiến trúc kỹ thuật

> Phiên bản: 0.18 · Cập nhật: 2026-12-04
> Quy ước nhãn: **✅ ĐÃ CHỐT** = chủ dự án đã xác nhận · **ĐỀ XUẤT** = gợi ý, chưa duyệt · **🧪 CẦN THỬ NGHIỆM** = chốt qua playtest/mockup · **❓** = câu hỏi mở.
> Engine: Godot 4.7.2 stable · Ngôn ngữ: GDScript (static typing)

---

## 1. Nguyên tắc kiến trúc

> ✅ **ĐÃ CHỐT toàn bộ mục này (2026-11-27).**

1. **Scene là đơn vị lắp ráp.** Mỗi thực thể (player, quái, NPC, rương, ...) là một scene riêng có thể mở và chạy độc lập để thử.
2. **Composition hơn inheritance.** Hành vi dùng chung được tách thành *component* (node con) như `HealthComponent`, `HurtboxComponent`. Không xây cây kế thừa sâu.
3. **Dữ liệu tách khỏi logic.** Chỉ số vật phẩm, quái, công thức nằm trong file `Resource` (`.tres`) ở `data/`. Dữ liệu được tham chiếu bằng **ID cố định** (mục 5). Code không hard-code con số cân bằng game.
4. **"Call down, signal up".** Node cha được gọi hàm của node con. Node con chỉ phát signal lên trên. Hai hệ thống ngang hàng giao tiếp qua `EventBus`.
5. **Chỉ 4 autoload:** `EventBus`, `GameState`, `SaveManager`, `SceneRouter` (mục 3). Thêm autoload mới phải giải thích lý do và được duyệt. Không biến autoload thành "God object".
6. **Trạng thái lưu được tách khỏi node.** Dữ liệu cần lưu nằm trong các object dữ liệu thuần (`RefCounted`/`Resource`), không nằm rải rác trong node của scene.
7. **Static typing bắt buộc** cho mọi script GDScript (biến, tham số, giá trị trả về).
8. **Không viết cứng văn bản hiển thị** trong script. Dùng khóa dịch (mục 5.1).

## 2. Cấu trúc thư mục

Project Godot nằm ở `the-last-hearth/` (tương ứng `res://`). Thư mục gốc của repo chứa `CLAUDE.md` và `.gitignore`.

File nguồn art (`.aseprite`, `.psd`, `.kra`, ...) **không** nằm trong `res://` (✅ ĐÃ CHỐT, xem ASSET_GUIDELINES.md mục 3).

```
res://
├── assets/        Tài nguyên thô: sprite, tileset, âm thanh, font (xem ASSET_GUIDELINES.md)
├── scenes/        File .tscn, chia theo miền
│   ├── main/          Scene khởi động, scene gốc điều phối
│   ├── tavern/        Bản đồ quán, quầy, bếp
│   ├── dungeon/       Bản đồ dungeon, phòng, lối ra
│   ├── characters/    Player, NPC
│   ├── enemies/       Quái vật
│   ├── ui/            HUD, menu, inventory UI
│   └── interactions/  Đồ vật tương tác được: rương, bếp, cửa, vật phẩm rơi
├── scripts/       File .gd không gắn chặt vào một scene cụ thể, hoặc script của scene cùng miền
│   ├── core/          Autoload và tiện ích nền tảng (EventBus, GameState, SceneRouter)
│   ├── components/    Component tái sử dụng (Health, Hitbox, Hurtbox, Interactable)
│   ├── data/          Định nghĩa class Resource (ItemData, RecipeData, EnemyData, ...)
│   ├── player/  combat/  enemies/  tavern/  inventory/
│   ├── crafting/  quests/  dialogue/  economy/  save/
├── data/          Instance dữ liệu (.tres) tạo từ class trong scripts/data/
├── resources/     Resource dùng chung không phải dữ liệu game: Theme UI, material, gradient
├── shaders/       File .gdshader
├── localization/  File dịch (.csv / .po)
├── tests/         Kiểm thử tự động
└── docs/          Tài liệu (có .gdignore để Godot không quét)
```

**Thay đổi so với cấu trúc tham khảo ban đầu, và lý do:**

- Bỏ `scripts/systems/`: tên này quá chung chung, dễ thành nơi đổ mọi thứ. Thay bằng các thư mục theo miền đã có sẵn.
- Thêm `scripts/components/`: chứa component dùng chung giữa player, quái, NPC.
- Thêm `scripts/data/`: tách rõ *định nghĩa class* dữ liệu (code) khỏi *instance* dữ liệu (`data/*.tres`).
- Thêm `assets/audio/music` và `assets/audio/sfx`: nhạc và hiệu ứng âm thanh có thiết lập import khác nhau (loop, nén).
- Thêm `docs/.gdignore`: Godot bỏ qua thư mục tài liệu, không quét và không import.

**Quy tắc đặt script:** Script chỉ phục vụ một scene thì đặt cạnh file `.tscn` đó trong `scenes/`, ví dụ `scenes/enemies/hollow_miner.tscn` + `hollow_miner.gd`. Script tái sử dụng hoặc logic thuần thì đặt trong `scripts/`.

## 3. Autoload (Singleton) — ✅ ĐÃ CHỐT: chỉ 4 autoload

| Tên | File | Trách nhiệm | Không được làm |
|---|---|---|---|
| `EventBus` | `scripts/core/event_bus.gd` | Chỉ khai báo signal toàn cục | Chứa logic hay trạng thái |
| `GameState` | `scripts/core/game_state.gd` | Giữ dữ liệu phiên chơi: ngày, tiền, inventory, cờ tiến trình | Điều khiển node trong scene |
| `SaveManager` | `scripts/save/save_manager.gd` | Ghi/đọc file save, quản lý phiên bản save | Biết chi tiết của từng hệ thống |
| `SceneRouter` | `scripts/core/scene_router.gd` | Chuyển giữa Quán ↔ Dungeon, màn hình chuyển cảnh | Giữ dữ liệu gameplay |

Thứ tự load: `EventBus` → `GameState` → `SaveManager` → `SceneRouter`.

**SceneRouter (đã làm ở A3):** `Main` gọi `SceneRouter.start(%LevelRoot, SceneRouter.TAVERN)` một lần. `go_to(level_id, spawn_id)` fade đen → tắt xử lý `LevelRoot` trong lúc chuyển → thay level → gọi `level.place_player(spawn_id)` → fade sáng → emit `EventBus.level_changed`. Overlay fade là `CanvasLayer` (layer 100) do SceneRouter tự tạo. Danh sách level nằm trong hằng `_LEVEL_PATHS`.

> ✅ Đã đăng ký trong `project.godot` (`[autoload]`, bật Global Variable) ở mốc 1.1. Mọi thay đổi `project.godot` về sau vẫn phải giải thích lý do trước.
>
> Script autoload **không** khai báo `class_name` trùng tên autoload (Godot báo lỗi *"Class ... hides an autoload singleton"*). Autoload truy cập bằng tên toàn cục, ví dụ `EventBus.enemy_died`.

## 4. Luồng giao tiếp giữa các hệ thống

```
                    ┌────────────┐
       emit ──────▶ │  EventBus  │ ──────▶ connect
                    └────────────┘
   Player ─┐                               ┌─ HUD
   Enemy  ─┼─ (signal toàn cục: enemy_died, ├─ QuestTracker
   Stove  ─┘   item_collected, day_ended…)  └─ Audio (AudioDirector trong Main, VS-A)

   Scene nội bộ:  Parent ──gọi hàm──▶ Child
                  Parent ◀──signal──── Child

   Dữ liệu:  data/*.tres ──đọc──▶ Hệ thống ──ghi trạng thái──▶ GameState ──serialize──▶ SaveManager
```

**Khi nào dùng cái gì:**

| Tình huống | Cách làm |
|---|---|
| Đối tượng tương tác báo có player ở gần | `Interactable` emit `EventBus.interactable_available(self)`; `Interactor` của player chọn cái gần nhất và emit `EventBus.interaction_focus_changed` cho UI prompt |
| Player nhận sát thương từ quái trong cùng scene | `Hitbox` chạm `Hurtbox` → `HealthComponent.take_damage()` |
| Quái chết, HUD và nhiệm vụ cần biết | Quái emit `EventBus.enemy_died(enemy_data)` |
| Player nhặt vật phẩm | Gọi `GameState.inventory.add_item(item, qty)`; inventory emit signal `changed` |
| Chuyển từ quán xuống dungeon | `SceneRouter.go_to(SceneRouter.DUNGEON, &"entrance")`. ✅ `Main` tồn tại suốt game; `SceneRouter` chỉ thay level trong `Main/LevelRoot` |
| Tìm node khác scene | **Không** dùng đường dẫn tuyệt đối `/root/...`. Dùng signal, group hoặc truyền tham chiếu |

## 5. Mô hình dữ liệu (Resource)

> ✅ **ĐÃ CHỐT:** chỉ số và dữ liệu định nghĩa game dùng Resource `.tres`, tham chiếu bằng `id: StringName` cố định. Danh sách trường trong bảng là dự kiến.

Class định nghĩa trong `scripts/data/`, có `class_name`, extends `Resource`:

| Class | Trường chính (dự kiến) | Instance ở |
|---|---|---|
| `ItemData` | `id: StringName`, `name_key: StringName` (khóa dịch), `icon: Texture2D`, `max_stack: int`, `sell_price: int` | `data/items/` |
| `WeaponData` (extends `ItemData`) | `damage: int`, `attack_cooldown: float`, `knockback: float` | `data/items/` |
| `RecipeData` | `id`, `inputs: Array[ItemStack]`, `output: ItemData`, `cook_time: float` | `data/recipes/` |
| `EnemyData` | `id`, `max_health`, `move_speed`, `contact_damage`, `loot_table` | `data/enemies/` |
| `CustomerData` | `id`, `name_key`, `wanted_items: Array[ItemData]`, `patience: float` | `data/characters/` |

Mọi dữ liệu được tham chiếu bằng **`id` dạng `StringName` cố định** (ví dụ `&"cave_mushroom"`). File save chỉ lưu `id`, không lưu đường dẫn file. Nhờ vậy có thể đổi tên/di chuyển file `.tres` mà không làm hỏng save.

Tra cứu từ `id` sang Resource qua một `DataRegistry` (dự kiến nằm ở `scripts/core/`, quét `data/` khi khởi động). Ở MVP có thể chỉ cần một dictionary `preload` đơn giản.

### 5.1 Localization — ✅ ĐÃ CHỐT: tiếng Anh + tiếng Việt

- Mọi chuỗi hiển thị cho người chơi dùng **khóa dịch** dạng `CONSTANT_CASE`, ví dụ `UI_PROMPT_COOK`, `ITEM_CAVE_MUSHROOM_NAME`. Code gọi `tr(key)`. Với `Label`/`Button`, gán khóa vào `text` và Godot tự dịch (auto translate).
- Resource dữ liệu lưu **khóa** (`name_key`, `description_key`), không lưu chuỗi đã dịch.
- File dịch: `localization/translations.csv`, UTF-8, cột `keys,en,vi`. Godot import CSV thành file `.translation`. Ngôn ngữ dự phòng: `en`.
- ✅ Đã đăng ký ở mốc A1: `[internationalization] locale/translations` trỏ tới `translations.en.translation` và `translations.vi.translation`. Hai file này do Godot sinh khi import CSV và **được commit** cùng `translations.csv.import`.
- Ngôn ngữ khi chạy theo ngôn ngữ hệ điều hành; không có bản dịch thì dùng `en`. Bản debug có phím chuyển EN/VI (xem DECISION_LOG.md).
- Chuỗi có tham số dùng khóa định dạng, ví dụ `UI_PROMPT_FORMAT` = `[%s] %s` (phím, hành động).
- Font phải hiển thị đủ ký tự tiếng Việt (ASSET_GUIDELINES.md mục 4.3). Chuỗi tiếng Việt thường dài hơn tiếng Anh, nên UI không đặt chiều rộng cứng sát chữ.
- Chuỗi debug/log (`print`, `push_error`) không cần dịch.
- Chưa làm ở giai đoạn này: dịch toàn bộ nội dung, menu chọn ngôn ngữ (Vertical Slice).

## 6. Hệ thống lưu/tải

> ✅ **ĐÃ CHỐT:** JSON, có `save_version`, ghi file tạm trước rồi mới thay thế file save chính.

- **Định dạng:** JSON, ghi vào `user://saves/slot_<n>.json`.
- **Lý do không dùng `ResourceSaver`/`.tres` cho save:** file `.tres` có thể chứa script nhúng, và việc load một file save do người khác chia sẻ có thể thực thi code. JSON an toàn hơn, dễ đọc khi debug và dễ migrate.
- **Cấu trúc (đã làm ở D1, `scripts/save/save_manager.gd`):**
  ```json
  {
    "save_version": 1,
    "game_version": "0.1.0",
    "timestamp": "2026-11-28T10:00:00",
    "game_state": {
      "day": 2, "gold": 15, "equipped_weapon": "rusty_pickaxe",
      "stash": [ { "id": "cave_mushroom", "count": 3 } ],
      "customer_served_day": { "weary_traveler": 2 },
      "max_health_buff": 0, "hearth_level": 2, "hearth_letters": ["LETTER_HEARTH_2"],
      "weapon_levels": { "rusty_pickaxe": 1 },
      "owned_weapons": ["rusty_pickaxe", "kitchen_cleaver"]
    }
  }
  ```
- Trường thêm sau D1 đều **không bắt buộc** (save cũ vẫn đọc được, `save_version` giữ 1): `hearth_*` (VS-E1), `ember_trade_*` (L0, bỏ ở S0: vẫn được chấp nhận nhưng bị bỏ qua), `play_time` (S5: số giây, không phải số = save hỏng, thiếu = 0), `quests` (S3: id nhiệm vụ → 0/1/2; id lạ bị bỏ; không phải Dictionary số = save hỏng), `affinity` (S2: id khách → điểm), `forge_discount_percent` (S2), `story_flags` (S1: mảng chuỗi; phần tử không phải chuỗi = save hỏng), `weapon_levels` (S0: id vũ khí → cấp rèn 1–3; thiếu = chưa rèn; giá trị bị kẹp, id lạ bị bỏ; không phải Dictionary số = save hỏng), `owned_weapons` (L3; thiếu thì vũ khí đang mang là vũ khí duy nhất đã sở hữu), `foreman_defeated` (L4), `food_buff` (L5: id món đang có hiệu lực, "" = không; save cũ có `max_health_buff` > 0 mà thiếu trường này thì tải thành Súp Nấm; id lạ = save hỏng).
- Save cũ (trước VS-A) có trường `"settings": { "locale": ... }`: chỉ được đọc một lần để chuyển ngôn ngữ sang `settings.cfg`, file save không bị sửa.
- Chỉ tự lưu khi đang ở quán (`EventBus.autosave_requested`: về từ mỏ, sau khi giao món). Không lưu túi và vị trí player.
- File không đọc được (JSON sai, rỗng, thiếu trường, `save_version` khác): từ D7 lùi về bản dự phòng (mục 6.31); file hỏng đổi tên thành `slot_1.json.bak`, menu hiện một dòng (`SaveManager.last_error_key`).
- Mỗi hệ thống cần lưu có cặp hàm `to_dict() -> Dictionary` và `from_dict(data: Dictionary) -> void`.
- `save_version` tăng mỗi khi cấu trúc thay đổi. **C1 (2026-12-11): `save_version` = 2**, không migrate (chủ dự án cho phép phá save cũ). Save có phiên bản thấp hơn bị chuyển sang `slot_1.v<N>.json` (bản sao, giữ bản mới nhất mỗi phiên bản), menu hiện dòng `MENU_SAVE_OUTDATED` ("phiên bản cũ, hãy chơi mới") và không có Tiếp tục. Phiên bản cao hơn vẫn là `.bak` + `MENU_ERROR_SAVE_VERSION`.
- Ghi an toàn: ghi vào file tạm `.tmp` trước, xong mới đổi tên đè lên file cũ, để tránh hỏng save khi game crash giữa chừng. Hành vi đổi tên đè file trên Windows: `DirAccess.rename_absolute` đè file đích; test headless chạy trên Linux, cần chủ dự án xác nhận trên Windows khi chơi thử.

## 6.1 Cài đặt người chơi (✅ VS-A, 2026-11-28)

- File riêng `user://settings.cfg` (ConfigFile), không nằm trong save ván chơi. Chơi mới không đổi cài đặt.
- Nội dung: ngôn ngữ, âm lượng 3 bus (Master/Music/SFX, tuyến tính 0..1, 0 = tắt), toàn màn hình, hiện gợi ý (S4, `general/show_hints`), phím đã đổi của 8 action gameplay (`pause` cố định).
- Lớp dữ liệu `GameSettings` (`scripts/save/game_settings.gd`, RefCounted); `SaveManager` đọc/ghi và áp dụng (`load_settings`, `set_locale`, `set_volume`, `set_fullscreen`, `rebind_action`, `reset_key_bindings`). Không thêm autoload.
- File hỏng hoặc giá trị sai: dùng mặc định cho phần sai, không crash.
- Toàn màn hình dùng `Window.MODE_FULLSCREEN`; integer scaling giữ nguyên (1080p → 3×, 1366×768 → 2× có viền).

## 6.2 Âm thanh (✅ VS-A)

- Từ lô D5 xem mục 6.26 (bus, số luồng phát, nhạc, tiếng nền).
- Hệ thống phát âm bằng `EventBus.sfx_requested.emit(&"<id>")`; mọi `BaseButton` tự phát `ui_click`.
- Bảng id → file: `SfxLibrary` (`data/audio/sfx_library.tres`). Thay âm thật chỉ cần đổi file trong bảng, không sửa code. Id lạ chỉ cảnh báo một lần.

## 6.3 Theme UI (✅ VS-A)

- `resources/ui/main_theme.tres` gán toàn project qua `gui/theme/custom`. Font chính `fnt_main.tres` (Galmuri11, 12 px), HUD `fnt_hud.tres` (Galmuri9, 10 px), `spacing_top` chừa chỗ dấu chữ hoa.
- UI dùng `theme_type_variation` (HudLabel, HudGoldLabel, TitleLabel, ErrorLabel, SlotCountLabel, CompactButton), không dùng LabelSettings hay `font_size` riêng.
- Chỉ dùng cỡ gốc của font (hoặc bội nguyên), không phóng lẻ.

## 6.4 Ngọn Lửa Gốc (✅ VS-E1)

- Dữ liệu: `HearthTable` (`scripts/data/hearth_table.gd`) chứa mảng `HearthLevelData` (giá vàng, giá Than Hồng, khóa dịch mở khóa, khóa dịch đoạn thư, hiệu ứng cộng thêm). Instance `data/hearth/hearth_levels.tres`. Hiệu ứng của cấp N áp dụng cho mọi cấp trên N.
- Trạng thái trong `GameState`: `hearth_level`, `hearth_letters`. `kindle_hearth(free)` trừ vàng và Than Hồng trong kho, phát `EventBus.hearth_level_changed` và `EventBus.hearth_kindled`, rồi yêu cầu tự lưu. `get_kindle_block()` trả lý do không nhóm được.
- Hệ thống đọc hiệu ứng qua `GameState`: bếp (`get_cook_batch_size`, `get_cook_time_factor`), khách (`get_customer_slots`, biến `seat` trong `scenes/tavern/customer.gd`), player (`get_hearth_max_health_bonus`, `get_dodge_distance_factor`).
- Lò sưởi `HearthFlame` (`scenes/tavern/hearth_flame.tscn`) phát `EventBus.hearth_panel_requested`; `HearthPanel` trong `Main/UILayer` mở panel. Lúc lên cấp, `HearthFlame` phát âm, thông báo và làm lửa bùng lên.
- Vỉa than `OreVein` (`scenes/dungeon/ore_vein.tscn`): StaticBody2D, hurtbox riêng trên layer EnemyHurtbox, không phải quái. Từ L1, chỗ vỉa nằm trong phòng mẫu; `abandoned_mine.gd` chọn vỉa (mục 6.5).
- L0 có đổi vàng lấy Than Hồng ở panel lò sưởi; **đã bỏ ở S0**, thay bằng Lò Rèn (mục 6.6).
- Mô phỏng kinh tế: `scripts/debug/economy_sim.gd`, test `tests/test_economy.gd`, báo cáo `tests/economy_report.gd`. Từ L1, mô phỏng lấy trung bình nội dung của 400 bố cục mỏ (seed 1–400).

## 6.5 Mỏ ghép ngẫu nhiên và AI quái (✅ L1, 2026-12-04)

> Từ C2 (2026-12-12) mỏ dùng tầng cố định (mục 6.17); ghép ngẫu nhiên chỉ còn cho Rừng Tro.

- `MineLayout` (`scripts/core/mine_layout.gd`): dữ liệu thuần (không node) của một bố cục: ô lưới, phòng mẫu, cặp phòng nối cửa, độ sâu. `generate(seed, pool_size, min_rooms, max_rooms)`: cùng seed ra cùng bố cục. Test chạy trên nhiều seed.
- Phòng mẫu: scene `scenes/dungeon/rooms/mine_room_<id>.tscn`, gốc `MineRoom` (`scenes/dungeon/mine_room.gd`, `room_id`, `coal_rich`), con `Floor`, `Walls` (TileMapLayer), `Entities` (pickup, `OreVein`, quái). Kích thước 24×16 tile; vùng cửa bên trong phải để trống. Tạo lần đầu bằng `tools/gen_mine_rooms.py` (sơ đồ ASCII); sau đó file `.tscn` là nguồn chính (chạy lại script sẽ ghi đè chỉnh sửa trong editor).
- `AbandonedMine.build(seed)` (`scenes/dungeon/abandoned_mine.gd`): chép tile của từng phòng vào `%Floor`/`%Walls` của level (lệch theo ô lưới), chuyển entity sang `%Entities` (gắn meta `room_index`), mở cửa giữa các phòng nối, lấp đá ô trống, chọn vỉa, rồi bake navigation. `static var next_seed` (test, phím debug Ctrl+F2 dùng `last_seed`). `rooms` lưu `{id, rect, coal_rich, depth}`; `layout.deepest_room()` cho phòng boss (L4).
- Navigation: `%Navigation` (NavigationRegion2D). Polygon bake lúc chạy bằng `NavigationServer2D.bake_from_source_geometry_data`: mỗi phòng là vùng đi được, tường (gộp theo hàng) và vỉa là vật cản, `agent_radius` 6.
- `Enemy` (`scripts/enemies/enemy.gd`, kế thừa 1 tầng): trạng thái chung `IDLE, CHASE, WINDUP, ATTACK, RECOVER, HURT, DEAD, SEARCH, RETURN, STUNNED`; tầm nhìn bằng raycast `PhysicsRayQueryParameters2D` trên layer World (1) từ ngang mắt (y −8); đi bằng `NavigationAgent2D` `%Agent`, nơi không có navigation thì đi thẳng. Lớp con chỉ viết đòn đánh: `_start_attack_from_chase()`, `_process_attack()`, `_cancel_attack()`, có thể ghi đè `_process_chase()`, `_after_move()`. Thông số mới trong `EnemyData`: `lose_sight_time`, `search_time`.
- **L2:** `_begin_windup()` vào WINDUP và phát `EnemyData.windup_sfx`; `_flinches()` (mặc định: không có `super_armor` hoặc đang STUNNED) quyết định bị ngắt + đẩy lùi khi trúng đòn; đang STUNNED thì nhân `stunned_damage_factor`. Quái mới ở `scenes/enemies/`: `AshBat` + `AshBatFlock` (Node2D sinh 3–4 dơi lúc vào cây, `expected_count()` cho mô phỏng), `HollowThrower` (`%AimLine`), `ThrownRock` (Node2D + `HitboxComponent`, raycast World mỗi bước, không cần layer mới), `CoalBeetle` (`%ChargeLine`, va tường lúc húc → STUNNED). Thân lao/húc dùng `HitboxComponent` `%BodyHitbox` bật trong lúc đánh.
- **L3 (vũ khí):** `PlayerAttack` có `begin_charge()` / `release_charge(direction)` / `cancel_charge()`; `Player` gọi chúng khi nhấn/thả action `attack` (`attack_towards()` vẫn là đòn thường ngay, dùng trong test). Hitbox co giãn theo `WeaponData.reach`/`hit_radius` (scale đều Area2D, bán kính gốc 11). `HitboxComponent.mining_damage` dùng cho hurtbox có `takes_mining_damage` (vỉa than). `ChargeIndicator` (Node2D vẽ bằng `_draw`) trên đầu player. `GameState.owned_weapons` + `buy_weapon()`; `EventBus.weapon_rack_requested(weapons)` mở `WeaponPanel` (UILayer, dừng game như HearthPanel).
- **L4 (boss):** `MineLayout.generate(..., with_boss = true)` gắn phòng `BOSS_TEMPLATE` (−2) sau cùng, `boss_room` là chỉ số của nó. `AbandonedMine._setup_boss()` đặt `HollowForeman.arena` (Rect2 toàn cục của phòng, thu vào 24 px) và `BossGate` ở cửa. `HollowForeman` (kế thừa `Enemy`, dữ liệu `BossData extends EnemyData`) ghi đè `can_see_target()` = player trong arena; `GroundMarker` (Node2D `_draw`) vẽ vòng báo trước. HUD: `BossBar` nghe `EventBus.boss_fight_started / boss_health_changed / boss_fight_ended`. Phần thưởng: `GameState.record_foreman_kill(letter_key)` (đặt `foreman_defeated`, thêm đoạn thư, phát `EventBus.foreman_defeated(first)`); save thêm `foreman_defeated` (không bắt buộc).
- **L5 (món và khách):** `ItemData` có nhóm "Food buff" (`buff_max_health`, `buff_damage`, `buff_speed_percent`, `buff_dodge_cooldown_percent`, `buff_regen_interval`, `is_food()`, `get_buff_text()`). `GameState.food_buff` + `get_food_*()` được `Player` (tốc độ, hồi né, hồi máu trong mỏ) và `PlayerAttack` (sát thương) đọc; `max_health_buff` vẫn giữ, đồng bộ theo món. `EventBus.food_buff_changed(item)` cho HUD (`%FoodIcon`), `EventBus.cook_panel_requested(stove)` cho `CookPanel` (UILayer của Main). Bếp: `recipes: Array[RecipeData]`, `cook(recipe) -> bool`, `get_batch_size(recipe)`. `RecipeData.requires_foreman` + `is_unlocked()`. Khách: `CustomerData.min_hearth_level`, `prompt_key`; node `OldMiner`, `AshCourier` trong `tavern_main_hall.tscn`.

## 6.6 Lò Rèn (✅ S0, 2026-12-04)

- Dữ liệu: `WeaponUpgrade` (`scripts/data/weapon_upgrade.gd`: giá vàng, giá than, cấp lửa tối thiểu, khóa dịch mô tả, các bonus cộng thêm, `cooldown_factor` nhân). `WeaponData.upgrades` (3 sub-resource trong `.tres` của vũ khí), `crit_chance` (gốc 0), `crit_multiplier` (2), `get_upgrade(level)`, `max_forge_level()`.
- Trạng thái: `GameState.weapon_levels: Dictionary[StringName, int]`. `get_upgrade_block(weapon)` trả lý do (`UPGRADE_NOT_OWNED`, `UPGRADE_MAX_LEVEL`, `UPGRADE_NEED_HEARTH`, `UPGRADE_NEED_GOLD`, `UPGRADE_NEED_EMBER`); `upgrade_weapon(weapon, free)` trừ vàng + than trong kho, phát `EventBus.weapon_upgraded`, tự lưu.
- Combat đọc `GameState.get_active_weapon()`: bản sao đã cộng nâng cấp (`forged_weapon(weapon, level)`, có cache), hoặc chính resource khi chưa rèn. `equipped_weapon` vẫn là resource gốc (giá vũ khí, save, so sánh). `forged_weapon` nằm trong `GameState` chứ không trong `WeaponData` vì script nhắc tới class của chính nó bị rò resource lúc thoát.
- `PlayerAttack._swing` tung chí mạng bằng `crit_rng` (test gieo seed được), `last_swing_crit`.
- Scene: `scenes/interactions/forge.tscn` (phát `EventBus.forge_panel_requested(weapons)`), `scenes/ui/forge_panel.tscn` trong `Main/UILayer`. Panel nghe `gold_changed`, `weapon_upgraded`, `GameState.stash.changed`.

## 6.7 Hội thoại (✅ S1, 2026-12-04)

- Dữ liệu: `DialogueData` (`id`, `lines`), `DialogueLine` (`speaker_key`, `text_key`, `choices`, `next`: -1 = dòng sau, -2 = hết, `set_flag`), `DialogueChoice` (`text_key`, `action`, `next`: -1 = hết, `set_flag`, `requires_flag`, `hidden_by_flag`) trong `scripts/data/`. Instance ở `data/dialogue/`.
- Mở: `EventBus.dialogue_requested(dialogue, args, on_action)`. `args` điền `{tên}` trong chữ (`String.format`) và có thể có `"disabled_actions"`. `on_action` (Callable, có thể rỗng) nhận action của lựa chọn; Callable của node đã free thì bỏ qua (`is_valid`). Đóng: `EventBus.dialogue_finished(id, skipped)`.
- `DialogueBox` (`scenes/ui/dialogue_box.tscn`, trong `Main/UILayer`): dừng game, `PROCESS_MODE_ALWAYS`, xử lý trong `_input` (Esc đóng và nuốt phím nên menu tạm dừng không mở). Truy cập cho test: `reveal`, `advance`, `choose(i)`, `skip`, `get_text`, `get_speaker_text`, `get_choice_count`, `is_choice_enabled`.
- Cờ: `GameState.story_flags`, `has_flag`, `set_flag`. Khách: `CustomerData.dialogue`; `customer.gd` gửi `{dish, have, price}` và tắt action `serve` khi kho không có món; `serve()` dùng chung cho test.

## 6.8 Thân thiết với khách (✅ S2, 2026-12-04)

- Dữ liệu: `CustomerData.favorite_points`, `other_points`, `other_pay_percent`, `milestones: Array[AffinityMilestone]` (`points`, `dialogue`, `reward_item`/`reward_count`, `reward_gold`, `forge_discount_percent`).
- `GameState.affinity`, `add_affinity(customer, points)` (trao quà mốc mới, đặt cờ `bond_<id>_<n>`, phát `EventBus.affinity_changed`), `get_bond_level`, `get_unseen_bond`, `bond_flag(id, i, seen)`, `forge_discount_percent` + `get_upgrade_gold_cost(upgrade)` (lò rèn dùng).
- `customer.gd`: `serve()`, `serve_other()`, `get_other_dish()`, `get_dialogue_args()`, `open_bond_dialogue()`. Sau khi đưa món từ hội thoại, nối một lần `EventBus.dialogue_finished` (CONNECT_ONE_SHOT) để mở đoạn mốc bằng `call_deferred`; node khách bị free thì kết nối tự mất.

## 6.9 Nhiệm vụ (✅ S3, 2026-12-04)

- Dữ liệu: `QuestData` (`scripts/data/quest_data.gd`, enum `State { NONE, ACTIVE, DONE }`, `item`, `reward_gold`, `reward_affinity`, `letter_key`), danh sách `QuestBook.QUEST_PATHS` (mọi file trong `data/quests/` phải có mặt, test kiểm tra).
- `GameState.quest_states`, `get_quest_state`, `get_quests(state)`, `has_quest_item` (túi hoặc kho), `start_quest`, `complete_quest` (lấy vật phẩm, vàng, đoạn thư vào `hearth_letters`, cờ, `EventBus.quest_changed`, tự lưu). Điểm thân thiết do `customer.gd` cộng (tránh `QuestData` ↔ `CustomerData` tham chiếu vòng).
- Mỏ: `AbandonedMine._place_quest_items(seed)` sau khi chọn vỉa; phòng chọn bằng RNG theo seed (bỏ phòng 0 và `layout.boss_room`); `_free_spot(rect)` lấy ô sàn có khối 3×3 không tường gần giữa phòng. `get_quest_pickups()` cho test/debug.
- Sổ nhiệm vụ: `InventoryPanel.get_quest_log_text()`.

## 6.10 Mở đầu và gợi ý lần đầu (✅ S4, 2026-12-04)

- `Main.start_new_game(with_intro)`; nút Chơi mới nối `start_new_game.bind(true)`. `play_intro()` phát `data/dialogue/intro.tres` qua `EventBus.dialogue_requested`; `Main` nghe `dialogue_finished` (id `intro`) → `GameState.mark_intro_seen(true)` (cờ `intro_seen`, `hearth_lit`, thêm `LETTER_INTRO` đầu `hearth_letters`) → lưu.
- `GameState.set_flag` phát `EventBus.story_flag_set` lần đầu đặt cờ. `HearthFlame` tối khi `!GameState.is_hearth_lit()` (cờ `hearth_lit` hoặc cấp lửa > 1), bùng lửa + tiếng khi cờ được đặt.
- `HintBanner` (`scenes/ui/hint_banner.tscn`, trong `Main/UILayer`, chạy cả khi dừng game để tự ẩn): hàng đợi id, cờ `hint_<id>`, nghe `level_changed`, `weapon_equipped`, `items_stored`, `enemy_died`, `player_health_changed`, `gold_changed`, `bag.changed`, `stash.changed`. Danh sách id: `GameState.HINT_IDS`. Tên phím: `HintBanner.key_label(action)` (`GameSettings.describe_event`).
- `from_dict`: save chưa có `intro_seen` → đặt cờ mở đầu + mọi cờ gợi ý (người chơi cũ).

## 6.11 Giờ chơi và hết bản demo (✅ S5, 2026-12-04)

- `GameState.play_time` (float giây, `to_dict` làm tròn 0,1). Node `Main/PlayClock` (`scenes/main/play_clock.gd`, chạy cả khi dừng) cộng `delta` khi `SceneRouter.current_level_id != ""` và menu tạm dừng / cài đặt không mở. `GameState.format_play_time(seconds)`.
- `PauseMenu.refresh_play_time()` khi mở.
- `DemoEndScreen` (`scenes/ui/demo_end_screen.tscn`, trong `Main/UILayer` trước `PauseMenu`): mỗi khung hình (chạy cả khi dừng) nếu chưa mở, game không dừng, không chuyển cảnh, đang ở quán và `GameState.should_show_demo_end()` (hạ Quản Đốc, lửa ≥ `DEMO_END_HEARTH_LEVEL` = 4, chưa có cờ `demo_end_seen`) thì mở: đặt cờ, dừng game, lưu. Kiểm tra bằng polling để không đè lên panel đang mở.

## 6.12 Khu thám hiểm và bảng bản đồ (R0, 2026-12-11)
- `AreaData` (`scripts/data/area_data.gd`, instance ở `data/areas/`): `id`, khóa tên/mô tả, `level_id` của SceneRouter, `unlocked_from_start`, `locked_hint_key`, `pack_ember_coal`.
- `GameState.unlocked_areas` (save: `"unlocked_areas"`, thêm trường không đổi `save_version`; save cũ có `foreman_defeated` tự mở rừng). `unlock_area()` phát `EventBus.area_unlocked`.
- Một khu chọn được khi đã mở và `SceneRouter.has_level(level_id)`. `SceneRouter.is_expedition(id)` = mọi level trừ quán: GameState (cất túi, sang ngày), HintBanner, hồi máu của món ăn dùng hàm này thay cho so sánh với `DUNGEON`.
- `MapBoard` (Interactable) phát `EventBus.map_board_requested(areas)`; `MapPanel` (UI trong Main) tạm dừng game, chọn khu → `GameState.pack_for_area()` → `SceneRouter.go_to(level_id, &"entrance")`.

## 6.13 Rừng Tro (R1, 2026-12-11)
- `RoomDungeon` (`scripts/core/room_dungeon.gd`, extends `Level`): ghép phòng theo `MineLayout`, mở cửa, lấp ô trống, phòng boss (`Enemy` có thuộc tính `arena`) + `BossGate`, đồ nhiệm vụ (`QuestData.area_level_id` khớp `area_level_id` của level), navigation. Lớp con: `_take_seed()`, `_remember_seed()`, `_choose_resources()`, `_nav_obstacles()`, `_after_build()`. `AbandonedMine` và `AshForest` kế thừa; mỗi lớp có `static next_seed/last_seed/start_at_boss_gate` riêng.
- `AshFog` (Node2D, `z_index` tuyệt đối 3): một hình chữ nhật phủ cả layout với shader `ash_fog.gdshader` (vị trí player, bán kính, tối đa 16 phòng sáng, 4 nguồn sáng tròn). Logic sáng/tối ở `is_point_lit()` (test được không cần render). Mỗi frame: quái ngoài vùng sáng `visible = false`; quái `is_telegraphing()` hiện với `z_index` 4. Quy ước: mọi báo đòn và vật bay của quái rừng có `z_index` ≥ 4.
- `Lantern` (StaticBody2D, `z_index` 4): phát `lit`; `AshForest` nối `lit` → `AshFog.light_room(rect phòng)`.
- `ForestDebugTools` (node trong Main): phím Alt+F; `DebugTools` bỏ qua phím có Alt.

## 6.15 Phòng trọ và khách theo khu vực (R5, 2026-12-11)
- `InnBook` (`scripts/tavern/inn_book.gd`, RefCounted, không phụ thuộc node): mảng phòng `{guest, state}` với `EMPTY/BOOKED/BREAKFAST`. `GameState.inn` sở hữu; `kindle_hearth` gọi `_sync_inn_rooms()` theo `HearthTable.inn_rooms(level)`; `advance_day()` gọi `_settle_inn()` trước khi phát `day_changed`. Save: trường `inn_rooms` (mảng), kiểm tra kiểu trong `SaveManager`.
- `CustomerDB` (`scripts/data/customer_db.gd`) tra `CustomerData` theo id (phòng trọ chỉ lưu id). `CustomerData.requires_area` / `breakfast_item`; `Customer` làm mới khi `EventBus.area_unlocked`.
- Chuỗi nhiệm vụ: `QuestData.next_quest` + `requires_area`; `Customer.get_current_quest()` đi theo chuỗi, đặt cờ `quest_<id>_offered/_available` để hội thoại hiện lựa chọn đúng.
- Cấp lửa tối đa theo khu vực: `HearthTable.offered_max_level(is_open)`, `GameState.get_hearth_level_cap()`.

## 6.14 Nội dung rừng: quái, tài nguyên, boss (R2–R4, 2026-12-11)
- Quái rừng (`AshWolf` + `AshWolfPack`, `HollowRoot`, `AshWisp`) kế thừa `Enemy`, dữ liệu trong `EnemyData`. `HitboxComponent.is_blast` (vụ nổ) bị giảm bởi `HurtboxComponent.blast_reduction` (đặt từ buff món ăn ở `Player`).
- Sát thương theo vật: `HurtboxComponent.takes_mining_damage` (vỉa than) / `takes_chopping_damage` (thân cây đổ); `HitboxComponent.mining_damage` / `chopping_damage`; `WeaponData.get_chopping_damage()` (-1 = bằng sát thương đào). Thân cây đổ dùng lại `OreVein` (âm thanh là export).
- Chuỗi đòn: `WeaponData.combo_every/combo_window/combo_damage_bonus/combo_knockback_bonus`, đếm trong `PlayerAttack` (`last_swing_combo`, `get_chain_count()`).
- Nội dung gắn khu: `ItemData.requires_area` (vũ khí) và `RecipeData.requires_area` chỉ hiện khi khu đã mở (`GameState.is_area_id_unlocked()`, `offered_weapons()`, `CookingStation.get_offered_recipes()`); `WeaponRack` dựng lại khi `EventBus.area_unlocked`.
- Boss: `AshAntler extends HollowForeman`. Hàm móc của `HollowForeman`: `_setup_slam_shape()`, `_show_slam_telegraph()`, `_enter_phase2()`, `_prepare_minion()`, `_record_kill()`. Âm thanh và câu thông báo boss ở `BossData` (`*_sfx`, `first_kill_toast_key`, `kill_toast_key`), `slam_arc_degrees` (360 = vòng tròn). `GroundMarker.show_sector()`. `AshFog.set_light()` cho ánh gạc, `thickness_factor` cho pha 2. Lưu `antler_defeated` (+ `EventBus.antler_defeated`).

## 6.16 Lõi chiến đấu cải tổ (C1, 2026-12-11)

- **Combo:** `AttackStep` (Resource: lấy đà / trúng / thu, tầm, bán kính, đẩy, phá giáp...) và `WeaponData.combo` / `charge_*`; `PlayerAttack` chạy từng bước (`Phase`), nhớ bấm sớm, nối theo `chain_window` hoặc nhịp (`rhythm_min/max`). Trạng thái lên quái qua `HitEffects` (RefCounted) gắn ở `HitboxComponent.effects` → `HurtboxComponent.effects_received` → `Enemy` (mất giáp, choáng, khựng qua giáp). Đánh lén: `HitboxComponent.damage_modifier` (Callable).
- **Đặc biệt vũ khí:** `WeaponSpecial` (Node2D con của `PlayerAttack`, tạo theo `WeaponData.special_id` từ bảng `PlayerAttack.SPECIALS`). Đặc biệt có vùng riêng (dao bay, sóng nện, xoay) dùng `CombatArea` (`scripts/combat/combat_area.gd`: vòng dò hurtbox quái, đánh bằng tay mỗi nhịp, bắn rơi đạn trong nhóm `enemy_projectile` có `shoot_down()`), báo trúng qua `PlayerAttack.report_special_hit` để có cùng phản hồi.
- **Kỹ năng:** `SkillData` (`data/skills/*.tres`, liệt kê trong `SkillDB`) + `SkillLoadout` (RefCounted, logic thuần: mở, ô, Hơi Ấm) giữ trong `GameState.skills`. `GameState` đổi thay đổi thành `EventBus.warmth_changed / skills_changed`, nạp Hơi Ấm đầu chuyến ở `_on_level_changed`, cộng khi `enemy_died` / `fire_lit`. Node `Player/%Skills` (`PlayerSkills`) giữ một `SkillAction` cho mỗi ô có kỹ năng, kiểm hồi chiêu và Hơi Ấm, phát `EventBus.skill_used / skill_failed` cho HUD (`HUD/%SkillHud`). Bàn Thờ Lửa → `EventBus.skill_altar_requested` → `SkillAltarPanel` (UILayer, dừng game).
- **Né sát đòn:** `HurtboxComponent.start_invulnerability(duration, evading = true)` khi né: hurtbox vẫn "thấy được" nên đòn chạm vào bị từ chối và phát `evaded(source)`; đòn đó coi như đã dùng (không trúng sau khi hết né). Bất tử khi bị đánh vẫn tắt hurtbox như cũ.
- **Đỡ đòn:** `HurtboxComponent.guard` (Callable) được hỏi trước khi nhận đòn; trả true = chặn.
- Save v2 thêm trường không bắt buộc `"skills": {"unlocked": [id...], "equipped": {"move"|"combat"|"spell": id}}`; id lạ bị bỏ; Hơi Ấm không lưu.
- 4 action mới (mục 8): `special`, `skill_move`, `skill_combat`, `skill_spell`.
- **Phòng thử nghiệm (C1.6, debug):** `scenes/dungeon/test_room.tscn` (`TestRoom extends Level`, id `SceneRouter.TEST_ROOM`), dựng ô bằng code trong `_build_tiles()` trước `super._ready()`. `SceneRouter.is_expedition()` coi nó như chuyến đi (Hơi Ấm, HUD) nhưng `GameState` bỏ qua khi rời phòng (không sang ngày, không cất túi). `DebugTools.handle_debug_key(KEY_QUOTELEFT, ...)` mở phòng. `TrainingDummy extends Enemy` (không nhìn, không đánh). `DamageNumber` chỉ được tạo bởi `TestRoom` (nghe `hurt` của mọi quái thêm vào `_entities`). `SkillHud.get_special_state()` đọc `WeaponSpecial.get_cooldown_ratio()` mỗi frame.
- **Phím debug và editor Godot 4.7 (2026-12-12):** game chạy từ editor nhận `scene:setup_scene` và tự gửi "dừng" cho editor khi bấm phím Stop (F8); khi chạy nhúng trong tab Game, F9 (tạm dừng) và F10 (khung kế) cũng bị game chuyển về editor (`scene/debugger/scene_debugger.cpp`). Shortcut so modifier chính xác (`InputEventKey::is_match`), nên Shift/Ctrl/Alt+F không bị bắt. Quy ước: **không dùng F5–F12 trơn** cho phím debug; test `test_debug_keys_avoid_editor_shortcuts` giữ quy ước.
- **Bộ nhớ bấm đòn đặc biệt:** `PlayerAttack.press_special` lúc STARTUP/ACTIVE ghi nhận `WeaponData.special_buffer` giây; khi bước chuyển sang RECOVERY mà còn hạn thì `_fire_buffered_special()` hỏi `special_gate` (Player: trạng thái NORMAL, không đang dùng kỹ năng) rồi gọi `press_special` với hướng lúc bấm.
- **Bot phòng thử nghiệm:** `tests/bot/test_room_bot.gd` (SceneTree), vào bằng phím ` rồi chỉ dùng input: 4 vũ khí × 7 loại quái + hình nộm, combo, đặc biệt, kỹ năng ngẫu nhiên; trượt khi có ERROR, vũ khí nào không hạ được quái, hoặc Bổ Giáp không mở giáp hình nộm.

## 6.17 Mỏ cố định (C2, 2026-12-12)
- **Dữ liệu tầng:** `FloorData` (`scripts/data/floor_data.gd`: number, rooms, links, entrance, stairs_down, variants, `key_sources`), `RoomData` (id, cell, scene, name_key, is_boss, is_secret), `FloorLink` (a, b, kind OPEN/ONE_WAY/KEY_GATE/FLAG_GATE/SKILL, key, obstacle, main; cờ mở `link_<a>_<b>`). Instance ở `data/floors/mine_floor_N.tres`, phòng ở `scenes/dungeon/mine/floor_N/`, cả hai sinh bằng `tools/gen_mine_floors.py`.
- **`AbandonedMine`** vẫn kế thừa `RoomDungeon`; `RoomDungeon` có thêm hàm ảo `_make_layout(seed)`, `_room_scene(index)`, `is_room_reachable(index)`. `MineLayout.from_floor()` biến `FloorData` thành bố cục (rừng vẫn dùng ghép ngẫu nhiên). Lối không mở được lấp bằng `FloorGate` hoặc chướng ngại kỹ năng ở ranh giới hai phòng; mở xong thì nướng lại navigation.
- **Đổi tầng:** `MineTravel.next_floor` (class riêng để tránh vòng preload phòng → cầu thang → mỏ) + `SceneRouter.go_to(DUNGEON, spawn)`; điểm xuất hiện `entrance`, `lift`, `from_below`.
- **Cờ thế giới:** `WorldFlags` (`scripts/world/world_flags.gd`, signal `changed`) ở `GameState.world`; save khóa `"world_flags"` (thiếu thì rỗng, nên `save_version` vẫn 2). `GameState.session_serial` tăng mỗi lần xóa phiên (chơi mới/tải).
- **Sổ Ký Ức (C4.3):** `StoryBook` / `StoryEntryData` (`data/story/story_book.tres`, id = cờ thế giới), `MemoryBookStand` (WorldProp trong quán), `MemoryBookPanel` (dựng bằng code), signal `memory_book_requested`, cờ lấp lánh `new_story`, `SkillData.memory_key`.
- **Rừng cố định và boss rừng (C5):** `FixedDungeon` (`scripts/core/fixed_dungeon.gd`) là khung chung cho `AbandonedMine` và `AshForest` (tầng từ `data/floors/`, sinh bằng `tools/gen_mine_floors.py` / `tools/gen_forest_floors.py`; tham số tầng giới hạn tầng được ghi). Mini-boss rừng ở `scenes/enemies/minibosses/` (`AshAlpha` + `PackRing`, `ElderRoot` + `HeartRoot` + `RootLine`, `MotherWisp` + `WispSpark`). Lão Gạc Tro `AshAntler` (kế thừa `BossEnemy`, dữ liệu `AntlerData`) dựng sân `AntlerArena` (đèn lồng, `DeadTree`) và `FireRing`. `AshFog.MAX_LIGHTS` = 10 (shader cùng số). `GameState.freeze_warmth()` + `EventBus.warmth_frozen`.
- **Lời Thì Thầm (C4.2):** `RunModifiers` (thuần, ở `GameState.blessings`, không lưu) giữ lời của chuyến; Player, vũ khí, kỹ năng, sương, vỉa than hỏi các hàm của nó. `BlessingZone` (vòng nóng / vệt tro), `RevealOutline`, `HealthComponent.last_stand`. Signal `blessing_altar_requested`, `blessing_taken`, `blessings_cleared`.
- **Mở khóa dần (C4.1):** `Unlocks` (`scripts/core/unlocks.gd`, hàm tĩnh) đọc cờ thế giới `recipe_*` / `blueprint_*` và cờ lấp lánh `new_recipe` / `new_blueprint` / `new_skill`; `NewMarker` (`scenes/interactions/new_marker.gd`) vẽ dấu lấp lánh trên trạm trong quán. `WorldProp.give_grants` đặt cả cờ lấp lánh.
- **Đồ thị:** `FloorGraph.reachable()` tính phòng tới được theo cờ, kỹ năng, lối bị chặn và chìa nhặt dọc đường; dùng cho test biến thể, bot và `is_room_reachable`.
- **Vật thể thế giới** (`scenes/dungeon/world/`, dựng bằng code, hình tạm): `WorldProp` (lớp nền, `flag_id`, `Interactable`), `Chest`, `FloorGate`, `StoryNote`, `SequencePuzzle`, `ValvePuzzle`, `CartPuzzle`, `MiniBossSpawn`, `LiftStation`, `MineStairs`, `SilentAltar`. Logic chấm câu đố là hàm static để test được.
- **Bộ nhớ trong ngày:** static `_gone` trong `AbandonedMine`, khóa `tầng:phòng:tên node`, xóa khi `session_serial:day` đổi.

## 6.18 Boss theo vòng lặp và mini-boss (C3, 2026-12-12)
- **`BossEnemy`** (`scripts/enemies/boss_enemy.gd`, kế thừa `Enemy`): khung chung của Quản Đốc và Lão Gạc. Pha lấy từ `BossData.phases: Array[BossPhase]` (`from_ratio`, chu kỳ, mốc cửa sổ, độ dài cửa sổ, `loop_holds`, khóa câu thoại, nhãn vòng lặp); đổi pha = bất tử `transition_time`, đẩy Maren ra, gầm, `effects.clear()`, vòng lặp mới, hook `_enter_phase(n)`. Hook vòng lặp: `_on_loop_cycle_started`, `_on_loop_window_due`, `_on_loop_window_opened`, `_on_loop_window_closed(succeeded)`.
- **`BossLoop`** (`scripts/combat/boss_loop.gd`, RefCounted, `tick(delta)`): chu kỳ, cửa sổ, chế độ chờ boss (`hold_at_window`), `succeed()` / `fail_now()` / `open_window()`. **`TimedEffects`** (`scripts/combat/timed_effects.gd`): hiệu ứng tạm theo id, signal `started`/`ended`. Logic thuần, test không cần node.
- **`AttackGlint`** (`scripts/combat/attack_glint.gd`): `Enemy.glint` tùy chọn; `Enemy` tự lóe `LEAD` = 0,35 s trước khi hết `_current_windup()`, trừ khi `_feint`. `Enemy._damage_factor()` cho hiệu ứng tạm tăng sát thương nhận (phần lẻ cộng dồn). `Enemy.stun(seconds, force)`: `force` bỏ qua `stun_immune` (kết quả vòng lặp).
- **EventBus:** `boss_phases_set(ratios)`, `boss_loop_changed(label_key, progress, window_open)`; `BossBar` vẽ vạch pha và `BossLoopClock`.
- **Mini-boss:** `MiniBossData` (`scripts/data/mini_boss_data.gd`, kế thừa `EnemyData`: đòn riêng, cửa sổ, phần thưởng thành công). Scene ở `scenes/enemies/minibosses/` là scene kế thừa từ quái thường (Thợ Mỏ / Kẻ Ném Đá / Bọ Giáp); vật thể đánh được dùng `HitTarget` (hurtbox layer 16): `WhipSnag`, `FuseLine`, `CoalEgg`. `MiniBossSpawn` phát thanh máu boss khi Maren đã vào trận (`is_engaged()`).
- Vật thể phòng boss Quản Đốc (`scenes/enemies/foreman/`): `ForemanFurnace`, `CoalCarrier`, `FallingRock`, `BurnZone`, `WarmthChunk`, `Rubble`; dựng bằng code theo khung phòng boss. Lò có thanh nhiên liệu (`fuel`, `add_fuel()`, `clear_fuel()`); Quản Đốc chỉ về nạp khi `is_full()`.
- **Quái gọi ra** (sau chơi thử C3): `SummonSpot` (`scripts/enemies/summon_spot.gd`, hàm tĩnh) tìm chỗ trống cách Maren 80–120 px (query hình tròn trên layer World + tia thẳng) trong khung phòng boss rồi đặt quái (`Enemy.hunts = true`: `can_see_target()` bỏ qua tầm nhìn; `Enemy.rise(0.5)`: không đánh/không di chuyển lúc trồi lên). `ThrownRock.aim_at()` tính hướng ném có đón đầu.
- **`WorldText`** (`scenes/ui/world_text.gd`): dòng chữ nổi trong thế giới (lời nhắc "ĐẬP LÒ!", Maren nghĩ thành tiếng), font theme chính, có viền, nhấp nháy tùy chọn.

## 6.19 Nhân viên quán (Lô Nhân Viên, 2026-12-18)
- **Dữ liệu:** `StaffData` (`scripts/data/staff_data.gd`: vai `COOK`/`SERVER`/`PORTER`, khóa dịch, phí thuê, lương, số riêng từng vai) và `StaffTable` (`data/staff/staff_table.tres`, thứ tự trên bảng = thứ tự trả lương). Mỗi người một `.tres` ở `data/staff/`.
- **`StaffRoster`** (`scripts/tavern/staff_roster.gd`, RefCounted, logic thuần): `hired`, `off_today`, `pay_wages()`, hàm tĩnh `cook_morning()` / `deliver()`; `last_cooked` / `last_delivery` / `last_stash_delta` / `mornings` chỉ ở runtime (đạo cụ trong quán và bot đọc). `GameState.staff` giữ một roster.
- **`StaffWork`** (`scripts/tavern/staff_work.gd`, hàm tĩnh): buổi sáng trong `GameState.advance_day()` sau `_settle_inn()`: lương → Khuân Vác → Phụ Bếp → `EventBus.staff_changed`. Mở bảng: `GameState` nghe `world.changed`; cờ `key_iron` (không phải bản `demo`) → `Unlocks.NEW_STAFF` + thông báo.
- **Scene:** `HiringBoard` (`scenes/interactions/`, kế thừa `WorldProp`), `StaffPanel` (`scenes/ui/`, dựng bằng code, dừng cây), `StaffMember` / `StaffServer` (`scenes/tavern/`) đặt sẵn trong `tavern_main_hall.tscn`, tự ẩn khi chưa thuê. Chạy Bàn tìm khách qua nhóm `tavern_customers` (`Customer.can_staff_serve()` / `serve_by_staff()`), bỏ mục tiêu khi node bị giải phóng.
- **EventBus:** `staff_panel_requested()`, `staff_changed()`, `staff_served(dish, gold)`.
- **Save:** khóa `staff` = `{"hired": [...], "off_today": [...]}`; thiếu khóa = không ai được thuê; id lạ bị bỏ. Không tăng `save_version` (trường thêm vào).

## 6.20 Tàn Tích (C6, 2026-12-24)
- **Khu:** `Ruins` (`scenes/dungeon/ruins.gd`, kế thừa `FixedDungeon`); tầng sinh bằng `tools/gen_ruins_floors.py` → `data/floors/ruins_floor_N.tres` + `scenes/dungeon/ruins/`. `_nav_obstacles()` khoét mọi đồ vật tĩnh khỏi navigation. Đèn Rước, câu đố và boss lưu bằng cờ thế giới (`lamp_*`, `celebrant_down`), `save_version` không đổi.
- **Câu đố** (`scenes/dungeon/world/`): `StatuePuzzle`, `NameStelePuzzle`, `MirrorPuzzle`, `ChantPuzzle`; phần chấm là hàm tĩnh để test.
- **Quái** (`scenes/enemies/ruins/`): `RuinsMiniBoss` là lớp nền của 3 mini-boss; vật thể dùng chung `DangerLane` (vạch cảnh báo), `AshGlyph` (Dấu Tro), `RiteFire` (lửa sàn). Boss ở `scenes/enemies/celebrant/`: `HollowCelebrant` (kế thừa `BossEnemy`), `RiteArena` (4 lò, 4 cột), `RiteChant`, `AshWave`, số liệu `CelebrantData`.
- **Quên kỹ năng:** `PlayerSkills` khóa 1 ô trong 3 s, `SkillHud` báo trước và đếm ngược; chỉ tạm thời, không lưu.
- **Thức Tỉnh, Tôi lửa, lửa cấp 8:** cờ `awakening_1..4`, `awake_<skill>`, `tempered_<weapon>`; hàm trong `GameState`; `HearthLevelData.requires_flag` ẩn cấp 8 khi chưa có mảnh Than Gốc. `FloorGraph.held_after_ruins()` tính phòng tới được sau khu 3.
- **Bot:** `tests/bot/bot_ruins.gd` (câu đố, đèn, cách đánh từng loại quái), `trial=ruins`, `preset=ruins`.

## 6.21 Chiến đấu v2 và phòng Mỏ v2 (Lô D1, 2026-12-25)

- **Chiêu của quái:** `EnemyMove` (dữ liệu một chiêu: tầm, góc, trọng số, có đỡ được không, có phải đòn giả) + `MoveRunner` (chọn và chạy chiêu) đọc `MarenRead` (khoảng cách, đang đỡ, vừa né, đang ăn). `HabitMemory` làm giảm hiệu quả một mẹo lặp lại; `AttackDirector` chỉ cho 2 quái đánh cùng lúc.
- **Nứt:** `CrackMeter` trên mỗi quái; vỡ thì `is_shattered()`, Maren bấm E (`PlayerRelight`) để thắp lại, quái không phải người thì hạ gục. Trùm miễn thêm Nứt 9 giây sau khi thắp lại.
- **Maren:** `PlayerGuard` (đỡ, Thế, phản đòn), `PlayerLunch` (hộp cơm), hai vũ khí trong `GameState`. Kết hợp kỹ năng ở `scripts/combat/reactions.gd`.
- **Nguồn kỹ năng:** `SkillSources` liệt kê mỗi Tàn Lửa đến từ đâu; `GameState.pay_owed_skills()` trả phần quán nợ và bù cho save cũ khi mở. Test bắt buộc mọi kỹ năng có nguồn.
- **Phòng:** `RoomDungeon` nhận phòng mọi cỡ (`RoomData.shift`, `FloorData.cell_size`). `RoomCamera` khóa theo phòng, `RoomLock` + `DoorShutter` sập cửa khi có quái, `Minimap` trên HUD.
- **Dữ liệu phòng Mỏ:** một nguồn duy nhất `tools/mine/rooms.py` → `tools/gen_mine_floors.py` (scene, `FloorData`, `redesign/MINE_ROOMS.md`; tự kiểm tra đi tới được mọi phòng) và `tools/pixel_art/paint_mine_rooms.py` (tranh nền + tiền cảnh từng phòng). **Đừng sửa tay scene hay PNG của phòng Mỏ.**
- **`MineRoomArt`** đặt tranh nền, vật rắn xếp theo y, đèn từng phòng (chỉ phòng đang đứng và phòng vừa rời sáng). Ở "Đồ họa: Tạm" nó ẩn và ô gạch hiện lại; va chạm luôn theo ô gạch.
- **Bẫy phòng** (`scenes/dungeon/traps/`): `RoomTrap` là lớp nền; giàn chống, xe goòng, vũng nước, túi khí, ống hơi, hố (`RoomPit`, lớp 7).
- **Thứ tự z:** tranh nền và sàn −10 · dấu trên đất −1 · nhân vật 0 · tiền cảnh, sương, bóng tối 3 · hiệu ứng 4 · cảnh báo đòn 5 · tia lóe 6 · chữ 30.

## 6.22 Rừng 4 tầng, kết trận, quán vẽ (Lô D2, 2026-12-25)

- **Phòng rừng:** nguồn duy nhất `tools/forest/rooms.py` → `tools/gen_forest_floors.py` (scene, `FloorData`, `redesign/FOREST_ROOMS.md`) và `tools/pixel_art/paint_forest_rooms.py` (tranh). **Đừng sửa tay.** Rừng dùng chung `MineRoomArt` (tham số `area`), `RoomCamera`, `RoomLock` với Mỏ.
- **`AshForest.FLOORS`** có 4 tầng; cờ lửa trại của save trước D2 được dời một lần khi mở save.
- **Kết trận:** `Enemy.ending_pose` giữ một hoạt ảnh trong lúc trùm gục; `KneelMark` là dấu E của trùm người đang quỳ (`can_be_relit()`).
- **Hình báo đòn:** mọi hình báo tắt ở `Enemy._clear_warnings()`; `tests/test_warnings.gd` rà mọi quái.
- **`AshFog.room_lock`** cố ý không ghi kiểu `RoomLock`: ghi kiểu tạo vòng nạp làm `pickup.tscn` trong Rương thành scene rỗng. Tương tự, đừng `preload` `lamp_snuffer.tscn` ở đầu file test.
- **Sinh quái trong lúc trúng đòn:** dùng `add_enemy.call_deferred()`; vùng va chạm mới cũng phải thêm bằng `call_deferred` (TECH-012).
- **`TavernHallArt`** đặt tranh sảnh quán (`tools/pixel_art/paint_tavern.py`), đèn từng góc và va chạm của thứ được vẽ (ống khói, giá thùng, cầu thang). Ở "Đồ họa: Tạm" cả tranh lẫn va chạm đều tắt.

## 6.23 Cảnh kết trận và ánh sáng rừng (Lô D2.1, 2026-12-25)

- `Level.begin_ending(boss)` / `in_ending()` / `after_ending(callable)`: `Enemy._on_died()` gọi khi trùm (`is_big()`) gục. Trong lúc đó `spawn_pickup()` giữ đồ lại, rồi xếp thành vòng cung cạnh chỗ trùm nằm. `SceneRouter._swap_level` gọi `collect_held()` nên rời đi sớm không mất gì. Thông báo, bảng nhắc phím, Sổ Ký Ức đều hỏi `in_ending()`.
- `EnemyRim` vẽ viền sáng quanh quái theo hình đang hiện; `test_forest_light.gd` đo tương phản quái/nền trên cả 60 phòng.
- `ThinSoup.morning()` chạy trong `GameState.advance_day()`, sau việc của nhân viên. `ItemData.for_guests = false` thì khách không gọi.
- Chất của vũ khí là dữ liệu trong `WeaponData` (`quake_*`, `single_target`, `crowd_*`, `armor_crack_factor`, `wood_bonus`) và `EnemyData.wooden`; `PlayerAttack` chỉ đọc.

## 6.24 Tàn Tích 5 tầng, người trong quán, xem bot (Lô D3, 2026-12-25)

- **Phòng Tàn Tích:** nguồn duy nhất `tools/ruins/rooms.py` → `tools/gen_ruins_floors.py` (scene, `FloorData`, `redesign/RUINS_ROOMS.md`) và `tools/pixel_art/paint_ruins_rooms.py` (tranh). **Đừng sửa tay.** Dùng chung `MineRoomArt`, `RoomCamera`, `RoomLock`. `VaelRuins.FLOORS` có 5 tầng; `VaelRuins.ROAD_SPOT` và `ExitPath` nằm trước cổng thành của V1-01.
- **`BakerCouple`** (Dorrin giữ thanh máu, `BakerMaeve` chuyển sát thương sang), **Kẻ Chép Tên** đọc `PlayerAttack` và kỹ năng vừa dùng, **Thủ Thư Mù** (`BlindLibrarian`) đánh vào chỗ cuối cùng bà nghe thấy Maren (`_echo`); `RiteCircle` và `RiteKeeper` quanh Chủ Lễ.
- **`WorkerDb.AREAS`** xếp người được cứu theo khu; Tường Tên, khách và `TavernFolk` đọc chung. `CustomerData.requires_flag` cùng `CustomerDB.comes_today()` quyết định ai tới hôm nay (khách và Phụ Bếp dùng chung một hàm).
- **`TavernFolk`** đặt người đã về vào chỗ cố định và phát `TavernTalk` (`data/story/tavern_talks.tres`); đoạn nào cần đủ người hoặc cờ thì mới được chọn.
- **Xem bot** (`tests/bot/watch/`): chỉ đóng vào `windows_full_debug`. `SaveManager` và cài đặt trỏ sang `user://bot_watch/` trong lúc xem; `tests/test_bot_watch.gd` kiểm tra save người chơi không đổi một byte.

## 6.25 Tầng Hầm, cảnh kết, lưu giữa cảnh (Lô D4, 2026-12-26)

- **`HearthCellar`** (`scenes/dungeon/hearth_cellar.gd`, level `cellar`) dùng chung `FixedDungeon`. Phòng chỉ sửa ở `tools/cellar/rooms.py`, rồi chạy `gen_cellar_floors.py` và `pixel_art/paint_cellar_rooms.py`. Như TECH-014: script nằm trong phòng không được gọi tên lớp của khu.
- **`Ending`** (`scripts/world/ending.gd`) giữ bước của đoạn kết trong cờ thế giới (`ending_step`, `ending_done`), nên không đổi định dạng save và `save_version`.
- **`EndingStage`** (`scenes/ui/ending/`) là sân khấu trong `Main`, nghe `EventBus.ending_requested`. Mỗi cảnh là một coroutine trong `ending_scenes.gd`. `_run` tăng mỗi khi cảnh bị bỏ; coroutine cũ dừng ở tín hiệu không bao giờ phát, nên không chạm vào hình đã giải phóng. `_view` làm vậy với cú lia máy.
- **`TheBreath`** kế thừa `BossEnemy`; số liệu ở `BreathData`. Bóng của trùm cũ là `BreathFigure`; vòng gọi tên là `NameCall` (nhóm `name_calls`).
- **`WarmSpot.renew_all()`** do boss gọi khi đổi pha.
- **`RoadAdvice`** (`scripts/world/road_advice.gd`): thuần dữ liệu trong cờ thế giới (`falls:<phòng>`, `lifeline:<phòng>`).
- **Bot:** `tests/bot/bot_story.gd` là chuỗi chặng của cả game; `trial=story` (Chơi mới tới quán sau kết), `trial=cellar`, `preset=story` ghi `BOT_REPORT_STORY.md`.
- **Test giữ cho trọn game:** `test_save_milestones` (9 mốc lưu rồi Chơi tiếp), `test_story_ending` (thoát giữa từng cảnh), `test_demo_leaks` (không panel nào nói tên thứ ở sau demo), `test_cellar_light`.

## 6.26 Nhạc, tiếng nền, trộn âm, độ khó, buổi tối (Lô D5, 2026-12-26)

- **Bus:** Master (HardLimiter −1 dB) ← `Music`, `SFX`, `UI`. `SFX` ← `Blows` (đòn đánh), `Warning` (báo đòn), `Ambience`. `Music` và `Blows` có compressor nghe theo `Warning`: khi có báo đòn thì tự nhỏ lại.
- **`AudioDirector`** (`Main/Audio`): 14 luồng cho Blows, 4 cho Warning; cùng một tiếng cách nhau ít nhất 0,045 s và chồng tối đa 3. Tiếng nào là báo đòn khai trong `SfxLibrary.warnings`. Mỗi tiếng là `AudioStreamRandomizer` (3–4 biến thể, lệch cao độ nhẹ).
- **Nhạc:** mỗi bản là một `MusicTrack` (id, `calm`, `fight`) trong bảng `data/audio/music/music_demo.tres` hoặc `music_story.tres`. Thay nhạc = đổi file trong bảng. `MusicDirector` (`Main/Music`) tự chọn bản: nghe thử → đoạn kết (`EventBus.music_requested`) → trùm → khu hoặc buổi trong quán. `MusicVoice` chạy lớp yên và lớp chiến đấu cùng nhịp (`AudioStreamSynchronized`). Thoại −7 dB, Maren nghĩ −4 dB, tạm dừng −9 dB; giữa hai lượt phát có khoảng lặng.
- **Tiếng nền:** `AmbiencePlayer` (`Main/Ambience`), bảng `ambience_demo.tres` / `ambience_story.tres`. **Bước chân:** `FootSteps` là con của `Player`, chọn tiếng theo mặt sàn.
- **Bản demo** loại hai thư mục `story/` và hai bảng `*_story.tres` trong `export_presets.cfg`; `MusicTable` chỉ nạp bảng có mặt.
- **Dựng lại âm thanh:** `tools/audio/compose.py` (nhạc), `sounds.py` (tiếng động + bảng), `ambience.py`, `check_score.py` (soát nốt chỏi). Đo bản trộn thật: `boss_bot.gd` **không** `--fixed-fps`, thêm `record=<đường dẫn>`, rồi `measure_mix.py`.
- **`Difficulty`** (`scripts/core/difficulty.gd`): 3 mức, chỉ là hệ số. `GameState.difficulty` là khóa tùy chọn `difficulty` trong save; thiếu khóa = Bình Thường, nên `save_version` giữ nguyên. Sát thương đổi ở `Player`, hồi máu ở `HealthComponent.heal_filter`, thời gian báo đòn ở `Enemy` và các vùng nguy hiểm. Đòn báo mới phải nhân `Difficulty` như các vùng hiện có.
- **Buổi tối:** `TavernNight.is_night()` đúng khi khách trong ngày đã về hết; không lưu gì thêm. `TavernDayNight` chỉ đổi ánh sáng và kính cửa sổ.
- **Trùm và vật cản:** `GroundKeeper` đẩy trùm ra khỏi vật cản, `FreeSpot.near()` cho mọi chỗ dịch chuyển trùm bằng tween.
- **Phòng thử nghiệm:** trang 5 Tầng Hầm, trang 6 nhạc và âm thanh (`SoundPage`, nhóm `music_director` / `ambience_player`).
- **Test:** `test_music`, `test_audio`, `test_difficulty` (hai save thật của bản D4 trong `tests/fixtures/saves/`), `test_tavern_evening`, `test_hud_text`, `test_boss_ground`, `test_d5_fixes`.

## 6.27 Thành tựu, menu, tay cầm, máy quay (Lô D6, 2026-12-27)

- `Achievements` (`scripts/save/achievements.gd`, lớp tĩnh, không autoload) giữ trạng thái và ghi `achievements.json` ở thư mục cài đặt. Bảng ở `data/achievements/achievements.tres`; điều kiện là chuỗi `loại:số`. `AchievementWatcher` (node trong `Main`) nghe `EventBus`.
- **Nối Steam sau này:** viết một lớp kế thừa `AchievementPlatform` (`unlock(id)`), gán cho `Achievements.platform`. Tên API trên Steam là `ACH_` + id viết hoa. Không chỗ nào khác phải đổi.
- `MenuBackdrop` vẽ phần chuyển động từ một đồng hồ; các lớp nền sinh bằng `tools/pixel_art/paint_menu.py`.
- `WarningPattern` (`scripts/combat/warning_pattern.gd`): mọi vùng nguy hiểm mới phải gọi nó, để "Rõ hơn" có tác dụng ở đó.
- `RunSummary` dựng chữ tóm tắt; cờ `deaths:<phòng>` trong `world_flags` đếm số lần gục.
- `player.gd`: hướng ngắm bằng cần phải cũng đọc từ sự kiện khi không có tay cầm nào được hệ điều hành báo.
- **Bot tay cầm:** `bot_runner.gd -- pad=1` chỉ gửi sự kiện tay cầm (`bot_pad.gd`), đi tới từng nút bằng phím mũi tên. Nút không tới được ghi `pad_lost`.
- **Máy quay:** `tools/film/film.sh` (bot chơi, `film_camera.gd` ghi khung), `tools/film/make_trailer.py` (dựng). Các lượt quay không lặp lại y hệt từng khung: quay rộng rồi mới chọn giây.
- **Đo hiệu năng:** `perf=<giây>` ở `boss_bot.gd` / `bot_runner.gd` (`perf_probe.gd`), bảng theo phòng ở `user://perf.txt`.

## 6.28 Tên mới, màn hình 16:10, bản demo cắt (Lô D6.1, 2026-12-31)

- **Thư mục người chơi:** `config/name` đổi nên `user://` đổi theo. `OldFolder` (`scripts/save/old_folder.gd`) chép `settings.cfg`, `achievements.json` và `saves/` từ thư mục "The Last Hearth" ở lần mở đầu tiên, ghi `carried_over.txt` sau cùng. Không ghi, không xóa gì ở thư mục cũ, không đè file đã có ở thư mục mới. Thư mục `user://` của test và bot không bị chép.
- **`DemoSave`:** nhận ra save đã đi quá phần demo; bản demo để yên save đó.
- **`ScreenFit`** (`scripts/core/screen_fit.gd`, tạo trong `main.gd`): màn hình cao hơn 16:9 thì khung nhìn là 640×400; các cỡ khác giữ 640×360. UI neo theo mép nên không đổi. `MineRoomArt` soi gương thêm `EDGE` px quanh tranh phòng, `MenuBackdrop` vẽ thêm nền đất. Cảnh toàn màn hình mới phải thử ở 1280×800 (`capture_d6.gd -- size=1280x800`).
- **Bản demo:** `tools/build/make_demo.py STAGE` tạo bản sao đã cắt (file khớp `LATER` bị bỏ, bảng và bản dịch được lọc, class phần sau mà code còn gọi tên thành vỏ rỗng). Rồi import, xuất bằng preset `windows_demo`, và `tools/build/audit_demo.py` mở gói ra tìm tên phần sau. Một lệnh cho cả ba bản: `tools/build/export_all.sh OUT`. **Thêm file mới của khu sau thì tên phải khớp `LATER`**, nếu không audit sẽ dừng.
- **Bảng trong quán** không dựng lại chữ khi đang đóng; `CookPanel`, `WeaponPanel`, `HearthPanel` giữ dòng và làm sẵn sau màn đen. `SaveManager` gộp nhiều lần xin lưu trong một khung: test đọc file save ngay sau một signal phải chờ một khung.
- **Quay phim có dàn cảnh:** `tests/bot/staged_film.gd` + `film_director.gd` (mỗi cảnh một hàm `_shot_<tên>`), `film_camera.gd` với `shoot=cue`.

## 6.29 Hoạt ảnh (Lô D7, 2026-12-31)

- **`SpriteAnimator`** vẫn là nơi duy nhất chọn khung; hai lớp chỉ đọc giúp nó: `MarenArt` (Maren) và `EnemyArt` (quái). Không lớp nào ghi trạng thái, nên hình không thể đổi luật chơi.
- **Bảng cử chỉ nằm trong art:** mỗi `<quái>_v2_frames.tres` có `metadata/moves = {id chiêu: cử chỉ}`; `EnemyArt` tìm `windup_<cử chỉ>`, `attack_<cử chỉ>` (thử `_p<pha>` trước). Không có bảng thì dùng hình cũ. Chiêu mới phải khai cử chỉ ở `tools/pixel_art/draw_acting.py`, nếu không `test_d7_motion` trượt.
- Hình thay thế khi art có: `breathe` cho đứng yên, `stride` cho đi, `reel` cho trúng đòn, `recover` sau đòn, `cracked` khi nứt, `relit` cho `FreedSoul`.
- **`HeldWeapon`**: chỗ của bàn tay trong từng khung ở `metadata/holds` (x, y, góc, cờ); ảnh vũ khí 32 hướng ở `assets/items/held/held_<vũ khí>_<0..4>.png` (0 gốc, 1–2 rèn, 3–4 hai nhánh).
- **Dựng art:** `draw_maren_rig.py` (Maren), `draw_held_weapons.py`, `draw_acting.py [id…]` (47 quái và trùm), `draw_folk.py [id…]` (người trong quán), `draw_cellar_people.py breath` (Hơi Thở), rồi `build_art.py`. Mọi khung cử chỉ gói trong một tờ `_acting.png` để không phải nạp hàng chục ảnh.
- **Đo và chấm:** `animation_audit.py OUT` xuất bảng mọi hoạt ảnh; `--table TRƯỚC.csv SAU.csv OUT.md` cho điểm. Quay thử trong game: `tests/art/capture_moves.gd` (Maren hoặc `enemy=<scene>`).
- **`TimingLock`** (`tests/timing_lock.gd`) đọc mọi số quyết định đòn trúng khi nào, ở đâu. Chỉ ghi lại file mốc khi một lô cố ý đổi các số đó.

## 6.30 Quán có sức sống (Lô D7, 2026-12-31)

- `HallRoads` (lưới đường dùng chung, tính một lần) → `HallWalker` (một người đi: nhóm `hall_people`, giữ khoảng 13 px, đứng chờ, tìm đường vòng quanh người khác; `HallWalker.squeezed` đếm số lần phải chịu thua, test giữ ở 0) → ai dùng: `GuestVisit` (khách đi vào, con của `Customer` / `Dorrin`), `GuestFigure` (khách sau khi được phục vụ), `FolkFigure` (người ở quán), `StaffServer`.
- **`Customer` vẫn là lượt khách** (vàng, món gọi, ai tới). `GuestVisit` chỉ dời node; `is_present()` đúng từ lúc bước vào cửa, nên luật và bot không đổi. Test nào không nói về chuyện đi lại thì chạy với `GuestVisit.on_foot = false` (đặt sẵn trong `test_case.gd`).
- `FolkPose`: tư thế ghi bằng meta trên `Sprite2D`, `SpriteAnimator` đọc. `TableDish`: món trên bàn (nóng, nguội, bát cạn). `StoveLife`: lửa và khói của bếp.
- `TavernDecor`: mỗi món có `from` / `to` theo cấp lửa; đèn buộc vào món đồ của nó. Hình ở `tools/pixel_art/draw_tavern_life.py`.
- Buổi sáng của ngày đông nhất, đủ 3 người phụ việc, máy đo không có card đồ họa: phần tính của game trung bình 0,53 ms mỗi khung, p99 1,1 ms, tệ nhất 10,1 ms (trước lô: 0,34 / 0,8 / 10,5). Đo lại: `tests/art/capture_tavern.gd -- perf=45 morning=1 serve=22 staff=1`.

## 6.31 Độ bền (Lô D7, 2026-12-31)

- **`SafeFile`** (`scripts/save/safe_file.gd`): mọi file game ghi (save, cài đặt, thành tựu) đi qua đây. Ghi `.tmp`, đọc lại so từng chữ, rồi mới đổi tên. Bản trước thành `.old1`; `.old2` là một bản cũ hơn ít nhất 60 giây. Đĩa đầy hay không ghi được thì file cũ còn nguyên và trả về mã lỗi.
- **`SaveCheck`** (`scripts/save/save_check.gd`): kiểm tra kiểu và giới hạn của mọi trường trong save, cả trường lồng nhau, trước khi nạp. Trường mới trong save phải khai ở đây.
- **Lùi về bản dự phòng:** file chính cụt, rỗng hay sai kiểu thì thử `.tmp` mới hơn, rồi `.old1`, `.old2`. File hỏng được giữ thành `.bak`. Menu nói rõ đang mở bản nào, lùi bao lâu (`MENU_SAVE_RESTORED`). `LoadResult.UNREADABLE` = file còn đó mà máy không cho đọc: không đụng tới file, không cho Chơi mới đè lên.
- **Không lưu được:** `EventBus.save_failed` → `SaveTrouble` hiện dòng báo ở mép trên, `SaveManager` tự thử lại mỗi 5 giây. Về menu hay đóng cửa sổ lúc đó thì game hỏi "thử lại / thoát mà không lưu".
- **`ErrorLog`** (con của `Main`): nghe lỗi của engine và script bằng `Logger`, ghi `user://logs/error_log.txt` (kèm 14 việc vừa xảy ra, phiên bản, card đồ họa), nói một lần cho người chơi biết file ở đâu. Tên thư mục người dùng bị thay bằng `~`. Một lỗi chỉ ghi ba lần, file quá 300 KB thì đổi thành `error_log_older.txt`. `running.txt` còn lại từ lần trước = game bị tắt ngang, menu nói một dòng. Không có gì gửi qua mạng. **Giới hạn của Godot:** bản release không báo lỗi chạy của GDScript (chỉ số ngoài mảng, gọi trên null: engine bỏ qua và chạy tiếp), nên bản phát hành chỉ ghi được lỗi engine, `push_error` và dấu tắt ngang; bản `full_debug` ghi được cả lỗi script.
- **Bị ngắt giữa chừng:** rút tay cầm thì buông mọi nút đang giữ rồi tạm dừng (`PAUSE_PAD_LOST`); rời cửa sổ lúc đang chuyển cảnh thì tạm dừng ngay khi chuyển xong; `ScreenFit` tự xem cỡ cửa sổ mỗi khung vì `size_changed` im lặng khi 1280×800 đổi sang 1920×1080 (BUG-038); cửa sổ không nhỏ hơn 640×360.
- **Bot bấm loạn** `run_bots.gd -- preset=wild`: 20 ván, 4 ván mỗi khu (Mỏ, Rừng, Tàn Tích, Tầng Hầm, quán đủ người). Ngoài bấm loạn còn rời cửa sổ, đổi cỡ, đổi ngôn ngữ, rút tay cầm, lưu rồi nạp giữa chừng.
- **Chơi lâu:** mỗi lần về quán, log bot ghi sự kiện `memory` (số object, node, node mồ côi, resource, MB). `python3 tools/memory_trend.py <log>` so một phần tư thứ hai với một phần tư cuối. Bộ nhớ chỉ lên khi lần đầu tới một khu mới (hình của khu đó được giữ lại), đi lại khu cũ thì đứng yên.
- **Hai phiên bản nhạc (D7, D7.1):** bảng chính ghi bản đang chơi ở `MusicTrack.version`; `music_version_b.tres` giữ bản còn lại (id + `_a` hoặc `_b`), không nằm trong `MusicTable.PATHS`, `SoundPage` đưa nó vào `MusicDirector.on_trial` khi phòng thử nghiệm mở. `MusicTrack.hush` > 0: bản trước tắt hẳn trong khoảng đó rồi bản này mới bắt đầu từ phách đầu (Hơi Thở pha 1 sang pha 2, vì hai pha khác giọng và khác tốc độ). Soạn: `tools/audio/compose_b.py`; file nghe so sánh: `tools/audio/compare_ab.py`.

## 7. Physics: Collision Layers — ✅ ĐÃ CHỐT (2026-11-27)

`World` ở layer 1 vì node vật lý mới trong Godot mặc định nằm ở layer 1 và mask 1: tường và `TileMapLayer` mới tạo tự động là `World`. Tên layer đã đặt trong `project.godot` (`[layer_names]`).

| Layer | Tên | Node dùng | Mục đích |
|---|---|---|---|
| 1 | `World` | `StaticBody2D`, collision của `TileMapLayer` | Tường, vật cản tĩnh |
| 2 | `Player` | `CharacterBody2D` của player | Thân player |
| 3 | `Enemy` | `CharacterBody2D` của quái | Thân quái |
| 4 | `PlayerHurtbox` | `Area2D` hurtbox của player | Vùng player nhận sát thương |
| 5 | `EnemyHurtbox` | `Area2D` hurtbox của quái | Vùng quái nhận sát thương |
| 6 | `Interactable` | `Area2D` của component `Interactable` | Vùng tương tác: bếp, cửa, khách |
| 7 | `Pit` | `StaticBody2D` của hố (`RoomPit`, D1) | Chặn Maren và quái đi bộ; dơi, đốm, đá ném và tầm nhìn đi qua |
| 7–32 | (trống) | | Thêm layer mới phải được duyệt |

| Đối tượng | Layer | Mask | Ghi chú |
|---|---|---|---|
| Tường / tile | 1 | (trống) | |
| Thân player | 2 | 1 | Chỉ bị tường chặn |
| Thân quái | 3 | 1, 3 | Bị tường chặn; quái không chồng lên nhau |
| Hurtbox player | 4 | (trống) | Chỉ để được phát hiện |
| Hurtbox quái | 5 | (trống) | Chỉ để được phát hiện |
| Hitbox đòn của player | (trống) | 5 | Dò hurtbox quái |
| Hitbox đòn của quái | (trống) | 4 | Dò hurtbox player |
| Vùng tương tác | 6 | 2 | Dò thân player |

- Thân player và thân quái **không chặn nhau** (player mask không có 3, quái mask không có 2). Sát thương đi qua hitbox/hurtbox.
- Quy tắc: **hitbox dò hurtbox**. `HitboxComponent` (`Area2D`, `monitoring = true`) nhận `area_entered` từ hurtbox và gọi vào `HurtboxComponent` → `HealthComponent`.
- Đòn đánh của player không có mask 4 nên không tự đánh trúng mình; tương tự với quái.

## 8. Input Map — ✅ ĐÃ CHỐT (2026-11-27)

| Action | Phím | Tay cầm (Xbox / PlayStation) | Ghi chú |
|---|---|---|---|
| `movement_up` / `movement_down` / `movement_left` / `movement_right` | W / S / A / D | Cần trái + D-pad | Physical key: giữ đúng vị trí trên bàn phím AZERTY/QWERTZ |
| `interact` | E | A / Cross | |
| `attack` | Chuột trái | X / Square | Giữ để tụ lực Búa |
| `dodge` | Space | B / Circle | Cơ chế né ở mốc B4 (MVP) |
| `inventory` | Tab, I | View / Share | |
| `pause` | Escape | Menu / Options | Không đổi được (luôn đóng được menu) |
| `special` | Chuột phải | Y / Triangle | Đòn đặc biệt của vũ khí (C1, chủ dự án duyệt sửa `project.godot` 2026-12-11) |
| `skill_move` / `skill_combat` / `skill_spell` | Shift / Q / F | RB / LB / RT (R1 / L1 / R2) | 3 ô kỹ năng Tàn Lửa (C1) |
| `ui_accept` / `ui_cancel` (ghi đè mặc định Godot) | Enter, Space / Escape | A / B | Godot 4.7 mặc định không có nút tay cầm cho hai action này |

Đọc hướng di chuyển bằng `Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")`. Code chỉ dùng tên action, không đọc phím trực tiếp.

**Tay cầm (Lô Hoàn Thiện P2, 2026-12-18, chủ dự án yêu cầu hỗ trợ cho mọi action):**
- `InputGlyphs` (`scripts/core/input_glyphs.gd`, static): thiết bị dùng gần nhất và tên nút theo loại tay cầm (tên tay cầm chứa PlayStation/DualSense/Sony… → tên PS). `InputWatcher` (`scenes/main/input_watcher.gd`, con của Main, chạy cả khi tạm dừng) đưa mọi sự kiện vào `InputGlyphs.note_event()` và phát `EventBus.input_device_changed(using_gamepad)`. Nhãn trên lời nhắc tương tác, gợi ý, ô kỹ năng, gợi ý hội thoại đổi theo.
- Nhắm: `Player.get_aim_position()` khi dùng tay cầm = 48 px theo cần phải (vùng chết 0,35), thả cần thì theo hướng đi cuối.
- Menu: các bảng tự `grab_focus`; khi cây đang tạm dừng mà chưa có control nào có focus, `InputWatcher` đặt focus vào nút đầu tiên của bảng trên cùng khi tay cầm điều hướng. Khi đang chơi (không tạm dừng) không ép focus vì A cũng là `interact`.
- Đổi nút: `GameSettings` lưu riêng bàn phím/chuột và tay cầm; đổi một bên không xóa bên kia; action chưa có tùy chỉnh cho một thiết bị dùng mặc định của thiết bị đó (settings.cfg cũ vẫn có nút tay cầm). Kiểu mới trong settings.cfg: `joy_button`, `joy_axis` (value ±1).

**Rủi ro đã biết (chưa xử lý):** Tab trùng action mặc định `ui_focus_next`. Khi một `Control` đang có focus, Tab sẽ chuyển focus thay vì mở inventory. Phải xử lý khi làm UI inventory (mốc 1.6), ví dụ đặt `focus_mode` phù hợp hoặc xử lý `inventory` trong `_unhandled_input`/`_input` trước UI. Theo dõi ở BUG_TRACKER.md (TECH-006).

## 9. Cấu hình project hiện tại (đã kiểm tra)

| Thiết lập | Giá trị | Nhận xét |
|---|---|---|
| Viewport | 640×360 | Tốt cho pixel art, scale đúng tỉ lệ 2× lên 1280×720, 3× lên 1920×1080 |
| Window override | 1280×720 | Hợp lý khi phát triển |
| Stretch mode | `canvas_items` | Giữ nguyên |
| Stretch aspect | mặc định `keep` | Giữ tỉ lệ 16:9 |
| Scale mode | `integer` | ✅ Áp dụng ở mốc 1.1 (TECH-003) |
| Cảnh báo `untyped_declaration` | 1 = Warn | ✅ Áp dụng ở mốc 1.1; xem lại cuối Giai đoạn 1 có nâng lên Error không |
| Main scene | `res://scenes/main/main.tscn` | ✅ Mốc 1.1 |
| Default texture filter | Nearest (0) | Đúng cho pixel art |
| Renderer | GL Compatibility | Phù hợp game 2D, chạy được trên máy yếu |
| `rendering_device/driver.windows` | d3d12 | Chỉ có tác dụng với renderer Forward+/Mobile; hiện không ảnh hưởng |
| 3D physics | Jolt | Không ảnh hưởng game 2D |

**TECH-003 — integer scaling (✅ đã áp dụng ở mốc 1.1).** Tên setting đã đối chiếu với tài liệu `ProjectSettings` của Godot 4.7.2:

```ini
[display]
window/stretch/mode="canvas_items"   ; giữ nguyên
window/stretch/aspect="keep"         ; giữ tỉ lệ 16:9, mặc định của Godot nên không cần ghi
window/stretch/scale_mode="integer"  ; MỚI: chỉ phóng to theo bội số nguyên
```

- Với `scale_mode = integer`, Godot làm tròn xuống hệ số phóng to gần nhất và thêm viền đen phần dư: 1280×720 → 2×, 1920×1080 → 3×, 2560×1440 → 4×, 3840×2160 → 6×. Màn 1366×768 → 2× (viền đen quanh 1280×720).
- Lý do: mỗi pixel nghệ thuật luôn hiện bằng đúng N×N pixel màn hình, không có pixel to nhỏ không đều.
- `rendering/2d/snap/snap_2d_transforms_to_pixel`: chưa bật. Đã thử ở mốc 1.2 và qua các lần chơi thử đến 2026-11-28, không thấy rung hình.
- Cân nhắc `stretch/mode = "viewport"` nếu muốn mọi thứ, kể cả UI và chuyển động, khớp lưới pixel tuyệt đối. Đánh đổi là chữ UI và chuyển động camera kém mượt hơn. Nên thử cả hai ở MVP rồi mới chốt.
- ✅ Đã bật cảnh báo `debug/gdscript/warnings/untyped_declaration = 1` (Warn).

## 9.1 Quy ước scene 2D (từ mốc 1.2)

- **Gốc tọa độ ở chân** cho mọi thực thể đứng trên sàn (player, quái, NPC, đồ vật). Sprite dùng `offset` để đáy hình nằm ở gốc. Nhờ vậy y-sort đúng.
- Thực thể nằm trong node `Entities` (`Node2D`, `y_sort_enabled = true`) của phòng. Tile sàn và tường nằm ở các `TileMapLayer` riêng, ngoài `Entities`.
- Va chạm của thực thể chỉ ở phần chân/đế (top-down 3/4): player dùng `CircleShape2D` bán kính 5 px, chướng ngại dùng hình chữ nhật ở đáy.
- Chướng ngại vật trong phòng là scene `StaticBody2D` riêng (layer 1, mask trống), không vẽ bằng tile, để y-sort cùng player.
- **Camera:** `Camera2D` nằm trong Player. Phòng (cha) gọi `player.set_camera_limits(rect)` với khung phòng **tính bằng pixel**. `TileMapLayer.get_used_rect()` trả về tọa độ tile, phải nhân `tile_set.tile_size` trước khi truyền.
- TileSet placeholder: `resources/tilesets/tavern_placeholder_tileset.tres`, tile 16×16, physics layer 0 = layer 1 `World`.
- **Level (từ A3):** mọi scene phòng chơi được gắn script kế thừa `Level` (`scripts/core/level.gd`). Một tầng kế thừa duy nhất, chỉ chứa phần chung: giới hạn camera và `place_player(spawn_id)`. Phòng phải có `%Floor`, `%Player`, `%Spawns` (các `Marker2D`, luôn có `default`). Level tự chứa instance Player của mình.
- Đồ vật nằm sát sàn (nắp hầm, thang) đặt trong `FloorProps`, vẽ dưới `Entities`.

## 9.2 Bản xuất Windows (Lô Hoàn Thiện P4, 2026-12-18)

`export_presets.cfg` (được commit theo TECH-001) có 2 preset Windows x86_64, PCK nhúng trong .exe, bỏ `tests/*`:

| Preset | Tính năng | Xuất bằng | Ghi chú |
|---|---|---|---|
| `windows_demo` | `demo` | Export **Release** (tắt "Export With Debug") | Chặn tầng 3 + Quản Đốc (`GameState.is_demo_build()`), không có phím debug (bản release) |
| `windows_full_debug` | — | Export **Debug** | Đủ nội dung, có phím debug, kèm `.console.exe` để xem log |

- `application/modify_resources=false`: không cần rcedit; icon/tên trong Properties của .exe chưa đặt (làm khi có icon thật).
- Cần export template 4.7.2 (Editor → Manage Export Templates → Download and Install). File .exe **không** commit vào repo; thư mục xuất mặc định `D:/Thanh/TLH_build/...` nằm ngoài repo.
- Dòng lệnh: `godot --headless --path . --export-release windows_demo <đường dẫn .exe>` (hoặc `--export-debug windows_full_debug ...`).

## 10. Kiểm thử

- **Kiểm tra headless** (không cần mở editor):
  ```
  "D:/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
  ```
  Lệnh này import toàn bộ project và báo lỗi parse script. Chạy từ thư mục `the-last-hearth/`.
- **Test headless (từ CP-B):** `godot --headless --path . -s res://tests/run_all.gd`. Bộ chạy tự viết, không addon: tìm mọi `tests/test_*.gd`, chạy các hàm `test_*`, in PASS/FAIL, mã thoát 1 khi có lỗi. Base `tests/test_case.gd` có `check`, `check_eq`, `wait`, `start_main`, `tap`, `hold`. Test có thể khởi động `Main` thật và giả lập input. Addon GUT chưa cài.
- Bộ chạy đánh trượt test có `ERROR` của engine; test cố ý gây lỗi (ví dụ file cài đặt hỏng) khai báo chuỗi lỗi được phép trong `allowed_errors`.
- `physics/common/physics_interpolation` bật từ VSA5: dịch chuyển tức thời (spawn, vào level, hồi sinh) phải gọi `reset_physics_interpolation()`; camera player chạy ở chế độ physics.
- **Scene test:** mỗi scene thực thể phải chạy được độc lập bằng F6.

### Đồ họa Mới / Tạm (Lô Art Thử Nghiệm, 2026-12-23)

- `ArtStyle` (`scripts/core/art_style.gd`, lớp tĩnh): giá trị sống của cài đặt `display/new_art` (settings.cfg, mặc định Mới) và bảng tra placeholder → art mới (`SPRITE_FRAMES`, `TEXTURES`, `TILESETS`). Đổi kiểu phát `EventBus.art_style_changed`. Thuần hình ảnh: không hitbox, số liệu hay luật chơi nào đọc nó.
- `ArtSwapper` (node con của Main) nghe `SceneTree.node_added`: Sprite2D có placeholder trong `SPRITE_FRAMES` được thêm con `SpriteAnimator` "ArtSprite" (placeholder ẩn bằng `self_modulate`, con vẫn nhận tint/xoay của code); trong `TEXTURES` thì đổi texture; TileMapLayer có tileset placeholder được thêm con `ArtTiles` (lớp vẽ, không va chạm/điều hướng) chọn ô tường theo hàng xóm và biến thể sàn theo hash ô. Áp dụng hoãn theo instance id (node bị xóa ngay thì bỏ qua).
- Phong cách v2 S2: `ArtSwapper` ghi meta `art_scene` (đường dẫn scene sở hữu) lên node khi đăng ký, trừ khi node đã có sẵn. `ArtStyle.frames_for(placeholder, scene_path)` ưu tiên `SCENE_FRAMES_V2` (mini-boss có art riêng dù mượn placeholder của quái thường); `tileset_for(tile_set, scene_path)` ưu tiên `TILESETS_BY_SCENE_V2` theo tiền tố đường dẫn. `RoomDungeon.build()` gắn `art_scene` = thư mục các phòng lên lớp Floor/Walls (ô được chép từ phòng nên owner là màn chung), nhờ vậy Mỏ tầng 2 có tileset riêng. Sprite có texture null lúc đăng ký (khách quen đặt sprite từ dữ liệu sau `_ready`) được xem lại một lần sau đó.
- Đạo cụ vẽ bằng code gọi `ArtStyle.draw(self, path, top_left)` trong `_draw()` (trả false thì vẽ placeholder như cũ) và `ArtStyle.watch(self)`. HUD: tim máu, thanh Hơi Ấm, icon kỹ năng cũng vậy.
- Icon vật phẩm: `ArtStyle.apply_item_icons()` trỏ `ItemData.icon` của mọi `.tres` trong `data/items` sang `itm_x.png` cạnh `itm_x_placeholder.png` (giữ tham chiếu để cache tài nguyên không nạp lại bản gốc). Đồ rơi đã nằm dưới đất giữ icon lúc sinh ra tới khi nhặt.
- `SpriteAnimator` thêm biến thể theo bước combo: vũ khí trong `COMBO_ART` (Cuốc Chim → `pick1..3`) phát hoạt ảnh riêng cho từng nhát, đọc `PlayerAttack.get_step_index()`.

### Hệ thống hiệu ứng (Lô Hiệu Ứng "WOW", 2026-12-23)

- `Vfx` (`scripts/combat/vfx.gd`, chỉ hàm static): công tắc chung `Vfx.enabled()` = `ArtStyle.use_new` (hiệu ứng mới chỉ chạy khi Đồ họa: Mới); `glow(màu, energy)` = màu trong bảng 32 màu × hệ số (>1 thì phát sáng); `burst()` hạt một lần tự xóa; `flash_light()` / `steady_light()` ánh sáng; `make_emissive()` shader `resources/shaders/emissive.gdshader` làm phần lửa/mắt phát sáng; `slow_motion()` (Engine.time_scale, có token khôi phục); `heavy_hit_sound()`.
- **Thứ tự vẽ (bắt buộc):** vết trên đất z −1 < thân nhân vật < hiệu ứng z 4 (sương tro z 3) < vùng cảnh báo z 5 (`GroundMarker`, vòng đá rơi) < tia lóe z 6. Hiệu ứng không bao giờ che cảnh báo đòn.
- **Giới hạn để giữ 60 FPS:** tối đa 40 nút hạt, 10 đèn chớp, 24 vết trên đất cùng lúc (`Vfx.MAX_*`); vượt thì bỏ hiệu ứng mới, không bỏ gameplay.
- **Glow:** `project.godot` `rendering/viewport/hdr_2d=true` (chủ dự án yêu cầu glow HDR) + `GlowEnvironment` trong `Main` (UI không bị glow, giảm khi Chớp Giảm).
- Node hiệu ứng ở `scenes/effects/`: `ScreenShake` (con của camera, theo tùy chọn), `SwingTrail`, `ImpactBurst`, `GroundMark`, `MemoryMote`, `PhaseFx`, `SceneTint`, `SkillFx`, `AmbientFx` (thêm bởi `RoomDungeon`), `LightPool` (đèn, bàn thờ, lò, lửa trại). Art S3: `TavernDecor` (`scenes/tavern/`, đồ trang trí quán, 2 lớp phẳng/đứng, không va chạm) và `MineFloorDressing` (`scenes/dungeon/mine/`, thêm bởi `AbandonedMine` chỉ ở tầng 2: ray, vũng nước, vòi hơi giới hạn 4 vòi gần camera, lấp lánh), đều chỉ hiện khi Đồ họa: Mới.
- Hiệu ứng chỉ là hình/âm: không đổi số liệu, hitbox, thời gian đòn. Ngoại lệ đã ghi: Đỡ Lửa đúng lúc dùng `Level.hit_stop(0.1)` nên mọi thứ (cả hồi chiêu) dừng 0,1 s.

### Phong cách v2 (2026-12-24)

- `ArtStyle.version` (1 hoặc 2, không lưu) + `SPRITE_FRAMES_V2`; `frames_for()` ưu tiên v2 khi có. `ArtSwapper.foot_shift()` bù khung cao hơn placeholder để chân nằm trên gốc thân (hitbox không đổi).
- `SceneLight` (`scenes/effects/scene_light.gd`, CanvasModulate do `Level._ready` thêm): môi trường theo nơi (Mỏ/Rừng/Quán) và Cài đặt `display/brighter`; gắn `HipLantern` (PointLight2D) vào Maren; đẩy `Vfx.set_emissive_boost()`. `SceneTint` của boss tạm thay nó. Cảnh báo, chữ, lửa: `Vfx.make_unshaded()`.
- `BodyFlakes` (CPUParticles2D con của ArtSprite) theo `ArtStyle.BODY_FLAKES`. `Vfx.dose()` (1,8 ở v2) cho cỡ hiệu ứng.

### Chữ, camera và thân boss (A9, 2026-12-24)

- `ThoughtBand` (trong `UILayer`): mọi lời Maren nói thầm, một câu một lúc, ở dải cố định đáy màn hình. Chữ báo cơ chế dùng `WorldText.over(target, ...)`, bám phía trên hình của mục tiêu.
- `FightCamera`: khi có boss trong nhóm `framed_boss`, trượt dọc để cả boss và Maren nằm giữa thanh máu và dải lời. Ngoài mép bản đồ là màu `BEYOND`.
- `BossEnemy.art_phase()`: trả 2 hoặc 3 thì `SpriteAnimator` dùng animation `<action>_p<N>`; khi đó không phủ `PHASE2_COLOR`. `art_action()` cho động tác riêng (`charge`, `sweep`, `roar`, `howl`, `flipped`).
- `AshFog` vẽ boss nổi trên sương khi chân ở trong vùng sáng còn đầu ở ngoài.
- Node tự vẽ phải lấy ảnh qua `ArtStyle.sprite_frames()` / `ArtStyle.texture()` (giữ trong bộ nhớ). `load()` ngay trong `_draw` làm ảnh bị giải phóng, hiện thành ô trắng.

### Rừng và Maren luôn thấy được (A10, 2026-12-24)

- `ForestTrees` (do `AshForest` thêm sau khi dựng xong): trồng cây theo ô tường, cố định theo ô (không ngẫu nhiên), vẽ thành từng mảng 24×16 ô để phần ngoài màn hình không tốn. Không va chạm, dưới `%Entities`. `add_shapes_to(fog)` vẽ lại cùng cây thành bóng trên sương; `ash_fog.gdshader` và `ash_fog_trees.gdshader` dùng chung `ash_fog_clear.gdshaderinc`.
- `PlayerGlow` (do `Level._ready` thêm, z 4): mỗi 0,08 s dùng `FigurePixels` đo phần thân Maren bị che theo pixel thật. Vật che là con của `%Entities` có chân thấp hơn hoặc z cao hơn cô.
- Đồ vật tự vẽ muốn được tính là vật che phải vẽ bằng `ArtStyle.draw()`, hoặc gọi `ArtStyle.record()` sau khi vẽ.

## 11. Hiệu năng (mục tiêu)

- 60 FPS ổn định trên máy tầm thấp (GPU tích hợp).
- Dùng `TileMapLayer` (không dùng node `TileMap` đã deprecated).
- Pool đối tượng cho đạn/hiệu ứng nếu số lượng lớn (chỉ làm khi đo thấy cần).

## 12. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-23 | Hiệu ứng | Mục 10 "Hệ thống hiệu ứng": `Vfx`, thứ tự vẽ, giới hạn hạt/đèn, glow HDR 2D, rung màn hình tùy chọn |
| 2026-12-23 | Art thử | `ArtStyle`, `ArtSwapper`, `ArtTiles`, công tắc Đồ họa Mới/Tạm, biến thể combo trong `SpriteAnimator` |
| 2026-12-17 | C5 | `FixedDungeon` chung cho Mỏ và Rừng; mini-boss rừng, Lão Gạc Tro (`AntlerArena`, `FireRing`), sương 10 nguồn sáng, đóng băng Hơi Ấm; ghép ngẫu nhiên không còn dùng cho rừng |
| 2026-12-12 | C2 | Mục 6.17 Mỏ cố định (FloorData, WorldFlags, FloorGraph, MineTravel, vật thể thế giới); mục 6.5 ghép ngẫu nhiên giờ chỉ cho rừng |
| 2026-12-12 | C1.6 sửa | Quy ước phím debug tránh phím editor; bộ nhớ bấm đòn đặc biệt |
| 2026-12-11 | C1.6 | Mục 6.16: phòng thử nghiệm, hình nộm, số sát thương, ô đặc biệt trên HUD, bot phòng thử nghiệm |
| 2026-12-11 | C1.4 | Mục 6.16 lõi chiến đấu cải tổ: `AttackStep`, `HitEffects`, `WeaponSpecial`, `CombatArea`, kỹ năng (`SkillData`, `SkillLoadout`, `PlayerSkills`), né sát đòn, đỡ đòn, save `skills` |
| 2026-12-11 | C1.1 | Input: thêm `special`, `skill_move`, `skill_combat`, `skill_spell` (13 action); save v2, save cũ thành `slot_1.v1.json` |
| 2026-12-11 | 0.19 | Lô Rừng Tro: mục 6.14 nội dung rừng, 6.15 phòng trọ (`InnBook`, `CustomerDB`, chuỗi nhiệm vụ), save thêm `antler_defeated`, `inn_rooms` |
| 2026-12-04 | 0.18 | S5: mục 6.11 giờ chơi + hết demo, `play_time` trong save |
| 2026-12-04 | 0.17 | S4: mục 6.10 mở đầu + gợi ý, `show_hints` trong settings.cfg |
| 2026-12-04 | 0.16 | S3: mục 6.9 nhiệm vụ, `quests` trong save |
| 2026-12-04 | 0.15 | S2: thân thiết (`affinity`, `forge_discount_percent` trong save) |
| 2026-12-04 | 0.14 | S1: mục 6.7 hội thoại, `story_flags` trong save |
| 2026-12-04 | 0.13 | S0: mục 6.6 Lò Rèn, `weapon_levels` trong save, bỏ đổi vàng lấy than |
| 2026-12-04 | 0.12 | L5: `food_buff` trong save, buff món trong `ItemData`, `CookPanel`, khách theo cấp lửa |
| 2026-12-04 | 0.11 | L4: phòng boss trong `MineLayout`, `HollowForeman`, `BossBar`, `foreman_defeated` trong save |
| 2026-12-04 | 0.10 | L3: đòn tụ lực, `mining_damage`, `owned_weapons` trong save, `WeaponPanel` |
| 2026-12-04 | 0.9 | L2: `windup_sfx`, `super_armor`/STUNNED, 3 quái mới, `ThrownRock` |
| 2026-12-04 | 0.8 | L0: đổi vàng lấy than; L1: mục 6.5 mỏ ghép theo seed, navigation bake lúc chạy, lớp `Enemy` có tầm nhìn |
| 2026-11-28 | 0.7 | VS-E1: mục 6.4 Ngọn Lửa Gốc, vỉa than, mô phỏng kinh tế; save thêm `hearth_level`, `hearth_letters` |
| 2026-11-28 | 0.6 | VS-A: mục 6.1 cài đặt, 6.2 âm thanh, 6.3 theme; bỏ `settings` khỏi save; `allowed_errors`, physics interpolation |
| 2026-11-27 | 0.1 | Bản khởi tạo |
| 2026-11-27 | 0.5 | Thêm mục 9.1 Quy ước scene 2D (mốc 1.2) |
| 2026-11-27 | 0.4 | Mốc 1.1: autoload đã đăng ký, integer scaling, cảnh báo untyped, main scene |
| 2026-11-27 | 0.3 | Chốt collision layers (6 layer, hitbox dò hurtbox) và Input Map (9 action, thêm `pause`); ghi rủi ro Tab |
| 2026-11-27 | 0.2 | Chốt nguyên tắc kiến trúc, 4 autoload, Resource + ID, save JSON, static typing; thêm mục 5.1 Localization; đề xuất collision 6 layer, input `movement_*`, cấu hình TECH-003 |
| 2026-12-18 | — | Mục 6.19: nhân viên quán (`StaffRoster`, `StaffWork`, khóa save `staff`) |
| 2026-12-18 | — | Mục 8: cột tay cầm, `InputGlyphs`, `InputWatcher`, đổi nút tay cầm (Lô Hoàn Thiện P2) |
| 2026-12-18 | — | Mục 9.2: preset xuất Windows `windows_demo` / `windows_full_debug` (Lô Hoàn Thiện P4) |
| 2026-12-24 | — | Art S3: `TavernDecor`, `MineFloorDressing` (mục 10) |
| 2026-12-24 | — | Mục 6.20: Tàn Tích (C6) |
| 2026-12-24 | — | Mục 10: `ThoughtBand`, `FightCamera`, `art_phase()` (A9) |
| 2026-12-24 | — | Mục 10: `ForestTrees`, `PlayerGlow`, `FigurePixels` (A10) |
| 2026-12-25 | — | Mục 6.21 chiến đấu v2 và phòng Mỏ v2; lớp va chạm 7 (Lô D1) |
| 2026-12-25 | — | Mục 6.23: cảnh kết trận, ánh sáng rừng, chất vũ khí (Lô D2.1) |
| 2026-12-25 | — | Mục 6.24: Tàn Tích 5 tầng, `TavernFolk`, xem bot (Lô D3) |
| 2026-12-26 | — | Mục 6.25: Tầng Hầm, cảnh kết, `RoadAdvice`, bot trọn game (Lô D4) |
| 2026-12-26 | — | Mục 6.26: nhạc, tiếng nền, trộn âm, độ khó, buổi tối (Lô D5) |
| 2026-12-27 | — | Mục 6.27: thành tựu, menu, bot tay cầm, máy quay, đo hiệu năng (Lô D6) |
| 2026-12-31 | — | Mục 6.28: chép save sang thư mục tên mới, `ScreenFit`, bản demo cắt, quay phim dàn cảnh (Lô D6.1) |
| 2026-12-31 | — | Mục 6.29: `EnemyArt`, `MarenArt`, `HeldWeapon`, bảng cử chỉ trong art, `TimingLock` (Lô D7) |
| 2026-12-31 | — | Mục 6.30: `HallWalker`, `GuestVisit`, `FolkPose`, `TableDish`, `StoveLife` (Lô D7) |
| 2026-12-31 | — | Mục 6.31: `SafeFile`, `SaveCheck`, `SaveTrouble`, `ErrorLog`, bot bấm loạn, đo bộ nhớ (Lô D7) |
| 2026-12-31 | — | Mục 6.31: `MusicTrack.version`, `MusicTrack.hush` (Lô D7.1) |
| 2026-12-31 | — | `TavernHallArt.PICTURES`/`LAMPS`, `TavernDayNight.room_light()` theo cấp lửa; tranh cấp 6–8 bị cắt khỏi demo (Lô D7.1) |
