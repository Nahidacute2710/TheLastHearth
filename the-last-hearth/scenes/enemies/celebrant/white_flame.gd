class_name WhiteFlame
extends Node2D
## C6.4 phase 3: the Celebrant has become the flame. White-gold tongues behind his body, taller than
## the mitre, and a wide pale light. Picture only; gone while he is stunned.

const HALF_WIDTH: float = 34.0
const HEIGHT: float = 104.0
const TONGUES: int = 9
const CORE: Color = Color("fff4d6")

## Returns true while the flame burns.
var burning: Callable = Callable()

var _time: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	LightPool.attach(self, Vector2(0, -24), 150.0, CORE, 1.0, func() -> bool: return visible)


func _process(delta: float) -> void:
	_time += delta
	visible = not burning.is_valid() or bool(burning.call())
	queue_redraw()


func _draw() -> void:
	for layer: int in 2:
		for k: int in TONGUES:
			var x: float = lerpf(-HALF_WIDTH, HALF_WIDTH, float(k) / (TONGUES - 1)) * (1.0 - layer * 0.3)
			var beat: float = _time * 6.0 + k * 1.9 + layer
			var height: float = (HEIGHT - absf(x) * 1.7 + 10.0 * sin(beat)) * (1.0 - layer * 0.22)
			var tint: Color = Vfx.glow(CORE, 1.25) if layer == 1 else Vfx.FIRE_YELLOW
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 9, 3), Vector2(x - 6, -height * 0.45), Vector2(x + 5.0 * sin(beat * 1.3), -height),
				Vector2(x + 6, -height * 0.45), Vector2(x + 9, 3)]), Color(tint, 0.4 if layer == 0 else 0.55))
