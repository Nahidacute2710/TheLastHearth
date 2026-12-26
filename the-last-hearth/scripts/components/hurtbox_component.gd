class_name HurtboxComponent
extends Area2D
## Area that receives hits. Layer 4 (PlayerHurtbox) or 5 (EnemyHurtbox), empty mask:
## hitboxes detect hurtboxes, never the other way around.
## Invulnerability (hurt i-frames, dodge) turns the hurtbox off so hitboxes cannot see it.

signal hurt(damage: int, knockback: Vector2, source: Node2D)
## C1: status of the hit (armor break, stun...), emitted just before `hurt` when the hit carries any.
signal effects_received(effects: HitEffects, source: Node2D)
## C1: a hit reached it during an evading invulnerability (a dodge): a near miss.
signal evaded(source: Node2D)

@export var health: HealthComponent
## Sound the attacker plays when its hit lands here (an ore vein clinks instead of the flesh hit).
@export var hit_sfx: StringName = &"hit"
## Ore veins: weapons deal their mining damage here instead of their combat damage.
@export var takes_mining_damage: bool = false
## Fallen trunks (R3): weapons deal their chopping damage here.
@export var takes_chopping_damage: bool = false

## Damage taken from blasts (HitboxComponent.is_blast) is lowered by this much, to at least 1 (R3 food).
var blast_reduction: int = 0

## Debug god mode: never takes damage, independent of i-frames.
var debug_invulnerable: bool = false
## C1: optional parry, `func(damage, knockback, source, effects) -> bool`; true = the hit is
## stopped (no damage, not landed). Set by the "Đỡ Lửa" skill during its window.
var guard: Callable = Callable()

## D1: optional guard that may lower the damage, `func(damage, knockback, source, effects) -> int`:
## the damage left, or -1 when the hit is stopped whole (PlayerGuard).
var block: Callable = Callable()

## D2: the fight is decided (a boss on his knees): nothing hurts her now.
var sheltered: bool = false

## Whoever hit last, set before the damage lands (what killed her: RoadAdvice).
var last_source: Node2D = null

var _evading: bool = false

var _invulnerable_time_left: float = 0.0


func _physics_process(delta: float) -> void:
	if _invulnerable_time_left > 0.0:
		_invulnerable_time_left -= delta
		if _invulnerable_time_left <= 0.0:
			_invulnerable_time_left = 0.0
			_evading = false
			set_deferred(&"monitorable", true)


## Returns true when the hit was accepted.
func receive_hit(damage: int, knockback: Vector2, source: Node2D, effects: HitEffects = null) -> bool:
	if is_invulnerable():
		if _evading and not debug_invulnerable:
			evaded.emit(source)
		return false
	if guard.is_valid() and bool(guard.call(damage, knockback, source, effects)):
		return false
	if block.is_valid():
		damage = int(block.call(damage, knockback, source, effects))
		if damage < 0:
			return false
	if effects != null:
		effects_received.emit(effects, source)
	last_source = source
	if health != null:
		health.take_damage(damage)
	hurt.emit(damage, knockback, source)
	return true


## Starts or extends invulnerability. Shared by hurt i-frames and dodge.
## `evading` (a dodge): the hurtbox stays visible so hits reach it, are refused and reported as
## `evaded` (near misses give Warmth); a refused hit is used up and does not land later.
func start_invulnerability(duration: float, evading: bool = false) -> void:
	if duration <= 0.0:
		return
	_invulnerable_time_left = maxf(_invulnerable_time_left, duration)
	_evading = evading
	set_deferred(&"monitorable", evading)


func is_invulnerable() -> bool:
	return debug_invulnerable or sheltered or _invulnerable_time_left > 0.0
