extends Camera2D

@export var pan_speed := 420.0
@export var edge_scroll_speed := 360.0
@export var drag_speed := 1.0
@export var zoom_step := 0.12
@export var min_zoom := 0.65
@export var max_zoom := 2.2
@export var edge_margin := 24.0
@export var position_smoothing := 14.0
@export var zoom_smoothing := 16.0
@export var city_focus := Vector2(0.0, -28.0)
@export var bounds := Rect2(Vector2(-760, -460), Vector2(1520, 920))

var _dragging := false
var _last_mouse_position := Vector2.ZERO
var _target_position := Vector2.ZERO
var _target_zoom := 1.0

func _ready() -> void:
	add_to_group("world_camera")
	make_current()
	_target_position = position
	_target_zoom = zoom.x
	_clamp_targets_to_bounds()

func _process(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0

	if direction != Vector2.ZERO:
		_target_position += direction.normalized() * pan_speed * delta / _target_zoom

	if not _dragging:
		var edge_direction := _get_edge_scroll_direction()
		if edge_direction != Vector2.ZERO:
			_target_position += edge_direction * edge_scroll_speed * delta / _target_zoom

	if Input.is_key_pressed(KEY_HOME) or Input.is_key_pressed(KEY_C):
		focus_city()

	_clamp_targets_to_bounds()
	var position_alpha: float = 1.0 - exp(-position_smoothing * delta)
	var zoom_alpha: float = 1.0 - exp(-zoom_smoothing * delta)
	position = position.lerp(_target_position, position_alpha)
	var zoom_value: float = lerp(zoom.x, _target_zoom, zoom_alpha)
	zoom = Vector2(zoom_value, zoom_value)
	_clamp_to_bounds()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
			_last_mouse_position = event.position
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at_mouse(_target_zoom + zoom_step)
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at_mouse(_target_zoom - zoom_step)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var motion: Vector2 = event.position - _last_mouse_position
		_target_position -= motion * drag_speed / _target_zoom
		_last_mouse_position = event.position
		_clamp_targets_to_bounds()
		position = _target_position
		get_viewport().set_input_as_handled()

func _zoom_at_mouse(target_zoom: float) -> void:
	var clamped_zoom: float = clamp(target_zoom, min_zoom, max_zoom)
	var viewport_size: Vector2 = get_viewport_rect().size
	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	var mouse_offset: Vector2 = mouse_position - viewport_size * 0.5
	var old_mouse_world: Vector2 = _target_position + mouse_offset / _target_zoom
	_target_zoom = clamped_zoom
	var new_mouse_world: Vector2 = _target_position + mouse_offset / _target_zoom
	_target_position += old_mouse_world - new_mouse_world
	_clamp_targets_to_bounds()

func focus_on(target_position: Vector2) -> void:
	_target_position = target_position
	_clamp_targets_to_bounds()

func focus_city() -> void:
	focus_on(city_focus)

func _get_edge_scroll_direction() -> Vector2:
	var viewport_size: Vector2 = get_viewport_rect().size
	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	if mouse_position.x < 0.0 or mouse_position.y < 0.0 or mouse_position.x > viewport_size.x or mouse_position.y > viewport_size.y:
		return Vector2.ZERO

	var direction := Vector2.ZERO
	if mouse_position.x <= edge_margin:
		direction.x -= 1.0
	elif mouse_position.x >= viewport_size.x - edge_margin:
		direction.x += 1.0

	if mouse_position.y <= edge_margin:
		direction.y -= 1.0
	elif mouse_position.y >= viewport_size.y - edge_margin:
		direction.y += 1.0

	if direction == Vector2.ZERO:
		return Vector2.ZERO
	return direction.normalized()

func _clamp_targets_to_bounds() -> void:
	_target_position.x = clamp(_target_position.x, bounds.position.x, bounds.end.x)
	_target_position.y = clamp(_target_position.y, bounds.position.y, bounds.end.y)
	_target_zoom = clamp(_target_zoom, min_zoom, max_zoom)

func _clamp_to_bounds() -> void:
	position.x = clamp(position.x, bounds.position.x, bounds.end.x)
	position.y = clamp(position.y, bounds.position.y, bounds.end.y)
