class_name CombatVFX
extends Node3D

## Pooled non-graphic kinetic ring & web-pulse VFX for crisp mobile combat feedback.

var _pool: Array[MeshInstance3D] = []
var _timers: Array[float] = []
var _durations: Array[float] = []
var _target_scales: Array[float] = []

const POOL_SIZE: int = 8

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.65
	torus.outer_radius = 0.92
	torus.rings = 14
	torus.ring_segments = 6

	for i: int in range(POOL_SIZE):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = torus
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(0.25, 0.95, 1.0, 0.85)
		mi.material_override = mat
		add_child(mi)
		_pool.append(mi)
		_timers.append(0.0)
		_durations.append(0.3)
		_target_scales.append(2.0)

func spawn_ring(world_pos: Vector3, max_radius: float, color: Color, duration: float = 0.34) -> void:
	for i: int in range(POOL_SIZE):
		if _timers[i] <= 0.0:
			var mi: MeshInstance3D = _pool[i]
			mi.global_position = world_pos
			mi.scale = Vector3(0.2, 0.2, 0.2)
			mi.visible = true
			var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color = Color(color.r, color.g, color.b, 0.88)
			_timers[i] = duration
			_durations[i] = duration
			_target_scales[i] = max_radius
			return

func _process(delta: float) -> void:
	for i: int in range(POOL_SIZE):
		if _timers[i] > 0.0:
			_timers[i] -= delta
			var t: float = 1.0 - clampf(_timers[i] / maxf(_durations[i], 0.01), 0.0, 1.0)
			var s: float = lerpf(0.25, _target_scales[i], t)
			_pool[i].scale = Vector3(s, 0.35, s)
			var mat: StandardMaterial3D = _pool[i].material_override as StandardMaterial3D
			if mat != null:
				var c: Color = mat.albedo_color
				c.a = (1.0 - t) * 0.85
				mat.albedo_color = c
			if _timers[i] <= 0.0:
				_pool[i].visible = false
