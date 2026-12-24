class_name ChantPuzzle
extends Node2D
## Bài Đếm (C6, RUINS_DESIGN.md §4.1): a stone cradle with a counting rhyme carved on it and four
## NamePillars. Striking them in the order of the rhyme (coal, leaf, sap, flame) solves it. It is the
## order of the rite turned into a lullaby; the Hollow Celebrant's last phase uses the same pillars.

signal solved

const ORDER: Array[int] = [NamePillar.Symbol.COAL, NamePillar.Symbol.LEAF, NamePillar.Symbol.SAP, NamePillar.Symbol.FLAME]
## Pillar places by symbol (not in the order of the rhyme around the ring).
const SPOTS: Array[Vector2] = [Vector2(80, -40), Vector2(-80, 48), Vector2(-80, -40), Vector2(80, 48)]

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var reward_warmth: int = 15

var progress: int = 0
var pillars: Array[NamePillar] = []


func _ready() -> void:
	for symbol: int in NamePillar.COUNT:
		var pillar: NamePillar = NamePillar.create(symbol)
		pillar.position = SPOTS[symbol]
		pillar.struck.connect(strike)
		add_child(pillar)
		pillars.append(pillar)
		pillar.held = is_solved()
	var cradle: Interactable = WorldProp.make_interactable(self, 20.0, &"PROMPT_READ")
	cradle.interacted.connect(func(_actor: Node2D) -> void: WallReading.show_text(&"RUINS_READ_CRADLE"))
	ArtStyle.watch(self)


func is_solved() -> bool:
	return GameState.world.has(flag_id)


func strike(symbol: int) -> void:
	if is_solved() or pillars[symbol].held:
		return
	if ORDER[progress] != symbol:
		progress = 0
		for pillar: NamePillar in pillars:
			pillar.clear()
		EventBus.sfx_requested.emit(&"puzzle_fail")
		return
	progress += 1
	pillars[symbol].hold(true)
	if progress == ORDER.size():
		_solve()


func _solve() -> void:
	GameState.world.set_flag(flag_id)
	GameState.world.set_flag(reward_flag)
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
	EventBus.toast_requested.emit(tr(&"TOAST_CHEST_FOUND") % tr(&"ITEM_KEY_TEMPLE_STORE"))
	solved.emit()
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2(0, 4), 58.0, 0.0, TAU, 48, Color(0.55, 0.6, 0.7, 0.5), 1.0)
	if ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_cradle.png", Vector2(-16, -20)):
		return
	draw_arc(Vector2(0, -4), 10.0, 0.0, PI, 12, Color(0.65, 0.66, 0.7), 5.0)
