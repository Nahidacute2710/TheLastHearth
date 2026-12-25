extends "res://tests/test_case.gd"
## A9 part 1: Maren's thoughts sit on a band at the bottom of the screen, mechanic prompts sit over
## the target's head, neither covers a figure, the HUD or the other; the boss is never under his bar.

const CAPTAIN: String = "res://scenes/enemies/ruins/guard_captain.tscn"


func _hall(room_id: StringName, floor_number: int) -> Rect2:
	await start_main()
	TranslationServer.set_locale("vi")
	GameState.unlock_area(GameState.RUINS_AREA)
	GameState.set_flag(VaelRuins.ARRIVAL_FLAG)
	MineTravel.next_ruins_floor = floor_number
	router().call("go_to", &"ruins", &"entrance")
	await wait(0.8)
	player().call("set_god_mode", true)
	var ruins: Node2D = level()
	var rooms: Array[Dictionary] = ruins.get("rooms")
	var room: Rect2 = rooms[int(ruins.call("room_index_of", room_id))]["rect"]
	return Rect2(ruins.to_global(room.position), room.size)


func _put(node: Node2D, at: Vector2) -> void:
	node.global_position = at
	node.reset_physics_interpolation()


func _band() -> ThoughtBand:
	return main.get_node("UILayer/ThoughtBand") as ThoughtBand


func _screen(node: Node2D, rect: Rect2) -> Rect2:
	return node.get_canvas_transform() * rect


func test_marens_line_is_on_the_bottom_band_clear_of_the_hud_and_of_everyone() -> void:
	var room: Rect2 = await _hall(&"V1-12", 1)
	# At the south wall (three tiles thick since D3): the place where a band at the bottom could cover her.
	_put(player(), Vector2(room.get_center().x, room.end.y - 52.0))
	await wait_physics(10)
	_band().clear()
	EventBus.maren_spoke.emit(TranslationServer.translate(&"MAREN_HINT_NAMES"), 4.0)
	EventBus.maren_spoke.emit("second", 1.0)
	await wait(1.0)
	var band: Rect2 = _band().get_global_rect()
	check(_band().visible, "the band shows")
	check_eq(_band().get_text(), TranslationServer.translate(&"MAREN_HINT_NAMES"), "her line, the second one waits")
	check(band.end.y <= 360.0 and band.position.y >= 300.0, "at the bottom of the screen (%s)" % band)
	check(band.position.x >= 8.0 + 4.0 * 24.0, "right of the four skill slots")
	check(not band.intersects(_screen(player(), FigureBounds.of(player()))), "not over Maren at the south wall")
	check(level().find_children("*", "WorldText", true, false).is_empty(), "nothing floats over her head")
	EventBus.toast_requested.emit("toast")
	await wait(0.2)
	var toast: Control = main.get_node("UILayer/Toast") as Control
	check(toast.get_global_rect().end.y <= band.position.y, "messages move up above the band")
	await wait(3.2)
	check_eq(_band().get_text(), "second", "then the next line")
	await wait(1.2)
	check(not _band().visible, "gone after its time")
	tree.paused = true
	EventBus.maren_spoke.emit("paused", 0.5)
	await wait(0.8)
	check(_band().is_showing(), "waits while the game is paused")
	tree.paused = false


func test_prompts_stay_over_the_target_and_off_maren() -> void:
	var room: Rect2 = await _hall(&"V1-12", 1)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	var boss: Enemy = (load(CAPTAIN) as PackedScene).instantiate() as Enemy
	(level() as Level).add_enemy(boss, room.get_center())
	boss.set_physics_process(false)
	boss.add_to_group(FightCamera.BOSS_GROUP)
	var tall: float = FigureBounds.of(boss).size.y
	# Below, right on top of the usual text place, and beside.
	for offset: Vector2 in [Vector2(0, 40), Vector2(0, -tall - 4.0), Vector2(30, -20)]:
		_put(player(), boss.global_position + offset)
		var first: WorldText = WorldText.over(boss, tr_vi(&"CAPTAIN_STUCK_PROMPT"), Color.WHITE, 3.0)
		var second: WorldText = WorldText.over(boss, "II", Color.WHITE, 3.0)
		await wait(0.6)
		var name: String = "Maren at %s" % offset
		check(not first.get_text_rect().intersects(FigureBounds.of(boss)), name + ": not on the boss")
		check(not first.get_text_rect().intersects(FigureBounds.of(player())), name + ": not on Maren")
		check(first.global_position.y < boss.global_position.y - 20.0, name + ": over the target")
		check(not first.get_text_rect().intersects(second.get_text_rect()), name + ": two prompts do not overlap")
		var shown: Rect2 = _screen(first, first.get_text_rect())
		check(Rect2(0, 0, 640, 360).encloses(shown), name + ": on screen")
		# It follows the target.
		var before: float = first.global_position.x
		boss.global_position.x += 24.0
		await wait_physics(4)
		check(absf(first.global_position.x - before) > 8.0, name + ": follows it")
		boss.global_position.x -= 24.0
		first.free()
		second.free()
	# The target can vanish midway (BUG-002).
	var lost: WorldText = WorldText.over(boss, "gone", Color.WHITE, 3.0)
	boss.free()
	await wait_physics(4)
	check(not is_instance_valid(lost), "a line whose target is freed goes away")


func tr_vi(key: StringName) -> String:
	return TranslationServer.translate(key)


func test_the_celebrant_is_never_under_his_bar() -> void:
	await _hall(&"V5-13", 5)
	var boss: HollowCelebrant = null
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is HollowCelebrant:
			boss = enemy as HollowCelebrant
	check(boss != null, "the Celebrant is there")
	if boss == null:
		return
	_put(player(), boss.arena.get_center() + Vector2(0, 60))
	await wait(0.6)
	check(boss.is_in_group(FightCamera.BOSS_GROUP), "the fight frames him")
	boss.set_physics_process(false)
	var bar: Control = main.get_node("UILayer/BossBar") as Control
	check(bar.visible, "his bar shows")
	# He stands at the upper furnace; Maren far below and near.
	_put(boss, boss.arena.get_center() + Vector2(0, -66))
	for below: float in [40.0, 90.0, 130.0]:
		_put(player(), boss.arena.get_center() + Vector2(20, below))
		EventBus.maren_spoke.emit("Tro", 2.0)
		await wait(1.2)
		var figure: Rect2 = _screen(boss, FigureBounds.of(boss))
		var maren: Rect2 = _screen(player(), FigureBounds.of(player()))
		check(figure.position.y >= bar.get_global_rect().end.y, "Maren %d below: his whole head is under the bar's edge (%s, bar to %s)" % [below, figure, bar.get_global_rect().end.y])
		check(maren.end.y <= 360.0 - ScreenInsets.bottom(tree), "Maren %d below: she is above the band (%s)" % [below, maren])
		_band().clear()
	boss.remove_from_group(FightCamera.BOSS_GROUP)
	EventBus.boss_fight_ended.emit(false)
	await wait(1.5)
	var camera: Camera2D = player().get_node("%Camera") as Camera2D
	check_eq(camera.position, Vector2.ZERO, "after the fight the camera is back on Maren")


## D2: a freed creature's last words lay over the ones still standing next to it.
func test_last_words_cover_nobody() -> void:
	var room: Rect2 = await _hall(&"V1-12", 1)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	var crowd: Array[Enemy] = []
	for offset: Vector2 in [Vector2.ZERO, Vector2(-26, -14), Vector2(24, -20), Vector2(0, -44)]:
		var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
		(level() as Level).add_enemy(miner, room.get_center() + offset)
		miner.set_physics_process(false)
		crowd.append(miner)
	_put(player(), room.get_center() + Vector2(10, 40))
	await wait_physics(3)
	var words: WorldText = WorldText.farewell(crowd[0], tr_vi(&"CAPTAIN_STUCK_PROMPT"), Color.WHITE, 1.6)
	var other: WorldText = WorldText.farewell(crowd[1], tr_vi(&"CAPTAIN_STUCK_PROMPT"), Color.WHITE, 1.6)
	crowd[0].free()
	await wait(0.4)
	for i: int in range(1, crowd.size()):
		check(not words.get_text_rect().intersects(FigureBounds.of(crowd[i])), "not over miner %d" % i)
	check(not words.get_text_rect().intersects(FigureBounds.of(player())), "not over Maren")
	check(not words.get_text_rect().intersects(other.get_text_rect()), "two farewells do not overlap")
	check(is_instance_valid(words), "the words outlive the body")
	await wait(1.7)
	check(not is_instance_valid(words), "and go away by themselves")


## D3: a whole sentence folds into rows on a dark band. The Celebrant's last words, the heart of the
## story, ran under the minimap and over the burning ring.
func test_a_long_line_folds_and_stays_whole() -> void:
	await start_main()
	router().call("go_to", &"tavern", &"entrance")
	await wait(0.4)
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for key: StringName in [&"MEMORY_CELEBRANT_1", &"WORKER_ANSELM_THANKS_1"]:
			var line: WorldText = WorldText.over(player(), TranslationServer.translate(key), Color.WHITE, 1.0)
			await wait(0.1)
			var rows: PackedStringArray = line.get("_rows")
			check(rows.size() > 1, "%s %s folds" % [locale, key])
			check_eq(" ".join(rows), " ".join(String(TranslationServer.translate(key)).split(" ", false)), "no word is lost")
			check(line.get_text_rect().size.x <= WorldText.MAX_WIDTH + 14.0, "narrow enough to pass between the minimap and the other side")
			line.queue_free()
			await wait(0.05)
	var small: WorldText = WorldText.over(player(), "Hm.", Color.WHITE, 0.5)
	check_eq((small.get("_rows") as PackedStringArray).size(), 1 if small.get_text_rect().size.x < WorldText.MAX_WIDTH else 0, "a short one stays one row")
