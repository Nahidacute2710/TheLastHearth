class_name DynamiteStick
extends ThrownRock
## A stick of dynamite with a burning fuse (D1). Flies to where Maren stood, lies there FUSE seconds,
## then goes off. A parry sends it back at once: it goes off in the Demolisher's hands.

const SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const ART: String = "res://assets/environments/mine/env_dynamite.png"
const FUSE: float = 0.85
const RADIUS: float = 30.0
const DAMAGE: int = 1

var _lying: bool = false
var _left: float = FUSE
var _time: float = 0.0
var _returned: bool = false


static func throw(thrower: Enemy, from: Vector2, to: Vector2, speed_px: float) -> DynamiteStick:
	var stick: Node2D = SCENE.instantiate() as Node2D
	stick.set_script(load("res://scenes/enemies/minibosses/dynamite_stick.gd"))
	thrower.get_parent().add_child(stick)
	var made: DynamiteStick = stick as DynamiteStick
	made.launch(from, from.direction_to(to), thrower.data, thrower)
	made.speed = speed_px
	made.distance_left = from.distance_to(to)
	return made


func _ready() -> void:
	super._ready()
	add_to_group(&"danger_spots")
	(get_node(^"Sprite") as CanvasItem).visible = false


func is_lying() -> bool:
	return _lying


func reflect(by: Node2D, facing: Vector2, damage: int) -> void:
	_returned = true
	super.reflect(by, facing, damage)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if not _lying:
		super._physics_process(delta)
		return
	_left -= delta
	if _left <= 0.0:
		_go_off()


## End of the flight, a wall or a body: lies down (sent back: goes off).
func _break() -> void:
	if _lying:
		return
	_hitbox.deactivate()
	if _returned:
		_go_off()
		return
	_lying = true


func shoot_down() -> void:
	_go_off()


func _go_off() -> void:
	set_physics_process(false)
	KegBlast.go(self, global_position, RADIUS, DAMAGE)
	queue_free()


func _draw() -> void:
	if _lying:
		var ratio: float = 1.0 - _left / FUSE
		draw_circle(Vector2.ZERO, RADIUS * ratio, Color(1.0, 0.3, 0.15, 0.22))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, PowderKeg.RING, 1.0)
	draw_set_transform(Vector2(0, -3), 0.4 if _lying else _time * 16.0)
	if not ArtStyle.draw(self, ART, Vector2(-10, -8)):
		draw_rect(Rect2(-6, -4, 11, 9), Color(0.78, 0.2, 0.14))
	var spark: Vector2 = Vector2(8, -3)
	draw_line(Vector2(5, -1), spark, Color(0.75, 0.66, 0.5), 1.0)
	draw_circle(spark, 2.5 + sin(_time * 45.0), Vfx.FIRE_YELLOW)
	draw_set_transform(Vector2.ZERO)
