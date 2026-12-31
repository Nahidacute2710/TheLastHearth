class_name Customer
extends Node2D
## A customer who visits once per day and waits (forever) for one dish from the tavern stash.
## Whether today's visit is done is stored in GameState, so it survives level reloads.
## Customer types come with the Hearth Flame (`CustomerData.min_hearth_level`, L5).
## S1: interacting opens the customer's dialogue; its "serve" choice hands over the dish (greyed out
## while the stash has none).
## B0: E serves the wanted dish at once when there is nothing new to say (quick serve).
## S2: another dish can be served instead (less gold, fewer affinity points). Affinity milestones give
## a reward at once and play their own dialogue right after the thank-you line (or on the next talk).

const ADVISOR_ID: StringName = &"weary_traveler"

@export var data: CustomerData
## Seat number. Seat 1 is always open; higher seats open with the Hearth Flame (level 3: seat 2).
@export var seat: int = 1
## D7: where the dish is put down, seen from the seat, and how high above the floor that is.
@export var dish_spot: Vector2 = Vector2(18, 1)
@export var dish_lift: float = 11.0

## Set when a dish was served from the dialogue: the bond dialogue follows when it closes.
var _bond_after_dialogue: bool = false
## D7: how they come in and sit (picture only).
var _visit: GuestVisit = null

@onready var _sprite: Sprite2D = $Sprite
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(&"tavern_customers")
	_sprite.texture = data.sprite
	if data.frames != null:
		_sprite.set_meta(ArtSwapper.META_FRAMES, data.frames)
		ArtSwapper.apply(_sprite)
	_visit = GuestVisit.follow(self, _sprite, _interactable)
	_interactable.prompt_key = data.prompt_key
	_interactable.interacted.connect(_on_interacted)
	EventBus.day_changed.connect(_on_day_changed)
	EventBus.hearth_level_changed.connect(_on_hearth_level_changed)
	EventBus.area_unlocked.connect(_on_area_unlocked)
	_refresh()


func is_present() -> bool:
	return visible


## Key for "served today" in GameState: seat 1 keeps the plain customer id (old saves), other seats add the seat.
func get_visit_id() -> StringName:
	return data.id if seat <= 1 else StringName("%s_%d" % [data.id, seat])


## B0: quick serve. With nothing new to say (no unseen bond, no quest step) and the wanted dish in
## the stash, E hands it over at once (toast). Otherwise the dialogue opens (other dish, quest...).
func _on_interacted(_actor: Node2D) -> void:
	if is_advisor():
		RoadAdvice.open_talk(data.name_key)
		return
	if open_bond_dialogue():
		return
	if not has_new_dialogue() and GameState.stash.count_of(data.wanted_item) > 0 and _serve(data.wanted_item, data.payment, data.favorite_points, true):
		open_bond_dialogue()
		return
	var quest: QuestData = get_current_quest()
	if quest != null and GameState.get_quest_state(quest.id) == QuestData.State.NONE:
		GameState.set_flag(_quest_offered_flag(quest))
		GameState.set_flag(StringName("quest_%s_available" % quest.id))
	EventBus.dialogue_requested.emit(data.dialogue, get_dialogue_args(), _on_dialogue_action)


## D4: while nobody relit is home yet, the oldest guest has the word about the room she keeps falling in.
func is_advisor() -> bool:
	return get_visit_id() == ADVISOR_ID and RoadAdvice.is_waiting() and TavernFolk.at_home().is_empty()


## B0: something new to talk about: a bond milestone not seen yet, a quest offer not heard yet, or
## the quest item to give back.
func has_new_dialogue() -> bool:
	if is_advisor():
		return true
	if GameState.get_unseen_bond(data) >= 0:
		return true
	var quest: QuestData = get_current_quest()
	if quest == null:
		return false
	var state: int = GameState.get_quest_state(quest.id)
	if state == QuestData.State.NONE:
		return not GameState.has_flag(_quest_offered_flag(quest))
	return state == QuestData.State.ACTIVE and GameState.has_quest_item(quest)


## R5: the quest this customer is on now: the first of `data.quest` and its `next_quest` chain that
## is not done, or null when all are done or the next one's area is still locked.
func get_current_quest() -> QuestData:
	var quest: QuestData = data.quest
	while quest != null and GameState.get_quest_state(quest.id) == QuestData.State.DONE:
		quest = quest.next_quest
	if quest == null or not GameState.is_area_id_unlocked(quest.requires_area):
		return null
	return quest


func _quest_offered_flag(quest: QuestData) -> StringName:
	return StringName("quest_%s_offered" % quest.id)


## Format args of the customer dialogue (name, bond, dish, other dish) and the greyed-out actions.
func get_dialogue_args() -> Dictionary:
	var have: int = GameState.stash.count_of(data.wanted_item)
	var other: ItemData = get_other_dish()
	var args: Dictionary = {
		"name": tr(data.name_key),
		"bond": str(GameState.get_bond_level(data)),
		"bonds": str(data.milestones.size()),
		"dish": tr(data.wanted_item.name_key),
		"have": str(have),
		"other": tr(other.name_key) if other != null else tr(&"DIALOGUE_NO_OTHER_DISH"),
		"other_have": str(GameState.stash.count_of(other)) if other != null else "0",
	}
	var disabled: Array[StringName] = []
	if have <= 0:
		disabled.append(&"serve")
	if other == null:
		disabled.append(&"serve_other")
	var quest: QuestData = get_current_quest()
	if quest == null or not GameState.has_quest_item(quest):
		disabled.append(&"quest_turn_in")
	args["disabled_actions"] = disabled
	return args


## Another dish in the stash this customer would take (the one the stash holds most of), or null.
func get_other_dish() -> ItemData:
	var best: ItemData = null
	var totals: Dictionary[ItemData, int] = GameState.stash.get_totals()
	for item: ItemData in totals:
		if item != data.wanted_item and item.is_food() and item.for_guests and (best == null or totals[item] > totals[best]):
			best = item
	return best


## Plays the dialogue of a milestone reached but not seen yet. Returns false when there is none.
func open_bond_dialogue() -> bool:
	var index: int = GameState.get_unseen_bond(data)
	if index < 0 or data.milestones[index].dialogue == null:
		return false
	GameState.set_flag(GameState.bond_flag(data.id, index, true))
	EventBus.dialogue_requested.emit(data.milestones[index].dialogue, {"name": tr(data.name_key)}, Callable())
	return true


func _on_dialogue_action(action: StringName) -> void:
	var served: bool = false
	if action == &"serve":
		served = serve()
	elif action == &"serve_other":
		served = serve_other()
	elif action == &"quest_accept" and get_current_quest() != null:
		GameState.start_quest(get_current_quest())
	elif action == &"quest_turn_in" and get_current_quest() != null:
		var quest: QuestData = get_current_quest()
		if GameState.complete_quest(quest):
			GameState.add_affinity(data, quest.reward_affinity)
			served = true
	if served and GameState.get_unseen_bond(data) >= 0 and not _bond_after_dialogue:
		_bond_after_dialogue = true
		EventBus.dialogue_finished.connect(_on_dialogue_finished, CONNECT_ONE_SHOT)


func _on_dialogue_finished(_id: StringName, _skipped: bool) -> void:
	_bond_after_dialogue = false
	open_bond_dialogue.call_deferred()


## Hands over the wanted dish from the stash. Returns false (and changes nothing) without one.
func serve() -> bool:
	return _serve(data.wanted_item, data.payment, data.favorite_points)


## Lô Nhân Viên: the server may bring the wanted dish (in the stash) unless there is something new
## to say to Maren (a bond line, a quest): that conversation stays hers.
func can_staff_serve() -> bool:
	return is_present() and not _visit.is_walking() and GameState.stash.count_of(data.wanted_item) > 0 and not has_new_dialogue()


## Lô Nhân Viên: the server brings the wanted dish; the customer pays and tips `staff.tip`.
func serve_by_staff(staff: StaffData) -> bool:
	if not can_staff_serve():
		return false
	var price: int = data.payment + staff.tip
	if not _serve(data.wanted_item, price, data.favorite_points, false, staff):
		return false
	EventBus.staff_served.emit(data.wanted_item, price)
	return true


## Hands over another dish (get_other_dish) for part of the price. Returns false without one.
func serve_other() -> bool:
	var other: ItemData = get_other_dish()
	if other == null:
		return false
	return _serve(other, ceili(data.payment * data.other_pay_percent / 100.0), data.other_points)


func _serve(dish: ItemData, price: int, points: int, quick: bool = false, staff: StaffData = null) -> bool:
	if not is_present() or not GameState.stash.remove(dish, 1):
		return false
	GameState.add_gold(price)
	EventBus.sfx_requested.emit(&"coin")
	GameState.mark_customer_served(get_visit_id(), dish == data.wanted_item)
	if staff != null:
		EventBus.toast_requested.emit(tr(&"TOAST_STAFF_SERVED") % [tr(staff.name_key), tr(dish.name_key), tr(data.name_key), price])
	elif quick:
		EventBus.toast_requested.emit(tr(&"TOAST_CUSTOMER_QUICK_SERVED") % [tr(dish.name_key), tr(data.name_key), price, points])
	else:
		EventBus.toast_requested.emit(tr(&"TOAST_CUSTOMER_PAID") % [tr(data.name_key), price])
	GameState.add_affinity(data, points)
	GameState.check_in_lodger(data)
	GuestFigure.take_over(self, data.id, data.name_key).have(dish, dish_spot, dish_lift)
	_refresh()
	_tip_full_table()
	return true


## D2: the room is empty again and nobody had to make do: the guests tip together.
func _tip_full_table() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"tavern_customers"):
		var customer: Customer = node as Customer
		if customer.is_present():
			return
	var tip: int = GameState.pay_full_table()
	if tip > 0:
		EventBus.toast_requested.emit(tr(&"TOAST_FULL_TABLE") % tip)


func _on_day_changed(_day: int) -> void:
	_refresh()
	# A hall that is just being left still hears the day change.
	if is_present() and is_inside_tree():
		_visit.come_in(get_tree().get_nodes_in_group(&"tavern_customers").find(self))


func _on_hearth_level_changed(_level: int) -> void:
	_refresh_and_greet()


func _on_area_unlocked(_area_id: StringName) -> void:
	_refresh_and_greet()


## A seat that opened during the day: whoever it is for walks in now.
func _refresh_and_greet() -> void:
	var before: bool = is_present()
	_refresh()
	if is_present() and not before and is_inside_tree():
		_visit.come_in(0)


func _refresh() -> void:
	var present: bool = seat <= GameState.get_customer_slots() and CustomerDB.comes_today(data) and not GameState.is_customer_served_today(get_visit_id())
	visible = present
	_interactable.enabled = present
