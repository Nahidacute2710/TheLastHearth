class_name DoorShutter
extends StaticBody2D
## D1: the grate that falls into a doorway while a fight goes on (RoomLock). Iron bars on a timber
## head; drops from above with dust, goes back up when the room is quiet. D2: in the forest it is
## roots that grow out of the ground instead.

const WIDTH: float = 64.0
const DEPTH: float = 14.0
const FALL_TIME: float = 0.16
const RISE_TIME: float = 0.35
const TALL: float = 30.0
const IRON: Color = Color("5c6675")
const IRON_LIGHT: Color = Color("9aa3ad")
const IRON_DARK: Color = Color("262a36")
const ART: String = "res://assets/environments/mine/env_door_shutter.png"
const ART_SIDE: String = "res://assets/environments/mine/env_door_shutter_side.png"
const ROOT_ART: String = "res://assets/environments/forest/env_root_shutter.png"
const ROOT_ART_SIDE: String = "res://assets/environments/forest/env_root_shutter_side.png"
const WOOD: Color = Color("5a3626")
const WOOD_LIGHT: Color = Color("8a5a3c")

## Roots instead of a grate (the Ash Forest).
var roots: bool = false
## D3: pictures an area gives instead ("" = the Mine's grate): seen from the front, from the side.
var own_art: String = ""
var own_art_side: String = ""
## Direction through the doorway.
var along: Vector2i = Vector2i.RIGHT

var _down: float = 0.0
var _opening: bool = false
var _landed: bool = false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(DEPTH, WIDTH) if along.x != 0 else Vector2(WIDTH, DEPTH)
	shape.shape = rect
	add_child(shape)
	add_to_group(&"door_shutters")


func open() -> void:
	_opening = true
	collision_layer = 0


func is_open() -> bool:
	return _opening


## D7 (BUG-037): true for a creature that stands under the grate or on its far side, where Maren
## can neither reach it nor get away from the fight.
func shuts_out(enemy: Enemy) -> bool:
	return not _opening and (enemy.position - position).dot(Vector2(along)) > 2.0 - DEPTH * 0.5 - enemy.get_body_radius() \
			and absf((enemy.position - position).dot(Vector2(along.y, along.x))) < WIDTH * 0.5 + 8.0


## It slips through while the grate is still settling and joins the fight inside.
func let_in(enemy: Enemy) -> void:
	add_collision_exception_with(enemy)
	enemy.add_collision_exception_with(self)
	if not enemy.is_stepping_in():
		var inside: Vector2 = position - Vector2(along) * (DEPTH * 0.5 + enemy.get_body_radius() + 8.0)
		enemy.step_in(get_parent().to_global(inside))


func _process(delta: float) -> void:
	_down = move_toward(_down, 0.0 if _opening else 1.0, delta / (RISE_TIME if _opening else FALL_TIME))
	if not _opening and _down >= 1.0 and not _landed:
		_landed = true
		EventBus.sfx_requested.emit(&"wood_break" if roots else &"beetle_crash")
		if Vfx.enabled():
			for i: int in 4:
				var side: float = (i - 1.5) * WIDTH / 4.0
				CombatFx.ash_burst(get_parent(), global_position + (Vector2(0, side) if along.x != 0 else Vector2(side, 4)), 5.0)
	if _opening and _down <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var drop: float = (1.0 - _down) * TALL
	var side: bool = along.x != 0
	var art: Texture2D = ArtStyle.texture((ROOT_ART_SIDE if side else ROOT_ART) if roots else ((ART_SIDE if side else ART) if own_art == "" else (own_art_side if side else own_art)))
	if art != null and roots:
		_draw_roots(art, side)
		return
	if art != null:
		# Coming down it shows its lower part first, as out of a slot in the lintel.
		var shown: float = art.get_height() * clampf(_down, 0.05, 1.0)
		var foot: float = WIDTH * 0.5 + 6.0 if side else 8.0
		var at: Vector2 = Vector2(-art.get_width() * 0.5, foot - art.get_height())
		draw_texture_rect_region(art, Rect2(at, Vector2(art.get_width(), shown)), Rect2(0, art.get_height() - shown, art.get_width(), shown))
		return
	if side:
		# Seen from the side: a row of posts, one behind the other.
		for i: int in 7:
			var y: float = -WIDTH * 0.5 + 6.0 + i * 9.0
			_bar(Vector2(0, y), minf(TALL, 26.0), drop)
		draw_rect(Rect2(-5, -WIDTH * 0.5 - 24.0, 10, 6), WOOD)
	else:
		for i: int in 8:
			_bar(Vector2(-WIDTH * 0.5 + 5.0 + i * 7.7, 6), TALL, drop)
		if drop < TALL * 0.6:
			for y: float in [-18.0, -6.0]:
				draw_rect(Rect2(-WIDTH * 0.5, y - drop, WIDTH, 2), IRON)
				draw_rect(Rect2(-WIDTH * 0.5, y + 2.0 - drop, WIDTH, 1), IRON_DARK)
		draw_rect(Rect2(-WIDTH * 0.5 - 2.0, -TALL - 2.0, WIDTH + 4.0, 7), WOOD)
		draw_rect(Rect2(-WIDTH * 0.5 - 2.0, -TALL - 2.0, WIDTH + 4.0, 1), WOOD_LIGHT)


## Roots come up out of the ground: their tips first.
func _draw_roots(art: Texture2D, side: bool) -> void:
	var shown: float = art.get_height() * clampf(_down, 0.05, 1.0)
	var foot: float = WIDTH * 0.5 + 6.0 if side else 8.0
	draw_texture_rect_region(art, Rect2(-art.get_width() * 0.5, foot - shown, art.get_width(), shown), Rect2(0, 0, art.get_width(), shown))


## One bar standing on `foot`, `tall` px, still `drop` px in the ceiling.
func _bar(foot: Vector2, tall: float, drop: float) -> void:
	var left: float = tall - drop
	if left <= 1.0:
		return
	draw_rect(Rect2(foot.x - 2.0, foot.y - tall, 4, left), IRON_DARK)
	draw_rect(Rect2(foot.x - 1.0, foot.y - tall, 2, left), IRON)
	draw_rect(Rect2(foot.x - 1.0, foot.y - tall, 1, left), IRON_LIGHT)
	draw_colored_polygon([foot + Vector2(-2, -drop), foot + Vector2(2, -drop), foot + Vector2(0, 3.0 - drop)], IRON_LIGHT)
