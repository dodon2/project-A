extends Node3D

const Constants = preload("res://scripts/constants.gd")

var sun: DirectionalLight3D
var environment_node: WorldEnvironment
var weather: Constants.Weather = Constants.Weather.SUNNY
var weather_timer: float = 0.0
var weather_change_interval: float = 1800.0

var rain_particles: GPUParticles3D
var fog_density: float = 0.0

func _ready():
	setup_lighting()
	setup_environment()
	setup_weather_effects()

func setup_lighting():
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)

func setup_environment():
	environment_node = WorldEnvironment.new()
	var env = Environment.new()
	
	env.background_mode = Environment.BG_COLOR
	env.background_color = Constants.COLORS["background"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Constants.COLORS["main_gray"]
	env.ambient_light_energy = 0.5
	
	env.fog_enabled = true
	env.fog_light_color = Constants.COLORS["main_gray"]
	env.fog_density = 0.001
	
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.9
	env.adjustment_contrast = 1.2
	env.adjustment_saturation = 0.7
	
	environment_node.environment = env
	add_child(environment_node)

func setup_weather_effects():
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.emitting = false
	rain_particles.amount = 1000
	rain_particles.lifetime = 2.0
	rain_particles.visibility_aabb = AABB(Vector3(-500, 0, -500), Vector3(1000, 100, 1000))
	
	var process_material = ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = Vector3(500, 0, 500)
	process_material.direction = Vector3(0, -1, 0)
	process_material.initial_velocity_min = 20.0
	process_material.initial_velocity_max = 30.0
	process_material.gravity = Vector3(0, -20, 0)
	
	rain_particles.process_material = process_material
	rain_particles.position.y = 50
	
	add_child(rain_particles)

func _process(delta):
	update_time_lighting()
	update_weather(delta)

func update_time_lighting():
	if not GameState:
		return
	
	var hour = GameState.current_hour
	var minute = GameState.current_minute
	
	var time_factor = (hour + minute / 60.0) / 24.0
	
	var is_day = hour >= Constants.DAY_START and hour < Constants.NIGHT_START
	
	if is_day:
		var day_progress = (hour - Constants.DAY_START) / float(Constants.NIGHT_START - Constants.DAY_START)
		sun.light_energy = 1.0 - abs(day_progress - 0.5) * 0.4
		sun.rotation_degrees.x = -30 + day_progress * 60
	else:
		sun.light_energy = 0.2
		sun.rotation_degrees.x = -60
	
	var env = environment_node.environment
	if is_day:
		env.background_color = Constants.COLORS["background"]
		env.ambient_light_energy = 0.5
	else:
		env.background_color = Constants.COLORS["background"] * 0.3
		env.ambient_light_energy = 0.2

func update_weather(delta):
	weather_timer += delta
	
	if weather_timer >= weather_change_interval:
		weather_timer = 0.0
		change_weather()
	
	apply_weather_effects()

func change_weather():
	var rand = randf()
	
	if rand < 0.4:
		weather = Constants.Weather.SUNNY
	elif rand < 0.6:
		weather = Constants.Weather.CLOUDY
	elif rand < 0.8:
		weather = Constants.Weather.RAIN
	else:
		weather = Constants.Weather.FOG

func apply_weather_effects():
	var env = environment_node.environment
	
	match weather:
		Constants.Weather.SUNNY:
			rain_particles.emitting = false
			fog_density = lerp(fog_density, 0.001, 0.1)
			env.fog_density = fog_density
			env.adjustment_brightness = 0.9
		
		Constants.Weather.CLOUDY:
			rain_particles.emitting = false
			fog_density = lerp(fog_density, 0.002, 0.1)
			env.fog_density = fog_density
			env.adjustment_brightness = 0.7
		
		Constants.Weather.RAIN:
			rain_particles.emitting = true
			fog_density = lerp(fog_density, 0.003, 0.1)
			env.fog_density = fog_density
			env.adjustment_brightness = 0.6
		
		Constants.Weather.FOG:
			rain_particles.emitting = false
			fog_density = lerp(fog_density, 0.01, 0.1)
			env.fog_density = fog_density
			env.adjustment_brightness = 0.5

func get_current_weather() -> String:
	match weather:
		Constants.Weather.SUNNY:
			return "Солнечно"
		Constants.Weather.CLOUDY:
			return "Облачно"
		Constants.Weather.RAIN:
			return "Дождь"
		Constants.Weather.FOG:
			return "Туман"
	return "Неизвестно"
