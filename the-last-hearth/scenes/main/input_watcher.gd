class_name InputWatcher
extends Node
## Child of Main, runs even while paused (Lô Hoàn Thiện P2):
## - tells InputGlyphs which device was used last and announces a switch on the EventBus;
## - gamepad menus: when a gamepad navigates and no control has focus (a panel that opened without
##   grabbing it, while the tree is paused), focuses the first usable button of the top-most open panel.

const NAV_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if InputGlyphs.note_event(event):
		EventBus.input_device_changed.emit(InputGlyphs.using_gamepad)
	# Only while a menu holds the game (panels pause the tree): in play, A is also "interact".
	if get_tree().paused and GameSettings.is_gamepad(event) and _is_nav(event) \
			and get_viewport().gui_get_focus_owner() == null:
		var target: Control = find_focus_target(get_parent())
		if target != null:
			target.grab_focus()
			get_viewport().set_input_as_handled()


## The first focusable, enabled, visible control of the top-most visible panel under `root`'s
## canvas layers (later layers and later children are on top).
static func find_focus_target(root: Node) -> Control:
	var layers: Array[CanvasLayer] = []
	for child: Node in root.get_children():
		if child is CanvasLayer and (child as CanvasLayer).visible:
			layers.append(child as CanvasLayer)
	layers.sort_custom(func(a: CanvasLayer, b: CanvasLayer) -> bool: return a.layer < b.layer)
	layers.reverse()
	for layer: CanvasLayer in layers:
		var panels: Array[Node] = layer.get_children()
		panels.reverse()
		for panel: Node in panels:
			if panel is Control and (panel as Control).is_visible_in_tree():
				var found: Control = _first_focusable(panel as Control)
				if found != null:
					return found
	return null


static func _first_focusable(control: Control) -> Control:
	if control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree() \
			and not (control is BaseButton and (control as BaseButton).disabled):
		return control
	for child: Node in control.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			var found: Control = _first_focusable(child as Control)
			if found != null:
				return found
	return null


func _is_nav(event: InputEvent) -> bool:
	for action: StringName in NAV_ACTIONS:
		if event.is_action_pressed(action):
			return true
	return false
