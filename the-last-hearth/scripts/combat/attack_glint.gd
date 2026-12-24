class_name AttackGlint
extends Node2D
## C3.1: the white glint on a boss or mini-boss weapon `LEAD` seconds before a REAL attack lands,
## with its own "ding" (BOSSES.md §1, settled 2026-12-11). A feint has the same pose but never
## glints. Drawn in code (placeholder): a white four-point star with a soft halo.
## 2026-12-12 (owner): 0.15 s was shorter than a human reaction (~0.25 s) -> 0.35 s, bigger, brighter.

const LEAD: float = 0.35
## Stays lit until the hit lands.
const SHOW_TIME: float = LEAD
const SIZE: float = 8.0
const COLOR: Color = Color(1.0, 1.0, 1.0)
const HALO_COLOR: Color = Color(1.0, 0.97, 0.85, 0.45)
## P3 reduced flashes: the warning stays (same timing, same sound) but as a bright outline ring
## around a dimmer star, instead of a white flash with a halo.
const REDUCED_RING_COLOR: Color = Color(1.0, 0.8, 0.3)
const REDUCED_STAR_COLOR: Color = Color(0.95, 0.88, 0.7)

const GLINT_ART: String = "res://assets/effects/vfx_attack_glint_%d.png"

## Times flashed (tests).
var flashes: int = 0

var _left: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_index = 6
	visible = false


func flash() -> void:
	flashes += 1
	_left = SHOW_TIME
	visible = true
	queue_redraw()
	EventBus.sfx_requested.emit(&"boss_ding")


func is_showing() -> bool:
	return _left > 0.0


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	queue_redraw()
	if _left <= 0.0:
		visible = false


func _draw() -> void:
	# Pulses once: full size at the flash, a touch smaller as the hit comes.
	var scale_now: float = lerpf(0.8, 1.0, clampf(_left / SHOW_TIME, 0.0, 1.0))
	var size: float = SIZE * scale_now
	if GameSettings.flashes_reduced:
		draw_arc(Vector2.ZERO, size * 0.9, 0.0, TAU, 20, REDUCED_RING_COLOR, 1.5)
		draw_line(Vector2(-size * 0.6, 0), Vector2(size * 0.6, 0), REDUCED_STAR_COLOR, 1.0)
		draw_line(Vector2(0, -size * 0.6), Vector2(0, size * 0.6), REDUCED_STAR_COLOR, 1.0)
		return
	# Lô Art Thử Nghiệm: drawn star frames (ASSET-130), tightening toward the hit.
	var frame: int = clampi(int((1.0 - _left / SHOW_TIME) * 4.0), 0, 3)
	if ArtStyle.draw(self, GLINT_ART % frame, Vector2(-8, -8)):
		return
	draw_circle(Vector2.ZERO, size * 0.6, HALO_COLOR)
	draw_line(Vector2(-size, 0), Vector2(size, 0), COLOR, 2.0)
	draw_line(Vector2(0, -size), Vector2(0, size), COLOR, 2.0)
	var d: float = size * 0.4
	draw_line(Vector2(-d, -d), Vector2(d, d), COLOR, 1.0)
	draw_line(Vector2(-d, d), Vector2(d, -d), COLOR, 1.0)
	draw_rect(Rect2(-1.5, -1.5, 3, 3), COLOR)
