extends "res://tests/test_case.gd"
## D6: everything can be done with a gamepad alone. Every menu and panel, on a save where all of it is
## unlocked: something has the focus when it opens, the d-pad reaches every button, B closes it.

const FIXTURE: String = "res://tests/fixtures/saves/d5_finished.json"
const TAVERN: Dictionary[String, String] = {
	"CookingStation": "CookPanel", "WeaponRack": "WeaponPanel", "Forge": "ForgePanel",
	"HearthFlame": "HearthPanel", "MapBoard": "MapPanel", "InnLedger": "InnPanel",
	"HiringBoard": "StaffPanel", "MemoryBook": "MemoryBookPanel", "NameWall": "NameWallPanel",
}


func after_each() -> void:
	await super.after_each()
	InputGlyphs.using_gamepad = false


func _press(index: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		Input.parse_input_event(event)
		await tree.process_frame
		await tree.process_frame


func _node(node_name: String) -> Control:
	return main.find_child(node_name, true, false) as Control


func _enter_the_tavern() -> void:
	write_save_text(FileAccess.get_file_as_string(FIXTURE))
	await boot_to_menu()
	await _press(JOY_BUTTON_A)  # Continue has the focus
	await wait(0.8)
	check(level() != null, "A on Continue starts the game")


## Buttons, sliders and switches a player could want to press.
func _controls(panel: Control) -> Array[Control]:
	var result: Array[Control] = []
	for node: Node in panel.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control is ScrollBar or control.focus_mode != Control.FOCUS_ALL or not control.is_visible_in_tree():
			continue
		if control is BaseButton and (control as BaseButton).disabled and control.tooltip_text == "":
			continue
		result.append(control)
	return result


## Walks from the focused control in the four directions, as the d-pad does.
func _check_reach(panel: Control, what: String) -> void:
	var start: Control = tree.root.gui_get_focus_owner()
	check(start != null and panel.is_ancestor_of(start), "%s: something has the focus (%s)" % [what, start])
	if start == null:
		return
	var reached: Array[Control] = [start]
	var at: int = 0
	while at < reached.size():
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var next: Control = reached[at].find_valid_focus_neighbor(side)
			if next != null and not reached.has(next):
				check(panel.is_ancestor_of(next), "%s: the focus stays in the panel (%s)" % [what, next.get_path()])
				if panel.is_ancestor_of(next):
					reached.append(next)
		at += 1
	for control: Control in _controls(panel):
		check(reached.has(control), "%s: the d-pad reaches %s '%s'" % [what, panel.get_path_to(control), control.get(&"text")])


func _check_and_close(panel_name: String) -> void:
	await wait_physics(3)
	var panel: Control = _node(panel_name)
	check(panel.is_visible_in_tree(), "%s opens" % panel_name)
	_check_reach(panel, panel_name)
	await _press(JOY_BUTTON_B)
	check(not panel.is_visible_in_tree(), "B closes %s" % panel_name)
	if panel.is_visible_in_tree():
		panel.call("close")
	await wait_physics(1)


func test_the_tavern() -> void:
	await _enter_the_tavern()
	GameState.staff.dismiss(&"cook")
	for entity: String in TAVERN:
		var thing: Node = level().find_child(entity, true, false)
		check(thing != null, "%s in the tavern" % entity)
		if thing != null:
			(thing.find_child("Interactable", true, false) as Interactable).interacted.emit(player())
			await _check_and_close(TAVERN[entity])
	EventBus.cellar_panel_requested.emit()
	await _check_and_close("CellarPanel")
	await tap(&"inventory")
	await _check_and_close("InventoryPanel")


func test_down_below() -> void:
	await _enter_the_tavern()
	EventBus.skill_altar_requested.emit()
	await _check_and_close("SkillAltarPanel")
	EventBus.blessing_altar_requested.emit("x", GameState.blessings.draw(RandomNumberGenerator.new()))
	await _check_and_close("BlessingPanel")


func test_the_menus() -> void:
	write_save_text(FileAccess.get_file_as_string(FIXTURE))
	await boot_to_menu()
	var menu: MainMenu = _node("MainMenu") as MainMenu
	_check_reach(menu, "main menu")
	menu.settings_requested.emit()
	await _check_and_close("SettingsMenu")
	check(menu.visible and tree.root.gui_get_focus_owner() != null, "back on the menu with a focus")
	menu.achievements_requested.emit()
	await _check_and_close("AchievementsPanel")
	check(tree.root.gui_get_focus_owner() == menu.find_child("AchievementsButton", true, false), "the focus is where it was")
	(menu.find_child("NewGameButton", true, false) as Button).grab_focus()
	await _press(JOY_BUTTON_A)
	check(menu.is_confirm_open(), "asks before the save is written over")
	_check_reach(menu, "overwrite?")
	await _press(JOY_BUTTON_B)
	check(not menu.is_confirm_open(), "B says no")
	(menu.find_child("NewGameButton", true, false) as Button).grab_focus()
	await _press(JOY_BUTTON_A)
	(menu.find_child("ConfirmYes", true, false) as Button).grab_focus()
	await _press(JOY_BUTTON_A)
	check(menu.is_choosing_difficulty(), "then the difficulty")
	_check_reach(menu, "difficulty")
	await _press(JOY_BUTTON_B)
	check(not menu.is_choosing_difficulty(), "B goes back")


func test_pause_and_the_end_of_the_demo() -> void:
	await _enter_the_tavern()
	await _press(JOY_BUTTON_START)
	var pause: Control = _node("PauseMenu")
	check(pause.visible, "Start pauses")
	_check_reach(pause, "pause menu")
	await _press(JOY_BUTTON_B)
	check(not pause.visible, "B goes on")
	tree.paused = false
	pause.hide()
	_node("DemoEndScreen").call("open")
	await wait_physics(3)
	_check_reach(_node("DemoEndScreen"), "end of the demo")
	await _press(JOY_BUTTON_B)
	check(not _node("DemoEndScreen").visible, "B plays on")


## Found by the gamepad bot: the focus selects slots as it passes, so a dish in the first row could
## not be eaten with a full row below it. A on the dish now goes straight to its buttons.
func test_eating_a_dish_from_a_full_stash() -> void:
	await _enter_the_tavern()
	var state: Node = tree.root.get_node("GameState")
	state.get("stash").call("clear")
	for id: String in ["mushroom_stew", "cave_mushroom", "ember_coal", "glow_moss", "bat_wing", "ash_wood", "tree_sap", "night_berry", "ash_rye", "temple_honey", "ash_wolf_meat"]:
		state.get("stash").call("add", load("res://data/items/%s.tres" % id), 1)
	await tap(&"inventory")
	await wait_physics(3)
	await _press(JOY_BUTTON_A)
	check_eq(tree.root.gui_get_focus_owner(), _node("EatButton"), "A on the dish goes to Eat")
	await _press(JOY_BUTTON_A)
	check(bool(state.call("has_food_buff")), "eaten")
	check_eq(int((state.get("stash") as Inventory).count_of(load("res://data/items/mushroom_stew.tres") as ItemData)), 0, "one dish less in the stash")
	await _press(JOY_BUTTON_B)
	check(not _node("InventoryPanel").is_visible_in_tree(), "B closes the bag")
