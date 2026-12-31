class_name GameWorldController
extends Node3D

## Wires Helios Bay city, day/night/weather cycle, traffic & pedestrians,
## superhero player, third-person camera, mission manager, Android HUD, and menus.

var city: CityGenerator
var env_cycle: WorldEnvironmentCycle
var traffic: NPCTraffic
var player: PlayerController
var camera_rig: ThirdPersonCamera
var mission_manager: MissionManager
var hud: HUDController
var menus: MenuController

func _ready() -> void:
	# 1. Dynamic sky, fog, sun, rain
	env_cycle = WorldEnvironmentCycle.new()
	add_child(env_cycle)

	# 2. Seamless open-world Helios Bay city
	city = CityGenerator.new()
	add_child(city)
	city.build_city()

	# 3. Ambient vehicles & pedestrians
	traffic = NPCTraffic.new()
	add_child(traffic)
	traffic.populate(city.get_traffic_lanes())

	# 4. Player scene
	var player_scene: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	player = player_scene.instantiate() as PlayerController
	player.position = GameState.mission_checkpoint_pos if GameState.mission_checkpoint_pos.length_squared() > 0.1 else city.spawn_rooftop_pos
	add_child(player)

	# 5. Third-person camera
	camera_rig = ThirdPersonCamera.new()
	add_child(camera_rig)
	camera_rig.setup(player)
	player.camera_rig = camera_rig
	env_cycle.target_follow = player

	# 6. HUD CanvasLayer
	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.layer = 10
	hud = HUDController.new()
	hud.setup(player, camera_rig)
	hud_layer.add_child(hud)
	add_child(hud_layer)

	# 7. Menus & Overlays
	menus = MenuController.new()
	add_child(menus)

	# 8. Campaign & Mission Manager
	mission_manager = MissionManager.new()
	add_child(mission_manager)
	mission_manager.setup(player, city, env_cycle)

	# Connect cross-system events
	hud.pause_pressed.connect(func() -> void: menus.show_pause_menu())
	hud.menu_tab_pressed.connect(_on_hud_menu_tab)
	mission_manager.objective_marker_updated.connect(hud.set_objective_marker)
	mission_manager.mission_panel_complete.connect(menus.show_mission_complete)
	menus.restart_mission_requested.connect(func() -> void: mission_manager.restart_current_mission())
	menus.start_trial_requested.connect(func(tid: String) -> void: mission_manager.start_time_trial(tid))
	menus.return_to_main_menu_requested.connect(_return_to_main_menu)
	menus.continue_after_mission_requested.connect(func() -> void: mission_manager.start_current_mission(false))
	GameState.player_died.connect(func() -> void: menus.show_game_over())

	GraphicsManager.apply_current_settings()
	AudioManager.start_ambience_and_music(false)
	mission_manager.start_current_mission(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameState.is_paused:
			menus.close_all_menus()
		else:
			menus.show_pause_menu()

func _on_hud_menu_tab(tab_name: String) -> void:
	match tab_name:
		"map": menus.show_map_menu()
		"missions": menus.show_missions_menu()
		"upgrades": menus.show_upgrades_menu()
		"suits": menus.show_suits_menu()

func _return_to_main_menu() -> void:
	AudioManager.stop_world_audio()
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
