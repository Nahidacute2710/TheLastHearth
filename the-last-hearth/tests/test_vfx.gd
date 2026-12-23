extends "res://tests/test_case.gd"
## VFX batch (owner 2026-12-23): shared effect rules. Visual only, budgets keep 60 FPS, and the
## attack reads (red warning zones, real-attack glint) are always drawn above every effect.


func _to_mine() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)


func test_warning_zones_and_glint_draw_above_effects() -> void:
	await _to_mine()
	var marker: GroundMarker = GroundMarker.new()
	level().add_child(marker)
	var glint: Node2D = AttackGlint.new()
	level().add_child(glint)
	var sparks: CPUParticles2D = CombatFx.hit_sparks(level(), player().global_position, Vector2.RIGHT, false)
	var burst: CPUParticles2D = Vfx.burst(level(), player().global_position, 8, 0.3)
	check(Vfx.Z_GROUND < 0, "floor marks under bodies")
	check(not marker.z_as_relative and marker.z_index == Vfx.Z_WARNING, "warning zone on the warning layer")
	check(sparks.z_index < marker.z_index, "hit sparks under the red zone")
	check(burst.z_index < marker.z_index, "new effects under the red zone")
	check(glint.z_index > marker.z_index, "the glint above the red zone")
	check(Vfx.Z_FX > 3, "effects above the ash fog (z 3)")
	marker.queue_free()
	glint.queue_free()


func test_particle_and_light_budgets_cap_spawns() -> void:
	await _to_mine()
	for i: int in Vfx.MAX_PARTICLE_NODES + 20:
		var burst: CPUParticles2D = Vfx.burst(level(), Vector2(i, 0), 10, 2.0)
		Vfx.fire(burst)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_PARTICLES), Vfx.MAX_PARTICLE_NODES, "never more emitters than the budget")
	for i: int in Vfx.MAX_LIGHTS + 10:
		Vfx.flash_light(level(), Vector2(i, 0), Vfx.FIRE_YELLOW, 24.0, 1.0, 2.0)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_LIGHTS), Vfx.MAX_LIGHTS, "never more lights than the budget")
	await wait(2.4)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_PARTICLES), 0, "bursts free themselves")
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_LIGHTS), 0, "lights fade and free themselves")


func test_glow_colour_keeps_the_palette_hue() -> void:
	var hot: Color = Vfx.glow(Vfx.FIRE_ORANGE, 2.0)
	check(is_equal_approx(hot.r / hot.g, Vfx.FIRE_ORANGE.r / Vfx.FIRE_ORANGE.g), "same hue, brighter")
	check(hot.r > 1.0, "bright enough to glow")
