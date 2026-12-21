extends CanvasLayer
## v0.223 The HASHWIRE desk (I): every headline sorted by category, your
## company name (rename at any time, with a live read on how it will land),
## and every name change on the map.

const BRAND = preload("res://systems/brand_names.gd")
const GREEN := Color("64ff8c")
const RED := Color("ff5a5a")
const AMBER := Color("ffb347")
const DIM := Color("8a96a0")
const INK := Color("e8eef2")
const PINK := Color("e98bff")
const LOGO = preload("res://systems/logo_art.gd")
const LEGACY = preload("res://systems/legacy.gd")

## A clickable logo tile (or the big lockup when click is empty).
class LogoView extends Control:
    var id := 0
    var p := Color.WHITE
    var q := Color.BLACK
    var company := ""
    var caption := ""
    var selected := false
    var current := false
    var click: Callable

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP if click.is_valid() else Control.MOUSE_FILTER_IGNORE
        if click.is_valid():
            mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

    func _gui_input(event: InputEvent) -> void:
        if click.is_valid() and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
            click.call()
            accept_event()

    func _draw() -> void:
        var r := Rect2(Vector2.ZERO, size)
        draw_rect(r, Color(0.06, 0.08, 0.1))
        if selected:
            draw_rect(r.grow(-1.0), Color("ffb347"), false, 3.0)
        elif current:
            draw_rect(r.grow(-1.0), Color("64ff8c"), false, 2.0)
        var cap_h := 20.0 if caption != "" else 0.0
        var half := minf(size.x, size.y - cap_h) * 0.34
        LOGO.draw(self, Vector2(size.x * 0.5, (size.y - cap_h) * 0.5 + 2.0), half, id, p, q, company)
        if caption != "":
            draw_string(ThemeDB.fallback_font, Vector2(0.0, size.y - 7.0), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color("ffb347") if selected else Color("8a96a0"))

## A two-color palette swatch.
class Swatch extends Control:
    var p := Color.WHITE
    var q := Color.BLACK
    var selected := false
    var click: Callable

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP
        mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
            click.call()
            accept_event()

    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), q)
        draw_rect(Rect2(Vector2(4, 4), Vector2(size.x - 8.0, size.y * 0.55)), p)
        draw_rect(Rect2(Vector2.ZERO, size), Color("ffb347") if selected else Color(0.3, 0.35, 0.4), false, 3.0 if selected else 1.0)

var world: Node
var panel: Panel
var summary: Label
var status: Label
var body: VBoxContainer
var scroll: ScrollContainer
var tab := "news"
var cat := "ALL"
var tab_buttons: Dictionary = {}
var name_edit: LineEdit
var preview_box: VBoxContainer
var draft := ""
var sel_logo := -1
var sel_pal := -1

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
    box.border_color = Color("6ff0a8")
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := _label(panel, Vector2(22.0, 12.0), Vector2(600.0, 34.0), 26, Color("ff9f43"))
    title.text = "HASHWIRE"
    summary = _label(panel, Vector2(22.0, 48.0), Vector2(1200.0, 24.0), 16, Color("7fe3ff"))
    var x := 22.0
    for t in [["news", "HEADLINES"], ["brand", "BRAND & LOGO"], ["name", "YOUR NAME"], ["names", "NAME CHANGES"]]:
        var b := _button(panel, String(t[1]), Vector2(x, 80.0), Vector2(170.0, 32.0), set_tab.bind(String(t[0])))
        b.toggle_mode = true
        tab_buttons[String(t[0])] = b
        x += 178.0
    _button(panel, "CLOSE  [I]", Vector2(1236.0, 12.0), Vector2(150.0, 34.0), close)
    scroll = ScrollContainer.new()
    scroll.position = Vector2(22.0, 124.0)
    scroll.size = Vector2(1364.0, 680.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    body = VBoxContainer.new()
    body.custom_minimum_size = Vector2(1340.0, 0.0)
    body.add_theme_constant_override("separation", 6)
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

func _row(height: float, parent: Control = null) -> HBoxContainer:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(1340.0, height)
    p.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.06, 0.08, 0.1)
    box.set_corner_radius_all(6)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 6
    box.content_margin_bottom = 6
    p.add_theme_stylebox_override("panel", box)
    (parent if parent != null else body).add_child(p)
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

## A colored category tag.
func _chip(parent: Control, text: String, color: Color, width: float = 100.0) -> void:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(width, 24.0)
    p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    p.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(color, 0.18)
    box.border_color = color
    box.set_border_width_all(1)
    box.set_corner_radius_all(4)
    p.add_theme_stylebox_override("panel", box)
    parent.add_child(p)
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", 12)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    p.add_child(l)

func _act(parent: Control, text: String, enabled: bool, action: Callable, width: float = 150.0) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(width, 36.0)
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

func open(start_tab: String = "", start_cat: String = "") -> void:
    if start_tab != "":
        tab = start_tab
    if start_cat != "":
        cat = start_cat
    visible = true
    status.text = ""
    draft = ""
    sel_logo = -1
    sel_pal = -1
    refresh()

func close() -> void:
    if is_instance_valid(name_edit) and name_edit.has_focus():
        name_edit.release_focus()
    visible = false

func set_tab(id: String) -> void:
    tab = id
    refresh()

func set_cat(c: String) -> void:
    cat = c
    refresh()

func _input(event: InputEvent) -> void:
    if not visible or not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
        return
    var k := event as InputEventKey
    var typing := is_instance_valid(name_edit) and name_edit.has_focus()
    if k.keycode == KEY_ESCAPE:
        if typing:
            name_edit.release_focus()
        else:
            close()
        get_viewport().set_input_as_handled()
    elif k.keycode == KEY_I and not typing:
        close()
        get_viewport().set_input_as_handled()
    elif k.keycode == KEY_TAB and not typing:
        var order := ["news", "brand", "name", "names"]
        set_tab(String(order[(order.find(tab) + 1) % order.size()]))
        get_viewport().set_input_as_handled()

func _day(d: float) -> String:
    return String(world.call("rgn_date_text", d))

func _money(v: float) -> String:
    return String(world.call("_rgn_money", v))

func refresh() -> void:
    if world == null or not visible:
        return
    for id in tab_buttons.keys():
        (tab_buttons[id] as Button).button_pressed = id == tab
    for c in body.get_children():
        c.queue_free()
    name_edit = null
    preview_box = null
    var counts: Dictionary = world.call("wire_counts")
    var renames := (world.call("name_log") as Array).size()
    summary.text = "%s  •  %d headlines on file  •  %d name changes on the map" % [String(world.get("player")["name"]), int(counts["ALL"]), renames]
    match tab:
        "news": _build_news(counts)
        "brand": _build_brand()
        "name": _build_name()
        "names": _build_names()

# --- HEADLINES ----------------------------------------------------------------------

func _build_news(counts: Dictionary) -> void:
    var chips := HBoxContainer.new()
    chips.add_theme_constant_override("separation", 8)
    body.add_child(chips)
    for c in ["ALL"] + BRAND.CATEGORIES:
        var b := Button.new()
        b.text = "%s  %d" % [c, int(counts.get(c, 0))]
        b.custom_minimum_size = Vector2(150.0, 32.0)
        b.toggle_mode = true
        b.button_pressed = c == cat
        b.focus_mode = Control.FOCUS_NONE
        if c != "ALL":
            b.add_theme_color_override("font_color", BRAND.CATEGORY_COLORS[c])
        b.pressed.connect(set_cat.bind(String(c)))
        chips.add_child(b)
    var items: Array = world.call("wire", cat)
    if items.is_empty():
        _text(body, "Nothing on the wire in %s yet." % cat, 1300.0, 16, DIM)
        return
    for raw in items:
        var e: Dictionary = raw
        var c := String(e.get("cat", BRAND.categorize(String(e["text"]))))
        var row := _row(38.0)
        _text(row, _day(float(e.get("day", 0.0))) if e.has("day") else "turn %d" % int(e.get("turn", 0)), 150.0, 13, DIM)
        _chip(row, c, BRAND.CATEGORY_COLORS.get(c, INK))
        var who := int(world.call("headline_owner", String(e["text"])))
        _logo_view(row, who, Vector2(30.0, 30.0))
        _text(row, String(e["text"]), 990.0, 15, INK)

# --- YOUR NAME ----------------------------------------------------------------------

func _build_name() -> void:
    var p: Dictionary = world.get("player")
    _heading("YOUR COMPANY NAME", AMBER)
    _text(body, "Rename at any time. It costs %s in filings plus %s a claimed site for new signs (%s for you now). Investors, your staff and your rivals all react to the name you pick, and a name too close to a rival's draws a trademark claim." % [
        _money(BRAND.RENAME_BASE), _money(BRAND.RENAME_PER_SITE), _money(float(world.call("brand_cost")))], 1320.0, 14, DIM)
    var row := _row(56.0)
    _text(row, "NOW:  %s" % String(p["name"]), 400.0, 20, GREEN)
    name_edit = LineEdit.new()
    name_edit.custom_minimum_size = Vector2(420.0, 40.0)
    name_edit.placeholder_text = "Type a new name"
    name_edit.max_length = BRAND.MAX_LEN
    name_edit.text = draft
    name_edit.add_theme_font_size_override("font_size", 18)
    name_edit.text_changed.connect(_on_draft)
    name_edit.text_submitted.connect(func(_t: String) -> void: _rename())
    row.add_child(name_edit)
    _act(row, "RENAME", true, _rename, 160.0)
    preview_box = VBoxContainer.new()
    preview_box.add_theme_constant_override("separation", 4)
    body.add_child(preview_box)
    _fill_preview()
    # A live trademark claim.
    var d: Dictionary = (world.call("brand_state") as Dictionary).get("dispute", {})
    if not d.is_empty():
        var drow := _row(56.0)
        _text(drow, "TRADEMARK CLAIM: %s says %s copies their name. Settle for %s, or rename to something else by %s. If you do neither, a court fines you %s and puts you back to %s." % [
            String(d["name"]), String(p["name"]), _money(float(d["settle"])), _day(float(d["deadline"])), _money(float(d["settle"]) * BRAND.DISPUTE_FINE_MULT), String(d["revert"])], 1000.0, 14, RED)
        _act(drow, "SETTLE  %s" % _money(float(d["settle"])), float(p["cash"]) >= float(d["settle"]), func() -> void: _do(world.call("brand_settle")), 200.0)
    var mood: float = world.call("brand_sentiment")
    if absf(mood - 1.0) > 0.0005:
        _text(body, "The market on your last rename: share price %+.1f%% from the name alone. It fades over the next few months." % ((mood - 1.0) * 100.0), 1320.0, 15, GREEN if mood >= 1.0 else RED)
    var former: Array = world.call("former_names", "p")
    if not former.is_empty():
        _heading("YOUR FORMER NAMES")
        for raw in world.call("name_log"):
            var e: Dictionary = raw
            if String(e["who"]) == "p":
                _text(body, "%s   %s  ->  %s   (%s)" % [_day(float(e["day"])), String(e["old"]), String(e["new"]), String(e["why"])], 1320.0, 14, INK)

func _on_draft(t: String) -> void:
    draft = t
    _fill_preview()

func _fill_preview() -> void:
    if preview_box == null:
        return
    for c in preview_box.get_children():
        c.queue_free()
    if draft.strip_edges() == "":
        _text(preview_box, "Type a name to see how it will land.", 1320.0, 14, DIM)
        return
    var q: Dictionary = world.call("brand_preview", draft)
    if String(q["why"]) != "" and not bool(q["ok"]):
        _text(preview_box, String(q["why"]), 1320.0, 15, RED)
        if String(q["name"]).length() < BRAND.MIN_LEN or String(q["why"]).contains("already"):
            return
    var score := int(q["score"])
    var col := GREEN if score >= 2 else (AMBER if score >= 0 else RED)
    _text(preview_box, "\"%s\"  •  name score %+d  •  share price %+.1f%% on the news%s  •  staff morale %+.0f  •  cost %s" % [String(q["name"]), score,
        float(q["price_move"]) * 100.0, " (then a sag)" if bool(q["hype"]) else "", float(q["morale"]), _money(float(q["cost"]))], 1320.0, 16, col)
    for n in q["notes"]:
        _text(preview_box, "    " + String(n), 1320.0, 14, RED if String(n).begins_with("!!") or String(n).begins_with("-") else INK)
    _text(preview_box, "    Brand reputation %.0f -> %.0f: people have to learn the new name." % [float(q["rep_now"]), float(q["rep_after"])], 1320.0, 14, AMBER)
    if int(q["similar_idx"]) >= 0:
        _text(preview_box, "    %s will sue: settle for about %s or rename within %d days." % [String(q["similar_name"]), _money(float(q["dispute_cost"])), int(BRAND.DISPUTE_DAYS)], 1320.0, 14, RED)

func _rename() -> void:
    var r := String(world.call("brand_rename", draft))
    if r.begins_with("RENAMED"):
        draft = ""
    _do(r)

func _do(result: Variant) -> void:
    status.text = String(result)
    var ok := String(result).begins_with("RENAMED") or String(result).begins_with("SETTLED")
    status.add_theme_color_override("font_color", AMBER if ok else RED)
    refresh()

# --- NAME CHANGES -------------------------------------------------------------------

func _build_names() -> void:
    _heading("EVERY COMPANY ON THE MAP", AMBER)
    var rivals: Array = world.get("rivals")
    var p: Dictionary = world.get("player")
    var row := _row(40.0)
    _text(row, String(p["name"]) + "  (YOU)", 360.0, 16, GREEN)
    var former: Array = world.call("former_names", "p")
    _text(row, "formerly " + ", ".join(former) if not former.is_empty() else "original name", 900.0, 14, DIM)
    for i in range(rivals.size()):
        var r: Dictionary = rivals[i]
        var gone := bool(r.get("merged", false)) or int(r.get("acquired_by", -1)) >= 0
        var rr := _row(40.0)
        _text(rr, String(r["name"]) + ("  (gone)" if gone else ""), 360.0, 16, DIM if gone else Color(world.call("company_color", i)))
        var f: Array = world.call("former_names", "r%d" % i)
        _text(rr, "formerly " + ", ".join(f) if not f.is_empty() else "original name", 900.0, 14, PINK if not f.is_empty() else DIM)
    _heading("NAME CHANGES, NEWEST FIRST", AMBER)
    var log: Array = world.call("name_log")
    if log.is_empty():
        _text(body, "Nobody has changed their name yet.", 1300.0, 15, DIM)
    for raw in log:
        var e: Dictionary = raw
        var lr := _row(36.0)
        _text(lr, _day(float(e["day"])), 150.0, 13, DIM)
        _chip(lr, "YOU" if String(e["who"]) == "p" else "RIVAL", GREEN if String(e["who"]) == "p" else PINK, 80.0)
        _text(lr, "%s  ->  %s" % [String(e["old"]), String(e["new"])], 600.0, 15, INK)
        _text(lr, String(e["why"]), 420.0, 14, DIM)

# --- BRAND & LOGO -------------------------------------------------------------------

func _logo_view(parent: Control, who: int, size: Vector2) -> void:
    var v := LogoView.new()
    v.custom_minimum_size = size
    v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    if who != -99:
        var lg: Dictionary = world.call("company_logo", who)
        v.id = int(lg["id"])
        v.p = lg["p"]
        v.q = lg["q"]
        v.company = String(world.get("player")["name"]) if who < 0 else String((world.get("rivals")[who] as Dictionary)["name"])
    else:
        v.visible = true
        v.modulate = Color(1, 1, 1, 0)
    parent.add_child(v)

func _build_brand() -> void:
    var p: Dictionary = world.get("player")
    var cur_logo := int(world.call("brand_logo"))
    var cur_pal := int(world.call("brand_palette"))
    if sel_logo < 0:
        sel_logo = cur_logo
    if sel_pal < 0:
        sel_pal = cur_pal
    var pal: Array = LOGO.PALETTES[sel_pal]
    # The lockup: the selected logo with your name, and your reputation.
    var top := _row(150.0)
    var big := LogoView.new()
    big.custom_minimum_size = Vector2(130.0, 130.0)
    big.id = sel_logo
    big.p = pal[1]
    big.q = pal[2]
    big.company = String(p["name"])
    top.add_child(big)
    var info := VBoxContainer.new()
    info.custom_minimum_size = Vector2(560.0, 0.0)
    top.add_child(info)
    _text(info, String(p["name"]), 560.0, 26, pal[1] if sel_pal != 12 else Color("7fe3ff"))
    _text(info, "%s in %s%s" % [String(LOGO.NAMES[sel_logo]), String(pal[0]), "  (current)" if sel_logo == cur_logo and sel_pal == cur_pal else "  (preview)"], 560.0, 15, DIM)
    var rep: float = world.call("brand_rep")
    _text(info, "BRAND REPUTATION  %.0f / 100  •  %s" % [rep, String(world.call("brand_rep_tier"))], 560.0, 17, GREEN)
    var bar := ColorRect.new()
    bar.color = Color(0.12, 0.16, 0.2)
    bar.custom_minimum_size = Vector2(520.0, 14.0)
    bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    info.add_child(bar)
    var fill := ColorRect.new()
    fill.color = GREEN
    fill.size = Vector2(520.0 * clampf(rep / 100.0, 0.0, 1.0), 14.0)
    bar.add_child(fill)
    var o: Dictionary = world.call("brand_rep_outlook")
    var right := VBoxContainer.new()
    right.custom_minimum_size = Vector2(560.0, 0.0)
    top.add_child(right)
    _text(right, "Reputation builds every month with your standing (%s; %+.0f next month). It's worth +%.1f%% on your market cap now (up to +5%%), and new hires ask %.1f%% less (up to 8%%). A rename keeps 75%% of it, a new logo 85%%. A palette change is free." % [
        String(o["why"]), float(o["delta"]), rep * 0.05, rep * 0.08], 560.0, 14, DIM)
    var cost: float = world.call("logo_change_cost")
    var change_logo := sel_logo != cur_logo
    var label := "KEEP CURRENT" if not change_logo and sel_pal == cur_pal else ("APPLY COLORS  (free)" if not change_logo else "ADOPT LOGO  %s" % _money(cost))
    var apply := _act(right, label, change_logo or sel_pal != cur_pal, func() -> void: _do_logo(), 300.0)
    apply.disabled = not (change_logo or sel_pal != cur_pal) or (change_logo and float(p["cash"]) < cost)
    if change_logo:
        _text(right, "Reputation %.0f -> %.0f while people learn the new mark." % [rep, rep * float(world.get("LOGO_CHANGE_KEEP"))], 560.0, 13, AMBER)
    # Palettes.
    _heading("COLORS", AMBER)
    var sw_row := HBoxContainer.new()
    sw_row.add_theme_constant_override("separation", 8)
    body.add_child(sw_row)
    for i in range(LOGO.PALETTES.size()):
        var sw := Swatch.new()
        sw.custom_minimum_size = Vector2(58.0, 40.0)
        sw.p = (LOGO.PALETTES[i] as Array)[1]
        sw.q = (LOGO.PALETTES[i] as Array)[2]
        sw.selected = i == sel_pal
        sw.tooltip_text = String((LOGO.PALETTES[i] as Array)[0])
        # v0.225 Legacy palettes wait on a milestone.
        if not bool(world.call("legacy_unlocked", LOGO.palette_unlock(i))):
            sw.modulate = Color(1, 1, 1, 0.25)
            sw.tooltip_text += "  (LOCKED: earn %s)" % String(LEGACY.source_of(LOGO.palette_unlock(i)).get("name", ""))
        sw.click = _pick_pal.bind(i)
        sw_row.add_child(sw)
    # Every logo.
    _heading("%d LOGOS  •  click one to preview it" % LOGO.COUNT, AMBER)
    var grid := GridContainer.new()
    grid.columns = 8
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    body.add_child(grid)
    for i in range(LOGO.COUNT):
        var t := LogoView.new()
        t.custom_minimum_size = Vector2(160.0, 118.0)
        t.id = i
        t.p = pal[1]
        t.q = pal[2]
        t.company = String(p["name"])
        t.caption = String(LOGO.NAMES[i])
        if not bool(world.call("legacy_unlocked", LOGO.logo_unlock(i))):
            t.caption = "LOCKED: " + String(LEGACY.source_of(LOGO.logo_unlock(i)).get("name", ""))
            t.modulate = Color(1, 1, 1, 0.3)
        t.selected = i == sel_logo
        t.current = i == cur_logo
        t.click = _pick_logo.bind(i)
        grid.add_child(t)

func _pick_logo(i: int) -> void:
    sel_logo = i
    refresh()

func _pick_pal(i: int) -> void:
    sel_pal = i
    refresh()

func _do_logo() -> void:
    var r := String(world.call("brand_set_logo", sel_logo, sel_pal))
    status.text = r
    status.add_theme_color_override("font_color", AMBER if r.begins_with("NEW") else RED)
    sel_logo = -1
    sel_pal = -1
    refresh()
