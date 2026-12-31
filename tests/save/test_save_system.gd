extends SceneTree

## Headless Godot 4.8 verification test for Save/Load dictionary roundtrip.
## Run via: godot --headless -s res://tests/save/test_save_system.gd

var _ran: bool = false

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true

	var passed: int = 0
	var failed: int = 0

	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		print("SKIP: GameState autoload not present.")
		quit(0)
		return true

	gs.call("reset_for_new_game")
	gs.set("current_chapter", 3)
	gs.set("upgrade_points", 5)
	var saved: Dictionary = gs.call("to_save_dict") as Dictionary
	gs.call("reset_for_new_game")
	gs.call("load_from_save_dict", saved)
	if int(gs.get("current_chapter")) == 3 and int(gs.get("upgrade_points")) == 5:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: Save roundtrip mismatch")

	print("test_save_system: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
	return true
