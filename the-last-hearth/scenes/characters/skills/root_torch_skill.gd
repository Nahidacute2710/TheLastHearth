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

## D1 branches 🧪.
const SMALL_FIRE: float = 26.0
const SMALL_LIGHT: float = 64.0
const TRIANGLE: float = 34.0
const BLOW_BURN: float = 2.0

var torch: RootTorch = null
## The two extra ones of "Ba Đuốc".
var extra: Array[RootTorch] = []


func activate(direction: Vector2) -> bool:
	for old: Variant in [torch] + extra:
		if is_instance_valid(old):
			(old as RootTorch).put_out()
	extra.clear()
	var aim: Vector2 = direction if direction.length() > 0.5 else Vector2.RIGHT * MAX_RANGE
	var wanted: Vector2 = player.global_position + aim.limit_length(MAX_RANGE)
	if not is_branch(SkillLoadout.BRANCH_A):
		torch = _throw(wanted, FIRE_RADIUS, LIGHT_RADIUS, RootTorch.LIGHT_ID)
		return true
	var forward: Vector2 = aim.normalized()
	torch = _throw(wanted + forward * TRIANGLE * 0.6, SMALL_FIRE, SMALL_LIGHT, RootTorch.LIGHT_ID)
	for side: int in [-1, 1]:
		extra.append(_throw(wanted - forward * TRIANGLE * 0.4 + forward.orthogonal() * TRIANGLE * side, SMALL_FIRE, SMALL_LIGHT, StringName("root_torch_%d" % side)))
	return true


func _throw(wanted: Vector2, fire: float, light: float, id: StringName) -> RootTorch:
	var one: RootTorch = RootTorch.new()
	one.light_id = id
	one.time_left = AWAKENED_BURN_TIME if is_awakened() else BURN_TIME
	one.fire_radius = fire
	one.light_radius = light
	one.thrower = player
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(one)
	one.global_position = player.global_position
	one.reset_physics_interpolation()
	one.throw_to(_landing(player.global_position, wanted))
	return one


## "Cầm Đuốc": her blows burn while the torch does.
func _tick(_delta: float) -> void:
	player.blow_burn = BLOW_BURN if is_branch(SkillLoadout.BRANCH_B) and is_instance_valid(torch) and torch.is_burning() else 0.0


func _exit_tree() -> void:
	super._exit_tree()
	if is_instance_valid(player):
		player.blow_burn = 0.0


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
