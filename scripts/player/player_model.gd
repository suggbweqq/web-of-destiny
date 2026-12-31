class_name PlayerModel
extends Node3D

## Sculpted athletic 3D superhero rig with tapered V-torso, slim waist, contoured limbs,
## mask head with angled white expressive lenses, front & back spider-web crests,
## gloves/boots color blocking, metallic web-shooters, and subtle rim light so the hero
## never collapses into a dark silhouette against city shadows.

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
var _mat_dark_trim: StandardMaterial3D
var _trail_mat: StandardMaterial3D
var current_web_color: Color = Color(0.96, 0.98, 1.0)

func _ready() -> void:
	_init_materials()
	_build_rig()
	apply_suit(GameState.selected_suit)
	if not GameState.suit_changed.is_connected(apply_suit):
		GameState.suit_changed.connect(apply_suit)

func _init_materials() -> void:
	_mat_primary = StandardMaterial3D.new()
	_mat_primary.rim_enabled = true
	_mat_primary.rim = 0.35
	_mat_primary.rim_tint = 0.4

	_mat_secondary = StandardMaterial3D.new()
	_mat_secondary.rim_enabled = true
	_mat_secondary.rim = 0.3
	_mat_secondary.rim_tint = 0.45

	_mat_accent = StandardMaterial3D.new()
	_mat_accent.roughness = 0.25
	_mat_accent.metallic = 0.2
	_mat_accent.emission_enabled = true

	_mat_visor = StandardMaterial3D.new()
	_mat_visor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_mat_dark_trim = StandardMaterial3D.new()
	_mat_dark_trim.albedo_color = Color(0.1, 0.12, 0.16)
	_mat_dark_trim.roughness = 0.45
	_mat_dark_trim.metallic = 0.3

	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

func _build_rig() -> void:
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	# Subtle local fill light so the hero always reads crisply even in building shadows
	var fill: OmniLight3D = OmniLight3D.new()
	fill.position = Vector3(0.0, 1.5, 1.6)
	fill.light_energy = 0.55
	fill.omni_range = 5.5
	fill.light_color = Color(0.92, 0.96, 1.0)
	fill.shadow_enabled = false
	body_root.add_child(fill)

	# Athletic hips / pelvis (secondary blue, red belt stripe)
	var pelvis: MeshInstance3D = _make_cylinder(0.185, 0.155, 0.22, _mat_secondary)
	pelvis.position = Vector3(0.0, 0.94, 0.0)
	pelvis.scale = Vector3(1.18, 1.0, 0.78)
	body_root.add_child(pelvis)

	# Torso pivot at waist
	torso = Node3D.new()
	torso.position = Vector3(0.0, 1.02, 0.0)
	body_root.add_child(torso)

	# Tapered V-shaped waist/abs
	var abdomen: MeshInstance3D = _make_cylinder(0.205, 0.158, 0.26, _mat_primary)
	abdomen.position = Vector3(0.0, 0.13, 0.0)
	abdomen.scale = Vector3(1.16, 1.0, 0.76)
	torso.add_child(abdomen)

	# Blue athletic side panels along waist/ribs
	for sx: float in [-1.0, 1.0]:
		var side_panel: MeshInstance3D = _make_capsule(0.088, 0.28, _mat_secondary)
		side_panel.position = Vector3(0.175 * sx, 0.25, 0.01)
		side_panel.rotation_degrees = Vector3(0.0, 0.0, -8.0 * sx)
		torso.add_child(side_panel)

	# Sculpted upper chest / pecs
	var chest: MeshInstance3D = _make_cylinder(0.235, 0.195, 0.34, _mat_primary)
	chest.position = Vector3(0.0, 0.37, -0.01)
	chest.scale = Vector3(1.24, 1.0, 0.78)
	torso.add_child(chest)

	# Rounded pectoral & upper-back contour domes
	var pec_l: MeshInstance3D = _make_sphere(0.125, _mat_primary)
	pec_l.position = Vector3(-0.115, 0.39, -0.1)
	pec_l.scale = Vector3(1.05, 0.9, 0.72)
	torso.add_child(pec_l)
	var pec_r: MeshInstance3D = _make_sphere(0.125, _mat_primary)
	pec_r.position = Vector3(0.115, 0.39, -0.1)
	pec_r.scale = Vector3(1.05, 0.9, 0.72)
	torso.add_child(pec_r)

	# Upper back / traps silhouette (what player sees most!)
	var upper_back: MeshInstance3D = _make_sphere(0.185, _mat_primary)
	upper_back.position = Vector3(0.0, 0.42, 0.08)
	upper_back.scale = Vector3(1.28, 0.85, 0.65)
	torso.add_child(upper_back)

	# Collar / neck
	var neck: MeshInstance3D = _make_cylinder(0.072, 0.088, 0.12, _mat_primary)
	neck.position = Vector3(0.0, 0.57, 0.0)
	torso.add_child(neck)

	# Rounded deltoid shoulders with crisp color break
	var sh_l: MeshInstance3D = _make_sphere(0.132, _mat_primary)
	sh_l.position = Vector3(-0.31, 0.47, 0.0)
	torso.add_child(sh_l)
	var sh_r: MeshInstance3D = _make_sphere(0.132, _mat_primary)
	sh_r.position = Vector3(0.31, 0.47, 0.0)
	torso.add_child(sh_r)

	# Waist belt trim (crisp contrast line)
	var belt: MeshInstance3D = _make_cylinder(0.172, 0.175, 0.055, _mat_primary)
	belt.position = Vector3(0.0, 0.015, 0.0)
	belt.scale = Vector3(1.18, 1.0, 0.82)
	torso.add_child(belt)
	var belt_buckle: MeshInstance3D = _make_box(Vector3(0.09, 0.055, 0.03), _mat_accent)
	belt_buckle.position = Vector3(0.0, 0.015, -0.145)
	torso.add_child(belt_buckle)

	# Bold Front & Back Spider-Crest Emblems (instantly recognizable!)
	_build_spider_emblem(torso, Vector3(0.0, 0.35, -0.195), 0.0, 0.92)
	_build_spider_emblem(torso, Vector3(0.0, 0.36, 0.195), PI, 1.28)

	# Head & expressive angled white mask lenses
	head = Node3D.new()
	head.position = Vector3(0.0, 0.62, 0.0)
	torso.add_child(head)

	var skull: MeshInstance3D = _make_sphere(0.155, _mat_primary)
	skull.position = Vector3(0.0, 0.145, 0.0)
	skull.scale = Vector3(0.92, 1.12, 1.02)
	head.add_child(skull)

	var jaw: MeshInstance3D = _make_sphere(0.105, _mat_primary)
	jaw.position = Vector3(0.0, 0.06, -0.045)
	jaw.scale = Vector3(0.88, 0.88, 0.95)
	head.add_child(jaw)

	# White mask lenses framed by dark thin rims
	for sx: float in [-1.0, 1.0]:
		var rim: MeshInstance3D = _make_box(Vector3(0.108, 0.068, 0.025), _mat_dark_trim)
		rim.position = Vector3(0.068 * sx, 0.15, -0.138)
		rim.rotation_degrees = Vector3(-8.0, 22.0 * sx, -18.0 * sx)
		head.add_child(rim)

		var lens: MeshInstance3D = _make_box(Vector3(0.09, 0.05, 0.028), _mat_visor)
		lens.position = Vector3(0.068 * sx, 0.15, -0.143)
		lens.rotation_degrees = Vector3(-8.0, 22.0 * sx, -18.0 * sx)
		head.add_child(lens)

	# Subtle head center seam line (breaks up roundness cleanly from rear view too)
	var head_seam: MeshInstance3D = _make_box(Vector3(0.018, 0.28, 0.31), _mat_secondary)
	head_seam.position = Vector3(0.0, 0.155, 0.02)
	head_seam.scale = Vector3(1.0, 1.0, 0.92)
	head.add_child(head_seam)

	# Left Arm (blue upper arm, red gloved forearm, sleek wrist web-shooter)
	left_arm_pivot = Node3D.new()
	left_arm_pivot.position = Vector3(-0.33, 0.45, 0.0)
	torso.add_child(left_arm_pivot)
	var upper_l: MeshInstance3D = _make_capsule(0.072, 0.2, _mat_secondary)
	upper_l.position = Vector3(0.0, -0.16, 0.0)
	left_arm_pivot.add_child(upper_l)

	left_forearm_pivot = Node3D.new()
	left_forearm_pivot.position = Vector3(0.0, -0.32, 0.0)
	left_arm_pivot.add_child(left_forearm_pivot)
	var fore_l: MeshInstance3D = _make_capsule(0.062, 0.2, _mat_primary)
	fore_l.position = Vector3(0.0, -0.15, 0.0)
	left_forearm_pivot.add_child(fore_l)
	var glove_l: MeshInstance3D = _make_sphere(0.062, _mat_primary)
	glove_l.position = Vector3(0.0, -0.3, 0.0)
	glove_l.scale = Vector3(0.85, 1.15, 0.95)
	left_forearm_pivot.add_child(glove_l)
	var shooter_l: MeshInstance3D = _make_cylinder(0.07, 0.07, 0.045, _mat_accent)
	shooter_l.position = Vector3(0.0, -0.23, 0.0)
	left_forearm_pivot.add_child(shooter_l)
	hand_left_marker = Marker3D.new()
	hand_left_marker.position = Vector3(0.0, -0.33, 0.0)
	left_forearm_pivot.add_child(hand_left_marker)

	# Right Arm
	right_arm_pivot = Node3D.new()
	right_arm_pivot.position = Vector3(0.33, 0.45, 0.0)
	torso.add_child(right_arm_pivot)
	var upper_r: MeshInstance3D = _make_capsule(0.072, 0.2, _mat_secondary)
	upper_r.position = Vector3(0.0, -0.16, 0.0)
	right_arm_pivot.add_child(upper_r)

	right_forearm_pivot = Node3D.new()
	right_forearm_pivot.position = Vector3(0.0, -0.32, 0.0)
	right_arm_pivot.add_child(right_forearm_pivot)
	var fore_r: MeshInstance3D = _make_capsule(0.062, 0.2, _mat_primary)
	fore_r.position = Vector3(0.0, -0.15, 0.0)
	right_forearm_pivot.add_child(fore_r)
	var glove_r: MeshInstance3D = _make_sphere(0.062, _mat_primary)
	glove_r.position = Vector3(0.0, -0.3, 0.0)
	glove_r.scale = Vector3(0.85, 1.15, 0.95)
	right_forearm_pivot.add_child(glove_r)
	var shooter_r: MeshInstance3D = _make_cylinder(0.07, 0.07, 0.045, _mat_accent)
	shooter_r.position = Vector3(0.0, -0.23, 0.0)
	right_forearm_pivot.add_child(shooter_r)
	hand_right_marker = Marker3D.new()
	hand_right_marker.position = Vector3(0.0, -0.33, 0.0)
	right_forearm_pivot.add_child(hand_right_marker)

	# Left Leg (cobalt thigh, sleek red boot & ankle cuff)
	left_leg_pivot = Node3D.new()
	left_leg_pivot.position = Vector3(-0.135, 0.88, 0.0)
	body_root.add_child(left_leg_pivot)
	var thigh_l: MeshInstance3D = _make_capsule(0.095, 0.28, _mat_secondary)
	thigh_l.position = Vector3(0.0, -0.22, 0.0)
	left_leg_pivot.add_child(thigh_l)

	left_shin_pivot = Node3D.new()
	left_shin_pivot.position = Vector3(0.0, -0.44, 0.0)
	left_leg_pivot.add_child(left_shin_pivot)
	var calf_l: MeshInstance3D = _make_capsule(0.076, 0.28, _mat_primary)
	calf_l.position = Vector3(0.0, -0.21, 0.0)
	left_shin_pivot.add_child(calf_l)
	var cuff_l: MeshInstance3D = _make_cylinder(0.084, 0.084, 0.04, _mat_accent)
	cuff_l.position = Vector3(0.0, -0.04, 0.0)
	left_shin_pivot.add_child(cuff_l)
	var boot_l: MeshInstance3D = _make_capsule(0.068, 0.14, _mat_primary)
	boot_l.position = Vector3(0.0, -0.41, -0.065)
	boot_l.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	left_shin_pivot.add_child(boot_l)

	# Right Leg
	right_leg_pivot = Node3D.new()
	right_leg_pivot.position = Vector3(0.135, 0.88, 0.0)
	body_root.add_child(right_leg_pivot)
	var thigh_r: MeshInstance3D = _make_capsule(0.095, 0.28, _mat_secondary)
	thigh_r.position = Vector3(0.0, -0.22, 0.0)
	right_leg_pivot.add_child(thigh_r)

	right_shin_pivot = Node3D.new()
	right_shin_pivot.position = Vector3(0.0, -0.44, 0.0)
	right_leg_pivot.add_child(right_shin_pivot)
	var calf_r: MeshInstance3D = _make_capsule(0.076, 0.28, _mat_primary)
	calf_r.position = Vector3(0.0, -0.21, 0.0)
	right_shin_pivot.add_child(calf_r)
	var cuff_r: MeshInstance3D = _make_cylinder(0.084, 0.084, 0.04, _mat_accent)
	cuff_r.position = Vector3(0.0, -0.04, 0.0)
	right_shin_pivot.add_child(cuff_r)
	var boot_r: MeshInstance3D = _make_capsule(0.068, 0.14, _mat_primary)
	boot_r.position = Vector3(0.0, -0.41, -0.065)
	boot_r.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	right_shin_pivot.add_child(boot_r)

	# Suit-specific kinetic trail particles (active while swinging/diving/zipping)
	speed_trail_particles = GPUParticles3D.new()
	speed_trail_particles.amount = 18
	speed_trail_particles.lifetime = 0.34
	speed_trail_particles.emitting = false
	speed_trail_particles.position = Vector3(0.0, 1.0, 0.22)
	var p_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_mat.direction = Vector3(0.0, 0.1, 1.0)
	p_mat.spread = 20.0
	p_mat.initial_velocity_min = 0.6
	p_mat.initial_velocity_max = 1.8
	p_mat.gravity = Vector3.ZERO
	p_mat.scale_min = 0.35
	p_mat.scale_max = 0.9
	speed_trail_particles.process_material = p_mat
	var puff: SphereMesh = SphereMesh.new()
	puff.radius = 0.065
	puff.height = 0.13
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = _trail_mat
	speed_trail_particles.draw_pass_1 = puff
	torso.add_child(speed_trail_particles)

func _build_spider_emblem(parent: Node3D, local_pos: Vector3, yaw_rad: float, scale_f: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = local_pos
	holder.rotation.y = yaw_rad
	holder.scale = Vector3(scale_f, scale_f, scale_f)
	parent.add_child(holder)

	var body_core: MeshInstance3D = _make_sphere(0.042, _mat_accent)
	body_core.scale = Vector3(0.75, 1.45, 0.4)
	holder.add_child(body_core)

	# 4 angled leg pairs forming a crisp superhero emblem
	for sx: float in [-1.0, 1.0]:
		var leg_configs: Array[Array] = [
			[Vector3(0.065 * sx, 0.05, 0.0), 38.0 * sx, 0.11],
			[Vector3(0.08 * sx, 0.015, 0.0), 74.0 * sx, 0.125],
			[Vector3(0.078 * sx, -0.025, 0.0), 112.0 * sx, 0.125],
			[Vector3(0.058 * sx, -0.065, 0.0), 146.0 * sx, 0.115],
		]
		for cfg: Array in leg_configs:
			var bar: MeshInstance3D = _make_box(Vector3(float(cfg[2]), 0.014, 0.018), _mat_accent)
			bar.position = cfg[0] as Vector3
			bar.rotation_degrees = Vector3(0.0, 0.0, 90.0 - float(cfg[1]))
			holder.add_child(bar)

func apply_suit(suit_id: String) -> void:
	var suit: Dictionary = SuitCatalog.get_suit(suit_id)
	_mat_primary.albedo_color = suit["primary"] as Color
	_mat_primary.metallic = float(suit["metallic"])
	_mat_primary.roughness = float(suit["roughness"])

	_mat_secondary.albedo_color = suit["secondary"] as Color
	_mat_secondary.metallic = clampf(float(suit["metallic"]) + 0.08, 0.0, 1.0)
	_mat_secondary.roughness = clampf(float(suit["roughness"]) + 0.06, 0.0, 1.0)

	var accent_col: Color = suit["accent"] as Color
	_mat_accent.albedo_color = accent_col
	_mat_accent.emission = accent_col
	_mat_accent.emission_energy_multiplier = float(suit["emission_energy"])

	_mat_visor.albedo_color = suit["visor"] as Color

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
	m.radial_segments = 12
	m.rings = 8
	mi.mesh = m
	mi.material_override = mat
	return mi

func _make_capsule(radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var m: CapsuleMesh = CapsuleMesh.new()
	m.radius = radius
	m.height = height + radius * 2.0
	m.radial_segments = 12
	m.rings = 5
	mi.mesh = m
	mi.material_override = mat
	return mi

func _make_cylinder(top_r: float, bot_r: float, height: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bot_r
	m.height = height
	m.radial_segments = 14
	mi.mesh = m
	mi.material_override = mat
	return mi
