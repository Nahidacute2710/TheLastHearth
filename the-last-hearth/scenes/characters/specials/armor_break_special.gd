extends WeaponSpecial
## Rusty Pickaxe special "Bổ Giáp" (C1): raise the pickaxe (orange glint + metal rasp), then chop
## down in front. An armoured enemy loses its armor and is stunned. Hit during the wind-up: cancelled,
## short cooldown. Values 🧪 (docs/redesign/WEAPONS.md §3.1).

const WINDUP: float = 0.2
const ACTIVE: float = 0.1
const RECOVERY: float = 0.3
const REACH: float = 18.0
const RADIUS: float = 12.0
## Added to WeaponData.damage (pickaxe 2 → 3).
const DAMAGE_BONUS: int = 1
const KNOCKBACK: float = 200.0
const ARMOR_BREAK: float = 4.0
const STUN: float = 1.2
const INTERRUPTED_COOLDOWN: float = 2.0
## Heavier than a normal hit (0.05 s): the chop should land with weight (2026-12-12 playtest).
const HIT_STOP: float = 0.08
const GLINT_COLOR: Color = Color(1.0, 0.6, 0.2)
const TINT: Color = Color(1.0, 0.7, 0.35)

enum Stage { IDLE, WINDUP, STRIKE, RECOVERY }

var stage: Stage = Stage.IDLE

var _left: float = 0.0
var _direction: Vector2 = Vector2.RIGHT


func press(direction: Vector2) -> bool:
	if stage != Stage.IDLE or cooldown_left > 0.0:
		return false
	_direction = direction if direction != Vector2.ZERO else Vector2.RIGHT
	attack.rotation = _direction.angle()
	stage = Stage.WINDUP
	_left = WINDUP
	EventBus.sfx_requested.emit(&"armor_break_windup")
	queue_redraw()
	return true


func is_busy() -> bool:
	return stage != Stage.IDLE


func move_factor() -> float:
	return 0.3 if stage != Stage.IDLE else 1.0


func can_dodge() -> bool:
	return stage == Stage.IDLE or stage == Stage.RECOVERY


func interrupt() -> bool:
	if stage != Stage.WINDUP:
		return false
	stage = Stage.IDLE
	cooldown_left = INTERRUPTED_COOLDOWN
	queue_redraw()
	return true


func cancel() -> void:
	if stage == Stage.WINDUP:
		cooldown_left = maxf(cooldown_left, INTERRUPTED_COOLDOWN)
	stage = Stage.IDLE
	queue_redraw()


func _tick(delta: float) -> void:
	if stage == Stage.IDLE:
		return
	_left -= delta
	if stage == Stage.WINDUP:
		queue_redraw()
	if _left > 0.0:
		return
	match stage:
		Stage.WINDUP:
			stage = Stage.STRIKE
			_left = ACTIVE
			var effects: HitEffects = HitEffects.new()
			effects.armor_break = ARMOR_BREAK + GameState.blessings.armor_break_bonus()
			effects.stun = STUN
			attack.strike(_direction, REACH, RADIUS, weapon.damage + DAMAGE_BONUS + GameState.get_food_damage_bonus(), KNOCKBACK, effects, ACTIVE, TINT, -1, HIT_STOP)
			EventBus.sfx_requested.emit(&"swing_heavy")
			cooldown_left = weapon.special_cooldown
		Stage.STRIKE:
			stage = Stage.RECOVERY
			_left = RECOVERY
		Stage.RECOVERY:
			stage = Stage.IDLE
	queue_redraw()


## Wind-up glint at the pickaxe tip (in the pivot's rotated space).
func _draw() -> void:
	if stage != Stage.WINDUP:
		return
	var progress: float = clampf(1.0 - _left / WINDUP, 0.0, 1.0)
	var tip: Vector2 = Vector2(REACH, 0.0)
	draw_circle(tip, 2.0 + 3.0 * progress, Color(GLINT_COLOR, 0.5 + 0.5 * progress))
	draw_arc(tip, RADIUS * (0.5 + 0.5 * progress), 0.0, TAU, 16, Color(GLINT_COLOR, 0.6), 1.0)
