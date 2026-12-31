class_name NPCTraffic
extends Node3D

## Lightweight realistic vehicles (sedans & SUVs with cabins, windshields, tires, rims,
## headlights, taillights, mirrors) and articulated walking pedestrians (head, hair,
## torso, swinging arms & striding legs). Uses shared meshes/materials and dynamic
## Low/Medium/High quality budgets for smooth low-end Android performance.

var _cars: Array[Dictionary] = []
var _peds: Array[Dictionary] = []

var _mat_tire: StandardMaterial3D
var _mat_rim: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_headlight: StandardMaterial3D
var _mat_taillight: StandardMaterial3D
var _mat_shoe: StandardMaterial3D
var _mat_hair: StandardMaterial3D

var _wheel_mesh: CylinderMesh
var _rim_mesh: CylinderMesh
var _sedan_body_mesh: BoxMesh
var _sedan_cabin_mesh: BoxMesh
var _suv_cabin_mesh: BoxMesh
var _lamp_strip_mesh: BoxMesh
var _mirror_mesh: BoxMesh

var _ped_head_mesh: SphereMesh
var _ped_hair_mesh: SphereMesh
var _ped_torso_mesh: BoxMesh
var _ped_limb_mesh: CapsuleMesh
var _ped_shoe_mesh: BoxMesh

func _ready() -> void:
	_init_shared_assets()
	if not GraphicsManager.preset_applied.is_connected(_on_preset_applied):
		GraphicsManager.preset_applied.connect(_on_preset_applied)

func _init_shared_assets() -> void:
	_mat_tire = CityTextures.make_simple_mat(Color(0.09, 0.09, 0.1), 0.05, 0.92)
	_mat_rim = CityTextures.make_simple_mat(Color(0.72, 0.75, 0.78), 0.78, 0.28)
	_mat_glass = CityTextures.make_simple_mat(Color(0.14, 0.22, 0.3), 0.65, 0.12)
	_mat_headlight = CityTextures.make_simple_mat(Color(1.0, 0.96, 0.8), 0.1, 0.2, 1.35)
	_mat_taillight = CityTextures.make_simple_mat(Color(0.92, 0.14, 0.14), 0.1, 0.2, 1.2)
	_mat_shoe = CityTextures.make_simple_mat(Color(0.14, 0.12, 0.12), 0.05, 0.85)
	_mat_hair = CityTextures.make_simple_mat(Color(0.16, 0.12, 0.09), 0.0, 0.9)

	_wheel_mesh = CylinderMesh.new()
	_wheel_mesh.top_radius = 0.34
	_wheel_mesh.bottom_radius = 0.34
	_wheel_mesh.height = 0.26
	_wheel_mesh.radial_segments = 10

	_rim_mesh = CylinderMesh.new()
	_rim_mesh.top_radius = 0.2
	_rim_mesh.bottom_radius = 0.2
	_rim_mesh.height = 0.28
	_rim_mesh.radial_segments = 8

	_sedan_body_mesh = BoxMesh.new()
	_sedan_body_mesh.size = Vector3(1.92, 0.68, 4.35)
	_sedan_cabin_mesh = BoxMesh.new()
	_sedan_cabin_mesh.size = Vector3(1.66, 0.56, 2.25)
	_suv_cabin_mesh = BoxMesh.new()
	_suv_cabin_mesh.size = Vector3(1.78, 0.72, 2.95)
	_lamp_strip_mesh = BoxMesh.new()
	_lamp_strip_mesh.size = Vector3(0.46, 0.16, 0.08)
	_mirror_mesh = BoxMesh.new()
	_mirror_mesh.size = Vector3(0.18, 0.12, 0.24)

	_ped_head_mesh = SphereMesh.new()
	_ped_head_mesh.radius = 0.135
	_ped_head_mesh.height = 0.27
	_ped_head_mesh.radial_segments = 8
	_ped_head_mesh.rings = 5

	_ped_hair_mesh = SphereMesh.new()
	_ped_hair_mesh.radius = 0.142
	_ped_hair_mesh.height = 0.18
	_ped_hair_mesh.radial_segments = 8
	_ped_hair_mesh.rings = 4

	_ped_torso_mesh = BoxMesh.new()
	_ped_torso_mesh.size = Vector3(0.36, 0.52, 0.2)

	_ped_limb_mesh = CapsuleMesh.new()
	_ped_limb_mesh.radius = 0.068
	_ped_limb_mesh.height = 0.58
	_ped_limb_mesh.radial_segments = 6
	_ped_limb_mesh.rings = 3

	_ped_shoe_mesh = BoxMesh.new()
	_ped_shoe_mesh.size = Vector3(0.11, 0.08, 0.21)

func populate(lanes: Array[Dictionary]) -> void:
	if _wheel_mesh == null:
		_init_shared_assets()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 31415

	var car_colors: Array[Color] = [
		Color(0.2, 0.22, 0.26),
		Color(0.76, 0.78, 0.8),
		Color(0.9, 0.9, 0.88),
		Color(0.22, 0.34, 0.48),
		Color(0.46, 0.18, 0.2),
		Color(0.32, 0.36, 0.35),
	]
	var car_mats: Array[StandardMaterial3D] = []
	for col: Color in car_colors:
		car_mats.append(CityTextures.make_simple_mat(col, 0.48, 0.3))

	# Pre-allocate up to High preset max (24 cars), toggle visibility cleanly by preset
	for i: int in range(mini(24, lanes.size())):
		var lane: Dictionary = lanes[i % lanes.size()]
		var is_suv: bool = (i % 3 == 0)
		var car_root: Node3D = _build_realistic_car(car_mats[i % car_mats.size()], is_suv)
		add_child(car_root)
		_cars.append({
			"node": car_root,
			"lane": lane,
			"pos": rng.randf_range(float(lane["min"]), float(lane["max"])),
			"speed": rng.randf_range(8.5, 16.0),
		})

	var shirt_colors: Array[Color] = [
		Color(0.24, 0.38, 0.56),
		Color(0.62, 0.28, 0.26),
		Color(0.32, 0.48, 0.36),
		Color(0.78, 0.74, 0.66),
		Color(0.38, 0.34, 0.42),
		Color(0.26, 0.28, 0.3),
	]
	var pant_colors: Array[Color] = [
		Color(0.16, 0.22, 0.34),
		Color(0.2, 0.2, 0.22),
		Color(0.36, 0.32, 0.26),
	]
	var skin_colors: Array[Color] = [
		Color(0.84, 0.66, 0.52),
		Color(0.68, 0.48, 0.36),
		Color(0.46, 0.31, 0.22),
	]

	var shirt_mats: Array[StandardMaterial3D] = []
	for sc: Color in shirt_colors:
		shirt_mats.append(CityTextures.make_simple_mat(sc, 0.0, 0.88))
	var pant_mats: Array[StandardMaterial3D] = []
	for pc: Color in pant_colors:
		pant_mats.append(CityTextures.make_simple_mat(pc, 0.0, 0.9))
	var skin_mats: Array[StandardMaterial3D] = []
	for sk: Color in skin_colors:
		skin_mats.append(CityTextures.make_simple_mat(sk, 0.0, 0.78))

	# Mix of Verdant Park strollers and Helios River promenade walkers
	for j: int in range(22):
		var ped_info: Dictionary = _build_realistic_person(
			skin_mats[j % skin_mats.size()],
			shirt_mats[j % shirt_mats.size()],
			pant_mats[j % pant_mats.size()]
		)
		var p_node: Node3D = ped_info["root"] as Node3D
		add_child(p_node)

		var on_promenade: bool = j >= 14
		if on_promenade:
			var px: float = 54.0 if (j % 2 == 0) else 88.0
			var pz: float = rng.randf_range(-90.0, 110.0)
			p_node.position = Vector3(px, 0.28, pz)
			_peds.append({
				"node": p_node,
				"l_arm": ped_info["l_arm"],
				"r_arm": ped_info["r_arm"],
				"l_leg": ped_info["l_leg"],
				"r_leg": ped_info["r_leg"],
				"axis": "z",
				"fixed": px,
				"pos": pz,
				"min": -110.0,
				"max": 120.0,
				"y": 0.28,
				"dir": 1.0 if j % 2 == 0 else -1.0,
				"speed": rng.randf_range(1.4, 2.2),
				"phase": rng.randf() * TAU,
			})
		else:
			var z_row: float = 114.0 + rng.randf_range(-32.0, 32.0)
			var start_x: float = rng.randf_range(-56.0, 34.0)
			p_node.position = Vector3(start_x, 0.22, z_row)
			_peds.append({
				"node": p_node,
				"l_arm": ped_info["l_arm"],
				"r_arm": ped_info["r_arm"],
				"l_leg": ped_info["l_leg"],
				"r_leg": ped_info["r_leg"],
				"axis": "x",
				"fixed": z_row,
				"pos": start_x,
				"min": -68.0,
				"max": 42.0,
				"y": 0.22,
				"dir": 1.0 if j % 2 == 0 else -1.0,
				"speed": rng.randf_range(1.4, 2.4),
				"phase": rng.randf() * TAU,
			})

	_on_preset_applied(str(GameState.settings.get("graphics_preset", "medium")))

func _on_preset_applied(_preset_name: String) -> void:
	var preset: Dictionary = GraphicsManager.get_preset_data()
	var car_limit: int = int(preset["traffic_budget"])
	var ped_limit: int = int(preset["ped_budget"])
	var draw_far: float = float(preset["props_far"]) + 60.0

	for i: int in range(_cars.size()):
		var node: Node3D = _cars[i]["node"] as Node3D
		node.visible = i < car_limit
		_set_vis_range_recursive(node, draw_far)
	for j: int in range(_peds.size()):
		var p_node: Node3D = _peds[j]["node"] as Node3D
		p_node.visible = j < ped_limit
		_set_vis_range_recursive(p_node, float(preset["props_far"]))

func _set_vis_range_recursive(root_node: Node, dist: float) -> void:
	for child: Node in root_node.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).visibility_range_end = dist
		_set_vis_range_recursive(child, dist)

func _build_realistic_car(paint_mat: StandardMaterial3D, is_suv: bool) -> Node3D:
	var root: Node3D = Node3D.new()

	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = _sedan_body_mesh
	body.material_override = paint_mat
	body.position = Vector3(0.0, 0.56, 0.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)

	var cabin: MeshInstance3D = MeshInstance3D.new()
	cabin.mesh = _suv_cabin_mesh if is_suv else _sedan_cabin_mesh
	cabin.material_override = paint_mat
	cabin.position = Vector3(0.0, 1.18 if is_suv else 1.12, 0.25 if is_suv else 0.1)
	cabin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cabin)

	# Wrap-around tinted windshield & side windows band
	var glass: MeshInstance3D = MeshInstance3D.new()
	var gm: BoxMesh = BoxMesh.new()
	gm.size = Vector3(1.79 if is_suv else 1.68, 0.38, 2.7 if is_suv else 2.02)
	glass.mesh = gm
	glass.material_override = _mat_glass
	glass.position = Vector3(0.0, 1.2 if is_suv else 1.12, 0.22 if is_suv else 0.1)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)

	# 4 tires + alloy rims
	for wx: float in [-0.94, 0.94]:
		for wz: float in [-1.36, 1.32]:
			var tire: MeshInstance3D = MeshInstance3D.new()
			tire.mesh = _wheel_mesh
			tire.material_override = _mat_tire
			tire.position = Vector3(wx, 0.34, wz)
			tire.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(tire)

			var rim: MeshInstance3D = MeshInstance3D.new()
			rim.mesh = _rim_mesh
			rim.material_override = _mat_rim
			rim.position = Vector3(wx * 1.01, 0.34, wz)
			rim.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(rim)

	# Headlights, taillights & side mirrors
	for sx: float in [-0.62, 0.62]:
		var hl: MeshInstance3D = MeshInstance3D.new()
		hl.mesh = _lamp_strip_mesh
		hl.material_override = _mat_headlight
		hl.position = Vector3(sx, 0.62, -2.18)
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(hl)

		var tl: MeshInstance3D = MeshInstance3D.new()
		tl.mesh = _lamp_strip_mesh
		tl.material_override = _mat_taillight
		tl.position = Vector3(sx, 0.64, 2.18)
		tl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(tl)

	for msx: float in [-1.02, 1.02]:
		var mir: MeshInstance3D = MeshInstance3D.new()
		mir.mesh = _mirror_mesh
		mir.material_override = paint_mat
		mir.position = Vector3(msx, 0.94, -0.78)
		mir.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mir)

	return root

func _build_realistic_person(skin_mat: Material, shirt_mat: Material, pant_mat: Material) -> Dictionary:
	var root: Node3D = Node3D.new()

	var torso: MeshInstance3D = MeshInstance3D.new()
	torso.mesh = _ped_torso_mesh
	torso.material_override = shirt_mat
	torso.position = Vector3(0.0, 1.12, 0.0)
	torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(torso)

	var head: MeshInstance3D = MeshInstance3D.new()
	head.mesh = _ped_head_mesh
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.54, 0.0)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)

	var hair: MeshInstance3D = MeshInstance3D.new()
	hair.mesh = _ped_hair_mesh
	hair.material_override = _mat_hair
	hair.position = Vector3(0.0, 1.6, 0.015)
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hair)

	var l_arm: Node3D = _make_ped_limb_pivot(root, Vector3(-0.23, 1.32, 0.0), shirt_mat, false)
	var r_arm: Node3D = _make_ped_limb_pivot(root, Vector3(0.23, 1.32, 0.0), shirt_mat, false)
	var l_leg: Node3D = _make_ped_limb_pivot(root, Vector3(-0.1, 0.82, 0.0), pant_mat, true)
	var r_leg: Node3D = _make_ped_limb_pivot(root, Vector3(0.1, 0.82, 0.0), pant_mat, true)

	return {"root": root, "l_arm": l_arm, "r_arm": r_arm, "l_leg": l_leg, "r_leg": r_leg}

func _make_ped_limb_pivot(parent: Node3D, pivot_pos: Vector3, mat: Material, with_shoe: bool) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = pivot_pos
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = _ped_limb_mesh
	mesh.material_override = mat
	mesh.position = Vector3(0.0, -0.32, 0.0)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mesh)
	if with_shoe:
		var shoe: MeshInstance3D = MeshInstance3D.new()
		shoe.mesh = _ped_shoe_mesh
		shoe.material_override = _mat_shoe
		shoe.position = Vector3(0.0, -0.68, -0.05)
		shoe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(shoe)
	parent.add_child(pivot)
	return pivot

func _process(delta: float) -> void:
	if GameState.is_paused:
		return

	for c: Dictionary in _cars:
		var node: Node3D = c["node"] as Node3D
		if not node.visible:
			continue
		var lane: Dictionary = c["lane"] as Dictionary
		var dir: float = float(lane["dir"])
		var min_p: float = float(lane["min"])
		var max_p: float = float(lane["max"])
		var pos_v: float = float(c["pos"]) + float(c["speed"]) * dir * delta
		if pos_v > max_p:
			pos_v = min_p
		elif pos_v < min_p:
			pos_v = max_p
		c["pos"] = pos_v
		if str(lane["axis"]) == "z":
			node.position = Vector3(float(lane["coord"]), 0.0, pos_v)
			node.rotation_degrees.y = 180.0 if dir > 0.0 else 0.0
		else:
			node.position = Vector3(pos_v, 0.0, float(lane["coord"]))
			node.rotation_degrees.y = -90.0 if dir > 0.0 else 90.0

	for p: Dictionary in _peds:
		var p_node: Node3D = p["node"] as Node3D
		if not p_node.visible:
			continue
		var d: float = float(p["dir"])
		var min_v: float = float(p["min"])
		var max_v: float = float(p["max"])
		var nv: float = float(p["pos"]) + float(p["speed"]) * d * delta
		if nv > max_v or nv < min_v:
			d = -d
			p["dir"] = d
		p["pos"] = nv
		var ph: float = float(p["phase"]) + delta * (5.2 * float(p["speed"]))
		p["phase"] = ph
		var swing: float = sin(ph) * 0.55

		if str(p["axis"]) == "x":
			p_node.position = Vector3(nv, float(p["y"]), float(p["fixed"]))
			p_node.rotation_degrees.y = -90.0 if d > 0.0 else 90.0
		else:
			p_node.position = Vector3(float(p["fixed"]), float(p["y"]), nv)
			p_node.rotation_degrees.y = 180.0 if d > 0.0 else 0.0

		(p["l_leg"] as Node3D).rotation.x = swing
		(p["r_leg"] as Node3D).rotation.x = -swing
		(p["l_arm"] as Node3D).rotation.x = -swing * 0.8
		(p["r_arm"] as Node3D).rotation.x = swing * 0.8
