extends HBoxContainer

# Camera buttons under the minimap: step back, step in, and all nine maps.

signal zoom_in_pressed
signal zoom_out_pressed

const WIDTH := 120.0
const HEIGHT := 28.0

func _init() -> void:
    name = "CameraBar"
    add_theme_constant_override("separation", 3)

func _ready() -> void:
    size = Vector2(WIDTH, HEIGHT)
    _button("-", 30.0, "Zoom out (- or mouse wheel)").pressed.connect(func() -> void: zoom_out_pressed.emit())
    _button("+", 30.0, "Zoom in (= or mouse wheel)").pressed.connect(func() -> void: zoom_in_pressed.emit())
    _button("ALL", 54.0, "See 2-3 regions or the whole game map").pressed.connect(func() -> void: WorldAtlas.open())

func _button(text: String, width: float, tip: String) -> Button:
    var b := Button.new()
    b.text = text
    b.tooltip_text = tip
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 14)
    b.custom_minimum_size = Vector2(width, HEIGHT)
    add_child(b)
    return b
