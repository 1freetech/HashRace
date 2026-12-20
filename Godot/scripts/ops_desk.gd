extends CanvasLayer

# v0.217 MARKET & SERVICE DESK (K / J, or MENU). Two tabs:
#   MARKET  - the hashprice chart and what moves it, hedges (swaps and
#             floors) with live quotes, open hedges you can close, and fire
#             sales from distressed rivals.
#   SERVICE - faults your sites have called in, pickup deals, the load you
#             carry, and crews you can send instead of driving.
# `world` is the HQ world node (world_v165.gd), which holds all the state.

const HashMarket = preload("res://systems/hash_market.gd")
const ServiceRuns = preload("res://systems/service_runs.gd")
const Vehicles = preload("res://systems/vehicles.gd")

## The hashprice line (and BTC price, faint) over the last year or so.
class Chart extends Control:
    var points: Array = []
    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.07, 0.09, 1.0))
        var font := ThemeDB.fallback_font
        if points.size() < 2:
            draw_string(font, Vector2(16.0, size.y * 0.5), "The chart fills in as days pass.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9fb4c0"))
            return
        var t0 := float((points[0] as Array)[0])
        var t1 := float((points[-1] as Array)[0])
        var lo := INF
        var hi := -INF
        var blo := INF
        var bhi := -INF
        for raw in points:
            var p: Array = raw
            lo = minf(lo, float(p[1]))
            hi = maxf(hi, float(p[1]))
            blo = minf(blo, float(p[2]))
            bhi = maxf(bhi, float(p[2]))
        lo *= 0.9
        hi *= 1.05
        var pad := Vector2(56.0, 14.0)
        var w := size.x - pad.x - 10.0
        var h := size.y - pad.y * 2.0
        for g in range(5):
            var y := pad.y + h * float(g) / 4.0
            draw_line(Vector2(pad.x, y), Vector2(size.x - 10.0, y), Color(1, 1, 1, 0.06), 1.0)
            var v := lerpf(hi, lo, float(g) / 4.0)
            draw_string(font, Vector2(4.0, y + 4.0), "$%.1f" % v, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9fb4c0"))
        var btc := PackedVector2Array()
        var line := PackedVector2Array()
        for raw in points:
            var p: Array = raw
            var x := pad.x + w * (float(p[0]) - t0) / maxf(1.0, t1 - t0)
            line.append(Vector2(x, pad.y + h * (1.0 - (float(p[1]) - lo) / maxf(1e-6, hi - lo))))
            btc.append(Vector2(x, pad.y + h * (1.0 - (float(p[2]) - blo) / maxf(1e-6, bhi - blo))))
        draw_polyline(btc, Color(1.0, 0.62, 0.26, 0.35), 1.5, true)
        draw_polyline(line, Color("64ff8c"), 2.0, true)
        draw_string(font, Vector2(pad.x + 6.0, size.y - 4.0), "HASHPRICE $/PH/day (green)  •  BTC price (orange, own scale)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9fb4c0"))

var world: Node
var panel: Panel
var tab := "market"
var tab_buttons: Dictionary = {}
var head: Label
var chart: Chart
var scroll: ScrollContainer
var body: VBoxContainer
var status: Label
var term_idx := 1
var share_idx := 0
var level_idx := 1

func _init(world_node: Node) -> void:
    world = world_node
    layer = 60
    panel = Panel.new()
    panel.position = Vector2(170.0, 30.0)
    panel.size = Vector2(1100.0, 840.0)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.0, 0.02, 0.03, 0.95)
    box.border_color = Color("52e7ff")
    box.set_border_width_all(2)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := Label.new()
    title.text = "MARKET & SERVICE DESK"
    title.position = Vector2(24.0, 14.0)
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("ff9f43"))
    title.set_meta("neon_skip", true)
    panel.add_child(title)
    var x := 420.0
    for t in [["market", "MARKET  [K]"], ["service", "SERVICE  [J]"]]:
        var b := Button.new()
        b.text = String(t[1])
        b.toggle_mode = true
        b.position = Vector2(x, 12.0)
        b.size = Vector2(160.0, 36.0)
        b.pressed.connect(open.bind(String(t[0])))
        panel.add_child(b)
        tab_buttons[t[0]] = b
        x += 170.0
    head = Label.new()
    head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    head.position = Vector2(24.0, 56.0)
    head.size = Vector2(1052.0, 64.0)
    head.add_theme_font_size_override("font_size", 14)
    panel.add_child(head)
    chart = Chart.new()
    chart.position = Vector2(24.0, 124.0)
    chart.size = Vector2(1052.0, 170.0)
    panel.add_child(chart)
    scroll = ScrollContainer.new()
    scroll.position = Vector2(24.0, 304.0)
    scroll.size = Vector2(1052.0, 446.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    body = VBoxContainer.new()
    body.custom_minimum_size = Vector2(1036.0, 0.0)
    body.add_theme_constant_override("separation", 6)
    scroll.add_child(body)
    status = Label.new()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.position = Vector2(24.0, 760.0)
    status.size = Vector2(880.0, 64.0)
    status.add_theme_font_size_override("font_size", 14)
    status.add_theme_color_override("font_color", Color("ffcf72"))
    status.set_meta("neon_skip", true)
    panel.add_child(status)
    var close := Button.new()
    close.text = "CLOSE  [Esc]"
    close.position = Vector2(940.0, 776.0)
    close.size = Vector2(136.0, 40.0)
    close.pressed.connect(func() -> void: visible = false)
    panel.add_child(close)
    visible = false

func open(which: String = "market") -> void:
    tab = which
    status.text = ""
    _rebuild()
    visible = true

func _money(v: float) -> String:
    return String(world.call("_rgn_money", v))

func _label(text: String, size_px: int = 14, color: Color = Color("dffaff")) -> Label:
    var l := Label.new()
    l.text = text
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.custom_minimum_size = Vector2(1030.0, 0.0)
    l.add_theme_font_size_override("font_size", size_px)
    l.add_theme_color_override("font_color", color)
    return l

func _button(text: String, cb: Callable, width: float = 250.0, disabled: bool = false) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(width, 44.0)
    b.add_theme_font_size_override("font_size", 12)
    b.disabled = disabled
    b.pressed.connect(cb)
    return b

func _row() -> HBoxContainer:
    var r := HBoxContainer.new()
    r.add_theme_constant_override("separation", 8)
    body.add_child(r)
    return r

func _act(method: String, args: Array = []) -> void:
    var msg: Variant = world.callv(method, args)
    _rebuild()
    status.text = String(msg)

func _rebuild() -> void:
    for c in body.get_children():
        body.remove_child(c)
        c.queue_free()
    for k in tab_buttons:
        (tab_buttons[k] as Button).set_pressed_no_signal(k == tab)
    chart.visible = tab == "market"
    scroll.position.y = 304.0 if tab == "market" else 124.0
    scroll.size.y = 446.0 if tab == "market" else 626.0
    if tab == "market":
        _market()
    else:
        _service()

func _market() -> void:
    var spot: float = world.call("hp_spot")
    var ph: float = world.call("hp_player_ph")
    var hedged: float = world.call("hp_hedged_ph")
    var to_h: float = world.call("hp_days_to_halving")
    var cut: float = world.call("hp_cut")
    var p: Dictionary = world.get("player")
    var fees := float(world.get("average_fees_btc"))
    var subsidy := float(world.get("block_subsidy_btc"))
    head.text = "HASHPRICE $%.2f/PH/day  •  BTC %s  •  network %.0f EH/s  •  fees %.2f BTC a block (%d%% of revenue)  •  %s\nYou run %.2f PH/s, %.2f hedged (%d%%). Hedge P&L so far %s. Swaps pay you when hashprice falls and cost you when it rallies; floors only pay." % [
        spot, _money(float(world.get("btc_price"))), float(world.get("network_hashrate_th")) / 1e6, fees, int(fees / maxf(1e-9, fees + subsidy) * 100.0),
        ("next halving in %d days (cuts hashprice to %d%%)" % [int(to_h), int(cut * 100.0)]) if to_h >= 0.0 else "no halvings left",
        ph, hedged, int(hedged / maxf(1e-9, ph) * 100.0), ("+" if float(p.get("hedge_total", 0.0)) >= 0.0 else "-") + _money(absf(float(p.get("hedge_total", 0.0))))]
    chart.points = world.call("hp_history")
    chart.queue_redraw()
    var days := float(HashMarket.TERMS[term_idx])
    var share := float(HashMarket.SHARES[share_idx])
    var level := float(HashMarket.FLOOR_LEVELS[level_idx])
    var pick := _row()
    pick.add_child(_button("TERM: %d DAYS ▸" % int(days), _cycle.bind("term"), 200.0))
    pick.add_child(_button("SIZE: %d%% OF YOUR HASH ▸" % int(share * 100.0), _cycle.bind("share"), 240.0))
    pick.add_child(_button("FLOOR AT %d%% OF SPOT ▸" % int(level * 100.0), _cycle.bind("level"), 240.0))
    var sq: Dictionary = world.call("hp_quote_swap", share, days)
    var fq: Dictionary = world.call("hp_quote_floor", level, share, days)
    var deal := _row()
    deal.add_child(_button("SELL FORWARD (SWAP)\n%.2f PH/s at $%.2f  •  %s collateral" % [float(sq["ph"]), float(sq["strike"]), _money(float(sq["collateral"]))],
        _act.bind("hp_sign_swap", [share, days]), 500.0, float(sq["ph"]) < 0.001))
    deal.add_child(_button("BUY A FLOOR (PUT)\n%.2f PH/s under $%.2f  •  premium %s" % [float(fq["ph"]), float(fq["strike"]), _money(float(fq["premium"]))],
        _act.bind("hp_sign_floor", [level, share, days]), 500.0, float(fq["ph"]) < 0.001))
    body.add_child(_label("The desk expects hashprice to average $%.2f over %d days (network growth%s). Its swap strike is that, less a %.1f%% spread." % [
        float(sq["expected"]), int(days), " and the halving" if to_h >= 0.0 and to_h < days else "", HashMarket.swap_spread(days) * 100.0], 13, Color("9fb4c0")))
    var hedges: Array = world.call("hp_hedges")
    body.add_child(_label("OPEN HEDGES" if not hedges.is_empty() else "OPEN HEDGES: none", 15, Color("52e7ff")))
    for raw in hedges:
        var h: Dictionary = raw
        var left := float(h["end"]) - float(world.get("elapsed_campaign_days"))
        var value: float = world.call("hp_close_value", String(h["id"]))
        var r := _row()
        var l := _label("%s %s with %s: %.2f PH/s at $%.2f  •  %d days left  •  settled %s%s" % [String(h["kind"]).to_upper(), String(h["id"]), String(h["desk"]),
            float(h["ph"]), float(h["strike"]), int(ceil(left)), ("+" if float(h["settled"]) >= 0.0 else "-") + _money(absf(float(h["settled"]))),
            ("  •  premium %s" % _money(float(h["premium"]))) if float(h["premium"]) > 0.0 else ""], 13)
        l.custom_minimum_size = Vector2(760.0, 0.0)
        r.add_child(l)
        r.add_child(_button("CLOSE: %s%s" % ["+" if value >= 0.0 else "-", _money(absf(value))], _act.bind("hp_close", [String(h["id"])]), 260.0))
    var sales: Array = world.call("hp_fire_sales")
    body.add_child(_label("FIRE SALES" if not sales.is_empty() else "FIRE SALES: none. In a bear market, rivals buried in debt sell miners cheap here.", 15, Color("ff9f6b")))
    for raw in sales:
        var o: Dictionary = raw
        var r2 := _row()
        var l2 := _label("%s: %s × %s at %s each (used value %s)  •  %d days left" % [String(o["name"]), String(world.call("_rgn_group", int(o["count"]))),
            String(o["model"]["name"]), _money(float(o["unit"])), _money(float(o["used"])), int(ceil(float(o["until"]) - float(world.get("elapsed_campaign_days"))))], 13)
        l2.custom_minimum_size = Vector2(560.0, 0.0)
        r2.add_child(l2)
        r2.add_child(_button("BUY HALF", _act.bind("hp_buy_fire_sale", [String(o["id"]), 0.5]), 200.0))
        r2.add_child(_button("BUY ALL", _act.bind("hp_buy_fire_sale", [String(o["id"]), 1.0]), 200.0))

func _cycle(which: String) -> void:
    match which:
        "term": term_idx = (term_idx + 1) % HashMarket.TERMS.size()
        "share": share_idx = (share_idx + 1) % HashMarket.SHARES.size()
        "level": level_idx = (level_idx + 1) % HashMarket.FLOOR_LEVELS.size()
    _rebuild()

func _service() -> void:
    var p: Dictionary = world.get("player")
    var riding := String(world.call("vehicle_riding"))
    var cap: int = world.call("runs_capacity")
    head.text = "Sites call in faults; parts are at the Supply Port (east). Drive there (E at the store) and on to the site (E at its sign), or send a crew. You carry %d crate%s %s. Knocks at speed break crates: the pickup rides them best, the motorcycle worst. Beat the rush clock for a bonus." % [
        cap, "" if cap == 1 else "s", ("on the " + String(Vehicles.info(riding)["name"]).to_lower()) if riding != "" else "on foot (a vehicle carries more: V)"]
    var cargo: Dictionary = world.call("runs_cargo")
    if not cargo.is_empty():
        body.add_child(_label(String(world.call("runs_status_line")), 15, Color("ffcf72")))
        var r := _row()
        r.add_child(_button("RETURN THE LOAD (half back)", _act.bind("runs_drop_cargo"), 300.0))
    var jobs: Array = world.call("runs_jobs")
    if jobs.is_empty():
        body.add_child(_label("No faults or pickup deals right now. %d runs done so far." % int(p.get("runs_done", 0)), 14, Color("9fb4c0")))
    var now := float(world.get("elapsed_campaign_days"))
    for raw in jobs:
        var job: Dictionary = raw
        var row := _row()
        var text := ""
        if String(job["type"]) == "fault":
            var f := ServiceRuns.fault(String(job["kind"]))
            var crew := float(job.get("crew_until", -1.0))
            var parts := "%d/%d crates delivered (from %s)" % [int(job["delivered"]), int(job["crates"]), String(world.call("runs_pickup_name", String(job["pickup"])))] if int(job["crates"]) > 0 else "no parts: go to the site and reset it"
            text = "FAULT %s at %s: %s\n%d%% of the site down • %s • %s" % [String(job["id"]), String(world.call("_runs_place", int(job["site"]))), String(f["name"]),
                int(ServiceRuns.current_loss(job) * 100.0), parts,
                ("crew arrives in %.1f days" % (crew - now)) if crew >= 0.0 else ("gets worse in %.1f days" % maxf(0.0, float(job["next_step"]) - now))]
            var l := _label(text, 13)
            l.custom_minimum_size = Vector2(760.0, 0.0)
            row.add_child(l)
            if crew < 0.0:
                var q: Dictionary = world.call("runs_crew_quote", String(job["id"]))
                row.add_child(_button("SEND A CREW\n%s • %.1f days" % [_money(float(q["cost"])), float(q["days"])], _act.bind("runs_dispatch_crew", [String(job["id"])]), 260.0))
        else:
            text = "PICKUP %s: %d × %s at %s each (%d%% off), collect at the ASIC Market • %.1f days left" % [String(job["id"]), int(job["units"]), String(job["model"]["name"]),
                _money(float(job["unit_price"])), int(ServiceRuns.PICKUP_DISCOUNT * 100.0), maxf(0.0, float(job["until"]) - now)]
            row.add_child(_label(text, 13))

func _process(_delta: float) -> void:
    if visible and tab == "service" and not (world.call("runs_cargo") as Dictionary).is_empty():
        status.text = String(world.call("runs_status_line"))

func _unhandled_input(event: InputEvent) -> void:
    if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        visible = false
        get_viewport().set_input_as_handled()
