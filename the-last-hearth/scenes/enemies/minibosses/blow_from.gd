class_name BlowFrom
extends Node2D
## Where a blow comes from when that is not where its owner stands (D1): the chain jerked back from
## behind Maren. A guard has to face it; a parry of it still answers to the owner.

var owner_enemy: Enemy = null


static func at(enemy: Enemy, spot: Vector2, seconds: float = 0.6) -> BlowFrom:
	var blow: BlowFrom = BlowFrom.new()
	blow.owner_enemy = enemy
	enemy.get_parent().add_child(blow)
	blow.global_position = spot
	blow.get_tree().create_timer(seconds, false).timeout.connect(blow.queue_free)
	return blow


## PlayerGuard calls it on a parry.
func reflect(by: Node2D, _facing: Vector2, _damage: int) -> void:
	if owner_enemy != null and is_instance_valid(owner_enemy) and by is Player:
		owner_enemy.on_parried(by as Player, PlayerGuard.PARRY_CRACK, PlayerGuard.PARRY_STAGGER)
