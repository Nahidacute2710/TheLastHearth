class_name Reactions
extends RefCounted
## Skills answering each other (D1, COMBAT_V2.md §4.1). Every pair has its own effect; the first
## time one happens its name is written into the Memory Book ("Kết hợp"), and each time the name
## rises where it happened. Explosions of skills go through explode() so pulls and marks can answer;
## anything on fire calls touch_with_fire().

const COAL_STORM: StringName = &"coal_storm"
const SPREADING_FIRE: StringName = &"spreading_fire"
const MARK_BLOOM: StringName = &"mark_bloom"
const FIRE_SHADE: StringName = &"fire_shade"
const REMEMBER: StringName = &"remember"
const LANTERN_VOLLEY: StringName = &"lantern_volley"
const GATHERED: StringName = &"gathered"
## In Memory Book order.
const ALL: Array[StringName] = [COAL_STORM, SPREADING_FIRE, MARK_BLOOM, FIRE_SHADE, REMEMBER, LANTERN_VOLLEY, GATHERED]

const STORM_RADIUS: float = 1.6
const STORM_DAMAGE: int = 2
const COLOR: Color = Color(1.0, 0.78, 0.36)


static func flag_of(id: StringName) -> StringName:
	return StringName("reaction_%s" % id)


static func name_key(id: StringName) -> StringName:
	return StringName("REACTION_%s" % String(id).to_upper())


static func is_known(id: StringName) -> bool:
	return GameState.world.has(flag_of(id))


static func known() -> Array[StringName]:
	return ALL.filter(func(id: StringName) -> bool: return is_known(id))


## A pair just happened at `at` (level px).
static func happened(id: StringName, at: Vector2) -> void:
	var level: Node2D = SceneRouter.get_current_level()
	if level != null:
		WorldText.show_at(level, at + Vector2(0, -56), TranslationServer.translate(name_key(id)), COLOR, 1.3)
	if not is_known(id):
		GameState.world.set_flag(flag_of(id))
		EventBus.toast_requested.emit(TranslationServer.translate(&"TOAST_REACTION_FOUND") % TranslationServer.translate(name_key(id)))
		EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.reaction_happened.emit(id)


## A skill's explosion. Returns how many creatures it hit. Breaks cracked walls (group), is bigger
## inside an Ash Pull, sets off Ember Marks, lights Memory Shades.
static func explode(world: Node2D, center: Vector2, radius: float, damage: int, knockback: float, source: Node2D, effects: HitEffects = null) -> int:
	var tree: SceneTree = world.get_tree()
	for node: Node in tree.get_nodes_in_group(AshPull.GROUP):
		var pull: AshPull = node as AshPull
		if pull.is_pulling() and pull.global_position.distance_to(center) <= radius + AshPull.RADIUS * 0.4:
			radius *= STORM_RADIUS
			damage += STORM_DAMAGE
			pull.finish()
			happened(COAL_STORM, center)
			if Vfx.enabled():
				SkillFx.flame_burst(world, center, radius)
				SkillFx.sparks(world, center, Vector2.UP, 26, 180.0)
				Vfx.flash_light(world, center, Vfx.FIRE_ORANGE, radius * 3.0, 1.6, 0.6)
			break
	var hits: int = CombatArea.blast(world, center, radius, damage, knockback, source, effects)
	for node: Node in tree.get_nodes_in_group(EmberMark.GROUP):
		var mark: EmberMark = node as EmberMark
		if mark.can_bloom() and mark.global_position.distance_to(center) <= radius + 14.0:
			happened(MARK_BLOOM, mark.global_position)
			mark.bloom()
	for node: Node in tree.get_nodes_in_group(CoalBomb.CRACKED_WALL_GROUP):
		var wall: Node2D = node as Node2D
		if wall != null and wall.global_position.distance_to(center) <= radius + 8.0 and wall.has_method(&"blast"):
			wall.call(&"blast")
	touch_with_fire(tree, center, radius)
	if Vfx.enabled():
		SkillFx.shockwave(world, center, radius * 1.3)
		SkillFx.rocks(world, center, 10)
		SkillFx.smoke(world, center, radius)
		SkillFx.sparks(world, center, Vector2.UP, 14, 180.0)
		Vfx.flash_light(world, center, Vfx.FIRE_ORANGE, radius * 3.0, 1.1, 0.35)
		GroundMark.spawn(world, center, GroundMark.Kind.SCORCH, radius * 0.7, 3.0)
		EventBus.sfx_requested.emit(&"impact_heavy_low")
	EventBus.sfx_requested.emit(&"coal_blast")
	return hits


## Fire within `radius` of `center`: a Memory Shade standing there catches it.
static func touch_with_fire(tree: SceneTree, center: Vector2, radius: float) -> void:
	for node: Node in tree.get_nodes_in_group(RoomTrap.GROUP):
		(node as RoomTrap).touch_fire(center, radius)
	for node: Node in tree.get_nodes_in_group(MemoryShade.GROUP):
		var shade: MemoryShade = node as MemoryShade
		if not shade.on_fire and shade.global_position.distance_to(center) <= radius + 6.0:
			shade.catch_fire()
			happened(FIRE_SHADE, shade.global_position)


## Maren relit someone: standing in her Warm Ring she and everyone near feel it.
static func after_relight(player: Player) -> void:
	for node: Node in player.get_tree().get_nodes_in_group(WarmRing.GROUP):
		var ring: WarmRing = node as WarmRing
		if not ring.has_player_inside():
			continue
		player.get_health().heal(1)
		for enemy: Enemy in SkillAction.enemies_near(player.get_tree(), player.global_position, 96.0):
			if enemy.data.hollow and not enemy.is_shattered():
				enemy.add_crack(25.0)
		happened(GATHERED, player.global_position)
		if Vfx.enabled():
			SkillFx.flame_burst(ring.get_parent(), ring.global_position, WarmRing.RADIUS)
		return
