extends SceneTree

## Headless Godot 4.8 verification test for Web Swing Physics & Air Control.
## Run via: godot --headless -s res://tests/physics/test_web_physics.gd

var _ran: bool = false

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true

	var passed: int = 0
	var failed: int = 0

	var sp: SwingPhysics = SwingPhysics.new()
	var anchor: Vector3 = Vector3(0.0, 45.0, -10.0)
	var start_pos: Vector3 = Vector3(0.0, 22.0, 10.0)
	var init_vel: Vector3 = Vector3(0.0, -8.0, -16.0)

	# Test 1: Attach preserves anchor and sets sensible rope length
	sp.attach(anchor, Vector3.UP, start_pos, init_vel)
	if sp.is_attached and sp.rope_length >= sp.min_tether_length and sp.rope_length < start_pos.distance_to(anchor):
		passed += 1
	else:
		failed += 1
		push_error("FAIL: attach rope_length unexpected: %f" % sp.rope_length)

	# Test 2: Fixed-timestep pendulum step applies gravity and preserves forward momentum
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

	# Test 3: Release preserves momentum with optional jump boost
	var pre_len: float = vel.length()
	var rel_vel: Vector3 = sp.detach(vel, true)
	if not sp.is_attached and rel_vel.y > vel.y and rel_vel.length() >= pre_len * 0.85:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: release momentum check failed")

	# Test 4: AirControl dive charge converts cleanly
	var ac: AirControl = AirControl.new()
	var air_v: Vector3 = Vector3(0.0, -2.0, -15.0)
	for j: int in range(30):
		air_v = ac.update_air_velocity(dt, air_v, Vector2(0.0, -1.0), Vector3.FORWARD, Vector3.RIGHT, true)
	var boost: float = ac.consume_dive_boost()
	if boost > 2.0 and air_v.y < -10.0:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: dive boost unexpected=%f air_v=%s" % [boost, str(air_v)])

	sp.free()
	ac.free()
	print("test_web_physics: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
	return true
