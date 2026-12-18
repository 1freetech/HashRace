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
const VehicleParts = preload("res://scripts/vehicle_parts.gd")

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

# ---------------------------------------------------------------------------
# v0.206 Bike and car-end art in detail (shared parts: vehicle_parts.gd).
# Drawn at art size round the ground point; draw_ride scales it.
# ---------------------------------------------------------------------------

## Motorcycle side on: cast wheels with disc brakes, the fork, swing arm,
## engine and exhaust, tank, seat and tail (the bars and headlamp go on
## after the rider, in front of the hands).
static func _moto_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    var rear: Vector2 = P.call(-20.0, -10.0)
    var front: Vector2 = P.call(21.0, -10.0)
    # Swing arm and chain line.
    canvas.draw_line(rear, P.call(-3.0, -15.0), Color("3a3f44"), 2.4)
    canvas.draw_line(rear + Vector2(0, -2), P.call(-3.0, -17.0), Color("15181a"), 0.7)
    for c: Vector2 in [rear, front]:
        VehicleParts.wheel(canvas, c, 10.0, t, moving, 3, Color("4a5056"))
        canvas.draw_arc(c, 4.4, 0.0, TAU, 16, Color("aeb4b9"), 1.0)
    # Engine: cylinder fins, crankcase, the exhaust sweeping back.
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[-8, -24], [7, -24], [9, -14], [-6, -12]]), Color("8a9096"), Color("3a3f44"), -24.0, -12.0)
    for k in range(4):
        canvas.draw_line(P.call(-5.0 + float(k) * 3.5, -23.0), P.call(-4.0 + float(k) * 3.5, -16.0), Color("5d6469"), 0.7)
    canvas.draw_line(P.call(4.0, -13.0), P.call(-14.0, -12.0), Color("c9cdd0"), 2.2)
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[-14, -14.5], [-27, -17], [-28, -13.5], [-14, -10.5]]), Color("e4e8ea"), Color("8a9096"), -17.0, -10.5)
    canvas.draw_rect(VehicleParts.rc(p, s, -29.0, -17.0, 2.0, 3.5), Color("3a3f44"), true)
    # Frame from the steering head down to the swing-arm pivot.
    canvas.draw_line(P.call(14.0, -30.0), P.call(-3.0, -17.0), STEEL, 2.0)
    # Tank, seat, tail with its lamp, rear mudguard.
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[-1, -27], [3, -32], [13, -32], [15, -27], [10, -24], [0, -24]]), col.lightened(0.35), col.darkened(0.25), -32.0, -24.0)
    canvas.draw_line(P.call(3.5, -31.0), P.call(12.0, -31.0), Color(1, 1, 1, 0.55), 0.8)
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[-17, -27.5], [-1, -27.5], [-1, -24.5], [-15, -24]]), Color("2a2e33"), SEAT, -27.5, -24.0)
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[-17, -27.5], [-27, -29], [-25, -24.5], [-15, -24]]), col.lightened(0.2), col.darkened(0.3), -29.0, -24.0)
    VehicleParts.lamp(canvas, VehicleParts.rc(p, s, -28.0, -29.0, 2.0, 2.5), VehicleParts.TAIL)
    canvas.draw_arc(rear, 12.0, PI * 1.05 if right else PI * 1.55, PI * 1.45 if right else PI * 1.95, 8, col.darkened(0.2), 1.6)

static func _moto_bars_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    # Telescopic fork (chrome stanchions into dark sliders), front mudguard.
    canvas.draw_line(P.call(15.0, -34.0), P.call(18.0, -21.0), Color("d5dadd"), 2.0)
    canvas.draw_line(P.call(18.0, -21.0), P.call(21.0, -10.0), Color("3a3f44"), 2.4)
    canvas.draw_arc(P.call(21.0, -10.0), 12.0, PI * 1.25 if right else PI * 1.35, PI * 1.65 if right else PI * 1.75, 8, col.darkened(0.15), 1.6)
    # Bars, grip, mirror, headlamp in its nacelle.
    canvas.draw_line(P.call(15.0, -34.0), P.call(9.0, -36.0), SEAT, 1.6)
    canvas.draw_line(P.call(13.0, -35.0), P.call(12.0, -39.0), Color("3a3f44"), 0.7)
    canvas.draw_rect(VehicleParts.rc(p, s, 10.5, -40.5, 3.0, 2.0), Color("3a3f44"), true)
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[15, -33], [21, -33], [22, -28], [16, -27]]), col.lightened(0.2), col.darkened(0.3), -33.0, -27.0)
    VehicleParts.lamp(canvas, VehicleParts.rc(p, s, 20.0, -32.0, 2.5, 3.0), LAMP)

## E-bike side on: spoked wheels, a diamond frame with the battery on the
## down tube and the hub motor, chain, crank, saddle, bars, lights.
static func _ebike_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    var rear: Vector2 = P.call(-17.0, -9.0)
    var front: Vector2 = P.call(18.0, -9.0)
    var spin := t * 12.0 if moving else 0.0
    for c: Vector2 in [rear, front]:
        canvas.draw_arc(c, 9.0, 0.0, TAU, 28, TYRE, 2.2)
        canvas.draw_arc(c, 7.6, 0.0, TAU, 28, Color("9aa2a6"), 0.7)
        for k in range(12):
            var a := spin + TAU * float(k) / 12.0
            canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * 7.4, Color("aeb4b9"), 0.35)
        canvas.draw_circle(c, 1.4, HUB)
    canvas.draw_circle(rear, 3.0, Color("2a2e33"))
    canvas.draw_circle(rear, 1.6, Color("5d6469"))
    var crank: Vector2 = P.call(-1.0, -10.0)
    var seat: Vector2 = P.call(-8.0, -25.0)
    var head: Vector2 = P.call(12.0, -26.0)
    # Chain from the chainring to the hub.
    canvas.draw_line(crank + Vector2(0, -2.2), rear + Vector2(0, -1.5), Color("3a3f44"), 0.6)
    canvas.draw_line(crank + Vector2(0, 2.2), rear + Vector2(0, 1.5), Color("3a3f44"), 0.6)
    canvas.draw_circle(crank, 2.6, Color("5d6469"))
    canvas.draw_circle(crank, 1.2, Color("aeb4b9"))
    # Frame tubes, lit along the top.
    for seg in [[rear, crank], [crank, seat], [seat, rear], [crank, head], [seat, head], [head, front]]:
        canvas.draw_line(seg[0], seg[1], col.darkened(0.2), 2.2)
        canvas.draw_line(seg[0] + Vector2(0, -0.5), seg[1] + Vector2(0, -0.5), col.lightened(0.25), 0.8)
    # Battery pack on the down tube with its charge LEDs.
    var b0: Vector2 = crank.lerp(head, 0.18)
    var b1: Vector2 = crank.lerp(head, 0.72)
    canvas.draw_line(b0, b1, Color("1d2024"), 4.4)
    canvas.draw_line(b0 + Vector2(0, -1.2), b1 + Vector2(0, -1.2), Color("3a3f44"), 1.0)
    for k in range(3):
        canvas.draw_circle(b0.lerp(b1, 0.55 + float(k) * 0.12) + Vector2(0, 0.6), 0.5, Color("6dff9a"))
    # Saddle, seat post, bars, front lamp and rear reflector.
    VehicleParts.shaded(canvas, VehicleParts.pts(p, s, [[-13, -27.5], [-3, -27.5], [-4, -25.2], [-12, -25.5]]), Color("2a2e33"), SEAT, -27.5, -25.2)
    canvas.draw_line(head, head + Vector2(-3.0 * s, -6.0), Color("3a3f44"), 1.4)
    canvas.draw_line(head + Vector2(-3.0 * s, -6.0), head + Vector2(-7.0 * s, -6.0), SEAT, 1.6)
    VehicleParts.lamp(canvas, VehicleParts.rc(p, s, 13.5, -24.5, 2.0, 2.0), LAMP)
    canvas.draw_rect(VehicleParts.rc(p, s, -15.0, -20.0, 1.6, 1.6), VehicleParts.TAIL, true)
    # Mudguards.
    canvas.draw_arc(rear, 10.5, PI * 1.05 if right else PI * 1.45, PI * 1.55 if right else PI * 1.95, 8, Color("2a2e33"), 1.0)
    canvas.draw_arc(front, 10.5, PI * 1.45 if right else PI * 1.05, PI * 1.95 if right else PI * 1.55, 8, Color("2a2e33"), 1.0)

## A bike seen from the front (down) or back (up): the tyre, a fairing or
## mudguard over the rider's legs, the bars across, mirrors, lamps.
static func _bike_end(canvas: CanvasItem, p: Vector2, col: Color, front: bool, moto: bool) -> void:
    var tw := 7.0 if moto else 3.5
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-tw * 0.5, -20.0), p + Vector2(tw * 0.5, -20.0), p + Vector2(tw * 0.5, 0.0), p + Vector2(-tw * 0.5, 0.0)]), Color("3a3f44"), TYRE, -20.0, 0.0)
    for k in range(4):
        canvas.draw_line(p + Vector2(-tw * 0.5, -3.0 - float(k) * 4.0), p + Vector2(tw * 0.5, -3.0 - float(k) * 4.0), Color("0a0b0d"), 0.6)
    if moto:
        # Fork legs either side of the tyre.
        for sx: float in [-1.0, 1.0]:
            canvas.draw_line(p + Vector2(sx * 5.0, -30.0), p + Vector2(sx * 5.0, -10.0), Color("d5dadd") if front else Color("3a3f44"), 1.6)
        var body := PackedVector2Array([p + Vector2(-11, -35), p + Vector2(11, -35), p + Vector2(10, -20), p + Vector2(4, -17), p + Vector2(-4, -17), p + Vector2(-10, -20)])
        VehicleParts.shaded(canvas, body, col.lightened(0.3), col.darkened(0.3), -35.0, -17.0)
        canvas.draw_line(p + Vector2(-10, -34.5), p + Vector2(10, -34.5), Color(1, 1, 1, 0.5), 0.8)
        if front:
            VehicleParts.glass(canvas, p + Vector2(-7, -42), p + Vector2(7, -42), p + Vector2(9, -35), p + Vector2(-9, -35))
            canvas.draw_circle(p + Vector2(0, -29.0), 4.0, VehicleParts.TRIM)
            canvas.draw_circle(p + Vector2(0, -29.0), 3.2, LAMP)
            canvas.draw_circle(p + Vector2(-0.8, -30.0), 1.2, Color.WHITE)
            for sx2: float in [-1.0, 1.0]:
                VehicleParts.lamp(canvas, Rect2(p + Vector2(sx2 * 9.0 - 1.0, -24.0), Vector2(2.0, 1.6)), VehicleParts.AMBER)
        else:
            VehicleParts.lamp(canvas, Rect2(p + Vector2(-4.0, -23.0), Vector2(8.0, 2.5)), VehicleParts.TAIL)
            canvas.draw_rect(Rect2(p + Vector2(-3.5, -19.5), Vector2(7.0, 4.5)), Color("e6e6e0"), true)
            canvas.draw_rect(Rect2(p + Vector2(-3.5, -19.5), Vector2(7.0, 4.5)), VehicleParts.TRIM, false, 0.5)
            canvas.draw_rect(Rect2(p + Vector2(-9.0, -18.0), Vector2(2.5, 6.0)), Color("c9cdd0"), true)
    else:
        var guard := Rect2(Vector2(p.x - 5.0, p.y - 26.0), Vector2(10.0, 8.0))
        VehicleParts.shaded(canvas, PackedVector2Array([guard.position, Vector2(guard.end.x, guard.position.y), guard.end, Vector2(guard.position.x, guard.end.y)]), col.lightened(0.25), col.darkened(0.25), guard.position.y, guard.end.y)
        if front:
            VehicleParts.lamp(canvas, Rect2(p + Vector2(-2.0, -31.0), Vector2(4.0, 3.0)), LAMP)
        else:
            canvas.draw_rect(Rect2(p + Vector2(-2.0, -22.0), Vector2(4.0, 2.0)), VehicleParts.TAIL, true)
    # Bars with grips and mirrors.
    var bar_y := p.y - (36.0 if moto else 30.0)
    var half := 16.0 if moto else 12.0
    canvas.draw_line(Vector2(p.x - half, bar_y), Vector2(p.x + half, bar_y), SEAT, 1.8)
    for sx3: float in [-1.0, 1.0]:
        canvas.draw_rect(Rect2(Vector2(p.x + sx3 * half - (3.0 if sx3 < 0.0 else 0.0), bar_y - 1.4), Vector2(3.0, 2.8)), Color("3a3f44"), true)
        if moto:
            canvas.draw_line(Vector2(p.x + sx3 * (half - 3.0), bar_y), Vector2(p.x + sx3 * (half - 1.0), bar_y - 7.0), Color("3a3f44"), 0.7)
            canvas.draw_rect(Rect2(Vector2(p.x + sx3 * (half - 1.0) - 2.0, bar_y - 9.5), Vector2(4.0, 2.5)), Color("2a2e33"), true)

## The car from the front (down) or back (up): body and cabin shaded, glass
## with reflections, grille and lamps or the tailgate, plate, mirrors, tyres.
static func _car_end(canvas: CanvasItem, p: Vector2, col: Color, front: bool) -> void:
    for dx: float in [-26.0, 18.0]:
        VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(dx, -11), p + Vector2(dx + 8, -11), p + Vector2(dx + 8, 0), p + Vector2(dx, 0)]), Color("2b2f34"), TYRE, -11.0, 0.0)
    var body := PackedVector2Array([p + Vector2(-30, -12), p + Vector2(-31, -27), p + Vector2(-28, -34), p + Vector2(28, -34), p + Vector2(31, -27), p + Vector2(30, -12)])
    VehicleParts.shaded(canvas, body, col.lightened(0.2), col.darkened(0.3), -34.0, -12.0)
    var cabin := PackedVector2Array([p + Vector2(-26, -34), p + Vector2(-20, -50), p + Vector2(20, -50), p + Vector2(26, -34)])
    VehicleParts.shaded(canvas, cabin, col.lightened(0.1), col.darkened(0.15), -50.0, -34.0)
    canvas.draw_line(p + Vector2(-19, -49.5), p + Vector2(19, -49.5), col.lightened(0.45), 1.0)
    VehicleParts.glass(canvas, p + Vector2(-18, -48), p + Vector2(18, -48), p + Vector2(23, -36), p + Vector2(-23, -36))
    # Mirrors.
    for sx: float in [-1.0, 1.0]:
        VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(sx * 26, -38), p + Vector2(sx * 33, -39), p + Vector2(sx * 33, -34), p + Vector2(sx * 27, -34)]), col.lightened(0.1), col.darkened(0.35), -39.0, -34.0)
    if front:
        # Grille with slats and badge, headlamps, fog lamps.
        canvas.draw_rect(Rect2(p + Vector2(-12, -27), Vector2(24, 8)), VehicleParts.TRIM, true)
        for k in range(4):
            canvas.draw_rect(Rect2(p + Vector2(-11, -26.0 + float(k) * 2.0), Vector2(22, 0.8)), Color("5d6469"), true)
        canvas.draw_circle(p + Vector2(0, -23), 1.6, VehicleParts.CHROME)
        for sx2: float in [-1.0, 1.0]:
            VehicleParts.lamp(canvas, Rect2(p + Vector2(sx2 * 22.0 - 4.0, -29.0), Vector2(8.0, 4.0)), VehicleParts.HEAD)
            VehicleParts.lamp(canvas, Rect2(p + Vector2(sx2 * 21.0 - 1.5, -17.5), Vector2(3.0, 2.0)), VehicleParts.AMBER)
    else:
        for sx3: float in [-1.0, 1.0]:
            VehicleParts.lamp(canvas, Rect2(p + Vector2(sx3 * 24.0 - 4.0, -30.0), Vector2(8.0, 5.0)), VehicleParts.TAIL)
        canvas.draw_line(p + Vector2(-20, -24), p + Vector2(20, -24), col.darkened(0.4), 0.7)
        canvas.draw_rect(Rect2(p + Vector2(-2.5, -31), Vector2(5, 1.5)), VehicleParts.CHROME, true)
    # Plate and bumper.
    canvas.draw_rect(Rect2(p + Vector2(-8, -18), Vector2(16, 5)), Color("e6e6e0"), true)
    canvas.draw_rect(Rect2(p + Vector2(-8, -18), Vector2(16, 5)), VehicleParts.TRIM, false, 0.5)
    for k2 in range(4):
        canvas.draw_rect(Rect2(p + Vector2(-6.0 + float(k2) * 3.4, -16.5), Vector2(2.0, 2.0)), Color("2a2e33"), true)
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-31, -13), p + Vector2(31, -13), p + Vector2(30, -9), p + Vector2(-30, -9)]), Color("5d6469"), VehicleParts.TRIM, -13.0, -9.0)
