extends SceneTree

# Vehicles and transit (v0.205): personal vehicles bought at the dealer and
# ridden with V (manual, faster walking speed, HQ City and region maps), and
# the city bus on every region map: stops on the kerbs, routes along the
# roads, a fare, an automatic ride to the stop, coaches out through gates.

const Vehicles = preload("res://systems/vehicles.gd")
const TransitNet = preload("res://scripts/transit_net.gd")
const Catalog = preload("res://scripts/region_catalog.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("VEHICLES TRANSIT FAIL: " + message)
	quit(1)

## True when p lies on (or within a few px of) a road strip.
func _on_road(p: Vector2, roads: Array) -> bool:
	for r in roads:
		if (r["rect"] as Rect2).grow(4.0).has_point(p):
			return true
	return false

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
	world.call("vehicle_buy", "ebike")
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

	# Every region map: stops on walkable kerbs beside a road, every pair of
	# stops joined by a road route, and a coach route to every gate.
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
		var net: Dictionary = region.get("transit")
		var stops: Array = net["stops"]
		var roads: Array = (region.get("layout") as Dictionary).get("roads", [])
		if stops.size() < 2:
			_fail("%s has %d bus stops" % [rid, stops.size()])
			return
		var names := {}
		for k in range(stops.size()):
			var sp: Vector2 = stops[k]["pos"]
			if not bool(region.call("world_is_walkable", sp)):
				_fail("%s stop %s stands where you cannot walk" % [rid, String(stops[k]["name"])])
				return
			if _on_road(sp, roads):
				_fail("%s stop %s stands in the road" % [rid, String(stops[k]["name"])])
				return
			for lot in region.get("lots"):
				if (lot["rect"] as Rect2).has_point(sp):
					_fail("%s stop %s stands on lot %s" % [rid, String(stops[k]["name"]), String(lot["id"])])
					return
			names[String(stops[k]["name"])] = true
			for j in range(stops.size()):
				if j == k:
					continue
				var path := TransitNet.route(net, int(stops[k]["node"]), int(stops[j]["node"]))
				if path.size() < 2:
					_fail("%s: no bus from %s to %s" % [rid, String(stops[k]["name"]), String(stops[j]["name"])])
					return
				for i in range(path.size()):
					if not _on_road(path[i], roads):
						_fail("%s: bus route leaves the road at %s" % [rid, str(path[i])])
						return
				for i in range(path.size() - 1):
					var a: Vector2 = path[i]
					var b: Vector2 = path[i + 1]
					if absf(a.x - b.x) > 0.5 and absf(a.y - b.y) > 0.5:
						_fail("%s: bus cuts a corner %s -> %s" % [rid, str(a), str(b)])
						return
					if not _on_road((a + b) * 0.5, roads):
						_fail("%s: bus leg leaves the road %s -> %s" % [rid, str(a), str(b)])
						return
		for g in region.get("gates"):
			var to_node := TransitNet.nearest_node(net, g["pos"])
			if Vector2(net["nodes"][to_node]).distance_to(g["pos"]) > 120.0:
				_fail("%s: no coach stand near the gate to %s" % [rid, String(g["to"])])
				return
			if TransitNet.route(net, int(stops[0]["node"]), to_node).size() < 2 and int(stops[0]["node"]) != to_node:
				_fail("%s: no coach route to the gate to %s" % [rid, String(g["to"])])
				return

		# The bus-stop panel lists rides; a ride charges the fare, drives
		# itself (WASD ignored), and drops the rider at the far stop.
		region.set("rep_pos", stops[0]["pos"])
		if int(region.call("_nearest_stop")) != 0:
			_fail("%s: standing at a stop does not find it" % rid)
			return
		region.call("_open", {"kind": "bus_stop", "stop": 0, "name": "BUS STOP"})
		var buttons: Array = (region.get("panel_grid") as Node).get_children()
		if buttons.size() < 1 + (region.get("gates") as Array).size():
			_fail("%s: bus stop panel lists %d rides" % [rid, buttons.size()])
			return
		var far := stops.size() - 1
		var cash := float(player["cash"])
		var msg := String(region.call("_ride_bus", 0, far, ""))
		if msg != "" or (region.get("bus_ride") as Dictionary).is_empty():
			_fail("%s: could not board the bus: %s" % [rid, msg])
			return
		if absf(cash - float(player["cash"]) - Vehicles.BUS_FARE) > 0.001:
			_fail("%s: bus fare not charged" % rid)
			return
		region.call("_step_walk", Vector2(1.0, 0.0), 0.1)
		var frames := int(region.call("debug_finish_bus"))
		if not (region.get("bus_ride") as Dictionary).is_empty():
			_fail("%s: bus never arrived" % rid)
			return
		var land: Vector2 = region.get("rep_pos")
		if land.distance_to(stops[far]["pos"]) > 1.0:
			_fail("%s: bus dropped the rider at %s, not the stop" % [rid, str(land)])
			return
		if not bool(region.call("world_is_walkable", land)):
			_fail("%s: rider stepped off into a wall" % rid)
			return
		print("%s: %d stops (%s), ride to %s took %.1fs" % [rid, stops.size(), ", ".join(names.keys()), String(stops[far]["name"]), frames / 60.0])

		# A poor rider cannot board.
		var keep := float(player["cash"])
		player["cash"] = 1.0
		if String(region.call("_ride_bus", far, 0, "")) == "" or not (region.get("bus_ride") as Dictionary).is_empty():
			_fail("%s: boarded with no money" % rid)
			return
		player["cash"] = keep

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

	print("VEHICLES TRANSIT PASS")
	quit(0)
