extends CanvasLayer
## v0.218 The shop catalog: every item you can buy, by category, as a grid of
## picture cards, with a large detailed picture, the specs and the buy
## buttons for the one you pick. Opens with B or MENU > SHOP CATALOG, in HQ
## City and on the region maps. The world supplies the entries
## (world_v165.gd shop_entries) and runs the purchases (shop_buy).

const CatalogArt = preload("res://scripts/catalog_art.gd")
const Data = preload("res://systems/shop_catalog_data.gd")
const VehicleArt = preload("res://scripts/vehicle_art.gd")

const PANEL_POS := Vector2(16.0, 14.0)
const PANEL_SIZE := Vector2(1408.0, 872.0)
const GRID_COLUMNS := 3
const CARD_SIZE := Vector2(232.0, 212.0)

## The picture: a showroom backdrop and the item, or a vehicle, which
## VehicleArt draws with its own transform, so it sits on a scaled node.
class Pic extends Control:
    const Art = preload("res://scripts/catalog_art.gd")
    const VArt = preload("res://scripts/vehicle_art.gd")
    var entry: Dictionary = {}
    var accent := Color("64ff8c")
    var animate := false
    var t := 0.0
    var ride: VehicleNode

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        clip_contents = true

    func set_entry(e: Dictionary, col: Color) -> void:
        entry = e
        accent = col
        if String(e.get("kind", "")) == "vehicle":
            if ride == null:
                ride = VehicleNode.new()
                add_child(ride)
            ride.kind = String(e["id"])
            ride.col = e.get("color", Color.WHITE)
            ride.visible = true
        elif ride != null:
            ride.visible = false
        _fit_ride()
        queue_redraw()

    func _notification(what: int) -> void:
        if what == NOTIFICATION_RESIZED:
            _fit_ride()

    func _fit_ride() -> void:
        if ride == null:
            return
        var k := minf(size.x / 260.0, size.y / 150.0) * 1.05
        ride.scale = Vector2(k, k)
        ride.position = Vector2(size.x * 0.5, size.y * 0.9)
        ride.queue_redraw()

    func _process(delta: float) -> void:
        if animate and is_visible_in_tree():
            t += delta
            queue_redraw()
            if ride != null and ride.visible:
                ride.t = t
                ride.queue_redraw()

    func _draw() -> void:
        var r := Rect2(Vector2.ZERO, size)
        # Showroom: a lit back wall fading into the floor, a spotlight pool.
        var bands := 12
        for i in range(bands):
            var k := float(i) / float(bands)
            var col := Color("1c2228").lerp(Color("0b0e11"), k)
            col = col.lerp(accent.darkened(0.75), 0.18 * (1.0 - k))
            draw_rect(Rect2(0.0, size.y * k, size.x, size.y / float(bands) + 1.0), col)
        var floor_y := size.y * 0.72
        draw_rect(Rect2(0.0, floor_y, size.x, size.y - floor_y), Color(0, 0, 0, 0.25))
        for i in range(9):
            var x := size.x * (float(i) + 0.5) / 9.0
            draw_line(Vector2(x, floor_y), Vector2(size.x * 0.5 + (x - size.x * 0.5) * 1.8, size.y), Color(1, 1, 1, 0.035), 1.0)
        draw_line(Vector2(0.0, floor_y), Vector2(size.x, floor_y), Color(accent, 0.18), 1.0)
        var spot := PackedVector2Array()
        for i in range(32):
            var a := TAU * float(i) / 32.0
            spot.append(Vector2(size.x * 0.5 + cos(a) * size.x * 0.4, size.y * 0.86 + sin(a) * size.y * 0.09))
        draw_colored_polygon(spot, Color(accent, 0.08))
        if String(entry.get("kind", "")) != "vehicle" and not entry.is_empty():
            var pad := Vector2(size.x * 0.06, size.y * 0.06)
            Art.draw_item(self, Rect2(pad, size - pad * 2.0), entry, t)
        draw_rect(r, Color(accent, 0.35), false, 1.0)

class VehicleNode extends Node2D:
    const VArt = preload("res://scripts/vehicle_art.gd")
    var kind := ""
    var col := Color.WHITE
    var t := 0.0
    func _draw() -> void:
        VArt.draw_ride(self, Vector2.ZERO, kind, "right", col, t, false, null)

## One card in the grid: the picture, name, price and an owned badge.
class Card extends Button:
    var entry: Dictionary = {}
    var key := ""
    var pic: Pic
    var name_label: Label
    var price_label: Label
    var tag_label: Label
    var badge: Label
    var accent := Color("64ff8c")
    var selected := false

    func setup(e: Dictionary, col: Color, money: String) -> void:
        entry = e
        key = String(e["key"])
        accent = col
        set_meta("neon_skip", true)
        custom_minimum_size = Vector2(232.0, 212.0)
        focus_mode = Control.FOCUS_NONE
        pic = Pic.new()
        pic.position = Vector2(8.0, 8.0)
        pic.size = Vector2(216.0, 124.0)
        add_child(pic)
        pic.set_entry(e, col)
        name_label = _label(Vector2(10.0, 136.0), Vector2(212.0, 22.0), 15, Color("eef1f3"))
        name_label.text = String(e["name"])
        name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        tag_label = _label(Vector2(10.0, 158.0), Vector2(212.0, 18.0), 12, Color("9aa6b0"))
        tag_label.text = String(e.get("tag", ""))
        tag_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        price_label = _label(Vector2(10.0, 180.0), Vector2(150.0, 24.0), 17, col)
        price_label.text = money
        badge = _label(Vector2(130.0, 182.0), Vector2(92.0, 20.0), 12, Color("0b0e11"))
        badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        var owned := int(e.get("owned_count", 0))
        if String(e.get("lock", "")) != "":
            badge.text = "LOCKED"
            badge.add_theme_color_override("font_color", Color("ff8a80"))
        elif owned > 0:
            badge.text = ("OWNED" if String(e["kind"]) == "vehicle" else "OWNED %d" % owned)
            badge.add_theme_color_override("font_color", Color("64ff8c"))
        else:
            badge.text = ""
        _restyle()

    func _label(pos: Vector2, sz: Vector2, font: int, col: Color) -> Label:
        var l := Label.new()
        l.position = pos
        l.size = sz
        l.clip_text = true
        l.mouse_filter = Control.MOUSE_FILTER_IGNORE
        l.add_theme_font_size_override("font_size", font)
        l.add_theme_color_override("font_color", col)
        l.set_meta("neon_skip", true)
        add_child(l)
        return l

    func set_selected(on: bool) -> void:
        selected = on
        pic.animate = on
        _restyle()

    func _restyle() -> void:
        for state in ["normal", "hover", "pressed", "focus"]:
            var box := StyleBoxFlat.new()
            box.bg_color = Color("161b20") if state == "normal" else Color("1d242b")
            if selected:
                box.bg_color = Color("1f2a24").lerp(accent.darkened(0.7), 0.4)
            box.border_color = accent if selected else (accent.darkened(0.3) if state == "hover" else Color("2d353d"))
            box.set_border_width_all(3 if selected else 1)
            box.set_corner_radius_all(6)
            add_theme_stylebox_override(state, box)

var world: Node
var panel: Panel
var title: Label
var cash_label: Label
var cat_box: VBoxContainer
var cat_buttons: Dictionary = {}
var sort_button: Button
var count_label: Label
var scroll: ScrollContainer
var grid: GridContainer
var detail_pic: Pic
var d_name: Label
var d_cat: Label
var d_price: Label
var d_specs: GridContainer
var d_desc: Label
var d_owned: Label
var d_lock: Label
var d_actions: HFlowContainer
var status: Label

var category := "ALL"
var sort_mode := "price_up"
var selected_key := ""
var entries: Array = []
var shown: Array = []
var cards: Array = []

func _init(world_node: Node) -> void:
    world = world_node
    layer = 62
    panel = Panel.new()
    panel.position = PANEL_POS
    panel.size = PANEL_SIZE
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.03, 0.04, 0.05, 0.97)
    box.border_color = Color("64ff8c")
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    title = _label(panel, Vector2(22.0, 12.0), Vector2(600.0, 34.0), 26, Color("ff9f43"))
    title.text = "SHOP CATALOG"
    var hint := _label(panel, Vector2(250.0, 20.0), Vector2(640.0, 22.0), 13, Color("8a96a0"))
    hint.text = "Click a card to see it up close.  Arrows move, Tab changes category, Esc closes."
    cash_label = _label(panel, Vector2(900.0, 14.0), Vector2(488.0, 30.0), 20, Color("64ff8c"))
    cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    # Categories down the left.
    cat_box = VBoxContainer.new()
    cat_box.position = Vector2(16.0, 60.0)
    cat_box.size = Vector2(176.0, 780.0)
    cat_box.add_theme_constant_override("separation", 6)
    panel.add_child(cat_box)
    for row in Data.CATEGORIES:
        var b := Button.new()
        b.toggle_mode = true
        b.set_meta("neon_skip", true)
        b.focus_mode = Control.FOCUS_NONE
        b.custom_minimum_size = Vector2(176.0, 50.0)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        b.add_theme_font_size_override("font_size", 15)
        b.pressed.connect(set_category.bind(String(row[0])))
        _style_cat(b, row[2], false)
        cat_box.add_child(b)
        cat_buttons[String(row[0])] = b
    # Sort and count above the grid.
    sort_button = Button.new()
    sort_button.position = Vector2(208.0, 58.0)
    sort_button.size = Vector2(170.0, 34.0)
    sort_button.focus_mode = Control.FOCUS_NONE
    sort_button.pressed.connect(cycle_sort)
    panel.add_child(sort_button)
    count_label = _label(panel, Vector2(392.0, 64.0), Vector2(540.0, 24.0), 14, Color("9aa6b0"))
    scroll = ScrollContainer.new()
    scroll.position = Vector2(206.0, 100.0)
    scroll.size = Vector2(746.0, 756.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    grid = GridContainer.new()
    grid.columns = GRID_COLUMNS
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 10)
    scroll.add_child(grid)
    # The detail pane on the right.
    var dx := 964.0
    var dw := 428.0
    detail_pic = Pic.new()
    detail_pic.position = Vector2(dx, 58.0)
    detail_pic.size = Vector2(dw, 300.0)
    detail_pic.animate = true
    panel.add_child(detail_pic)
    d_name = _label(panel, Vector2(dx, 364.0), Vector2(dw, 30.0), 22, Color("eef1f3"))
    d_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    d_cat = _label(panel, Vector2(dx, 396.0), Vector2(dw * 0.5, 22.0), 13, Color("9aa6b0"))
    d_price = _label(panel, Vector2(dx + dw * 0.4, 392.0), Vector2(dw * 0.6, 28.0), 22, Color("64ff8c"))
    d_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    # Specs, copy, ownership and buttons flow down one column.
    var flow := VBoxContainer.new()
    flow.position = Vector2(dx, 428.0)
    flow.size = Vector2(dw, 384.0)
    flow.add_theme_constant_override("separation", 10)
    panel.add_child(flow)
    d_specs = GridContainer.new()
    d_specs.columns = 2
    d_specs.add_theme_constant_override("h_separation", 14)
    d_specs.add_theme_constant_override("v_separation", 2)
    flow.add_child(d_specs)
    d_desc = _flow_label(flow, 13, Color("cfd6dc"), dw)
    d_owned = _flow_label(flow, 13, Color("64ff8c"), dw)
    d_lock = _flow_label(flow, 13, Color("ff8a80"), dw)
    d_actions = HFlowContainer.new()
    d_actions.custom_minimum_size = Vector2(dw, 0.0)
    d_actions.add_theme_constant_override("h_separation", 8)
    d_actions.add_theme_constant_override("v_separation", 8)
    flow.add_child(d_actions)
    status = _label(panel, Vector2(dx, 816.0), Vector2(dw - 130.0, 46.0), 13, Color("ffcf72"))
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var close := Button.new()
    close.text = "CLOSE [Esc]"
    close.position = Vector2(dx + dw - 120.0, 822.0)
    close.size = Vector2(120.0, 36.0)
    close.focus_mode = Control.FOCUS_NONE
    close.pressed.connect(close_catalog)
    panel.add_child(close)
    visible = false

func _label(parent: Control, pos: Vector2, sz: Vector2, font: int, col: Color) -> Label:
    var l := Label.new()
    l.position = pos
    l.size = sz
    l.add_theme_font_size_override("font_size", font)
    l.add_theme_color_override("font_color", col)
    l.set_meta("neon_skip", true)
    parent.add_child(l)
    return l

func _flow_label(parent: Control, font: int, col: Color, width: float) -> Label:
    var l := Label.new()
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.custom_minimum_size = Vector2(width, 0.0)
    l.add_theme_font_size_override("font_size", font)
    l.add_theme_color_override("font_color", col)
    l.set_meta("neon_skip", true)
    parent.add_child(l)
    return l

func _style_cat(b: Button, col: Color, on: bool) -> void:
    for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
        var box := StyleBoxFlat.new()
        box.bg_color = col.darkened(0.72) if on else (Color("1a2026") if state != "hover" else Color("222a31"))
        box.border_color = col if on else col.darkened(0.55)
        box.border_width_left = 6
        box.border_width_top = 1 if not on else 2
        box.border_width_bottom = 1 if not on else 2
        box.border_width_right = 1 if not on else 2
        box.set_corner_radius_all(5)
        box.content_margin_left = 14.0
        b.add_theme_stylebox_override(state, box)
    b.add_theme_color_override("font_color", col.lightened(0.2) if on else Color("cfd6dc"))
    b.add_theme_color_override("font_hover_color", col.lightened(0.3))
    b.add_theme_color_override("font_pressed_color", col.lightened(0.2))

func open(cat: String = "") -> void:
    if cat != "":
        category = cat
    status.text = ""
    visible = true
    refresh()

func close_catalog() -> void:
    visible = false

func set_category(cat: String) -> void:
    category = cat
    selected_key = ""
    refresh()
    scroll.scroll_vertical = 0

func cycle_sort() -> void:
    sort_mode = Data.SORTS[(Data.SORTS.find(sort_mode) + 1) % Data.SORTS.size()]
    refresh()

## Reloads every entry from the world and rebuilds the grid and detail pane.
func refresh() -> void:
    entries = world.call("shop_entries") if world != null and world.has_method("shop_entries") else []
    var player: Dictionary = world.get("player") if world != null else {}
    cash_label.text = "CASH  %s" % _money(float(player.get("cash", 0.0)))
    var counts := {"ALL": entries.size()}
    for e in entries:
        counts[String(e["cat"])] = int(counts.get(String(e["cat"]), 0)) + 1
    for row in Data.CATEGORIES:
        var id := String(row[0])
        var b: Button = cat_buttons[id]
        b.text = "%s   %d" % [String(row[1]), int(counts.get(id, 0))]
        b.button_pressed = id == category
        _style_cat(b, row[2], id == category)
        b.disabled = int(counts.get(id, 0)) == 0
    shown = []
    for e in entries:
        if category == "ALL" or String(e["cat"]) == category:
            shown.append(e)
    shown.sort_custom(_sort_less)
    sort_button.text = "SORT: %s" % String(Data.SORT_LABELS[sort_mode])
    count_label.text = "%d item%s in %s" % [shown.size(), "" if shown.size() == 1 else "s", Data.category_label(category).to_lower()]
    for c in cards:
        (c as Node).queue_free()
    cards = []
    var keep := selected_key
    var found := false
    for e in shown:
        var card := Card.new()
        grid.add_child(card)
        card.setup(e, Data.category_color(String(e["cat"])), _money(float(e["price"])))
        card.pressed.connect(select.bind(String(e["key"])))
        cards.append(card)
        if String(e["key"]) == keep:
            found = true
    if not found:
        keep = ""
        for e in shown:
            if bool(e.get("selected", false)):
                keep = String(e["key"])
                break
        if keep == "" and not shown.is_empty():
            keep = String(shown[0]["key"])
    select(keep)

func _sort_less(a: Dictionary, b: Dictionary) -> bool:
    match sort_mode:
        "price_down":
            return float(a["price"]) > float(b["price"])
        "name":
            return String(a["name"]).naturalnocasecmp_to(String(b["name"])) < 0
    return float(a["price"]) < float(b["price"])

func select(key: String) -> void:
    selected_key = key
    var entry := {}
    for e in shown:
        if String(e["key"]) == key:
            entry = e
    for c in cards:
        (c as Card).set_selected((c as Card).key == key)
    _show_detail(entry)

func selected_entry() -> Dictionary:
    for e in shown:
        if String(e["key"]) == selected_key:
            return e
    return {}

func _show_detail(e: Dictionary) -> void:
    for c in d_specs.get_children():
        c.queue_free()
    for c in d_actions.get_children():
        c.queue_free()
    if e.is_empty():
        detail_pic.set_entry({}, Color("64ff8c"))
        d_name.text = "Nothing here yet."
        d_cat.text = ""
        d_price.text = ""
        d_desc.text = ""
        d_owned.text = ""
        d_lock.text = ""
        return
    var col := Data.category_color(String(e["cat"]))
    detail_pic.set_entry(e, col)
    d_name.text = String(e["name"])
    d_cat.text = Data.category_label(String(e["cat"]))
    d_cat.add_theme_color_override("font_color", col)
    d_price.text = _money(float(e["price"])) + (" each" if String(e["kind"]) == "asic" else "")
    d_price.add_theme_color_override("font_color", col.lightened(0.15))
    for row in e.get("specs", []):
        var k := Label.new()
        k.text = String(row[0])
        k.custom_minimum_size = Vector2(170.0, 0.0)
        k.add_theme_font_size_override("font_size", 13)
        k.add_theme_color_override("font_color", Color("8a96a0"))
        k.set_meta("neon_skip", true)
        d_specs.add_child(k)
        var v := Label.new()
        v.text = String(row[1])
        v.add_theme_font_size_override("font_size", 13)
        v.add_theme_color_override("font_color", Color("eef1f3"))
        v.set_meta("neon_skip", true)
        d_specs.add_child(v)
    d_desc.text = String(e.get("desc", ""))
    d_owned.text = String(e.get("owned", ""))
    d_lock.text = String(e.get("lock", ""))
    d_lock.visible = d_lock.text != ""
    for a in e.get("actions", []):
        var b := Button.new()
        b.text = String(a["label"])
        b.custom_minimum_size = Vector2(100.0, 36.0)
        b.focus_mode = Control.FOCUS_NONE
        b.disabled = not bool(a.get("enabled", true))
        b.add_theme_font_size_override("font_size", 14)
        b.pressed.connect(act.bind(String(e["key"]), String(a["op"]), int(a.get("arg", 1))))
        d_actions.add_child(b)

## Runs a buy button, then reloads so prices, cash and counts are current.
func act(key: String, op: String, arg: int) -> void:
    if world == null or not world.has_method("shop_buy"):
        return
    var msg := String(world.call("shop_buy", key, op, arg))
    selected_key = key
    refresh()
    status.text = msg

func _move(step: int) -> void:
    if shown.is_empty():
        return
    var idx := 0
    for i in range(shown.size()):
        if String(shown[i]["key"]) == selected_key:
            idx = i
    idx = clampi(idx + step, 0, shown.size() - 1)
    select(String(shown[idx]["key"]))
    if idx < cards.size():
        scroll.ensure_control_visible(cards[idx])

func _cycle_category(step: int) -> void:
    var ids: Array = []
    for row in Data.CATEGORIES:
        if not (cat_buttons[String(row[0])] as Button).disabled:
            ids.append(String(row[0]))
    var i := ids.find(category)
    set_category(String(ids[posmod(i + step, ids.size())]))

func _unhandled_input(event: InputEvent) -> void:
    if not visible or not (event is InputEventKey) or not (event as InputEventKey).pressed:
        return
    var k := event as InputEventKey
    match k.keycode:
        KEY_ESCAPE, KEY_B:
            if not k.echo:
                close_catalog()
        KEY_LEFT, KEY_A:
            _move(-1)
        KEY_RIGHT, KEY_D:
            _move(1)
        KEY_UP, KEY_W:
            _move(-GRID_COLUMNS)
        KEY_DOWN, KEY_S:
            _move(GRID_COLUMNS)
        KEY_TAB:
            _cycle_category(-1 if k.shift_pressed else 1)
        _:
            return
    get_viewport().set_input_as_handled()

func _money(v: float) -> String:
    if world != null and world.has_method("_rgn_money"):
        return String(world.call("_rgn_money", v))
    return "$%d" % roundi(v)
