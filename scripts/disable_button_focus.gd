extends Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_disable_focus_recursive(get_tree().root)
	get_tree().node_added.connect(_on_node_added)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		var viewport := get_viewport()
		if viewport != null:
			var focused := viewport.gui_get_focus_owner()
			if focused is BaseButton:
				focused.release_focus()
				viewport.gui_release_focus()

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).focus_mode = Control.FOCUS_NONE
	_disable_focus_recursive(node)

func _disable_focus_recursive(root: Node) -> void:
	for child: Node in root.get_children():
		if child is BaseButton:
			(child as BaseButton).focus_mode = Control.FOCUS_NONE
		_disable_focus_recursive(child)
