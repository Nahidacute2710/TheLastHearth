extends SkillAction
## "Nổ Than": throw a lump of coal that bursts (radius 28, 3 damage) and breaks cracked walls.
## D1: A "Than Dính": it sticks, pressed again it goes off harder. B "Than Chùm": three smaller
## lumps fanned out. Values 🧪 (COMBAT_V2.md §4).

const SPEED: float = 160.0
const RANGE: float = 96.0
const RADIUS: float = 28.0
const DAMAGE: int = 3
const STICKY_RADIUS: float = 38.0
const STICKY_DAMAGE: int = 5
const CLUSTER_RADIUS: float = 22.0
const CLUSTER_DAMAGE: int = 2
const CLUSTER_ANGLE: float = 0.32

var last_bomb: CoalBomb = null


func activate(direction: Vector2) -> bool:
	if is_branch(SkillLoadout.BRANCH_B):
		for side: int in [-1, 1, 0]:
			_throw(direction.rotated(CLUSTER_ANGLE * side), CLUSTER_RADIUS, CLUSTER_DAMAGE)
	elif is_branch(SkillLoadout.BRANCH_A):
		_throw(direction, STICKY_RADIUS, STICKY_DAMAGE)
		last_bomb.sticky = true
	else:
		_throw(direction, RADIUS, DAMAGE)
	EventBus.sfx_requested.emit(&"knife_throw")
	return true


func can_chain() -> bool:
	return is_instance_valid(last_bomb) and last_bomb.is_armed()


func chain(_direction: Vector2) -> bool:
	last_bomb.explode()
	return true


func _throw(direction: Vector2, radius: float, damage: int) -> void:
	var bomb: CoalBomb = CoalBomb.new()
	bomb.speed = SPEED
	bomb.distance_left = RANGE
	bomb.blast_radius = radius
	bomb.damage = damage
	bomb.source = player
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(bomb)
	bomb.launch(player.global_position + Vector2(0, -8), direction)
	last_bomb = bomb
