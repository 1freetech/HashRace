extends CanvasLayer
## v0.222 The stock desk (O): take your company public, raise money or buy
## stock back, fight raiders, trade rival stock, and run your subsidiaries.

const VALUATION = preload("res://systems/company_valuation.gd")
const GREEN := Color("64ff8c")
const RED := Color("ff5a5a")
const AMBER := Color("ffb347")
const DIM := Color("8a96a0")
const INK := Color("e8eef2")

## Pie of who owns you.
class Owners extends Control:
    var rows: Array = []
    var colors: Array = []

    func _draw() -> void:
        var c := Vector2(size.y * 0.5, size.y * 0.5)
        var r := size.y * 0.5 - 4.0
        var a := -PI * 0.5
        for i in range(rows.size()):
            var share := float(rows[i]["share"])
            if share <= 0.0:
                continue
            var b := a + TAU * share
            var pts := PackedVector2Array([c])
            var steps := maxi(2, int(share * 64.0))
            for k in range(steps + 1):
                var t := lerpf(a, b, float(k) / float(steps))
                pts.append(c + Vector2(cos(t), sin(t)) * r)
            draw_colored_polygon(pts, colors[i])
            a = b
        draw_circle(c, r * 0.48, Color(0.03, 0.04, 0.05))
        var font := ThemeDB.fallback_font
        var y := 14.0
        for i in range(rows.size()):
            draw_rect(Rect2(size.y + 10.0, y - 10.0, 12.0, 12.0), colors[i])
            draw_string(font, Vector2(size.y + 28.0, y), "%s  %.1f%%" % [String(rows[i]["name"]), float(rows[i]["share"]) * 100.0], HORIZONTAL_ALIGNMENT_LEFT, size.x - size.y - 30.0, 14, INK)
            y += 22.0

var world: Node
var panel: Panel
var summary: Label
var status: Label
var body: VBoxContainer
var scroll: ScrollContainer
var tab := "stock"
var tab_buttons: Dictionary = {}

func setup(owner_world: Node) -> void:
    world = owner_world
    layer = 64
    visible = false
    panel = Panel.new()
    panel.position = Vector2(16.0, 14.0)
    panel.size = Vector2(1408.0, 872.0)
    panel.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.03, 0.04, 0.05, 1.0)
    box.border_color = Color("7fe3ff")
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := _label(panel, Vector2(22.0, 12.0), Vector2(600.0, 34.0), 26, Color("ff9f43"))
    title.text = "STOCK DESK"
    summary = _label(panel, Vector2(22.0, 48.0), Vector2(1200.0, 24.0), 16, Color("7fe3ff"))
    var x := 22.0
    for t in [["stock", "YOUR STOCK"], ["market", "MARKET"], ["subs", "SUBSIDIARIES"]]:
        var b := _button(panel, String(t[1]), Vector2(x, 80.0), Vector2(160.0, 32.0), set_tab.bind(String(t[0])))
        b.toggle_mode = true
        tab_buttons[String(t[0])] = b
        x += 168.0
    _button(panel, "LEADERBOARD  [L]", Vector2(1040.0, 80.0), Vector2(180.0, 32.0), _open_board)
    _button(panel, "CLOSE  [O]", Vector2(1236.0, 12.0), Vector2(150.0, 34.0), close)
    scroll = ScrollContainer.new()
    scroll.position = Vector2(22.0, 124.0)
    scroll.size = Vector2(1364.0, 680.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    body = VBoxContainer.new()
    body.custom_minimum_size = Vector2(1350.0, 0.0)
    body.add_theme_constant_override("separation", 8)
    scroll.add_child(body)
    status = _label(panel, Vector2(22.0, 814.0), Vector2(1364.0, 48.0), 14, AMBER)
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.clip_text = false

func _label(parent: Control, pos: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
    var l := Label.new()
    l.position = pos
    l.size = size
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    l.clip_text = true
    parent.add_child(l)
    return l

func _button(parent: Control, text: String, pos: Vector2, size: Vector2, action: Callable) -> Button:
    var b := Button.new()
    b.text = text
    b.position = pos
    b.size = size
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(action)
    parent.add_child(b)
    return b

## A row in the body: a dark card holding an HBox.
func _card(height: float) -> HBoxContainer:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(1350.0, height)
    p.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.06, 0.08, 0.1)
    box.set_corner_radius_all(6)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 8
    box.content_margin_bottom = 8
    p.add_theme_stylebox_override("panel", box)
    body.add_child(p)
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 10)
    p.add_child(h)
    return h

func _text(parent: Control, text: String, width: float, font_size: int = 15, color: Color = INK) -> Label:
    var l := Label.new()
    l.text = text
    l.custom_minimum_size = Vector2(width, 0.0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    parent.add_child(l)
    return l

func _act(parent: Control, text: String, enabled: bool, action: Callable, width: float = 150.0) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(width, 38.0)
    b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    b.focus_mode = Control.FOCUS_NONE
    b.disabled = not enabled
    b.add_theme_font_size_override("font_size", 13)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func _heading(text: String, color: Color = GREEN) -> void:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", 18)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    body.add_child(l)

func open(start_tab: String = "") -> void:
    if start_tab != "":
        tab = start_tab
    visible = true
    world.call("stock_mark_all")
    status.text = ""
    refresh()

func close() -> void:
    visible = false

func set_tab(id: String) -> void:
    tab = id
    refresh()

func _do(result: Variant) -> void:
    status.text = String(result)
    status.add_theme_color_override("font_color", RED if String(result).begins_with("Need") or String(result).contains("won't") else AMBER)
    refresh()

func _money(v: float) -> String:
    return String(world.call("_v193_short", v))

func refresh() -> void:
    if world == null or not visible:
        return
    for id in tab_buttons.keys():
        (tab_buttons[id] as Button).button_pressed = id == tab
    for c in body.get_children():
        c.queue_free()
    var me: Dictionary = world.call("val_company", -1)
    var listed := bool(world.call("stock_public"))
    summary.text = "%s  •  %s  •  share price $%.2f  •  market cap %s  •  you own %.1f%%  •  stakes held %s" % [String(me["name"]),
        "LISTED" if listed else "PRIVATE", float(me["price"]), _money(float(me["mcap"])), float(world.call("stock_insider_share")) * 100.0, _money(float(world.call("stock_stakes_value")))]
    match tab:
        "stock": _build_stock(me)
        "market": _build_market()
        "subs": _build_subs()

# --- YOUR STOCK ---------------------------------------------------------------------

func _build_stock(me: Dictionary) -> void:
    var st: Dictionary = world.call("stock_state")
    var bid: Dictionary = st["bid"]
    if not bid.is_empty():
        var idx := int(bid["idx"])
        var name := String(world.rivals[idx]["name"])
        var row := _card(96.0)
        var held := float((st["holders"] as Dictionary).get("r%d" % idx, 0.0)) / float(world.call("stock_shares"))
        # v0.225 The tender offer: what they'd hold if it closed today.
        var t: Dictionary = world.call("takeover_tender_outcome", idx, bid)
        var vote := float(world.call("takeover_vote_share"))
        var fate := "YOU WIN THE VOTE (you and friendly funds hold %.0f%%)" % (vote * 100.0) if vote >= 0.5 else \
            ("THEY TAKE THE COMPANY: the campaign ends" if float(t["after"]) >= 0.5 else "they win board seats and %.0f%% of profitable months" % (VALUATION.BOARD_SKIM * 100.0))
        _text(row, "HOSTILE BID: %s holds %.1f%% and offers $%.2f a share. %d days left. If it closed today about %.0f%% of the public float would sell to them: %.0f%% in total. Outcome now: %s." % [
            name, held * 100.0, float(t["offer"]), int(ceil(float(bid["deadline"]) - float(world.get("elapsed_campaign_days")))), float(t["take"]) * 100.0, float(t["after"]) * 100.0, fate], 560.0, 14, RED)
        var defend := VBoxContainer.new()
        defend.add_theme_constant_override("separation", 4)
        row.add_child(defend)
        var line1 := HBoxContainer.new()
        line1.add_theme_constant_override("separation", 6)
        defend.add_child(line1)
        var line2 := HBoxContainer.new()
        line2.add_theme_constant_override("separation", 6)
        defend.add_child(line2)
        var g: Dictionary = world.call("stock_greenmail_quote", idx)
        _act(line1, "BUY THEIR STAKE  %s" % _money(float(g["cost"])), bool(g["ok"]), func() -> void: _do(world.call("stock_greenmail", idx)), 250.0)
        var k: Dictionary = world.call("stock_knight_quote")
        _act(line1, "WHITE KNIGHT  +%s" % _money(float(k["raise"])), bool(k["ok"]), func() -> void: _do(world.call("stock_white_knight")), 250.0)
        var c: Dictionary = world.call("takeover_counter_quote")
        var cb := _act(line2, "COUNTER-BID: BUY 25%% OF THEM  %s" % _money(float(c["cost"])), bool(c["ok"]), func() -> void: _do(world.call("takeover_counter_bid")), 506.0)
        cb.tooltip_text = "Own a quarter of the bidder and its bid dies. %s" % String(c["why"])
    var top := _card(220.0)
    var owners := Owners.new()
    owners.custom_minimum_size = Vector2(520.0, 200.0)
    var holders: Array = world.call("stock_holders")
    owners.rows = holders
    for h in holders:
        match String(h["kind"]):
            "insider": owners.colors.append(GREEN)
            "public": owners.colors.append(Color("5a6a78"))
            "activist": owners.colors.append(Color("e0a030"))
            _: owners.colors.append(world.call("company_color", int(h["idx"])))
    top.add_child(owners)
    var facts := "SHARES OUTSTANDING   %s\nSHARE PRICE   $%.2f\nMARKET CAP   %s\nBOOK VALUE   %s\nP/E   %s\nPUBLIC FLOAT   %s shares" % [
        String(world.call("_rgn_group", int(float(st["shares"])))), float(me["price"]), _money(float(me["mcap"])), _money(float(me["book"])),
        ("%.1f×" % float(me["pe"])) if float(me["pe"]) > 0.0 else "n/a", String(world.call("_rgn_group", int(float(world.call("stock_float")))))]
    _text(top, facts, 360.0, 16)
    var notes := "Keep over 50% and no raider can take board seats." if bool(world.call("stock_public")) else \
        "Private: you own all of it. Go public to raise cash by selling part of the company. Listed companies pay %s a year in listing costs, and rivals can buy your stock." % _money(VALUATION.LISTING_COST_YEAR)
    for key in (st["board"] as Dictionary).keys():
        notes += "\n%s sits on your board and takes %.0f%% of profitable months. Buy their stake to remove them." % [String(world.rivals[int(String(key).substr(1))]["name"]), VALUATION.BOARD_SKIM * 100.0]
    _text(top, notes, 420.0, 14, DIM)
    if not bool(world.call("stock_public")):
        _heading("GO PUBLIC (IPO)")
        var row := _card(60.0)
        var q0: Dictionary = world.call("stock_ipo_quote", 0)
        _text(row, "Banks price the IPO %.0f%% under fair value and take %.0f%%. %s" % [VALUATION.IPO_DISCOUNT * 100.0, VALUATION.IPO_FEE * 100.0, String(q0["why"])], 420.0, 14, DIM if bool(q0["ok"]) else RED)
        for i in range(VALUATION.IPO_FLOATS.size()):
            var q: Dictionary = world.call("stock_ipo_quote", i)
            var n := i
            _act(row, "SELL %.0f%%  → +%s" % [float(q["float"]) * 100.0, _money(float(q["raise"]))], bool(q["ok"]), func() -> void: _do(world.call("stock_ipo", n)), 200.0)
    else:
        _heading("RAISE MONEY OR BUY STOCK BACK")
        var row := _card(60.0)
        for i in range(VALUATION.ISSUE_SIZES.size()):
            var q: Dictionary = world.call("stock_issue_quote", i)
            var n := i
            _act(row, "ISSUE %.0f%%  +%s  (you → %.0f%%)" % [float(q["size"]) * 100.0, _money(float(q["raise"])), float(q["insider_after"]) * 100.0], bool(q["ok"]), func() -> void: _do(world.call("stock_issue", n)), 300.0)
        for i in range(VALUATION.BUYBACK_SIZES.size()):
            var q: Dictionary = world.call("stock_buyback_quote", i)
            var n := i
            _act(row, "BUY BACK %.0f%%  -%s  (you → %.0f%%)" % [VALUATION.BUYBACK_SIZES[i] * 100.0, _money(float(q["cost"])), float(q["insider_after"]) * 100.0], bool(q["ok"]), func() -> void: _do(world.call("stock_buyback", n)), 300.0)
        var why: String = String((world.call("stock_issue_quote", 0) as Dictionary)["why"])
        if why != "":
            _text(body, why, 1300.0, 13, DIM)
        # v0.225 Activist funds.
        var acts: Dictionary = st.get("activists", {})
        if not acts.is_empty():
            _heading("ACTIVIST FUNDS", AMBER)
            for fund in acts.keys():
                var a: Dictionary = acts[fund]
                var r3 := _card(50.0)
                var mood := "VOTES WITH YOU" if bool(a.get("friendly", false)) else ("HOSTILE: sells to any bidder" if bool(a.get("hostile", false)) else \
                    "demands %s: %d days left" % [String(world.call("activist_demand_text", String(fund))), int(ceil(float(a["deadline"]) - float(world.get("elapsed_campaign_days"))))])
                _text(r3, "%s  •  %.1f%%  •  %s" % [String(fund), float(a["shares"]) / float(world.call("stock_shares")) * 100.0, mood], 760.0, 14,
                    GREEN if bool(a.get("friendly", false)) else (RED if bool(a.get("hostile", false)) else AMBER))
                var f2 := String(fund)
                var sq: Dictionary = world.call("activist_settle_quote", f2)
                _act(r3, "BUY THEM OUT  %s" % _money(float(sq["cost"])), bool(sq["ok"]), func() -> void: _do(world.call("activist_settle", f2)), 240.0)
        if not (st["holders"] as Dictionary).is_empty():
            _heading("RIVALS ON YOUR REGISTER", AMBER)
            for key in (st["holders"] as Dictionary).keys():
                var idx := int(String(key).substr(1))
                var r2 := _card(50.0)
                _text(r2, "%s  •  %.1f%%%s" % [String(world.rivals[idx]["name"]), float(st["holders"][key]) / float(world.call("stock_shares")) * 100.0, "  •  ON YOUR BOARD" if (st["board"] as Dictionary).has(key) else ""], 700.0)
                var g: Dictionary = world.call("stock_greenmail_quote", idx)
                _act(r2, "BUY THEIR STAKE  %s" % _money(float(g["cost"])), bool(g["ok"]), func() -> void: _do(world.call("stock_greenmail", idx)), 240.0)

# --- MARKET ------------------------------------------------------------------------

func _build_market() -> void:
    _text(body, "Buy rival stock on the open market. Each purchase moves the price up as your stake grows. A stake cuts what you pay to buy the company out, and at %.0f%% you hold the votes: a merger offer passes. If a rival you hold is taken over, you're paid your share." % (VALUATION.CONTROL_STAKE * 100.0), 1340.0, 14, DIM)
    var head := _card(30.0)
    for h in [["COMPANY", 200.0], ["PRICE", 80.0], ["MCAP", 80.0], ["YOUR STAKE", 100.0], ["VALUE", 80.0], ["GAIN", 90.0]]:
        _text(head, String(h[0]), float(h[1]), 12, DIM)
    for idx in range(world.rivals.size()):
        var r: Dictionary = world.rivals[idx]
        if bool(r.get("merged", false)):
            continue
        var v: Dictionary = world.call("val_company", idx)
        var stake := float(world.call("stock_stake_share", idx))
        var shares := float(world.call("stock_stake_shares", idx))
        var value := shares * float(v["price"])
        var cost := float((world.call("stock_state")["cost"] as Dictionary).get("r%d" % idx, 0.0))
        var row := _card(50.0)
        _text(row, String(r["name"]), 200.0, 15, world.call("company_color", idx))
        _text(row, "$%.2f" % float(v["price"]), 80.0)
        _text(row, _money(float(v["mcap"])), 80.0)
        _text(row, "%.1f%%" % (stake * 100.0) if stake > 0.0 else "—", 100.0, 15, GREEN if stake >= VALUATION.CONTROL_STAKE else INK)
        _text(row, _money(value) if shares > 0.0 else "—", 80.0)
        _text(row, String(world.call("_signed_money", value - cost)) if shares > 0.0 else "—", 90.0, 15, GREEN if value >= cost else RED)
        for i in range(VALUATION.STAKE_SIZES.size()):
            var q: Dictionary = world.call("stock_stake_quote", idx, i)
            var n := i
            _act(row, "BUY %.0f%%  %s" % [VALUATION.STAKE_SIZES[i] * 100.0, _money(float(q["cost"]))], bool(q["ok"]), func() -> void: _do(world.call("stock_buy_stake", idx, n)), 140.0)
        _act(row, "SELL ALL", shares > 0.0, func() -> void: _do(world.call("stock_sell_stake", idx, 1.0)), 100.0)
        var aq: Dictionary = world.call("acq_quote", idx)
        if not aq.is_empty():
            _act(row, ("TAKE CONTROL  %s" if stake >= VALUATION.CONTROL_STAKE else "BUY OUT  %s") % _money(float(aq["tender"])), bool(aq["can_tender"]), func() -> void: _do(world.call("acq_buyout", idx)), 190.0)

# --- SUBSIDIARIES --------------------------------------------------------------------

func _build_subs() -> void:
    var list: Array = world.call("subs")
    _text(body, "Companies you buy keep their brand, staff and sites as subsidiaries. A subsidiary keeps its hosting clients (%s a miner a month) but runs its own HQ (%s a month, plus %s a miner, plus its payroll). FOLD IN to drop both, bring the staff onto your roster and save %.1f%% of your power bill per company (up to %.0f%%). SELL OFF to spin it out as its own company again." % [
        _money(VALUATION.SUB_BRAND_PER_MINER), _money(VALUATION.SUB_OVERHEAD_BASE), _money(VALUATION.SUB_OVERHEAD_PER_MINER), VALUATION.FOLD_POWER_SAVING * 100.0, VALUATION.FOLD_POWER_SAVING_CAP * 100.0], 1340.0, 14, DIM)
    if list.is_empty():
        _text(body, "No subsidiaries yet. Buy a rival from the COMPANIES page of the shop (B) or the MARKET tab.", 1340.0, 16)
        return
    for raw in list:
        var s: Dictionary = raw
        var status_text := String(s["status"])
        if status_text == "sub":
            var b: Dictionary = world.call("sub_books", s)
            var row := _card(64.0)
            var name_edit := LineEdit.new()
            name_edit.text = String(s["name"])
            name_edit.custom_minimum_size = Vector2(220.0, 38.0)
            name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            name_edit.max_length = 28
            row.add_child(name_edit)
            var id := int(s["id"])
            _act(row, "RENAME", true, func() -> void: _do(world.call("sub_rename", id, name_edit.text)), 90.0)
            var line := "%s  •  %s miners  •  %.1f MW  •  %d site%s  •  %d staff\nBrand %s − HQ %s = %s a month" % [
                ("was " + String(s["orig"])) if String(s["orig"]) != String(s["name"]) else "bought day %d for %s" % [int(s["day"]), _money(float(s["paid"]))],
                String(world.call("_rgn_group", int(s["machines"]))), float(s["mw"]), (s["sites"] as Array).size(), "" if (s["sites"] as Array).size() == 1 else "s",
                (s.get("staff", []) as Array).size(), _money(float(b["brand"])), _money(float(b["overhead"])), String(world.call("_signed_money", float(b["net"])))]
            _text(row, line, 480.0, 14, GREEN if float(b["net"]) >= 0.0 else AMBER)
            var fold := float(world.call("sub_fold_cost", s))
            _act(row, "FOLD IN  %s" % _money(fold), float(world.player.get("cash", 0.0)) >= fold, func() -> void: _do(world.call("sub_fold", id)), 170.0)
            var q: Dictionary = world.call("sub_sell_quote", id)
            var sell := _act(row, "SELL OFF  +%s" % _money(float(q["price"])), bool(q["ok"]), func() -> void: _do(world.call("sub_sell", id)), 190.0)
            sell.tooltip_text = String(q["why"])
        else:
            var row := _card(40.0)
            var what := "folded in on day %d" % int(s.get("fold_day", 0)) if status_text == "folded" else "sold on day %d for %s" % [int(s.get("sold_day", 0)), _money(float(s.get("sold_for", 0.0)))]
            _text(row, "%s  •  %s" % [String(s["name"]), what], 1300.0, 14, DIM)
    if int(world.call("sub_folded_count")) > 0:
        _text(body, "Shared buying from folded-in companies saves about %s a month on power." % _money(float(world.call("sub_power_saving"))), 1340.0, 14, GREEN)

func _open_board() -> void:
    close()
    var host := get_parent()
    if host != null and host != world and host.has_method("open_leaderboard"):
        host.call("open_leaderboard")
    else:
        world.call("open_leaderboard")

func _unhandled_input(event: InputEvent) -> void:
    if not visible or not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
        return
    if get_viewport().gui_get_focus_owner() is LineEdit:
        if (event as InputEventKey).keycode == KEY_ESCAPE:
            get_viewport().gui_get_focus_owner().release_focus()
            get_viewport().set_input_as_handled()
        return
    match (event as InputEventKey).keycode:
        KEY_ESCAPE, KEY_O:
            close()
        KEY_TAB:
            var order := ["stock", "market", "subs"]
            set_tab(order[(order.find(tab) + 1) % order.size()])
        _:
            return
    get_viewport().set_input_as_handled()
