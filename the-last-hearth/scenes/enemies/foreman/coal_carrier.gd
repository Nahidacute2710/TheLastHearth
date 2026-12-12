class_name CoalCarrier
extends Enemy
## C3.2: a Hollow Miner hugging a sack of coal (redesign/BOSSES.md §2.2). Walks slowly to the
## Foreman's furnace and never fights back; reaching it makes that cycle's loading faster
## (`delivered`). Uses the Hollow Miner scene with this script (orange tint = placeholder outline).

signal delivered

const TINT: Color = Color(1.0, 0.62, 0.3)
const ARRIVE: float = 10.0

var furnace: ForemanFurnace = null


func _ready() -> void:
	super._ready()
	_change_state(State.CHASE)


func can_see_target(_radius: float) -> bool:
	return furnace != null and is_instance_valid(furnace)


func _keep_tracking(_delta: float) -> bool:
	return true


func _process_chase(_delta: float) -> void:
	if not can_see_target(0.0):
		velocity = Vector2.ZERO
		return
	var spot: Vector2 = furnace.front()
	if global_position.distance_to(spot) <= ARRIVE:
		delivered.emit()
		EventBus.sfx_requested.emit(&"furnace_fed")
		_change_state(State.DEAD)
		queue_free()
		return
	_walk_to(spot, data.move_speed)


func _update_tint() -> void:
	super._update_tint()
	if _sprite.modulate == Color.WHITE:
		_sprite.modulate = TINT
