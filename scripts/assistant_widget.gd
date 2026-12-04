extends CanvasLayer

enum State { OFF, ALERT, TALK }
enum ScreenCorner { BOTTOM_RIGHT, BOTTOM_LEFT, TOP_RIGHT, TOP_LEFT }

@export_group("Message")
@export_multiline var message: String = "Salut ! Survole les objets pour en savoir plus."
@export var alert_on_enter: bool = true

@export_group("Sprites")
@export var texture_off: Texture2D = preload("res://assets/images/mascotte_off.png")
@export var texture_alert: Texture2D = preload("res://assets/images/mascotte_on.png")
@export var texture_talk: Texture2D = preload("res://assets/images/mascotte_parle.png")

@export_group("Layout")
@export var corner: ScreenCorner = ScreenCorner.TOP_RIGHT
@export var margin: float = 16.0
@export var sprite_scale: float = 3.5
@export var bubble_width: float = 260.0
@export var show_switch: bool = true

var state: State = State.OFF

var _holder: Control
var _sprite: TextureRect
var _bubble: PanelContainer
var _label: Label
var _switch: CheckButton
var _alert_pending: bool = false
var _pulse_tween: Tween
var _bubble_tween: Tween


func _ready() -> void:
	layer = 50
	_build()
	AssistantSettings.alerts_changed.connect(_on_alerts_changed)
	_alert_pending = alert_on_enter
	_refresh_idle_state()
	_layout.call_deferred()


# ---------- API ----------
func set_message(text: String) -> void:
	message = text
	if _label:
		_label.text = text
		if state == State.TALK:
			_show_bubble()

func trigger_alert() -> void:
	_alert_pending = true
	_refresh_idle_state()


# ---------- Construction ----------
func _build() -> void:
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.resized.connect(_layout)
	add_child(_holder)

	_sprite = TextureRect.new()
	_sprite.texture = texture_off
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.mouse_filter = Control.MOUSE_FILTER_STOP
	_sprite.size = texture_off.get_size() * sprite_scale
	_sprite.pivot_offset = _sprite.size / 2.0
	_sprite.mouse_entered.connect(_on_hover_started)
	_sprite.mouse_exited.connect(_on_hover_ended)
	_holder.add_child(_sprite)

	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.95)
	style.border_color = Color(0, 0.6964128, 0.6119042, 1)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	_bubble.add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.text = message
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(bubble_width, 0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(_label)
	_holder.add_child(_bubble)

	_switch = CheckButton.new()
	_switch.text = "Alertes"
	_switch.visible = show_switch
	_switch.button_pressed = AssistantSettings.alerts_enabled
	_switch.toggled.connect(_on_switch_toggled)
	_holder.add_child(_switch)


func _layout() -> void:
	if _holder == null:
		return
	var vp := _holder.size
	var s := _sprite.size
	var right := corner == ScreenCorner.BOTTOM_RIGHT or corner == ScreenCorner.TOP_RIGHT
	var bottom := corner == ScreenCorner.BOTTOM_RIGHT or corner == ScreenCorner.BOTTOM_LEFT

	var sx := vp.x - s.x - margin if right else margin
	var sy := vp.y - s.y - margin if bottom else margin
	_sprite.position = Vector2(sx, sy)

	_switch.reset_size()
	var sw := _switch.size
	_switch.position = Vector2(
		sx + s.x - sw.x if right else sx,
		sy - sw.y - 4.0 if bottom else sy + s.y + 4.0
	)

	_bubble.reset_size()
	var b := _bubble.size
	var bx := sx - b.x - 8.0 if right else sx + s.x + 8.0
	var by := sy + s.y - b.y if bottom else sy
	_bubble.position = Vector2(
		clampf(bx, 0.0, maxf(0.0, vp.x - b.x)),
		clampf(by, 0.0, maxf(0.0, vp.y - b.y))
	)


# ---------- Événements ----------
func _on_hover_started() -> void:
	_alert_pending = false
	_set_state(State.TALK)

func _on_hover_ended() -> void:
	_set_state(State.OFF)

func _on_switch_toggled(pressed: bool) -> void:
	AssistantSettings.alerts_enabled = pressed

func _on_alerts_changed(enabled: bool) -> void:
	if _switch and _switch.button_pressed != enabled:
		_switch.set_pressed_no_signal(enabled)
	if state != State.TALK:
		_refresh_idle_state()


# ---------- États ----------
func _refresh_idle_state() -> void:
	var should_alert := _alert_pending and AssistantSettings.alerts_enabled
	_set_state(State.ALERT if should_alert else State.OFF)

func _set_state(new_state: State) -> void:
	state = new_state
	match state:
		State.OFF:
			_sprite.texture = texture_off
			_stop_pulse()
			_hide_bubble()
		State.ALERT:
			_sprite.texture = texture_alert
			_start_pulse()
			_hide_bubble()
		State.TALK:
			_sprite.texture = texture_talk
			_stop_pulse()
			_show_bubble()

func _start_pulse() -> void:
	_stop_pulse()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_sprite, "scale", Vector2.ONE * 1.12, 0.35) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_pulse() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null
	_sprite.scale = Vector2.ONE

func _show_bubble() -> void:
	_label.text = message
	_bubble.modulate.a = 0.0
	_bubble.show()
	await get_tree().process_frame
	if state != State.TALK:
		return
	_layout()
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble_tween = create_tween()
	_bubble_tween.tween_property(_bubble, "modulate:a", 1.0, 0.15)

func _hide_bubble() -> void:
	if _bubble_tween and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble.hide()
