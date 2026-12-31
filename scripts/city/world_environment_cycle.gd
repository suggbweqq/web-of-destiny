class_name WorldEnvironmentCycle
extends Node3D

## Dynamic day/night cycle, procedural sky, atmospheric fog, sun/moon lighting,
## and weather controller (clear, fog, rain). Scales automatically with GraphicsManager.

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var env_res: Environment
var rain_particles: GPUParticles3D
var target_follow: Node3D

var _weather_timer: float = 0.0

func _ready() -> void:
	_setup_environment()
	_setup_rain()
	apply_time_and_weather(GameState.time_of_day, GameState.current_weather)
	if not GraphicsManager.preset_applied.is_connected(_on_preset_applied):
		GraphicsManager.preset_applied.connect(_on_preset_applied)

func _setup_environment() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.11, 0.24, 0.48)
	sky_mat.sky_horizon_color = Color(0.68, 0.56, 0.48)
	sky_mat.ground_bottom_color = Color(0.06, 0.08, 0.13)
	sky_mat.ground_horizon_color = Color(0.28, 0.3, 0.36)

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat

	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_energy = 0.65
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.fog_enabled = true
	env_res.fog_density = 0.0028
	env_res.fog_light_color = Color(0.55, 0.62, 0.74)
	env_res.glow_enabled = not OS.has_feature("web")
	env_res.glow_intensity = 0.45
	env_res.glow_bloom = 0.2

	world_env = WorldEnvironment.new()
	world_env.environment = env_res
	world_env.add_to_group("scalable_world_env")
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 135.0
	sun_light.add_to_group("scalable_sun")
	add_child(sun_light)

func _setup_rain() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.amount = int(GraphicsManager.get_preset_data()["rain_amount"])
	rain_particles.lifetime = 0.9
	rain_particles.emitting = false
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(36.0, 2.0, 36.0)
	pm.direction = Vector3(0.08, -1.0, 0.04)
	pm.spread = 3.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 32.0
	pm.gravity = Vector3(0.0, -12.0, 0.0)
	rain_particles.process_material = pm

	var drop: BoxMesh = BoxMesh.new()
	drop.size = Vector3(0.04, 1.35, 0.04)
	var d_mat: StandardMaterial3D = StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	d_mat.albedo_color = Color(0.66, 0.84, 1.0, 0.5)
	drop.material = d_mat
	rain_particles.draw_pass_1 = drop
	add_child(rain_particles)

func _on_preset_applied(_name: String) -> void:
	if rain_particles != null:
		rain_particles.amount = int(GraphicsManager.get_preset_data()["rain_amount"])

func set_weather(weather: String) -> void:
	GameState.current_weather = weather
	apply_time_and_weather(GameState.time_of_day, weather)

func _process(delta: float) -> void:
	if GameState.is_paused:
		return
	if target_follow != null and rain_particles != null:
		rain_particles.global_position = target_follow.global_position + Vector3(0.0, 20.0, 0.0)

	if bool(GameState.settings.get("auto_day_night", true)):
		GameState.time_of_day = fmod(GameState.time_of_day + delta * 0.045, 24.0)
		_weather_timer += delta
		if _weather_timer > 95.0:
			_weather_timer = 0.0
			var options: Array[String] = ["clear", "clear", "fog", "rain"]
			GameState.current_weather = options[randi() % options.size()]
		apply_time_and_weather(GameState.time_of_day, GameState.current_weather)

func apply_time_and_weather(hour: float, weather: String) -> void:
	if sun_light == null or sky_mat == null or env_res == null:
		return

	var sun_angle: float = ((hour - 6.0) / 24.0) * TAU
	var elev: float = sin(sun_angle) # -1 midnight, 0 sunrise/sunset, +1 noon
	var daylight: float = clampf((elev + 0.15) / 0.85, 0.0, 1.0)
	var golden: float = clampf(1.0 - absf(elev - 0.12) * 3.8, 0.0, 1.0) * daylight

	sun_light.rotation = Vector3(-lerpf(0.35, 1.15, clampf(elev, 0.0, 1.0)), -0.6 + cos(sun_angle) * 0.65, 0.0)
	var noon_col: Color = Color(1.0, 0.96, 0.9)
	var dusk_col: Color = Color(1.0, 0.62, 0.38)
	var night_col: Color = Color(0.36, 0.5, 0.82)
	sun_light.light_color = night_col.lerp(noon_col.lerp(dusk_col, golden * 0.78), daylight)
	sun_light.light_energy = lerpf(0.35, 1.55, daylight) * (0.65 if weather == "rain" else 1.0)

	var top_day: Color = Color(0.14, 0.36, 0.72)
	var top_night: Color = Color(0.03, 0.05, 0.12)
	var hor_day: Color = Color(0.66, 0.78, 0.92).lerp(Color(0.95, 0.58, 0.38), golden * 0.75)
	var hor_night: Color = Color(0.08, 0.12, 0.24)
	sky_mat.sky_top_color = top_night.lerp(top_day, daylight)
	sky_mat.sky_horizon_color = hor_night.lerp(hor_day, daylight)
	env_res.ambient_light_energy = lerpf(0.32, 0.75, daylight)

	var base_fog: float = float(GraphicsManager.get_preset_data()["fog_density"])
	if weather == "fog":
		env_res.fog_density = base_fog * 2.4
		rain_particles.emitting = false
	elif weather == "rain":
		env_res.fog_density = base_fog * 1.65
		rain_particles.emitting = true
	else:
		env_res.fog_density = base_fog
		rain_particles.emitting = false
	env_res.fog_light_color = sky_mat.sky_horizon_color
