class_name TavernNight
extends Object
## D5: when it is evening in the tavern. The game has no clock: the day's guests are the day. Once all of
## them are served (or none are left to come), the lamps are lit and it stays evening until the next
## day begins. Nothing is saved: it follows from who was served today, so it is the same after loading.


static func is_night() -> bool:
	if SceneRouter.current_level_id != SceneRouter.TAVERN or SceneRouter.get_current_level() == null:
		return false
	return GameState.guests_gone_day >= GameState.day or _all_served()


static func _all_served() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var served: int = GameState.customer_served_day.values().count(GameState.day)
	if served == 0:
		return false
	for guest: Node in tree.get_nodes_in_group(&"tavern_customers"):
		if guest.call(&"is_present"):
			return false
	GameState.guests_gone_day = GameState.day
	return true
