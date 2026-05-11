extends CanvasLayer

@onready var game_state = get_tree().get_first_node_in_group("game_state")
@onready var overlay: ColorRect = %Overlay
@onready var panel: PanelContainer = %Panel
@onready var reason_label: Label = %ReasonLabel
@onready var stats_label: Label = %StatsLabel
@onready var restart_button: Button = %RestartButton

func _ready() -> void:
	overlay.visible = false
	panel.visible = false
	restart_button.pressed.connect(_restart)

	if game_state:
		game_state.game_over.connect(show_game_over)

func show_game_over(reason: String) -> void:
	reason_label.text = reason
	stats_label.text = "Sua lideranca durou %d anos e %d turnos. Populacao final: %d. Era alcancada: %s." % [
		game_state.year,
		game_state.turn,
		game_state.population,
		game_state.get_era_name()
	]
	overlay.visible = true
	panel.visible = true

func _restart() -> void:
	get_tree().reload_current_scene()
