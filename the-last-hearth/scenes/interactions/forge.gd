extends Node2D
## Forge in the tavern (S0). Interacting opens the ForgePanel with `weapons`: each weapon has 3
## upgrade levels, paid with gold + Ember Coal from the stash (GameState.upgrade_weapon).

@export var weapons: Array[WeaponData] = []

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	if weapons.is_empty():
		push_warning("Forge has no weapons assigned.")


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _on_interacted(_actor: Node2D) -> void:
	EventBus.forge_panel_requested.emit(GameState.offered_weapons(weapons))
