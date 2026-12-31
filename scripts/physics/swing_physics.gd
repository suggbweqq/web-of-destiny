class_name SwingPhysics
extends Node

## Real physics-based pendulum tether simulation for Web of Destiny.
## No fake flying: computes gravity, radial tether constraint, tension force,
## tangential momentum preservation, directional swing pumping, damping, and safe speed caps.

@export var gravity_accel: float = 26.5
@export var max_swing_speed: float = 54.0
@export var min_tether_length: float = 7.5
@export var tether_stiffness: float = 18.0
@export var radial_damping: float = 0.92
@export var air_drag: float = 0.018
@export var pump_force: float = 19.5
@export var lateral_steer_force: float = 14.5
@export var reel_in_speed: float = 6.0
@export var release_up_boost: float = 4.2
@export var release_forward_boost: float = 3.2

var is_attached: bool = false
var anchor_point: Vector3 = Vector3.ZERO
var anchor_normal: Vector3 = Vector3.UP
var rope_length: float = 20.0
var last_tension_force: Vector3 = Vector3.ZERO
var last_radial_dir: Vector3 = Vector3.UP
var last_tangential_speed: float = 0.0
var swing_time: float = 0.0
var _reattach_blend: float = 0.0

func attach(new_anchor: Vector3, new_normal: Vector3, player_pos: Vector3, current_velocity: Vector3) -> void:
	is_attached = true
	anchor_point = new_anchor
	anchor_normal = new_normal.normalized()
	var dist: float = player_pos.distance_to(anchor_point)
	# Slightly shorten rope length on high-speed downward plunge to create crisp arc catch
	var shorten: float = 0.94 if current_velocity.y < -6.0 else 0.985
	rope_length = maxf(min_tether_length, dist * shorten)
	swing_time = 0.0
	_reattach_blend = 0.16
	last_tension_force = Vector3.ZERO

func detach(current_velocity: Vector3, with_jump_boost: bool = false) -> Vector3:
	is_attached = false
	last_tension_force = Vector3.ZERO
	swing_time = 0.0
	var out_vel: Vector3 = current_velocity
	if with_jump_boost:
		var flat: Vector3 = Vector3(out_vel.x, 0.0, out_vel.z)
		var fwd: Vector3 = flat.normalized() if flat.length() > 1.0 else Vector3.ZERO
		out_vel += Vector3.UP * release_up_boost + fwd * release_forward_boost
	# Clamp safely without suddenly killing momentum
	return _clamp_speed(out_vel)

## Core fixed-timestep tether physics update. Returns new velocity vector.
func step(
	delta: float,
	player_pos: Vector3,
	current_velocity: Vector3,
	move_input: Vector2,
	cam_forward: Vector3,
	cam_right: Vector3,
	dive_bonus_speed: float = 0.0
) -> Vector3:
	if not is_attached or delta <= 0.0:
		return current_velocity

	swing_time += delta
	_reattach_blend = maxf(0.0, _reattach_blend - delta)

	var vel: Vector3 = current_velocity
	# Inject dive-to-swing momentum conversion on the initial catch
	if dive_bonus_speed > 0.01 and swing_time <= 0.05:
		var horiz: Vector3 = Vector3(cam_forward.x, 0.0, cam_forward.z).normalized()
		vel += horiz * dive_bonus_speed

	# 1. Apply gravity
	vel.y -= gravity_accel * delta

	# 2. Vector from player to anchor (radial tension direction)
	var to_anchor: Vector3 = anchor_point - player_pos
	var dist: float = to_anchor.length()
	if dist < 0.001:
		return vel
	var radial_dir: Vector3 = to_anchor / dist
	last_radial_dir = radial_dir

	# 3. Directional player input projected onto swing tangent plane
	var input_len: float = move_input.length()
	if input_len > 0.05:
		var fwd_flat: Vector3 = Vector3(cam_forward.x, 0.0, cam_forward.z)
		fwd_flat = fwd_flat.normalized() if fwd_flat.length_squared() > 0.001 else Vector3.FORWARD
		var right_flat: Vector3 = Vector3(cam_right.x, 0.0, cam_right.z)
		right_flat = right_flat.normalized() if right_flat.length_squared() > 0.001 else Vector3.RIGHT

		var desired_dir: Vector3 = (fwd_flat * -move_input.y + right_flat * move_input.x).normalized()
		# Project onto plane perpendicular to tether so input creates true swing torque
		var tangent_drive: Vector3 = desired_dir - radial_dir * desired_dir.dot(radial_dir)
		if tangent_drive.length_squared() > 0.001:
			tangent_drive = tangent_drive.normalized()
			var pump_mult: float = GameState.get_upgrade_multiplier("swing_pump_mult", 1.0)
			var steer_mult: float = GameState.get_upgrade_multiplier("swing_steer_mult", 1.0)
			# Stronger pump near the bottom of the arc for satisfying pendulum acceleration
			var arc_factor: float = clampf(1.25 - absf(player_pos.y - (anchor_point.y - rope_length)) / maxf(rope_length, 8.0), 0.55, 1.35)
			var forward_comp: float = clampf(absf(move_input.y), 0.0, 1.0)
			var side_comp: float = clampf(absf(move_input.x), 0.0, 1.0)
			var drive_accel: float = forward_comp * pump_force * pump_mult * arc_factor + side_comp * lateral_steer_force * steer_mult
			vel += tangent_drive * drive_accel * delta

	# 4. Gentle dynamic reel-in when player swings near the ground to prevent scraping
	if player_pos.y < 5.0 and rope_length > min_tether_length + 1.5 and dist > min_tether_length:
		rope_length = maxf(min_tether_length, rope_length - reel_in_speed * delta)

	# 5. Predict next distance and enforce taut tether constraint
	var next_pos: Vector3 = player_pos + vel * delta
	var next_to_anchor: Vector3 = anchor_point - next_pos
	var next_dist: float = next_to_anchor.length()

	last_tension_force = Vector3.ZERO
	if next_dist >= rope_length:
		var radial_vel_scalar: float = vel.dot(radial_dir) # negative means moving away from anchor
		if radial_vel_scalar < 0.0:
			# Cancel outward radial velocity component (preserves tangential speed!)
			var cancel_vec: Vector3 = -radial_dir * radial_vel_scalar
			vel += cancel_vec * radial_damping
			last_tension_force = cancel_vec / maxf(delta, 0.001)

		# Spring correction for excess stretch so rope length stays accurate across frame rates
		var stretch: float = next_dist - rope_length
		if stretch > 0.0:
			var correction_speed: float = minf(stretch * tether_stiffness, 26.0)
			vel += radial_dir * correction_speed * delta * (1.0 - 0.35 * (_reattach_blend / 0.16))
			last_tension_force += radial_dir * (stretch * tether_stiffness)

	# 6. Mild aerodynamic drag to prevent infinite acceleration
	var speed: float = vel.length()
	if speed > 0.01:
		var drag_factor: float = maxf(0.0, 1.0 - air_drag * delta * (1.0 + speed / 60.0))
		vel *= drag_factor

	# Compute tangential speed for animations, FOV, wind audio & debug telemetry
	var tangent_vel: Vector3 = vel - radial_dir * vel.dot(radial_dir)
	last_tangential_speed = tangent_vel.length()

	return _clamp_speed(vel)

## Ensures position cannot stay outside rope radius if a collision or lag spike occurred.
func get_constraint_pull(player_pos: Vector3) -> Vector3:
	if not is_attached:
		return Vector3.ZERO
	var to_anchor: Vector3 = anchor_point - player_pos
	var dist: float = to_anchor.length()
	if dist <= rope_length + 0.35 or dist < 0.001:
		return Vector3.ZERO
	var excess: float = dist - rope_length
	return (to_anchor / dist) * minf(excess * 0.55, 2.5)

func _clamp_speed(v: Vector3) -> Vector3:
	var spd: float = v.length()
	var cap: float = max_swing_speed * (1.12 if GameState.has_upgrade("web_air_mastery") else 1.0)
	if spd > cap and spd > 0.001:
		return v * (cap / spd)
	return v
