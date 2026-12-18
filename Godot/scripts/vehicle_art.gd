extends RefCounted

# v0.205 The player's own vehicles, drawn with the rider in HQ City and on
# the region maps. Side views facing left/right, front and back views facing
# down/up. Every vehicle shares one scale with the traffic, sized against the
# characters (vehicle_scale.gd).
#
# The rider is drawn seated: the player's own sprite (the display atlas cell
# for the facing) cut at the hips sits on the seat, and the legs bend from the
# hips to the knees and down to the pegs or pedals, painted in the suit and
# boot colours read from that same sprite. In the car the driver is inside.

const GridScenery = preload("res://scripts/grid_scenery.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const Variants = preload("res://scripts/character_variants.gd")
const Palettes = preload("res://scripts/character_palettes.gd")

const TYRE := Color("1d2024")
const HUB := Color("8a9096")
const STEEL := Color("5d6469")
const SEAT := Color("15181c")
const GLASS := Color("27384a")
const GLASS_HI := Color("6d8aa3")
const LAMP := Color("ffe08a")
const TAIL := Color("ff4d4d")
const OUTLINE := Color(0.05, 0.055, 0.065)
## Where the sprite is cut for a seated rider: the hip line, in cell pixels
## (the 60x90 display cell: head and torso above, legs below).
const HIP_CELL_Y := 62.0

## Seat (hip) and foot-rest points in the vehicle's art pixels, for a rider
## facing right (mirrored for left). Scaled with the vehicle.
const SEATS := {
    "motorcycle": {"hip": Vector2(-8.0, -27.0), "knee": Vector2(1.0, -25.0), "foot": Vector2(-1.0, -12.0), "end_hip": -26.0, "end_foot": -13.0},
    "ebike": {"hip": Vector2(-8.0, -25.0), "knee": Vector2(1.0, -23.0), "foot": Vector2(-1.0, -10.0), "end_hip": -24.0, "end_foot": -9.0},
}

static var _colour_cache: Dictionary = {}

## Draws the vehicle at `foot` with the player seated on it. `atlas` is the
## player's display atlas (CharacterVariants.display_region cells); null
## draws the vehicle alone.
static func draw_ride(canvas: CanvasItem, foot: Vector2, kind: String, facing: String, col: Color, t: float, moving: bool, atlas: Texture2D) -> void:
    var p := foot.round()
    var k := VehicleScale.SCALE
    var side := facing in ["left", "right"]
    var right := facing == "right"
    var vehicle := func(draw: Callable) -> void:
        canvas.draw_set_transform(p, 0.0, Vector2(k, k))
        draw.call()
        canvas.draw_set_transform(Vector2.ZERO)
    vehicle.call(func() -> void: _shadow(canvas, Vector2.ZERO, 30.0 if kind == "car" else 22.0))
    match kind:
        "car":
            # Scales itself, exactly like the cars in traffic; the driver
            # sits inside.
            if side:
                GridScenery.draw_road_vehicle(canvas, p, right, "car", col, t, moving)
            else:
                vehicle.call(func() -> void: _car_end(canvas, Vector2.ZERO, col, facing == "down"))
        "motorcycle":
            if side:
                vehicle.call(func() -> void: _moto_side(canvas, Vector2.ZERO, right, col, t, moving))
                _seated_side(canvas, p, kind, right, atlas, t, moving)
                vehicle.call(func() -> void: _moto_bars_side(canvas, Vector2.ZERO, right, col))
            else:
                _seated_end(canvas, p, kind, facing, atlas)
                vehicle.call(func() -> void: _bike_end(canvas, Vector2.ZERO, col, facing == "down", true))
        _:
            if side:
                vehicle.call(func() -> void: _ebike_side(canvas, Vector2.ZERO, right, col, t, moving))
                _seated_side(canvas, p, kind, right, atlas, t, moving)
            else:
                _seated_end(canvas, p, kind, facing, atlas)
                vehicle.call(func() -> void: _bike_end(canvas, Vector2.ZERO, col, facing == "down", false))

## Where the rider's hips sit on a bike (screen point), for tests.
static func seat_point(foot: Vector2, kind: String, facing: String) -> Vector2:
    var seat: Dictionary = SEATS.get(kind, SEATS["ebike"])
    var k := VehicleScale.SCALE
    if facing in ["left", "right"]:
        var hip: Vector2 = seat["hip"]
        return foot.round() + Vector2(hip.x * (1.0 if facing == "right" else -1.0), hip.y) * k
    return foot.round() + Vector2(0.0, float(seat["end_hip"]) * k)

## The upper body (head, arms, torso) of the sprite with its hips at `hip`.
static func _upper_body(canvas: CanvasItem, hip: Vector2, facing: String, atlas: Texture2D) -> void:
    var cell := Variants.display_region(facing, 0)
    var s := Variants.WORLD_SCALE
    var src := Rect2(cell.position, Vector2(cell.size.x, HIP_CELL_Y))
    var dest := Rect2((hip - Vector2(float(Palettes.CAST_FOOT.x), HIP_CELL_Y) * s).round(), (src.size * s).round())
    canvas.draw_texture_rect_region(atlas, dest, src)

## One bent leg: hip -> knee -> foot, suit-coloured, with a boot.
static func _leg(canvas: CanvasItem, hip: Vector2, knee: Vector2, foot: Vector2, colours: Dictionary, toe: float) -> void:
    var pants: Color = colours["pants"]
    var boot: Color = colours["boot"]
    # As thick as the sprite's own legs (about 11 px on screen).
    canvas.draw_line(hip, knee, OUTLINE, 15.0)
    canvas.draw_line(knee, foot, OUTLINE, 14.0)
    canvas.draw_circle(knee, 7.5, OUTLINE)
    canvas.draw_line(hip, knee, pants, 11.0)
    canvas.draw_line(knee, foot, pants, 10.0)
    canvas.draw_circle(knee, 5.5, pants)
    # Boot: toe forward (toe = +1 right, -1 left, 0 straight on).
    var b := Rect2(foot + Vector2(-8.0 + toe * 4.0, -4.0), Vector2(16.0, 10.0))
    canvas.draw_rect(b.grow(2.0), OUTLINE, true)
    canvas.draw_rect(b, boot, true)
    canvas.draw_rect(Rect2(b.position, Vector2(b.size.x, 2.0)), boot.lightened(0.3), true)

## Side on: the leg bends forward over the bike to the peg or pedal (the
## pedal turns while riding), the upper body sits on the seat.
static func _seated_side(canvas: CanvasItem, p: Vector2, kind: String, right: bool, atlas: Texture2D, t: float, moving: bool) -> void:
    if atlas == null:
        return
    var seat: Dictionary = SEATS.get(kind, SEATS["ebike"])
    var k := VehicleScale.SCALE
    var dir := 1.0 if right else -1.0
    var at := func(v: Vector2) -> Vector2: return (p + Vector2(v.x * dir, v.y) * k).round()
    var hip: Vector2 = at.call(seat["hip"])
    var knee: Vector2 = at.call(seat["knee"])
    var foot: Vector2 = at.call(seat["foot"])
    if kind == "ebike" and moving:
        var a := t * 12.0
        foot += Vector2(cos(a), sin(a)) * 5.0
        knee += Vector2(0.0, sin(a) * 2.0)
    var colours := figure_colours(atlas)
    _leg(canvas, hip + Vector2(0.0, -2.0), knee, foot, colours, dir)
    _upper_body(canvas, hip, "right" if right else "left", atlas)

## Front or back: both legs bend out round the bike to the pegs; the bike's
## front (or tail) is drawn over them afterwards.
static func _seated_end(canvas: CanvasItem, p: Vector2, kind: String, facing: String, atlas: Texture2D) -> void:
    if atlas == null:
        return
    var seat: Dictionary = SEATS.get(kind, SEATS["ebike"])
    var k := VehicleScale.SCALE
    var hip := (p + Vector2(0.0, float(seat["end_hip"]) * k)).round()
    var foot_y := p.y + float(seat["end_foot"]) * k
    var colours := figure_colours(atlas)
    for sx in [-1.0, 1.0]:
        var h := hip + Vector2(8.0 * sx, -2.0)
        var knee := Vector2(hip.x + 19.0 * sx, hip.y + 10.0)
        var f := Vector2(hip.x + 17.0 * sx, foot_y)
        _leg(canvas, h, knee, f, colours, 0.0)
    _upper_body(canvas, hip, facing, atlas)

## The suit (trouser) and boot colours of the player's sprite, read once per
## atlas from the front-facing standing cell: the most common colour across
## the thighs and across the boots.
static func figure_colours(atlas: Texture2D) -> Dictionary:
    var id := atlas.get_instance_id()
    if _colour_cache.has(id):
        return _colour_cache[id]
    var out := {"pants": Color("e8ecef"), "boot": Color("3ad66b")}
    var img := atlas.get_image()
    if img != null:
        if img.is_compressed():
            img.decompress()
        var cell := Variants.display_region("down", 0)
        out["pants"] = _common(img, cell, 63, 70, out["pants"])
        out["boot"] = _common(img, cell, 79, 86, out["boot"])
    if _colour_cache.size() > 16:
        _colour_cache.clear()
    _colour_cache[id] = out
    return out

static func _common(img: Image, cell: Rect2, y0: int, y1: int, fallback: Color) -> Color:
    var counts := {}
    for y in range(y0, y1 + 1):
        for x in range(int(cell.size.x)):
            var px := Vector2i(int(cell.position.x) + x, int(cell.position.y) + y)
            if px.x >= img.get_width() or px.y >= img.get_height():
                continue
            var c := img.get_pixelv(px)
            if c.a < 0.8 or c.get_luminance() < 0.12:
                continue
            var key := c.to_html(false)
            counts[key] = int(counts.get(key, 0)) + 1
    var best := ""
    var n := 0
    for key in counts:
        if int(counts[key]) > n:
            n = int(counts[key])
            best = String(key)
    return Color(best) if best != "" else fallback

static func _shadow(canvas: CanvasItem, p: Vector2, rx: float) -> void:
    var pts := PackedVector2Array()
    for i in range(18):
        var a := TAU * float(i) / 18.0
        pts.append(p + Vector2(cos(a) * rx, -2.0 + sin(a) * 6.0))
    canvas.draw_colored_polygon(pts, Color(0.02, 0.03, 0.035, 0.3))

static func _wheel(canvas: CanvasItem, c: Vector2, r: float, t: float, moving: bool) -> void:
    canvas.draw_circle(c, r, TYRE)
    canvas.draw_circle(c, r - 3.0, Color("3a3f45"))
    canvas.draw_circle(c, 2.5, HUB)
    var a := (t * 14.0 if moving else 0.0)
    for k in range(3):
        var ang := a + TAU * float(k) / 3.0
        canvas.draw_line(c, c + Vector2(cos(ang), sin(ang)) * (r - 3.0), HUB, 1.0)

## Motorcycle side on: wheels, engine, tank and seat (the bars and the
## headlamp go on after the rider, in front of the hands).
static func _moto_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
    var s := 1.0 if right else -1.0
    var rear := p + Vector2(-20.0 * s, -10.0)
    var front := p + Vector2(21.0 * s, -10.0)
    _wheel(canvas, rear, 10.0, t, moving)
    _wheel(canvas, front, 10.0, t, moving)
    # Exhaust along the back, engine block between the wheels.
    canvas.draw_rect(Rect2(Vector2(p.x - 24.0 * s - (8.0 if right else 0.0), p.y - 17.0), Vector2(16.0, 4.0)), Color("b9c2c8"), true)
    canvas.draw_rect(Rect2(Vector2(p.x - 7.0, p.y - 21.0), Vector2(14.0, 10.0)), STEEL, true)
    canvas.draw_line(rear, p + Vector2(4.0 * s, -24.0), STEEL, 3.0)
    # Tank and seat.
    var tank := Rect2(Vector2(p.x + (0.0 if right else -14.0), p.y - 31.0), Vector2(14.0, 8.0))
    canvas.draw_rect(tank, col, true)
    canvas.draw_rect(Rect2(tank.position, Vector2(tank.size.x, 2.0)), col.lightened(0.35), true)
    canvas.draw_rect(Rect2(Vector2(p.x + (-17.0 if right else 3.0), p.y - 28.0), Vector2(14.0, 4.0)), SEAT, true)
    canvas.draw_rect(Rect2(Vector2(p.x + (-24.0 if right else 14.0), p.y - 26.0), Vector2(10.0, 4.0)), col.darkened(0.2), true)

static func _moto_bars_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color) -> void:
    var s := 1.0 if right else -1.0
    var fork_top := p + Vector2(15.0 * s, -34.0)
    canvas.draw_line(p + Vector2(21.0 * s, -10.0), fork_top, Color("c9cdd0"), 2.0)
    canvas.draw_line(fork_top, fork_top + Vector2(-7.0 * s, -2.0), SEAT, 2.0)
    canvas.draw_rect(Rect2(fork_top + Vector2((1.0 if right else -6.0), 1.0), Vector2(5.0, 5.0)), LAMP, true)
    canvas.draw_rect(Rect2(Vector2(p.x + (13.0 if right else -24.0), p.y - 22.0), Vector2(11.0, 3.0)), col, true)

## E-bike side on: thin wheels, a diamond frame, the battery on the down tube.
static func _ebike_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
    var s := 1.0 if right else -1.0
    var rear := p + Vector2(-17.0 * s, -9.0)
    var front := p + Vector2(18.0 * s, -9.0)
    for c in [rear, front]:
        canvas.draw_arc(c, 9.0, 0.0, TAU, 20, TYRE, 2.5)
        canvas.draw_circle(c, 2.0, HUB)
        var a := (t * 12.0 if moving else 0.0)
        canvas.draw_line(c + Vector2(cos(a), sin(a)) * 7.0, c - Vector2(cos(a), sin(a)) * 7.0, HUB, 1.0)
    var crank := p + Vector2(-1.0 * s, -10.0)
    var seat := p + Vector2(-8.0 * s, -25.0)
    var head := p + Vector2(12.0 * s, -26.0)
    for seg in [[rear, crank], [crank, seat], [seat, rear], [crank, head], [seat, head], [head, front]]:
        canvas.draw_line(seg[0], seg[1], col, 2.0)
    canvas.draw_line(crank, crank.lerp(head, 0.6), Color("30363d"), 4.0)
    canvas.draw_rect(Rect2(seat + Vector2(-5.0, -3.0), Vector2(10.0, 3.0)), SEAT, true)
    canvas.draw_line(head, head + Vector2(-4.0 * s, -5.0), SEAT, 2.0)

## A bike seen from the front (down) or back (up): the tyre, a fairing or
## mudguard over the rider's legs, the bars across, a lamp.
static func _bike_end(canvas: CanvasItem, p: Vector2, col: Color, front: bool, moto: bool) -> void:
    var tw := 8.0 if moto else 5.0
    canvas.draw_rect(Rect2(Vector2(p.x - tw * 0.5, p.y - 20.0), Vector2(tw, 20.0)), TYRE, true)
    var fw := 20.0 if moto else 12.0
    var body := Rect2(Vector2(p.x - fw * 0.5, p.y - (34.0 if moto else 28.0)), Vector2(fw, 16.0 if moto else 10.0))
    canvas.draw_rect(body, col, true)
    canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 2.0)), col.lightened(0.3), true)
    var bar_y := body.position.y - 1.0
    canvas.draw_line(Vector2(p.x - (16.0 if moto else 12.0), bar_y), Vector2(p.x + (16.0 if moto else 12.0), bar_y), SEAT, 2.0)
    if front:
        canvas.draw_circle(Vector2(p.x, body.position.y + 6.0), 3.5 if moto else 2.5, LAMP)
    else:
        canvas.draw_rect(Rect2(Vector2(p.x - 4.0, body.end.y - 5.0), Vector2(8.0, 3.0)), TAIL, true)

## The car from the front (down) or back (up): body, cabin and windscreen,
## lamps, tyres at the corners. The driver sits inside.
static func _car_end(canvas: CanvasItem, p: Vector2, col: Color, front: bool) -> void:
    for dx in [-25.0, 17.0]:
        canvas.draw_rect(Rect2(Vector2(p.x + dx, p.y - 10.0), Vector2(8.0, 10.0)), TYRE, true)
    var body := Rect2(Vector2(p.x - 30.0, p.y - 34.0), Vector2(60.0, 26.0))
    canvas.draw_rect(body, col, true)
    canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 3.0)), col.lightened(0.3), true)
    var cabin := Rect2(Vector2(p.x - 22.0, p.y - 52.0), Vector2(44.0, 18.0))
    canvas.draw_rect(cabin, col.darkened(0.15), true)
    var glass := cabin.grow(-3.0)
    canvas.draw_rect(glass, GLASS, true)
    canvas.draw_rect(Rect2(glass.position, Vector2(glass.size.x, 3.0)), GLASS_HI, true)
    if front:
        canvas.draw_rect(Rect2(Vector2(p.x - 9.0, p.y - 24.0), Vector2(18.0, 6.0)), Color("1c2228"), true)
        for dx2 in [-26.0, 19.0]:
            canvas.draw_rect(Rect2(Vector2(p.x + dx2, p.y - 27.0), Vector2(7.0, 5.0)), LAMP, true)
    else:
        canvas.draw_rect(Rect2(Vector2(p.x - 12.0, p.y - 22.0), Vector2(24.0, 6.0)), Color("e6e6e0"), true)
        for dx3 in [-27.0, 21.0]:
            canvas.draw_rect(Rect2(Vector2(p.x + dx3, p.y - 28.0), Vector2(6.0, 6.0)), TAIL, true)
    canvas.draw_rect(Rect2(Vector2(p.x - 30.0, p.y - 12.0), Vector2(60.0, 4.0)), Color("8a8f94"), true)
