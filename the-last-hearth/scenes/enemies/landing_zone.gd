class_name LandingZone
extends Node2D
## D2: where something heavy is about to come down or break out: the exact circle the hit uses, on
## the floor, filling up. The attacker makes it, moves it, and calls `done()` when it has landed or
## was stopped (a warning never outlives its move).

var radius: float = 30.0
## False while it still follows Maren (thin ring), true once the place is fixed.
var sure: bool = false
var ratio: float = 0.0
var owner_enemy: Enemy = null


static func make(who: Enemy, wide: float) -> LandingZone:
	var zone: LandingZone = LandingZone.new()
	zone.owner_enemy = who
	zone.radius = wide
	who.get_parent().add_child(zone)
	zone.global_position = who.global_position
	return zone


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


func track(at: Vector2, filled: float, fixed: bool) -> void:
	global_position = at
	ratio = clampf(filled, 0.0, 1.0)
	if fixed and not sure:
		add_to_group(&"danger_spots")
	sure = fixed
	queue_redraw()


func done() -> void:
	remove_from_group(&"danger_spots")
	queue_free()


func _physics_process(_delta: float) -> void:
	if owner_enemy != null and (not is_instance_valid(owner_enemy) or owner_enemy.is_dead()):
		done()


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(MoveTelegraph.RED, 0.9 if sure else 0.4), 1.0)
	if sure:
		draw_circle(Vector2.ZERO, radius, Color(MoveTelegraph.RED, 0.12))
		draw_circle(Vector2.ZERO, radius * ratio, Color(MoveTelegraph.RED, 0.24))
		WarningPattern.circle(self, Vector2.ZERO, radius)
