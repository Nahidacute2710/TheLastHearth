class_name OldFolder
extends RefCounted
## D6.1: the game was called The Last Hearth, and Godot names the player's folder after the game. The
## first start under the new name copies settings, achievements and saves over from the old folder.
## The old folder is only ever read; a file that is already in the new one is never replaced.

const OLD_NAME: String = "The Last Hearth"
## Written last: with it in place nothing is copied again (an interrupted copy starts over).
const MARK: String = "carried_over.txt"
const FILES: PackedStringArray = ["settings.cfg", "achievements.json"]
const SAVES: String = "saves"
const HALF: String = ".half"


## Beside the folder the game uses now (%APPDATA%/Godot/app_userdata/ on Windows).
static func default_path() -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(OLD_NAME)


## Returns how many files came over.
static func carry_over(from: String = default_path(), to: String = OS.get_user_data_dir()) -> int:
	if from == to or FileAccess.file_exists(to.path_join(MARK)) or not DirAccess.dir_exists_absolute(from):
		return 0
	var names: PackedStringArray = FILES.duplicate()
	for file_name: String in DirAccess.get_files_at(from.path_join(SAVES)):
		if _is_ours(from.path_join(SAVES).path_join(file_name)):
			names.append(SAVES.path_join(file_name))
	var copied: int = 0
	for file_name: String in names:
		var source: String = from.path_join(file_name)
		var target: String = to.path_join(file_name)
		if not FileAccess.file_exists(source) or FileAccess.file_exists(target):
			continue
		if not _copy(source, target):
			return copied
		copied += 1
	var mark: FileAccess = FileAccess.open(to.path_join(MARK), FileAccess.WRITE)
	if mark != null:
		mark.store_line("%d files copied from: %s" % [copied, from])
	return copied


## Whole or not at all: under another name first, then into place.
static func _copy(source: String, target: String) -> bool:
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var error: Error = DirAccess.copy_absolute(source, target + HALF)
	if error == OK:
		error = DirAccess.rename_absolute(target + HALF, target)
	if error != OK:
		push_error("OldFolder: cannot copy %s (%s)." % [source, error_string(error)])
	return error == OK


## Another game has the old name now, and may keep its files in a folder called the same: a readable
## save without our fields stays where it is. One that cannot be read comes over (the menu says so).
static func _is_ours(path: String) -> bool:
	if path.ends_with(".tmp"):
		return false
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return true
	return (json.data as Dictionary).has("save_version")
