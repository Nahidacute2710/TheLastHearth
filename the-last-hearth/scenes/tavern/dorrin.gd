extends FolkFigure
## D3: Dorrin beside Maeve: comes when she comes, leaves when she has eaten. She does the talking.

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
	visible = _wife.visible
