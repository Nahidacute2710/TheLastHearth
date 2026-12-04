extends SceneTree
## Prints the Hearth Flame pacing for every EconomySim profile (copy into docs/ECONOMY_BALANCING.md).
## godot --headless --path . -s res://tests/economy_report.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded at run time: the autoloads the game scripts use exist only once the tree runs.
	var sim_script: GDScript = load("res://scripts/debug/economy_sim.gd")
	var sim: RefCounted = sim_script.new()
	var enemy_counts: Array[String] = []
	var enemies: Dictionary = sim.get("enemies")
	for data: Resource in enemies:
		enemy_counts.append("%s %.2f" % [data.get("id"), enemies[data]])
	var floor_items: Array[String] = []
	var preplaced: Dictionary = sim.get("preplaced")
	for item: Resource in preplaced:
		floor_items.append("%s %.2f" % [item.get("id"), preplaced[item]])
	print("per run on average: on the floor %s; %.2f veins x %.1f coal; enemies: %s" % [
		", ".join(floor_items), sim.get("avg_veins"), sim.get("avg_coal_per_vein"), ", ".join(enemy_counts)])
	var profiles: Dictionary = sim_script.get("PROFILES")
	for name: StringName in profiles:
		var profile: Dictionary = profiles[name]
		var per_run: Dictionary = sim.call("run_yield", profile)
		var result: Dictionary = sim.call("simulate", profile)
		var level_day: Dictionary = result["level_day"]
		print("%s: per run %.2f mushrooms, %.2f moss, %.2f wings, %.2f coal; level day: 2=%s 3=%s 4=%s 5=%s; weapons %s; all forged day %s (%.0f gold, %.0f coal)" % [name,
			per_run[sim.get("mushroom")], per_run[sim.get("moss")], per_run[sim.get("wing")], per_run[sim.get("coal")],
			level_day.get(2, "-"), level_day.get(3, "-"), level_day.get(4, "-"), level_day.get(5, "-"), str(result["weapon_day"]), result["forge_day"],
			result["forge_spent"][0], result["forge_spent"][1]])
		for row: Dictionary in result["days"]:
			var served: Array[String] = []
			for id: StringName in row["served"]:
				served.append("%s %.2f" % [id, row["served"][id]])
			print("  day %2d  earned %5.1f  gold %6.1f  coal %5.1f  level %d  ate %.2f  served %s" % [row["day"], row["earned"],
				row["gold"], row["coal"], row["level"], row["ate"], ", ".join(served)])
	quit()
