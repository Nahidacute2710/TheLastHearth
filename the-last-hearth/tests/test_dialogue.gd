extends "res://tests/test_case.gd"
## S1: dialogue system (DialogueData resources, DialogueBox with typewriter, choices, flags) and
## customers talking instead of the short toast.

const MINER_POS: Vector2 = Vector2(200, 146)
const TRAVELER_POS: Vector2 = Vector2(430, 340)

var _finished: Array = []
var _actions: Array[StringName] = []


func _state() -> Node:
	return tree.root.get_node("GameState")


func _bus() -> Node:
	return tree.root.get_node("EventBus")


func _choice(text_key: StringName, next: int, action: StringName = &"", flag: StringName = &"") -> DialogueChoice:
	var choice: DialogueChoice = DialogueChoice.new()
	choice.text_key = text_key
	choice.next = next
	choice.action = action
	choice.set_flag = flag
	return choice


func _line(speaker: StringName, text: StringName, choices: Array[DialogueChoice] = [], next: int = -1) -> DialogueLine:
	var line: DialogueLine = DialogueLine.new()
	line.speaker_key = speaker
	line.text_key = text
	line.choices = choices
	line.next = next
	return line


## 0: narration -> 1: Maren with 3 choices (one needs a flag, one hidden by a flag) -> 2 / end.
func _sample() -> DialogueData:
	var data: DialogueData = DialogueData.new()
	data.id = &"sample"
	var ask: DialogueChoice = _choice(&"DIALOGUE_ASK_MINE", 2, &"ask", &"asked_once")
	ask.hidden_by_flag = &"asked_once"
	var secret: DialogueChoice = _choice(&"DIALOGUE_SERVE", -1, &"secret")
	secret.requires_flag = &"knows_secret"
	data.lines = [
		_line(&"", &"DIALOGUE_WEARY_TRAVELER_MINE"),
		_line(&"CHAR_MAREN_NAME", &"DIALOGUE_OLD_MINER_GREET", [ask, secret, _choice(&"DIALOGUE_LEAVE", -1)] as Array[DialogueChoice]),
		_line(&"CHAR_MAREN_NAME", &"DIALOGUE_OLD_MINER_THANKS", [] as Array[DialogueChoice], 1),
	]
	data.lines[1].set_flag = &"saw_line_1"
	return data


func _open(data: DialogueData, args: Dictionary = {}) -> Node:
	_bus().connect(&"dialogue_finished", _on_finished)
	_bus().emit_signal(&"dialogue_requested", data, args, _on_action)
	await tree.process_frame
	return dialogue_box()


func _on_finished(id: StringName, skipped: bool) -> void:
	_finished.append([id, skipped])


func _on_action(action: StringName) -> void:
	_actions.append(action)


func after_each() -> void:
	if _bus().is_connected(&"dialogue_finished", _on_finished):
		_bus().disconnect(&"dialogue_finished", _on_finished)
	await super()


func test_lines_type_out_continue_branch_and_set_flags() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var box: Node = await _open(_sample(), {"dish": "Bat Wing Skewer"})
	check(box.call("is_open"), "box opens")
	check(tree.paused, "world paused")
	check_eq(box.call("get_speaker_text"), "", "narration has no name")
	check(box.call("is_typing"), "text types out")
	await wait(0.15)
	var shown: int = (box.get_node("%Text") as Label).visible_characters
	check(shown > 0 and shown < String(box.call("get_text")).length(), "part of the text after 0.15 s (%d)" % shown)
	await tap(&"interact")
	check(not box.call("is_typing"), "E shows the whole line")
	check_eq(box.call("get_line_index"), 0, "still on line 0")
	await tap(&"interact")
	check_eq(box.call("get_line_index"), 1, "E again goes on")
	check_eq(box.call("get_speaker_text"), "Maren", "speaker name")
	check_eq(box.call("get_text"), "Hm. One Bat Wing Skewer, if the bats were kind to you today.", "args filled")
	check_eq(box.call("get_choice_count"), 0, "no choices while typing")
	box.call("reveal")
	check_eq(box.call("get_choice_count"), 2, "the flag-gated choice is hidden")
	check_eq(box.call("get_choice_text", 0), "1. Ask about the mine", "choice text")
	check(_state().call("has_flag", &"saw_line_1"), "line flag set")
	await tap(&"interact")
	check_eq(box.call("get_line_index"), 1, "E does not skip a choice")
	box.call("choose", 0)
	check_eq(_actions, [&"ask"] as Array[StringName], "action sent to the requester")
	check(_state().call("has_flag", &"asked_once"), "choice flag set")
	check_eq(box.call("get_line_index"), 2, "choice jumps to its line")
	box.call("reveal")
	box.call("advance")
	check_eq(box.call("get_line_index"), 1, "line 2 goes back to line 1")
	box.call("reveal")
	check_eq(box.call("get_choice_count"), 1, "the asked question is gone")
	_state().call("set_flag", &"knows_secret")
	TranslationServer.set_locale("vi")
	await tree.process_frame
	check_eq(box.call("get_choice_count"), 2, "a new flag shows the secret choice (rebuilt on language change)")
	check_eq(box.call("get_speaker_text"), "Maren", "name in Vietnamese")
	check(String(box.call("get_text")).begins_with("Hừm."), "text in Vietnamese")
	box.call("choose", 1)
	check(not box.call("is_open"), "a choice with next -1 ends")
	check(not tree.paused, "world runs again")
	check_eq(_finished, [[&"sample", false]], "finished signal")


func test_esc_skips_and_a_freed_requester_is_safe() -> void:
	await start_main()
	var box: Node = await _open(_sample())
	await tap(&"pause")
	check(not box.call("is_open"), "Esc closes")
	check(not tree.paused, "world runs")
	check_eq(_finished, [[&"sample", true]], "reported as skipped")
	check(not main.find_child("PauseMenu", true, false).call("is_open"), "Esc did not also open the pause menu")
	# The requester (e.g. a customer) is freed while its dialogue is open: picking a choice must not crash.
	var requester: Node = Node.new()
	tree.root.add_child(requester)
	var data: DialogueData = DialogueData.new()
	data.id = &"freed"
	data.lines = [_line(&"", &"DIALOGUE_LEAVE", [_choice(&"DIALOGUE_LEAVE", -1, &"go")] as Array[DialogueChoice])]
	_bus().emit_signal(&"dialogue_requested", data, {}, Callable(requester, &"queue_free"))
	await tree.process_frame
	requester.free()
	box.call("reveal")
	box.call("choose", 0)
	check(not box.call("is_open"), "closed without calling the freed node")


func test_customer_dialogue_serves_chats_or_leaves() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	while int(_state().get("hearth_level")) < 2:
		_state().call("kindle_hearth", true)
	var skewer: Resource = load("res://data/items/bat_wing_skewer.tres")
	player().global_position = MINER_POS
	await wait_physics(5)
	await tap(&"interact")
	var box: Node = dialogue_box()
	check(box.call("is_open"), "E opens the old miner's dialogue")
	check_eq(box.call("get_speaker_text"), "Old Miner · bond 0/3", "speaker with the bond level")
	box.call("reveal")
	check_eq(box.call("get_choice_count"), 4, "serve / other dish / ask / leave")
	check_eq(box.call("get_choice_text", 0), "1. Serve Bat Wing Skewer (have 0)", "serve choice")
	check(not box.call("is_choice_enabled", 0), "no skewer: serving greyed out")
	check(not box.call("is_choice_enabled", 1), "no other dish to offer")
	box.call("choose", 2)
	box.call("reveal")
	check(String(box.call("get_text")).contains("Ash Bats"), "talks about the mine")
	box.call("advance")
	check(not box.call("is_open"), "chat ends the dialogue")
	check_eq(_state().get("gold"), 0, "chatting is free")
	await tap(&"interact")
	box.call("reveal")
	box.call("choose", 3)
	check(not box.call("is_open"), "leave closes")
	check_eq(_state().get("gold"), 0, "leaving pays nothing")
	# B0 quick serve: with the dish and nothing new to say, E serves at once.
	_state().get("stash").call("add", skewer, 2)
	await tap(&"interact")
	check_eq(box.call("get_dialogue_id"), &"bond_old_miner_1", "quick serve: only the new bond dialogue opens")
	check_eq(_state().get("gold"), 40, "served: paid 40")
	check_eq(_state().get("stash").call("count_of", skewer), 1, "one skewer used")
	check(not level().find_child("OldMiner", true, false).call("is_present"), "leaves after eating")
	var messages: PackedStringArray = main.find_child("Toast", true, false).call("get_messages")
	check(messages.has("Served Bat Wing Skewer to Old Miner: +40 gold, bond +3"), "quick serve toast (%s)" % str(messages))


func test_every_dialogue_text_exists_in_both_languages() -> void:
	var keys: Array[StringName] = []
	for file: String in DirAccess.get_files_at("res://data/dialogue/"):
		if not file.ends_with(".tres"):
			continue
		var data: DialogueData = load("res://data/dialogue/" + file) as DialogueData
		check(data != null and data.id != &"" and not data.lines.is_empty(), "%s is a dialogue" % file)
		for line: DialogueLine in data.lines:
			keys.append(line.text_key)
			if line.speaker_key != &"":
				keys.append(line.speaker_key)
			for choice: DialogueChoice in line.choices:
				keys.append(choice.text_key)
	check(keys.size() >= 15, "customer dialogues found (%d keys)" % keys.size())
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			check(tr(key) != String(key), "%s has %s text" % [key, locale])
	for id: String in ["weary_traveler", "old_miner", "ash_courier"]:
		var customer: CustomerData = load("res://data/customers/%s.tres" % id)
		check(customer.dialogue != null, "%s has a dialogue" % id)
		var serve: bool = false
		for choice: DialogueChoice in customer.dialogue.lines[0].choices:
			serve = serve or choice.action == &"serve"
		check(serve, "%s's dialogue can serve the dish" % id)


func test_flags_save_load_reset_and_bad_flags_are_corrupt() -> void:
	await start_main()
	var saves: Node = tree.root.get_node("SaveManager")
	_state().call("set_flag", &"met_maren")
	_state().call("set_flag", &"met_maren")
	_state().call("set_flag", &"")
	check_eq((_state().get("story_flags") as Array).count(&"met_maren"), 1, "set once")
	check(not (_state().get("story_flags") as Array).has(&""), "empty flag ignored")
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check(not _state().call("has_flag", &"met_maren"), "new game clears flags")
	check_eq(saves.call("load_game"), 0, "load")
	check(_state().call("has_flag", &"met_maren"), "flag from the save")
	var data: Dictionary = _state().call("to_dict")
	data.erase("story_flags")
	_state().call("from_dict", data)
	check(not _state().call("has_flag", &"met_maren"), "old save: no story flags")
	check(_state().call("has_flag", &"intro_seen"), "old save: intro counts as seen (S4)")
	data["story_flags"] = [3]
	write_save_text(JSON.stringify({"save_version": 2, "game_state": data}))
	check_eq(saves.call("load_game"), 2, "non-string flag: CORRUPT")
