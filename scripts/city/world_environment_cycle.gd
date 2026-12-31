class_name WorldEnvironmentCycle
extends Node3D

## Realistic 24-hour day/night cycle mapped to 4 REAL hours (14,400 seconds = 1 game day).
## Smoothly transitions across Morning, Bright Day, Golden Evening, and Moonlit Night
## while keeping buildings, river, trees, and the hero clearly lit — never crushed black.

const GAME_HOURS_PER_REAL_SECOND: float = 24.0 / 14400.0

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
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
	sky_mat.sky_top_color = Color(0.24, 0.52, 0.88)
	sky_mat.sky_horizon_color = Color(0.76, 0.85, 0.94)
	sky_mat.ground_bottom_color = Color(0.26, 0.3, 0.35)
	sky_mat.ground_horizon_color = Color(0.62, 0.72, 0.82)
	sky_mat.sun_angle_max = 12.0

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat

	env_res = Environment.new()
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_energy = 1.05
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.1
	env_res.fog_enabled = true
	env_res.fog_density = 0.0018
	env_res.fog_light_color = Color(0.72, 0.82, 0.92)
	env_res.glow_enabled = not OS.has_feature("web")
	env_res.glow_intensity = 0.35
	env_res.glow_bloom = 0.14

	world_env = WorldEnvironment.new()
	world_env.environment = env_res
	world_env.add_to_group("scalable_world_env")
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 160.0
	sun_light.add_to_group("scalable_sun")
	add_child(sun_light)

	# Soft hemisphere bounce light prevents dark skyscraper walls from turning black
	fill_light = DirectionalLight3D.new()
	fill_light.shadow_enabled = false
	fill_light.rotation_degrees = Vector3(24.0, 140.0, 0.0)
	fill_light.light_color = Color(0.72, 0.84, 1.0)
	fill_light.light_energy = 0.42
	add_child(fill_light)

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
	d_mat.albedo_color = Color(0.72, 0.88, 1.0, 0.45)
	drop.material = d_mat
	rain_particles.draw_pass_1 = drop
	add_child(rain_particles)

func _on_preset_applied(_name: String) -> void:
	if rain_particles != null:
		rain_particles.amount = int(GraphicsManager.get_preset_data()["rain_amount"])

func set_weather(weather: String) -> void:
	GameState.current_weather = weather
	apply_time_and_weather(GameState.time_of_day, weather)

func set_time_of_day(hour: float) -> void:
	GameState.time_of_day = fposmod(hour, 24.0)
	apply_time_and_weather(GameState.time_of_day, GameState.current_weather)

func _process(delta: float) -> void:
	if GameState.is_paused:
		return
	if target_follow != null and rain_particles != null:
		rain_particles.global_position = target_follow.global_position + Vector3(0.0, 20.0, 0.0)

	if bool(GameState.settings.get("auto_day_night", true)):
		GameState.time_of_day = fposmod(GameState.time_of_day + delta * GAME_HOURS_PER_REAL_SECOND, 24.0)
		_weather_timer += delta
		if _weather_timer > 180.0:
			_weather_timer = 0.0
			var options: Array[String] = ["clear", "clear", "clear", "fog", "rain"]
			GameState.current_weather = options[randi() % options.size()]
	apply_time_and_weather(GameState.time_of_day, GameState.current_weather)

func apply_time_and_weather(hour: float, weather: String) -> void:
	if sun_light == null or sky_mat == null or env_res == null:
		return

	var h: float = fposmod(hour, 24.0)
	var sun_angle: float = ((h - 6.0) / 24.0) * TAU
	var elev: float = sin(sun_angle) # -1 midnight, 0 sunrise/sunset, +1 noon
	var daylight: float = clampf((elev + 0.12) / 0.65, 0.0, 1.0)
	var morning_t: float = clampf(1.0 - absf(h - 7.0) / 2.6, 0.0, 1.0)
	var evening_t: float = clampf(1.0 - absf(h - 18.0) / 2.5, 0.0, 1.0)
	var night_t: float = 1.0 - daylight

	sun_light.rotation = Vector3(-lerpf(0.28, 1.18, clampf(elev, 0.0, 1.0)), -0.55 + cos(sun_angle) * 0.72, 0.0)

	var noon_col: Color = Color(1.0, 0.98, 0.92)
	var morn_col: Color = Color(1.0, 0.84, 0.66)
	var eve_col: Color = Color(1.0, 0.58, 0.34)
	var night_col: Color = Color(0.58, 0.72, 0.98)
	var sun_col: Color = noon_col.lerp(morn_col, morning_t * 0.7).lerp(eve_col, evening_t * 0.82)
	sun_light.light_color = night_col.lerp(sun_col, daylight)
	sun_light.light_energy = lerpf(0.55, 1.65, daylight) * (0.72 if weather == "rain" else 1.0)

	if fill_light != null:
		fill_light.light_color = Color(0.45, 0.58, 0.86).lerp(Color(0.76, 0.88, 1.0), daylight)
		fill_light.light_energy = lerpf(0.32, 0.52, daylight)

	# Sky palette: Crisp blue day, peach morning, amber/rose sunset, atmospheric indigo moonlit night
	var top_day: Color = Color(0.22, 0.5, 0.88)
	var top_morn: Color = Color(0.34, 0.56, 0.86)
	var top_eve: Color = Color(0.24, 0.28, 0.56)
	var top_night: Color = Color(0.08, 0.13, 0.26)
	var hor_day: Color = Color(0.74, 0.86, 0.96)
	var hor_morn: Color = Color(0.98, 0.78, 0.62)
	var hor_eve: Color = Color(0.98, 0.54, 0.36)
	var hor_night: Color = Color(0.18, 0.26, 0.44)

	var sky_t: Color = top_day.lerp(top_morn, morning_t * 0.7).lerp(top_eve, evening_t * 0.82)
	var sky_h: Color = hor_day.lerp(hor_morn, morning_t * 0.72).lerp(hor_eve, evening_t * 0.88)
	sky_mat.sky_top_color = top_night.lerp(sky_t, daylight)
	sky_mat.sky_horizon_color = hor_night.lerp(sky_h, daylight)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color.darkened(0.12)
	sky_mat.ground_bottom_color = Color(0.14, 0.18, 0.24).lerp(Color(0.32, 0.36, 0.42), daylight)

	env_res.ambient_light_energy = lerpf(0.62, 1.15, daylight)
	env_res.tonemap_exposure = lerpf(1.02, 1.12, daylight)

	var base_fog: float = float(GraphicsManager.get_preset_data()["fog_density"])
	if weather == "fog":
		env_res.fog_density = base_fog * 2.2
		rain_particles.emitting = false
	elif weather == "rain":
		env_res.fog_density = base_fog * 1.5
		rain_particles.emitting = true
	else:
		env_res.fog_density = base_fog * 0.75
		rain_particles.emitting = false
	env_res.fog_light_color = sky_mat.sky_horizon_color

	# Brighten streetlamp glow during evening/night
	var tree: SceneTree = get_tree()
	if tree != null:
		var lamp_energy: float = lerpf(0.15, 2.8, clampf(night_t + evening_t * 0.55, 0.0, 1.0))
		for n: Node in tree.get_nodes_in_group("city_lamps"):
			if n is MeshInstance3D:
				var m: Material = (n as MeshInstance3D).material_override
				if m is StandardMaterial3D:
					(m as StandardMaterial3D).emission_energy_multiplier = lamp_energy

static func get_period_label(hour: float) -> String:
	var h: float = fposmod(hour, 24.0)
	if h >= 5.0 and h < 10.5:
		return "Morning"
	elif h >= 10.5 and h < 16.5:
		return "Day"
	elif h >= 16.5 and h < 20.0:
		return "Evening"
	else:
		return "Night"
