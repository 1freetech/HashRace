extends SceneTree

# Display units (v0.214): MENU > UNITS switches between metric (km, km/h,
# C, hectares) and imperial (miles, mph, F, acres). Only the text changes;
# the game's own values stay in km, C and acres.

const Units = preload("res://systems/units.gd")
const Vehicles = preload("res://systems/vehicles.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("UNITS FAIL: " + message)
	quit(1)

func _run() -> void:
	# Conversions.
	Units.set_imperial(false, false)
	if Units.distance(160.9344) != "161 km" or Units.speed(100.0) != "100 km/h" or Units.per_distance(1.0) != "$1.00/km":
		_fail("metric text: %s %s %s" % [Units.distance(160.9344), Units.speed(100.0), Units.per_distance(1.0)])
		return
	if Units.temperature(20.0) != "20 C" or Units.land(10.0) != "4.0 ha" or Units.land_unit() != "hectare":
		_fail("metric temp/land: %s %s" % [Units.temperature(20.0), Units.land(10.0)])
		return
	Units.set_imperial(true, false)
	if Units.distance(160.9344) != "100 mi" or Units.speed(160.9344) != "100 mph" or Units.per_distance(1.0) != "$1.61/mi":
		_fail("imperial text: %s %s %s" % [Units.distance(160.9344), Units.speed(160.9344), Units.per_distance(1.0)])
		return
	if Units.temperature(20.0) != "68 F" or Units.temperature(-40.0) != "-40 F" or Units.land(10.0) != "10.0 acres" or Units.land_unit() != "acre":
		_fail("imperial temp/land: %s %s" % [Units.temperature(20.0), Units.land(10.0)])
		return
	# A price per acre reads per hectare in metric (about 2.47x).
	Units.set_imperial(false, false)
	if absf(Units.per_land(1000.0) - 2471.05) > 0.5:
		_fail("per hectare price: %f" % Units.per_land(1000.0))
		return

	# Every vehicle has a top speed, rising with its pace.
	var last := 0.0
	for kind in Vehicles.ORDER:
		var top := Vehicles.top_kmh(String(kind))
		if top <= last:
			_fail("%s top speed %.0f is not above the last" % [kind, top])
			return
		last = top

	# In the game.
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(10):
		await process_frame

	# The MENU drawer has a UNITS button that flips the setting.
	world.call("units_set_imperial", false, false)
	var drawer: Control = world.get("drawer_panel")
	var button: Button = null
	for child in drawer.get_children():
		if child is Button and String((child as Button).text).begins_with("UNITS"):
			button = child
	if button == null or button.text != "UNITS: METRIC":
		_fail("no UNITS button in the MENU drawer")
		return
	for child in drawer.get_children():
		# Buttons may share a row (half width) but never cover each other.
		if child is Button and child != button and Rect2((child as Button).position, (child as Button).size).grow(-1.0).intersects(Rect2(button.position, button.size).grow(-1.0)):
			_fail("UNITS overlaps %s" % (child as Button).text)
			return
		if child is Button and (child as Button).position.y + 36.0 > drawer.size.y:
			_fail("%s falls off the drawer" % (child as Button).text)
			return

	# The dealer: km/h and $/km, then mph and $/mi.
	world.call("open_vehicle_shop")
	var shop: Node = world.get("vehicle_shop")
	var metric_text := _all_text(shop)
	if not metric_text.contains("km/h") or not metric_text.contains("/km") or metric_text.contains("mph"):
		_fail("metric dealer text")
		return
	world.call("units_set_imperial", true, false)
	if button.text != "UNITS: IMPERIAL":
		_fail("button does not show IMPERIAL: %s" % button.text)
		return
	world.call("open_vehicle_shop")
	await process_frame
	var imp_text := _all_text(shop)
	if not imp_text.contains("mph") or not imp_text.contains("/mi") or imp_text.contains("km/h"):
		_fail("imperial dealer text")
		return
	Units.set_imperial(false, false)
	world.call("_units_refresh")
	if button.text != "UNITS: METRIC":
		_fail("button did not flip back")
		return
	print("UNITS PASS")
	quit(0)

func _all_text(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	for c in n.get_children():
		out += _all_text(c)
	return out
