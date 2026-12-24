class_name RiteArena
extends Node2D
## C6.4: the ritual hall of the Hollow Celebrant: four furnaces around the hall, four name
## pillars on the rite circle, close enough to run between (NamePillar, the ones of the counting rhyme on the same floor), and the
## guide lines of each loop. Built by the boss on its first frame.

const TRAIL: Color = Color(1.0, 0.7, 0.25, 0.8)

var furnaces: Array[RiteFurnace] = []
var pillars: Array[NamePillar] = []
## Dotted line from `guide_from` to `guide_to` (who walks where), off when either is null.
var guide_from: Node2D = null
var guide_to: Node2D = null

var _time: float = 0.0


func _ready() -> void:
	z_index = 1
	Vfx.make_unshaded(self)


func build(rect: Rect2) -> void:
	var center: Vector2 = rect.get_center()
	for i: int in 4:
		var furnace: RiteFurnace = RiteFurnace.new()
		furnace.symbol = i
		furnace.name = "Furnace_%s" % NamePillar.NAMES[i]
		get_parent().add_child(furnace)
		furnace.global_position = center + ([Vector2(0, -66), Vector2(104, 0), Vector2(0, 66), Vector2(-104, 0)] as Array[Vector2])[i]
		furnaces.append(furnace)
		var pillar: NamePillar = NamePillar.create(i)
		get_parent().add_child(pillar)
		pillar.global_position = center + ([Vector2(-58, -38), Vector2(58, -38), Vector2(58, 46), Vector2(-58, 46)] as Array[Vector2])[i]
		pillars.append(pillar)


func lit() -> Array[RiteFurnace]:
	return furnaces.filter(func(f: RiteFurnace) -> bool: return f.is_lit)


func put_out_all() -> void:
	for furnace: RiteFurnace in furnaces:
		furnace.light(false)


## True inside the round of a burning furnace.
func in_firelight(at: Vector2) -> bool:
	for furnace: RiteFurnace in furnaces:
		if furnace.is_lit and furnace.global_position.distance_to(at) <= RiteFurnace.LIGHT_RADIUS:
			return true
	return false


func guide(from: Node2D, to: Node2D) -> void:
	guide_from = from
	guide_to = to
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if guide_from != null:
		queue_redraw()


func _draw() -> void:
	if guide_from == null or guide_to == null or not is_instance_valid(guide_from) or not is_instance_valid(guide_to):
		return
	var from: Vector2 = to_local(guide_from.global_position)
	var to: Vector2 = to_local(guide_to.global_position)
	var length: float = from.distance_to(to)
	var at: float = fmod(_time * 30.0, 10.0)
	while at < length:
		draw_circle(from.move_toward(to, at), 1.5, TRAIL)
		at += 10.0
