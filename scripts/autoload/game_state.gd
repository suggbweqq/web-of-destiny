extends Node

## Central runtime state and event bus for Web of Destiny.
## Holds campaign progress, player progression, settings, and cross-system signals.

signal state_changed
signal mission_started(mission_id: String)
signal mission_updated(mission_id: String, objective_text: String, progress: float)
signal mission_completed(mission_id: String, rewards: Dictionary)
signal chapter_changed(chapter_number: int, title: String)
signal dialogue_requested(lines: Array)
signal dialogue_finished
signal upgrade_unlocked(upgrade_id: String)
signal suit_changed(suit_id: String)
signal collectible_found(collectible_id: String, total_found: int, total_count: int)
signal secret_area_discovered(area_id: String, area_name: String)
signal player_stats_changed(hp: float, max_hp: float, focus: float, max_focus: float, combo: int)
signal boss_hud_updated(active: bool, boss_name: String, hp_ratio: float, phase: int)
signal notification_requested(text: String, duration: float)
signal player_died
signal campaign_completed
signal debug_mode_changed(enabled: bool)
signal hud_visibility_changed(minimal: bool)
signal touch_layout_changed(scale: float, opacity: float, right_offset_x: float)
signal pause_changed(paused: bool)
signal mission_menu_requested(tab: String)

const PHYSICS_LAYER_GROUND: int = 1
const PHYSICS_LAYER_BUILDINGS: int = 2
const PHYSICS_LAYER_PLAYER: int = 4
const PHYSICS_LAYER_ENEMIES: int = 8
const PHYSICS_LAYER_INTERACTABLES: int = 16
const PHYSICS_LAYER_UNDERGROUND: int = 32

const WEB_ATTACH_MASK: int = PHYSICS_LAYER_BUILDINGS | PHYSICS_LAYER_UNDERGROUND
const WALL_SURFACE_MASK: int = PHYSICS_LAYER_BUILDINGS | PHYSICS_LAYER_UNDERGROUND
const WORLD_SOLID_MASK: int = PHYSICS_LAYER_GROUND | PHYSICS_LAYER_BUILDINGS | PHYSICS_LAYER_UNDERGROUND

var is_new_game_pending: bool = false
var is_continue_pending: bool = false
var campaign_finished: bool = false
var web_unlocked: bool = true

# Persistent campaign & progression data
var current_chapter: int = 1
var current_mission_id: String = "ch1_m1"
var completed_missions: Array[String] = []
var completed_side_activities: Array[String] = []
var mission_objective_index: int = 0
var mission_checkpoint_pos: Vector3 = Vector3(0.0, 26.5, 0.0)

var upgrade_points: int = 2
var unlocked_upgrades: Array[String] = []
var selected_suit: String = "crimson_aegis"
var unlocked_suits: Array[String] = ["crimson_aegis"]
var collected_shards: Array[String] = []
var discovered_areas: Array[String] = []
var total_shards: int = 12
var total_secret_areas: int = 4
var best_time_trials: Dictionary = {}

# Runtime player telemetry
var player_hp: float = 120.0
var player_max_hp: float = 120.0
var player_focus: float = 0.0
var player_max_focus: float = 100.0
var current_combo: int = 0
var player_world_position: Vector3 = Vector3(0.0, 26.5, 0.0)
var current_district: String = "Downtown"
var time_of_day: float = 8.0 # Crisp bright morning start (24h game = 4 real hours)
var current_weather: String = "clear"

# Settings
var settings: Dictionary = {
	"graphics_preset": "medium",
	"resolution_scale": 0.85,
	"target_fps": 60,
	"camera_sensitivity": 1.0,
	"invert_y": false,
	"master_volume": 0.85,
	"music_volume": 0.65,
	"sfx_volume": 0.9,
	"ambience_volume": 0.55,
	"dialogue_volume": 0.95,
	"hud_minimal": false,
	"touch_button_scale": 1.0,
	"touch_opacity": 0.82,
	"touch_right_offset_x": 0.0,
	"debug_web_vectors": false,
	"auto_day_night": true,
}

var is_paused: bool = false
var is_in_cutscene: bool = false
var _upgrade_catalog_cache: Dictionary = {}
var _suit_catalog_cache: Dictionary = {}

func _ready() -> void:
	_ensure_input_actions()
	_upgrade_catalog_cache = UpgradeCatalog.get_all_upgrades()
	_suit_catalog_cache = SuitCatalog.get_all_suits()
	recalculate_player_max_stats()
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ensure_input_actions() -> void:
	var key_map: Dictionary = {
		"move_forward": KEY_W,
		"move_backward": KEY_S,
		"move_left": KEY_A,
		"move_right": KEY_D,
		"jump": KEY_SPACE,
		"sprint": KEY_SHIFT,
		"web_swing": KEY_E,
		"web_zip": KEY_Q,
		"attack": KEY_J,
		"dodge": KEY_K,
		"special": KEY_L,
		"dive": KEY_C,
		"toggle_debug": KEY_F3,
		"pause": KEY_ESCAPE,
	}
	for action_name: String in key_map.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, 0.2)
		if InputMap.action_get_events(action_name).is_empty():
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = int(key_map[action_name]) as Key
			InputMap.action_add_event(action_name, ev)

func reset_for_new_game() -> void:
	campaign_finished = false
	web_unlocked = true
	current_chapter = 1
	current_mission_id = "ch1_m1"
	completed_missions.clear()
	completed_side_activities.clear()
	mission_objective_index = 0
	mission_checkpoint_pos = Vector3(0.0, 26.2, 0.0)
	upgrade_points = 2
	unlocked_upgrades.clear()
	selected_suit = "crimson_aegis"
	unlocked_suits = ["crimson_aegis"]
	collected_shards.clear()
	discovered_areas.clear()
	best_time_trials.clear()
	time_of_day = 8.0
	current_weather = "clear"
	current_combo = 0
	player_focus = 25.0
	recalculate_player_max_stats()
	player_hp = player_max_hp
	is_paused = false
	is_in_cutscene = false
	state_changed.emit()

func has_upgrade(upgrade_id: String) -> bool:
	return unlocked_upgrades.has(upgrade_id)

func get_upgrade_multiplier(stat_key: String, default_value: float = 1.0) -> float:
	var result: float = default_value
	for id: String in unlocked_upgrades:
		if not _upgrade_catalog_cache.has(id):
			continue
		var def: Dictionary = _upgrade_catalog_cache[id]
		var effects: Dictionary = def.get("effects", {})
		if effects.has(stat_key):
			var mode: String = str(effects.get("mode", "mult"))
			var val: float = float(effects[stat_key])
			if mode == "add":
				result += val
			else:
				result *= val
	return result

func get_upgrade_bonus(stat_key: String, default_value: float = 0.0) -> float:
	var total: float = default_value
	for id: String in unlocked_upgrades:
		if not _upgrade_catalog_cache.has(id):
			continue
		var def: Dictionary = _upgrade_catalog_cache[id]
		var effects: Dictionary = def.get("effects", {})
		if effects.has(stat_key):
			total += float(effects[stat_key])
	return total

func can_unlock_upgrade(upgrade_id: String) -> bool:
	if has_upgrade(upgrade_id):
		return false
	if not _upgrade_catalog_cache.has(upgrade_id):
		return false
	var def: Dictionary = _upgrade_catalog_cache[upgrade_id]
	var cost: int = int(def.get("cost", 1))
	if upgrade_points < cost:
		return false
	var req_id: String = str(def.get("requires", ""))
	if req_id != "" and not has_upgrade(req_id):
		return false
	var req_ch: int = int(def.get("min_chapter", 1))
	if current_chapter < req_ch:
		return false
	return true

func unlock_upgrade(upgrade_id: String) -> bool:
	if not can_unlock_upgrade(upgrade_id):
		return false
	var def: Dictionary = _upgrade_catalog_cache[upgrade_id]
	var cost: int = int(def.get("cost", 1))
	upgrade_points -= cost
	unlocked_upgrades.append(upgrade_id)
	recalculate_player_max_stats()
	upgrade_unlocked.emit(upgrade_id)
	state_changed.emit()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.call("save_game")
	return true

func recalculate_player_max_stats() -> void:
	var new_max_hp: float = 120.0 + get_upgrade_bonus("max_hp_bonus", 0.0)
	var ratio: float = 1.0
	if player_max_hp > 0.0:
		ratio = clampf(player_hp / player_max_hp, 0.25, 1.0)
	player_max_hp = new_max_hp
	player_hp = clampf(player_max_hp * ratio, 1.0, player_max_hp)

func unlock_suit(suit_id: String) -> bool:
	if not _suit_catalog_cache.has(suit_id):
		return false
	if not unlocked_suits.has(suit_id):
		unlocked_suits.append(suit_id)
		notification_requested.emit("New Suit Unlocked: %s" % str(_suit_catalog_cache[suit_id].get("name", suit_id)), 3.2)
		state_changed.emit()
		return true
	return false

func select_suit(suit_id: String) -> bool:
	if not unlocked_suits.has(suit_id):
		return false
	selected_suit = suit_id
	suit_changed.emit(suit_id)
	state_changed.emit()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.call("save_game")
	return true

func add_upgrade_points(amount: int) -> void:
	if amount <= 0:
		return
	upgrade_points += amount
	state_changed.emit()

func record_shard(shard_id: String) -> bool:
	if collected_shards.has(shard_id):
		return false
	collected_shards.append(shard_id)
	add_upgrade_points(1)
	if collected_shards.size() >= 6:
		unlock_suit("midnight_pulse")
	collectible_found.emit(shard_id, collected_shards.size(), total_shards)
	notification_requested.emit("Data Shard %d/%d (+1 UP)" % [collected_shards.size(), total_shards], 2.5)
	state_changed.emit()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.call("save_game")
	return true

func record_secret_area(area_id: String, area_name: String) -> bool:
	if discovered_areas.has(area_id):
		return false
	discovered_areas.append(area_id)
	add_upgrade_points(1)
	secret_area_discovered.emit(area_id, area_name)
	notification_requested.emit("Secret Discovered: %s (+1 UP)" % area_name, 3.0)
	state_changed.emit()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.call("save_game")
	return true

func set_paused(paused: bool) -> void:
	is_paused = paused
	get_tree().paused = paused
	pause_changed.emit(paused)

func apply_setting(key: String, value: Variant) -> void:
	settings[key] = value
	if key == "debug_web_vectors":
		debug_mode_changed.emit(bool(value))
	elif key == "hud_minimal":
		hud_visibility_changed.emit(bool(value))
	elif key == "touch_button_scale" or key == "touch_opacity" or key == "touch_right_offset_x":
		touch_layout_changed.emit(
			float(settings.get("touch_button_scale", 1.0)),
			float(settings.get("touch_opacity", 0.82)),
			float(settings.get("touch_right_offset_x", 0.0))
		)
	elif key == "graphics_preset" or key == "resolution_scale" or key == "target_fps":
		var gm: Node = get_node_or_null("/root/GraphicsManager")
		if gm != null:
			gm.call("apply_current_settings")
	elif key.ends_with("_volume"):
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("apply_volume_settings")
	state_changed.emit()

func to_save_dict() -> Dictionary:
	return {
		"version": 1,
		"current_chapter": current_chapter,
		"current_mission_id": current_mission_id,
		"completed_missions": completed_missions.duplicate(),
		"completed_side_activities": completed_side_activities.duplicate(),
		"mission_objective_index": mission_objective_index,
		"checkpoint": [mission_checkpoint_pos.x, mission_checkpoint_pos.y, mission_checkpoint_pos.z],
		"upgrade_points": upgrade_points,
		"unlocked_upgrades": unlocked_upgrades.duplicate(),
		"selected_suit": selected_suit,
		"unlocked_suits": unlocked_suits.duplicate(),
		"collected_shards": collected_shards.duplicate(),
		"discovered_areas": discovered_areas.duplicate(),
		"best_time_trials": best_time_trials.duplicate(true),
		"campaign_finished": campaign_finished,
		"web_unlocked": web_unlocked,
		"time_of_day": time_of_day,
		"current_weather": current_weather,
		"settings": settings.duplicate(true),
	}

func load_from_save_dict(data: Dictionary) -> void:
	current_chapter = clampi(int(data.get("current_chapter", 1)), 1, 5)
	current_mission_id = str(data.get("current_mission_id", "ch1_m1"))
	completed_missions.clear()
	for m: Variant in data.get("completed_missions", []):
		completed_missions.append(str(m))
	completed_side_activities.clear()
	for s: Variant in data.get("completed_side_activities", []):
		completed_side_activities.append(str(s))
	mission_objective_index = maxi(0, int(data.get("mission_objective_index", 0)))
	var cp: Variant = data.get("checkpoint", [0.0, 26.2, 0.0])
	if cp is Array and (cp as Array).size() >= 3:
		var arr: Array = cp as Array
		mission_checkpoint_pos = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	else:
		mission_checkpoint_pos = Vector3(0.0, 26.2, 0.0)
	upgrade_points = maxi(0, int(data.get("upgrade_points", 2)))
	unlocked_upgrades.clear()
	for u: Variant in data.get("unlocked_upgrades", []):
		unlocked_upgrades.append(str(u))
	unlocked_suits.clear()
	for su: Variant in data.get("unlocked_suits", ["crimson_aegis"]):
		unlocked_suits.append(str(su))
	if unlocked_suits.is_empty():
		unlocked_suits.append("crimson_aegis")
	selected_suit = str(data.get("selected_suit", "crimson_aegis"))
	if not unlocked_suits.has(selected_suit):
		selected_suit = unlocked_suits[0]
	collected_shards.clear()
	for sh: Variant in data.get("collected_shards", []):
		collected_shards.append(str(sh))
	discovered_areas.clear()
	for da: Variant in data.get("discovered_areas", []):
		discovered_areas.append(str(da))
	var btt: Variant = data.get("best_time_trials", {})
	if btt is Dictionary:
		best_time_trials = (btt as Dictionary).duplicate(true)
	campaign_finished = bool(data.get("campaign_finished", false))
	web_unlocked = bool(data.get("web_unlocked", true))
	time_of_day = clampf(float(data.get("time_of_day", 16.5)), 0.0, 24.0)
	current_weather = str(data.get("current_weather", "clear"))
	var saved_settings: Variant = data.get("settings", {})
	if saved_settings is Dictionary:
		for k: Variant in (saved_settings as Dictionary).keys():
			settings[str(k)] = (saved_settings as Dictionary)[k]
	recalculate_player_max_stats()
	player_hp = player_max_hp
	var gm: Node = get_node_or_null("/root/GraphicsManager")
	if gm != null:
		gm.call("apply_current_settings")
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("apply_volume_settings")
	state_changed.emit()
