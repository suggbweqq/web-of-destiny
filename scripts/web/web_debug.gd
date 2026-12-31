class_name WebDebug
extends Node3D

## Toggleable 3D visualizer for tether anchor point, tension force vector,
## velocity vector, and wall surface normal.

var enabled: bool = false
var _mesh_instance: MeshInstance3D
var _mesh: ImmediateMesh
var _material: StandardMaterial3D

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_mesh = ImmediateMesh.new()
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _mesh
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_mesh_instance.material_override = _material
	add_child(_mesh_instance)
	enabled = bool(GameState.settings.get("debug_web_vectors", false))
	GameState.debug_mode_changed.connect(_on_debug_changed)

func _on_debug_changed(val: bool) -> void:
	enabled = val
	if not enabled:
		_mesh.clear_surfaces()

func draw_vectors(
	player_pos: Vector3,
	velocity: Vector3,
	is_swinging: bool,
	anchor: Vector3,
	tension: Vector3,
	wall_active: bool,
	wall_normal: Vector3
) -> void:
	_mesh.clear_surfaces()
	if not enabled:
		return

	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	# Green: velocity vector
	_mesh.surface_set_color(Color(0.2, 1.0, 0.35))
	_mesh.surface_add_vertex(player_pos + Vector3.UP)
	_mesh.surface_add_vertex(player_pos + Vector3.UP + velocity * 0.25)

	# Cyan: tether line & anchor cross
	if is_swinging:
		_mesh.surface_set_color(Color(0.15, 0.95, 1.0))
		_mesh.surface_add_vertex(player_pos + Vector3.UP)
		_mesh.surface_add_vertex(anchor)
		_draw_cross(anchor, 0.9, Color(1.0, 0.92, 0.15))

		# Red: tension force vector
		_mesh.surface_set_color(Color(1.0, 0.25, 0.25))
		_mesh.surface_add_vertex(player_pos + Vector3.UP)
		_mesh.surface_add_vertex(player_pos + Vector3.UP + tension.limit_length(45.0) * 0.15)

	# Magenta: wall normal
	if wall_active:
		_mesh.surface_set_color(Color(1.0, 0.3, 0.9))
		_mesh.surface_add_vertex(player_pos + Vector3.UP)
		_mesh.surface_add_vertex(player_pos + Vector3.UP + wall_normal * 3.0)

	_mesh.surface_end()

func _draw_cross(c: Vector3, s: float, col: Color) -> void:
	_mesh.surface_set_color(col)
	_mesh.surface_add_vertex(c - Vector3(s, 0, 0))
	_mesh.surface_add_vertex(c + Vector3(s, 0, 0))
	_mesh.surface_add_vertex(c - Vector3(0, s, 0))
	_mesh.surface_add_vertex(c + Vector3(0, s, 0))
	_mesh.surface_add_vertex(c - Vector3(0, 0, s))
	_mesh.surface_add_vertex(c + Vector3(0, 0, s))
