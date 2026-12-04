
extends BaseButton

@export_multiline var info_text: String = "Description de cet objet."

@export var world_controller: WorldController


func _ready() -> void:

	pressed.connect(_on_pressed)


func _on_pressed() -> void:

	if world_controller == null:
		push_warning("Aucun WorldController assigné !")
		return

	world_controller.toggle_focus(self, info_text)
