class_name MainMenuController
extends Control

## Stylized animated 3D hero main menu with New Game, Continue, Settings, and Credits/Info.

var _hero_model: PlayerModel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_3d()
	_build_menu_ui()
	AudioManager.set_music_mode(false)

func _build_background_3d() -> void:
	var svc: SubViewportContainer = SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(1280, 720)
	svc.add_child(vp)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sm: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.2, 0.44, 0.78)
	sm.sky_horizon_color = Color(0.92, 0.72, 0.56)
	sm.ground_bottom_color = Color(0.18, 0.22, 0.28)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.glow_enabled = not OS.has_feature("web")
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24.0, 38.0, 0.0)
	sun.light_color = Color(0.75, 0.9, 1.0)
	sun.light_energy = 1.65
	vp.add_child(sun)

	var cam: Camera3D = Camera3D.new()
	cam.look_at_from_position(Vector3(-1.35, 1.45, 4.1), Vector3(0.45, 1.1, 0.0), Vector3.UP)
	vp.add_child(cam)

	_hero_model = PlayerModel.new()
	_hero_model.position = Vector3(1.15, 0.0, 0.0)
	vp.add_child(_hero_model)

func _build_menu_ui() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.04, 0.09, 0.42)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var col: VBoxContainer = VBoxContainer.new()
	col.anchor_left = 0.06
	col.anchor_right = 0.56
	col.anchor_top = 0.16
	col.anchor_bottom = 0.88
	col.add_theme_constant_override("separation", 14)
	add_child(col)

	var title: Label = Label.new()
	title.text = "WEB OF DESTINY"
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	col.add_child(title)

	var sub: Label = Label.new()
	sub.text = "HELIOS BAY  ·  3D OPEN-WORLD ACTION ADVENTURE"
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 0.9))
	col.add_child(sub)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	col.add_child(spacer)

	var cont_btn: Button = Button.new()
	cont_btn.text = "CONTINUE"
	cont_btn.custom_minimum_size = Vector2(260, 56)
	cont_btn.disabled = not SaveManager.has_save()
	cont_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm", 0.04, -2.0)
		SaveManager.load_game()
		get_tree().change_scene_to_file("res://scenes/main/game_world.tscn")
	)
	col.add_child(cont_btn)

	var new_btn: Button = Button.new()
	new_btn.text = "NEW GAME"
	new_btn.custom_minimum_size = Vector2(260, 56)
	new_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm", 0.04, -2.0)
		GameState.reset_for_new_game()
		SaveManager.save_game()
		get_tree().change_scene_to_file("res://scenes/main/game_world.tscn")
	)
	col.add_child(new_btn)

	var set_btn: Button = Button.new()
	set_btn.text = "GRAPHICS: %s (TAP TO CHANGE)" % str(GameState.settings.get("graphics_preset", "medium")).to_upper()
	set_btn.custom_minimum_size = Vector2(260, 48)
	set_btn.pressed.connect(func() -> void:
		var order: Array[String] = ["low", "medium", "high"]
		var cur: String = str(GameState.settings.get("graphics_preset", "medium"))
		var nxt: String = order[(order.find(cur) + 1) % order.size()]
		GraphicsManager.select_preset(nxt)
		SaveManager.save_game()
		set_btn.text = "GRAPHICS: %s (TAP TO CHANGE)" % nxt.to_upper()
		AudioManager.play_sfx("ui_click", 0.04, -3.0)
	)
	col.add_child(set_btn)

	if not OS.has_feature("web"):
		var quit_btn: Button = Button.new()
		quit_btn.text = "QUIT"
		quit_btn.custom_minimum_size = Vector2(260, 44)
		quit_btn.pressed.connect(func() -> void: get_tree().quit())
		col.add_child(quit_btn)

func _process(_delta: float) -> void:
	if _hero_model != null:
		_hero_model.rotation.y = sin(Time.get_ticks_msec() * 0.0005) * 0.45 - 0.25
		_hero_model.position.y = sin(Time.get_ticks_msec() * 0.0018) * 0.05
