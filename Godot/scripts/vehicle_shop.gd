extends CanvasLayer

# v0.205 The vehicle dealer: pressing V with no vehicle of your own (or
# SHIFT+V any time) opens it, in HQ City and on every region map. Buy a
# vehicle, choose which one to ride, or get off. `world` is the HQ world
# node that keeps the garage (player["vehicles"], player["riding"]).

const Vehicles = preload("res://systems/vehicles.gd")
const Units = preload("res://systems/units.gd")

## v0.209 A small picture of each vehicle in its row, side on.
class Preview extends Control:
    const Art = preload("res://scripts/vehicle_art.gd")
    var kind := ""
    var col := Color.WHITE
    func _draw() -> void:
        # Drawn at full size; the control's own scale (0.5) shrinks it.
        Art.draw_ride(self, Vector2(size.x * 0.5, size.y - 6.0), kind, "right", col, 0.0, false, null)

var world: Node
var help: Label
var panel: Panel
var body: VBoxContainer
var status: Label

var fresh: Array = []

func _init(world_node: Node) -> void:
    world = world_node
    layer = 40
    panel = Panel.new()
    panel.position = Vector2(270.0, 40.0)
    panel.size = Vector2(900.0, 820.0)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.0, 0.0, 0.0, 0.94)
    box.border_color = Color("64ff8c")
    box.set_border_width_all(2)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := Label.new()
    title.text = "VEHICLE DEALER  //  your own wheels"
    title.position = Vector2(24.0, 16.0)
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("ff9f43"))
    title.set_meta("neon_skip", true)
    panel.add_child(title)
    help = Label.new()
    # Wrap first: a label sized before it wraps keeps its one-line width.
    help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    help.position = Vector2(24.0, 52.0)
    help.size = Vector2(852.0, 44.0)
    help.add_theme_font_size_override("font_size", 14)
    panel.add_child(help)
    # v0.225 Twelve vehicles: the list scrolls.
    var scroll := ScrollContainer.new()
    scroll.position = Vector2(24.0, 96.0)
    scroll.size = Vector2(860.0, 650.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    body = VBoxContainer.new()
    body.custom_minimum_size = Vector2(840.0, 0.0)
    body.add_theme_constant_override("separation", 8)
    scroll.add_child(body)
    status = Label.new()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.position = Vector2(24.0, 752.0)
    status.size = Vector2(680.0, 50.0)
    status.add_theme_font_size_override("font_size", 14)
    status.add_theme_color_override("font_color", Color("ffcf72"))
    status.set_meta("neon_skip", true)
    panel.add_child(status)
    var close := Button.new()
    close.text = "CLOSE  [Esc]"
    close.position = Vector2(740.0, 760.0)
    close.size = Vector2(136.0, 40.0)
    close.pressed.connect(func() -> void: visible = false)
    panel.add_child(close)
    visible = false

func open() -> void:
    # Vehicles unlocked since the last visit wear a NEW tag this time round.
    fresh = (world.call("vehicles_new") as Array).duplicate()
    world.call("vehicles_seen")
    help.text = "Ride anywhere with WASD; V gets on and off. Every vehicle pays daily upkeep plus fuel for each %s ridden. A vehicle unlocks the first time your cash reaches its price. Units: MENU > UNITS." % ("mile" if Units.imperial() else "km")
    var yr: float = world.call("vehicle_upkeep_per_year")
    status.text = ("Garage: %s a year in upkeep, %s spent on running costs so far, %s ridden." % [String(world.call("_rgn_money", yr)),
        String(world.call("_rgn_money", float((world.get("player") as Dictionary).get("vehicle_costs_total", 0.0)))),
        Units.distance(float((world.get("player") as Dictionary).get("vehicle_km", 0.0)))]) if yr > 0.0 else ""
    _rebuild()
    visible = true

func _rebuild() -> void:
    for c in body.get_children():
        c.queue_free()
    var owned: Array = world.call("vehicle_owned")
    var riding := String(world.call("vehicle_riding"))
    var cash := float((world.get("player") as Dictionary).get("cash", 0.0))
    for kind in Vehicles.ALL:
        if kind == Vehicles.ORDER[0] or kind == Vehicles.WORK[0]:
            var head := Label.new()
            head.text = "CARS AND BIKES" if kind == Vehicles.ORDER[0] else "WORK VEHICLES  •  run a fleet: buy as many as you like. Trucks and vans can grow into companies of their own (Z)."
            head.add_theme_font_size_override("font_size", 15)
            head.add_theme_color_override("font_color", Color("ff9f43"))
            head.set_meta("neon_skip", true)
            body.add_child(head)
        var v := Vehicles.info(String(kind))
        var locked := not owned.has(kind) and not bool(world.call("vehicle_unlocked", String(kind)))
        var is_new := fresh.has(kind) and not owned.has(kind)
        var count := int(world.call("vehicle_count", String(kind)))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        var frame := Control.new()
        frame.custom_minimum_size = Vector2(124.0, 80.0)
        var pic := Preview.new()
        pic.kind = String(kind)
        pic.col = Color(world.call("vehicle_color", String(kind))) if owned.has(kind) else Color(v["color"])
        pic.size = Vector2(248.0, 160.0)
        pic.scale = Vector2(0.5, 0.5)
        frame.add_child(pic)
        row.add_child(frame)
        var text := Label.new()
        text.custom_minimum_size = Vector2(400.0, 80.0)
        text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        text.add_theme_font_size_override("font_size", 14)
        text.text = "%s  •  top speed %s  •  %s\n%s\nRunning: %s/yr upkeep + %s  •  cargo %d crates%s" % [String(v["name"]).to_upper(), Units.speed(Vehicles.top_kmh(String(kind))),
            ("%d IN THE FLEET" % count if Vehicles.is_work(String(kind)) else "YOURS") if owned.has(kind) else String(world.call("_rgn_money", float(v["price"]))), String(v["blurb"]),
            String(world.call("_rgn_money", Vehicles.upkeep(String(kind)))), Units.per_distance(Vehicles.fuel_per_km(String(kind))), Vehicles.cargo(String(kind)),
            ("  •  paint: %s" % String(world.call("vehicle_paint_name", String(kind)))) if owned.has(kind) else ""]
        if is_new:
            text.text = "NEW  •  " + text.text
            text.add_theme_color_override("font_color", Color("ffd166"))
        if locked:
            var need := Vehicles.unlock_cash(String(kind))
            text.text = "%s  •  LOCKED\n%s\nUnlocks when you have %s in cash: you have %s (%d%% of the way)." % [String(v["name"]).to_upper(), String(v["blurb"]),
                String(world.call("_rgn_money", need)), String(world.call("_rgn_money", cash)), clampi(int(cash / maxf(need, 1.0) * 100.0), 0, 99)]
            text.add_theme_color_override("font_color", Color("8a9299"))
            pic.modulate = Color(0.25, 0.25, 0.28, 1.0)
        row.add_child(text)
        var b := Button.new()
        b.custom_minimum_size = Vector2(200.0, 48.0)
        b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        if locked:
            b.text = "LOCKED"
            b.disabled = true
        elif not owned.has(kind):
            b.text = "BUY  %s" % String(world.call("_rgn_money", float(v["price"])))
            b.disabled = cash < float(v["price"])
            b.pressed.connect(_act.bind("vehicle_buy", String(kind)))
        elif riding == kind:
            b.text = "GET OFF"
            b.pressed.connect(_act.bind("vehicle_dismount", ""))
        else:
            b.text = "RIDE IT"
            b.pressed.connect(_act.bind("vehicle_ride", String(kind)))
        var side := VBoxContainer.new()
        side.add_theme_constant_override("separation", 4)
        side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        b.custom_minimum_size = Vector2(200.0, 36.0 if owned.has(kind) else 48.0)
        side.add_child(b)
        if owned.has(kind):
            # v0.213 The garage: respray or sell back to the dealer.
            var extra := HBoxContainer.new()
            extra.add_theme_constant_override("separation", 4)
            var paint := Button.new()
            paint.text = "RESPRAY %s" % String(world.call("_rgn_money", Vehicles.RESPRAY_COST))
            paint.custom_minimum_size = Vector2(108.0, 30.0)
            paint.add_theme_font_size_override("font_size", 11)
            paint.pressed.connect(_act.bind("vehicle_repaint", String(kind)))
            extra.add_child(paint)
            if Vehicles.is_work(String(kind)):
                var more := Button.new()
                more.text = "+1 %s" % String(world.call("_rgn_money", float(v["price"])))
                more.custom_minimum_size = Vector2(96.0, 30.0)
                more.add_theme_font_size_override("font_size", 11)
                more.disabled = cash < float(v["price"])
                more.pressed.connect(_act.bind("vehicle_buy", String(kind)))
                extra.add_child(more)
            var sell := Button.new()
            sell.text = "SELL %s" % String(world.call("_rgn_money", roundf(float(v["price"]) * Vehicles.RESALE / 100.0) * 100.0))
            sell.custom_minimum_size = Vector2(88.0, 30.0)
            sell.add_theme_font_size_override("font_size", 11)
            sell.pressed.connect(_act.bind("vehicle_sell", String(kind)))
            extra.add_child(sell)
            side.add_child(extra)
        row.add_child(side)
        body.add_child(row)

func _act(method: String, kind: String) -> void:
    var msg: Variant = world.call(method, kind) if kind != "" else world.call(method)
    _rebuild()
    status.text = String(msg)

func _unhandled_input(event: InputEvent) -> void:
    if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        visible = false
        get_viewport().set_input_as_handled()
