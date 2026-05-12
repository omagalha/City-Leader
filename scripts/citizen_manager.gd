extends Node
class_name CitizenManager

const MAX_PER_BUILDING := 3
const TICK_INTERVAL := 1.8

const ROLE_BUILDINGS := {
	"farmer": ["Fazenda", "Armazem"],
	"trader": ["Mercado", "Porto"],
	"builder": ["Prefeitura", "Quartel", "Castelo", "Base"],
	"villager": ["Poco", "Casa", "Cabana"],
	"soldier": ["Quartel", "Torre"],
	"priest": ["Mercado", "Prefeitura", "Posto"],
}

@onready var game_state = get_tree().get_first_node_in_group("game_state")
@onready var city_renderer = get_tree().get_first_node_in_group("city_renderer")

var building_occupants: Dictionary = {}
var _tick_timer := 0.0

func _ready() -> void:
	if game_state:
		game_state.resources_changed.connect(_on_resources_changed)

func _process(delta: float) -> void:
	_tick_timer += delta
	if _tick_timer >= TICK_INTERVAL:
		_tick_timer = 0.0
		_assign_destinations()

func _assign_destinations() -> void:
	if not city_renderer:
		return

	for citizen in city_renderer.citizens:
		if not is_instance_valid(citizen):
			continue
		if citizen.state != citizen.State.IDLE:
			continue

		var target_building := _pick_building_for_citizen(citizen, city_renderer.buildings)
		if target_building:
			_send_citizen_to_building(citizen, target_building)

func _pick_building_for_citizen(citizen: Node2D, buildings: Array) -> Node2D:
	var role: String = citizen.role
	var preferred: Array = ROLE_BUILDINGS.get(role, [])
	var candidates := buildings.filter(func(building): return _building_matches(building, preferred))

	if candidates.is_empty():
		candidates = buildings.filter(func(building):
			return is_instance_valid(building) and int(building_occupants.get(building.name, 0)) < MAX_PER_BUILDING
		)

	if candidates.is_empty():
		return null

	candidates.sort_custom(func(a, b):
		return citizen.global_position.distance_to(a.global_position) < citizen.global_position.distance_to(b.global_position)
	)
	return candidates[0]

func _building_matches(building: Node2D, preferred: Array) -> bool:
	if not is_instance_valid(building):
		return false

	var building_type := _building_type(building)
	if building_type == "":
		return false

	var matches := preferred.any(func(type_name): return building_type.begins_with(type_name))
	if not matches:
		return false

	return int(building_occupants.get(building.name, 0)) < MAX_PER_BUILDING

func _send_citizen_to_building(citizen: Node2D, building: Node2D) -> void:
	building_occupants[building.name] = int(building_occupants.get(building.name, 0)) + 1
	var destination := building.global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-4.0, 8.0))
	citizen.go_to(destination, building.name, _on_citizen_left_building)

func _on_citizen_left_building(building_name: String) -> void:
	if building_occupants.has(building_name):
		building_occupants[building_name] = max(0, int(building_occupants[building_name]) - 1)

func _building_type(building: Node2D) -> String:
	if building.has_meta("building_type"):
		return str(building.get_meta("building_type"))

	var parts := building.name.split("_")
	if parts.size() >= 2 and parts[0] == "Player":
		return parts[1]
	return parts[0] if parts.size() > 0 else ""

func _on_resources_changed() -> void:
	if not game_state or not city_renderer:
		return

	var citizens: Array = city_renderer.citizens
	if game_state.is_flood or game_state.is_plague:
		_make_citizens_flee(citizens)
	elif game_state.happiness > 80.0:
		_make_citizens_celebrate(citizens)
	elif game_state.water <= 20.0 and not game_state.is_drought:
		_rush_citizens_to_well(citizens)

func _make_citizens_flee(citizens: Array) -> void:
	for citizen in citizens:
		if is_instance_valid(citizen) and citizen.state != citizen.State.FLEEING and randf() < 0.6:
			citizen.start_fleeing()

func _make_citizens_celebrate(citizens: Array) -> void:
	for citizen in citizens:
		if is_instance_valid(citizen) and citizen.state == citizen.State.IDLE and randf() < 0.4:
			citizen.start_celebrating()

func _rush_citizens_to_well(citizens: Array) -> void:
	if not city_renderer:
		return

	var wells: Array = city_renderer.buildings.filter(func(building):
		return is_instance_valid(building) and _building_type(building) == "Poco"
	)
	if wells.is_empty():
		return

	for citizen in citizens:
		if is_instance_valid(citizen) and citizen.state == citizen.State.IDLE:
			_send_citizen_to_building(citizen, wells[0])
