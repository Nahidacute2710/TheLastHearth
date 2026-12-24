class_name PlayerGlow
extends Sprite2D
## A10: Maren can always be seen. When a creature, a boss or a tall prop in front of her hides a
## good part of her body, her outline and a see-through copy of her picture show over it. Drawn
## under the warning zones and the glint, which stay the loudest thing on screen. Picture only.
## Every Level adds one (tavern, mine, forest, ruins).

const SHADER: Shader = preload("res://resources/shaders/player_glow.gdshader")
## Over the entities, the fog and what stands above it; under Vfx.Z_WARNING and the glint.
const GLOW_Z: int = 4
## Part of her body hidden before the glow comes, and below which it goes again.
const SHOW_AT: float = 0.25
const HIDE_AT: float = 0.15
const FADE_TIME: float = 0.12
## Looks for things in front of her this often (s); between two looks only the picture follows.
const CHECK_EVERY: float = 0.08
## Nothing whose feet are farther than this can reach her (the biggest boss is 96 px).
const REACH: float = 112.0
## A jump longer than this in one physics step is a teleport, not a move (px).
const TELEPORT: float = 24.0

var _player: Player = null
var _entities: Node2D = null
var _hidden: float = 0.0
var _wanted: bool = false
var _check_left: float = 0.0


func setup(player: Player, entities: Node2D) -> void:
	name = "PlayerGlow"
	_player = player
	_entities = entities
	z_as_relative = false
	z_index = GLOW_Z
	# After everyone else, so it copies the picture and the place of this very frame. It moves in the
	# physics step like Maren does: physics interpolation then keeps the two together.
	process_priority = 100
	process_physics_priority = 100
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = SHADER
	material = glow
	modulate.a = 0.0
	visible = false


## Part of Maren's body hidden at the last look, 0..1.
func get_hidden_part() -> float:
	return _hidden


func is_showing() -> bool:
	return _wanted


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		visible = false
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_EVERY
		look()
	modulate.a = move_toward(modulate.a, 1.0 if _wanted else 0.0, delta / FADE_TIME)
	visible = modulate.a > 0.0
	if visible:
		_copy_picture()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return
	var before: Vector2 = global_position
	global_transform = _shown_body().global_transform
	if before.distance_to(global_position) > TELEPORT:
		reset_physics_interpolation()


## Measures how much of her is hidden right now (tests call it directly).
func look() -> void:
	_hidden = _measure() if _player.is_visible_in_tree() and _player.state != Player.State.DEAD else 0.0
	_wanted = _hidden >= (HIDE_AT if _wanted else SHOW_AT)


func _measure() -> float:
	var body: Node2D = _shown_body()
	var tex: Texture2D = _picture_of(body)
	if tex == null:
		return 0.0
	var pieces: Array[FigurePixels.Piece] = []
	_find_in_front(_entities, 0, pieces)
	if pieces.is_empty():
		return 0.0
	var corner: Vector2 = body.get(&"offset") - (tex.get_size() * 0.5 if body.get(&"centered") else Vector2.ZERO)
	var flipped: bool = body.get(&"flip_h")
	var at: Transform2D = body.global_transform
	var points: PackedVector2Array = FigurePixels.points_of(tex)
	var covered: int = 0
	for point: Vector2 in points:
		if flipped:
			point.x = tex.get_width() - point.x
		var spot: Vector2 = at * (corner + point)
		for piece: FigurePixels.Piece in pieces:
			if piece.covers(spot):
				covered += 1
				break
	return float(covered) / maxi(points.size(), 1)


## Bodies drawn after her: feet lower on the screen, or a higher z (bosses that stand above the fog).
func _find_in_front(parent: Node2D, z: int, pieces: Array[FigurePixels.Piece]) -> void:
	var feet: Vector2 = _player.global_position
	for child: Node in parent.get_children():
		var node: Node2D = child as Node2D
		if node == null or node == _player or not node.visible or node is Pickup:
			continue
		var own_z: int = z + node.z_index if node.z_as_relative else node.z_index
		if node.y_sort_enabled:
			_find_in_front(node, own_z, pieces)
			continue
		if own_z < 0 or (own_z == 0 and node.global_position.y <= feet.y):
			continue
		if absf(node.global_position.x - feet.x) > REACH or absf(node.global_position.y - feet.y) > REACH:
			continue
		if _is_effect(node):
			continue
		pieces.append_array(FigurePixels.pieces_of(node, own_z))


func _is_effect(node: Node) -> bool:
	var script: Script = node.get_script() as Script
	return script != null and script.resource_path.begins_with("res://scenes/effects/")


func _shown_body() -> Node2D:
	var sprite: Sprite2D = _player.get_node(^"%Sprite") as Sprite2D
	var art: AnimatedSprite2D = sprite.get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) as AnimatedSprite2D
	return art if art != null else sprite


func _picture_of(body: Node2D) -> Texture2D:
	if body is AnimatedSprite2D:
		return FigurePixels.frame_of(body as AnimatedSprite2D)
	return (body as Sprite2D).texture


func _copy_picture() -> void:
	var body: Node2D = _shown_body()
	texture = _picture_of(body)
	offset = body.get(&"offset")
	centered = body.get(&"centered")
	flip_h = body.get(&"flip_h")
