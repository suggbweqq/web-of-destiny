class_name BossController
extends CharacterBody3D

## Multi-phase original boss encounter system:
## - Strider-09 (Ch.2): high-speed dash & shock combos
## - Bastion (Ch.3): armored shield slam & kinetic ring
## - Vexra (Ch.4): sonic pulse wave & rapid repositioning
## - Monarch Prime (Ch.5): 3-phase gravity-harnessed final boss

signal boss_defeated(boss_id: String)

var boss_id: String = "strider_09"
var display_name: String = "Strider-09"
var max_hp: float = 280.0
var hp: float = 280.0
var phase: int = 1
var max_phases: int = 2

var _target: Node3D
var _body_mat: StandardMaterial3D
var _accent_mat: StandardMaterial3D
var _attack_timer: float = 2.0
var _snare_timer: float = 0.0
var _flash_timer: float = 0.0
var _alive: bool = true
var _vfx: CombatVFX
var _base_color: Color = Color(0.95, 0.35, 0.14)

func _ready() -> void:
	collision_layer = GameState.PHYSICS_LAYER_ENEMIES
	collision_mask = GameState.WORLD_SOLID_MASK | GameState.PHYSICS_LAYER_PLAYER
	add_to_group("enemies")
	add_to_group("bosses")
	_configure_boss()
	_build_visuals()
	_vfx = CombatVFX.new()
	add_child(_vfx)
	GameState.boss_hud_updated.emit(true, display_name, 1.0, phase)

func setup(id: String, target_node: Node3D) -> void:
	boss_id = id
	_target = target_node
	if is_inside_tree():
		_configure_boss()

func _configure_boss() -> void:
	match boss_id:
		"bastion":
			display_name = "Bastion"
			max_hp = 380.0
			max_phases = 2
			_base_color = Color(0.28, 0.34, 0.44)
		"vexra":
			display_name = "Vexra"
			max_hp = 440.0
			max_phases = 2
			_base_color = Color(0.68, 0.24, 0.88)
		"monarch_prime":
			display_name = "Monarch Prime"
			max_hp = 620.0
			max_phases = 3
			_base_color = Color(0.18, 0.16, 0.32)
		_:
			display_name = "Strider-09"
			max_hp = 290.0
			max_phases = 2
			_base_color = Color(0.92, 0.34, 0.16)
	hp = max_hp

func _build_visuals() -> void:
	var scale_f: float = 1.48 if boss_id == "monarch_prime" else (1.38 if boss_id == "bastion" else 1.24)
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.62 * scale_f
	cap.height = 2.1 * scale_f
	col.shape = cap
	col.position = Vector3(0.0, 1.15 * scale_f, 0.0)
	add_child(col)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _base_color
	_body_mat.metallic = 0.62
	_body_mat.roughness = 0.28

	_accent_mat = StandardMaterial3D.new()
	var acc_col: Color = Color(1.0, 0.82, 0.22) if boss_id == "monarch_prime" else Color(1.0, 0.32, 0.56)
	_accent_mat.albedo_color = acc_col
	_accent_mat.emission_enabled = true
	_accent_mat.emission = acc_col
	_accent_mat.emission_energy_multiplier = 2.4

	var torso: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(1.15 * scale_f, 1.25 * scale_f, 0.72 * scale_f)
	torso.mesh = tm
	torso.position = Vector3(0.0, 1.35 * scale_f, 0.0)
	torso.material_override = _body_mat
	add_child(torso)

	var core: MeshInstance3D = MeshInstance3D.new()
	var cm: SphereMesh = SphereMesh.new()
	cm.radius = 0.28 * scale_f
	cm.height = 0.56 * scale_f
	core.mesh = cm
	core.position = Vector3(0.0, 1.45 * scale_f, -0.38 * scale_f)
	core.material_override = _accent_mat
	add_child(core)

	# Shoulder wings / pylons for unmistakable boss silhouette
	for sx: float in [-0.95, 0.95]:
		var wing: MeshInstance3D = MeshInstance3D.new()
		var wm: BoxMesh = BoxMesh.new()
		wm.size = Vector3(0.32 * scale_f, 1.3 * scale_f, 0.55 * scale_f)
		wing.mesh = wm
		wing.position = Vector3(sx * scale_f, 1.85 * scale_f, 0.25 * scale_f)
		wing.rotation_degrees = Vector3(0.0, 0.0, -24.0 * signf(sx))
		wing.material_override = _accent_mat
		add_child(wing)

func apply_web_snare(duration: float) -> void:
	_snare_timer = maxf(_snare_timer, duration * 0.45)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if not _alive:
		return
	var armor: float = 0.75 if (boss_id == "bastion" and _snare_timer <= 0.0) else 1.0
	hp = maxf(0.0, hp - amount * armor)
	_flash_timer = 0.14
	velocity += knockback * 0.25

	var ratio: float = hp / maxf(max_hp, 1.0)
	var new_phase: int = 1
	if max_phases == 3:
		if ratio < 0.35:
			new_phase = 3
		elif ratio < 0.68:
			new_phase = 2
	else:
		new_phase = 2 if ratio < 0.5 else 1

	if new_phase > phase:
		phase = new_phase
		GameState.notification_requested.emit("%s entered Phase %d!" % [display_name, phase], 2.5)
		if _vfx != null:
			_vfx.spawn_ring(global_position + Vector3.UP * 1.2, 12.0, Color(1.0, 0.38, 0.22), 0.5)
		AudioManager.play_sfx("special", 0.06, 0.0)

	GameState.boss_hud_updated.emit(true, display_name, ratio, phase)

	if hp <= 0.0:
		_alive = false
		GameState.boss_hud_updated.emit(false, "", 0.0, 0)
		boss_defeated.emit(boss_id)
		queue_free()

func _physics_process(delta: float) -> void:
	if GameState.is_paused or not _alive:
		return
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_snare_timer = maxf(0.0, _snare_timer - delta)
	_attack_timer -= delta

	if _body_mat != null:
		_body_mat.albedo_color = Color(1, 1, 1) if _flash_timer > 0.0 else _base_color

	velocity.y -= 24.0 * delta

	if _target != null and _snare_timer <= 0.0:
		var to_t: Vector3 = _target.global_position - global_position
		var dist: float = to_t.length()
		var flat: Vector3 = Vector3(to_t.x, 0.0, to_t.z)
		if flat.length_squared() > 0.05:
			var dir: Vector3 = flat.normalized()
			rotation.y = atan2(-dir.x, -dir.z)
			var spd: float = (6.0 + float(phase) * 2.2) if boss_id != "bastion" else (4.2 + float(phase) * 1.4)
			if dist > 4.2:
				velocity.x = lerpf(velocity.x, dir.x * spd, clampf(delta * 5.0, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, dir.z * spd, clampf(delta * 5.0, 0.0, 1.0))
			else:
				velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))

			if _attack_timer <= 0.0:
				_execute_phase_attack(dir, dist)
				_attack_timer = maxf(1.2, 2.7 - float(phase) * 0.45)

	move_and_slide()

func _execute_phase_attack(dir: Vector3, dist: float) -> void:
	if _target == null:
		return
	var dmg: float = 14.0 + float(phase) * 4.5
	if boss_id == "strider_09" or (boss_id == "monarch_prime" and phase >= 2):
		# High-speed dash burst
		velocity = dir * 24.0 + Vector3.UP * 2.5
		if _vfx != null:
			_vfx.spawn_ring(global_position + Vector3.UP * 1.0, 4.5, Color(1.0, 0.45, 0.16), 0.32)
		if dist < 5.5 and _target.has_method("take_damage"):
			_target.call("take_damage", dmg, dir * 10.0 + Vector3.UP * 3.0)
	else:
		# Shockwave slam / sonic ring
		var radius: float = 9.5 + float(phase) * 2.0
		if _vfx != null:
			_vfx.spawn_ring(global_position + Vector3.UP * 0.7, radius, Color(0.95, 0.25, 0.85), 0.45)
		AudioManager.play_sfx("special", 0.12, -4.0)
		if dist <= radius and _target.has_method("take_damage"):
			_target.call("take_damage", dmg, dir * 11.5 + Vector3.UP * 4.0)
