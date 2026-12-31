extends FolkFigure
## D3: Dorrin beside Maeve: comes when she comes, leaves when she has eaten (D7: beside her,
## out of the door). She does the talking.

const BEHIND_HER: float = 0.6

@export var wife_path: NodePath

var _wife: CanvasItem = null


func _init() -> void:
	id = &"dorrin"
	name_key = &"CUSTOMER_DORRIN_NAME"


func _ready() -> void:
	super()
	_wife = get_node(wife_path) as CanvasItem
	_wife.visibility_changed.connect(_follow)
	_follow()


func _follow() -> void:
	if visible and not _wife.visible and GameState.is_customer_served_today(&"maeve"):
		GuestFigure.take_over(self, id, name_key, GuestFigure.LINGER + BEHIND_HER)
	visible = _wife.visible
