class_name WebAttachment
extends Node

## Spatial web attachment detector.
## Scores elevated building/ceiling surfaces around and ahead of the player so the tether
## always anchors cleanly onto valid exterior geometry — never inside buildings or underground.

@export var base_max_range: float = 92.0
@export var min_range: float = 5.0
@export var min_height_above_player: float = 1.5

var last_candidates_checked: int = 0
var last_anchor_valid: bool = false
var last_anchor_point: Vector3 = Vector3.ZERO
var last_anchor_normal: Vector3 = Vector3.UP

func get_effective_max_range() -> float:
	return base_max_range + GameState.get_upgrade_bonus("web_range_bonus", 0.0)

## Finds the best elevated exterior anchor point for pendulum swinging.
func find_swing_anchor(
	space_state: PhysicsDirectSpaceState3D,
	origin: Vector3,
	forward_dir: Vector3,
	velocity: Vector3,
	exclude_rids: Array[RID]
) -> Dictionary:
	last_candidates_checked = 0
	last_anchor_valid = false

	var flat_fwd: Vector3 = Vector3(forward_dir.x, 0.0, forward_dir.z)
	if flat_fwd.length_squared() < 0.001:
		flat_fwd = Vector3.FORWARD
	else:
		flat_fwd = flat_fwd.normalized()

	var vel_flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var move_bias: Vector3 = flat_fwd
	if vel_flat.length() > 4.0:
		move_bias = (flat_fwd * 0.65 + vel_flat.normalized() * 0.35).normalized()

	var right_dir: Vector3 = move_bias.cross(Vector3.UP).normalized()
	var max_range: float = get_effective_max_range()

	# Fan of upward-forward rays on both sides plus center-high anchors
	var dirs: Array[Vector3] = []
	var yaw_angles: Array[float] = [-1.05, -0.7, -0.4, -0.18, 0.18, 0.4, 0.7, 1.05]
	var pitch_elevs: Array[float] = [0.38, 0.62, 0.88]

	for yaw: float in yaw_angles:
		var hdir: Vector3 = (move_bias * cos(yaw) + right_dir * sin(yaw)).normalized()
		for elev: float in pitch_elevs:
			dirs.append((hdir + Vector3.UP * elev).normalized())

	# Straight-ahead elevated fallback rays for wide avenues
	dirs.append((move_bias * 0.7 + Vector3.UP * 0.95).normalized())
	dirs.append((move_bias * 0.45 + Vector3.UP * 1.15).normalized())

	var best_score: float = -1e9
	var best_hit: Dictionary = {}

	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	query.collision_mask = GameState.WEB_ATTACH_MASK
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = exclude_rids

	for dir: Vector3 in dirs:
		last_candidates_checked += 1
		query.from = origin + Vector3.UP * 0.8
		query.to = query.from + dir * max_range
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			continue

		var hit_pos: Vector3 = hit["position"] as Vector3
		var hit_normal: Vector3 = (hit["normal"] as Vector3).normalized()
		var dist: float = origin.distance_to(hit_pos)
		if dist < min_range or dist > max_range:
			continue

		var height_gain: float = hit_pos.y - origin.y
		if height_gain < min_height_above_player:
			continue

		# Verify line of sight offset is not buried inside geometry
		var safe_pos: Vector3 = hit_pos + hit_normal * 0.18
		var to_anchor: Vector3 = (safe_pos - origin).normalized()
		var forward_align: float = to_anchor.dot(move_bias)
		if forward_align < -0.15:
			continue

		# Sweet spot distance ~ 22m - 48m, strong forward bias, good elevation
		var dist_score: float = 1.0 - absf(dist - 30.0) / max_range
		var height_score: float = clampf(height_gain / 28.0, 0.0, 1.25)
		var align_score: float = clampf(forward_align, 0.0, 1.0) * 1.4
		var side_penalty: float = absf(to_anchor.dot(right_dir)) * 0.25
		var total_score: float = dist_score * 1.2 + height_score * 1.15 + align_score - side_penalty

		# Slightly prefer anchors pointing out toward the player (exterior wall)
		if hit_normal.dot(-to_anchor) > 0.1:
			total_score += 0.35

		if total_score > best_score:
			best_score = total_score
			best_hit = {
				"valid": true,
				"position": safe_pos,
				"raw_position": hit_pos,
				"normal": hit_normal,
				"distance": dist,
				"score": total_score,
				"is_ceiling": hit_normal.y < -0.6,
			}

	if not best_hit.is_empty():
		last_anchor_valid = true
		last_anchor_point = best_hit["position"] as Vector3
		last_anchor_normal = best_hit["normal"] as Vector3
		return best_hit

	# 360-degree nearby building fallback so swinging works cleanly even looking slightly away
	var ring_angles: Array[float] = [0.0, 0.785, 1.57, 2.356, 3.14, -2.356, -1.57, -0.785]
	for ang: float in ring_angles:
		var rdir: Vector3 = Vector3(cos(ang), 0.72, sin(ang)).normalized()
		query.from = origin + Vector3.UP * 1.0
		query.to = query.from + rdir * max_range
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var hp: Vector3 = hit["position"] as Vector3
		var hn: Vector3 = (hit["normal"] as Vector3).normalized()
		if hp.y - origin.y >= min_height_above_player and origin.distance_to(hp) >= min_range:
			last_anchor_valid = true
			last_anchor_point = hp + hn * 0.18
			last_anchor_normal = hn
			return {
				"valid": true,
				"position": last_anchor_point,
				"raw_position": hp,
				"normal": hn,
				"distance": origin.distance_to(hp),
				"score": 0.1,
				"is_ceiling": hn.y < -0.6,
			}

	return {"valid": false}

## Finds a forward target for Web Zip (rooftops, ledges, walls, elevated points).
func find_zip_anchor(
	space_state: PhysicsDirectSpaceState3D,
	origin: Vector3,
	look_dir: Vector3,
	exclude_rids: Array[RID]
) -> Dictionary:
	var max_zip_range: float = get_effective_max_range() * 0.92
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	query.collision_mask = GameState.WEB_ATTACH_MASK | GameState.PHYSICS_LAYER_GROUND
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = exclude_rids

	var aim: Vector3 = look_dir.normalized()
	var test_offsets: Array[Vector3] = [
		aim,
		(aim + Vector3.UP * 0.18).normalized(),
		(aim + Vector3.UP * 0.35).normalized(),
		(aim - Vector3.UP * 0.12).normalized(),
	]

	var best: Dictionary = {"valid": false}
	var best_score: float = -1e9

	for dir: Vector3 in test_offsets:
		query.from = origin + Vector3.UP * 1.1
		query.to = query.from + dir * max_zip_range
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var pos: Vector3 = hit["position"] as Vector3
		var normal: Vector3 = (hit["normal"] as Vector3).normalized()
		var dist: float = origin.distance_to(pos)
		if dist < 5.0:
			continue
		var align: float = dir.dot(aim)
		var score: float = align * 2.0 - (dist / max_zip_range) * 0.4
		if score > best_score:
			best_score = score
			best = {
				"valid": true,
				"position": pos + normal * 0.2,
				"normal": normal,
				"distance": dist,
			}
	return best
