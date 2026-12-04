extends Node2D
## A customer who visits once per day and waits (forever) for one dish from the tavern stash.
## Whether today's visit is done is stored in GameState, so it survives level reloads.
## Customer types come with the Hearth Flame (`CustomerData.min_hearth_level`, L5).
## S1: interacting opens the customer's dialogue; its "serve" choice hands over the dish (greyed out
## while the stash has none).

@export var data: CustomerData
## Seat number. Seat 1 is always open; higher seats open with the Hearth Flame (level 3: seat 2).
@export var seat: int = 1

@onready var _sprite: Sprite2D = $Sprite
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_sprite.texture = data.sprite
	_interactable.prompt_key = data.prompt_key
	_interactable.interacted.connect(_on_interacted)
	EventBus.day_changed.connect(_on_day_changed)
	EventBus.hearth_level_changed.connect(_on_day_changed)
	_refresh()


func is_present() -> bool:
	return visible


## Key for "served today" in GameState: seat 1 keeps the plain customer id (old saves), other seats add the seat.
func get_visit_id() -> StringName:
	return data.id if seat <= 1 else StringName("%s_%d" % [data.id, seat])


func _on_interacted(_actor: Node2D) -> void:
	var have: int = GameState.stash.count_of(data.wanted_item)
	var args: Dictionary = {"dish": tr(data.wanted_item.name_key), "have": str(have), "price": str(data.payment)}
	if have <= 0:
		args["disabled_actions"] = [&"serve"]
	EventBus.dialogue_requested.emit(data.dialogue, args, _on_dialogue_action)


func _on_dialogue_action(action: StringName) -> void:
	if action == &"serve":
		serve()


## Hands over one dish from the stash. Returns false (and changes nothing) without one.
func serve() -> bool:
	if not is_present() or not GameState.stash.remove(data.wanted_item, 1):
		return false
	GameState.add_gold(data.payment)
	EventBus.sfx_requested.emit(&"coin")
	GameState.mark_customer_served(get_visit_id())
	EventBus.toast_requested.emit(tr(&"TOAST_CUSTOMER_PAID") % [tr(data.name_key), data.payment])
	_refresh()
	return true


func _on_day_changed(_day: int) -> void:
	_refresh()


func _refresh() -> void:
	var present: bool = seat <= GameState.get_customer_slots() and GameState.hearth_level >= data.min_hearth_level \
			and not GameState.is_customer_served_today(get_visit_id())
	visible = present
	_interactable.enabled = present
