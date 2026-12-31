extends "res://tests/test_case.gd"
## D5: the music follows the game: which piece plays where, its two layers, its rests, and dialogue.


func _director() -> MusicDirector:
	return main.get_node("Music") as MusicDirector


func test_every_piece_in_the_tables_is_there() -> void:
	var table: MusicTable = MusicTable.load_all()
	check(table.tracks.size() >= 18, "both tables: %d pieces" % table.tracks.size())
	var seen: Array[StringName] = []
	for track: MusicTrack in table.tracks + MusicTable.load_all(MusicTable.AMBIENCE_PATHS).tracks:
		check(not seen.has(StringName(track.calm)), "%s is declared once" % track.id)
		seen.append(StringName(track.calm))
		check(track.is_available(), "%s: %s" % [track.id, track.calm])
		check(track.then == &"" or table.find(track.then) != null, "%s is followed by a piece" % track.id)
		if track.has_fight_layer():
			var calm: AudioStream = load(track.calm)
			var fight: AudioStream = load(track.fight)
			check(absf(calm.get_length() - fight.get_length()) < 0.001, "%s: layers of one length" % track.id)
	for level_id: StringName in [&"menu", &"tavern", &"dungeon", &"forest", &"ruins", &"cellar"]:
		check(table.for_level(level_id, false) != null, "music for %s" % level_id)
	for boss: String in ["hollow_foreman", "ash_antler", "hollow_celebrant", "the_breath"]:
		var key: StringName = (load("res://data/enemies/%s.tres" % boss) as EnemyData).name_key
		check(not table.for_boss(key).bosses.has(MusicTable.ANY_BOSS), "%s has a piece of its own" % boss)


## What is heard only after the demo is in a table and a folder that the demo build leaves out.
func test_the_demo_table_names_nothing_from_later() -> void:
	var demo: MusicTable = load(MusicTable.PATHS[0]) as MusicTable
	for track: MusicTrack in demo.tracks:
		check(not track.calm.contains("/story/") and not track.fight.contains("/story/"), "%s is in the demo" % track.id)
		check(track.levels.all(func(id: StringName) -> bool: return id in [&"menu", &"tavern", &"dungeon"]), "%s: demo places only" % track.id)
	var presets: ConfigFile = ConfigFile.new()
	check_eq(presets.load("res://export_presets.cfg"), OK, "presets")
	var left_out: String = str(presets.get_value("preset.0", "exclude_filter"))
	check(left_out.contains("assets/audio/music/story/*") and left_out.contains("data/audio/music/music_story.tres"), "the demo build leaves the rest out: %s" % left_out)


func test_music_follows_the_place_and_the_guests() -> void:
	await boot_to_menu()
	await wait(0.3)
	check_eq(_director().get_playing(), &"menu", "the menu")
	main.call("start_new_game")
	await wait(1.2)
	check_eq(_director().get_playing(), &"tavern_day", "a day in the tavern")
	for guest: Node in tree.get_nodes_in_group(&"tavern_customers"):
		if guest.call("is_present"):
			tree.root.get_node("GameState").call("mark_customer_served", guest.call("get_visit_id"))
			guest.call("_refresh")
	await wait(0.4)
	check_eq(_director().get_playing(), &"tavern_night", "everybody served: evening")
	tree.root.get_node("GameState").call("advance_day")
	await wait(0.4)
	check_eq(_director().get_playing(), &"tavern_day", "a new day")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(1.2)
	check_eq(_director().get_playing(), &"mine", "the mine")


func test_a_fight_lays_its_layer_over_the_calm_one() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(1.0)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.free()
	await wait(0.4)
	var director: MusicDirector = _director()
	director._fight_left = 0.0
	check(not director.is_fight(), "quiet")
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().get_node("%Entities").add_child(miner)
	miner.global_position = player().global_position + Vector2(60, 0)
	miner.wake(player())
	await wait(1.6)
	check(director.is_fight(), "an awake enemy near her is a fight")
	check(director.current_voice().get_fight_share() > 0.5, "the second layer is heard: %.2f" % director.current_voice().get_fight_share())
	check_eq(director.get_playing(), &"mine", "over the same piece")
	miner.free()
	await wait(MusicDirector.FIGHT_HOLD + MusicDirector.FIGHT_OUT + 0.8)
	check(director.current_voice().get_fight_share() < 0.05, "and goes when it is over")


func test_bosses_and_their_second_half() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(1.0)
	var director: MusicDirector = _director()
	var bus: Node = tree.root.get_node("EventBus")
	bus.emit_signal(&"boss_fight_started", &"SOMEBODY", 100, 100)
	bus.emit_signal(&"boss_phases_set", PackedFloat32Array([0.5]))
	await wait(0.9)
	check_eq(director.get_playing(), &"mini_boss", "a mini-boss")
	check(director.current_voice().get_fight_share() < 0.05, "low layer first")
	bus.emit_signal(&"boss_health_changed", 50, 100)
	await wait(1.0)
	check(director.current_voice().get_fight_share() > 0.9, "the second half has both")
	bus.emit_signal(&"boss_fight_ended", true)
	await wait(0.5)
	check_eq(director.get_playing(), &"mine", "back to the mine")
	bus.emit_signal(&"boss_fight_started", &"ENEMY_HOLLOW_FOREMAN_NAME", 100, 100)
	await wait(0.4)
	check_eq(director.get_playing(), &"boss_foreman", "his own piece")
	bus.emit_signal(&"boss_fight_ended", false)


func test_it_steps_back_for_words_and_obeys_the_story() -> void:
	await start_main()
	await wait(0.5)
	var director: MusicDirector = _director()
	var bus: Node = tree.root.get_node("EventBus")
	bus.emit_signal(&"dialogue_requested", load("res://data/dialogue/intro.tres"), {}, Callable())
	await wait(0.6)
	check(director.get_duck() <= MusicDirector.TALK_DB + 0.1, "softer under dialogue: %.1f dB" % director.get_duck())
	(main.find_child("DialogueBox", true, false) as DialogueBox).skip()
	await wait(0.6)
	check(director.get_duck() > -0.1, "and back")
	bus.emit_signal(&"music_requested", MusicDirector.SILENCE)
	await wait(MusicDirector.LEAVE_TIME + 0.4)
	check_eq(director.get_playing(), &"", "silence when the story asks for it")
	check(director._voices.is_empty(), "really silent")
	bus.emit_signal(&"music_requested", &"")
	await wait(0.3)
	check_eq(director.get_playing(), &"tavern_day", "the game has the choice again")


func test_calm_music_rests_between_turns() -> void:
	await start_main()
	await wait(0.4)
	var director: MusicDirector = _director()
	director._turn = director.current_voice().track.play_time
	await wait(0.2)
	check(director.is_resting(), "a rest after one turn")
	director._turn = director.current_voice().track.play_time + director.current_voice().track.rest_time
	await wait(0.2)
	check(not director.is_resting(), "then the next turn")
	check_eq(director.current_voice().bus, &"Music", "on the music slider")


## D7.1: version B for the three area bosses and the Breath's first phase, version A for the rest; the full
## build leaves out exactly the versions nobody hears.
func test_the_chosen_versions() -> void:
	var table: MusicTable = MusicTable.load_all()
	for id: StringName in [&"boss_foreman", &"boss_antler", &"boss_celebrant", &"breath_1"]:
		check(table.find(id).version == "b" and table.find(id).calm.ends_with("_b.ogg"), "%s is version B" % id)
	for id: StringName in [&"tavern_day", &"tavern_night", &"mine"]:
		check(table.find(id).version == "a" and not table.find(id).calm.contains("version_b"), "%s is version A" % id)
	var presets: ConfigFile = ConfigFile.new()
	check_eq(presets.load("res://export_presets.cfg"), OK, "presets")
	for section: String in presets.get_sections():
		if str(presets.get_value(section, "name", "")) != "windows_full":
			continue
		var left_out: PackedStringArray = str(presets.get_value(section, "exclude_filter")).split(",")
		for track: MusicTrack in table.tracks + (load("res://data/audio/music/music_version_b.tres") as MusicTable).tracks:
			for file: String in [track.calm, track.fight]:
				if file != "":
					check_eq(left_out.has(file.trim_prefix("res://")), table.find(track.id) == null, "%s in the full build" % file.get_file())
		return
	check(false, "the full build has a preset")


## D7.1: the Breath's second phase is in another key and faster: the first is gone before it begins.
func test_the_breath_changes_phase_without_two_pieces_at_once() -> void:
	await start_main()
	var director: MusicDirector = _director()
	var bus: Node = tree.root.get_node("EventBus")
	bus.emit_signal(&"boss_fight_started", &"ENEMY_THE_BREATH_NAME", 100, 100)
	await wait(1.2)
	check_eq(director.get_playing(), &"breath_1", "the first phase")
	bus.emit_signal(&"music_requested", &"breath_2")
	var both: int = 0
	var quiet: float = 0.0
	for step: int in 90:
		await tree.process_frame
		var heard: int = 0
		for voice: MusicVoice in director._voices:
			if voice.playing and voice.get_share() > 0.02:
				heard += 1
		both += 1 if heard > 1 else 0
		quiet += tree.root.get_process_delta_time() if heard == 0 else 0.0
	check_eq(both, 0, "never both")
	check(quiet > 0.05 and quiet < 0.6, "a held breath between them (%.2f s)" % quiet)
	check_eq(director.get_playing(), &"breath_2", "the second phase")
	check(director.current_voice().get_share() > 0.95, "at full strength from its first beat")
	bus.emit_signal(&"music_requested", &"")
	bus.emit_signal(&"boss_fight_ended", true)
