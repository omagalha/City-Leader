extends Node

const CrisisMarkerScript = preload("res://scripts/crisis_marker.gd")

@onready var turn_manager = $"../TurnManager"
@onready var game_state = $"../GameState"
@onready var city_renderer = get_tree().get_first_node_in_group("city_renderer")

var markers_root: Node2D
var active_markers: Array[Node2D] = []
var selected_marker: Node2D

var panel_layer: CanvasLayer
var panel: PanelContainer
var title_label: Label
var description_label: Label
var action_box: VBoxContainer

func _ready() -> void:
	markers_root = Node2D.new()
	markers_root.name = "CrisisMarkers"
	markers_root.z_index = 120
	var world := get_node_or_null("../World")
	if world:
		world.add_child(markers_root)
	else:
		add_child(markers_root)

	_build_panel()

	if turn_manager:
		turn_manager.event_triggered.connect(_on_event_triggered)
	if game_state:
		game_state.resources_changed.connect(_sync_persistent_crises)

func _on_event_triggered(event: Dictionary) -> void:
	var crisis_type := _crisis_type_for_event(event)
	if crisis_type == "none":
		return
	_spawn_marker(event, crisis_type)

func _sync_persistent_crises() -> void:
	if not game_state:
		return
	if not game_state.is_flood:
		_remove_markers_by_type("flood")
	if not game_state.is_drought:
		_remove_markers_by_type("drought")
	if not game_state.is_plague:
		_remove_markers_by_type("plague")

func _spawn_marker(event: Dictionary, crisis_type: String) -> void:
	if not markers_root:
		return

	var marker = CrisisMarkerScript.new()
	marker.setup(event, crisis_type)
	marker.position = _position_for_event(event, crisis_type)
	marker.selected.connect(_on_marker_selected)
	markers_root.add_child(marker)
	active_markers.append(marker)

	var camera = get_tree().get_first_node_in_group("world_camera")
	if camera and camera.has_method("focus_on") and crisis_type in ["fire", "flood", "plague"]:
		camera.focus_on(marker.global_position)

func _position_for_event(event: Dictionary, crisis_type: String) -> Vector2:
	if city_renderer and city_renderer.has_method("get_crisis_position"):
		return city_renderer.get_crisis_position(crisis_type, event.get("id", ""))
	return Vector2(randf_range(-240.0, 240.0), randf_range(-120.0, 100.0))

func _on_marker_selected(marker: Node2D) -> void:
	selected_marker = marker
	_show_panel(marker.event, marker.crisis_type)

func _show_panel(event: Dictionary, crisis_type: String) -> void:
	title_label.text = event.get("title", "Crise")
	description_label.text = event.get("description", "")

	for child in action_box.get_children():
		child.queue_free()

	for action in _actions_for_crisis(crisis_type):
		var button := Button.new()
		button.text = action["text"]
		button.custom_minimum_size = Vector2(0, 42)
		button.pressed.connect(_apply_action.bind(action))
		action_box.add_child(button)

	panel.visible = true

func _apply_action(action: Dictionary) -> void:
	if game_state:
		game_state.apply_effects(action.get("effects", {}))
	if selected_marker and is_instance_valid(selected_marker):
		active_markers.erase(selected_marker)
		selected_marker.resolve_and_remove()
	selected_marker = null
	panel.visible = false

func _actions_for_crisis(crisis_type: String) -> Array[Dictionary]:
	match crisis_type:
		"fire":
			return [
				{"text": "Mobilizar brigada (-35 ouro, +8 felicidade)", "effects": {"gold": -35, "happiness": 8}},
				{"text": "Evacuar bairro (-10 felicidade, +6 saude)", "effects": {"happiness": -10, "health": 6}},
			]
		"flood":
			return [
				{"text": "Mutirao de drenagem (-40 ouro, encerra enchente)", "effects": {"gold": -40, "flood": false, "food": 15, "happiness": 8}},
				{"text": "Distribuir suprimentos (-25 ouro, +20 comida)", "effects": {"gold": -25, "food": 20, "happiness": 5}},
			]
		"plague":
			return [
				{"text": "Montar enfermaria (-45 ouro, encerra epidemia)", "effects": {"gold": -45, "plague": false, "health": 18}},
				{"text": "Isolar doentes (-8 felicidade, +12 saude)", "effects": {"happiness": -8, "health": 12}},
			]
		"drought":
			return [
				{"text": "Racionar agua (+30 agua, -8 felicidade)", "effects": {"water": 30, "happiness": -8}},
				{"text": "Abrir pocos emergenciais (-35 ouro, encerra seca)", "effects": {"gold": -35, "drought": false, "water": 45}},
			]
		"bandit":
			return [
				{"text": "Enviar guardas (-30 ouro, +10 lealdade)", "effects": {"gold": -30, "loyalty": 10}},
				{"text": "Negociar reparacao (+10 felicidade)", "effects": {"happiness": 10}},
			]
		"coup":
			return [
				{"text": "Discurso publico (+18 lealdade, -20 ouro)", "effects": {"loyalty": 18, "gold": -20}},
				{"text": "Reorganizar guarda (+10 lealdade, -5 felicidade)", "effects": {"loyalty": 10, "happiness": -5}},
			]
		_:
			return [
				{"text": "Registrar acontecimento", "effects": {"happiness": 2}},
			]

func _remove_markers_by_type(crisis_type: String) -> void:
	for marker in active_markers.duplicate():
		if is_instance_valid(marker) and marker.crisis_type == crisis_type:
			active_markers.erase(marker)
			marker.resolve_and_remove()

func _crisis_type_for_event(event: Dictionary) -> String:
	var event_id: String = event.get("id", "")
	var effects: Dictionary = event.get("immediate_effects", {})
	if event_id.contains("fire"):
		return "fire"
	if event_id.contains("flood") or bool(effects.get("flood", false)):
		return "flood" if bool(effects.get("flood", true)) else "none"
	if event_id.contains("plague") or bool(effects.get("plague", false)):
		return "plague" if bool(effects.get("plague", true)) else "none"
	if event_id.contains("drought") or bool(effects.get("drought", false)):
		return "drought" if bool(effects.get("drought", true)) else "none"
	if event_id.contains("bandit"):
		return "bandit"
	if event_id.contains("coup"):
		return "coup"
	if effects.has("happiness") and float(effects["happiness"]) > 0:
		return "positive"
	return "generic"

func _build_panel() -> void:
	panel_layer = CanvasLayer.new()
	panel_layer.layer = 5
	add_child(panel_layer)

	panel = PanelContainer.new()
	panel.visible = false
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -346.0
	panel.offset_top = 138.0
	panel.offset_right = -18.0
	panel.offset_bottom = 372.0
	panel_layer.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	margin.add_child(rows)

	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 18)
	rows.add_child(title_label)

	description_label = Label.new()
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(description_label)

	action_box = VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 6)
	rows.add_child(action_box)

	var close_button := Button.new()
	close_button.text = "Observar por enquanto"
	close_button.pressed.connect(func(): panel.visible = false)
	rows.add_child(close_button)
