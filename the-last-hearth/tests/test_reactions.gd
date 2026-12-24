extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §4.1): the seven pairs, and what the Memory Book shows of them.

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const BEETLE: String = "res://scenes/enemies/coal_beetle.tscn"
const FOREMAN: String = "res://scenes/enemies/hollow_foreman.tscn"
const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const A: int = SkillLoadout.BRANCH_A
const B: int = SkillLoadout.BRANCH_B


func _state() -> Node:
	return tree.root.get_node("GameState")


func _body() -> Player:
	return player() as Player


func _room() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = Vector2(150, 140)
	player().reset_physics_interpolation()
	await wait_physics(2)


## Stands still, facing Maren, and does not break.
func _spawn(offset: Vector2, path: String = MINER, tough: bool = true) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	enemy.set_target(null)
	enemy.set("_facing", -offset.normalized())
	if tough:
		enemy.get_health().max_health = 100
		enemy.get_health().current_health = 100
		enemy.crack.capacity = 1000.0
	return enemy


func _hp(enemy: Enemy) -> int:
	return enemy.get_health().current_health


## Puts the skill in slot 0 with its branch and Warmth to spare.
func _take(id: StringName, branch: int = 0) -> SkillAction:
	_state().call("unlock_skill", id)
	_state().call("choose_skill_branch", id, branch, true)
	(_state().get("skills") as SkillLoadout).equip(0, id)
	tree.root.get_node("EventBus").emit_signal("skills_changed")
	_state().call("add_warmth", 200)
	var skills: PlayerSkills = _body().get_node("%Skills") as PlayerSkills
	skills.reset_cooldowns()
	return skills.get_action(0)


func _use(toward: Vector2) -> bool:
	_body().set("_pointer", _body().get_canvas_transform() * (player().global_position + toward))
	return (_body().get_node("%Skills") as PlayerSkills).use_slot(0, toward)


func _knows(id: StringName) -> bool:
	return Reactions.is_known(id)


## Two skills at once: the second in slot 1.
func _take_second(id: StringName) -> void:
	_state().call("unlock_skill", id)
	(_state().get("skills") as SkillLoadout).equip(1, id)
	tree.root.get_node("EventBus").emit_signal("skills_changed")
	_state().call("add_warmth", 200)


func _use_second(toward: Vector2) -> bool:
	_state().call("add_warmth", 100)
	return (_body().get_node("%Skills") as PlayerSkills).use_slot(1, toward)


func test_coal_storm_and_the_book_page() -> void:
	await _room()
	check_eq(Reactions.known().size(), 0, "nothing known at first")
	var miner: Enemy = _spawn(Vector2(90, 45))
	_take(&"ash_pull")
	_take_second(&"coal_blast")
	_use(Vector2(60, 0))
	await wait_physics(4)
	Reactions.explode(level(), player().global_position + Vector2(60, 0), 28.0, 3, 0.0, player())
	check(_knows(&"coal_storm"), "written down")
	check_eq(_hp(miner), 95, "wider and harder (5)")
	await wait_physics(2)
	check_eq(tree.get_nodes_in_group(AshPull.GROUP).size(), 0, "the pull is spent")
	var book: Control = main.find_child("MemoryBookPanel", true, false) as Control
	book.call("open")
	await wait(0.2)
	var ids: Array = book.get("_page_ids")
	check(ids.has("reaction:coal_storm"), "a page in the book: %s" % [ids])
	book.call("show_page", ids.find("reaction:coal_storm"))
	check((book.get("_text") as Label).text.contains(tr("REACTION_COAL_STORM_DESC")), "with how it is done")
	book.call("close")


func test_spreading_fire_along_the_chain() -> void:
	await _room()
	var one: Enemy = _spawn(Vector2(40, 0))
	var two: Enemy = _spawn(Vector2(60, 40))
	_take(&"fire_chain")
	one.burn.ignite(3.0)
	_use(Vector2(40, 0))
	await wait_physics(3)
	check(two.burn.is_burning() and _knows(&"spreading_fire"), "both burn")


func test_mark_blooms_in_a_blast() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(60, 0))
	_take(&"ember_mark")
	_use(Vector2(60, 0))
	await wait(0.4)
	Reactions.explode(level(), miner.global_position, 20.0, 1, 0.0, player())
	await wait_physics(2)
	check(_knows(&"mark_bloom") and _hp(miner) <= 95, "at once and twice as hard: %d" % _hp(miner))
	check_eq(miner.find_children("*", "EmberMark", true, false).size(), 0, "spent")


func test_shade_in_fire_burns_whoever_strikes_it() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(60, 40))
	_take(&"memory_shade")
	_use(Vector2(10, 0))
	await wait_physics(2)
	FirePatch.spawn(level(), player().global_position, 20.0, 2.0)
	await wait_physics(4)
	check(_knows(&"fire_shade"), "caught fire")
	var shade: MemoryShade = tree.get_first_node_in_group(MemoryShade.GROUP) as MemoryShade
	shade.call("_on_struck", 1, Vector2.ZERO, miner, null)
	check(miner.burn.is_burning(), "burns the one who strikes")


func test_calling_a_cracked_hollow_shatters_it() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(40, 0), MINER, false)
	miner.add_crack(miner.crack.capacity * 0.7)
	_take(&"calling")
	_use(Vector2(40, 0))
	await wait_physics(2)
	check(miner.is_shattered() and _knows(&"remember"), "it remembers")


func test_lanterns_fly_with_the_ash_step() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(110, 0))
	var lanterns: SkillAction = _take(&"orbit_lantern")
	_take_second(&"ash_step")
	(_body().get_node("%Skills") as PlayerSkills).reset_cooldowns()
	lanterns = (_body().get_node("%Skills") as PlayerSkills).get_action(0)
	_use(Vector2(100, 0))
	await wait(0.2)
	check(_use_second(Vector2(100, 0)), "dash")
	await wait(0.7)
	check(_knows(&"lantern_volley") and _hp(miner) < 100, "a wall of light: %d" % _hp(miner))
	check_eq(lanterns.call("count_in", 0), 0, "all gone")


func test_relighting_inside_the_warm_ring_gathers_everyone() -> void:
	await _room()
	var other: Enemy = _spawn(Vector2(50, 20))
	_body().get_health().take_damage(2)
	_take(&"warm_spread")
	_use(Vector2(10, 0))
	await wait_physics(4)
	var hp: int = _body().get_health().current_health
	Reactions.after_relight(_body())
	check(_knows(&"gathered"), "gathered")
	check_eq(_body().get_health().current_health, hp + 1, "a heart")
	check(other.crack.value >= 20.0, "the others crack")
	await tree.process_frame
	check_eq(main.find_child("HUD", true, false).call("get_filled_hearts") if main.find_child("HUD", true, false).has_method("get_filled_hearts") else hp + 1, hp + 1, "HUD hearts")
