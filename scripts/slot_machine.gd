extends Button

signal effect_triggered(effect_name: String)

enum Effect {
	RANDOMIZE_BACKGROUND,
	SHUFFLE_SWITCHABLE,
}

@export var trigger_button_path: NodePath
@export var result_label_path: NodePath
@export var slot_panel_path: NodePath
@export var background_path: NodePath
@export var switchable_group: String = "switchable"
@export var spin_duration: float = 0.8
@export var spin_interval: float = 0.08
@export var background_colors: PackedColorArray = PackedColorArray([
	Color(0.11, 0.13, 0.20, 1.0),
	Color(0.18, 0.11, 0.22, 1.0),
	Color(0.10, 0.20, 0.18, 1.0),
	Color(0.22, 0.15, 0.11, 1.0),
	Color(0.14, 0.17, 0.26, 1.0),
])

@onready var trigger_button: BaseButton = get_node_or_null(trigger_button_path) as BaseButton
@onready var result_label: Label = get_node_or_null(result_label_path) as Label
@onready var slot_panel: CanvasItem = get_node_or_null(slot_panel_path) as CanvasItem
@onready var background: CanvasItem = get_node_or_null(background_path) as CanvasItem

var _is_spinning: bool = false
var _last_effect: int = -1

func _ready() -> void:
	randomize()
	if trigger_button != null:
		trigger_button.pressed.connect(start_spin)
	_set_label("Ready to spin")

func start_spin() -> void:
	if _is_spinning:
		return

	_is_spinning = true
	if slot_panel != null:
		slot_panel.visible = true
	if trigger_button != null:
		trigger_button.disabled = true

	var elapsed := 0.0
	var current_roll := _pick_random_effect()

	while elapsed < spin_duration:
		current_roll = _pick_random_effect()
		_set_label("Rolling: %s" % _effect_title(current_roll))
		await get_tree().create_timer(spin_interval).timeout
		elapsed += spin_interval

	var final_effect := _pick_random_effect()
	_last_effect = final_effect
	_apply_effect(final_effect)

	_is_spinning = false
	if trigger_button != null:
		trigger_button.disabled = false

func _pick_random_effect() -> int:
	return randi() % Effect.size()

func _effect_title(effect: int) -> String:
	match effect:
		Effect.RANDOMIZE_BACKGROUND:
			return "Randomize Background"
		Effect.SHUFFLE_SWITCHABLE:
			return "Shuffle Switchable"
		_:
			return "Unknown"

func _apply_effect(effect: int) -> void:
	var title := _effect_title(effect)
	_set_label("Landed: %s" % title)

	match effect:
		Effect.RANDOMIZE_BACKGROUND:
			_randomize_background()
		Effect.SHUFFLE_SWITCHABLE:
			_shuffle_switchable_group()

	effect_triggered.emit(title)

func _randomize_background() -> void:
	if background == null or not is_instance_valid(background):
		return

	if background is ColorRect and background_colors.size() > 0:
		var rect := background as ColorRect
		var next_color := background_colors[randi() % background_colors.size()]
		if next_color.is_equal_approx(rect.color) and background_colors.size() > 1:
			next_color = background_colors[(randi() % (background_colors.size() - 1) + 1)]
		rect.color = next_color
	else:
		background.modulate = Color.from_hsv(randf(), randf_range(0.25, 0.65), randf_range(0.18, 0.45), 1.0)

func _shuffle_switchable_group() -> void:
	var controls: Array[Control] = []
	for node: Node in get_tree().get_nodes_in_group(switchable_group):
		if node is Control:
			var ctrl := node as Control
			if ctrl.is_inside_tree():
				controls.append(ctrl)

	if controls.size() < 2:
		return

	# Capture current global positions before shuffling targets
	var positions: Array[Vector2] = []
	for ctrl: Control in controls:
		positions.append(ctrl.global_position)

	# Derangement / shuffled index assignment so items actually swap places
	var indices: Array[int] = []
	for i: int in range(controls.size()):
		indices.append(i)

	indices.shuffle()
	if controls.size() >= 2:
		var all_same := true
		for i: int in range(controls.size()):
			if indices[i] != i:
				all_same = false
				break
		if all_same:
			var temp := indices[0]
			indices[0] = indices[1]
			indices[1] = temp

	for i: int in range(controls.size()):
		var target_pos := positions[indices[i]]
		# If inside a Container, move sibling order so layout containers reflect the swap;
		# otherwise move global_position directly.
		var parent_node := controls[i].get_parent()
		if parent_node is Container:
			parent_node.move_child(controls[i], indices[i])
		else:
			controls[i].global_position = target_pos

func _set_label(text: String) -> void:
	if result_label != null:
		result_label.text = text
