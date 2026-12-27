extends "res://tests/test_case.gd"
## D5: three levels that only turn factors, chosen at New Game, changed in the pause menu, kept in the
## save; saves of the D4 build open on Normal.

const FIXTURES: String = "res://tests/fixtures/saves/"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _strike(amount: int) -> int:
	var maren: Player = player() as Player
	var before: int = maren.get_health().current_health
	maren.get_hurtbox()._invulnerable_time_left = 0.0
	maren.get_hurtbox().receive_hit(amount, Vector2(1, 0), maren)
	return before - maren.get_health().current_health


func test_new_game_asks_and_normal_has_the_focus() -> void:
	await boot_to_menu()
	(main.find_child("NewGameButton", true, false) as Button).pressed.emit()
	var menu: MainMenu = main.find_child("MainMenu", true, false) as MainMenu
	check(menu.is_choosing_difficulty(), "it asks how hard")
	check(level() == null, "nothing has begun")
	var choice: DifficultyChoice = main.find_child("DifficultyChoice", true, false) as DifficultyChoice
	check(choice.get_button(Difficulty.Level.NORMAL).has_focus(), "Normal is chosen by one press")
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for id: int in Difficulty.ORDER:
			check(tr(Difficulty.NAME_KEYS[id]) != String(Difficulty.NAME_KEYS[id]) and tr(Difficulty.TEXT_KEYS[id]) != String(Difficulty.TEXT_KEYS[id]), "%s text of level %d" % [locale, id])
	choice.get_button(Difficulty.Level.HARD).pressed.emit()
	await wait(0.4)
	check(level() != null, "the game begins")
	check_eq(int(_state().get("difficulty")), Difficulty.Level.HARD, "on Hard")
	check_eq(int(tree.root.get_node("SaveManager").call("read_save")["data"]["game_state"]["difficulty"]), Difficulty.Level.HARD, "and it is in the save")


func test_the_pause_menu_changes_it_at_any_time() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var pause: PauseMenu = main.find_child("PauseMenu", true, false) as PauseMenu
	pause.open()
	check_eq(pause.get_difficulty_text(), "Difficulty: Normal", "the menu shows it")
	var button: Button = main.find_child("DifficultyButton", true, false) as Button
	button.pressed.emit()
	check_eq(int(_state().get("difficulty")), Difficulty.Level.HARD, "Normal → Hard")
	check_eq(pause.get_difficulty_text(), "Difficulty: Hard", "shown at once")
	button.pressed.emit()
	check_eq(int(_state().get("difficulty")), Difficulty.Level.STORY, "Hard → Story")
	var saves: Node = tree.root.get_node("SaveManager")
	saves.call("save_game")
	_state().call("set_difficulty", Difficulty.Level.NORMAL)
	saves.call("load_game")
	check_eq(int(_state().get("difficulty")), Difficulty.Level.STORY, "it is saved with the game")
	pause.close()


func test_it_turns_damage_and_healing_of_maren_only() -> void:
	await start_main()
	var maren: Player = player() as Player
	maren.get_health().reset(40)
	var hud: Node = main.find_child("HUD", true, false)
	var taken: Dictionary[int, int] = {}
	for id: int in Difficulty.ORDER:
		_state().call("set_difficulty", id)
		maren.get_health().reset(40)
		var sum: int = 0
		for i: int in 8:
			sum += _strike(1)
		taken[id] = sum
		check_eq(int(hud.get("current_health")), maren.get_health().current_health, "the HUD shows what is left")
	check_eq(taken[Difficulty.Level.NORMAL], 8, "Normal: nothing changed")
	check_eq(taken[Difficulty.Level.STORY], 4, "Story: half")
	check_eq(taken[Difficulty.Level.HARD], 10, "Hard: a quarter more")
	var healed: Dictionary[int, int] = {}
	for id: int in Difficulty.ORDER:
		_state().call("set_difficulty", id)
		maren.get_health().reset(40)
		maren.get_health().take_damage(30)
		for i: int in 10:
			maren.get_health().heal(1)
		healed[id] = maren.get_health().current_health - 10
	check_eq(healed[Difficulty.Level.NORMAL], 10, "Normal heals as before")
	check_eq(healed[Difficulty.Level.STORY], 15, "Story heals more")
	check_eq(healed[Difficulty.Level.HARD], 9, "Hard heals less")
	_state().call("set_difficulty", Difficulty.Level.HARD)
	maren.get_health().heal(maren.get_health().max_health)
	check_eq(maren.get_health().current_health, maren.get_health().max_health, "a full rest is a full rest")
	var stranger: HealthComponent = HealthComponent.new()
	level().add_child(stranger)
	stranger.reset(10)
	stranger.take_damage(4)
	stranger.heal(2)
	check_eq(stranger.current_health, 8, "nobody else is touched")


func test_warnings_last_longer_on_story_and_shorter_on_hard() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var frames: Dictionary[int, int] = {}
	for id: int in Difficulty.ORDER:
		_state().call("set_difficulty", id)
		var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
		level().get_node("%Entities").add_child(miner)
		miner.global_position = player().global_position + Vector2(18, 0)
		(player() as Player).set_god_mode(true)
		await wait_physics(2)
		miner.set_target(player())
		miner.moves.start(miner.moves.moves[0])  # always the same blow
		for i: int in 400:
			await tree.physics_frame
			if miner.state == Enemy.State.WINDUP:
				frames[id] = int(frames.get(id, 0)) + 1
			elif frames.has(id):
				break
		miner.free()
		await wait_physics(2)
	check(frames[Difficulty.Level.STORY] > frames[Difficulty.Level.NORMAL], "longer on Story: %s" % frames)
	check(frames[Difficulty.Level.HARD] < frames[Difficulty.Level.NORMAL], "shorter on Hard: %s" % frames)


## Written by the D4 (cc73ea9) and D5 (5ed0fa3) builds themselves, played by their own bot: one at the
## end of the game, one in the middle of it.
func test_saves_of_the_d4_build_open() -> void:
	await _open_saves_of("d4_")


func test_saves_of_the_d5_build_open() -> void:
	await _open_saves_of("d5_")


func _open_saves_of(build: String) -> void:
	var files: PackedStringArray = []
	for file: String in DirAccess.get_files_at(FIXTURES):
		if file.begins_with(build):
			files.append(file)
	check(files.size() >= 2, "saves to open: %s" % files)
	for file: String in files:
		var text: String = FileAccess.get_file_as_string(FIXTURES + file)
		var old: Dictionary = (JSON.parse_string(text) as Dictionary)["game_state"]
		check_eq(old.has("difficulty"), build != "d4_", "%s: difficulty came with D5" % file)
		write_save_text(text)
		await boot_to_menu()
		var go_on: Button = main.find_child("ContinueButton", true, false) as Button
		check(go_on.visible, "%s: Continue is offered" % file)
		go_on.pressed.emit()
		await wait(0.6)
		check(level() != null, "%s opens in the tavern" % file)
		check_eq(int(_state().get("day")), int(old["day"]), "%s: day" % file)
		check_eq(int(_state().get("gold")), int(old["gold"]), "%s: gold" % file)
		check_eq(int(_state().get("hearth_level")), int(old["hearth_level"]), "%s: Hearth" % file)
		check_eq(int(_state().get("difficulty")), Difficulty.Level.NORMAL, "%s goes on on Normal" % file)
		check(main.find_child("DayGoldDisplay", true, false) != null, "%s: HUD" % file)
		tree.root.get_node("SaveManager").call("save_game")
		var again: Dictionary = tree.root.get_node("SaveManager").call("read_save")["data"]["game_state"]
		for key: String in old:
			if key not in ["play_time", "staff", "inn_rooms", "story_flags"]:
				check_eq(str(again.get(key)), str(old[key]), "%s: %s is kept" % [file, key])


## The bots start from bot_runner.gd, which cannot name the class; its numbers have to stay these.
func test_the_numbers_the_bots_use() -> void:
	check_eq([Difficulty.Level.NORMAL, Difficulty.Level.STORY, Difficulty.Level.HARD], [0, 1, 2] as Array, "normal, story, hard")
