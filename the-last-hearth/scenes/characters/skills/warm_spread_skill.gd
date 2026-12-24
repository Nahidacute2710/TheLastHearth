extends SkillAction
## "Hơi Ấm Lan" (spell slot, reworked 2026-12-12 after the C1 playtest): leaves a WarmRing where
## Maren stands. She does not have to stand still and a hit does not cancel it. One ring at a time.

var ring: WarmRing = null


func activate(_direction: Vector2) -> bool:
	if ring != null and is_instance_valid(ring):
		ring.queue_free()
	ring = WarmRing.new()
	ring.player = player
	ring.is_hearth = is_branch(SkillLoadout.BRANCH_A)
	ring.calls_home = is_branch(SkillLoadout.BRANCH_B)
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(ring)
	ring.global_position = player.global_position
	ring.reset_physics_interpolation()
	EventBus.sfx_requested.emit(&"warm_spread")
	return true


func cancel() -> void:
	if ring != null and is_instance_valid(ring):
		ring.queue_free()
	ring = null
