extends Node

var events_data: Array = []
var decisions_data: Array = []
var recent_events: Array[String] = []
var scheduled_events: Dictionary = {}

func _ready() -> void:
	randomize()
	events_data = _load_json_array("res://data/events.json")
	decisions_data = _load_json_array("res://data/decisions.json")

func _load_json_array(path: String) -> Array:
	if not FileAccess.file_exists(path):
		push_warning("Arquivo nao encontrado: %s" % path)
		return []

	var file := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		return parsed

	push_warning("JSON invalido em: %s" % path)
	return []

func roll_event(state) -> Dictionary:
	if scheduled_events.has(state.turn):
		var event_id: String = scheduled_events[state.turn]
		scheduled_events.erase(state.turn)
		return _find_event_by_id(event_id)

	var valid := events_data.filter(func(event): return _event_is_valid(event, state) and not recent_events.has(event.get("id", "")))
	if valid.is_empty():
		return {}

	var total_weight := 0.0
	for event in valid:
		total_weight += float(event.get("weight", 1.0))

	var roll := randf() * total_weight
	var cumulative := 0.0
	for event in valid:
		cumulative += float(event.get("weight", 1.0))
		if roll <= cumulative:
			var event_id: String = event.get("id", "")
			if event_id != "":
				recent_events.append(event_id)
				if recent_events.size() > 5:
					recent_events.pop_front()
			return event

	return {}

func get_decision(state) -> Dictionary:
	var era_name: String = state.get_era_name()
	var valid := decisions_data.filter(func(decision):
		var eras: Array = decision.get("eras", [])
		return eras.is_empty() or eras.has(era_name)
	)

	if valid.is_empty():
		return {}

	return valid.pick_random()

func _event_is_valid(event: Dictionary, state) -> bool:
	var min_era: String = event.get("min_era", "")
	if min_era != "":
		var era_order := ["Tribo", "Aldeia", "Vila", "Cidade", "Reino", "Metropole"]
		if era_order.find(state.get_era_name()) < era_order.find(min_era):
			return false

	var conditions: Dictionary = event.get("conditions", {})
	if conditions.has("min_population") and state.population < int(conditions["min_population"]):
		return false
	if conditions.has("max_happiness") and state.happiness > float(conditions["max_happiness"]):
		return false
	if conditions.has("min_happiness") and state.happiness < float(conditions["min_happiness"]):
		return false
	if conditions.has("requires_drought") and state.is_drought != bool(conditions["requires_drought"]):
		return false
	if conditions.has("requires_flood") and state.is_flood != bool(conditions["requires_flood"]):
		return false
	if conditions.has("requires_plague") and state.is_plague != bool(conditions["requires_plague"]):
		return false

	return randf() < float(event.get("probability", 0.1))

func _find_event_by_id(event_id: String) -> Dictionary:
	for event in events_data:
		if event.get("id", "") == event_id:
			return event
	return {}

func schedule_event(event_id: String, on_turn: int) -> void:
	scheduled_events[on_turn] = event_id

func get_save_data() -> Dictionary:
	return {
		"recent_events": recent_events,
		"scheduled_events": scheduled_events
	}

func load_save_data(data: Dictionary) -> void:
	recent_events.clear()
	for event_id in data.get("recent_events", []):
		recent_events.append(str(event_id))

	scheduled_events.clear()
	var saved_scheduled: Dictionary = data.get("scheduled_events", {})
	for key in saved_scheduled.keys():
		scheduled_events[int(key)] = str(saved_scheduled[key])
