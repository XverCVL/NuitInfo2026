extends Button

@export var breakout_scene: PackedScene = preload("res://scenes/breakout.tscn")
@export var target_parent_path: NodePath
@export var hide_when_toggled_again: bool = true

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	if breakout_scene == null:
		return

	var parent_node := _get_target_parent()
	if parent_node == null:
		return

	var instance := parent_node.get_node_or_null("Breakout") as Control
	if instance == null:
		instance = breakout_scene.instantiate() as Control
		instance.name = "Breakout"
		parent_node.add_child(instance)
		_set_breakout_hidden(instance)

	if hide_when_toggled_again and instance.visible:
		_set_breakout_hidden(instance)
	else:
		_set_breakout_visible(instance)

func _get_target_parent() -> Node:
	if not target_parent_path.is_empty():
		var custom_parent := get_node_or_null(target_parent_path)
		if custom_parent != null:
			return custom_parent
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return get_parent()

func _set_breakout_visible(instance: Control) -> void:
	instance.visible = true
	instance.process_mode = Node.PROCESS_MODE_INHERIT

	var ball := _get_breakout_ball(instance)
	if ball != null and ball.has_method("reset_ball"):
		ball.call("reset_ball")

func _set_breakout_hidden(instance: Control) -> void:
	instance.visible = false
	instance.process_mode = Node.PROCESS_MODE_DISABLED

	var ball := _get_breakout_ball(instance)
	if ball != null:
		ball.velocity = Vector2.ZERO

func _get_breakout_ball(instance: Control) -> CharacterBody2D:
	return instance.get_node_or_null("Ball") as CharacterBody2D
