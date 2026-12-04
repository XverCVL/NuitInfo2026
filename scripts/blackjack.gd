extends Control

@export var back_scene_path: String = "res://scenes/main.tscn"
@export var card_size: Vector2 = Vector2(64, 96)

@onready var back_button: BaseButton = get_node_or_null("TopBar/BackButton") as BaseButton
@onready var hit_button: BaseButton = get_node_or_null("ControlsBar/HitButton") as BaseButton
@onready var stand_button: BaseButton = get_node_or_null("ControlsBar/StandButton") as BaseButton
@onready var play_again_button: BaseButton = get_node_or_null("ControlsBar/PlayAgainButton") as BaseButton

@onready var status_label: Label = get_node_or_null("TopBar/StatusLabel") as Label
@onready var dealer_label: Label = get_node_or_null("DealerArea/DealerLabel") as Label
@onready var player_label: Label = get_node_or_null("PlayerArea/PlayerLabel") as Label

@onready var dealer_cards_container: Control = _find_cards_container("DealerArea")
@onready var player_cards_container: Control = _find_cards_container("PlayerArea")

const RANKS: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const CARDS_DIR: String = "res://assets/images/cards"
const BACK_CARD_PATH: String = "res://assets/images/cards/back.png"

var _deck: Array[Dictionary] = []
var _player_hand: Array[Dictionary] = []
var _dealer_hand: Array[Dictionary] = []
var _player_turn: bool = true
var _round_over: bool = false

func _ready() -> void:
	randomize()
	_configure_buttons()
	_connect_signals()
	start_new_game()

func _find_cards_container(area_name: String) -> Control:
	var box := get_node_or_null("%s/%sCardBox" % [area_name, area_name.replace("Area", "")]) as Control
	if box != null:
		return box
	return get_node_or_null(area_name) as Control

func _configure_buttons() -> void:
	for btn: BaseButton in [back_button, hit_button, stand_button, play_again_button]:
		if btn != null:
			btn.focus_mode = Control.FOCUS_NONE
			btn.pressed.connect(func() -> void:
				btn.release_focus()
				get_viewport().gui_release_focus()
			)

func _connect_signals() -> void:
	if back_button != null and not back_button.pressed.is_connected(_on_back_button_pressed):
		back_button.pressed.connect(_on_back_button_pressed)
	if hit_button != null and not hit_button.pressed.is_connected(_on_hit_pressed):
		hit_button.pressed.connect(_on_hit_pressed)
	if stand_button != null and not stand_button.pressed.is_connected(_on_stand_pressed):
		stand_button.pressed.connect(_on_stand_pressed)
	if play_again_button != null and not play_again_button.pressed.is_connected(start_new_game):
		play_again_button.pressed.connect(start_new_game)

func _on_back_button_pressed() -> void:
	if ResourceLoader.exists(back_scene_path):
		get_tree().change_scene_to_file(back_scene_path)

func start_new_game() -> void:
	_deck = _build_shuffled_deck()
	_player_hand.clear()
	_dealer_hand.clear()
	_player_turn = true
	_round_over = false

	_player_hand.append(_draw_card())
	_dealer_hand.append(_draw_card())
	_player_hand.append(_draw_card())
	_dealer_hand.append(_draw_card())

	if _hand_value(_player_hand) == 21:
		_finish_round_by_blackjack_check()
		return

	_set_action_buttons_enabled(true)
	if play_again_button != null:
		play_again_button.visible = false

	_set_status("Your turn")
	_refresh_ui(true)

func _on_hit_pressed() -> void:
	if not _player_turn or _round_over:
		return

	_player_hand.append(_draw_card())
	var p_val := _hand_value(_player_hand)
	_refresh_ui(true)

	if p_val > 21:
		_end_game("Bust! You went over 21. Dealer wins.")
	elif p_val == 21:
		_on_stand_pressed()

func _on_stand_pressed() -> void:
	if not _player_turn or _round_over:
		return

	_player_turn = false
	_set_action_buttons_enabled(false)
	_refresh_ui(false)
	_play_dealer_turn()

func _play_dealer_turn() -> void:
	while _hand_value(_dealer_hand) < 17:
		_dealer_hand.append(_draw_card())
		_refresh_ui(false)

	var p_val := _hand_value(_player_hand)
	var d_val := _hand_value(_dealer_hand)

	if d_val > 21:
		_end_game("Dealer busts with %d! You win!" % d_val)
	elif p_val > d_val:
		_end_game("You win! (%d vs %d)" % [p_val, d_val])
	elif d_val > p_val:
		_end_game("Dealer wins. (%d vs %d)" % [d_val, p_val])
	else:
		_end_game("tie at %d." % p_val)

func _finish_round_by_blackjack_check() -> void:
	var p_val := _hand_value(_player_hand)
	var d_val := _hand_value(_dealer_hand)
	_refresh_ui(false)
	if p_val == 21 and d_val == 21:
		_end_game("Double Blackjack! Tie.")
	elif p_val == 21:
		_end_game("Blackjack! You win!")
	else:
		_end_game("Dealer has Blackjack. Dealer wins.")

func _end_game(message: String) -> void:
	_player_turn = false
	_round_over = true
	_set_action_buttons_enabled(false)
	if play_again_button != null:
		play_again_button.visible = true
	_set_status(message)
	_refresh_ui(false)

func _card_value(rank: String) -> int:
	if rank == "A":
		return 11
	if rank in ["K", "Q", "J", "10"]:
		return 10
	return int(rank)

func _rank_texture_path(rank: String) -> String:
	var file_stem := "R" if rank == "K" else rank
	return "%s/%s.png" % [CARDS_DIR, file_stem]

func _load_card_texture(rank: String) -> Texture2D:
	var path := _rank_texture_path(rank)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _build_shuffled_deck() -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for _copy: int in range(4):
		for rank: String in RANKS:
			cards.append({
				"rank": rank,
				"value": _card_value(rank),
				"texture": _load_card_texture(rank)
			})
	cards.shuffle()
	return cards

func _draw_card() -> Dictionary:
	if _deck.is_empty():
		_deck = _build_shuffled_deck()
	return _deck.pop_back()

func _hand_value(hand: Array[Dictionary]) -> int:
	var total := 0
	var aces := 0
	for card: Dictionary in hand:
		var rank: String = card["rank"]
		if rank == "A":
			total += 11
			aces += 1
		elif rank in ["K", "Q", "J", "10"]:
			total += 10
		else:
			total += int(rank)

	while total > 21 and aces > 0:
		total -= 10
		aces -= 1

	return total

func _refresh_ui(hide_dealer_hole_card: bool) -> void:
	var p_val := _hand_value(_player_hand)
	if player_label != null:
		player_label.text = "Player: %d" % p_val
	_render_hand_images(player_cards_container, _player_hand, false)

	if hide_dealer_hole_card and _dealer_hand.size() >= 2:
		if dealer_label != null:
			dealer_label.text = "Dealer: ?"
		var visible_and_back: Array[Dictionary] = [
			_dealer_hand[0],
			{"rank": "BACK", "texture": load(BACK_CARD_PATH) as Texture2D}
		]
		_render_hand_images(dealer_cards_container, visible_and_back, false)
	else:
		var d_val := _hand_value(_dealer_hand)
		if dealer_label != null:
			dealer_label.text = "Dealer: %d" % d_val
		_render_hand_images(dealer_cards_container, _dealer_hand, false)

func _render_hand_images(container: Control, hand: Array[Dictionary], _unused: bool) -> void:
	if container == null:
		return

	for child: Node in container.get_children():
		child.queue_free()

	for card: Dictionary in hand:
		var tex: Texture2D = card.get("texture") as Texture2D
		if tex == null and card.has("rank"):
			tex = _load_card_texture(str(card["rank"]))

		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = card_size
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		container.add_child(rect)

func _set_action_buttons_enabled(enabled: bool) -> void:
	if hit_button != null:
		hit_button.disabled = not enabled
		hit_button.visible = enabled
	if stand_button != null:
		stand_button.disabled = not enabled
		stand_button.visible = enabled

func _set_status(msg: String) -> void:
	if status_label != null:
		status_label.text = msg
