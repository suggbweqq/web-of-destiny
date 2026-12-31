class_name NPCTraffic
extends Node3D

## Lightweight pooled vehicles & pedestrians moving across Helios Bay avenues and park paths.
## Zero per-agent physics overhead — ideal for smooth mobile frame rates.

var _cars: Array[Dictionary] = []
var _peds: Array[Dictionary] = []

func populate(lanes: Array[Dictionary]) -> void:
	var budget: int = int(GraphicsManager.get_preset_data()["traffic_budget"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 31415

	var car_colors: Array[Color] = [
		Color(0.82, 0.18, 0.18),
		Color(0.18, 0.42, 0.78),
		Color(0.88, 0.72, 0.16),
		Color(0.86, 0.88, 0.9),
		Color(0.18, 0.56, 0.42),
		Color(0.24, 0.24, 0.28),
	]
	var car_mesh: BoxMesh = BoxMesh.new()
	car_mesh.size = Vector3(2.1, 1.35, 4.4)
	var head_mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(1.0, 0.95, 0.72), 0.1, 0.2, 1.4)

	for i: int in range(mini(budget, lanes.size())):
		var lane: Dictionary = lanes[i % lanes.size()]
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = car_mesh
		mi.material_override = CityTextures.make_simple_mat(car_colors[i % car_colors.size()], 0.45, 0.35)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 260.0

		var hl: MeshInstance3D = MeshInstance3D.new()
		var hm: BoxMesh = BoxMesh.new()
		hm.size = Vector3(1.6, 0.22, 0.12)
		hl.mesh = hm
		hl.material_override = head_mat
		hl.position = Vector3(0.0, 0.05, -2.22)
		mi.add_child(hl)
		add_child(mi)

		var pos_along: float = rng.randf_range(float(lane["min"]), float(lane["max"]))
		_cars.append({
			"node": mi,
			"lane": lane,
			"pos": pos_along,
			"speed": rng.randf_range(9.0, 17.0),
		})

	# Park & street pedestrians
	var ped_mesh: CapsuleMesh = CapsuleMesh.new()
	ped_mesh.radius = 0.26
	ped_mesh.height = 1.65
	ped_mesh.radial_segments = 6
	ped_mesh.rings = 3
	for j: int in range(mini(16, budget)):
		var p_node: MeshInstance3D = MeshInstance3D.new()
		p_node.mesh = ped_mesh
		p_node.material_override = CityTextures.make_simple_mat(Color(rng.randf_range(0.25, 0.85), rng.randf_range(0.25, 0.85), rng.randf_range(0.25, 0.85)), 0.0, 0.85)
		p_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_node.visibility_range_end = 150.0
		var z_row: float = 114.0 + rng.randf_range(-34.0, 34.0)
		var start_x: float = rng.randf_range(-62.0, 62.0)
		p_node.position = Vector3(start_x, 0.95, z_row)
		add_child(p_node)
		_peds.append({
			"node": p_node,
			"x": start_x,
			"z": z_row,
			"dir": 1.0 if j % 2 == 0 else -1.0,
			"speed": rng.randf_range(1.6, 2.8),
			"phase": rng.randf() * TAU,
		})

func _process(delta: float) -> void:
	if GameState.is_paused:
		return
	for c: Dictionary in _cars:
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
		var node: MeshInstance3D = c["node"] as MeshInstance3D
		if str(lane["axis"]) == "z":
			node.position = Vector3(float(lane["coord"]), 0.72, pos_v)
			node.rotation_degrees.y = 180.0 if dir > 0.0 else 0.0
		else:
			node.position = Vector3(pos_v, 0.72, float(lane["coord"]))
			node.rotation_degrees.y = -90.0 if dir > 0.0 else 90.0

	for p: Dictionary in _peds:
		var d: float = float(p["dir"])
		var nx: float = float(p["x"]) + float(p["speed"]) * d * delta
		if nx > 66.0 or nx < -66.0:
			d = -d
			p["dir"] = d
		p["x"] = nx
		var ph: float = float(p["phase"]) + delta * 6.0
		p["phase"] = ph
		var p_node: MeshInstance3D = p["node"] as MeshInstance3D
		p_node.position = Vector3(nx, 0.95 + absf(sin(ph)) * 0.08, float(p["z"]))
