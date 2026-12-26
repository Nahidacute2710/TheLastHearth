class_name FolkFigure
extends Node2D
## D3: someone Maren brought home, standing about in the tavern: breathes, no body, nothing to press.
## D4: may sit (the table hides the legs) and walks to another place when the part of the day changes.
## Their name shows when Maren is next to them.

const NAME_RANGE: float = 34.0
const NAME_COLOR: Color = Color(1.0, 0.86, 0.6)
const FONT: Font = preload("res://resources/ui/fnt_hud.tres")
const PLAIN: Texture2D = preload("res://assets/characters/customers/chr_old_miner_placeholder.png")

var id: StringName = &""
var name_key: StringName = &""

const WALK_SPEED: float = 46.0
const SEAT_DROP: float = 5.0
const HOP: float = 1.5

var seated: bool = false

var _near: bool = false
var _advice: Interactable = null
var _marker: NewMarker = null
var _way: PackedVector2Array = []
var _walked: float = 0.0
var _ends_left: bool = false
var _ends_seated: bool = false
var _leaves: bool = false


static func make(who: StringName, title: StringName, frames: SpriteFrames, at: Vector2, faces_left: bool, sits: bool = false) -> FolkFigure:
	var figure: FolkFigure = FolkFigure.new()
	figure.id = who
	figure.name_key = title
	figure.name = String(who).to_pascal_case()
	figure.position = at
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = PLAIN
	sprite.offset = Vector2(0, -16)
	sprite.flip_h = faces_left
	sprite.set_meta(ArtSwapper.META_FRAMES, frames)
	figure.add_child(sprite)
	figure.seated = sits
	sprite.position.y = SEAT_DROP if sits else 0.0
	return figure


func _ready() -> void:
	add_to_group(&"tavern_folk")
	ArtSwapper.apply(get_node("Sprite") as Sprite2D)


## D4: has something to say about the road (RoadAdvice): a sparkle, and E to hear it.
func wait_with_advice() -> void:
	if _advice != null:
		return
	_advice = WorldProp.make_interactable(self, 22.0, &"PROMPT_ADVICE")
	_marker = NewMarker.new()
	_marker.position = Vector2(0, -48)
	add_child(_marker)
	_marker.visible = true
	_advice.interacted.connect(func(_actor: Node2D) -> void:
		_advice.enabled = false
		_marker.visible = false
		EventBus.interactable_unavailable.emit(_advice)
		RoadAdvice.open_talk(name_key))


func get_advice() -> Interactable:
	return _advice


## Walks along `way`, then sits or stands there.
func go(way: PackedVector2Array, faces_left: bool, sits: bool) -> void:
	_way = way
	_ends_left = faces_left
	_ends_seated = sits
	_leaves = false
	seated = false


## Up the stairs, gone for today.
func leave(way: PackedVector2Array) -> void:
	go(way, false, false)
	_leaves = true


func is_walking() -> bool:
	return not _way.is_empty()


func _walk(delta: float) -> void:
	var sprite: Sprite2D = get_node("Sprite") as Sprite2D
	var left: float = WALK_SPEED * delta
	while left > 0.0 and not _way.is_empty():
		var step: float = minf(left, position.distance_to(_way[0]))
		if absf(_way[0].x - position.x) > 1.0:
			sprite.flip_h = _way[0].x < position.x
		position = position.move_toward(_way[0], step)
		_walked += step
		left -= maxf(step, 0.01)
		if position.is_equal_approx(_way[0]):
			_way.remove_at(0)
	sprite.position.y = -absf(sin(_walked * 0.28)) * HOP
	if _way.is_empty():
		seated = _ends_seated
		sprite.flip_h = _ends_left
		sprite.position.y = SEAT_DROP if seated else 0.0
		if _leaves:
			queue_free()


func _process(delta: float) -> void:
	if is_walking():
		_walk(delta)
	var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	var near: bool = maren != null and maren.global_position.distance_to(global_position) < NAME_RANGE
	if near != _near:
		_near = near
		queue_redraw()


func _draw() -> void:
	if not _near:
		return
	var text: String = tr(name_key)
	var width: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
	var at: Vector2 = Vector2(roundf(-width * 0.5), 12.0)
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, 4, Color(0.05, 0.04, 0.06, 0.9))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, NAME_COLOR)
