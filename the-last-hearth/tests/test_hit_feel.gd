extends "res://tests/test_case.gd"
## Lô Hoàn Thiện P1: hit feel is visual + audio only (white blink, sparks along the hit, sounds per
## weapon and armour, ash on death, red screen edge when Maren is hurt, heartbeat at 1 health,
## pickups flying into Maren). No balance number touched; shake is optional, heavy hits only (VFX batch).

const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const BEETLE_SCENE: String = "res://scenes/enemies/coal_beetle.tscn"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const WEAPONS: Array[String] = ["res://data/items/rusty_pickaxe.tres", "res://data/items/kitchen_cleaver.tres",
		"res://data/items/smith_hammer.tres", "res://data/items/woodcutter_axe.tres"]
const COAL: String = "res://data/items/ember_coal.tres"
const MAIL_BAG: String = "res://data/items/lost_mail_bag.tres"
const PlayerScript: GDScript = preload("res://scenes/characters/player.gd")


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _fx(fx_name: String) -> Array[CPUParticles2D]:
	var found: Array[CPUParticles2D] = []
	for node: Node in tree.get_nodes_in_group(CombatFx.GROUP):
		if String(node.name).begins_with(fx_name):
			found.append(node as CPUParticles2D)
	return found


func _vignette() -> HurtVignette:
	return main.find_child("HurtVignette", true, false) as HurtVignette


func _enemy(scene_path: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(scene_path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	return enemy


func _to_mine() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()


func test_enemy_blinks_white_briefly_and_sparks_fly_along_the_hit() -> void:
	await _to_mine()
	var miner: Enemy = _enemy(MINER_SCENE, Vector2(60, 0))
	await wait_physics(2)
	var sprite: CanvasItem = miner.get_node("%Sprite") as CanvasItem
	(miner.get_node("%Hurtbox") as HurtboxComponent).hurt.emit(1, Vector2(120, 0), player())
	await wait_physics(1)
	check_eq(sprite.modulate, Enemy.HURT_FLASH_COLOR, "white blink on the hit")
	var sparks: Array[CPUParticles2D] = _fx("HitSparks")
	check_eq(sparks.size(), 1, "one spark burst")
	if not sparks.is_empty():
		check(sparks[0].direction.dot(Vector2.RIGHT) > 0.99, "sparks fly along the hit (%s)" % sparks[0].direction)
		check_eq(sparks[0].amount, CombatFx.SPARK_AMOUNT, "flesh: small burst")
		check(sparks[0].get_parent() != miner, "sparks live outside the enemy (outlive it)")
	await wait_physics(4)
	check(sprite.modulate != Enemy.HURT_FLASH_COLOR, "the blink lasts about two frames only")
	check(Enemy.HURT_FLASH_TIME <= 2.5 / 60.0, "flash time is 1–2 frames")


func test_armour_changes_sparks_and_sound_per_weapon() -> void:
	await _to_mine()
	var miner: Enemy = _enemy(MINER_SCENE, Vector2(60, 0))
	var beetle: Enemy = _enemy(BEETLE_SCENE, Vector2(-60, 0))
	await wait_physics(2)
	check(beetle.has_active_armor() and not miner.has_active_armor(), "beetle armoured, miner not")
	var names: Array[StringName] = []
	for path: String in WEAPONS:
		var weapon: WeaponData = load(path)
		var flesh: StringName = PlayerScript.hit_sound_for(weapon, miner)
		var armour: StringName = PlayerScript.hit_sound_for(weapon, beetle)
		check(flesh != armour, "%s: armoured hit sounds different" % weapon.id)
		names.append(flesh)
		names.append(armour)
	var unique: Dictionary = {}
	for sound: StringName in names:
		unique[sound] = true
	check_eq(unique.size(), 8, "4 weapons × flesh/armour = 8 distinct sounds")
	check_eq(PlayerScript.hit_sound_for(null, miner), &"hit", "no weapon: the generic hit")
	(beetle.get_node("%Hurtbox") as HurtboxComponent).hurt.emit(1, Vector2(-100, 0), player())
	await wait_physics(1)
	var sparks: Array[CPUParticles2D] = _fx("HitSparks")
	check(not sparks.is_empty() and sparks[0].amount == CombatFx.SPARK_AMOUNT_ARMORED, "armour throws more, hotter sparks")


func test_landed_swing_plays_the_weapon_sound() -> void:
	await _to_mine()
	tree.root.get_node("GameState").call("equip_weapon", load(PICKAXE))
	var miner: Enemy = _enemy(MINER_SCENE, Vector2(60, 0))
	var beetle: Enemy = _enemy(BEETLE_SCENE, Vector2(-60, 0))
	await wait_physics(2)
	player().call("_on_attack_landed", miner.get_node("%Hurtbox"))
	player().call("_on_attack_landed", beetle.get_node("%Hurtbox"))
	check(_played().has(&"hit_pickaxe"), "pickaxe on flesh")
	check(_played().has(&"hit_pickaxe_armored"), "pickaxe on armour")
	check(not _played().has(&"hit"), "no generic hit sound")


func test_enemy_crumbles_to_ash_with_its_own_sound() -> void:
	await _to_mine()
	var miner: Enemy = _enemy(MINER_SCENE, Vector2(60, 0))
	await wait_physics(2)
	(miner.get_node("%Health") as HealthComponent).take_damage(999)
	await wait_physics(1)
	check_eq(_fx("AshBurst").size(), 1, "an ash burst where it died")
	check(_played().has(&"enemy_ash"), "ash sound")
	await wait(0.5)
	check(not is_instance_valid(miner), "the enemy is gone after the fade")
	check(_fx("AshBurst").size() == 1, "the ash keeps drifting after the enemy is freed")
	await wait(1.2)
	check(_fx("AshBurst").is_empty(), "the ash burst frees itself")


func test_maren_hurt_flashes_the_edges_and_low_health_beats() -> void:
	await start_main()
	var vignette: HurtVignette = _vignette()
	check(vignette != null, "vignette in the UI layer")
	EventBus.player_health_changed.emit(5, 5)
	await wait_physics(1)
	check(not vignette.is_flashing() and vignette.get_edge_alpha() == 0.0, "nothing at full health")
	EventBus.player_health_changed.emit(4, 5)
	await wait_physics(1)
	check(vignette.is_flashing() and vignette.get_edge_alpha() > 0.0, "red edge flash on a hit")
	await wait(0.4)
	check(not vignette.is_flashing(), "the flash is short")
	EventBus.player_health_changed.emit(1, 5)
	await wait_physics(1)
	check(vignette.is_low_health() and vignette.get_edge_alpha() > 0.0, "faint red edge at 1 health")
	check(_played().has(&"heartbeat"), "heartbeat at 1 health")
	EventBus.player_health_changed.emit(5, 5)
	await wait_physics(1)
	check(not vignette.is_low_health(), "healed: no more heartbeat")
	await wait(0.4)
	EventBus.player_health_changed.emit(4, 4)
	await wait_physics(1)
	check(not vignette.is_flashing(), "a new max health (new level) is not a hit")
	EventBus.player_health_changed.emit(0, 4)
	await wait_physics(1)
	check(not vignette.is_low_health(), "dead is not 'about to die'")


## VFX batch: shake is now an option for very heavy hits only; a normal hit on Maren never shakes,
## even on Strong (was "no camera shake" while the 2026-12-10 rule held).
func test_real_hit_on_maren_plays_her_sound_and_does_not_shake() -> void:
	await _to_mine()
	tree.root.get_node("SaveManager").call("set_screen_shake", GameSettings.SHAKE_STRONG)
	var camera: Camera2D = player().get_node("%Camera") as Camera2D
	var miner: Enemy = _enemy(MINER_SCENE, Vector2(14, 0))
	miner.call("set_target", player())
	check(await _wait_until(func() -> bool: return _played().has(&"player_hurt"), 120), "Maren's hurt sound")
	check(_vignette().is_flashing() or _vignette().get_edge_alpha() > 0.0, "edge flash after the real hit")
	check_eq(camera.offset, Vector2.ZERO, "a normal hit does not shake (only heavy hits may, ART_BIBLE)")


func test_pickups_fly_into_maren_with_a_sound_by_kind() -> void:
	await _to_mine()
	var coal: ItemData = load(COAL)
	check_eq(coal.get_pickup_sfx(), &"pickup_ore", "coal: ore ting")
	check_eq((load(MAIL_BAG) as ItemData).get_pickup_sfx(), &"pickup_quest", "quest item: its own ting")
	var before: int = GameState.bag.count_of(coal)
	level().call("spawn_pickup", coal, 2, player().global_position + Vector2(40, 0))
	await wait_physics(2)
	player().global_position += Vector2(40, 0)
	player().reset_physics_interpolation()
	await wait_physics(3)
	check_eq(GameState.bag.count_of(coal), before + 2, "in the bag at once (ghost is only a picture)")
	check(_played().has(&"pickup_ore"), "ore ting")
	check(level().find_child("PickupGhost", true, false) != null, "the icon flies into Maren")
	await wait(0.3)
	check(level().find_child("PickupGhost", true, false) == null, "and is gone once it arrived")


func _wait_until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await wait_physics(1)
	return condition.call()
