class_name SafeFile
extends RefCounted
## D7: files the player must never lose (save, achievements, settings). A new text is written beside the
## file, read back, and only then takes its place; the last two good ones stay as .old1 and .old2.
## Whatever moment the power goes at, one of them is whole:
##   file.tmp   the newest, complete before anything else is touched
##   file       what the game reads
##   file.old1  the one before it
##   file.old2  one that has been on the disk for at least SETTLED seconds: a drive may still hold the
##              last few writes in its memory when the lights go out, and those can all be empty then

const TEMP: String = ".tmp"
const LAST: String = ".old1"
const EARLIER: String = ".old2"
const SETTLED: int = 60


## OK, or why not; the file that was there is then still there.
static func write(path: String, text: String) -> Error:
	var made: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if made != OK:
		return made
	var error: Error = _put(path + TEMP, text)
	if error != OK:
		_remove(path + TEMP)
		return error
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + LAST) and _age(path + LAST) >= SETTLED:
			_move(path + LAST, path + EARLIER)
		error = _move(path, path + LAST)
		if error != OK:
			_remove(path + TEMP)
			return error
	error = _move(path + TEMP, path)
	if error != OK and FileAccess.file_exists(path + LAST):
		_move(path + LAST, path)
	return error


## The file and its copies, newest first, only those that exist.
static func copies(path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for ending: String in ["", TEMP, LAST, EARLIER]:
		if FileAccess.file_exists(path + ending):
			out.append(path + ending)
	return out


static func remove_all(path: String) -> void:
	for copy: String in copies(path):
		_remove(copy)


## A drive that is full often says nothing until the end, or nothing at all: what counts is what can
## be read back.
static func _put(path: String, text: String) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_string(text)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if not stored or (error != OK and error != ERR_FILE_EOF):
		return error if error != OK and error != ERR_FILE_EOF else ERR_FILE_CANT_WRITE
	return OK if FileAccess.get_file_as_string(path) == text else ERR_FILE_CANT_WRITE


static func _move(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _age(path: String) -> int:
	return int(Time.get_unix_time_from_system()) - FileAccess.get_modified_time(path)
