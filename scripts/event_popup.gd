extends CanvasLayer

@export var visual_events_only := true

@onready var turn_manager = get_node("../TurnManager")
@onready var panel: PanelContainer = %Panel
@onready var title_label: Label = %EventTitle
@onready var description_label: Label = %EventDescription

func _ready() -> void:
	panel.visible = false
	if turn_manager:
		turn_manager.event_triggered.connect(show_event)

func show_event(event: Dictionary) -> void:
	if visual_events_only:
		return
	title_label.text = event.get("title", "Evento")
	description_label.text = event.get("description", "")
	panel.visible = true

	await get_tree().create_timer(2.8).timeout
	panel.visible = false
