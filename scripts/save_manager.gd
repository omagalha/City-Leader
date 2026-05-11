extends Node

signal game_saved
signal game_loaded
signal save_failed(reason: String)
signal load_failed(reason: String)

const SAVE_PATH := "user://savegame.json"

@onready var game_state = $"../GameState"
@onready var turn_manager = $"../TurnManager"
@onready var event_system = $"../EventSystem"

func save_game() -> void:
	var payload := {
		"version": 1,
		"game_state": game_state.get_save_data(),
		"event_system": event_system.get_save_data() if event_system.has_method("get_save_data") else {}
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		emit_signal("save_failed", "Nao foi possivel criar o arquivo de save.")
		return

	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	emit_signal("game_saved")

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		emit_signal("load_failed", "Nenhum save encontrado.")
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		emit_signal("load_failed", "Nao foi possivel abrir o save.")
		return

	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		emit_signal("load_failed", "Save invalido.")
		return

	if turn_manager:
		turn_manager.clear_pending_decision()

	game_state.load_save_data(parsed.get("game_state", {}))
	if event_system and event_system.has_method("load_save_data"):
		event_system.load_save_data(parsed.get("event_system", {}))

	emit_signal("game_loaded")
