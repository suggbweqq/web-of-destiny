class_name EnemyController
extends CharacterBody3D

## Modular enemy AI supporting 5 distinct combat archetypes:
## basic, fast, defensive, heavy, advanced.
## Features non-graphic knockback reactions, web-snare restraint, telegraph flashes, and health bars.

signal defeated(enemy: EnemyController)

@export var archetype: String = "basic"

var max_hp: float = 60.0
var hp: float = 60.0
var move_speed: float = 5.4
var attack_damage: float = 10.0
var attack_range: float = 2.6
var attack_cd: float = 1.6
var detect_range: float = 34.0

var _target: Node3D
var _cd_timer: float = 0.0
var _snare_timer: float = 0.0
var _stagger_timer: float = 0.0
var _flash_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _body_mesh: MeshInstance3D
var _body_mat: StandardMaterial3D
var _snare_mesh: MeshInstance3D
var _base_color: Color = Color(0.85, 0.25, 0.22)
var _alive: bool = true

func _ready() -> void:
	collision_layer = GameState.PHYSICS_LAYER_ENEMIES
	collision_mask = GameState.WORLD_SOLID_MASK | GameState.PHYSICS_LAYER_PLAYER
	add_to_group("enemies")
	_apply_archetype_stats()
	_build_visuals()

func setup(p_archetype: String, target_node: Node3D) -> void:
	archetype = p_archetype
	_target = target_node
	if is_inside_tree():
		_apply_archetype_stats()

func _apply_archetype_stats() -> void:
	match archetype:
		"fast":
			max_hp = 48.0
			move_speed = 8.4
			attack_damage = 9.0
			attack_cd = 1.05
			_base_color = Color(0.95, 0.62, 0.14)
		"defensive":
			max_hp = 85.0
			move_speed = 4.6
			attack_damage = 11.0
			attack_cd = 1.85
			_base_color = Color(0.24, 0.56, 0.88)
		"heavy":
			max_hp = 125.0
			move_speed = 3.8
			attack_damage = 18.0
			attack_range = 3.2
			attack_cd = 2.25
			_base_color = Color(0.56, 0.22, 0.68)
		"advanced":
			max_hp = 105.0
			move_speed = 7.2
			attack_damage = 14.0
			attack_range = 3.1
			attack_cd = 1.25
			_base_color = Color(0.2, 0.92, 0.72)
		_:
			max_hp = 60.0
			move_speed = 5.4
			attack_damage = 10.0
			attack_cd = 1.6
			_base_color = Color(0.84, 0.28, 0.26)
	hp = max_hp

func _build_visuals() -> void:
	var scale_h: float = 1.25 if archetype == "heavy" else (0.94 if archetype == "fast" else 1.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.46 * scale_h
	cap.height = 1.75 * scale_h
	col.shape = cap
	col.position = Vector3(0.0, 0.9 * scale_h, 0.0)
	add_child(col)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _base_color
	_body_mat.metallic = 0.35
	_body_mat.roughness = 0.4
	var dark_mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(0.14, 0.16, 0.2), 0.35, 0.5)

	# Articulated tactical humanoid silhouette (instead of a bare pill!)
	_body_mesh = MeshInstance3D.new()
	var chest_m: BoxMesh = BoxMesh.new()
	chest_m.size = Vector3(0.56 * scale_h, 0.62 * scale_h, 0.3 * scale_h)
	_body_mesh.mesh = chest_m
	_body_mesh.position = Vector3(0.0, 1.18 * scale_h, 0.0)
	_body_mesh.material_override = _body_mat
	add_child(_body_mesh)

	var head_m: MeshInstance3D = MeshInstance3D.new()
	var hm: SphereMesh = SphereMesh.new()
	hm.radius = 0.17 * scale_h
	hm.height = 0.34 * scale_h
	hm.radial_segments = 10
	hm.rings = 6
	head_m.mesh = hm
	head_m.position = Vector3(0.0, 1.66 * scale_h, 0.0)
	head_m.material_override = dark_mat
	add_child(head_m)

	var visor: MeshInstance3D = MeshInstance3D.new()
	var vm: BoxMesh = BoxMesh.new()
	vm.size = Vector3(0.24 * scale_h, 0.08 * scale_h, 0.12)
	visor.mesh = vm
	visor.position = Vector3(0.0, 1.68 * scale_h, -0.14 * scale_h)
	visor.material_override = CityTextures.make_simple_mat(Color(1.0, 0.88, 0.28), 0.2, 0.2, 1.6)
	add_child(visor)

	for sx: float in [-1.0, 1.0]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		var am: CapsuleMesh = CapsuleMesh.new()
		am.radius = 0.095 * scale_h
		am.height = 0.64 * scale_h
		arm.mesh = am
		arm.position = Vector3(0.36 * sx * scale_h, 1.12 * scale_h, 0.0)
		arm.material_override = _body_mat
		add_child(arm)

		var leg: MeshInstance3D = MeshInstance3D.new()
		var lm: CapsuleMesh = CapsuleMesh.new()
		lm.radius = 0.11 * scale_h
		lm.height = 0.78 * scale_h
		leg.mesh = lm
		leg.position = Vector3(0.16 * sx * scale_h, 0.45 * scale_h, 0.0)
		leg.material_override = dark_mat
		add_child(leg)

	# Web snare cocoon visual
	_snare_mesh = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.72 * scale_h
	sm.height = 1.65 * scale_h
	_snare_mesh.mesh = sm
	_snare_mesh.position = Vector3(0.0, 0.95 * scale_h, 0.0)
	var s_mat: StandardMaterial3D = StandardMaterial3D.new()
	s_mat.albedo_color = Color(0.86, 0.95, 1.0, 0.58)
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.roughness = 0.65
	_snare_mesh.material_override = s_mat
	_snare_mesh.visible = false
	add_child(_snare_mesh)

func apply_web_snare(duration: float) -> void:
	_snare_timer = maxf(_snare_timer, duration)
	if _snare_mesh != null:
		_snare_mesh.visible = true

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if not _alive:
		return
	var dmg: float = amount
	if archetype == "defensive" and _snare_timer <= 0.0 and _stagger_timer <= 0.0:
		dmg *= 0.68
	hp = maxf(0.0, hp - dmg)
	_stagger_timer = 0.24
	_flash_timer = 0.16
	if knockback.length_squared() > 0.1:
		var resist: float = 0.45 if archetype == "heavy" else 1.0
		velocity += knockback * resist
	if hp <= 0.0:
		_alive = false
		defeated.emit(self)
		queue_free()

func _physics_process(delta: float) -> void:
	if GameState.is_paused or not _alive:
		return
	_cd_timer = maxf(0.0, _cd_timer - delta)
	_stagger_timer = maxf(0.0, _stagger_timer - delta)
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_telegraph_timer = maxf(0.0, _telegraph_timer - delta)

	if _snare_timer > 0.0:
		_snare_timer -= delta
		if _snare_timer <= 0.0 and _snare_mesh != null:
			_snare_mesh.visible = false

	if _body_mat != null:
		if _flash_timer > 0.0:
			_body_mat.albedo_color = Color(1.0, 1.0, 1.0)
		elif _telegraph_timer > 0.0:
			_body_mat.albedo_color = Color(1.0, 0.9, 0.2)
		else:
			_body_mat.albedo_color = _base_color

	velocity.y -= 24.0 * delta

	if _target != null and _snare_timer <= 0.0 and _stagger_timer <= 0.0:
		var to_t: Vector3 = _target.global_position - global_position
		var dist: float = to_t.length()
		if dist < detect_range:
			var flat: Vector3 = Vector3(to_t.x, 0.0, to_t.z)
			if flat.length_squared() > 0.05:
				var dir: Vector3 = flat.normalized()
				rotation.y = atan2(-dir.x, -dir.z)
				if dist > attack_range:
					velocity.x = lerpf(velocity.x, dir.x * move_speed, clampf(delta * 6.0, 0.0, 1.0))
					velocity.z = lerpf(velocity.z, dir.z * move_speed, clampf(delta * 6.0, 0.0, 1.0))
				else:
					velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
					velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
					if _cd_timer <= 0.0:
						_telegraph_timer = 0.22
						_cd_timer = attack_cd
						if _target.has_method("take_damage"):
							_target.call("take_damage", attack_damage, dir * 5.5 + Vector3.UP * 2.0)
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 5.0, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))

	move_and_slide()
