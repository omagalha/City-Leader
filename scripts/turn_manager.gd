extends Node

signal turn_started(turn: int)
signal decision_required(decision: Dictionary)
signal event_triggered(event: Dictionary)
signal turn_ended(turn: int)
signal decision_resolved(option: Dictionary)
signal quiet_turn(summary: String)

@onready var game_state = $"../GameState"
@onready var event_system = $"../EventSystem"

var waiting_for_decision: bool = false
var current_decision: Dictionary = {}
var turns_per_second: float = 0.0
var auto_timer: float = 0.0
var last_decision_turn: int = -3
var quiet_summaries := [
	"A cidade segue seu ritmo. Pequenos problemas ficam para outro dia.",
	"Os trabalhadores mantem as rotinas, e a cidade respira sem grandes novidades.",
	"Conselheiros observam os recursos, mas nenhuma decisao urgente chega a mesa.",
	"O povo fala baixo nas ruas. Por enquanto, nada exige sua mao direta."
]

func _process(delta: float) -> void:
	if turns_per_second > 0.0 and not waiting_for_decision and not game_state.ended:
		auto_timer += delta
		if auto_timer >= (1.0 / turns_per_second):
			auto_timer = 0.0
			next_turn()

func next_turn() -> void:
	if waiting_for_decision or game_state.ended:
		return

	emit_signal("turn_started", game_state.turn + 1)
	game_state.advance_turn()

	var event: Dictionary = event_system.roll_event(game_state)
	if not event.is_empty():
		emit_signal("event_triggered", event)
		game_state.apply_effects(event.get("immediate_effects", {}))

	var should_ask_decision := _should_request_decision()
	var decision: Dictionary = event_system.get_decision(game_state) if should_ask_decision else {}
	if not decision.is_empty():
		waiting_for_decision = true
		current_decision = decision
		last_decision_turn = game_state.turn
		emit_signal("decision_required", decision)
	elif event.is_empty():
		emit_signal("quiet_turn", quiet_summaries.pick_random())

	emit_signal("turn_ended", game_state.turn)

func resolve_decision(option_index: int, decision: Dictionary = {}) -> void:
	if not waiting_for_decision:
		return

	var resolved_decision := decision if not decision.is_empty() else current_decision
	var options: Array = resolved_decision.get("options", [])
	if option_index >= 0 and option_index < options.size():
		var chosen: Dictionary = options[option_index]
		game_state.apply_effects(chosen.get("effects", {}))
		emit_signal("decision_resolved", chosen)

		var consequence: String = chosen.get("consequence_event", "")
		if consequence != "":
			event_system.schedule_event(consequence, game_state.turn + randi_range(2, 5))

	waiting_for_decision = false
	current_decision = {}

func set_game_speed(speed: float) -> void:
	turns_per_second = speed
	auto_timer = 0.0

func clear_pending_decision() -> void:
	waiting_for_decision = false
	current_decision = {}
	auto_timer = 0.0

func _should_request_decision() -> bool:
	if game_state.turn <= 1:
		return true
	if game_state.turn - last_decision_turn < 3:
		return false
	if game_state.is_drought or game_state.is_plague or game_state.is_flood:
		return true
	return game_state.turn % 3 == 0
