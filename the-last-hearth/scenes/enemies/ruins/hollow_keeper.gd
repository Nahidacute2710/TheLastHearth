class_name HollowKeeper
extends ShieldGuard
## C6.4: a Hearthkeeper of the Order the Celebrant calls in phase 2. Fights like a Shield Guard who
## lost the shield: the same two spear thrusts, open from every side.


func is_shield_up() -> bool:
	return false


func _notice_target() -> void:
	pass
