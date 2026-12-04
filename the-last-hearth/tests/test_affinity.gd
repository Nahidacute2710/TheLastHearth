extends "res://tests/test_case.gd"
## S2: customer affinity: points per dish served, 3 milestones each with a dialogue and a small reward.

const TRAVELER_POS: Vector2 = Vector2(430, 340)
const STEW: String = "res://data/items/mushroom_stew.tres"
const TEA: String = "res://data/items/glow_moss_tea.tres"
const SKEWER: String = "res://data/items/bat_wing_skewer.tres"
const COAL: String = "res://data/items/ember_coal.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> Inventory:
	return _state().get("stash") as Inventory


func _customer(node_name: String) -> Node:
	return level().find_child(node_name, true, false)


func _messages() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func test_every_customer_has_three_rising_milestones_with_texts() -> void:
	for id: String in ["weary_traveler", "old_miner", "ash_courier"]:
		var customer: CustomerData = load("res://data/customers/%s.tres" % id)
		check_eq(customer.milestones.size(), 3, "%s: 3 milestones" % id)
		check(customer.favorite_points > customer.other_points, "%s: favourite dish counts more" % id)
		var last: int = 0
		for milestone: AffinityMilestone in customer.milestones:
			check(milestone.points > last, "%s: milestones rise" % id)
			last = milestone.points
			check(milestone.dialogue != null, "%s: milestone dialogue" % id)
			check(milestone.reward_count > 0 or milestone.reward_gold > 0 or milestone.forge_discount_percent > 0, "%s: a reward" % id)
			for locale: String in ["en", "vi"]:
				TranslationServer.set_locale(locale)
				for line: DialogueLine in milestone.dialogue.lines:
					check(tr(line.text_key) != String(line.text_key), "%s %s" % [line.text_key, locale])
					for choice: DialogueChoice in line.choices:
						check(tr(choice.text_key) != String(choice.text_key), "%s %s" % [choice.text_key, locale])
	var miner: CustomerData = load("res://data/customers/old_miner.tres")
	check_eq(miner.milestones[2].forge_discount_percent, 15, "the old miner's last bond: forge discount")


func test_points_for_favourite_and_other_dishes() -> void:
	await start_main()
	var traveler: Node = _customer("WearyTraveler")
	_stash().add(load(TEA), 1)
	_stash().add(load(SKEWER), 2)
	check_eq(traveler.call("get_other_dish"), load(SKEWER), "offers the dish the stash holds most of")
	var args: Dictionary = traveler.call("get_dialogue_args")
	check((args["disabled_actions"] as Array).has(&"serve"), "no stew: serve greyed out")
	check(not (args["disabled_actions"] as Array).has(&"serve_other"), "another dish can be offered")
	check(traveler.call("serve_other"), "serve a skewer instead")
	check_eq(_state().get("gold"), 15, "half price for another dish")
	check_eq(_state().call("get_affinity", &"weary_traveler"), 1, "+1 for another dish")
	_state().call("advance_day")
	_stash().add(load(STEW), 1)
	check(traveler.call("serve"), "serve stew")
	check_eq(_state().call("get_affinity", &"weary_traveler"), 4, "+3 for the favourite")
	check_eq(_state().get("gold"), 45, "full price for the favourite")
	_state().call("advance_day")
	_stash().remove(load(SKEWER), 1)
	_stash().remove(load(TEA), 1)
	check(traveler.call("get_other_dish") == null, "only ingredients left: nothing else to offer")
	_stash().add(load("res://data/items/cave_mushroom.tres"), 3)
	check(traveler.call("get_other_dish") == null, "raw ingredients are not dishes")
	check(not traveler.call("serve_other"), "cannot serve another dish")


func test_milestone_rewards_once_and_its_dialogue_follows_the_thanks() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var traveler: Node = _customer("WearyTraveler")
	var mushroom: Resource = load("res://data/items/cave_mushroom.tres")
	_state().set("affinity", {&"weary_traveler": 3} as Dictionary[StringName, int])
	_stash().add(load(STEW), 1)
	player().global_position = TRAVELER_POS
	await wait_physics(5)
	await tap(&"interact")
	var box: Node = dialogue_box()
	box.call("reveal")
	check_eq(box.call("get_speaker_text"), "Weary Traveler · bond 0/3", "bond 0 before")
	box.call("choose", 0)
	check_eq(_state().call("get_bond_level", load("res://data/customers/weary_traveler.tres")), 1, "first milestone reached")
	check_eq(_stash().count_of(mushroom), 4, "reward: 4 mushrooms in the stash")
	check(_messages().has("Weary Traveler gives you: 4 Cave Mushroom"), "reward toast (%s)" % str(_messages()))
	box.call("reveal")
	box.call("advance")
	await tree.process_frame
	await tree.process_frame
	check(box.call("is_open"), "the bond dialogue follows the thank-you line")
	check_eq(box.call("get_dialogue_id"), &"bond_weary_traveler_1", "first bond dialogue")
	check_eq(box.call("get_speaker_text"), "Weary Traveler", "spoken by the traveler")
	check(_state().call("has_flag", &"bond_weary_traveler_1_seen"), "marked as seen")
	box.call("reveal")
	check_eq(box.call("get_choice_count"), 2, "two answers")
	box.call("choose", 0)
	box.call("reveal")
	check(String(box.call("get_text")).contains("north road"), "answer branch")
	box.call("advance")
	check(not box.call("is_open"), "done")
	# Reaching it again (e.g. more points) never pays twice.
	_state().call("add_affinity", load("res://data/customers/weary_traveler.tres"), 1)
	check_eq(_stash().count_of(mushroom), 4, "no second reward")


func test_unseen_bond_plays_on_the_next_talk_and_two_at_once() -> void:
	await start_main()
	while int(_state().get("hearth_level")) < 4:
		_state().call("kindle_hearth", true)
	var courier: CustomerData = load("res://data/customers/ash_courier.tres")
	var reached: Array[int] = _state().call("add_affinity", courier, 12)
	check_eq(reached, [0, 1] as Array[int], "two milestones at once")
	check_eq(_stash().count_of(load("res://data/items/glow_moss.tres")), 4, "first reward")
	check_eq(_stash().count_of(load(TEA)), 2, "second reward")
	var node: Node = _customer("AshCourier")
	player().global_position = node.global_position + Vector2(0, 10)
	await wait_physics(5)
	await tap(&"interact")
	check_eq(dialogue_box().call("get_dialogue_id"), &"bond_ash_courier_1", "the first unseen bond plays")
	dialogue_box().call("skip")
	await tap(&"interact")
	check_eq(dialogue_box().call("get_dialogue_id"), &"bond_ash_courier_2", "then the second")
	dialogue_box().call("skip")
	await tap(&"interact")
	check_eq(dialogue_box().call("get_dialogue_id"), &"customer_ash_courier", "then the normal talk")
	dialogue_box().call("skip")


func test_old_miner_bond_lowers_forge_gold_costs() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var miner: CustomerData = load("res://data/customers/old_miner.tres")
	_state().call("add_affinity", miner, 18)
	check_eq(_state().get("forge_discount_percent"), 15, "discount from the third bond")
	check(_messages().has("Old Miner gives you: forge gold costs -15%"), "toast (%s)" % str(_messages()))
	var pickaxe: WeaponData = load("res://data/items/rusty_pickaxe.tres")
	_state().call("equip_weapon", pickaxe)
	_state().set("hearth_level", 3)
	_state().call("add_gold", 39)
	_stash().add(load(COAL), 10)
	check_eq(_state().call("get_upgrade_gold_cost", pickaxe.get_upgrade(0)), 39, "45 gold -15% = 39")
	var panel: Node = main.find_child("ForgePanel", true, false)
	panel.call("open", [pickaxe] as Array[WeaponData])
	check_eq(panel.call("get_cost_text", 0), "39 gold + 10 Ember Coal (have 16)", "panel shows the lower price")
	check(panel.call("is_button_enabled", 0), "39 gold is enough")
	panel.call("press_upgrade", 0)
	check_eq(_state().get("gold"), 0, "paid 39")
	panel.call("close")


func test_affinity_saves_loads_resets_and_a_freed_customer_is_safe() -> void:
	await start_main()
	var saves: Node = tree.root.get_node("SaveManager")
	_state().call("add_affinity", load("res://data/customers/old_miner.tres"), 18)
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check_eq(_state().call("get_affinity", &"old_miner"), 0, "new game: no affinity")
	check_eq(_state().get("forge_discount_percent"), 0, "new game: no discount")
	check_eq(saves.call("load_game"), 0, "load")
	check_eq(_state().call("get_affinity", &"old_miner"), 18, "affinity from the save")
	check_eq(_state().get("forge_discount_percent"), 15, "discount from the save")
	check(_state().call("has_flag", &"bond_old_miner_3"), "milestone flags from the save")
	var data: Dictionary = _state().call("to_dict")
	data["affinity"] = {"old_miner": "lots"}
	write_save_text(JSON.stringify({"save_version": 1, "game_state": data}))
	check_eq(saves.call("load_game"), 2, "bad affinity: CORRUPT")
	# A customer freed while its bond dialogue is still queued: the queued call must not crash.
	_state().call("start_new_game")
	await wait(0.3)
	var traveler: Node = _customer("WearyTraveler")
	_state().set("affinity", {&"weary_traveler": 5} as Dictionary[StringName, int])
	_stash().add(load(STEW), 1)
	traveler.call("_on_dialogue_action", &"serve")
	traveler.free()
	tree.root.get_node("EventBus").emit_signal(&"dialogue_finished", &"customer_weary_traveler", false)
	await tree.process_frame
	check(not dialogue_box().call("is_open"), "nothing opened for a freed customer")
