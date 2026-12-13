extends SceneTree
## Live check: rival founders who remember you. Outbid one at a used auction
## and they undercut your next power deal; a founder who outbids you takes the
## lot; rescue one and they become an ally who sends deals and a power tip;
## buy one out and the founder comes back with a new company and a grudge;
## memory survives save and load.
const Save = preload("res://systems/campaign_save.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("LIVE FOUNDERS FAIL: " + message)
    quit(1)

func _idx(world: Node, name: String) -> int:
    var rivals: Array = world.get("rivals")
    for i in range(rivals.size()):
        if String(rivals[i]["name"]) == name:
            return i
    return -1

func _only_bidder(world: Node, keep: int) -> void:
    var rivals: Array = world.get("rivals")
    for i in range(rivals.size()):
        rivals[i]["cash"] = 10000000.0 if i == keep else 0.0

func _clean(slot: String) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(slot + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))

func _run() -> void:
    set_meta("hashrace_campaign_regression", true)
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    var slot := Save.slot(self)
    _clean(slot)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(8):
        await process_frame
    var player: Dictionary = world.get("player")
    var rivals: Array = world.get("rivals")
    # Keep the living economy (events, land grabs, takeovers) out of this test.
    world.set("econ_roll_override", 0.99)
    player["cash"] = 50000000.0
    player["mw"] = 5.0
    player["machine_capacity"] = int(player.get("machine_capacity", 0)) + 3000

    # Founders: named people with personalities.
    var zero := _idx(world, "Zerohour")
    var hex := _idx(world, "Hexforge")
    var neon := _idx(world, "Neon Halo")
    if zero < 0 or hex < 0 or neon < 0:
        _fail("rival roster changed")
        return
    var checks := {zero: ["Kit Ramsey", "risk_taker"], hex: ["Ada Brandt", "engineer"], neon: ["Lux Moreau", "showboat"]}
    for idx in checks:
        var f: Dictionary = world.call("_founder", rivals[idx])
        if String(f["name"]) != String(checks[idx][0]) or String(f["archetype"]) != String(checks[idx][1]):
            _fail("founder of %s is %s" % [rivals[idx]["name"], str(f)])
            return

    # Outbid Zerohour at a used auction: you pay a premium, Kit holds a grudge.
    _only_bidder(world, zero)
    world.set("founder_auction_roll", 0.0)
    var rel_before := int(world.call("_v165_rival_relationship", zero))
    var cash_before := float(player["cash"])
    var orders_before := (world.get("rgn_orders") as Array).size()
    var msg := String(world.call("rgn_order_used_miners", 100))
    var cost := float(world.call("_rgn_unit_price")) * 0.65 * 100.0
    if not msg.contains("CONTESTED") or (world.get("rgn_orders") as Array).size() != orders_before + 1:
        _fail("used auction not contested: " + msg)
        return
    if float(player["cash"]) >= cash_before - cost * 1.03:
        _fail("no auction premium paid (%f of %f)" % [cash_before - float(player["cash"]), cost])
        return
    var mem: Dictionary = world.call("_founder_memory", rivals[zero])
    if String(mem["revenge"]) != "power" or float(mem["grudge"]) < 20.0 or int(world.call("_v165_rival_relationship", zero)) >= rel_before:
        _fail("Kit should hold a grudge after being outbid: %s" % str(mem))
        return

    # A grudge makes them greedy at the table.
    var ctx := {"opponent_greed": 40, "player_leverage": 50, "deal_value_usd": 10000.0}
    world.call("_founder_adjust_deal", zero, "hosting", ctx)
    if int(ctx["opponent_greed"]) <= 40 or int(ctx["player_leverage"]) >= 50:
        _fail("grudge did not harden the negotiation: %s" % str(ctx))
        return

    # Your next power deal: Kit undercuts it.
    world.set("rgn_fixed_price", 0.0)
    msg = String(world.call("rgn_sign_fixed", 3))
    var undercut := float(world.get("rgn_fixed_price"))
    if not msg.contains("UNDERCUT") or String(mem["revenge"]) != "":
        _fail("grudge did not undercut the power deal: " + msg)
        return
    world.set("rgn_fixed_price", 0.0)
    world.call("rgn_sign_fixed", 3)
    var clean := float(world.get("rgn_fixed_price"))
    if undercut <= clean * 1.02:
        _fail("undercut rate %f not above clean rate %f" % [undercut, clean])
        return

    # When you can't cover the premium, the founder takes the lot.
    _only_bidder(world, zero)
    var lot_cost := float(world.call("_rgn_unit_price")) * 0.65 * 50.0
    player["cash"] = lot_cost * 1.01
    var zero_machines := int(rivals[zero]["machines"])
    orders_before = (world.get("rgn_orders") as Array).size()
    msg = String(world.call("rgn_order_used_miners", 50))
    if not msg.begins_with("OUTBID") or int(rivals[zero]["machines"]) != zero_machines + 50 or (world.get("rgn_orders") as Array).size() != orders_before:
        _fail("rival should have won the lot: " + msg)
        return
    player["cash"] = 50000000.0

    # Hexforge collapses; the rep offers a rescue.
    var hx: Dictionary = rivals[hex]
    hx["cash"] = 0.0
    hx["debt"] = 2000000.0
    hx["receivership"] = true
    var actions: Array = []
    world.call("_founder_decorate_rep", hex, actions)
    if actions.is_empty() or not String(actions[0]["label"]).begins_with("RESCUE"):
        _fail("no rescue offered for a company in receivership: %s" % str(actions))
        return
    var rescue := float(world.call("rgn_founder_rescue_cost", hex))
    cash_before = float(player["cash"])
    msg = String(world.call("rgn_founder_rescue", hex))
    var hmem: Dictionary = world.call("_founder_memory", hx)
    if not msg.begins_with("RESCUE") or bool(hx["receivership"]) or not bool(hmem["ally"]) or not is_equal_approx(float(player["cash"]), cash_before - rescue):
        _fail("rescue failed: " + msg)
        return

    # Allies never bid against you.
    _only_bidder(world, hex)
    world.set("founder_auction_roll", 0.0)
    if not (world.call("_founder_auction_contest", 1000.0) as Dictionary).is_empty():
        _fail("an ally bid against you")
        return

    # Allies send deals: a lot at a friend's price, then a power tip.
    var s21: Dictionary = {}
    for m in world.call("_asic_models"):
        if String(m["id"]) == "s21":
            s21 = m
    hx["asic_lots"] = [world.call("_asic_lot_for", s21, 300)]
    hx["machines"] = 300
    world.set("founder_ally_roll", 0.0)
    world.call("_founders_month")
    var offer: Dictionary = hmem["offer"]
    if offer.is_empty() or int(offer["count"]) < 5:
        _fail("ally sent no machine deal")
        return
    world.call("_founders_month")
    if (player.get("founder_power_tip", {}) as Dictionary).is_empty():
        _fail("ally sent no power tip")
        return
    var mine := int(player["machines"])
    msg = String(world.call("rgn_founder_take_offer", hex))
    if not msg.begins_with("ALLY DEAL") or int(player["machines"]) != mine + int(offer["count"]):
        _fail("ally deal not delivered: " + msg)
        return
    world.set("rgn_fixed_price", 0.0)
    msg = String(world.call("rgn_sign_fixed", 3))
    if not msg.contains("ALLY TIP") or float(world.get("rgn_fixed_price")) >= clean * 0.99:
        _fail("power tip not applied: " + msg)
        return

    # Buy Neon Halo out; Lux comes back a year later with a grudge.
    world.set("merger_used", false)
    var nh: Dictionary = rivals[neon]
    nh["cash"] = 1000.0
    nh["sats"] = 0.0
    nh["mw"] = 0.1
    nh["acres"] = 1.0
    nh["machines"] = 10
    # The board's acceptance is a dice roll: keep offering until it accepts.
    for attempt in range(40):
        if bool(nh["merged"]):
            break
        player["cash"] = 50000000.0
        world.call("_merge_rival", neon)
    if not bool(nh["merged"]) or (player.get("founder_returns", []) as Array).size() != 1:
        _fail("buyout did not schedule the founder's return: merged=%s news=%s returns=%s" % [nh["merged"], world.get("company_news"), str(player.get("founder_returns", []))])
        return
    world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 400.0)
    world.call("_founders_month")
    var nmem: Dictionary = world.call("_founder_memory", nh)
    if bool(nh["merged"]) or String(nh["name"]) != "Afterglow Hash" or String(nmem["revenge"]) != "power" or int(nh["machines"]) <= 0:
        _fail("founder did not come back: %s %s" % [nh["name"], str(nmem)])
        return
    var lines: Array = world.call("rgn_founder_lines")
    if lines.size() != rivals.size() or not str(lines).contains("Afterglow Hash"):
        _fail("founder report: %s" % str(lines))
        return

    # Memory survives save and load.
    if not bool(world.call("_run_save")):
        _fail("save failed")
        return
    change_scene_to_file("res://scenes/campaign_setup.tscn")
    await scene_changed
    current_scene.call("_run_load")
    await scene_changed
    for i in range(8):
        await process_frame
    var loaded: Array = current_scene.get("rivals")
    if String(loaded[neon]["name"]) != "Afterglow Hash" or not bool(loaded[hex]["founder_memory"]["ally"]):
        _fail("founder memory lost across save and load")
        return
    _clean(slot)
    print("LIVE FOUNDERS PASS: founders, contested auction, grudge at the table, undercut power deal, founder wins a lot, rescue, ally deal and tip, buyout comeback, save/load")
    quit(0)
