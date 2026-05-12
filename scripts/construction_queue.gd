extends Node
class_name ConstructionQueue

signal all_constructed

const DELAY_BETWEEN_BUILDINGS := 1.8
const BuildingConstructionScript = preload("res://scripts/building_construction.gd")

@onready var city_renderer = get_tree().get_first_node_in_group("city_renderer")

var _queue: Array[Dictionary] = []
var _building := false
var _delay_timer := 0.0

func _process(delta: float) -> void:
	if _queue.is_empty() or _building:
		return

	_delay_timer -= delta
	if _delay_timer <= 0.0:
		_start_next()

func enqueue_era_buildings(era: String, layout: Array) -> void:
	for entry in layout:
		_queue.append({
			"era": era,
			"type": entry["type"],
			"pos": entry["pos"],
		})
	_delay_timer = min(_delay_timer, 0.3)

func clear() -> void:
	_queue.clear()
	_building = false
	_delay_timer = 0.0

func _start_next() -> void:
	if _queue.is_empty():
		emit_signal("all_constructed")
		return

	var entry: Dictionary = _queue.pop_front()
	_building = true
	_delay_timer = DELAY_BETWEEN_BUILDINGS

	if not city_renderer:
		_building = false
		return

	var label: String = entry["type"]
	var building_node: Node2D = city_renderer._make_kenney_building(label)
	var building_id := "%s_%s" % [label, str(entry["pos"])]
	building_node.name = building_id
	building_node.set_meta("footprint", Vector2i(2, 2))

	var construction: Node2D = BuildingConstructionScript.new()
	construction.position = entry["pos"]
	construction.z_index = 5
	city_renderer.buildings_root.add_child(construction)
	construction.setup(building_node, label)
	construction.construction_complete.connect(
		func(_node: Node2D):
			_on_construction_done(construction, building_node)
	)

func _on_construction_done(construction: Node2D, building_node: Node2D) -> void:
	if not city_renderer:
		_building = false
		return

	construction.remove_child(building_node)
	city_renderer.buildings_root.add_child(building_node)
	building_node.position = construction.position
	building_node.scale = Vector2.ONE
	building_node.modulate = Color.WHITE
	building_node.visible = true

	if city_renderer.has_method("register_completed_building"):
		city_renderer.register_completed_building(building_node)
	elif not city_renderer.buildings.has(building_node):
		city_renderer.buildings.append(building_node)
		city_renderer._occupy_building_node(building_node)

	construction.queue_free()
	_building = false
	_delay_timer = DELAY_BETWEEN_BUILDINGS
