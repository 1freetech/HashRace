extends SceneTree

# v0.205 proof: personal vehicles (motorcycle, company car) ridden in
# HQ City and on a region map in every facing with the rider seated, the
# vehicle dealer, and the rider beside the traffic (one vehicle scale).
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
	player["cash"] = 400000.0

	# The dealer, nothing owned yet.
	world.call("open_vehicle_shop")
	await _settle(4)
	_shot("dealer")
	world.call("vehicle_buy", "motorcycle")
	world.call("vehicle_buy", "car")
	world.call("vehicle_buy", "suv")
	world.call("vehicle_buy", "sports")
	(world.get("vehicle_shop") as CanvasLayer).call("_rebuild")
	await _settle(3)
	_shot("dealer-owned")
	(world.get("vehicle_shop") as CanvasLayer).visible = false

	# HQ City: each vehicle, side and front.
	for kind in ["motorcycle", "car"]:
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
	# On the pavement of Ridge Avenue's crossing road, by the traffic.
	var spot := Vector2(1380.0, 676.0)
	for kind in ["motorcycle", "car"]:
		world.call("vehicle_ride", kind)
		for f in ["left", "right", "up", "down"]:
			region.set("rep_pos", spot + Vector2(0.0, 40.0))
			region.set("facing", f)
			await _settle(3)
			_shot("region-%s-%s" % [kind, f])
	# v0.209 Two of the other car models.
	for kind2 in ["suv", "sports"]:
		world.call("vehicle_ride", kind2)
		for f2 in ["right", "down"]:
			region.set("rep_pos", spot + Vector2(0.0, 40.0))
			region.set("facing", f2)
			await _settle(3)
			_shot("region-%s-%s" % [kind2, f2])
	world.call("vehicle_dismount")
	# The same spot zoomed out: riders, people and traffic together.
	world.call("vehicle_ride", "motorcycle")
	region.set("facing", "right")
	region.call("set_zoom_index", 2)
	await _settle(4)
	_shot("region-with-traffic")
	root.remove_child(region)
	region.queue_free()
	root.add_child(world)
	world.queue_free()
	await _settle(2)
	print("VEHICLES PROOF PASS: %d shots" % shots.size())
	quit(0)
