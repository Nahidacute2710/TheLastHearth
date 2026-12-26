class_name HudPlate
extends RefCounted
## D5: the dark plate behind the corners of the HUD (hearts and bag on the left, day and gold on the
## right): the tavern has shelves and lamps exactly there. One style for both.

static var _style: StyleBoxFlat = null


static func style() -> StyleBoxFlat:
	if _style == null:
		_style = StyleBoxFlat.new()
		_style.bg_color = Color(0.06, 0.05, 0.08, 0.62)
		_style.set_corner_radius_all(3)
		_style.anti_aliasing = false
	return _style
