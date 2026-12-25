extends "res://tests/test_case.gd"
## C4.3 Memory Book (STORY_BIBLE §5.4–5.6): story items found in the Mine are read again at a
## lectern in the tavern; Memory Fragments open the book at once; Embers carry a memory line.

const BOOK_POS_OFFSET: Vector2 = Vector2(0, 14)


func _state() -> Node:
	return tree.root.get_node("GameState")


func _panel() -> MemoryBookPanel:
	return main.find_child("MemoryBookPanel", true, false) as MemoryBookPanel


func _stand() -> MemoryBookStand:
	return level().find_child("MemoryBook", true, false) as MemoryBookStand


func test_every_page_and_ember_has_texts_in_both_languages() -> void:
	await start_main()
	var book: StoryBook = MemoryBookPanel.BOOK
	check_eq(book.entries.size(), 45, "10 Mine + 11 forest (D2) + 20 Ruins pages (C6, D3) + 4 behind the Guild Seal and carvings (C6.5)")
	for entry: StoryEntryData in book.entries:
		for locale: String in ["en", "vi"]:
			TranslationServer.set_locale(locale)
			check(tr(entry.title_key) != String(entry.title_key), "%s title (%s)" % [entry.id, locale])
			check(tr(entry.body_key) != String(entry.body_key), "%s body (%s)" % [entry.id, locale])
	for id: StringName in [&"coal_blast", &"ash_step", &"fire_eye", &"chain_hook", &"fire_parry", &"root_torch", &"coal_bridge", &"ember_mark", &"fire_ring", &"warm_spread"]:
		var skill: SkillData = SkillDB.get_skill(id)
		check(skill.memory_key != &"" and tr(skill.memory_key) != String(skill.memory_key), "%s memory line" % id)
	TranslationServer.set_locale("vi")
	for entry: StoryEntryData in book.entries:
		for locale: String in ["en", "vi"]:
			TranslationServer.set_locale(locale)
			var text: String = (tr(entry.title_key) + " " + tr(entry.body_key)).to_lower()
			check(not text.contains("bà ngoại") and not text.contains("grandmother"), "%s: nobody says grandmother" % entry.id)
			check(not tr(entry.title_key).contains("Ysolde"), "%s: the name is only a letter signature" % entry.id)


func test_lectern_appears_with_the_first_page_and_reads_it() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	check(not _stand().visible, "no book before any story item")
	WorldProp.give_grants(PackedStringArray(["doc_shift_log_1"]))
	check(_stand().visible, "the lectern appears")
	check((_stand().find_child("NewMarker", false, false) as NewMarker).is_shown(), "and sparkles")
	player().global_position = _stand().global_position + BOOK_POS_OFFSET
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)
	check(_panel().is_open(), "the book opens")
	check(tree.paused, "world paused")
	check(not (_stand().find_child("NewMarker", false, false) as NewMarker).is_shown(), "sparkle cleared")
	check_eq(_panel().get_page_ids(), ["doc_shift_log_1"] as Array[String], "only the found page")
	check(_panel().get_text().begins_with("Shift Log, page 1"), "page title (%s)" % _panel().get_text())
	check(_panel().get_text().contains("Harl"), "page text")
	await tap(&"pause")
	check(not _panel().is_open() and not tree.paused, "Esc closes")
	check(_state().call("kindle_hearth", true), "hearth 2 (Coal Blast)")
	_state().get("hearth_letters").append(&"LETTER_INTRO")
	_panel().open()
	var ids: Array[String] = _panel().get_page_ids()
	check(ids.has("ember:coal_blast"), "the Ember's memory is in the book")
	check(ids.has("letter:LETTER_INTRO"), "letters too")
	_panel().show_page(ids.find("ember:coal_blast"))
	check(_panel().get_text().contains("Coal knows the way out"), "ember memory text")
	_panel().close()


func test_memory_fragment_opens_the_book_at_once() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	WorldProp.give_grants(PackedStringArray(["mem_mine_2"]))
	await wait_physics(2)
	check(_panel().is_open(), "the fragment is relived at once")
	check(_panel().get_text().contains("Blow gently"), "its text (%s)" % _panel().get_text())
	_panel().close()
	check(GameState.world.has(Unlocks.NEW_STORY), "the lectern will sparkle")
