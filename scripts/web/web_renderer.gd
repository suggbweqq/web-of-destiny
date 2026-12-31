class_name WebRenderer
extends Node3D

## Renders taut/slack 3D web lines connecting the character's hand to the anchor point,
## plus brief web-zip tether bursts. Uses ImmediateMesh for zero-allocation dynamic geometry.

var _mesh_instance: MeshInstance3D
var _mesh: ImmediateMesh
var _material: StandardMaterial3D
var _anchor_marker: MeshInstance3D
var _marker_mat: StandardMaterial3D

var _zip_active: bool = false
var _zip_timer: float = 0.0
var _zip_start: Vector3 = Vector3.ZERO
var _zip_end: Vector3 = Vector3.ZERO

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY

	_mesh = ImmediateMesh.new()
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _mesh
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = Color(0.9, 0.96, 1.0, 0.95)
	_material.emission_enabled = true
	_material.emission = Color(0.7, 0.92, 1.0)
	_material.emission_energy_multiplier = 1.4
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh_instance.material_override = _material
	add_child(_mesh_instance)

	_anchor_marker = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	sphere.radial_segments = 8
	sphere.rings = 4
	_anchor_marker.mesh = sphere
	_anchor_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.albedo_color = Color(0.28, 0.95, 1.0, 0.9)
	_anchor_marker.material_override = _marker_mat
	_anchor_marker.visible = false
	add_child(_anchor_marker)

func set_web_color(color: Color) -> void:
	if _material != null:
		_material.albedo_color = color
		_material.emission = color
	if _marker_mat != null:
		_marker_mat.albedo_color = color

func trigger_zip_line(start_pos: Vector3, end_pos: Vector3, duration: float = 0.22) -> void:
	_zip_active = true
	_zip_timer = duration
	_zip_start = start_pos
	_zip_end = end_pos

func update_web(delta: float, active_swing: bool, start_pos: Vector3, end_pos: Vector3, sag: float = 0.0) -> void:
	_mesh.clear_surfaces()

	if _zip_active:
		_zip_timer -= delta
		if _zip_timer <= 0.0:
			_zip_active = false
		else:
			_draw_ribbon(_zip_start, _zip_end, 0.09, 0.0, 6)
			_anchor_marker.visible = true
			_anchor_marker.global_position = _zip_end
			return

	if not active_swing:
		_anchor_marker.visible = false
		return

	_anchor_marker.visible = true
	_anchor_marker.global_position = end_pos
	_draw_ribbon(start_pos, end_pos, 0.065, sag, 10)

func _draw_ribbon(a: Vector3, b: Vector3, half_width: float, sag: float, segments: int) -> void:
	var ab: Vector3 = b - a
	var length: float = ab.length()
	if length < 0.05:
		return
	var dir: Vector3 = ab / length
	var ref_up: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var side_a: Vector3 = dir.cross(ref_up).normalized() * half_width
	var side_b: Vector3 = dir.cross(side_a).normalized() * half_width

	# Two crossed ribbons ensure web stays thick and visible from every camera angle
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var p: Vector3 = a.lerp(b, t)
		p.y -= sin(t * PI) * sag
		_mesh.surface_add_vertex(p - side_a)
		_mesh.surface_add_vertex(p + side_a)
	_mesh.surface_end()

	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var p: Vector3 = a.lerp(b, t)
		p.y -= sin(t * PI) * sag
		_mesh.surface_add_vertex(p - side_b)
		_mesh.surface_add_vertex(p + side_b)
	_mesh.surface_end()
