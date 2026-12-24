class_name HabitMemory
extends RefCounted
## What a creature has learnt about Maren's tricks (D1, COMBAT_V2.md §5.3). The same trick landing
## again and again is worth less: 100 → 60 → 30 → 0 %. Another trick, or enough time, makes it
## forget. From the third time on it "knows" the trick and may answer it (is_wary).

const FACTORS: Array[float] = [1.0, 0.6, 0.3, 0.0]
const FORGET_AFTER: float = 12.0
const WARY_AT: int = 2

var _counts: Dictionary[StringName, int] = {}
var _ages: Dictionary[StringName, float] = {}


func tick(delta: float) -> void:
	for trick: StringName in _ages.keys():
		_ages[trick] += delta
		if _ages[trick] >= FORGET_AFTER:
			_ages.erase(trick)
			_counts.erase(trick)


## How much the trick is worth right now, before it is used.
func factor(trick: StringName) -> float:
	return FACTORS[mini(_counts.get(trick, 0), FACTORS.size() - 1)]


## The trick worked: remembers it (and fades every other one). Returns what it was worth.
func record(trick: StringName) -> float:
	var worth: float = factor(trick)
	for other: StringName in _counts.keys():
		if other != trick:
			_counts[other] = maxi(_counts[other] - 1, 0)
	_counts[trick] = _counts.get(trick, 0) + 1
	_ages[trick] = 0.0
	return worth


func times(trick: StringName) -> int:
	return _counts.get(trick, 0)


## It has seen this one coming: the next use is worth little and it may answer.
func is_wary(trick: StringName) -> bool:
	return times(trick) >= WARY_AT


## The trick it is most wary of, &"" when none.
func wariest() -> StringName:
	var best: StringName = &""
	for trick: StringName in _counts:
		if _counts[trick] >= WARY_AT and (best == &"" or _counts[trick] > _counts[best]):
			best = trick
	return best


func clear() -> void:
	_counts.clear()
	_ages.clear()
