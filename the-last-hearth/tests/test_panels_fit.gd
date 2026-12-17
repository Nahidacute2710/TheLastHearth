extends "res://tests/test_case.gd"
## Every tavern panel stays inside the 640×360 screen with everything of the forest batch unlocked
## (8 recipes, 4 weapons, 3 areas, 3 rooms). The bot found the stove's recipe list running off the
## top and bottom of the screen once the forest recipes were added (Lô Rừng Tro, end of batch).

const PANELS: Dictionary = {
	"CookingStation": "CookPanel", "WeaponRack": "WeaponPanel", "Forge": "ForgePanel",
	"HearthFlame": "HearthPanel", "MapBoard": "MapPanel", "InnLedger": "InnPanel",
}


func _state() -> Node:
	return tree.root.get_node("GameState")


func _unlock_everything() -> void:
	_state().call("unlock_area", &"ash_forest", true)
	_state().call("record_antler_kill", &"LETTER_ANTLER")
	_state().call("record_foreman_kill", &"LETTER_FOREMAN")
	for flag: StringName in [&"recipe_bat_skewer", &"recipe_moss_tea", &"recipe_moss_cake", &"recipe_sap_glazed"]:
		GameState.world.set_flag(flag)
	while _state().call("kindle_hearth", true):
		pass
	for id: StringName in [&"rusty_pickaxe", &"kitchen_cleaver", &"smith_hammer", &"woodcutter_axe"]:
		if not (_state().get("owned_weapons") as Array).has(id):
			(_state().get("owned_weapons") as Array).append(id)


func test_every_panel_fits_the_screen() -> void:
	await start_main()
	_unlock_everything()
	await wait_physics(2)
	for entity: String in PANELS:
		var node: Node = level().find_child(entity, true, false)
		check(node != null, "%s in the tavern" % entity)
		if node == null:
			continue
		(node.find_child("Interactable", true, false) as Interactable).interacted.emit(player())
		await wait_physics(3)
		var panel: Control = main.find_child(PANELS[entity], true, false)
		check(panel.call("is_open"), "%s opens" % PANELS[entity])
		var frame: Control = panel.get_node("Center/Frame")
		var screen: Rect2 = panel.get_viewport_rect()
		check(screen.encloses(frame.get_global_rect()), "%s inside the screen (%s)" % [PANELS[entity], frame.get_global_rect()])
		panel.call("close")
		await wait_physics(1)


func test_cook_panel_scrolls_to_the_focused_recipe() -> void:
	await start_main()
	_unlock_everything()
	var stove: Node = level().find_child("CookingStation", true, false)
	EventBus.cook_panel_requested.emit(stove)
	await wait_physics(3)
	var panel: Control = main.find_child("CookPanel", true, false)
	var buttons: Array = panel.get("_buttons")
	check_eq(buttons.size(), 8, "eight recipes")
	var last: Button = buttons[buttons.size() - 1]
	last.grab_focus()
	await wait_physics(3)
	var screen: Rect2 = panel.get_viewport_rect()
	check(screen.encloses(last.get_global_rect()), "focused last recipe scrolled into view (%s)" % last.get_global_rect())
	panel.call("close")
