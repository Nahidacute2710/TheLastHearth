class_name Achievements
extends RefCounted
## Which achievements are earned (D6). Kept beside the settings, not in the save: a New Game keeps
## them. What an old save has already done counts the moment it is opened. AchievementWatcher decides
## when to look; the shop hears of it through `platform`.

const TABLE: AchievementTable = preload("res://data/achievements/achievements.tres")
const FILE_NAME: String = "achievements.json"
const VERSION: int = 1

static var platform: AchievementPlatform = AchievementPlatform.new()

## id → unix time.
static var _earned: Dictionary[StringName, int] = {}
static var _read_from: String = ""


static func path() -> String:
	return SaveManager.settings_dir.path_join(FILE_NAME)


## The ones this build knows of: the demo leaves out what comes after it.
static func listed(demo: bool = GameState.is_demo_build()) -> Array[AchievementData]:
	return TABLE.entries.filter(func(entry: AchievementData) -> bool: return entry.in_demo or not demo)


static func is_earned(id: StringName) -> bool:
	_read()
	return _earned.has(id)


static func earned_count(entries: Array[AchievementData]) -> int:
	return entries.filter(func(entry: AchievementData) -> bool: return is_earned(entry.id)).size()


## True when `id` is new.
static func earn(id: StringName) -> bool:
	if is_earned(id):
		return false
	_earned[id] = int(Time.get_unix_time_from_system())
	_write()
	platform.unlock(id)
	return true


## Everything earned before the shop was listening.
static func send_all() -> void:
	_read()
	for id: StringName in _earned:
		platform.unlock(id)


## Does the running game fulfil `condition` now? "event:" ones never do: they are earned as they happen.
static func is_met(condition: String) -> bool:
	var parts: PackedStringArray = condition.split(":")
	var amount: int = parts[1].to_int() if parts.size() > 1 else 0
	match parts[0]:
		"event":
			return false
		"flag":
			return GameState.world.has(StringName(parts[1]))
		"guests":
			return GameState.affinity.size() >= amount
		"names":
			return WorkerDb.saved_count() >= amount
		"relit":
			return GameState.world.get_value(GameState.RELIT_COUNT) >= amount
		"hearth":
			return GameState.hearth_level >= amount
		"bond":
			return GameState.affinity.keys().any(_has_bond.bind(amount))
		"forged":
			return GameState.weapon_levels.values().any(func(level: int) -> bool: return level >= amount)
		"weapon_branch":
			return not GameState.weapon_branches.is_empty()
		"skill_branch":
			return not GameState.skills.branches.is_empty()
		"papers":
			return GameState.world.ids().filter(func(id: StringName) -> bool: return String(id).begins_with("doc_")).size() >= amount
		"staff":
			return GameState.staff.hired.size() >= amount
		"foreman":
			return GameState.foreman_defeated
		"antler":
			return GameState.antler_defeated
		"bonfire":
			return GameState.bonfire_warmth
		"lodger":
			return GameState.inn.rooms.any(func(room: Dictionary) -> bool: return room["guest"] != &"")
	push_error("Achievements: unknown condition '%s'" % condition)
	return false


static func _has_bond(customer_id: StringName, amount: int) -> bool:
	var guest: CustomerData = CustomerDB.get_customer(customer_id)
	return guest != null and GameState.get_bond_level(guest) >= amount


static func _read() -> void:
	if _read_from == path():
		return
	_read_from = path()
	_earned.clear()
	if not FileAccess.file_exists(path()):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if not data is Dictionary or not (data as Dictionary).get("earned") is Dictionary:
		push_warning("Achievements: %s could not be read" % path())
		return
	var earned: Dictionary = (data as Dictionary)["earned"]
	for id: Variant in earned:
		if earned[id] is float:
			_earned[StringName(str(id))] = int(earned[id])


## Forgets what was read (tests; the folder changed).
static func forget() -> void:
	_read_from = ""
	_earned.clear()


static func _write() -> void:
	DirAccess.make_dir_recursive_absolute(SaveManager.settings_dir)
	var temp: String = path() + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Achievements: cannot write %s" % temp)
		return
	file.store_string(JSON.stringify({"version": VERSION, "earned": _earned}, "\t"))
	file.close()
	if DirAccess.rename_absolute(temp, path()) != OK:
		push_error("Achievements: cannot replace %s" % path())
