class_name BreathFigure
extends Sprite2D
## Somebody the Breath has eaten or fought against, showing in the dark at the heart of it (D4): the old
## boss whose blow it borrows, or one of the regulars. A flat cold shape from their own drawing.

const FRAMES: String = "res://assets/enemies/%s/enm_%s_v2_frames.tres"
const INK: Color = Color(0.36, 0.62, 0.78)
const FADE: float = 0.45
## Height (px) every figure is brought to, so it fits in the hollow of the flame.
const TALL: float = 52.0
const FEET: Vector2 = Vector2(0, -6)

## D7: moves of the Breath that the one it borrows them from calls something else.
const THEIR_WORDS: Dictionary = {&"antlers": &"sweep", &"names_ring": &"ring_of_names", &"rows": &"litany", &"chain_ring": &"ring"}

var who: StringName = &""

var _shown: float = 0.0
var _goal: float = 0.0
var _time: float = 0.0
var _next: StringName = &""
var _frames: SpriteFrames = null
## Everybody it may show, loaded with the room: a big sheet read in the middle of the fight stopped the
## game for up to 90 ms.
var _known: Dictionary[StringName, SpriteFrames] = {}
var _standing: Texture2D = null


func _ready() -> void:
	var tint: ShaderMaterial = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = "shader_type canvas_item;\nrender_mode unshaded;\nuniform vec4 ink : source_color;\nvoid fragment() {\n\tfloat light = dot(texture(TEXTURE, UV).rgb, vec3(0.3, 0.59, 0.11));\n\tCOLOR = vec4(ink.rgb * (0.35 + 1.1 * light), texture(TEXTURE, UV).a * COLOR.a);\n}\n"
	tint.shader = shader
	tint.set_shader_parameter(&"ink", INK)
	material = tint
	modulate.a = 0.0


func learn(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		if not _known.has(id):
			var path: String = FRAMES % [id, id]
			_known[id] = load(path) as SpriteFrames if ResourceLoader.exists(path) else null


func knows(id: StringName) -> bool:
	return _known.has(id)


## The next shape, once the present one is gone. &"" = nobody.
func show_figure(id: StringName) -> void:
	_next = id
	if who == &"":
		_change()
	elif who != id:
		_goal = 0.0


## D7: the shape makes the blow it lends: `part` 0..1 through the wind-up or the strike. Its feet stay
## where they stood, whatever the picture. An empty `move` = it only stands.
func act(move: StringName, striking: bool, part: float, to_left: bool) -> void:
	if who == &"" or _frames == null:
		return
	var gesture: StringName = (_frames.get_meta(EnemyArt.MOVES, {}) as Dictionary).get(THEIR_WORDS.get(move, move), &"") if move != &"" else &""
	var picture: Texture2D = _standing
	for suffix: String in ["_side", ""]:
		var anim: StringName = StringName("%s_%s%s" % ["attack" if striking else "windup", gesture, suffix])
		if gesture != &"" and _frames.has_animation(anim):
			var count: int = _frames.get_frame_count(anim)
			picture = _frames.get_frame_texture(anim, clampi(int(part * count), 0, count - 1))
			break
	texture = picture
	flip_h = to_left and picture != _standing


func _change() -> void:
	who = _next
	_goal = 0.0
	if who == &"":
		return
	learn([who])
	var frames: SpriteFrames = _known[who]
	_frames = frames
	flip_h = false
	if frames == null:
		who = &""
		return
	for action: StringName in [&"idle_down", &"idle"]:
		if frames.has_animation(action):
			texture = frames.get_frame_texture(action, 0)
			break
	_standing = texture
	if texture == null:
		return
	var used: Rect2 = FigureBounds.opaque(texture)
	var size: float = TALL / maxf(used.size.y, 1.0)
	scale = Vector2(size, size)
	offset = Vector2(texture.get_width() * 0.5 - floorf(used.get_center().x), texture.get_height() * 0.5 - used.end.y)
	_goal = 1.0


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, _goal, delta / FADE)
	if _shown <= 0.0 and _goal <= 0.0 and _next != who:
		_change()
	modulate.a = _shown * (0.62 + 0.14 * sin(_time * 3.1))
	position = FEET + Vector2(sin(_time * 1.7) * 1.5, 0)
