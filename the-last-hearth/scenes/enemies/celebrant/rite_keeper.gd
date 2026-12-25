class_name RiteKeeper
extends HollowKeeper
## D3: one of the six Hearthkeepers who still stand round the Celebrant's altar and hold the ring of
## fire. While he holds he hears nothing and nothing reaches him. Woken, he fights like any Hollow
## Keeper. Called back by the lantern he lets go of the ring for good (RiteCircle); struck down, he
## only falls, and the Celebrant takes his share of the fire himself.

var holding: bool = true
## Which of the six arcs is his.
var post: int = 0


func _ready() -> void:
	super._ready()
	remove_from_group(&"enemies")
	hold_ring()


## Back to his place, hands to the fire.
func hold_ring() -> void:
	holding = true
	if is_in_group(&"enemies"):
		remove_from_group(&"enemies")
	_cancel_attack()
	velocity = Vector2.ZERO
	hunts = false
	court = Rect2()
	if crack != null and crack.value > 0.0:
		crack.mend(false)
	_hurtbox.set_deferred(&"monitorable", false)
	_change_state(State.IDLE)


func let_loose(prey: Node2D) -> void:
	if not holding or is_dead():
		return
	holding = false
	hunts = true
	add_to_group(&"enemies")
	_hurtbox.set_deferred(&"monitorable", true)
	rise(0.7)
	set_target(prey)
	last_seen_position = prey.global_position if prey != null and is_instance_valid(prey) else global_position
	_change_state(State.CHASE)
	EventBus.sfx_requested.emit(&"burner_torch")


## Turned to the altar while he holds (rite animation where the art has one).
func _physics_process(delta: float) -> void:
	if holding and not is_dead():
		velocity = Vector2.ZERO
		_state_time += delta
		_update_tint()
		return
	super._physics_process(delta)
