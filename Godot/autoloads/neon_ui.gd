extends Node

# Neon UI: every dialogue, description and HUD box shows neon words on black.
# Titles and warnings are neon orange, all other text is neon green, panels
# and buttons have black backgrounds with neon borders.
#
# The game's UI is built in many places, so instead of styling each box this
# restyles every Control as it enters the tree, in every scene. A slow sweep
# catches labels whose colour code changes later (status lines that turn red
# or yellow): those are mapped again, so warnings stay orange.

const GREEN := Color("39ff14")
const ORANGE := Color("ff7a1a")
const BLACK := Color(0.0, 0.0, 0.0, 0.97)
const BUTTON_BLACK := Color(0.02, 0.02, 0.02, 0.96)
const BUTTON_HOVER := Color(0.08, 0.04, 0.0, 0.96)
const TITLE_SIZE := 16
## Framed panels and hovered buttons give off a little of their own light.
const GLOW_SIZE := 9
const GLOW_ALPHA := 0.20
const SWEEP_SECONDS := 0.75

var enabled := true
var _sweep := 0.0

func _ready() -> void:
    get_tree().root.theme = _base_theme()
    get_tree().node_added.connect(_on_node_added)
    _restyle_tree(get_tree().root)

## Defaults for anything built without its own colours: tooltips, popup
## menus from dropdowns, and plain labels and panels.
func _base_theme() -> Theme:
    var theme := Theme.new()
    theme.set_color("font_color", "Label", GREEN)
    theme.set_color("font_color", "TooltipLabel", GREEN)
    theme.set_stylebox("panel", "TooltipPanel", _box(BLACK, GREEN, 1))
    theme.set_stylebox("panel", "Panel", _box(BLACK, GREEN, 2))
    _theme_popup(theme)
    return theme

static func _theme_popup(theme: Theme) -> void:
    theme.set_stylebox("panel", "PopupMenu", _box(BLACK, GREEN, 1))
    theme.set_stylebox("hover", "PopupMenu", _box(Color(0.12, 0.05, 0.0, 1.0), ORANGE, 1))
    theme.set_color("font_color", "PopupMenu", GREEN)
    theme.set_color("font_hover_color", "PopupMenu", ORANGE)
    theme.set_color("font_disabled_color", "PopupMenu", Color(GREEN.r, GREEN.g, GREEN.b, 0.35))
    theme.set_color("font_separator_color", "PopupMenu", ORANGE)

func _on_node_added(node: Node) -> void:
    if enabled and node is PopupMenu:
        var popup := node as PopupMenu
        popup.add_theme_stylebox_override("panel", _box(BLACK, GREEN, 1))
        popup.add_theme_stylebox_override("hover", _box(Color(0.12, 0.05, 0.0, 1.0), ORANGE, 1))
        popup.add_theme_color_override("font_color", GREEN)
        popup.add_theme_color_override("font_hover_color", ORANGE)
        return
    if enabled and node is Control:
        # Styles are often set just after add_child; restyle at frame end.
        # By id: a node freed this same frame must not reach the call.
        _restyle_id.call_deferred(node.get_instance_id())

func _restyle_id(id: int) -> void:
    var node := instance_from_id(id) as Node
    if node != null:
        _restyle(node)

func _process(delta: float) -> void:
    if not enabled:
        return
    _sweep -= delta
    if _sweep > 0.0:
        return
    _sweep = SWEEP_SECONDS
    for node in get_tree().get_nodes_in_group(&"neon_label"):
        var label := node as Label
        if label != null and label.is_visible_in_tree():
            _style_label(label)

func _restyle_tree(node: Node) -> void:
    if node is Control:
        _restyle(node)
    for child in node.get_children():
        _restyle_tree(child)

func _restyle(node: Node) -> void:
    if not is_instance_valid(node) or bool(node.get_meta("neon_skip", false)):
        return
    if node is Button:
        _style_button(node as Button)
    elif node is Label:
        _style_label(node as Label)
    elif node is RichTextLabel:
        var rich := node as RichTextLabel
        rich.add_theme_color_override("default_color", GREEN)
    elif node is LineEdit:
        var edit := node as LineEdit
        edit.add_theme_color_override("font_color", GREEN)
        edit.add_theme_stylebox_override("normal", _box(BUTTON_BLACK, GREEN, 1))
    elif node is Panel or node is PanelContainer:
        _style_panel(node as Control)

## Orange for titles and warnings, green for everything else.
static func neon_for(color: Color, font_size: int, text: String) -> Color:
    # Big short single lines are titles; long text at any size is body text.
    if font_size >= TITLE_SIZE and text.length() <= 48 and not text.contains("\n"):
        return ORANGE
    if text.length() > 0 and text.length() <= 48 and text == text.to_upper() and text.strip_edges().length() > 2 \
            and text.to_lower() != text:
        return ORANGE
    # Reds, oranges and yellows carry warnings and highlights.
    if color.s >= 0.45 and color.v >= 0.35 and (color.h <= 0.17 or color.h >= 0.93):
        return ORANGE
    return GREEN

## Re-run whenever the label changes: its text decides title or body, and a
## colour set by game code (a status turning red) is read as the new source.
func _style_label(label: Label) -> void:
    var current: Color = label.get_theme_color("font_color")
    var source := current
    if label.has_meta("neon_color") and current.is_equal_approx(Color(label.get_meta("neon_color"))):
        source = Color(label.get_meta("neon_source", current))
    var size := label.get_theme_font_size("font_size")
    var neon := neon_for(source, size, label.text)
    neon.a = source.a
    label.set_meta("neon_source", source)
    if not current.is_equal_approx(neon):
        label.add_theme_color_override("font_color", neon)
    label.set_meta("neon_color", neon)
    # Labels that paint their own chip (tags, badges) get a black chip.
    var chip := label.get_theme_stylebox("normal") as StyleBoxFlat
    if chip != null and chip.bg_color.a >= 0.25 and not bool(label.get_meta("neon_chip", false)):
        var black := chip.duplicate() as StyleBoxFlat
        black.bg_color = Color(0.0, 0.0, 0.0, 1.0)
        black.border_color = neon
        black.set_border_width_all(1)
        label.add_theme_stylebox_override("normal", black)
        label.set_meta("neon_chip", true)
    if not label.is_in_group(&"neon_label"):
        label.add_to_group(&"neon_label")

func _style_button(button: Button) -> void:
    for state in ["font_color", "font_focus_color"]:
        button.add_theme_color_override(state, GREEN)
    for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
        button.add_theme_color_override(state, ORANGE)
    button.add_theme_color_override("font_disabled_color", Color(GREEN.r, GREEN.g, GREEN.b, 0.35))
    button.add_theme_stylebox_override("normal", _box(BUTTON_BLACK, Color(GREEN.r, GREEN.g, GREEN.b, 0.75), 1))
    button.add_theme_stylebox_override("hover", _box(BUTTON_HOVER, ORANGE, 2))
    button.add_theme_stylebox_override("pressed", _box(BUTTON_HOVER, ORANGE, 2))
    button.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), ORANGE, 1))
    button.add_theme_stylebox_override("disabled", _box(BUTTON_BLACK, Color(GREEN.r, GREEN.g, GREEN.b, 0.25), 1))

func _style_panel(panel: Control) -> void:
    var key := "panel"
    var current := panel.get_theme_stylebox(key)
    var flat := current as StyleBoxFlat
    if flat == null:
        if current is StyleBoxEmpty:
            return
        panel.add_theme_stylebox_override(key, _box(BLACK, GREEN, 2))
        return
    # Leave see-through layout containers see-through.
    if flat.bg_color.a < 0.25 and flat.border_width_top == 0:
        return
    var neon := flat.duplicate() as StyleBoxFlat
    neon.bg_color = Color(0.0, 0.0, 0.0, maxf(flat.bg_color.a, 0.95))
    if flat.border_width_top > 0 or flat.border_width_left > 0:
        neon.border_color = ORANGE if _is_warning(flat.border_color) else GREEN
        if maxi(flat.border_width_top, flat.border_width_left) >= 2:
            _glow(neon)
    panel.add_theme_stylebox_override(key, neon)

static func _is_warning(color: Color) -> bool:
    return color.s >= 0.45 and color.v >= 0.35 and (color.h <= 0.17 or color.h >= 0.93)

static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.border_color = border
    box.set_border_width_all(width)
    box.set_corner_radius_all(4)
    box.content_margin_left = 6.0
    box.content_margin_right = 6.0
    box.content_margin_top = 2.0
    box.content_margin_bottom = 2.0
    if width >= 2 and bg.a > 0.0:
        _glow(box)
    return box

static func _glow(box: StyleBoxFlat) -> void:
    box.shadow_color = Color(box.border_color.r, box.border_color.g, box.border_color.b, GLOW_ALPHA)
    box.shadow_size = GLOW_SIZE
    box.shadow_offset = Vector2.ZERO
