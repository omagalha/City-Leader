extends Node2D
class_name BuildingConstruction

signal construction_complete(building_node: Node2D)

enum Phase { SCAFFOLD, BUILDING, COMPLETE }

const SCAFFOLD_DURATION := 3.5
const BUILDING_DURATION := 4.0
const WORKER_COUNT := 3

var phase: Phase = Phase.SCAFFOLD

var _timer := 0.0
var _building_node: Node2D
var _scaffold_node: Node2D
var _workers: Array[Node2D] = []
var _label_text := ""

func _ready() -> void:
	_build_scaffold()
	_spawn_workers()

func _process(delta: float) -> void:
	_timer += delta

	match phase:
		Phase.SCAFFOLD:
			if _scaffold_node:
				var pulse: float = 1.0 + sin(_timer * 3.0) * 0.04
				_scaffold_node.scale = Vector2(pulse, pulse)
			if _timer >= SCAFFOLD_DURATION:
				_start_building_phase()
		Phase.BUILDING:
			if _building_node:
				var progress: float = clamp((_timer - SCAFFOLD_DURATION) / BUILDING_DURATION, 0.0, 1.0)
				var eased: float = _ease_out_back(progress)
				_building_node.scale = Vector2(eased, eased)
				_building_node.modulate.a = clamp(progress * 2.0, 0.0, 1.0)
			if _timer >= SCAFFOLD_DURATION + BUILDING_DURATION:
				_complete()
		Phase.COMPLETE:
			pass

func setup(building_node: Node2D, label: String) -> void:
	_building_node = building_node
	_label_text = label
	if _building_node:
		_building_node.visible = false
		add_child(_building_node)

func _build_scaffold() -> void:
	_scaffold_node = Node2D.new()
	_scaffold_node.name = "Scaffold"
	_scaffold_node.z_index = 10

	var lines: Array = [
		[Vector2(-20, 0), Vector2(-20, -48)],
		[Vector2(20, 0), Vector2(20, -48)],
		[Vector2(-20, -16), Vector2(20, -16)],
		[Vector2(-20, -32), Vector2(20, -32)],
		[Vector2(-20, -48), Vector2(20, -48)],
	]

	for line_points in lines:
		var line := Line2D.new()
		line.add_point(line_points[0] as Vector2)
		line.add_point(line_points[1] as Vector2)
		line.width = 2.5
		line.default_color = Color(0.75, 0.60, 0.35, 0.85)
		_scaffold_node.add_child(line)

	var label := Label.new()
	label.text = _label_text
	label.position = Vector2(-32, -70)
	label.add_theme_font_size_override("font_size", 9)
	label.modulate = Color(1.0, 0.95, 0.7)
	_scaffold_node.add_child(label)

	var dust := CPUParticles2D.new()
	dust.emitting = true
	dust.amount = 6
	dust.lifetime = 1.2
	dust.speed_scale = 0.7
	dust.direction = Vector2(0, -1)
	dust.spread = 60.0
	dust.gravity = Vector2(0, 40)
	dust.initial_velocity_min = 8.0
	dust.initial_velocity_max = 18.0
	dust.color = Color(0.85, 0.75, 0.55, 0.6)
	dust.scale_amount_min = 1.5
	dust.scale_amount_max = 3.0
	dust.position = Vector2(0, -8)
	_scaffold_node.add_child(dust)

	add_child(_scaffold_node)

func _start_building_phase() -> void:
	phase = Phase.BUILDING

	if _scaffold_node:
		var tween := create_tween()
		tween.tween_property(_scaffold_node, "modulate:a", 0.0, 0.4)
		tween.tween_callback(_scaffold_node.queue_free)
		_scaffold_node = null

	if _building_node:
		_building_node.visible = true
		_building_node.scale = Vector2(0.05, 0.05)
		_building_node.modulate.a = 0.0

	for worker in _workers:
		if is_instance_valid(worker):
			worker.queue_free()
	_workers.clear()

func _complete() -> void:
	phase = Phase.COMPLETE
	set_process(false)

	if _building_node:
		_building_node.scale = Vector2.ONE
		_building_node.modulate.a = 1.0
		var tween := create_tween()
		tween.tween_property(_building_node, "modulate", Color(1.4, 1.3, 0.8), 0.15)
		tween.tween_property(_building_node, "modulate", Color.WHITE, 0.3)

	_spawn_completion_particles()
	emit_signal("construction_complete", _building_node)

func _spawn_completion_particles() -> void:
	var sparkle := CPUParticles2D.new()
	sparkle.emitting = true
	sparkle.one_shot = true
	sparkle.amount = 12
	sparkle.lifetime = 1.0
	sparkle.speed_scale = 1.2
	sparkle.direction = Vector2(0, -1)
	sparkle.spread = 120.0
	sparkle.gravity = Vector2(0, 80)
	sparkle.initial_velocity_min = 30.0
	sparkle.initial_velocity_max = 60.0
	sparkle.color = Color(1.0, 0.9, 0.3, 0.9)
	sparkle.scale_amount_min = 2.0
	sparkle.scale_amount_max = 4.0
	sparkle.position = Vector2(0, -24)
	add_child(sparkle)
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(sparkle):
		sparkle.queue_free()

func _spawn_workers() -> void:
	for index in range(WORKER_COUNT):
		var worker := _make_worker_sprite(index)
		add_child(worker)
		_workers.append(worker)
		_animate_worker(worker, index)

func _make_worker_sprite(index: int) -> Node2D:
	var node := Node2D.new()
	node.z_index = 6

	var body := ColorRect.new()
	body.size = Vector2(6, 10)
	body.position = Vector2(-3, -10)
	body.color = Color(0.6, 0.4, 0.25)
	node.add_child(body)

	var head := ColorRect.new()
	head.size = Vector2(6, 6)
	head.position = Vector2(-3, -18)
	head.color = Color(0.9, 0.75, 0.6)
	node.add_child(head)

	var angle: float = (TAU / WORKER_COUNT) * index + PI * 0.5
	node.position = Vector2(cos(angle) * 28.0, sin(angle) * 12.0 - 4.0)
	return node

func _animate_worker(worker: Node2D, index: int) -> void:
	var tween := create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_interval(index * 0.3)
	tween.tween_property(worker, "position:y", worker.position.y - 5.0, 0.25)
	tween.tween_property(worker, "position:y", worker.position.y, 0.25)

func _ease_out_back(t: float) -> float:
	const C1 := 1.70158
	const C3 := C1 + 1.0
	return 1.0 + C3 * pow(t - 1.0, 3) + C1 * pow(t - 1.0, 2)
