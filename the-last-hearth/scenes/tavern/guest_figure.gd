class_name GuestFigure
extends FolkFigure
## D7: a guest who has eaten. The visit itself is over (gold, affinity and the seat are done with the
## moment the dish is served); this is only the person: stays at the table for a while, ends whatever
## is being said, stands up and walks out of the front door. Gone with the day or the hall.

const LINGER: float = 9.0
## Breath between the last word and getting up.
const LAST_WORD: float = 0.8
const FADE_REACH: float = 14.0

var _stay: float = LINGER


## Takes the place of `person` (a node with a "Sprite"), words over the head included.
static func take_over(person: Node2D, who: StringName, title: StringName, lingers: float = LINGER) -> GuestFigure:
	var from: Sprite2D = person.get_node("Sprite") as Sprite2D
	var figure: GuestFigure = GuestFigure.new()
	figure.id = who
	figure.name_key = title
	figure.name = "%sLeaving" % String(who).to_pascal_case()
	figure.position = person.position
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
	return figure


func _ready() -> void:
	super()
	EventBus.day_changed.connect(func(_day: int) -> void: queue_free())


## Stays at least `seconds` more: somebody is speaking.
func hold(seconds: float) -> void:
	if seconds > 0.0 and not is_walking():
		_stay = maxf(_stay, seconds + LAST_WORD)


func _process(delta: float) -> void:
	if not is_walking():
		_stay -= delta
		if _stay <= 0.0:
			var away: PackedVector2Array = []
			for point: Vector2 in HallRoads.of(self).way_out(global_position):
				away.append(point + position - global_position)
			leave(away)
	super(delta)
	if is_walking():
		modulate.a = clampf(global_position.distance_to(HallRoads.DOOR) / FADE_REACH, 0.0, 1.0)
