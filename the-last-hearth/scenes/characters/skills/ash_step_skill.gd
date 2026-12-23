extends SkillAction
## "Bước Tro" (move slot): Maren turns to ash and dashes 56 px the way she moves (or aims), through
## thin ash veils (group `ash_veil`) and enemies, invulnerable for 0.2 s. Values 🧪.

const DISTANCE: float = 56.0
const DURATION: float = 0.14
const INVULNERABILITY: float = 0.2
## Veils stay passable a little after the dash so Maren is never left inside one.
const VEIL_GRACE: float = 0.12
const VEIL_GROUP: StringName = &"ash_veil"
const AFTERIMAGES: int = 4

var _left: float = 0.0


func activate(direction: Vector2) -> bool:
	var from: Vector2 = player.global_position
	if not player.skill_dash(direction, DISTANCE, DURATION, INVULNERABILITY):
		return false
	# VFX batch V6: ash afterimages along the dash, puffs of ash where she leaves and lands.
	var along: Vector2 = direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	SkillFx.afterimages(player, from, from + along * DISTANCE, AFTERIMAGES)
	pass_through([VEIL_GROUP])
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
	clear_pass_through()
