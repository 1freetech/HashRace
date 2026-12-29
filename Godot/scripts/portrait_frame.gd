extends Control
## A character portrait in a lit frame: a night skyline in the person's own
## colour, the portrait standing in front of it, and a neon border. Used by
## the scouting reports and by the dialog box. Set "backdrop_only" to draw
## just the scene behind a portrait that something else draws.

const BUILDING_GAP := 3.0

var texture: Texture2D
var accent := Color("39ff14")
var initials := ""
var backdrop_only := false

func show_person(new_texture: Texture2D, new_accent: Color, person_name: String = "") -> void:
    texture = new_texture
    accent = new_accent
    initials = ""
    for part in person_name.split(" ", false):
        if initials.length() < 2:
            initials += String(part).substr(0, 1).to_upper()
    queue_redraw()

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    clip_contents = true
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## The scene behind a portrait: sky, halo and mining halls in one colour.
static func paint_scene(c: CanvasItem, area: Vector2, accent: Color) -> void:
    var w := area.x
    var h := area.y
    # Near black at the top, the person's colour low on the horizon.
    var top := accent.darkened(0.93)
    var low := accent.darkened(0.55)
    c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]),
        PackedColorArray([top, top, low, low]))
    # A soft halo behind the head.
    for i in range(5):
        c.draw_circle(Vector2(w * 0.5, h * 0.52), minf(w, h) * (0.60 - float(i) * 0.08), Color(accent.r, accent.g, accent.b, 0.045))
    # Mining halls on the skyline, some windows lit.
    var x := -4.0
    var k := absi(accent.to_rgba32()) % 97
    var wall := accent.darkened(0.86)
    while x < w:
        var bw := 14.0 + float((k * 37) % 15)
        var bh := h * (0.18 + float((k * 53) % 22) * 0.01)
        c.draw_rect(Rect2(x, h - bh, minf(bw, w - x), bh), wall)
        for wy in range(2):
            for wx in range(int(bw / 7.0)):
                if (k + wx * 3 + wy * 5) % 4 != 0 and x + 6.0 + float(wx) * 7.0 < w:
                    c.draw_rect(Rect2(x + 3.0 + float(wx) * 7.0, h - bh + 5.0 + float(wy) * 8.0, 3.0, 3.0), Color(accent.r, accent.g, accent.b, 0.5))
        x += bw + BUILDING_GAP
        k += 1

func _draw() -> void:
    var w := size.x
    var h := size.y
    paint_scene(self, size, accent)
    if not backdrop_only:
        if texture != null:
            var ts := texture.get_size()
            var s := minf((w - 8.0) / ts.x, (h - 10.0) / ts.y)
            draw_texture_rect(texture, Rect2(Vector2((w - ts.x * s) * 0.5, h - ts.y * s).round(), (ts * s).round()), false)
        elif initials != "":
            var font := ThemeDB.fallback_font
            var fs := int(h * 0.34)
            draw_string_outline(font, Vector2(0.0, h * 0.60), initials, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 8, Color(0.0, 0.0, 0.0, 0.6))
            draw_string(font, Vector2(0.0, h * 0.60), initials, HORIZONTAL_ALIGNMENT_CENTER, w, fs, accent.lightened(0.25))
    # Border with bright corners.
    draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(accent.r, accent.g, accent.b, 0.55), false, 2.0)
    var c := accent.lightened(0.35)
    var n := minf(18.0, w * 0.16)
    for corner in [[Vector2(1, 1), Vector2(1, 0), Vector2(0, 1)], [Vector2(w - 1.0, 1), Vector2(-1, 0), Vector2(0, 1)],
            [Vector2(1, h - 1.0), Vector2(1, 0), Vector2(0, -1)], [Vector2(w - 1.0, h - 1.0), Vector2(-1, 0), Vector2(0, -1)]]:
        var at: Vector2 = corner[0]
        draw_line(at, at + (corner[1] as Vector2) * n, c, 3.0)
        draw_line(at, at + (corner[2] as Vector2) * n, c, 3.0)
