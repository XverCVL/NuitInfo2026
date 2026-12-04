extends Button

signal effect_triggered(effect_name: String)

enum SlotOutcome {
	TELEPORT,
	BACKGROUND_FILTER,
	TOGGLE_DESTRUCTIBLE,
}

@export_group("Sprites & UI")
@export var sprite_1: Sprite2D
@export var sprite_2: Sprite2D
@export var sprite_3: Sprite2D
@export var result_label: Label
@export var background: CanvasItem # Ton TextureRect dans front_room_2

@export_group("3 Images & Effets")
## Associe chaque image (index 0, 1, 2) à son effet :
## 0 -> Téléportation | 1 -> Filtre background | 2 -> Inverse "destructible"
@export var slot_textures: Array[Texture2D] = []
## Délai en secondes entre l'affichage des sprites et l'effet
@export_range(0.0, 10.0, 0.1) var effect_delay: float = 1.0

@export_group("Paramètres des effets")
@export var teleport_scenes: PackedStringArray = [
	"res://scenes/hub.tscn",
	"res://scenes/blackjack.tscn",
	"res://scenes/back_room_1.tscn",
	"res://scenes/front_room_1.tscn",
	"res://scenes/left_room_1.tscn",
	"res://scenes/right_room_1.tscn",
	"res://scenes/right_room_2.tscn",
	"res://scenes/left_room_2.tscn",
	"res://scenes/front_room_2.tscn",
	"res://scenes/hub2.tscn",
	"res://scenes/slot_machine_ui.tscn"
]
@export var background_filters: Array[Color] = [
	Color(0.55, 0.75, 1.0, 1.0),  # Bleu froid
	Color(1.0, 0.55, 0.65, 1.0),  # Rouge / rose
	Color(0.65, 1.0, 0.75, 1.0),  # Vert
	Color(1.0, 0.85, 0.45, 1.0),  # Ambré
	Color(1.0, 1.0, 1.0, 1.0),    # Normal (aucun filtre)
]
@export var destructible_group: String = "destructible"

var _is_busy: bool = false

func _ready() -> void:
	randomize()
	pressed.connect(_on_button_pressed)
	_set_label("Prêt")

func _on_button_pressed() -> void:
	if _is_busy:
		return

	if slot_textures.is_empty():
		push_warning("Aucune image configurée dans slot_textures.")
		return

	_is_busy = true
	disabled = true

	# 1. Choisir une image parmi la liste (0, 1 ou 2)
	var chosen_index := randi() % mini(slot_textures.size(), 3)
	var chosen_texture := slot_textures[chosen_index]

	# 2. Remplacer les 3 sprites par cette image
	_apply_texture_to_sprites(chosen_texture)

	# 3. Attendre avant d'appliquer l'effet
	if effect_delay > 0.0:
		await _wait_before_effect(chosen_index, effect_delay)
		if not is_inside_tree():
			return

	# 4. Appliquer l'effet correspondant
	_trigger_outcome(chosen_index)

	# Si on ne s'est pas téléporté (changement de scène), on réactive le bouton
	if is_inside_tree() and chosen_index != SlotOutcome.TELEPORT:
		_is_busy = false
		disabled = false

func _wait_before_effect(index: int, duration: float) -> void:
	var preview_name := _outcome_preview_name(index)
	var remaining := duration
	var step := 0.1

	while remaining > 0.0:
		if not is_inside_tree():
			return
		_set_label("%s dans %.1fs..." % [preview_name, remaining])
		var wait_time := minf(step, remaining)
		await get_tree().create_timer(wait_time).timeout
		remaining -= wait_time

func _outcome_preview_name(index: int) -> String:
	match index:
		SlotOutcome.TELEPORT:
			return "Téléportation"
		SlotOutcome.BACKGROUND_FILTER:
			return "Filtre background"
		SlotOutcome.TOGGLE_DESTRUCTIBLE:
			return "Inversion destructible"
		_:
			return "Effet"

func _apply_texture_to_sprites(tex: Texture2D) -> void:
	for s: Sprite2D in [sprite_1, sprite_2, sprite_3]:
		if s != null and is_instance_valid(s):
			s.texture = tex

func _trigger_outcome(index: int) -> void:
	match index:
		SlotOutcome.TELEPORT:
			_set_label("Effet : Téléportation !")
			effect_triggered.emit("teleport")
			_teleport_random_scene()

		SlotOutcome.BACKGROUND_FILTER:
			_set_label("Effet : Filtre Background !")
			_apply_background_filter()
			effect_triggered.emit("background_filter")

		SlotOutcome.TOGGLE_DESTRUCTIBLE:
			var count := _invert_destructible_property()
			_set_label("Effet : Destructible inversé (%d)" % count)
			effect_triggered.emit("toggle_destructible")

		_:
			_set_label("Effet inconnu")

func _teleport_random_scene() -> void:
	if teleport_scenes.is_empty():
		return

	var current_scene_path := ""
	if get_tree().current_scene != null:
		current_scene_path = get_tree().current_scene.scene_file_path

	var valid_scenes: PackedStringArray = []
	for path: String in teleport_scenes:
		if path != "" and path != current_scene_path and ResourceLoader.exists(path):
			valid_scenes.append(path)

	# Secours : autorise la scène courante si c'est la seule valide
	if valid_scenes.is_empty():
		for path: String in teleport_scenes:
			if path != "" and ResourceLoader.exists(path):
				valid_scenes.append(path)

	if valid_scenes.is_empty():
		return

	var target_scene := valid_scenes[randi() % valid_scenes.size()]
	var shuffle_state := get_node_or_null("/root/ButtonShuffleState")
	if shuffle_state != null and shuffle_state.has_method("clear_shuffle"):
		shuffle_state.call("clear_shuffle")

	get_tree().change_scene_to_file(target_scene)

func _apply_background_filter() -> void:
	if background == null or not is_instance_valid(background):
		return

	if background_filters.is_empty():
		background.modulate = Color.from_hsv(randf(), 0.45, 0.85, 1.0)
		return

	var next_color := background_filters[randi() % background_filters.size()]
	if background_filters.size() > 1 and next_color.is_equal_approx(background.modulate):
		var idx := (background_filters.find(next_color) + 1) % background_filters.size()
		next_color = background_filters[idx]

	background.modulate = next_color

func _invert_destructible_property() -> int:
	var touched: Array[Node] = []
	var candidates: Array[Node] = []

	# Récupère les nœuds du groupe configuré + ceux qui ont la propriété "destructible"
	for node: Node in get_tree().get_nodes_in_group(destructible_group):
		if is_instance_valid(node) and not candidates.has(node):
			candidates.append(node)

	if get_tree().current_scene != null:
		_collect_nodes_with_destructible(get_tree().current_scene, candidates)

	for node: Node in candidates:
		if not is_instance_valid(node) or touched.has(node):
			continue
		if "destructible" in node:
			var current_val := bool(node.get("destructible"))
			node.set("destructible", not current_val)
			touched.append(node)

	return touched.size()

func _collect_nodes_with_destructible(root: Node, out_list: Array[Node]) -> void:
	for child: Node in root.get_children():
		if is_instance_valid(child) and "destructible" in child and not out_list.has(child):
			out_list.append(child)
		_collect_nodes_with_destructible(child, out_list)

func _set_label(text: String) -> void:
	if result_label != null and is_instance_valid(result_label):
		result_label.text = text
