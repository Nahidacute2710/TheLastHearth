extends SkillAction
## "Đuốc Gốc" (spell slot, reworked 2026-12-12 after the C1 playtest): throws a RootTorch toward
## the aim (at most MAX_RANGE px, never through walls); it burns where it lands. One torch at a time.
## The Ash Antler's lanterns can be lit from range by throwing it next to them (decided 2026-12-11).

const MAX_RANGE: float = 96.0
const BURN_TIME: float = 8.0
## C6.5 awakened.
const AWAKENED_BURN_TIME: float = 12.0
const FIRE_RADIUS: float = 40.0
const LIGHT_RADIUS: float = 96.0
## World layer (TECHNICAL_ARCHITECTURE §7) and how far from a wall the torch sticks.
const WALL_MASK: int = 1
const WALL_MARGIN: float = 6.0

var torch: RootTorch = null


func activate(direction: Vector2) -> bool:
	if torch != null and is_instance_valid(torch):
		torch.put_out()
	var aim: Vector2 = direction if direction.length() > 0.5 else Vector2.RIGHT * MAX_RANGE
	var wanted: Vector2 = player.global_position + aim.limit_length(MAX_RANGE)
	torch = RootTorch.new()
	torch.time_left = AWAKENED_BURN_TIME if is_awakened() else BURN_TIME
	torch.fire_radius = FIRE_RADIUS
	torch.light_radius = LIGHT_RADIUS
	torch.thrower = player
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(torch)
	torch.global_position = player.global_position
	torch.reset_physics_interpolation()
	torch.throw_to(_landing(player.global_position, wanted))
	return true


## Where the torch lands: short of the first wall on the way. It flies over enemies and skill
## obstacles (a low arc), so only the level's walls stop it.
func _landing(from: Vector2, to: Vector2) -> Vector2:
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, WALL_MASK)
	var excluded: Array[RID] = [player.get_rid()]
	for _attempt: int in 8:
		query.exclude = excluded
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return to
		var collider: Object = hit["collider"]
		if collider is SkillObstacle or collider is CharacterBody2D:
			excluded.append(hit["rid"] as RID)
			continue
		return (hit["position"] as Vector2) - from.direction_to(to) * WALL_MARGIN
	return to
