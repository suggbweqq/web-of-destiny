class_name CityGenerator
extends Node3D

## Builds a grounded, realistic Helios Bay open world (not rainbow blocks!):
## - Neutral limestone, brick, concrete & reflective glass skyscrapers with rooftop details
## - Flowing Helios River cutting between Downtown/Park and Harborview with concrete seawalls
## - Two steel cable/arch bridges crossing the river (swing over AND under!)
## - Multi-tiered organic trees lining boulevards & filling Verdant Park (with park pond!)
## - Warm glowing streetlamps (auto-lit in Evening & Night)
## - Open underground ramp & arch leading to Metro Tunnel & Hidden Chrysalis Lab

var _mat_glass_blue: StandardMaterial3D
var _mat_glass_slate: StandardMaterial3D
var _mat_limestone: StandardMaterial3D
var _mat_brick: StandardMaterial3D
var _mat_ind_concrete: StandardMaterial3D
var _mat_concrete: StandardMaterial3D
var _mat_seawall: StandardMaterial3D
var _mat_rooftop: StandardMaterial3D
var _mat_road: StandardMaterial3D
var _mat_grass: StandardMaterial3D
var _mat_path: StandardMaterial3D
var _mat_steel: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_leaf_dark: StandardMaterial3D
var _mat_leaf_mid: StandardMaterial3D
var _mat_leaf_olive: StandardMaterial3D
var _mat_water: StandardMaterial3D
var _mat_lamp: StandardMaterial3D
var _mat_beacon: StandardMaterial3D
var _mat_lab_glow: StandardMaterial3D

var district_bounds: Array[Dictionary] = []
var secret_areas: Array[Dictionary] = []
var shard_positions: Array[Dictionary] = []
var building_count: int = 0
var street_y: float = 0.0
var spawn_rooftop_pos: Vector3 = Vector3(0.0, 26.6, 2.0)
var spire_top_pos: Vector3 = Vector3(0.0, 106.8, -78.0)

var _traffic_lanes: Array[Dictionary] = []
var _river_water_offset: float = 0.0

func build_city() -> void:
	_init_materials()
	_define_districts()
	_build_ground_river_and_roads()
	_build_river_bridges()
	_build_starting_rooftop()
	_build_downtown_and_spire()
	_build_residential_district()
	_build_industrial_district()
	_build_central_park()
	_build_street_trees_and_lamps()
	_build_special_locations()
	_define_shard_locations()
	_build_perimeter_skyline_backdrop()

func _process(delta: float) -> void:
	if _mat_water != null:
		_river_water_offset = fmod(_river_water_offset + delta * 0.045, 10.0)
		_mat_water.uv1_offset = Vector3(0.0, 0.0, _river_water_offset)

func get_traffic_lanes() -> Array[Dictionary]:
	return _traffic_lanes

func get_district_at(pos: Vector3) -> String:
	if pos.y < -2.0:
		return "Underground Passages"
	if pos.x >= 56.0 and pos.x <= 84.0:
		return "Helios Riverfront"
	for d: Dictionary in district_bounds:
		var r: Rect2 = d["rect"] as Rect2
		if r.has_point(Vector2(pos.x, pos.z)):
			return str(d["name"])
	return "Helios Bay"

func _init_materials() -> void:
	_mat_glass_blue = CityTextures.make_building_material(Color(0.32, 0.38, 0.44), Color(0.46, 0.62, 0.78), Color(0.95, 0.84, 0.62), 18, 8, 0.82)
	_mat_glass_slate = CityTextures.make_building_material(Color(0.36, 0.38, 0.4), Color(0.38, 0.48, 0.56), Color(0.92, 0.82, 0.64), 16, 7, 0.72)
	_mat_limestone = CityTextures.make_building_material(Color(0.68, 0.64, 0.58), Color(0.28, 0.36, 0.44), Color(1.0, 0.86, 0.58), 14, 6, 0.25)
	_mat_brick = CityTextures.make_building_material(Color(0.54, 0.38, 0.32), Color(0.28, 0.34, 0.4), Color(1.0, 0.84, 0.56), 8, 5, 0.16)
	_mat_ind_concrete = CityTextures.make_building_material(Color(0.44, 0.43, 0.41), Color(0.28, 0.33, 0.36), Color(0.96, 0.78, 0.48), 5, 4, 0.2)
	_mat_concrete = CityTextures.make_simple_mat(Color(0.56, 0.56, 0.54), 0.04, 0.88)
	_mat_seawall = CityTextures.make_simple_mat(Color(0.48, 0.48, 0.45), 0.02, 0.92)
	_mat_rooftop = CityTextures.make_simple_mat(Color(0.36, 0.37, 0.38), 0.05, 0.86)
	_mat_steel = CityTextures.make_simple_mat(Color(0.34, 0.38, 0.42), 0.62, 0.38)
	_mat_road = CityTextures.make_road_material()
	_mat_grass = CityTextures.make_grass_material()
	_mat_path = CityTextures.make_simple_mat(Color(0.7, 0.67, 0.61), 0.0, 0.94)
	_mat_trunk = CityTextures.make_bark_material()
	_mat_leaf_dark = CityTextures.make_simple_mat(Color(0.14, 0.29, 0.14), 0.0, 0.9)
	_mat_leaf_mid = CityTextures.make_simple_mat(Color(0.2, 0.38, 0.18), 0.0, 0.88)
	_mat_leaf_olive = CityTextures.make_simple_mat(Color(0.28, 0.42, 0.2), 0.0, 0.88)
	_mat_water = CityTextures.make_water_material()
	_mat_lamp = CityTextures.make_simple_mat(Color(1.0, 0.9, 0.66), 0.0, 0.2, 0.6)
	_mat_beacon = CityTextures.make_simple_mat(Color(0.2, 0.85, 0.96), 0.15, 0.25, 1.5)
	_mat_lab_glow = CityTextures.make_simple_mat(Color(0.62, 0.38, 0.92), 0.15, 0.25, 1.5)

func _define_districts() -> void:
	district_bounds = [
		{"name": "Verdant Park", "rect": Rect2(-90, 58, 146, 120)},
		{"name": "Harborview Residential", "rect": Rect2(84, -140, 140, 260)},
		{"name": "Foundry Industrial", "rect": Rect2(-210, -140, 142, 220)},
		{"name": "Downtown", "rect": Rect2(-68, -140, 124, 198)},
	]
	secret_areas = [
		{"id": "secret_underground_tunnel", "name": "Metro Access Tunnel", "pos": Vector3(-16.0, -7.5, -24.0), "radius": 10.0},
		{"id": "secret_chrysalis_lab", "name": "Hidden Chrysalis Lab", "pos": Vector3(-118.0, -7.5, -52.0), "radius": 12.0},
		{"id": "secret_rooftop_sanctum", "name": "Aegis Rooftop Hideout", "pos": Vector3(114.0, 30.0, -74.0), "radius": 10.0},
		{"id": "secret_park_pavilion", "name": "Overgrown Relay Vault", "pos": Vector3(-12.0, 2.0, 134.0), "radius": 11.0},
	]

func _build_ground_river_and_roads() -> void:
	# West bank (Downtown + Foundry + Park) leaving real open ramp cutout at x=[-13..-3], z=[-36..-16]
	# AND real Helios River channel from x=58 to x=84 running full north-south length!
	_add_static_box(Vector3(-126.5, -1.0, 0.0), Vector3(227.0, 2.0, 440.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundWest")
	_add_static_box(Vector3(27.5, -1.0, 0.0), Vector3(61.0, 2.0, 440.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundMid")
	_add_static_box(Vector3(-8.0, -1.0, -128.0), Vector3(10.0, 2.0, 184.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundNorth")
	_add_static_box(Vector3(-8.0, -1.0, 102.0), Vector3(10.0, 2.0, 236.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundSouth")

	# East bank (Harborview Residential across the river)
	_add_static_box(Vector3(162.0, -1.0, 0.0), Vector3(156.0, 2.0, 440.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "CityGroundEast")

	# Riverbed floor (deep sandy-stone bed) & concrete seawall embankments with walkways
	_add_static_box(Vector3(71.0, -5.0, 0.0), Vector3(28.0, 1.2, 440.0), _mat_seawall, GameState.PHYSICS_LAYER_GROUND, "RiverBed")
	_add_static_box(Vector3(57.2, -1.6, 0.0), Vector3(1.6, 4.4, 440.0), _mat_seawall, GameState.PHYSICS_LAYER_BUILDINGS, "RiverWallW")
	_add_static_box(Vector3(84.8, -1.6, 0.0), Vector3(1.6, 4.4, 440.0), _mat_seawall, GameState.PHYSICS_LAYER_BUILDINGS, "RiverWallE")
	# Riverfront stone promenades
	_add_static_box(Vector3(54.2, 0.14, 0.0), Vector3(5.0, 0.28, 440.0), _mat_path, GameState.PHYSICS_LAYER_GROUND, "PromenadeW")
	_add_static_box(Vector3(87.8, 0.14, 0.0), Vector3(5.0, 0.28, 440.0), _mat_path, GameState.PHYSICS_LAYER_GROUND, "PromenadeE")

	# Shimmering animated water surface (no solid collision so diving down splashes cleanly)
	var water_mi: MeshInstance3D = MeshInstance3D.new()
	water_mi.name = "HeliosRiverWater"
	var wm: BoxMesh = BoxMesh.new()
	wm.size = Vector3(26.0, 0.4, 440.0)
	water_mi.mesh = wm
	water_mi.material_override = _mat_water
	water_mi.position = Vector3(71.0, -1.5, 0.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)

	# Avenue traffic lanes
	var avenue_xs: Array[float] = [-108.0, -48.0, 0.0, 42.0, 108.0]
	for ax: float in avenue_xs:
		_traffic_lanes.append({"axis": "z", "coord": ax + 3.8, "dir": 1.0, "min": -145.0, "max": 145.0})
		_traffic_lanes.append({"axis": "z", "coord": ax - 3.8, "dir": -1.0, "min": -145.0, "max": 145.0})
	var avenue_zs: Array[float] = [-96.0, -44.0, 12.0, 56.0]
	for az: float in avenue_zs:
		_traffic_lanes.append({"axis": "x", "coord": az + 3.8, "dir": 1.0, "min": -175.0, "max": 175.0})
		_traffic_lanes.append({"axis": "x", "coord": az - 3.8, "dir": -1.0, "min": -175.0, "max": 175.0})

func _build_river_bridges() -> void:
	# Two iconic steel suspension bridges spanning Helios River (at z=-44 and z=12)
	for bz: float in [-44.0, 12.0]:
		_add_static_box(Vector3(71.0, 0.35, bz), Vector3(34.0, 0.9, 13.0), _mat_road, GameState.PHYSICS_LAYER_GROUND, "BridgeDeck_%.0f" % bz)
		# Side guardrails
		_add_static_box(Vector3(71.0, 1.35, bz - 6.3), Vector3(34.0, 1.3, 0.55), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgeRailN")
		_add_static_box(Vector3(71.0, 1.35, bz + 6.3), Vector3(34.0, 1.3, 0.55), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgeRailS")
		# Twin steel arch towers (great web-swing anchors right over the river!)
		for tx: float in [60.0, 82.0]:
			_add_static_box(Vector3(tx, 10.0, bz - 6.4), Vector3(1.5, 20.0, 1.5), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgePylonN")
			_add_static_box(Vector3(tx, 10.0, bz + 6.4), Vector3(1.5, 20.0, 1.5), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgePylonS")
			_add_static_box(Vector3(tx, 18.8, bz), Vector3(1.6, 1.4, 14.0), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgeCrossbar")
		# Overhead main suspension cables
		_add_static_box(Vector3(71.0, 18.5, bz - 6.4), Vector3(23.5, 0.45, 0.45), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgeCableN")
		_add_static_box(Vector3(71.0, 18.5, bz + 6.4), Vector3(23.5, 0.45, 0.45), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "BridgeCableS")

func _build_starting_rooftop() -> void:
	_add_building(Vector3(0.0, 0.0, 0.0), Vector3(22.0, 26.0, 22.0), _mat_limestone, "StartTower")
	_add_static_box(Vector3(0.0, 26.6, -10.5), Vector3(22.0, 1.0, 0.8), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "ParapetN")
	_add_static_box(Vector3(0.0, 26.6, 10.5), Vector3(22.0, 1.0, 0.8), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "ParapetS")
	_add_static_box(Vector3(-7.0, 26.5, -6.0), Vector3(3.6, 0.45, 3.6), _mat_beacon, GameState.PHYSICS_LAYER_BUILDINGS, "LaunchPad")
	spawn_rooftop_pos = Vector3(0.0, 26.6, 2.0)

func _build_downtown_and_spire() -> void:
	var dt_blocks: Array[Array] = [
		[Vector3(-26, 0, -24), Vector3(20, 48, 20), _mat_glass_blue],
		[Vector3(26, 0, -24), Vector3(20, 56, 20), _mat_limestone],
		[Vector3(-26, 0, 28), Vector3(18, 38, 18), _mat_glass_slate],
		[Vector3(26, 0, 28), Vector3(18, 42, 20), _mat_glass_blue],
		[Vector3(-56, 0, -24), Vector3(20, 54, 22), _mat_glass_blue],
		[Vector3(-56, 0, 30), Vector3(18, 36, 18), _mat_limestone],
		[Vector3(-28, 0, -76), Vector3(22, 66, 22), _mat_glass_slate],
		[Vector3(28, 0, -76), Vector3(22, 62, 22), _mat_glass_blue],
		[Vector3(-58, 0, -76), Vector3(22, 50, 20), _mat_limestone],
		[Vector3(-34, 0, -122), Vector3(24, 58, 22), _mat_glass_slate],
		[Vector3(34, 0, -122), Vector3(24, 64, 22), _mat_glass_blue],
		[Vector3(44, 0, -68), Vector3(15, 42, 16), _mat_brick],
	]
	var idx: int = 0
	for b: Array in dt_blocks:
		_add_building(b[0] as Vector3, b[1] as Vector3, b[2] as StandardMaterial3D, "Downtown_%d" % idx)
		idx += 1

	# Landmark Helios Spire (Chapter 5 Finale)
	_add_building(Vector3(0.0, 0.0, -78.0), Vector3(26.0, 74.0, 26.0), _mat_glass_blue, "HeliosSpireBase")
	_add_building(Vector3(0.0, 74.0, -78.0), Vector3(18.0, 30.0, 18.0), _mat_glass_slate, "HeliosSpireMid")
	_add_static_box(Vector3(0.0, 105.0, -78.0), Vector3(26.0, 2.0, 26.0), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "SpireCrown")
	for px: float in [-10.0, 10.0]:
		for pz: float in [-88.0, -68.0]:
			_add_static_box(Vector3(px, 110.0, pz), Vector3(1.5, 8.0, 1.5), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "SpirePylon")
	spire_top_pos = Vector3(0.0, 106.8, -78.0)

func _build_residential_district() -> void:
	var idx: int = 0
	for gx: int in range(3):
		for gz: int in range(4):
			var px: float = 104.0 + float(gx) * 34.0
			var pz: float = -108.0 + float(gz) * 48.0
			var h: float = 16.0 + float((gx * 5 + gz * 7) % 16)
			var mat: StandardMaterial3D = _mat_brick if (idx % 2 == 0) else _mat_limestone
			_add_building(Vector3(px, 0.0, pz), Vector3(20.0, h, 24.0), mat, "Res_%d" % idx)
			idx += 1

	var hide_pos: Vector3 = Vector3(114.0, 28.0, -74.0)
	_add_building(Vector3(hide_pos.x, 0.0, hide_pos.z), Vector3(22.0, 28.0, 22.0), _mat_brick, "HideoutTower")
	_add_static_box(Vector3(hide_pos.x, 29.0, hide_pos.z - 6.0), Vector3(8.0, 2.2, 5.0), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "HideoutTerminal")

func _build_industrial_district() -> void:
	var idx: int = 0
	for gx: int in range(3):
		for gz: int in range(4):
			var px: float = -156.0 + float(gx) * 34.0
			var pz: float = -108.0 + float(gz) * 48.0
			var h: float = 14.0 + float((gx * 3 + gz * 9) % 14)
			_add_building(Vector3(px, 0.0, pz), Vector3(24.0, h, 24.0), _mat_ind_concrete, "Ind_%d" % idx)
			if gx == 0:
				_add_static_box(Vector3(px - 6.0, h + 14.0, pz), Vector3(3.4, 28.0, 3.4), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "Stack_%d" % idx)
			idx += 1

	_add_static_box(Vector3(-122.0, 28.0, -34.0), Vector3(44.0, 2.0, 5.0), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "CraneBeam")
	_add_static_box(Vector3(-122.0, 40.0, -64.0), Vector3(46.0, 2.0, 4.0), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "GantryBeam")

func _build_central_park() -> void:
	# Natural lawn stopping cleanly at the west river promenade (x=52)
	_add_static_box(Vector3(-19.0, 0.08, 114.0), Vector3(142.0, 0.25, 112.0), _mat_grass, GameState.PHYSICS_LAYER_GROUND, "ParkLawn")
	_add_static_box(Vector3(-12.0, 0.22, 114.0), Vector3(10.0, 0.12, 108.0), _mat_path, GameState.PHYSICS_LAYER_GROUND, "ParkPathNS")
	_add_static_box(Vector3(-19.0, 0.22, 114.0), Vector3(138.0, 0.12, 9.0), _mat_path, GameState.PHYSICS_LAYER_GROUND, "ParkPathEW")

	# Reflecting park pond
	var pond: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 12.0
	pm.bottom_radius = 12.0
	pm.height = 0.24
	pm.radial_segments = 24
	pond.mesh = pm
	pond.material_override = _mat_water
	pond.position = Vector3(-42.0, 0.16, 92.0)
	add_child(pond)

	# Stone gazebo pavilion
	_add_static_box(Vector3(-12.0, 0.8, 134.0), Vector3(16.0, 1.4, 16.0), _mat_concrete, GameState.PHYSICS_LAYER_GROUND, "ParkPavilionBase")
	for px: float in [-18.5, -5.5]:
		for pz: float in [127.5, 140.5]:
			_add_static_box(Vector3(px, 4.0, pz), Vector3(1.0, 6.4, 1.0), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "PavPillar")
	_add_static_box(Vector3(-12.0, 7.6, 134.0), Vector3(18.0, 1.1, 18.0), _mat_steel, GameState.PHYSICS_LAYER_BUILDINGS, "ParkPavilionRoof")

	# Lush realistic multi-tiered organic trees
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026
	for i: int in range(38):
		var tx: float = rng.randf_range(-82.0, 46.0)
		var tz: float = rng.randf_range(64.0, 160.0)
		if absf(tx + 12.0) < 11.0 or absf(tz - 114.0) < 10.0:
			continue
		if Vector2(tx + 12.0, tz - 134.0).length() < 15.0 or Vector2(tx + 42.0, tz - 92.0).length() < 15.0:
			continue
		_spawn_realistic_tree(Vector3(tx, 0.18, tz), rng.randf_range(0.85, 1.38), rng.randi() % 3)

func _build_street_trees_and_lamps() -> void:
	# Boulevard trees along both river promenades
	for pz: float in [-112.0, -78.0, -18.0, 38.0, 76.0, 118.0]:
		_spawn_realistic_tree(Vector3(53.2, 0.25, pz), 0.95, 1)
		_spawn_realistic_tree(Vector3(88.8, 0.25, pz), 0.92, 0)

	# Warm glowing streetlamps lining Downtown, riverfronts, and park paths
	var lamp_positions: Array[Vector3] = [
		Vector3(53.8, 0.25, -44.0), Vector3(88.2, 0.25, -44.0),
		Vector3(53.8, 0.25, 12.0), Vector3(88.2, 0.25, 12.0),
		Vector3(-42.0, 0.0, -12.0), Vector3(-42.0, 0.0, 16.0),
		Vector3(14.0, 0.0, -12.0), Vector3(14.0, 0.0, 16.0),
		Vector3(-12.0, 0.2, 82.0), Vector3(-12.0, 0.2, 114.0),
		Vector3(14.0, 0.0, -64.0), Vector3(-14.0, 0.0, -64.0),
	]
	var pole_mesh: CylinderMesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.11
	pole_mesh.bottom_radius = 0.16
	pole_mesh.height = 6.2
	var bulb_mesh: SphereMesh = SphereMesh.new()
	bulb_mesh.radius = 0.42
	bulb_mesh.height = 0.52

	for lp: Vector3 in lamp_positions:
		var pole: MeshInstance3D = MeshInstance3D.new()
		pole.mesh = pole_mesh
		pole.material_override = _mat_steel
		pole.position = lp + Vector3(0.0, 3.1, 0.0)
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pole)

		var bulb: MeshInstance3D = MeshInstance3D.new()
		bulb.mesh = bulb_mesh
		bulb.material_override = _mat_lamp
		bulb.position = lp + Vector3(0.0, 6.2, 0.0)
		bulb.add_to_group("city_lamps")
		add_child(bulb)

	# Realistic park & riverfront benches, fire hydrants, and central park fountain
	var wood_mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(0.42, 0.27, 0.16), 0.02, 0.9)
	var hydrant_mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(0.76, 0.16, 0.14), 0.35, 0.42)
	var bench_spots: Array[Vector3] = [
		Vector3(53.4, 0.28, -28.0), Vector3(53.4, 0.28, 28.0),
		Vector3(88.6, 0.28, -28.0), Vector3(88.6, 0.28, 28.0),
		Vector3(-18.0, 0.28, 118.0), Vector3(-6.0, 0.28, 118.0),
		Vector3(-18.0, 0.28, 96.0), Vector3(-6.0, 0.28, 96.0),
	]
	for bp: Vector3 in bench_spots:
		var seat: MeshInstance3D = MeshInstance3D.new()
		var sm: BoxMesh = BoxMesh.new()
		sm.size = Vector3(2.2, 0.12, 0.62)
		seat.mesh = sm
		seat.material_override = wood_mat
		seat.position = bp + Vector3(0.0, 0.46, 0.0)
		seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seat.add_to_group("scalable_props")
		add_child(seat)
		var back: MeshInstance3D = MeshInstance3D.new()
		var bkm: BoxMesh = BoxMesh.new()
		bkm.size = Vector3(2.2, 0.45, 0.1)
		back.mesh = bkm
		back.material_override = wood_mat
		back.position = bp + Vector3(0.0, 0.72, 0.26)
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		back.add_to_group("scalable_props")
		add_child(back)
		for lx: float in [-0.9, 0.9]:
			var leg: MeshInstance3D = MeshInstance3D.new()
			var lm: BoxMesh = BoxMesh.new()
			lm.size = Vector3(0.12, 0.46, 0.56)
			leg.mesh = lm
			leg.material_override = _mat_steel
			leg.position = bp + Vector3(lx, 0.23, 0.0)
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leg.add_to_group("scalable_props")
			add_child(leg)

	# Downtown street corner fire hydrants
	for hp: Vector3 in [Vector3(-14.5, 0.0, -14.5), Vector3(14.5, 0.0, -14.5), Vector3(-14.5, 0.0, 14.5), Vector3(14.5, 0.0, 14.5)]:
		var hyd: MeshInstance3D = MeshInstance3D.new()
		var hm: CylinderMesh = CylinderMesh.new()
		hm.top_radius = 0.17
		hm.bottom_radius = 0.21
		hm.height = 0.78
		hm.radial_segments = 8
		hyd.mesh = hm
		hyd.material_override = hydrant_mat
		hyd.position = hp + Vector3(0.0, 0.39, 0.0)
		hyd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hyd.add_to_group("scalable_props")
		add_child(hyd)

	# Classic stone fountain in Verdant Park pond
	var f_base: MeshInstance3D = MeshInstance3D.new()
	var fbm: CylinderMesh = CylinderMesh.new()
	fbm.top_radius = 2.1
	fbm.bottom_radius = 2.4
	fbm.height = 1.6
	fbm.radial_segments = 12
	f_base.mesh = fbm
	f_base.material_override = _mat_concrete
	f_base.position = Vector3(-42.0, 0.9, 92.0)
	f_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_base.add_to_group("scalable_props")
	add_child(f_base)
	var f_spout: MeshInstance3D = MeshInstance3D.new()
	var fsm: CylinderMesh = CylinderMesh.new()
	fsm.top_radius = 0.5
	fsm.bottom_radius = 1.2
	fsm.height = 2.2
	fsm.radial_segments = 10
	f_spout.mesh = fsm
	f_spout.material_override = _mat_beacon
	f_spout.position = Vector3(-42.0, 2.2, 92.0)
	f_spout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_spout.add_to_group("scalable_props")
	add_child(f_spout)

func _spawn_realistic_tree(base_pos: Vector3, scale_f: float, tone: int) -> void:
	var tree_root: Node3D = Node3D.new()
	tree_root.position = base_pos
	tree_root.scale = Vector3(scale_f, scale_f, scale_f)

	var trunk: MeshInstance3D = MeshInstance3D.new()
	var tm: CylinderMesh = CylinderMesh.new()
	tm.top_radius = 0.24
	tm.bottom_radius = 0.42
	tm.height = 4.6
	tm.radial_segments = 8
	trunk.mesh = tm
	trunk.material_override = _mat_trunk
	trunk.position = Vector3(0.0, 2.3, 0.0)
	tree_root.add_child(trunk)

	var leaf_mat: StandardMaterial3D = _mat_leaf_dark if tone == 0 else (_mat_leaf_mid if tone == 1 else _mat_leaf_olive)
	var clusters: Array[Array] = [
		[Vector3(0.0, 5.2, 0.0), 2.3, 0.86],
		[Vector3(-1.35, 4.7, 0.8), 1.65, 0.82],
		[Vector3(1.3, 4.85, -0.7), 1.75, 0.84],
		[Vector3(0.35, 6.55, 0.25), 1.55, 0.78],
	]
	for cl: Array in clusters:
		var crown: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = float(cl[1])
		sm.height = float(cl[1]) * 1.65
		sm.radial_segments = 8
		sm.rings = 5
		crown.mesh = sm
		crown.material_override = leaf_mat
		crown.position = cl[0] as Vector3
		crown.scale = Vector3(1.0, float(cl[2]), 1.0)
		crown.visibility_range_end = 260.0
		tree_root.add_child(crown)

	add_child(tree_root)

func _build_special_locations() -> void:
	_add_static_box(Vector3(-66.0, -9.2, -38.0), Vector3(132.0, 1.4, 18.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "TunnelFloor")
	_add_static_box(Vector3(-66.0, -2.2, -38.0), Vector3(132.0, 1.2, 18.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "TunnelCeiling")
	_add_static_box(Vector3(-8.0, -4.3, -26.0), Vector3(10.0, 1.0, 22.0), _mat_concrete, GameState.PHYSICS_LAYER_GROUND, "TunnelRamp", Vector3(-23.0, 0.0, 0.0))
	_add_static_box(Vector3(-13.2, 2.2, -16.0), Vector3(0.8, 4.4, 0.8), _mat_lab_glow, GameState.PHYSICS_LAYER_BUILDINGS, "TunnelArchL")
	_add_static_box(Vector3(-2.8, 2.2, -16.0), Vector3(0.8, 4.4, 0.8), _mat_lab_glow, GameState.PHYSICS_LAYER_BUILDINGS, "TunnelArchR")
	_add_static_box(Vector3(-8.0, 4.4, -16.0), Vector3(11.2, 0.8, 1.0), _mat_lab_glow, GameState.PHYSICS_LAYER_BUILDINGS, "TunnelArchTop")

	_add_static_box(Vector3(-118.0, -9.2, -52.0), Vector3(36.0, 1.4, 34.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "LabFloor")
	_add_static_box(Vector3(-118.0, -2.0, -52.0), Vector3(36.0, 1.2, 34.0), _mat_concrete, GameState.PHYSICS_LAYER_UNDERGROUND, "LabCeiling")
	_add_static_box(Vector3(-118.0, -5.5, -52.0), Vector3(3.2, 6.0, 3.2), _mat_lab_glow, GameState.PHYSICS_LAYER_UNDERGROUND, "ChrysalisCore")
	var lab_light: OmniLight3D = OmniLight3D.new()
	lab_light.position = Vector3(-118.0, -4.0, -52.0)
	lab_light.light_color = Color(0.66, 0.42, 1.0)
	lab_light.light_energy = 3.2
	lab_light.omni_range = 24.0
	add_child(lab_light)

func _define_shard_locations() -> void:
	shard_positions = [
		{"id": "shard_01", "pos": Vector3(0.0, 28.0, -8.0)},
		{"id": "shard_02", "pos": Vector3(-26.0, 50.0, -24.0)},
		{"id": "shard_03", "pos": Vector3(26.0, 58.0, -24.0)},
		{"id": "shard_04", "pos": Vector3(71.0, 19.5, -44.0)},
		{"id": "shard_05", "pos": Vector3(-56.0, 56.0, -24.0)},
		{"id": "shard_06", "pos": Vector3(104.0, 22.0, -60.0)},
		{"id": "shard_07", "pos": Vector3(114.0, 31.0, -74.0)},
		{"id": "shard_08", "pos": Vector3(-122.0, 30.5, -34.0)},
		{"id": "shard_09", "pos": Vector3(-122.0, 42.5, -64.0)},
		{"id": "shard_10", "pos": Vector3(-12.0, 9.2, 134.0)},
		{"id": "shard_11", "pos": Vector3(-118.0, -6.5, -44.0)},
		{"id": "shard_12", "pos": Vector3(0.0, 108.5, -86.0)},
	]

func _build_perimeter_skyline_backdrop() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001
	var backdrop_mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(0.36, 0.42, 0.5), 0.12, 0.72)
	for i: int in range(36):
		var angle: float = (float(i) / 36.0) * TAU
		var radius: float = rng.randf_range(215.0, 255.0)
		var h: float = rng.randf_range(38.0, 108.0)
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
	# Crisp parapet roof cap + realistic mechanical penthouse / HVAC / antenna silhouette
	_add_static_box(Vector3(base_pos.x, base_pos.y + size.y + 0.2, base_pos.z), Vector3(size.x + 0.35, 0.4, size.z + 0.35), _mat_rooftop, GameState.PHYSICS_LAYER_BUILDINGS, "%s_Cap" % node_name)
	if node_name != "StartTower" and size.y >= 18.0:
		var ph_w: float = size.x * 0.38
		var ph_d: float = size.z * 0.36
		var ph_h: float = 3.2 if size.y > 40.0 else 2.4
		_add_static_box(Vector3(base_pos.x + size.x * 0.14, base_pos.y + size.y + ph_h * 0.5, base_pos.z - size.z * 0.12), Vector3(ph_w, ph_h, ph_d), _mat_concrete, GameState.PHYSICS_LAYER_BUILDINGS, "%s_PH" % node_name)
		if size.y > 44.0:
			var spire: MeshInstance3D = MeshInstance3D.new()
			var sm: CylinderMesh = CylinderMesh.new()
			sm.top_radius = 0.08
			sm.bottom_radius = 0.22
			sm.height = 9.0
			spire.mesh = sm
			spire.material_override = _mat_steel
			spire.position = Vector3(base_pos.x - size.x * 0.18, base_pos.y + size.y + 4.5, base_pos.z + size.z * 0.16)
			spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spire.add_to_group("scalable_props")
			add_child(spire)
		elif node_name.begins_with("Res_") and (hash(node_name) % 2 == 0):
			var wt_tank: MeshInstance3D = MeshInstance3D.new()
			var wtm: CylinderMesh = CylinderMesh.new()
			wtm.top_radius = 1.55
			wtm.bottom_radius = 1.65
			wtm.height = 3.2
			wtm.radial_segments = 10
			wt_tank.mesh = wtm
			wt_tank.material_override = _mat_trunk
			wt_tank.position = Vector3(base_pos.x - size.x * 0.2, base_pos.y + size.y + 3.4, base_pos.z + size.z * 0.18)
			wt_tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wt_tank.add_to_group("scalable_props")
			add_child(wt_tank)
			var wt_roof: MeshInstance3D = MeshInstance3D.new()
			var wrm: CylinderMesh = CylinderMesh.new()
			wrm.top_radius = 0.05
			wrm.bottom_radius = 1.85
			wrm.height = 1.25
			wrm.radial_segments = 10
			wt_roof.mesh = wrm
			wt_roof.material_override = _mat_steel
			wt_roof.position = wt_tank.position + Vector3(0.0, 2.2, 0.0)
			wt_roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wt_roof.add_to_group("scalable_props")
			add_child(wt_roof)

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
