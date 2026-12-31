class_name WallMovement
extends Node

## Surface-aware wall crawling (horizontal/vertical/ceiling) and wall running.
## Detects valid building/underground surfaces and smoothly aligns player orientation.

@export var probe_distance: float = 1.45
@export var wall_crawl_speed: float = 8.2
@export var wall_run_speed: float = 18.5
@export var wall_stick_force: float = 9.0
@export var wall_jump_up: float = 14.5
@export var wall_jump_out: float = 13.0

var on_wall_surface: bool = false
var is_wall_running: bool = false
var surface_normal: Vector3 = Vector3.UP
var surface_point: Vector3 = Vector3.ZERO
var _detach_cooldown: float = 0.0

func tick_cooldown(delta: float) -> void:
	_detach_cooldown = maxf(0.0, _detach_cooldown - delta)

func can_attach() -> bool:
	return _detach_cooldown <= 0.0

func force_detach(cooldown: float = 0.28) -> void:
	on_wall_surface = false
	is_wall_running = false
	surface_normal = Vector3.UP
	_detach_cooldown = cooldown

## Probes around player (forward, sides, slightly up for ceilings) to detect crawlable geometry.
func detect_surface(
	space_state: PhysicsDirectSpaceState3D,
	origin: Vector3,
	facing_dir: Vector3,
	exclude_rids: Array[RID]
) -> Dictionary:
	if _detach_cooldown > 0.0:
		return {"valid": false}

	var fwd: Vector3 = facing_dir.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()

	var probe_dirs: Array[Vector3] = [
		fwd,
		(fwd * 0.7 + right * 0.7).normalized(),
		(fwd * 0.7 - right * 0.7).normalized(),
		right,
		-right,
		-surface_normal if on_wall_surface else Vector3.UP,
		Vector3.UP,
	]

	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	query.collision_mask = GameState.WALL_SURFACE_MASK
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = exclude_rids

	var chest: Vector3 = origin + Vector3.UP * 1.0
	var closest_dist: float = 1e9
	var best: Dictionary = {"valid": false}

	for d: Vector3 in probe_dirs:
		if d.length_squared() < 0.01:
			continue
		query.from = chest
		query.to = chest + d.normalized() * probe_distance
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var n: Vector3 = (hit["normal"] as Vector3).normalized()
		# Ignore flat floors (handled by normal ground movement)
		if n.y > 0.72:
			continue
		var dist: float = chest.distance_to(hit["position"] as Vector3)
		if dist < closest_dist:
			closest_dist = dist
			best = {
				"valid": true,
				"normal": n,
				"position": hit["position"] as Vector3,
				"distance": dist,
				"is_ceiling": n.y < -0.55,
			}

	return best

func update_wall_velocity(
	hit_info: Dictionary,
	move_input: Vector2,
	cam_forward: Vector3,
	cam_right: Vector3,
	sprint_held: bool,
	current_speed: float
) -> Vector3:
	if not bool(hit_info.get("valid", false)):
		on_wall_surface = false
		is_wall_running = false
		return Vector3.ZERO

	on_wall_surface = true
	surface_normal = (hit_info["normal"] as Vector3).normalized()
	surface_point = hit_info["position"] as Vector3
	var is_ceiling: bool = bool(hit_info.get("is_ceiling", false))

	var speed_mult: float = GameState.get_upgrade_multiplier("ground_speed_mult", 1.0)
	is_wall_running = (not is_ceiling) and (sprint_held or current_speed > 13.0) and move_input.length() > 0.15
	var target_speed: float = (wall_run_speed if is_wall_running else wall_crawl_speed) * speed_mult

	var move_dir: Vector3 = Vector3.ZERO
	if move_input.length() > 0.08:
		if is_ceiling:
			var f_proj: Vector3 = cam_forward - surface_normal * cam_forward.dot(surface_normal)
			var r_proj: Vector3 = cam_right - surface_normal * cam_right.dot(surface_normal)
			if f_proj.length_squared() > 0.001:
				f_proj = f_proj.normalized()
			if r_proj.length_squared() > 0.001:
				r_proj = r_proj.normalized()
			move_dir = (f_proj * -move_input.y + r_proj * move_input.x).normalized()
		else:
			# On vertical walls: forward pushes up (or along wall while running), left/right strafes horizontally
			var wall_up: Vector3 = (Vector3.UP - surface_normal * Vector3.UP.dot(surface_normal)).normalized()
			var wall_right: Vector3 = wall_up.cross(surface_normal).normalized()
			move_dir = (wall_up * -move_input.y + wall_right * move_input.x).normalized()

	var vel: Vector3 = move_dir * target_speed - surface_normal * wall_stick_force
	return vel

func compute_wall_jump_velocity(move_input: Vector2, cam_forward: Vector3) -> Vector3:
	var n: Vector3 = surface_normal
	var jump_mult: float = GameState.get_upgrade_multiplier("jump_mult", 1.0)
	var flat_cam: Vector3 = Vector3(cam_forward.x, 0.0, cam_forward.z).normalized()
	var launch: Vector3 = n * wall_jump_out + Vector3.UP * wall_jump_up * jump_mult
	if move_input.y < -0.2:
		launch += flat_cam * 6.5
	force_detach(0.28)
	return launch
