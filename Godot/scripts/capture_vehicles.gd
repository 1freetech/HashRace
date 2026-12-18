extends SceneTree

# v0.205 proof: personal vehicles (e-bike, motorcycle, company car) ridden in
# HQ City and on a region map in every facing, the vehicle dealer, a bus
# stop and its menu, and the city bus driving the rider along the roads.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_vehicles.gd

const OUT := "res://../visual-proof/"

var shots: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "vehicles-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	shots.append(path)

func _fail(msg: String) -> void:
	push_error("VEHICLES PROOF FAIL: " + msg)
	quit(1)

func _run() -> void:
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	change_scene_to_file("res://scenes/world.tscn")
	await _settle(12)
	var world := current_scene
	var player: Dictionary = world.get("player")
	player["cash"] = 200000.0

	# The dealer, nothing owned yet.
	world.call("open_vehicle_shop")
	await _settle(4)
	_shot("dealer")
	world.call("vehicle_buy", "ebike")
	world.call("vehicle_buy", "motorcycle")
	world.call("vehicle_buy", "car")
	(world.get("vehicle_shop") as CanvasLayer).call("_rebuild")
	await _settle(3)
	_shot("dealer-owned")
	(world.get("vehicle_shop") as CanvasLayer).visible = false

	# HQ City: each vehicle, side and front.
	for kind in ["ebike", "motorcycle", "car"]:
		world.call("vehicle_ride", kind)
		for f in ["right", "down"]:
			world.set("rep_facing", f)
			await _settle(4)
			_shot("hq-%s-%s" % [kind, f])

	# Region map: every vehicle in every facing.
	root.remove_child(world)
	set_meta("hashrace_region_id", "north")
	set_meta("hashrace_region_world", world)
	var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
	root.add_child(region)
	current_scene = region
	region.set("gate_cooldown", 9999.0)
	region.call("set_zoom_index", 3)
	(region.get("codex") as Control).visible = false
	region.set("hover_pinned", true)
	await _settle(6)
	var stops: Array = (region.get("transit") as Dictionary)["stops"]
	if stops.size() < 3:
		_fail("too few stops on the North map")
		return
	var spot: Vector2 = stops[1]["pos"]
	for kind in ["ebike", "motorcycle", "car"]:
		world.call("vehicle_ride", kind)
		for f in ["left", "right", "up", "down"]:
			region.set("rep_pos", spot + Vector2(0.0, 40.0))
			region.set("facing", f)
			await _settle(3)
			_shot("region-%s-%s" % [kind, f])
	world.call("vehicle_dismount")

	# A bus stop and its menu.
	region.set("rep_pos", spot)
	region.set("facing", "down")
	await _settle(4)
	_shot("bus-stop")
	region.call("_open", {"kind": "bus_stop", "stop": 1, "name": "BUS STOP // %s" % String(stops[1]["name"])})
	await _settle(3)
	_shot("bus-stop-menu")

	# Ride the bus: shots along the way (sideways and up/down legs).
	# The farthest stop by road, so the ride turns corners.
	var TransitNet = load("res://scripts/transit_net.gd")
	var net: Dictionary = region.get("transit")
	var far := 0
	var best := 0.0
	for j in range(stops.size()):
		var len: float = TransitNet.path_length(TransitNet.route(net, int(stops[1]["node"]), int(stops[j]["node"])))
		if len > best:
			best = len
			far = j
	var msg := String(region.call("_ride_bus", 1, far, ""))
	if msg != "":
		_fail("could not board: " + msg)
		return
	var took_h := false
	var took_v := false
	for _i in range(900):
		if (region.get("bus_ride") as Dictionary).is_empty():
			break
		region.call("_step_bus", 1.0 / 60.0)
		var d: Vector2 = region.get("bus_ride").get("dir", Vector2.ZERO) if not (region.get("bus_ride") as Dictionary).is_empty() else Vector2.ZERO
		if not took_h and absf(d.x) > 0.9 and _i > 20:
			await _settle(2)
			_shot("bus-ride-side")
			took_h = true
		elif not took_v and absf(d.y) > 0.9 and _i > 10:
			await _settle(2)
			_shot("bus-ride-%s" % ("down" if d.y > 0.0 else "up"))
			took_v = true
	await _settle(3)
	_shot("bus-arrived")
	if not took_h:
		_fail("never caught the bus on a sideways leg")
		return
	root.remove_child(region)
	region.queue_free()
	root.add_child(world)
	world.queue_free()
	await _settle(2)
	print("VEHICLES PROOF PASS: %d shots" % shots.size())
	quit(0)
