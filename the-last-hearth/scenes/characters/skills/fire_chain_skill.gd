extends SkillAction
## "Xích Lửa" (D1): chains the two enemies nearest the aim (FireChainLink). Needs two.
## A "Xích Ba": a third one too. B "Siết": the chain snaps short and slams them together.

const RANGE: float = 150.0
const LINK_RANGE: float = 130.0

var link: FireChainLink = null


func activate(_direction: Vector2) -> bool:
	var first: Enemy = nearest_to_aim(RANGE)
	if first == null:
		return false
	var others: Array[Enemy] = enemies_near(get_tree(), first.global_position, LINK_RANGE)
	others.erase(first)
	if others.is_empty():
		EventBus.toast_requested.emit(tr(&"TOAST_CHAIN_NEEDS_TWO"))
		return false
	others.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(first.global_position) < b.global_position.distance_to(first.global_position))
	var bound: Array[Enemy] = [first]
	bound.append_array(others.slice(0, 2 if is_branch(SkillLoadout.BRANCH_A) else 1))
	if is_instance_valid(link):
		link.queue_free()
	link = FireChainLink.new()
	link.snaps = is_branch(SkillLoadout.BRANCH_B)
	link.source = player
	SceneRouter.get_current_level().add_child(link)
	link.bind(bound)
	EventBus.sfx_requested.emit(&"chain_hook")
	return true
