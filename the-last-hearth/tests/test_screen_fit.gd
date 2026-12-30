extends "res://tests/test_case.gd"
## D6.1: a 16:10 screen is filled, every other size stays as it was.


func test_the_view_for_every_size() -> void:
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1200), Vector2i(2560, 1600), Vector2i(640, 400)]:
		var view: Vector2i = ScreenFit.view_for(size)
		check_eq(view * int(size.x / 640.0), size, "%s is filled" % size)
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(1366, 768), Vector2i(3440, 1440), Vector2i(320, 180)]:
		check_eq(ScreenFit.view_for(size), ScreenFit.WIDE, "%s as before" % size)


func test_panels_and_hud_fit_the_taller_view_and_the_wide_one_comes_back() -> void:
	await start_main()
	var window: Window = tree.root
	var before: Vector2i = window.size
	window.size = Vector2i(1280, 800)
	await tree.process_frame
	await tree.process_frame
	check_eq(window.content_scale_size, ScreenFit.TALL, "taller view")
	check_eq((main.find_child("DayGoldDisplay", true, false) as Control).get_viewport_rect().size, Vector2(640, 400), "HUD has the whole screen")
	var panel: HearthPanel = main.find_child("HearthPanel", true, false) as HearthPanel
	panel.open()
	for i: int in 4:
		await tree.process_frame
	var frame: Rect2 = (panel.get_node("Center/Frame") as Control).get_global_rect()
	check(Rect2(0, 0, 640, 400).encloses(frame), "panel on screen (%s)" % frame)
	panel.close()
	window.size = before
	await tree.process_frame
	await tree.process_frame
	check_eq(window.content_scale_size, ScreenFit.WIDE, "back")


func test_rock_goes_on_past_a_painted_room() -> void:
	await start_main()
	router().call(&"go_to", &"dungeon", &"entrance")
	await wait(1.2)
	var art: Node = level().find_child("MineRoomArt", true, false)
	var edges: Array[Node] = art.get_children().filter(func(part: Node) -> bool: return part is Sprite2D and (part as Sprite2D).region_enabled)
	check(edges.size() >= 20, "strips above and below every room (%d)" % edges.size())
	for edge: Sprite2D in edges:
		check(edge.z_index < Level.Z_FLOOR and edge.region_rect.size.y >= 24.0, "under the neighbour, tall enough")
