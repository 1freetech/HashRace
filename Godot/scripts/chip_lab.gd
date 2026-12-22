extends "res://scripts/desk_kit.gd"
## v0.226 The chip lab (F9): design a mining ASIC in five choices with a
## live preview, follow it through design, tape-out, the fab and bring-up,
## then build miners from it at cost, install them or sell them.

const CHIPS = preload("res://systems/asic_design.gd")
const MAKER = preload("res://systems/miner_maker.gd")

var sel := {"node": "5nm", "focus": "balanced", "team": "standard", "verify": "thorough", "cooling": "air"}
var msel := {"die": "", "boards": "standard", "tune": "stock", "psu": "titanium", "thermal": "standard", "firmware": "autotune"}
var mname := ""
var renames := {}
var cname := ""
var chip_renames := {}
const STAGES := ["Architecture", "RTL design", "Verification", "Physical", "Tape-out", "Fab", "Bring-up"]

func setup(owner_world: Node) -> void:
    build(owner_world, "CHIP LAB  //  design your own mining ASIC", Color("ffd166"),
        [["design", "DESIGN A CHIP"], ["machines", "BUILD A MACHINE"], ["production", "PRODUCTION"], ["sales", "MINER SALES"], ["how", "HOW CHIPS ARE MADE"]], "F9")

func render() -> void:
    var open_now := bool(world.call("chip_lab_open"))
    var lab: Dictionary = world.call("chip_state")
    var proj: Dictionary = world.call("chip_project")
    if open_now:
        summary.text = "Chips shipped: %d  •  %s  •  machines sold to other miners: %d  •  sales profit %s" % [int(lab.get("shipped", 0)),
            ("working on %s" % String(proj["name"])) if not proj.is_empty() else "the team is free for a new design", int(lab.get("sold", 0)) + int((lab.get("brand", {}) as Dictionary).get("units", 0)), money(float(lab.get("earned", 0.0)))]
    else:
        summary.text = "Design your own bitcoin mining chip: more efficient than anything you can buy, and cheaper to build than to buy."
    match tab:
        "production":
            _production(open_now)
        "machines":
            _machines(open_now)
        "sales":
            _sales(open_now)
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
    if cname == "":
        cname = String(pv["name"])
    var nc := card(Color(0.05, 0.07, 0.09))
    text(nc, "6  CHIP NAME", 210.0, 15, CYAN)
    var edit := LineEdit.new()
    edit.text = cname
    edit.max_length = 24
    edit.custom_minimum_size = Vector2(360.0, 36.0)
    edit.add_theme_font_size_override("font_size", 16)
    edit.text_changed.connect(func(t: String) -> void: cname = t)
    nc.add_child(edit)
    act(nc, "SUGGEST A NAME", true, func() -> void:
        cname = ""
        refresh(), 180.0)
    text(nc, "Free to change until tape-out. Machines built on it get their own names later.", 470.0, 13, DIM)
    var spec: Dictionary = pv["spec"]
    var best: Dictionary = pv["best"]
    var b: Dictionary = pv["budget"]
    heading("WHAT YOU'LL GET:  %s" % cname, GOLD)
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
    act(go, "START THE PROJECT", not bool(pv["locked"]), func() -> void:
        do(world.call("chip_start", sel["node"], sel["focus"], sel["team"], sel["verify"], sel["cooling"], cname))
        cname = "", 240.0)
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
    if stage == "design" or stage == "tapeout":
        var rc := card(Color(0.05, 0.07, 0.09))
        text(rc, "CHIP NAME", 210.0, 15, CYAN)
        var re := LineEdit.new()
        re.text = cname if cname != "" else String(p["name"])
        re.max_length = 24
        re.custom_minimum_size = Vector2(360.0, 34.0)
        re.text_changed.connect(func(t: String) -> void: cname = t)
        rc.add_child(re)
        act(rc, "RENAME (FREE)", true, func() -> void:
            do(world.call("chip_rename_project", cname if cname != "" else re.text))
            cname = "", 180.0)
        text(rc, "Free until the masks are made at tape-out.", 470.0, 13, DIM)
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
        ["FROM CHIP TO MACHINE", "A chip is a die. A machine is three hashboards of those dies, a power supply, fans or cold plates, a control board and firmware, in a chassis. On BUILD A MACHINE you pick how many chips a board carries, the factory clocks, the power supply, the cooling and the firmware, then name it. Engineering and certification cost money and take about two months."],
        ["SELLING MACHINES", "On MINER SALES you launch your own brand and sell to every miner on the network. Buyers compare each maker's best machine on value (what it earns over its life per dollar), then brand trust, the warranty and how long they'd wait. You set the price, the warranty and how many you build a month."],
        ["BACKLOGS, WARRANTIES AND BAD BATCHES", "Orders beyond your production wait; a wait over two months makes buyers cancel and costs trust. Machines fail in the field, and you repair them while the warranty lasts. Now and then a run fails far more often: a bad batch. Shipping on time builds trust, and trust wins orders."],
        ["STAYING AHEAD", "Every halving, suppliers ship better machines. A chip that beats the market today falls behind in a few years: start the next design before it does. Each chip you ship makes the next one likelier to work, and unlocks the leading edge."],
    ]
    for l in lines:
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, String(l[0]), 1300.0, 16, CYAN)
        text(c, String(l[1]), 1300.0, 14, INK)


## A stacked column a month: each maker's share of new machines sold.
class ShareHistory extends Control:
    var months: Array = []  # [{maker: share}]
    var colors: Dictionary = {}
    func _draw() -> void:
        var font := get_theme_default_font()
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.08))
        if months.is_empty():
            draw_string(font, Vector2(12, size.y * 0.5), "No months yet: each month's sales show here.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("8a96a0"))
            return
        var w := (size.x - 20.0) / 12.0
        var h := size.y - 30.0
        for i in months.size():
            var x := 10.0 + w * float(i + 12 - months.size())
            var y := 6.0 + h
            var m: Dictionary = months[i]
            var keys: Array = m.keys()
            keys.sort()
            if keys.has("You"):
                keys.erase("You")
                keys.push_front("You")
            for k in keys:
                var hh := float(m[k]) * h
                y -= hh
                draw_rect(Rect2(x + 4.0, y, w - 8.0, hh), colors.get(k, Color("5a636c")))
            draw_string(font, Vector2(x + 4.0, size.y - 6.0), "M%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("8a96a0"))

func _machines(open_now: bool) -> void:
    var dies: Array = world.call("machine_dies") if open_now else []
    if dies.is_empty():
        heading("NO CHIP YET", AMBER)
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, "A machine is built around a working chip. Design one on the DESIGN A CHIP tab; when it passes bring-up you can engineer your own machines around it here: hashboards, clocks, power supply, cooling and firmware, under a name you choose.", 1300.0, 14, DIM)
        return
    if msel["die"] == "" or (world.call("machine_die", msel["die"]) as Dictionary).is_empty():
        msel["die"] = String((dies[dies.size() - 1] as Dictionary)["id"])
    if mname == "":
        mname = String(world.call("machine_suggest_name", msel["die"]))
    heading("BUILD A MACHINE AROUND YOUR CHIP  •  pick the parts, name it, engineer it", GREEN)
    var die_opts: Array = []
    for d in dies:
        die_opts.append([String(d["id"]), String(d["name"]), "%s, %s-cooled. On its reference board: %.0f TH/s at %.2f J/TH." % [String(CHIPS.node(String(d["node"]))["name"]), String(d["cooling"]), float(d["th"]), float(d["jth"])]])
    option_row("1  CHIP", die_opts, String(msel["die"]), String(msel["die"]), func(id: String) -> void: _mpick("die", id))
    option_row("2  HASHBOARDS", _opts(MAKER.BOARDS, MAKER.BOARD_ORDER), String(msel["boards"]), "standard", func(id: String) -> void: _mpick("boards", id))
    option_row("3  CLOCKS", _opts(MAKER.TUNES, MAKER.TUNE_ORDER), String(msel["tune"]), "stock", func(id: String) -> void: _mpick("tune", id))
    option_row("4  POWER SUPPLY", _opts(MAKER.PSUS, MAKER.PSU_ORDER), String(msel["psu"]), "titanium", func(id: String) -> void: _mpick("psu", id))
    option_row("5  COOLING", _opts(MAKER.THERMALS, MAKER.THERMAL_ORDER), String(msel["thermal"]), "standard", func(id: String) -> void: _mpick("thermal", id))
    option_row("6  FIRMWARE", _opts(MAKER.FIRMWARES, MAKER.FIRMWARE_ORDER), String(msel["firmware"]), "autotune", func(id: String) -> void: _mpick("firmware", id))
    var nc := card(Color(0.05, 0.07, 0.09))
    text(nc, "7  NAME", 210.0, 15, CYAN)
    var edit := LineEdit.new()
    edit.text = mname
    edit.max_length = 24
    edit.custom_minimum_size = Vector2(360.0, 36.0)
    edit.add_theme_font_size_override("font_size", 16)
    edit.text_changed.connect(func(t: String) -> void: mname = t)
    nc.add_child(edit)
    act(nc, "SUGGEST A NAME", true, func() -> void:
        mname = String(world.call("machine_suggest_name", msel["die"]))
        refresh(), 180.0)
    text(nc, "2 to 24 characters. It's what buyers see in every shop and on every rack.", 470.0, 13, DIM)
    var pv: Dictionary = world.call("machine_preview", msel["die"], _mchoice())
    heading("WHAT YOU'LL GET", GOLD)
    var w := card(Color(0.08, 0.07, 0.03))
    var l := VBoxContainer.new()
    w.add_child(l)
    var vs := float(pv["vs_best"])
    text(l, "%.0f TH/s at %.2f J/TH  (%.2f kW a machine)" % [float(pv["th"]), float(pv["jth"]), float(pv["kw"])], 660.0, 17, INK)
    text(l, ("%.0f%% more efficient than the best machine like it on sale (%s, %.2f J/TH)" if vs >= 0.0 else "%.0f%% less efficient than the best machine like it on sale (%s, %.2f J/TH)") % [absf(vs) * 100.0, String((pv["best"] as Dictionary).get("name", "")), float((pv["best"] as Dictionary)["jth"])], 660.0, 14, GREEN if vs >= 0.0 else AMBER)
    text(l, "Build cost %s  •  sells for about %s  •  %d%% margin  •  earns about %s a day in your own racks" % [money(float(pv["cost"])), money(float(pv["market"])), int(float(pv["margin"]) * 100.0), money(float(pv["day"]))], 660.0, 14, CYAN)
    var r := VBoxContainer.new()
    w.add_child(r)
    text(r, "ENGINEERING %s" % money(float(pv["nre"])), 620.0, 16, INK)
    text(r, "Hashboard and chassis design, power and thermal testing, firmware and safety certification. About %d days, then you can build it, install it and sell it." % int(pv["days"]), 620.0, 13, DIM)
    if float(pv["appeal"]) > 1.0:
        text(r, "Buyers like these parts: +%d%% appeal when you sell it." % int(round((float(pv["appeal"]) - 1.0) * 100.0)), 620.0, 13, GREEN)
    var go := card()
    act(go, "START ENGINEERING", true, func() -> void:
        do(world.call("machine_start", msel["die"], _mchoice(), mname))
        mname = "", 240.0)
    var projects: Array = world.call("machine_projects")
    if not projects.is_empty():
        heading("IN ENGINEERING", AMBER)
        var pc := card(Color(0.05, 0.07, 0.09), true)
        for p in projects:
            text(pc, "%s  •  ready in about %d days" % [String(p["name"]), maxi(0, int(ceil(float(p["days"]))))], 1300.0, 14, INK)
    heading("YOUR CHIPS", GREEN)
    for raw in dies:
        var d: Dictionary = raw
        var did := String(d["id"])
        var dc := card(Color(0.05, 0.07, 0.09))
        text(dc, "%s  •  %s  •  %.2f J/TH on its reference board" % [String(d["name"]), String(CHIPS.node(String(d["node"]))["name"]), float(d["jth"])], 620.0, 15, CYAN)
        var de := LineEdit.new()
        de.text = String(chip_renames.get(did, String(d["name"])))
        de.max_length = 24
        de.custom_minimum_size = Vector2(300.0, 34.0)
        de.text_changed.connect(func(t: String) -> void: chip_renames[did] = t)
        dc.add_child(de)
        act(dc, "RENAME CHIP  %s" % money(100000.0), true, func() -> void:
            do(world.call("chip_rename", did, String(chip_renames.get(did, de.text))))
            chip_renames.erase(did), 220.0)
    heading("YOUR MACHINES", GREEN)
    for raw in world.call("chip_models"):
        var m: Dictionary = raw
        var id := String(m["id"])
        var rc := card(Color(0.05, 0.07, 0.09))
        text(rc, "%s  •  %.0f TH/s  •  %.2f J/TH%s" % [String(m["name"]), float(m["th"]), float(m["jth"]), "  •  reference design" if bool(m.get("reference", false)) else ""], 620.0, 15, GOLD)
        var re := LineEdit.new()
        re.text = String(renames.get(id, String(m["name"])))
        re.max_length = 24
        re.custom_minimum_size = Vector2(300.0, 34.0)
        re.text_changed.connect(func(t: String) -> void: renames[id] = t)
        rc.add_child(re)
        act(rc, "RENAME  %s" % money(MAKER.RENAME_COST), true, func() -> void:
            do(world.call("machine_rename", id, String(renames.get(id, re.text))))
            renames.erase(id), 220.0)

func _mchoice() -> Dictionary:
    return {"boards": msel["boards"], "tune": msel["tune"], "psu": msel["psu"], "thermal": msel["thermal"], "firmware": msel["firmware"]}

func _mpick(key: String, id: String) -> void:
    msel[key] = id
    if key == "die":
        mname = ""
    refresh()

func _sales(open_now: bool) -> void:
    var chips: Array = world.call("chip_models") if open_now else []
    if chips.is_empty():
        heading("NOTHING TO SELL YET", AMBER)
        var c := card(Color(0.05, 0.07, 0.09), true)
        text(c, "Ship a chip, and you can sell machines built on it to every miner on the network, against the big makers.", 1300.0, 14, DIM)
        return
    if not bool(world.call("maker_launched")):
        heading("LAUNCH YOUR MINER BRAND", GREEN)
        var c2 := card(Color(0.05, 0.07, 0.09), true)
        text(c2, "Sell your machines to the whole network. Every month miners buy about 2.5% of the world's fleet again. They pick on value (what a machine earns over its life per dollar), then brand trust, the warranty and how soon it ships. You set the price, the warranty and how many you can build a month.", 1300.0, 14, INK)
        text(c2, "Launching costs %s: a sales team, a test lab and a warranty repair depot. You start as a new, unproven brand; shipping on time builds trust." % money(MAKER.LAUNCH_COST), 1300.0, 14, DIM)
        var row := card()
        act(row, "LAUNCH YOUR BRAND  %s" % money(MAKER.LAUNCH_COST), true, func() -> void: do(world.call("maker_launch")), 300.0)
        _share_card()
        return
    var b: Dictionary = world.call("maker_state")
    var top := card(Color(0.05, 0.07, 0.09))
    var tl := VBoxContainer.new()
    top.add_child(tl)
    var last: Dictionary = b.get("last", {})
    text(tl, "%s  •  %s machines sold  •  revenue %s  •  profit %s" % [String(world.call("maker_brand_name")), _group(int(b["units"])), money(float(b["revenue"])), money(float(b["earned"]))], 780.0, 16, GOLD)
    text(tl, "Last month: %d machines shipped, %.1f%% of all new machines, profit %s." % [int(last.get("units", 0.0)), float(last.get("share", 0.0)) * 100.0, money(float(last.get("profit", 0.0)))] if not last.is_empty() else "Your first month's sales show here.", 780.0, 14, INK)
    var trow := HBoxContainer.new()
    top.add_child(trow)
    text(trow, "BRAND TRUST: %s" % MAKER.trust_label(float(b["trust"])), 230.0, 14, CYAN)
    meter(trow, float(b["trust"]) / MAKER.MAX_TRUST, 180.0, CYAN)
    _share_card()
    var order: Array = chips.duplicate()
    order.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return bool((world.call("maker_listing", String(a["id"])) as Dictionary)["active"]) and not bool((world.call("maker_listing", String(c["id"])) as Dictionary)["active"]))
    for raw in order:
        var m: Dictionary = raw
        var id := String(m["id"])
        var l: Dictionary = world.call("maker_listing", id)
        heading("%s  •  %.0f TH/s  •  %.2f J/TH  •  %s" % [String(m["name"]), float(m["th"]), float(m["jth"]), "on sale" if bool(l["active"]) else "OFF SALE"], GOLD)
        var pr := card(Color(0.05, 0.07, 0.09))
        text(pr, "PRICE", 210.0, 15, CYAN)
        act(pr, "−5%", float(l["price"]) > MAKER.PRICE_MIN + 0.001, func() -> void: do(world.call("maker_set", id, "price", float(l["price"]) - MAKER.PRICE_STEP)), 80.0)
        text(pr, "%s  (%d%% of what a machine this good sells for)" % [money(float(world.call("maker_price", id))), int(round(float(l["price"]) * 100.0))], 420.0, 15, INK)
        act(pr, "+5%", float(l["price"]) < MAKER.PRICE_MAX - 0.001, func() -> void: do(world.call("maker_set", id, "price", float(l["price"]) + MAKER.PRICE_STEP)), 80.0)
        act(pr, "TAKE OFF SALE" if bool(l["active"]) else "PUT ON SALE", true, func() -> void: do(world.call("maker_set", id, "active", not bool(l["active"]))), 180.0)
        text(pr, "★ 95%: undercut the big brands a little", 200.0, 13, DIM)
        var wopts: Array = []
        for wid in MAKER.WARRANTY_ORDER:
            wopts.append([wid, String(MAKER.WARRANTIES[wid]["name"]), String(MAKER.WARRANTIES[wid]["blurb"])])
        option_row("WARRANTY", wopts, String(l["warranty"]), "12", func(wid: String) -> void: do(world.call("maker_set", id, "warranty", wid)))
        var copts: Array = []
        for cap in MAKER.CAPACITIES:
            copts.append([str(cap), "%s a month" % _group(cap), "Reserving lines for %s machines a month costs %s a month, used or not." % [_group(cap), money(float(cap) * MAKER.CAPACITY_FEE)]])
        option_row("PRODUCTION", copts, str(int(l["capacity"])), "3000", func(cid: String) -> void: do(world.call("maker_set", id, "capacity", int(cid))))
        var pv: Dictionary = world.call("maker_preview", id, {})
        var w := card(Color(0.08, 0.07, 0.03), true)
        if not bool(l["active"]):
            text(w, "OFF SALE: no new orders and no production fee. Put it on sale to compete for buyers again; machines in the field stay under warranty.", 1300.0, 14, DIM)
            continue
        text(w, "AT THESE SETTINGS: about %.1f%% of the %s market  •  %s orders a month  •  you build %s  •  profit about %s a month" % [float(pv["share"]) * 100.0,
            "air" if String(m["cooling"]) == "air" else "hydro", _group(int(pv["orders"])), _group(int(pv["ship"])), money(float(pv["profit"]))], 1300.0, 15, INK)
        var tip := ""
        if float(pv["short"]) > float(l["capacity"]) * 0.5:
            tip = "Orders outrun production: raise PRODUCTION or the price, or buyers will wait and cancel."
        elif float(pv["ship"]) < float(l["capacity"]) * 0.4:
            tip = "Most of your lines sit idle: lower the price, add a longer warranty, or reserve less capacity."
        elif float(pv["margin"]) < 0.15:
            tip = "Thin margin: warranty repairs could wipe it out."
        else:
            tip = "Balanced: demand roughly fills your lines at a healthy margin."
        text(w, tip + "  Unit build cost %s, margin %d%%." % [money(float(pv["cost"])), int(float(pv["margin"]) * 100.0)], 1300.0, 13, DIM)
        var ll: Dictionary = l.get("last", {})
        if not ll.is_empty():
            text(w, "Last month: %s orders, %s shipped, %s waiting (%.1f months), warranty repairs %s, profit %s." % [_group(int(ll["orders"])), _group(int(ll["ship"])),
                _group(int(l["backlog"])), float(ll["lead"]), money(float(ll["claims"])), money(float(ll["profit"]))], 1300.0, 13, CYAN)
    var news: Array = b.get("news", [])
    if not news.is_empty():
        heading("SALES NEWS", AMBER)
        var nc := card(Color(0.05, 0.07, 0.09), true)
        for n in news.slice(0, 6):
            text(nc, "•  " + String(n), 1300.0, 14, INK)

func _share_card() -> void:
    heading("WHO SELLS THE WORLD'S MINERS", AMBER)
    var c := card(Color(0.04, 0.06, 0.08))
    var left := VBoxContainer.new()
    c.add_child(left)
    var colors := MAKER.MAKER_COLORS.duplicate()
    colors["You"] = GOLD
    var market: Array = world.call("maker_market")
    var top := 0.01
    for r in market:
        top = maxf(top, float(r[1]))
    for r in market:
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        left.add_child(row)
        var name := String(world.call("maker_brand_name")) if String(r[0]) == "You" else String(r[0])
        text(row, name, 220.0, 14, colors.get(String(r[0]), DIM))
        var bar := ColorRect.new()
        bar.color = colors.get(String(r[0]), DIM)
        bar.custom_minimum_size = Vector2(maxf(3.0, 300.0 * float(r[1]) / top), 14.0)
        bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        var holder := Control.new()
        holder.custom_minimum_size = Vector2(310.0, 14.0)
        holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        holder.add_child(bar)
        row.add_child(holder)
        text(row, "%.1f%%" % (float(r[1]) * 100.0), 70.0, 14, INK)
    var chart := ShareHistory.new()
    chart.custom_minimum_size = Vector2(640.0, 170.0)
    chart.months = (world.call("maker_state") as Dictionary).get("history", [])
    chart.colors = colors
    c.add_child(chart)

func _group(n: int) -> String:
    return String(world.call("_rgn_group", n))
