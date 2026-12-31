class_name AirControl
extends Node

## Airborne movement, directional steering, controlled diving, and dive-to-swing boost storage.

@export var air_accel: float = 17.5
@export var max_air_horiz_speed: float = 42.0
@export var dive_gravity_mult: float = 2.05
@export var normal_air_drag: float = 0.06
@export var dive_max_fall_speed: float = 52.0
@export var normal_max_fall_speed: float = 38.0
@export var gravity_accel: float = 26.5

var is_diving: bool = false
var dive_charge: float = 0.0 # Converted into forward swing momentum when catching a tether

func update_air_velocity(
	delta: float,
	current_velocity: Vector3,
	move_input: Vector2,
	cam_forward: Vector3,
	cam_right: Vector3,
	dive_held: bool
) -> Vector3:
	var vel: Vector3 = current_velocity
	is_diving = dive_held and vel.y < 6.0

	var g_mult: float = dive_gravity_mult if is_diving else 1.0
	vel.y -= gravity_accel * g_mult * delta

	var max_fall: float = dive_max_fall_speed if is_diving else normal_max_fall_speed
	if vel.y < -max_fall:
		vel.y = lerpf(vel.y, -max_fall, clampf(delta * 8.0, 0.0, 1.0))

	if is_diving:
		dive_charge = clampf(dive_charge + delta * 12.5, 0.0, 16.0)
	else:
		dive_charge = maxf(0.0, dive_charge - delta * 6.0)

	# Responsive air steering that never abruptly zeroes high swing velocity
	if move_input.length() > 0.05:
		var fwd_flat: Vector3 = Vector3(cam_forward.x, 0.0, cam_forward.z)
		fwd_flat = fwd_flat.normalized() if fwd_flat.length_squared() > 0.001 else Vector3.FORWARD
		var right_flat: Vector3 = Vector3(cam_right.x, 0.0, cam_right.z)
		right_flat = right_flat.normalized() if right_flat.length_squared() > 0.001 else Vector3.RIGHT
		var wish: Vector3 = (fwd_flat * -move_input.y + right_flat * move_input.x).normalized()

		var mastery: float = GameState.get_upgrade_multiplier("air_control_mult", 1.0)
		var horiz: Vector3 = Vector3(vel.x, 0.0, vel.z)
		var horiz_speed: float = horiz.length()
		var add_vec: Vector3 = wish * air_accel * mastery * delta
		var new_horiz: Vector3 = horiz + add_vec
		var allowed: float = maxf(max_air_horiz_speed, horiz_speed)
		if new_horiz.length() > allowed:
			new_horiz = new_horiz.normalized() * allowed
		vel.x = new_horiz.x
		vel.z = new_horiz.z
	else:
		# Very gentle drag preserves exhilarating swing release arcs
		var drag: float = maxf(0.0, 1.0 - normal_air_drag * delta)
		vel.x *= drag
		vel.z *= drag

	return vel

func consume_dive_boost() -> float:
	var mult: float = GameState.get_upgrade_multiplier("dive_boost_mult", 1.0)
	var boost: float = dive_charge * mult
	dive_charge = 0.0
	is_diving = false
	return boost

func reset() -> void:
	is_diving = false
	dive_charge = 0.0
