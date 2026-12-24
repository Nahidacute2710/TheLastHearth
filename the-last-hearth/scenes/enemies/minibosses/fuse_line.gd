class_name FuseLine
extends HitTarget
## C3.3: the Hollow Demolisher's powder barrels joined by a burning fuse. The spark runs along the
## fuse for `burn_time` (`burnt` at the end: the barrels blow up). One hit on the fuse, or Maren
## standing on it for `stamp_time`, cuts it (`cut`). Drawn in code (placeholder).

signal cut
signal burnt

const BARREL_SIZE: Vector2 = Vector2(10.0, 10.0)
const STAMP_REACH: float = 8.0
const FUSE_COLOR: Color = Color(0.85, 0.75, 0.55)
const SPARK_COLOR: Color = Color(1.0, 0.3, 0.1)
const BARREL_COLOR: Color = Color(0.5, 0.25, 0.15)
## Phong cách v2 S2: drawn barrel ("Mới"); the box above stays the placeholder ("Tạm").
const BARREL_ART: String = "res://assets/environments/mine/env_powder_barrel.png"

var length: float = 96.0
var direction: Vector2 = Vector2.DOWN
var barrels: int = 3
var burn_time: float = 4.0
var stamp_time: float = 1.0
var player: Node2D = null
## C3 playtest: a fuse waits unlit (the side fuses of a FuseChain) until `lit`; it can be cut anyway.
var lit: bool = true
var fuse_color: Color = FUSE_COLOR
var fuse_width: float = 1.0

var _left: float = 0.0
var _stamped: float = 0.0


func _ready() -> void:
	hits_needed = 1
	super._ready()
	_hurtbox.rotation = direction.angle()
	(_hurtbox.get_child(0) as Node2D).position = Vector2(length * 0.5, 0.0)
	_left = burn_time
	ArtStyle.watch(self)
	broken.connect(func() -> void: cut.emit())


func barrel_positions() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for i: int in barrels:
		spots.append(global_position + direction * length * float(i + 1) / float(barrels))
	return spots


## 0..1 of the fuse burnt.
func burnt_ratio() -> float:
	return 1.0 - _left / maxf(burn_time, 0.01)


func _shape() -> Shape2D:
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(length, 10.0)
	return rect


func _physics_process(delta: float) -> void:
	if _done:
		return
	if lit:
		_left -= delta
	if player != null and is_instance_valid(player) and _on_fuse(player.global_position):
		_stamped += delta
		if _stamped >= stamp_time:
			_done = true
			cut.emit()
			return
	else:
		_stamped = 0.0
	queue_redraw()
	if _left <= 0.0:
		_done = true
		burnt.emit()


func _on_fuse(at: Vector2) -> bool:
	var local: Vector2 = (at - global_position).rotated(-direction.angle())
	return local.x >= 0.0 and local.x <= length and absf(local.y) <= STAMP_REACH


func _draw() -> void:
	var end: Vector2 = direction * length
	draw_line(Vector2.ZERO, end, fuse_color, fuse_width)
	if lit:
		draw_circle(end * burnt_ratio(), 2.5, SPARK_COLOR)
	for i: int in barrels:
		var at: Vector2 = direction * length * float(i + 1) / float(barrels)
		if not ArtStyle.draw(self, BARREL_ART, at + Vector2(-6, -13)):
			draw_rect(Rect2(at - BARREL_SIZE * 0.5 + Vector2(0, -4), BARREL_SIZE), BARREL_COLOR)
