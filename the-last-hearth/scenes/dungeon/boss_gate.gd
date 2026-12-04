class_name BossGate
extends Node2D
## Warning at the door of the boss room (L4), placed by the mine on the side of the room before it.
## Two braziers flank the doorway; walking up to it (Trigger, a few tiles before the door) shows a
## toast and a low horn once per run. Rotated so +x points into the boss room; the braziers stay upright.

const BRAZIER_OFFSET: float = 40.0

var _warned: bool = false

@onready var _trigger: Area2D = %Trigger
@onready var _left: Sprite2D = %BrazierLeft
@onready var _right: Sprite2D = %BrazierRight


func _ready() -> void:
	_trigger.body_entered.connect(_on_body_entered)
	for brazier: Sprite2D in [_left, _right]:
		brazier.global_rotation = 0.0


func has_warned() -> bool:
	return _warned


func _on_body_entered(body: Node2D) -> void:
	if _warned or not body is Player:
		return
	_warned = true
	EventBus.toast_requested.emit(tr(&"BOSS_WARNING"))
	EventBus.sfx_requested.emit(&"boss_warning")
