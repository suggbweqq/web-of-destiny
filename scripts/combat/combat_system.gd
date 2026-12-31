class_name CombatSystem
extends Node

## Non-graphic superhero combat system:
## 3-hit punch/kick combo, aerial kick, dodge with perfect counter window,
## web-based enemy restraint & radial kinetic shockwave special ability.

var _player: PlayerController
var _combo_step: int = 0
var _combo_timer: float = 0.0
var _attack_cd: float = 0.0
var _dodge_cd: float = 0.0
var _counter_window: float = 0.0
var _vfx: CombatVFX

func setup(player: PlayerController) -> void:
	_player = player
	_vfx = CombatVFX.new()
	player.add_child(_vfx)

func tick(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_counter_window = maxf(0.0, _counter_window - delta)
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_step = 0
			GameState.current_combo = 0
			GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, 0)

func trigger_attack() -> void:
	if _player == null or _attack_cd > 0.0:
		return

	var dmg_mult: float = GameState.get_upgrade_multiplier("damage_mult", 1.0)
	var is_air: bool = not _player.is_on_floor() and not _player.wall_movement.on_wall_surface
	var base_damage: float = 18.0
	var anim_name: String = "attack_1"
	var reach: float = 3.8

	if is_air:
		anim_name = "aerial_attack"
		base_damage = 28.0
		reach = 4.4
		_attack_cd = 0.36
	else:
		_combo_step = (_combo_step % 3) + 1
		if _combo_step == 1:
			anim_name = "attack_1"
			base_damage = 16.0
			_attack_cd = 0.24
		elif _combo_step == 2:
			anim_name = "attack_2"
			base_damage = 21.0
			_attack_cd = 0.26
		else:
			anim_name = "attack_3"
			base_damage = 30.0
			reach = 4.3
			_attack_cd = 0.38

	var is_counter: bool = _counter_window > 0.0
	if is_counter:
		base_damage *= 1.45 * GameState.get_upgrade_multiplier("counter_mult", 1.0)
		_counter_window = 0.0

	var total_dmg: float = base_damage * dmg_mult
	_player.animator.trigger_action(anim_name, 0.3)

	# Forward strike lunge toward nearest enemy in front
	var strike_dir: Vector3 = _get_facing_dir()
	var target: Node3D = _find_best_target(reach + 2.5)
	if target != null:
		var to_t: Vector3 = target.global_position - _player.global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.05:
			strike_dir = to_t.normalized()
			if not is_air:
				_player.velocity = strike_dir * 11.5 + Vector3(0.0, _player.velocity.y, 0.0)

	var hits: int = _apply_strike(strike_dir, reach, total_dmg, _combo_step == 3 or is_air or is_counter)
	if hits > 0:
		AudioManager.play_sfx("hit_heavy" if (_combo_step == 3 or is_counter) else "hit_light", 0.1, -2.0)
		if _player.camera_rig != null:
			_player.camera_rig.add_shake(0.24 if _combo_step == 3 else 0.11)
		_player.add_focus(8.5 * float(hits))
		GameState.current_combo += hits
		var win_mult: float = GameState.get_upgrade_multiplier("combo_window_mult", 1.0)
		_combo_timer = 3.2 * win_mult
		GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, GameState.current_combo)
		if _vfx != null:
			var col: Color = Color(1.0, 0.85, 0.25) if is_counter else Color(0.25, 0.92, 1.0)
			_vfx.spawn_ring(_player.global_position + Vector3.UP * 1.15 + strike_dir * 1.6, 1.8 if _combo_step == 3 else 1.1, col)
	else:
		AudioManager.play_sfx("dodge", 0.12, -10.0)

func trigger_dodge(dir: Vector3) -> void:
	if _player == null or _dodge_cd > 0.0:
		return
	var dodge_mult: float = GameState.get_upgrade_multiplier("dodge_window_mult", 1.0)
	_player.velocity = dir * 20.5 + Vector3(0.0, maxf(_player.velocity.y, 1.8), 0.0)
	_player.grant_invulnerability(0.45 * dodge_mult)
	_counter_window = 0.95 * dodge_mult
	_dodge_cd = 0.55
	_player.animator.trigger_action("dodge", 0.28)
	_player.add_focus(5.0)
	AudioManager.play_sfx("dodge", 0.08, -4.0)

func trigger_special() -> void:
	if _player == null:
		return
	if GameState.player_focus < 35.0:
		GameState.notification_requested.emit("Need 35% Focus for Web Pulse!", 1.8)
		return

	GameState.player_focus = maxf(0.0, GameState.player_focus - 35.0)
	_player.animator.trigger_action("special", 0.42)
	AudioManager.play_sfx("special", 0.05, 0.0)
	if _player.camera_rig != null:
		_player.camera_rig.add_shake(0.42)

	var radius: float = 11.5 * GameState.get_upgrade_multiplier("special_radius_mult", 1.0)
	var snare_dur: float = 3.8 * GameState.get_upgrade_multiplier("snare_duration_mult", 1.0)
	var spec_dmg: float = 32.0 + GameState.get_upgrade_bonus("special_damage_bonus", 0.0)

	var heal_bonus: float = GameState.get_upgrade_bonus("special_heal_bonus", 0.0)
	if heal_bonus > 0.0:
		_player.heal(heal_bonus)

	var overdrive_dur: float = GameState.get_upgrade_bonus("overdrive_duration", 0.0)
	if overdrive_dur > 0.0:
		_player.activate_overdrive(overdrive_dur)

	if _vfx != null:
		_vfx.spawn_ring(_player.global_position + Vector3.UP * 0.8, radius * 0.85, Color(0.28, 0.96, 1.0))

	var tree: SceneTree = get_tree()
	if tree != null:
		for node: Node in tree.get_nodes_in_group("enemies"):
			if not (node is Node3D):
				continue
			var enemy: Node3D = node as Node3D
			var d: float = _player.global_position.distance_to(enemy.global_position)
			if d <= radius:
				var push: Vector3 = (enemy.global_position - _player.global_position).normalized() * 14.0
				push.y = 4.0
				if enemy.has_method("apply_web_snare"):
					enemy.call("apply_web_snare", snare_dur)
				if enemy.has_method("take_damage"):
					enemy.call("take_damage", spec_dmg, push)

	GameState.player_stats_changed.emit(GameState.player_hp, GameState.player_max_hp, GameState.player_focus, GameState.player_max_focus, GameState.current_combo)

func _apply_strike(strike_dir: Vector3, reach: float, damage: float, heavy_knockback: bool) -> int:
	var hit_count: int = 0
	var tree: SceneTree = get_tree()
	if tree == null:
		return 0
	for node: Node in tree.get_nodes_in_group("enemies"):
		if not (node is Node3D):
			continue
		var enemy: Node3D = node as Node3D
		var to_e: Vector3 = enemy.global_position - _player.global_position
		var dist: float = to_e.length()
		if dist > reach:
			continue
		var flat_dir: Vector3 = Vector3(to_e.x, 0.0, to_e.z).normalized()
		if flat_dir.length_squared() > 0.01 and flat_dir.dot(strike_dir) < -0.2:
			continue
		var kb: Vector3 = strike_dir * (12.5 if heavy_knockback else 4.5) + Vector3.UP * (5.5 if heavy_knockback else 1.5)
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", damage, kb)
			hit_count += 1
	return hit_count

func _find_best_target(max_dist: float) -> Node3D:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var best: Node3D = null
	var best_d: float = max_dist
	for node: Node in tree.get_nodes_in_group("enemies"):
		if not (node is Node3D):
			continue
		var e: Node3D = node as Node3D
		var d: float = _player.global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best

func _get_facing_dir() -> Vector3:
	if _player.model != null:
		var f: Vector3 = -_player.model.global_transform.basis.z
		f.y = 0.0
		if f.length_squared() > 0.001:
			return f.normalized()
	return Vector3.FORWARD
