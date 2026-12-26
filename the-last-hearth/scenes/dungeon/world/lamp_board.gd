class_name LampBoard
extends WallReading
## The board of the four lamps in H1-07 (D4): what is written on it, and under that every line the
## regulars' ash has told Maren so far.

const ORDER: Array[StringName] = [&"traveler", &"miner", &"hunter", &"courier"]


func _use(_actor: Node2D) -> void:
	var page: DialogueData = DialogueData.new()
	page.id = text_key
	var keys: Array[StringName] = [text_key]
	for id: StringName in ORDER:
		if GameState.world.has(StringName("cellar_guest_%s" % id)):
			keys.append(StringName("CELLAR_CLUE_" + String(id).to_upper()))
	for key: StringName in keys:
		var line: DialogueLine = DialogueLine.new()
		line.text_key = key
		page.lines.append(line)
	EventBus.dialogue_requested.emit(page, {}, Callable())
