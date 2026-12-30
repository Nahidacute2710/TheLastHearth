class_name MemoryBookPanel
extends Control
## Memory Book (C4.3, STORY_BIBLE §5.6): every story page found so far, grouped in Memories,
## Documents, Relics, the Embers' memory lines and the Hearth letters; unknown pages are hidden.
## A page list on the left, the text on the right. Pauses the world; Esc / Close closes it.
## Built in code (placeholder layout until VS-B).

const BOOK: StoryBook = preload("res://data/story/story_book.tres")
const SECTION_KEYS: Dictionary[StoryEntryData.Section, StringName] = {
	StoryEntryData.Section.MEMORY: &"STORY_SECTION_MEMORY",
	StoryEntryData.Section.DOCUMENT: &"STORY_SECTION_DOCUMENT",
	StoryEntryData.Section.RELIC: &"STORY_SECTION_RELIC",
}
const HEADER_COLOR: Color = Color(1.0, 0.75, 0.4)

## Page ids in list order ("letter:<key>" and "ember:<skill id>" for the extra sections).
var _page_ids: Array[String] = []
var _buttons: Array[Button] = []
var _list: VBoxContainer = null
var _text: Label = null
var _title: Label = null
var _close_button: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_frame()
	hide()
	EventBus.memory_book_requested.connect(open)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_build_list()


## Opens the book, on `page` when given (a page id from get_page_ids()).
func open(page: String = "") -> void:
	if visible or get_tree().paused:
		return
	_build_list()
	show()
	get_tree().paused = true
	var index: int = _page_ids.find(page)
	if index < 0:
		index = 0 if not _page_ids.is_empty() else -1
	if index >= 0:
		_buttons[index].grab_focus()  # and with the focus its page
	else:
		_text.text = ""
		_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false


func is_open() -> bool:
	return visible


func get_page_ids() -> Array[String]:
	return _page_ids


func get_text() -> String:
	return _text.text


func show_page(index: int) -> void:
	if index < 0 or index >= _page_ids.size():
		return
	var page: String = _page_ids[index]
	if page.begins_with("letter:"):
		_text.text = tr(StringName(page.trim_prefix("letter:")))
	elif page.begins_with("ember:"):
		var skill: SkillData = SkillDB.get_skill(StringName(page.trim_prefix("ember:")))
		_text.text = "%s\n\n%s" % [tr(skill.name_key), tr(skill.memory_key)]
	elif page.begins_with("reaction:"):
		var pair: StringName = Reactions.name_key(StringName(page.trim_prefix("reaction:")))
		_text.text = "%s\n\n%s" % [tr(pair), tr(StringName(String(pair) + "_DESC"))]
	else:
		var entry: StoryEntryData = BOOK.get_entry(StringName(page))
		_text.text = "%s\n\n%s" % [tr(entry.title_key), tr(entry.body_key)]


func _build_frame() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.086, 0.078, 0.11, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame: PanelContainer = PanelContainer.new()
	frame.name = "Frame"
	frame.custom_minimum_size = Vector2(580, 280)
	center.add_child(frame)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 4)
	frame.add_child(rows)
	_title = Label.new()
	_title.text = "STORY_BOOK_TITLE"
	rows.add_child(_title)
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(body)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(236, 220)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_text = Label.new()
	_text.custom_minimum_size = Vector2(300, 220)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_text)
	PanelFit.wrap(self, frame, _text)
	_close_button = Button.new()
	_close_button.text = "HEARTH_CLOSE"
	_close_button.theme_type_variation = &"CompactButton"
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close_button.pressed.connect(close)
	rows.add_child(_close_button)


func _build_list() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_page_ids.clear()
	_buttons.clear()
	var found: Array[StoryEntryData] = BOOK.found()
	for section: StoryEntryData.Section in SECTION_KEYS:
		var pages: Array[String] = []
		var titles: Array[String] = []
		for entry: StoryEntryData in found:
			if entry.section == section:
				pages.append(String(entry.id))
				titles.append(tr(entry.title_key))
		_add_section(SECTION_KEYS[section], pages, titles)
	var embers: Array[String] = []
	var ember_titles: Array[String] = []
	for skill: SkillData in GameState.skills.unlocked_skills():
		if skill.memory_key != &"":
			embers.append("ember:" + String(skill.id))
			ember_titles.append(tr(skill.name_key))
	_add_section(&"STORY_SECTION_EMBERS", embers, ember_titles)
	var pairs: Array[String] = []
	var pair_titles: Array[String] = []
	for id: StringName in Reactions.known():
		pairs.append("reaction:" + String(id))
		pair_titles.append(tr(Reactions.name_key(id)))
	_add_section(&"STORY_SECTION_REACTIONS", pairs, pair_titles)
	var letters: Array[String] = []
	var letter_titles: Array[String] = []
	for key: StringName in GameState.hearth_letters:
		letters.append("letter:" + String(key))
		letter_titles.append(tr(&"STORY_LETTER_TITLE") % (letters.size()))
	_add_section(&"STORY_SECTION_LETTERS", letters, letter_titles)


func _add_section(title_key: StringName, pages: Array[String], titles: Array[String]) -> void:
	if pages.is_empty():
		return
	var header: Label = Label.new()
	header.text = tr(title_key)
	header.modulate = HEADER_COLOR
	_list.add_child(header)
	for i: int in pages.size():
		var button: Button = Button.new()
		button.text = titles[i]
		button.theme_type_variation = &"CompactButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		var index: int = _page_ids.size()
		button.pressed.connect(show_page.bind(index))
		button.focus_entered.connect(show_page.bind(index))
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_list.add_child(button)
		_page_ids.append(pages[i])
		_buttons.append(button)
