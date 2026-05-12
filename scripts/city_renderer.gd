extends Node2D

signal build_mode_changed(enabled: bool)
signal buildable_changed(index: int, data: Dictionary)
signal building_selected(building: Node2D)

@export var citizen_scene: PackedScene

const MAX_CITIZENS := 60
const TOWN_TILES := "res://assets/game/tiny-town/tile_%04d.png"
const DUNGEON_TILES := "res://assets/game/tiny-dungeon/tile_%04d.png"
const TOWER_DEFENSE_TILES := "res://assets/imported/buildings/tower_defense/png/Retina/towerDefense_tile%03d.png"
const BuildingPlacementScript = preload("res://scripts/building_placement.gd")
const ConstructionQueueScript = preload("res://scripts/construction_queue.gd")
const BUILD_COST := 15.0
const BUILD_FOOTPRINT := Vector2i(2, 2)
const BUILD_CELL_SIZE := Vector2i(32, 32)

var citizens: Array[Node2D] = []
var buildings: Array[Node2D] = []
var walkable_points: Array[Vector2] = []
var city_bounds := Rect2(Vector2(-420, -190), Vector2(840, 380))
var texture_cache: Dictionary = {}
var buildings_root: Node2D
var construction_queue
var placement_grid
var placement_preview: Node2D
var placement_preview_cell := Vector2i.ZERO
var visual_era := "Tribo"
var build_mode := false
var buildable_index := 0
var buildables := [
	{"name": "Posto", "tile": 249, "footprint": BUILD_FOOTPRINT, "scale": 0.46, "gold_cost": BUILD_COST, "effect": "+1.2 saude por turno; reduz dano de epidemia", "role": "Saude"},
	{"name": "Torre", "tile": 250, "footprint": BUILD_FOOTPRINT, "scale": 0.46, "gold_cost": BUILD_COST, "effect": "+0.8 lealdade por turno; reduz risco de golpe", "role": "Defesa"},
	{"name": "Base", "tile": 180, "footprint": BUILD_FOOTPRINT, "scale": 0.46, "gold_cost": BUILD_COST, "effect": "+1.4 comida, +0.6 agua, +0.8 ouro e +120 armazenamento", "role": "Producao"}
]

@onready var game_state = get_tree().get_first_node_in_group("game_state")

func _ready() -> void:
	add_to_group("city_renderer")
	_generate_walkable_points()
	_build_ground()
	buildings_root = Node2D.new()
	buildings_root.name = "Buildings"
	add_child(buildings_root)
	construction_queue = ConstructionQueueScript.new()
	construction_queue.name = "ConstructionQueue"
	add_child(construction_queue)
	_setup_placement_grid()
	_build_placement_preview()

	if game_state:
		game_state.resources_changed.connect(_on_resources_changed)
		game_state.era_changed.connect(_on_era_changed)
		game_state.population_changed.connect(_on_population_changed)

	_rebuild_city_for_era(game_state.get_era_name() if game_state else "Tribo")

func _draw() -> void:
	draw_rect(city_bounds.grow(20.0), Color(0.12, 0.23, 0.16), true)
	draw_rect(city_bounds.grow(18.0), Color(0.20, 0.38, 0.24), false, 4.0)
	draw_line(Vector2(city_bounds.position.x - 8.0, 132), Vector2(city_bounds.end.x + 8.0, 132), Color(0.18, 0.38, 0.62), 26.0)
	draw_line(Vector2(city_bounds.position.x - 8.0, 127), Vector2(city_bounds.end.x + 8.0, 127), Color(0.35, 0.62, 0.84), 6.0)
	if _era_index(visual_era) >= _era_index("Vila"):
		draw_line(Vector2(-300, -8), Vector2(300, -8), Color(0.42, 0.32, 0.22), 18.0)
		draw_line(Vector2(-12, -150), Vector2(-12, 90), Color(0.42, 0.32, 0.22), 16.0)
	if _era_index(visual_era) >= _era_index("Cidade"):
		draw_line(Vector2(-320, -10), Vector2(320, -10), Color(0.36, 0.37, 0.36), 10.0)
		draw_line(Vector2(-12, -160), Vector2(-12, 96), Color(0.36, 0.37, 0.36), 9.0)
	if _era_index(visual_era) >= _era_index("Reino"):
		draw_rect(Rect2(Vector2(-365, -172), Vector2(730, 280)), Color(0.42, 0.42, 0.46), false, 6.0)
	if build_mode:
		_draw_build_grid()

func _process(_delta: float) -> void:
	if build_mode:
		_update_placement_preview()

func _unhandled_input(event: InputEvent) -> void:
	if not build_mode:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			set_build_mode(false)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB:
			_cycle_buildable()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_try_place_current_building()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			set_build_mode(false)
			get_viewport().set_input_as_handled()

func _build_ground() -> void:
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -20
	add_child(ground)

	for x in range(int(city_bounds.position.x), int(city_bounds.end.x) + 1, 32):
		for y in range(int(city_bounds.position.y), int(city_bounds.end.y) + 1, 32):
			var tile_index := 0
			if randf() < 0.08:
				tile_index = 2
			var sprite := _make_tile_sprite(tile_index, "town", Vector2(2.0, 2.0))
			sprite.position = Vector2(x, y)
			ground.add_child(sprite)

	var decorations := [
		{"tile": 3, "pos": Vector2(-360, -145), "scale": 2.4},
		{"tile": 5, "pos": Vector2(-310, -120), "scale": 2.4},
		{"tile": 6, "pos": Vector2(315, -135), "scale": 2.4},
		{"tile": 9, "pos": Vector2(360, -80), "scale": 2.4},
		{"tile": 3, "pos": Vector2(-335, 55), "scale": 2.2},
		{"tile": 5, "pos": Vector2(335, 55), "scale": 2.2}
	]
	for decoration in decorations:
		var tree := _make_tile_sprite(decoration["tile"], "town", Vector2(decoration["scale"], decoration["scale"]))
		tree.position = decoration["pos"]
		tree.z_index = -4
		add_child(tree)

func _generate_walkable_points() -> void:
	walkable_points.clear()
	for x in range(int(city_bounds.position.x), int(city_bounds.end.x), 36):
		for y in range(int(city_bounds.position.y), int(city_bounds.end.y), 36):
			if y < 110:
				walkable_points.append(Vector2(x, y))

func get_random_walkable_point() -> Vector2:
	return walkable_points.pick_random() if not walkable_points.is_empty() else Vector2.ZERO

func get_crisis_position(crisis_type: String, event_id: String = "") -> Vector2:
	var preferred_types := _preferred_buildings_for_crisis(crisis_type, event_id)
	var candidates := buildings.filter(func(building):
		return is_instance_valid(building) and _building_matches_any_type(building, preferred_types)
	)
	if candidates.is_empty():
		candidates = buildings.filter(func(building): return is_instance_valid(building) and not building.name.begins_with("Player_"))
	if not candidates.is_empty():
		return candidates.pick_random().global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-8.0, 12.0))

	match crisis_type:
		"flood":
			return Vector2(randf_range(city_bounds.position.x + 80.0, city_bounds.end.x - 80.0), 130.0)
		"drought":
			return Vector2(randf_range(-280.0, 280.0), randf_range(40.0, 120.0))
		"bandit":
			return Vector2(city_bounds.position.x + 24.0, randf_range(city_bounds.position.y + 40.0, city_bounds.end.y - 80.0))
		_:
			return get_random_walkable_point()

func _preferred_buildings_for_crisis(crisis_type: String, event_id: String) -> Array[String]:
	match crisis_type:
		"fire":
			return ["Casa", "Cabana", "Mercado", "Armazem"]
		"flood":
			return ["Fazenda", "Porto", "Poco"]
		"plague":
			return ["Casa", "Cabana", "Mercado", "Posto"]
		"drought":
			return ["Fazenda", "Poco"]
		"bandit":
			return ["Armazem", "Mercado", "Porto"]
		"coup":
			return ["Prefeitura", "Quartel", "Castelo", "Torre"]
		"positive":
			return ["Mercado", "Prefeitura", "Fogueira"]
		_:
			if event_id.contains("harvest"):
				return ["Fazenda", "Armazem"]
			return []

func _building_matches_any_type(building: Node2D, preferred_types: Array[String]) -> bool:
	if preferred_types.is_empty():
		return false
	var building_type := _building_type(building)
	return preferred_types.any(func(type_name): return building_type.begins_with(type_name))

func _building_type(building: Node2D) -> String:
	if building.has_meta("building_type"):
		return str(building.get_meta("building_type"))
	var parts := building.name.split("_")
	if parts.size() >= 2 and parts[0] == "Player":
		return parts[1]
	return parts[0] if parts.size() > 0 else ""

func _rebuild_city_for_era(era: String) -> void:
	visual_era = era
	for building in buildings:
		if is_instance_valid(building) and not building.name.begins_with("Player_"):
			building.queue_free()
	buildings = buildings.filter(func(building): return is_instance_valid(building) and building.name.begins_with("Player_"))
	for child in buildings_root.get_children():
		if child.has_signal("construction_complete"):
			child.queue_free()
	if placement_grid:
		placement_grid.occupied_cells.clear()
		for building in buildings:
			_occupy_building_node(building)
	if construction_queue:
		construction_queue.clear()
	_enqueue_era_buildings(era)
	queue_redraw()

func _enqueue_era_buildings(era: String) -> void:
	if not construction_queue:
		_build_era_city("Tribo")
		if _era_index(era) >= _era_index("Aldeia"):
			_build_era_city("Aldeia")
		if _era_index(era) >= _era_index("Vila"):
			_build_era_city("Vila")
		if _era_index(era) >= _era_index("Cidade"):
			_build_era_city("Cidade")
		if _era_index(era) >= _era_index("Reino"):
			_build_era_city("Reino")
		if _era_index(era) >= _era_index("Metropole"):
			_build_era_city("Metropole")
		return

	var layouts := _era_layouts()
	var era_order := ["Tribo", "Aldeia", "Vila", "Cidade", "Reino", "Metropole"]
	var current_index := era_order.find(era)
	if current_index < 0:
		current_index = 0

	if current_index == 0:
		construction_queue.enqueue_era_buildings("Tribo", layouts["Tribo"])
	else:
		for i in range(current_index):
			var past_era: String = era_order[i]
			if layouts.has(past_era):
				_place_buildings(layouts[past_era])
		if layouts.has(era):
			construction_queue.enqueue_era_buildings(era, layouts[era])

	_spawn_citizens(_citizens_for_era(era))

func _era_layouts() -> Dictionary:
	return {
		"Tribo": [
			{"type": "Fogueira", "pos": Vector2(0, 0)},
			{"type": "Cabana", "pos": Vector2(-96, 42)},
			{"type": "Cabana", "pos": Vector2(88, 34)},
			{"type": "Cabana", "pos": Vector2(-42, -66)}
		],
		"Aldeia": [
			{"type": "Casa", "pos": Vector2(-184, -36)},
			{"type": "Casa", "pos": Vector2(154, -42)},
			{"type": "Poco", "pos": Vector2(-4, 54)},
			{"type": "Fazenda", "pos": Vector2(214, 78)},
			{"type": "Fazenda", "pos": Vector2(-245, 82)}
		],
		"Vila": [
			{"type": "Mercado", "pos": Vector2(0, -48)},
			{"type": "Armazem", "pos": Vector2(-260, -42)},
			{"type": "Casa", "pos": Vector2(260, -42)}
		],
		"Cidade": [
			{"type": "Prefeitura", "pos": Vector2(0, -148)},
			{"type": "Quartel", "pos": Vector2(250, -118)},
			{"type": "Armazem", "pos": Vector2(-250, -118)}
		],
		"Reino": [
			{"type": "Castelo", "pos": Vector2(0, -198)},
			{"type": "Porto", "pos": Vector2(320, 102)}
		],
		"Metropole": [
			{"type": "Torre", "pos": Vector2(-126, -205)},
			{"type": "Torre", "pos": Vector2(104, -205)},
			{"type": "Fabrica", "pos": Vector2(272, 28)}
		]
	}

func _citizens_for_era(era: String) -> int:
	match era:
		"Tribo":
			return 5
		"Aldeia":
			return 10
		"Vila":
			return 20
		"Cidade":
			return 35
		"Reino":
			return 50
		"Metropole":
			return 60
		_:
			return 5

func _build_era_city(era: String) -> void:
	match era:
		"Tribo":
			_place_buildings([
				{"type": "Fogueira", "pos": Vector2(0, 0)},
				{"type": "Cabana", "pos": Vector2(-96, 42)},
				{"type": "Cabana", "pos": Vector2(88, 34)},
				{"type": "Cabana", "pos": Vector2(-42, -66)}
			])
			_spawn_citizens(5)
		"Aldeia":
			_place_buildings([
				{"type": "Casa", "pos": Vector2(-184, -36)},
				{"type": "Casa", "pos": Vector2(154, -42)},
				{"type": "Poco", "pos": Vector2(-4, 54)},
				{"type": "Fazenda", "pos": Vector2(214, 78)},
				{"type": "Fazenda", "pos": Vector2(-245, 82)}
			])
			_spawn_citizens(10)
		"Vila":
			_place_buildings([
				{"type": "Mercado", "pos": Vector2(0, -48)},
				{"type": "Armazem", "pos": Vector2(-260, -42)},
				{"type": "Casa", "pos": Vector2(260, -42)}
			])
			_spawn_citizens(20)
		"Cidade":
			_place_buildings([
				{"type": "Prefeitura", "pos": Vector2(0, -148)},
				{"type": "Quartel", "pos": Vector2(250, -118)},
				{"type": "Armazem", "pos": Vector2(-250, -118)}
			])
			_spawn_citizens(35)
		"Reino":
			_place_buildings([
				{"type": "Castelo", "pos": Vector2(0, -198)},
				{"type": "Porto", "pos": Vector2(320, 102)}
			])
			_spawn_citizens(50)
		"Metropole":
			_place_buildings([
				{"type": "Torre", "pos": Vector2(-126, -205)},
				{"type": "Torre", "pos": Vector2(104, -205)},
				{"type": "Fabrica", "pos": Vector2(272, 28)}
			])
			_spawn_citizens(60)

func _place_buildings(layout: Array) -> void:
	for entry in layout:
		var label: String = entry["type"]
		var building_id := "%s_%s" % [label, str(entry["pos"])]
		if buildings.any(func(existing_building): return existing_building.name == building_id):
			continue

		var building := _make_kenney_building(label)
		building.position = entry["pos"]
		building.name = building_id
		building.set_meta("footprint", Vector2i(2, 2))
		buildings_root.add_child(building)
		buildings.append(building)
		_prepare_building_interaction(building)
		_occupy_building_node(building)

func _make_kenney_building(label_text: String) -> Node2D:
	var node := Node2D.new()
	node.z_index = 4

	match label_text:
		"Fogueira":
			_add_tile(node, 41, "dungeon", Vector2.ZERO, 2.2)
		"Cabana":
			_add_tile_grid(node, [[66, 67], [78, 79]], "town", 2.4)
		"Casa":
			_add_tile_grid(node, [[54, 55], [66, 67], [90, 91]], "town", 2.4)
		"Poco":
			_add_tile_grid(node, [[84], [85]], "town", 2.2)
		"Fazenda":
			_add_tile_grid(node, [[72, 73, 74], [84, 85, 86]], "town", 2.1)
		"Mercado":
			_add_tile_grid(node, [[54, 55, 54], [66, 67, 66], [90, 91, 90]], "town", 2.35)
		"Armazem":
			_add_tile_grid(node, [[48, 49, 50], [60, 61, 62], [84, 85, 86]], "town", 2.35)
		"Prefeitura":
			_add_tile_grid(node, [[96, 97, 98, 99], [108, 111, 112, 110], [120, 121, 122, 123]], "town", 2.25)
		"Quartel":
			_add_tile_grid(node, [[48, 49, 50], [60, 61, 62], [96, 97, 98]], "town", 2.25)
		"Castelo":
			_add_tile_grid(node, [[96, 97, 98, 99], [108, 111, 112, 110], [120, 127, 128, 123]], "town", 2.7)
		"Porto":
			_add_tile_grid(node, [[57, 56, 57], [69, 68, 69]], "town", 2.4)
		"Torre":
			_add_tile_grid(node, [[96, 97], [108, 110], [108, 110], [120, 123]], "town", 2.5)
		"Fabrica":
			_add_tile_grid(node, [[48, 49, 50, 51], [60, 61, 62, 63], [72, 73, 74, 75]], "town", 2.3)
		_:
			_add_tile(node, 85, "town", Vector2.ZERO, 2.4)

	return node

func _add_tile_grid(parent: Node2D, tiles: Array, pack: String, scale_factor: float) -> void:
	var rows := tiles.size()
	var cols := 0
	for row in tiles:
		cols = max(cols, row.size())

	var step := 16.0 * scale_factor
	var origin := Vector2(-cols * step * 0.5 + step * 0.5, -rows * step)
	for y in range(rows):
		for x in range(tiles[y].size()):
			_add_tile(parent, tiles[y][x], pack, origin + Vector2(x * step, y * step), scale_factor)

func _add_tile(parent: Node2D, tile_index: int, pack: String, pos: Vector2, scale_factor: float) -> void:
	var sprite := _make_tile_sprite(tile_index, pack, Vector2(scale_factor, scale_factor))
	sprite.position = pos
	parent.add_child(sprite)

func _make_tile_sprite(tile_index: int, pack: String, sprite_scale: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = _tile_texture(tile_index, pack)
	sprite.scale = sprite_scale
	return sprite

func _tile_texture(tile_index: int, pack: String) -> Texture2D:
	var key := "%s_%d" % [pack, tile_index]
	if texture_cache.has(key):
		return texture_cache[key]

	var path := TOWN_TILES % tile_index
	if pack == "dungeon":
		path = DUNGEON_TILES % tile_index

	var texture: Texture2D = _load_texture(path)
	texture_cache[key] = texture
	return texture

func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)

	var image := Image.load_from_file(path)
	if image == null:
		push_warning("Imagem nao encontrada: %s" % path)
		return null
	return ImageTexture.create_from_image(image)

func _spawn_citizens(count: int) -> void:
	if not citizen_scene:
		return

	var to_spawn: int = min(count, MAX_CITIZENS - citizens.size())
	for i in range(to_spawn):
		var citizen: Node2D = citizen_scene.instantiate()
		citizen.position = get_random_walkable_point()
		add_child(citizen)
		citizens.append(citizen)

func _on_resources_changed() -> void:
	if not game_state:
		return

	if game_state.is_flood:
		modulate = Color(0.64, 0.76, 1.0)
	elif game_state.is_drought:
		modulate = Color(1.0, 0.86, 0.58)
	else:
		modulate = Color.WHITE

func _on_era_changed(new_era: String) -> void:
	_rebuild_city_for_era(new_era)

func _era_index(era: String) -> int:
	var era_order := ["Tribo", "Aldeia", "Vila", "Cidade", "Reino", "Metropole"]
	return max(0, era_order.find(era))

func _on_population_changed(new_pop: int) -> void:
	var target: int = min(max(5, int(new_pop / 12.0)), MAX_CITIZENS)
	if target > citizens.size():
		_spawn_citizens(target - citizens.size())

func set_build_mode(enabled: bool) -> void:
	if build_mode == enabled:
		return
	build_mode = enabled
	if placement_preview:
		placement_preview.visible = enabled
	queue_redraw()
	build_mode_changed.emit(enabled)
	buildable_changed.emit(buildable_index, buildables[buildable_index])

func get_buildable_options() -> Array:
	return buildables.duplicate(true)

func get_selected_buildable_index() -> int:
	return buildable_index

func get_tower_defense_texture(tile_index: int) -> Texture2D:
	return _tower_defense_texture(tile_index)

func select_buildable(index: int) -> void:
	if index < 0 or index >= buildables.size():
		return
	buildable_index = index
	_refresh_placement_preview_sprite()
	if build_mode:
		_update_placement_preview()
	buildable_changed.emit(buildable_index, buildables[buildable_index])

func _setup_placement_grid() -> void:
	placement_grid = BuildingPlacementScript.new()
	placement_grid.name = "BuildingPlacement"
	add_child(placement_grid)
	var min_cell := Vector2i(
		floori(city_bounds.position.x / float(BUILD_CELL_SIZE.x)),
		floori(city_bounds.position.y / float(BUILD_CELL_SIZE.y))
	)
	var max_cell := Vector2i(
		ceili(city_bounds.end.x / float(BUILD_CELL_SIZE.x)),
		ceili(city_bounds.end.y / float(BUILD_CELL_SIZE.y))
	)
	placement_grid.configure(BUILD_CELL_SIZE, Rect2i(min_cell, max_cell - min_cell))

func _build_placement_preview() -> void:
	placement_preview = Node2D.new()
	placement_preview.name = "PlacementPreview"
	placement_preview.z_index = 70
	placement_preview.visible = false
	add_child(placement_preview)
	_refresh_placement_preview_sprite()

func _refresh_placement_preview_sprite() -> void:
	if not placement_preview:
		return

	for child in placement_preview.get_children():
		child.queue_free()

	var data: Dictionary = buildables[buildable_index]
	var sprite := Sprite2D.new()
	sprite.name = "PreviewSprite"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = _tower_defense_texture(int(data["tile"]))
	sprite.scale = Vector2(float(data["scale"]), float(data["scale"]))
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.62)
	placement_preview.add_child(sprite)

func _update_placement_preview() -> void:
	if not placement_grid or not placement_preview:
		return

	var data: Dictionary = buildables[buildable_index]
	var footprint: Vector2i = data["footprint"]
	placement_preview_cell = placement_grid.nearest_free_cell(get_global_mouse_position(), footprint, 0)
	placement_preview.position = _world_center_for_cell(placement_preview_cell, footprint)
	var valid := _can_place_current_building(placement_preview_cell)
	placement_preview.modulate = Color(0.45, 1.0, 0.58, 1.0) if valid else Color(1.0, 0.28, 0.24, 1.0)
	queue_redraw()

func _try_place_current_building() -> void:
	if not _can_place_current_building(placement_preview_cell):
		return

	var data: Dictionary = buildables[buildable_index]
	var footprint: Vector2i = data["footprint"]
	var building_id := "Player_%s_%d" % [data["name"], buildings.size()]
	if not placement_grid.occupy(placement_preview_cell, footprint, building_id):
		return

	if game_state:
		game_state.apply_effects({"gold": -float(data["gold_cost"])})
		if game_state.has_method("register_building_effect"):
			game_state.register_building_effect(str(data["name"]))

	var building := _make_tower_defense_building(data)
	building.name = building_id
	building.position = _world_center_for_cell(placement_preview_cell, footprint)
	building.set_meta("footprint", footprint)
	building.set_meta("building_type", str(data["name"]))
	buildings_root.add_child(building)
	buildings.append(building)
	_prepare_building_interaction(building)
	_update_placement_preview()

func register_completed_building(building: Node2D) -> void:
	if not is_instance_valid(building):
		return
	if not buildings.has(building):
		buildings.append(building)
	_prepare_building_interaction(building)
	_occupy_building_node(building)

func _occupy_building_node(building: Node2D) -> void:
	if not placement_grid:
		return
	var footprint: Vector2i = building.get_meta("footprint", Vector2i(2, 2))
	placement_grid.occupy(_cell_origin_for_position(building.position, footprint), footprint, building.name)

func _can_place_current_building(cell: Vector2i) -> bool:
	var data: Dictionary = buildables[buildable_index]
	if game_state and game_state.gold < float(data["gold_cost"]):
		return false
	return placement_grid and placement_grid.can_place(cell, data["footprint"])

func _make_tower_defense_building(data: Dictionary) -> Node2D:
	var node := Node2D.new()
	node.z_index = 8
	var sprite := Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = _tower_defense_texture(int(data["tile"]))
	sprite.scale = Vector2(float(data["scale"]), float(data["scale"]))
	node.add_child(sprite)
	return node

func _prepare_building_interaction(building: Node2D) -> void:
	if not is_instance_valid(building) or building.has_node("InteractionArea"):
		return

	var area := Area2D.new()
	area.name = "InteractionArea"
	area.input_pickable = true
	building.add_child(area)

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	var footprint: Vector2i = building.get_meta("footprint", Vector2i(2, 2))
	shape.size = Vector2(max(56.0, footprint.x * 34.0), max(54.0, footprint.y * 34.0))
	collision.shape = shape
	collision.position = Vector2(0, -24)
	area.add_child(collision)
	area.input_event.connect(_on_building_input_event.bind(building))

func _on_building_input_event(_viewport: Node, event: InputEvent, _shape_idx: int, building: Node2D) -> void:
	if build_mode:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		building_selected.emit(building)
		get_viewport().set_input_as_handled()

func _tower_defense_texture(tile_index: int) -> Texture2D:
	var key := "tower_defense_%d" % tile_index
	if texture_cache.has(key):
		return texture_cache[key]

	var texture: Texture2D = _load_texture(TOWER_DEFENSE_TILES % tile_index)
	texture_cache[key] = texture
	return texture

func _world_center_for_cell(cell: Vector2i, footprint: Vector2i) -> Vector2:
	return Vector2(
		(cell.x + footprint.x * 0.5) * BUILD_CELL_SIZE.x,
		(cell.y + footprint.y * 0.5) * BUILD_CELL_SIZE.y
	)

func _cell_origin_for_position(world_position: Vector2, footprint: Vector2i) -> Vector2i:
	var center_cell: Vector2i = placement_grid.world_to_cell(world_position)
	return center_cell - Vector2i(floori(footprint.x * 0.5), floori(footprint.y * 0.5))

func _cycle_buildable() -> void:
	select_buildable((buildable_index + 1) % buildables.size())

func _draw_build_grid() -> void:
	var cell_w := float(BUILD_CELL_SIZE.x)
	var cell_h := float(BUILD_CELL_SIZE.y)
	for x in range(int(city_bounds.position.x), int(city_bounds.end.x) + 1, BUILD_CELL_SIZE.x):
		draw_line(Vector2(x, city_bounds.position.y), Vector2(x, city_bounds.end.y), Color(1.0, 1.0, 1.0, 0.08), 1.0)
	for y in range(int(city_bounds.position.y), int(city_bounds.end.y) + 1, BUILD_CELL_SIZE.y):
		draw_line(Vector2(city_bounds.position.x, y), Vector2(city_bounds.end.x, y), Color(1.0, 1.0, 1.0, 0.08), 1.0)
	var data: Dictionary = buildables[buildable_index]
	var footprint: Vector2i = data["footprint"]
	var origin := Vector2(placement_preview_cell.x * cell_w, placement_preview_cell.y * cell_h)
	var size := Vector2(footprint.x * cell_w, footprint.y * cell_h)
	var color := Color(0.35, 1.0, 0.46, 0.2) if _can_place_current_building(placement_preview_cell) else Color(1.0, 0.2, 0.18, 0.22)
	draw_rect(Rect2(origin, size), color, true)
	draw_rect(Rect2(origin, size), color.lightened(0.35), false, 2.0)
