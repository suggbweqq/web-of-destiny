class_name CityGenerator
extends Node3D

## Builds Helios Bay seamlessly with 5 distinct interconnected districts:
## 1. Downtown (center skyscrapers, corporate glass towers, Helios Spire landmark)
## 2. Harborview Residential (east apartments, shops, balconies)
## 3. Foundry Industrial (west warehouses, factories, smokestacks, cranes)
## 4. Verdant Park (south trees, walking paths, pavilion, open activities)
## 5. Special Locations (north/underground tunnels, hidden Chrysalis lab, rooftop hideouts)
##
## Uses clean modular BoxShape3D colliders, distance visibility culling, and zero load screens.

var _mat_glass: StandardMaterial3D
var _mat_downtown: StandardMaterial3D
var _mat_res: StandardMaterial3D
var _mat_ind: StandardMaterial3D
var _mat_concrete: StandardMaterial3D
var _mat_rooftop: StandardMaterial3D
var _mat_road: StandardMaterial3D
var _mat_grass: StandardMaterial3D
var _mat_path: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_leaf: StandardMaterial3D
var _mat_beacon: StandardMaterial3D
var _mat_lab_glow: StandardMaterial3D

var district_bounds: Array[Dictionary] = []
var secret_areas: Array[Dictionary] = []
var shard_positions: Array[Dictionary] = []
var building_count: int = 0
var street_y: float = 0.0
var spawn_rooftop_pos: Vector3 = Vector3(0.0, 26.2, 0.0)
var spire_top_pos: Vector3 = Vector3(0.0, 108.0, -78.0)

var _traffic_lanes: Array[Dictionary] = []

func build_city() -> void:
	_init_materials()
	_define_districts()
	_build_ground_and_roads()
	_build_starting_rooftop()
	_build_downtown_and_spire()
	_build_residential_district()
	_build_industrial_district()
	_build_central_park()
	_build_special_locations()
	_define_shard_locations()
	_build_perimeter_skyline_backdrop()

func get_traffic_lanes() -> Array[Dictionary]:
	return _traffic_lanes

func get_district_at(pos: Vector3) -> String:
	if pos.y < -2.0:
		return "Underground Passages"
	for d: Dictionary in district_bounds:
		var r: Rect2 = d["rect"] as Rect2
		if r.has_point(Vector2(pos.x, pos.z)):
			return str(d["name"])
	return "Helios Bay"

func _init_materials() -> void:
	_mat_glass = CityTextures.make_building_material(Color(0.11, 0.19, 0.29), Color(0.55, 0.85, 1.0), 16, 8, 0.88)
	_mat_downtown = CityTextures.make_building_material(Color(0.18, 0.22, 0.28), Color(1.0, 0.86, 0.62), 14, 6, 0.48)
	_mat_res = CityTextures.make_building_material(Color(0.46, 0.34, 0.28), Color(1.0, 0.84, 0.56), 8, 5, 0.18)
	_mat_ind = CityTextures.make_building_material(Color(0.26, 0.26, 0.24), Color(0.95, 0.72, 0.38), 5, 4, 0.32)
	_mat_concrete = CityTextures.make_simple_mat(Color(0.28, 0.3, 0.33), 0.05, 0.88)
	_mat_rooftop = CityTextures.make_simple_mat(Color(0.22, 0.24, 0.27), 0.08, 0.82)
	_mat_road = CityTextures.make_road_material()
	_mat_grass = CityTextures.make_grass_material()
	_mat_path = CityTextures.make_simple_mat(Color(0.58, 0.54, 0.46), 0.0, 0.95)
	_mat_trunk = CityTextures.make_simple_mat(Color(0.28, 0.19, 0.12), 0.0, 0.95)
	_mat_leaf = CityTextures.make_simple_mat(Color(0.14, 0.44, 0.19), 0.0, 0.86)
	_mat_beacon = CityTextures.make_simple_mat(Color(0.18, 0.92, 1.0), 0.2, 0.2, 2.2)
	_mat_lab_glow = CityTextures.make_simple_mat(Color(0.66, 0.36, 1.0), 0.2, 0.2, 2.0)

func _define_districts() -> void:
	district_bounds = [
		{"name": "Verdant Park", "rect": Rect2(-90, 58, 180, 120)},
		{"name": "Harborview Residential", "rect": Rect2(68, -140, 140, 220)},
		{"name": "Foundry Industrial", "rect": Rect2(-210, -140, 142, 220)},
		{"name": "Downtown", "rect": Rect2(-68, -140, 136, 198)},
	]

	secret_areas = [
		{"id": "secret_underground_tunnel", "name": "Metro Access Tunnel", "pos": Vector3(-16.0, -7.5, -24.0), "radius": 10.0},
		{"id": "secret_chrysalis_lab", "name": "Hidden Chrysalis Lab", "pos": Vector3(-118.0, -7.5, -52.0), "radius": 12.0},
		{"id": "secret_rooftop_sanctum", "name": "Aegis Rooftop Hideout", "pos": Vector3(114.0, 30.0, -74.0), "radius": 10.0},
		{"id": "secret_park_pavilion", "name": "Overgrown Relay Vault", "pos": Vector3(0.0, 2.0, 134.0), "radius": 11.0},
	]

func _build_ground_and_roads() -> void:
	# Main city slab split into 4 pieces leaving an open ramp cutout at x=[-13..-3], z=[-36..-16]
	# so players can actually enter the underground Metro Tunnel & Hidden Chrysalis Lab!
	_add_static_box(Vector3(-126.5, -1.0, 0.0), Vector3(227.0, 2.0, 440.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundWest")
	_add_static_box(Vector3(118.5, -1.0, 0.0), Vector3(243.0, 2.0, 440.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundEast")
	_add_static_box(Vector3(-8.0, -1.0, -128.0), Vector3(10.0, 2.0, 184.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundNorth")
	_add_static_box(Vector3(-8.0, -1.0, 102.0), Vector3(10.0, 2.0, 236.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundSouth")

	# Primary avenue lanes for traffic AI
	var avenue_xs: Array[float] = [-108.0, -48.0, 0.0, 48.0, 108.0]
	for ax: float in avenue_xs:
		_traffic_lanes.append({"axis": "z", "coord": ax + 4.5, "dir": 1.0, "min": -145.0, "max": 145.0})
		_traffic_lanes.append({"axis": "z", "coord": ax - 4.5, "dir": -1.0, "min": -145.0, "max": 145.0})
	var avenue_zs: Array[float] = [-96.0, -44.0, 12.0, 56.0]
	for az: float in avenue_zs:
		_traffic_lanes.append({"axis": "x", "coord": az + 4.5, "dir": 1.0, "min": -175.0, "max": 175.0})
		_traffic_lanes.append({"axis": "x", "coord": az - 4.5, "dir": -1.0, "min": -175.0, "max": 175.0})

func _build_starting_rooftop() -> void:
	# Hero's starting rooftop overlooking Downtown avenues
	_add_building(Vector3(0.0, 0.0, 0.0), Vector3(22.0, 26.0, 22.0), _mat_downtown, "StartTower")
	# Decorative rooftop parapet rails & skylight
	_add_static_box(Vector3(0.0, 26.5, -10.4), Vector3(22.0, 1.0, 0.9), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "ParapetN")
	_add_static_box(Vector3(0.0, 26.5, 10.4), Vector3(22.0, 1.0, 0.9), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "ParapetS")
	_add_static_box(Vector3(7.0, 27.6, 7.0), Vector3(4.2, 3.2, 4.2), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "RoofAC")
	_add_static_box(Vector3(-7.0, 26.5, -6.0), Vector3(4.0, 0.8, 4.0), _mat_beacon, GameState.PHYSICS_LAYER_BUILDINGS, "LaunchPad")
	spawn_rooftop_pos = Vector3(0.0, 26.6, 2.0)

func _build_downtown_and_spire() -> void:
	var dt_blocks: Array[Array] = [
		[Vector3(-26, 0, -24), Vector3(20, 48, 20), _mat_glass],
		[Vector3(26, 0, -24), Vector3(20, 56, 20), _mat_downtown],
		[Vector3(-26, 0, 28), Vector3(18, 38, 18), _mat_downtown],
		[Vector3(26, 0, 28), Vector3(18, 42, 20), _mat_glass],
		[Vector3(-56, 0, -24), Vector3(20, 54, 22), _mat_glass],
		[Vector3(56, 0, -24), Vector3(20, 46, 22), _mat_downtown],
		[Vector3(-56, 0, 30), Vector3(18, 36, 18), _mat_downtown],
		[Vector3(56, 0, 30), Vector3(18, 40, 18), _mat_glass],
		[Vector3(-28, 0, -76), Vector3(22, 66, 22), _mat_glass],
		[Vector3(28, 0, -76), Vector3(22, 62, 22), _mat_glass],
		[Vector3(-58, 0, -76), Vector3(22, 50, 20), _mat_downtown],
		[Vector3(58, 0, -76), Vector3(22, 54, 20), _mat_downtown],
		[Vector3(-34, 0, -122), Vector3(24, 58, 22), _mat_downtown],
		[Vector3(34, 0, -122), Vector3(24, 64, 22), _mat_glass],
	]
	var idx: int = 0
	for b: Array in dt_blocks:
		_add_building(b[0] as Vector3, b[1] as Vector3, b[2] as StandardMaterial3D, "Downtown_%d" % idx)
		idx += 1

	# Landmark Helios Spire (Chapter 5 Finale arena)
	_add_building(Vector3(0.0, 0.0, -78.0), Vector3(26.0, 74.0, 26.0), _mat_glass, "HeliosSpireBase")
	_add_building(Vector3(0.0, 74.0, -78.0), Vector3(18.0, 30.0, 18.0), _mat_glass, "HeliosSpireMid")
	# Arena crown platform
	_add_static_box(Vector3(0.0, 105.0, -78.0), Vector3(26.0, 2.0, 26.0), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "SpireCrown")
	# Glowing spire beacon pylons
	for px: float in [-10.0, 10.0]:
		for pz: float in [-88.0, -68.0]:
			_add_static_box(Vector3(px, 110.0, pz), Vector3(1.6, 8.0, 1.6), _mat_beacon, GameState.PHYSICS_LAYER_BUILDINGS, "SpirePylon")
	spire_top_pos = Vector3(0.0, 106.8, -78.0)

func _build_residential_district() -> void:
	var idx: int = 0
	for gx: int in range(3):
		for gz: int in range(4):
			var px: float = 86.0 + float(gx) * 34.0
			var pz: float = -108.0 + float(gz) * 48.0
			var h: float = 16.0 + float((gx * 5 + gz * 7) % 16)
			_add_building(Vector3(px, 0.0, pz), Vector3(20.0, h, 24.0), _mat_res, "Res_%d" % idx)
			# Small rooftop awning / water tank prop for swinging character
			if idx % 2 == 0:
				_add_static_box(Vector3(px + 4.0, h + 1.4, pz - 4.0), Vector3(3.5, 2.8, 3.5), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "ResTank_%d" % idx)
			idx += 1

	# Rooftop Aegis Hideout Sanctuary (secret location)
	var hide_pos: Vector3 = Vector3(114.0, 28.0, -74.0)
	_add_building(Vector3(hide_pos.x, 0.0, hide_pos.z), Vector3(22.0, 28.0, 22.0), _mat_res, "HideoutTower")
	_add_static_box(Vector3(hide_pos.x, 29.0, hide_pos.z - 6.0), Vector3(10.0, 2.5, 6.0), _mat_beacon, GameState.PHYSICS_LAYER_BUILDINGS, "HideoutTerminal")

func _build_industrial_district() -> void:
	var idx: int = 0
	for gx: int in range(3):
		for gz: int in range(4):
			var px: float = -156.0 + float(gx) * 34.0
			var pz: float = -108.0 + float(gz) * 48.0
			var h: float = 14.0 + float((gx * 3 + gz * 9) % 14)
			_add_building(Vector3(px, 0.0, pz), Vector3(24.0, h, 24.0), _mat_ind, "Ind_%d" % idx)
			if gx == 0:
				# Tall industrial smokestack for dramatic swinging arcs
				_add_static_box(Vector3(px - 6.0, h + 14.0, pz), Vector3(3.6, 28.0, 3.6), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "Stack_%d" % idx)
			idx += 1

	# Open construction crane bridge between warehouses
	_add_static_box(Vector3(-122.0, 28.0, -34.0), Vector3(44.0, 2.0, 5.0), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "CraneBeam")
	_add_static_box(Vector3(-122.0, 40.0, -64.0), Vector3(46.0, 2.0, 4.0), _mat_ind, GameState.PHYSICS_LAYER_BUILDINGS, "GantryBeam")

func _build_central_park() -> void:
	# Grass lawn & walking paths
	_add_static_box(Vector3(0.0, 0.08, 114.0), Vector3(168.0, 0.25, 110.0), _mat_grass, GameState.PHYSICS_LAYER_GROUND, "ParkLawn")
	_add_static_box(Vector3(0.0, 0.22, 114.0), Vector3(12.0, 0.12, 108.0), _mat_path, GameState.PHYSICS_LAYER_GROUND, "ParkPathNS")
	_add_static_box(Vector3(0.0, 0.22, 114.0), Vector3(164.0, 0.12, 10.0), _mat_path, GameState.PHYSICS_LAYER_GROUND, "ParkPathEW")

	# Pavilion landmark
	_add_static_box(Vector3(0.0, 0.8, 134.0), Vector3(18.0, 1.4, 18.0), _mat_concrete, GameState.PHYSICS_LAYER_GROUND, "ParkPavilionBase")
	_add_static_box(Vector3(0.0, 7.2, 134.0), Vector3(20.0, 1.4, 20.0), _mat_beacon, GameState.PHYSICS_LAYER_BUILDINGS, "ParkPavilionRoof")

	# Stylized trees around park paths
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026
	for i: int in range(28):
		var tx: float = rng.randf_range(-74.0, 74.0)
		var tz: float = rng.randf_range(68.0, 158.0)
		if absf(tx) < 13.0 or absf(tz - 114.0) < 11.0 or Vector2(tx, tz - 134.0).length() < 16.0:
			continue
		var th: float = rng.randf_range(5.5, 9.5)
		_add_static_box(Vector3(tx, th * 0.5, tz), Vector3(1.1, th, 1.1), _mat_trunk, GameState.PHYSICS_LAYER_BUILDINGS, "Trunk_%d" % i)
		var crown: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = rng.randf_range(2.8, 4.2)
		sm.height = sm.radius * 1.7
		sm.radial_segments = 8
		sm.rings = 5
		crown.mesh = sm
		crown.material_override = _mat_leaf
		crown.position = Vector3(tx, th + 1.4, tz)
		add_child(crown)

func _build_special_locations() -> void:
	# Underground access tunnel under Downtown -> Foundry Chrysalis Lab
	# Tunnel floor
	_add_static_box(Vector3(-66.0, -9.2, -38.0), Vector3(132.0, 1.4, 18.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "TunnelFloor")
	# Tunnel ceiling (crawlable upside-down!)
	_add_static_box(Vector3(-66.0, -2.2, -38.0), Vector3(132.0, 1.2, 18.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "TunnelCeiling")
	# Entry ramp from street cutout (x=[-13..-3], z=[-36..-16]) down to tunnel floor (y=-8.5)
	_add_static_box(Vector3(-8.0, -4.3, -26.0), Vector3(10.0, 1.0, 22.0), _mat_concrete, GameState.PHYSICS_LAYER_GROUND, "TunnelRamp", Vector3(-23.0, 0.0, 0.0))
	# Glowing entrance arch beacon so players can easily spot the underground access
	_add_static_box(Vector3(-13.2, 2.2, -16.0), Vector3(0.8, 4.4, 0.8), _mat_lab_glow, GameState.PHYSICS_LAYER_BUILDINGS, "TunnelArchL")
	_add_static_box(Vector3(-2.8, 2.2, -16.0), Vector3(0.8, 4.4, 0.8), _mat_lab_glow, GameState.PHYSICS_LAYER_BUILDINGS, "TunnelArchR")
	_add_static_box(Vector3(-8.0, 4.4, -16.0), Vector3(11.2, 0.8, 1.0), _mat_lab_glow, GameState.PHYSICS_LAYER_BUILDINGS, "TunnelArchTop")

	# Hidden Chrysalis Lab chamber
	_add_static_box(Vector3(-118.0, -9.2, -52.0), Vector3(36.0, 1.4, 34.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "LabFloor")
	_add_static_box(Vector3(-118.0, -2.0, -52.0), Vector3(36.0, 1.2, 34.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "LabCeiling")
	_add_static_box(Vector3(-118.0, -5.5, -52.0), Vector3(3.2, 6.0, 3.2), _mat_lab_glow, GameState.PHYSICS_LAYER_UNDERGROUND, "ChrysalisCore")
	var lab_light: OmniLight3D = OmniLight3D.new()
	lab_light.position = Vector3(-118.0, -4.0, -52.0)
	lab_light.light_color = Color(0.66, 0.36, 1.0)
	lab_light.light_energy = 3.2
	lab_light.omni_range = 24.0
	add_child(lab_light)

func _define_shard_locations() -> void:
	shard_positions = [
		{"id": "shard_01", "pos": Vector3(0.0, 28.0, -8.0)},
		{"id": "shard_02", "pos": Vector3(-26.0, 50.0, -24.0)},
		{"id": "shard_03", "pos": Vector3(26.0, 58.0, -24.0)},
		{"id": "shard_04", "pos": Vector3(56.0, 48.0, -24.0)},
		{"id": "shard_05", "pos": Vector3(-56.0, 56.0, -24.0)},
		{"id": "shard_06", "pos": Vector3(86.0, 24.0, -60.0)},
		{"id": "shard_07", "pos": Vector3(114.0, 31.0, -74.0)},
		{"id": "shard_08", "pos": Vector3(-122.0, 30.5, -34.0)},
		{"id": "shard_09", "pos": Vector3(-122.0, 42.5, -64.0)},
		{"id": "shard_10", "pos": Vector3(0.0, 9.2, 134.0)},
		{"id": "shard_11", "pos": Vector3(-118.0, -6.5, -44.0)},
		{"id": "shard_12", "pos": Vector3(0.0, 108.5, -86.0)},
	]

func _build_perimeter_skyline_backdrop() -> void:
	# Pure visual distant skyline silhouettes for horizon depth (no collision cost)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001
	var backdrop_mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(0.09, 0.13, 0.2), 0.15, 0.7)
	for i: int in range(36):
		var angle: float = (float(i) / 36.0) * TAU
		var radius: float = rng.randf_range(215.0, 255.0)
		var h: float = rng.randf_range(38.0, 105.0)
		var w: float = rng.randf_range(16.0, 30.0)
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(w, h, w)
		mi.mesh = bm
		mi.material_override = backdrop_mat
		mi.position = Vector3(cos(angle) * radius, h * 0.5 - 1.0, sin(angle) * radius)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _add_building(base_pos: Vector3, size: Vector3, mat: StandardMaterial3D, node_name: String) -> void:
	building_count += 1
	var center: Vector3 = Vector3(base_pos.x, base_pos.y + size.y * 0.5, base_pos.z)
	_add_static_box(center, size, mat, GameState.PHYSICS_LAYER_BUILDINGS, node_name)
	# Crisp flat roof cap so landings feel distinct
	_add_static_box(Vector3(base_pos.x, base_pos.y + size.y + 0.15, base_pos.z), Vector3(size.x + 0.3, 0.3, size.z + 0.3), _mat_rooftop, GameState.PHYSICS_LAYER_BUILDINGS, "%s_Cap" % node_name)

func _add_static_box(center: Vector3, size: Vector3, mat: Material, layer: int, node_name: String, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = center
	body.rotation_degrees = rot_deg

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.visibility_range_end = 460.0
	body.add_child(mi)

	add_child(body)
	return body
