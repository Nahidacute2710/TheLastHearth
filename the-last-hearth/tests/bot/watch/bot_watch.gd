extends CanvasLayer
## D3 (A): watch the playtest bot play, from the main menu of a debug build ("Xem bot chơi") or with
## `-- watch_bot` on the command line (xem_bot.bat). Choose the bot's style, where it plays (a whole
## stretch of the game or one boss) and its weapon; then pause, 0.5x–4x, restart, leave. A strip at the
## bottom says what the bot is about to do.
## The player's own save and settings are never written: from the first click on Start until the
## session is wiped again, SaveManager points at WATCH_DIR (test_bot_watch.gd).
## Keys: Space pause, - and + speed, Esc leaves.
## A tool for the developer: Vietnamese only, and the demo build leaves tests/ out.

const WATCH_DIR: String = "user://bot_watch/"
const BOT: String = "res://tests/bot/bot_player.gd"
const FIGHTER: String = "res://tests/bot/mini_boss_fighter.gd"
const TRIALS: String = "res://tests/bot/bot_trials.gd"
const INTENT: String = "res://tests/bot/watch/bot_intent.gd"
const BotLogger: GDScript = preload("res://tests/bot/bot_logger.gd")

const STYLES: Array = [[&"normal", "Người chơi thường"], [&"good", "Người chơi giỏi"], [&"poor", "Người chơi kém"]]
## id, name. Stretches first (trial id), then "boss:<target of mini_boss_fighter.gd>".
const PLACES: Array = [
	["demo", "Bản demo, từ Chơi mới"], ["forest", "Rừng Tro, từ lúc mở khu"], ["ruins", "Tàn Tích, từ lúc mở khu"],
	["cellar", "Tầng Hầm và cái kết"], ["story", "Trọn game, từ Chơi mới"],
	["boss:overseer", "Mỏ 1: Đốc Công Xích"], ["boss:demolisher", "Mỏ 2: Kẻ Phá Đá Rỗng"], ["boss:brood", "Mỏ 3: Bọ Mẹ Than"], ["boss:foreman", "Mỏ: Quản Đốc Rỗng"],
	["boss:alpha", "Rừng 1: Sói Đầu Đàn"], ["boss:snuffer", "Rừng 2: Kẻ Tắt Đèn"], ["boss:elder", "Rừng 3: Gốc Rễ Cổ Thụ"], ["boss:mother", "Rừng 4: Mẹ Đốm Tro"], ["boss:antler", "Rừng: Lão Gạc Tro"],
	["boss:captain", "Tàn Tích 1: Đội Trưởng Cấm Vệ"], ["boss:bakers", "Tàn Tích 2: Vợ Chồng Thợ Bánh"], ["boss:scribe", "Tàn Tích 3: Kẻ Chép Tên"], ["boss:librarian", "Tàn Tích 4: Thủ Thư Mù"], ["boss:torchbearer", "Tàn Tích 5: Người Rước Đuốc"], ["boss:celebrant", "Tàn Tích: Chủ Lễ Rỗng"],
	["boss:breath", "Tầng Hầm: Hơi Thở"],
]
const WEAPONS: Array = [["rusty_pickaxe", "Cuốc Chim"], ["kitchen_cleaver", "Dao Phay Bếp"], ["smith_hammer", "Búa Thợ Rèn"], ["woodcutter_axe", "Rìu Tiều Phu"]]
const SPEEDS: Array[float] = [0.5, 1.0, 1.5, 2.0, 3.0, 4.0]
const NORMAL_SPEED: int = 1

var speed_index: int = NORMAL_SPEED
var paused: bool = false
## The bot at work (bot_player.gd or mini_boss_fighter.gd), null on the choice page.
var bot: Node = null

var _main: Node = null
var _kept_save_dir: String = ""
var _kept_settings_dir: String = ""
var _kept_autosave: bool = true
var _kept_hints: bool = true
var _watching: bool = false
var _place: String = ""
var _weapon: StringName = &""
var _trial_done: bool = false
var _game_was_paused: bool = false
var _errors: Logger = null
var _intent: RefCounted = null
var _choices: Dictionary[String, OptionButton] = {}
var _menu: Control = null
var _strip: Control = null
var _says: Label = null
var _speed_label: Label = null
var _pause_button: Button = null


func open(main_node: Node) -> void:
	_main = main_node
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_menu()
	_build_strip()
	_main.call(&"hide_menu")


func is_watching() -> bool:
	return _watching


# --- one game -------------------------------------------------------------------------------------

## Starts a new game in the watch folder and hands it to the bot.
func start(style: StringName, place: String, weapon: StringName, seed_value: int = 0) -> void:
	_borrow_saves()
	_watching = true
	_place = place
	_weapon = weapon
	_trial_done = false
	var number: int = seed_value if seed_value > 0 else randi_range(1, 99999)
	_intent = (load(INTENT) as GDScript).new() as RefCounted
	_errors = BotLogger.new() as Logger
	OS.add_logger(_errors)
	if place.begins_with("boss:"):
		_main.call(&"start_new_game", false)
		bot = (load(FIGHTER) as GDScript).new() as Node
		get_tree().root.add_child(bot)
		bot.call(&"setup", {"target": place.trim_prefix("boss:"), "style": String(style), "seed": str(number), "weapon": String(weapon), "minutes": "60"}, _errors)
	else:
		_main.call(&"show_menu")  # the bot clicks New Game itself, like a player
		bot = (load(BOT) as GDScript).new() as Node
		get_tree().root.add_child(bot)
		bot.call(&"setup", _main, style, number, false)
		if place == "story":
			bot.call(&"play_story")
		EventBus.level_changed.connect(_on_level_changed)
	bot.name = "WatchedBot"
	_menu.hide()
	_strip.show()
	set_speed(speed_index)


func _on_level_changed(level_id: StringName) -> void:
	if level_id != SceneRouter.TAVERN or _trial_done:
		return
	_trial_done = true
	if _place not in ["demo", "story"]:
		var trials: GDScript = load(TRIALS) as GDScript
		if _place == "ruins":
			trials.call(&"ruins", bot)
		elif _place == "cellar":
			trials.call(&"cellar", bot)
			return  # the pickaxe forged to the end, like in the Ruins
		else:
			trials.call(&"forest", bot)
	var weapon: WeaponData = ItemDB.get_item(_weapon) as WeaponData
	if not GameState.owned_weapons.has(_weapon):
		GameState.owned_weapons.append(_weapon)
	(bot.get(&"weapon_order") as Array).push_front(_weapon)
	GameState.equip_weapon(weapon)


## Ends the bot's game; nothing of it stays in memory, and the player's folders come back last.
func stop() -> void:
	if not _watching:
		return
	_watching = false
	set_paused(false)
	if EventBus.level_changed.is_connected(_on_level_changed):
		EventBus.level_changed.disconnect(_on_level_changed)
	if bot != null and is_instance_valid(bot):
		var hands: Variant = bot.get(&"input") if bot.get(&"input") != null else bot.get(&"_input")
		if hands != null:
			(hands as RefCounted).call(&"release_all")
			(hands as RefCounted).call(&"tick")
		bot.queue_free()
	bot = null
	if _errors != null:
		OS.remove_logger(_errors)
		_errors = null
	Vfx.base_speed = 1.0
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60))
	_main.call(&"back_from_watch")
	GameState.start_new_game()
	_give_saves_back()
	_strip.hide()
	_menu.show()


func leave() -> void:
	stop()
	_main.call(&"show_menu")
	queue_free()


## The window was closed while the bot played: the player's folders are given back all the same.
func _exit_tree() -> void:
	if _watching:
		stop()


func _borrow_saves() -> void:
	if _kept_save_dir != "":
		return
	_kept_save_dir = SaveManager.save_dir
	_kept_settings_dir = SaveManager.settings_dir
	_kept_autosave = SaveManager.autosave_enabled
	DirAccess.make_dir_recursive_absolute(WATCH_DIR)
	for file_name: String in DirAccess.get_files_at(WATCH_DIR):
		DirAccess.remove_absolute(WATCH_DIR.path_join(file_name))
	SaveManager.save_dir = WATCH_DIR
	SaveManager.settings_dir = WATCH_DIR
	SaveManager.autosave_enabled = true
	_kept_hints = SaveManager.settings.show_hints
	SaveManager.settings.show_hints = false


func _give_saves_back() -> void:
	if _kept_save_dir == "":
		return
	SaveManager.save_dir = _kept_save_dir
	SaveManager.settings_dir = _kept_settings_dir
	SaveManager.autosave_enabled = _kept_autosave
	SaveManager.settings.show_hints = _kept_hints
	SaveManager.last_error_key = &""
	_kept_save_dir = ""


# --- pause and speed ------------------------------------------------------------------------------

## Physics ticks grow with the speed, so a step stays 1/60 s of game time: nothing tunnels at 4x.
func set_speed(index: int) -> void:
	speed_index = clampi(index, 0, SPEEDS.size() - 1)
	_speed_label.text = "%s×" % String.num(SPEEDS[speed_index], 1).trim_suffix(".0").replace(".", ",")
	if not _watching:
		return
	Vfx.base_speed = SPEEDS[speed_index]
	Engine.time_scale = SPEEDS[speed_index]
	Engine.physics_ticks_per_second = maxi(roundi(60.0 * SPEEDS[speed_index]), 60)


func set_paused(on: bool) -> void:
	if on == paused or bot == null and on:
		return
	paused = on
	if on:
		_game_was_paused = get_tree().paused
		get_tree().paused = true
	else:
		get_tree().paused = _game_was_paused
	if bot != null and is_instance_valid(bot):
		bot.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_ALWAYS
	_pause_button.text = "Chạy tiếp" if on else "Tạm dừng"


func _process(delta: float) -> void:
	if not _watching or bot == null or paused:
		return
	if bool(bot.get(&"finished")):
		var won: bool = bool(bot.get(&"_won")) if _place.begins_with("boss:") else true
		_says.text = "Xong. %s" % ("Bot thắng." if won else "Bot chịu thua sau mấy lượt.")
		return
	_says.text = "Bot: " + String(_intent.call(&"of_fighter" if _place.begins_with("boss:") else &"of_player", bot, delta))


## Real keys belong to the watcher: Maren must not hear them.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not _watching or key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo:
		return
	match key.physical_keycode if key.physical_keycode != 0 else key.keycode:
		KEY_SPACE:
			set_paused(not paused)
		KEY_MINUS, KEY_KP_SUBTRACT:
			set_speed(speed_index - 1)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			set_speed(speed_index + 1)
		KEY_ESCAPE:
			stop()


# --- the two pages --------------------------------------------------------------------------------

func _build_menu() -> void:
	_menu = ColorRect.new()
	(_menu as ColorRect).color = Color(0.086, 0.078, 0.11)
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 6)
	center.add_child(rows)
	var title: Label = Label.new()
	title.text = "Xem bot chơi"
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_add_choice(rows, "style", "Kiểu bot", STYLES)
	_add_choice(rows, "place", "Nơi chơi", PLACES)
	_add_choice(rows, "weapon", "Vũ khí", WEAPONS)
	var note: Label = Label.new()
	note.text = "Bot dùng save riêng, save của bạn không đổi.\nPhím: Cách = tạm dừng, - và + = tốc độ, Esc = thôi xem."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(note)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(buttons)
	var go: Button = _add_button(buttons, "Bắt đầu", start_chosen)
	_add_button(buttons, "Về menu", leave)
	go.grab_focus()


func _add_choice(rows: Control, id: String, label_text: String, options: Array) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	rows.add_child(row)
	var label: Label = Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 80
	row.add_child(label)
	var choice: OptionButton = OptionButton.new()
	choice.custom_minimum_size.x = 220
	for option: Array in options:
		choice.add_item(option[1])
	row.add_child(choice)
	_choices[id] = choice


func start_chosen() -> void:
	start(STYLES[_choices["style"].selected][0], PLACES[_choices["place"].selected][0], StringName(WEAPONS[_choices["weapon"].selected][0]))


## Bottom right: the boss bar, the minimap and Maren's slots stay in sight.
func _build_strip() -> void:
	_strip = PanelContainer.new()
	_strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.offset_left = 200.0
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.086, 0.078, 0.11, 0.85)
	back.content_margin_left = 4.0
	_strip.add_theme_stylebox_override(&"panel", back)
	add_child(_strip)
	var row: HBoxContainer = HBoxContainer.new()
	_strip.add_child(row)
	_says = Label.new()
	_says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_says.clip_text = true
	row.add_child(_says)
	_pause_button = _add_button(row, "Tạm dừng", func() -> void: set_paused(not paused))
	_add_button(row, "-", func() -> void: set_speed(speed_index - 1))
	_speed_label = Label.new()
	row.add_child(_speed_label)
	_add_button(row, "+", func() -> void: set_speed(speed_index + 1))
	_add_button(row, "Thoát", stop)
	for button: Node in row.get_children():
		if button is Button:
			(button as Button).focus_mode = Control.FOCUS_NONE  # the bot's keys must not press them
	_strip.hide()


func _add_button(into: Control, text: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.theme_type_variation = &"CompactButton" if into.get_parent() == _strip else &""
	button.pressed.connect(pressed)
	into.add_child(button)
	return button
