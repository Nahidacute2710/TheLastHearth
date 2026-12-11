extends Node2D
## Map board by the tavern's front door (R0): choose where the next expedition goes (MapPanel).
## The cellar hatch still leads straight to the mine.

@export var areas: Array[AreaData] = []

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	if areas.is_empty():
		push_warning("MapBoard has no areas assigned.")


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _on_interacted(_actor: Node2D) -> void:
	if not areas.is_empty():
		EventBus.map_board_requested.emit(areas)
