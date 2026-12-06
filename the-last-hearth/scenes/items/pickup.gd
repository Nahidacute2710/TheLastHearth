class_name Pickup
extends Area2D
## Item lying on the ground. Touching it puts it in the bag (GameState.bag).
## Stays (with the remainder) when the bag is full.

const BOB_HEIGHT: float = 1.5
const BOB_SPEED: float = 3.0
const SPARKLE_PULSE_SPEED: float = 5.0

@export var item: ItemData
@export var count: int = 1

var _time: float = 0.0
var _sparkle: CPUParticles2D = null

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	_sprite.texture = item.icon if item != null else null
	body_entered.connect(_on_body_entered)
	if item != null and item.is_quest_item:
		_add_sparkle()


func _process(delta: float) -> void:
	_time += delta
	_sprite.position.y = -8.0 - absf(sin(_time * BOB_SPEED)) * BOB_HEIGHT
	if _sparkle != null:
		var glow: float = 1.0 + 0.35 * (0.5 + 0.5 * sin(_time * SPARKLE_PULSE_SPEED))
		_sprite.modulate = Color(glow, glow, glow * 0.85)


func has_sparkle() -> bool:
	return _sparkle != null and _sparkle.emitting


## B0: quest items glitter (placeholder particles + a pulsing glow) so they stand out in the mine.
func _add_sparkle() -> void:
	_sparkle = CPUParticles2D.new()
	_sparkle.name = "Sparkle"
	_sparkle.amount = 10
	_sparkle.lifetime = 0.9
	_sparkle.position = Vector2(0.0, -8.0)
	_sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparkle.emission_sphere_radius = 9.0
	_sparkle.direction = Vector2.UP
	_sparkle.spread = 30.0
	_sparkle.gravity = Vector2.ZERO
	_sparkle.initial_velocity_min = 4.0
	_sparkle.initial_velocity_max = 10.0
	_sparkle.scale_amount_min = 1.0
	_sparkle.scale_amount_max = 2.0
	_sparkle.color = Color(1.6, 1.4, 0.7)
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	_sparkle.color_ramp = fade
	add_child(_sparkle)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or item == null or (body as Player).is_dead():
		return  # a dead player lying on loot must not keep it past the death penalty (BUG-006)
	var left: int = GameState.bag.add(item, count)
	if left < count:
		EventBus.sfx_requested.emit(&"pickup")
	if left == 0:
		set_deferred(&"monitoring", false)
		queue_free()
	else:
		count = left
