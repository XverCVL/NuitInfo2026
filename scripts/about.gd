extends Control

@export var breakout_scene: PackedScene = preload("res://scenes/breakout.tscn")
@export var hide_when_toggled_again: bool = true

var _breakout_instance: Control = null

func _ready() -> void:
	var existing := get_node_or_null("Breakout") as Control
	if existing != null:
		_breakout_instance = existing
		_set_breakout_hidden()

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/hub.tscn")

func _on_breakout_button_pressed() -> void:
	_ensure_breakout_instance()
	if _breakout_instance == null:
		return

	if hide_when_toggled_again and _breakout_instance.visible:
		_set_breakout_hidden()
	else:
		_set_breakout_visible()

func _ensure_breakout_instance() -> void:
	if _breakout_instance != null or breakout_scene == null:
		return

	_breakout_instance = breakout_scene.instantiate() as Control
	_breakout_instance.name = "Breakout"
	add_child(_breakout_instance)
	_set_breakout_hidden()

func _set_breakout_visible() -> void:
	_breakout_instance.visible = true
	_breakout_instance.process_mode = Node.PROCESS_MODE_INHERIT

	var ball := _get_breakout_ball()
	if ball != null and ball.has_method("reset_ball"):
		ball.call("reset_ball")

func _set_breakout_hidden() -> void:
	_breakout_instance.visible = false
	_breakout_instance.process_mode = Node.PROCESS_MODE_DISABLED

	var ball := _get_breakout_ball()
	if ball != null:
		ball.velocity = Vector2.ZERO

func _get_breakout_ball() -> CharacterBody2D:
	if _breakout_instance == null:
		return null
	return _breakout_instance.get_node_or_null("Ball") as CharacterBody2D
