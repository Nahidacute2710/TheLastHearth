class_name EnemyRim
extends Sprite2D
## D2.1: a creature in the Ash Fog can always be read: a pale line round its body and a see-through
## copy of its own picture, drawn over the fog and unshaded. Child of the picture it follows, so it
## moves, fades and disappears with it. Under the warning zones and the glint, like PlayerGlow.
## Put on by AshFog.

enum Look { NONE, LIT, DARK, FIRE_EYE }

const SHADER: Shader = preload("res://resources/shaders/player_glow.gdshader")
const RIM_NAME: StringName = &"EnemyRim"
## Line and part of the body that shows over the fog 🧪. LIT: a lit room only needs a hint.
const LINE: Dictionary[Look, Color] = {
	Look.LIT: Color(0.86, 0.92, 1.0, 0.3),
	Look.DARK: Color(0.80, 0.90, 1.0, 0.75),
	Look.FIRE_EYE: Color(1.0, 0.8, 0.35, 1.0),
}
const BODY: Dictionary[Look, float] = {Look.LIT: 0.0, Look.DARK: 0.3, Look.FIRE_EYE: 0.5}

static var _materials: Dictionary[Look, ShaderMaterial] = {}

var look: Look = Look.NONE


## The rim `enemy` wears now, or null.
static func of(enemy: Enemy) -> EnemyRim:
	return body_of(enemy).get_node_or_null(NodePath(RIM_NAME)) as EnemyRim


static func show_on(enemy: Enemy, wanted: Look) -> void:
	var rim: EnemyRim = of(enemy)
	if rim == null:
		if wanted == Look.NONE:
			return
		rim = EnemyRim.new()
		rim.name = RIM_NAME
		rim.z_as_relative = false
		rim.z_index = AshFog.ABOVE_FOG_Z
		body_of(enemy).add_child(rim)
	rim.wear(wanted)


## The picture shown now: the drawn art when there is one, else the placeholder sprite.
static func body_of(enemy: Enemy) -> Node2D:
	var sprite: Node2D = enemy.get_node(^"%Sprite") as Node2D
	var art: Node2D = sprite.get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) as Node2D
	return art if art != null and art.visible else sprite


func wear(wanted: Look) -> void:
	look = wanted
	visible = wanted != Look.NONE
	if not visible:
		return
	material = _material_of(wanted)
	var body: Node2D = get_parent() as Node2D
	texture = FigurePixels.frame_of(body as AnimatedSprite2D) if body is AnimatedSprite2D else (body as Sprite2D).texture
	offset = body.get(&"offset")
	centered = body.get(&"centered")
	flip_h = body.get(&"flip_h")
	if body is Sprite2D:
		hframes = (body as Sprite2D).hframes
		vframes = (body as Sprite2D).vframes
		frame = (body as Sprite2D).frame


static func _material_of(wanted: Look) -> ShaderMaterial:
	if not _materials.has(wanted):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"line_color", LINE[wanted])
		made.set_shader_parameter(&"body_alpha", BODY[wanted])
		_materials[wanted] = made
	return _materials[wanted]
