class_name FolkFigure
extends Node2D
## D3: someone Maren brought home, standing about in the tavern: breathes, no body, nothing to press.
## Their name shows when Maren is next to them.

const NAME_RANGE: float = 34.0
const NAME_COLOR: Color = Color(1.0, 0.86, 0.6)
const FONT: Font = preload("res://resources/ui/fnt_hud.tres")
const PLAIN: Texture2D = preload("res://assets/characters/customers/chr_old_miner_placeholder.png")

var id: StringName = &""
var name_key: StringName = &""

var _near: bool = false


static func make(who: StringName, title: StringName, frames: SpriteFrames, at: Vector2, faces_left: bool) -> FolkFigure:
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
	return figure


func _ready() -> void:
	add_to_group(&"tavern_folk")
	ArtSwapper.apply(get_node("Sprite") as Sprite2D)


func _process(_delta: float) -> void:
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
