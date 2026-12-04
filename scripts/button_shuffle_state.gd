extends Node

var shuffle_active: bool = false
var global_shuffled_positions: Array[Vector2] = []
var _scene_position_maps: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_apply_to_current_scene")

func apply_shuffle_from_controls(controls: Array[Control], shuffled_positions: Array[Vector2]) -> void:
	if controls.size() < 2 or shuffled_positions.size() != controls.size():
		return

	shuffle_active = true
	global_shuffled_positions = shuffled_positions.duplicate()
	_scene_position_maps.clear()

	var scene_key := _get_scene_key()
	var mapping: Dictionary = {}

	for i: int in range(controls.size()):
		var ctrl := controls[i]
		var target_pos := shuffled_positions[i]
		_apply_position_to_control(ctrl, target_pos)
		mapping[_get_relative_key(ctrl)] = target_pos

	_scene_position_maps[scene_key] = mapping

func clear_shuffle() -> void:
	shuffle_active = false
	global_shuffled_positions.clear()
	_scene_position_maps.clear()

func _on_node_added(_node: Node) -> void:
	if not shuffle_active:
		return
	call_deferred("_apply_to_current_scene")

func _apply_to_current_scene() -> void:
	if not shuffle_active:
		return

	var root := get_tree().current_scene
	if root == null or not is_instance_valid(root):
		return

	var buttons: Array[Control] = []
	_collect_buttons(root, buttons)
	if buttons.size() < 2:
		return

	var scene_key := _get_scene_key()
	if not _scene_position_maps.has(scene_key):
		var positions: Array[Vector2] = []
		if global_shuffled_positions.size() >= buttons.size():
			for i: int in range(buttons.size()):
				positions.append(global_shuffled_positions[i])
		else:
			for btn: Control in buttons:
				positions.append(btn.global_position)
			positions.shuffle()

		var mapping: Dictionary = {}
		for i: int in range(buttons.size()):
			mapping[_get_relative_key(buttons[i])] = positions[i]
		_scene_position_maps[scene_key] = mapping

	var saved_map: Dictionary = _scene_position_maps[scene_key]
	for btn: Control in buttons:
		var key := _get_relative_key(btn)
		if saved_map.has(key):
			_apply_position_to_control(btn, saved_map[key])

func _apply_position_to_control(ctrl: Control, target_pos: Vector2) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	var parent_node := ctrl.get_parent()
	if not (parent_node is Container):
		ctrl.global_position = target_pos

func _collect_buttons(node: Node, out_buttons: Array[Control]) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is BaseButton:
		var ctrl := node as Control
		if ctrl.is_inside_tree() and ctrl.is_visible_in_tree() and not out_buttons.has(ctrl):
			out_buttons.append(ctrl)
	for child: Node in node.get_children():
		_collect_buttons(child, out_buttons)

func _get_scene_key() -> String:
	var root := get_tree().current_scene
	if root != null and root.scene_file_path != "":
		return root.scene_file_path
	return str(root.get_instance_id()) if root != null else "default"

func _get_relative_key(ctrl: Control) -> String:
	var root := get_tree().current_scene
	if root != null and root.is_ancestor_of(ctrl):
		return str(root.get_path_to(ctrl))
	return str(ctrl.get_path())
