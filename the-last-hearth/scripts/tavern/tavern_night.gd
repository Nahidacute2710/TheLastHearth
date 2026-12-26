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
	if TavernFolk.part_now(Engine.get_main_loop() as SceneTree) != TavernFolk.Part.EVENING:
		return false
	GameState.guests_gone_day = GameState.day
	return true
