extends CharacterBody2D

enum State { IDLE, WALKING, FLEEING, CELEBRATING }

const SPEED_NORMAL := 42.0
const SPEED_FLEEING := 82.0

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var game_state = get_tree().get_first_node_in_group("game_state")

var state: State = State.IDLE
var idle_timer := 0.0
var celebration_timer := 0.0
var target_position := Vector2.ZERO

func _ready() -> void:
	nav_agent.path_desired_distance = 6.0
	nav_agent.target_desired_distance = 6.0
	var variants := [84, 85, 96, 97]
	sprite.texture = _load_png_texture("res://assets/game/tiny-dungeon/tile_%04d.png" % variants.pick_random())
	sprite.scale = Vector2(2.1, 2.1)

	if game_state:
		game_state.resources_changed.connect(_on_resources_changed)

	_pick_random_destination()

func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_process_idle(delta)
		State.WALKING, State.FLEEING:
			_process_walking()
		State.CELEBRATING:
			_process_celebrating(delta)

func _process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	idle_timer -= delta
	sprite.scale = Vector2(2.1, 2.1)
	if idle_timer <= 0.0:
		_pick_random_destination()

func _process_walking() -> void:
	if global_position.distance_to(target_position) < 8.0:
		state = State.IDLE
		idle_timer = randf_range(1.5, 4.0)
		return

	var direction := (target_position - global_position).normalized()
	var speed := SPEED_FLEEING if state == State.FLEEING else SPEED_NORMAL
	velocity = direction * speed
	sprite.flip_h = velocity.x < 0.0
	move_and_slide()

func _process_celebrating(delta: float) -> void:
	velocity = Vector2.ZERO
	celebration_timer -= delta
	sprite.scale = Vector2(2.1, 2.1 + sin(Time.get_ticks_msec() * 0.02) * 0.22)
	if celebration_timer <= 0.0:
		state = State.IDLE
		idle_timer = randf_range(1.0, 2.5)

func _pick_random_destination() -> void:
	var city_renderer = get_tree().get_first_node_in_group("city_renderer")
	var destination := global_position + Vector2(randf_range(-180, 180), randf_range(-100, 100))
	if city_renderer:
		destination = city_renderer.get_random_walkable_point()

	target_position = destination
	nav_agent.target_position = destination
	state = State.WALKING

func _on_resources_changed() -> void:
	if not game_state:
		return

	if game_state.is_flood or game_state.is_plague or game_state.food <= 0.0 or game_state.water <= 0.0:
		state = State.FLEEING
		var flee_direction := (global_position - Vector2.ZERO).normalized()
		if flee_direction == Vector2.ZERO:
			flee_direction = Vector2.RIGHT
		target_position = global_position + flee_direction * 240.0
		nav_agent.target_position = target_position
	elif game_state.happiness > 82.0:
		state = State.CELEBRATING
		celebration_timer = randf_range(1.4, 3.2)

func _load_png_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)

	var image := Image.load_from_file(path)
	if image == null:
		push_warning("Imagem nao encontrada: %s" % path)
		return null
	return ImageTexture.create_from_image(image)
