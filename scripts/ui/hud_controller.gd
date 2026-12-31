class_name HUDController
extends Control

## Complete Android mobile HUD:
## - Left side: Virtual joystick + minimal district/state telemetry
## - Right side: Large non-overlapping touch action cluster (Jump, Swing, Zip, Attack, Dodge, Special)
## - Top bar: HP, Focus, Combo, Mission objective, Boss bar, Pause/Map/Missions/Suits/Upgrades/HUD buttons
## - Touch camera drag zone across open screen area
## - Live customizable scale, opacity, offset, and hide-unnecessary-HUD toggle.

signal pause_pressed
signal menu_tab_pressed(tab_name: String)

var _player: PlayerController
var _camera: ThirdPersonCamera

var _joystick: TouchJoystick
var _right_cluster: Control
var _top_panel: Control
var _hp_bar: ProgressBar
var _focus_bar: ProgressBar
var _combo_lbl: Label
var _obj_lbl: Label
var _district_lbl: Label
var _speed_lbl: Label
var _time_lbl: Label
var _time_slider: HSlider
var _boss_panel: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar
var _notif_lbl: Label
var _notif_timer: float = 0.0
var _camera_touch_index: int = -1
var _marker_label: Label
var _marker_world_pos: Vector3 = Vector3.ZERO
var _marker_active: bool = false
var _buttons: Array[TouchActionButton] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_hud()
	_connect_signals()
	_apply_layout()
	_apply_hud_minimal(bool(GameState.settings.get("hud_minimal", false)))

func setup(player: PlayerController, camera: ThirdPersonCamera) -> void:
	_player = player
	_camera = camera

func set_objective_marker(active: bool, world_pos: Vector3, text: String) -> void:
	_marker_active = active
	_marker_world_pos = world_pos
	if _marker_label != null:
		_marker_label.visible = active
		_marker_label.text = text

func _build_hud() -> void:
	# Floating 3D-to-2D objective indicator
	_marker_label = Label.new()
	_marker_label.visible = false
	_marker_label.add_theme_font_size_override("font_size", 14)
	_marker_label.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	add_child(_marker_label)

	# Top-left status cluster (HP, Focus, Combo, District)
	_top_panel = VBoxContainer.new()
	_top_panel.position = Vector2(20, 16)
	_top_panel.size = Vector2(300, 120)
	add_child(_top_panel)

	var hp_style: StyleBoxFlat = StyleBoxFlat.new()
	hp_style.bg_color = Color(0.18, 0.88, 0.56)
	hp_style.set_corner_radius_all(5)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(240, 18)
	_hp_bar.max_value = GameState.player_max_hp
	_hp_bar.value = GameState.player_hp
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_stylebox_override("fill", hp_style)
	_top_panel.add_child(_hp_bar)

	var f_style: StyleBoxFlat = StyleBoxFlat.new()
	f_style.bg_color = Color(0.22, 0.82, 1.0)
	f_style.set_corner_radius_all(4)
	_focus_bar = ProgressBar.new()
	_focus_bar.custom_minimum_size = Vector2(200, 12)
	_focus_bar.max_value = 100.0
	_focus_bar.value = GameState.player_focus
	_focus_bar.show_percentage = false
	_focus_bar.add_theme_stylebox_override("fill", f_style)
	_top_panel.add_child(_focus_bar)

	_combo_lbl = Label.new()
	_combo_lbl.text = ""
	_combo_lbl.add_theme_font_size_override("font_size", 18)
	_combo_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.25))
	_top_panel.add_child(_combo_lbl)

	_district_lbl = Label.new()
	_district_lbl.text = "Downtown"
	_district_lbl.add_theme_font_size_override("font_size", 14)
	_district_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 0.88))
	_top_panel.add_child(_district_lbl)

	_speed_lbl = Label.new()
	_speed_lbl.text = "0 m/s"
	_speed_lbl.add_theme_font_size_override("font_size", 13)
	_speed_lbl.add_theme_color_override("font_color", Color(0.65, 0.85, 0.98, 0.8))
	_top_panel.add_child(_speed_lbl)

	# Interactive 24h Day/Night Time Bar (4 real hours = 24 game hours)
	_time_lbl = Label.new()
	_time_lbl.text = "08:00 · Morning"
	_time_lbl.add_theme_font_size_override("font_size", 13)
	_time_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	_top_panel.add_child(_time_lbl)

	_time_slider = HSlider.new()
	_time_slider.min_value = 0.0
	_time_slider.max_value = 23.99
	_time_slider.step = 0.25
	_time_slider.value = GameState.time_of_day
	_time_slider.custom_minimum_size = Vector2(210, 18)
	_time_slider.value_changed.connect(func(v: float) -> void:
		GameState.time_of_day = v
	)
	_top_panel.add_child(_time_slider)

	var time_row: HBoxContainer = HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 4)
	for preset: Array in [["Morn", 7.5], ["Day", 12.5], ["Eve", 18.0], ["Night", 22.0]]:
		var tb: Button = Button.new()
		tb.text = str(preset[0])
		tb.custom_minimum_size = Vector2(48, 26)
		var target_h: float = float(preset[1])
		tb.pressed.connect(func() -> void:
			GameState.time_of_day = target_h
			_time_slider.set_value_no_signal(target_h)
		)
		time_row.add_child(tb)
	_top_panel.add_child(time_row)

	# Top-center objective & boss bar
	var center_col: VBoxContainer = VBoxContainer.new()
	center_col.anchor_left = 0.5
	center_col.anchor_right = 0.5
	center_col.offset_left = -220
	center_col.offset_right = 220
	center_col.offset_top = 14
	add_child(center_col)

	_obj_lbl = Label.new()
	_obj_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_obj_lbl.text = "Explore Helios Bay"
	_obj_lbl.add_theme_font_size_override("font_size", 16)
	_obj_lbl.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	center_col.add_child(_obj_lbl)

	_boss_panel = PanelContainer.new()
	_boss_panel.visible = false
	var boss_vb: VBoxContainer = VBoxContainer.new()
	_boss_name_lbl = Label.new()
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_lbl.add_theme_font_size_override("font_size", 15)
	boss_vb.add_child(_boss_name_lbl)
	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(360, 16)
	_boss_hp_bar.max_value = 1.0
	_boss_hp_bar.value = 1.0
	_boss_hp_bar.show_percentage = false
	var b_style: StyleBoxFlat = StyleBoxFlat.new()
	b_style.bg_color = Color(0.96, 0.28, 0.28)
	_boss_hp_bar.add_theme_stylebox_override("fill", b_style)
	boss_vb.add_child(_boss_hp_bar)
	_boss_panel.add_child(boss_vb)
	center_col.add_child(_boss_panel)

	# Center notification toast
	_notif_lbl = Label.new()
	_notif_lbl.anchor_left = 0.5
	_notif_lbl.anchor_right = 0.5
	_notif_lbl.offset_left = -260
	_notif_lbl.offset_right = 260
	_notif_lbl.offset_top = 112
	_notif_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notif_lbl.add_theme_font_size_override("font_size", 20)
	_notif_lbl.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	_notif_lbl.visible = false
	add_child(_notif_lbl)

	# Top-right compact utility bar
	var top_btns: HBoxContainer = HBoxContainer.new()
	top_btns.anchor_left = 1.0
	top_btns.anchor_right = 1.0
	top_btns.offset_left = -390
	top_btns.offset_right = -16
	top_btns.offset_top = 14
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 6)
	add_child(top_btns)

	for pair: Array in [
		["MAP", "map"],
		["MISSIONS", "missions"],
		["SKILLS", "upgrades"],
		["SUITS", "suits"],
		["PAUSE", "pause"],
	]:
		var btn: Button = Button.new()
		btn.text = str(pair[0])
		btn.custom_minimum_size = Vector2(68, 40)
		var tag: String = str(pair[1])
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", 0.05, -4.0)
			if tag == "pause":
				pause_pressed.emit()
			else:
				menu_tab_pressed.emit(tag)
		)
		top_btns.add_child(btn)

	# Left-side virtual movement joystick
	_joystick = TouchJoystick.new()
	_joystick.anchor_top = 1.0
	_joystick.anchor_bottom = 1.0
	_joystick.offset_left = 34
	_joystick.offset_top = -226
	_joystick.offset_right = 214
	_joystick.offset_bottom = -46
	_joystick.joystick_changed.connect(func(v: Vector2) -> void:
		if _player != null:
			_player.external_move_input = v
			_player.external_sprint_held = v.length() > 0.9
	)
	add_child(_joystick)

	# Right-side action button cluster (non-overlapping thumb arc)
	_right_cluster = Control.new()
	_right_cluster.anchor_left = 1.0
	_right_cluster.anchor_right = 1.0
	_right_cluster.anchor_top = 1.0
	_right_cluster.anchor_bottom = 1.0
	_right_cluster.offset_left = -360
	_right_cluster.offset_right = -18
	_right_cluster.offset_top = -310
	_right_cluster.offset_bottom = -18
	_right_cluster.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_right_cluster)

	_make_action_btn("SWING", Vector2(212, 168), 104, Color(0.18, 0.92, 1.0), true,
		func() -> void: if _player != null: _player.external_swing_held = true,
		func() -> void: if _player != null: _player.external_swing_held = false)

	_make_action_btn("JUMP", Vector2(106, 198), 86, Color(0.28, 0.96, 0.62), false,
		func() -> void: if _player != null: _player.request_jump(), func() -> void: pass)

	_make_action_btn("ZIP", Vector2(226, 68), 80, Color(0.56, 0.72, 1.0), false,
		func() -> void: if _player != null: _player.request_web_zip(), func() -> void: pass)

	_make_action_btn("HIT", Vector2(118, 102), 82, Color(1.0, 0.42, 0.3), false,
		func() -> void: if _player != null: _player.request_attack(), func() -> void: pass)

	_make_action_btn("DODGE", Vector2(18, 178), 76, Color(1.0, 0.78, 0.24), false,
		func() -> void: if _player != null: _player.request_dodge(), func() -> void: pass)

	_make_action_btn("PULSE", Vector2(26, 78), 76, Color(0.76, 0.38, 1.0), false,
		func() -> void: if _player != null: _player.request_special(), func() -> void: pass)

	_make_action_btn("DIVE", Vector2(138, 12), 68, Color(0.32, 0.85, 0.95), true,
		func() -> void: if _player != null: _player.external_dive_held = true,
		func() -> void: if _player != null: _player.external_dive_held = false)

func _make_action_btn(text_lbl: String, pos: Vector2, btn_size: float, col: Color, is_hold: bool, on_press: Callable, on_release: Callable) -> void:
	var b: TouchActionButton = TouchActionButton.new()
	b.label_text = text_lbl
	b.accent_color = col
	b.hold_mode = is_hold
	b.position = pos
	b.size = Vector2(btn_size, btn_size)
	b.pressed.connect(on_press)
	b.released.connect(on_release)
	_right_cluster.add_child(b)
	_buttons.append(b)

func _connect_signals() -> void:
	GameState.player_stats_changed.connect(_on_stats_changed)
	GameState.mission_updated.connect(_on_mission_updated)
	GameState.boss_hud_updated.connect(_on_boss_updated)
	GameState.notification_requested.connect(_on_notification)
	GameState.hud_visibility_changed.connect(_apply_hud_minimal)
	GameState.touch_layout_changed.connect(func(_s: float, _o: float, _x: float) -> void: _apply_layout())

func _on_stats_changed(hp: float, max_hp: float, focus: float, max_focus: float, combo: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_focus_bar.max_value = max_focus
	_focus_bar.value = focus
	_combo_lbl.text = "%d HIT COMBO" % combo if combo >= 2 else ""

func _on_mission_updated(_id: String, text: String, _prog: float) -> void:
	_obj_lbl.text = text

func _on_boss_updated(active: bool, bname: String, ratio: float, phase: int) -> void:
	_boss_panel.visible = active
	if active:
		_boss_name_lbl.text = "%s — PHASE %d" % [bname, phase]
		_boss_hp_bar.value = ratio

func _on_notification(text: String, duration: float) -> void:
	_notif_lbl.text = text
	_notif_lbl.visible = true
	_notif_timer = duration

func _apply_hud_minimal(minimal: bool) -> void:
	_district_lbl.visible = not minimal
	_speed_lbl.visible = not minimal
	_obj_lbl.visible = not minimal

func _apply_layout() -> void:
	var scale_f: float = clampf(float(GameState.settings.get("touch_button_scale", 1.0)), 0.75, 1.3)
	var opacity: float = clampf(float(GameState.settings.get("touch_opacity", 0.82)), 0.35, 1.0)
	var right_shift: float = float(GameState.settings.get("touch_right_offset_x", 0.0))
	_right_cluster.scale = Vector2(scale_f, scale_f)
	_right_cluster.modulate.a = opacity
	_right_cluster.offset_left = -360.0 + right_shift
	_right_cluster.offset_right = -18.0 + right_shift
	_joystick.modulate.a = opacity

func _gui_input(event: InputEvent) -> void:
	# Allow dragging open screen area to smoothly orbit camera on Android
	if _camera == null:
		return
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed and _camera_touch_index == -1:
			_camera_touch_index = te.index
		elif not te.pressed and te.index == _camera_touch_index:
			_camera_touch_index = -1
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if de.index == _camera_touch_index:
			_camera.rotate_by_delta(de.relative)

func _process(delta: float) -> void:
	if _notif_timer > 0.0:
		_notif_timer -= delta
		if _notif_timer <= 0.0:
			_notif_lbl.visible = false

	if _player != null:
		_district_lbl.text = GameState.current_district
		_speed_lbl.text = "%.0f m/s · %s" % [_player.velocity.length(), _player.movement_state.replace("_", " ").capitalize()]
	if _time_lbl != null:
		var hh: int = int(fposmod(GameState.time_of_day, 24.0))
		var mm: int = int((fposmod(GameState.time_of_day, 24.0) - float(hh)) * 60.0)
		_time_lbl.text = "%02d:%02d · %s (4h=24h)" % [hh, mm, WorldEnvironmentCycle.get_period_label(GameState.time_of_day)]
	if _time_slider != null and not _time_slider.has_focus():
		_time_slider.set_value_no_signal(fposmod(GameState.time_of_day, 24.0))
	var show_controls: bool = not GameState.is_in_cutscene
	if _joystick != null:
		_joystick.visible = show_controls
	if _right_cluster != null:
		_right_cluster.visible = show_controls

	if _marker_active and _camera != null and _camera.camera != null:
		var cam: Camera3D = _camera.camera
		if cam.is_position_behind(_marker_world_pos):
			_marker_label.visible = false
		else:
			var dist: float = _player.global_position.distance_to(_marker_world_pos) if _player != null else 0.0
			var screen_pos: Vector2 = cam.unproject_position(_marker_world_pos + Vector3.UP * 3.5)
			var vp_size: Vector2 = get_viewport_rect().size
			_marker_label.position = Vector2(
				clampf(screen_pos.x - 45.0, 20.0, vp_size.x - 160.0),
				clampf(screen_pos.y - 24.0, 72.0, vp_size.y - 80.0)
			)
			_marker_label.text = "◆ %.0fm" % dist
			_marker_label.visible = true
