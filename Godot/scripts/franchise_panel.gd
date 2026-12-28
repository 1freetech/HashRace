extends CanvasLayer
## The franchise hub (F7, or FRANCHISE + LEAGUE in NAV): league leaders with
## sortable statistics, the award race and history, your roster with player
## development and contracts, free agency, the draft, training facilities and
## the record book.
## The world owns the data; this layer only draws it and calls the world's
## franchise_* actions. The clock and walking hold while it is open.

const FStaff = preload("res://systems/franchise_staff.gd")
const FLeague = preload("res://systems/franchise_league.gd")
const FContracts = preload("res://systems/franchise_contracts.gd")
const LotCatalog = preload("res://scripts/lot_catalog.gd")
const GREEN := Color("39ff14")
const ORANGE := Color("ff7a1a")
const DIM := Color("7fae8a")
const PANEL_POS := Vector2(30, 30)
const PANEL_SIZE := Vector2(1380, 840)
const TABS := [["inbox", "INBOX"], ["leaders", "LEAGUE LEADERS"], ["awards", "AWARDS"], ["roster", "ROSTER"], ["payroll", "PAYROLL"],
    ["free_agency", "FREE AGENCY"], ["rivals", "RIVALS"], ["draft", "DRAFT"], ["training", "TRAINING"], ["records", "RECORDS + HOF"]]

var world: Node
var panel: Panel
var body: Control
var status: Label
var tab := "leaders"
var category := "Computing"
var stat_id := "total_hash"
var scope := "season"
var reverse := false
var selected_emp := -1
var confirm_release := -1
var selected_fa := -1
var selected_prospect := -1
var rival_key := ""
var selected_rival_emp := -1
var term_years := 0
var term_for := -1

class CareerChart extends Control:
    var history: Array = []
    func _draw() -> void:
        var r := Rect2(Vector2(34, 8), size - Vector2(44, 30))
        draw_rect(r, Color(0, 0, 0, 1), true)
        draw_rect(r, Color("1f5f2a"), false, 1.0)
        var font := ThemeDB.fallback_font
        for v in [50, 75, 100]:
            var y := r.end.y - (float(v) - 40.0) / 60.0 * r.size.y
            draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.15, 0.4, 0.2, 0.6), 1.0)
            draw_string(font, Vector2(2, y + 4), str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("7fae8a"))
        if history.is_empty():
            return
        var first := int(history[0]["year"])
        var last := maxi(first + 1, int(history[-1]["year"]))
        var pts := PackedVector2Array()
        for h in history:
            var x := r.position.x + (float(int(h["year"]) - first) / float(last - first)) * r.size.x
            var y := r.end.y - (clampf(float(h["ovr"]), 40.0, 100.0) - 40.0) / 60.0 * r.size.y
            pts.append(Vector2(x, y))
        if pts.size() >= 2:
            draw_polyline(pts, Color("39ff14"), 2.0)
        for i in range(pts.size()):
            draw_circle(pts[i], 3.0, Color("ff7a1a"))
        draw_string(font, Vector2(r.position.x, size.y - 4), str(first), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("7fae8a"))
        draw_string(font, Vector2(r.end.x - 28, size.y - 4), str(last), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("7fae8a"))

func setup(owner_world: Node) -> void:
    world = owner_world
    name = "FranchisePanel"
    layer = 34
    visible = false
    panel = Panel.new()
    panel.position = PANEL_POS
    panel.size = PANEL_SIZE
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0, 0, 0, 0.97)
    style.border_color = GREEN
    style.set_border_width_all(2)
    style.set_corner_radius_all(6)
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)
    var title := _lbl(panel, "HASH RACE  |  FRANCHISE", Vector2(22, 12), Vector2(600, 30), 22, ORANGE)
    title.name = "FranchiseTitle"
    for i in range(TABS.size()):
        var t: Array = TABS[i]
        var b := _btn(panel, String(t[1]), Vector2(22 + i * 134, 52), Vector2(129, 34), _set_tab.bind(String(t[0])))
        b.name = "Tab_" + String(t[0])
    _btn(panel, "X", Vector2(PANEL_SIZE.x - 50, 10), Vector2(36, 32), close)
    status = _lbl(panel, "", Vector2(22, PANEL_SIZE.y - 34), Vector2(PANEL_SIZE.x - 44, 24), 13, ORANGE)
    body = Control.new()
    body.position = Vector2(22, 98)
    body.size = Vector2(PANEL_SIZE.x - 44, PANEL_SIZE.y - 136)
    panel.add_child(body)

func open(which: String = "leaders") -> void:
    if which == "prospects":
        which = "free_agency"
    tab = which
    status.text = ""
    visible = true
    refresh()

func close() -> void:
    visible = false
    confirm_release = -1

func _input(event: InputEvent) -> void:
    if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        close()
        get_viewport().set_input_as_handled()

func _set_tab(t: String) -> void:
    tab = t
    status.text = ""
    refresh()

## A status line from the world (talks ended, a pick was made).
func show_status(text: String) -> void:
    status.text = text

func _say(text: String) -> void:
    status.text = text
    refresh()

func refresh() -> void:
    if world == null or body == null:
        return
    for c in body.get_children():
        body.remove_child(c)
        c.queue_free()
    for t in TABS:
        var b := panel.get_node_or_null("Tab_" + String(t[0])) as Button
        if b != null:
            b.text = ("▶ " if String(t[0]) == tab else "") + String(t[1])
    var inbox_b := panel.get_node_or_null("Tab_inbox") as Button
    if inbox_b != null:
        var n := (world.call("franchise_inbox") as Array).size()
        inbox_b.text = ("▶ " if tab == "inbox" else "") + ("INBOX (%d)" % n if n > 0 else "INBOX")
    match tab:
        "inbox":
            _inbox()
        "leaders":
            _leaders()
        "awards":
            _awards()
        "roster":
            _roster()
        "payroll":
            _payroll()
        "free_agency", "prospects":
            _free_agency()
        "rivals":
            _rivals()
        "draft":
            _draft()
        "training":
            _training()
        "records":
            _records()

# -- widgets ----------------------------------------------------------------------------

func _lbl(parent: Control, text: String, pos: Vector2, size: Vector2, font_size: int = 13, color: Color = GREEN, wrap: bool = false) -> Label:
    var l := Label.new()
    # Already neon: keep the colours chosen here (orange marks you).
    l.set_meta("neon_skip", true)
    if wrap:
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    else:
        l.clip_text = true
    l.text = text
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.position = pos
    l.size = size
    parent.add_child(l)
    l.size = size
    return l

func _wrap(parent: Control, text: String, pos: Vector2, size: Vector2, font_size: int = 12, color: Color = GREEN) -> Label:
    return _lbl(parent, text, pos, size, font_size, color, true)

func _btn(parent: Control, text: String, pos: Vector2, size: Vector2, action: Callable, font_size: int = 12) -> Button:
    var b := Button.new()
    b.text = text
    b.position = pos
    b.size = size
    b.clip_text = true
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", font_size)
    b.pressed.connect(action)
    parent.add_child(b)
    b.size = size
    return b

func _bar(parent: Control, pos: Vector2, width: float, frac: float, color: Color) -> void:
    var back := ColorRect.new()
    back.position = pos
    back.size = Vector2(width, 6)
    back.color = Color(0.08, 0.2, 0.1)
    parent.add_child(back)
    var fill := ColorRect.new()
    fill.position = pos
    fill.size = Vector2(maxf(1.0, width * clampf(frac, 0.0, 1.0)), 6)
    fill.color = color
    parent.add_child(fill)

func _fr() -> Dictionary:
    return world.get("franchise")

func _me() -> Dictionary:
    return (_fr().get("companies", {}) as Dictionary).get("player", {})

## A prospect worth building around: a real ceiling and room to grow.
func _high_potential(pot: int, ovr: int) -> bool:
    return pot >= 80 and pot - ovr >= 12

func _money(v: float) -> String:
    return FLeague.money(v)

# -- league leaders -------------------------------------------------------------------

func _leaders() -> void:
    var year := int(_fr().get("year", 2027))
    var scope_text := String(FLeague.SCOPE_NAMES[scope])
    if scope == "last":
        scope_text = "%d SEASON" % (year - 1)
    elif scope == "season":
        scope_text = "%d SEASON (TO DATE)" % year
    _lbl(body, "League Leaders  •  %s" % scope_text, Vector2(0, 0), Vector2(900, 28), 18, ORANGE)
    for i in range(FLeague.CATEGORIES.size()):
        var cat: String = FLeague.CATEGORIES[i]
        _btn(body, ("▶ " if cat == category else "") + cat.to_upper(), Vector2(i * 166, 34), Vector2(160, 30), _pick_category.bind(cat), 11)
    var stats := FLeague.stats_in(category)
    for i in range(stats.size()):
        var s: Dictionary = stats[i]
        _btn(body, ("▶ " if String(s["id"]) == stat_id else "") + String(s["name"]), Vector2(i * 230, 72), Vector2(222, 30), _pick_stat.bind(String(s["id"])), 11)
    for i in range(FLeague.SCOPES.size()):
        var sc: String = FLeague.SCOPES[i]
        _btn(body, ("▶ " if sc == scope else "") + String(FLeague.SCOPE_NAMES[sc]), Vector2(i * 150, 110), Vector2(144, 28), _pick_scope.bind(sc), 11)
    _btn(body, "SORT: %s" % ("WORST FIRST" if reverse else "BEST FIRST"), Vector2(612, 110), Vector2(170, 28), _toggle_sort, 11)
    var rows: Array = world.call("franchise_leaders", stat_id, scope)
    if reverse:
        rows.reverse()
    var s_info := FLeague.stat(stat_id)
    _lbl(body, "RANK", Vector2(0, 150), Vector2(60, 22), 12, DIM)
    _lbl(body, "COMPANY", Vector2(70, 150), Vector2(330, 22), 12, DIM)
    _lbl(body, String(s_info["name"]).to_upper(), Vector2(410, 150), Vector2(380, 22), 12, DIM)
    if rows.is_empty():
        _wrap(body, "No finished seasons yet. The first season closes on 1 January; until then THIS SEASON shows the live race.", Vector2(0, 180), Vector2(780, 60), 14)
    var top := 0.0
    for r in rows:
        top = maxf(top, absf(float(r["value"])))
    for i in range(mini(rows.size(), 12)):
        var r: Dictionary = rows[i]
        var y := 178 + i * 40
        var col := ORANGE if bool(r["player"]) else GREEN
        _lbl(body, "%d" % (i + 1), Vector2(0, y), Vector2(60, 24), 16, col)
        _lbl(body, ("YOU  " if bool(r["player"]) else "") + String(r["name"]), Vector2(70, y), Vector2(330, 24), 15, col)
        _lbl(body, FLeague.fmt(stat_id, float(r["value"])), Vector2(410, y), Vector2(200, 24), 15, col)
        var frac := absf(float(r["value"])) / top if top > 0.0 else 0.0
        if not bool(s_info.get("higher", true)) and top > 0.0 and absf(float(r["value"])) > 0.0:
            var lo := absf(float(rows[0]["value"])) if not reverse else absf(float(rows[-1]["value"]))
            frac = clampf(lo / absf(float(r["value"])), 0.0, 1.0)
        _bar(body, Vector2(610, y + 9), 170, frac, ORANGE if bool(r["player"]) else GREEN)
    # Right column: what this stat means and who holds the record.
    var x := 820
    _lbl(body, String(s_info["name"]).to_upper(), Vector2(x, 150), Vector2(510, 24), 16, ORANGE)
    var kind := {"level": "Read at season close.", "avg": "Time-weighted average over the season.", "flow": "Summed over the season."}
    var better := "Higher is better." if bool(s_info.get("higher", true)) else "Lower is better."
    _wrap(body, "%s %s\nCareer: totals for flows, averages for rates, best season for levels." % [String(kind[String(s_info["kind"])]), better], Vector2(x, 178), Vector2(510, 60), 12)
    var rec: Dictionary = (_fr().get("records", {}) as Dictionary).get(stat_id, {})
    var rec_text := "ALL-TIME RECORD: none yet (first season in progress)"
    if not rec.is_empty():
        rec_text = "ALL-TIME RECORD: %s\n%s, %d" % [FLeague.fmt(stat_id, float(rec["value"])), String(rec["name"]), int(rec["year"])]
    _wrap(body, rec_text, Vector2(x, 250), Vector2(510, 50), 14, ORANGE)
    var my_rank := -1
    for i in range(rows.size()):
        if bool(rows[i]["player"]):
            my_rank = i + 1
    _lbl(body, "YOUR RANK: %s" % ("#%d of %d" % [my_rank, rows.size()] if my_rank > 0 else "unranked"), Vector2(x, 310), Vector2(510, 24), 15, ORANGE)
    _wrap(body, "Staff drive these numbers: mining ops, network and electrical engineers lift uptime; electrical and mechanical engineers cut faults; semiconductor engineers earn patents that tune firmware; finance cuts interest; construction speeds builds. Effects are bounded: staff never change machine specs or bypass power limits.", Vector2(x, 350), Vector2(510, 140), 12, DIM)

func _pick_category(cat: String) -> void:
    category = cat
    stat_id = String(FLeague.stats_in(cat)[0]["id"])
    refresh()

func _pick_stat(id: String) -> void:
    stat_id = id
    refresh()

func _pick_scope(sc: String) -> void:
    scope = sc
    refresh()

func _toggle_sort() -> void:
    reverse = not reverse
    refresh()

# -- awards -------------------------------------------------------------------------------

func _live_table() -> Dictionary:
    var table := {}
    for key in _fr().get("companies", {}):
        var c: Dictionary = _fr()["companies"][key]
        if not bool(c.get("active", true)):
            continue
        var v := FLeague.season_values(c["acc"], world.call("_fr_snapshot", key))
        v["name"] = String(c["name"])
        table[key] = v
    return table

func _awards() -> void:
    var year := int(_fr().get("year", 2027))
    _lbl(body, "%d AWARD RACE (projected from season stats)" % year, Vector2(0, 0), Vector2(640, 26), 17, ORANGE)
    var race := FLeague.decide_awards(_live_table())
    var me_acc: Dictionary = _me().get("acc", {})
    if float(me_acc.get("days", 0.0)) < 14.0:
        race = []
        _wrap(body, "The season has just started. The race table opens after two weeks of results.", Vector2(0, 34), Vector2(640, 40), 13)
    var y := 34 if not race.is_empty() else 80
    for a in race:
        var mine := String(a["key"]) == "player"
        _lbl(body, String(a["name"]), Vector2(0, y), Vector2(250, 22), 14, ORANGE if mine else GREEN)
        _lbl(body, ("YOU" if mine else String(a["company"])) + "  •  " + FLeague.award_value_text(a), Vector2(255, y), Vector2(380, 22), 13, ORANGE if mine else GREEN)
        y += 26
    y += 8
    _lbl(body, "HOW AWARDS ARE DECIDED", Vector2(0, y), Vector2(640, 22), 14, ORANGE)
    y += 24
    for a in FLeague.AWARDS:
        _lbl(body, "%s: %s" % [String(a["name"]), String(a["basis"])], Vector2(0, y), Vector2(640, 20), 11, DIM)
        y += 19
    _wrap(body, "Every award adds prestige (Company of the Year counts triple). Prestige draws better prospects; your awards also lift reputation and lower your lender spread.", Vector2(0, y + 6), Vector2(640, 60), 12, DIM)
    # Right: your trophy case and the history.
    var x := 680
    var me := _me()
    var trophies: Array = me.get("trophies", [])
    _lbl(body, "YOUR TROPHY CASE: %d  •  PRESTIGE %.0f" % [trophies.size(), float(me.get("prestige", 0.0))], Vector2(x, 0), Vector2(640, 26), 17, ORANGE)
    var counts := {}
    for t in trophies:
        counts[String(t["name"])] = int(counts.get(String(t["name"]), 0)) + 1
    var line := ""
    for k in counts:
        line += "%s x%d   " % [k, int(counts[k])]
    _wrap(body, line if line != "" else "No trophies yet. Top a category over a full season to win one.", Vector2(x, 30), Vector2(640, 44), 12)
    _lbl(body, "AWARD HISTORY", Vector2(x, 82), Vector2(640, 22), 15, ORANGE)
    var hist: Array = _fr().get("history", [])
    var text := ""
    for i in range(hist.size() - 1, maxi(-1, hist.size() - 4), -1):
        var h: Dictionary = hist[i]
        text += "%d\n" % int(h["year"])
        for a in h["awards"]:
            text += "  %s: %s%s\n" % [String(a["name"]), String(a["company"]), "  (YOU)" if String(a["key"]) == "player" else ""]
        for sa in h.get("staff_awards", []):
            text += "  %s: %s (%s, %d OVR)\n" % [String(sa["award"]), String(sa["name"]), String(sa["company"]), int(sa["ovr"])]
    var hl := _wrap(body, text if text != "" else "The first awards are handed out on 1 January.", Vector2(x, 108), Vector2(640, 560), 12)
    hl.clip_text = true

# -- roster ----------------------------------------------------------------------------

func _roster() -> void:
    var staff: Array = _me().get("staff", [])
    var cap: int = world.call("franchise_roster_cap")
    var owed := 0.0
    for raw in staff:
        owed += FContracts.remaining_value(raw, _year())
    var dead := float(_me().get("dead_money", 0.0))
    _lbl(body, "ROSTER %d/%d  •  payroll %s/yr  •  owed %s%s" % [staff.size(), cap, _money(FStaff.payroll_per_day(staff) * 365.0), _money(owed),
        ("  •  dead money %s" % _money(dead)) if dead > 0.0 else ""], Vector2(0, 0), Vector2(580, 24), 15, ORANGE)
    if selected_emp < 0 and not staff.is_empty():
        selected_emp = int(staff[0]["id"])
    var sorted := staff.duplicate()
    sorted.sort_custom(func(a, b) -> bool: return FStaff.overall(a) > FStaff.overall(b))
    for i in range(mini(sorted.size(), 14)):
        var e: Dictionary = sorted[i]
        var tag := "★ " if _high_potential(int(e["pot"]), FStaff.overall(e)) else ""
        if not (world.call("franchise_poach_for", int(e["id"])) as Dictionary).is_empty():
            tag = "⚠ WANTED  " + tag
        if FStaff.morale(e) < 52:
            tag = "☹ " + tag
        var text := "%s%s  •  %s  •  %d  •  %d/%d  •  mood %d  •  %s" % [tag, String(e["name"]), _spec_short(e), int(e["age"]), FStaff.overall(e), int(e["pot"]), FStaff.morale(e), _contract_short(e)]
        var b := _btn(body, ("▶ " if int(e["id"]) == selected_emp else "") + text, Vector2(0, 30 + i * 34), Vector2(560, 30), _select.bind(int(e["id"])), 11)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    var fx: Dictionary = world.call("franchise_effects", "player")
    var ry := 30 + mini(sorted.size(), 14) * 34 + 10
    _lbl(body, "TEAM EFFECTS (bounded)", Vector2(0, ry), Vector2(560, 22), 14, ORANGE)
    var r: Dictionary = fx["ratings"]
    _wrap(body, "Uptime %+.2f pts  •  Fault rate x%.2f  •  Fleet power x%.3f  •  Interest x%.2f\nBuild time x%.2f  •  XP x%.2f  •  Security incidents %.1f%%/month  •  Research %.2f pts/day\nTeam ratings: Ops %d  Elec %d  Silicon %d  Net %d  Mech %d  Fin %d  Build %d  Lead %d  Cyber %d  (no staff = %d contractors)" % [
        float(fx["uptime_bonus"]) * 100.0, float(fx["fault_mult"]), float(fx["power_mult"]), float(fx["debt_mult"]),
        float(fx["build_mult"]), float(world.call("franchise_xp_mult", "player")), float(fx["incident_chance"]) * 100.0, float(fx["research_per_day"]),
        int(r["mining_ops"]), int(r["electrical"]), int(r["semiconductor"]), int(r["network"]), int(r["mechanical"]),
        int(r["finance"]), int(r["construction"]), int(r["leadership"]), int(r["cybersecurity"]), int(FStaff.CONTRACTOR_RATING)], Vector2(0, ry + 24), Vector2(560, 120), 11)
    var emp: Dictionary = world.call("_fr_find", selected_emp)
    if not emp.is_empty():
        _employee_card(emp)

func _select(id: int) -> void:
    selected_emp = id
    confirm_release = -1
    refresh()

func _scouting(id: int) -> void:
    world.call("open_impact_desk", "people", "emp:%d" % id)

func _employee_card(emp: Dictionary) -> void:
    var x := 590
    var ovr := FStaff.overall(emp)
    var spec: Dictionary = FStaff.SPECIALTIES[String(emp["specialty"])]
    _lbl(body, String(emp["name"]), Vector2(x, 0), Vector2(440, 30), 22, ORANGE)
    var tag := "High-potential prospect" if _high_potential(int(emp["pot"]), ovr) else ("Elite professional" if ovr >= 88 else ("Veteran" if int(emp["experience"]) >= 15 else "Developing"))
    _lbl(body, "Age %d  •  %s  •  Experience %d yr%s  •  %s" % [int(emp["age"]), String(spec["name"]), int(emp["experience"]), "" if int(emp["experience"]) == 1 else "s", tag], Vector2(x, 32), Vector2(760, 20), 12)
    _lbl(body, "%s  •  %s" % [String(emp["title"]), _contract_text(emp)], Vector2(x, 52), Vector2(760, 20), 12, DIM)
    _lbl(body, "OVR", Vector2(x + 560, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, str(ovr), Vector2(x + 560, 14), Vector2(80, 44), 34, GREEN)
    _lbl(body, "POT", Vector2(x + 650, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, str(int(emp["pot"])), Vector2(x + 650, 14), Vector2(80, 44), 34, ORANGE)
    _lbl(body, "XP %d available  •  %d earned in career" % [int(emp["xp"]), int(emp.get("xp_total", 0))], Vector2(x, 78), Vector2(300, 22), 14, ORANGE)
    var m := FStaff.morale(emp)
    var heading: Dictionary = world.call("franchise_morale_target", emp)
    var arrow := "↑" if float(heading["target"]) > float(m) + 2.0 else ("↓" if float(heading["target"]) < float(m) - 2.0 else "→")
    _lbl(body, "MORALE %d %s %s  •  %s" % [m, FStaff.mood(m).to_upper(), arrow, String(emp.get("morale_why", heading["why"]))], Vector2(x + 300, 80), Vector2(260, 20), 11,
        GREEN if m >= 68 else (ORANGE if m >= 35 else Color("ff6b5a")))
    _lbl(body, "Effect: %s" % String(spec["effect"]), Vector2(x, 100), Vector2(560, 20), 11, DIM)
    var om: Dictionary = world.call("om_state")
    var is_om := String(om.get("type", "")) == "person" and int(om["id"]) == int(emp["id"])
    var om_b := _btn(body, "RUNS OPERATIONS  (F10)" if is_om else "MAKE OPERATIONS MANAGER", Vector2(x + 560, 88), Vector2(200, 30), _make_om.bind(int(emp["id"])), 11)
    om_b.disabled = is_om
    om_b.tooltip_text = "Runs the day-to-day by your rules and walks up to you with reports."
    var y := 126
    var weights := {String(spec["primary"]): "×3", String((spec["secondary"] as Array)[0]): "×1.5", String((spec["secondary"] as Array)[1]): "×1.5"}
    for attr in FStaff.ATTRIBUTES:
        var v := int((emp["attrs"] as Dictionary)[attr])
        var cost := FStaff.point_cost(emp, attr)
        var key_attr := weights.has(attr)
        _lbl(body, "%s %s" % [String(FStaff.ATTRIBUTE_NAMES[attr]), String(weights.get(attr, ""))], Vector2(x, y), Vector2(230, 22), 12, ORANGE if key_attr else GREEN)
        _lbl(body, str(v), Vector2(x + 232, y), Vector2(36, 22), 14, GREEN)
        _bar(body, Vector2(x + 268, y + 8), 150, float(v) / 99.0, ORANGE if key_attr else GREEN)
        var up := _btn(body, "+1 (%d XP)" % cost, Vector2(x + 428, y - 2), Vector2(110, 24), _upgrade.bind(int(emp["id"]), attr), 10)
        up.disabled = int(emp["xp"]) < cost or v >= 99
        y += 28
    _wrap(body, "100 XP per point up to potential; points above potential cost more. Potential sets the expected ceiling and growth speed, not a hard limit.", Vector2(x, y), Vector2(400, 36), 10, DIM)
    # v0.232 Your own people have scouting reports too.
    _btn(body, "SCOUTING REPORT", Vector2(x + 408, y), Vector2(148, 30), _scouting.bind(int(emp["id"])), 11)
    y += 40
    var train_cost: float = world.call("franchise_training_cost")
    _btn(body, "TRAINING  (%s, +100 XP)" % _money(train_cost), Vector2(x, y), Vector2(200, 30), _train.bind(int(emp["id"])), 11)
    _btn(body, "AUTO-DEVELOP", Vector2(x + 206, y), Vector2(112, 30), _auto.bind(int(emp["id"])), 11)
    var bonus_b := _btn(body, "BONUS %s" % _money(float(world.call("franchise_bonus_cost", emp))), Vector2(x + 324, y), Vector2(120, 30), _bonus.bind(int(emp["id"])), 11)
    bonus_b.tooltip_text = "A one-off retention bonus: +10 morale, once every four months."
    _btn(body, "CONFIRM" if confirm_release == int(emp["id"]) else "RELEASE", Vector2(x + 450, y), Vector2(106, 30), _release.bind(int(emp["id"])), 11)
    _extension_box(emp, Vector2(x, y + 40))
    # Career: OVR by season, titles, stats, awards.
    var chart := CareerChart.new()
    chart.position = Vector2(x + 560, 126)
    chart.size = Vector2(200, 150)
    chart.history = emp.get("history", [])
    body.add_child(chart)
    var st: Dictionary = emp["stats"]
    var career := "CAREER\n"
    var last_title := ""
    for h in emp.get("history", []):
        if String(h["title"]) != last_title:
            career += "%d  %s\n" % [int(h["year"]), String(h["title"])]
            last_title = String(h["title"])
    career += "\nRepairs %d • Projects %d • Research %.0f • Incidents %d • Courses %d\nPeak OVR %d" % [int(st.get("repairs", 0)), int(st.get("projects", 0)), float(st.get("research", 0.0)), int(st.get("outages", 0)), int(st.get("trainings", 0)), int(emp.get("peak_ovr", 0))]
    for a in emp.get("awards", []):
        career += "\nAWARD %d %s" % [int(a["year"]), String(a["name"])]
    for c in emp.get("certs", []):
        career += "\n%s" % String(c)
    var cl := _wrap(body, career, Vector2(x + 560, 284), Vector2(200, 380), 10)
    cl.clip_text = true

func _make_om(id: int) -> void:
    _say(String(world.call("om_appoint", "person", id)))

func _bonus(id: int) -> void:
    _say(String(world.call("franchise_retention_bonus", id)))

func _team_event() -> void:
    _say(String(world.call("franchise_team_event")))

func _exercise_option(id: int) -> void:
    _say(String(world.call("franchise_exercise_option", id)))

func _upgrade(id: int, attr: String) -> void:
    world.call("franchise_upgrade", id, attr)
    refresh()

func _train(id: int) -> void:
    _say(String(world.call("franchise_train", id)))

func _auto(id: int) -> void:
    var n: int = world.call("franchise_auto", id)
    _say("Spent XP on %d attribute points." % n if n > 0 else "Not enough XP for another point.")

func _release(id: int) -> void:
    if confirm_release != id:
        confirm_release = id
        var emp: Dictionary = world.call("_fr_find", id)
        var cost := FContracts.buyout(emp, _year()) if not emp.is_empty() else 0.0
        _say(("Releasing %s costs a %s buyout: half of the %s still owed. Press CONFIRM RELEASE to pay it." % [String(emp.get("name", "")), _money(cost), _money(FContracts.remaining_value(emp, _year()))]) if cost > 0.0 else "Press CONFIRM RELEASE to let them go.")
        return
    confirm_release = -1
    selected_emp = -1
    _say(String(world.call("franchise_release", id)))

# -- contracts ------------------------------------------------------------------------------

func _year() -> int:
    return int(_fr().get("year", 2027))

func _contract_text(emp: Dictionary) -> String:
    if bool(emp.get("founder", false)):
        return "Founder (equity, no salary)"
    var c: Dictionary = emp.get("contract", {})
    if c.is_empty():
        return "Asking about %s/yr" % _money(FStaff.salary(emp))
    var left := FContracts.years_left(emp, _year())
    var ct := FContracts.clause_text(c.get("clauses", {}))
    return "%s deal: %s, through %d  •  %s still owed (%d yr%s)%s%s" % [String(c.get("kind", "signed")).capitalize(),
        FContracts.deal_text(float(c["salary"]), int(c["years"]), float(c.get("bonus", 0.0)), _money), int(c["end"]),
        _money(FContracts.remaining_value(emp, _year())), left, "" if left == 1 else "s", "  •  EXPIRING" if left <= 1 else "",
        ("  •  " + ct) if ct != "" else ""]

## The roster row's contract: "$82K / 5y (3 left)".
func _contract_short(emp: Dictionary) -> String:
    if bool(emp.get("founder", false)):
        return "founder"
    var c: Dictionary = emp.get("contract", {})
    if c.is_empty():
        return "no deal"
    return "%s / %dy (%d left)" % [_money(FContracts.total_of(c)), int(c["years"]), FContracts.years_left(emp, _year())]

## Term picker shared by free agency and extensions.
func _term_picker(emp: Dictionary, pos: Vector2, min_years: int = 1) -> int:
    var id := int(emp["id"])
    var top := FContracts.MAX_YEARS
    var fair_top := FContracts.market_max_years(emp)
    if term_for != id:
        term_for = id
        term_years = int(world.call("franchise_default_years", emp))
    term_years = clampi(maxi(term_years, min_years), mini(min_years, top), top)
    var r := FContracts.term_range(emp)
    _btn(body, "−", pos, Vector2(34, 30), _term.bind(-1, top), 16)
    _lbl(body, "%d YEAR%s" % [term_years, "" if term_years == 1 else "S"], pos + Vector2(42, 2), Vector2(110, 26), 17, ORANGE)
    _btn(body, "+", pos + Vector2(150, 0), Vector2(34, 30), _term.bind(1, top), 16)
    var fit := FContracts.term_fit(emp, term_years)
    _lbl(body, "1-%d yrs  •  wants %s  •  market goes to %d  •  fit %d%%" % [top, ("%d-%d" % [r.x, r.y]) if r.x != r.y else str(r.x), fair_top, int(fit * 100.0)],
        pos + Vector2(196, 6), Vector2(420, 22), 12, GREEN if fit >= 1.0 else ORANGE)
    return term_years

func _term(step: int, top: int) -> void:
    term_years = clampi(term_years + step, 1, top)
    refresh()

## v0.213 Clause toggles for the deal on the table.
func _clause_row(pos: Vector2) -> void:
    var draft: Dictionary = world.call("franchise_clause_draft")
    for i in range(FContracts.CLAUSE_ORDER.size()):
        var k := String(FContracts.CLAUSE_ORDER[i])
        var cl: Dictionary = FContracts.CLAUSES[k]
        var on := bool(draft.get(k, false))
        var pct := int(round((float(cl["mult"]) - 1.0) * 100.0))
        var b := _btn(body, "%s %s (%+d%%)" % ["☑" if on else "☐", String(cl["name"]), pct], pos + Vector2(i * 182, 0), Vector2(176, 26), _toggle_clause.bind(k), 11)
        b.tooltip_text = String(cl["desc"])
        if on:
            b.add_theme_color_override("font_color", ORANGE)

func _toggle_clause(k: String) -> void:
    world.call("franchise_toggle_clause", k)
    refresh()

func _extension_box(emp: Dictionary, pos: Vector2) -> void:
    if bool(emp.get("founder", false)):
        return
    var left := FContracts.years_left(emp, _year())
    var poach: Dictionary = world.call("franchise_poach_for", int(emp["id"]))
    if not poach.is_empty():
        _poach_box(emp, poach, pos)
        return
    _lbl(body, "CONTRACT", pos, Vector2(200, 22), 14, ORANGE)
    var p := FContracts.persona(emp)
    _wrap(body, "%s: wants %s." % [String(p["name"]), String(p["want"])], pos + Vector2(0, 22), Vector2(540, 34), 11, DIM)
    var unhappy := FStaff.morale(emp) < 52
    if left > 2 and not unhappy:
        _lbl(body, "Extensions open in the last two years of a deal (%d left), or any time they're unhappy." % left, pos + Vector2(0, 58), Vector2(560, 22), 12, DIM)
        return
    if left > 2:
        _lbl(body, "Unhappy: they'll talk about a new deal now.", pos + Vector2(250, 150), Vector2(320, 32), 11, ORANGE)
    var years := _term_picker(emp, pos + Vector2(0, 58), left)
    var ask: Dictionary = world.call("franchise_ask", int(emp["id"]), years)
    if ask.is_empty():
        return
    _clause_row(pos + Vector2(0, 94))
    _lbl(body, "Ask: %s%s" % [FContracts.deal_text(float(ask["salary"]), years, float(ask["bonus"]), _money),
        ("  •  market interest: %s" % String(ask["best"]["company"])) if not (ask["best"] as Dictionary).is_empty() else ""], pos + Vector2(0, 124), Vector2(560, 22), 12)
    _btn(body, "NEGOTIATE EXTENSION", pos + Vector2(0, 150), Vector2(240, 32), _negotiate.bind(int(emp["id"])), 12)
    if FContracts.has_clause(emp, "team_option") and left <= 1:
        _btn(body, "EXERCISE TEAM OPTION (+1 yr)", pos + Vector2(250, 150), Vector2(240, 32), _exercise_option.bind(int(emp["id"])), 12)

## v0.210 A rival is trying to poach them: their offer, the day they
## decide, and your chance to outbid (face to face, or match at their ask).
func _poach_box(emp: Dictionary, poach: Dictionary, pos: Vector2) -> void:
    var offer: Dictionary = poach["offer"]
    var bonus := FContracts.signing_bonus(float(offer["salary"]), int(offer["years"]))
    _lbl(body, "⚠ POACH ATTEMPT: %s" % String(offer["company"]).to_upper(), pos, Vector2(560, 22), 14, Color("ff6b5a"))
    _wrap(body, "%s offers %s. %s decides by %s; outbid them or they may leave (you would get a %s transfer fee)." % [String(offer["company"]),
        FContracts.deal_text(float(offer["salary"]), int(offer["years"]), bonus, _money), String(emp["name"]),
        String(world.call("rgn_date_text", float(poach["decide"]))), _money(roundf(FContracts.remaining_value(emp, _year()) * 0.25 / 500.0) * 500.0)],
        pos + Vector2(0, 22), Vector2(560, 34), 11, ORANGE)
    var years := _term_picker(emp, pos + Vector2(0, 58), 1)
    var ask: Dictionary = world.call("franchise_ask", int(emp["id"]), years)
    if ask.is_empty():
        return
    _clause_row(pos + Vector2(0, 94))
    _lbl(body, "To stay: %s" % FContracts.deal_text(float(ask["salary"]), years, float(ask["bonus"]), _money), pos + Vector2(0, 124), Vector2(560, 22), 12)
    _btn(body, "COUNTER  (face to face)", pos + Vector2(0, 150), Vector2(240, 32), _negotiate.bind(int(emp["id"])), 12)
    _btn(body, "MATCH AT ASK", pos + Vector2(250, 150), Vector2(170, 32), _match.bind(int(emp["id"])), 12)

func _match(id: int) -> void:
    _say(String(world.call("franchise_match", id, term_years)))

func _negotiate(id: int) -> void:
    _say(String(world.call("franchise_negotiate", id, term_years)))

# -- inbox (v0.213) ----------------------------------------------------------------------------

var inbox_cat := "ALL"

func _inbox() -> void:
    var all: Array = world.call("franchise_inbox")
    var items: Array = []
    var counts := {"ALL": all.size()}
    for raw in all:
        var c := String((raw as Dictionary).get("cat", "STAFF"))
        counts[c] = int(counts.get(c, 0)) + 1
        if inbox_cat == "ALL" or c == inbox_cat:
            items.append(raw)
    _lbl(body, "INBOX  •  %d waiting on you" % all.size(), Vector2(0, 0), Vector2(700, 24), 16, ORANGE)
    # v0.223 Sort by category.
    var x := 0
    for c in ["ALL"] + Array(world.INBOX_CATEGORIES):
        var n := int(counts.get(c, 0))
        var chip := _btn(body, ("▶ " if c == inbox_cat else "") + ("%s (%d)" % [c, n] if n > 0 else c), Vector2(x, 30), Vector2(170, 28), _inbox_filter.bind(String(c)), 11)
        chip.disabled = n == 0 and c != "ALL" and c != inbox_cat
        x += 178
    if items.is_empty():
        _lbl(body, "Nothing needs you right now." if inbox_cat == "ALL" else "Nothing in %s." % inbox_cat, Vector2(0, 70), Vector2(700, 22), 13, DIM)
    for i in range(mini(items.size(), 15)):
        var it: Dictionary = items[i]
        var urgent := bool(it["urgent"])
        _lbl(body, String(it["kind"]), Vector2(0, 70 + i * 36 + 6), Vector2(84, 22), 11, Color("ff6b5a") if urgent else ORANGE)
        var b := _btn(body, ("⚠ " if urgent else "") + String(it["text"]), Vector2(88, 70 + i * 36), Vector2(646, 30), _jump.bind(it), 11)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        b.clip_text = true
    _lbl(body, "RECENT", Vector2(760, 0), Vector2(400, 24), 16, ORANGE)
    var log: Array = world.call("franchise_recent_log", 16)
    _wrap(body, "\n".join(log) if not log.is_empty() else "No front-office news yet.", Vector2(760, 34), Vector2(570, 640), 11, GREEN if not log.is_empty() else DIM).clip_text = true

func _inbox_filter(c: String) -> void:
    inbox_cat = c
    refresh()

func _jump(it: Dictionary) -> void:
    if it.has("open"):
        close()
        world.call(String(it["open"]), String(it.get("arg", "")))
        return
    var t := String(it["tab"])
    if t == "roster" and int(it.get("emp", -1)) >= 0:
        selected_emp = int(it["emp"])
    elif t == "rivals" and int(it.get("emp", -1)) >= 0:
        rival_key = String(it.get("key", rival_key))
        selected_rival_emp = int(it["emp"])
    _set_tab(t)

# -- payroll (v0.212) -------------------------------------------------------------------------

func _payroll() -> void:
    var staff: Array = _me().get("staff", [])
    var payroll := FStaff.payroll_per_day(staff) * 365.0
    var cap: float = world.call("franchise_salary_cap")
    var tax: float = world.call("franchise_luxury_tax")
    var dead := float(_me().get("dead_money", 0.0))
    var owed := 0.0
    for raw in staff:
        owed += FContracts.remaining_value(raw, _year())
    _lbl(body, "PAYROLL  •  %s a year  •  soft cap %s  •  %s" % [_money(payroll), _money(cap),
        ("OVER by %s: luxury tax %s a year" % [_money(payroll - cap), _money(tax)]) if tax > 0.0 else ("cap space %s" % _money(cap - payroll))],
        Vector2(0, 0), Vector2(1300, 24), 16, ORANGE if tax > 0.0 else GREEN)
    # The cap bar: payroll against the soft cap (the cap mark at 80%).
    var bar_w := 1300.0
    var px_per := bar_w * 0.8 / maxf(1.0, cap)
    var bg := ColorRect.new()
    bg.position = Vector2(0, 32)
    bg.size = Vector2(bar_w, 22)
    bg.color = Color(0.05, 0.12, 0.06)
    body.add_child(bg)
    var fill := ColorRect.new()
    fill.position = Vector2(0, 32)
    fill.size = Vector2(minf(bar_w, payroll * px_per), 22)
    fill.color = Color("ff6b5a") if tax > 0.0 else GREEN
    body.add_child(fill)
    var mark := ColorRect.new()
    mark.position = Vector2(cap * px_per - 1.0, 28)
    mark.size = Vector2(3, 30)
    mark.color = ORANGE
    body.add_child(mark)
    _lbl(body, "CAP", Vector2(cap * px_per + 6.0, 34), Vector2(60, 18), 11, ORANGE)
    _wrap(body, "The soft cap grows with your fleet ($300K + $1,000 a machine). Every dollar of payroll over it costs %d cents of luxury tax, charged with payroll. Still owed on all deals: %s. Dead money from buyouts: %s. Team morale: %.0f (%s)." % [
        int(float(world.LUXURY_TAX_RATE) * 100.0), _money(owed), _money(dead), FStaff.average_morale(staff), FStaff.mood(int(FStaff.average_morale(staff)))],
        Vector2(0, 62), Vector2(1300, 36), 12, DIM)
    var ev_ready: float = world.call("franchise_team_event_ready")
    var ev := _btn(body, "TEAM OFFSITE  (%s, everyone +5 morale)" % _money(float(world.call("franchise_team_event_cost"))), Vector2(900, 100), Vector2(400, 28), _team_event, 11)
    ev.disabled = float(world.get("elapsed_campaign_days")) < ev_ready
    # Committed salary, season by season.
    _lbl(body, "COMMITTED SALARY BY SEASON", Vector2(0, 104), Vector2(400, 22), 14, ORANGE)
    var commits: Array = world.call("franchise_commitments", 6)
    for i in range(commits.size()):
        var row: Dictionary = commits[i]
        var y := 130 + i * 28
        _lbl(body, str(int(row["year"])), Vector2(0, y), Vector2(50, 22), 13)
        _bar(body, Vector2(56, y + 8), 300, clampf(float(row["salary"]) / maxf(1.0, cap), 0.0, 1.0), ORANGE if float(row["salary"]) > cap else GREEN)
        _lbl(body, "%s  •  %d %s" % [_money(float(row["salary"])), int(row["people"]), "deal" if int(row["people"]) == 1 else "deals"], Vector2(366, y), Vector2(200, 22), 12)
    # v0.213 Next season, before you sign anyone.
    var fc: Dictionary = world.call("franchise_payroll_forecast")
    _lbl(body, "NEXT SEASON (%d) FORECAST" % int(fc["year"]), Vector2(0, 310), Vector2(400, 22), 14, ORANGE)
    var ftext := "Deals still running: %s\nRe-signing everyone whose deal ends: %s\nProjected payroll: %s against a %s cap%s" % [
        _money(float(fc["committed"])), _money(float(fc["resign"])), _money(float(fc["projected"])), _money(float(fc["cap"])),
        ("  •  luxury tax %s" % _money(float(fc["tax"]))) if float(fc["tax"]) > 0.0 else "  •  under the cap"]
    for ex in (fc["expiring"] as Array).slice(0, 8):
        ftext += "\n  %s: %s now, would ask about %s%s" % [String(ex["name"]), _money(float(ex["now"])), _money(float(ex["ask"])), "  (team option: keep at today's salary)" if bool(ex["option"]) else ""]
    _wrap(body, ftext, Vector2(0, 336), Vector2(570, 320), 12, ORANGE if float(fc["tax"]) > 0.0 else GREEN)
    # Everyone, by salary.
    var x := 590
    _lbl(body, "WHO EARNS WHAT", Vector2(x, 104), Vector2(400, 22), 14, ORANGE)
    for h in [["NAME", 0], ["OVR", 230], ["MOOD", 268], ["SALARY", 330], ["LEFT", 430], ["OWED", 482], ["BUYOUT", 572], ["VS MARKET", 660]]:
        _lbl(body, String(h[0]), Vector2(x + int(h[1]), 128), Vector2(90, 20), 11, DIM)
    var sorted := staff.duplicate()
    sorted.sort_custom(func(a, b) -> bool: return FStaff.salary(a) > FStaff.salary(b))
    for i in range(mini(sorted.size(), 16)):
        var e: Dictionary = sorted[i]
        var y2 := 150 + i * 30
        var founder := bool(e.get("founder", false))
        var ratio := FStaff.salary(e) / maxf(1.0, FContracts.market_salary(e, 3))
        var cols := [[String(e["name"]), 0, 210], [str(FStaff.overall(e)), 230, 40], [str(FStaff.morale(e)), 268, 50],
            ["equity" if founder else _money(FStaff.salary(e)), 330, 90], ["-" if founder else "%dy" % FContracts.years_left(e, _year()), 430, 50],
            ["-" if founder else _money(FContracts.remaining_value(e, _year())), 482, 90], ["-" if founder else _money(FContracts.buyout(e, _year())), 572, 80],
            ["-" if founder else "%+d%%" % int(round((ratio - 1.0) * 100.0)), 660, 80]]
        for col in cols:
            var c := GREEN
            if int(col[1]) == 268:
                c = GREEN if FStaff.morale(e) >= 68 else (ORANGE if FStaff.morale(e) >= 35 else Color("ff6b5a"))
            elif int(col[1]) == 660 and not founder:
                c = ORANGE if ratio < 0.9 else GREEN
            _lbl(body, String(col[0]), Vector2(x + int(col[1]), y2), Vector2(int(col[2]), 22), 12, c)
    _wrap(body, "VS MARKET is salary against what their rating earns today. People well under it drift unhappy (and listen to rivals); a new deal lifts their mood.", Vector2(x, 150 + mini(sorted.size(), 16) * 30 + 8), Vector2(740, 36), 10, DIM)

# -- free agency --------------------------------------------------------------------------

func _fa_line(p: Dictionary) -> String:
    var fa: Dictionary = p.get("fa", {})
    var days := int(ceil(float(fa.get("decide", 0.0)) - float(world.get("elapsed_campaign_days"))))
    var n := (fa.get("offers", []) as Array).size()
    return "%s%s  •  %s  •  %d OVR  •  POT %s  •  %d offer%s  •  %s" % ["★ " if _high_potential(int(p.get("pot_hi", p["pot"])), FStaff.overall(p)) else "",
        String(p["name"]), _spec_short(p), FStaff.overall(p), _pot_text(p), n, "" if n == 1 else "s", ("decides in %dd" % days) if days > 0 else "deciding"]

func _spec_short(p: Dictionary) -> String:
    return String(FStaff.SPECIALTIES[String(p["specialty"])]["name"]).replace(" Engineering", "").replace("Mining ", "")

func _pot_text(p: Dictionary) -> String:
    var lo := int(p.get("pot_lo", p["pot"]))
    var hi := int(p.get("pot_hi", p["pot"]))
    return str(lo) if lo == hi else "%d-%d" % [lo, hi]

func _free_agency() -> void:
    var me := _me()
    var staff: Array = me.get("staff", [])
    var cap: int = world.call("franchise_roster_cap")
    var pool: Array = _fr().get("prospects", []).duplicate()
    pool.sort_custom(func(a, b) -> bool: return FStaff.overall(a) > FStaff.overall(b))
    _lbl(body, "FREE AGENCY  •  roster %d / %d  •  %d on the market" % [staff.size(), cap, pool.size()], Vector2(0, 0), Vector2(560, 24), 16, ORANGE)
    _btn(body, "SCOUT THE MARKET (%s)" % _money(float(world.call("franchise_scout_cost"))), Vector2(0, 28), Vector2(270, 28), _scout, 11)
    _wrap(body, "Open all year. Rivals bid too; each agent signs the offer that suits them on their decision day.", Vector2(280, 28), Vector2(290, 40), 10, DIM)
    if selected_fa < 0 or pool.filter(func(e) -> bool: return int(e["id"]) == selected_fa).is_empty():
        selected_fa = int(pool[0]["id"]) if not pool.is_empty() else -1
    for i in range(mini(pool.size(), 16)):
        var p: Dictionary = pool[i]
        var b := _btn(body, ("▶ " if int(p["id"]) == selected_fa else "") + _fa_line(p), Vector2(0, 72 + i * 38), Vector2(560, 34), _pick_fa.bind(int(p["id"])), 11)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    if selected_fa >= 0:
        var who: Dictionary = world.call("franchise_person", selected_fa)
        if not who.is_empty():
            _agent_card(who["emp"], false)

func _pick_fa(id: int) -> void:
    selected_fa = id
    status.text = ""
    refresh()

## The right-hand card: who they are, the scouting report, offers and terms.
func _agent_card(p: Dictionary, draft: bool) -> void:
    var x := 590
    var ovr := FStaff.overall(p)
    var spec: Dictionary = FStaff.SPECIALTIES[String(p["specialty"])]
    _lbl(body, String(p["name"]), Vector2(x, 0), Vector2(520, 30), 22, ORANGE)
    var origin := ""
    if draft:
        origin = "%s, %s" % [String(p.get("degree", "")), String(p.get("school", ""))]
    else:
        var fa: Dictionary = p.get("fa", {})
        origin = String(fa.get("origin", "free agent")).capitalize() + ((" (ex-%s)" % String(p["from"])) if p.has("from") else "")
    _lbl(body, "Age %d  •  %s  •  %s" % [int(p["age"]), String(spec["name"]), origin], Vector2(x, 32), Vector2(560, 20), 12)
    _lbl(body, "OVR", Vector2(x + 600, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, str(ovr), Vector2(x + 600, 14), Vector2(80, 44), 32, GREEN)
    _lbl(body, "POT", Vector2(x + 680, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, _pot_text(p), Vector2(x + 680, 14), Vector2(80, 44), 26 if _pot_text(p).length() > 2 else 32, ORANGE)
    _lbl(body, "SCOUTING REPORT%s" % ("  (scouted)" if bool(p.get("scouted", false)) else ""), Vector2(x, 58), Vector2(400, 22), 14, ORANGE)
    var report: Array = world.call("franchise_report", int(p["id"]))
    var rep := _wrap(body, "\n".join(report), Vector2(x, 82), Vector2(740, 190), 12)
    rep.clip_text = true
    if not bool(p.get("scouted", false)):
        _btn(body, "SCOUTING VISIT (%s): real ceiling + work ethic" % _money(float(world.call("franchise_scout_person_cost"))), Vector2(x, 276), Vector2(400, 28), _scout_person.bind(int(p["id"])), 11)
    if draft:
        return
    var y := 316
    _lbl(body, "COMPETING OFFERS", Vector2(x, y), Vector2(300, 22), 14, ORANGE)
    var offers: Array = (p.get("fa", {}) as Dictionary).get("offers", [])
    var otext := ""
    for o in offers.slice(0, 4):
        otext += "%s: %s\n" % [String(o["company"]), FContracts.deal_text(float(o["salary"]), int(o["years"]), FContracts.signing_bonus(float(o["salary"]), int(o["years"])), _money)]
    _wrap(body, otext if otext != "" else "No offers yet. Rivals bid on agents who fill a need at a price they can afford.", Vector2(x, y + 24), Vector2(740, 90), 12, GREEN if otext != "" else DIM)
    y += 120
    _lbl(body, "YOUR OFFER", Vector2(x, y), Vector2(300, 22), 14, ORANGE)
    var years := _term_picker(p, Vector2(x, y + 26))
    var ask: Dictionary = world.call("franchise_ask", int(p["id"]), years)
    if ask.is_empty():
        return
    var best: Dictionary = ask["best"]
    _clause_row(Vector2(x, y + 62))
    y += 34
    _wrap(body, "Their number: %s. Fair value for %d years: %s a year. Face to face they open higher and you talk them down; SIGN AT ASK pays exactly this.%s" % [FContracts.deal_text(float(ask["salary"]), years, float(ask["bonus"]), _money), years, _money(float(ask["market"])),
        ("  Best rival offer by their measure: %s." % String(best["company"])) if not best.is_empty() else ""], Vector2(x, y + 62), Vector2(740, 40), 12)
    _btn(body, "NEGOTIATE  (face to face)", Vector2(x, y + 108), Vector2(280, 36), _negotiate.bind(int(p["id"])), 13)
    _btn(body, "SIGN AT ASK", Vector2(x + 292, y + 108), Vector2(180, 36), _sign_at_ask.bind(int(p["id"])), 13)

func _scout_person(id: int) -> void:
    _say(String(world.call("franchise_scout_person", id)))

func _sign_at_ask(id: int) -> void:
    var who: Dictionary = world.call("franchise_person", id)
    if who.is_empty():
        return
    _say(String(world.call("franchise_hire", int(who["idx"]), term_years)))

func _scout() -> void:
    _say(String(world.call("franchise_scout")))

# -- rival rosters: lure people away (v0.211) ----------------------------------------------

func _rivals() -> void:
    var keys: Array = []
    var comps: Dictionary = _fr().get("companies", {})
    for k in comps:
        if String(k) != "player" and bool((comps[k] as Dictionary).get("active", true)):
            keys.append(String(k))
    keys.sort()
    if keys.is_empty():
        _lbl(body, "No rivals left.", Vector2(0, 0), Vector2(560, 24), 16, ORANGE)
        return
    if not keys.has(rival_key):
        rival_key = String(keys[0])
    var bids: Array = world.call("franchise_bids")
    _lbl(body, "RIVAL ROSTERS  •  bids out %d / %d" % [bids.size(), int(world.BID_MAX_ACTIVE)], Vector2(0, 0), Vector2(560, 24), 16, ORANGE)
    for i in range(keys.size()):
        var k := String(keys[i])
        var cname := String((comps[k] as Dictionary).get("name", k))
        @warning_ignore("integer_division")
        var b := _btn(body, ("▶ " if k == rival_key else "") + cname, Vector2((i % 3) * 188, 28 + (i / 3) * 30), Vector2(182, 26), _pick_rival.bind(k), 10)
        b.clip_text = true
    @warning_ignore("integer_division")
    var y0 := 28 + ((keys.size() + 2) / 3) * 30 + 6
    var c: Dictionary = comps[rival_key]
    var staff: Array = (c.get("staff", []) as Array).duplicate()
    staff.sort_custom(func(a, b) -> bool: return FStaff.overall(a) > FStaff.overall(b))
    _lbl(body, "%s  •  %d staff  •  payroll %s/yr" % [String(c.get("name", rival_key)), staff.size(), _money(FStaff.payroll_per_day(staff) * 365.0)], Vector2(0, y0), Vector2(560, 22), 13, ORANGE)
    if selected_rival_emp < 0 or staff.filter(func(e) -> bool: return int(e["id"]) == selected_rival_emp).is_empty():
        selected_rival_emp = int(staff[0]["id"]) if not staff.is_empty() else -1
    for i in range(mini(staff.size(), 12)):
        var e: Dictionary = staff[i]
        var tag := "★ " if _high_potential(int(e.get("pot_hi", e["pot"])), FStaff.overall(e)) else ""
        if not (world.call("franchise_bid_for", int(e["id"])) as Dictionary).is_empty():
            tag = "⇄ BID OUT  " + tag
        if FStaff.morale(e) < 52:
            tag = "☹ " + tag
        var text := "%s%s  •  %s  •  %d  •  %d OVR  •  mood %d  •  %s" % [tag, String(e["name"]), _spec_short(e), int(e["age"]), FStaff.overall(e), FStaff.morale(e), _contract_short(e)]
        var row := _btn(body, ("▶ " if int(e["id"]) == selected_rival_emp else "") + text, Vector2(0, y0 + 26 + i * 34), Vector2(560, 30), _pick_rival_emp.bind(int(e["id"])), 11)
        row.alignment = HORIZONTAL_ALIGNMENT_LEFT
    if selected_rival_emp >= 0:
        var who: Dictionary = world.call("franchise_person", selected_rival_emp)
        if not who.is_empty() and String(who["where"]) == "rival":
            _rival_card(who["emp"], String(who["key"]))

func _pick_rival(k: String) -> void:
    rival_key = k
    selected_rival_emp = -1
    status.text = ""
    refresh()

func _pick_rival_emp(id: int) -> void:
    selected_rival_emp = id
    status.text = ""
    refresh()

func _rival_card(p: Dictionary, key: String) -> void:
    var x := 590
    var ovr := FStaff.overall(p)
    var spec: Dictionary = FStaff.SPECIALTIES[String(p["specialty"])]
    var company := String(_fr()["companies"][key].get("name", key))
    _lbl(body, String(p["name"]), Vector2(x, 0), Vector2(520, 30), 22, ORANGE)
    _lbl(body, "Age %d  •  %s  •  %s at %s" % [int(p["age"]), String(spec["name"]), String(p.get("title", "")), company], Vector2(x, 32), Vector2(580, 20), 12)
    _lbl(body, "OVR", Vector2(x + 600, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, str(ovr), Vector2(x + 600, 14), Vector2(80, 44), 32, GREEN)
    _lbl(body, "POT", Vector2(x + 680, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, _pot_text(p) if p.has("pot_lo") else "?", Vector2(x + 680, 14), Vector2(80, 44), 26 if _pot_text(p).length() > 2 else 32, ORANGE)
    _lbl(body, _contract_text(p), Vector2(x, 54), Vector2(760, 20), 12, DIM)
    var rm := FStaff.morale(p)
    _lbl(body, "MORALE %d %s%s" % [rm, FStaff.mood(rm).to_upper(), ("  •  " + String(p["morale_why"])) if String(p.get("morale_why", "")) != "" else ""],
        Vector2(x + 420, 80), Vector2(340, 20), 11, GREEN if rm >= 68 else (ORANGE if rm >= 35 else Color("ff6b5a")))
    _lbl(body, "SCOUTING REPORT%s" % ("  (scouted)" if bool(p.get("scouted", false)) else ""), Vector2(x, 80), Vector2(400, 22), 14, ORANGE)
    var report: Array = world.call("franchise_report", int(p["id"]))
    var rep := _wrap(body, "\n".join(report), Vector2(x, 104), Vector2(740, 170), 12)
    rep.clip_text = true
    if not bool(p.get("scouted", false)):
        _btn(body, "SCOUTING VISIT (%s): real ceiling + work ethic" % _money(float(world.call("franchise_scout_person_cost"))), Vector2(x, 278), Vector2(400, 28), _scout_person.bind(int(p["id"])), 11)
    var y := 318
    _lbl(body, "LURE THEM AWAY", Vector2(x, y), Vector2(300, 22), 14, ORANGE)
    var bid: Dictionary = world.call("franchise_bid_for", int(p["id"]))
    if not bid.is_empty():
        var bb := FContracts.signing_bonus(float(bid["salary"]), int(bid["years"]))
        _wrap(body, "They said yes: %s. %s can match until %s. If they don't, you pay the %s transfer fee and %s joins you." % [
            FContracts.deal_text(float(bid["salary"]), int(bid["years"]), bb, _money), company, String(world.call("rgn_date_text", float(bid["decide"]))),
            _money(float(world.call("franchise_transfer_fee", p))), String(p["name"])], Vector2(x, y + 26), Vector2(740, 60), 12)
        return
    if bool(p.get("founder", false)):
        _lbl(body, "A founder of %s. Founders don't leave." % company, Vector2(x, y + 26), Vector2(740, 22), 12, DIM)
        return
    var years := _term_picker(p, Vector2(x, y + 26))
    var ask: Dictionary = world.call("franchise_ask", int(p["id"]), years)
    if ask.is_empty():
        return
    var fee: float = world.call("franchise_transfer_fee", p)
    var chance: float = world.call("franchise_match_chance", p, key, float(ask["salary"]))
    _clause_row(Vector2(x, y + 62))
    y += 34
    var odds := "unlikely" if chance < 0.15 else ("possible" if chance < 0.35 else "likely")
    _wrap(body, "To leave %s: %s. Transfer fee to %s: %s (a quarter of what's left on their deal). %s matching: %s (%d%%). Pay more and matching gets harder." % [
        company, FContracts.deal_text(float(ask["salary"]), years, float(ask["bonus"]), _money), company, _money(fee), company, odds, int(chance * 100.0)],
        Vector2(x, y + 62), Vector2(740, 40), 12)
    _btn(body, "BID  (face to face)", Vector2(x, y + 108), Vector2(240, 36), _negotiate.bind(int(p["id"])), 13)
    _btn(body, "BID AT ASK", Vector2(x + 252, y + 108), Vector2(180, 36), _bid_at_ask.bind(int(p["id"])), 13)

func _bid_at_ask(id: int) -> void:
    _say(String(world.call("franchise_bid", id, term_years)))

# -- the draft -------------------------------------------------------------------------------

func _draft() -> void:
    var d: Dictionary = _fr().get("draft", {})
    var dates: Dictionary = world.call("franchise_draft_dates", -1)
    var state := String(d.get("state", ""))
    var this_year := int(d.get("year", 0)) == int(dates["year"])
    if not this_year or state == "":
        _lbl(body, "THE HASH RACE DRAFT", Vector2(0, 0), Vector2(600, 26), 18, ORANGE)
        var next_year := int(dates["year"]) + (1 if float(world.get("elapsed_campaign_days")) >= float(dates["draft"]) else 0)
        _wrap(body, "Every spring a new class graduates. The class is announced on 1 March and the draft is held on 1 June, right after graduation.\n\nCompanies pick in reverse order of last season's standings, two rounds. Drafted rookies sign rookie-scale deals (3-5 years; earlier picks earn more and sign longer). Undrafted graduates become free agents.\n\nNext class: 1 March %d.  Draft day: 1 June %d." % [next_year, next_year], Vector2(0, 34), Vector2(760, 200), 14)
        _draft_log(d, Vector2(800, 0))
        return
    var avail: Array = world.call("franchise_draft_available")
    var on_clock: String = world.call("franchise_draft_on_clock")
    var order: Array = d.get("order", [])
    var mine: Array = []
    for i in range(order.size()):
        if String(order[i]) == "player":
            mine.append("#%d" % (i + 1))
    var head := "%d DRAFT  •  %s  •  %d graduates  •  you pick %s" % [int(d["year"]), "1 JUNE" if state == "scouting" else ("LIVE" if state == "live" else "COMPLETE"), (d.get("class", []) as Array).size(), ", ".join(mine)]
    _lbl(body, head, Vector2(0, 0), Vector2(780, 24), 16, ORANGE)
    if on_clock == "player":
        _lbl(body, "ON THE CLOCK: YOU, PICK #%d" % (int(d["pick"]) + 1), Vector2(0, 28), Vector2(560, 26), 17, GREEN)
        _btn(body, "AUTO-PICK", Vector2(330, 26), Vector2(110, 28), _draft_auto, 11)
        _btn(body, "PASS", Vector2(450, 26), Vector2(110, 28), _draft_pass, 11)
    elif state == "scouting":
        _lbl(body, "BIG BOARD (your scouts' ranking). Scout visits sharpen it.", Vector2(0, 30), Vector2(560, 22), 12, DIM)
    else:
        _lbl(body, "The draft is over. Undrafted graduates are in FREE AGENCY.", Vector2(0, 30), Vector2(560, 22), 12, DIM)
    var board := avail.duplicate()
    board.sort_custom(func(a, b) -> bool: return float(world.call("_fr_board_value", a)) > float(world.call("_fr_board_value", b)))
    if selected_prospect < 0 or board.filter(func(e) -> bool: return int(e["id"]) == selected_prospect).is_empty():
        selected_prospect = int(board[0]["id"]) if not board.is_empty() else -1
    for i in range(mini(board.size(), 15)):
        var p: Dictionary = board[i]
        var text := "%d. %s  •  %s  •  %s  •  %d OVR  •  POT %s%s" % [i + 1, String(p["name"]), _spec_short(p), String(p.get("school", "")).replace(" University", " U.").replace(" Institute of Technology", " Tech"),
            FStaff.overall(p), _pot_text(p), "  ✓" if bool(p.get("scouted", false)) else ""]
        var b := _btn(body, ("▶ " if int(p["id"]) == selected_prospect else "") + text, Vector2(0, 62 + i * 38), Vector2(560, 34), _pick_prospect.bind(int(p["id"])), 11)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    if selected_prospect >= 0 and state != "done":
        var who: Dictionary = world.call("franchise_person", selected_prospect)
        if not who.is_empty():
            _agent_card(who["emp"], true)
            var p: Dictionary = who["emp"]
            if on_clock == "player":
                _btn(body, "DRAFT %s" % String(p["name"]).to_upper(), Vector2(590, 316), Vector2(400, 40), _draft_pick.bind(int(p["id"])), 14)
    _draft_log(d, Vector2(590, 370) if state != "done" else Vector2(590, 0))

func _draft_log(d: Dictionary, pos: Vector2) -> void:
    var picks: Array = d.get("picks", [])
    _lbl(body, "PICKS" if not picks.is_empty() else "", pos, Vector2(300, 22), 14, ORANGE)
    var text := ""
    var start := maxi(0, picks.size() - 12)
    for i in range(picks.size() - 1, start - 1, -1):
        var p: Dictionary = picks[i]
        text += "#%d  %s%s: %s%s\n" % [int(p["pick"]), String(p["company"]), " (YOU)" if String(p["key"]) == "player" else "", String(p["name"]),
            (" (%s, %d OVR)" % [_spec_short(p), int(p["ovr"])]) if int(p["ovr"]) > 0 else ""]
    var l := _wrap(body, text, pos + Vector2(0, 24), Vector2(740, 300), 12)
    l.clip_text = true

func _pick_prospect(id: int) -> void:
    selected_prospect = id
    status.text = ""
    refresh()

func _draft_pick(id: int) -> void:
    _say(String(world.call("franchise_draft_pick", id)))

func _draft_auto() -> void:
    _say(String(world.call("franchise_draft_auto")))

func _draft_pass() -> void:
    _say(String(world.call("franchise_draft_pass")))

# -- training facilities ---------------------------------------------------------------

func _training() -> void:
    var level := int(_me().get("facility", 0))
    _lbl(body, "TRAINING FACILITIES", Vector2(0, 0), Vector2(600, 26), 18, ORANGE)
    _lbl(body, "LEVEL", Vector2(0, 34), Vector2(60, 20), 12, DIM)
    _lbl(body, "FACILITY", Vector2(64, 34), Vector2(300, 20), 12, DIM)
    _lbl(body, "COST", Vector2(368, 34), Vector2(110, 20), 12, DIM)
    _lbl(body, "XP", Vector2(482, 34), Vector2(70, 20), 12, DIM)
    _lbl(body, "BUILD", Vector2(556, 34), Vector2(70, 20), 12, DIM)
    _lbl(body, "LOT NEEDED", Vector2(630, 34), Vector2(140, 20), 12, DIM)
    for lv in range(1, 6):
        var spec := LotCatalog.training_spec(lv)
        var y := 34 + lv * 30
        var col := ORANGE if lv == level else (GREEN if lv < level else DIM)
        _lbl(body, "Lv. %d" % lv, Vector2(0, y), Vector2(60, 24), 14, col)
        _lbl(body, String(spec["name"]) + ("  ◀ YOURS" if lv == level else ""), Vector2(64, y), Vector2(300, 24), 14, col)
        _lbl(body, _money(float(spec["cost"])), Vector2(368, y), Vector2(110, 24), 14, col)
        _lbl(body, "%.2f×" % float(spec["mult"]), Vector2(482, y), Vector2(70, 24), 14, col)
        _lbl(body, "%dd" % int(spec["days"]), Vector2(556, y), Vector2(70, 24), 14, col)
        _lbl(body, "any lot" if float(spec["min_acres"]) <= 0.0 else "%.1f+ acres" % float(spec["min_acres"]), Vector2(630, y), Vector2(140, 24), 14, col)
    # Where yours stands, and the button for the next step.
    var at: String = world.call("franchise_facility_lot")
    var y2 := 214
    _lbl(body, "YOUR FACILITY", Vector2(0, y2), Vector2(400, 22), 15, ORANGE)
    if at != "":
        var st: Dictionary = world.call("rgn_lot_state", at)
        var ld := LotCatalog.lot(at)
        var spec2 := LotCatalog.training_spec(int(st["level"]))
        var top := LotCatalog.training_max_level(ld)
        var building := float(st["days_left"]) > 0.0
        var state_text := "open" if not building else "under construction, %d days left (staff train at Lv%d meanwhile)" % [int(ceil(float(st["days_left"]))), int(st["level"]) - 1]
        _wrap(body, "%s Lv%d on %s (%s, %s): %s. This lot has room up to Lv%d.\nUpkeep %s a month plus power." % [String(spec2["name"]), int(st["level"]), String(ld["name"]),
            String(ld["region"]), preload("res://systems/units.gd").land(LotCatalog.acres(ld)), state_text, top, _money(float(spec2["upkeep"]))], Vector2(0, y2 + 24), Vector2(770, 48), 13)
        var nxt := int(st["level"]) + 1
        if not building and nxt <= 5:
            if nxt <= top:
                var q: Dictionary = world.call("franchise_facility_quote", nxt)
                _btn(body, "UPGRADE TO %s  (%s, %dd)" % [String(q["name"]).to_upper(), _money(float(q["cost"])), int(ceil(float(q["days"])))], Vector2(0, y2 + 78), Vector2(620, 34), _build_facility, 13)
            else:
                _wrap(body, "No room here for a %s. Lots that fit: %s." % [String(LotCatalog.training_spec(nxt)["name"]), ", ".join(world.call("franchise_lots_for_level", nxt))], Vector2(0, y2 + 78), Vector2(770, 40), 12, ORANGE)
    else:
        _wrap(body, "None yet. A training facility stands on a lot you own: buy one on a region map (press G, walk onto a lot and press E), then build here or from the lot itself. It grows in place, so pick a lot with room for the level you want.", Vector2(0, y2 + 24), Vector2(770, 48), 13)
        _btn(body, "BUILD A TRAINING ROOM ON YOUR LOT  (%s)" % _money(float(world.call("franchise_facility_quote", 1)["cost"])), Vector2(0, y2 + 78), Vector2(620, 34), _build_facility, 13)
    var mult: float = world.call("franchise_xp_mult", "player")
    _wrap(body, "Your XP multiplier: %.2f× (facility × leadership × alumni trainers). Without a facility staff learn at 0.85×. Your construction staff make builds cheaper and faster.\n\nXP SOURCES\n• Daily operations: every employee, every day\n• Repairs: the best diagnostics/electrical/mechanical person, +40\n• Construction projects: your best builder, +80 per site or module finished\n• Security incidents: the cyber/network responder, +60\n• Research: semiconductor engineers earn chip-development points toward patents\n• Formal training: +100 XP per course, every 60 days per employee" % mult, Vector2(0, y2 + 126), Vector2(770, 300), 12)
    # Every lot and the biggest facility it could hold.
    var x := 800
    _lbl(body, "WHERE IT CAN GO", Vector2(x, 0), Vector2(500, 24), 16, ORANGE)
    var y3 := 30
    var sites: Array = world.call("franchise_facility_sites")
    for site in sites.slice(0, 15):
        var mine := bool(site["owned"])
        var what := "for sale %s" % _money(float(site["price"]))
        if mine:
            what = "YOURS, empty" if String(site["biz"]) == "" else "YOURS: %s" % String(LotCatalog.business(String(site["biz"]))["short"]).to_lower()
        _lbl(body, "%s (%s)  %.1f ac  •  up to Lv%d  •  %s" % [String(site["name"]), String(site["region"]), float(site["acres"]), int(site["max"]), what],
            Vector2(x, y3), Vector2(530, 20), 11, ORANGE if mine else GREEN)
        y3 += 21
    _lbl(body, "RIVAL FACILITIES", Vector2(x, y3 + 10), Vector2(500, 24), 15, ORANGE)
    y3 += 36
    for key in _fr().get("companies", {}):
        if String(key) == "player":
            continue
        var c: Dictionary = _fr()["companies"][key]
        if not bool(c.get("active", true)):
            continue
        var f := FStaff.facility(int(c.get("facility", 0)))
        _lbl(body, "%s: %s (%d staff, avg %.0f OVR)" % [String(c["name"]), String(f["name"]), (c["staff"] as Array).size(), FStaff.average_ovr(c["staff"])], Vector2(x, y3), Vector2(530, 20), 11)
        y3 += 20

func _build_facility() -> void:
    _say(String(world.call("franchise_upgrade_facility")))

# -- records and hall of fame ----------------------------------------------------------

func _records() -> void:
    _lbl(body, "ALL-TIME SINGLE-SEASON RECORDS", Vector2(0, 0), Vector2(640, 26), 17, ORANGE)
    var recs: Dictionary = _fr().get("records", {})
    var y := 32
    if recs.is_empty():
        _wrap(body, "Records start when the first season closes on 1 January.", Vector2(0, y), Vector2(640, 40), 13)
    for s in FLeague.STATS:
        var id := String(s["id"])
        if not recs.has(id):
            continue
        var r: Dictionary = recs[id]
        var mine := String(r.get("key", "")) == "player"
        _lbl(body, String(s["name"]), Vector2(0, y), Vector2(220, 20), 12, ORANGE if mine else GREEN)
        _lbl(body, FLeague.fmt(id, float(r["value"])), Vector2(225, y), Vector2(170, 20), 12, ORANGE if mine else GREEN)
        _lbl(body, "%s, %d" % [String(r["name"]), int(r["year"])], Vector2(400, y), Vector2(250, 20), 12, ORANGE if mine else GREEN)
        y += 22
    var x := 680
    _lbl(body, "HALL OF FAME", Vector2(x, 0), Vector2(640, 26), 17, ORANGE)
    var hof: Array = _fr().get("hof", [])
    var text := ""
    for h in hof:
        text += "%s (%s, peak %d OVR, %d awards) • %s • inducted %d • now %s\n" % [String(h["name"]), String(h["company"]), int(h["peak"]), int(h["awards"]), String(h["title"]), int(h["year"]), String(h["role"]).to_lower()]
    _wrap(body, text if text != "" else "Retire with a peak of 90+ OVR, or two individual awards, to be inducted. Hall of Famers stay on as consultants (+3 to their specialty), trainers (+5% XP) or board members (+prestige).", Vector2(x, 32), Vector2(640, 220), 12)
    _lbl(body, "FRANCHISE LOG", Vector2(x, 270), Vector2(640, 24), 15, ORANGE)
    var log: Array = _fr().get("log", [])
    var lt := ""
    for i in range(log.size() - 1, maxi(-1, log.size() - 16), -1):
        lt += String(log[i]) + "\n"
    var ll := _wrap(body, lt if lt != "" else "Signings, patents, incidents and awards appear here.", Vector2(x, 298), Vector2(640, 380), 11, DIM)
    ll.clip_text = true
