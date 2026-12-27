extends SceneTree
## D6: the last picture of the trailer: the menu scene with the logo and no buttons (tools/film/).
##   godot --path . --fixed-fps 60 -s res://tests/bot/menu_film.gd -- size=1920x1080 shoot=8-15 every=1 frames=<folder>

func _initialize() -> void:
	var args: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_start.call_deferred(args)


func _start(args: Dictionary) -> void:
	var menu: Control = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	for child: Node in menu.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = child.name in [&"Backdrop", &"Logo"]
	(load("res://tests/bot/bot_film.gd") as GDScript).call(&"prepare", self, args)
