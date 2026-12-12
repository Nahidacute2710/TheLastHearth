extends "res://tests/test_case.gd"
## TECH-010 (C2.0): pieces split out of game_state.gd and player_attack.gd keep their behaviour.

const HAMMER: String = "res://data/items/smith_hammer.tres"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"


func test_hammer_charge_levels_and_auto_release() -> void:
	var hammer: WeaponData = load(HAMMER) as WeaponData
	var charge: HammerCharge = HammerCharge.new()
	check(not charge.is_active(), "idle at first")
	charge.begin()
	check(charge.is_active() and charge.level == 0, "charging from level 0")
	var released: bool = false
	var levels: Array[int] = []
	while not released and charge.held < 10.0:
		released = charge.tick(hammer, 0.05)
		if levels.is_empty() or levels[levels.size() - 1] != charge.level:
			levels.append(charge.level)
	check_eq(levels, [0, 1, 2, 3] as Array[int], "every level reached in order")
	check(released, "the charge releases itself at the auto-release time")
	check_eq(charge.ratio(hammer), 1.0, "full ratio at the top")
	charge.cancel()
	check(not charge.is_active() and charge.ratio(hammer) == 0.0, "cancel clears it")


func test_swing_stats_damage_and_effects() -> void:
	var pickaxe: WeaponData = load(PICKAXE) as WeaponData
	var hammer: WeaponData = load(HAMMER) as WeaponData
	var first: AttackStep = pickaxe.combo[0]
	var last: AttackStep = pickaxe.combo[pickaxe.combo.size() - 1]
	check_eq(SwingStats.step_damage(pickaxe, first, 0, 0), pickaxe.damage + first.damage_bonus, "plain step")
	check_eq(SwingStats.step_damage(pickaxe, first, 0, 2), pickaxe.damage + first.damage_bonus + 2, "dish bonus")
	if last.finisher:
		check_eq(SwingStats.step_damage(pickaxe, last, 0, 0), pickaxe.damage + last.damage_bonus + pickaxe.finisher_damage_bonus, "finisher bonus")
	var top: HitEffects = SwingStats.step_effects(hammer, hammer.charge_steps[2], 3)
	check(top != null and top.armor_break > 0.0, "a level 3 hammer swing breaks armour")
	check_eq(SwingStats.is_backstab(null, Vector2.ZERO, null), false, "no weapon, no backstab")


func test_save_codec_round_trip_through_game_state() -> void:
	await start_main()
	var gs: Node = tree.root.get_node("GameState")
	gs.set("day", 7)
	gs.set("gold", 123)
	gs.call("set_flag", &"codec_check")
	var data: Dictionary = GameStateCodec.encode(gs)
	check_eq(data["day"], 7, "day encoded")
	gs.call("start_new_game")
	gs.call("from_dict", data)
	check_eq(gs.get("day"), 7, "day decoded")
	check_eq(gs.get("gold"), 123, "gold decoded")
	check(gs.call("has_flag", &"codec_check"), "flags decoded")
	await wait_physics(2)
	var label: Label = main.find_child("GoldLabel", true, false) as Label
	check(label != null and label.text.contains("123"), "HUD shows the loaded gold")
