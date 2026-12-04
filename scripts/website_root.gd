extends Control

func _on_action_button_pressed() -> void:
	# Opens an external link in a new browser tab
	OS.shell_open("https://godotengine.org")

func _on_about_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/about.tscn")

@export var backgrounds: Array[Texture2D] = []
@onready var bg_rect: TextureRect = $TextureRect

var current_index: int = 0

func _on_background_button_pressed() -> void:
	if backgrounds.is_empty():
		return
	current_index = (current_index + 1) % backgrounds.size()
	bg_rect.texture = backgrounds[current_index]


func _on_front_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/front_room_1.tscn")

func _on_back_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/back_room_1.tscn")

func _on_left_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/left_room_1.tscn")

func _on_right_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/right_room_1.tscn")

func _on_elevator_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/hub2.tscn")
