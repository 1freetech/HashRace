extends SceneTree

# v0.193 runtime proof: calendar/halving math, turn lengths, Frontier site
# modules (1 MW to 10 GW), early event stops, and the region scene.
# Run: godot --headless --path Godot --script res://scripts/validate_v193_regions.gd

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("HASH RACE V193 REGIONS FAIL: " + message)
    quit(1)

## Open lots (v0.197): every lot clear of the map's buildings and claims;
## every business lays out inside every lot from known scenery; buying,
## building, opening, earning, demolishing and selling.
func _check_lots(world: Node) -> bool:
    var lot_catalog = load("res://scripts/lot_catalog.gd")
    var catalog = load("res://scripts/region_catalog.gd")
    var known: Array = []
    for path in ["lot_scenery", "hub_scenery", "port_scenery", "grid_scenery", "ridge_scenery", "frontier_scenery"]:
        known.append_array(load("res://scripts/%s.gd" % path).KINDS)
    var all_lots: Array = lot_catalog.all_lots()
    if all_lots.size() < 16:
        _fail("expected open lots on every map, found %d" % all_lots.size())
        return false
    for l in all_lots:
        var lr: Rect2 = l["rect"]
        var rid := String(l["region"])
        for bd in catalog.buildings(rid):
            if (bd["rect"] as Rect2).intersects(lr):
                _fail("lot %s overlaps %s on %s" % [String(l["id"]), String(bd.get("name", bd["kind"])), rid])
                return false
        for plot in catalog.layout(rid).get("plots", []):
            if (plot as Rect2).intersects(lr):
                _fail("lot %s overlaps a claim on %s" % [String(l["id"]), rid])
                return false
        for bid in lot_catalog.ids():
            for progress in [0.3, 0.7, 1.0]:
                var comp: Dictionary = lot_catalog.compose(l, String(bid), "Vantablock Mining", progress)
                if (comp["decor"] as Array).is_empty():
                    _fail("%s on lot %s lays out nothing at %d%%" % [String(bid), String(l["id"]), int(progress * 100.0)])
                    return false
                for d in comp["decor"]:
                    if not known.has(String(d["kind"])):
                        _fail("%s on lot %s uses unknown scenery %s" % [String(bid), String(l["id"]), String(d["kind"])])
                        return false
                    if not lr.grow(2.0).has_point(d["pos"]):
                        _fail("%s on lot %s puts a %s outside the lot at %s" % [String(bid), String(l["id"]), String(d["kind"]), str(d["pos"])])
                        return false
        # v0.203: the training facility grows in place; every level the
        # lot has room for must lay out inside it without buildings overlapping.
        for lv in range(1, 6):
            if not lot_catalog.training_fits(l, lv):
                continue
            var tc: Dictionary = lot_catalog.compose(l, "training", "Vantablock Mining", 1.0, lv)
            var spans: Array = []
            for d in tc["decor"]:
                if not known.has(String(d["kind"])):
                    _fail("training Lv%d on lot %s uses unknown scenery %s" % [lv, String(l["id"]), String(d["kind"])])
                    return false
                if not lr.grow(2.0).has_point(d["pos"]):
                    _fail("training Lv%d on lot %s puts a %s outside the lot at %s" % [lv, String(l["id"]), String(d["kind"]), str(d["pos"])])
                    return false
                if bool(d.get("main", false)):
                    var fw := float((d["frame"] as Vector2).x)
                    var x0 := float((d["pos"] as Vector2).x) - fw * 0.5
                    if x0 < lr.position.x - 2.0 or x0 + fw > lr.end.x + 2.0:
                        _fail("training Lv%d on lot %s: %s spills off the lot" % [lv, String(l["id"]), String(d.get("name", d["kind"]))])
                        return false
                    for sp in spans:
                        if x0 < float(sp.y) - 1.0 and x0 + fw > float(sp.x) + 1.0:
                            _fail("training Lv%d on lot %s: buildings overlap" % [lv, String(l["id"])])
                            return false
                    spans.append(Vector2(x0, x0 + fw))

    var player: Dictionary = world.get("player")
    player["cash"] = 5.0e10
    world.set("player", player)
    var cash0 := float(player["cash"])
    var price := float(world.call("rgn_lot_price", "E1"))
    var bought := String(world.call("rgn_buy_lot", "E1"))
    if not bought.begins_with("Bought") or absf(cash0 - price - float((world.get("player") as Dictionary)["cash"])) > 1.0:
        _fail("buying lot E1 for %.0f failed: %s" % [price, bought])
        return false
    var built := String(world.call("rgn_build_business", "E1", "freight"))
    if not built.begins_with("Building"):
        _fail("could not build a freight depot on E1: " + built)
        return false
    var st: Dictionary = world.call("rgn_lot_state", "E1")
    if bool(st["open"]) or float(st["days_left"]) < 39.0:
        _fail("a new freight depot should take 40 days, state %s" % str(st))
        return false
    var stops: Array = world.call("_rgn_events")
    if not stops.any(func(e): return String(e["label"]).contains("Freight Depot")):
        _fail("a business opening should be a turn stop")
        return false
    world.call("_rgn_advance", 41.0)
    st = world.call("rgn_lot_state", "E1")
    if not bool(st["open"]):
        _fail("freight depot did not open after its build days: %s" % str(st))
        return false
    var q: Dictionary = world.call("rgn_biz_quote", "E1", "freight")
    if float(q["net"]) <= 0.0 or float(q["fit"]) < 1.4:
        _fail("a freight depot by the port should pay: %s" % str(q))
        return false
    var flows: Dictionary = world.call("rgn_lot_flows")
    if absf(float(flows["net"]) * lot_catalog.DAYS_PER_MONTH - float(q["net"])) > 1.0:
        _fail("daily lot flows do not add up to the monthly net")
        return false
    var preview: Dictionary = world.call("_scaled_financial_preview", 10.0)
    if absf(float(preview.get("biz_revenue", 0.0)) - float(flows["revenue"]) * 10.0) > 1.0:
        _fail("turn preview leaves out business revenue")
        return false
    var codex: Dictionary = world.call("rgn_codex", {"type": "lot", "id": "E1"})
    if codex.is_empty():
        _fail("hovering a lot shows no codex card")
        return false
    var first := String(world.call("rgn_demolish_business", "E1"))
    if String((world.call("rgn_lot_state", "E1") as Dictionary)["biz"]) != "freight" or not first.contains("again"):
        _fail("one press of DEMOLISH must only warn: " + first)
        return false
    var cash1 := float((world.get("player") as Dictionary)["cash"])
    var worth := float(world.call("rgn_lot_sale_value", "E1"))
    world.call("rgn_sell_lot", "E1")
    if world.call("rgn_lot_owned", "E1") or absf(float((world.get("player") as Dictionary)["cash"]) - cash1 - worth) > 1.0:
        _fail("selling lot E1 should pay %.0f and hand it back" % worth)
        return false
    if String(world.get("rgn_demolish_armed")) != "":
        _fail("selling a lot must disarm its demolition")
        return false

    # On the map: a business stands on its lot and its scenery is cleared.
    world.call("rgn_buy_lot", "E2")
    world.call("rgn_build_business", "E2", "repair")
    world.get_tree().set_meta("hashrace_region_id", "east")
    var east := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(east)
    await process_frame
    await process_frame
    if (east.get("lot_props") as Array).is_empty():
        _fail("the repair shop's building site is not on the East map")
        return false
    var k := -1
    var map_lots: Array = east.get("lots")
    for i in range(map_lots.size()):
        if String(map_lots[i]["id"]) == "E2":
            k = i
    for p in east.get("props"):
        if int((p as Dictionary).get("lot", -1)) == k and not bool(east.call("_prop_cleared", p)):
            _fail("scenery still stands on lot E2 under the building site")
            return false
    east.queue_free()
    world.call("rgn_sell_lot", "E2")
    return true

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var packed := load("res://scenes/world.tscn") as PackedScene
    if packed == null:
        _fail("world.tscn did not load")
        return
    var world := packed.instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(4):
        await process_frame

    if not world.has_method("debug_rgn_ready") or not bool(world.call("debug_rgn_ready")):
        _fail("region layer did not initialize")
        return
    if int(world.get("campaign_years")) != 114:
        _fail("campaign length past 100 years was clamped: %d" % int(world.get("campaign_years")))
        return

    # Calendar and block clock.
    if String(world.call("rgn_date_text", 0.0)) != "1 JAN 2027":
        _fail("calendar does not open on 1 JAN 2027: " + String(world.call("rgn_date_text", 0.0)))
        return
    if absf(float(world.get("block_subsidy_btc")) - 3.125) > 0.0001:
        _fail("opening subsidy is not 3.125 BTC")
        return
    var first_halving := float(world.call("rgn_next_halving_day"))
    var halving_year := int(world.call("rgn_date_dict", first_halving)["year"])
    if halving_year != 2028:
        _fail("first halving should land in 2028, got %d" % halving_year)
        return
    var last_day := (2140.0 - 2027.0) * 365.25
    var height := int(world.call("rgn_block_height", last_day + 400.0))
    if int(world.call("rgn_subsidy_sats", height)) != 0:
        _fail("subsidy should be zero by 2141")
        return

    # Turn lengths include WEEK and YEAR.
    var names: Array = []
    for idx in range(6):
        world.call("_set_turn_length", idx)
        names.append(String(world.call("turn_length_name")))
    if names != ["DAY", "WEEK", "MONTH", "QUARTER", "YEAR", "CUSTOM"]:
        _fail("turn lengths are wrong: %s" % str(names))
        return
    world.call("_set_turn_length", 4)
    if float(world.call("turn_length_days")) > first_halving + 0.02:
        _fail("a YEAR turn does not stop early at the halving")
        return

    # Sites: claim, build, cap and tier unlocks.
    var player: Dictionary = world.get("player")
    player["cash"] = 5.0e10
    world.set("player", player)
    var claim := String(world.call("rgn_claim_site", 0))
    if not claim.begins_with("SITE CLAIMED"):
        _fail("could not claim a site: " + claim)
        return
    var options: Array = world.call("rgn_site_options", 0)
    if options.size() != 2:
        _fail("a new site should offer exactly the 1 MW container and 5 MW shed")
        return
    var mw_before := float((world.get("player") as Dictionary)["mw"])
    var build := String(world.call("rgn_build_module", 0, 0, "modular"))
    if not build.begins_with("BUILD STARTED"):
        _fail("could not start a 1 MW container: " + build)
        return
    world.call("_set_turn_length", 2)
    world.call("_end_quarter")
    world.call("_end_quarter")
    var mw_after := float((world.get("player") as Dictionary)["mw"])
    if mw_after < mw_before + 0.99:
        _fail("1 MW container did not energize after its build time (%.2f -> %.2f)" % [mw_before, mw_after])
        return
    var blocked := String(world.call("rgn_build_module", 0, 0, "hall"))
    if blocked.begins_with("BUILD STARTED") and float(world.call("rgn_site_mw", 0, true)) > 10.001:
        _fail("grid limit was ignored")
        return
    if float(load("res://scripts/site_modules.gd").SITE_CAP_MW) != 10000.0:
        _fail("site cap must be 10 GW")
        return

    # Region scene loads with the live world attached.
    world.get_tree().set_meta("hashrace_region_id", "west")
    world.get_tree().set_meta("hashrace_region_world", world)
    var region_scene := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(region_scene)
    await process_frame
    if not bool(region_scene.call("debug_region_ready")):
        _fail("region scene did not build")
        return

    # Walk: the HQ City walker (player_walker.gd), stride/pass/stride/pass in
    # every facing (the side ones rigged), synced to distance, and no treadmill
    # when blocked.
    var variants = load("res://scripts/character_variants.gd")
    var expected := {"down": [1, 2, 3, 4], "up": [1, 2, 3, 4], "left": [1, 2, 3, 4], "right": [1, 2, 3, 4]}
    for facing in expected:
        var got: Array = []
        for f in range(1, 5):
            got.append(variants.walk_pose(facing, f))
        if got != expected[facing] or variants.walk_pose(facing, 0) != 0:
            _fail("%s walk order drifted: %s" % [facing, str(got)])
            return
    if not is_equal_approx(float(load("res://scripts/region_map.gd").WALK_SPEED), float(load("res://scripts/world_overworld.gd").WALK_SPEED)):
        _fail("region walk speed differs from HQ City")
        return
    # Walk along the Frontier's main road, clear of scenery and compounds.
    var road_y: float = load("res://scripts/region_catalog.gd").FRONTIER_SPLIT.y
    region_scene.set("rep_pos", Vector2(2400.0, road_y))
    var start: Vector2 = region_scene.get("rep_pos")
    # 31 frames at 60 FPS: 3 frames speeding up (3.7 px), then 28 at 144 px/s
    # (2.4 px each) = 70.9 px, just short of one 72 px cycle.
    var poses: Array = region_scene.call("debug_walk", Vector2(-1.0, 0.0), 31)
    var travelled := start.x - float((region_scene.get("rep_pos") as Vector2).x)
    if absf(travelled - 70.9) > 0.5:
        _fail("31 frames of walking should cover 70.9 px, got %.1f" % travelled)
        return
    var order: Array = []
    for p in poses:
        if order.is_empty() or int(order[-1]) != int(p):
            order.append(int(p))
    if order != [1, 2, 3, 4]:
        _fail("one 72 px stride cycle should draw 1, 2, 3, 4, drew %s" % str(order))
        return
    # The walker brakes in a few frames, then stands in the idle pose.
    region_scene.call("debug_walk", Vector2.ZERO, 6)
    if int(region_scene.call("current_pose")) != 0 or float(region_scene.get("step_phase")) != 0.0:
        _fail("stopping must return to the standing pose")
        return
    region_scene.set("rep_pos", Vector2(30.2, road_y))
    var against: Array = region_scene.call("debug_walk", Vector2(-1.0, 0.0), 20)
    if against.any(func(p): return int(p) != 0):
        _fail("walking into the map edge must not move the feet")
        return
    region_scene.queue_free()

    var lots_ok := await _check_lots(world)
    if not lots_ok:
        return

    print("HASH RACE V193 REGIONS PASS: calendar 2027-2140, block-height halvings, Day-Year turns with early stops, 1 MW-10 GW sites, region scene, HQ-matched walk with alternating side steps, open lots and businesses.")
    quit(0)
