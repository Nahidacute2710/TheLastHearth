class_name AchievementWatcher
extends Node
## Notices when an achievement is earned (D6). What a game has reached is read from its state once a
## second; what happens in a moment comes from EventBus. The first look after loading counts what the
## save had already done, in one line. The debug test room earns nothing.

const LOOK_EVERY: float = 1.0

var _until_look: float = LOOK_EVERY
## GameState.session_serial of the last look: another one means a save was opened.
var _session: int = -1
var _fighting: bool = false
var _hurt: bool = false
var _health: int = 0


func _ready() -> void:
	EventBus.parried.connect(func(_source: Node2D) -> void: happened("parry"))
	EventBus.reaction_happened.connect(func(_id: StringName) -> void: happened("reaction"))
	EventBus.full_table_served.connect(func() -> void: happened("full_table"))
	EventBus.boss_fight_started.connect(_on_fight_started)
	EventBus.boss_fight_ended.connect(_on_fight_ended)
	EventBus.player_health_changed.connect(_on_health_changed)


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_EVERY
		look()


## Earns whatever the running game fulfils by now.
func look() -> void:
	if not _counts():
		return
	var just_opened: bool = _session != GameState.session_serial
	_session = GameState.session_serial
	var fresh: Array[AchievementData] = []
	for entry: AchievementData in Achievements.listed():
		if not Achievements.is_earned(entry.id) and Achievements.is_met(entry.condition) and Achievements.earn(entry.id):
			fresh.append(entry)
	if just_opened and fresh.size() > 1:
		EventBus.toast_requested.emit(tr(&"TOAST_ACHIEVEMENTS_OLD") % fresh.size())
		return
	fresh.map(_tell)


func happened(what: String) -> void:
	if not _counts():
		return
	for entry: AchievementData in Achievements.listed():
		if entry.condition == "event:" + what and Achievements.earn(entry.id):
			_tell(entry)


func _tell(entry: AchievementData) -> void:
	EventBus.toast_requested.emit(tr(&"TOAST_ACHIEVEMENT") % tr(entry.name_key()))
	EventBus.sfx_requested.emit(&"pickup_quest")


func _counts() -> bool:
	return SceneRouter.current_level_id != &"" and SceneRouter.current_level_id != SceneRouter.TEST_ROOM


func _on_fight_started(_name_key: StringName, _current: int, _maximum: int) -> void:
	_fighting = true
	_hurt = false


func _on_fight_ended(defeated: bool) -> void:
	if _fighting and defeated and not _hurt:
		happened("unhurt")
	_fighting = false


func _on_health_changed(current: int, _maximum: int) -> void:
	if current < _health:
		_hurt = true
	_health = current
