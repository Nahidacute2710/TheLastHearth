class_name ScribeCopy
extends HitTarget
## C6.3: a copy of the Name-Scribe written in ash. Looks like him but casts NO SHADOW; one hit and it
## falls apart; it only writes false letters. Fire Eye draws a grey outline round it.

const WRITE_EVERY: float = 2.4
## Rows at the foot of the art that hold the shadow (not drawn for a copy).
const SHADOW_ROWS: int = 5

var original: NameScribe = null
var player: Node2D = null

var _time: float = 0.0
var _write_left: float = 1.2
var _revealed: bool = false


func _ready() -> void:
	radius = 11.0
	hits_needed = 1
	super._ready()
	get_hurtbox().position = Vector2(0, -14)
	add_to_group(&"scribe_copies")
	add_to_group(&"fire_eye_reveal")
	broken.connect(pop)


func set_revealed(value: bool) -> void:
	_revealed = value
	queue_redraw()


func pop() -> void:
	if is_queued_for_deletion():
		return
	CombatFx.ash_burst(get_parent(), global_position, 9.0)
	EventBus.sfx_requested.emit(&"enemy_ash")
	queue_free()


func _physics_process(delta: float) -> void:
	_time += delta
	if original == null or not is_instance_valid(original) or original.is_dead():
		pop()
		return
	if player != null and is_instance_valid(player):
		global_position += global_position.direction_to(player.global_position).orthogonal() * 14.0 * delta
		_write_left -= delta
		if _write_left <= 0.0:
			_write_left = WRITE_EVERY
			var letter: AshGlyph = AshGlyph.new()
			letter.is_real = false
			letter.player = player
			get_parent().add_child(letter)
			letter.global_position = player.global_position + Vector2.from_angle(_time * 3.0) * 30.0
	queue_redraw()


func _draw() -> void:
	var bob: Vector2 = Vector2(0, roundf(sin(_time * 2.2) * 1.5))
	var art: AnimatedSprite2D = original.get_node(^"%Sprite").get_node_or_null(^"ArtSprite") as AnimatedSprite2D if original != null and is_instance_valid(original) else null
	if art != null and art.sprite_frames != null:
		var frame: Texture2D = art.sprite_frames.get_frame_texture(&"idle_down", int(_time * 4.0) % art.sprite_frames.get_frame_count(&"idle_down"))
		var size: Vector2 = frame.get_size() - Vector2(0, SHADOW_ROWS)
		draw_texture_rect_region(frame, Rect2(Vector2(-size.x * 0.5, -size.y) + bob, size), Rect2(Vector2.ZERO, size))
	else:
		draw_rect(Rect2(Vector2(-7, -34) + bob, Vector2(14, 32)), Color(0.3, 0.26, 0.4))
	if _revealed:
		draw_rect(Rect2(Vector2(-13, -46) + bob, Vector2(26, 46)), Color(0.75, 0.78, 0.82), false, 1.0)
