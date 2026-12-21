extends "res://scripts/desk_kit.gd"
## v0.226 The chip lab (F9): design a mining ASIC in five choices with a
## live preview, follow it through design, tape-out, the fab and bring-up,
## then build miners from it at cost, install them or sell them.

const CHIPS = preload("res://systems/asic_design.gd")

var sel := {"node": "5nm", "focus": "balanced", "team": "standard", "verify": "thorough", "cooling": "air"}
const STAGES := ["Architecture", "RTL design", "Verification", "Physical", "Tape-out", "Fab", "Bring-up"]

func setup(owner_world: Node) -> void:
    build(owner_world, "CHIP LAB  //  design your own mining ASIC", Color("ffd166"),
        [["design", "DESIGN"], ["production", "PRODUCTION"], ["how", "HOW CHIPS ARE MADE"]], "F9")

func render() -> void:
    var open_now := bool(world.call("chip_lab_open"))
    var lab: Dictionary = world.call("chip_state")
    var proj: Dictionary = world.call("chip_project")
    if open_now:
        summary.text = "Chips shipped: %d  •  %s  •  machines sold to other miners: %d  •  sales profit %s" % [int(lab.get("shipped", 0)),
            ("working on %s" % String(proj["name"])) if not proj.is_empty() else "the team is free for a new design", int(lab.get("sold", 0)), money(float(lab.get("earned", 0.0)))]
    else:
        summary.text = "Design your own bitcoin mining chip: more efficient than anything you can buy, and cheaper to build than to buy."
    match tab:
        "production":
            _production(open_now)
        "how":
            _how()
        _:
            if not open_now:
                _found()
            elif proj.is_empty():
                _wizard()
            else:
                _project(proj)

func _found() -> void:
    var req: Dictionary = world.call("chip_requirements")
    heading("OPEN A CHIP LAB")
    var c := card(Color(0.05, 0.07, 0.09), true)
    for l in req["lines"]:
        text(c, ("✓  " if bool(l[0]) else "✗  ") + String(l[1]), 1300.0, 15, GREEN if bool(l[0]) else RED)
    text(c, "Opening costs %s. Then you design a chip in five choices; the game shows what it will cost, how long it takes and how good it will be before you commit." % money(CHIPS.FOUND_COST), 1300.0, 14, DIM)
    var row := card()
    act(row, "OPEN THE CHIP LAB", bool(req["ok"]), func() -> void: do(world.call("chip_found")), 240.0)

func _opts(table: Dictionary, order: Array) -> Array:
    var out: Array = []
    for id in order:
        out.append([id, String(table[id]["name"]), String(table[id]["blurb"])])
    return out

func _pick(key: String, id: String) -> void:
    sel[key] = id
    refresh()

func _wizard() -> void:
    var lab: Dictionary = world.call("chip_state")
    heading("DESIGN A CHIP  •  five choices, then start", GREEN)
    var locks := {}
    for id in CHIPS.NODE_ORDER:
        var need := int(CHIPS.NODES[id].get("needs_shipped", 0))
        if int(lab.get("shipped", 0)) < need:
            locks[id] = "Ship %d chip first: foundries sell leading-edge capacity only to proven teams." % need
    var node_opts: Array = []
    for id in CHIPS.NODE_ORDER:
        var n: Dictionary = CHIPS.NODES[id]
        node_opts.append([id, String(n["name"]), "%s Mask set %s, design about %.0f months, first-pass odds %d%%, yield %d%%." % [String(n["blurb"]), money(float(n["nre"])), float(n["months"]), int(float(n["success"]) * 100.0), int(float(n["yield"]) * 100.0)]])
    option_row("1  PROCESS NODE", node_opts, String(sel["node"]), "5nm" if int(lab.get("shipped", 0)) == 0 else "3nm", func(id: String) -> void: _pick("node", id), locks)
    option_row("2  DESIGN FOCUS", _opts(CHIPS.FOCUS, CHIPS.FOCUS_ORDER), String(sel["focus"]), "balanced", func(id: String) -> void: _pick("focus", id))
    option_row("3  COOLING", _opts(CHIPS.COOLING, CHIPS.COOLING_ORDER), String(sel["cooling"]), "hydro" if int((world.get("player") as Dictionary).get("cooling_level", 0)) >= 2 else "air", func(id: String) -> void: _pick("cooling", id))
    option_row("4  TEAM", _opts(CHIPS.TEAMS, CHIPS.TEAM_ORDER).map(func(o: Array) -> Array: return [o[0], "%s %s/mo" % [o[1], money(float(CHIPS.TEAMS[o[0]]["month_cost"]))], o[2]]), String(sel["team"]), "standard", func(id: String) -> void: _pick("team", id))
    option_row("5  VERIFICATION", _opts(CHIPS.VERIFY, CHIPS.VERIFY_ORDER), String(sel["verify"]), "thorough", func(id: String) -> void: _pick("verify", id))
    var pv: Dictionary = world.call("chip_preview", sel["node"], sel["focus"], sel["team"], sel["verify"], sel["cooling"])
    var spec: Dictionary = pv["spec"]
    var best: Dictionary = pv["best"]
    var b: Dictionary = pv["budget"]
    heading("WHAT YOU'LL GET:  %s" % String(pv["name"]), GOLD)
    var w := card(Color(0.08, 0.07, 0.03))
    var l := VBoxContainer.new()
    w.add_child(l)
    var vs := float(pv["vs_best"])
    text(l, "%.0f TH/s at %.2f J/TH a machine (%.1f kW)" % [float(spec["th"]), float(spec["jth"]), float(spec["kw"])], 660.0, 17, INK)
    text(l, ("%.0f%% MORE efficient than the best %s machine on sale (%s, %.2f J/TH)" if vs >= 0.0 else "%.0f%% less efficient than the best %s machine on sale (%s, %.2f J/TH): but far cheaper to build") % [absf(vs) * 100.0, String(sel["cooling"]), String(best.get("name", "")), float(best["jth"])], 660.0, 14, GREEN if vs >= 0.0 else AMBER)
    text(l, "Build cost %s a machine vs %s to buy one like it  •  earns about %s a day at your power price" % [money(float(pv["build_unit"])), money(float(pv["market_unit"])), money(float(pv["profit_day"]))], 660.0, 14, CYAN)
    var r := VBoxContainer.new()
    w.add_child(r)
    text(r, "BUDGET %s  =  team %s  +  mask set %s" % [money(float(b["total"])), money(float(b["payroll"])), money(float(b["nre"]))], 620.0, 16, INK)
    text(r, "About %.0f months to first silicon (%.0f design + %d in the fab)" % [float(b["months"]), float(b["design_months"]), int(CHIPS.FAB_MONTHS)], 620.0, 14, DIM)
    var risk := HBoxContainer.new()
    r.add_child(risk)
    text(risk, "WORKS FIRST TIME: %d%%  (%s risk)" % [int(float(pv["chance"]) * 100.0), String(pv["risk"])], 300.0, 14, GREEN if String(pv["risk"]) == "LOW" else (AMBER if String(pv["risk"]) == "MEDIUM" else RED))
    meter(risk, float(pv["chance"]), 260.0, GREEN if String(pv["risk"]) == "LOW" else AMBER)
    text(r, "You pay the team each month, and the mask set at tape-out. If first silicon has a bug you choose: ship it slower, a cheaper metal-layer respin, or a full respin.", 620.0, 13, DIM)
    var go := card()
    act(go, "START THE PROJECT", not bool(pv["locked"]), func() -> void: do(world.call("chip_start", sel["node"], sel["focus"], sel["team"], sel["verify"], sel["cooling"])), 240.0)
    text(go, "Starting needs about a quarter of the budget in cash (%s)." % money(float(b["total"]) * 0.25), 900.0, 13, DIM)

func _project(p: Dictionary) -> void:
    var stage := String(p["stage"])
    var idx := 0
    var prog := 0.0
    match stage:
        "design":
            var acc := 0.0
            for i in CHIPS.PHASES.size():
                var share := float(CHIPS.PHASES[i][2])
                if float(p["progress"]) < acc + share - 0.0001:
                    idx = i
                    prog = (float(p["progress"]) - acc) / share
                    break
                acc += share
        "tapeout":
            idx = 4
        "fab":
            idx = 5
            prog = 1.0 - float(p["fab_days"]) / maxf(1.0, (CHIPS.FAB_MONTHS * 30.0) if int(p["respins"]) == 0 else 60.0)
        "bringup":
            idx = 6
    heading("%s  •  %s, %s focus, %s, %s team" % [String(p["name"]), String(CHIPS.node(String(p["node"]))["name"]), String(CHIPS.FOCUS[String(p["focus"])]["name"]).to_lower(), String(CHIPS.COOLING[String(p["cooling"])]["name"]).to_lower(), String(CHIPS.TEAMS[String(p["team"])]["name"]).to_lower()], GOLD)
    var tl := Timeline.new()
    tl.stages = STAGES
    tl.current = idx
    tl.progress = prog
    tl.custom_minimum_size = Vector2(1350.0, 44.0)
    body.add_child(tl)
    var info := card(Color(0.05, 0.07, 0.09), true)
    var spec: Dictionary = p["spec"]
    text(info, "Target: %.0f TH/s at %.2f J/TH a machine  •  spent so far %s  •  team payroll %s a month  •  first-pass odds now %d%%" % [float(spec["th"]), float(spec["jth"]), money(float(p["spent"])), money(float(CHIPS.TEAMS[String(p["team"])]["month_cost"])), int(float(p["chance"]) * 100.0)], 1300.0, 15, INK)
    var what := {
        "architecture": "The team is choosing the core count, voltage and clock: how much hashing each chip does for its power.",
        "rtl": "Engineers are writing the logic for the SHA-256 cores and the chip's controller.",
        "verification": "Simulating the design to catch bugs before they are burned into silicon.",
        "physical": "Placing and routing the transistors for the process node and closing timing and power.",
    }
    var d := card(Color(0.08, 0.07, 0.03))
    match stage:
        "design":
            var ph: Dictionary = CHIPS.phase_at(float(p["progress"]))
            text(d, "NOW: %s (%d%% of design done). %s Time runs on its own; nothing to decide until tape-out." % [String(ph["name"]).to_upper(), int(float(p["progress"]) * 100.0), String(what.get(String(ph["id"]), ""))], 1300.0, 15, GOLD)
        "tapeout":
            var nre := float(CHIPS.node(String(p["node"]))["nre"])
            text(d, "READY TO TAPE OUT. Pay for the mask set (%s) and the foundry prints the first wafers: about %d months. The team is paid while it waits." % [money(nre), int(CHIPS.FAB_MONTHS)], 1000.0, 15, GOLD)
            act(d, "TAPE OUT  %s" % money(nre), true, func() -> void: do(world.call("chip_tapeout")), 240.0)
        "fab":
            text(d, "IN THE FAB: wafers are being printed. About %d days to first silicon. Then bring-up shows whether the chip works." % maxi(0, int(ceil(float(p["fab_days"])))), 1300.0, 15, GOLD)
        "bringup":
            var nre2 := float(CHIPS.node(String(p["node"]))["nre"])
            var box := VBoxContainer.new()
            d.add_child(box)
            if String(p["result"]) == "minor":
                text(box, "FIRST SILICON HAS A MINOR BUG. It hashes, but %.0f%% less efficiently than designed. Choose:" % ((CHIPS.SHIP_AS_IS_JTH - 1.0) * 100.0), 1300.0, 16, AMBER)
                var row := HBoxContainer.new()
                row.add_theme_constant_override("separation", 12)
                box.add_child(row)
                act(row, "SHIP AS IS", true, func() -> void: do(world.call("chip_choose", "ship")), 200.0)
                text(row, "Start production now at %.2f J/TH." % (float(spec["jth"]) * CHIPS.SHIP_AS_IS_JTH), 260.0, 13, DIM)
                act(row, "METAL RESPIN  %s" % money(nre2 * float(CHIPS.METAL_RESPIN["nre"])), true, func() -> void: do(world.call("chip_choose", "metal")), 240.0)
                text(row, "Fix the wiring layers only: about %d months, full spec, better odds." % int(CHIPS.METAL_RESPIN["months"]), 380.0, 13, DIM)
            else:
                text(box, "FIRST SILICON HAS A MAJOR BUG: the chip doesn't hash. Choose:", 1300.0, 16, RED)
                var row2 := HBoxContainer.new()
                row2.add_theme_constant_override("separation", 12)
                box.add_child(row2)
                act(row2, "FULL RESPIN  %s" % money(nre2 * float(CHIPS.FULL_RESPIN["nre"])), true, func() -> void: do(world.call("chip_choose", "full")), 240.0)
                text(row2, "Fix the design and print new masks: about %d months, better odds." % int(CHIPS.FULL_RESPIN["months"]), 380.0, 13, DIM)
                act(row2, "SHELVE IT", true, func() -> void: do(world.call("chip_choose", "shelve")), 160.0)
                text(row2, "Stop here and free the team (what you spent is gone).", 340.0, 13, DIM)

func _production(open_now: bool) -> void:
    var lab: Dictionary = world.call("chip_state")
    var chips: Array = world.call("chip_models")
    if not open_now or chips.is_empty():
        heading("NO CHIPS YET", AMBER)
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, "When a chip passes bring-up it shows here. You then order production batches (about %d days each) at well under the price of a bought machine, install them in your racks, or sell them to other miners." % int(CHIPS.BATCH_DAYS), 1300.0, 14, DIM)
        return
    var auto := card()
    text(auto, "Install new batches as they arrive: %s" % ("ON" if bool(lab.get("auto_install", true)) else "OFF"), 400.0, 15, INK)
    act(auto, "TURN %s" % ("OFF" if bool(lab.get("auto_install", true)) else "ON"), true, func() -> void:
        lab["auto_install"] = not bool(lab.get("auto_install", true))
        refresh(), 140.0)
    text(auto, "Room for %d more machines in your sites right now." % int(world.call("rgn_miner_room")), 500.0, 14, DIM)
    for raw in chips:
        var m: Dictionary = raw
        var id := String(m["id"])
        heading("%s  •  %.0f TH/s  •  %.2f J/TH  •  %s" % [String(m["name"]), float(m["th"]), float(m["jth"]), String(CHIPS.node(String(m.get("node", "5nm")))["name"])], GOLD)
        var row := card(Color(0.05, 0.07, 0.09), true)
        var unit := float(world.call("chip_unit_cost", id))
        var mkt := float(world.call("chip_market_price", id))
        text(row, "Build %s a machine  •  a machine like it sells for %s  •  you sell to miners at %s (%d%%)  •  in the warehouse: %d" % [money(unit), money(mkt), money(mkt * CHIPS.SELL_SHARE), int(CHIPS.SELL_SHARE * 100.0), int(world.call("chip_warehouse", id))], 1300.0, 15, INK)
        var orders := HBoxContainer.new()
        orders.add_theme_constant_override("separation", 10)
        row.add_child(orders)
        text(orders, "ORDER", 80.0, 14, CYAN)
        for n in CHIPS.BATCHES:
            act(orders, "%d  %s" % [n, money(unit * float(n))], true, func() -> void: do(world.call("chip_order", id, n)), 170.0)
        var use := HBoxContainer.new()
        use.add_theme_constant_override("separation", 10)
        row.add_child(use)
        var have := int(world.call("chip_warehouse", id))
        act(use, "INSTALL ALL", have > 0, func() -> void: do(world.call("chip_install", id, -1)), 170.0)
        for n in [100, 500]:
            act(use, "SELL %d" % n, have > 0, func() -> void: do(world.call("chip_sell", id, n)), 140.0)
        text(use, "Buyers take up to %d a month (%d sold this month)." % [CHIPS.SELL_CAP_MONTH, int(lab.get("sold_month", 0))], 420.0, 13, DIM)
    var batches: Array = lab.get("batches", [])
    if not batches.is_empty():
        heading("IN PRODUCTION", AMBER)
        var bc := card(Color(0.05, 0.07, 0.09), true)
        for b in batches:
            var m2: Dictionary = world.call("chip_model", String(b["id"]))
            text(bc, "%d %s  •  ready in about %d days" % [int(b["count"]), String(m2.get("name", "?")), maxi(0, int(ceil(float(b["days"]))))], 1300.0, 14, INK)

func _how() -> void:
    var lines := [
        ["J/TH: THE NUMBER THAT MATTERS", "Joules per terahash: how much energy a chip burns per unit of mining work. Lower is better. Power is most of a miner's costs, so a more efficient chip earns more on the same electricity."],
        ["PROCESS NODES", "The node (7 nm, 5 nm, 3 nm, 2 nm) is how finely the foundry prints transistors. Smaller is more efficient but costs far more: the mask set for a leading-edge chip runs to tens of millions, and first silicon is less likely to work."],
        ["1  ARCHITECTURE", "Choose how many SHA-256 hashing cores a chip has and the voltage and clock to run them at. Lower voltage is more efficient; a higher clock gives more hashrate a machine. That is your DESIGN FOCUS."],
        ["2  RTL DESIGN", "Engineers write the chip's logic in a hardware language (the register transfer level). A bigger team gets there sooner."],
        ["3  VERIFICATION", "Simulating and emulating the design to find bugs. A bug found here costs a week; one found in silicon costs months and millions. Thorough verification adds a month and makes a working first chip much more likely."],
        ["4  PHYSICAL DESIGN", "Placing and wiring billions of transistors so the chip meets its clock and power targets on the chosen node."],
        ["TAPE-OUT AND THE FAB", "You send the design to the foundry and pay for the mask set: the stencils every wafer is printed with. The first wafers take about three months."],
        ["BRING-UP", "First silicon is tested. It either works, has a minor bug (ship it a little slower, or do a cheaper metal-layer respin that only changes the wiring layers) or a major one (a full respin with new masks). Each respin improves the odds."],
        ["PRODUCTION AND YIELD", "Not every chip on a wafer works: the share that does is the yield. Mature nodes yield more. Batches of miners take about two months to build and cost well under what a bought machine costs. Install them, or sell them to other miners."],
        ["STAYING AHEAD", "Every halving, suppliers ship better machines. A chip that beats the market today falls behind in a few years: start the next design before it does. Each chip you ship makes the next one likelier to work, and unlocks the leading edge."],
    ]
    for l in lines:
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, String(l[0]), 1300.0, 16, CYAN)
        text(c, String(l[1]), 1300.0, 14, INK)
