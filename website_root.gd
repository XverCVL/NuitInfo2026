extends Control

func _on_action_button_pressed() -> void:
	# Opens an external link in a new browser tab
	OS.shell_open("https://godotengine.org")
