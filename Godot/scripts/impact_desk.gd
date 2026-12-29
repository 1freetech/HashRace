extends CanvasLayer
## v0.232 The company desk (C): what your purchases and people add up to
## (RATINGS), the program toward a better mining machine (RESEARCH) and a
## scouting report on everyone in the game (PEOPLE). It works over HQ and
## over every region map; world_v165.gd holds the rules.

const RESEARCH = preload("res://systems/research_program.gd")
const IMPACT = preload("res://systems/purchase_impact.gd")
const FStaff = preload("res://systems/franchise_staff.gd")
const PortraitFrame = preload("res://scripts/portrait_frame.gd")
const GREEN := Color("6ff0a8")
const AMBER := Color("ffb347")
const CYAN := Color("7fe3ff")
const INK := Color("e8eef2")
const DIM := Color("8a96a0")
const GROUPS := ["YOUR TEAM", "FOUNDERS", "REPRESENTATIVES", "RIVAL STAFF", "MARKET + DRAFT", "LOCALS", "ROBOTS", "HALL OF FAME"]

class Meter extends Control:
    ## People in green, gear in cyan on top, out of 99.
    var a := 0.0
    var b := 0.0
    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.17, 0.2))
        var w := size.x / 99.0
        draw_rect(Rect2(0.0, 0.0, w * clampf(a, 0.0, 99.0), size.y), Color("6ff0a8"))
        draw_rect(Rect2(w * clampf(a, 0.0, 99.0), 0.0, w * clampf(b, 0.0, 99.0 - clampf(a, 0.0, 99.0)), size.y), Color("7fe3ff"))

var world: Node
var panel: Panel
var summary: Label
var status: Label
var scroll: ScrollContainer
var body: VBoxContainer
var people_box: Control
var list: VBoxContainer
var card: VBoxContainer
var tab := "ratings"
var group := "YOUR TEAM"
var person := "you"
var tab_buttons: Dictionary = {}

func setup(owner_world: Node) -> void:
    world = owner_world
    layer = 64
    visible = false
    name = "ImpactDesk"
    panel = Panel.new()
    panel.position = Vector2(16.0, 14.0)
    panel.size = Vector2(1408.0, 872.0)
    panel.set_meta("neon_skip", true)
    panel.add_theme_stylebox_override("panel", _box(Color(0.03, 0.04, 0.05, 1.0), GREEN, 2))
    add_child(panel)
    var title := _label(panel, "YOUR COMPANY", 26, AMBER)
    title.position = Vector2(22.0, 12.0)
    summary = _label(panel, "", 16, CYAN)
    summary.position = Vector2(22.0, 50.0)
    summary.size = Vector2(1364.0, 24.0)
    var x := 22.0
    for t in [["ratings", "RATINGS"], ["research", "RESEARCH"], ["people", "SCOUTING REPORTS"]]:
        var b := _button(panel, String(t[1]), set_tab.bind(String(t[0])), 190.0)
        b.position = Vector2(x, 80.0)
        b.toggle_mode = true
        tab_buttons[String(t[0])] = b
        x += 198.0
    var shut := _button(panel, "CLOSE  [C]", close, 150.0)
    shut.position = Vector2(1236.0, 12.0)
    scroll = _scroll(panel, Rect2(22.0, 126.0, 1364.0, 690.0))
    body = _column(scroll, 1340.0)
    people_box = Control.new()
    people_box.position = Vector2(22.0, 126.0)
    people_box.size = Vector2(1364.0, 690.0)
    panel.add_child(people_box)
    status = _label(panel, "", 14, AMBER)
    status.position = Vector2(22.0, 828.0)
    status.size = Vector2(1364.0, 32.0)

func _box(fill: Color, border: Color, width: int = 1) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = fill
    s.border_color = border
    s.set_border_width_all(width)
    s.set_corner_radius_all(6)
    s.content_margin_left = 12.0
    s.content_margin_right = 12.0
    s.content_margin_top = 8.0
    s.content_margin_bottom = 8.0
    return s

func _label(parent: Control, text: String, font_size: int, color: Color, width: float = 0.0) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    if width > 0.0:
        l.custom_minimum_size = Vector2(width, 0.0)
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(l)
    return l

func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(width, 34.0)
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 14)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func _scroll(parent: Control, r: Rect2) -> ScrollContainer:
    var s := ScrollContainer.new()
    s.position = r.position
    s.size = r.size
    s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    parent.add_child(s)
    return s

func _column(parent: Control, width: float) -> VBoxContainer:
    var v := VBoxContainer.new()
    v.custom_minimum_size = Vector2(width, 0.0)
    v.add_theme_constant_override("separation", 6)
    parent.add_child(v)
    return v

func _row(parent: Control, border: Color = Color(0.2, 0.26, 0.3)) -> HBoxContainer:
    var p := PanelContainer.new()
    p.set_meta("neon_skip", true)
    p.add_theme_stylebox_override("panel", _box(Color(0.06, 0.08, 0.1), border))
    parent.add_child(p)
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 14)
    p.add_child(h)
    return h

func _meter(parent: Control, a: float, b: float, width: float) -> void:
    var m := Meter.new()
    m.custom_minimum_size = Vector2(width, 14.0)
    m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    m.a = a
    m.b = b
    parent.add_child(m)

func open(start_tab: String = "", who: String = "") -> void:
    if start_tab != "":
        tab = start_tab
    if who != "":
        person = who
        for row in world.call("scouting_people"):
            if String(row["id"]) == who:
                group = String(row["group"])
    visible = true
    status.text = ""
    refresh()

func close() -> void:
    visible = false

func set_tab(id: String) -> void:
    tab = id
    refresh()

func _input(event: InputEvent) -> void:
    if not visible or not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
        return
    match (event as InputEventKey).keycode:
        KEY_ESCAPE, KEY_C:
            close()
            get_viewport().set_input_as_handled()
        KEY_TAB:
            var order := ["ratings", "research", "people"]
            set_tab(String(order[(order.find(tab) + 1) % order.size()]))
            get_viewport().set_input_as_handled()

func refresh() -> void:
    if world == null or not visible:
        return
    for id in tab_buttons:
        (tab_buttons[id] as Button).button_pressed = id == tab
    for c in body.get_children() + people_box.get_children():
        c.queue_free()
    scroll.visible = tab != "people"
    people_box.visible = tab == "people"
    var r := float(world.call("company_rating"))
    summary.text = "%s  •  company rating %d (%s)  •  research x%.2f" % [String((world.get("player") as Dictionary)["name"]), int(r), IMPACT.company_grade(r), float(world.call("research_points_mult"))]
    match tab:
        "ratings": _build_ratings()
        "research": _build_research()
        "people": _build_people()

# -- RATINGS --------------------------------------------------------------------------

func _build_ratings() -> void:
    _label(body, "A department is its people (green) plus everything you own (blue). Every purchase raises at least one; more of the same adds less each time. New kinds of equipment also teach the person who runs them.", 14, DIM, 1330.0)
    for raw in world.call("impact_rows"):
        var d: Dictionary = raw
        var h := _row(body)
        var a := _column(h, 250.0)
        _label(a, String(d["name"]), 17, INK)
        _label(a, String(d["lever"]), 12, DIM)
        _label(h, "%d" % int(d["rating"]), 26, GREEN, 46.0)
        _meter(h, float(d["people"]), float(d["rating"]) - float(d["people"]), 300.0)
        _label(h, "people %d  +  gear %.1f" % [int(d["people"]), float(d["gear"])], 14, CYAN, 190.0)
        _label(h, "From: %s" % String(d["from"]) if String(d["from"]) != "" else "Nothing bought for this department yet.", 13, INK if String(d["from"]) != "" else AMBER, 430.0)
    var fx: Dictionary = world.call("franchise_effects", "player")
    _label(body, "What it does now:  uptime %+.2f points  •  faults x%.2f  •  power bill x%.3f  •  interest x%.2f  •  build time and cost x%.2f  •  security incidents %.1f%% a month" % [
        float(fx["uptime_bonus"]) * 100.0, float(fx["fault_mult"]), float(fx["power_mult"]), float(fx["debt_mult"]), float(fx["build_mult"]), float(fx["incident_chance"]) * 100.0], 14, AMBER, 1330.0)

# -- RESEARCH ----------------------------------------------------------------------------

func _build_research() -> void:
    var lab := int(world.call("rnd_lab_level"))
    var state: Dictionary = world.call("research_state")
    var lot := String(world.call("rnd_lab_lot"))
    var spec_name := "none"
    if lot != "":
        spec_name = String(world.call("impact_name", "biz:rnd@" + lot)) + ("" if lab > 0 else " (being built)")
    var lead: Dictionary = world.call("research_lead")
    var top := _row(body, CYAN)
    var a := _column(top, 640.0)
    _label(a, "R&D BUILDING:  %s%s" % [spec_name, "  Lv%d of 4" % lab if lab > 0 else ""], 18, CYAN)
    _label(a, "Research points x%.2f.  Chip and machine design x%.2f.  First silicon %+.0f%% likelier to work." % [float(world.call("research_points_mult")), float(world.call("research_design_speed")),
        RESEARCH.success_bonus(lab, RESEARCH.lead_skill(lead)) * 100.0], 14, INK, 630.0)
    if lot == "":
        _label(a, "Build one: buy an open lot on any region map (shop, LAND), walk onto it, press E and pick R&D LAB. $450,000.", 14, AMBER, 630.0)
    var b := _column(top, 600.0)
    _label(b, "RESEARCH LEAD:  %s" % (("%s, research %d" % [String(lead["name"]), int(lead["attrs"]["research"])]) if not lead.is_empty() else "nobody"), 18, GREEN)
    _label(b, "%.2f points a day from your silicon team. The better your lead's research skill, the faster everything here goes." % float(world.call("research_rate")), 14, INK, 590.0)
    var m := RESEARCH.chip_mult(state)
    _label(body, "THE ROAD TO THE BEST MACHINE:  your chip designs now draw %.1f%% less power per terahash and hash %.1f%% more" % [(1.0 - float(m["jth"])) * 100.0, (float(m["th"]) - 1.0) * 100.0], 16, AMBER)
    var done := int(state["done"])
    for i in range(RESEARCH.BREAKTHROUGHS.size()):
        var br: Dictionary = RESEARCH.BREAKTHROUGHS[i]
        var h := _row(body, GREEN if i < done else (AMBER if i == done else Color(0.2, 0.26, 0.3)))
        _label(h, "%d" % (i + 1), 22, GREEN if i < done else DIM, 24.0)
        var c := _column(h, 470.0)
        _label(c, String(br["name"]), 16, INK)
        _label(c, String(br["blurb"]), 12, DIM)
        _label(h, "J/TH %.1f%%   TH/s +%.1f%%" % [(float(br["jth"]) - 1.0) * 100.0, (float(br["th"]) - 1.0) * 100.0], 14, CYAN, 210.0)
        if i < done:
            _label(h, "DONE", 16, GREEN, 420.0)
        elif i == done:
            var why := RESEARCH.blocked(state, lab)
            if why != "":
                _label(h, why, 14, AMBER, 420.0)
            else:
                _meter(h, 99.0 * float(state["points"]) / float(br["cost"]), 0.0, 200.0)
                var rate := float(world.call("research_rate"))
                _label(h, "%.0f of %.0f points%s" % [float(state["points"]), float(br["cost"]), "  •  about %d days" % int(ceil((float(br["cost"]) - float(state["points"])) / rate)) if rate > 0.0 else "  •  hire silicon engineers"], 14, INK, 330.0)
        else:
            _label(h, "%.0f points  •  needs Lv%d" % [float(br["cost"]), int(br["lab"])], 14, DIM, 420.0)
    _label(body, "PICK A RESEARCH LEAD", 16, GREEN)
    var staff: Array = ((world.call("_fr_company", "player") as Dictionary).get("staff", []) as Array).duplicate()
    staff.sort_custom(func(p, q) -> bool: return int(p["attrs"]["research"]) > int(q["attrs"]["research"]))
    var line := HBoxContainer.new()
    line.add_theme_constant_override("separation", 8)
    body.add_child(line)
    for e in staff.slice(0, 5):
        var btn := _button(line, "%s  •  %d" % [String(e["name"]), int(e["attrs"]["research"])], _pick_lead.bind(int(e["id"])), 256.0)
        btn.disabled = not lead.is_empty() and int(e["id"]) == int(lead["id"])

func _pick_lead(id: int) -> void:
    var msg := String(world.call("research_set_lead", id))
    refresh()
    status.text = msg

# -- PEOPLE ---------------------------------------------------------------------------------

func set_group(g: String) -> void:
    group = g
    person = ""
    refresh()

func set_person(id: String) -> void:
    person = id
    refresh()

## Follow a "knows" button to that person's own report.
func jump_to(id: String) -> void:
    open("people", id)

func _build_people() -> void:
    var all: Array = world.call("scouting_people")
    var x := 0.0
    for g in GROUPS:
        var count := all.filter(func(r: Dictionary) -> bool: return String(r["group"]) == g).size()
        if count == 0:
            continue
        var b := _button(people_box, "%s  %d" % [g, count], set_group.bind(g), 0.0)
        b.add_theme_font_size_override("font_size", 12)
        b.toggle_mode = true
        b.button_pressed = g == group
        b.position = Vector2(x, 0.0)
        b.size = Vector2(162.0, 32.0)
        x += 170.0
    var rows := all.filter(func(r: Dictionary) -> bool: return String(r["group"]) == group)
    if person == "" and not rows.is_empty():
        person = String(rows[0]["id"])
    var ls := _scroll(people_box, Rect2(0.0, 44.0, 470.0, 646.0))
    list = _column(ls, 452.0)
    for r in rows:
        var b := _button(list, "%s\n%s%s" % [String(r["name"]), String(r["role"]), ("  •  " + String(r["org"])) if String(r["org"]) != "" else ""], set_person.bind(String(r["id"])), 452.0)
        b.custom_minimum_size.y = 46.0
        b.add_theme_font_size_override("font_size", 13)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        b.clip_text = true
        b.icon = _face(String(r["id"]))
        b.add_theme_constant_override("h_separation", 10)
        b.toggle_mode = true
        b.button_pressed = String(r["id"]) == person
        if String(r["id"]) == person:
            ls.ensure_control_visible.call_deferred(b)
    var frame := Panel.new()
    frame.position = Vector2(484.0, 44.0)
    frame.size = Vector2(880.0, 646.0)
    frame.set_meta("neon_skip", true)
    frame.add_theme_stylebox_override("panel", _box(Color(0.05, 0.065, 0.08), AMBER))
    people_box.add_child(frame)
    var rep: Dictionary = world.call("scouting_report", person)
    var cs := _scroll(frame, Rect2(20.0, 14.0, 850.0, 618.0))
    card = _column(cs, 830.0)
    card.add_theme_constant_override("separation", 9)
    if rep.is_empty():
        _label(card, "They have moved on. Pick someone else.", 16, DIM)
        return
    var accent: Color = world.call("scouting_accent", person)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 18)
    card.add_child(head)
    var pic := PortraitFrame.new()
    pic.name = "ScoutPortrait"
    pic.custom_minimum_size = Vector2(150.0, 172.0)
    head.add_child(pic)
    pic.call("show_person", world.call("scouting_portrait", person, int(rep["cast"])), accent, String(rep["name"]))
    var who := _column(head, 650.0)
    _label(who, "SCOUTING REPORT", 13, AMBER)
    _label(who, String(rep["name"]), 28, INK)
    _label(who, "%s%s" % [String(rep["role"]), ("  •  " + String(rep["org"])) if String(rep["org"]) != "" else ""], 15, accent.lightened(0.25))
    if rep.has("from"):
        _label(who, "From:  %s" % String(rep["from"]), 14, DIM, 640.0)
    if String(rep["quote"]) != "":
        _label(who, "\u201c%s\u201d" % String(rep["quote"]), 16, GREEN, 640.0)
    # Ratings on the left, the short file on the right.
    var lines: Array = (rep["lines"] as Array).duplicate()
    var split := HBoxContainer.new()
    split.add_theme_constant_override("separation", 26)
    card.add_child(split)
    var stats := _column(split, 360.0)
    for r in rep["ratings"]:
        var h := HBoxContainer.new()
        h.add_theme_constant_override("separation", 10)
        stats.add_child(h)
        _label(h, String(r[0]), 14, DIM, 168.0)
        _meter(h, float(r[1]), 0.0, 146.0)
        _label(h, str(int(r[1])), 15, INK)
    var notes := _column(split, 430.0)
    var opening := ""
    if rep.has("story"):
        # The first line of the file opens the background below. Yours stays
        # in the notes: it is about the company, not your past.
        opening = String(lines.pop_front()) + " " if person != "you" else ""
    for l in lines:
        var bullet := HBoxContainer.new()
        bullet.add_theme_constant_override("separation", 8)
        notes.add_child(bullet)
        _label(bullet, "•", 14, accent.lightened(0.25)).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
        _label(bullet, String(l), 14, INK, 406.0)
    if not rep.has("story"):
        return
    _rule(accent)
    _label(card, "BACKGROUND", 13, AMBER)
    _label(card, opening + String(rep["story"]), 15, INK, 820.0)
    var goal := HBoxContainer.new()
    goal.add_theme_constant_override("separation", 10)
    card.add_child(goal)
    _label(goal, "WANTS", 13, AMBER, 60.0)
    _label(goal, String(rep["wants"]), 15, CYAN, 740.0)
    if (rep["ties"] as Array).is_empty():
        return
    _label(card, "KNOWS", 13, AMBER)
    for tie in rep["ties"]:
        var t := HBoxContainer.new()
        t.add_theme_constant_override("separation", 12)
        card.add_child(t)
        var go := _button(t, String(tie[1]), jump_to.bind(String(tie[0])), 210.0)
        go.custom_minimum_size.y = 30.0
        go.add_theme_font_size_override("font_size", 13)
        go.tooltip_text = "Open the report on %s" % String(tie[1])
        var how := _label(t, String(tie[2]), 14, INK, 590.0)
        how.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _rule(color: Color) -> void:
    var line := ColorRect.new()
    line.custom_minimum_size = Vector2(820.0, 1.0)
    line.color = Color(color.r, color.g, color.b, 0.4)
    card.add_child(line)

var _faces: Dictionary = {}

## A small face for the list, scaled once with a smooth filter.
func _face(id: String) -> Texture2D:
    var tex: Texture2D = world.call("scouting_portrait", id, int(world.call("scouting_cast", id)))
    if tex == null:
        return null
    if not _faces.has(tex):
        var image := tex.get_image()
        if image.is_compressed():
            image.decompress()
        image.convert(Image.FORMAT_RGBA8)
        var s := 36.0 / float(image.get_height())
        image.resize(int(float(image.get_width()) * s), 36, Image.INTERPOLATE_LANCZOS)
        # On a tile in their colour, so dark hair shows on the black button.
        var tile := Image.create(36, 38, false, Image.FORMAT_RGBA8)
        tile.fill((world.call("scouting_accent", id) as Color).darkened(0.62))
        tile.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i((36 - image.get_width()) / 2, 2))
        _faces[tex] = ImageTexture.create_from_image(tile)
    return _faces[tex]
