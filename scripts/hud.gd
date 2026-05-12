extends CanvasLayer

@onready var game_state = get_tree().get_first_node_in_group("game_state")
@onready var turn_manager = get_node("../TurnManager")
@onready var save_manager = get_node("../SaveManager")
@onready var title_label: Label = %TitleLabel
@onready var meta_label: Label = %MetaLabel
@onready var status_label: Label = %StatusLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var era_bar: ProgressBar = %EraProgress
@onready var next_button: Button = %NextTurnButton
@onready var speed_button: Button = %SpeedButton
@onready var save_button: Button = %SaveButton
@onready var load_button: Button = %LoadButton
@onready var build_button: Button = %BuildButton

@onready var population_value: Label = %PopulationValue
@onready var food_bar: ProgressBar = %FoodBar
@onready var water_bar: ProgressBar = %WaterBar
@onready var gold_value: Label = %GoldValue
@onready var happiness_bar: ProgressBar = %HappinessBar
@onready var loyalty_bar: ProgressBar = %LoyaltyBar
@onready var health_bar: ProgressBar = %HealthBar
@onready var history_label: Label = %HistoryLabel

var history: Array[String] = []
var build_panel: PanelContainer
var build_options_box: VBoxContainer
var build_hint_label: Label
var build_option_buttons: Array[Button] = []
var city_renderer

func _ready() -> void:
	next_button.pressed.connect(_on_next_turn_pressed)
	speed_button.pressed.connect(_on_speed_pressed)
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	build_button.toggled.connect(_on_build_toggled)

	if game_state:
		game_state.resources_changed.connect(update)
		game_state.population_changed.connect(func(_new_pop): update())
		game_state.era_changed.connect(_on_era_changed)
		game_state.game_over.connect(_on_game_over)

	if turn_manager:
		turn_manager.decision_required.connect(_on_decision_required)
		turn_manager.decision_resolved.connect(_on_decision_resolved)
		turn_manager.event_triggered.connect(_on_event_triggered)
		turn_manager.speed_changed.connect(_on_speed_changed)
		_update_speed_button()

	city_renderer = get_tree().get_first_node_in_group("city_renderer")
	if city_renderer and city_renderer.has_signal("build_mode_changed"):
		city_renderer.build_mode_changed.connect(_on_build_mode_changed)
	if city_renderer and city_renderer.has_signal("buildable_changed"):
		city_renderer.buildable_changed.connect(_on_buildable_changed)
	_build_construction_panel()

	if save_manager:
		save_manager.game_saved.connect(func(): _add_history("Jogo salvo."))
		save_manager.game_loaded.connect(_on_game_loaded)
		save_manager.save_failed.connect(func(reason): _add_history("Save falhou: %s" % reason))
		save_manager.load_failed.connect(func(reason): _add_history("Load falhou: %s" % reason))

	_add_history("Ano 1: sua lideranca comeca.")
	update()
	_unlock_turn_button()

func update() -> void:
	if not game_state:
		return

	title_label.text = "City Leader"
	meta_label.text = "Ano %d  |  Turno %d  |  Era: %s" % [
		game_state.year,
		game_state.turn,
		game_state.get_era_name()
	]

	population_value.text = str(game_state.population)
	food_bar.max_value = game_state.storage_capacity
	water_bar.max_value = game_state.storage_capacity
	food_bar.value = game_state.food
	water_bar.value = game_state.water
	gold_value.text = "%.0f" % game_state.gold
	happiness_bar.value = game_state.happiness
	loyalty_bar.value = game_state.loyalty
	health_bar.value = game_state.health
	era_bar.value = game_state.get_era_progress() * 100.0

	var next_population := _next_population_goal()
	if next_population > game_state.population:
		objective_label.text = "Objetivo: alcance %d habitantes para avancar" % next_population
	else:
		objective_label.text = "Objetivo: sustente a cidade e sobreviva as crises"

	var flags: Array[String] = []
	if game_state.is_drought:
		flags.append("Seca")
	if game_state.is_flood:
		flags.append("Enchente")
	if game_state.is_plague:
		flags.append("Epidemia")
	var crisis_text := ", ".join(flags) if not flags.is_empty() else "nenhuma"
	var building_text: String = game_state.get_building_summary() if game_state.has_method("get_building_summary") else "nenhuma"
	status_label.text = "Crises: %s | Estruturas: %s" % [crisis_text, building_text]
	_refresh_build_panel()

func _next_population_goal() -> int:
	return int(game_state.POP_TO_NEXT_ERA[game_state.current_era])

func _on_next_turn_pressed() -> void:
	if turn_manager:
		turn_manager.next_turn()
		update()

func _on_speed_pressed() -> void:
	if turn_manager:
		turn_manager.cycle_speed()

func _on_speed_changed(_speed: float) -> void:
	_update_speed_button()
	_unlock_turn_button()

func _update_speed_button() -> void:
	if turn_manager and speed_button:
		speed_button.text = "Vel %s" % turn_manager.get_speed_label()

func _on_save_pressed() -> void:
	if save_manager:
		save_manager.save_game()

func _on_load_pressed() -> void:
	if save_manager:
		save_manager.load_game()

func _on_build_toggled(enabled: bool) -> void:
	if city_renderer and city_renderer.has_method("set_build_mode"):
		city_renderer.set_build_mode(enabled)
	_add_history("Modo construcao %s." % ("ativo" if enabled else "desativado"))

func _on_build_mode_changed(enabled: bool) -> void:
	build_button.set_pressed_no_signal(enabled)
	if build_panel:
		build_panel.visible = enabled
	_refresh_build_panel()

func _on_buildable_changed(_index: int, _data: Dictionary) -> void:
	_refresh_build_panel()

func _on_decision_required(_decision: Dictionary) -> void:
	next_button.disabled = true

func _on_decision_resolved(option: Dictionary) -> void:
	_add_history("Turno %d: %s" % [game_state.turn, option.get("text", "Uma decisao foi tomada.")])
	_unlock_turn_button()

func _on_event_triggered(event: Dictionary) -> void:
	_add_history("Turno %d: %s" % [game_state.turn, event.get("title", "Um evento ocorreu.")])

func _on_era_changed(new_era: String) -> void:
	_add_history("Ano %d: a cidade entra na era %s." % [game_state.year, new_era])
	update()

func _on_game_loaded() -> void:
	_add_history("Jogo carregado.")
	_unlock_turn_button()
	update()

func _unlock_turn_button() -> void:
	if not game_state or not game_state.ended:
		var is_manual: bool = turn_manager != null and turn_manager.speed_index == 0
		next_button.disabled = not is_manual
	update()

func _on_game_over(reason: String) -> void:
	next_button.disabled = true
	status_label.text = "Fim de jogo: %s" % reason
	_add_history("Fim: %s" % reason)

func _add_history(entry: String) -> void:
	history.push_front(entry)
	if history.size() > 4:
		history.pop_back()
	if history_label:
		history_label.text = "\n".join(history)

func _build_construction_panel() -> void:
	build_panel = PanelContainer.new()
	build_panel.name = "ConstructionPanel"
	build_panel.visible = false
	build_panel.anchor_top = 1.0
	build_panel.anchor_bottom = 1.0
	build_panel.offset_left = 14.0
	build_panel.offset_top = -252.0
	build_panel.offset_right = 392.0
	build_panel.offset_bottom = -18.0
	add_child(build_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	build_panel.add_child(margin)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	margin.add_child(rows)

	var title := Label.new()
	title.text = "Construir"
	title.add_theme_font_size_override("font_size", 17)
	rows.add_child(title)

	build_hint_label = Label.new()
	build_hint_label.text = "Escolha uma estrutura e clique no mapa."
	build_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(build_hint_label)

	build_options_box = VBoxContainer.new()
	build_options_box.add_theme_constant_override("separation", 6)
	rows.add_child(build_options_box)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	rows.add_child(footer)

	var cancel_button := Button.new()
	cancel_button.text = "Cancelar"
	cancel_button.custom_minimum_size = Vector2(110, 34)
	cancel_button.pressed.connect(func(): build_button.button_pressed = false)
	footer.add_child(cancel_button)

	var tab_hint := Label.new()
	tab_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_hint.text = "Tab tambem alterna."
	tab_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(tab_hint)

	_populate_build_options()

func _populate_build_options() -> void:
	if not city_renderer or not city_renderer.has_method("get_buildable_options"):
		return

	for child in build_options_box.get_children():
		child.queue_free()
	build_option_buttons.clear()

	var options: Array = city_renderer.get_buildable_options()
	for index in range(options.size()):
		var data: Dictionary = options[index]
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 48)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.expand_icon = false
		button.text = "%s  %s ouro\n%s" % [data.get("name", "Estrutura"), str(int(data.get("gold_cost", 0))), data.get("role", "")]
		if city_renderer.has_method("get_tower_defense_texture"):
			button.icon = city_renderer.get_tower_defense_texture(int(data.get("tile", 0)))
		button.pressed.connect(_on_build_option_pressed.bind(index))
		build_options_box.add_child(button)
		build_option_buttons.append(button)

func _on_build_option_pressed(index: int) -> void:
	if city_renderer and city_renderer.has_method("select_buildable"):
		city_renderer.select_buildable(index)
	if city_renderer and city_renderer.has_method("set_build_mode"):
		city_renderer.set_build_mode(true)

func _refresh_build_panel() -> void:
	if not build_panel or not city_renderer or not city_renderer.has_method("get_buildable_options"):
		return

	var selected_index: int = city_renderer.get_selected_buildable_index() if city_renderer.has_method("get_selected_buildable_index") else 0
	var options: Array = city_renderer.get_buildable_options()
	for index in range(min(build_option_buttons.size(), options.size())):
		var data: Dictionary = options[index]
		var button := build_option_buttons[index]
		var selected: bool = index == selected_index
		var cost: float = float(data.get("gold_cost", 0.0))
		var affordable: bool = game_state == null or game_state.gold >= cost
		button.disabled = not affordable
		button.text = "%s%s  %d ouro\n%s" % [
			"> " if selected else "",
			data.get("name", "Estrutura"),
			int(cost),
			data.get("effect", "")
		]

	if selected_index >= 0 and selected_index < options.size():
		var selected_data: Dictionary = options[selected_index]
		build_hint_label.text = "%s: %s" % [selected_data.get("name", "Estrutura"), selected_data.get("effect", "")]
