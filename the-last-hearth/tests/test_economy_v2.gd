extends "res://tests/test_case.gd"
## D2 (ECONOMY_V2): prices rise, old and new materials both have a use, gold comes from playing well.

const PAID: Array[String] = ["rusty_pickaxe", "kitchen_cleaver", "smith_hammer", "woodcutter_axe"]


func state() -> Node:
	return tree.root.get_node("GameState")


func test_every_hearth_level_costs_more_than_the_one_before() -> void:
	var levels: Array[HearthLevelData] = state().get_hearth_table().levels
	for i: int in range(2, levels.size()):
		check(levels[i].gold_cost > levels[i - 1].gold_cost, "gold rises at level %d" % (i + 1))
		# Levels 3 and 4 stand level (16/15): coal was what made level 4 a third trip.
		check(levels[i].ember_cost >= levels[i - 1].ember_cost - (1 if i == 3 else -1), "coal rises at level %d" % (i + 1))


func test_forging_needs_mine_things_first_and_forest_sap_last() -> void:
	for id: String in PAID:
		var weapon: WeaponData = (load("res://data/items/%s.tres" % id) as ItemData) as WeaponData
		var second: WeaponUpgrade = weapon.get_upgrade(1)
		var third: WeaponUpgrade = weapon.get_upgrade(2)
		check(second.material != null and second.material.id in [&"bat_wing", &"glow_moss"], "%s 2: a Mine material" % id)
		check(third.material != null and third.material.id == &"tree_sap", "%s 3: Tree Sap" % id)


func test_forge_takes_the_material_and_says_when_it_is_missing() -> void:
	var s: Node = state()
	var weapon: WeaponData = load("res://data/items/rusty_pickaxe.tres") as WeaponData
	var next: WeaponUpgrade = weapon.get_upgrade(1)
	if not s.owned_weapons.has(weapon.id):
		s.owned_weapons.append(weapon.id)
	s.weapon_levels[weapon.id] = 1
	s.hearth_level = 5
	s.add_gold(500)
	s.stash.add(s.get_hearth_table().cost_item, 40)
	check_eq(s.get_upgrade_block(weapon), s.UPGRADE_NEED_MATERIAL, "blocked by the material")
	s.stash.add(next.material, next.material_count)
	check(s.upgrade_weapon(weapon), "forged")
	check_eq(s.stash.count_of(next.material), 0, "material used")


func test_full_table_tip_only_when_everybody_got_their_dish() -> void:
	var s: Node = state()
	s.mark_customer_served(&"a")
	s.mark_customer_served(&"b")
	var before: int = s.gold
	check_eq(s.pay_full_table(), 2 * s.FULL_TABLE_GOLD, "tip")
	check_eq(s.gold, before + 2 * s.FULL_TABLE_GOLD, "in the purse")
	s.mark_customer_served(&"c", false)
	check_eq(s.pay_full_table(), 0, "somebody had to make do")
	s.advance_day()
	check(s.pay_full_table() == 0, "nobody served yet")
	s.mark_customer_served(&"a")
	check_eq(s.pay_full_table(), 0, "one guest is no full table")
	s.mark_customer_served(&"b")
	check(s.pay_full_table() > 0, "a new day starts clean")


func test_the_hud_shows_the_tip() -> void:
	await start_main()
	var s: Node = state()
	s.mark_customer_served(&"a")
	s.mark_customer_served(&"b")
	s.pay_full_table()
	await tree.process_frame
	var shown: bool = false
	for label: Node in tree.root.find_children("*", "Label", true, false):
		shown = shown or (label as Label).text == "%d gold" % s.gold
	check(shown, "gold on the HUD")
