extends SkillAction
## "Kéo Tro" (D1): throws a knot of ash where Maren aims; it drags everything around it together.
## A "Mắt Bão": lasts twice as long and slows. B "Nén Tro": ends with a crushing clap.

const RANGE: float = 110.0
const TIME: float = 1.3

var pull: AshPull = null


func activate(direction: Vector2) -> bool:
	pull = AshPull.new()
	pull.time_left = TIME * (2.0 if is_branch(SkillLoadout.BRANCH_A) else 1.0)
	pull.slows = is_branch(SkillLoadout.BRANCH_A)
	pull.presses = is_branch(SkillLoadout.BRANCH_B)
	pull.source = player
	SceneRouter.get_current_level().add_child(pull)
	pull.global_position = clear_spot(player.global_position, player.global_position + direction.limit_length(RANGE))
	pull.reset_physics_interpolation()
	EventBus.sfx_requested.emit(&"ash_step")
	if Vfx.enabled():
		SkillFx.ash_puff(pull.get_parent(), pull.global_position, 18.0, 14)
	return true
