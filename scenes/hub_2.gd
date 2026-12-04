extends Control


func _on_front_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/front_room_2.tscn")

func _on_back_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/back_room_2.tscn")

func _on_left_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/left_room_2.tscn")

func _on_right_room_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/right_room_2.tscn")

func _on_elevator_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/hub.tscn")
