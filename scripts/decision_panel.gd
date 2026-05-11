extends CanvasLayer

@onready var turn_manager = get_node("../TurnManager")
@onready var overlay: ColorRect = %Overlay
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %DecisionTitle
@onready var description_label: Label = %DecisionDescription
@onready var options_box: VBoxContainer = %OptionsBox
@onready var result_label: Label = %ResultLabel

var current_decision: Dictionary = {}
var resolved: bool = false

func _ready() -> void:
	overlay.visible = false
	panel.visible = false
	if turn_manager:
		turn_manager.decision_required.connect(show_decision)

func show_decision(decision: Dictionary) -> void:
	current_decision = decision
	resolved = false
	title_label.text = decision.get("title", "Decisao")
	description_label.text = decision.get("description", "")
	result_label.text = ""

	for child in options_box.get_children():
		child.queue_free()

	var options: Array = decision.get("options", [])
	for index in range(options.size()):
		var option: Dictionary = options[index]
		var button := Button.new()
		button.text = _format_option_text(option, index)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 48)
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(_choose_option.bind(index))
		options_box.add_child(button)

	overlay.visible = true
	panel.visible = true

func _choose_option(index: int) -> void:
	if resolved:
		return

	resolved = true
	var options: Array = current_decision.get("options", [])
	var option: Dictionary = options[index] if index < options.size() else {}
	result_label.text = option.get("flavor", "")
	description_label.text = "Consequencia"

	for child in options_box.get_children():
		if child is Button:
			child.disabled = true

	if turn_manager:
		turn_manager.resolve_decision(index, current_decision)

	await get_tree().create_timer(2.6).timeout
	panel.visible = false
	overlay.visible = false
	current_decision = {}
	resolved = false

func _format_option_text(option: Dictionary, index: int) -> String:
	var option_text: String = option.get("text", "Opcao %d" % (index + 1))
	var hint: String = option.get("hint", "")
	if hint == "":
		return option_text
	return "%s\n%s" % [option_text, hint]
