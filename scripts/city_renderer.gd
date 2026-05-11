extends Node2D

@export var citizen_scene: PackedScene

const MAX_CITIZENS := 60
const TOWN_TILES := "res://assets/game/tiny-town/tile_%04d.png"
const DUNGEON_TILES := "res://assets/game/tiny-dungeon/tile_%04d.png"

var citizens: Array[Node2D] = []
var buildings: Array[Node2D] = []
var walkable_points: Array[Vector2] = []
var city_bounds := Rect2(Vector2(-420, -190), Vector2(840, 380))
var texture_cache: Dictionary = {}

@onready var game_state = get_tree().get_first_node_in_group("game_state")

func _ready() -> void:
	add_to_group("city_renderer")
	_generate_walkable_points()
	_build_ground()

	if game_state:
		game_state.resources_changed.connect(_on_resources_changed)
		game_state.era_changed.connect(_on_era_changed)
		game_state.population_changed.connect(_on_population_changed)

	_build_era_city(game_state.get_era_name() if game_state else "Tribo")

func _draw() -> void:
	draw_rect(city_bounds.grow(20.0), Color(0.12, 0.23, 0.16), true)
	draw_rect(city_bounds.grow(18.0), Color(0.20, 0.38, 0.24), false, 4.0)
	draw_line(Vector2(city_bounds.position.x - 8.0, 132), Vector2(city_bounds.end.x + 8.0, 132), Color(0.18, 0.38, 0.62), 26.0)
	draw_line(Vector2(city_bounds.position.x - 8.0, 127), Vector2(city_bounds.end.x + 8.0, 127), Color(0.35, 0.62, 0.84), 6.0)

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

func _build_era_city(era: String) -> void:
	match era:
		"Tribo":
			_place_buildings([
				{"type": "Fogueira", "pos": Vector2(0, 0)},
				{"type": "Cabana", "pos": Vector2(-95, 35)},
				{"type": "Cabana", "pos": Vector2(85, 28)},
				{"type": "Cabana", "pos": Vector2(-30, -66)}
			])
			_spawn_citizens(5)
		"Aldeia":
			_place_buildings([
				{"type": "Casa", "pos": Vector2(-140, 35)},
				{"type": "Poco", "pos": Vector2(0, 0)},
				{"type": "Fazenda", "pos": Vector2(170, 70)}
			])
			_spawn_citizens(10)
		"Vila":
			_place_buildings([
				{"type": "Mercado", "pos": Vector2(0, -45), "size": Vector2(76, 58)},
				{"type": "Armazem", "pos": Vector2(-215, -20), "size": Vector2(70, 58)}
			])
			_spawn_citizens(20)
		"Cidade":
			_place_buildings([
				{"type": "Prefeitura", "pos": Vector2(0, -140), "size": Vector2(100, 82)},
				{"type": "Quartel", "pos": Vector2(205, -80), "size": Vector2(84, 66)}
			])
			_spawn_citizens(35)
		"Reino":
			_place_buildings([
				{"type": "Castelo", "pos": Vector2(0, -190), "size": Vector2(140, 104)},
				{"type": "Porto", "pos": Vector2(295, 78), "size": Vector2(110, 54)}
			])
			_spawn_citizens(50)
		"Metropole":
			_place_buildings([
				{"type": "Torre", "pos": Vector2(-70, -205), "size": Vector2(82, 160)},
				{"type": "Fabrica", "pos": Vector2(190, -20), "size": Vector2(116, 82)}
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
		add_child(building)
		buildings.append(building)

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
	_build_era_city(new_era)

func _on_population_changed(new_pop: int) -> void:
	var target: int = min(max(5, int(new_pop / 12.0)), MAX_CITIZENS)
	if target > citizens.size():
		_spawn_citizens(target - citizens.size())
