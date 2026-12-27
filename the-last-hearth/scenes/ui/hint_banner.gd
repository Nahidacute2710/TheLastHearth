class_name HintBanner
extends PanelContainer
## S4: first-play hints at the top of the screen, one at a time. Each hint shows once per save
## (story flag `hint_<id>`, set when it appears). Nothing shows while the "Show hints" setting is off.
## Hidden while the game is paused (menus, panels, dialogue); its timer waits meanwhile.
## Triggers come from EventBus and the bag/stash; key names follow the player's bindings.

## Seconds on screen 🧪.
const SHOW_TIME: float = 6.0
const FADE_TIME: float = 0.4
## B0: normal top edge, and the gap kept below the boss health bar when that shows.
const TOP: float = 38.0
const BOSS_BAR_GAP: float = 4.0

var _queue: Array[StringName] = []
var _current: StringName = &""
var _time_left: float = 0.0

@onready var _label: Label = %Text
@onready var _boss_bar: Control = get_parent().get_node_or_null(^"BossBar") as Control


func _ready() -> void:
	add_to_group(ScreenInsets.TOP)
	EventBus.input_device_changed.connect(func(_pad: bool) -> void:
		if _current != &"":
			_refresh_text())
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.weapon_equipped.connect(_on_weapon_equipped)
	EventBus.items_stored.connect(_on_items_stored)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.gold_changed.connect(_on_gold_changed)
	GameState.bag.changed.connect(_on_bag_changed)
	GameState.stash.changed.connect(_check_kindle)
	EventBus.skills_changed.connect(_on_skills_changed)
	EventBus.lunchbox_changed.connect(_check_carried)
	EventBus.enemy_shattered.connect(func(_enemy: Enemy) -> void: request(&"relight"))
	EventBus.unblockable_struck.connect(func() -> void: request(&"unblockable"))
	EventBus.dialogue_finished.connect(_on_dialogue_finished)


func _process(delta: float) -> void:
	if not SaveManager.settings.show_hints or SceneRouter.current_level_id == &"":
		clear()
		return
	if _current == &"":
		_show_next()
		if _current == &"":
			return
	visible = not get_tree().paused
	if not visible:
		return
	place()
	_time_left -= delta
	modulate.a = clampf(_time_left / FADE_TIME, 0.0, 1.0)
	if _time_left <= 0.0:
		_current = &""
		hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _current != &"":
		_refresh_text()


## Queues a hint unless it was already shown in this save, is queued, or hints are off.
func request(id: StringName) -> bool:
	if not SaveManager.settings.show_hints or GameState.has_flag(flag_for(id)):
		return false
	if _current == id or _queue.has(id):
		return false
	_queue.append(id)
	return true


## B0: never over the boss bar: sits below it while it shows.
func place() -> void:
	var top: float = TOP
	if _boss_bar != null and _boss_bar.visible:
		top = maxf(top, _boss_bar.get_global_rect().end.y + BOSS_BAR_GAP)
	global_position.y = top


static func flag_for(id: StringName) -> StringName:
	return StringName("hint_" + String(id))


## Name of the first key or button bound to `action`.
static func key_label(action: StringName) -> String:
	return InputGlyphs.label(action)


func clear() -> void:
	_queue.clear()
	_current = &""
	hide()


func get_current() -> StringName:
	return _current


func get_queue() -> Array[StringName]:
	return _queue.duplicate()


func get_text() -> String:
	return _label.text


func is_showing() -> bool:
	return visible and _current != &""


func _show_next() -> void:
	if _queue.is_empty():
		hide()
		return
	_current = _queue.pop_front()
	GameState.set_flag(flag_for(_current))
	_time_left = SHOW_TIME
	modulate.a = 1.0
	_refresh_text()


func _refresh_text() -> void:
	var keys: Dictionary = {
		"interact": key_label(&"interact"),
		"attack": key_label(&"attack"),
		"dodge": key_label(&"dodge"),
		"special": key_label(&"special"),
		"skill_1": key_label(&"skill_1"),
		"skill_2": key_label(&"skill_2"),
		"skill_3": key_label(&"skill_3"),
		"guard": key_label(&"guard"),
		"swap_weapon": key_label(&"swap_weapon"),
		"lunch": key_label(&"lunch"),
		"pause": key_label(&"pause"),
	}
	_label.text = tr(StringName("HINT_" + String(_current).to_upper())).format(keys)


func _in(level_id: StringName) -> bool:
	return SceneRouter.current_level_id == level_id


func _on_level_changed(level_id: StringName) -> void:
	_check_carried()
	if level_id == SceneRouter.TAVERN:
		if GameState.equipped_weapon == null:
			request(&"take_weapon")
		_check_kindle()
		if GameState.skills.has_any():
			request(&"altar")
	elif SceneRouter.is_expedition(level_id):
		request(&"pick_up")
		if GameState.equipped_weapon != null:
			request(&"guard")
			request(&"special")
			if GameState.equipped_weapon.can_charge():
				request(&"charge")
		if GameState.skills.has_any():
			request(&"skills")


func _on_weapon_equipped(weapon: WeaponData) -> void:
	if weapon != null and _in(SceneRouter.TAVERN):
		request(&"go_down")


func _on_bag_changed() -> void:
	if SceneRouter.in_expedition() and not GameState.bag.is_empty():
		request(&"return")


func _on_items_stored(_item: ItemData, _count: int) -> void:
	request(&"cook")


func _on_enemy_died(_data: EnemyData, _position: Vector2) -> void:
	if SceneRouter.in_expedition() and GameState.equipped_weapon != null:
		request(&"special")


func _on_skills_changed() -> void:
	if not GameState.skills.has_any():
		return
	if SceneRouter.in_expedition():
		request(&"skills")
	elif _in(SceneRouter.TAVERN):
		request(&"altar")


func _on_health_changed(current: int, maximum: int) -> void:
	if SceneRouter.in_expedition() and current > 0 and current < maximum:
		request(&"dodge")


## D6: after the word about a room that stopped her three times, once: the pace is hers to choose.
func _on_dialogue_finished(id: StringName, _skipped: bool) -> void:
	if id == RoadAdvice.TALK_ID and GameState.difficulty != Difficulty.Level.STORY:
		request(&"difficulty")


func _on_gold_changed(_gold: int) -> void:
	_check_kindle()


func _check_kindle() -> void:
	if _in(SceneRouter.TAVERN) and GameState.get_kindle_block() == GameState.KINDLE_OK:
		request(&"kindle")


## D1: what Maren carries underground: two weapons, a packed lunch.
func _check_carried() -> void:
	if not SceneRouter.in_expedition():
		return
	if GameState.second_weapon != null:
		request(&"swap")
	if not GameState.lunchbox.is_empty():
		request(&"lunch")
