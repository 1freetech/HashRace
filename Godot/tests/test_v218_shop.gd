extends SceneTree

# v0.218 The picture shop catalog: every buyable item listed by category with
# a picture, sorting, the detail pane, and buying through it.

const CatalogArt = preload("res://scripts/catalog_art.gd")
const Data = preload("res://systems/shop_catalog_data.gd")
const Vehicles = preload("res://systems/vehicles.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V218 FAIL: " + message)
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
	for i in range(10):
		await process_frame
	var player: Dictionary = world.get("player")
	player["cash"] = 50000000.0
	var entries: Array = world.call("shop_entries")
	# Every category but ALL has items, and every entry has a picture.
	var counts := {}
	for e in entries:
		counts[String(e["cat"])] = int(counts.get(String(e["cat"]), 0)) + 1
		var art := String(e["art"])
		if art != "vehicle" and not CatalogArt.has_art(art):
			_fail("no picture for %s (%s)" % [String(e["key"]), art])
			return
		for k in ["key", "kind", "name", "price", "specs", "desc", "actions", "owned"]:
			if not e.has(k):
				_fail("%s lacks %s" % [String(e.get("key", "?")), k])
				return
		if String(e["desc"]).contains("used by the Hash Race infrastructure"):
			_fail("%s still has placeholder copy" % String(e["key"]))
			return
	for row in Data.CATEGORIES:
		if String(row[0]) != "ALL" and int(counts.get(String(row[0]), 0)) == 0:
			_fail("category %s is empty" % String(row[0]))
			return
	if int(counts.get("VEHICLES", 0)) != Vehicles.ORDER.size():
		_fail("vehicles: %d" % int(counts.get("VEHICLES", 0)))
		return
	if int(counts.get("MINERS", 0)) < 10:
		_fail("too few ASIC models: %d" % int(counts.get("MINERS", 0)))
		return
	var inv = world.get("infrastructure_inventory")
	var infra := 0
	for res in inv.catalog_resources():
		if not (String(res.get("id")) in Data.HIDDEN_ITEMS):
			infra += 1
	var listed := 0
	for e in entries:
		if String(e["kind"]) == "item":
			listed += 1
	if listed != infra:
		_fail("infrastructure listed %d of %d" % [listed, infra])
		return
	# The panel opens, filters, sorts and draws.
	world.call("open_shop_catalog", "ENERGY")
	await process_frame
	var shop: CanvasLayer = world.get("shop_catalog")
	if shop == null or not shop.visible:
		_fail("shop did not open")
		return
	var shown: Array = shop.get("shown")
	if shown.size() != int(counts["ENERGY"]):
		_fail("ENERGY shows %d of %d" % [shown.size(), int(counts["ENERGY"])])
		return
	for i in range(1, shown.size()):
		if float(shown[i]["price"]) < float(shown[i - 1]["price"]):
			_fail("price sort is not ascending")
			return
	shop.call("cycle_sort")
	shown = shop.get("shown")
	if float(shown[0]["price"]) < float(shown[-1]["price"]):
		_fail("price sort is not descending")
		return
	shop.call("set_category", "ALL")
	if (shop.get("shown") as Array).size() != entries.size():
		_fail("ALL should list everything")
		return
	for i in range(3):
		await process_frame
	# Buying through the catalog: infrastructure, a vehicle and miners.
	var cash := float(player["cash"])
	var before: int = inv.deployed_quantity("thermal_camera")
	var msg := String(world.call("shop_buy", "item:thermal_camera", "item_deploy_buy", 1))
	if inv.deployed_quantity("thermal_camera") != before + 1 or float(player["cash"]) >= cash:
		_fail("thermal camera buy: %s" % msg)
		return
	var stored: int = inv.stored_quantity("spares")
	world.call("shop_buy", "item:spares", "item_store_buy", 1)
	if inv.stored_quantity("spares") != stored + 1:
		_fail("buy to storage")
		return
	world.call("shop_buy", "item:spares", "item_deploy", 1)
	if inv.stored_quantity("spares") != stored:
		_fail("deploy stored")
		return
	msg = String(world.call("shop_buy", "vehicle:pickup", "vehicle_buy", 0))
	if not (world.call("vehicle_owned") as Array).has("pickup"):
		_fail("vehicle buy: %s" % msg)
		return
	var air := ""
	for e in entries:
		if String(e["kind"]) == "asic" and String(e["art"]) == "asic_air" and String(e["lock"]) == "":
			air = String(e["key"])
	var machines := int(player["machines"])
	msg = String(world.call("shop_buy", air, "asic_buy", 5))
	if int(player["machines"]) <= machines and not msg.begins_with("No room"):
		_fail("miner buy: %s" % msg)
		return
	if msg.begins_with("Installed") and String(player["asic_model"]) != air.get_slice(":", 1):
		_fail("the model bought should become the Supply Port pick")
		return
	# The panel's own buy button refreshes the cards.
	shop.call("select", "item:fire_system")
	shop.call("act", "item:fire_system", "item_deploy_buy", 1)
	if String(shop.get("selected_key")) != "item:fire_system" or inv.deployed_quantity("fire_system") < 1:
		_fail("panel buy")
		return
	# B toggles it shut; walking is blocked while it is open.
	var walk: Vector2 = world.call("_walk_input")
	if walk != Vector2.ZERO:
		_fail("walking should stop while the catalog is open")
		return
	shop.call("close_catalog")
	if shop.visible:
		_fail("close")
		return
	print("V218 PASS")
	quit(0)
