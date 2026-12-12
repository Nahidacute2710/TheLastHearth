class_name StoryBook
extends Resource
## Every Memory Book page (C4.3), in reading order within each section.

@export var entries: Array[StoryEntryData] = []


func get_entry(id: StringName) -> StoryEntryData:
	for entry: StoryEntryData in entries:
		if entry.id == id:
			return entry
	return null


## Pages whose world flag is set, in table order.
func found() -> Array[StoryEntryData]:
	var pages: Array[StoryEntryData] = []
	for entry: StoryEntryData in entries:
		if GameState.world.has(entry.id):
			pages.append(entry)
	return pages
