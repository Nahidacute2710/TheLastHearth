class_name AchievementPlatform
extends RefCounted
## The shop's side of achievements (D6). This one does nothing: the game keeps its own list. For Steam,
## extend it (unlock → setAchievement + storeStats) and assign it to Achievements.platform at boot,
## then call Achievements.send_all(). Ids are the API names to enter on the Steamworks page.


func unlock(_id: StringName) -> void:
	pass
