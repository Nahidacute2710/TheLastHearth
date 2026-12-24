class_name PhaseFx
extends Node2D
## VFX batch V5: a boss or mini-boss enters a new phase. Short slow motion (it is invulnerable and
## roaring anyway), a roar wave of rings spreading from it, the room tinted a little redder for
## the rest of the fight, and the phase's name over its head. Visual only. "Mới" only.

const WAVE_TIME: float = 0.8
const WAVE_RADIUS: float = 140.0
const WAVE_RINGS: int = 3
const SLOW_TIME: float = 0.25
const SLOW_SCALE: float = 0.4
const TITLE_COLOR: Color = Color(1.0, 0.82, 0.45)
const TITLE_OFFSET: Vector2 = Vector2(0, -52)
const TITLE_TIME: float = 1.6
## Room tint per phase (2, 3…): a palette wine/ember cast multiplied over the world 🧪.
const TINTS: Array[Color] = [Color(1.0, 0.9, 0.86), Color(1.0, 0.82, 0.76)]
const TINT_FLASH: Color = Color(1.0, 0.68, 0.6)
const ROMAN: Array[String] = ["I", "II", "III", "IV"]

var _age: float = 0.0


## Plays the phase change of `enemy` into phase `number` (2 or more).
static func play(enemy: Node2D, number: int) -> PhaseFx:
	if not Vfx.enabled() or enemy == null or not enemy.is_inside_tree():
		return null
	EventBus.sfx_requested.emit(&"boss_phase")
	var parent: Node = enemy.get_parent()
	var wave: PhaseFx = PhaseFx.new()
	wave.position = (parent as Node2D).to_local(enemy.global_position) if parent is Node2D else enemy.global_position
	parent.add_child(wave)
	Vfx.slow_motion(SLOW_TIME, SLOW_SCALE)
	SceneTint.set_phase(enemy, number)
	var title: String = tr_phase(number)
	WorldText.show_at(parent, enemy.global_position + TITLE_OFFSET, title, TITLE_COLOR, TITLE_TIME)
	Vfx.flash_light(parent, enemy.global_position, Vfx.FIRE_ORANGE, 70.0, 1.2, 0.6)
	return wave


static func tr_phase(number: int) -> String:
	return TranslationServer.translate(&"VFX_PHASE") % ROMAN[clampi(number - 1, 0, ROMAN.size() - 1)]


func _ready() -> void:
	Vfx.make_unshaded(self)
	add_to_group(&"phase_fx")
	z_as_relative = false
	z_index = Vfx.Z_FX


func _process(delta: float) -> void:
	_age += delta
	if _age >= WAVE_TIME + 0.3:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for ring: int in WAVE_RINGS:
		var t: float = clampf((_age - ring * 0.12) / WAVE_TIME, 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var alpha: float = (1.0 - t) * (0.5 if GameSettings.flashes_reduced else 0.9)
		draw_arc(Vector2.ZERO, WAVE_RADIUS * ease(t, 0.4), 0.0, TAU, 48, Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.3), alpha), 3.0 - ring)
