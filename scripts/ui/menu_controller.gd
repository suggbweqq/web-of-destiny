class_name MenuController
extends CanvasLayer

## Handles all in-game overlays & interactive menus:
## Pause, Settings, Missions & Side Trials, Upgrade Skill Tree,
## Suit Customizer (with live 3D rotating preview!), City Map,
## Dialogue Box, Chapter Banner, Mission Complete, and Game Over.

signal restart_mission_requested
signal start_trial_requested(trial_id: String)
signal return_to_main_menu_requested
signal continue_after_mission_requested

var _backdrop: ColorRect
var _panel_host: Control
var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_queue: Array = []
var _banner_panel: PanelContainer
var _banner_label: Label
var _banner_timer: float = 0.0
var _preview_model: PlayerModel

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_root_overlays()
	_connect_signals()

func _connect_signals() -> void:
	GameState.dialogue_requested.connect(_start_dialogue)
	GameState.chapter_changed.connect(_show_chapter_banner)

func _build_root_overlays() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.04, 0.09, 0.72)
	_backdrop.visible = false
	add_child(_backdrop)

	_panel_host = Control.new()
	_panel_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_host.visible = false
	add_child(_panel_host)

	# Dialogue box positioned cleanly near bottom center
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.16
	_dialogue_panel.anchor_right = 0.84
	_dialogue_panel.anchor_top = 0.66
	_dialogue_panel.anchor_bottom = 0.88
	_dialogue_panel.visible = false
	var dv: VBoxContainer = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	_dialogue_speaker = Label.new()
	_dialogue_speaker.add_theme_font_size_override("font_size", 18)
	_dialogue_speaker.add_theme_color_override("font_color", Color(0.28, 0.94, 1.0))
	dv.add_child(_dialogue_speaker)
	_dialogue_text = Label.new()
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_text.add_theme_font_size_override("font_size", 17)
	dv.add_child(_dialogue_text)
	var next_btn: Button = Button.new()
	next_btn.text = "TAP TO CONTINUE ▸"
	next_btn.custom_minimum_size = Vector2(210, 46)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	next_btn.pressed.connect(_advance_dialogue)
	dv.add_child(next_btn)
	_dialogue_panel.add_child(dv)
	add_child(_dialogue_panel)

	# Chapter banner at top center
	_banner_panel = PanelContainer.new()
	_banner_panel.anchor_left = 0.22
	_banner_panel.anchor_right = 0.78
	_banner_panel.offset_top = 150
	_banner_panel.offset_bottom = 212
	_banner_panel.visible = false
	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 24)
	_banner_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_banner_panel.add_child(_banner_label)
	add_child(_banner_panel)

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	if _preview_model != null and is_instance_valid(_preview_model):
		_preview_model.rotation.y += delta * 0.9

func close_all_menus() -> void:
	_clear_panel_host()
	_backdrop.visible = false
	_panel_host.visible = false
	GameState.set_paused(false)

func _clear_panel_host() -> void:
	_preview_model = null
	for c: Node in _panel_host.get_children():
		c.queue_free()

func _open_modal(title: String) -> VBoxContainer:
	GameState.set_paused(true)
	_clear_panel_host()
	_backdrop.visible = true
	_panel_host.visible = true

	var panel: PanelContainer = PanelContainer.new()
	panel.anchor_left = 0.1
	panel.anchor_right = 0.9
	panel.anchor_top = 0.08
	panel.anchor_bottom = 0.92
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.15, 0.96)
	style.border_color = Color(0.22, 0.84, 1.0, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	_panel_host.add_child(panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	var header: HBoxContainer = HBoxContainer.new()
	var t_lbl: Label = Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 24)
	t_lbl.add_theme_color_override("font_color", Color(0.32, 0.94, 1.0))
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(t_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(96, 40)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", 0.04, -4.0)
		close_all_menus()
	)
	header.add_child(close_btn)
	root_v.add_child(header)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	return body

func show_pause_menu() -> void:
	var body: VBoxContainer = _open_modal("PAUSED")
	for entry: Array in [
		["Resume Game", func() -> void: close_all_menus()],
		["Missions & Trials", func() -> void: show_missions_menu()],
		["Upgrades & Skill Tree", func() -> void: show_upgrades_menu()],
		["Suits & Customization", func() -> void: show_suits_menu()],
		["City Map", func() -> void: show_map_menu()],
		["Settings", func() -> void: show_settings_menu()],
		["Restart Current Mission", func() -> void:
			close_all_menus()
			restart_mission_requested.emit()],
		["Save Progress", func() -> void:
			var ok: bool = SaveManager.save_game()
			GameState.notification_requested.emit("Progress Saved!" if ok else "Save Failed!", 2.0)
			close_all_menus()],
		["Return to Main Menu", func() -> void:
			close_all_menus()
			return_to_main_menu_requested.emit()],
	]:
		var btn: Button = Button.new()
		btn.text = str(entry[0])
		btn.custom_minimum_size = Vector2(0, 48)
		btn.pressed.connect(entry[1] as Callable)
		body.add_child(btn)

func show_settings_menu() -> void:
	var body: VBoxContainer = _open_modal("SETTINGS")

	# Graphics preset buttons (Low / Medium / High with live active highlight)
	var cur_preset: String = str(GameState.settings.get("graphics_preset", "medium"))
	var preset_meta: Dictionary = GraphicsManager.get_preset_data()
	var gfx_lbl: Label = Label.new()
	gfx_lbl.text = "Graphics Quality: %s" % str(preset_meta.get("label", cur_preset.to_upper()))
	gfx_lbl.add_theme_color_override("font_color", Color(0.35, 0.94, 1.0))
	body.add_child(gfx_lbl)
	var gfx_row: HBoxContainer = HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 8)
	for p: String in ["low", "medium", "high"]:
		var b: Button = Button.new()
		b.text = ("[✓] " if p == cur_preset else "") + p.to_upper()
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var preset_key: String = p
		b.pressed.connect(func() -> void:
			GraphicsManager.select_preset(preset_key)
			SaveManager.save_game()
			show_settings_menu()
		)
		gfx_row.add_child(b)
	body.add_child(gfx_row)

	var gfx_hint: Label = Label.new()
	gfx_hint.text = "Low = 30 FPS + No Shadows + Lower Res (best for budget phones) · Medium = Balanced · High = Max Distance + Shadows"
	gfx_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gfx_hint.add_theme_font_size_override("font_size", 13)
	gfx_hint.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	body.add_child(gfx_hint)

	# FPS cap
	var fps_row: HBoxContainer = HBoxContainer.new()
	var fl: Label = Label.new()
	fl.text = "Target FPS: %d" % int(GameState.settings.get("target_fps", 60))
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_row.add_child(fl)
	for f: int in [30, 60, 90]:
		var fb: Button = Button.new()
		fb.text = "%d" % f
		var fps_val: int = f
		fb.pressed.connect(func() -> void:
			GameState.apply_setting("target_fps", fps_val)
			show_settings_menu()
		)
		fps_row.add_child(fb)
	body.add_child(fps_row)

	_add_slider(body, "Resolution Scale", "resolution_scale", 0.5, 1.0, 0.05)
	_add_slider(body, "Camera Sensitivity", "camera_sensitivity", 0.4, 2.2, 0.1)
	_add_slider(body, "Touch Button Scale", "touch_button_scale", 0.75, 1.3, 0.05)
	_add_slider(body, "Touch HUD Opacity", "touch_opacity", 0.35, 1.0, 0.05)
	_add_slider(body, "Touch Cluster Offset X", "touch_right_offset_x", -100.0, 12.0, 4.0)
	_add_slider(body, "Master Volume", "master_volume", 0.0, 1.0, 0.05)
	_add_slider(body, "Music Volume", "music_volume", 0.0, 1.0, 0.05)
	_add_slider(body, "SFX Volume", "sfx_volume", 0.0, 1.0, 0.05)
	_add_slider(body, "Ambience Volume", "ambience_volume", 0.0, 1.0, 0.05)
	_add_slider(body, "Dialogue Volume", "dialogue_volume", 0.0, 1.0, 0.05)

	_add_toggle(body, "Minimal HUD (Hide Non-Essential Labels)", "hud_minimal")
	_add_toggle(body, "Invert Camera Y", "invert_y")
	_add_toggle(body, "Show Web Physics Debug Vectors", "debug_web_vectors")
	_add_toggle(body, "Dynamic Day/Night Cycle", "auto_day_night")

func _add_slider(parent: VBoxContainer, label_txt: String, key: String, min_v: float, max_v: float, step_v: float) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var lbl: Label = Label.new()
	var cur: float = float(GameState.settings.get(key, min_v))
	lbl.text = "%s (%.2f)" % [label_txt, cur]
	lbl.custom_minimum_size = Vector2(260, 0)
	row.add_child(lbl)
	var sl: HSlider = HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = cur
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(v: float) -> void:
		lbl.text = "%s (%.2f)" % [label_txt, v]
		GameState.apply_setting(key, v)
	)
	row.add_child(sl)
	parent.add_child(row)

func _add_toggle(parent: VBoxContainer, label_txt: String, key: String) -> void:
	var cb: CheckButton = CheckButton.new()
	cb.text = label_txt
	cb.button_pressed = bool(GameState.settings.get(key, false))
	cb.toggled.connect(func(v: bool) -> void:
		GameState.apply_setting(key, v)
		SaveManager.save_game()
	)
	parent.add_child(cb)

func show_upgrades_menu() -> void:
	var body: VBoxContainer = _open_modal("SKILL TREE  ·  Upgrade Points: %d" % GameState.upgrade_points)
	var all_u: Dictionary = UpgradeCatalog.get_all_upgrades()
	for cat: String in UpgradeCatalog.get_categories():
		var head: Label = Label.new()
		head.text = "%s ABILITIES" % cat.to_upper()
		head.add_theme_font_size_override("font_size", 18)
		head.add_theme_color_override("font_color", Color(1.0, 0.84, 0.3))
		body.add_child(head)

		for uid: String in UpgradeCatalog.get_ids_by_category(cat):
			var def: Dictionary = all_u[uid] as Dictionary
			var unlocked: bool = GameState.has_upgrade(uid)
			var can_buy: bool = GameState.can_unlock_upgrade(uid)
			var row: HBoxContainer = HBoxContainer.new()
			var info: Label = Label.new()
			info.text = "%s — %s (Cost: %d UP, Ch.%d)" % [str(def["name"]), str(def["description"]), int(def["cost"]), int(def["min_chapter"])]
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(130, 42)
			btn.text = "UNLOCKED" if unlocked else ("UNLOCK" if can_buy else "LOCKED")
			btn.disabled = unlocked or not can_buy
			var upgrade_id: String = uid
			btn.pressed.connect(func() -> void:
				if GameState.unlock_upgrade(upgrade_id):
					AudioManager.play_sfx("ui_confirm", 0.04, -2.0)
					show_upgrades_menu()
			)
			row.add_child(btn)
			body.add_child(row)

func show_suits_menu() -> void:
	var body: VBoxContainer = _open_modal("SUIT LOCKER & 3D PREVIEW")

	# Live rotating 3D preview viewport using the real PlayerModel
	var vp_container: SubViewportContainer = SubViewportContainer.new()
	vp_container.custom_minimum_size = Vector2(0, 210)
	vp_container.stretch = true
	var svp: SubViewport = SubViewport.new()
	svp.own_world_3d = true
	svp.size = Vector2i(420, 210)
	svp.transparent_bg = false
	var cam: Camera3D = Camera3D.new()
	cam.look_at_from_position(Vector3(0.0, 1.35, 3.6), Vector3(0.0, 1.05, 0.0), Vector3.UP)
	svp.add_child(cam)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-28.0, 32.0, 0.0)
	light.light_energy = 1.6
	svp.add_child(light)
	_preview_model = PlayerModel.new()
	svp.add_child(_preview_model)
	vp_container.add_child(svp)
	body.add_child(vp_container)

	for sid: String in SuitCatalog.get_suit_ids():
		var s: Dictionary = SuitCatalog.get_suit(sid)
		var unlocked: bool = GameState.unlocked_suits.has(sid)
		var equipped: bool = GameState.selected_suit == sid
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = Label.new()
		lbl.text = "%s — %s (%s)" % [str(s["name"]), str(s["description"]), str(s["unlock_hint"])]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(130, 42)
		btn.text = "EQUIPPED" if equipped else ("EQUIP" if unlocked else "LOCKED")
		btn.disabled = equipped or not unlocked
		var suit_id: String = sid
		btn.pressed.connect(func() -> void:
			if GameState.select_suit(suit_id):
				AudioManager.play_sfx("ui_confirm", 0.04, -2.0)
				if _preview_model != null:
					_preview_model.apply_suit(suit_id)
				show_suits_menu()
		)
		row.add_child(btn)
		body.add_child(row)

func show_missions_menu() -> void:
	var body: VBoxContainer = _open_modal("MISSIONS  ·  Shards %d/%d  ·  Secrets %d/%d" % [
		GameState.collected_shards.size(), GameState.total_shards,
		GameState.discovered_areas.size(), GameState.total_secret_areas
	])
	var ms: Dictionary = CampaignData.get_missions()
	for mid: String in CampaignData.get_mission_order():
		var m: Dictionary = ms[mid] as Dictionary
		var done: bool = GameState.completed_missions.has(mid)
		var active: bool = GameState.current_mission_id == mid and not GameState.campaign_finished
		var status: String = "[DONE]" if done else ("[ACTIVE]" if active else "[LOCKED]")
		var lbl: Label = Label.new()
		lbl.text = "%s Ch.%d · %s — %s" % [status, int(m["chapter"]), str(m["title"]), str(m["summary"])]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", Color(0.32, 0.96, 0.65) if done else (Color(0.32, 0.92, 1.0) if active else Color(0.7, 0.76, 0.85)))
		body.add_child(lbl)

	var t_head: Label = Label.new()
	t_head.text = "SIDE ACTIVITIES — SWING TIME TRIALS"
	t_head.add_theme_font_size_override("font_size", 18)
	t_head.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	body.add_child(t_head)

	for t: Dictionary in CampaignData.get_time_trial_courses():
		var tid: String = str(t["id"])
		var row: HBoxContainer = HBoxContainer.new()
		var best: String = "%.1fs" % float(GameState.best_time_trials[tid]) if GameState.best_time_trials.has(tid) else "--"
		var l: Label = Label.new()
		l.text = "%s (Par %.0fs · Best %s)" % [str(t["name"]), float(t["par_time"]), best]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var sb: Button = Button.new()
		sb.text = "START"
		sb.custom_minimum_size = Vector2(110, 40)
		sb.pressed.connect(func() -> void:
			close_all_menus()
			start_trial_requested.emit(tid)
		)
		row.add_child(sb)
		body.add_child(row)

func show_map_menu() -> void:
	var body: VBoxContainer = _open_modal("HELIOS BAY MAP  ·  Current: %s" % GameState.current_district)
	var p: Vector3 = GameState.player_world_position
	var legend: Label = Label.new()
	legend.text = "Player Pos: (%.0f, %.0f, %.0f)\nBlue=Downtown · Tan=Harborview · Amber=Foundry · Green=Verdant Park · Purple=Underground Lab" % [p.x, p.y, p.z]
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(legend)

	var map_box: Control = Control.new()
	map_box.custom_minimum_size = Vector2(0, 320)
	map_box.draw.connect(func() -> void:
		var s: Vector2 = map_box.size
		map_box.draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.1, 0.16, 1.0))
		var map_pos := func(wx: float, wz: float) -> Vector2:
			return Vector2(
				clampf((wx + 210.0) / 420.0, 0.04, 0.96) * s.x,
				clampf((wz + 145.0) / 315.0, 0.04, 0.96) * s.y
			)
		# District rectangles
		map_box.draw_rect(Rect2(map_pos.call(-68, -140), Vector2(136 / 420.0 * s.x, 198 / 315.0 * s.y)), Color(0.16, 0.36, 0.62, 0.72))
		map_box.draw_rect(Rect2(map_pos.call(68, -140), Vector2(140 / 420.0 * s.x, 220 / 315.0 * s.y)), Color(0.56, 0.42, 0.3, 0.68))
		map_box.draw_rect(Rect2(map_pos.call(-210, -140), Vector2(142 / 420.0 * s.x, 220 / 315.0 * s.y)), Color(0.58, 0.36, 0.16, 0.68))
		map_box.draw_rect(Rect2(map_pos.call(-90, 58), Vector2(180 / 420.0 * s.x, 110 / 315.0 * s.y)), Color(0.16, 0.52, 0.24, 0.72))
		# Lab & Spire markers
		map_box.draw_circle(map_pos.call(-118, -52), 7.0, Color(0.72, 0.38, 1.0))
		map_box.draw_circle(map_pos.call(0, -78), 7.0, Color(1.0, 0.85, 0.22))
		# Player dot
		map_box.draw_circle(map_pos.call(p.x, p.z), 8.0, Color(0.24, 0.98, 1.0))
		map_box.draw_arc(map_pos.call(p.x, p.z), 12.0, 0.0, TAU, 20, Color(1, 1, 1), 2.0)
	)
	body.add_child(map_box)

func show_mission_complete(title: String, rewards: Dictionary, is_campaign_end: bool) -> void:
	var body: VBoxContainer = _open_modal("CAMPAIGN COMPLETE!" if is_campaign_end else "MISSION COMPLETE")
	var msg: Label = Label.new()
	msg.text = "%s\n\nReward: +%d Upgrade Points" % [title, int(rewards.get("upgrade_points", 1))]
	if str(rewards.get("suit", "")) != "":
		msg.text += "\nUnlocked New Suit: %s" % str(SuitCatalog.get_suit(str(rewards["suit"]))["name"])
	if is_campaign_end:
		msg.text += "\n\nHelios Bay is safe thanks to Vesper. Post-game exploration and side challenges are now unlocked!"
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 20)
	body.add_child(msg)

	var btn: Button = Button.new()
	btn.text = "EXPLORE HELIOS BAY" if is_campaign_end else "CONTINUE STORY"
	btn.custom_minimum_size = Vector2(0, 52)
	btn.pressed.connect(func() -> void:
		close_all_menus()
		continue_after_mission_requested.emit()
	)
	body.add_child(btn)

func show_game_over() -> void:
	var body: VBoxContainer = _open_modal("DOWNED IN HELIOS BAY")
	var lbl: Label = Label.new()
	lbl.text = "Recover at your last checkpoint and jump back into the fight."
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(lbl)
	var retry: Button = Button.new()
	retry.text = "RETRY CHECKPOINT"
	retry.custom_minimum_size = Vector2(0, 50)
	retry.pressed.connect(func() -> void:
		close_all_menus()
		restart_mission_requested.emit()
	)
	body.add_child(retry)
	var mm: Button = Button.new()
	mm.text = "MAIN MENU"
	mm.custom_minimum_size = Vector2(0, 46)
	mm.pressed.connect(func() -> void:
		close_all_menus()
		return_to_main_menu_requested.emit()
	)
	body.add_child(mm)

func _start_dialogue(lines: Array) -> void:
	_dialogue_queue = lines.duplicate(true)
	if _dialogue_queue.is_empty():
		GameState.dialogue_finished.emit()
		return
	GameState.is_in_cutscene = true
	_show_next_dialogue_line()

func _show_next_dialogue_line() -> void:
	if _dialogue_queue.is_empty():
		_dialogue_panel.visible = false
		GameState.is_in_cutscene = false
		GameState.dialogue_finished.emit()
		return
	var line: Dictionary = _dialogue_queue.pop_front() as Dictionary
	_dialogue_speaker.text = str(line.get("speaker", "Comms"))
	_dialogue_text.text = str(line.get("text", ""))
	_dialogue_panel.visible = true
	AudioManager.play_dialogue_blip(1.15 if _dialogue_speaker.text == "Maya Lin" else 0.92)

func _advance_dialogue() -> void:
	_show_next_dialogue_line()

func _show_chapter_banner(_ch: int, title: String) -> void:
	_banner_label.text = title
	_banner_panel.visible = true
	_banner_timer = 3.2
