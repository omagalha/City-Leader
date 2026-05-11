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

func _ready() -> void:
	next_button.pressed.connect(_on_next_turn_pressed)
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

	var city_renderer = get_tree().get_first_node_in_group("city_renderer")
	if city_renderer and city_renderer.has_signal("build_mode_changed"):
		city_renderer.build_mode_changed.connect(_on_build_mode_changed)

	if save_manager:
		save_manager.game_saved.connect(func(): _add_history("Jogo salvo."))
		save_manager.game_loaded.connect(_on_game_loaded)
		save_manager.save_failed.connect(func(reason): _add_history("Save falhou: %s" % reason))
		save_manager.load_failed.connect(func(reason): _add_history("Load falhou: %s" % reason))

	_add_history("Ano 1: sua lideranca comeca.")
	update()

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

func _next_population_goal() -> int:
	return int(game_state.POP_TO_NEXT_ERA[game_state.current_era])

func _on_next_turn_pressed() -> void:
	if turn_manager:
		turn_manager.next_turn()
		update()

func _on_save_pressed() -> void:
	if save_manager:
		save_manager.save_game()

func _on_load_pressed() -> void:
	if save_manager:
		save_manager.load_game()

func _on_build_toggled(enabled: bool) -> void:
	var city_renderer = get_tree().get_first_node_in_group("city_renderer")
	if city_renderer and city_renderer.has_method("set_build_mode"):
		city_renderer.set_build_mode(enabled)
	_add_history("Modo construcao %s." % ("ativo" if enabled else "desativado"))

func _on_build_mode_changed(enabled: bool) -> void:
	build_button.set_pressed_no_signal(enabled)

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
	next_button.disabled = game_state.ended
	_add_history("Jogo carregado.")
	update()

func _unlock_turn_button() -> void:
	if not game_state or not game_state.ended:
		next_button.disabled = false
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
