class_name BodyFlakes
extends CPUParticles2D
## Phong cách v2: what a creature sheds all the time. The Hollow flake ash with a few cold sparks
## (their cracks glow cold); the Coal Beetle sheds warm embers. A few particles per body, drawn on
## the art child (ArtSwapper adds it with the v2 art, removes it with v1 / Tạm). Visual only.

enum Kind { HOLLOW_ASH, EMBERS }

const NODE_NAME: StringName = &"BodyFlakes"
const AMOUNT: int = 7

var kind: Kind = Kind.HOLLOW_ASH


static func make(flake_kind: Kind, height: float) -> BodyFlakes:
	var flakes: BodyFlakes = BodyFlakes.new()
	flakes.kind = flake_kind
	flakes.name = NODE_NAME
	flakes.position = Vector2(0, -height * 0.45)
	flakes.emission_rect_extents = Vector2(7, height * 0.3)
	return flakes


func _ready() -> void:
	Vfx.make_unshaded(self)
	add_to_group(&"body_flakes")
	amount = AMOUNT
	lifetime = 1.4
	local_coords = false
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	direction = Vector2.UP
	spread = 35.0
	gravity = Vector2(0, -6)
	initial_velocity_min = 4.0
	initial_velocity_max = 10.0
	scale_amount_min = 1.0
	scale_amount_max = 1.0
	var ramp: Gradient = Gradient.new()
	var main: Color = Vfx.ASH_LIGHT if kind == Kind.HOLLOW_ASH else Vfx.glow(Vfx.FIRE_ORANGE, 1.4)
	var tail: Color = Vfx.glow(Vfx.HOLLOW_GLOW, 1.5) if kind == Kind.HOLLOW_ASH else Vfx.EMBER_RED
	ramp.set_color(0, main)
	ramp.set_color(1, Color(tail, 0.0))
	ramp.add_point(0.6, Color(tail, 0.8))
	color_ramp = ramp
	z_as_relative = true
	z_index = 1
