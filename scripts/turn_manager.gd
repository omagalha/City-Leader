extends Node

signal turn_started(turn: int)
signal decision_required(decision: Dictionary)
signal decision_resolved(option: Dictionary)
signal event_triggered(event: Dictionary)
signal turn_ended(turn: int)
signal speed_changed(new_speed: float)

@onready var game_state = $"../GameState"
@onready var event_system = $"../EventSystem"

const SPEEDS := [0.0, 4.0, 2.0, 1.0]
const SPEED_LABELS := ["Manual", "1x", "2x", "3x"]

var speed_index := 1
var waiting_for_decision := false
var _auto_timer := 0.0
var _decision_cooldown := 0

func _ready() -> void:
	speed_changed.emit(SPEEDS[speed_index])

func _process(delta: float) -> void:
	if waiting_for_decision:
		return
	if game_state and game_state.ended:
		return

	var interval: float = SPEEDS[speed_index]
	if interval <= 0.0:
		return

	_auto_timer += delta
	if _auto_timer >= interval:
		_auto_timer = 0.0
		next_turn()

func next_turn() -> void:
	if waiting_for_decision:
		return
	if game_state and game_state.ended:
		return

	emit_signal("turn_started", game_state.turn + 1)
	game_state.advance_turn()

	var event: Dictionary = event_system.roll_event(game_state)
	if not event.is_empty():
		emit_signal("event_triggered", event)
		game_state.apply_effects(event.get("immediate_effects", {}))

	if _decision_cooldown <= 0:
		var decision: Dictionary = event_system.get_decision(game_state)
		if not decision.is_empty():
			waiting_for_decision = true
			_decision_cooldown = randi_range(2, 4)
			emit_signal("decision_required", decision)
	else:
		_decision_cooldown -= 1

	emit_signal("turn_ended", game_state.turn)

func resolve_decision(option_index: int, decision: Dictionary) -> void:
	if not waiting_for_decision:
		return

	var options: Array = decision.get("options", [])
	var chosen: Dictionary = options[option_index] if option_index >= 0 and option_index < options.size() else {}
	game_state.apply_effects(chosen.get("effects", {}))

	var consequence: String = chosen.get("consequence_event", "")
	if consequence != "":
		event_system.schedule_event(consequence, game_state.turn + randi_range(2, 5))

	emit_signal("decision_resolved", chosen)
	waiting_for_decision = false
	_auto_timer = 0.0

func set_speed_index(index: int) -> void:
	speed_index = clamp(index, 0, SPEEDS.size() - 1)
	_auto_timer = 0.0
	emit_signal("speed_changed", SPEEDS[speed_index])

func cycle_speed() -> void:
	set_speed_index((speed_index + 1) % SPEEDS.size())

func get_speed_label() -> String:
	return SPEED_LABELS[speed_index]

func pause() -> void:
	set_speed_index(0)

func resume() -> void:
	if speed_index == 0:
		set_speed_index(1)

func clear_pending_decision() -> void:
	waiting_for_decision = false
	_auto_timer = 0.0
	_decision_cooldown = 0
