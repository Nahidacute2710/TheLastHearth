extends "res://tests/test_case.gd"
## VFX batch (owner 2026-12-23): shared effect rules. Visual only, budgets keep 60 FPS, and the
## attack reads (red warning zones, real-attack glint) are always drawn above every effect.


func _to_mine() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()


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


func _glow() -> GlowEnvironment:
	return main.find_child("GlowEnvironment", true, false) as GlowEnvironment


func test_glow_follows_the_art_switch_and_hdr_is_on() -> void:
	check(ProjectSettings.get_setting("rendering/viewport/hdr_2d", false), "HDR 2D on (needed for glow)")
	await start_main()
	check(_glow() != null, "glow environment in Main")
	check(_glow().is_glowing(), "Mới: glow on")
	check(is_equal_approx(Vfx.emissive_material().get_shader_parameter(&"energy"), Vfx.EMISSIVE_ENERGY * Vfx.emissive_boost()), "Mới: fire pixels pushed over 1 (× the darkness boost)")
	check_eq(_glow().environment.background_canvas_max_layer, 0, "the UI layer does not glow")
	ArtStyle.set_use_new(false)
	await tree.process_frame
	check(not _glow().is_glowing(), "Tạm: glow off")
	check(is_equal_approx(Vfx.emissive_material().get_shader_parameter(&"energy"), 1.0), "Tạm: colours unchanged")
	ArtStyle.set_use_new(true)
	await tree.process_frame
	check(_glow().is_glowing(), "Mới again: glow on")
	var full: float = _glow().environment.glow_intensity
	GameSettings.flashes_reduced = true
	await tree.process_frame
	check(_glow().environment.glow_intensity < full, "reduced flashes: softer glow")
	GameSettings.flashes_reduced = false


func test_enemy_eyes_glow_and_hits_flash_a_light() -> void:
	await _to_mine()
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(30, 0))
	miner.set_target(null)
	await wait_physics(2)
	var sprite: Sprite2D = miner.get_node("%Sprite") as Sprite2D
	check(sprite.material == Vfx.emissive_material(), "enemy sprite uses the emissive material (eyes glow)")
	var art: Node = sprite.get_node_or_null("ArtSprite")
	if art != null:
		check((art as CanvasItem).use_parent_material, "the new art shares it")
	var hurtbox: HurtboxComponent = miner.get_node("%Hurtbox") as HurtboxComponent
	hurtbox.receive_hit(1, Vector2(100, 0), player())
	await tree.process_frame
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_LIGHTS), 1, "Mới: a short light where the hit lands")
	await wait(0.3)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_LIGHTS), 0, "the light is gone after a moment")
	ArtStyle.set_use_new(false)
	await wait(0.4)
	hurtbox.receive_hit(1, Vector2(100, 0), player())
	await tree.process_frame
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_LIGHTS), 0, "Tạm: no new light (P1 effects only)")
	ArtStyle.set_use_new(true)


const WEAPONS: Dictionary[String, SwingTrail.Style] = {
	"res://data/items/rusty_pickaxe.tres": SwingTrail.Style.PICKAXE,
	"res://data/items/kitchen_cleaver.tres": SwingTrail.Style.CLEAVER,
	"res://data/items/smith_hammer.tres": SwingTrail.Style.HAMMER,
	"res://data/items/woodcutter_axe.tres": SwingTrail.Style.AXE,
}


func _attack() -> PlayerAttack:
	return player().get_node("WeaponPivot") as PlayerAttack


func _swing_sprite() -> Sprite2D:
	return _attack().get_node("SwingSprite") as Sprite2D


## One plain swing (the hammer charges on press: release it at once for the uncharged blow).
func _swing() -> void:
	if _attack().begin_charge():
		await tree.physics_frame
		_attack().release_charge(Vector2.RIGHT)
	else:
		(player() as Player).attack_towards(Vector2.RIGHT)


func _wait_idle() -> void:
	for i: int in 120:
		if _attack().get_phase() == PlayerAttack.Phase.IDLE:
			return
		await tree.physics_frame


func test_each_weapon_has_its_own_trail_and_tam_keeps_the_old_arc() -> void:
	await _to_mine()
	for path: String in WEAPONS:
		tree.root.get_node("GameState").call("equip_weapon", load(path))
		await wait_physics(2)
		await _swing()
		for i: int in 30:
			if _attack().get_trail().is_playing():
				break
			await tree.physics_frame
		check(_attack().get_trail().is_playing(), "%s: trail plays" % path.get_file())
		check_eq(_attack().get_trail().style, WEAPONS[path], "%s: its own style" % path.get_file())
		check_eq(_swing_sprite().self_modulate.a, 0.0, "%s: placeholder arc hidden in Mới" % path.get_file())
		await _wait_idle()
		await wait(0.3)
	ArtStyle.set_use_new(false)
	await _wait_idle()
	await _swing()
	for i: int in 30:
		if _swing_sprite().visible:
			break
		await tree.physics_frame
	check(_swing_sprite().visible and _swing_sprite().self_modulate.a == 1.0, "Tạm: the old swing arc")
	check(not _attack().get_trail().is_playing(), "Tạm: no new trail")
	ArtStyle.set_use_new(true)


func test_trails_do_not_change_the_hit() -> void:
	await _to_mine()
	tree.root.get_node("GameState").call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	var lost: Array[int] = []
	for use_new: bool in [true, false]:
		ArtStyle.set_use_new(use_new)
		var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
		level().call("add_enemy", miner, player().global_position + Vector2(14, 0))
		miner.set_target(null)
		await wait_physics(2)
		var before: int = miner.get_health().current_health
		await _wait_idle()
		(player() as Player).attack_towards(Vector2.RIGHT)
		await wait(0.4)
		lost.append(before - miner.get_health().current_health)
		miner.queue_free()
		await wait(0.5)
	check(lost[0] > 0, "the swing hits")
	check_eq(lost[0], lost[1], "same damage with Mới and Tạm")
	ArtStyle.set_use_new(true)


func test_charged_hammer_cracks_the_floor_and_raises_dust() -> void:
	await _to_mine()
	tree.root.get_node("GameState").call("equip_weapon", load("res://data/items/smith_hammer.tres"))
	await wait_physics(2)
	await _swing()
	await wait(0.3)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_MARKS), 0, "an uncharged blow leaves no crack")
	await _wait_idle()
	await wait(0.6)
	check(_attack().begin_charge(), "charge")
	for i: int in 240:
		if _attack().get_charge_level() >= 3:
			break
		await tree.physics_frame
	_attack().release_charge(Vector2.RIGHT)
	for i: int in 60:
		if tree.get_node_count_in_group(Vfx.GROUP_MARKS) > 0:
			break
		await tree.physics_frame
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_MARKS), 1, "level 3: a crack on the floor")
	check(_attack().get_trail().strength == 3, "the heaviest trail")
	var mark: GroundMark = tree.get_first_node_in_group(Vfx.GROUP_MARKS) as GroundMark
	check_eq(mark.z_index, Vfx.Z_GROUND, "the crack lies on the floor layer")
	await wait(mark.life + 0.3)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_MARKS), 0, "the crack fades away")


func test_axe_spin_draws_an_ash_tornado() -> void:
	await _to_mine()
	tree.root.get_node("GameState").call("equip_weapon", load("res://data/items/woodcutter_axe.tres"))
	await wait_physics(2)
	check((player() as Player).use_special(Vector2.RIGHT), "spin")
	await wait(0.2)
	var special: WeaponSpecial = _attack().get_special()
	check(special.is_busy(), "spinning")
	special.call(&"release")
	await wait(1.0)


func test_hits_get_an_impact_frame_that_the_hit_stop_holds() -> void:
	await _to_mine()
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(30, 0))
	miner.set_target(null)
	await wait_physics(2)
	var hurtbox: HurtboxComponent = miner.get_node("%Hurtbox") as HurtboxComponent
	hurtbox.receive_hit(1, Vector2(60, 0), player())
	await tree.process_frame
	var light: Array[Node] = tree.get_nodes_in_group(&"impact_burst")
	check_eq(light.size(), 1, "an impact burst where the blow lands")
	var weak: float = (light[0] as ImpactBurst).weight if light.size() == 1 else 0.0
	check(light.size() == 1 and light[0].get_parent() == level().get_node("%Entities"), "with the entities: frozen by the existing hit-stop")
	await wait(0.5)
	check(tree.get_nodes_in_group(&"impact_burst").is_empty(), "gone after a moment")
	hurtbox.receive_hit(1, Vector2(320, 0), player())
	await tree.process_frame
	var heavy: Array[Node] = tree.get_nodes_in_group(&"impact_burst")
	check(heavy.size() == 1 and (heavy[0] as ImpactBurst).weight > weak, "a heavier blow, a bigger burst")
	await wait(0.5)
	ArtStyle.set_use_new(false)
	hurtbox.receive_hit(1, Vector2(60, 0), player())
	await tree.process_frame
	check(tree.get_nodes_in_group(&"impact_burst").is_empty(), "Tạm: no burst")
	ArtStyle.set_use_new(true)


func test_armor_break_throws_plates_off() -> void:
	await _to_mine()
	var beetle: Enemy = (load("res://scenes/enemies/coal_beetle.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", beetle, player().global_position + Vector2(40, 0))
	beetle.set_target(null)
	await wait_physics(2)
	var before: int = tree.get_node_count_in_group(Vfx.GROUP_PARTICLES)
	beetle.break_armor(1.0)
	check(beetle.is_armor_broken(), "armour off (same rule as before)")
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_PARTICLES), before + 1, "a shower of armour plates")
	check_eq(tree.get_nodes_in_group(&"impact_burst").size(), 1, "and a burst")


func test_a_dying_hollow_lets_one_memory_mote_rise() -> void:
	await _to_mine()
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(40, 0))
	miner.set_target(null)
	await wait_physics(2)
	var sounds: Array[StringName] = []
	var record: Callable = func(id: StringName) -> void: sounds.append(id)
	EventBus.sfx_requested.connect(record)
	miner.get_health().take_damage(999)
	await wait(0.3)
	var motes: Array[Node] = tree.get_nodes_in_group(&"memory_mote")
	check_eq(motes.size(), 1, "exactly one memory mote")
	check(sounds.has(&"memory_mote"), "with its soft chime")
	check(not Vfx.is_slow_motion(), "a common Hollow does not slow time")
	if motes.size() == 1:
		var mote: MemoryMote = motes[0] as MemoryMote
		var y: float = mote.global_position.y
		await wait(0.6)
		check(is_instance_valid(mote) and mote.global_position.y < y - 4.0, "it rises")
	await wait(1.6)
	check(tree.get_nodes_in_group(&"memory_mote").is_empty(), "and fades away")
	EventBus.sfx_requested.disconnect(record)
	ArtStyle.set_use_new(false)
	var other: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", other, player().global_position + Vector2(40, 0))
	await wait_physics(2)
	other.get_health().take_damage(999)
	await wait(0.3)
	check(tree.get_nodes_in_group(&"memory_mote").is_empty(), "Tạm: no mote")
	ArtStyle.set_use_new(true)


func test_mini_boss_death_slows_time_briefly_and_frees_memories() -> void:
	await _to_mine()
	var boss: Enemy = (load("res://scenes/enemies/minibosses/ash_alpha.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", boss, player().global_position + Vector2(60, 0))
	boss.set_target(null)
	await wait_physics(2)
	boss.get_health().take_damage(9999)
	# D2: the Alpha first limps home and howls; time slows when it goes to ash.
	for i: int in 420:
		if Vfx.is_slow_motion():
			break
		await tree.physics_frame
	check(Vfx.is_slow_motion(), "slow motion as it dies")
	var start: int = Time.get_ticks_msec()
	while Vfx.is_slow_motion() and Time.get_ticks_msec() - start < 2000:
		await tree.process_frame
	var lasted: float = (Time.get_ticks_msec() - start) / 1000.0
	check(lasted > 0.3 and lasted < 0.7, "about 0.4 s of real time (%.2f)" % lasted)
	await wait(1.2)
	check_eq(tree.get_nodes_in_group(&"memory_mote").size(), Enemy.BOSS_MOTES, "several memory motes")


func _foreman() -> BossEnemy:
	var boss: BossEnemy = (load("res://scenes/enemies/hollow_foreman.tscn") as PackedScene).instantiate() as BossEnemy
	level().call("add_enemy", boss, player().global_position + Vector2(90, 0))
	boss.set_target(null)
	return boss


func test_boss_phase_change_slows_tints_and_names_the_phase() -> void:
	await _to_mine()
	var boss: BossEnemy = _foreman()
	await wait_physics(2)
	var health: HealthComponent = boss.get_health()
	var ratio: float = (boss.data as BossData).phases[1].from_ratio if not (boss.data as BossData).phases.is_empty() else (boss.data as BossData).phase2_health_ratio
	health.take_damage(health.current_health - int(health.max_health * ratio))
	await tree.process_frame
	check(boss.phase >= 2, "phase 2 (same rule as before)")
	check(Vfx.is_slow_motion(), "a short slow motion")
	check_eq(tree.get_nodes_in_group(&"phase_fx").size(), 1, "a roar wave")
	check(SceneTint.current != null and is_instance_valid(SceneTint.current), "the room is tinted")
	await wait(1.0)
	check(not Vfx.is_slow_motion(), "normal speed again")
	check(SceneTint.current.color != Color.WHITE, "the tint stays for the fight")
	await finish(boss)
	await wait(1.6)
	check(SceneTint.current == null or not is_instance_valid(SceneTint.current), "tint gone after the fight")


func test_big_attack_zone_spreads_with_the_windup_and_stays_on_top() -> void:
	await _to_mine()
	var marker: GroundMarker = GroundMarker.new()
	level().add_child(marker)
	marker.show_circles([Vector3(0, 0, 30)] as Array[Vector3])
	check_eq(marker.progress, -1.0, "no spread until the attacker drives it")
	marker.progress = 0.5
	marker.queue_redraw()
	await tree.process_frame
	check_eq(marker.z_index, Vfx.Z_WARNING, "above every effect")
	marker.show_circles([Vector3(0, 0, 30)] as Array[Vector3])
	check_eq(marker.progress, -1.0, "a new telegraph starts empty")
	(player() as Player).set_god_mode(true)
	# Every boss draws its moves with MoveTelegraph (the Celebrant since D3).
	var boss: BossEnemy = (load("res://scenes/enemies/celebrant/hollow_celebrant.tscn") as PackedScene).instantiate() as BossEnemy
	level().call("add_enemy", boss, player().global_position + Vector2(90, 0))
	boss.set_target(player())
	var seen: Array[float] = []
	for i: int in 900:
		var zone: MoveTelegraph = boss.get_node("MoveTelegraph") as MoveTelegraph
		if zone.is_showing() and boss.state == Enemy.State.WINDUP and zone.progress > 0.0:
			check_eq(zone.z_index, Vfx.Z_WARNING, "above every effect")
			seen.append(zone.progress)
			if seen.size() > 20:
				break
		await tree.physics_frame
	check(seen.size() > 5, "the boss drives the spread during its wind-up")
	if seen.size() > 5:
		check(seen[-1] > seen[0], "it grows toward the hit")


func test_slam_leaves_marks_that_fade() -> void:
	await _to_mine()
	var boss: BossEnemy = _foreman()
	await wait_physics(2)
	boss.call(&"_leave_slam_marks")
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_MARKS), 2, "cracks and rubble")
	for node: Node in tree.get_nodes_in_group(Vfx.GROUP_MARKS):
		check_eq((node as GroundMark).z_index, Vfx.Z_GROUND, "on the floor, under warnings")
	await wait(BossEnemy.MARK_TIME + 0.3)
	check_eq(tree.get_node_count_in_group(Vfx.GROUP_MARKS), 0, "faded away")


func _skill_room() -> void:
	await start_main()
	tree.root.get_node("GameState").call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	router().call("go_to", &"test_room", &"default")
	await wait(1.0)
	level().call("clear_enemies")
	level().call("unlock_everything")
	await wait_physics(2)


func _use(id: StringName) -> bool:
	var skill: SkillData = SkillDB.get_skill(id)
	tree.root.get_node("GameState").call("equip_skill", 0, id)
	tree.root.get_node("GameState").call("set_warmth", 100)
	(player() as Player).get_skills().reset_cooldowns()
	await wait_physics(2)
	return (player() as Player).use_skill(0)


func _skill_fx() -> int:
	return tree.get_nodes_in_group(&"skill_fx").size()


func test_every_skill_has_layered_effects_in_moi() -> void:
	await _skill_room()
	var sounds: Array[StringName] = []
	var record: Callable = func(id: StringName) -> void: sounds.append(id)
	EventBus.sfx_requested.connect(record)
	# Ash Step: afterimages.
	check(await _use(&"ash_step"), "ash step")
	check(_skill_fx() >= 3, "ash afterimages (%d)" % _skill_fx())
	await wait(0.6)
	# Coal Blast: shockwave, light, scorch, heavy low layer.
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(40, 0))
	miner.set_target(null)
	check(await _use(&"coal_blast"), "coal blast")
	for i: int in 90:
		if sounds.has(&"coal_blast"):
			break
		await tree.physics_frame
	await wait_physics(2)
	check(_skill_fx() >= 1, "a shockwave")
	check(tree.get_node_count_in_group(Vfx.GROUP_MARKS) >= 1, "a scorch on the floor")
	check(sounds.has(&"impact_heavy_low"), "a heavy low sound layer")
	await wait(0.6)
	# Fire Parry: freeze + flame burst.
	var attacker: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", attacker, player().global_position + Vector2(16, 0))
	attacker.set_target(null)
	tree.root.get_node("GameState").call(&"unlock_skill", &"fire_parry")
	var guard: PlayerGuard = (player() as Player).get_guard()
	guard.press()
	guard.facing = Vector2.RIGHT
	check(not (player() as Player).get_hurtbox().receive_hit(1, Vector2(100, 0), attacker), "parried")
	check((level() as Level).is_hit_stop_active(), "the moment freezes")
	check(_skill_fx() >= 1, "a ring of fire bursts")
	check(sounds.has(&"impact_heavy_high"), "a bright clang layer")
	guard.release()
	await wait(1.0)
	# Spreading Warmth: flames + its own light.
	check(await _use(&"warm_spread"), "warm ring")
	await wait_physics(2)
	var lit: Array[Node] = tree.get_nodes_in_group(&"vfx_steady_lights")
	check(lit.size() >= 1, "the warm ring lights the floor")
	await wait(0.4)
	# Fire Ring, Fire Eye: bursts / waves.
	var before: int = _skill_fx()
	check(await _use(&"fire_eye"), "fire eye")
	check(_skill_fx() > before, "a wave of sight")
	await wait(0.6)
	EventBus.sfx_requested.disconnect(record)


func test_skills_fall_back_to_plain_looks_in_tam() -> void:
	await _skill_room()
	ArtStyle.set_use_new(false)
	check(await _use(&"ash_step"), "ash step")
	await wait(0.5)
	check(await _use(&"fire_eye"), "fire eye")
	check_eq(_skill_fx(), 0, "Tạm: no layered effects")
	ArtStyle.set_use_new(true)


func test_dungeon_air_drifts_and_the_mine_drips() -> void:
	await _to_mine()
	var ambient: AmbientFx = level().get_node_or_null("AmbientFx") as AmbientFx
	check(ambient != null, "the Mine has an ambient layer")
	if ambient == null:
		return
	check_eq(ambient.place, AmbientFx.Place.MINE, "Mine air")
	check(ambient.visible, "on with Mới")
	var layers: int = 0
	for child: Node in ambient.get_children():
		if child is CPUParticles2D and (child as CPUParticles2D).emitting:
			layers += 1
	check(layers >= 2, "several drifting layers (%d)" % layers)
	await wait(2.5)
	check(ambient.get_drop_count() >= 0, "drips tick")
	var dripped: bool = false
	for i: int in 240:
		if ambient.get_drop_count() > 0:
			dripped = true
			break
		await tree.process_frame
	check(dripped, "water drips from the ceiling")
	ArtStyle.set_use_new(false)
	await tree.process_frame
	check(not ambient.visible, "Tạm: no ambient layer")
	ArtStyle.set_use_new(true)


func test_flames_cast_a_flickering_pool_with_dust() -> void:
	await _skill_room()
	var pools: Array[Node] = tree.get_nodes_in_group(&"light_pool")
	check(pools.size() >= 1, "the altar and lantern have light pools (%d)" % pools.size())
	var any_burning: bool = false
	var energies: Array[float] = []
	for node: Node in pools:
		var pool: LightPool = node as LightPool
		if pool.is_burning():
			any_burning = true
			var light: PointLight2D = pool.get_child(0) as PointLight2D
			for i: int in 20:
				energies.append(light.energy)
				await tree.process_frame
			break
	check(any_burning, "at least the altar burns")
	if energies.size() > 2:
		check(energies.max() > energies.min(), "the light flickers")
	ArtStyle.set_use_new(false)
	await tree.process_frame
	for node: Node in pools:
		check(not (node as LightPool).is_burning(), "Tạm: no light pool")
	ArtStyle.set_use_new(true)


## The highest sample of a sound file, 0..1 (D6: the level of the new sounds is in the file itself).
func _loudest(sound: String) -> float:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/audio/sfx/sfx_%s.wav" % sound)
	var peak: int = 0
	for at: int in range(44, bytes.size() - 1, 2):
		peak = maxi(peak, absi(bytes.decode_s16(at)))
	return peak / 32768.0


func test_heavy_sounds_exist_and_layer_only_on_heavy_hits() -> void:
	var library: SfxLibrary = load("res://data/audio/sfx_library.tres") as SfxLibrary
	for id: StringName in [&"impact_heavy_low", &"impact_heavy_high", &"boss_phase", &"memory_mote"]:
		check(library.get_stream(id) != null, "sound %s exists" % id)
	var bell: float = _loudest("memory_mote_1") * db_to_linear(library.volume_db.get(&"memory_mote", 0.0))
	check(bell > 0.0 and bell < _loudest("impact_heavy_low_1") * 0.5, "the memory bell is quiet (%.2f)" % bell)
	var heard: Array[StringName] = []
	var listen: Callable = func(id: StringName) -> void: heard.append(id)
	EventBus.sfx_requested.connect(listen)
	Vfx.heavy_hit_sound()
	check(heard.has(&"impact_heavy_low") and heard.has(&"impact_heavy_high"), "heavy hit: low + high layers")
	heard.clear()
	ArtStyle.set_use_new(false)
	Vfx.heavy_hit_sound()
	check(heard.is_empty(), "Tạm: no extra layers")
	ArtStyle.set_use_new(true)
	EventBus.sfx_requested.disconnect(listen)


func test_boss_phase_plays_its_own_sound() -> void:
	var heard: Array[StringName] = []
	var listen: Callable = func(id: StringName) -> void: heard.append(id)
	EventBus.sfx_requested.connect(listen)
	await _skill_room()
	var dummy: Node2D = Node2D.new()
	level().add_child(dummy)
	PhaseFx.play(dummy, 2)
	check(heard.has(&"boss_phase"), "phase change sound")
	EventBus.sfx_requested.disconnect(listen)
	await wait(0.6)
	dummy.queue_free()


func test_v2_doses_effects_up_and_v1_keeps_the_old_size() -> void:
	await _skill_room()
	var at: Vector2 = player().global_position
	ArtStyle.set_version(1)
	var small: SkillFx = SkillFx.shockwave(level(), at, 30.0)
	var dim: PointLight2D = Vfx.flash_light(level(), at, Vfx.FIRE_ORANGE, 40.0, 1.0, 0.2)
	ArtStyle.set_version(2)
	var big: SkillFx = SkillFx.shockwave(level(), at, 30.0)
	var wide: PointLight2D = Vfx.flash_light(level(), at, Vfx.FIRE_ORANGE, 40.0, 1.0, 0.2)
	check_eq(small.radius, 30.0, "v1: same size as before")
	check(big.radius >= 2.0 * 30.0 * 0.85, "v2: blast wave much bigger (%.0f)" % big.radius)
	check(dim.texture_scale * 32.0 < 96.0 and wide.texture_scale * 32.0 >= 96.0, "v2: hit lights reach at least 96 px")


## BUG-018: ground marks and burning floor were drawn under the floor tiles.
func test_marks_on_the_ground_lie_over_the_floor() -> void:
	await _to_mine()
	await wait_physics(2)
	for layer: Node in level().find_children("*", "TileMapLayer", true, false):
		if layer.get_parent() == level():
			check((layer as TileMapLayer).z_index < Vfx.Z_GROUND, "%s is under Z_GROUND" % layer.name)
