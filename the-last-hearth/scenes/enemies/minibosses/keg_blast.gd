class_name KegBlast
extends RefCounted
## One powder blast (D1): Maren and what she left take `damage` (a guard holds it), enemies take more
## and crack, kegs and mines nearby follow a moment later, the floor is scorched.


static func go(cause: Node2D, at: Vector2, radius: float, damage: int, spare: Enemy = null) -> void:
	var tree: SceneTree = cause.get_tree()
	var parent: Node = cause.get_parent()
	EventBus.sfx_requested.emit(&"barrel_blast")
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in tree.get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body != null and body.global_position.distance_to(at) <= radius + 4.0:
				var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
				if hurtbox != null:
					hurtbox.receive_hit(damage, at.direction_to(body.global_position) * 230.0, cause)
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy == spare or enemy.is_dead() or enemy.global_position.distance_to(at) > radius + enemy.get_body_radius():
			continue
		if enemy.has_method(&"on_powder_blast"):
			enemy.call(&"on_powder_blast", at)
			continue
		var effects: HitEffects = HitEffects.new()
		effects.crack = PowderKeg.ENEMY_CRACK * 0.5
		effects.trick = &"blast"
		effects.burn = 1.5
		CombatArea.hit(enemy.get_hurtbox(), PowderKeg.ENEMY_DAMAGE, at, 200.0, cause, effects)
	for node: Node in tree.get_nodes_in_group(PowderKeg.GROUP):
		var keg: PowderKeg = node as PowderKeg
		if keg != null and keg != cause and keg.global_position.distance_to(at) <= radius + 14.0:
			keg.light(PowderKeg.CHAIN_FUSE)
	Reactions.touch_with_fire(tree, at, radius)
	GroundMark.spawn(parent, at, GroundMark.Kind.SCORCH, radius * 0.7, 5.0)
	if Vfx.enabled():
		SkillFx.flame_burst(parent, at, radius)
		SkillFx.shockwave(parent, at, radius * 1.2)
		SkillFx.rocks(parent, at, 8)
		SkillFx.smoke(parent, at, radius * 0.8)
		Vfx.flash_light(parent, at, Vfx.FIRE_ORANGE, radius * 3.0, 1.3, 0.4)
