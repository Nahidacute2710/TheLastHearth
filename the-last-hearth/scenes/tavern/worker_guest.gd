extends "res://scenes/tavern/customer.gd"
## D1: the seat at the bar for the people relit in the Mine. One of them comes each day (WorkerDb.
## guest_of): the first visit is a thank-you and a gift, later ones are an ordinary meal.

var worker: WorkerData = null


## Today's worker, or null while nobody is home yet.
func get_worker() -> WorkerData:
	return worker


func _refresh() -> void:
	worker = WorkerDb.guest_of(GameState.day)
	if worker != null and data != worker.guest:
		data = worker.guest
		_sprite.texture = data.sprite
		_sprite.set_meta(ArtSwapper.META_FRAMES, worker.guest_frames)
		_interactable.prompt_key = data.prompt_key
		if _sprite.is_inside_tree():
			ArtSwapper.apply(_sprite)
	var present: bool = worker != null and not GameState.is_customer_served_today(get_visit_id())
	visible = present
	_interactable.enabled = present


func _on_interacted(actor: Node2D) -> void:
	if worker != null and not GameState.world.has(worker.thanked_flag()):
		EventBus.dialogue_requested.emit(worker.thanks, {"name": tr(worker.name_key)}, Callable())
		_give_gift()
		return
	super._on_interacted(actor)


func has_new_dialogue() -> bool:
	return worker != null and not GameState.world.has(worker.thanked_flag())


func _give_gift() -> void:
	GameState.world.set_flag(worker.thanked_flag())
	var what: String = tr(worker.gift_key) if worker.gift_key != &"" else ""
	if worker.gift_item != null and worker.gift_count > 0:
		GameState.stash.add(worker.gift_item, worker.gift_count)
		what = "%s ×%d" % [tr(worker.gift_item.name_key), worker.gift_count]
	if worker.gift_gold > 0:
		GameState.add_gold(worker.gift_gold)
		what = tr(&"GIFT_GOLD") % worker.gift_gold
	EventBus.toast_requested.emit(tr(&"TOAST_WORKER_GIFT") % [tr(worker.name_key), what])
	EventBus.sfx_requested.emit(&"coin")
	EventBus.autosave_requested.emit()
