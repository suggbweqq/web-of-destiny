extends SceneTree

## Headless Godot 4.8 verification test for Campaign Data, Upgrades, and Suit Catalog.
## Run via: godot --headless -s res://tests/gameplay/test_combat_and_missions.gd

var _ran: bool = false

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true

	var passed: int = 0
	var failed: int = 0

	var order: Array[String] = CampaignData.get_mission_order()
	var missions: Dictionary = CampaignData.get_missions()
	var all_ok: bool = order.size() == 15
	for mid: String in order:
		if not missions.has(mid):
			all_ok = false
			push_error("Missing mission: %s" % mid)
	if all_ok:
		passed += 1
	else:
		failed += 1

	var upgrades: Dictionary = UpgradeCatalog.get_all_upgrades()
	if upgrades.size() == 12:
		passed += 1
	else:
		failed += 1
		push_error("Expected 12 upgrades, got %d" % upgrades.size())

	var suits: Array[String] = SuitCatalog.get_suit_ids()
	if suits.size() == 6:
		passed += 1
	else:
		failed += 1
		push_error("Expected 6 suits, got %d" % suits.size())

	print("test_combat_and_missions: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
	return true
