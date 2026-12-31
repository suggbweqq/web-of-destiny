class_name PlayerController
extends CharacterBody3D

## Main superhero controller orchestrating ground movement, physics-based web swinging,
## continuous reattachment, web zip, wall crawl/run, air control, combat, and health/regen.

signal state_label_changed(state_name: String)

@export var walk_speed: float = 7.2
@export var run_speed: float = 11.8
@export var sprint_speed: float = 17.2
@export var ground_accel: float = 42.0
@export var ground_decel: float = 34.0
@export var jump_velocity: float = 12.6
@export var web_zip_speed: float = 38.0
@export var web_zip_cooldown: float = 0.72

@onready var model: PlayerModel = $PlayerModel
@onready var animator: PlayerAnimator = $PlayerAnimator
@onready var web_attachment: WebAttachment = $WebAttachment
@onready var swing_physics: SwingPhysics = $SwingPhysics
@onready var air_control: AirControl = $AirControl
@onready var wall_movement: WallMovement = $WallMovement
@onready var web_renderer: WebRenderer = $WebRenderer
@onready var web_debug: WebDebug = $WebDebug
@onready var combat: CombatSystem = $CombatSystem

var camera_rig: ThirdPersonCamera
var movement_state: String = "idle"
var external_move_input: Vector2 = Vector2.ZERO
var external_sprint_held: bool = false
var external_swing_held: bool = false
var external_dive_held: bool = false

var _was_on_floor: bool = true
var _zip_cd_timer: float = 0.0
var _zip_burst_timer: float = 0.0
var _footstep_timer: float = 0.0
var _out_of_combat_timer: float = 0.0
var _swing_held_prev: bool = false
var _invuln_timer: float = 0.0
var _overdrive_timer: float = 0.0
var _last_air_speed: float = 0.0
var _exclude_rids: Array[RID] = []

func _ready() -> void:
	collision_layer = GameState.PHYSICS_LAYER_PLAYER
	collision_mask = GameState.WORLD_SOLID_MASK | GameState.PHYSICS_LAYER_ENEMIES
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	_exclude_rids = [get_rid()]
	if web_renderer != null and model != null:
		web_renderer.set_web_color(model.current_web_color)
	if not GameState.suit_changed.is_connected(_on_suit_changed):
		GameState.suit_changed.connect(_on_suit_changed)
	if combat != null:
		combat.setup(self)

func _on_suit_changed(_id: String) -> void:
	if web_renderer != null and model != null:
		web_renderer.set_web_color(model.current_web_color)

func _physics_process(delta: float) -> void:
	if GameState.is_paused or GameState.is_in_cutscene:
		return

	_zip_cd_timer = maxf(0.0, _zip_cd_timer - delta)
	_zip_burst_timer = maxf(0.0, _zip_burst_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_overdrive_timer = maxf(0.0, _overdrive_timer - delta)
	_out_of_combat_timer += delta
	wall_movement.tick_cooldown(delta)

	if Input.is_action_just_pressed("toggle_debug"):
		GameState.apply_setting("debug_web_vectors", not bool(GameState.settings.get("debug_web_vectors", false)))

	# Passive health recovery after avoiding hits
	if _out_of_combat_timer > 4.5 and GameState.player_hp < GameState.player_max_hp:
		var regen_rate: float = 3.5 + GameState.get_upgrade_bonus("regen_bonus", 0.0)
		GameState.player_hp = minf(GameState.player_max_hp, GameState.player_hp + regen_rate * delta)
		GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, GameState.current_combo)

	var move_input: Vector2 = _get_combined_move_input()
	var sprint_held: bool = Input.is_action_pressed("sprint") or external_sprint_held
	var swing_held: bool = Input.is_action_pressed("web_swing") or external_swing_held
	var dive_held: bool = Input.is_action_pressed("dive") or external_dive_held

	if Input.is_action_just_pressed("jump"):
		request_jump()
	if Input.is_action_just_pressed("web_zip"):
		request_web_zip()
	if Input.is_action_just_pressed("attack"):
		request_attack()
	if Input.is_action_just_pressed("dodge"):
		request_dodge()
	if Input.is_action_just_pressed("special"):
		request_special()

	var cam_fwd: Vector3 = camera_rig.get_forward_dir() if camera_rig != null else -global_transform.basis.z
	var cam_right: Vector3 = camera_rig.get_right_dir() if camera_rig != null else global_transform.basis.x
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# Handle web swing attach / release / continuous reattach
	if GameState.web_unlocked:
		if swing_held and not _swing_held_prev:
			_try_attach_web(space_state, cam_fwd)
		elif swing_held and not swing_physics.is_attached and not is_on_floor():
			# Seamless airborne auto-reattach when holding swing
			_try_attach_web(space_state, cam_fwd)
		elif not swing_held and swing_physics.is_attached:
			_release_web(false)
	elif swing_physics.is_attached:
		_release_web(false)
	_swing_held_prev = swing_held

	# Tick combat & dodge overrides
	if combat != null:
		combat.tick(delta)

	var horiz_speed: float = Vector3(velocity.x, 0.0, velocity.z).length()
	var overdrive_mult: float = 1.25 if _overdrive_timer > 0.0 else 1.0

	if swing_physics.is_attached:
		wall_movement.force_detach(0.08)
		var dive_boost: float = air_control.consume_dive_boost()
		velocity = swing_physics.step(delta, global_position, velocity, move_input, cam_fwd, cam_right, dive_boost)
		var pull: Vector3 = swing_physics.get_constraint_pull(global_position)
		if pull.length_squared() > 0.0001:
			global_position += pull
		# Focus gain while swinging fast
		if swing_physics.last_tangential_speed > 20.0:
			add_focus(delta * 4.5)
		movement_state = "web_swing"
	elif _zip_burst_timer > 0.0:
		velocity.y -= 5.0 * delta
		movement_state = "web_zip"
	else:
		# Check wall crawl/run attachment when airborne or moving deliberately into a wall
		var facing: Vector3 = -model.global_transform.basis.z if model != null else cam_fwd
		var wall_hit: Dictionary = {"valid": false}
		if not is_on_floor() and wall_movement.can_attach() and (move_input.length() > 0.15 or wall_movement.on_wall_surface):
			wall_hit = wall_movement.detect_surface(space_state, global_position, facing, _exclude_rids)
		elif is_on_wall() and move_input.y < -0.5 and sprint_held and wall_movement.can_attach():
			wall_hit = wall_movement.detect_surface(space_state, global_position, facing, _exclude_rids)

		if bool(wall_hit.get("valid", false)):
			air_control.reset()
			velocity = wall_movement.update_wall_velocity(wall_hit, move_input, cam_fwd, cam_right, sprint_held, horiz_speed) * overdrive_mult
			movement_state = "wall_run" if wall_movement.is_wall_running else "wall_crawl"
		else:
			wall_movement.on_wall_surface = false
			wall_movement.is_wall_running = false
			if is_on_floor():
				air_control.reset()
				_update_ground_movement(delta, move_input, cam_fwd, cam_right, sprint_held, overdrive_mult)
			else:
				velocity = air_control.update_air_velocity(delta, velocity, move_input, cam_fwd, cam_right, dive_held)
				movement_state = "dive" if air_control.is_diving else ("jump" if velocity.y > 1.0 else "fall")

	# Apply movement & collision resolution
	var pre_speed: float = velocity.length()
	move_and_slide()

	# Landing impact detection & roll transition
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		if _last_air_speed > 18.0:
			animator.trigger_action("roll", 0.36)
			AudioManager.play_sfx("land", 0.08, -2.0)
		elif _last_air_speed > 7.5:
			animator.trigger_action("land", 0.22)
			AudioManager.play_sfx("land", 0.1, -6.0)
		if swing_physics.is_attached:
			_release_web(false)
	if not on_floor_now:
		_last_air_speed = maxf(absf(velocity.y), pre_speed * 0.85)
	else:
		_last_air_speed = 0.0
	_was_on_floor = on_floor_now

	# Safety floor rescue if player ever somehow falls below subterranean floor
	if global_position.y < -32.0:
		respawn_at_checkpoint()

	# Character orientation (align smoothly to wall normal when wall crawling/running)
	_update_character_orientation(delta, cam_fwd)

	# Update animations, web visuals, debug vectors, audio, and telemetry
	if animator != null and model != null:
		animator.update_pose(delta, model, movement_state, velocity.length(), velocity.y, _overdrive_timer > 0.0)

	if web_renderer != null:
		var hand_pos: Vector3 = model.get_web_hand_position() if model != null else (global_position + Vector3.UP * 1.4)
		var sag: float = 0.0
		if swing_physics.is_attached:
			var dist: float = global_position.distance_to(swing_physics.anchor_point)
			sag = clampf((swing_physics.rope_length - dist) * 0.15, 0.0, 1.4)
		web_renderer.update_web(delta, swing_physics.is_attached, hand_pos, swing_physics.anchor_point, sag)

	if web_debug != null:
		web_debug.draw_vectors(
			global_position,
			velocity,
			swing_physics.is_attached,
			swing_physics.anchor_point,
			swing_physics.last_tension_force,
			wall_movement.on_wall_surface,
			wall_movement.surface_normal
		)

	AudioManager.update_wind_intensity(velocity.length())
	GameState.player_world_position = global_position
	state_label_changed.emit(movement_state)

func _update_ground_movement(
	delta: float,
	move_input: Vector2,
	cam_fwd: Vector3,
	cam_right: Vector3,
	sprint_held: bool,
	overdrive_mult: float
) -> void:
	var fwd_flat: Vector3 = Vector3(cam_fwd.x, 0.0, cam_fwd.z)
	fwd_flat = fwd_flat.normalized() if fwd_flat.length_squared() > 0.001 else Vector3.FORWARD
	var right_flat: Vector3 = Vector3(cam_right.x, 0.0, cam_right.z)
	right_flat = right_flat.normalized() if right_flat.length_squared() > 0.001 else Vector3.RIGHT

	var speed_mult: float = GameState.get_upgrade_multiplier("ground_speed_mult", 1.0) * overdrive_mult
	var input_mag: float = clampf(move_input.length(), 0.0, 1.0)
	var wish_dir: Vector3 = (fwd_flat * -move_input.y + right_flat * move_input.x)
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()

	var target_speed: float = 0.0
	if input_mag > 0.08:
		if sprint_held or input_mag > 0.92:
			target_speed = (sprint_speed if sprint_held else run_speed) * speed_mult * input_mag
		else:
			target_speed = walk_speed * speed_mult * input_mag

	var cur_horiz: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var rate: float = ground_accel if target_speed > cur_horiz.length() else ground_decel
	var next_horiz: Vector3 = cur_horiz.move_toward(wish_dir * target_speed, rate * delta)
	velocity.x = next_horiz.x
	velocity.z = next_horiz.z
	velocity.y = maxf(velocity.y - 26.5 * delta, -4.0)

	var hspd: float = next_horiz.length()
	if hspd < 0.45:
		movement_state = "idle"
	elif hspd < 8.5:
		movement_state = "walk"
	elif hspd < 14.0:
		movement_state = "run"
	else:
		movement_state = "sprint"

	if hspd > 2.2:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = clampf(0.46 - hspd * 0.015, 0.21, 0.45)
			AudioManager.play_sfx("footstep", 0.14, -12.0)

func _update_character_orientation(delta: float, cam_fwd: Vector3) -> void:
	if model == null:
		return

	var up_dir: Vector3 = Vector3.UP
	var fwd_dir: Vector3 = -model.global_transform.basis.z

	if wall_movement.on_wall_surface:
		up_dir = wall_movement.surface_normal
		var proj_vel: Vector3 = velocity - up_dir * velocity.dot(up_dir)
		if proj_vel.length_squared() > 0.4:
			fwd_dir = proj_vel.normalized()
		else:
			fwd_dir = (Vector3.UP - up_dir * Vector3.UP.dot(up_dir))
			if fwd_dir.length_squared() < 0.01:
				fwd_dir = cam_fwd - up_dir * cam_fwd.dot(up_dir)
			fwd_dir = fwd_dir.normalized()
	else:
		var flat_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
		if flat_vel.length() > 1.2:
			fwd_dir = flat_vel.normalized()
		elif cam_fwd.length_squared() > 0.001:
			fwd_dir = Vector3(cam_fwd.x, 0.0, cam_fwd.z).normalized()

	var right_dir: Vector3 = fwd_dir.cross(up_dir)
	if right_dir.length_squared() < 0.001:
		return
	right_dir = right_dir.normalized()
	var ortho_fwd: Vector3 = up_dir.cross(right_dir).normalized()
	var target_basis: Basis = Basis(right_dir, up_dir, -ortho_fwd).orthonormalized()
	model.global_transform.basis = model.global_transform.basis.orthonormalized().slerp(target_basis, clampf(delta * 11.0, 0.0, 1.0))

func _try_attach_web(space_state: PhysicsDirectSpaceState3D, cam_fwd: Vector3) -> bool:
	var anchor: Dictionary = web_attachment.find_swing_anchor(space_state, global_position, cam_fwd, velocity, _exclude_rids)
	if not bool(anchor.get("valid", false)):
		GameState.notification_requested.emit("Move closer to buildings to attach web!", 1.3)
		return false
	# Smooth lift-off hop if starting a swing from the ground or rooftop
	if is_on_floor():
		var horiz_fwd: Vector3 = Vector3(cam_fwd.x, 0.0, cam_fwd.z)
		if horiz_fwd.length_squared() > 0.001:
			horiz_fwd = horiz_fwd.normalized()
		velocity = velocity + Vector3.UP * 11.5 + horiz_fwd * 9.0
	swing_physics.attach(
		anchor["position"] as Vector3,
		anchor["normal"] as Vector3,
		global_position,
		velocity
	)
	AudioManager.play_sfx("web_shoot", 0.08, -2.0)
	AudioManager.play_sfx("swing_whoosh", 0.12, -8.0)
	return true

func _release_web(with_jump_boost: bool) -> void:
	if not swing_physics.is_attached:
		return
	velocity = swing_physics.detach(velocity, with_jump_boost)
	AudioManager.play_sfx("web_release", 0.1, -6.0)
	if with_jump_boost:
		animator.trigger_action("jump", 0.25)

func request_jump() -> void:
	if swing_physics.is_attached:
		_release_web(true)
		return
	if wall_movement.on_wall_surface:
		var cam_fwd: Vector3 = camera_rig.get_forward_dir() if camera_rig != null else -global_transform.basis.z
		velocity = wall_movement.compute_wall_jump_velocity(_get_combined_move_input(), cam_fwd)
		AudioManager.play_sfx("jump", 0.08, -4.0)
		animator.trigger_action("jump", 0.28)
		return
	if is_on_floor():
		var jump_mult: float = GameState.get_upgrade_multiplier("jump_mult", 1.0)
		velocity.y = jump_velocity * jump_mult
		AudioManager.play_sfx("jump", 0.08, -4.0)
		animator.trigger_action("jump", 0.28)

func request_web_zip() -> void:
	if not GameState.web_unlocked or _zip_cd_timer > 0.0:
		return
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var cam_fwd: Vector3 = camera_rig.get_forward_dir() if camera_rig != null else -global_transform.basis.z
	var target: Dictionary = web_attachment.find_zip_anchor(space_state, global_position, cam_fwd, _exclude_rids)
	if swing_physics.is_attached:
		_release_web(false)

	var zip_speed: float = web_zip_speed * GameState.get_upgrade_multiplier("web_zip_speed_mult", 1.0)
	var hand_pos: Vector3 = model.get_web_hand_position() if model != null else global_position + Vector3.UP * 1.4
	if bool(target.get("valid", false)):
		var dest: Vector3 = target["position"] as Vector3
		var dir: Vector3 = (dest - global_position).normalized()
		velocity = dir * zip_speed + Vector3.UP * 4.5
		if web_renderer != null:
			web_renderer.trigger_zip_line(hand_pos, dest, 0.24)
	else:
		# Forward kinetic surge if aiming into open sky
		var sky_dir: Vector3 = (cam_fwd + Vector3.UP * 0.26).normalized()
		velocity = sky_dir * (zip_speed * 0.82)
		if web_renderer != null:
			web_renderer.trigger_zip_line(hand_pos, hand_pos + sky_dir * 24.0, 0.18)

	_zip_burst_timer = 0.24
	_zip_cd_timer = web_zip_cooldown * GameState.get_upgrade_multiplier("web_zip_cd_mult", 1.0)
	animator.trigger_action("web_zip", 0.28)
	AudioManager.play_sfx("web_zip", 0.08, -2.0)

func request_attack() -> void:
	if combat != null:
		combat.trigger_attack()

func request_dodge() -> void:
	if combat != null:
		var move_in: Vector2 = _get_combined_move_input()
		var cam_fwd: Vector3 = camera_rig.get_forward_dir() if camera_rig != null else -global_transform.basis.z
		var cam_right: Vector3 = camera_rig.get_right_dir() if camera_rig != null else global_transform.basis.x
		var dir: Vector3 = (cam_fwd * -move_in.y + cam_right * move_in.x)
		if dir.length_squared() < 0.04:
			dir = -cam_fwd
		dir.y = 0.0
		combat.trigger_dodge(dir.normalized())

func request_special() -> void:
	if combat != null:
		combat.trigger_special()

func grant_invulnerability(duration: float) -> void:
	_invuln_timer = maxf(_invuln_timer, duration)

func activate_overdrive(duration: float) -> void:
	_overdrive_timer = maxf(_overdrive_timer, duration)
	if duration > 0.0:
		GameState.notification_requested.emit("DESTINY OVERDRIVE ACTIVE!", 2.2)

func add_focus(amount: float) -> void:
	var mult: float = GameState.get_upgrade_multiplier("focus_gain_mult", 1.0)
	GameState.player_focus = clampf(GameState.player_focus + amount * mult, 0.0, GameState.player_max_focus)
	GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, GameState.current_combo)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if _invuln_timer > 0.0 or GameState.is_in_cutscene:
		return
	_out_of_combat_timer = 0.0
	GameState.player_hp = maxf(0.0, GameState.player_hp - amount)
	GameState.current_combo = 0
	if knockback.length_squared() > 0.1:
		velocity += knockback
	if camera_rig != null:
		camera_rig.add_shake(0.35)
	AudioManager.play_sfx("hit_heavy", 0.1, -3.0)
	GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, GameState.current_combo)
	if GameState.player_hp <= 0.0:
		if swing_physics.is_attached:
			_release_web(false)
		GameState.player_died.emit()

func heal(amount: float) -> void:
	GameState.player_hp = clampf(GameState.player_hp + amount, 0.0, GameState.player_max_hp)
	GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, GameState.current_combo)

func respawn_at_checkpoint() -> void:
	if swing_physics.is_attached:
		_release_web(false)
	velocity = Vector3.ZERO
	global_position = GameState.mission_checkpoint_pos + Vector3.UP * 1.2
	GameState.player_hp = GameState.player_max_hp
	_invuln_timer = 1.5
	GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, 0)

func _get_combined_move_input() -> Vector2:
	var kb: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var combined: Vector2 = kb + external_move_input
	if combined.length() > 1.0:
		combined = combined.normalized()
	return combined
