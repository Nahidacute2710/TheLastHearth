class_name StaffWork
extends RefCounted
## The staff's morning (Lô Nhân Viên): wages, then the porter's delivery, then the cook's dishes
## (so the cook can use what the porter brought). Called by GameState.advance_day(); `gs` is the
## GameState autoload. Kept out of game_state.gd (TECH-010: that file is already long).

const BOARD_TOAST: StringName = &"TOAST_STAFF_BOARD"


static func start_day(gs: Node) -> void:
	var roster: StaffRoster = gs.staff
	roster.last_cooked.clear()
	roster.last_delivery.clear()
	roster.last_stash_delta.clear()
	if roster.hired.is_empty():
		return
	var before: Dictionary[StringName, int] = StaffRoster.count_items(gs.stash)
	var table: StaffTable = gs.STAFF_TABLE
	var wages: Dictionary = roster.pay_wages(table, gs.gold)
	if int(wages["paid"]) > 0:
		gs.add_gold(-int(wages["paid"]))
		EventBus.toast_requested.emit(gs.tr(&"TOAST_STAFF_WAGES") % int(wages["paid"]))
	for id: StringName in wages["off"]:
		EventBus.toast_requested.emit(gs.tr(&"TOAST_STAFF_OFF") % gs.tr(table.get_staff(id).name_key))
	var porter: StaffData = table.get_role(StaffData.Role.PORTER)
	if porter != null and roster.is_working(porter.id):
		roster.last_delivery = StaffRoster.deliver(porter, gs.stash, gs.is_area_id_unlocked(gs.FOREST_AREA))
		if not roster.last_delivery.is_empty():
			EventBus.toast_requested.emit(gs.tr(&"TOAST_STAFF_DELIVERED") % [gs.tr(porter.name_key), describe(gs, roster.last_delivery)])
	var cook: StaffData = table.get_role(StaffData.Role.COOK)
	if cook != null and roster.is_working(cook.id):
		roster.last_cooked = StaffRoster.cook_morning(cook, gs.stash, wanted_dishes(gs), forge_needs(gs))
		if not roster.last_cooked.is_empty():
			EventBus.toast_requested.emit(gs.tr(&"TOAST_STAFF_COOKED") % [gs.tr(cook.name_key), describe(gs, roster.last_cooked)])
	var after: Dictionary[StringName, int] = StaffRoster.count_items(gs.stash)
	for id: StringName in before.keys() + after.keys():
		var delta: int = after.get(id, 0) - before.get(id, 0)
		if delta != 0:
			roster.last_stash_delta[id] = delta
	roster.mornings += 1
	EventBus.staff_changed.emit()


## Dishes the tavern will be asked for today and the stash cannot cover yet, most urgent first:
## lodgers' breakfasts, then the customers who come today (seat 2 doubles the Weary Traveler).
static func wanted_dishes(gs: Node) -> Array[ItemData]:
	var demand: Array[ItemData] = []
	var inn: InnBook = gs.inn
	for i: int in inn.room_count():
		if inn.get_state(i) == InnBook.RoomState.BREAKFAST:
			var lodger: CustomerData = CustomerDB.get_customer(inn.get_guest(i))
			if lodger != null and lodger.breakfast_item != null:
				demand.append(lodger.breakfast_item)
	for id: StringName in CustomerDB.CUSTOMER_PATHS:
		var customer: CustomerData = CustomerDB.get_customer(id)
		if customer == null or customer.wanted_item == null or not CustomerDB.comes_today(customer):
			continue
		demand.append(customer.wanted_item)
		if id == &"weary_traveler" and gs.get_customer_slots() >= 2:
			demand.append(customer.wanted_item)
	var wanted: Array[ItemData] = []
	var counted: Dictionary[ItemData, int] = {}
	for dish: ItemData in demand:
		counted[dish] = counted.get(dish, 0) + 1
		if counted[dish] > gs.stash.count_of(dish):
			wanted.append(dish)
	return wanted


## D4: what the next forge step of the two weapons in hand asks for. The cook leaves it alone: with the
## wings gone into skewers every morning the weapons stayed at their first level.
static func forge_needs(gs: Node) -> Dictionary[ItemData, int]:
	var needs: Dictionary[ItemData, int] = {}
	for weapon: WeaponData in [gs.equipped_weapon, gs.second_weapon]:
		var next: WeaponUpgrade = gs.get_next_upgrade(weapon)
		if next != null and next.material != null:
			needs[next.material] = needs.get(next.material, 0) + next.material_count
	return needs


## "2 Mushroom Stew, 1 Glow Moss Tea".
static func describe(gs: Node, items: Dictionary[ItemData, int]) -> String:
	var parts: PackedStringArray = []
	for item: ItemData in items:
		parts.append("%d %s" % [items[item], gs.tr(item.name_key)])
	return ", ".join(parts)


## The Iron Key was just found: the board appears in the tavern, with its sparkle.
static func announce_board(gs: Node) -> void:
	if not gs.is_staff_unlocked() or gs.world.has(gs.STAFF_BOARD_SEEN_FLAG) or gs.world.has(Unlocks.NEW_STAFF):
		return
	gs.world.set_flag(Unlocks.NEW_STAFF)
	EventBus.toast_requested.emit(gs.tr(BOARD_TOAST))


## Saves from before Lô Nhân Viên that already hold the Iron Key: the board sparkles once.
static func after_load(gs: Node) -> void:
	if gs.is_staff_unlocked() and not gs.world.has(gs.STAFF_BOARD_SEEN_FLAG):
		gs.world.set_flag(Unlocks.NEW_STAFF)
