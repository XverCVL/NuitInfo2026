extends CharacterBody2D

@export var destructible_groups: PackedStringArray = ["destructible"]
@export var bounce_on_protected: bool = true
@export var respawn_delay: float = 5.0
@export var destroy_permanently: bool = false
@export var respawn_paddle: bool = true

@export var speed: float = 440.0
@export var radius: float = 9.0:
	set(value):
		radius = maxf(2.0, value)
		if is_node_ready():
			_apply_size()

@export var ball_color: Color = Color(1.0, 0.9, 0.3, 1.0):
	set(value):
		ball_color = value
		if visual != null:
			visual.queue_redraw()

@export var margin: float = 16.0
@export var paddle_path: NodePath = NodePath("../Paddle")

@onready var visual: Node2D = $BallVisual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var paddle: CharacterBody2D = get_node_or_null(paddle_path)

var _direction: Vector2 = Vector2(0.35, -1.0).normalized()
var _pending_respawns: Dictionary = {}
var _saved_collision_layers: Dictionary = {}
var _saved_collision_masks: Dictionary = {}

func _ready() -> void:
	visual.draw.connect(_on_visual_draw)
	_apply_size()
	reset_ball()
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func _on_visual_draw() -> void:
	visual.draw_circle(Vector2.ZERO, radius, ball_color, true, -1.0, false)

func _physics_process(delta: float) -> void:
	var viewport_size := get_viewport_rect().size
	velocity = _direction * speed

	var collision := move_and_collide(velocity * delta)
	if collision:
		_handle_collision(collision)

	_check_viewport_bounds(viewport_size)
	_check_destructible_items()

func reset_ball() -> void:
	var viewport_size := get_viewport_rect().size
	var start_x := paddle.position.x if (paddle != null and is_instance_valid(paddle)) else viewport_size.x * 0.5
	var start_y := paddle.position.y - 40.0 if (paddle != null and is_instance_valid(paddle) and paddle.position.y > 60.0) else viewport_size.y * 0.5
	position = Vector2(start_x, start_y)

	var launch_x := randf_range(-0.45, 0.45)
	_direction = Vector2(launch_x, -1.0).normalized()

func _on_viewport_size_changed() -> void:
	var viewport_size := get_viewport_rect().size
	position.x = clampf(position.x, margin + radius, maxf(margin + radius, viewport_size.x - margin - radius))
	position.y = clampf(position.y, margin + radius, maxf(margin + radius, viewport_size.y - radius * 2.0))

func _apply_size() -> void:
	if collision_shape.shape is CircleShape2D:
		(collision_shape.shape as CircleShape2D).radius = radius
	if visual != null:
		visual.queue_redraw()

func _handle_collision(collision: KinematicCollision2D) -> void:
	var collider := collision.get_collider()
	if collider == paddle and paddle != null and is_instance_valid(paddle):
		if _is_node_destructible(paddle):
			_destroy_destructible_node(paddle)
			return

		var paddle_half_w := 60.0
		if "paddle_width" in paddle:
			paddle_half_w = paddle.paddle_width * 0.5

		var hit_offset := clampf((position.x - paddle.position.x) / maxf(1.0, paddle_half_w), -1.0, 1.0)
		_direction = Vector2(hit_offset * 0.85, -1.0).normalized()
		position.y = paddle.position.y - _get_paddle_half_height() - radius - 1.0
	else:
		_direction = _direction.bounce(collision.get_normal()).normalized()
		if collider is Node and _is_node_destructible(collider as Node):
			_destroy_destructible_node(collider as Node)

func _check_viewport_bounds(viewport_size: Vector2) -> void:
	var min_x := margin + radius
	var max_x := maxf(min_x, viewport_size.x - margin - radius)
	var min_y := margin + radius

	if position.x <= min_x:
		position.x = min_x
		_direction.x = absf(_direction.x)
	elif position.x >= max_x:
		position.x = max_x
		_direction.x = -absf(_direction.x)

	if position.y <= min_y:
		position.y = min_y
		_direction.y = absf(_direction.y)
	elif position.y > viewport_size.y + radius * 2.0:
		reset_ball()

func _get_paddle_half_height() -> float:
	if paddle != null and is_instance_valid(paddle) and "paddle_height" in paddle:
		return paddle.paddle_height * 0.5
	return 10.0

func _check_destructible_items() -> void:
	for group_name: String in destructible_groups:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			if node is Control:
				var ctrl := node as Control
				if not ctrl.is_inside_tree() or not ctrl.visible:
					continue
				if _hit_control(ctrl, true):
					return

	if bounce_on_protected:
		for node: Node in get_tree().get_nodes_in_group("indestructible_ui"):
			if node is Control:
				var ctrl := node as Control
				if ctrl.is_inside_tree() and ctrl.visible:
					_hit_control(ctrl, false)

func _hit_control(ctrl: Control, can_destroy: bool) -> bool:
	var rect := ctrl.get_global_rect()
	var closest_point := Vector2(
		clampf(global_position.x, rect.position.x, rect.end.x),
		clampf(global_position.y, rect.position.y, rect.end.y)
	)
	var delta_vec := global_position - closest_point

	if delta_vec.length_squared() <= radius * radius:
		var normal := delta_vec.normalized() if delta_vec.length_squared() > 0.0001 else Vector2.DOWN
		_direction = _direction.bounce(normal).normalized()
		global_position = closest_point + normal * (radius + 1.0)

		if can_destroy:
			_schedule_respawn(ctrl)
		return true

	return false

func _schedule_respawn(ctrl: Control) -> void:
	var ctrl_id := ctrl.get_instance_id()
	if _pending_respawns.has(ctrl_id):
		return

	_pending_respawns[ctrl_id] = ctrl
	ctrl.visible = false
	if ctrl is BaseButton:
		(ctrl as BaseButton).disabled = true

	var timer := get_tree().create_timer(maxf(0.05, respawn_delay))
	timer.timeout.connect(_on_respawn_timeout.bind(ctrl_id))

func _on_respawn_timeout(ctrl_id: int) -> void:
	if not _pending_respawns.has(ctrl_id):
		return

	var ctrl: Control = _pending_respawns[ctrl_id]
	_pending_respawns.erase(ctrl_id)

	if is_instance_valid(ctrl) and ctrl.is_inside_tree():
		ctrl.visible = true
		if ctrl is BaseButton:
			(ctrl as BaseButton).disabled = false

func _is_node_destructible(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	for group_name: String in destructible_groups:
		if node.is_in_group(group_name):
			return true
	if "destructible" in node:
		return bool(node.get("destructible"))
	return false

func _destroy_destructible_node(node: Node) -> void:
	if node is Control:
		_schedule_respawn(node as Control)
		return

	if node == paddle and respawn_paddle:
		_schedule_respawn_node(node)
		return

	if destroy_permanently:
		if node.has_method("try_destroy"):
			node.call("try_destroy")
		else:
			node.queue_free()
	else:
		_schedule_respawn_node(node)

func _schedule_respawn_node(node: Node) -> void:
	var node_id := node.get_instance_id()
	if _pending_respawns.has(node_id):
		return

	_pending_respawns[node_id] = node
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	if node is CollisionObject2D:
		var col_obj := node as CollisionObject2D
		_saved_collision_layers[node_id] = col_obj.collision_layer
		_saved_collision_masks[node_id] = col_obj.collision_mask
		col_obj.set_deferred("collision_layer", 0)
		col_obj.set_deferred("collision_mask", 0)
	node.process_mode = Node.PROCESS_MODE_DISABLED

	var timer := get_tree().create_timer(maxf(0.05, respawn_delay))
	timer.timeout.connect(_on_generic_respawn_timeout.bind(node_id))

func _on_generic_respawn_timeout(node_id: int) -> void:
	if not _pending_respawns.has(node_id):
		return

	var node: Node = _pending_respawns[node_id]
	_pending_respawns.erase(node_id)

	if is_instance_valid(node) and node.is_inside_tree():
		node.process_mode = Node.PROCESS_MODE_INHERIT
		if node is CollisionObject2D:
			var col_obj := node as CollisionObject2D
			if _saved_collision_layers.has(node_id):
				col_obj.set_deferred("collision_layer", _saved_collision_layers[node_id])
				_saved_collision_layers.erase(node_id)
			if _saved_collision_masks.has(node_id):
				col_obj.set_deferred("collision_mask", _saved_collision_masks[node_id])
				_saved_collision_masks.erase(node_id)
		if node is CanvasItem:
			(node as CanvasItem).visible = true
		if "destructible" in node:
			var current_state := bool(node.get("destructible"))
			node.set("destructible", current_state)
		if node == paddle and paddle != null and is_instance_valid(paddle):
			if paddle.has_method("_sync_to_viewport"):
				paddle.call("_sync_to_viewport", true)
