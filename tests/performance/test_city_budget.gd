extends SceneTree

## Headless Godot 4.8 verification test for City district & collectible budget.
## Run via: godot --headless -s res://tests/performance/test_city_budget.gd

var _ran: bool = false

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true

	var passed: int = 0
	var failed: int = 0

	var city: CityGenerator = CityGenerator.new()
	city.build_city()
	if city.building_count > 30 and city.shard_positions.size() == 12 and city.secret_areas.size() == 4:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: city budget unexpected count=%d shards=%d secrets=%d" % [city.building_count, city.shard_positions.size(), city.secret_areas.size()])

	city.free()
	print("test_city_budget: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
	return true
