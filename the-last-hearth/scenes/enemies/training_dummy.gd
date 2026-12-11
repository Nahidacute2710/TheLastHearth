class_name TrainingDummy
extends Enemy
## Debug test room (C1.6): an armoured straw dummy that never moves or attacks, for trying Armor
## Break, the hammer's charge, backstabs and skills. Heals to full a few seconds after the last hit.

## Seconds without a hit before it heals to full.
const HEAL_DELAY: float = 3.0

var _since_hit: float = 0.0


func _ready() -> void:
	super._ready()
	get_hurtbox().hurt.connect(_on_dummy_hurt)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	velocity = Vector2.ZERO
	_since_hit += delta
	var health: HealthComponent = get_health()
	if _since_hit >= HEAL_DELAY and not health.is_dead() and health.current_health < health.max_health:
		health.reset()


## Never notices anyone: it only takes hits.
func can_see_target(_radius: float) -> bool:
	return false


func _on_dummy_hurt(_damage: int, _knockback: Vector2, _source: Node2D) -> void:
	_since_hit = 0.0
