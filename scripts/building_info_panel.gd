extends CanvasLayer

@onready var game_state = get_tree().get_first_node_in_group("game_state")
@onready var city_renderer = get_tree().get_first_node_in_group("city_renderer")
@onready var citizen_manager = get_node_or_null("../CitizenManager")

var panel: PanelContainer
var title_label: Label
var type_label: Label
var effect_label: Label
var occupancy_label: Label
var status_label: Label
var selected_building: Node2D

func _ready() -> void:
	layer = 6
	_build_panel()
	if city_renderer and city_renderer.has_signal("building_selected"):
		city_renderer.building_selected.connect(show_building)

func show_building(building: Node2D) -> void:
	if not is_instance_valid(building):
		return

	selected_building = building
	var building_type := _building_type(building)
	title_label.text = _display_name(building_type)
	type_label.text = "Tipo: %s" % building_type
	effect_label.text = _effect_text(building_type)
	occupancy_label.text = "Ocupacao: %d / %d" % [_occupancy(building), _max_occupancy()]
	status_label.text = "Status: %s" % _status_text(building_type)
	panel.visible = true

func hide_panel() -> void:
	panel.visible = false
	selected_building = null

func _focus_selected() -> void:
	if not selected_building or not is_instance_valid(selected_building):
		return
	var camera = get_tree().get_first_node_in_group("world_camera")
	if camera and camera.has_method("focus_on"):
		camera.focus_on(selected_building.global_position)

func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.name = "BuildingInfoPanel"
	panel.visible = false
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -360.0
	panel.offset_top = 386.0
	panel.offset_right = -18.0
	panel.offset_bottom = 626.0
	add_child(panel)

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

	type_label = Label.new()
	rows.add_child(type_label)

	effect_label = Label.new()
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(effect_label)

	occupancy_label = Label.new()
	rows.add_child(occupancy_label)

	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(status_label)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	rows.add_child(buttons)

	var focus_button := Button.new()
	focus_button.text = "Focar"
	focus_button.custom_minimum_size = Vector2(96, 36)
	focus_button.pressed.connect(_focus_selected)
	buttons.add_child(focus_button)

	var close_button := Button.new()
	close_button.text = "Fechar"
	close_button.custom_minimum_size = Vector2(96, 36)
	close_button.pressed.connect(hide_panel)
	buttons.add_child(close_button)

func _building_type(building: Node2D) -> String:
	if building.has_meta("building_type"):
		return str(building.get_meta("building_type"))
	var parts := building.name.split("_")
	if parts.size() >= 2 and parts[0] == "Player":
		return parts[1]
	return parts[0] if parts.size() > 0 else "Predio"

func _display_name(building_type: String) -> String:
	match building_type:
		"Poco":
			return "Poco"
		"Armazem":
			return "Armazem"
		"Fabrica":
			return "Fabrica"
		"Prefeitura":
			return "Prefeitura"
		_:
			return building_type

func _effect_text(building_type: String) -> String:
	match building_type:
		"Posto":
			return "Efeito: +1.2 saude por turno e reduz dano de epidemia."
		"Torre":
			return "Efeito: +0.8 lealdade por turno e reduz risco de golpe."
		"Base":
			return "Efeito: + comida, agua, ouro e armazenamento."
		"Fazenda":
			return "Efeito: sustenta a producao de comida da cidade."
		"Poco":
			return "Efeito: ponto de agua usado pelos moradores."
		"Mercado":
			return "Efeito: atrai comerciantes e moradores."
		"Armazem":
			return "Efeito: apoio logistico para comida e rotas."
		"Quartel", "Castelo":
			return "Efeito: centro militar e defesa politica."
		"Prefeitura":
			return "Efeito: centro administrativo da cidade."
		_:
			return "Efeito: estrutura urbana da era atual."

func _occupancy(building: Node2D) -> int:
	if citizen_manager and "building_occupants" in citizen_manager:
		return int(citizen_manager.building_occupants.get(building.name, 0))
	return 0

func _max_occupancy() -> int:
	if citizen_manager and "MAX_PER_BUILDING" in citizen_manager:
		return int(citizen_manager.MAX_PER_BUILDING)
	return 3

func _status_text(building_type: String) -> String:
	if not game_state:
		return "normal"
	if game_state.is_flood and building_type in ["Fazenda", "Porto", "Poco"]:
		return "afetado por enchente"
	if game_state.is_drought and building_type in ["Fazenda", "Poco"]:
		return "afetado por seca"
	if game_state.is_plague and building_type in ["Casa", "Cabana", "Mercado", "Posto"]:
		return "zona de risco de epidemia"
	return "normal"
