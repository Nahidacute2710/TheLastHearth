extends "res://tests/test_case.gd"
## B0: experience fixes (hint banner vs boss bar, quick serve, Bat Wing drop, cleaver crit feedback,
## quest item sparkle).

const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const TEA: String = "res://data/items/glow_moss_tea.tres"
const STEW: String = "res://data/items/mushroom_stew.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _customer(node_name: String) -> Node:
	return level().find_child(node_name, true, false)


func _talk(customer: Node) -> void:
	player().global_position = customer.global_position + Vector2(0, 10)
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")


func test_hint_banner_never_covers_the_boss_bar() -> void:
	await start_main()
	TranslationServer.set_locale("vi")
	var banner: Control = main.find_child("HintBanner", true, false) as Control
	var boss_bar: Control = main.find_child("BossBar", true, false) as Control
	await tree.process_frame
	check(banner.call("is_showing"), "a hint shows")
	var alone_top: float = banner.get_global_rect().position.y
	EventBus.boss_fight_started.emit(&"ENEMY_HOLLOW_FOREMAN_NAME", 60, 60)
	await tree.process_frame
	await tree.process_frame
	check(boss_bar.visible, "boss bar shows")
	check(not banner.get_global_rect().intersects(boss_bar.get_global_rect()), "banner %s below boss bar %s" % [banner.get_global_rect(), boss_bar.get_global_rect()])
	check(banner.get_global_rect().position.y >= boss_bar.get_global_rect().end.y, "banner under the bar")
	check(banner.get_global_rect().end.y < 200.0, "still in the top half")
	EventBus.boss_fight_ended.emit(true)
	await tree.process_frame
	await tree.process_frame
	check_eq(banner.get_global_rect().position.y, alone_top, "back up when the boss bar hides")


func test_quick_serve_only_when_nothing_new_to_say() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	while int(_state().get("hearth_level")) < 4:
		_state().call("kindle_hearth", true)
	var courier: Node = _customer("AshCourier")
	var tea: Resource = load(TEA)
	_state().get("stash").call("add", tea, 3)
	# First talk: the quest offer is new, so the dialogue opens even with the tea in the stash.
	await _talk(courier)
	var box: Node = dialogue_box()
	check(box.call("is_open"), "new quest offer: dialogue")
	box.call("skip")
	check_eq(_state().get("stash").call("count_of", tea), 3, "nothing served by just talking")
	# Second talk: the offer was heard; with the tea it serves at once.
	await _talk(courier)
	check(not box.call("is_open") or box.call("get_dialogue_id") != &"customer_ash_courier", "quick serve, no customer dialogue")
	check_eq(_state().get("stash").call("count_of", tea), 2, "tea served")
	check_eq(_state().get("gold"), 20, "paid")
	check(not courier.call("is_present"), "courier leaves")


func test_quick_serve_skipped_without_the_dish_and_with_a_quest_item() -> void:
	await start_main()
	var traveler: Node = _customer("WearyTraveler")
	await _talk(traveler)
	var box: Node = dialogue_box()
	check(box.call("is_open"), "no stew: dialogue opens (other dish, chat)")
	box.call("skip")
	while int(_state().get("hearth_level")) < 4:
		_state().call("kindle_hearth", true)
	var courier: Node = _customer("AshCourier")
	var quest: QuestData = QuestBook.get_quest(&"lost_mail_bag")
	_state().call("start_quest", quest)
	_state().get("stash").call("add", quest.item, 1)
	_state().get("stash").call("add", load(TEA), 1)
	await _talk(courier)
	check(box.call("is_open"), "the mail bag to give back is new: dialogue")
	check(courier.call("has_new_dialogue"), "has something new")


func test_bat_wing_drops_about_a_third_of_the_time() -> void:
	var bat: EnemyData = load("res://data/enemies/ash_bat.tres")
	check(is_equal_approx(bat.loot[0].chance, 0.35), "Bat Wing 35% (D5)")


func test_cleaver_crit_plays_its_sound_and_flashes_the_target() -> void:
	await start_main()
	var sounds: Array[StringName] = []
	var record: Callable = func(id: StringName) -> void: sounds.append(id)
	EventBus.sfx_requested.connect(record)
	var cleaver: WeaponData = load(CLEAVER)
	_state().call("equip_weapon", cleaver)
	for i: int in 3:
		_state().call("upgrade_weapon", cleaver, true)
	var attack: PlayerAttack = player().find_child("WeaponPivot") as PlayerAttack
	var seed_value: int = 0
	while true:
		var probe: RandomNumberGenerator = RandomNumberGenerator.new()
		probe.seed = seed_value
		if probe.randf() < 0.35:
			break
		seed_value += 1
	attack.crit_rng.seed = seed_value
	var body: CharacterBody2D = player()
	body.global_position = Vector2(384, 240)
	var miner: Node2D = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Node2D
	level().call("add_enemy", miner, body.global_position + Vector2(14, 0))
	await wait_physics(2)
	check(attack.attack_towards(Vector2.RIGHT), "swing")
	await wait(0.07)
	check(attack.last_swing_crit, "seeded crit (rolled when the hit goes out)")
	await wait_physics(4)
	check(sounds.has(&"crit_hit"), "crit sound (%s)" % str(sounds))
	check(not tree.get_nodes_in_group(&"crit_flash").is_empty(), "burst on the target")
	# VFX batch V3: with "Mới" a big gold number shows the damage of the crit.
	var numbers: Array[Node] = tree.get_nodes_in_group(&"crit_number")
	check_eq(numbers.size(), 1, "one big crit number")
	if numbers.size() == 1:
		var number: DamageNumber = numbers[0] as DamageNumber
		check(number.font_size > 10, "bigger than a normal number")
		var health: HealthComponent = (miner as Enemy).get_health()
		check_eq(number.amount, health.max_health - health.current_health, "shows the damage dealt")
	await wait(0.4)
	check(tree.get_nodes_in_group(&"crit_flash").is_empty(), "burst fades and frees")
	EventBus.sfx_requested.disconnect(record)
	check(load("res://data/audio/sfx_library.tres").get_stream(&"crit_hit") != null, "crit sound in the library")


func test_quest_items_sparkle_and_others_do_not() -> void:
	var scene: PackedScene = load("res://scenes/items/pickup.tscn")
	var bag: Pickup = scene.instantiate() as Pickup
	bag.item = QuestBook.get_quest(&"lost_mail_bag").item
	var mushroom: Pickup = scene.instantiate() as Pickup
	mushroom.item = load("res://data/items/cave_mushroom.tres")
	tree.root.add_child(bag)
	tree.root.add_child(mushroom)
	await tree.process_frame
	check(bag.has_sparkle(), "mail bag sparkles")
	check(not mushroom.has_sparkle(), "mushroom does not")
	bag.queue_free()
	mushroom.queue_free()
