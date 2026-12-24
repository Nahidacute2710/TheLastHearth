class_name RiteChant
extends Node
## C6.4 phase 3: the Celebrant reads the rite: the four name pillars light one after another (each
## with its note), a new order every time; then Maren has `answer_time` to strike them in that same
## order. Each right pillar stays lit. `finished(true)` when all four are right; a wrong pillar or the
## time running out gives `finished(false)`. A feint lights one pillar dim and silent.

signal answering
signal finished(right: bool)

var pillars: Array[NamePillar] = []
var glow_time: float = 0.6
var gap: float = 0.15
var answer_time: float = 6.0
var order: Array[int] = []
var answered: int = 0

var _shown: int = 0
var _next_left: float = 0.0
var _answer_left: float = 0.0
var _running: bool = false


func setup(list: Array[NamePillar]) -> void:
	pillars = list
	for pillar: NamePillar in pillars:
		pillar.struck.connect(_on_struck)


func start(rng: RandomNumberGenerator) -> void:
	stop()
	order = [0, 1, 2, 3]
	for i: int in range(3, 0, -1):
		var other: int = rng.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[other]
		order[other] = kept
	_running = true
	_next_left = 0.3


func feint(rng: RandomNumberGenerator) -> void:
	pillars[rng.randi_range(0, pillars.size() - 1)].glow(glow_time, false)


func stop() -> void:
	_running = false
	_shown = 0
	answered = 0
	_answer_left = 0.0
	for pillar: NamePillar in pillars:
		if is_instance_valid(pillar):
			pillar.clear()


func is_showing() -> bool:
	return _running and _shown < order.size()


func is_answering() -> bool:
	return _running and _answer_left > 0.0


## The pillar Maren has to strike next (bots, tests), null when not answering.
func next_pillar() -> NamePillar:
	return pillars[order[answered]] if is_answering() and answered < order.size() else null


func answer_left() -> float:
	return _answer_left


func _physics_process(delta: float) -> void:
	if not _running:
		return
	if _answer_left > 0.0:
		_answer_left -= delta
		if _answer_left <= 0.0:
			_finish(false)
		return
	_next_left -= delta
	if _next_left > 0.0:
		return
	if _shown < order.size():
		var pillar: NamePillar = pillars[order[_shown]]
		_shown += 1
		pillar.number = _shown
		pillar.glow(glow_time)
		_next_left = glow_time + gap
	else:
		_answer_left = answer_time
		for pillar: NamePillar in pillars:
			pillar.waiting = true
			pillar.queue_redraw()
		answering.emit()


func _on_struck(symbol: int) -> void:
	if not is_answering():
		return
	if symbol != order[answered]:
		if not pillars[symbol].held:  # hitting a right one twice is no mistake
			_finish(false)
		return
	pillars[symbol].hold(true)
	answered += 1
	if answered >= order.size():
		_finish(true)


func _finish(right: bool) -> void:
	stop()
	finished.emit(right)
