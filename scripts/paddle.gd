extends CharacterBody2D

@export var speed: float = 550.0
@export var margin: float = 16.0
@export var paddle_width: float = 120.0
@export var paddle_height: float = 20.0
@export_range(0.0, 1.0) var x_ratio: float = 0.5
@export_range(0.0, 1.0) var y_ratio: float = 0.88

@onready var visual: ColorRect = $PaddleVisual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	_apply_dimensions()
	_sync_to_viewport(false)
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("ui_left", "ui_right")
	velocity.x = direction * speed
	velocity.y = 0.0

	if direction != 0.0:
		move_and_slide()
		var viewport_size := get_viewport_rect().size
		position.x = _clamp_x(position.x, viewport_size.x)
		x_ratio = _get_ratio_from_x(position.x, viewport_size.x)

func _on_viewport_size_changed() -> void:
	_sync_to_viewport(true)

func _apply_dimensions() -> void:
	visual.size = Vector2(paddle_width, paddle_height)
	visual.position = Vector2(-paddle_width * 0.5, -paddle_height * 0.5)

	if collision_shape.shape is RectangleShape2D:
		(collision_shape.shape as RectangleShape2D).size = Vector2(paddle_width, paddle_height)

func _sync_to_viewport(clamp_x: bool) -> void:
	var viewport_size := get_viewport_rect().size
	var target_x := margin + x_ratio * maxf(0.0, viewport_size.x - 2.0 * margin)
	position.x = _clamp_x(target_x, viewport_size.x) if clamp_x else target_x
	position.y = viewport_size.y * y_ratio

func _get_ratio_from_x(x_pos: float, viewport_width: float) -> float:
	var usable_width := viewport_width - 2.0 * margin
	if usable_width <= 0.0:
		return 0.5
	return clampf((x_pos - margin) / usable_width, 0.0, 1.0)

func _clamp_x(x_pos: float, viewport_width: float) -> float:
	var half_width := paddle_width * 0.5
	var min_x := margin + half_width
	var max_x := maxf(min_x, viewport_width - margin - half_width)
	return clampf(x_pos, min_x, max_x)
