extends SceneTree
## Godot --headless --path game --script res://test_life.gd

const CityLife := preload("res://life.gd")
const IDS := ["noodle", "repair", "rail", "east", "farm", "core", "below"]
var _failures := 0
var _checks := 0


func _check(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		if _failures <= 10:
			printerr("FAIL  ", message)


func _init() -> void:
	var city := CityLife.new()
	var other := CityLife.new()
	var histogram := {"family": {}, "crop": {}, "shop": {}}
	var combinations: Dictionary = {}
	var heat_changes := 0
	var moved := 0
	var rescued := 0
	for seed_value in range(128):
		city.reset(seed_value)
		_check(city.time_text() == "17:40", "clock origin")
		_check(city.pocket() == "工票 3   备件 1", "inventory origin")
		city.advance(38.0)
		_check(city.snapshot().vars.target >= 62 and city.snapshot().vars.weather_due > 38, "wind turns before 38 s")
		for i in range(180):
			city.advance(1.0)
			if city.shelter_count():
				moved += 1
				city.advance(179.0 - i)
				break
		var result: Dictionary = city.snapshot().vars
		var tuple := Vector3i(result.family, result.crop, result.shop)
		combinations[tuple] = int(combinations.get(tuple, 0)) + 1
		_check(city.shop_state() == Vector3i(result.shop, result.meals, result.shared), "market state")
		_check(city.reunited() == (result.family == CityLife.Family.HOME), "family state")
		for k: String in histogram:
			var state: int = result[k]
			histogram[k][state] = int(histogram[k].get(state, 0)) + 1

		# 同样的天气，改变热水分配会改变收成。
		city.reset(seed_value)
		other.reset(seed_value)
		city.act("core", 0)
		other.act("core", 1)
		_check(city.district_heat("east") > other.district_heat("east"), "heat to east")
		_check(city.district_heat("farm") < other.district_heat("farm"), "heat to farm")
		city.advance(150.0)
		other.advance(150.0)
		if city.snapshot().vars.crop != other.snapshot().vars.crop:
			heat_changes += 1

		# 改变客货优先级，备件能让两车同时进站，信件能改变延期后果。
		city.reset(seed_value)
		other.reset(seed_value)
		city.act("rail", 1)
		other.act("rail", 0)
		city.advance(112.0)
		other.advance(112.0)
		_check(city.snapshot().vars.family == CityLife.Family.STRANDED, "fuel only")
		_check(other.snapshot().vars.family == CityLife.Family.HOME, "passengers")
		_check(city.power >= other.power, "fuel warms")
		_check(city.cold == other.cold, "weather stream independent of priority")
		other.reset(seed_value)
		other.act("rail", 1)
		other.act("repair", 0)
		other.advance(112.0)
		_check(other.snapshot().vars.cargo == CityLife.Cargo.BOTH, "tug frees rail")
		_check(other.snapshot().vars.family == CityLife.Family.HOME, "two cars")
		other.restore(city.snapshot())
		other.act("east", 0)
		var reply_after: float = city.snapshot().vars.reply_due - city.elapsed
		city.advance(reply_after)
		other.advance(reply_after)
		_check(city.snapshot().vars.family == CityLife.Family.SETTLED, "missed letter")
		_check(other.snapshot().vars.family == CityLife.Family.LETTER, "letter delivered")
		if not other.train_here():
			other.act("rail", 0)
			other.advance(124.0)
			_check(other.reunited(), "letter plus next passenger wagon")

		# 同一个坏收成，寄存种子和寄碗都能改变人物命运。
		city.reset(seed_value)
		other.reset(seed_value)
		other.act("farm", 0)
		other.act("noodle", 0)
		other.act("noodle", 0)
		city.advance(192.0)
		other.advance(192.0)
		if city.snapshot().vars.crop == CityLife.Crop.LOST:
			_check(other.snapshot().vars.crop == CityLife.Crop.CELLAR, "seed backup")
			_check(other.snapshot().vars.shop != CityLife.Shop.FOLDED, "soup shared")
			if city.snapshot().vars.shop == CityLife.Shop.FOLDED:
				rescued += 1
	print("128 seeds after 218 s: ", histogram)
	print("Passive outcome combinations: ", combinations)
	print("Shelter used: %d / direct heat impacts: %d / backup+meal rescues: %d" % [moved, heat_changes, rescued])
	_check(heat_changes > 0 and moved > 0 and rescued > 0, "consequences must be reachable")
	for k: String in histogram:
		_check(histogram[k].size() >= 2, "diversity " + k)
	_check(histogram.shop.size() == 3, "all tailor outcomes reachable")

	# 验证大步长、小步长和经过 JSON 存档后继续运行的一致性。
	city.reset(767867756758522131)
	city.act("core", 1)
	city.act("noodle", 0)
	city.act("repair", 0)
	city.advance(65.25)
	other.restore(JSON.parse_string(JSON.stringify(city.snapshot())))
	city.advance(1200.75)
	for i in range(4803):
		other.advance(0.25)
	_check(city.snapshot() == other.snapshot(), "deterministic save and time slicing")
	city.reset(12345)
	other.reset(12345)
	city.advance(60.0)
	for i in range(3600):
		other.advance(1.0 / 60.0)
	_check(other.snapshot().vars == city.snapshot().vars, "60 Hz integration")
	_check(other.snapshot().rng == city.snapshot().rng, "event random stream independent of frame rate")
	var legacy := city.snapshot()
	legacy["news"] = ["old save"]
	other.restore(legacy)
	_check(other.snapshot() == city.snapshot() and not other.snapshot().has("news"), "old save discards unused messages")
	var saved := city.snapshot()
	city.act("noodle", -1)
	city.act("unknown", 0)
	city.advance(-1)
	_check(city.snapshot() == saved, "bad input cannot mutate")
	city.act("repair", 0)
	city.act("farm", 1)
	_check(city.snapshot().vars.curtain_until == 0, "no parts, no effect")
	city.reset(4875)
	for i in range(1800):
		var id: String = IDS[i % IDS.size()]
		var menu := city.dialogue(id)
		_check(not menu.text.is_empty() and not city.name_of(id).is_empty(), "dialogue")
		_check(menu.choices.size() in [1, 2], "choice count")
		_check(not city.act(id, i % menu.choices.size()).is_empty(), "outcome")
		city.advance(8.5)
		var values: Dictionary = city.snapshot().vars
		_check(values.tickets >= 0 and values.parts >= 0, "inventory remains positive")
		_check(city.cold >= 0 and city.cold <= 1 and city.power >= 0 and city.power <= 1, "bounds")
		_check(values.weather_due > values.t and values.rail_due > values.t, "active weather and train schedules")
	city.reset(123)
	city.advance(4320.0)
	_check(city.time_text() == "17:40", "full-day wrap")
	print("Life tests: %d checks / %d failures." % [_checks, _failures])
	quit(1 if _failures else 0)
