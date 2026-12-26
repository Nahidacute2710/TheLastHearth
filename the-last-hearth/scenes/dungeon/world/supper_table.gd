class_name SupperTable
extends WorldProp
## The table laid for two before the last room (D4, H2-07). Sitting down gives all health and Warmth
## back and fills her lunch box from the pot, once each time she comes to it. From the first time on it is where Maren wakes when the Breath
## beats her, and where the cellar door leads if she likes (TABLE_FLAG).

signal rested

## What is always in the pot down here 🧪.
const SUPPER: ItemData = preload("res://data/items/mushroom_stew.tres")
const TABLE_FLAG: StringName = &"cellar_table"

var used: bool = false


func _init() -> void:
	body_size = Vector2.ZERO
	prompt_key = &"PROMPT_SIT"


func _ready() -> void:
	super._ready()
	add_to_group(&"supper_tables")


func _use(actor: Node2D) -> void:
	var maren: Player = actor as Player
	if maren == null:
		return
	var first: bool = not GameState.world.has(TABLE_FLAG)
	if first:
		GameState.world.set_flag(TABLE_FLAG)
		EventBus.autosave_requested.emit()
	if first or used:
		WallReading.show_text(&"CELLAR_READ_TABLE")
	if used:
		return
	used = true
	maren.get_health().heal(maren.get_max_health())
	GameState.add_warmth(GameState.skills.warmth_max)
	while GameState.lunchbox.size() < GameState.LUNCH_SLOTS:
		GameState.lunchbox.append(SUPPER)
	EventBus.lunchbox_changed.emit()
	EventBus.sfx_requested.emit(&"warm_spread")
	EventBus.toast_requested.emit(tr(&"TOAST_TABLE_REST"))
	rested.emit()


func _draw() -> void:
	pass
