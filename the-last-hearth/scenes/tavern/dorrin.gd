extends FolkFigure
## D3: Dorrin beside Maeve: comes when she comes, leaves when she has eaten (D7: beside her,
## out of the door). She does the talking.

const BEHIND_HER: float = 0.6

@export var wife_path: NodePath

var _wife: CanvasItem = null


var _visit: GuestVisit = null


func _init() -> void:
	super()
	id = &"dorrin"
	name_key = &"CUSTOMER_DORRIN_NAME"


func _ready() -> void:
	seated = true
	super()
	_visit = GuestVisit.follow(self, sprite())
	EventBus.day_changed.connect(_come_along.unbind(1))
	_wife = get_node(wife_path) as CanvasItem
	_wife.visibility_changed.connect(_follow)
	visible = _wife.visible  # the hall is still being built, and the day may be yesterday's: no farewell


func _follow() -> void:
	if visible and not _wife.visible and GameState.is_customer_served_today(&"maeve"):
		GuestFigure.take_over(self, id, name_key, GuestFigure.LINGER + BEHIND_HER)
	visible = _wife.visible


## D7: a step behind her through the door.
func _come_along() -> void:
	_follow()
	if visible and is_inside_tree():
		_visit.come_in(get_tree().get_nodes_in_group(&"tavern_customers").find(_wife))
		_visit.lag(BEHIND_HER)


func is_walking() -> bool:
	return _visit != null and _visit.is_walking()


func speak(seconds: float) -> void:
	_visit.speak(seconds)


## GuestVisit moves him about.
func _walk(_delta: float) -> void:
	pass


func _pose() -> void:
	pass
