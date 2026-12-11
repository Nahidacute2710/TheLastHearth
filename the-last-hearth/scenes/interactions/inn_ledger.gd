extends Node2D
## Guest-room desk in the tavern (R5). Hidden until the Hearth Flame opens the inn (level 6); then
## interacting opens the InnPanel: who stays in each room and their breakfast to serve.

@onready var _interactable: Interactable = $Interactable
@onready var _body_shape: CollisionShape2D = $Body/BodyShape


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	EventBus.hearth_level_changed.connect(_on_hearth_level_changed)
	_refresh()


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func is_open() -> bool:
	return visible


func _on_hearth_level_changed(_level: int) -> void:
	_refresh()


func _on_interacted(_actor: Node2D) -> void:
	if is_open():
		EventBus.inn_panel_requested.emit()


func _refresh() -> void:
	var open: bool = GameState.inn.room_count() > 0
	visible = open
	_interactable.enabled = open
	_body_shape.set_deferred(&"disabled", not open)
	if not open:
		EventBus.interactable_unavailable.emit(_interactable)
