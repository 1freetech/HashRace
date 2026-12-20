extends SceneTree

# v0.220 Build mode: pick up, drag, rotate, store and re-place campus
# buildings, with the spot kept in the save.

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V220 FAIL: " + message)
	quit(1)

func _key(world: Node, code: int) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = true
	world.call("_build_input", k)

## A clear spot for `id` that differs from where it stands.
func _free_spot(world: Node, id: String) -> Vector2:
	var origin: Vector2 = world.call("_energy_campus_origin")
	var here: Vector2 = world.call("build_pad", id)
	for r in range(192, 1000, 48):
		for s in range(-r, r + 1, 96):
			for off in [Vector2(s, r), Vector2(s, -r), Vector2(r, s), Vector2(-r, s)]:
				var base: Vector2 = world.call("build_snap", origin + off)
				if base.distance_to(here) < 150.0:
					continue
				if bool((world.call("build_can_place", id, base, true) as Dictionary).get("ok", false)):
					return base
	return Vector2.ZERO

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
	for i in range(10):
		await process_frame
	var player: Dictionary = world.get("player")
	player["cash"] = 90000000.0
	var inv = world.get("infrastructure_inventory")
	var grid = world.get("grid_nav")
	if (world.call("build_ids") as Array).size() < 10:
		_fail("only %d movable buildings" % (world.call("build_ids") as Array).size())
		return
	if not inv.purchase_and_deploy("dry_cooler", player, 1) or not inv.purchase_and_deploy("electrical_substation", player, 1):
		_fail("could not deploy test buildings")
		return
	await process_frame
	var id := "dry_cooler"
	var from: Vector2 = world.call("build_pad", id)
	if from == Vector2.ZERO or not (world.call("build_placed") as Array).has(id):
		_fail("cooler not placed")
		return
	var rect: Rect2 = world.call("build_rect", id, from)
	if String(world.call("build_at", rect.get_center())) != id:
		_fail("build_at did not find the cooler")
		return

	# Enter, pick up, preview and drop somewhere new.
	world.call("build_enter")
	if not bool(world.get("build_active")) or not (world.get("build_layer") as CanvasLayer).visible:
		_fail("build mode did not open")
		return
	if world.call("_walk_input") != Vector2.ZERO:
		_fail("rep can walk in build mode")
		return
	if not world.call("build_pick", id) or String(world.get("build_held")) != id:
		_fail("pick failed")
		return
	var spot := _free_spot(world, id)
	if spot == Vector2.ZERO:
		_fail("no free spot found")
		return
	var center := spot + rect.get_center() - from
	world.call("build_hold_at", center)
	if Vector2(world.get("build_ghost")) != spot or not bool((world.get("build_check") as Dictionary).get("ok", false)):
		_fail("ghost %s vs %s %s" % [world.get("build_ghost"), spot, world.get("build_check")])
		return
	var old_cells: Array = (world.get("cooler_owned_cells") as Array).duplicate()
	_key(world, KEY_R)
	var facing := int(world.get("build_facing"))
	var line := String(world.call("build_drop"))
	if not line.ends_with("placed.") or Vector2(world.call("build_pad", id)) != spot or String(world.get("build_held")) != "":
		_fail("drop: %s" % line)
		return
	if int(world.get("cooler_facing")) != facing:
		_fail("rotation lost on drop")
		return
	for c in old_cells:
		if not (world.get("cooler_owned_cells") as Array).has(c) and not grid.is_walkable(c):
			_fail("old cell %s still blocked" % c)
			return
	var new_cells: Array = world.get("cooler_owned_cells")
	if new_cells.is_empty() or grid.is_walkable(new_cells[0]):
		_fail("new cells not blocked")
		return
	var saved: Dictionary = player.get("building_pads", {})
	if not saved.has(id) or Vector2(float(saved[id][0]), float(saved[id][1])) != spot:
		_fail("spot not saved: %s" % saved)
		return

	# Invalid spots: on the substation, outside the lot.
	var sub: Vector2 = world.call("build_pad", "electrical_substation")
	var bad: Dictionary = world.call("build_can_place", id, sub)
	if bool(bad["ok"]) or String(bad["reason"]) != "Overlaps another building.":
		_fail("overlap allowed: %s" % bad)
		return
	var lot: Rect2 = world.call("build_lot")
	if bool((world.call("build_can_place", id, lot.end + Vector2(200, 200)) as Dictionary)["ok"]):
		_fail("outside lot allowed")
		return
	world.call("build_pick", id)
	world.call("build_hold_at", sub + rect.get_center() - from)
	if String(world.call("build_drop")).find("Can't build") != 0 or String(world.get("build_held")) != id:
		_fail("bad drop accepted")
		return
	# Cancel puts it back untouched (rotation included).
	_key(world, KEY_R)
	_key(world, KEY_ESCAPE)
	if String(world.get("build_held")) != "" or Vector2(world.call("build_pad", id)) != spot or int(world.get("cooler_facing")) != facing:
		_fail("cancel did not restore")
		return

	# Saved spot survives a store and redeploy.
	inv.undeploy(id, player, 1)
	if Vector2(world.call("build_pad", id)) != Vector2.ZERO or not (world.call("build_stored") as Array).has(id):
		_fail("store did not clear the pad")
		return
	inv.deploy(id, player, 1)
	if Vector2(world.call("build_pad", id)) != spot:
		_fail("saved spot not restored: %s vs %s" % [world.call("build_pad", id), spot])
		return

	# Store from build mode, then place from storage straight into the hand.
	world.call("build_pick", id)
	var stored_line := String(world.call("build_store"))
	if inv.deployed_quantity(id) != 0 or not stored_line.ends_with("storage."):
		_fail("build_store: %s" % stored_line)
		return
	if not world.call("build_place_from_storage", id) or inv.deployed_quantity(id) != 1 or String(world.get("build_held")) != id:
		_fail("place from storage")
		return
	world.call("build_cancel")

	# Catalog hands a building to build mode.
	world.call("build_exit")
	if bool(world.get("build_active")):
		_fail("exit")
		return
	if not world.call("build_start", "electrical_substation") or String(world.get("build_held")) != "electrical_substation":
		_fail("build_start")
		return
	_key(world, KEY_ESCAPE)
	_key(world, KEY_ESCAPE)
	if bool(world.get("build_active")):
		_fail("Esc did not leave build mode")
		return
	print("V220 PASS")
	quit(0)
