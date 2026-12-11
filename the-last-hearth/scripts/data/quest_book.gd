class_name QuestBook
extends RefCounted
## Quest id -> resource path (S3). Saves store ids only. Every file in data/quests/ must be listed.

const QUEST_PATHS: Dictionary[StringName, String] = {
	&"lost_mail_bag": "res://data/quests/lost_mail_bag.tres",
	&"ash_road": "res://data/quests/ash_road.tres",
}


static func get_quest(id: StringName) -> QuestData:
	if not QUEST_PATHS.has(id):
		return null
	return load(QUEST_PATHS[id]) as QuestData


static func all() -> Array[QuestData]:
	var quests: Array[QuestData] = []
	for id: StringName in QUEST_PATHS:
		quests.append(get_quest(id))
	return quests
