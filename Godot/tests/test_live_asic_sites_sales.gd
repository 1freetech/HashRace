extends SceneTree
## Live check: model lots placed by power price (auto and pinned), machines
## switching off when their site's power costs more than they earn, rivals
## buying by standing, and selling a used lot to a rival that wants it.

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("LIVE ASIC SITES FAIL: " + message)
    quit(1)

func _info(world: Node, id: String) -> Dictionary:
    for row in world.call("rgn_asic_lots_info"):
        if String(row["id"]) == id:
            return row
    return {}

func _select(world: Node, id: String) -> bool:
    for i in range(40):
        if String(world.call("_asic_buy_model")["id"]) == id:
            return true
        world.call("rgn_asic_cycle", 1)
    return false

func _run() -> void:
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(8):
        await process_frame
    var player: Dictionary = world.get("player")
    player["cash"] = 50000000.0
    player["cooling_level"] = 0
    player["machines"] = 0
    player["asic_lots"] = []
    # 1 MW at HQ City plus a 1 MW hall at Oil Fields (cheapest power).
    var sites: Array = world.get("rgn_sites")
    var oil: Dictionary = sites[2]
    oil["claimed"] = true
    oil["modules"] = [{"mw": 1.0, "style": "hall", "use": "self", "days_left": 0.0, "label": "Test hall"}]
    player["mw"] = 2.0
    player["machine_capacity"] = int(player.get("machine_capacity", 0)) + 2000
    var pools: Array = world.call("rgn_power_pools")
    if pools.size() != 2 or String(pools[0]["id"]) != "site_2" or float(pools[0]["price"]) >= float(pools[1]["price"]):
        _fail("expected a cheaper Oil Fields pool before HQ City: %s" % str(pools))
        return
    for spec in [["s19j_pro", 200], ["s21_xp", 200]]:
        if not _select(world, String(spec[0])):
            _fail("cannot select " + String(spec[0]))
            return
        world.call("rgn_buy_miners", int(spec[1]))
    if int(player["machines"]) != 400:
        _fail("test fleet not installed (%d)" % int(player["machines"]))
        return
    # Price hash so an S19j Pro earns on Oil Fields power but not on HQ's.
    var hq_price := float(pools[1]["price"])
    var oil_price := float(pools[0]["price"])
    var mid := (oil_price + hq_price) * 0.5
    var hashprice := 3.068 * 1.06 * 24.0 * mid / 104.0
    var reward := float(world.get("block_subsidy_btc")) + float(world.get("average_fees_btc"))
    world.set("btc_price", hashprice * float(world.get("network_hashrate_th")) / (144.0 * reward))
    var auto := _info(world, "s19j_pro")
    if int(auto["running"]) != 200 or not String(auto["site_name"]).contains("OIL FIELDS"):
        _fail("AUTO should run the old machines on the cheapest power: %s" % str(auto))
        return
    var th_auto := float(world.call("_hashrate_th"))
    var bill_auto := float(world.call("_scaled_financial_preview", 30.0)["power_cost"])
    for i in range(5):
        if String(_info(world, "s19j_pro")["site"]) == "hq":
            break
        world.call("rgn_asic_place_cycle", "s19j_pro")
    var pinned := _info(world, "s19j_pro")
    if String(pinned["site"]) != "hq" or int(pinned["running"]) != 0:
        _fail("S19j Pro pinned to HQ power should switch off: %s" % str(pinned))
        return
    var th_pinned := float(world.call("_hashrate_th"))
    if th_pinned >= th_auto or float(world.call("_scaled_financial_preview", 30.0)["power_cost"]) >= bill_auto:
        _fail("switched-off machines still hash or still draw power")
        return
    world.call("rgn_asic_place_cycle", "s19j_pro")
    while String(_info(world, "s19j_pro")["site"]) != "auto":
        world.call("rgn_asic_place_cycle", "s19j_pro")
    # Rivals buy by standing: a distressed rival takes cheap air, others do not.
    world.set("btc_price", 118000.0)
    var rivals: Array = world.get("rivals")
    var weak: Dictionary = rivals[0]
    # Weak on its own books: little cash, heavy debt, cash falling.
    weak["cash"] = 20000.0
    weak["debt"] = 3000000.0
    Dictionary(weak["personality"])["last_cash"] = 200000.0
    var band := String(world.call("_v193_rival_position", weak)["band"])
    var wants: Dictionary = world.call("_asic_rival_model", weak)
    if not band in ["DISTRESSED", "STRETCHED"] or String(wants["strategy"]) != "survival" or String(wants["cooling"]) != "air":
        _fail("weak rival should buy cheap air (%s, %s)" % [band, str(wants.get("name"))])
        return
    var q: Dictionary = world.call("rgn_asic_sale_quote", "s19j_pro", 20)
    if int(q.get("rival", -1)) < 0 or not String(q.get("strategy", "")) in ["survival", "payback"]:
        _fail("old air machines should sell to a weak or stable rival buying cheap air: %s" % str(q))
        return
    var unit_value := float(q["unit"])
    var broker := float(world.call("_asic_used_value", player["asic_lots"][0])) * 0.5
    if unit_value <= broker:
        _fail("a rival buyer should beat the broker")
        return
    weak = rivals[int(q["rival"])]
    var rival_cash := float(weak["cash"])
    var rival_machines := int(weak["machines"])
    var cash := float(player["cash"])
    var msg := String(world.call("rgn_asic_sell", "s19j_pro", 20))
    if int(_info(world, "s19j_pro")["count"]) != 180 or int(player["machines"]) != 380:
        _fail("sale did not remove exactly 20 S19j Pro: " + msg)
        return
    if not is_equal_approx(float(player["cash"]) - cash, float(q["total"])) or not is_equal_approx(rival_cash - float(weak["cash"]), float(q["total"])):
        _fail("sale money did not move between player and rival")
        return
    var got := 0
    for lot in weak["asic_lots"]:
        if String(lot["id"]) == "s19j_pro":
            got = int(lot["count"])
    if int(weak["machines"]) != rival_machines + 20 or got < 20:
        _fail("rival did not receive the machines")
        return
    if not str(world.get("rgn_news")).contains("buys 20 used Antminer S19j Pro"):
        _fail("no sale news")
        return
    print("LIVE ASIC SITES PASS: cheap site pool, AUTO placement, pinned switch-off, power bill follows placement, weak rival buys cheap air, used sale to a cheap-air buyer")
    quit(0)
