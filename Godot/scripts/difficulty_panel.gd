extends CanvasLayer

# v0.217 DIFFICULTY: four preset buttons over one slider per setting. A
# preset sets every slider; moving a slider makes the run CUSTOM. Used by
# the campaign setup screen (before the start) and by MENU > DIFFICULTY in
# a running campaign, where `locked` sliders (starting cash) are shown but
# can't move. `on_change` gets the new values every time they change.

const Difficulty = preload("res://systems/difficulty.gd")

var values: Dictionary = {}
var locked: Array = []
var on_change: Callable
var panel: Panel
var title: Label
var blurb: Label
var preset_buttons: Dictionary = {}
var sliders: Dictionary = {}
var readouts: Dictionary = {}
var meter: ProgressBar
var meter_label: Label
var _syncing := false

func _init(start_values: Dictionary, change: Callable, locked_keys: Array = []) -> void:
    layer = 61
    values = Difficulty.normalize(start_values)
    on_change = change
    locked = locked_keys
    _build()
    visible = false

func _style(bg: Color, border: Color) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.border_color = border
    box.set_border_width_all(2)
    box.set_corner_radius_all(4)
    return box

func _build() -> void:
    panel = Panel.new()
    panel.position = Vector2(300.0, 60.0)
    panel.size = Vector2(840.0, 780.0)
    panel.add_theme_stylebox_override("panel", _style(Color(0.02, 0.04, 0.06, 0.96), Color("64ff8c")))
    add_child(panel)
    title = Label.new()
    title.position = Vector2(24.0, 16.0)
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("ff9f43"))
    title.set_meta("neon_skip", true)
    panel.add_child(title)
    blurb = Label.new()
    blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    blurb.position = Vector2(24.0, 52.0)
    blurb.size = Vector2(792.0, 40.0)
    blurb.add_theme_font_size_override("font_size", 14)
    panel.add_child(blurb)
    var row := HBoxContainer.new()
    row.position = Vector2(24.0, 98.0)
    row.add_theme_constant_override("separation", 10)
    panel.add_child(row)
    var colors := {"easy": Color("64ff8c"), "medium": Color("8fd3ff"), "hard": Color("ffcf72"), "expert": Color("ff5a5a")}
    for name in Difficulty.ORDER:
        var b := Button.new()
        b.text = String(Difficulty.PRESETS[name]["name"])
        b.custom_minimum_size = Vector2(186.0, 44.0)
        b.toggle_mode = true
        b.add_theme_font_size_override("font_size", 16)
        b.add_theme_color_override("font_color", colors[name])
        b.add_theme_color_override("font_pressed_color", Color.BLACK)
        b.add_theme_stylebox_override("pressed", _style(Color(colors[name]), Color(colors[name]).lightened(0.3)))
        b.pressed.connect(_pick_preset.bind(String(name)))
        row.add_child(b)
        preset_buttons[name] = b
    var grid := GridContainer.new()
    grid.columns = 3
    grid.position = Vector2(24.0, 160.0)
    grid.add_theme_constant_override("h_separation", 14)
    grid.add_theme_constant_override("v_separation", 10)
    panel.add_child(grid)
    for raw in Difficulty.SLIDERS:
        var s: Dictionary = raw
        var key := String(s["key"])
        var name_label := Label.new()
        name_label.text = String(s["name"]).to_upper()
        name_label.custom_minimum_size = Vector2(190.0, 0.0)
        name_label.tooltip_text = String(s["hint"])
        name_label.mouse_filter = Control.MOUSE_FILTER_PASS
        name_label.add_theme_font_size_override("font_size", 14)
        grid.add_child(name_label)
        var slide := HSlider.new()
        slide.min_value = float(s["min"])
        slide.max_value = float(s["max"])
        slide.step = float(s["step"])
        slide.custom_minimum_size = Vector2(420.0, 28.0)
        slide.tooltip_text = String(s["hint"])
        slide.editable = not locked.has(key)
        slide.value_changed.connect(_on_slider.bind(key))
        grid.add_child(slide)
        sliders[key] = slide
        var read := Label.new()
        read.custom_minimum_size = Vector2(150.0, 0.0)
        read.add_theme_font_size_override("font_size", 14)
        read.add_theme_color_override("font_color", Color("ffcf72"))
        read.set_meta("neon_skip", true)
        grid.add_child(read)
        readouts[key] = read
    var hint := Label.new()
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.position = Vector2(24.0, 560.0)
    hint.size = Vector2(792.0, 60.0)
    hint.add_theme_font_size_override("font_size", 13)
    hint.add_theme_color_override("font_color", Color("9fb4c0"))
    hint.text = "Hover a setting for what it does. 100% is the game as designed. Starting cash is fixed once a campaign starts; everything else can change any time from MENU > DIFFICULTY."
    panel.add_child(hint)
    meter_label = Label.new()
    meter_label.position = Vector2(24.0, 628.0)
    meter_label.add_theme_font_size_override("font_size", 14)
    panel.add_child(meter_label)
    meter = ProgressBar.new()
    meter.position = Vector2(24.0, 654.0)
    meter.size = Vector2(792.0, 18.0)
    meter.min_value = 0.0
    meter.max_value = 100.0
    meter.show_percentage = false
    panel.add_child(meter)
    var close := Button.new()
    close.text = "DONE  [Esc]"
    close.position = Vector2(680.0, 716.0)
    close.size = Vector2(136.0, 44.0)
    close.pressed.connect(func() -> void: visible = false)
    panel.add_child(close)
    _sync()

func open() -> void:
    _sync()
    visible = true

func set_values(v: Dictionary) -> void:
    values = Difficulty.normalize(v)
    _sync()

func _pick_preset(name: String) -> void:
    var next := Difficulty.preset(name)
    for k in locked:
        next[k] = values[k]
    values = Difficulty.normalize(next)
    _sync()
    _emit()

func _on_slider(v: float, key: String) -> void:
    if _syncing:
        return
    values[key] = v
    values = Difficulty.normalize(values)
    _sync()
    _emit()

func _emit() -> void:
    if on_change.is_valid():
        on_change.call(values.duplicate())

func _sync() -> void:
    _syncing = true
    var m := Difficulty.match_preset(values)
    title.text = "DIFFICULTY  //  %s" % Difficulty.label(values)
    blurb.text = String(Difficulty.PRESETS[m]["blurb"]) if m != "custom" else "Your own mix. Pick a preset to reset every slider."
    for name in preset_buttons:
        (preset_buttons[name] as Button).set_pressed_no_signal(name == m)
    for key in sliders:
        (sliders[key] as HSlider).set_value_no_signal(float(values[key]))
        (readouts[key] as Label).text = Difficulty.value_text(String(key), float(values[key])) + ("  (locked)" if locked.has(key) else "")
    var sc := Difficulty.score(values) * 100.0
    meter.value = sc
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color("64ff8c").lerp(Color("ff5a5a"), clampf(sc / 100.0, 0.0, 1.0))
    meter.add_theme_stylebox_override("fill", fill)
    meter_label.text = "OVERALL CHALLENGE  %d / 100" % int(roundf(sc))
    _syncing = false

func _unhandled_input(event: InputEvent) -> void:
    if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        visible = false
        get_viewport().set_input_as_handled()
