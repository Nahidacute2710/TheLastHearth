class_name MiniBossRage
extends RefCounted
## C3 playtest (owner 2026-12-12): the phases of a mini-boss. When its health falls to `ratio` it
## roars (Enemy.roar: stops, shakes, red line over its head, invulnerable ROAR_TIME) and `started`
## fires; the mini-boss then uses its phase-2 moves (check `phase`). D2: a third phase at
## `last_ratio` (0 = none); a blow never carries it past a phase.

signal started

const ROAR_TIME: float = 1.0

var ratio: float = 0.5
var last_ratio: float = 0.0
var phase: int = 1

var _enemy: Enemy = null


func _init(enemy: Enemy, at_ratio: float, at_last_ratio: float = 0.0) -> void:
	_enemy = enemy
	ratio = at_ratio
	last_ratio = at_last_ratio
	enemy.get_health().health_changed.connect(_on_health_changed)


func is_raging() -> bool:
	return phase >= 2


func _on_health_changed(current: int, maximum: int) -> void:
	if _enemy.kneeling or maximum <= 0 or current <= 0:
		return
	var next: float = ratio if phase == 1 else (last_ratio if phase == 2 else 0.0)
	if next > 0.0 and float(current) / float(maximum) <= next:
		phase += 1
		_enemy.roar(ROAR_TIME)
		started.emit()
