extends SkillAction
## "Bước Tro" (move slot): Maren turns to ash and dashes 56 px the way she moves (or aims), through
## thin ash veils (group `ash_veil`) and enemies, invulnerable for 0.2 s. Values 🧪.

const DISTANCE: float = 56.0
const DURATION: float = 0.14
const INVULNERABILITY: float = 0.2
## Veils stay passable a little after the dash so Maren is never left inside one.
const VEIL_GRACE: float = 0.12
const VEIL_GROUP: StringName = &"ash_veil"

var _veils: Array[PhysicsBody2D] = []
var _left: float = 0.0


func activate(direction: Vector2) -> bool:
	if not player.skill_dash(direction, DISTANCE, DURATION, INVULNERABILITY):
		return false
	for node: Node in get_tree().get_nodes_in_group(VEIL_GROUP):
		var veil: PhysicsBody2D = node as PhysicsBody2D
		if veil != null:
			player.add_collision_exception_with(veil)
			_veils.append(veil)
	_left = DURATION + VEIL_GRACE
	EventBus.sfx_requested.emit(&"ash_step")
	return true


func cancel() -> void:
	_restore()


func _tick(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_restore()


func _restore() -> void:
	_left = 0.0
	for veil: PhysicsBody2D in _veils:
		if is_instance_valid(veil) and is_instance_valid(player):
			player.remove_collision_exception_with(veil)
	_veils.clear()


func _exit_tree() -> void:
	_restore()
