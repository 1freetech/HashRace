extends SceneTree
## Balance simulator: plays whole campaigns headless and reports whether the
## economy stays inside its targets. Run:
##   godot --headless --path Godot --script res://scripts/balance_sim.gd -- --runs 3 --years 12 --out ../docs/balance-report.md
## Options: --runs N (seeds per market and player mode), --years Y,
## --markets bull,bear,crash, --out PATH (markdown report; stdout always).
##
## Player modes: "passive" never acts; "builder" buys the fastest-payback
## machine on sale into free room each quarter (half its cash at most) and
## adds grid power when room runs out. Rivals and markets run as in play.

const Catalog = preload("res://systems/asic_catalog.gd")
const Standing = preload("res://systems/company_standing.gd")
const Economy = preload("res://systems/halving_economy.gd")

## Mining margin: revenue per TH/s against the typical network machine's
## power cost. Below 0.8 the network bleeds; above 3.5 mining is free money.
## Hashprice in dollars falls as machines improve, so the ratio is the target.
const MARGIN_BAND := Vector2(0.8, 3.5)
## Hoarding: a rival sitting on more than this many months of running costs.
const RIVAL_RUNWAY_MONTHS := 36.0

var opts := {"runs": 2, "years": 12, "markets": ["bull", "bear", "crash"], "out": ""}
var results: Array = []

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    for i in range(args.size()):
        match args[i]:
            "--runs": opts["runs"] = int(args[i + 1])
            "--years": opts["years"] = int(args[i + 1])
            "--markets": opts["markets"] = String(args[i + 1]).split(",")
            "--out": opts["out"] = String(args[i + 1])
    call_deferred("_run")

func _run() -> void:
    var started := Time.get_ticks_msec()
    for market in opts["markets"]:
        for r in range(int(opts["runs"])):
            for mode in ["passive", "builder"]:
                var res: Dictionary = await _campaign(String(market), mode, 1000 + r)
                results.append(res)
                print("BALANCE RUN %s %s seed %d: final BTC $%dk, hashprice $%.0f/PH/day, receiverships %d, player net worth $%dk (%s)" % [
                    market, mode, 1000 + r, int(res["final"]["btc"] / 1000.0), float(res["final"]["hashprice_ph"]),
                    int(res["final"]["receiverships"]), int(res["final"]["player_worth"] / 1000.0), String(res["final"]["player_band"])])
    var report := _report(float(Time.get_ticks_msec() - started) / 1000.0)
    print(report)
    if String(opts["out"]) != "":
        var path := String(opts["out"])
        if not path.is_absolute_path():
            path = ProjectSettings.globalize_path("res://").path_join(path).simplify_path()
        DirAccess.make_dir_recursive_absolute(path.get_base_dir())
        var f := FileAccess.open(path, FileAccess.WRITE)
        if f != null:
            f.store_string(report)
            f.close()
            print("BALANCE REPORT WRITTEN: " + path)
        else:
            print("BALANCE REPORT NOT WRITTEN: cannot open " + path)
    quit(0)

func _campaign(market: String, mode: String, run_seed: int) -> Dictionary:
    seed(run_seed)
    set_meta("hashrace_campaign_regression", true)
    set_meta("hashrace_campaign_years", int(opts["years"]))
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", market)
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(8):
        await process_frame
    world.set("turn_length_idx", 3)
    world.call("_recalculate_campaign_turns")
    var start_cash := {}
    for rival in world.get("rivals"):
        start_cash[String(rival["name"])] = maxf(float(rival["cash"]), 1.0)
    var years: Array = []
    var quarters := int(opts["years"]) * 4
    for q in range(quarters):
        if bool(world.get("campaign_complete")):
            break
        if mode == "builder":
            _build(world)
        world.call("_end_quarter")
        world.call("_end_quarter")
        if q % 4 == 3:
            years.append(_snapshot(world, start_cash))
    var res := {"market": market, "mode": mode, "seed": run_seed, "years": years,
        "final": years[-1] if not years.is_empty() else _snapshot(world, start_cash)}
    root.remove_child(world)
    world.free()
    return res

func _build(world: Node) -> void:
    var player: Dictionary = world.get("player")
    var best_id := ""
    var best_payback := INF
    for m in world.call("_asic_on_sale"):
        var model: Dictionary = m
        player["asic_model"] = String(model["id"])
        var days := float(world.call("rgn_asic_quote", model)["now"]["payback_days"])
        if days > 0.0 and days < best_payback:
            best_payback = days
            best_id = String(model["id"])
    if best_id == "":
        return
    player["asic_model"] = best_id
    var room := int(world.call("rgn_miner_room"))
    var unit := float(world.call("_rgn_unit_price"))
    var n := mini(room, int(floor(float(player["cash"]) * 0.5 / maxf(1.0, unit))))
    if n > 0:
        world.call("rgn_buy_miners", n)
    elif room <= 0 and world.has_method("_buy_power"):
        var cost := 26000.0 + float(player["mw"]) * 42000.0
        if float(player["cash"]) > cost * 3.0:
            world.call("_buy_power")

func _snapshot(world: Node, start_cash: Dictionary) -> Dictionary:
    var btc := float(world.get("btc_price"))
    var network := float(world.get("network_hashrate_th"))
    var reward := float(world.get("block_subsidy_btc")) + float(world.get("average_fees_btc"))
    var frontier := float(world.call("_asic_frontier"))
    var bands := {}
    var receiverships := 0
    var max_cash_x := 0.0
    var cash_x: Array = []
    var debt := 0.0
    var cash := 0.0
    var jth_ratio: Array = []
    var runway: Array = []
    var power := 0.055 * float(world.get("energy_market_index"))
    for rival in world.get("rivals"):
        # A company swallowed in a hostile takeover failed too.
        if bool(rival.get("merged", false)) and int(rival.get("acquired_by", -1)) >= 0:
            receiverships += 1
            continue
        if bool(rival.get("merged", false)):
            continue
        if bool(rival.get("receivership", false)):
            receiverships += 1
            continue
        var band := String(world.call("_v193_rival_position", rival)["band"])
        bands[band] = int(bands.get(band, 0)) + 1
        # A founder's comeback company starts its own baseline.
        if not start_cash.has(String(rival["name"])):
            start_cash[String(rival["name"])] = maxf(float(rival["cash"]), 1.0)
        var x := float(rival["cash"]) / float(start_cash[String(rival["name"])])
        cash_x.append(x)
        max_cash_x = maxf(max_cash_x, x)
        debt += float(rival.get("debt", 0.0))
        cash += float(rival["cash"])
        var opex := 0.0
        for lot in rival.get("asic_lots", []):
            opex += float(lot["count"]) * (0.38 + float(lot["kw"]) * 1.06 * 24.0 * power)
        runway.append(float(rival["cash"]) / maxf(opex * 30.0, 1.0))
        var fj := Standing.fleet_jth(rival.get("asic_lots", []))
        if fj > 0.0:
            jth_ratio.append(fj / frontier)
    cash_x.sort()
    jth_ratio.sort()
    runway.sort()
    var player: Dictionary = world.get("player")
    var standing: Dictionary = world.call("rgn_company_standing")
    return {
        "year": float(world.get("elapsed_campaign_days")) / 365.0, "btc": btc, "network_eh": network / 1e6,
        "hashprice_ph": 144.0 * reward * btc / network * 1000.0, "halvings": int(world.get("run_halvings")),
        "margin_ratio": Economy.network_margin_ratio(btc, network, reward, power, float(world.get("elapsed_campaign_days"))),
        "rival_runway_median": runway[runway.size() / 2] if not runway.is_empty() else 0.0,
        "frontier": frontier, "bands": bands, "receiverships": receiverships,
        "rival_cash_x_median": cash_x[cash_x.size() / 2] if not cash_x.is_empty() else 0.0,
        "rival_cash_x_max": max_cash_x, "rival_debt_to_cash": debt / maxf(cash, 1.0),
        "rival_jth_x_median": jth_ratio[jth_ratio.size() / 2] if not jth_ratio.is_empty() else 0.0,
        "player_worth": float(world.call("_asset_value")) - float(player.get("debt", 0.0)),
        "player_machines": int(player.get("machines", 0)), "player_band": String(standing["band"]),
    }

func _median(values: Array) -> float:
    if values.is_empty():
        return 0.0
    var v := values.duplicate()
    v.sort()
    return float(v[v.size() / 2])

func _report(seconds: float) -> String:
    var lines: Array = []
    lines.append("# Hash Race balance report")
    lines.append("")
    lines.append("%d campaigns of %d years (quarterly turns), %d seed(s) per market and player mode, %.0f s." % [results.size(), int(opts["years"]), int(opts["runs"]), seconds])
    lines.append("")
    lines.append("## Year by year (median across runs)")
    lines.append("")
    lines.append("| Market | Year | BTC | Network EH/s | Hashprice $/PH/day | Mining margin x power | Rival cash x start (median / max) | Rival runway months | Rival fleet J/TH x frontier | Receiverships |")
    lines.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
    for market in opts["markets"]:
        var runs := results.filter(func(r: Dictionary) -> bool: return String(r["market"]) == String(market))
        var n_years := 0
        for r in runs:
            n_years = maxi(n_years, (r["years"] as Array).size())
        for y in range(n_years):
            if y % 2 == 1 and y != n_years - 1:
                continue
            var rows: Array = []
            for r in runs:
                if y < (r["years"] as Array).size():
                    rows.append(r["years"][y])
            lines.append("| %s | %d | $%dk | %d | $%.0f | %.2f | %.1f / %.1f | %.0f | %.2f | %.1f |" % [market, y + 1,
                int(_median(rows.map(func(s): return s["btc"])) / 1000.0), int(_median(rows.map(func(s): return s["network_eh"]))),
                _median(rows.map(func(s): return s["hashprice_ph"])), _median(rows.map(func(s): return s["margin_ratio"])),
                _median(rows.map(func(s): return s["rival_cash_x_median"])),
                _median(rows.map(func(s): return s["rival_cash_x_max"])), _median(rows.map(func(s): return s["rival_runway_median"])),
                _median(rows.map(func(s): return s["rival_jth_x_median"])),
                _median(rows.map(func(s): return s["receiverships"]))])
    lines.append("")
    lines.append("## Final rival standings and player outcome")
    lines.append("")
    lines.append("| Market | Player | Seed | Rival bands | Receiverships | Rival debt / cash | Player net worth | Player machines | Player standing |")
    lines.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
    for r in results:
        var f: Dictionary = r["final"]
        lines.append("| %s | %s | %d | %s | %d | %.2f | $%dk | %d | %s |" % [r["market"], r["mode"], int(r["seed"]),
            ", ".join((f["bands"] as Dictionary).keys().map(func(k): return "%s %d" % [k, f["bands"][k]])),
            int(f["receiverships"]), float(f["rival_debt_to_cash"]), int(float(f["player_worth"]) / 1000.0), int(f["player_machines"]), f["player_band"]])
    lines.append("")
    lines.append("## Targets")
    lines.append("")
    var checks: Array = []
    var ratios: Array = []
    for r in results:
        for snap in r["years"]:
            ratios.append(float(snap["margin_ratio"]))
    ratios.sort()
    var lo: float = ratios[0] if not ratios.is_empty() else 0.0
    var hi: float = ratios[-1] if not ratios.is_empty() else 0.0
    checks.append(["Typical miner earns %.1f-%.1fx its power cost every year" % [MARGIN_BAND.x, MARGIN_BAND.y], lo >= MARGIN_BAND.x and hi <= MARGIN_BAND.y, "range %.2f-%.2fx" % [lo, hi]])
    var runways: Array = results.map(func(r): return float(r["final"]["rival_runway_median"]))
    checks.append(["Rivals reinvest: median rival holds under %d months of running costs at the end" % int(RIVAL_RUNWAY_MONTHS), _median(runways) <= RIVAL_RUNWAY_MONTHS, "median %.0f months" % _median(runways)])
    var hard_failures := 0
    for r in results:
        if String(r["market"]) in ["bear", "crash"]:
            hard_failures += int(r["final"]["receiverships"])
    checks.append(["Bear or crash markets put at least one rival into receivership", hard_failures > 0, "%d across bear/crash runs" % hard_failures])
    var stale: Array = results.map(func(r): return float(r["final"]["rival_jth_x_median"]))
    checks.append(["Rival fleets renew: median fleet under 3x the frontier's J/TH at the end", _median(stale) < 3.0, "median %.2fx" % _median(stale)])
    var builder_wins := 0
    var pairs := 0
    for r in results:
        if String(r["mode"]) != "builder":
            continue
        for p in results:
            if String(p["mode"]) == "passive" and String(p["market"]) == String(r["market"]) and int(p["seed"]) == int(r["seed"]):
                pairs += 1
                if float(r["final"]["player_worth"]) > float(p["final"]["player_worth"]):
                    builder_wins += 1
    checks.append(["Building beats doing nothing in most campaigns", pairs > 0 and builder_wins * 2 > pairs, "%d of %d" % [builder_wins, pairs]])
    lines.append("| Target | Result | Measured |")
    lines.append("| --- | --- | --- |")
    for c in checks:
        lines.append("| %s | %s | %s |" % [c[0], "PASS" if bool(c[1]) else "WARN", c[2]])
    return "\n".join(lines) + "\n"
