extends "res://tests/test_case.gd"
## A10: the right-mouse slot of the HUD shows the special of the carried weapon, not a white square.


func after_each() -> void:
	ArtStyle.set_use_new(true)
	ArtStyle.set_version(2)
	await super.after_each()


func test_the_special_slot_shows_the_icon_of_the_carried_weapon() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var hud: Control = main.find_child("SkillHud", true, false) as Control
	var state: Node = tree.root.get_node("GameState")
	var seen: Array[Texture2D] = []
	for id: String in ["rusty_pickaxe", "kitchen_cleaver", "smith_hammer", "woodcutter_axe"]:
		var weapon: WeaponData = load("res://data/items/%s.tres" % id) as WeaponData
		state.call("craft_weapon", weapon, true)
		state.call("equip_weapon", weapon)
		await wait_physics(2)
		await tree.process_frame
		await tree.process_frame
		var shown: Dictionary = hud.call("get_special_state")
		var icon: Texture2D = shown["icon"] as Texture2D
		check(shown["visible"] and icon != null and icon.resource_path.ends_with("ui_special_%s.png" % weapon.special_id), "%s: its own icon" % id)
		check(not icon in seen, "%s: not the icon of another weapon" % id)
		seen.append(icon)
	ArtStyle.set_use_new(false)
	check_eq((hud.call("get_special_state") as Dictionary)["icon"], null, "Tạm: the placeholder square")
