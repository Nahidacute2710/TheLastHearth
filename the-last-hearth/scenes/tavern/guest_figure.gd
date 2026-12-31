class_name GuestFigure
extends FolkFigure
## D7: a guest who has eaten. The visit itself is over (gold, affinity and the seat are done with the
## moment the dish is served); this is only the person: stays at the table for a while, ends whatever
## is being said, stands up and walks out of the front door. Gone with the day or the hall.
## Served on the way in, they go to the seat first. The dish is on the table while they eat.

const LINGER: float = 9.0
## Breath between the last word and getting up.
const LAST_WORD: float = 0.8
const FADE_REACH: float = 14.0
const SPEED: float = 56.0
## The last part of the stay the bowl is empty.
const DONE_BEFORE: float = 2.2
## Between setting it down and the first spoon.
const LOOKS_AT_IT: float = 0.8

var _stay: float = LINGER
var _seat: Vector2 = Vector2.ZERO
var _dish: TableDish = null
var _dish_wanted: Array = []
var _eats_in: float = LOOKS_AT_IT


## Takes the place of `person` (a node with a "Sprite"), words over the head included.
static func take_over(person: Node2D, who: StringName, title: StringName, lingers: float = LINGER) -> GuestFigure:
	var from: Sprite2D = person.get_node("Sprite") as Sprite2D
	var figure: GuestFigure = GuestFigure.new()
	figure.id = who
	figure.name_key = title
	figure.name = "%sLeaving" % String(who).to_pascal_case()
	figure.position = person.position
	var visit: GuestVisit = GuestVisit.of(person)
	figure._seat = visit.seat if visit != null else person.position
	figure.seated = figure._seat.is_equal_approx(person.position)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = from.get_meta(ArtSwapper.META_PLACEHOLDER, from.texture) as Texture2D
	sprite.position = from.position
	sprite.offset = from.offset
	sprite.flip_h = from.flip_h
	if from.has_meta(ArtSwapper.META_FRAMES):
		sprite.set_meta(ArtSwapper.META_FRAMES, from.get_meta(ArtSwapper.META_FRAMES))
	figure.add_child(sprite)
	figure._stay = lingers
	person.get_parent().add_child(figure)
	figure.hold(WorldText.hand_over(person, figure))
	if not figure.seated:
		figure.go(figure.get_parent().to_global(figure._seat), figure.sprite().flip_h, true)
	return figure


## Puts `dish` down beside them, `spot` from the seat, or as soon as they sit.
func have(dish: ItemData, spot: Vector2, lift: float) -> void:
	_dish_wanted = [dish, spot, lift]
	_put_down()


func _put_down() -> void:
	if _dish_wanted.is_empty() or not seated:
		return
	_dish = TableDish.serve(get_parent(), _dish_wanted[0], _seat + (_dish_wanted[1] as Vector2), _dish_wanted[2])
	_dish_wanted = []
	EventBus.sfx_requested.emit(&"plate_set")


## The plate in front of them, or null.
func get_dish() -> TableDish:
	return _dish if is_instance_valid(_dish) else null


func _ready() -> void:
	super()
	EventBus.day_changed.connect(func(_day: int) -> void: queue_free())


## Stays at least `seconds` more: somebody is speaking.
func hold(seconds: float) -> void:
	if seconds > 0.0 and not is_leaving():
		_stay = maxf(_stay, seconds + LAST_WORD)


func _process(delta: float) -> void:
	super(delta)
	if is_leaving():
		modulate.a = clampf(global_position.distance_to(HallRoads.DOOR) / FADE_REACH, 0.0, 1.0)
		return
	if is_walking():
		return
	_put_down()
	_eats_in -= delta
	_stay -= delta
	if _stay <= DONE_BEFORE and get_dish() != null and _dish.state == TableDish.State.HOT:
		_dish.finish()
	if _stay <= 0.0:
		leave(HallRoads.DOOR_INSIDE, [HallRoads.DOOR])


func _sitting_pose() -> StringName:
	return FolkPose.EAT if _eats_in <= 0.0 and get_dish() != null and _dish.state == TableDish.State.HOT else FolkPose.SIT


func _walk_speed() -> float:
	return SPEED
