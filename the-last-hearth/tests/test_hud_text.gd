extends "res://tests/test_case.gd"
## D5: words never lie across Maren, and the corners of the HUD have a plate behind them.


func test_the_prompt_of_the_supper_table_clears_maren() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var table: SupperTable = SupperTable.new()
	level().add_child(table)
	var prompt: Label = main.find_child("InteractionPrompt", true, false) as Label
	check(prompt != null, "the prompt is there")
	for offset: Vector2 in [Vector2(0, 14), Vector2(10, 4), Vector2(-12, -6), Vector2(0, 22)]:
		table.global_position = player().global_position - offset
		await wait_physics(6)
		await wait(0.1)
		if not prompt.visible:
			continue
		var feet: Vector2 = player().get_global_transform_with_canvas().origin
		var body: Rect2 = Rect2(feet - Vector2(9, 37), Vector2(18, 37))
		check(not body.intersects(Rect2(prompt.position, prompt.size)), "words clear of her with the table at %s" % -offset)


func test_maren_sits_in_the_ending() -> void:
	var frames: SpriteFrames = load("res://assets/characters/innkeeper_sit/chr_innkeeper_sit_v2_frames.tres")
	for id: StringName in [&"sit", &"eat", &"bow"]:
		check(frames.has_animation(id), "seated: %s" % id)
