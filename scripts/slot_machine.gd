extends Button

signal effect_triggered(effect_name: String)

enum Effect {
	RANDOMIZE_BACKGROUND,
	SHUFFLE_SWITCHABLE,
	INVERT_DESTRUCTIBLE,
}

@export var trigger_button_path: NodePath
@export var result_label_path: NodePath
@export var slot_panel_path: NodePath
@export var background_path: NodePath
@export var switchable_group: String = "switchable"
@export var destructible_group: String = "destructible"
@export var paddle_group: String = "paddle"
@export var spin_duration: float = 0.8
@export var spin_interval: float = 0.08
@export var teleport_scenes: PackedStringArray = PackedStringArray([
	"res://scenes/hub.tscn",
	"res://scenes/about.tscn",
	"res://scenes/blackjack.tscn",
])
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

const _TRACKED_DESTRUCTIBLE_GROUP: String = "_slot_destructible_tracked"

var _is_spinning: bool = false
var _last_effect: int = -1

func _ready() -> void:
	randomize()
	_register_initial_destructibles()
	if trigger_button != null:
		trigger_button.pressed.connect(start_spin)
	_set_label("Ready to spin")

func _register_initial_destructibles() -> void:
	for node: Node in get_tree().get_nodes_in_group(destructible_group):
		if is_instance_valid(node) and not node.is_in_group(_TRACKED_DESTRUCTIBLE_GROUP):
			node.add_to_group(_TRACKED_DESTRUCTIBLE_GROUP)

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
	if trigger_button != null and is_instance_valid(trigger_button):
		trigger_button.disabled = false

func _pick_random_effect() -> int:
	return randi() % Effect.size()

func _effect_title(effect: int) -> String:
	match effect:
		Effect.RANDOMIZE_BACKGROUND:
			return "Randomize Background"
		Effect.SHUFFLE_SWITCHABLE:
			return "Teleport Scene"
		Effect.INVERT_DESTRUCTIBLE:
			return "Invert Destructible"
		_:
			return "Unknown"

func _apply_effect(effect: int) -> void:
	var title := _effect_title(effect)
	_set_label("Landed: %s" % title)

	match effect:
		Effect.RANDOMIZE_BACKGROUND:
			_randomize_background()
		Effect.SHUFFLE_SWITCHABLE:
			_teleport_to_new_scene()
		Effect.INVERT_DESTRUCTIBLE:
			_invert_destructible_objects()

	effect_triggered.emit(title)

func _teleport_to_new_scene() -> void:
	if teleport_scenes.is_empty():
		return

	var current_path := ""
	if get_tree().current_scene != null:
		current_path = get_tree().current_scene.scene_file_path

	var candidates: PackedStringArray = PackedStringArray()
	for scene_path: String in teleport_scenes:
		if scene_path != "" and scene_path != current_path and ResourceLoader.exists(scene_path):
			candidates.append(scene_path)

	if candidates.is_empty():
		for scene_path: String in teleport_scenes:
			if scene_path != "" and ResourceLoader.exists(scene_path):
				candidates.append(scene_path)

	if candidates.is_empty():
		return

	var target_scene := candidates[randi() % candidates.size()]
	var shuffle_state := get_node_or_null("/root/ButtonShuffleState")
	if shuffle_state != null and shuffle_state.has_method("clear_shuffle"):
		shuffle_state.call("clear_shuffle")

	_is_spinning = false
	get_tree().change_scene_to_file(target_scene)

func _invert_destructible_objects() -> void:
	_register_initial_destructibles()
	var targets: Array[Node] = []

	for node: Node in get_tree().get_nodes_in_group(_TRACKED_DESTRUCTIBLE_GROUP):
		if is_instance_valid(node) and node.is_inside_tree() and not targets.has(node):
			targets.append(node)

	for node: Node in get_tree().get_nodes_in_group(destructible_group):
		if is_instance_valid(node) and node.is_inside_tree() and not targets.has(node):
			node.add_to_group(_TRACKED_DESTRUCTIBLE_GROUP)
			targets.append(node)

	for paddle: Node in get_tree().get_nodes_in_group(paddle_group):
		if is_instance_valid(paddle) and paddle.is_inside_tree() and not targets.has(paddle):
			targets.append(paddle)

	for node: Node in targets:
		var next_state := not _is_node_destructible(node)
		_set_node_destructible(node, next_state)

func _is_node_destructible(node: Node) -> bool:
	if "destructible" in node:
		return bool(node.get("destructible"))
	return node.is_in_group(destructible_group)

func _set_node_destructible(node: Node, make_destructible: bool) -> void:
	if "destructible" in node:
		node.set("destructible", make_destructible)

	if make_destructible:
		if not node.is_in_group(destructible_group):
			node.add_to_group(destructible_group)
	elif node.is_in_group(destructible_group):
		node.remove_from_group(destructible_group)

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

func _set_label(text: String) -> void:
	if result_label != null:
		result_label.text = text
