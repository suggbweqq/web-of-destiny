class_name PlayerAnimator
extends Node

## Smooth procedural animation controller covering all required superhero states:
## idle, walk, run, sprint, jump, fall, land, roll, wall_crawl, wall_run,
## web_swing, web_zip, dive, attack_1/2/3, kick, aerial_attack, dodge, special.

var current_state: String = "idle"
var _phase: float = 0.0
var _blend_speed: float = 12.0
var _action_timer: float = 0.0
var _land_squash: float = 0.0

func trigger_action(anim_name: String, duration: float = 0.3) -> void:
	current_state = anim_name
	_action_timer = duration
	if anim_name == "land":
		_land_squash = 1.0

func update_pose(
	delta: float,
	model: PlayerModel,
	base_state: String,
	speed: float,
	vertical_vel: float,
	is_overdrive: bool = false
) -> void:
	if model == null or model.body_root == null:
		return

	_phase += delta * (4.0 + clampf(speed * 0.45, 0.0, 12.0))
	_land_squash = maxf(0.0, _land_squash - delta * 5.0)

	if _action_timer > 0.0:
		_action_timer -= delta
	else:
		current_state = base_state

	if model.speed_trail_particles != null:
		model.speed_trail_particles.emitting = (speed > 20.0) or current_state == "web_swing" or current_state == "web_zip" or current_state == "dive" or is_overdrive

	var t_root_pos: Vector3 = Vector3.ZERO
	var t_root_rot: Vector3 = Vector3.ZERO
	var t_torso_rot: Vector3 = Vector3.ZERO
	var t_head_rot: Vector3 = Vector3.ZERO
	var t_l_arm: Vector3 = Vector3.ZERO
	var t_r_arm: Vector3 = Vector3.ZERO
	var t_l_fore: Vector3 = Vector3(-0.22, 0.0, 0.0)
	var t_r_fore: Vector3 = Vector3(-0.22, 0.0, 0.0)
	var t_l_leg: Vector3 = Vector3.ZERO
	var t_r_leg: Vector3 = Vector3.ZERO
	var t_l_shin: Vector3 = Vector3(0.08, 0.0, 0.0)
	var t_r_shin: Vector3 = Vector3(0.08, 0.0, 0.0)

	match current_state:
		"idle":
			var breath: float = sin(_phase * 0.45) * 0.03
			t_root_pos.y = breath * 0.8
			t_torso_rot.x = 0.04 + breath
			t_l_arm = Vector3(0.06, 0.0, 0.14)
			t_r_arm = Vector3(0.06, 0.0, -0.14)
			t_l_fore = Vector3(-0.32, 0.0, 0.0)
			t_r_fore = Vector3(-0.32, 0.0, 0.0)
		"walk", "run", "sprint":
			var amp: float = 0.48 if current_state == "walk" else (0.85 if current_state == "run" else 1.12)
			var lean: float = 0.08 if current_state == "walk" else (0.24 if current_state == "run" else 0.42)
			var swing: float = sin(_phase)
			t_root_pos.y = absf(cos(_phase)) * (0.04 if current_state == "walk" else 0.11)
			t_torso_rot = Vector3(lean, -swing * 0.14, 0.0)
			t_head_rot.x = -lean * 0.55
			t_l_leg.x = swing * amp
			t_r_leg.x = -swing * amp
			t_l_shin.x = maxf(0.0, -cos(_phase)) * amp * 0.9
			t_r_shin.x = maxf(0.0, cos(_phase)) * amp * 0.9
			t_l_arm.x = -swing * amp * 0.85
			t_r_arm.x = swing * amp * 0.85
			t_l_fore.x = -0.55 - maxf(0.0, -swing) * 0.45
			t_r_fore.x = -0.55 - maxf(0.0, swing) * 0.45
		"jump":
			t_torso_rot.x = 0.16
			t_r_arm = Vector3(-2.1, 0.0, -0.25)
			t_l_arm = Vector3(0.65, 0.0, 0.32)
			t_r_leg = Vector3(0.65, 0.0, 0.0)
			t_r_shin = Vector3(0.95, 0.0, 0.0)
			t_l_leg = Vector3(-0.35, 0.0, 0.0)
			t_l_shin = Vector3(0.28, 0.0, 0.0)
		"fall":
			t_torso_rot.x = 0.32
			t_l_arm = Vector3(-0.9, 0.0, 0.85)
			t_r_arm = Vector3(-0.9, 0.0, -0.85)
			t_l_leg = Vector3(0.45, 0.0, 0.14)
			t_r_leg = Vector3(-0.22, 0.0, -0.14)
			t_l_shin = Vector3(0.68, 0.0, 0.0)
			t_r_shin = Vector3(0.35, 0.0, 0.0)
		"dive":
			t_root_rot.x = 1.25
			t_l_arm = Vector3(0.35, 0.0, 0.35)
			t_r_arm = Vector3(0.35, 0.0, -0.35)
			t_l_leg = Vector3(0.15, 0.0, 0.06)
			t_r_leg = Vector3(0.15, 0.0, -0.06)
			t_head_rot.x = -0.75
		"web_swing":
			var arc_lean: float = clampf(vertical_vel * 0.025, -0.38, 0.55)
			t_root_rot.x = 0.38 + arc_lean * 0.45
			t_r_arm = Vector3(-2.65, 0.0, -0.18)
			t_r_fore = Vector3(-0.18, 0.0, 0.0)
			t_l_arm = Vector3(0.35, 0.0, 0.52)
			t_l_fore = Vector3(-0.55, 0.0, 0.0)
			t_l_leg = Vector3(0.75, 0.0, 0.12)
			t_l_shin = Vector3(1.15, 0.0, 0.0)
			t_r_leg = Vector3(0.18, 0.0, -0.12)
			t_r_shin = Vector3(0.48, 0.0, 0.0)
		"web_zip":
			t_root_rot.x = 0.85
			t_l_arm = Vector3(-2.6, 0.0, 0.12)
			t_r_arm = Vector3(-2.6, 0.0, -0.12)
			t_l_leg = Vector3(0.45, 0.0, 0.08)
			t_r_leg = Vector3(0.75, 0.0, -0.08)
			t_r_shin = Vector3(1.1, 0.0, 0.0)
		"wall_crawl":
			var c: float = sin(_phase * 0.9)
			t_torso_rot.x = 0.1
			t_l_arm = Vector3(-1.35 + c * 0.65, 0.0, 0.55)
			t_r_arm = Vector3(-1.35 - c * 0.65, 0.0, -0.55)
			t_l_leg = Vector3(0.55 - c * 0.55, 0.0, 0.35)
			t_r_leg = Vector3(0.55 + c * 0.55, 0.0, -0.35)
			t_l_shin = Vector3(0.8, 0.0, 0.0)
			t_r_shin = Vector3(0.8, 0.0, 0.0)
		"wall_run":
			var wr: float = sin(_phase * 1.15)
			t_torso_rot.x = 0.45
			t_l_leg.x = wr * 1.05
			t_r_leg.x = -wr * 1.05
			t_l_arm.x = -wr * 0.9
			t_r_arm.x = wr * 0.9
		"land":
			t_root_pos.y = -0.26 * _land_squash
			t_torso_rot.x = 0.55
			t_l_leg = Vector3(0.75, 0.0, 0.2)
			t_r_leg = Vector3(-0.35, 0.0, -0.2)
			t_l_shin = Vector3(1.05, 0.0, 0.0)
			t_r_shin = Vector3(1.1, 0.0, 0.0)
			t_r_arm = Vector3(-0.45, 0.0, -0.35)
		"roll":
			t_root_rot.x = (1.0 - (_action_timer / 0.36)) * TAU
			t_l_leg = Vector3(0.95, 0.0, 0.0)
			t_r_leg = Vector3(0.95, 0.0, 0.0)
			t_l_shin = Vector3(1.2, 0.0, 0.0)
			t_r_shin = Vector3(1.2, 0.0, 0.0)
		"dodge":
			t_root_rot.z = 0.48
			t_torso_rot.x = 0.52
			t_l_arm = Vector3(0.5, 0.0, 0.4)
			t_r_arm = Vector3(0.5, 0.0, -0.4)
		"attack_1":
			t_torso_rot = Vector3(0.18, -0.45, 0.0)
			t_r_arm = Vector3(-1.55, 0.0, -0.1)
			t_r_fore = Vector3(-0.1, 0.0, 0.0)
			t_l_arm = Vector3(-0.6, 0.0, 0.35)
		"attack_2":
			t_torso_rot = Vector3(0.2, 0.5, 0.0)
			t_l_arm = Vector3(-1.6, 0.0, 0.12)
			t_l_fore = Vector3(-0.08, 0.0, 0.0)
			t_r_arm = Vector3(0.4, 0.0, -0.25)
		"attack_3", "kick":
			t_torso_rot = Vector3(-0.25, 0.35, 0.0)
			t_r_leg = Vector3(-1.45, 0.0, -0.22)
			t_r_shin = Vector3(0.05, 0.0, 0.0)
			t_l_arm = Vector3(-0.4, 0.0, 0.65)
			t_r_arm = Vector3(0.4, 0.0, -0.55)
		"aerial_attack":
			t_root_rot.x = 0.38
			t_r_leg = Vector3(-1.55, 0.0, 0.0)
			t_r_shin = Vector3(0.05, 0.0, 0.0)
			t_l_leg = Vector3(0.85, 0.0, 0.0)
			t_l_shin = Vector3(1.15, 0.0, 0.0)
		"special":
			t_root_pos.y = -0.12
			t_torso_rot.x = 0.36
			t_l_arm = Vector3(-1.1, 0.0, 1.05)
			t_r_arm = Vector3(-1.1, 0.0, -1.05)
			t_l_leg = Vector3(0.35, 0.0, 0.32)
			t_r_leg = Vector3(0.35, 0.0, -0.32)

	var w: float = clampf(delta * _blend_speed, 0.0, 1.0)
	model.body_root.position = model.body_root.position.lerp(t_root_pos, w)
	model.body_root.rotation = _lerp_angle_vec(model.body_root.rotation, t_root_rot, w)
	model.torso.rotation = _lerp_angle_vec(model.torso.rotation, t_torso_rot, w)
	model.head.rotation = _lerp_angle_vec(model.head.rotation, t_head_rot, w)
	model.left_arm_pivot.rotation = _lerp_angle_vec(model.left_arm_pivot.rotation, t_l_arm, w)
	model.right_arm_pivot.rotation = _lerp_angle_vec(model.right_arm_pivot.rotation, t_r_arm, w)
	model.left_forearm_pivot.rotation = _lerp_angle_vec(model.left_forearm_pivot.rotation, t_l_fore, w)
	model.right_forearm_pivot.rotation = _lerp_angle_vec(model.right_forearm_pivot.rotation, t_r_fore, w)
	model.left_leg_pivot.rotation = _lerp_angle_vec(model.left_leg_pivot.rotation, t_l_leg, w)
	model.right_leg_pivot.rotation = _lerp_angle_vec(model.right_leg_pivot.rotation, t_r_leg, w)
	model.left_shin_pivot.rotation = _lerp_angle_vec(model.left_shin_pivot.rotation, t_l_shin, w)
	model.right_shin_pivot.rotation = _lerp_angle_vec(model.right_shin_pivot.rotation, t_r_shin, w)

func _lerp_angle_vec(a: Vector3, b: Vector3, t: float) -> Vector3:
	return Vector3(
		lerp_angle(a.x, b.x, t),
		lerp_angle(a.y, b.y, t),
		lerp_angle(a.z, b.z, t)
	)
