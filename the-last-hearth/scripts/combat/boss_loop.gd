class_name BossLoop
extends RefCounted
## C3.1: the repeating mechanic of a boss phase (redesign/BOSSES.md §1). Every `cycle` seconds a
## window opens at `window_at` for `window_length` seconds. Inside it the player may succeed
## (`succeed()`); a window that runs out, or `fail_now()`, fails. Either result is reported once per
## cycle and only drives a temporary effect until the next cycle: the loop itself never changes.
## Node-free so it can be tested alone; the owner calls `tick(delta)` every physics frame.

signal cycle_started
signal window_opened
signal window_closed(succeeded: bool)
## Only with `hold_at_window`: the clock reached `window_at` and waits for `open_window()`.
signal window_due

var cycle: float = 10.0
var window_at: float = 5.0
var window_length: float = 2.0
## Seconds into the current cycle.
var time: float = 0.0
var running: bool = true
## The window opens only when the owner calls `open_window()` (the boss must first get somewhere or
## finish a move); until then the clock waits at `window_at`.
var hold_at_window: bool = false

var _open: bool = false
var _resolved: bool = false
var _last_result: int = -1
var _due_sent: bool = false


func _init(cycle_seconds: float = 10.0, at_seconds: float = 5.0, length_seconds: float = 2.0) -> void:
	cycle = maxf(cycle_seconds, 0.1)
	window_at = clampf(at_seconds, 0.0, cycle)
	window_length = maxf(length_seconds, 0.0)


## Advances the clock: opens the window, closes it as failed when it runs out, wraps the cycle.
func tick(delta: float) -> void:
	if not running:
		return
	time += delta
	if not _open and not _resolved and time >= window_at:
		if hold_at_window:
			time = window_at
			if not _due_sent:
				_due_sent = true
				window_due.emit()
			return
		_open_now()
	if _open and time >= window_at + window_length:
		_close(false)
	if time >= cycle:
		time -= cycle
		_open = false
		_resolved = false
		_due_sent = false
		cycle_started.emit()


## Opens the window now (the boss is in place). Before `window_at` the clock jumps ahead to it.
func open_window() -> bool:
	if _open or _resolved:
		return false
	time = window_at
	_open_now()
	return true


func is_waiting() -> bool:
	return hold_at_window and _due_sent and not _open and not _resolved


## The player did it in time. False when no window is open (too early or already resolved).
func succeed() -> bool:
	if not _open:
		return false
	_close(true)
	return true


## Ends the open window as a failure now (for example the boss finished loading the furnace).
func fail_now() -> void:
	if _open:
		_close(false)


## Starts over from second 0 (new phase, fight restarted).
func restart() -> void:
	time = 0.0
	_open = false
	_resolved = false
	_due_sent = false
	running = true


func is_window_open() -> bool:
	return _open


func is_resolved() -> bool:
	return _resolved


## 1 = the last window succeeded, 0 = it failed, -1 = none closed yet.
func last_result() -> int:
	return _last_result


## 0..1 through the cycle (HUD clock).
func progress() -> float:
	return clampf(time / cycle, 0.0, 1.0)


## Seconds left in the open window, 0 when closed.
func window_left() -> float:
	return maxf(window_at + window_length - time, 0.0) if _open else 0.0


func _open_now() -> void:
	_open = true
	window_opened.emit()


func _close(succeeded: bool) -> void:
	_open = false
	_resolved = true
	_last_result = 1 if succeeded else 0
	window_closed.emit(succeeded)
