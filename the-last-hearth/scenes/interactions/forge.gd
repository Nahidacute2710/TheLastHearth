extends Node2D
## Forge in the tavern (S0). Interacting opens the ForgePanel with `weapons`: each weapon has 3
## upgrade levels, paid with gold + Ember Coal from the stash (GameState.upgrade_weapon).
## C4.1: stands in the tavern from Hearth level 2 (Unlocks.FORGE_HEARTH_LEVEL); lists owned weapons
## and the ones whose blueprint was found (forged here, GameState.craft_weapon); a sparkle shows
## while a new blueprint waits.

const MARKER_OFFSET: Vector2 = Vector2(0, -36)

@export var weapons: Array[WeaponData] = []

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	if weapons.is_empty():
		push_warning("Forge has no weapons assigned.")
	var marker: NewMarker = NewMarker.new()
	marker.name = "NewMarker"
	marker.flag = Unlocks.NEW_BLUEPRINT
	marker.position = MARKER_OFFSET
	add_child(marker)
	EventBus.hearth_level_changed.connect(_refresh.unbind(1))
	_refresh()


func is_available() -> bool:
	return visible


func _refresh() -> void:
	var open: bool = Unlocks.is_forge_open()
	visible = open
	_interactable.enabled = open
	if not open:
		EventBus.interactable_unavailable.emit(_interactable)


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _on_interacted(_actor: Node2D) -> void:
	if not visible:
		return
	Unlocks.seen(Unlocks.NEW_BLUEPRINT)
	EventBus.forge_panel_requested.emit(Unlocks.forge_weapons(weapons))
