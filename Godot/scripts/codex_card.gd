extends Control

# v0.195 hover codex: a small card beside the mouse saying who owns what
# under it: the land, the site, the pod and the machines, and who pays for
# the power. The card data comes from world.rgn_codex():
#   {"title", "subtitle", "accent", "rows": [[label, value, color], ...]}

const WIDTH := 392.0
const PAD := 12.0
const LABEL_W := 86.0
const TITLE_SIZE := 16
const SUB_SIZE := 11
const LABEL_SIZE := 11
const VALUE_SIZE := 12
const LINE := 16.0

var card: Dictionary = {}
var _rows_h: Array = []

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = Vector2(WIDTH, 80.0)

## Lay the card out for new data and show it.
func show_card(data: Dictionary) -> void:
    card = data
    if card.is_empty():
        visible = false
        return
    var font := ThemeDB.fallback_font
    var value_w := WIDTH - PAD * 2.0 - LABEL_W
    _rows_h.clear()
    var h := PAD + 22.0 + 18.0 + 8.0
    for r in card.get("rows", []):
        var row: Array = r
        var text_h := font.get_multiline_string_size(String(row[1]), HORIZONTAL_ALIGNMENT_LEFT, value_w, VALUE_SIZE).y
        var lines := maxf(1.0, roundf(text_h / font.get_height(VALUE_SIZE)))
        var rh := lines * LINE + 5.0
        _rows_h.append(rh)
        h += rh
    size = Vector2(WIDTH, h + PAD - 4.0)
    visible = true
    queue_redraw()

## Beside the mouse, flipped to stay on screen.
func place_near(mouse: Vector2, screen: Vector2) -> void:
    var p := mouse + Vector2(22.0, 20.0)
    if p.x + size.x > screen.x - 8.0:
        p.x = mouse.x - size.x - 18.0
    if p.y + size.y > screen.y - 8.0:
        p.y = maxf(8.0, screen.y - size.y - 8.0)
    position = p.round()

func _draw() -> void:
    if card.is_empty():
        return
    var font := ThemeDB.fallback_font
    var accent: Color = card.get("accent", Color("8fd3ff"))
    var r := Rect2(Vector2.ZERO, size)
    draw_rect(Rect2(r.position + Vector2(5.0, 6.0), r.size), Color(0.0, 0.0, 0.0, 0.35), true)
    draw_rect(r, Color("071018f2"), true)
    draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), accent, true)
    draw_rect(r, accent.darkened(0.25), false, 2.0)
    # Header: a small CODEX tag, the title and what it is.
    var tag := "CODEX"
    var tag_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 10.0
    var tag_rect := Rect2(Vector2(size.x - PAD - tag_w, PAD - 2.0), Vector2(tag_w, 15.0))
    draw_rect(tag_rect, Color(accent.r, accent.g, accent.b, 0.22), true)
    draw_string(font, tag_rect.position + Vector2(5.0, 11.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, accent)
    draw_string(font, Vector2(PAD, PAD + 14.0), String(card.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 3.0 - tag_w, TITLE_SIZE, accent)
    draw_string(font, Vector2(PAD, PAD + 32.0), String(card.get("subtitle", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2.0, SUB_SIZE, Color("9fb3b8"))
    var y := PAD + 22.0 + 18.0 + 8.0
    draw_rect(Rect2(Vector2(PAD, y - 5.0), Vector2(size.x - PAD * 2.0, 1.0)), Color(accent.r, accent.g, accent.b, 0.35), true)
    var rows: Array = card.get("rows", [])
    for i in range(rows.size()):
        var row: Array = rows[i]
        var color: Color = row[2] if row.size() > 2 else Color("dffaff")
        draw_string(font, Vector2(PAD, y + 12.0), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 6.0, LABEL_SIZE, Color(accent.r, accent.g, accent.b, 0.9))
        draw_multiline_string(font, Vector2(PAD + LABEL_W, y + 12.0), String(row[1]), HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2.0 - LABEL_W, VALUE_SIZE, -1, color)
        y += float(_rows_h[i]) if i < _rows_h.size() else LINE
