class_name AudioDirector
extends Node
## Plays sound effects by id. Lives in Main ("call down, signal up"): gameplay code emits
## EventBus.sfx_requested(id); every Button in the tree plays "ui_click" when pressed.
## Runs while the game is paused (menus). Sounds come from an SfxLibrary resource.
##
## D5: three groups with players of their own, so a crowd never silences what matters: interface
## (UI bus), attack warnings (Warning bus: music, blows and ambience step back for them) and all the
## rest. One sound is never started twice within SAME_GAP nor more than SAME_MOST times at once.

const POOL_SIZE: int = 14
const WARNING_POOL_SIZE: int = 4
const SFX_BUS: StringName = &"SFX"
const HITS_BUS: StringName = &"Blows"
const WARNING_BUS: StringName = &"Warning"
## P3: interface sounds have their own bus (own volume slider).
const UI_BUS: StringName = &"UI"
const UI_SOUNDS: Array[StringName] = [&"ui_click"]
const UI_CLICK: StringName = &"ui_click"
const STEP: String = "step_"
const HISTORY_SIZE: int = 32
## Seconds between two starts of one sound: ten enemies hit at once are one blow, not ten times as loud.
const SAME_GAP: float = 0.045
const SAME_MOST: int = 3

@export var library: SfxLibrary

## Last played ids, newest last (tests). Footsteps are only counted: they would push out the rest.
var played: Array[StringName] = []
var steps: int = 0

var _players: Array[AudioStreamPlayer] = []
var _warning_players: Array[AudioStreamPlayer] = []
var _ui_player: AudioStreamPlayer = null
var _started: Dictionary[StringName, int] = {}
var _warned: Dictionary[StringName, bool] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in POOL_SIZE:
		_players.append(_make_player(HITS_BUS))
	for i: int in WARNING_POOL_SIZE:
		_warning_players.append(_make_player(WARNING_BUS))
	_ui_player = _make_player(UI_BUS)
	_ui_player.name = "UIPlayer"
	EventBus.sfx_requested.connect(play)
	get_tree().node_added.connect(_on_node_added)
	_hook_buttons_in(get_tree().root)


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func play(id: StringName) -> void:
	var stream: AudioStream = library.get_stream(id) if library != null else null
	if stream == null:
		if not _warned.has(id):
			_warned[id] = true
			push_warning("AudioDirector: no sound for id '%s'." % id)
		return
	if String(id).begins_with(STEP):
		steps += 1
	else:
		played.append(id)
	if played.size() > HISTORY_SIZE:
		played.pop_front()
	if UI_SOUNDS.has(id):
		_start(_ui_player, id, stream)
		return
	if _is_crowded(id):
		return
	_start(_free_player(_warning_players if library.warnings.has(id) else _players), id, stream)


func _start(player: AudioStreamPlayer, id: StringName, stream: AudioStream) -> void:
	player.stream = stream
	player.volume_db = library.volume_db.get(id, 0.0)
	player.set_meta(&"id", id)
	player.set_meta(&"at", Time.get_ticks_msec())
	player.play()
	_started[id] = Time.get_ticks_msec()


func _is_crowded(id: StringName) -> bool:
	if Time.get_ticks_msec() - _started.get(id, -1000) < int(SAME_GAP * 1000.0):
		return true
	return count_playing(id) >= SAME_MOST


## How often `id` sounds right now.
func count_playing(id: StringName) -> int:
	var count: int = 0
	for player: AudioStreamPlayer in _players + _warning_players:
		if player.playing and player.get_meta(&"id", &"") == id:
			count += 1
	return count


## A quiet player, else the one that has been at it the longest.
func _free_player(pool: Array[AudioStreamPlayer]) -> AudioStreamPlayer:
	var oldest: AudioStreamPlayer = pool[0]
	for player: AudioStreamPlayer in pool:
		if not player.playing:
			return player
		if int(player.get_meta(&"at", 0)) < int(oldest.get_meta(&"at", 0)):
			oldest = player
	return oldest


func get_player_bus() -> StringName:
	return _players[0].bus


func get_bus_for(id: StringName) -> StringName:
	if UI_SOUNDS.has(id):
		return UI_BUS
	return WARNING_BUS if library.warnings.has(id) else HITS_BUS


func _hook_buttons_in(node: Node) -> void:
	_on_node_added(node)
	for child: Node in node.get_children():
		_hook_buttons_in(child)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node as BaseButton
		if not button.pressed.is_connected(_on_button_pressed):
			button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play(UI_CLICK)
