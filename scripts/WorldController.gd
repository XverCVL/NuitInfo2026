
class_name WorldController
extends Node2D

@export_group("Zoom")
@export_range(1.0, 5.0, 0.1) var focus_scale: float = 2.0
@export var animation_duration: float = 0.5
@export var popup_transition_duration: float = 0.5
@export var instantDisNode:Node;
var popup_tween: Tween

@export_group("Popup")
@export var popup_layer: Control
@export var popup_width: float = 300.0
@export var popup_gap: float = 25.0

var original_position: Vector2
var original_scale: Vector2

var active_button: Control = null
var popup: PanelContainer
var world_tween: Tween

func _ready() -> void:
	original_position = position
	original_scale = scale
func toggle_focus(button: Control, info_text: String) -> void:

	if active_button == button:
		close_focus()
		return

	active_button = button
	_remove_popup()

	_open_popup(button, info_text)

func _set_instant_dis_active(active: bool, keep_node: Node = null) -> void:
	for child in get_children():
		if not is_instance_valid(child):
			continue
		if not active and keep_node != null and (child == keep_node or child.is_ancestor_of(keep_node)):
			child.process_mode = Node.PROCESS_MODE_INHERIT
			_set_subtree_visible(child, true)
			continue

		child.process_mode = (
			Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		)
		_set_subtree_visible(child, active)


func _set_subtree_visible(node: Node, is_vis: bool) -> void:
	if node is CanvasItem:
		node.visible = is_vis
	for subchild in node.get_children():
		_set_subtree_visible(subchild, is_vis)

func _open_popup(button: Control, info_text: String) -> void:
	#les instants dispawn 
	_set_instant_dis_active(false, button)
	
	var viewport_size = get_viewport_rect().size

	# Centre du bouton dans les coordonnées locales de World
	var button_center = to_local(
		button.get_global_transform()
		* (button.size / 2.0)
	)

	# Position du bouton à l'écran
	var button_screen = (
		get_viewport().get_canvas_transform()
		* (global_transform * button_center)
	)

	var button_is_left = button_screen.x < viewport_size.x / 2.0

	# Position souhaitée du bouton après zoom
	var target_screen = Vector2(
		viewport_size.x * (0.72 if button_is_left else 0.28),
		viewport_size.y * 0.5
	)

	var target_scale = Vector2.ONE * focus_scale

	# Position de World nécessaire pour atteindre la cible
	var target_position = (
		to_local(
			get_viewport().get_canvas_transform().affine_inverse()
			* target_screen
		) - button_center * target_scale
	)

	_animate_world(target_position, target_scale)

	_create_popup(info_text)

	await get_tree().process_frame

	if active_button != button:
		return

	popup.reset_size()

	# Fenêtre du côté opposé au bouton
	var popup_x: float
	# Largeur du bouton après zoom
	var button_half_width = button.size.x * focus_scale
	if button_is_left:
		popup_x = target_screen.x - button_half_width - popup.size.x + popup_gap
	else:
		popup_x = target_screen.x + button_half_width - popup_gap

	var popup_y = target_screen.y - popup.size.y / 2.0

	popup.position = Vector2(
		clampf(popup_x, 0.0, maxf(0.0, viewport_size.x - popup.size.x)),
		clampf(popup_y, 0.0, maxf(0.0, viewport_size.y - popup.size.y))
	)
	popup.modulate.a = 0.0
	popup.show()

	var tween = create_tween()
	tween.tween_property(
		popup,
		"modulate:a",
		1.0,
		popup_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func close_focus() -> void:
	#les instants dispawn
	_set_instant_dis_active(true)

	active_button = null
	_remove_popup()

	_animate_world(original_position, original_scale)


func _animate_world(target_position: Vector2, target_scale: Vector2) -> void:

	if world_tween and world_tween.is_running():
		world_tween.kill()

	world_tween = create_tween()
	world_tween.set_parallel(true)
	world_tween.set_trans(Tween.TRANS_CUBIC)
	world_tween.set_ease(Tween.EASE_IN_OUT)

	world_tween.tween_property(
		self, "position", target_position, animation_duration
	)

	world_tween.tween_property(
		self, "scale", target_scale, animation_duration
	)


func _create_popup(info_text: String) -> void:

	if popup_layer == null:
		push_error("PopupLayer non assigné !")
		return

	popup = PanelContainer.new()
	popup.custom_minimum_size = Vector2(popup_width, 0)
	popup.mouse_filter = Control.MOUSE_FILTER_STOP

	var margin = MarginContainer.new()

	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)

	var label = Label.new()
	label.text = info_text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	margin.add_child(label)
	popup.add_child(margin)

	popup_layer.add_child(popup)


func _remove_popup() -> void:
	if popup_tween and popup_tween.is_running():
		popup_tween.kill()
		popup_tween = null

	if not is_instance_valid(popup):
		popup = null
		return

	var old_popup := popup
	popup = null

	old_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE

	popup_tween = create_tween()
	popup_tween.set_parallel(true)
	popup_tween.tween_property(
		old_popup,
		"modulate:a",
		0.0,
		popup_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	# Optionnel : léger glissement vers le bas ou le côté pendant la fermeture
	popup_tween.tween_property(
		old_popup,
		"position:y",
		old_popup.position.y + 12.0,
		popup_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	await popup_tween.finished
	popup_tween = null

	if is_instance_valid(old_popup):
		old_popup.queue_free()

	popup = null
