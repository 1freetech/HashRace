extends RefCounted

# v0.205 The player's own vehicles, drawn with the rider in HQ City and on
# the region maps. Side views facing left/right, front and back views facing
# down/up. Every vehicle shares one scale with the traffic, sized against the
# characters (vehicle_scale.gd).
#
# v0.207 The rider is built from the player's own sprite (the display atlas
# cell for the facing), so the hair, headphones, suit, shoulder pads, knee
# pads, gloves and sneakers on the bike are exactly the ones they walk in:
# - side on: the head and torso sit on the seat; the arm is lifted off the
#   sprite and reaches forward to the grip, its shoulder pad and glove moved
#   with it; the thigh runs forward to the knee and the sprite's own lower leg
#   (knee pad, shin, sneaker) stands on the foot peg, the far leg behind the
#   engine;
# - front and back: the whole sprite, its thighs shortened as a seated rider's
#   are, the lower legs spread to the pegs and the gloves on the bars.
# In the car the driver is inside. The motorcycle is a naked sport bike.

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
const FRAME := Color("2a2e33")
const GOLD := Color("d9a441")
const CALIPER := Color("d8402e")
const CARBON := Color("26292d")

## Where the sprite is cut for a seated rider: the hip line, in cell pixels
## (the 60x90 display cell: head and torso above, legs below).
const HIP_CELL_Y := 62.0

## The motorcycle's rider points, in the bike's art pixels for a rider facing
## right (mirrored for left), scaled with the bike: hip on the seat, knee by
## the tank, grip on the bars, peg under the sneaker. end_hip is the hip
## height seen from the front or back.
const SEATS := {
    "motorcycle": {"hip": Vector2(-7.0, -28.5), "knee": Vector2(1.0, -24.5), "grip": Vector2(8.0, -34.0), "peg": Vector2(1.0, -15.0), "end_hip": -26.0},
}

## Pieces of the side-facing sprite (the right cell; mirrored for the left
## facing), in cell pixels: each rect and the point in it that is pinned.
const NEAR_SHIN := Rect2(32, 68, 16, 18)
const NEAR_KNEE := Vector2(39.5, 71.0)
const FAR_SHIN := Rect2(16, 68, 18, 18)
const FAR_KNEE := Vector2(24.5, 71.0)
const GLOVE := Rect2(13, 62, 12, 10)
const GLOVE_GRIP := Vector2(19.0, 66.0)
const PAD := Rect2(16, 43, 12, 10)
const PAD_CENTRE := Vector2(22.0, 47.5)
## The arm hangs behind the torso in the standing cell; these columns (from
## row ARM_TOP down) are left off so the arm can reach forward instead.
const ARM_TOP := 43
const TORSO_RIGHT := Vector2(27.0, 60.0)   # columns kept in the right cell
const TORSO_LEFT := Vector2(0.0, 33.0)     # columns kept in the left cell
## Shoulder, in right-cell pixels.
const SHOULDER := Vector2(31.0, 48.0)

## Front and back: rows the seated thighs lose, and the glove columns that
## keep their full height.
const END_CUT := 64.0
const END_LEGS := 69.0
const END_SPREAD := 4.0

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
    vehicle.call(func() -> void: _shadow(canvas, Vector2.ZERO, 30.0 if kind == "car" else 24.0))
    if kind == "car":
        # Scales itself, exactly like the cars in traffic; the driver sits
        # inside.
        if side:
            GridScenery.draw_road_vehicle(canvas, p, right, "car", col, t, moving)
        else:
            vehicle.call(func() -> void: _car_end(canvas, Vector2.ZERO, col, facing == "down"))
        return
    # The motorcycle (the only bike).
    if side:
        _rider_far_leg(canvas, p, right, atlas)
        vehicle.call(func() -> void: _moto_side(canvas, Vector2.ZERO, right, col, t, moving))
        _rider_side_body(canvas, p, right, atlas)
        vehicle.call(func() -> void: _moto_front_side(canvas, Vector2.ZERO, right, col))
        _rider_side_arm(canvas, p, right, atlas)
    elif facing == "down":
        _rider_end(canvas, p, "down", atlas)
        vehicle.call(func() -> void: _moto_front(canvas, Vector2.ZERO, col, t))
    else:
        vehicle.call(func() -> void: _moto_back_bars(canvas, Vector2.ZERO))
        _rider_end(canvas, p, "up", atlas)
        vehicle.call(func() -> void: _moto_back(canvas, Vector2.ZERO, col))

## Where the rider's hips sit on the bike (screen point), for tests.
static func seat_point(foot: Vector2, kind: String, facing: String) -> Vector2:
    var seat: Dictionary = SEATS.get(kind, SEATS["motorcycle"])
    var k := VehicleScale.SCALE
    if facing in ["left", "right"]:
        var hip: Vector2 = seat["hip"]
        return foot.round() + Vector2(hip.x * (1.0 if facing == "right" else -1.0), hip.y) * k
    return foot.round() + Vector2(0.0, float(seat["end_hip"]) * k)

## A rider point (bike art pixels, right-facing) on screen.
static func _at(p: Vector2, right: bool, v: Vector2) -> Vector2:
    var k := VehicleScale.SCALE
    return (p + Vector2(v.x * (1.0 if right else -1.0), v.y) * k).round()

# ---------------------------------------------------------------------------
# The rider, cut from the player's sprite
# ---------------------------------------------------------------------------

## Draws `src` (cell pixels of the `facing` cell) so that the cell point
## `pin` lands on screen point `at`, at the figure's world scale; `flip`
## mirrors it about the pin.
static func _blit(canvas: CanvasItem, atlas: Texture2D, facing: String, src: Rect2, pin: Vector2, at: Vector2, flip: bool = false, tint: Color = Color.WHITE) -> void:
    var cell := Variants.display_region(facing, 0)
    var s := Variants.WORLD_SCALE
    canvas.draw_set_transform(at, 0.0, Vector2(-s if flip else s, s))
    canvas.draw_texture_rect_region(atlas, Rect2(src.position - pin, src.size), Rect2(cell.position + src.position, src.size), tint)
    canvas.draw_set_transform(Vector2.ZERO)

## The far leg, behind the bike: the sprite's other lower leg on the far peg.
static func _rider_far_leg(canvas: CanvasItem, p: Vector2, right: bool, atlas: Texture2D) -> void:
    if atlas == null:
        return
    var seat: Dictionary = SEATS["motorcycle"]
    var knee := _at(p, right, seat["knee"]) + Vector2(-3.0 if right else 3.0, -1.0)
    _blit(canvas, atlas, "right", FAR_SHIN, FAR_KNEE, knee, not right, Color(0.72, 0.74, 0.78))

## Torso on the seat, the thigh forward to the knee, the near lower leg down
## to the peg.
static func _rider_side_body(canvas: CanvasItem, p: Vector2, right: bool, atlas: Texture2D) -> void:
    if atlas == null:
        return
    var seat: Dictionary = SEATS["motorcycle"]
    var hip := _at(p, right, seat["hip"])
    var knee := _at(p, right, seat["knee"])
    var facing := "right" if right else "left"
    var pin := Vector2(float(Palettes.CAST_FOOT.x), HIP_CELL_Y)
    var colours := figure_colours(atlas)
    var pants: Color = colours["pants"]
    # Thigh: a rounded seat and a tapered tube, outlined like the sprite.
    canvas.draw_circle(hip + Vector2(0.0, 1.0), 8.5, OUTLINE)
    canvas.draw_line(hip, knee, OUTLINE, 14.0)
    canvas.draw_circle(hip + Vector2(0.0, 1.0), 6.5, pants)
    canvas.draw_line(hip, knee, pants, 10.0)
    canvas.draw_line(hip + Vector2(0.0, 3.0), knee + Vector2(0.0, 3.0), pants.darkened(0.22), 3.0)
    canvas.draw_line(hip + Vector2(0.0, -3.0), knee + Vector2(0.0, -3.0), pants.lightened(0.5), 1.5)
    # Head and torso; below ARM_TOP only the torso's columns, the arm is
    # drawn reaching forward later.
    var keep: Vector2 = TORSO_RIGHT if right else TORSO_LEFT
    _blit(canvas, atlas, facing, Rect2(0, 0, 60, ARM_TOP), pin, hip)
    _blit(canvas, atlas, facing, Rect2(keep.x, ARM_TOP, keep.y - keep.x, HIP_CELL_Y - ARM_TOP), pin, hip)
    # The near lower leg: knee pad over the knee, sneaker on the peg.
    _blit(canvas, atlas, "right", NEAR_SHIN, NEAR_KNEE, knee, not right)

## The near arm: sleeve from the shoulder pad, bent a little at the elbow, to
## the glove on the grip.
static func _rider_side_arm(canvas: CanvasItem, p: Vector2, right: bool, atlas: Texture2D) -> void:
    if atlas == null:
        return
    var seat: Dictionary = SEATS["motorcycle"]
    var dir := 1.0 if right else -1.0
    var hip := _at(p, right, seat["hip"])
    var grip := _at(p, right, seat["grip"])
    var s := Variants.WORLD_SCALE
    var sh := hip + Vector2((SHOULDER.x - float(Palettes.CAST_FOOT.x)) * s * dir, (SHOULDER.y - HIP_CELL_Y) * s)
    var elbow := (sh + grip) * 0.5 + Vector2(-2.0 * dir, 4.0)
    var sleeve: Color = figure_colours(atlas)["pants"]
    for seg in [[sh, elbow], [elbow, grip]]:
        canvas.draw_line(seg[0], seg[1], OUTLINE, 12.0)
    canvas.draw_circle(elbow, 6.0, OUTLINE)
    for seg2 in [[sh, elbow], [elbow, grip]]:
        canvas.draw_line(seg2[0], seg2[1], sleeve, 8.0)
        canvas.draw_line(seg2[0] + Vector2(0.0, 2.5), seg2[1] + Vector2(0.0, 2.5), sleeve.darkened(0.22), 2.5)
    canvas.draw_circle(elbow, 4.0, sleeve)
    _blit(canvas, atlas, "right", PAD, PAD_CENTRE, sh, not right)
    _blit(canvas, atlas, "right", GLOVE, GLOVE_GRIP, grip, not right)

## Front or back: the whole sprite with the thighs shortened (rows END_CUT to
## END_LEGS left out), the lower legs spread to the pegs, gloves kept whole
## at the sides where the grips are.
static func _rider_end(canvas: CanvasItem, p: Vector2, facing: String, atlas: Texture2D) -> void:
    if atlas == null:
        return
    var seat: Dictionary = SEATS["motorcycle"]
    var hip := (p + Vector2(0.0, float(seat["end_hip"]) * VehicleScale.SCALE)).round()
    var pin := Vector2(float(Palettes.CAST_FOOT.x), HIP_CELL_Y)
    var s := Variants.WORLD_SCALE
    var lift := (END_LEGS - END_CUT) * s
    # Lower legs, each spread out to its peg.
    _blit(canvas, atlas, facing, Rect2(12, END_LEGS, 18, 90.0 - END_LEGS), pin, hip + Vector2(-END_SPREAD, -lift))
    _blit(canvas, atlas, facing, Rect2(30, END_LEGS, 18, 90.0 - END_LEGS), pin, hip + Vector2(END_SPREAD, -lift))
    # Head, torso and the tops of the thighs.
    _blit(canvas, atlas, facing, Rect2(0, 0, 60, END_CUT), pin, hip)
    # Arms and gloves at full length either side.
    _blit(canvas, atlas, facing, Rect2(0, END_CUT, 20, 10), pin, hip)
    _blit(canvas, atlas, facing, Rect2(40, END_CUT, 20, 10), pin, hip)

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
        out["pants"] = _common(img, cell, 63, 68, out["pants"])
        out["boot"] = _common(img, cell, 79, 84, out["boot"])
    if _colour_cache.size() > 16:
        _colour_cache.clear()
    _colour_cache[id] = out
    return out

static func _common(img: Image, cell: Rect2, y0: int, y1: int, fallback: Color) -> Color:
    var counts := {}
    for y in range(y0, y1 + 1):
        for x in range(20, 40):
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
# v0.207 The motorcycle in detail: a naked sport bike (shared parts:
# vehicle_parts.gd). Drawn at art size round the ground point; draw_ride
# scales it. Side on it is about 62 long and 41 tall.
# ---------------------------------------------------------------------------

## A shaded polygon given as [x, y] pairs for a right-facing bike.
static func _poly(canvas: CanvasItem, p: Vector2, s: float, xy: Array, top: Color, bottom: Color) -> void:
    var poly := VehicleParts.pts(p, s, xy)
    var y0 := INF
    var y1 := -INF
    for v in poly:
        y0 = minf(y0, v.y)
        y1 = maxf(y1, v.y)
    VehicleParts.shaded(canvas, poly, top, bottom, y0, y1)

## A cast wheel: tyre with tread and sidewall lettering, a rim stripe in the
## bike's colour, five split spokes turning while it rides, the brake disc
## with its drillings and the caliper, the hub.
static func _moto_wheel(canvas: CanvasItem, c: Vector2, r: float, t: float, moving: bool, col: Color, disc_r: float, caliper_at: float) -> void:
    var spin := t * 9.0 if moving else 0.0
    canvas.draw_circle(c, r, TYRE)
    canvas.draw_arc(c, r - 0.4, 0.0, TAU, 28, Color("0a0b0d"), 0.8)
    for k in range(14):
        var a := spin + TAU * float(k) / 14.0
        var o := Vector2(cos(a), sin(a))
        canvas.draw_line(c + o * (r - 1.4), c + o * r, Color("0b0c0e"), 0.7)
    canvas.draw_circle(c, r * 0.8, Color("2b2f34"))
    canvas.draw_arc(c, r * 0.72, PI * 1.1, PI * 1.6, 8, Color(1, 1, 1, 0.14), 0.6)
    var rim := r * 0.7
    canvas.draw_circle(c, rim, Color("1a1d20"))
    canvas.draw_arc(c, rim - 0.4, 0.0, TAU, 28, col, 0.8)
    # Brake disc behind the spokes.
    if disc_r > 0.0:
        canvas.draw_circle(c, disc_r, Color("b9c0c6"))
        canvas.draw_circle(c, disc_r - 1.0, Color("9aa2a8"))
        for k2 in range(8):
            var a2 := spin + TAU * float(k2) / 8.0
            canvas.draw_circle(c + Vector2(cos(a2), sin(a2)) * (disc_r - 0.6), 0.35, Color("5d6469"))
        canvas.draw_circle(c, disc_r * 0.55, Color("3a3f44"))
    for k3 in range(5):
        var a3 := spin + TAU * float(k3) / 5.0
        for off: float in [-0.12, 0.12]:
            var d := Vector2(cos(a3 + off), sin(a3 + off))
            canvas.draw_line(c + d * rim * 0.28, c + d * (rim - 0.8), Color("2f3338"), 1.0)
    canvas.draw_circle(c, rim * 0.3, Color("3a3f44"))
    canvas.draw_circle(c, rim * 0.14, VehicleParts.CHROME)
    if disc_r > 0.0:
        var cp := c + Vector2(cos(caliper_at), sin(caliper_at)) * (disc_r - 1.2)
        canvas.draw_rect(Rect2(cp - Vector2(1.6, 1.4), Vector2(3.2, 2.8)), CALIPER, true)
        canvas.draw_rect(Rect2(cp - Vector2(1.6, 1.4), Vector2(3.2, 0.8)), CALIPER.lightened(0.35), true)

## Side on, everything behind the rider's leg: wheels, swing arm, chain,
## shock, exhaust, engine, radiator, trellis frame, tank, seat and tail.
static func _moto_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    var rear: Vector2 = P.call(-21.0, -10.5)
    var front: Vector2 = P.call(22.0, -10.5)
    var dark := col.darkened(0.35)
    # Wheels (the caliper sits behind the fork on the front, under the swing
    # arm on the rear).
    _moto_wheel(canvas, rear, 10.5, t, moving, col, 4.6, PI * 0.25 if right else PI * 0.75)
    _moto_wheel(canvas, front, 10.5, t, moving, col, 6.4, PI * 1.25 if right else PI * 1.75)
    # Chain and sprockets.
    canvas.draw_circle(rear, 3.6, Color("4a4f54"))
    canvas.draw_circle(P.call(-2.0, -15.0), 1.8, Color("4a4f54"))
    canvas.draw_line(P.call(-2.0, -16.8), rear + Vector2(0.0, -3.6), Color("6d7478"), 0.8)
    canvas.draw_line(P.call(-2.0, -13.2), rear + Vector2(0.0, 3.6), Color("6d7478"), 0.8)
    # Swing arm: a tapered cast beam with a highlight.
    _poly(canvas, p, s, [[-2, -18], [-21, -12.5], [-21, -8.8], [-2, -14]], Color("4a5056"), Color("1e2124"))
    canvas.draw_line(P.call(-3.0, -17.6), P.call(-20.0, -12.4), Color("7d858a"), 0.6)
    canvas.draw_circle(rear, 1.3, VehicleParts.CHROME)
    # Rear shock with its spring.
    canvas.draw_line(P.call(-6.0, -26.0), P.call(-10.0, -15.5), Color("3a3f44"), 1.6)
    for k in range(5):
        var a: Vector2 = P.call(-6.6 - float(k) * 0.75, -24.2 + float(k) * 1.9)
        canvas.draw_line(a + Vector2(-1.4, 0.4), a + Vector2(1.4, -0.4), GOLD, 0.9)
    # Exhaust: headers down round the engine to an underslung can that kicks
    # up under the tail, with a carbon end cap.
    canvas.draw_polyline(VehicleParts.pts(p, s, [[10, -20], [11, -13], [8, -9.5], [-4, -9.2], [-9, -11]]), Color("3a3f44"), 2.0)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[10, -20], [11, -13], [8, -9.5], [-4, -9.2], [-9, -11]]), Color("a07850"), 1.3)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[10.3, -19], [11.2, -13.4], [8.2, -10]]), Color(1, 1, 1, 0.35), 0.4)
    _poly(canvas, p, s, [[-9, -13], [-24, -19.5], [-25.5, -16], [-10, -9.2]], Color("e8ecee"), Color("7d858a"))
    canvas.draw_line(P.call(-10.0, -12.0), P.call(-23.5, -18.0), Color(1, 1, 1, 0.6), 0.5)
    _poly(canvas, p, s, [[-24, -19.5], [-26.5, -20.4], [-27.8, -17], [-25.5, -16]], CARBON.lightened(0.15), CARBON)
    canvas.draw_circle(P.call(-27.0, -18.5), 0.9, Color("0a0b0d"))
    # Engine: crankcase, the cylinder block with its fins, clutch cover.
    _poly(canvas, p, s, [[-4, -22], [8, -23], [10.5, -16], [7, -11], [-3, -11], [-5.5, -15]], Color("7d858a"), Color("2f3338"))
    _poly(canvas, p, s, [[1, -27], [9.5, -27.5], [11.5, -21], [3, -20.5]], Color("8a9096"), Color("3a3f44"))
    for k2 in range(4):
        var y := -26.0 + float(k2) * 1.5
        canvas.draw_line(P.call(1.6 + float(k2) * 0.4, y), P.call(9.8 + float(k2) * 0.4, y - 0.3), Color("2a2e33"), 0.5)
    canvas.draw_circle(P.call(1.5, -15.5), 3.4, Color("9aa2a8"))
    canvas.draw_circle(P.call(1.5, -15.5), 2.6, Color("c9cdd0"))
    canvas.draw_arc(P.call(1.5, -15.5), 2.6, PI * 1.1, PI * 1.6, 6, Color.WHITE, 0.5)
    canvas.draw_circle(P.call(1.5, -15.5), 0.6, Color("5d6469"))
    canvas.draw_rect(VehicleParts.rc(p, s, -4.0, -20.5, 3.5, 3.0), Color("3a3f44"), true)
    # Radiator in front of the engine.
    _poly(canvas, p, s, [[10, -29], [13.5, -29], [13.5, -18.5], [10.5, -18]], Color("3a3f44"), Color("15181a"))
    for k3 in range(6):
        var ry := -28.0 + float(k3) * 1.7
        canvas.draw_line(P.call(10.4, ry), P.call(13.2, ry), Color("5d6469"), 0.4)
    # Trellis frame from the steering head to the swing-arm pivot.
    var fr: Array = [[[13.5, -33], [4, -27.5]], [[14, -28.5], [5, -22]], [[4, -27.5], [5, -22]], [[4, -27.5], [-3, -26]],
        [[5, -22], [-2, -17]], [[-3, -26], [-2, -17]], [[4, -27.5], [-2, -17]], [[-3, -26], [-14, -25]]]
    for seg in fr:
        canvas.draw_line(P.call(float(seg[0][0]), float(seg[0][1])), P.call(float(seg[1][0]), float(seg[1][1])), CALIPER.darkened(0.1), 1.1)
    for seg2 in fr:
        canvas.draw_line(P.call(float(seg2[0][0]), float(seg2[0][1]) - 0.35), P.call(float(seg2[1][0]), float(seg2[1][1]) - 0.35), CALIPER.lightened(0.35), 0.35)
    canvas.draw_circle(P.call(-2.0, -17.0), 1.3, Color("3a3f44"))
    canvas.draw_circle(P.call(-2.0, -17.0), 0.6, VehicleParts.CHROME)
    # Side panel under the seat with the bike's number, then the subframe.
    _poly(canvas, p, s, [[-3.5, -27], [-13, -27.5], [-12, -23.5], [-4, -22.5]], col.lightened(0.05), dark)
    canvas.draw_line(P.call(-12.0, -23.5), P.call(-19.0, -26.5), Color("3a3f44"), 0.9)
    # Tank: sculpted, with a shoulder highlight, a race stripe and a badge.
    _poly(canvas, p, s, [[-3, -28.5], [0, -33.5], [6, -35.5], [12, -35], [14.5, -31], [12, -27], [0, -26.5]], col.lightened(0.3), col.darkened(0.3))
    canvas.draw_polyline(VehicleParts.pts(p, s, [[0.5, -33.2], [6, -35], [11.5, -34.6]]), Color(1, 1, 1, 0.6), 0.7)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[-1.5, -30.5], [5.5, -32.6], [13.2, -31.8]]), Color(1, 1, 1, 0.85), 1.0)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[1, -27.5], [11.5, -28]]), col.darkened(0.45), 0.5)
    canvas.draw_rect(VehicleParts.rc(p, s, 6.5, -30.8, 3.0, 1.4), Color("e8ecee"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 6.9, -30.5, 2.2, 0.8), col.darkened(0.2), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 8.0, -36.0, 2.0, 0.8), Color("2a2e33"), true)
    # Seat: the rider's pad and the pillion step.
    _poly(canvas, p, s, [[-17, -29.5], [-4, -28.8], [-1.5, -27], [-4, -26.6], [-15, -26.5]], Color("33373c"), SEAT)
    canvas.draw_line(P.call(-16.0, -29.2), P.call(-4.0, -28.6), Color("5a5f64"), 0.5)
    for k4 in range(4):
        canvas.draw_line(P.call(-14.0 + float(k4) * 3.0, -28.8), P.call(-14.2 + float(k4) * 3.0, -27.0), Color("0a0b0d"), 0.35)
    # Tail cowl sweeping up, the LED tail lamp, the plate hanger, signals.
    _poly(canvas, p, s, [[-15, -26.5], [-17, -29.5], [-22, -31.5], [-29.5, -33.5], [-30, -32], [-24.5, -27.5]], col.lightened(0.2), dark)
    canvas.draw_line(P.call(-17.5, -29.9), P.call(-29.0, -33.3), Color(1, 1, 1, 0.5), 0.5)
    VehicleParts.lamp(canvas, VehicleParts.rc(p, s, -31.0, -33.8, 1.8, 2.2), VehicleParts.TAIL)
    canvas.draw_line(P.call(-24.0, -27.5), P.call(-29.0, -21.5), Color("2a2e33"), 1.0)
    canvas.draw_rect(VehicleParts.rc(p, s, -30.6, -23.0, 1.2, 4.6), Color("e6e6e0"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, -27.8, -24.6, 1.8, 1.0), VehicleParts.AMBER, true)
    # Rear hugger over the tyre.
    canvas.draw_arc(rear, 11.6, PI * 1.08 if right else PI * 1.62, PI * 1.38 if right else PI * 1.92, 8, Color("2a2e33"), 1.4)
    # Rider's foot peg with its hanger, and the gear lever.
    canvas.draw_line(P.call(1.0, -15.0), P.call(-2.0, -18.0), Color("b9c0c6"), 1.0)
    canvas.draw_line(P.call(-0.5, -15.0), P.call(3.0, -15.0), Color("2a2e33"), 1.6)
    canvas.draw_line(P.call(2.0, -16.0), P.call(6.5, -17.0), Color("9aa2a8"), 0.6)

## Side on, in front of the rider's leg: the fork, the front fender, the
## headlamp under its flyscreen, the bars and the mirror.
static func _moto_front_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    # Upside-down fork: gold outer tubes up top, black stanchions below,
    # the axle clamp, triple clamps.
    canvas.draw_line(P.call(14.0, -35.0), P.call(18.2, -23.0), GOLD.darkened(0.15), 2.6)
    canvas.draw_line(P.call(13.6, -35.0), P.call(17.8, -23.0), GOLD.lightened(0.35), 0.7)
    canvas.draw_line(P.call(18.2, -23.0), P.call(22.0, -11.5), Color("1e2124"), 1.8)
    canvas.draw_line(P.call(17.8, -22.6), P.call(21.4, -12.0), Color("6d7478"), 0.4)
    canvas.draw_rect(VehicleParts.rc(p, s, 20.4, -12.8, 3.2, 2.6), Color("3a3f44"), true)
    canvas.draw_line(P.call(12.5, -35.2), P.call(16.0, -34.6), Color("9aa2a8"), 1.2)
    canvas.draw_line(P.call(14.2, -29.6), P.call(17.0, -29.0), Color("9aa2a8"), 1.0)
    # Front fender hugging the tyre.
    canvas.draw_arc(P.call(22.0, -10.5), 11.6, PI * 1.32 if right else PI * 1.18, PI * 1.82 if right else PI * 1.68, 8, col.darkened(0.1), 1.5)
    canvas.draw_arc(P.call(22.0, -10.5), 12.2, PI * 1.38 if right else PI * 1.22, PI * 1.6 if right else PI * 1.62, 6, col.lightened(0.35), 0.4)
    # Headlamp: an angular LED unit with a daytime light bar.
    _poly(canvas, p, s, [[16.5, -35], [22, -34], [23.5, -30], [21, -27.5], [17.5, -28.5]], Color("33373c"), Color("15181a"))
    VehicleParts.lamp(canvas, VehicleParts.rc(p, s, 21.0, -32.6, 2.0, 2.8), LAMP)
    canvas.draw_line(P.call(18.0, -29.2), P.call(21.4, -28.2), Color("e8f6ff"), 0.6)
    # Flyscreen.
    var fs := VehicleParts.pts(p, s, [[15.5, -38.5], [19.5, -37.5], [21.5, -34.5], [16.5, -35]])
    VehicleParts.shaded(canvas, fs, Color(0.35, 0.45, 0.55, 0.85), Color(0.12, 0.16, 0.2, 0.9), -38.5, -34.5)
    canvas.draw_line(P.call(16.0, -38.2), P.call(19.5, -37.3), Color(1, 1, 1, 0.5), 0.4)
    # Dash, bars back to the grip, lever, mirror.
    canvas.draw_rect(VehicleParts.rc(p, s, 12.5, -37.5, 3.0, 2.0), Color("15181a"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 13.0, -37.1, 2.0, 1.0), Color("7fd8ff"), true)
    canvas.draw_line(P.call(14.5, -35.4), P.call(8.0, -34.0), Color("2a2e33"), 1.3)
    canvas.draw_line(P.call(10.5, -34.6), P.call(13.5, -33.6), Color("9aa2a8"), 0.5)
    canvas.draw_line(P.call(12.0, -35.2), P.call(10.5, -40.5), Color("3a3f44"), 0.6)
    _poly(canvas, p, s, [[8.5, -41.6], [12.5, -41.8], [12.0, -40.0], [9.0, -40.0]], Color("3a3f44"), Color("15181a"))

## From the front: rider first, then this over the rider's middle: tyre and
## fender, the fork with its calipers, the radiator and engine between the
## shins, the headlamp, flyscreen, bars, mirrors and signals.
static func _moto_front(canvas: CanvasItem, p: Vector2, col: Color, t: float) -> void:
    # Engine and radiator between the legs, behind the wheel.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-6, -24), p + Vector2(6, -24), p + Vector2(6.5, -9), p + Vector2(-6.5, -9)]), Color("4a4f54"), Color("1e2124"), -24.0, -9.0)
    for k in range(6):
        canvas.draw_line(p + Vector2(-5.5, -23.0 + float(k) * 2.2), p + Vector2(5.5, -23.0 + float(k) * 2.2), Color("5d6469"), 0.4)
    for sx: float in [-1.0, 1.0]:
        canvas.draw_polyline(PackedVector2Array([p + Vector2(sx * 2.0, -12.0), p + Vector2(sx * 3.5, -8.0), p + Vector2(sx * 2.5, -5.0)]), Color("b48a5a"), 1.0)
    # Tyre.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-3.6, -21), p + Vector2(3.6, -21), p + Vector2(3.6, 0), p + Vector2(-3.6, 0)]), Color("3a3f44"), TYRE, -21.0, 0.0)
    for k2 in range(5):
        var y := -3.0 - float(k2) * 3.5 + fmod(t * 20.0, 3.5)
        canvas.draw_line(p + Vector2(-3.6, y), p + Vector2(0.0, y - 1.0), Color("0a0b0d"), 0.6)
        canvas.draw_line(p + Vector2(0.0, y - 1.0), p + Vector2(3.6, y), Color("0a0b0d"), 0.6)
    # Fork legs with the calipers, the fender over the tyre.
    for sx2: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx2 * 5.5, -28.0), p + Vector2(sx2 * 5.5, -19.0), GOLD.darkened(0.1), 2.2)
        canvas.draw_line(p + Vector2(sx2 * 5.5 - 0.5, -28.0), p + Vector2(sx2 * 5.5 - 0.5, -19.0), GOLD.lightened(0.35), 0.5)
        canvas.draw_line(p + Vector2(sx2 * 5.5, -19.0), p + Vector2(sx2 * 5.5, -10.0), Color("1e2124"), 1.6)
        canvas.draw_rect(Rect2(p + Vector2(sx2 * 5.5 - 1.6, -14.0), Vector2(3.2, 3.6)), CALIPER, true)
        canvas.draw_rect(Rect2(p + Vector2(sx2 * 5.5 - 1.6, -14.0), Vector2(3.2, 0.9)), CALIPER.lightened(0.35), true)
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-4.8, -22.5), p + Vector2(4.8, -22.5), p + Vector2(4.2, -18.5), p + Vector2(-4.2, -18.5)]), col.lightened(0.3), col.darkened(0.3), -22.5, -18.5)
    # Bars between the gloves, with the triple clamp.
    canvas.draw_line(p + Vector2(-9.5, -23.0), p + Vector2(9.5, -23.0), Color("2a2e33"), 1.3)
    canvas.draw_rect(Rect2(p + Vector2(-6.5, -22.2), Vector2(13.0, 1.2)), Color("9aa2a8"), true)
    # Headlamp: one wide LED lens with a light bar over it, low between
    # the fork legs, under a small flyscreen.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-5, -29), p + Vector2(5, -29), p + Vector2(4.2, -23.5), p + Vector2(-4.2, -23.5)]), Color("3a3f44"), Color("15181a"), -29.0, -23.5)
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-3.6, -27.4), p + Vector2(3.6, -27.4), p + Vector2(3.0, -24.6), p + Vector2(-3.0, -24.6)]), Color("fff6d8"), LAMP, -27.4, -24.6)
    canvas.draw_line(p + Vector2(-1.6, -27.0), p + Vector2(-2.4, -25.0), Color.WHITE, 0.5)
    canvas.draw_line(p + Vector2(-4.0, -28.4), p + Vector2(4.0, -28.4), Color("e8f6ff"), 0.5)
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-3.2, -32.5), p + Vector2(3.2, -32.5), p + Vector2(4.4, -29), p + Vector2(-4.4, -29)]), Color(0.35, 0.45, 0.55, 0.85), Color(0.12, 0.16, 0.2, 0.9), -32.5, -29.0)
    canvas.draw_line(p + Vector2(-1.0, -32.2), p + Vector2(-2.2, -29.4), Color(1, 1, 1, 0.45), 0.5)
    # Mirrors on stalks off the bar ends, and the signals on the fork.
    for sx4: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx4 * 8.0, -23.5), p + Vector2(sx4 * 11.0, -33.0), Color("3a3f44"), 0.6)
        VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(sx4 * 9.0, -35.2), p + Vector2(sx4 * 13.5, -35.2), p + Vector2(sx4 * 13.0, -33.0), p + Vector2(sx4 * 9.5, -33.0)]), Color("3a3f44"), Color("15181a"), -35.2, -33.0)
        VehicleParts.lamp(canvas, Rect2(p + Vector2(sx4 * 7.5 - 0.9, -27.0), Vector2(1.8, 1.4)), VehicleParts.AMBER)

## From behind: the bars and mirrors, drawn before the rider.
static func _moto_back_bars(canvas: CanvasItem, p: Vector2) -> void:
    canvas.draw_line(p + Vector2(-9.5, -23.0), p + Vector2(9.5, -23.0), Color("2a2e33"), 1.3)
    for sx: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx * 8.0, -23.5), p + Vector2(sx * 11.0, -33.0), Color("3a3f44"), 0.6)
        VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(sx * 9.0, -35.2), p + Vector2(sx * 13.5, -35.2), p + Vector2(sx * 13.0, -33.0), p + Vector2(sx * 9.5, -33.0)]), Color("5d6469"), Color("2a2e33"), -35.2, -33.0)

## From behind, over the rider's seat: the wide rear tyre, swing arm, the
## exhaust can, the tail cowl with its LED lamp, the plate and signals.
static func _moto_back(canvas: CanvasItem, p: Vector2, col: Color) -> void:
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-4.8, -21), p + Vector2(4.8, -21), p + Vector2(4.8, 0), p + Vector2(-4.8, 0)]), Color("3a3f44"), TYRE, -21.0, 0.0)
    for k in range(5):
        canvas.draw_line(p + Vector2(-4.8, -3.0 - float(k) * 3.5), p + Vector2(4.8, -3.0 - float(k) * 3.5), Color("0a0b0d"), 0.6)
    for sx: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx * 6.0, -17.0), p + Vector2(sx * 6.0, -9.0), Color("2a2e33"), 1.6)
    canvas.draw_circle(p + Vector2(-6.0, -10.5), 1.2, CALIPER)
    # Exhaust can on the right.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(6.5, -17), p + Vector2(10.5, -17), p + Vector2(10.5, -11), p + Vector2(6.5, -11)]), Color("e8ecee"), Color("7d858a"), -17.0, -11.0)
    canvas.draw_circle(p + Vector2(8.5, -14.0), 1.8, CARBON)
    canvas.draw_circle(p + Vector2(8.5, -14.0), 1.0, Color("0a0b0d"))
    # Hugger, plate hanger and plate.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-5.5, -20), p + Vector2(5.5, -20), p + Vector2(4.8, -16.5), p + Vector2(-4.8, -16.5)]), Color("3a3f44"), Color("15181a"), -20.0, -16.5)
    canvas.draw_rect(Rect2(p + Vector2(-0.8, -23.0), Vector2(1.6, 4.0)), Color("2a2e33"), true)
    canvas.draw_rect(Rect2(p + Vector2(-4.0, -19.8), Vector2(8.0, 4.6)), Color("e6e6e0"), true)
    canvas.draw_rect(Rect2(p + Vector2(-4.0, -19.8), Vector2(8.0, 4.6)), VehicleParts.TRIM, false, 0.5)
    for k2 in range(3):
        canvas.draw_rect(Rect2(p + Vector2(-2.8 + float(k2) * 2.0, -18.4), Vector2(1.2, 1.8)), Color("2a2e33"), true)
    for sx2: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx2 * 2.0, -22.0), p + Vector2(sx2 * 6.5, -22.5), Color("2a2e33"), 0.6)
        VehicleParts.lamp(canvas, Rect2(p + Vector2(sx2 * 6.5 - 0.9, -23.2), Vector2(1.8, 1.4)), VehicleParts.AMBER)
    # Tail cowl under the rider's seat, its split LED lamp.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-6, -27.5), p + Vector2(6, -27.5), p + Vector2(4.5, -23), p + Vector2(-4.5, -23)]), col.lightened(0.25), col.darkened(0.35), -27.5, -23.0)
    canvas.draw_line(p + Vector2(-5.6, -27.1), p + Vector2(5.6, -27.1), Color(1, 1, 1, 0.45), 0.5)
    for sx3: float in [-1.0, 1.0]:
        canvas.draw_polyline(PackedVector2Array([p + Vector2(sx3 * 0.8, -24.4), p + Vector2(sx3 * 4.2, -25.6)]), TAIL, 1.2)
    canvas.draw_line(p + Vector2(-4.0, -25.8), p + Vector2(4.0, -25.8), Color(1.0, 0.6, 0.6, 0.6), 0.4)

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
