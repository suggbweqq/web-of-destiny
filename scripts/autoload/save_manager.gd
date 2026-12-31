extends Node

## Atomic, corruption-resistant local JSON save manager with backup fallback.

const SAVE_PATH: String = "user://web_of_destiny_save.json"
const SAVE_TEMP_PATH: String = "user://web_of_destiny_save.tmp"
const SAVE_BACKUP_PATH: String = "user://web_of_destiny_save.bak"

signal save_completed(ok: bool)
signal load_completed(ok: bool)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Load only settings eagerly on boot so audio/graphics match user prefs
	var existing: Dictionary = _read_json_safe(SAVE_PATH)
	if existing.is_empty():
		existing = _read_json_safe(SAVE_BACKUP_PATH)
	if not existing.is_empty() and existing.has("settings") and existing["settings"] is Dictionary:
		var saved_settings: Dictionary = existing["settings"] as Dictionary
		for k: Variant in saved_settings.keys():
			GameState.settings[str(k)] = saved_settings[k]

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_BACKUP_PATH)

func save_game() -> bool:
	var payload: Dictionary = GameState.to_save_dict()
	payload["saved_at_unix"] = int(Time.get_unix_time_from_system())
	var json_text: String = JSON.stringify(payload, "\t")
	var tmp_file: FileAccess = FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if tmp_file == null:
		save_completed.emit(false)
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	# Verify temp file reads back cleanly before rotating
	var verify: Dictionary = _read_json_safe(SAVE_TEMP_PATH)
	if verify.is_empty() or not verify.has("version"):
		save_completed.emit(false)
		return false

	# Keep previous known-good save as backup
	if FileAccess.file_exists(SAVE_PATH):
		var old_bytes: PackedByteArray = FileAccess.get_file_as_bytes(SAVE_PATH)
		if old_bytes.size() > 0:
			var bak: FileAccess = FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
			if bak != null:
				bak.store_buffer(old_bytes)
				bak.flush()
				bak.close()

	var final_bytes: PackedByteArray = FileAccess.get_file_as_bytes(SAVE_TEMP_PATH)
	var out: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if out == null:
		save_completed.emit(false)
		return false
	out.store_buffer(final_bytes)
	out.flush()
	out.close()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_TEMP_PATH))
	save_completed.emit(true)
	return true

func load_game() -> bool:
	var data: Dictionary = _read_json_safe(SAVE_PATH)
	if data.is_empty() or not _is_valid_save(data):
		data = _read_json_safe(SAVE_BACKUP_PATH)
	if data.is_empty() or not _is_valid_save(data):
		load_completed.emit(false)
		return false
	GameState.load_from_save_dict(data)
	load_completed.emit(true)
	return true

func delete_save() -> void:
	for p: String in [SAVE_PATH, SAVE_TEMP_PATH, SAVE_BACKUP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _is_valid_save(data: Dictionary) -> bool:
	if not data.has("version"):
		return false
	if not data.has("current_chapter"):
		return false
	return true

func _read_json_safe(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {}
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		return {}
	if json.data is Dictionary:
		return json.data as Dictionary
	return {}

func _notification(what: int) -> void:
	# Auto-save when Android pauses/backgrounds the app
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if has_save() or not GameState.completed_missions.is_empty() or GameState.web_unlocked:
			save_game()
