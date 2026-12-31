class_name ThirdPersonCamera
extends Node3D

## Polished third-person spring-arm camera with smooth follow, building collision prevention,
## dynamic swing/aerial FOV & distance, combat framing, screen shake, and cinematic focus mode.

@export var base_distance: float = 6.8
@export var swing_distance: float = 9.2
@export var combat_distance: float = 6.2
@export var base_height: float = 2.55
@export var follow_smoothing: float = 11.5
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 62.0

var target: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D

var _yaw: float = 0.0
var _pitch: float = -0.18
var _shake_amount: float = 0.0
var _cinematic_active: bool = false
var _cinematic_pos: Vector3 = Vector3.ZERO
var _cinematic_look: Vector3 = Vector3.ZERO

func _ready() -> void:
	top_level = true
	rotation_order = EULER_ORDER_YXZ
	spring_arm = SpringArm3D.new()
	spring_arm.collision_mask = GameState.WORLD_SOLID_MASK
	spring_arm.spring_length = base_distance
	spring_arm.margin = 0.35
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.current = true
	camera.fov = 68.0
	camera.near = 0.2
	camera.far = 380.0
	camera.add_to_group("scalable_camera")
	spring_arm.add_child(camera)

func setup(player_node: Node3D) -> void:
	target = player_node
	if target != null:
		global_position = target.global_position + Vector3.UP * base_height
		if target is CollisionObject3D:
			spring_arm.add_excluded_object((target as CollisionObject3D).get_rid())

func rotate_by_delta(delta_xy: Vector2) -> void:
	var sens: float = float(GameState.settings.get("camera_sensitivity", 1.0)) * 0.0045
	var invert_y: float = -1.0 if bool(GameState.settings.get("invert_y", false)) else 1.0
	_yaw -= delta_xy.x * sens
	_pitch = clampf(_pitch - delta_xy.y * sens * invert_y, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))

func get_forward_dir() -> Vector3:
	if camera != null:
		return -camera.global_transform.basis.z
	return Vector3(sin(_yaw), 0.0, -cos(_yaw)).normalized()

func get_right_dir() -> Vector3:
	if camera != null:
		return camera.global_transform.basis.x
	return Vector3(cos(_yaw), 0.0, sin(_yaw)).normalized()

func add_shake(amount: float) -> void:
	_shake_amount = clampf(_shake_amount + amount, 0.0, 0.9)

func start_cinematic(cam_pos: Vector3, look_target: Vector3) -> void:
	_cinematic_active = true
	_cinematic_pos = cam_pos
	_cinematic_look = look_target

func stop_cinematic() -> void:
	_cinematic_active = false

func _physics_process(delta: float) -> void:
	if target == null:
		return

	_shake_amount = maxf(0.0, _shake_amount - delta * 2.8)

	if _cinematic_active:
		global_position = global_position.lerp(_cinematic_pos, clampf(delta * 4.5, 0.0, 1.0))
		spring_arm.spring_length = lerpf(spring_arm.spring_length, 0.5, clampf(delta * 5.0, 0.0, 1.0))
		camera.look_at(_cinematic_look, Vector3.UP)
		camera.fov = lerpf(camera.fov, 54.0, clampf(delta * 4.0, 0.0, 1.0))
		return

	var target_state: String = "idle"
	var speed: float = 0.0
	if target is PlayerController:
		var pc: PlayerController = target as PlayerController
		target_state = pc.movement_state
		speed = pc.velocity.length()

	var desired_focus: Vector3 = target.global_position + Vector3.UP * base_height
	global_position = global_position.lerp(desired_focus, clampf(delta * follow_smoothing, 0.0, 1.0))
	rotation = Vector3(_pitch, _yaw, 0.0)

	var desired_len: float = base_distance
	var desired_fov: float = 68.0
	if target_state == "web_swing" or target_state == "web_zip" or target_state == "dive":
		desired_len = swing_distance + clampf((speed - 14.0) * 0.08, 0.0, 3.0)
		desired_fov = lerpf(72.0, 88.0, clampf((speed - 12.0) / 36.0, 0.0, 1.0))
	elif target_state.begins_with("attack") or target_state == "special":
		desired_len = combat_distance
		desired_fov = 65.0
	elif speed > 10.0:
		desired_fov = lerpf(68.0, 76.0, clampf((speed - 10.0) / 14.0, 0.0, 1.0))

	spring_arm.spring_length = lerpf(spring_arm.spring_length, desired_len, clampf(delta * 5.0, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, desired_fov, clampf(delta * 6.0, 0.0, 1.0))

	if _shake_amount > 0.005:
		camera.h_offset = randf_range(-_shake_amount, _shake_amount) * 0.25
		camera.v_offset = randf_range(-_shake_amount, _shake_amount) * 0.25
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
