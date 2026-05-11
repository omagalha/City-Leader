extends Node
class_name BuildingPlacement

const DEFAULT_CELL_SIZE := Vector2i(32, 32)

var cell_size := DEFAULT_CELL_SIZE
var occupied_cells: Dictionary = {}
var bounds := Rect2i(Vector2i(-13, -6), Vector2i(26, 12))

func configure(new_cell_size: Vector2i, new_bounds: Rect2i) -> void:
	cell_size = new_cell_size
	bounds = new_bounds

func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(
		floori(world_position.x / float(cell_size.x)),
		floori(world_position.y / float(cell_size.y))
	)

func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(
		cell.x * cell_size.x + cell_size.x * 0.5,
		cell.y * cell_size.y + cell_size.y * 0.5
	)

func can_place(origin: Vector2i, footprint: Vector2i = Vector2i.ONE) -> bool:
	for x in range(origin.x, origin.x + footprint.x):
		for y in range(origin.y, origin.y + footprint.y):
			var cell := Vector2i(x, y)
			if not bounds.has_point(cell) or occupied_cells.has(cell):
				return false
	return true

func occupy(origin: Vector2i, footprint: Vector2i, building_id: String) -> bool:
	if not can_place(origin, footprint):
		return false

	for x in range(origin.x, origin.x + footprint.x):
		for y in range(origin.y, origin.y + footprint.y):
			occupied_cells[Vector2i(x, y)] = building_id
	return true

func release(building_id: String) -> void:
	for cell in occupied_cells.keys():
		if occupied_cells[cell] == building_id:
			occupied_cells.erase(cell)

func nearest_free_cell(world_position: Vector2, footprint: Vector2i = Vector2i.ONE, radius := 8) -> Vector2i:
	var start := world_to_cell(world_position)
	if can_place(start, footprint):
		return start

	for distance in range(1, radius + 1):
		for x in range(start.x - distance, start.x + distance + 1):
			for y in range(start.y - distance, start.y + distance + 1):
				var cell := Vector2i(x, y)
				if can_place(cell, footprint):
					return cell

	return start
