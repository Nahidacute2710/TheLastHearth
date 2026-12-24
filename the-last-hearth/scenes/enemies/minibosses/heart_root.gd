class_name HeartRoot
extends HitTarget
## C5.2: one of the Elder Root's three heart roots. Dark knot most of the time; while `lit` it glows
## and a beam of sap-light runs from it to the Elder (`elder`), so Maren sees what feeds it. Only a
## hit on a lit heart counts (`broken`); then it goes dark again until the Elder lights it.

const DARK: Color = Color(0.28, 0.2, 0.14)
const GLOW: Color = Color(1.0, 0.8, 0.35)

var elder: Node2D = null
var lit: bool = false


func _ready() -> void:
	radius = 10.0
	super._ready()
	z_index = AshFog.ABOVE_FOG_Z


func light() -> void:
	lit = true
	hits = 0
	_done = false
	queue_redraw()


func darken() -> void:
	lit = false
	queue_redraw()


func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	if not lit:
		_strong = false
		EventBus.sfx_requested.emit(&"root_creak")
		return
	super._on_hurt(damage, knockback, source)
	if _done:
		lit = false


func _process(_delta: float) -> void:
	if lit:
		queue_redraw()


func _draw() -> void:
	if lit and elder != null and is_instance_valid(elder):
		var to: Vector2 = to_local(elder.global_position + Vector2(0, -8))
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		draw_line(Vector2.ZERO, to, Color(GLOW, 0.25 + 0.3 * pulse), 3.0)
		draw_circle(Vector2.ZERO, radius + 4.0 + 2.0 * pulse, Color(GLOW, 0.3))
	if ArtStyle.draw(self, "res://assets/environments/forest/env_heart_root_%s.png" % ("lit" if lit else "dark"), Vector2(-20, -17)):
		return
	draw_circle(Vector2.ZERO, radius, GLOW if lit else DARK)
	for k: int in 4:
		var angle: float = k * PI * 0.5 + 0.4
		draw_line(Vector2.from_angle(angle) * radius, Vector2.from_angle(angle) * (radius + 6.0), DARK.darkened(0.2), 2.0)
