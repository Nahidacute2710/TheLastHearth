class_name AreaData
extends Resource
## An expedition area on the tavern's map board (R0, Lô Rừng Tro). Every area is a level with its
## own seed, the same death rule (bag lost, quest items kept) and carry rule (bag goes to the stash
## on return) as the mine. An area is open when it is unlocked in GameState AND its level exists
## (SceneRouter.has_level); otherwise the board shows it as "not open yet".

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var description_key: StringName = &""
## SceneRouter level id the board sends the player to (spawn &"entrance").
@export var level_id: StringName = &""
## Open from the start (the mine). Other areas are unlocked by story events (GameState.unlock_area).
@export var unlocked_from_start: bool = false
## Shown under a locked area: how to open it. Empty = "not open yet".
@export var locked_hint_key: StringName = &""
## Ember Coal taken from the stash into the bag when setting out (lanterns, R1) 🧪.
@export var pack_ember_coal: int = 0
