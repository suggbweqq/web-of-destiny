extends Node

## Unified headless CI test runner executed inside a real SceneTree with autoloads active.

func _ready() -> void:
	var passed: int = 0
	var failed: int = 0

	# 1. Web Swing Physics & Air Control
	var sp: SwingPhysics = SwingPhysics.new()
	var anchor: Vector3 = Vector3(0.0, 45.0, -10.0)
	var start_pos: Vector3 = Vector3(0.0, 22.0, 10.0)
	var init_vel: Vector3 = Vector3(0.0, -8.0, -16.0)
	sp.attach(anchor, Vector3.UP, start_pos, init_vel)
	if sp.is_attached and sp.rope_length >= sp.min_tether_length and sp.rope_length < start_pos.distance_to(anchor):
		passed += 1
	else:
		failed += 1
		push_error("FAIL: attach rope_length=%f" % sp.rope_length)

	var pos: Vector3 = start_pos
	var vel: Vector3 = init_vel
	var dt: float = 1.0 / 60.0
	for i: int in range(60):
		vel = sp.step(dt, pos, vel, Vector2(0.0, -1.0), Vector3.FORWARD, Vector3.RIGHT, 0.0)
		pos += vel * dt
		pos += sp.get_constraint_pull(pos)
	if vel.length() > 10.0 and vel.length() <= sp.max_swing_speed + 0.1 and is_finite(pos.x) and is_finite(pos.y):
		passed += 1
	else:
		failed += 1
		push_error("FAIL: swing step unstable vel=%s pos=%s" % [str(vel), str(pos)])

	var pre_len: float = vel.length()
	var rel_vel: Vector3 = sp.detach(vel, true)
	if not sp.is_attached and rel_vel.y > vel.y and rel_vel.length() >= pre_len * 0.85:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: release momentum check failed")

	var ac: AirControl = AirControl.new()
	var air_v: Vector3 = Vector3(0.0, -2.0, -15.0)
	for j: int in range(30):
		air_v = ac.update_air_velocity(dt, air_v, Vector2(0.0, -1.0), Vector3.FORWARD, Vector3.RIGHT, true)
	var boost: float = ac.consume_dive_boost()
	if boost > 2.0 and air_v.y < -10.0:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: dive boost=%f" % boost)
	sp.free()
	ac.free()

	# 2. Campaign, Upgrades, Suits
	var order: Array[String] = CampaignData.get_mission_order()
	var missions: Dictionary = CampaignData.get_missions()
	var missions_ok: bool = order.size() == 15
	for mid: String in order:
		if not missions.has(mid):
			missions_ok = false
	if missions_ok and UpgradeCatalog.get_all_upgrades().size() == 12 and SuitCatalog.get_suit_ids().size() == 6:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: catalog counts mismatch")

	# 3. Save/Load roundtrip
	GameState.reset_for_new_game()
	GameState.current_chapter = 3
	GameState.upgrade_points = 5
	var saved: Dictionary = GameState.to_save_dict()
	GameState.reset_for_new_game()
	GameState.load_from_save_dict(saved)
	if GameState.current_chapter == 3 and GameState.upgrade_points == 5:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: save roundtrip mismatch")

	# 4. City budget, collectibles & open underground tunnel ramp access
	var city: CityGenerator = CityGenerator.new()
	city.build_city()
	var tunnel_arch_ok: bool = city.get_node_or_null("TunnelArchTop") != null and city.get_node_or_null("CityGround") == null
	if city.building_count > 30 and city.shard_positions.size() == 12 and city.secret_areas.size() == 4 and tunnel_arch_ok:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: city budget count=%d shards=%d secrets=%d tunnel_ok=%s" % [city.building_count, city.shard_positions.size(), city.secret_areas.size(), str(tunnel_arch_ok)])
	city.free()

	# 5. Main Menu & Player scene instantiation sanity
	var player_scene: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	var player_inst: Node = player_scene.instantiate() if player_scene != null else null
	var mm_scene: PackedScene = load("res://scenes/main/main_menu.tscn") as PackedScene
	var mm_inst: Node = mm_scene.instantiate() if mm_scene != null else null
	if player_inst != null and player_inst is PlayerController and mm_inst != null:
		passed += 1
		player_inst.free()
		mm_inst.free()
	else:
		failed += 1
		push_error("FAIL: player.tscn or main_menu.tscn failed to instantiate")

	print("TEST_RUNNER_SUMMARY: %d passed, %d failed" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
