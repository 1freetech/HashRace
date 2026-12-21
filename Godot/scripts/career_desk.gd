extends CanvasLayer
## v0.225 The career screen (Z): this campaign's scorecard, the milestones
## every campaign can earn (and what they unlock), and the companies your
## work fleet grows into.

const Legacy = preload("res://systems/legacy.gd")
const FleetBiz = preload("res://systems/fleet_business.gd")
const Vehicles = preload("res://systems/vehicles.gd")
const GREEN := Color("64ff8c")
const RED := Color("ff5a5a")
const AMBER := Color("ffb347")
const DIM := Color("8a96a0")
const INK := Color("e8eef2")
const GRADE_COLORS := {"S": Color("ffd84d"), "A": Color("64ff8c"), "B": Color("7fe3ff"), "C": Color("ffb347"), "D": Color("ff7a7a")}

## The big grade letter in a ring.
class Grade extends Control:
    var letter := "C"
    var col := Color.WHITE
    func _draw() -> void:
        var c := size * 0.5
        var r := minf(size.x, size.y) * 0.46
        draw_circle(c, r, Color(0.05, 0.07, 0.09))
        draw_arc(c, r, 0.0, TAU, 64, col, 5.0, true)
        draw_arc(c, r - 9.0, 0.0, TAU, 64, col.darkened(0.5), 2.0, true)
        var font := get_theme_default_font()
        var fs := int(r * 1.15)
        var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        draw_string(font, c + Vector2(-w * 0.5, fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

var world: Node
var panel: Panel
var summary: Label
var status: Label
var scroll: ScrollContainer
var body: VBoxContainer
var tab := "score"
var tab_buttons := {}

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
    box.border_color = Color("ffd84d")
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := _label(panel, Vector2(22.0, 12.0), Vector2(700.0, 34.0), 26, Color("ff9f43"))
    title.text = "CAREER  //  scorecard, milestones, fleet companies"
    summary = _label(panel, Vector2(22.0, 48.0), Vector2(1200.0, 24.0), 16, Color("7fe3ff"))
    var x := 22.0
    for t in [["score", "SCORECARD"], ["milestones", "MILESTONES & UNLOCKS"], ["fleet", "FLEET COMPANIES"]]:
        var b := _button(panel, String(t[1]), Vector2(x, 80.0), Vector2(220.0, 32.0), set_tab.bind(String(t[0])))
        b.toggle_mode = true
        tab_buttons[String(t[0])] = b
        x += 228.0
    _button(panel, "CLOSE  [Z]", Vector2(1236.0, 12.0), Vector2(150.0, 34.0), close)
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

func _card(height: float, tint: Color = Color(0.06, 0.08, 0.1)) -> HBoxContainer:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(1350.0, height)
    p.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = tint
    box.set_corner_radius_all(6)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 8
    box.content_margin_bottom = 8
    p.add_theme_stylebox_override("panel", box)
    body.add_child(p)
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 12)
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
    status.text = ""
    refresh()

func close() -> void:
    visible = false

func set_tab(id: String) -> void:
    tab = id
    refresh()

func _do(result: Variant) -> void:
    status.text = String(result)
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
    var profile: Dictionary = world.call("legacy_profile")
    var earned := (profile.get("earned", {}) as Dictionary).size()
    summary.text = "%s  •  milestones earned (all campaigns): %d of %d  •  unlocks: %d of %d  •  charter: %s" % [String(world.player.get("name", "")),
        earned, Legacy.MILESTONES.size(), Legacy.unlocked_list(profile).size(), Legacy.UNLOCKS.size(),
        String(Legacy.CHARTERS.get(String(world.call("legacy_charter")), {}).get("name", "Standard"))]
    match tab:
        "score": _build_score(profile)
        "milestones": _build_milestones(profile)
        "fleet": _build_fleet()

# --- SCORECARD --------------------------------------------------------------------

func _build_score(profile: Dictionary) -> void:
    var card: Dictionary = world.call("legacy_scorecard")
    var st: Dictionary = card["stats"]
    var top := _card(250.0, Color(0.05, 0.07, 0.09))
    var g := Grade.new()
    g.custom_minimum_size = Vector2(220.0, 220.0)
    g.letter = String(card["grade"])
    g.col = GRADE_COLORS.get(g.letter, INK)
    top.add_child(g)
    var head := VBoxContainer.new()
    head.add_theme_constant_override("separation", 6)
    top.add_child(head)
    var outcome := String(card["outcome"])
    _text(head, outcome.to_upper(), 620.0, 24, RED if outcome.begins_with("Taken over") else (GREEN if bool(st["objective"]) else AMBER))
    _text(head, "%d POINTS  •  GRADE %s  •  year %.1f of the campaign" % [int(card["points"]), String(card["grade"]), float(world.get("elapsed_campaign_days")) / 365.0], 620.0, 18, INK)
    _text(head, "Grades: S 1,100+ • A 800+ • B 550+ • C 300+ • D below. Points come from company value, peak hashrate, your best year, awards, buyouts, takeovers fought off, halvings survived, going public, the objective, service runs and fleet companies. A takeover keeps 60%.", 620.0, 13, DIM)
    var facts := "COMPANY VALUE   %s\nPEAK HASHRATE   %s\nBEST YEAR   %s profit%s\nLEAGUE AWARDS   %d\nRIVALS ABSORBED   %d\nTAKEOVERS FOUGHT OFF   %d\nHALVINGS SURVIVED   %d\nWENT PUBLIC   %s\nOBJECTIVE   %s\nSERVICE RUNS   %d\nFLEET COMPANIES   %d" % [
        _money(float(st["value"])), _hash(float(st["peak_th"])), _money(float(st["best_year"])), ("  (year %d)" % int(card["best_year_no"])) if float(st["best_year"]) > 0.0 else "",
        int(st["awards"]), int(st["buyouts"]), int(st["defended"]), int(st["halvings"]), "yes" if bool(st["ipo"]) else "no",
        "complete" if bool(st["objective"]) else "not yet", int(st["runs_done"]), int(st["fleet_cos"])]
    _text(top, facts, 420.0, 15, INK)
    _heading("MILESTONES THIS CAMPAIGN  (%d of %d)" % [(card["met"] as Array).size(), Legacy.MILESTONES.size()], AMBER)
    var chips := HFlowContainer.new()
    chips.add_theme_constant_override("h_separation", 8)
    chips.add_theme_constant_override("v_separation", 8)
    chips.custom_minimum_size = Vector2(1350.0, 0.0)
    body.add_child(chips)
    for m in Legacy.MILESTONES:
        var got := (card["met"] as Array).has(String(m["id"]))
        var chip := Label.new()
        chip.text = ("✓ " if got else "· ") + String(m["name"])
        chip.tooltip_text = String(m["how"])
        chip.mouse_filter = Control.MOUSE_FILTER_PASS
        chip.add_theme_font_size_override("font_size", 14)
        chip.add_theme_color_override("font_color", GREEN if got else Color("55606a"))
        chip.set_meta("neon_skip", true)
        chips.add_child(chip)
    var runs: Array = profile.get("runs", [])
    _heading("PAST CAMPAIGNS ON THIS COMPUTER", AMBER)
    if runs.is_empty():
        _text(body, "None finished yet. When a campaign ends (its calendar runs out, or someone takes your company over) its scorecard is kept here.", 1300.0, 14, DIM)
    for r in runs:
        var row := _card(36.0)
        var gr := String((r as Dictionary).get("grade", "?"))
        _text(row, gr, 40.0, 18, GRADE_COLORS.get(gr, INK))
        _text(row, "%s  •  %s  •  %d points  •  %.1f years  •  value %s  •  %d milestones  •  %s" % [String(r.get("company", "")), String(r.get("outcome", "")),
            int(r.get("points", 0)), float(r.get("years", 0.0)), _money(float(r.get("value", 0.0))), int(r.get("milestones", 0)), String(r.get("date", ""))], 1240.0, 14, INK)

func _hash(th: float) -> String:
    if th >= 1.0e6:
        return "%.2f EH/s" % (th / 1.0e6)
    if th >= 1.0e3:
        return "%.1f PH/s" % (th / 1.0e3)
    return "%.0f TH/s" % th

# --- MILESTONES ---------------------------------------------------------------------

func _build_milestones(profile: Dictionary) -> void:
    _text(body, "Milestones are earned once, in any campaign, and stay earned on this computer. Each one unlocks something for every campaign after: vehicles at the dealer, logos and colors (BRAND & NAME), and founding charters and market scenarios on the campaign setup screen.", 1340.0, 14, DIM)
    for m in Legacy.MILESTONES:
        var id := String(m["id"])
        var got := Legacy.earned(profile, id)
        var row := _card(54.0, Color(0.05, 0.1, 0.07) if got else Color(0.06, 0.08, 0.1))
        _text(row, "✓" if got else "○", 30.0, 22, GREEN if got else Color("55606a"))
        var e: Dictionary = (profile["earned"] as Dictionary).get(id, {})
        _text(row, "%s\n%s" % [String(m["name"]).to_upper(), String(m["how"]) if not got else "Earned by %s on %s." % [String(e.get("company", "")), String(e.get("date", ""))]], 520.0, 14, GREEN if got else INK)
        var what: Array = []
        for u in m["unlocks"]:
            what.append(String(Legacy.UNLOCKS[String(u)]["name"]))
        _text(row, ("UNLOCKED: " if got else "UNLOCKS: ") + ", ".join(what), 720.0, 14, AMBER if got else DIM)
    _heading("FOUNDING CHARTERS", AMBER)
    for ch in Legacy.CHARTER_ORDER:
        var c: Dictionary = Legacy.CHARTERS[ch]
        var open := Legacy.unlocked(profile, String(c["unlock"]))
        var row2 := _card(40.0)
        _text(row2, "%s  •  %s" % [String(c["name"]).to_upper(), "OPEN" if open else "LOCKED: " + String(Legacy.source_of(String(c["unlock"])).get("name", ""))], 420.0, 14, GREEN if open else DIM)
        _text(row2, String(c["blurb"]), 880.0, 14, INK if open else DIM)

# --- FLEET COMPANIES ------------------------------------------------------------------

func _build_fleet() -> void:
    var counts: Dictionary = world.call("fleet_counts")
    var fleet_line: Array = []
    for k in Vehicles.ALL:
        if int(counts.get(k, 0)) > 0:
            fleet_line.append("%d × %s" % [int(counts[k]), String(Vehicles.info(String(k))["name"])])
    var top := _card(50.0)
    _text(top, "YOUR FLEET: " + (", ".join(fleet_line) if not fleet_line.is_empty() else "nothing yet") + "  •  service runs hauled: %d" % int(world.player.get("runs_done", 0)), 1050.0, 15, INK)
    _act(top, "VEHICLE DEALER", true, func() -> void: world.call("open_vehicle_shop"), 200.0)
    for kind in FleetBiz.ORDER:
        var info := FleetBiz.info(String(kind))
        var co: Dictionary = world.call("fleet_co", String(kind))
        _heading(String(info["name"]).to_upper() + ("  •  " + String(co["name"]) if not co.is_empty() else ""), GREEN if not co.is_empty() else AMBER)
        if co.is_empty():
            var req: Dictionary = world.call("fleet_requirements", String(kind))
            var row := _card(120.0)
            var col := VBoxContainer.new()
            col.custom_minimum_size = Vector2(900.0, 0.0)
            row.add_child(col)
            _text(col, String(info["blurb"]), 900.0, 14, INK)
            for l in req["lines"]:
                _text(col, ("✓ " if bool(l[1]) else "✗ ") + String(l[0]), 900.0, 14, GREEN if bool(l[1]) else RED)
            var k2 := String(kind)
            _act(row, "FOUND IT  %s" % _money(float(info["found"])), bool(req["ok"]) and float(world.player.get("cash", 0.0)) >= float(info["found"]),
                func() -> void: _do(world.call("fleet_found", k2)), 260.0)
        else:
            var books: Dictionary = world.call("fleet_books", co)
            var row2 := _card(110.0, Color(0.05, 0.09, 0.07))
            var units: Dictionary = world.call("fleet_units", String(kind))
            var ul: Array = []
            for k in units.keys():
                ul.append("%d × %s" % [int(units[k]), String(Vehicles.info(String(k))["name"])])
            var lines := "LEVEL %d  •  %.0f%% of the fleet busy  •  running %s  •  trading %d months\nTHIS MONTH (projected): revenue %s  •  costs %s  •  profit %s%s\nEARNED SO FAR %s  •  worth about %s" % [
                int(co.get("level", 1)), float(books["use"]) * 100.0, ", ".join(ul) if not ul.is_empty() else "no vehicles: buy some at the dealer", int(co.get("months", 0)),
                _money(float(books["revenue"])), _money(float(books["cost"])), _money(float(books["profit"])),
                ("  •  %.0f board jobs, quality %.2f×" % [float(books.get("jobs", 0.0)), float(books.get("quality", 1.0))]) if String(kind) == "repair" else "",
                _money(float(co.get("earned", 0.0))), _money(FleetBiz.value(float(books["profit"]), 1, 0.0))]
            _text(row2, lines, 900.0, 15, INK)
            _text(row2, String(info["blurb"]) + " More vehicles, more contracts; it levels up every six months.", 400.0, 13, DIM)
