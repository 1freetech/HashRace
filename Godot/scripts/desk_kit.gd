extends CanvasLayer
## v0.226 Shared layout for the full-screen desks (mining pool, chip lab):
## a title, a summary line, tabs, a scrolling body of cards and a status
## line. Option rows show every choice as a button, mark the recommended
## one, and explain the selected one in plain words.

const GREEN := Color("64ff8c")
const RED := Color("ff5a5a")
const AMBER := Color("ffb347")
const GOLD := Color("ffd166")
const CYAN := Color("7fe3ff")
const DIM := Color("8a96a0")
const INK := Color("e8eef2")

var world: Node
var panel: Panel
var summary: Label
var status: Label
var scroll: ScrollContainer
var body: VBoxContainer
var tab := ""
var tab_buttons := {}
var close_key := ""

## A bar chart: pairs of [expected, actual] with labels.
class Bars extends Control:
    var rows: Array = []  # [label, expected, actual]
    var caption := ""
    func _draw() -> void:
        var font := get_theme_default_font()
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.08))
        if rows.is_empty():
            draw_string(font, Vector2(12, size.y * 0.5), "No months yet: the first month's blocks show here.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("8a96a0"))
            return
        var top := 0.0
        for r in rows:
            top = maxf(top, maxf(float(r[1]), float(r[2])))
        top = maxf(top, 1.0)
        var w := (size.x - 40.0) / float(rows.size())
        var base := size.y - 26.0
        for i in rows.size():
            var r: Array = rows[i]
            var x := 30.0 + w * float(i)
            var he := float(r[1]) / top * (base - 18.0)
            var ha := float(r[2]) / top * (base - 18.0)
            draw_rect(Rect2(x + w * 0.12, base - he, w * 0.34, he), Color(0.45, 0.55, 0.62, 0.8))
            var col := Color("64ff8c") if float(r[2]) >= float(r[1]) else Color("ff8a5a")
            draw_rect(Rect2(x + w * 0.5, base - ha, w * 0.34, ha), col)
            draw_string(font, Vector2(x + w * 0.1, size.y - 8.0), String(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8a96a0"))
        draw_string(font, Vector2(8, 14), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8a96a0"))

## A row of stages with the current one lit, and progress through it.
class Timeline extends Control:
    var stages: Array = []  # names
    var current := 0
    var progress := 0.0
    func _draw() -> void:
        var font := get_theme_default_font()
        var n := maxi(1, stages.size())
        var w := size.x / float(n)
        for i in n:
            var x := w * float(i)
            var r := Rect2(x + 3.0, 6.0, w - 6.0, 30.0)
            var done := i < current
            var now := i == current
            draw_rect(r, Color(0.1, 0.35, 0.18) if done else (Color(0.25, 0.2, 0.05) if now else Color(0.08, 0.1, 0.12)))
            if now:
                draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(progress, 0.0, 1.0), r.size.y)), Color(0.55, 0.42, 0.08))
                draw_rect(r, Color("ffd166"), false, 2.0)
            var label := ("✓ " if done else "") + String(stages[i])
            var col := Color("64ff8c") if done else (Color("ffd166") if now else Color("8a96a0"))
            draw_string(font, Vector2(x + 10.0, 27.0), label, HORIZONTAL_ALIGNMENT_LEFT, w - 14.0, 13, col)

func build(owner_world: Node, title_text: String, border: Color, tabs: Array, key_text: String) -> void:
    world = owner_world
    layer = 64
    visible = false
    panel = Panel.new()
    panel.position = Vector2(16.0, 14.0)
    panel.size = Vector2(1408.0, 872.0)
    panel.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.03, 0.04, 0.05, 1.0)
    box.border_color = border
    box.set_border_width_all(2)
    box.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    var title := _label(panel, Vector2(22.0, 12.0), Vector2(1100.0, 34.0), 26, Color("ff9f43"))
    title.text = title_text
    summary = _label(panel, Vector2(22.0, 48.0), Vector2(1360.0, 24.0), 16, CYAN)
    var x := 22.0
    for t in tabs:
        var w := maxf(240.0, 12.0 * float(String(t[1]).length()) + 24.0)
        var b := _button(panel, String(t[1]), Vector2(x, 80.0), Vector2(w, 32.0), set_tab.bind(String(t[0])))
        b.toggle_mode = true
        tab_buttons[String(t[0])] = b
        x += w + 8.0
    if tab == "" and not tabs.is_empty():
        tab = String(tabs[0][0])
    _button(panel, "CLOSE  [%s]" % key_text, Vector2(1236.0, 12.0), Vector2(150.0, 34.0), close)
    scroll = ScrollContainer.new()
    scroll.position = Vector2(22.0, 124.0)
    scroll.size = Vector2(1364.0, 690.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    body = VBoxContainer.new()
    body.custom_minimum_size = Vector2(1350.0, 0.0)
    body.add_theme_constant_override("separation", 8)
    scroll.add_child(body)
    status = _label(panel, Vector2(22.0, 820.0), Vector2(1364.0, 44.0), 14, AMBER)
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.clip_text = false

func _unhandled_input(event: InputEvent) -> void:
    if visible and event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        close()
        get_viewport().set_input_as_handled()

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

func card(tint: Color = Color(0.06, 0.08, 0.1), vertical: bool = false) -> BoxContainer:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(1350.0, 0.0)
    p.set_meta("neon_skip", true)
    var box := StyleBoxFlat.new()
    box.bg_color = tint
    box.set_corner_radius_all(6)
    box.content_margin_left = 14
    box.content_margin_right = 14
    box.content_margin_top = 10
    box.content_margin_bottom = 10
    p.add_theme_stylebox_override("panel", box)
    body.add_child(p)
    var h: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
    h.add_theme_constant_override("separation", 12 if not vertical else 6)
    p.add_child(h)
    return h

func text(parent: Control, t: String, width: float, font_size: int = 15, color: Color = INK) -> Label:
    var l := Label.new()
    l.text = t
    l.custom_minimum_size = Vector2(width, 0.0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    parent.add_child(l)
    return l

func act(parent: Control, t: String, enabled: bool, action: Callable, width: float = 160.0) -> Button:
    var b := Button.new()
    b.text = t
    b.custom_minimum_size = Vector2(width, 38.0)
    b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    b.focus_mode = Control.FOCUS_NONE
    b.disabled = not enabled
    b.add_theme_font_size_override("font_size", 13)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func heading(t: String, color: Color = GREEN) -> void:
    var l := Label.new()
    l.text = t
    l.add_theme_font_size_override("font_size", 18)
    l.add_theme_color_override("font_color", color)
    l.set_meta("neon_skip", true)
    body.add_child(l)

## One decision: a label, a button per option (the selected one lit, the
## recommended one starred) and the selected option's explanation.
## options: [[id, name, blurb]]
func option_row(label_text: String, options: Array, selected: String, recommended: String, pick: Callable, locked: Dictionary = {}) -> void:
    var c := card(Color(0.05, 0.07, 0.09), true)
    var top := HBoxContainer.new()
    top.add_theme_constant_override("separation", 10)
    c.add_child(top)
    text(top, label_text, 210.0, 15, CYAN)
    var blurb := ""
    for o in options:
        var id := String(o[0])
        var name := String(o[1]) + ("  ★" if id == recommended else "")
        var b := act(top, name, not locked.has(id), pick.bind(id), 0.0)
        b.custom_minimum_size = Vector2(maxf(150.0, 9.0 * float(name.length()) + 30.0), 36.0)
        if id == selected:
            b.set_meta("neon_skip", true)
            b.add_theme_color_override("font_color", GOLD)
            b.add_theme_color_override("font_hover_color", GOLD)
            var sb := StyleBoxFlat.new()
            sb.bg_color = Color(0.25, 0.2, 0.05)
            sb.border_color = GOLD
            sb.set_border_width_all(2)
            sb.set_corner_radius_all(4)
            b.add_theme_stylebox_override("normal", sb)
            b.add_theme_stylebox_override("hover", sb)
            blurb = String(o[2])
        if locked.has(id):
            b.tooltip_text = String(locked[id])
    var line := blurb
    if recommended != "":
        line += "   ★ = recommended"
    if locked.has(selected):
        line = "LOCKED: " + String(locked[selected])
    text(c, line, 1320.0, 13, DIM if not locked.has(selected) else RED)

func meter(parent: Control, frac: float, width: float, col: Color) -> void:
    var bar := ProgressBar.new()
    bar.custom_minimum_size = Vector2(width, 16.0)
    bar.max_value = 100.0
    bar.value = clampf(frac, 0.0, 1.0) * 100.0
    bar.show_percentage = false
    bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var fill := StyleBoxFlat.new()
    fill.bg_color = col
    bar.add_theme_stylebox_override("fill", fill)
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.12, 0.14, 0.16)
    bar.add_theme_stylebox_override("background", bg)
    parent.add_child(bar)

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

func do(result: Variant) -> void:
    status.text = String(result)
    refresh()

func money(v: float) -> String:
    return String(world.call("_v193_short", v))

func refresh() -> void:
    if world == null or not visible:
        return
    for id in tab_buttons.keys():
        (tab_buttons[id] as Button).button_pressed = id == tab
    for c in body.get_children():
        body.remove_child(c)
        c.queue_free()
    render()

## Subclasses draw their tabs here.
func render() -> void:
    pass
