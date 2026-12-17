extends CanvasLayer
## The franchise hub (F7, or FRANCHISE + LEAGUE in NAV): league leaders with
## sortable statistics, the award race and history, your roster with player
## development, prospects, training facilities and the record book.
## The world owns the data; this layer only draws it and calls the world's
## franchise_* actions. The clock and walking hold while it is open.

const FStaff = preload("res://systems/franchise_staff.gd")
const FLeague = preload("res://systems/franchise_league.gd")
const GREEN := Color("39ff14")
const ORANGE := Color("ff7a1a")
const DIM := Color("7fae8a")
const PANEL_POS := Vector2(30, 30)
const PANEL_SIZE := Vector2(1380, 840)
const TABS := [["leaders", "LEAGUE LEADERS"], ["awards", "AWARDS"], ["roster", "ROSTER"],
    ["prospects", "PROSPECTS"], ["training", "TRAINING"], ["records", "RECORDS + HALL OF FAME"]]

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
        var b := _btn(panel, String(t[1]), Vector2(22 + i * 196, 52), Vector2(188, 34), _set_tab.bind(String(t[0])))
        b.name = "Tab_" + String(t[0])
    _btn(panel, "X", Vector2(PANEL_SIZE.x - 50, 10), Vector2(36, 32), close)
    status = _lbl(panel, "", Vector2(22, PANEL_SIZE.y - 34), Vector2(PANEL_SIZE.x - 44, 24), 13, ORANGE)
    body = Control.new()
    body.position = Vector2(22, 98)
    body.size = Vector2(PANEL_SIZE.x - 44, PANEL_SIZE.y - 136)
    panel.add_child(body)

func open(which: String = "leaders") -> void:
    tab = which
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
    match tab:
        "leaders":
            _leaders()
        "awards":
            _awards()
        "roster":
            _roster()
        "prospects":
            _prospects()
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
    _lbl(body, "ROSTER  %d / %d  •  payroll %s a year" % [staff.size(), cap, _money(FStaff.payroll_per_day(staff) * 365.0)], Vector2(0, 0), Vector2(560, 24), 16, ORANGE)
    if selected_emp < 0 and not staff.is_empty():
        selected_emp = int(staff[0]["id"])
    var sorted := staff.duplicate()
    sorted.sort_custom(func(a, b) -> bool: return FStaff.overall(a) > FStaff.overall(b))
    for i in range(mini(sorted.size(), 14)):
        var e: Dictionary = sorted[i]
        var tag := "★ " if _high_potential(int(e["pot"]), FStaff.overall(e)) else ""
        var text := "%s%s  •  %s  •  %d  •  %d/%d OVR/POT  •  %d XP" % [tag, String(e["name"]), String(FStaff.SPECIALTIES[String(e["specialty"])]["name"]), int(e["age"]), FStaff.overall(e), int(e["pot"]), int(e["xp"])]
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

func _employee_card(emp: Dictionary) -> void:
    var x := 590
    var ovr := FStaff.overall(emp)
    var spec: Dictionary = FStaff.SPECIALTIES[String(emp["specialty"])]
    _lbl(body, String(emp["name"]), Vector2(x, 0), Vector2(440, 30), 22, ORANGE)
    var tag := "High-potential prospect" if _high_potential(int(emp["pot"]), ovr) else ("Elite professional" if ovr >= 88 else ("Veteran" if int(emp["experience"]) >= 15 else "Developing"))
    _lbl(body, "Age %d  •  %s  •  Experience %d yr%s  •  %s" % [int(emp["age"]), String(spec["name"]), int(emp["experience"]), "" if int(emp["experience"]) == 1 else "s", tag], Vector2(x, 32), Vector2(760, 20), 12)
    _lbl(body, "%s  •  Salary %s/yr%s" % [String(emp["title"]), _money(FStaff.salary(emp)), "  •  founder (equity)" if bool(emp.get("founder", false)) else ""], Vector2(x, 52), Vector2(760, 20), 12, DIM)
    _lbl(body, "OVR", Vector2(x + 560, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, str(ovr), Vector2(x + 560, 14), Vector2(80, 44), 34, GREEN)
    _lbl(body, "POT", Vector2(x + 650, 0), Vector2(60, 20), 12, DIM)
    _lbl(body, str(int(emp["pot"])), Vector2(x + 650, 14), Vector2(80, 44), 34, ORANGE)
    _lbl(body, "XP %d available  •  %d earned in career" % [int(emp["xp"]), int(emp.get("xp_total", 0))], Vector2(x, 78), Vector2(560, 22), 14, ORANGE)
    _lbl(body, "Effect: %s" % String(spec["effect"]), Vector2(x, 100), Vector2(760, 20), 11, DIM)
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
    _wrap(body, "100 XP per point up to potential; points above potential cost more. Potential sets the expected ceiling and growth speed, not a hard limit.", Vector2(x, y), Vector2(540, 36), 10, DIM)
    y += 40
    var train_cost: float = world.call("franchise_training_cost")
    _btn(body, "FORMAL TRAINING  (%s, +100 XP × mult)" % _money(train_cost), Vector2(x, y), Vector2(300, 30), _train.bind(int(emp["id"])), 11)
    _btn(body, "AUTO-DEVELOP", Vector2(x + 308, y), Vector2(130, 30), _auto.bind(int(emp["id"])), 11)
    _btn(body, "CONFIRM RELEASE" if confirm_release == int(emp["id"]) else "RELEASE", Vector2(x + 446, y), Vector2(160, 30), _release.bind(int(emp["id"])), 11)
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
        refresh()
        return
    confirm_release = -1
    selected_emp = -1
    _say(String(world.call("franchise_release", id)))

# -- prospects ----------------------------------------------------------------------------

func _prospects() -> void:
    var me := _me()
    var staff: Array = me.get("staff", [])
    var cap: int = world.call("franchise_roster_cap")
    _lbl(body, "PROSPECTS  •  roster %d / %d  •  prestige %.0f" % [staff.size(), cap, float(me.get("prestige", 0.0))], Vector2(0, 0), Vector2(700, 24), 16, ORANGE)
    _btn(body, "SCOUT NEW PROSPECTS  (%s)" % _money(float(world.call("franchise_scout_cost"))), Vector2(900, 0), Vector2(400, 30), _scout, 12)
    _wrap(body, "Potential shows as a scouting range; a better training facility narrows it. Awards raise prestige, and prestige brings better prospects. Signing costs a one-time bonus; salary joins payroll. The roster grows with your fleet.", Vector2(0, 30), Vector2(1300, 40), 12, DIM)
    var prospects: Array = _fr().get("prospects", [])
    for i in range(mini(prospects.size(), 10)):
        var p: Dictionary = prospects[i]
        var col := i % 2
        @warning_ignore("integer_division")
        var row := i / 2
        var x := col * 660
        var y := 80 + row * 116
        var box := Panel.new()
        box.position = Vector2(x, y)
        box.size = Vector2(645, 108)
        body.add_child(box)
        var ovr := FStaff.overall(p)
        var hi := int(p.get("pot_hi", p["pot"]))
        var lo := int(p.get("pot_lo", p["pot"]))
        var star := "★ HIGH-POTENTIAL  " if _high_potential(hi, ovr) else ""
        _lbl(box, "%s%s" % [star, String(p["name"])], Vector2(10, 6), Vector2(440, 24), 16, ORANGE)
        _lbl(box, "Age %d  •  %s  •  %d yr%s experience%s" % [int(p["age"]), String(FStaff.SPECIALTIES[String(p["specialty"])]["name"]), int(p["experience"]), "" if int(p["experience"]) == 1 else "s", ("  •  ex-" + String(p["from"])) if p.has("from") else ""], Vector2(10, 32), Vector2(470, 20), 12)
        _lbl(box, "Salary %s/yr  •  Signing bonus %s" % [_money(FStaff.salary(p)), _money(FStaff.signing_bonus(p))], Vector2(10, 54), Vector2(470, 20), 12, DIM)
        _lbl(box, "Top skill: %s" % String(FStaff.ATTRIBUTE_NAMES[String(FStaff.SPECIALTIES[String(p["specialty"])]["primary"])]), Vector2(10, 76), Vector2(470, 20), 11, DIM)
        _lbl(box, "OVR %d" % ovr, Vector2(470, 6), Vector2(160, 26), 18, GREEN)
        _lbl(box, ("POT %d" % lo) if lo == hi else ("POT %d-%d" % [lo, hi]), Vector2(470, 32), Vector2(160, 26), 18, ORANGE)
        _btn(box, "SIGN", Vector2(500, 66), Vector2(130, 32), _hire.bind(i), 12)

func _hire(i: int) -> void:
    _say(String(world.call("franchise_hire", i)))

func _scout() -> void:
    _say(String(world.call("franchise_scout")))

# -- training facilities ---------------------------------------------------------------

func _training() -> void:
    var level := int(_me().get("facility", 0))
    _lbl(body, "TRAINING FACILITIES", Vector2(0, 0), Vector2(600, 26), 18, ORANGE)
    _lbl(body, "LEVEL", Vector2(0, 40), Vector2(80, 20), 12, DIM)
    _lbl(body, "FACILITY", Vector2(90, 40), Vector2(330, 20), 12, DIM)
    _lbl(body, "COST", Vector2(430, 40), Vector2(140, 20), 12, DIM)
    _lbl(body, "XP MULTIPLIER", Vector2(580, 40), Vector2(160, 20), 12, DIM)
    for f in FStaff.FACILITIES:
        var lv := int(f["level"])
        if lv == 0:
            continue
        var y := 40 + lv * 36
        var col := ORANGE if lv == level else (GREEN if lv < level else DIM)
        _lbl(body, "Lv. %d" % lv, Vector2(0, y), Vector2(80, 26), 15, col)
        _lbl(body, String(f["name"]) + ("  ◀ YOURS" if lv == level else ""), Vector2(90, y), Vector2(330, 26), 15, col)
        _lbl(body, _money(float(f["cost"])), Vector2(430, y), Vector2(140, 26), 15, col)
        _lbl(body, "%.2f×" % float(f["mult"]), Vector2(580, y), Vector2(160, 26), 15, col)
    if level < 5:
        var nxt := FStaff.facility(level + 1)
        _btn(body, "BUILD %s  (%s)" % [String(nxt["name"]).to_upper(), _money(float(nxt["cost"]))], Vector2(0, 270), Vector2(560, 36), _build_facility, 13)
    else:
        _lbl(body, "You run the best training institute in the league.", Vector2(0, 276), Vector2(560, 24), 14, ORANGE)
    var mult: float = world.call("franchise_xp_mult", "player")
    _wrap(body, "Your XP multiplier: %.2f× (facility × leadership × alumni trainers). Without a facility staff learn at 0.85×.\n\nXP SOURCES\n• Daily operations: every employee, every day\n• Repairs: the best diagnostics/electrical/mechanical person, +40\n• Construction projects: your best builder, +80 per site or module finished\n• Security incidents: the cyber/network responder, +60\n• Research: semiconductor engineers earn chip-development points toward patents\n• Formal training: +100 XP per course, every 60 days per employee" % mult, Vector2(0, 320), Vector2(760, 300), 13)
    var x := 800
    _lbl(body, "RIVAL FACILITIES", Vector2(x, 0), Vector2(500, 24), 16, ORANGE)
    var y2 := 34
    for key in _fr().get("companies", {}):
        if String(key) == "player":
            continue
        var c: Dictionary = _fr()["companies"][key]
        if not bool(c.get("active", true)):
            continue
        var f := FStaff.facility(int(c.get("facility", 0)))
        _lbl(body, "%s: %s (%d staff, avg %.0f OVR)" % [String(c["name"]), String(f["name"]), (c["staff"] as Array).size(), FStaff.average_ovr(c["staff"])], Vector2(x, y2), Vector2(520, 22), 12)
        y2 += 26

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
