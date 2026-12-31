class_name PlayerModel
extends Node3D

## Articulated 3D superhero rig built procedurally so every suit preset updates live
## materials, metallic/roughness, emissive web seams, visor glow, and aura trail color
## with zero external asset dependencies.

var body_root: Node3D
var torso: Node3D
var head: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_forearm_pivot: Node3D
var right_forearm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_shin_pivot: Node3D
var right_shin_pivot: Node3D
var hand_right_marker: Marker3D
var hand_left_marker: Marker3D
var speed_trail_particles: GPUParticles3D

var _mat_primary: StandardMaterial3D
var _mat_secondary: StandardMaterial3D
var _mat_accent: StandardMaterial3D
var _mat_visor: StandardMaterial3D
var _trail_mat: StandardMaterial3D
var current_web_color: Color = Color(0.88, 0.96, 1.0)

func _ready() -> void:
	_init_materials()
	_build_rig()
	apply_suit(GameState.selected_suit)
	if not GameState.suit_changed.is_connected(apply_suit):
		GameState.suit_changed.connect(apply_suit)

func _init_materials() -> void:
	_mat_primary = StandardMaterial3D.new()
	_mat_secondary = StandardMaterial3D.new()
	_mat_accent = StandardMaterial3D.new()
	_mat_accent.emission_enabled = true
	_mat_visor = StandardMaterial3D.new()
	_mat_visor.emission_enabled = true
	_mat_visor.roughness = 0.08
	_mat_visor.metallic = 0.55

	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

func _build_rig() -> void:
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	# Pelvis
	var pelvis: MeshInstance3D = _make_box(Vector3(0.42, 0.22, 0.26), _mat_secondary)
	pelvis.position = Vector3(0.0, 0.94, 0.0)
	body_root.add_child(pelvis)

	# Torso pivot
	torso = Node3D.new()
	torso.position = Vector3(0.0, 1.04, 0.0)
	body_root.add_child(torso)

	var chest: MeshInstance3D = _make_box(Vector3(0.5, 0.56, 0.3), _mat_primary)
	chest.position = Vector3(0.0, 0.28, 0.0)
	torso.add_child(chest)

	# Heroic shoulder pauldrons
	var sh_l: MeshInstance3D = _make_sphere(0.145, _mat_secondary)
	sh_l.position = Vector3(-0.31, 0.48, 0.0)
	torso.add_child(sh_l)
	var sh_r: MeshInstance3D = _make_sphere(0.145, _mat_secondary)
	sh_r.position = Vector3(0.31, 0.48, 0.0)
	torso.add_child(sh_r)

	# Glowing chest emblem (original diamond-web crest)
	var emblem_core: MeshInstance3D = _make_box(Vector3(0.15, 0.19, 0.05), _mat_accent)
	emblem_core.position = Vector3(0.0, 0.32, -0.15)
	emblem_core.rotation_degrees = Vector3(0.0, 0.0, 45.0)
	torso.add_child(emblem_core)

	var belt: MeshInstance3D = _make_box(Vector3(0.46, 0.07, 0.29), _mat_accent)
	belt.position = Vector3(0.0, 0.02, 0.0)
	torso.add_child(belt)

	# Head & expressive visor lenses
	head = Node3D.new()
	head.position = Vector3(0.0, 0.62, 0.0)
	torso.add_child(head)

	var skull: MeshInstance3D = _make_capsule(0.165, 0.12, _mat_primary)
	skull.position = Vector3(0.0, 0.15, 0.0)
	head.add_child(skull)

	var eye_l: MeshInstance3D = _make_box(Vector3(0.095, 0.055, 0.045), _mat_visor)
	eye_l.position = Vector3(-0.075, 0.17, -0.145)
	eye_l.rotation_degrees = Vector3(0.0, -18.0, 14.0)
	head.add_child(eye_l)

	var eye_r: MeshInstance3D = _make_box(Vector3(0.095, 0.055, 0.045), _mat_visor)
	eye_r.position = Vector3(0.075, 0.17, -0.145)
	eye_r.rotation_degrees = Vector3(0.0, 18.0, -14.0)
	head.add_child(eye_r)

	# Back crest
	var back_crest: MeshInstance3D = _make_box(Vector3(0.14, 0.26, 0.04), _mat_accent)
	back_crest.position = Vector3(0.0, 0.34, 0.15)
	torso.add_child(back_crest)

	# Arms
	left_arm_pivot = Node3D.new()
	left_arm_pivot.position = Vector3(-0.33, 0.46, 0.0)
	torso.add_child(left_arm_pivot)
	var upper_l: MeshInstance3D = _make_capsule(0.082, 0.2, _mat_secondary)
	upper_l.position = Vector3(0.0, -0.17, 0.0)
	left_arm_pivot.add_child(upper_l)

	left_forearm_pivot = Node3D.new()
	left_forearm_pivot.position = Vector3(0.0, -0.34, 0.0)
	left_arm_pivot.add_child(left_forearm_pivot)
	var fore_l: MeshInstance3D = _make_capsule(0.07, 0.22, _mat_primary)
	fore_l.position = Vector3(0.0, -0.17, 0.0)
	left_forearm_pivot.add_child(fore_l)
	var shooter_l: MeshInstance3D = _make_box(Vector3(0.11, 0.06, 0.11), _mat_accent)
	shooter_l.position = Vector3(0.0, -0.28, -0.02)
	left_forearm_pivot.add_child(shooter_l)
	hand_left_marker = Marker3D.new()
	hand_left_marker.position = Vector3(0.0, -0.34, 0.0)
	left_forearm_pivot.add_child(hand_left_marker)

	right_arm_pivot = Node3D.new()
	right_arm_pivot.position = Vector3(0.33, 0.46, 0.0)
	torso.add_child(right_arm_pivot)
	var upper_r: MeshInstance3D = _make_capsule(0.082, 0.2, _mat_secondary)
	upper_r.position = Vector3(0.0, -0.17, 0.0)
	right_arm_pivot.add_child(upper_r)

	right_forearm_pivot = Node3D.new()
	right_forearm_pivot.position = Vector3(0.0, -0.34, 0.0)
	right_arm_pivot.add_child(right_forearm_pivot)
	var fore_r: MeshInstance3D = _make_capsule(0.07, 0.22, _mat_primary)
	fore_r.position = Vector3(0.0, -0.17, 0.0)
	right_forearm_pivot.add_child(fore_r)
	var shooter_r: MeshInstance3D = _make_box(Vector3(0.11, 0.06, 0.11), _mat_accent)
	shooter_r.position = Vector3(0.0, -0.28, -0.02)
	right_forearm_pivot.add_child(shooter_r)
	hand_right_marker = Marker3D.new()
	hand_right_marker.position = Vector3(0.0, -0.34, 0.0)
	right_forearm_pivot.add_child(hand_right_marker)

	# Legs
	left_leg_pivot = Node3D.new()
	left_leg_pivot.position = Vector3(-0.14, 0.88, 0.0)
	body_root.add_child(left_leg_pivot)
	var thigh_l: MeshInstance3D = _make_capsule(0.105, 0.26, _mat_primary)
	thigh_l.position = Vector3(0.0, -0.22, 0.0)
	left_leg_pivot.add_child(thigh_l)

	left_shin_pivot = Node3D.new()
	left_shin_pivot.position = Vector3(0.0, -0.44, 0.0)
	left_leg_pivot.add_child(left_shin_pivot)
	var shin_l: MeshInstance3D = _make_capsule(0.088, 0.28, _mat_secondary)
	shin_l.position = Vector3(0.0, -0.22, 0.0)
	left_shin_pivot.add_child(shin_l)
	var boot_l: MeshInstance3D = _make_box(Vector3(0.15, 0.1, 0.27), _mat_accent)
	boot_l.position = Vector3(0.0, -0.42, -0.05)
	left_shin_pivot.add_child(boot_l)

	right_leg_pivot = Node3D.new()
	right_leg_pivot.position = Vector3(0.14, 0.88, 0.0)
	body_root.add_child(right_leg_pivot)
	var thigh_r: MeshInstance3D = _make_capsule(0.105, 0.26, _mat_primary)
	thigh_r.position = Vector3(0.0, -0.22, 0.0)
	right_leg_pivot.add_child(thigh_r)

	right_shin_pivot = Node3D.new()
	right_shin_pivot.position = Vector3(0.0, -0.44, 0.0)
	right_leg_pivot.add_child(right_shin_pivot)
	var shin_r: MeshInstance3D = _make_capsule(0.088, 0.28, _mat_secondary)
	shin_r.position = Vector3(0.0, -0.22, 0.0)
	right_shin_pivot.add_child(shin_r)
	var boot_r: MeshInstance3D = _make_box(Vector3(0.15, 0.1, 0.27), _mat_accent)
	boot_r.position = Vector3(0.0, -0.42, -0.05)
	right_shin_pivot.add_child(boot_r)

	# Suit-specific kinetic trail particles (active while fast swinging/diving/overdrive)
	speed_trail_particles = GPUParticles3D.new()
	speed_trail_particles.amount = 18
	speed_trail_particles.lifetime = 0.36
	speed_trail_particles.emitting = false
	speed_trail_particles.position = Vector3(0.0, 1.1, 0.2)
	var p_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_mat.direction = Vector3(0.0, 0.1, 1.0)
	p_mat.spread = 22.0
	p_mat.initial_velocity_min = 0.5
	p_mat.initial_velocity_max = 1.6
	p_mat.gravity = Vector3.ZERO
	p_mat.scale_min = 0.4
	p_mat.scale_max = 1.0
	speed_trail_particles.process_material = p_mat
	var quad: SphereMesh = SphereMesh.new()
	quad.radius = 0.08
	quad.height = 0.16
	quad.radial_segments = 6
	quad.rings = 3
	quad.material = _trail_mat
	speed_trail_particles.draw_pass_1 = quad
	torso.add_child(speed_trail_particles)

func apply_suit(suit_id: String) -> void:
	var suit: Dictionary = SuitCatalog.get_suit(suit_id)
	_mat_primary.albedo_color = suit["primary"] as Color
	_mat_primary.metallic = float(suit["metallic"])
	_mat_primary.roughness = float(suit["roughness"])

	_mat_secondary.albedo_color = suit["secondary"] as Color
	_mat_secondary.metallic = clampf(float(suit["metallic"]) + 0.1, 0.0, 1.0)
	_mat_secondary.roughness = clampf(float(suit["roughness"]) + 0.08, 0.0, 1.0)

	var accent_col: Color = suit["accent"] as Color
	_mat_accent.albedo_color = accent_col
	_mat_accent.emission = accent_col
	_mat_accent.emission_energy_multiplier = float(suit["emission_energy"])

	var visor_col: Color = suit["visor"] as Color
	_mat_visor.albedo_color = visor_col
	_mat_visor.emission = visor_col
	_mat_visor.emission_energy_multiplier = float(suit["emission_energy"]) * 1.15

	var trail_col: Color = suit["trail_color"] as Color
	_trail_mat.albedo_color = trail_col
	current_web_color = suit["web_color"] as Color

func get_web_hand_position() -> Vector3:
	if hand_right_marker != null:
		return hand_right_marker.global_position
	return global_position + Vector3.UP * 1.5

func _make_box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	return mi

func _make_sphere(radius: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 6
	mi.mesh = m
	mi.material_override = mat
	return mi

func _make_capsule(radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var m: CapsuleMesh = CapsuleMesh.new()
	m.radius = radius
	m.height = height + radius * 2.0
	m.radial_segments = 10
	m.rings = 4
	mi.mesh = m
	mi.material_override = mat
	return mi
