class_name MissionManager
extends Node3D

## Drives the 5-chapter story campaign, dynamic objective beacons, enemy/boss spawning,
## city emergencies, time-trial swing gates, collectibles (Data Shards), and secret areas.

signal objective_marker_updated(active: bool, world_pos: Vector3, label_text: String)
signal mission_panel_complete(mission_title: String, rewards: Dictionary, is_campaign_end: bool)

var _missions: Dictionary = {}
var _order: Array[String] = []
var _player: PlayerController
var _city: CityGenerator
var _env_cycle: WorldEnvironmentCycle
var _beacon: MeshInstance3D
var _beacon_mat: StandardMaterial3D

var _active_enemies: Array[Node] = []
var _current_objective: Dictionary = {}
var _waiting_for_dialogue: bool = false
var _pending_after_dialogue: String = ""

var _shard_nodes: Dictionary = {}
var _emergency_timer: float = 28.0
var _emergency_active: bool = false
var _emergency_enemies: Array[Node] = []
var _active_trial: Dictionary = {}
var _trial_gate_idx: int = 0
var _trial_elapsed: float = 0.0
var _trial_gate_mesh: MeshInstance3D

func setup(player: PlayerController, city: CityGenerator, env_cycle: WorldEnvironmentCycle) -> void:
	_player = player
	_city = city
	_env_cycle = env_cycle
	_missions = CampaignData.get_missions()
	_order = CampaignData.get_mission_order()
	_build_objective_beacon()
	_build_shard_pickups()
	_build_trial_gate_visual()
	if not GameState.dialogue_finished.is_connected(_on_dialogue_finished):
		GameState.dialogue_finished.connect(_on_dialogue_finished)

func start_current_mission(skip_intro: bool = false) -> void:
	if GameState.campaign_finished:
		_beacon.visible = false
		objective_marker_updated.emit(false, Vector3.ZERO, "")
		GameState.mission_updated.emit("free_roam", "Post-Game Free Roam — Explore Helios Bay!", 1.0)
		return

	if not _missions.has(GameState.current_mission_id):
		GameState.current_mission_id = _order[0]
	var m: Dictionary = _missions[GameState.current_mission_id] as Dictionary
	var ch: int = int(m["chapter"])
	GameState.current_chapter = ch
	GameState.web_unlocked = bool(m.get("unlocks_web", true))
	GameState.mission_checkpoint_pos = m["checkpoint"] as Vector3
	if _env_cycle != null:
		GameState.time_of_day = float(m.get("time", GameState.time_of_day))
		_env_cycle.set_weather(str(m.get("weather", "clear")))

	_clear_mission_spawns()
	GameState.mission_started.emit(str(m["id"]))
	GameState.chapter_changed.emit(ch, CampaignData.get_chapter_title(ch))

	var intro: Array = m.get("intro_dialogue", []) as Array
	if not skip_intro and not intro.is_empty():
		_waiting_for_dialogue = true
		_pending_after_dialogue = "activate_objective"
		GameState.dialogue_requested.emit(intro)
	else:
		_activate_objective(GameState.mission_objective_index)

func restart_current_mission() -> void:
	GameState.mission_objective_index = 0
	if _player != null:
		_player.respawn_at_checkpoint()
	start_current_mission(true)

func start_time_trial(trial_id: String) -> void:
	for t: Dictionary in CampaignData.get_time_trial_courses():
		if str(t["id"]) == trial_id:
			_active_trial = t
			_trial_gate_idx = 0
			_trial_elapsed = 0.0
			_update_trial_gate_visual()
			GameState.notification_requested.emit("Time Trial Started: %s" % str(t["name"]), 2.5)
			return

func _on_dialogue_finished() -> void:
	if not _waiting_for_dialogue:
		return
	_waiting_for_dialogue = false
	var action: String = _pending_after_dialogue
	_pending_after_dialogue = ""
	if action == "activate_objective":
		_activate_objective(GameState.mission_objective_index)
	elif action == "finalize_mission":
		_finalize_current_mission()

func _activate_objective(index: int) -> void:
	var m: Dictionary = _missions.get(GameState.current_mission_id, {}) as Dictionary
	if m.is_empty():
		return
	var objs: Array = m.get("objectives", []) as Array
	if index >= objs.size():
		_begin_mission_outro()
		return

	GameState.mission_objective_index = index
	_current_objective = objs[index] as Dictionary
	var obj_type: String = str(_current_objective.get("type", "reach"))
	var text: String = str(_current_objective.get("text", "Proceed"))
	var pos: Vector3 = _current_objective.get("pos", Vector3.ZERO) as Vector3
	var progress: float = float(index) / float(maxi(objs.size(), 1))

	_beacon.visible = true
	_beacon.global_position = pos + Vector3.UP * 1.4
	objective_marker_updated.emit(true, pos, text)
	GameState.mission_updated.emit(str(m["id"]), text, progress)

	if obj_type == "defeat":
		AudioManager.set_music_mode(true)
		_spawn_enemy_wave(_current_objective.get("enemies", ["basic"]) as Array, pos)
	elif obj_type == "boss":
		AudioManager.set_music_mode(true)
		_spawn_boss(str(_current_objective.get("boss_id", "strider_09")), pos)
	else:
		AudioManager.set_music_mode(false)

func _process(delta: float) -> void:
	if GameState.is_paused or _player == null:
		return

	if _beacon != null and _beacon.visible:
		_beacon.rotation.y += delta * 1.8

	_check_collectibles_and_secrets(delta)
	_check_active_trial(delta)
	_check_city_emergencies(delta)

	if _waiting_for_dialogue or _current_objective.is_empty():
		return

	var obj_type: String = str(_current_objective.get("type", "reach"))
	if obj_type == "reach":
		var pos: Vector3 = _current_objective.get("pos", Vector3.ZERO) as Vector3
		var radius: float = float(_current_objective.get("radius", 8.0))
		if _player.global_position.distance_to(pos) <= radius:
			AudioManager.play_sfx("ui_confirm", 0.04, -3.0)
			_activate_objective(GameState.mission_objective_index + 1)

func _spawn_enemy_wave(types: Array, center: Vector3) -> void:
	var count: int = types.size()
	for i: int in range(count):
		var angle: float = (float(i) / float(maxi(count, 1))) * TAU
		var offset: Vector3 = Vector3(cos(angle) * 5.0, 0.4, sin(angle) * 5.0)
		var e: EnemyController = EnemyController.new()
		e.setup(str(types[i]), _player)
		e.position = center + offset
		e.defeated.connect(_on_mission_enemy_defeated)
		add_child(e)
		_active_enemies.append(e)

func _spawn_boss(boss_id: String, pos: Vector3) -> void:
	var boss: BossController = BossController.new()
	boss.setup(boss_id, _player)
	boss.position = pos + Vector3.UP * 0.4
	boss.boss_defeated.connect(_on_boss_defeated)
	add_child(boss)
	_active_enemies.append(boss)

func _on_mission_enemy_defeated(enemy: EnemyController) -> void:
	_active_enemies.erase(enemy)
	if _active_enemies.is_empty():
		AudioManager.play_sfx("ui_confirm", 0.04, -2.0)
		_activate_objective(GameState.mission_objective_index + 1)

func _on_boss_defeated(_boss_id: String) -> void:
	_active_enemies.clear()
	AudioManager.play_sfx("mission_clear", 0.0, -2.0)
	_activate_objective(GameState.mission_objective_index + 1)

func _begin_mission_outro() -> void:
	_current_objective = {}
	_beacon.visible = false
	objective_marker_updated.emit(false, Vector3.ZERO, "")
	AudioManager.set_music_mode(false)
	var m: Dictionary = _missions.get(GameState.current_mission_id, {}) as Dictionary
	var outro: Array = m.get("outro_dialogue", []) as Array
	if not outro.is_empty():
		_waiting_for_dialogue = true
		_pending_after_dialogue = "finalize_mission"
		GameState.dialogue_requested.emit(outro)
	else:
		_finalize_current_mission()

func _finalize_current_mission() -> void:
	var m_id: String = GameState.current_mission_id
	var m: Dictionary = _missions.get(m_id, {}) as Dictionary
	var rewards: Dictionary = m.get("rewards", {}) as Dictionary
	if not GameState.completed_missions.has(m_id):
		GameState.completed_missions.append(m_id)
		GameState.add_upgrade_points(int(rewards.get("upgrade_points", 1)))
	var suit_unlock: String = str(rewards.get("suit", ""))
	if suit_unlock != "":
		GameState.unlock_suit(suit_unlock)

	AudioManager.play_sfx("mission_clear", 0.0, -2.0)
	GameState.mission_completed.emit(m_id, rewards)

	var idx: int = _order.find(m_id)
	var is_end: bool = (idx >= _order.size() - 1)
	if is_end:
		GameState.campaign_finished = true
		GameState.campaign_completed.emit()
	else:
		GameState.current_mission_id = _order[idx + 1]
		GameState.mission_objective_index = 0
		var next_m: Dictionary = _missions[GameState.current_mission_id] as Dictionary
		GameState.current_chapter = int(next_m["chapter"])
		GameState.mission_checkpoint_pos = next_m["checkpoint"] as Vector3

	SaveManager.save_game()
	mission_panel_complete.emit(str(m.get("title", "Mission")), rewards, is_end)

func _check_collectibles_and_secrets(delta: float) -> void:
	for shard_id: String in _shard_nodes.keys():
		var mi: MeshInstance3D = _shard_nodes[shard_id] as MeshInstance3D
		if mi == null or not mi.visible:
			continue
		mi.rotation.y += delta * 2.2
		if _player.global_position.distance_to(mi.global_position) < 3.6:
			mi.visible = false
			AudioManager.play_sfx("shard", 0.04, -2.0)
			GameState.record_shard(shard_id)

	if _city != null:
		GameState.current_district = _city.get_district_at(_player.global_position)
		for area: Dictionary in _city.secret_areas:
			var aid: String = str(area["id"])
			if not GameState.discovered_areas.has(aid):
				if _player.global_position.distance_to(area["pos"] as Vector3) <= float(area["radius"]):
					AudioManager.play_sfx("shard", 0.05, -2.0)
					GameState.record_secret_area(aid, str(area["name"]))

func _check_active_trial(delta: float) -> void:
	if _active_trial.is_empty():
		return
	_trial_elapsed += delta
	var gates: Array = _active_trial["gates"] as Array
	if _trial_gate_idx >= gates.size():
		return
	var gate_pos: Vector3 = gates[_trial_gate_idx] as Vector3
	if _player.global_position.distance_to(gate_pos) <= 9.5:
		AudioManager.play_sfx("shard", 0.1, -3.0)
		_trial_gate_idx += 1
		if _trial_gate_idx >= gates.size():
			var tid: String = str(_active_trial["id"])
			var par: float = float(_active_trial["par_time"])
			var prev: float = float(GameState.best_time_trials.get(tid, 999.0))
			if _trial_elapsed < prev:
				GameState.best_time_trials[tid] = snappedf(_trial_elapsed, 0.1)
			var bonus: String = ""
			if not GameState.completed_side_activities.has(tid) and _trial_elapsed <= par:
				GameState.completed_side_activities.append(tid)
				GameState.add_upgrade_points(1)
				bonus = " (+1 UP!)"
			GameState.notification_requested.emit("Trial Complete: %.1fs (Par %.0fs)%s" % [_trial_elapsed, par, bonus], 3.2)
			_active_trial = {}
			_trial_gate_mesh.visible = false
			SaveManager.save_game()
		else:
			_update_trial_gate_visual()

func _check_city_emergencies(delta: float) -> void:
	if _emergency_active or GameState.is_in_cutscene:
		return
	if not _active_enemies.is_empty():
		return
	_emergency_timer -= delta
	if _emergency_timer <= 0.0:
		_emergency_timer = 75.0
		_spawn_city_emergency()

func _spawn_city_emergency() -> void:
	var spots: Array[Vector3] = [
		Vector3(48.0, 1.0, 12.0),
		Vector3(-48.0, 1.0, 12.0),
		Vector3(12.0, 1.0, -44.0),
		Vector3(-12.0, 1.0, 74.0),
	]
	var spot: Vector3 = spots[randi() % spots.size()]
	_emergency_active = true
	GameState.notification_requested.emit("City Emergency! Hostiles spotted in Helios Bay!", 3.2)
	for i: int in range(2):
		var e: EnemyController = EnemyController.new()
		e.setup("fast" if i == 1 else "basic", _player)
		e.position = spot + Vector3(float(i) * 4.0 - 2.0, 0.3, 0.0)
		e.defeated.connect(_on_emergency_enemy_defeated)
		add_child(e)
		_emergency_enemies.append(e)

func _on_emergency_enemy_defeated(enemy: EnemyController) -> void:
	_emergency_enemies.erase(enemy)
	if _emergency_enemies.is_empty():
		_emergency_active = false
		GameState.add_upgrade_points(1)
		GameState.notification_requested.emit("Emergency Resolved! (+1 UP)", 2.8)
		AudioManager.play_sfx("ui_confirm", 0.04, -2.0)

func _clear_mission_spawns() -> void:
	for n: Node in _active_enemies:
		if is_instance_valid(n):
			n.queue_free()
	_active_enemies.clear()
	GameState.boss_hud_updated.emit(false, "", 0.0, 0)

func _build_objective_beacon() -> void:
	_beacon = MeshInstance3D.new()
	var oct: BoxMesh = BoxMesh.new()
	oct.size = Vector3(1.5, 6.0, 1.5)
	_beacon.mesh = oct
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mat.albedo_color = Color(0.22, 0.96, 1.0, 0.72)
	_beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon.material_override = _beacon_mat
	_beacon.visible = false
	add_child(_beacon)

func _build_shard_pickups() -> void:
	if _city == null:
		return
	var mat: StandardMaterial3D = CityTextures.make_simple_mat(Color(0.32, 0.96, 1.0), 0.3, 0.2, 2.5)
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.95, 1.5, 0.95)
	for s: Dictionary in _city.shard_positions:
		var sid: String = str(s["id"])
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = s["pos"] as Vector3
		mi.rotation_degrees = Vector3(25.0, 45.0, 25.0)
		mi.visible = not GameState.collected_shards.has(sid)
		add_child(mi)
		_shard_nodes[sid] = mi

func _build_trial_gate_visual() -> void:
	_trial_gate_mesh = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 4.2
	torus.outer_radius = 5.0
	_trial_gate_mesh.mesh = torus
	_trial_gate_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_trial_gate_mesh.material_override = CityTextures.make_simple_mat(Color(1.0, 0.78, 0.18), 0.1, 0.2, 2.2)
	_trial_gate_mesh.visible = false
	add_child(_trial_gate_mesh)

func _update_trial_gate_visual() -> void:
	if _active_trial.is_empty():
		_trial_gate_mesh.visible = false
		return
	var gates: Array = _active_trial["gates"] as Array
	if _trial_gate_idx < gates.size():
		_trial_gate_mesh.visible = true
		_trial_gate_mesh.global_position = gates[_trial_gate_idx] as Vector3
