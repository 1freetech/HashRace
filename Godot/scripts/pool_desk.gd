extends "res://scripts/desk_kit.gd"
## v0.226 The mining pool desk (F8): found a pool from a one-click setup,
## watch its members, blocks and luck, tune its payout scheme, fee and
## servers with a live preview, and read how pools work.

const POOL = preload("res://systems/mining_pool.gd")
const PMARKET = preload("res://systems/pool_market.gd")

var sel_scheme := ""
var sel_fee := -1.0
var sel_tier := ""

func setup(owner_world: Node) -> void:
    build(owner_world, "MINING POOL  //  your own pool, its members and its luck", Color("7fe3ff"),
        [["pool", "YOUR POOL"], ["settings", "SETTINGS"], ["market", "CHOOSE YOUR MINING POOL"], ["how", "HOW POOLS WORK"]], "F8")

func open(start_tab: String = "") -> void:
    sel_scheme = ""
    super.open(start_tab)

func _sync_sel() -> void:
    var st: Dictionary = world.call("pool_state")
    if sel_scheme == "":
        sel_scheme = String(st.get("scheme", "pplns"))
        sel_fee = float(st.get("fee", 1.0))
        sel_tier = String(st.get("tier", "basic"))

func render() -> void:
    var open_now := bool(world.call("pool_open"))
    var st: Dictionary = world.call("pool_state")
    if open_now:
        var own := float(world.call("pool_own_th"))
        var total := float(st["member_th"]) + own
        summary.text = "%s  •  %s in the pool (%.3f%% of the network)  •  %s %.1f%%  •  %s servers  •  reputation %d/100" % [String(st["name"]),
            String(world.call("hr_text", total)), total / maxf(1.0, float(world.get("network_hashrate_th"))) * 100.0,
            String(POOL.scheme(String(st["scheme"]))["name"]), float(st["fee"]), String(POOL.tier(String(st["tier"]))["name"]), int(st["rep"])]
    else:
        summary.text = "Run a pool: other miners point their hashrate at your servers, and you keep a fee on every block the pool finds."
    match tab:
        "settings":
            _settings(open_now)
        "how":
            _how()
        "market":
            _market()
        _:
            if open_now:
                _overview(st)
            else:
                _found()

func _found() -> void:
    var req: Dictionary = world.call("pool_requirements")
    heading("START A POOL")
    var c := card(Color(0.05, 0.07, 0.09), true)
    for l in req["lines"]:
        text(c, ("✓  " if bool(l[0]) else "✗  ") + String(l[1]), 1300.0, 15, GREEN if bool(l[0]) else RED)
    text(c, "Founding costs %s. Pick a setup below: you can change every setting later on the SETTINGS tab." % money(POOL.FOUND_COST), 1300.0, 14, DIM)
    heading("CHOOSE A SETUP", AMBER)
    for id in POOL.PRESET_ORDER:
        var p: Dictionary = POOL.PRESETS[id]
        var pv: Dictionary = world.call("pool_preview", String(p["scheme"]), float(p["fee"]), String(p["tier"]))
        var row := card()
        var left := VBoxContainer.new()
        row.add_child(left)
        text(left, "%s%s" % [String(p["name"]).to_upper(), "  ★ RECOMMENDED FOR A FIRST POOL" if id == "starter" else ""], 820.0, 17, GOLD if id == "starter" else INK)
        text(left, "%s payouts at a %.1f%% fee, %s servers. %s" % [String(POOL.scheme(String(p["scheme"]))["name"]), float(p["fee"]), String(POOL.tier(String(p["tier"]))["name"]), String(p["blurb"])], 820.0, 14, DIM)
        text(left, "After a few months: about %s of members, %.1f blocks a month, %s a month on average  •  luck risk %s%s" % [String(world.call("hr_text", float(pv["target_th"]))), float(pv["blocks"]), money(float(pv["avg_profit"])), String(pv["risk"]),
            ("  •  needs %s cash in reserve" % money(float(pv["reserve"]))) if float(pv["reserve"]) > 0.0 else ""], 820.0, 14, CYAN)
        act(row, "FOUND WITH %s" % String(p["name"]).to_upper(), bool(req["ok"]), func() -> void: do(world.call("pool_found", id)), 260.0)

func _overview(st: Dictionary) -> void:
    var last: Dictionary = st.get("last", {})
    var top := card()
    var a := VBoxContainer.new()
    top.add_child(a)
    var own := float(world.call("pool_own_th"))
    text(a, "MEMBERS  %s   +  YOUR OWN  %s" % [String(world.call("hr_text", float(st["member_th"]))), String(world.call("hr_text", own))], 640.0, 17, GREEN)
    var pv: Dictionary = world.call("pool_preview", String(st["scheme"]), float(st["fee"]), String(st["tier"]))
    var target := float(pv["target_th"])
    var trend := "growing toward" if target > float(st["member_th"]) * 1.02 else ("shrinking toward" if target < float(st["member_th"]) * 0.98 else "settled at")
    text(a, "Members are %s %s with your current settings." % [trend, String(world.call("hr_text", target))], 640.0, 14, DIM)
    var rep := HBoxContainer.new()
    a.add_child(rep)
    text(rep, "REPUTATION %d/100" % int(st["rep"]), 180.0, 14, INK)
    meter(rep, float(st["rep"]) / 100.0, 300.0, GREEN if float(st["rep"]) >= 50.0 else AMBER)
    text(a, "Running %d months  •  earned %s so far  •  worth about %s" % [int(st["months"]), money(float(st["earned"])), money(float(world.call("pool_value")))], 640.0, 14, DIM)
    var b := VBoxContainer.new()
    top.add_child(b)
    if last.is_empty():
        text(b, "LAST MONTH: no month settled yet. The first month's blocks, payouts and fee income show here.", 640.0, 15, DIM)
    else:
        var luck := float(last["luck"])
        text(b, "LAST MONTH: found %d blocks, expected %.1f  →  luck %+.0f%%" % [int(round(float(last["found"]))), float(last["expected"]), (luck - 1.0) * 100.0], 640.0, 16, GREEN if luck >= 1.0 else AMBER)
        text(b, "Paid members %s  •  pool revenue %s  •  servers %s  •  profit %s" % [money(float(last["member_paid"])), money(float(last["revenue"])), money(float(last["cost"])), money(float(last["profit"]))], 640.0, 14, INK)
        var why := "Under %s you keep the fee and the luck: lucky months pay extra, unlucky ones cost you." % String(POOL.scheme(String(st["scheme"]))["name"]) if String(st["scheme"]) != "pplns" else "Under PPLNS members share the luck, so your income is just the fee on what the pool found."
        text(b, why, 640.0, 13, DIM)
    var chart := Bars.new()
    chart.custom_minimum_size = Vector2(1350.0, 170.0)
    chart.caption = "BLOCKS A MONTH: grey = expected from your hashrate share, green/orange = actually found (luck)"
    var rows: Array = []
    var i := 0
    for h in st.get("history", []):
        i += 1
        rows.append(["M%d" % (int(st["months"]) - (st["history"] as Array).size() + i), float(h["expected"]), float(h["found"])])
    chart.rows = rows
    body.add_child(chart)
    var tip := card(Color(0.08, 0.07, 0.03))
    text(tip, String(world.call("pool_advice")), 1100.0, 15, GOLD)
    act(tip, "CHANGE SETTINGS", true, func() -> void: set_tab("settings"), 180.0)
    heading("BIGGEST MEMBERS")
    var m := card(Color(0.05, 0.07, 0.09), true)
    var members: Array = world.call("pool_members")
    if members.is_empty():
        text(m, "No members yet: miners shopping for a pool will start pointing at yours over the first months.", 1300.0, 14, DIM)
    for row in members:
        text(m, "%s  •  %s" % [String(row[0]), String(world.call("hr_text", float(row[1])))], 1300.0, 14, INK)
    var ev: Array = st.get("events", [])
    if not ev.is_empty():
        heading("RECENT EVENTS", AMBER)
        var e := card(Color(0.05, 0.07, 0.09), true)
        for line in ev:
            text(e, String(line), 1300.0, 14, INK)
    var end := card()
    text(end, "Shutting the pool down sends every member to other pools. Your own machines keep mining as before.", 1100.0, 13, DIM)
    act(end, "SHUT DOWN POOL", true, func() -> void: do(world.call("pool_shut_down")), 180.0)

func _settings(open_now: bool) -> void:
    if not open_now:
        heading("Found a pool first (YOUR POOL tab). These settings explain each choice.", AMBER)
    _sync_sel()
    heading("QUICK SETUPS")
    var q := card()
    for id in POOL.PRESET_ORDER:
        var p: Dictionary = POOL.PRESETS[id]
        act(q, "%s%s" % [String(p["name"]).to_upper(), "  ★" if id == "starter" else ""], true, func() -> void:
            sel_scheme = String(p["scheme"])
            sel_fee = float(p["fee"])
            sel_tier = String(p["tier"])
            refresh(), 200.0)
    text(q, "A quick setup fills in all three choices below; nothing changes until you press APPLY.", 460.0, 13, DIM)
    var opts: Array = []
    for id in POOL.SCHEME_ORDER:
        opts.append([id, String(POOL.SCHEMES[id]["name"]), String(POOL.SCHEMES[id]["blurb"])])
    option_row("PAYOUT SCHEME", opts, sel_scheme, "pplns", func(id: String) -> void:
        sel_scheme = id
        refresh())
    var fc := card(Color(0.05, 0.07, 0.09))
    text(fc, "POOL FEE", 210.0, 15, CYAN)
    for d in [-0.5, -0.1]:
        act(fc, "%+.1f" % d, true, func() -> void:
            sel_fee = clampf(snappedf(sel_fee + d, 0.1), POOL.FEE_MIN, POOL.FEE_MAX)
            refresh(), 70.0)
    text(fc, "%.1f%%" % sel_fee, 80.0, 22, GOLD)
    for d in [0.1, 0.5]:
        act(fc, "%+.1f" % d, true, func() -> void:
            sel_fee = clampf(snappedf(sel_fee + d, 0.1), POOL.FEE_MIN, POOL.FEE_MAX)
            refresh(), 70.0)
    text(fc, "What you keep of every block's payout. Miners compare fees: the usual fee for %s is %.1f%%. Lower draws members, higher earns more from each." % [String(POOL.scheme(sel_scheme)["name"]), float(POOL.scheme(sel_scheme)["fee_norm"])], 560.0, 13, DIM)
    opts = []
    for id in POOL.TIER_ORDER:
        var t: Dictionary = POOL.TIERS[id]
        opts.append([id, "%s  %s/mo" % [String(t["name"]), money(float(t["cost"]))], "%s Stale shares %.1f%%, DDoS risk %d%% a month." % [String(t["blurb"]), float(t["stale"]) * 100.0, int(float(t["ddos"]) * 100.0)]])
    option_row("SERVERS", opts, sel_tier, "basic", func(id: String) -> void:
        sel_tier = id
        refresh())
    var pv: Dictionary = world.call("pool_preview", sel_scheme, sel_fee, sel_tier)
    heading("WHAT YOU'LL GET", GOLD)
    var w := card(Color(0.08, 0.07, 0.03), true)
    text(w, "Members settle at about %s  •  the pool finds %.1f blocks a month  •  appeal %.2f (higher pulls more miners)" % [String(world.call("hr_text", float(pv["target_th"]))), float(pv["blocks"]), float(pv["appeal"])], 1300.0, 15, INK)
    text(w, "Average month: %s profit  •  a bad-luck month (about 1 in 40): %s lower  •  luck risk: %s" % [money(float(pv["avg_profit"])), money(float(pv["bad_month"])), String(pv["risk"])], 1300.0, 15, GREEN if float(pv["avg_profit"]) >= 0.0 else RED)
    if float(pv["reserve"]) > 0.0:
        var cash := float((world.get("player") as Dictionary).get("cash", 0.0))
        text(w, "%s needs %s cash in reserve to ride out bad luck; you have %s." % [String(POOL.scheme(sel_scheme)["name"]), money(float(pv["reserve"])), money(cash)], 1300.0, 14, GREEN if cash >= float(pv["reserve"]) else RED)
    var row := card()
    act(row, "APPLY", open_now, func() -> void: do(world.call("pool_set", sel_scheme, sel_fee, sel_tier)), 200.0)
    text(row, "Moving servers costs one month of the new servers up front. Scheme and fee changes are free.", 900.0, 13, DIM)

func _how() -> void:
    var lines := [
        ["WHAT A POOL IS", "A single miner might wait years to find a block on their own. A pool combines many miners' hashrate so blocks come every few days, and pays each miner for their share of the work. You run the servers and keep a fee."],
        ["SHARES", "Miners send \"shares\": easier proofs of work that show how hard each one is hashing. The pool pays by shares. A share that arrives too late (a stale share) is wasted, so better servers waste less."],
        ["BLOCKS AND LUCK", "The whole network finds about 4,320 blocks a month. A pool with 1% of the network expects about 43. The real count each month is luck: in a small pool it swings a lot, in a big one it evens out. The chart on YOUR POOL compares expected and found."],
        ["PAYOUT SCHEMES", "PPLNS pays members from blocks actually found: they carry the luck. PPS+ and FPPS pay a fixed rate per share: YOU carry the luck, so you need cash in reserve, but miners prefer the steady pay and accept a higher fee."],
        ["WHAT DRAWS MEMBERS", "The scheme, a fair fee, reliable servers, your reputation (it grows every quiet month and drops after attacks or late payouts) and size: bigger pools pay more smoothly."],
        ["YOUR OWN MACHINES", "Your machines mine in your pool. Their earnings don't change, but they make the pool bigger and its luck smoother."],
        ["EVENTS", "DDoS attacks knock weak servers off line. Hosting firms join with big blocks of hashrate. Rival pools start fee wars. Now and then a block is orphaned: it loses a race with another pool's block and doesn't count."],
        ["WHAT IT'S WORTH", "A pool adds about two years of its average monthly profit to your company's value."],
    ]
    for l in lines:
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, String(l[0]), 1300.0, 16, CYAN)
        text(c, String(l[1]), 1300.0, 14, INK)


## Every pool on the network, sized by the hashrate pointed at it.
func _market() -> void:
    var rows: Array = world.call("pm_rows")
    var own_pool := bool(world.call("pool_open"))
    heading("CHOOSE YOUR MINING POOL  •  where the network's hashrate goes")
    var top := card(Color(0.05, 0.07, 0.09), true)
    var joined := String(world.call("pm_joined_name"))
    if own_pool:
        text(top, "Your fleet mines in your own pool, %s, so it pays no fee to anyone else. Below is how your pool stacks up." % joined, 1300.0, 15, GOLD)
    else:
        var t: Dictionary = world.call("pm_terms", String(world.call("pm_state")["joined"]), false)
        text(top, "Your fleet mines in %s: you pay %.1f%%%s and earn about %s a day. A cheaper fee or a bonus earns more; PPLNS pools pay by luck, so the month swings." % [joined, float(t["fee"]),
            (" plus a %.1f%% bonus" % float(t["bonus"])) if float(t["bonus"]) > 0.0 else "", money(float(t["day_usd"]) * float(t["luck"]))], 1300.0, 15, INK)
        text(top, "★ marks the pool that pays your fleet the most right now. Moving is free: you start earning in the new pool at once.", 1300.0, 13, DIM)
    var best := ""
    var best_mult := 0.0
    if not own_pool:
        for r in rows:
            var id := String(r["id"])
            if id in ["solo", "yours"]:
                continue
            var tt: Dictionary = world.call("pm_terms", id, not bool(r["mine"]))
            var m := float(tt["mult"]) / float(tt["luck"]) - (0.004 if String(r["scheme"]) == "pplns" else 0.0)
            if m > best_mult:
                best_mult = m
                best = id
    var top_share := 0.0
    for r in rows:
        top_share = maxf(top_share, float(r["share"]))
    var chart := card(Color(0.04, 0.06, 0.08), true)
    for r in rows:
        var id := String(r["id"])
        var line := HBoxContainer.new()
        line.add_theme_constant_override("separation", 10)
        chart.add_child(line)
        var col: Color = r["color"]
        var left := VBoxContainer.new()
        left.add_theme_constant_override("separation", 0)
        line.add_child(left)
        text(left, String(r["name"]) + ("  ★" if id == best else ""), 300.0, 15, GOLD if bool(r["mine"]) else col)
        if id != "solo":
            text(left, "%s  %.1f%%  •  %s" % [String(POOL.scheme(String(r["scheme"]))["name"]), float(r["fee"]), String(r["incentive"])], 300.0, 11, DIM)
        var bar := ColorRect.new()
        bar.color = col
        bar.custom_minimum_size = Vector2(maxf(3.0, 520.0 * float(r["share"]) / maxf(0.01, top_share)), 18.0)
        bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        var holder := Control.new()
        holder.custom_minimum_size = Vector2(530.0, 18.0)
        holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        holder.add_child(bar)
        line.add_child(holder)
        var d := float(r["delta"])
        text(line, "%5.1f%%   %s" % [float(r["share"]) * 100.0, String(world.call("hr_text", float(r["th"])))], 190.0, 15, INK)
        text(line, "" if id in ["solo", "yours"] else PMARKET.trend_text(d), 110.0, 13, GREEN if d > 0.05 else (RED if d < -0.05 else DIM))
        if bool(r["mine"]):
            text(line, "YOUR FLEET", 150.0, 13, GOLD)
        elif not id in ["solo", "yours"]:
            act(line, "MOVE HERE", not own_pool, func() -> void: do(world.call("pm_join", id)), 150.0)
    heading("WHERE HASHRATE MOVED", AMBER)
    var news: Array = world.call("pm_state").get("news", [])
    var nc := card(Color(0.05, 0.07, 0.09), true)
    if news.is_empty():
        text(nc, "Nothing yet: market news shows up month by month (fee cuts, outages, fleets switching pools).", 1300.0, 14, DIM)
    for n in news.slice(0, 6):
        text(nc, "•  " + String(n), 1300.0, 14, INK)
    var how := card(Color(0.05, 0.07, 0.09), true)
    text(how, "HOW SHARE MOVES: most hashrate is loyal (big farms on contracts). About 8% shops around every month and drifts toward the best fee, payouts, servers and reputation. Each mining company points its whole fleet at one pool and moves it when another pays clearly more. Outages cost a pool members; a pool near 30% draws centralization worries.", 1300.0, 13, DIM)
