class_name DemoSave
extends RefCounted
## D6.1: does a save hold more than the demo knows? The demo lacks everything after the second floor
## of the mine, so opening such a save there would lose it. SaveManager then leaves it alone.

## Rooms the demo does not have: "3-02", "R1-10", "V5-13", "H2-08" as they stand in world flags.
const LATER_ROOM: String = "(?i)(^|[_:])(3|r[0-9]|v[0-9]|h[0-9])[-_]([0-9][0-9]|[a-z])($|_)"

## The save, or when it is damaged the copies it would be mended from.
static func any_goes_past(path: String) -> bool:
	for copy: String in SafeFile.copies(path):
		if goes_past(copy):
			return true
		if JSON.new().parse(FileAccess.get_file_as_string(copy)) == OK:
			return false
	return false


static func goes_past(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return false
	var state: Variant = (json.data as Dictionary).get("game_state")
	return state is Dictionary and is_later(state as Dictionary)


static func is_later(state: Dictionary) -> bool:
	if bool(state.get("foreman_defeated", false)) or int(state.get("hearth_level", 1)) > GameState.DEMO_LAST_HEARTH:
		return true
	if not (state.get("unlocked_areas", []) as Array).is_empty() or not ((state.get("staff", {}) as Dictionary).get("hired", []) as Array).is_empty():
		return true
	var items: Array = ((state.get("stash", []) as Array) + (state.get("bag", []) as Array)).map(func(entry: Variant) -> Variant: return (entry as Dictionary).get("id", "") if entry is Dictionary else "")
	items.append_array(state.get("owned_weapons", []) as Array)
	if items.any(func(id: Variant) -> bool: return id != "" and not ItemDB.has_item(StringName(str(id)))):
		return true
	var later: RegEx = RegEx.create_from_string(LATER_ROOM)
	return (state.get("world_flags", {}) as Dictionary).keys().any(func(flag: Variant) -> bool: return later.search(str(flag)) != null)
