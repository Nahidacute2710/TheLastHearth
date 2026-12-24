extends SkillAction
## "Bóng Ký Ức" (D1): leaves a MemoryShade where Maren stands; enemies strike it first.
## A "Bóng Vỡ": it bursts over whoever strikes it. B "Đổi Chỗ": press again to trade places.

const TIME: float = 4.0

var shade: MemoryShade = null


func activate(_direction: Vector2) -> bool:
	if _has_shade():
		shade.queue_free()
	shade = MemoryShade.new()
	shade.time_left = TIME
	shade.bursts = is_branch(SkillLoadout.BRANCH_A)
	shade.source = player
	shade.copy_from(player)
	player.get_parent().add_child(shade)
	shade.global_position = player.global_position
	shade.reset_physics_interpolation()
	EventBus.sfx_requested.emit(&"name_whisper")
	return true


func can_chain() -> bool:
	return is_branch(SkillLoadout.BRANCH_B) and _has_shade()


func chain(_direction: Vector2) -> bool:
	var there: Vector2 = shade.global_position
	SkillFx.afterimages(player, player.global_position, there, 4)
	shade.global_position = player.global_position
	shade.reset_physics_interpolation()
	player.global_position = there
	player.reset_physics_interpolation()
	player.get_hurtbox().start_invulnerability(0.25, true)
	shade = null  # one trade for each shade
	EventBus.sfx_requested.emit(&"ash_step")
	return true


func _has_shade() -> bool:
	return is_instance_valid(shade) and not shade.is_queued_for_deletion()
