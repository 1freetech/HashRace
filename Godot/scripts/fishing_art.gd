extends RefCounted

# Draws the fishing gear and the fish from their two pictures
# (tools/generate_fishing_art.py) and what moves: the rod, the bobber, ripples.

const Fishing = preload("res://systems/fishing.gd")
const FISH_TEX: Texture2D = preload("res://art/fishing/fish_atlas.png")
const TACKLE_TEX: Texture2D = preload("res://art/fishing/tackle_atlas.png")
const CELL := Vector2(112.0, 64.0)
const COLUMNS := 5
## The order of the tackle picture.
const TACKLE: Array = ["cane", "spinning", "carbon", "worm", "lure", "dough", "cooler", "bobber"]

static func _cell(index: int) -> Rect2:
    return Rect2(Vector2(float(index % COLUMNS), float(index / COLUMNS)) * CELL, CELL)

static func fish_region(id: String) -> Rect2:
    return _cell(maxi(0, Fishing.species_index(id)))

static func tackle_region(id: String) -> Rect2:
    return _cell(maxi(0, TACKLE.find(id)))

## A picture centred in rect at a whole step of its size. shade: a silhouette.
static func draw_in(canvas: CanvasItem, tex: Texture2D, region: Rect2, rect: Rect2, tint: Color = Color.WHITE) -> void:
    var k := minf(rect.size.x / CELL.x, rect.size.y / CELL.y)
    if k >= 1.0:
        k = floorf(k * 2.0) / 2.0
    var size := CELL * k
    canvas.draw_texture_rect_region(tex, Rect2((rect.get_center() - size * 0.5).round(), size), region, tint)

static func draw_cooler(canvas: CanvasItem, foot: Vector2) -> void:
    # The cooler stands on row 54 of its cell, centred on column 56.
    canvas.draw_texture_rect_region(TACKLE_TEX, Rect2((foot - Vector2(56.0, 55.0)).round(), CELL), tackle_region("cooler"))

## A tapered rod bent from the hand to its tip, with its grip and reel.
static func draw_rod(canvas: CanvasItem, rod: Dictionary, hand: Vector2, way: Vector2, tip: Vector2, length: float, wind: float) -> void:
    var color: Color = rod["color"]
    var dark: Color = rod["dark"]
    var trim: Color = rod["trim"]
    var middle := hand + way * length * 0.56
    var pts := PackedVector2Array()
    for i in range(15):
        var k := float(i) / 14.0
        pts.append(hand.lerp(middle, k).lerp(middle.lerp(tip, k), k))
    for i in range(14):
        canvas.draw_line(pts[i], pts[i + 1], Color(0.05, 0.05, 0.05), lerpf(5.4, 2.6, float(i) / 13.0))
    for i in range(14):
        canvas.draw_line(pts[i], pts[i + 1], color if i % 5 != 4 or String(rod["id"]) != "cane" else dark, lerpf(3.4, 1.2, float(i) / 13.0))
    for i in range(9):
        var up := Vector2(0.0, -lerpf(0.9, 0.4, float(i) / 8.0))
        canvas.draw_line(pts[i] + up, pts[i + 1] + up, color.lightened(0.45), 0.9)
    var butt := hand - way * 17.0
    var front := hand + way * 9.0
    canvas.draw_line(butt, front, Color(0.05, 0.05, 0.05), 6.6)
    canvas.draw_line(butt + way, front - way, Color("c89a62") if String(rod["id"]) != "cane" else Color("6e4a2c"), 4.6)
    canvas.draw_line(butt + way + Vector2(0.0, -1.0), front - way + Vector2(0.0, -1.0), Color("e6c592") if String(rod["id"]) != "cane" else Color("a87a4a"), 1.4)
    if String(rod["id"]) == "cane":
        return
    for i: int in [4, 7, 10, 12]:
        canvas.draw_circle(pts[i] + Vector2(0.0, 2.4), 1.9, Color("cfd6da"))
        canvas.draw_circle(pts[i] + Vector2(0.0, 2.4), 0.9, dark)
    var reel := hand + way * 14.0 + Vector2(0.0, 6.5)
    canvas.draw_line(hand + way * 14.0, reel, Color("2a3036"), 2.6)
    canvas.draw_circle(reel, 5.6, Color("15191c"))
    canvas.draw_circle(reel, 4.4, trim)
    canvas.draw_circle(reel, 2.3, Color("eef2ea"))
    var crank := reel + Vector2(cos(wind), sin(wind)) * 6.4
    canvas.draw_line(reel, crank, Color("aab2b8"), 1.6)
    canvas.draw_circle(crank, 1.9, Color("15191c"))

static func draw_bobber(canvas: CanvasItem, at: Vector2, afloat: bool, dip: float, t: float) -> void:
    var sink := (dip * 9.0 + sin(t * 2.4) * 1.1) if afloat else 0.0
    var src := tackle_region("bobber")
    # Column 56, waterline on row 35 of the cell.
    var part := Rect2(src.position + Vector2(44.0, 20.0), Vector2(24.0, (17.0 if afloat else 24.0) - floorf(sink)))
    if part.size.y <= 1.0:
        return
    if afloat:
        _ellipse(canvas, at + Vector2(0.0, 1.0), 9.0, 3.4, Color(0.05, 0.16, 0.26, 0.34))
    canvas.draw_texture_rect_region(TACKLE_TEX, Rect2((at + Vector2(-12.0, -part.size.y + (1.0 if afloat else 14.0))).round(), part.size), part)
    if afloat:
        for side: float in [-1.0, 1.0]:
            canvas.draw_rect(Rect2((at + Vector2(side * 9.0 - 3.0, 0.0)).round(), Vector2(6.0, 1.0)), Color(0.88, 0.95, 0.97, 0.7), true)

static func draw_ring(canvas: CanvasItem, at: Vector2, r: float, alpha: float) -> void:
    var last := at + Vector2(r, 0.0)
    for i in range(1, 25):
        var a := TAU * float(i) / 24.0
        var p := at + Vector2(cos(a) * r, sin(a) * r * 0.40)
        if i % 6 != 0:
            canvas.draw_line(last, p, Color(0.86, 0.95, 0.98, alpha), 1.4)
        last = p

## A hole cut in the ice: slush round it, dark water in it.
static func draw_hole(canvas: CanvasItem, at: Vector2, t: float) -> void:
    _ellipse(canvas, at + Vector2(1.0, 2.0), 25.0, 11.0, Color("8fb0c0"))
    _ellipse(canvas, at, 24.0, 10.0, Color("f4fafc"))
    _ellipse(canvas, at + Vector2(0.0, 0.5), 18.0, 7.2, Color("7fa6b8"))
    _ellipse(canvas, at + Vector2(0.0, 1.5), 16.5, 6.0, Color("12384c"))
    var glint := roundf(sin(t * 0.9) * 4.0)
    canvas.draw_rect(Rect2((at + Vector2(-8.0 + glint, -1.0)).round(), Vector2(6.0, 1.0)), Color(0.55, 0.78, 0.86, 0.8), true)
    for p: Vector2 in [Vector2(-28.0, 4.0), Vector2(26.0, -3.0), Vector2(20.0, 9.0), Vector2(-20.0, -9.0)]:
        canvas.draw_rect(Rect2((at + p).round(), Vector2(5.0, 3.0)), Color("ffffff"), true)
        canvas.draw_rect(Rect2((at + p + Vector2(0.0, 3.0)).round(), Vector2(5.0, 1.0)), Color("a9c4d0"), true)

static func draw_shadow(canvas: CanvasItem, id: String, at: Vector2, k: float, flip: bool, t: float) -> void:
    var size := CELL * k * Vector2(1.0, 0.62)
    var rect := Rect2(at - size * 0.5 + Vector2(sin(t * 9.0) * 1.5, 0.0), size)
    if flip:
        rect.size.x = -rect.size.x
    canvas.draw_texture_rect_region(FISH_TEX, rect, fish_region(id), Color(0.02, 0.10, 0.17, 0.46))

## Hanging by the mouth from the line at a point, head up.
static func draw_hanging(canvas: CanvasItem, id: String, at: Vector2, k: float, swing: float) -> void:
    var fish := Fishing.is_fish(Fishing.species(id))
    canvas.draw_set_transform(at, (PI * 0.5 if fish else 0.0) + swing, Vector2(k, k))
    # The mouth is at (8, 33) of the cell; finds hang from the middle of the top.
    canvas.draw_texture_rect_region(FISH_TEX, Rect2(Vector2(-8.0, -33.0) if fish else Vector2(-56.0, -8.0), CELL), fish_region(id))
    canvas.draw_set_transform(Vector2.ZERO)

static func _ellipse(canvas: CanvasItem, c: Vector2, rx: float, ry: float, color: Color) -> void:
    var pts := PackedVector2Array()
    for i in range(22):
        var a := TAU * float(i) / 22.0
        pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
    canvas.draw_colored_polygon(pts, color)
