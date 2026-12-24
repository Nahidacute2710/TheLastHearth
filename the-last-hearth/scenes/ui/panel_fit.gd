class_name PanelFit
extends Node
## Keeps a panel inside the 640×360 screen whatever the language or text (D1 part A). `wrap` puts
## the panel's growing part (its list or text) in a scroll box; every frame the panel is open the
## box takes the height it needs, or what is left on the screen, and then scrolls: mouse wheel,
## focus (keyboard and d-pad), and the right stick. When nothing in the box can take the focus,
## up / down scroll it too.

## Empty space kept above and below the frame (px).
const SCREEN_MARGIN: float = 8.0
const MIN_HEIGHT: float = 48.0
const SCROLL_SPEED: float = 220.0
const STICK_DEADZONE: float = 0.3
const BAR_WIDTH: int = 10

var panel: Control = null
var frame: Control = null
var scroll: ScrollContainer = null
var content: Control = null

var _scroll_value: float = 0.0


## Wraps `content_node` (already inside `frame_node`) in a scroll box and keeps `frame_node` on screen.
static func wrap(panel_node: Control, frame_node: Control, content_node: Control) -> PanelFit:
	var parent: Node = content_node.get_parent()
	var box: ScrollContainer = parent as ScrollContainer
	if box == null:
		var index: int = content_node.get_index()
		var unique: bool = content_node.unique_name_in_owner
		var holder: Node = content_node.owner
		box = ScrollContainer.new()
		box.name = "FitScroll"
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content_node.owner = null
		parent.remove_child(content_node)
		parent.add_child(box)
		parent.move_child(box, index)
		box.add_child(content_node)
		content_node.owner = holder
		content_node.unique_name_in_owner = unique
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.follow_focus = true
	box.size_flags_vertical = Control.SIZE_FILL
	content_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fit: PanelFit = PanelFit.new()
	fit.name = "PanelFit"
	fit.panel = panel_node
	fit.frame = frame_node
	fit.scroll = box
	fit.content = content_node
	panel_node.add_child(fit)
	return fit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if not panel.is_visible_in_tree():
		_scroll_value = 0.0
		return
	fit()
	_scroll_by_input(delta)


## True when the content is taller than its box.
func is_scrolling() -> bool:
	return content.get_combined_minimum_size().y > scroll.custom_minimum_size.y + 0.5


func fit() -> void:
	var needed: float = content.get_combined_minimum_size().y
	var rest: float = frame.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
	var room: float = panel.get_viewport_rect().size.y - SCREEN_MARGIN * 2.0 - rest
	var height: float = minf(needed, maxf(room, MIN_HEIGHT))
	if not is_equal_approx(scroll.custom_minimum_size.y, height):
		scroll.custom_minimum_size.y = height


func _scroll_by_input(delta: float) -> void:
	if not is_scrolling():
		return
	var amount: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(amount) < STICK_DEADZONE:
		amount = 0.0
	if amount == 0.0 and not _has_focusable(content):
		amount = Input.get_axis(&"ui_up", &"ui_down")
	if amount == 0.0:
		_scroll_value = float(scroll.scroll_vertical)
		return
	_scroll_value = clampf(_scroll_value + amount * SCROLL_SPEED * delta, 0.0, maxf(content.size.y - scroll.size.y, 0.0))
	scroll.scroll_vertical = roundi(_scroll_value)


static func _has_focusable(node: Node) -> bool:
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control != null and control.visible and control.focus_mode == Control.FOCUS_ALL:
			return true
		if _has_focusable(child):
			return true
	return false
