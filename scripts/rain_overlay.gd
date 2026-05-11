extends Node2D

@export var enabled_without_game_state := false
@export var emission_rect := Vector2(980.0, 560.0)
@export var rain_amount := 650
@export var rain_speed := 760.0
@export var splash_amount := 120
@export var ground_y := 130.0

@onready var game_state = get_tree().get_first_node_in_group("game_state")

var particles: GPUParticles2D
var splashes: GPUParticles2D
var tint_rect: ColorRect
var current_intensity := 0.0
var target_intensity := 0.0

func _ready() -> void:
	z_index = 80
	_build_particles()
	_build_splashes()
	_build_tint()

	if game_state:
		game_state.resources_changed.connect(_sync_visibility)

	_sync_visibility()

func _process(delta: float) -> void:
	current_intensity = move_toward(current_intensity, target_intensity, delta * 1.8)
	_apply_intensity(current_intensity)

func _build_particles() -> void:
	particles = GPUParticles2D.new()
	particles.name = "RainParticles"
	particles.texture = _load_png_texture("res://assets/imported/weather/rain/Raindrop.png")
	particles.amount = rain_amount
	particles.lifetime = 1.25
	particles.preprocess = 1.25
	particles.local_coords = true
	particles.position = Vector2(0.0, -260.0)
	particles.emitting = false
	add_child(particles)

	var rain_process := ParticleProcessMaterial.new()
	rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_process.emission_box_extents = Vector3(emission_rect.x * 0.5, 8.0, 1.0)
	rain_process.direction = Vector3(0.22, 1.0, 0.0)
	rain_process.spread = 5.0
	rain_process.gravity = Vector3(0.0, rain_speed, 0.0)
	rain_process.initial_velocity_min = 260.0
	rain_process.initial_velocity_max = 430.0
	rain_process.scale_min = 1.4
	rain_process.scale_max = 2.4
	rain_process.color = Color(0.55, 0.72, 1.0, 0.62)
	particles.process_material = rain_process

func _build_splashes() -> void:
	splashes = GPUParticles2D.new()
	splashes.name = "SplashParticles"
	splashes.texture = _load_png_texture("res://assets/imported/weather/rain/Splash.png")
	splashes.amount = splash_amount
	splashes.lifetime = 0.38
	splashes.preprocess = 0.38
	splashes.local_coords = true
	splashes.position = Vector2(0.0, ground_y)
	splashes.emitting = false
	add_child(splashes)

	var splash_process := ParticleProcessMaterial.new()
	splash_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	splash_process.emission_box_extents = Vector3(emission_rect.x * 0.5, 18.0, 1.0)
	splash_process.direction = Vector3(0.0, -1.0, 0.0)
	splash_process.spread = 80.0
	splash_process.gravity = Vector3(0.0, 360.0, 0.0)
	splash_process.initial_velocity_min = 18.0
	splash_process.initial_velocity_max = 62.0
	splash_process.scale_min = 1.3
	splash_process.scale_max = 2.4
	splash_process.color = Color(0.58, 0.78, 1.0, 0.42)
	splashes.process_material = splash_process

func _build_tint() -> void:
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = "StormCanvas"
	canvas_layer.layer = 1
	add_child(canvas_layer)

	tint_rect = ColorRect.new()
	tint_rect.name = "StormTint"
	tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint_rect.color = Color(0.05, 0.09, 0.16, 0.0)
	tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas_layer.add_child(tint_rect)

func _sync_visibility() -> void:
	target_intensity = 0.45 if enabled_without_game_state else 0.0
	if game_state:
		target_intensity = _flood_intensity() if game_state.is_flood else 0.0

func _flood_intensity() -> float:
	var resource_pressure := 0.0
	resource_pressure += clamp((65.0 - game_state.happiness) / 65.0, 0.0, 1.0) * 0.18
	resource_pressure += clamp((70.0 - game_state.health) / 70.0, 0.0, 1.0) * 0.12
	resource_pressure += clamp((80.0 - game_state.food) / 80.0, 0.0, 1.0) * 0.10
	return clamp(0.62 + resource_pressure, 0.62, 1.0)

func _apply_intensity(intensity: float) -> void:
	visible = intensity > 0.01
	if particles:
		particles.emitting = intensity > 0.04
		particles.amount_ratio = intensity
	if splashes:
		splashes.emitting = intensity > 0.2
		splashes.amount_ratio = max(0.0, intensity - 0.2) / 0.8
	if tint_rect:
		tint_rect.color = Color(0.04, 0.08, 0.14, intensity * 0.34)

func _load_png_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)

	var image := Image.load_from_file(path)
	if image == null:
		push_warning("Imagem nao encontrada: %s" % path)
		return null
	return ImageTexture.create_from_image(image)
