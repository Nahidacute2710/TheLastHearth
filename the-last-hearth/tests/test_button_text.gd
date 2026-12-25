extends "res://tests/test_case.gd"
## D2 (playtest): the letters of a button must not sit on its lower edge, Vietnamese marks included.

const VARIATIONS: Array[StringName] = [&"Button", &"CompactButton"]
const MIN_GAP: float = 2.0


func test_letters_keep_clear_of_the_lower_edge() -> void:
	await start_main()
	for variation: StringName in VARIATIONS:
		var button: Button = Button.new()
		button.text = "Đỡ gỗ (ợ)"
		if variation != &"Button":
			button.theme_type_variation = variation
		main.find_child("WeaponPanel", true, false).add_child(button)
		button.reset_size()
		await tree.process_frame
		var font: Font = button.get_theme_font(&"font")
		var size: int = button.get_theme_font_size(&"font_size")
		for style_name: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			var style: StyleBox = button.get_theme_stylebox(style_name)
			var under: float = style.get_margin(SIDE_BOTTOM)
			var over: float = style.get_margin(SIDE_TOP) + font.get_ascent(size) - size
			check(under >= MIN_GAP, "%s/%s: %s px under the letters' box" % [variation, style_name, under])
			check(absf(under - over) <= 5.0, "%s/%s: about as much above (%s) as under (%s)" % [variation, style_name, over, under])
		button.queue_free()
