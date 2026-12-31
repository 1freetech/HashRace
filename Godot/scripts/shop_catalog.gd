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

## A small price line: green when the latest price is below the first.
class Spark extends Control:
    var values: Array = []
    var compact := false
    var label := ""
    func _draw() -> void:
        if values.size() < 2:
            return
        var r := Rect2(Vector2.ZERO, size)
        draw_rect(r, Color(0, 0, 0, 0.55))
        var top := size.y * (0.1 if compact else 0.42)
        var lo := INF
        var hi := -INF
        for v in values:
            lo = minf(lo, float(v))
            hi = maxf(hi, float(v))
        var span := maxf(hi - lo, maxf(1.0, hi) * 0.02)
        var pts := PackedVector2Array()
        for i in range(values.size()):
            var x := 3.0 + (size.x - 6.0) * float(i) / float(values.size() - 1)
            var y := size.y - 3.0 - (size.y - 3.0 - top) * (float(values[i]) - lo) / span
            pts.append(Vector2(x, y))
        var down := float(values[-1]) <= float(values[0])
        var col := Color("64ff8c") if down else Color("ff6b5b")
        draw_polyline(pts, col, 1.5, true)
        draw_circle(pts[-1], 2.2, col)
        if not compact:
            var font := ThemeDB.fallback_font
            var change := (float(values[-1]) / maxf(1.0, float(values[0])) - 1.0) * 100.0
            draw_string(font, Vector2(4.0, 12.0), "%s  %+.0f%% over %d weeks" % [label, change, values.size() - 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("cfd6dc"))

## Draws the item where it will stand, over the live campus view.
class PlanGhost extends Control:
    const Art = preload("res://scripts/catalog_art.gd")
    var cam_pos := Vector2.ZERO
    var zoom := 1.0
    var rect := Rect2()
    var tex: Texture2D
    var existing := false
    var t := 0.0
    func _process(delta: float) -> void:
        if is_visible_in_tree():
            t += delta
            queue_redraw()
    func _draw() -> void:
        if rect.size == Vector2.ZERO:
            return
        var r := Rect2((rect.position - cam_pos) * zoom + size * 0.5, rect.size * zoom)
        var pulse := 0.5 + 0.5 * sin(t * 4.0)
        if tex != null and not existing:
            draw_texture_rect(tex, r, false, Color(0.7, 1.0, 0.75, 0.55 + 0.2 * pulse))
        var col := Color("7fe3ff") if existing else Color("64ff8c")
        draw_rect(r.grow(4.0 + 2.0 * pulse), Color(col, 0.9), false, 2.0)
        draw_rect(r.grow(10.0 + 4.0 * pulse), Color(col, 0.25), false, 1.0)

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
            badge.text = ("OWNED" if String(e["kind"]) in ["vehicle", "rod"] else "OWNED %d" % owned)
            badge.add_theme_color_override("font_color", Color("64ff8c"))
        else:
            badge.text = ""
        if bool(e.get("recommend", false)):
            var tip := _label(Vector2(12.0, 12.0), Vector2(84.0, 18.0), 11, Color("0b0e11"))
            tip.text = "NEXT STEP"
            tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            var chip := StyleBoxFlat.new()
            chip.bg_color = Color("7fe3ff")
            chip.set_corner_radius_all(3)
            tip.add_theme_stylebox_override("normal", chip)
            tip.set_meta("neon_chip", true)
        var hist: Array = e.get("history", [])
        if hist.size() >= 2:
            var spark := Spark.new()
            spark.position = Vector2(148.0, 102.0)
            spark.size = Vector2(72.0, 26.0)
            spark.values = hist
            spark.compact = true
            spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
            add_child(spark)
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
var advice_label: Label
var books_label: Label
var quote_button: Button
var compare_button: Button
var d_needs: Label
var d_next: Label
var d_trend: Spark
var compare_view: Control
var compare_box: HBoxContainer
var plan_view: Control
var plan_port: SubViewport
var plan_cam: Camera2D
var plan_ghost: PlanGhost
var plan_note: Label
var plan_buy: Button
var pinned: Array = []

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
    advice_label = _label(panel, Vector2(250.0, 12.0), Vector2(700.0, 40.0), 13, Color("7fe3ff"))
    advice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    cash_label = _label(panel, Vector2(900.0, 8.0), Vector2(488.0, 28.0), 20, Color("64ff8c"))
    cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    books_label = _label(panel, Vector2(900.0, 34.0), Vector2(488.0, 20.0), 12, Color("ffcf72"))
    books_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    # Categories down the left.
    cat_box = VBoxContainer.new()
    cat_box.position = Vector2(16.0, 60.0)
    cat_box.size = Vector2(176.0, 780.0)
    cat_box.add_theme_constant_override("separation", 4)
    panel.add_child(cat_box)
    for row in Data.CATEGORIES:
        var b := Button.new()
        b.toggle_mode = true
        b.set_meta("neon_skip", true)
        b.focus_mode = Control.FOCUS_NONE
        b.custom_minimum_size = Vector2(176.0, 38.0)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        b.add_theme_font_size_override("font_size", 15 if String(row[1]).length() < 16 else 11)
        b.clip_text = true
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
    quote_button = Button.new()
    quote_button.position = Vector2(386.0, 58.0)
    quote_button.size = Vector2(300.0, 34.0)
    quote_button.focus_mode = Control.FOCUS_NONE
    quote_button.clip_text = true
    quote_button.add_theme_font_size_override("font_size", 13)
    quote_button.tooltip_text = "Quote miner profit and payback at one of your power pools."
    quote_button.pressed.connect(cycle_quote)
    panel.add_child(quote_button)
    compare_button = Button.new()
    compare_button.position = Vector2(694.0, 58.0)
    compare_button.size = Vector2(124.0, 34.0)
    compare_button.focus_mode = Control.FOCUS_NONE
    compare_button.pressed.connect(open_compare)
    panel.add_child(compare_button)
    var board := Button.new()
    board.text = "LEADERBOARD [L]"
    board.position = Vector2(824.0, 58.0)
    board.size = Vector2(130.0, 34.0)
    board.focus_mode = Control.FOCUS_NONE
    board.add_theme_font_size_override("font_size", 12)
    board.pressed.connect(_open_board)
    panel.add_child(board)
    count_label = _label(panel, Vector2(22.0, 42.0), Vector2(200.0, 18.0), 12, Color("9aa6b0"))
    var hint := _label(panel, Vector2(16.0, 790.0), Vector2(176.0, 80.0), 12, Color("8a96a0"))
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.text = "Arrows move, Tab changes category, P pins to compare, Esc closes."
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
    detail_pic.size = Vector2(dw, 250.0)
    detail_pic.animate = true
    panel.add_child(detail_pic)
    d_name = _label(panel, Vector2(dx, 312.0), Vector2(dw, 30.0), 22, Color("eef1f3"))
    d_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    d_cat = _label(panel, Vector2(dx, 344.0), Vector2(dw * 0.5, 22.0), 13, Color("9aa6b0"))
    d_price = _label(panel, Vector2(dx + dw * 0.4, 340.0), Vector2(dw * 0.6, 28.0), 22, Color("64ff8c"))
    d_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    # Specs, copy, ownership and buttons flow down one column.
    var flow := VBoxContainer.new()
    flow.position = Vector2(dx, 372.0)
    flow.size = Vector2(dw, 440.0)
    flow.add_theme_constant_override("separation", 7)
    panel.add_child(flow)
    d_specs = GridContainer.new()
    d_specs.columns = 2
    d_specs.add_theme_constant_override("h_separation", 14)
    d_specs.add_theme_constant_override("v_separation", 2)
    flow.add_child(d_specs)
    d_desc = _flow_label(flow, 13, Color("cfd6dc"), dw)
    d_owned = _flow_label(flow, 13, Color("64ff8c"), dw)
    d_lock = _flow_label(flow, 13, Color("ff8a80"), dw)
    d_needs = _flow_label(flow, 12, Color("ffcf72"), dw)
    d_next = _flow_label(flow, 12, Color("7fe3ff"), dw)
    d_trend = Spark.new()
    d_trend.custom_minimum_size = Vector2(dw, 34.0)
    flow.add_child(d_trend)
    d_actions = HFlowContainer.new()
    d_actions.custom_minimum_size = Vector2(dw, 0.0)
    d_actions.add_theme_constant_override("h_separation", 8)
    d_actions.add_theme_constant_override("v_separation", 8)
    flow.add_child(d_actions)
    status = _label(panel, Vector2(dx, 808.0), Vector2(dw - 130.0, 58.0), 12, Color("ffcf72"))
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var close := Button.new()
    close.text = "CLOSE [Esc]"
    close.position = Vector2(dx + dw - 120.0, 822.0)
    close.size = Vector2(120.0, 36.0)
    close.focus_mode = Control.FOCUS_NONE
    close.pressed.connect(close_catalog)
    panel.add_child(close)
    _build_compare()
    _build_plan()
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
    close_overlays()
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
    var books: Array = []
    var orders: Array = world.call("shop_orders") if world != null and world.has_method("shop_orders") else []
    if not orders.is_empty():
        books.append("%d on order" % orders.size())
    var monthly := float(world.call("shop_notes_monthly")) if world != null and world.has_method("shop_notes_monthly") else 0.0
    if monthly > 0.0:
        books.append("equipment notes %s/mo" % _money(monthly))
    books_label.text = "  •  ".join(books)
    var advice: Dictionary = world.call("shop_advice") if world != null and world.has_method("shop_advice") else {}
    advice_label.text = String(advice.get("text", ""))
    quote_button.text = "QUOTE AT: %s" % (String(world.call("shop_quote_name")) if world != null and world.has_method("shop_quote_name") else "fleet")
    var live: Array = []
    for k in pinned:
        for e in entries:
            if String(e["key"]) == String(k):
                live.append(k)
    pinned = live
    compare_button.text = "COMPARE (%d)" % pinned.size()
    compare_button.disabled = pinned.size() < 2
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
    count_label.text = "%d item%s" % [shown.size(), "" if shown.size() == 1 else "s"]
    for c in cards:
        (c as Node).queue_free()
    cards = []
    var keep := selected_key
    var found := false
    for e in shown:
        var card := Card.new()
        grid.add_child(card)
        card.setup(e, Data.category_color(String(e["cat"])), _price_text(e))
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
    d_price.text = "" if String(e["kind"]) in ["sellback", "pool"] or _price_text(e) == "YOURS" else _money(float(e["price"])) + (" each" if String(e["kind"]) in ["asic", "used"] else "")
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
        if v.text.length() > 34:
            # Long rows wrap, or they would push the whole column off the panel.
            v.custom_minimum_size = Vector2(238.0, 0.0)
            v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        v.add_theme_font_size_override("font_size", 13)
        v.add_theme_color_override("font_color", Color("eef1f3"))
        v.set_meta("neon_skip", true)
        d_specs.add_child(v)
    d_desc.text = String(e.get("desc", ""))
    d_owned.text = String(e.get("owned", ""))
    d_lock.text = String(e.get("lock", ""))
    d_lock.visible = d_lock.text != ""
    d_needs.text = ("NEEDS: " + String(e.get("needs", ""))) if String(e.get("needs", "")) != "" else ""
    d_needs.visible = d_needs.text != ""
    d_next.text = ("NEXT STEP: " + String(e.get("next", ""))) if String(e.get("next", "")) != "" else ""
    d_next.visible = d_next.text != ""
    var hist: Array = e.get("history", [])
    d_trend.values = hist
    d_trend.label = "PRICE TREND (weekly)"
    d_trend.visible = hist.size() >= 2
    d_trend.queue_redraw()
    for a in e.get("actions", []):
        var b := Button.new()
        b.text = String(a["label"])
        b.custom_minimum_size = Vector2(100.0, 36.0)
        b.focus_mode = Control.FOCUS_NONE
        b.disabled = not bool(a.get("enabled", true))
        b.add_theme_font_size_override("font_size", 14)
        b.pressed.connect(act.bind(String(e["key"]), String(a["op"]), int(a.get("arg", 1))))
        d_actions.add_child(b)
    var pin := Button.new()
    pin.text = "UNPIN" if pinned.has(String(e["key"])) else "PIN TO COMPARE"
    pin.custom_minimum_size = Vector2(100.0, 36.0)
    pin.focus_mode = Control.FOCUS_NONE
    pin.add_theme_font_size_override("font_size", 14)
    pin.pressed.connect(toggle_pin.bind(String(e["key"])))
    d_actions.add_child(pin)
    if bool(e.get("plan", false)) and world != null and world.is_inside_tree():
        var plan := Button.new()
        plan.text = "SITE PLAN"
        plan.custom_minimum_size = Vector2(100.0, 36.0)
        plan.focus_mode = Control.FOCUS_NONE
        plan.add_theme_font_size_override("font_size", 14)
        plan.pressed.connect(open_plan.bind(String(e["key"])))
        d_actions.add_child(plan)
    var bid := String(e["key"]).get_slice(":", 1)
    if world != null and world.is_inside_tree() and world.has_method("build_start") \
            and ((world.call("build_placed") as Array).has(bid) or (world.call("build_stored") as Array).has(bid)):
        var mv := Button.new()
        mv.text = "MOVE ON CAMPUS"
        mv.custom_minimum_size = Vector2(150.0, 36.0)
        mv.focus_mode = Control.FOCUS_NONE
        mv.add_theme_font_size_override("font_size", 14)
        mv.pressed.connect(_move_on_campus.bind(bid))
        d_actions.add_child(mv)

## Runs a buy button, then reloads so prices, cash and counts are current.
func act(key: String, op: String, arg: int) -> void:
    if world == null or not world.has_method("shop_buy"):
        return
    if op == "open_leaderboard":
        _open_board()
        return
    if op == "open_miner_sales":
        close_catalog()
        world.call("open_chip_lab", "sales")
        return
    if op == "open_pool_market":
        close_catalog()
        world.call("open_pool_desk", "market")
        return
    if op == "open_stock_desk":
        close_catalog()
        var host := get_parent()
        if host != null and host != world and host.has_method("open_stock_desk"):
            host.call("open_stock_desk", "market")
        else:
            world.call("open_stock_desk", "market")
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
                if compare_view.visible or plan_view.visible:
                    close_overlays()
                else:
                    close_catalog()
        KEY_P:
            if not k.echo and selected_key != "":
                toggle_pin(selected_key)
        KEY_L:
            if not k.echo:
                _open_board()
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

# ---------------------------------------------------------------- v0.219 compare

func toggle_pin(key: String) -> void:
    if pinned.has(key):
        pinned.erase(key)
        status.text = "Unpinned."
    else:
        if pinned.size() >= Data.COMPARE_MAX:
            pinned.pop_front()
        pinned.append(key)
        status.text = "Pinned %d of %d to compare." % [pinned.size(), Data.COMPARE_MAX]
    compare_button.text = "COMPARE (%d)" % pinned.size()
    compare_button.disabled = pinned.size() < 2
    _show_detail(selected_entry())

func _build_compare() -> void:
    compare_view = Panel.new()
    compare_view.position = Vector2(206.0, 100.0)
    compare_view.size = Vector2(1186.0, 760.0)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.03, 0.04, 0.05, 0.99)
    box.border_color = Color("7fe3ff")
    box.set_border_width_all(1)
    compare_view.add_theme_stylebox_override("panel", box)
    compare_view.set_meta("neon_skip", true)
    panel.add_child(compare_view)
    var head := _label(compare_view, Vector2(16.0, 8.0), Vector2(800.0, 26.0), 18, Color("7fe3ff"))
    head.text = "COMPARE  —  the better value in each row is green"
    var back := Button.new()
    back.text = "BACK TO CATALOG"
    back.position = Vector2(1010.0, 6.0)
    back.size = Vector2(164.0, 32.0)
    back.focus_mode = Control.FOCUS_NONE
    back.pressed.connect(close_overlays)
    compare_view.add_child(back)
    var scroller := ScrollContainer.new()
    scroller.position = Vector2(10.0, 44.0)
    scroller.size = Vector2(1166.0, 708.0)
    scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    compare_view.add_child(scroller)
    compare_box = HBoxContainer.new()
    compare_box.add_theme_constant_override("separation", 14)
    scroller.add_child(compare_box)
    compare_view.visible = false

func close_overlays() -> void:
    compare_view.visible = false
    plan_view.visible = false
    if plan_port != null:
        plan_port.render_target_update_mode = SubViewport.UPDATE_DISABLED

func open_compare() -> void:
    var items: Array = []
    for k in pinned:
        for e in entries:
            if String(e["key"]) == String(k):
                items.append(e)
    if items.size() < 2:
        status.text = "Pin two or three items first (PIN TO COMPARE or P)."
        return
    for c in compare_box.get_children():
        c.queue_free()
    # Rows: price first, then every spec label in the order it first appears.
    var rows: Array = ["Price"]
    for e in items:
        for row in e.get("specs", []):
            if not rows.has(String(row[0])):
                rows.append(String(row[0]))
    var values := {}
    for e in items:
        var vals := {"Price": _money(float(e["price"])) + (" each" if String(e["kind"]) in ["asic", "used"] else "")}
        for row in e.get("specs", []):
            vals[String(row[0])] = String(row[1])
        values[String(e["key"])] = vals
    var col_w := (1166.0 - 14.0 * float(items.size() - 1)) / float(items.size())
    for e in items:
        var col := VBoxContainer.new()
        col.custom_minimum_size = Vector2(col_w, 0.0)
        col.add_theme_constant_override("separation", 4)
        compare_box.add_child(col)
        var pic := Pic.new()
        pic.custom_minimum_size = Vector2(col_w, 190.0)
        pic.animate = true
        col.add_child(pic)
        pic.set_entry(e, Data.category_color(String(e["cat"])))
        var name := _flow_label(col, 18, Color("eef1f3"), col_w)
        name.text = String(e["name"])
        var cat := _flow_label(col, 12, Data.category_color(String(e["cat"])), col_w)
        cat.text = Data.category_label(String(e["cat"]))
        for r in rows:
            var line := HBoxContainer.new()
            var k := Label.new()
            k.text = String(r)
            k.custom_minimum_size = Vector2(col_w * 0.42, 0.0)
            k.add_theme_font_size_override("font_size", 12)
            k.add_theme_color_override("font_color", Color("8a96a0"))
            k.set_meta("neon_skip", true)
            line.add_child(k)
            var v := Label.new()
            var text := String((values[String(e["key"])] as Dictionary).get(r, "—"))
            v.text = text
            v.custom_minimum_size = Vector2(col_w * 0.56, 0.0)
            v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            v.add_theme_font_size_override("font_size", 12)
            v.add_theme_color_override("font_color", Color("64ff8c") if _is_best(String(r), text, items, values) else Color("eef1f3"))
            v.set_meta("neon_skip", true)
            line.add_child(v)
            col.add_child(line)
        var buttons := HBoxContainer.new()
        var pick := Button.new()
        pick.text = "SHOW IN CATALOG"
        pick.focus_mode = Control.FOCUS_NONE
        pick.pressed.connect(_compare_pick.bind(String(e["key"])))
        buttons.add_child(pick)
        var unpin := Button.new()
        unpin.text = "UNPIN"
        unpin.focus_mode = Control.FOCUS_NONE
        unpin.pressed.connect(_compare_unpin.bind(String(e["key"])))
        buttons.add_child(unpin)
        col.add_child(buttons)
    plan_view.visible = false
    compare_view.visible = true

func _is_best(row: String, text: String, items: Array, values: Dictionary) -> bool:
    var low := row in Data.BETTER_LOW
    if not low and not (row in Data.BETTER_HIGH):
        return false
    var mine := Data.spec_number(text)
    if is_nan(mine):
        return false
    var seen := 0
    var beats := false
    for e in items:
        var other := Data.spec_number(String((values[String(e["key"])] as Dictionary).get(row, "")))
        if is_nan(other):
            continue
        seen += 1
        if (low and other < mine) or (not low and other > mine):
            return false
        if not is_equal_approx(other, mine):
            beats = true
    return seen >= 2 and beats

func _compare_pick(key: String) -> void:
    close_overlays()
    for e in entries:
        if String(e["key"]) == key:
            category = String(e["cat"])
    selected_key = key
    refresh()

func _compare_unpin(key: String) -> void:
    pinned.erase(key)
    compare_button.text = "COMPARE (%d)" % pinned.size()
    compare_button.disabled = pinned.size() < 2
    if pinned.size() >= 2:
        open_compare()
    else:
        close_overlays()

# ---------------------------------------------------------------- v0.219 site plan

func _build_plan() -> void:
    plan_view = Panel.new()
    plan_view.position = Vector2(206.0, 100.0)
    plan_view.size = Vector2(1186.0, 760.0)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.02, 0.03, 0.04, 1.0)
    box.border_color = Color("64ff8c")
    box.set_border_width_all(1)
    plan_view.add_theme_stylebox_override("panel", box)
    plan_view.set_meta("neon_skip", true)
    panel.add_child(plan_view)
    var head := _label(plan_view, Vector2(16.0, 8.0), Vector2(900.0, 26.0), 18, Color("64ff8c"))
    head.text = "SITE PLAN  —  live view of your campus"
    plan_note = _label(plan_view, Vector2(16.0, 716.0), Vector2(760.0, 40.0), 13, Color("cfd6dc"))
    plan_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var back := Button.new()
    back.text = "BACK TO CATALOG"
    back.position = Vector2(1010.0, 6.0)
    back.size = Vector2(164.0, 32.0)
    back.focus_mode = Control.FOCUS_NONE
    back.pressed.connect(close_overlays)
    plan_view.add_child(back)
    plan_buy = Button.new()
    plan_buy.position = Vector2(860.0, 718.0)
    plan_buy.size = Vector2(314.0, 34.0)
    plan_buy.focus_mode = Control.FOCUS_NONE
    plan_view.add_child(plan_buy)
    var holder := SubViewportContainer.new()
    holder.position = Vector2(10.0, 42.0)
    holder.size = Vector2(1166.0, 668.0)
    holder.stretch = true
    plan_view.add_child(holder)
    plan_port = SubViewport.new()
    plan_port.size = Vector2i(1166, 668)
    plan_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
    holder.add_child(plan_port)
    plan_cam = Camera2D.new()
    plan_port.add_child(plan_cam)
    plan_ghost = PlanGhost.new()
    plan_ghost.position = holder.position
    plan_ghost.size = holder.size
    plan_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
    plan_view.add_child(plan_ghost)
    plan_view.visible = false

func open_plan(key: String) -> void:
    var e := {}
    for x in entries:
        if String(x["key"]) == key:
            e = x
    if e.is_empty() or world == null or not world.has_method("shop_plan"):
        return
    var plan: Dictionary = world.call("shop_plan", String(e["id"]))
    if plan.is_empty():
        status.text = "The site plan shows the HQ City campus: open it there."
        return
    plan_port.world_2d = world.get_viewport().world_2d
    plan_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    var zoom := 0.8
    var focus: Vector2 = plan["rect"].get_center() if bool(plan["ok"]) else Vector2(plan["origin"])
    plan_cam.position = focus
    plan_cam.zoom = Vector2(zoom, zoom)
    plan_cam.make_current()
    plan_ghost.cam_pos = focus
    plan_ghost.zoom = zoom
    plan_ghost.rect = plan["rect"] if bool(plan["ok"]) else Rect2()
    plan_ghost.existing = bool(plan.get("existing", false))
    var art: Array = CatalogArt.SHEET_ART.get(String(e["id"]), [])
    plan_ghost.tex = null
    if not art.is_empty():
        var script: GDScript = load(String(art[0]))
        plan_ghost.tex = script.call("texture", 0)
    for c in plan_buy.get_signal_connection_list("pressed"):
        plan_buy.pressed.disconnect(c["callable"])
    if bool(plan.get("existing", false)):
        plan_note.text = "Your %s stands here (outlined). It's one per campus." % String(e["name"])
        plan_buy.text = "ALREADY BUILT"
        plan_buy.disabled = true
    elif not bool(plan["ok"]):
        plan_note.text = "No clear pad for a %s on the campus right now: clear space or build elsewhere." % String(e["name"])
        plan_buy.text = "NO PAD"
        plan_buy.disabled = true
    else:
        var lead := int(e.get("lead", 0))
        plan_note.text = "The %s goes on the nearest clear pad, shown in green, beside your existing plant%s." % [String(e["name"]), (" once it's delivered in %d days" % lead) if lead > 0 else ""]
        plan_buy.text = ("BUILD HERE  %s" if lead <= 0 else "ORDER FOR THIS PAD  %s") % _money(float(e["price"]))
        var player: Dictionary = world.get("player")
        plan_buy.disabled = float(player.get("cash", 0.0)) < float(e["price"])
        plan_buy.pressed.connect(_plan_buy.bind(key))
    compare_view.visible = false
    plan_view.visible = true

func _plan_buy(key: String) -> void:
    act(key, "item_deploy_buy", 1)
    open_plan(key)

func cycle_quote() -> void:
    if world == null or not world.has_method("shop_quote_cycle"):
        return
    var msg := String(world.call("shop_quote_cycle"))
    refresh()
    status.text = msg

## Closes the catalog and opens build mode with this building in hand.
func _move_on_campus(id: String) -> void:
    close_catalog()
    world.call("build_start", id)

## Opens the financial leaderboard from wherever the catalog is: the world,
## or a region map (whose own layer shows it there).
func _open_board() -> void:
    close_catalog()
    var host := get_parent()
    if host != null and host != world and host.has_method("open_leaderboard"):
        host.call("open_leaderboard")
    elif world != null:
        world.call("open_leaderboard")

## What a card shows as its price.
func _price_text(e: Dictionary) -> String:
    if String(e["kind"]) == "sellback":
        return "SELL"
    if String(e["kind"]) == "company" and int(e.get("owned_count", 0)) > 0:
        return "YOURS"
    if String(e["kind"]) == "pool":
        return "YOUR FLEET" if int(e.get("owned_count", 0)) > 0 else "%.1f%% FEE" % float(e.get("fee", 0.0))
    return _money(float(e["price"]))
