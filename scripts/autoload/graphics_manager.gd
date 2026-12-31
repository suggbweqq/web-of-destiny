extends Node

## Manages scalable Android graphics presets (Low / Medium / High),
## tuned specifically so budget/low-end phones maintain smooth gameplay FPS
## while High preset delivers full draw distance, reflections, and rich city density.

signal preset_applied(preset_name: String)

var PRESETS: Dictionary = {
	"low": {
		"label": "LOW (Battery / Low-End)",
		"resolution_scale": 0.58,
		"target_fps": 30,
		"shadows": false,
		"shadow_distance": 0.0,
		"fog_enabled": true,
		"fog_density": 0.0044,
		"glow_enabled": false,
		"view_distance": 200.0,
		"rain_amount": 80,
		"traffic_budget": 6,
		"ped_budget": 8,
		"props_far": 85.0,
	},
	"medium": {
		"label": "MEDIUM (Balanced)",
		"resolution_scale": 0.8,
		"target_fps": 60,
		"shadows": true,
		"shadow_distance": 95.0,
		"fog_enabled": true,
		"fog_density": 0.0028,
		"glow_enabled": false,
		"view_distance": 310.0,
		"rain_amount": 260,
		"traffic_budget": 14,
		"ped_budget": 14,
		"props_far": 145.0,
	},
	"high": {
		"label": "HIGH (Best Visuals)",
		"resolution_scale": 1.0,
		"target_fps": 60,
		"shadows": true,
		"shadow_distance": 160.0,
		"fog_enabled": true,
		"fog_density": 0.0018,
		"glow_enabled": true,
		"view_distance": 440.0,
		"rain_amount": 550,
		"traffic_budget": 24,
		"ped_budget": 22,
		"props_far": 220.0,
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

func select_preset(preset_name: String) -> void:
	if not PRESETS.has(preset_name):
		return
	var p: Dictionary = PRESETS[preset_name] as Dictionary
	GameState.settings["graphics_preset"] = preset_name
	GameState.settings["resolution_scale"] = float(p["resolution_scale"])
	GameState.settings["target_fps"] = int(p["target_fps"])
	apply_current_settings()
	GameState.state_changed.emit()

func apply_current_settings() -> void:
	var preset_name: String = str(GameState.settings.get("graphics_preset", "medium"))
	var preset: Dictionary = get_preset_data()
	var res_scale: float = clampf(float(GameState.settings.get("resolution_scale", preset["resolution_scale"])), 0.5, 1.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_scale = res_scale
		vp.msaa_3d = Viewport.MSAA_2X if preset_name == "high" else Viewport.MSAA_DISABLED
		vp.use_debanding = preset_name == "high"

	var target_fps: int = int(GameState.settings.get("target_fps", preset["target_fps"]))
	Engine.max_fps = clampi(target_fps, 24, 120)

	var tree: SceneTree = get_tree()
	if tree != null:
		for node: Node in tree.get_nodes_in_group("scalable_sun"):
			if node is DirectionalLight3D:
				var sun: DirectionalLight3D = node as DirectionalLight3D
				sun.shadow_enabled = bool(preset["shadows"])
				sun.directional_shadow_max_distance = float(preset["shadow_distance"])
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
		var props_far: float = float(preset["props_far"])
		for p_node: Node in tree.get_nodes_in_group("scalable_props"):
			if p_node is GeometryInstance3D:
				(p_node as GeometryInstance3D).visibility_range_end = props_far
		for lamp_node: Node in tree.get_nodes_in_group("city_lamps"):
			if lamp_node is GeometryInstance3D:
				(lamp_node as GeometryInstance3D).visibility_range_end = props_far + 60.0

	preset_applied.emit(preset_name)
