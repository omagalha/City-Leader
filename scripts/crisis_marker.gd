extends Node2D
class_name CrisisMarker

signal selected(marker: CrisisMarker)

var event: Dictionary = {}
var crisis_type := "generic"
var marker_color := Color(1.0, 0.72, 0.2)
var pulse := 0.0

var _area: Area2D
var _ring: Node2D

func setup(new_event: Dictionary, new_type: String) -> void:
	event = new_event
	crisis_type = new_type
	marker_color = _color_for_type(new_type)
	name = "Crisis_%s" % event.get("id", new_type)

func _ready() -> void:
	z_index = 90
	_build_hit_area()
	_build_effects()
	set_process(true)

func _process(delta: float) -> void:
	pulse += delta
	scale = Vector2.ONE * (1.0 + sin(pulse * 4.0) * 0.05)
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 18.0, Color(marker_color.r, marker_color.g, marker_color.b, 0.22))
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 40, marker_color, 2.5)
	draw_circle(Vector2.ZERO, 7.0, marker_color)
	draw_line(Vector2(-7, -18), Vector2(7, -18), marker_color, 3.0)
	draw_line(Vector2(0, -28), Vector2(0, -9), marker_color, 3.0)

func resolve_and_remove() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)

func _build_hit_area() -> void:
	_area = Area2D.new()
	_area.input_pickable = true
	add_child(_area)

	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 28.0
	collision.shape = shape
	_area.add_child(collision)
	_area.input_event.connect(_on_input_event)

func _build_effects() -> void:
	match crisis_type:
		"fire":
			_add_particles(Color(1.0, 0.26, 0.04, 0.9), Vector2(0, -1), 18, 42.0)
			_add_particles(Color(0.18, 0.16, 0.14, 0.55), Vector2(0, -1), 10, 24.0)
		"flood":
			_add_particles(Color(0.35, 0.65, 1.0, 0.55), Vector2(0, 1), 16, 30.0)
		"plague":
			_add_particles(Color(0.45, 0.95, 0.45, 0.55), Vector2(0, -1), 12, 20.0)
		"drought":
			_add_particles(Color(0.95, 0.76, 0.34, 0.45), Vector2(0, -1), 10, 18.0)
		"bandit", "coup":
			_add_particles(Color(0.9, 0.15, 0.18, 0.45), Vector2(0, -1), 8, 18.0)
		_:
			_add_particles(marker_color, Vector2(0, -1), 8, 16.0)

func _add_particles(color: Color, direction: Vector2, amount: int, velocity_max: float) -> void:
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.amount = amount
	particles.lifetime = 1.4
	particles.speed_scale = 0.9
	particles.direction = direction
	particles.spread = 75.0
	particles.gravity = Vector2(0, 30)
	particles.initial_velocity_min = 8.0
	particles.initial_velocity_max = velocity_max
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 5.0
	particles.color = color
	particles.position = Vector2(0, -12)
	add_child(particles)

func _color_for_type(type_name: String) -> Color:
	match type_name:
		"fire":
			return Color(1.0, 0.26, 0.08)
		"flood":
			return Color(0.3, 0.65, 1.0)
		"plague":
			return Color(0.45, 1.0, 0.45)
		"drought":
			return Color(1.0, 0.78, 0.28)
		"bandit", "coup":
			return Color(1.0, 0.18, 0.22)
		"positive":
			return Color(0.35, 1.0, 0.62)
		_:
			return Color(1.0, 0.72, 0.25)

func _on_input_event(_viewport: Node, event_input: InputEvent, _shape_idx: int) -> void:
	if event_input is InputEventMouseButton and event_input.pressed and event_input.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)
		get_viewport().set_input_as_handled()
