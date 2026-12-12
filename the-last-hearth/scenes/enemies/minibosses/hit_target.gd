class_name HitTarget
extends Node2D
## C3.3: a small thing in a mini-boss loop that Maren hits (the snagged whip, a fuse, an egg). It
## has an enemy hurtbox (layer 5): every hit counts 1, an armor-breaking hit counts `hits_needed`.
## Reaching `hits_needed` emits `broken`. Sub-classes draw it.

signal broken

var hits_needed: int = 1
var hits: int = 0
var radius: float = 8.0

var _strong: bool = false
var _done: bool = false
var _hurtbox: HurtboxComponent = null


func _ready() -> void:
	_hurtbox = HurtboxComponent.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = _shape()
	_hurtbox.add_child(shape)
	add_child(_hurtbox)
	_hurtbox.effects_received.connect(_on_effects)
	_hurtbox.hurt.connect(_on_hurt)


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


## Hurtbox shape (sub-classes: a line for a fuse).
func _shape() -> Shape2D:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	return circle


func _on_effects(effects: HitEffects, _source: Node2D) -> void:
	_strong = effects != null and effects.armor_break > 0.0


func _on_hurt(_damage: int, _knockback: Vector2, _source: Node2D) -> void:
	var strong: bool = _strong
	_strong = false
	if _done:
		return
	hits += hits_needed if strong else 1
	queue_redraw()
	if hits >= hits_needed:
		_done = true
		broken.emit()
