class_name HitboxComponent
extends Area2D
## Attack area. Empty layer, mask = the opponent hurtbox layer. Only monitors while an attack
## is active, and hits each hurtbox at most once per activation.

signal hit_landed(hurtbox: HurtboxComponent)

@export var damage: int = 1
@export var knockback_force: float = 100.0
## Damage dealt to hurtboxes with `takes_mining_damage` (ore veins); -1 = use `damage`.
@export var mining_damage: int = -1
## Damage dealt to hurtboxes with `takes_chopping_damage` (fallen trunks, R3); -1 = use `mining_damage`.
@export var chopping_damage: int = -1
## R3: an explosion (Ash Wisp). The target's HurtboxComponent.blast_reduction lowers it (never below 1).
@export var is_blast: bool = false

## Node whose position defines the knockback origin (usually the attacker body).
var attacker: Node2D = null
## C1: status put on creatures hit (not on ore veins or trunks); null = none.
var effects: HitEffects = null
## C1: optional extra damage per creature hit, `func(hurtbox: HurtboxComponent) -> int` (backstab).
var damage_modifier: Callable = Callable()

## D2.1: creatures one activation can hit (0 = all); ore and trunks do not count.
var max_creatures: int = 0

var _hit_this_activation: Array[HurtboxComponent] = []
var _active_time_left: float = 0.0
var _creatures_hit: int = 0


func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _active_time_left > 0.0:
		_active_time_left -= delta
		if _active_time_left <= 0.0:
			deactivate()


func activate(duration: float) -> void:
	_hit_this_activation.clear()
	_creatures_hit = 0
	_active_time_left = duration
	set_deferred(&"monitoring", true)


func deactivate() -> void:
	_active_time_left = 0.0
	set_deferred(&"monitoring", false)


## True when `hurtbox` was hit by the running (or last) activation.
func has_hit(hurtbox: HurtboxComponent) -> bool:
	return _hit_this_activation.has(hurtbox)


func is_active() -> bool:
	return _active_time_left > 0.0


func _on_area_entered(area: Area2D) -> void:
	var hurtbox: HurtboxComponent = area as HurtboxComponent
	if hurtbox == null or _hit_this_activation.has(hurtbox) or not is_active():
		return
	var is_creature: bool = not hurtbox.takes_mining_damage and not hurtbox.takes_chopping_damage
	if is_creature and max_creatures > 0:
		if _creatures_hit >= max_creatures:
			return
		_creatures_hit += 1
	_hit_this_activation.append(hurtbox)
	var origin: Vector2 = attacker.global_position if attacker != null else global_position
	var direction: Vector2 = (hurtbox.global_position - origin).normalized()
	var dealt: int = _damage_for(hurtbox)
	if is_creature and damage_modifier.is_valid():
		dealt += int(damage_modifier.call(hurtbox))
	if hurtbox.receive_hit(dealt, direction * knockback_force, attacker, effects if is_creature else null):
		hit_landed.emit(hurtbox)


func _damage_for(hurtbox: HurtboxComponent) -> int:
	if hurtbox.takes_chopping_damage and chopping_damage >= 0:
		return chopping_damage
	if (hurtbox.takes_mining_damage or hurtbox.takes_chopping_damage) and mining_damage >= 0:
		return mining_damage
	if is_blast and hurtbox.blast_reduction > 0:
		return maxi(damage - hurtbox.blast_reduction, 1)
	return damage
