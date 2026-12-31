extends SceneTree
## Live check: the real-time clock (speeds, midnight settlement without a
## popup, waiting while a dialog is open, the halving slowdown and pause),
## the hours inside a day (policies, price curve, heat, flat contracts,
## curtailment), the living economy (events, moratorium, rival land,
## grid queue, rival contracts, hostile takeovers) and operator life decay.
const Intraday = preload("res://systems/intraday.gd")
const GameClock = preload("res://systems/game_clock.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("LIVE CLOCK FAIL: " + message)
    quit(1)

## Lit rooms at 23:00: a night picture on every building with power, none on a
## rival that was taken over, and HQ racks that go dark with the fleet.
func _night_buildings_problem(world: Node, lit: Array) -> String:
    var night: RefCounted = world.get("facility_night")
    var kinds := {}
    for l in lit:
        kinds[String((l as Dictionary)["kind"])] = true
    for kind in ["window", "neon", "door", "door_pool", "mast", "rack"]:
        if not kinds.has(kind):
            return "no %s light at night" % kind
    var entities: Array = world.get("entities")
    var hq := -1
    var rival := -1
    for i in range(entities.size()):
        var kind := String((entities[i] as Dictionary).get("kind", ""))
        if kind == "hq":
            hq = i
        elif kind == "rival" and rival < 0:
            rival = i
        if kind in ["hq", "rival", "partner", "machines", "bank", "land"] and not bool(night.call("has", i)):
            return "%s has no lit windows" % String((entities[i] as Dictionary).get("name", kind))
    var tint: Color = (world.get("clock_modulate") as CanvasModulate).color
    var bright: Color = world.call("night_bright", Color(0.8, 0.5, 0.2, 0.7))
    if not (bright * tint).is_equal_approx(Color(0.8, 0.5, 0.2, 0.7 * tint.a)):
        return "neon should keep its colour at night (%s)" % str(bright * tint)
    var rooms := int(night.call("lit_panes", hq))
    world.set("night_racks_on", false)
    world.call("_night_light_rooms", 23)
    var rooms_off := int(night.call("lit_panes", hq))
    world.set("night_racks_on", true)
    var data: Dictionary = (world.get("rivals") as Array)[int((entities[rival] as Dictionary)["rival_idx"])]
    var was = data.get("merged", false)
    data["merged"] = true
    world.call("_night_light_rooms", 23)
    var dark := not bool(night.call("has", rival))
    data["merged"] = was
    world.call("_night_light_rooms", 23)
    if rooms_off >= rooms or rooms_off == 0:
        return "only the HQ's racks should go dark with the fleet (%d rooms, %d without)" % [rooms, rooms_off]
    if not dark:
        return "a rival that was taken over should be dark"
    return ""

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
    world.set("econ_roll_override", 0.99)
    var player: Dictionary = world.get("player")
    player["cash"] = 50000000.0

    # Night lighting: on after dusk, off by day and at day speed or faster.
    if not (GameClock.night(0.5, GameClock.LIVE) == 0.0 and GameClock.night(23.0 / 24.0, GameClock.LIVE) == 1.0
            and GameClock.night(23.0 / 24.0, GameClock.DAY) == 0.0 and GameClock.night(18.9 / 24.0, GameClock.LIVE) > 0.0):
        _fail("night light curve is wrong")
        return
    var start_day = player.get("clock_day")
    var start_resume = world.get("clock_resume_speed")
    player["clock_day"] = 23.0 / 24.0
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_set_speed", GameClock.PAUSE)
    var lit: Array = world.call("night_light_points", 23.0 / 24.0)
    var lamps := 0
    for l in lit:
        if String((l as Dictionary)["kind"]) == "lamp":
            lamps += 1
    if lamps != int(world.get_meta("hashrace_campus_street_lights", -1)) or lamps == 0:
        _fail("every street light should glow at night (%d lit)" % lamps)
        return
    var night_problem := _night_buildings_problem(world, lit)
    if night_problem != "":
        _fail(night_problem)
        return
    world.call("clock_cycle_policy")
    while String(world.call("clock_policy")) != "skip_peak":
        world.call("clock_cycle_policy")
    var peak_on := bool(world.call("night_fleet_running", 17.0 / 24.0 + 1.0))
    var late_on := bool(world.call("night_fleet_running", 23.5 / 24.0 + 1.0))
    while String(world.call("clock_policy")) != "always":
        world.call("clock_cycle_policy")
    if peak_on or not late_on:
        _fail("rack lights should follow the run policy (peak %s, late %s)" % [peak_on, late_on])
        return
    if start_day == null:
        player.erase("clock_day")
    else:
        player["clock_day"] = start_day
    world.set("clock_resume_speed", start_resume)

    # Pure curves.
    var calm := Intraday.window(10.0, 1.0, {"policy": "always", "breakeven": 3.0})
    if not (is_equal_approx(calm["hash"], 1.0) and is_equal_approx(calm["energy"], 1.0) and absf(calm["power"] - 1.0) < 1e-6):
        _fail("ALWAYS on a winter day should be neutral: %s" % str(calm))
        return
    var skip := Intraday.window(10.0, 1.0, {"policy": "skip_peak", "breakeven": 3.0})
    if not (absf(skip["energy"] - 19.0 / 24.0) < 1e-6 and skip["power"] < skip["energy"]):
        _fail("skipping the peak should drop the priciest hours: %s" % str(skip))
        return
    var smart := Intraday.window(10.0, 1.0, {"policy": "smart", "breakeven": 0.9})
    if not (smart["energy"] < 1.0 and smart["energy"] > 0.0 and smart["power"] / smart["energy"] < 0.9):
        _fail("SMART should run only hours priced under breakeven: %s" % str(smart))
        return
    var hot := Intraday.window(205.0, 1.0, {"policy": "always", "breakeven": 3.0, "air_share": 1.0, "heat_bonus": 8.0})
    var cooled := Intraday.window(205.0, 1.0, {"policy": "always", "breakeven": 3.0, "air_share": 1.0, "heat_bonus": 8.0, "cooling_level": 3})
    if not (hot["hash"] < 0.99 and cooled["hash"] > hot["hash"]):
        _fail("heatwave afternoons should throttle air fleets; cooling should help: %s %s" % [str(hot), str(cooled)])
        return
    var call := [{"start": 10.0 + 17.0 / 24.0, "end": 10.0 + 20.0 / 24.0, "mult": 3.0}]
    var spiked := Intraday.window(10.0, 1.0, {"policy": "always", "breakeven": 3.0, "windows": call})
    var flat := Intraday.window(10.0, 1.0, {"policy": "always", "breakeven": 3.0, "windows": call, "flat": true})
    var dr := Intraday.window(10.0, 1.0, {"policy": "always", "breakeven": 3.0, "windows": call, "dr_enrolled": true})
    if not (spiked["power"] > 1.2 and is_equal_approx(flat["power"], 1.0) and absf(dr["energy"] - 21.0 / 24.0) < 1e-6):
        _fail("curtailment: market pays the spike, a fixed contract does not, DR switches off: %s %s %s" % [str(spiked), str(flat), str(dr)])
        return

    # The clock starts paused at 08:00 and does nothing while paused.
    if int(world.get("clock_speed")) != 0 or absf(float(world.call("clock_now")) - 8.0 / 24.0) > 1e-6:
        _fail("clock should open paused at 08:00")
        return
    world.call("clock_advance", 30.0)
    if absf(float(world.call("clock_now")) - 8.0 / 24.0) > 1e-6:
        _fail("paused clock moved")
        return
    # LIVE: 10 real seconds are 10 game minutes, one block, no settlement.
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_advance", 10.0)
    if absf(float(world.call("clock_now")) - (8.0 / 24.0 + 10.0 / 1440.0)) > 1e-6 or float(world.get("elapsed_campaign_days")) != 0.0:
        _fail("LIVE should move 10 game minutes in 10 s without settling")
        return
    # 1 DAY/SEC: one second crosses midnight and settles the day quietly.
    var energy_before := float(world.get("operator_energy"))
    var turn_before := int(world.get("turn"))
    world.call("clock_set_speed", GameClock.DAY)
    world.call("clock_advance", 1.0)
    var dialog: Control = world.get("dialog_panel")
    if not is_equal_approx(float(world.get("elapsed_campaign_days")), 1.0) or int(world.get("turn")) != turn_before + 1 or dialog.visible:
        _fail("midnight should settle one quiet chunk (elapsed %.3f, turn %d, popup %s)" % [world.get("elapsed_campaign_days"), world.get("turn"), dialog.visible])
        return
    if float(world.get("operator_energy")) >= energy_before:
        _fail("operator life should wear down as days pass (the life-ops fix)")
        return
    # A whole day settled by the clock matches one day's preview.
    var cash := float(player["cash"])
    var preview: Dictionary = world.call("_scaled_financial_preview", 1.0)
    world.call("clock_advance", 1.0)
    var got := float(player["cash"]) - cash
    if absf(got - float(preview["profit"])) > maxf(50.0, absf(float(preview["profit"])) * 0.05):
        _fail("a clock day paid %.0f, the day's preview said %.0f" % [got, float(preview["profit"])])
        return
    # Talking pauses time.
    dialog.visible = true
    var before := float(world.call("clock_now"))
    world.call("clock_advance", 1.0)
    if float(world.call("clock_now")) != before:
        _fail("clock ran while a dialog was open")
        return
    dialog.visible = false

    # Run policy is a choice the settlement honours.
    world.call("clock_cycle_policy")
    if String(world.call("clock_policy")) != "skip_peak":
        _fail("policy did not cycle")
        return
    var p_skip: Dictionary = world.call("_scaled_financial_preview", 1.0)
    if not (p_skip.has("intraday") and absf(float(p_skip["intraday"]["energy"]) - 19.0 / 24.0) < 1e-6):
        _fail("settlement ignored the run policy: %s" % str(p_skip.get("intraday", {})))
        return
    player["run_policy"] = "always"

    # Living economy: every event that can start, starts (roll 0).
    var power_before := float(world.call("_effective_power_cost"))
    var fees_before := float(world.get("average_fees_btc"))
    world.set("econ_roll_override", 0.0)
    world.call("settle_days", 1.0)
    world.set("econ_roll_override", 0.99)
    var active: Array = player.get("econ_events", [])
    var ids: Array = active.map(func(e: Dictionary) -> String: return String(e["id"]))
    for id in ["energy_crisis", "carbon_fee", "moratorium", "fee_spike", "grid_emergency"]:
        if not ids.has(id):
            _fail("event %s did not start: %s" % [id, str(ids)])
            return
    if float(world.call("_effective_power_cost")) < power_before * 1.3:
        _fail("energy crisis + carbon fee should lift power: %f -> %f" % [power_before, world.call("_effective_power_cost")])
        return
    if float(world.get("average_fees_btc")) < fees_before * 2.0:
        _fail("fee spike did not raise fees")
        return
    if (player.get("econ_curtail", []) as Array).is_empty():
        _fail("no curtailment call announced under a grid emergency")
        return
    var mor: Dictionary = {}
    for e in active:
        if String(e["id"]) == "moratorium":
            mor = e
    var mor_site := -1
    var regions_catalog = load("res://scripts/region_catalog.gd")
    for i in range(int(regions_catalog.site_count())):
        if String(regions_catalog.site_def(i).get("region", "")) == String(mor["region"]):
            mor_site = i
            break
    if mor_site < 0 or not String(world.call("rgn_build_module", mor_site, 0, "pod")).begins_with("Moratorium"):
        _fail("moratorium did not block a build in %s" % String(mor.get("region", "?")))
        return
    # A fixed contract shields from the crisis but not the carbon fee.
    world.call("rgn_sign_fixed", 2)
    var fixed_cost := float(world.call("_effective_power_cost"))
    if absf(fixed_cost - float(world.get("rgn_fixed_price")) * 1.07) > 1e-6:
        _fail("fixed contract should pay only the carbon fee: %f vs %f" % [fixed_cost, float(world.get("rgn_fixed_price"))])
        return
    world.set("rgn_fixed_price", 0.0)
    # Events end and undo their one-off effects.
    world.call("settle_days", 800.0)
    if not (player.get("econ_events", []) as Array).is_empty() or float(world.get("average_fees_btc")) > fees_before * 2.5:
        # Fees drift up ~1.5x in 800 days by themselves; an unremoved 3x
        # spike would leave them near 4.5x.
        _fail("events did not expire cleanly: %s fees %f vs %f" % [str(player.get("econ_events", [])), world.get("average_fees_btc"), fees_before])
        return

    # Rival-owned land: first press quotes, second pays the premium.
    var sites: Array = world.get("rgn_sites")
    var rivals: Array = world.get("rivals")
    var open_site := -1
    for i in range(sites.size()):
        if not bool(sites[i]["claimed"]) and _region_ok(regions_catalog, i, String(mor.get("region", ""))):
            open_site = i
            break
    (sites[open_site] as Dictionary)["rival_owner"] = 2
    rivals[2]["merged"] = false
    rivals[2]["receivership"] = false
    var quote := String(world.call("rgn_claim_site", open_site))
    if not quote.contains("Press again"):
        _fail("rival land should be quoted first: " + quote)
        return
    var premium := float(world.call("rgn_site_buyout_price", open_site))
    cash = float(player["cash"])
    var claimed := String(world.call("rgn_claim_site", open_site))
    if not bool(sites[open_site]["claimed"]) or float(player["cash"]) > cash - premium:
        _fail("buying rival land failed: " + claimed)
        return
    # The grid queue: rival megawatts make your substation dearer and slower.
    player["grid_queue_mw"] = 100.0
    var grid := String(world.call("rgn_order_grid", open_site))
    if not grid.contains("GRID QUEUE"):
        _fail("grid queue not applied: " + grid)
        return
    # A rival's own power contract shields its margin.
    rivals[3]["power_fixed"] = {"price": 0.031, "until": float(world.get("elapsed_campaign_days")) + 365.0}
    if absf(float(world.call("_econ_rival_power", rivals[3])) - 0.031) > 1e-6:
        _fail("rival fixed contract not used")
        return
    # Hostile takeover.
    var buyer: Dictionary = rivals[4]
    var target: Dictionary = rivals[5]
    buyer["cash"] = 5.0e8
    target["cash"] = 0.0
    target["receivership"] = true
    var machines := int(buyer["machines"]) + int(target["machines"])
    world.call("rgn_rival_takeover", 4, 5)
    if not bool(target["merged"]) or int(target["acquired_by"]) != 4 or int(buyer["machines"]) != machines:
        _fail("takeover did not merge the fleets")
        return
    var back: Array = player.get("founder_returns", [])
    if back.is_empty() or bool(back.back().get("grudge", true)):
        _fail("taken-over founder should come back without a grudge against you")
        return

    # Halving night: fast speeds slow down, the last blocks play live, and the
    # halving pauses the clock.
    var nh := float(world.call("rgn_next_halving_day"))
    world.call("settle_days", nh - 1.5 - float(world.get("elapsed_campaign_days")))
    world.call("clock_set_speed", GameClock.WEEK)
    world.call("clock_advance", 1.0)
    if int(world.get("clock_speed")) != GameClock.HOUR:
        _fail("approaching the halving should slow to an hour a second (speed %d)" % int(world.get("clock_speed")))
        return
    for i in range(30):
        world.call("clock_advance", 1.0)
        if int(world.get("clock_speed")) == GameClock.LIVE:
            break
    if int(world.get("clock_speed")) != GameClock.LIVE or float(world.call("clock_now")) > nh:
        _fail("the last blocks before the halving should play live")
        return
    var subsidy := float(world.get("block_subsidy_btc"))
    for i in range(40):
        world.call("clock_advance", 10.0)
        if int(world.get("clock_speed")) == GameClock.PAUSE:
            break
    if int(world.get("clock_speed")) != GameClock.PAUSE or float(world.get("block_subsidy_btc")) > subsidy * 0.51:
        _fail("the halving should cut the subsidy and pause (speed %d, subsidy %f -> %f)" % [int(world.get("clock_speed")), subsidy, world.get("block_subsidy_btc")])
        return
    print("LIVE CLOCK PASS: night lights, curves, paused start, live blocks, quiet midnight settlement, preview match, dialog pause, run policy, events, moratorium, contract shield, event expiry, rival land, grid queue, rival contracts, takeover, halving night")
    quit(0)

func _region_ok(catalog, i: int, blocked: String) -> bool:
    return String(catalog.site_def(i).get("region", "")) != blocked
