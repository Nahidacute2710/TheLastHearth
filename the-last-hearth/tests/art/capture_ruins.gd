extends "res://tests/art/capture_art.gd"
## C6: review shots of the Vael Ruins. Same call as capture_art.gd, with only=<name>[,<name>...] to
## take some of the shots (see RuinsCapturer.SHOTS). Writes <out>/<name>.png at 1280x720.


func _capturer_script() -> String:
	return "res://tests/art/ruins_capturer.gd"
