extends SceneTree
## Live mixed-fleet check: model picker, purchases by model, worst-first
## scrapping, tagged sea orders, a new generation at the halving, rivals on
## catalog machines, and lots surviving a save round-trip.
const Save = preload("res://systems/campaign_save.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("LIVE ASIC FAIL: " + message)
    quit(1)

func _lot(world: Node, id: String) -> int:
    for lot in world.get("player")["asic_lots"]:
        if String(lot["id"]) == id:
            return int(lot["count"])
    return 0

func _select(world: Node, id: String) -> bool:
    for i in range(40):
        if String(world.call("_asic_buy_model")["id"]) == id:
            return true
        world.call("rgn_asic_cycle", 1)
    return false

func _run() -> void:
    set_meta("hashrace_campaign_regression", true)
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    var slot := Save.slot(self)
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(slot + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(8):
        await process_frame
    var player: Dictionary = world.get("player")
    player["cash"] = 50000000.0
    player["mw"] = maxf(float(player["mw"]), 20.0)
    player["machine_capacity"] = int(player.get("machine_capacity", 0)) + 5000
    world.call("_asic_sync")
    var start_machines := int(player["machines"])
    var legacy_id := "legacy_%d" % int(player["machine_tier"])
    if start_machines > 0 and _lot(world, legacy_id) != start_machines:
        _fail("starting fleet did not become one legacy lot")
        return
    # Air-only cooling: no hydro on sale.
    player["cooling_level"] = 0
    for m in world.call("_asic_on_sale"):
        if String(m["cooling"]) != "air":
            _fail("hydro or immersion offered without cooling")
            return
    if not _select(world, "s21"):
        _fail("S21 not selectable")
        return
    var th0 := float(world.call("_hashrate_th"))
    var room := int(world.call("rgn_miner_room"))
    if room < 20:
        _fail("test company has no room (%d)" % room)
        return
    var msg := String(world.call("rgn_buy_miners", 10))
    if not msg.contains("Antminer S21") or _lot(world, "s21") != 10:
        _fail("buying S21 did not add an S21 lot: " + msg)
        return
    var gain := float(world.call("_hashrate_th")) - th0
    if gain < 10.0 * 200.0 * 0.99 or gain > 10.0 * 200.0 * 1.5:
        _fail("10 S21 added %.0f TH/s" % gain)
        return
    # Hydro after cooling.
    player["cooling_level"] = 2
    if not _select(world, "s23_hyd"):
        _fail("S23 Hyd not selectable with hydro cooling")
        return
    world.call("rgn_buy_miners", 10)
    if _lot(world, "s23_hyd") != 10:
        _fail("S23 Hyd purchase missing")
        return
    # Sea order keeps its model even if the buyer switches.
    var orders_before: int = (world.get("rgn_orders") as Array).size()
    world.call("rgn_order_sea_miners", 1000)
    var orders: Array = world.get("rgn_orders")
    if orders.size() <= orders_before or String((orders.back() as Dictionary).get("asic_model", {}).get("id", "")) != "s23_hyd":
        _fail("sea order not tagged with its model")
        return
    var sea: Dictionary = orders.back()
    _select(world, "s21")
    var arriving := int(sea["count"])
    world.call("_rgn_complete_order", sea)
    orders.erase(sea)
    if _lot(world, "s23_hyd") != 10 + arriving:
        _fail("sea delivery arrived as the wrong model")
        return
    # Scrap removes the least efficient first: legacy, then S21.
    var cash := float(player["cash"])
    var worst := start_machines + 5
    world.call("rgn_scrap_miners", worst)
    if _lot(world, legacy_id) != 0 or _lot(world, "s21") != 5 or _lot(world, "s23_hyd") != 10 + arriving:
        _fail("scrap did not take the least efficient machines first")
        return
    if float(player["cash"]) <= cash:
        _fail("scrap paid nothing")
        return
    # Halving ships generation E5 and rivals price off the catalog.
    var boundary := float(world.call("rgn_next_halving_day"))
    world.set("elapsed_campaign_days", boundary - 0.5)
    world.call("_rgn_sync_chain")
    world.set("turn_length_idx", 0)
    world.call("_recalculate_campaign_turns")
    world.call("_end_quarter")
    world.call("_end_quarter")
    if int(world.get("run_halvings")) != 1:
        _fail("halving not registered")
        return
    if not _select(world, "e5_hydro"):
        _fail("E5 Hydro not on sale after the halving")
        return
    var news := str(world.get("rgn_news"))
    if not news.contains("NEW GENERATION: E5 Hydro"):
        _fail("no new-generation news")
        return
    var rival_model: Dictionary = world.call("_asic_rival_model", (world.get("rivals") as Array)[0])
    if not rival_model.has("price") or float(rival_model["price"]) <= 0.0:
        _fail("rival model not priced from the catalog")
        return
    var lines: Array = world.call("rgn_asic_fleet_lines")
    if lines.size() != 2:
        _fail("fleet report should list S21 and S23 Hyd lots: %s" % str(lines))
        return
    # Lots survive save and load.
    if not bool(world.call("_run_save")):
        _fail("save failed")
        return
    var expected: Array = (world.get("player")["asic_lots"] as Array).duplicate(true)
    change_scene_to_file("res://scenes/campaign_setup.tscn")
    await scene_changed
    current_scene.call("_run_load")
    await scene_changed
    for i in range(8):
        await process_frame
    if current_scene.get("player")["asic_lots"] != expected:
        _fail("fleet lots changed across save and load")
        return
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(slot + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
    print("LIVE ASIC FLEET PASS: picker, model purchases, cooling gate, tagged sea order, worst-first scrap, E5 at halving, rival catalog, save/load")
    quit(0)
