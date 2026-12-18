extends CanvasLayer

# v0.205 The vehicle dealer: pressing V with no vehicle of your own (or
# SHIFT+V any time) opens it, in HQ City and on every region map. Buy a
# vehicle, choose which one to ride, or get off. `world` is the HQ world
# node that keeps the garage (player["vehicles"], player["riding"]).

const Vehicles = preload("res://systems/vehicles.gd")

var world: Node
var panel: Panel
var body: VBoxContainer
var status: Label

func _init(world_node: Node) -> void:
    world = world_node
    layer = 40
    panel = Panel.new()
    panel.position = Vector2(360.0, 170.0)
    panel.size = Vector2(720.0, 470.0)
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
    var help := Label.new()
    help.text = "Ride anywhere you can walk and steer with WASD. V gets on and off. The city bus (bus stops on the region maps) drives itself."
    # Wrap first: a label sized before it wraps keeps its one-line width.
    help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    help.position = Vector2(24.0, 52.0)
    help.size = Vector2(672.0, 44.0)
    help.add_theme_font_size_override("font_size", 14)
    panel.add_child(help)
    body = VBoxContainer.new()
    body.position = Vector2(24.0, 104.0)
    body.size = Vector2(672.0, 290.0)
    body.add_theme_constant_override("separation", 10)
    panel.add_child(body)
    status = Label.new()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.position = Vector2(24.0, 404.0)
    status.size = Vector2(520.0, 50.0)
    status.add_theme_font_size_override("font_size", 14)
    status.add_theme_color_override("font_color", Color("ffcf72"))
    status.set_meta("neon_skip", true)
    panel.add_child(status)
    var close := Button.new()
    close.text = "CLOSE  [Esc]"
    close.position = Vector2(560.0, 412.0)
    close.size = Vector2(136.0, 40.0)
    close.pressed.connect(func() -> void: visible = false)
    panel.add_child(close)
    visible = false

func open() -> void:
    status.text = ""
    _rebuild()
    visible = true

func _rebuild() -> void:
    for c in body.get_children():
        c.queue_free()
    var owned: Array = world.call("vehicle_owned")
    var riding := String(world.call("vehicle_riding"))
    var cash := float((world.get("player") as Dictionary).get("cash", 0.0))
    for kind in Vehicles.ORDER:
        var v := Vehicles.info(String(kind))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        var text := Label.new()
        text.custom_minimum_size = Vector2(440.0, 56.0)
        text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        text.add_theme_font_size_override("font_size", 14)
        text.text = "%s  •  %.1fx walking speed  •  %s\n%s" % [String(v["name"]).to_upper(), float(v["speed"]),
            "YOURS" if owned.has(kind) else String(world.call("_rgn_money", float(v["price"]))), String(v["blurb"])]
        row.add_child(text)
        var b := Button.new()
        b.custom_minimum_size = Vector2(210.0, 48.0)
        if not owned.has(kind):
            b.text = "BUY  %s" % String(world.call("_rgn_money", float(v["price"])))
            b.disabled = cash < float(v["price"])
            b.pressed.connect(_act.bind("vehicle_buy", String(kind)))
        elif riding == kind:
            b.text = "GET OFF"
            b.pressed.connect(_act.bind("vehicle_dismount", ""))
        else:
            b.text = "RIDE IT"
            b.pressed.connect(_act.bind("vehicle_ride", String(kind)))
        row.add_child(b)
        body.add_child(row)

func _act(method: String, kind: String) -> void:
    var msg: Variant = world.call(method, kind) if kind != "" else world.call(method)
    _rebuild()
    status.text = String(msg)

func _unhandled_input(event: InputEvent) -> void:
    if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        visible = false
        get_viewport().set_input_as_handled()
