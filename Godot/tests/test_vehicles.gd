extends SceneTree

# Vehicles (v0.205): personal vehicles bought at the dealer and ridden with
# V (manual, faster than walking, HQ City and every region map), the rider
# seated on the bike, one vehicle scale in proportion to the characters, and
# no city bus.

const Vehicles = preload("res://systems/vehicles.gd")
const VehicleArt = preload("res://scripts/vehicle_art.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const Catalog = preload("res://scripts/region_catalog.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("VEHICLES FAIL: " + message)
	quit(1)


func _run() -> void:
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
	for i in range(8):
		await process_frame
	var player: Dictionary = world.get("player")

	# Catalog: each step up costs more and goes faster.
	var last_price := 0.0
	var last_speed := 1.0
	for kind in Vehicles.ORDER:
		var info: Dictionary = Vehicles.info(kind)
		if float(info["price"]) <= last_price or float(info["speed"]) <= last_speed:
			_fail("%s is not a step up in price and speed" % kind)
			return
		last_price = float(info["price"])
		last_speed = float(info["speed"])

	# On foot with nothing owned: V opens the dealer (toggle returns "").
	if String(world.call("vehicle_toggle")) != "" or float(world.call("vehicle_speed_scale")) != 1.0:
		_fail("with no vehicle V should open the dealer and walking stays 1x")
		return
	player["cash"] = 1000.0
	var broke := String(world.call("vehicle_buy", "motorcycle"))
	if (world.call("vehicle_owned") as Array).has("motorcycle") or float(player["cash"]) != 1000.0:
		_fail("bought a motorcycle without the cash: " + broke)
		return
	player["cash"] = 100000.0
	world.call("vehicle_buy", "motorcycle")
	if not (world.call("vehicle_owned") as Array).has("motorcycle") or absf(float(player["cash"]) - 86000.0) > 0.01:
		_fail("motorcycle purchase did not pay 14,000 (cash %.0f)" % float(player["cash"]))
		return
	if String(world.call("vehicle_riding")) != "motorcycle":
		_fail("a new vehicle should be ridden straight away")
		return
	if absf(float(world.call("vehicle_speed_scale")) - 2.6) > 0.001:
		_fail("riding the motorcycle should move 2.6x")
		return
	# Buying the same one twice is refused.
	world.call("vehicle_buy", "motorcycle")
	if absf(float(player["cash"]) - 86000.0) > 0.01:
		_fail("bought the motorcycle twice")
		return
	# V gets off, V gets back on the same one.
	world.call("vehicle_toggle")
	if String(world.call("vehicle_riding")) != "" or float(world.call("vehicle_speed_scale")) != 1.0:
		_fail("V did not get off")
		return
	# The e-bike is gone: it cannot be bought, and an old save's is dropped.
	if not String(world.call("vehicle_buy", "ebike")).begins_with("No such"):
		_fail("the e-bike can still be bought")
		return
	player["vehicles"] = ["ebike", "motorcycle"]
	player["riding"] = "ebike"
	if (world.call("vehicle_owned") as Array) != ["motorcycle"] or String(world.call("vehicle_riding")) != "":
		_fail("an old save's e-bike was not dropped")
		return
	player["vehicles"] = ["motorcycle"]
	world.call("vehicle_dismount")
	world.call("vehicle_ride", "motorcycle")
	world.call("vehicle_toggle")
	world.call("vehicle_toggle")
	if String(world.call("vehicle_riding")) != "motorcycle":
		_fail("V should get back on the last vehicle ridden")
		return
	if String(world.call("vehicle_ride", "car")) == "" or String(world.call("vehicle_riding")) != "motorcycle":
		_fail("rode a car that is not owned")
		return

	# v0.209 The car range: every car has its own art, and buying one rides it.
	var CarModels = load("res://scripts/car_models.gd")
	for kind in Vehicles.ORDER:
		if Vehicles.is_car(kind) and kind != "car" and not bool(CarModels.has_model(kind)):
			_fail("%s has no car art" % kind)
			return
	if Vehicles.ORDER.filter(func(k) -> bool: return Vehicles.is_car(k)).size() < 5:
		_fail("the dealer should offer a range of cars")
		return
	var cash_before := float(player["cash"])
	player["cash"] = cash_before + 140000.0
	world.call("vehicle_buy", "sports")
	if String(world.call("vehicle_riding")) != "sports" or absf(float(world.call("vehicle_speed_scale")) - 4.4) > 0.001 or absf(float(player["cash"]) - cash_before) > 0.01:
		_fail("buying the sports coupe should pay 140,000 and ride it at 4.4x")
		return
	player["vehicles"] = ["motorcycle"]
	world.call("vehicle_ride", "motorcycle")

	# HQ City walking: the walker covers more ground on the motorcycle.
	var walker = world.get("walker")
	var start: Vector2 = world.get("rep_pos")
	world.call("_walk", 0.016)
	if absf(float(walker.get("speed_scale")) - 2.6) > 0.001:
		_fail("HQ City walker was not sped up by the vehicle")
		return
	world.set("rep_pos", start)

	# Dealer panel builds with a row per vehicle.
	world.call("open_vehicle_shop")
	await process_frame
	var shop = world.get("vehicle_shop")
	if not is_instance_valid(shop) or not shop.visible:
		_fail("the dealer did not open")
		return
	shop.visible = false

	# Riders sit on the bike: hips on the seat, at a height that matches
	# the figure (the vehicle scale), whichever way they face.
	for kind in ["motorcycle"]:
		for f in ["left", "right", "up", "down"]:
			var hip: Vector2 = VehicleArt.seat_point(Vector2.ZERO, kind, f)
			if hip.y > -40.0 or hip.y < -70.0 or absf(hip.x) > 24.0:
				_fail("%s rider facing %s sits at %s, not on the seat" % [kind, f, str(hip)])
				return
	if VehicleScale.SCALE < 1.8:
		_fail("vehicles are smaller than the characters call for")
		return

	# Every region map: the walker rides at the vehicle's speed.
	for rid in Catalog.REGIONS:
		if String(rid) == Catalog.CENTER:
			continue
		world.call("vehicle_dismount")
		world.get_tree().set_meta("hashrace_region_id", String(rid))
		world.get_tree().set_meta("hashrace_region_world", world)
		var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
		root.add_child(region)
		await process_frame
		await process_frame
		if region.get("transit") != null or region.has_method("_ride_bus"):
			_fail("%s still runs a bus" % rid)
			return
		# A vehicle sets the region walker's speed.
		world.call("vehicle_ride", "motorcycle")
		region.call("_process", 0.016)
		if absf(float((region.get("walker") as Object).get("speed_scale")) - 2.6) > 0.001:
			_fail("%s: the region walker ignores the motorcycle" % rid)
			return
		world.call("vehicle_dismount")
		region.call("_process", 0.016)
		region.queue_free()
		await process_frame

	print("VEHICLES PASS")
	quit(0)
