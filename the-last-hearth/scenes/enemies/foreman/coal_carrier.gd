class_name CoalCarrier
extends Enemy
## C3.2: a Hollow Miner hugging a sack of coal (redesign/BOSSES.md §2.2). Walks slowly to the
## Foreman's furnace and never fights back; reaching it adds one notch to the furnace's fuel bar
## (`delivered`). C3 playtest: carries a big coal sack over its head and leaves a faint dotted line
## to the furnace so the player sees where it goes; killed on the way, it drops the sack (no notch).
## Uses the Hollow Miner scene with this script (orange tint = placeholder outline).

signal delivered

const TINT: Color = Color(1.0, 0.62, 0.3)
const ARRIVE: float = 10.0
const SACK_COLOR: Color = Color(0.35, 0.27, 0.2)
const SACK_ART: String = "res://assets/environments/mine/env_coal_sack.png"
const COAL_COLOR: Color = Color(0.1, 0.09, 0.1)
const PATH_COLOR: Color = Color(1.0, 0.6, 0.25, 0.35)

var furnace: ForemanFurnace = null

var _sack: CarriedSack = null


func _ready() -> void:
	super._ready()
	_sack = CarriedSack.new()
	_sack.name = "Sack"
	_sack.carrier = self
	_sack.position = Vector2(0.0, -18.0)
	add_child(_sack)
	_change_state(State.CHASE)


## The bell rang for another shift: puts the sack down and sinks back into the floor.
func leave() -> void:
	if state == State.DEAD:
		return
	SkillFx.ash_puff(get_parent(), global_position, 12.0, 10)
	_change_state(State.DEAD)
	queue_free()


func has_sack() -> bool:
	return _sack != null and is_instance_valid(_sack) and _sack.visible


func _on_died() -> void:
	if has_sack():
		_sack.visible = false
		var dropped: DroppedSack = DroppedSack.new()
		get_parent().add_child(dropped)
		dropped.global_position = global_position + Vector2(0.0, 2.0)
	super._on_died()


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


## The sack over its head and the dotted line to the furnace (drawn above the sprite).
class CarriedSack:
	extends Node2D

	var carrier: CoalCarrier = null

	func _ready() -> void:
		z_index = 1

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if carrier != null and carrier.furnace != null and is_instance_valid(carrier.furnace) and not carrier.is_dead():
			var to: Vector2 = to_local(carrier.furnace.front())
			if Vector2.ZERO.distance_to(to) > 14.0:
				draw_dashed_line(Vector2(0.0, 18.0), to, PATH_COLOR, 1.0, 3.0)
		if ArtStyle.draw(self, SACK_ART, Vector2(-8, -10)):
			return
		draw_circle(Vector2.ZERO, 7.0, SACK_COLOR)
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, Color(0.08, 0.06, 0.05), 1.0)
		for spot: Vector2 in [Vector2(-3, -5), Vector2(1, -6), Vector2(4, -4)]:
			draw_circle(spot, 2.0, COAL_COLOR)


## A sack left on the floor where a carrier fell, fading out.
class DroppedSack:
	extends Node2D

	const LIFE: float = 3.0
	var _left: float = LIFE

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_left -= delta
		modulate.a = clampf(_left / 1.0, 0.0, 1.0)
		if _left <= 0.0:
			queue_free()

	func _draw() -> void:
		if ArtStyle.draw(self, SACK_ART, Vector2(-8, -9)):
			return
		draw_circle(Vector2.ZERO, 6.0, SACK_COLOR)
		for spot: Vector2 in [Vector2(-7, 3), Vector2(6, 4), Vector2(2, 6), Vector2(-3, 5)]:
			draw_circle(spot, 1.5, COAL_COLOR)
