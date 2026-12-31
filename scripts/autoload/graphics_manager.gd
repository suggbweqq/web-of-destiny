extends Node

## Manages scalable Android graphics presets, viewport resolution scaling, FPS cap,
## shadow quality, fog distance, and dynamic environment updates.

signal preset_applied(preset_name: String)

var PRESETS: Dictionary = {
	"low": {
		"resolution_scale": 0.65,
		"shadows": false,
		"shadow_size": 1024,
		"fog_enabled": true,
		"fog_density": 0.0042,
		"glow_enabled": false,
		"view_distance": 260.0,
		"rain_amount": 180,
		"traffic_budget": 10,
	},
	"medium": {
		"resolution_scale": 0.85,
		"shadows": true,
		"shadow_size": 2048,
		"fog_enabled": true,
		"fog_density": 0.0028,
		"glow_enabled": true,
		"view_distance": 380.0,
		"rain_amount": 420,
		"traffic_budget": 20,
	},
	"high": {
		"resolution_scale": 1.0,
		"shadows": true,
		"shadow_size": 4096,
		"fog_enabled": true,
		"fog_density": 0.0019,
		"glow_enabled": true,
		"view_distance": 520.0,
		"rain_amount": 800,
		"traffic_budget": 32,
	},
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_current_settings()

func get_preset_data() -> Dictionary:
	var preset_name: String = str(GameState.settings.get("graphics_preset", "medium"))
	if PRESETS.has(preset_name):
		return PRESETS[preset_name] as Dictionary
	return PRESETS["medium"] as Dictionary

func apply_current_settings() -> void:
	var preset_name: String = str(GameState.settings.get("graphics_preset", "medium"))
	var preset: Dictionary = get_preset_data()
	var res_scale: float = clampf(float(GameState.settings.get("resolution_scale", preset["resolution_scale"])), 0.5, 1.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_scale = res_scale
		vp.msaa_3d = Viewport.MSAA_2X if preset_name == "high" else Viewport.MSAA_DISABLED

	var target_fps: int = int(GameState.settings.get("target_fps", 60))
	Engine.max_fps = clampi(target_fps, 24, 120)

	# Propagate to active sun/world env/camera if present
	var tree: SceneTree = get_tree()
	if tree != null:
		for node: Node in tree.get_nodes_in_group("scalable_sun"):
			if node is DirectionalLight3D:
				(node as DirectionalLight3D).shadow_enabled = bool(preset["shadows"])
		for node: Node in tree.get_nodes_in_group("scalable_world_env"):
			if node is WorldEnvironment:
				var env: Environment = (node as WorldEnvironment).environment
				if env != null:
					env.fog_enabled = bool(preset["fog_enabled"])
					env.fog_density = float(preset["fog_density"])
					env.glow_enabled = bool(preset["glow_enabled"]) and not OS.has_feature("web")
		for node: Node in tree.get_nodes_in_group("scalable_camera"):
			if node is Camera3D:
				(node as Camera3D).far = float(preset["view_distance"])

	preset_applied.emit(preset_name)
