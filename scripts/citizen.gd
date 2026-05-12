extends CharacterBody2D

enum State { IDLE, WALKING, WORKING, FLEEING, CELEBRATING, DYING }

const FILITINHO_ROOT := "res://assets/imported/characters/filitinho"
const ROLES := ["farmer", "trader", "builder", "villager", "soldier", "priest"]
const SPEED_WALK := 38.0
const SPEED_FLEE := 72.0

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var state: State = State.IDLE
var role: String = "villager"

var _idle_timer := 0.0
var _work_timer := 0.0
var _celebrate_timer := 0.0
var _current_building := ""
var _on_leave_callback: Callable = Callable()
var _target_position := Vector2.ZERO

func _ready() -> void:
	role = ROLES.pick_random()
	nav_agent.path_desired_distance = 6.0
	nav_agent.target_desired_distance = 10.0
	nav_agent.avoidance_enabled = true
	_idle_timer = randf_range(0.5, 2.5)
	_setup_sprite_frames()
	_apply_role_tint()

func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_process_idle(delta)
		State.WALKING:
			_process_walking()
		State.WORKING:
			_process_working(delta)
		State.FLEEING:
			_process_fleeing()
		State.CELEBRATING:
			_process_celebrating(delta)
		State.DYING:
			pass

func _process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	_play("idle")
	_idle_timer -= delta
	if _idle_timer <= 0.0:
		_wander()

func _wander() -> void:
	var city_renderer = get_tree().get_first_node_in_group("city_renderer")
	var destination := global_position + Vector2(randf_range(-120.0, 120.0), randf_range(-60.0, 60.0))
	if city_renderer:
		destination = city_renderer.get_random_walkable_point()
	_set_target(destination)
	state = State.WALKING

func _process_walking() -> void:
	var distance := global_position.distance_to(_target_position)
	if distance <= nav_agent.target_desired_distance:
		_arrive()
		return

	var direction := (_target_position - global_position).normalized()
	velocity = direction * SPEED_WALK
	move_and_slide()
	sprite.flip_h = velocity.x < 0.0
	_play("run")

func _arrive() -> void:
	velocity = Vector2.ZERO
	if _current_building != "":
		state = State.WORKING
		_work_timer = randf_range(3.5, 8.0)
		_play("work")
	else:
		state = State.IDLE
		_idle_timer = randf_range(1.5, 4.0)

func _process_working(delta: float) -> void:
	velocity = Vector2.ZERO
	_play("work")
	_work_timer -= delta
	if _work_timer <= 0.0:
		_leave_building()

func _leave_building() -> void:
	if _on_leave_callback.is_valid():
		_on_leave_callback.call(_current_building)
	_current_building = ""
	_on_leave_callback = Callable()

	_set_target(global_position + Vector2(randf_range(-80.0, 80.0), randf_range(-40.0, 40.0)))
	state = State.WALKING
	_play("run")

func _process_fleeing() -> void:
	if global_position.distance_to(_target_position) <= nav_agent.target_desired_distance:
		_pick_flee_target()
		return

	var direction := (_target_position - global_position).normalized()
	velocity = direction * SPEED_FLEE
	move_and_slide()
	sprite.flip_h = velocity.x < 0.0
	_play("flee")

func _pick_flee_target() -> void:
	var flee_direction := (global_position - Vector2.ZERO).normalized()
	if flee_direction == Vector2.ZERO:
		flee_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	_set_target(global_position + flee_direction * randf_range(80.0, 180.0))

func start_fleeing() -> void:
	if _current_building != "" and _on_leave_callback.is_valid():
		_on_leave_callback.call(_current_building)
	_current_building = ""
	_on_leave_callback = Callable()
	state = State.FLEEING
	_pick_flee_target()

func _process_celebrating(delta: float) -> void:
	velocity = Vector2.ZERO
	_play("celebrate")
	sprite.scale = Vector2(0.08, 0.08 + sin(Time.get_ticks_msec() * 0.02) * 0.006)
	_celebrate_timer -= delta
	if _celebrate_timer <= 0.0:
		sprite.scale = Vector2(0.08, 0.08)
		state = State.IDLE
		_idle_timer = randf_range(1.0, 3.0)

func start_celebrating() -> void:
	if _current_building != "":
		return
	state = State.CELEBRATING
	_celebrate_timer = randf_range(2.0, 5.0)

func go_to(destination: Vector2, building_name: String, on_leave: Callable) -> void:
	if _current_building != "" and _on_leave_callback.is_valid():
		_on_leave_callback.call(_current_building)

	_current_building = building_name
	_on_leave_callback = on_leave
	_set_target(destination)
	state = State.WALKING

func _set_target(destination: Vector2) -> void:
	_target_position = destination
	nav_agent.target_position = destination

func die() -> void:
	state = State.DYING
	_play("die")
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(self):
		queue_free()

func _apply_role_tint() -> void:
	match role:
		"farmer":
			modulate = Color(0.85, 1.0, 0.75)
		"trader":
			modulate = Color(1.0, 0.95, 0.70)
		"soldier":
			modulate = Color(0.80, 0.85, 1.0)
		"priest":
			modulate = Color(1.0, 0.90, 1.0)
		_:
			modulate = Color.WHITE

func _setup_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add_animation(frames, "idle", "%s/idle/idle%04d.png", 7, 5.0)
	_add_animation(frames, "run", "%s/run/run%04d.png", 9, 10.0)
	_add_animation(frames, "work", "%s/idle/idle%04d.png", 7, 4.0)
	_add_animation(frames, "flee", "%s/run/run%04d.png", 9, 12.0)
	_add_animation(frames, "celebrate", "%s/jump/jump%04d.png", 4, 8.0)
	_add_animation(frames, "die", "%s/attack/ataque%04d.png", 5, 7.0)

	sprite.sprite_frames = frames
	sprite.centered = true
	sprite.scale = Vector2(0.08, 0.08)
	sprite.flip_h = randf() < 0.5
	_play("idle")

func _add_animation(frames: SpriteFrames, animation_name: String, path_pattern: String, frame_count: int, speed: float) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_loop(animation_name, animation_name != "die")
	frames.set_animation_speed(animation_name, speed)

	for index in range(frame_count):
		var texture := _load_png_texture(path_pattern % [FILITINHO_ROOT, index])
		if texture:
			frames.add_frame(animation_name, texture)

func _play(animation_name: String) -> void:
	if not sprite or not sprite.sprite_frames:
		return
	var fallback := "idle"
	var selected := animation_name if sprite.sprite_frames.has_animation(animation_name) else fallback
	if sprite.animation != selected:
		sprite.play(selected)

func _load_png_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)

	var image := Image.load_from_file(path)
	if image == null:
		push_warning("Imagem nao encontrada: %s" % path)
		return null
	return ImageTexture.create_from_image(image)
