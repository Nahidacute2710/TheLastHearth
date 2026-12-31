extends SceneTree
## Writes the reading of TimingLock to a file (see there).


func _initialize() -> void:
	_write.call_deferred()


func _write() -> void:
	var out: String = "user://timing.json"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify((load("res://tests/timing_lock.gd") as GDScript).call(&"collect", holder), "\t", true))
	file.close()
	holder.free()
	quit(0)
