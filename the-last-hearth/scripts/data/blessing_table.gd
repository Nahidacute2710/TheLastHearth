class_name BlessingTable
extends Resource
## Every Whisper of the Flame (C4.2), in table order (BLESSINGS.md §2).

@export var blessings: Array[BlessingData] = []


func get_blessing(id: StringName) -> BlessingData:
	for blessing: BlessingData in blessings:
		if blessing.id == id:
			return blessing
	return null
