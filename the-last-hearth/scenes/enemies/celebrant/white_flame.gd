class_name WhiteFlame
extends Node2D
## C6.4 phase 3: the Celebrant has become the flame. Ember tongues with a thin pale edge behind his
## body and a soft light. Picture only; gone while he is stunned. A9: darker than his robe and mask
## and no bloom, so his face, hands and attacks stay readable against it.

const HALF_WIDTH: float = 34.0
const HEIGHT: float = 104.0
const TONGUES: int = 9
const CORE: Color = Color("fff4d6")
## Outer tongues / inner tongues: palette ember colours, below the body in brightness.
const OUTER: Color = Color(0.55, 0.16, 0.08, 0.5)
const INNER: Color = Color(0.86, 0.42, 0.14, 0.42)
const EDGE: Color = Color(1.0, 0.9, 0.66, 0.65)
## Strong enough for the floor, too weak to wash out his white robe (it stacks with the furnaces) 🧪.
const LIGHT_ENERGY: float = 0.5

## Returns true while the flame burns.
var burning: Callable = Callable()

var _time: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	LightPool.attach(self, Vector2(0, -24), 130.0, Vfx.FIRE_ORANGE, LIGHT_ENERGY, func() -> bool: return visible)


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
			var tip: Vector2 = Vector2(x + 5.0 * sin(beat * 1.3), -height)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 9, 3), Vector2(x - 6, -height * 0.45), tip,
				Vector2(x + 6, -height * 0.45), Vector2(x + 9, 3)]), OUTER if layer == 0 else INNER)
			if layer == 0:
				draw_polyline(PackedVector2Array([Vector2(x - 6, -height * 0.45), tip, Vector2(x + 6, -height * 0.45)]), EDGE, 1.0)
