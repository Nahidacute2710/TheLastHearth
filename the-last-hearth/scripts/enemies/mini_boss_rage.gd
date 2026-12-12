class_name MiniBossRage
extends RefCounted
## C3 playtest (owner 2026-12-12): phase 2 of a mine mini-boss. When its health falls to `ratio`
## it roars (Enemy.roar: stops, shakes, red line over its head, invulnerable ROAR_TIME) and
## `started` fires once; the mini-boss then uses its phase-2 moves (check `phase`).

signal started

const ROAR_TIME: float = 1.0

var ratio: float = 0.5
var phase: int = 1

var _enemy: Enemy = null


func _init(enemy: Enemy, at_ratio: float) -> void:
	_enemy = enemy
	ratio = at_ratio
	enemy.get_health().health_changed.connect(_on_health_changed)


func is_raging() -> bool:
	return phase >= 2


func _on_health_changed(current: int, maximum: int) -> void:
	if phase != 1 or ratio <= 0.0 or maximum <= 0 or current <= 0:
		return
	if float(current) / float(maximum) <= ratio:
		phase = 2
		_enemy.roar(ROAR_TIME)
		started.emit()
