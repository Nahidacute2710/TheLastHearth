extends "res://tests/test_case.gd"
## TECH-015: what made the late tavern stop for a moment: shut panels laying out their texts at every
## payment, three saves in one frame, rows made anew at every visit.


func test_many_save_requests_in_a_frame_make_one_save_with_the_last_state() -> void:
	await start_main()
	var saves: Node = tree.root.get_node("SaveManager")
	var state: Node = tree.root.get_node("GameState")
	var bus: Node = tree.root.get_node("EventBus")
	await wait(0.2)
	var path: String = saves.call("get_save_path")
	DirAccess.remove_absolute(path)
	bus.emit_signal("autosave_requested")
	state.call("add_gold", 7)
	bus.emit_signal("autosave_requested")
	state.call("add_gold", 5)
	check(not FileAccess.file_exists(path), "not in the middle of the frame")
	await tree.process_frame
	await tree.process_frame
	var saved: Dictionary = (saves.call("read_save") as Dictionary)["data"]["game_state"]
	check_eq(int(saved["gold"]), int(state.get("gold")), "what came after the last request is in the file too")


func test_shut_hearth_panel_waits_and_is_right_when_opened() -> void:
	await start_main()
	var state: Node = tree.root.get_node("GameState")
	var panel: HearthPanel = main.find_child("HearthPanel", true, false) as HearthPanel
	panel.open()
	var before: String = panel.get_gold_text()
	panel.close()
	var letters: Array[Node] = (panel.get("_letter_list") as Node).get_children()
	state.call("add_gold", 13)
	check_eq((panel.get("_gold_label") as Label).text, before, "shut: nothing laid out")
	panel.open()
	check(panel.get_gold_text() != before, "opened: the new amount")
	check_eq((panel.get("_letter_list") as Node).get_children(), letters, "the letters are kept")
	panel.close()


func test_cook_panel_keeps_its_rows_and_updates_them() -> void:
	await start_main()
	var state: Node = tree.root.get_node("GameState")
	var panel: CookPanel = main.find_child("CookPanel", true, false) as CookPanel
	var stove: Node2D = level().find_child("CookingStation", true, false) as Node2D
	check(panel.get_row_count() > 0, "rows are made while the tavern loads")
	panel.open(stove)
	var button: Button = (panel.get("_buttons") as Array)[0]
	check(not panel.is_button_enabled(0), "nothing to cook yet")
	panel.close()
	var recipe: RecipeData = (stove.call("get_offered_recipes") as Array)[0]
	for part: RecipeIngredient in recipe.ingredients:
		(state.get("stash") as Inventory).add(part.item, part.count)
	panel.open(stove)
	check((panel.get("_buttons") as Array)[0] == button, "the same row")
	check(panel.is_button_enabled(0), "and it can be cooked now")
	panel.close()
