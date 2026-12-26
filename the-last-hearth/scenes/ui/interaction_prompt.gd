extends Label
## Shows "[key] action" above the focused interactable. Text is built from translation keys.

const SCREEN_OFFSET: Vector2 = Vector2(0.0, -28.0)
## Maren from the soles to the hair, world px.
const MAREN_SIZE: Vector2 = Vector2(20.0, 38.0)

var _target: Interactable = null


func _ready() -> void:
	hide()
	EventBus.interaction_focus_changed.connect(_on_focus_changed)
	EventBus.input_device_changed.connect(func(_pad: bool) -> void:
		if _target != null and is_instance_valid(_target):
			_refresh_text())


func _process(_delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	# D2.1: nothing asks for a key while a boss's last scene plays.
	visible = not is_ending()
	var anchor: Vector2 = _target.get_global_transform_with_canvas().origin + SCREEN_OFFSET
	position = _clear_of_maren(anchor - size * 0.5).round()


## D5: never across Maren herself: the words go above her head when they would cover her.
func _clear_of_maren(at: Vector2) -> Vector2:
	var level: Level = SceneRouter.get_current_level()
	var maren: Player = level.get_player() as Player if level != null else null
	if maren == null:
		return at
	var feet: Transform2D = maren.get_global_transform_with_canvas()
	var tall: float = MAREN_SIZE.y * feet.get_scale().y
	var body: Rect2 = Rect2(feet.origin - Vector2(MAREN_SIZE.x * 0.5 * feet.get_scale().x, tall), Vector2(MAREN_SIZE.x * feet.get_scale().x, tall))
	if body.intersects(Rect2(at, size)):
		at.y = body.position.y - size.y - 1.0
	return at


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _target != null:
		_refresh_text()


func _on_focus_changed(interactable: Interactable) -> void:
	_target = interactable
	if _target == null:
		hide()
		return
	_refresh_text()
	show()


static func is_ending() -> bool:
	var level: Level = SceneRouter.get_current_level()
	if level == null:
		return false
	return level.in_ending() or (level.get_player() != null and level.get_player().get_relight().is_active())


func _refresh_text() -> void:
	text = tr(&"UI_PROMPT_FORMAT") % [_get_interact_key_label(), tr(_target.prompt_key)]
	reset_size()


static func _get_interact_key_label() -> String:
	return InputGlyphs.label(&"interact")
