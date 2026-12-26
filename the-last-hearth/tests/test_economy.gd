extends "res://tests/test_case.gd"
## VS-E1: Hearth Flame pacing with the real data (EconomySim). Target for normal play:
## level 2 around day 2–3, level 3 around day 5, level 4 around day 8, level 5 around day 12.

## B0: Bat Wing 25% makes the customers, not the mine, the limit (skilled = normal). Day targets widened;
## the real pacing target is now in minutes and is checked by the playtest bot (B2/B3).
const TARGETS: Dictionary[int, Vector2i] = {2: Vector2i(2, 3), 3: Vector2i(3, 6), 4: Vector2i(7, 11), 5: Vector2i(11, 16)}


func test_normal_play_hits_the_target_days() -> void:
	var sim: EconomySim = EconomySim.new()
	check(sim.preplaced_mushrooms >= 5.0, "at least 5 mushrooms grow in an average mine (%.2f)" % sim.preplaced_mushrooms)
	check(sim.total_enemies() > 8.0, "the sim reads the enemies of the room templates (%.2f)" % sim.total_enemies())
	check(sim.avg_veins >= 3.0, "at least 3 veins per run on average (%.2f)" % sim.avg_veins)
	var level_day: Dictionary = sim.simulate(EconomySim.PROFILES[&"normal"])["level_day"]
	for level: int in TARGETS:
		var day: int = level_day.get(level, 999)
		var target: Vector2i = TARGETS[level]
		check(day >= target.x and day <= target.y, "level %d on day %d (target %d–%d)" % [level, day, target.x, target.y])


func test_skilled_is_faster_and_slow_is_slower_but_finishes() -> void:
	var sim: EconomySim = EconomySim.new()
	var normal: Dictionary = sim.simulate(EconomySim.PROFILES[&"normal"])["level_day"]
	var skilled: Dictionary = sim.simulate(EconomySim.PROFILES[&"skilled"])["level_day"]
	var slow: Dictionary = sim.simulate(EconomySim.PROFILES[&"slow"])["level_day"]
	check(int(skilled.get(5, 999)) <= int(normal.get(5, 999)), "skilled reaches level 5 no later (%s vs %s)" % [skilled.get(5, "-"), normal.get(5, "-")])
	check(int(slow.get(5, 999)) >= int(normal.get(5, 999)), "slow reaches level 5 no earlier")
	check(int(slow.get(5, 999)) <= 20, "slow play still reaches level 5 within 20 days (day %s)" % slow.get(5, "-"))


func test_mushrooms_cover_two_customers_and_a_meal() -> void:
	var sim: EconomySim = EconomySim.new()
	var per_run: Dictionary = sim.run_yield(EconomySim.PROFILES[&"normal"])
	var stews: float = float(per_run["mushrooms"]) / 2.0
	check(stews >= 3.0, "normal run gives enough for 2 travelers + 1 meal (%.2f stews)" % stews)


func test_sim_reads_the_l5_customers_dishes_and_weapons() -> void:
	var sim: EconomySim = EconomySim.new()
	check_eq(sim.customers.size(), 3, "three customer types")
	check_eq(sim.customers_at(1).size(), 1, "level 1: one traveler")
	check_eq(sim.customers_at(2).size(), 2, "level 2: + old miner")
	check_eq(sim.customers_at(4).size(), 4, "level 4: 2 travelers + old miner + courier")
	check(sim.preplaced.get(sim.moss, 0.0) > 1.0, "moss grows in the mine (%.2f)" % sim.preplaced.get(sim.moss, 0.0))
	var result: Dictionary = sim.simulate(EconomySim.PROFILES[&"normal"])
	check(result["weapon_day"].has(&"smith_hammer"), "the normal player buys the hammer before level 5")
	var served_miner: bool = false
	for row: Dictionary in result["days"]:
		served_miner = served_miner or row["served"].get(&"old_miner", 0.0) > 0.0
	check(served_miner, "the old miner gets skewers")


## S0: the forge is the gold + coal sink after the last Hearth level: buying the missing weapons
## and forging all three to level 3 takes the normal player 8-10 days after level 5.
## D5: 7 instead of 8 for the skilled player, Bat Wings are quicker to gather.
func test_forging_everything_takes_7_to_10_days_after_level_5() -> void:
	var sim: EconomySim = EconomySim.new()
	for profile: StringName in [&"normal", &"skilled"]:
		var result: Dictionary = sim.simulate(EconomySim.PROFILES[profile])
		var after: int = int(result["forge_day"]) - int(result["level_day"].get(5, 999))
		check(after >= 7 and after <= 10, "%s forges everything %d days after level 5" % [profile, after])
	var slow: Dictionary = sim.simulate(EconomySim.PROFILES[&"slow"])
	check(int(slow["forge_day"]) > 0, "the slow player also finishes (day %d)" % slow["forge_day"])
	var plan: Array[Dictionary] = sim.forge_plan([&"smith_hammer"])
	check_eq(plan.size(), 10, "buy the cleaver + 9 upgrades")
	check_eq(plan[0]["buy"], &"kitchen_cleaver", "the cleaver is bought first")
