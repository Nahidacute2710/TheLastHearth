extends "res://tests/art/capture_art.gd"
## Lô D1: rooms of the Mine and every panel. Same call as capture_art.gd, with only=<shot>[,...]:
## "room.<id>" (1-04), "panel.<Name>.<en|vi>" and the named shots of d1_capturer.gd.


func _capturer_script() -> String:
	return "res://tests/art/d1_capturer.gd"
