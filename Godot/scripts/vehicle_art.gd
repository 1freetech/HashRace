extends RefCounted

# v0.205 The player's own vehicles, drawn with the rider in HQ City and on
# the region maps. Side views facing left/right, front and back views facing
# down/up. Every vehicle shares one scale with the traffic, sized against the
# characters (vehicle_scale.gd).
#
# v0.208 The rider is the player's own riding pose: the last column of the
# character sheet (tools/generate_character_variants.py, RIDE_POSE), posed
# from the same parts as the walk, so the hair, headphones, suit, shoulder
# pads, knee pads, gloves and sneakers are exactly the ones they walk in.
# Side on the knees come up level with the hip, the boots stand on the pegs
# and the near arm reaches forward to the grip; front and back the knees
# spread round the bike. The pose's hip is pinned to the seat, and the bars
# and pegs are laid to the pose's grip and sole (Palettes.RIDE_POINTS).
# In a car the driver is inside. The motorcycle is a naked sport bike.
# v0.209 Cars come in a range of models (car_models.gd).

const GridScenery = preload("res://scripts/grid_scenery.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const Variants = preload("res://scripts/character_variants.gd")
const Palettes = preload("res://scripts/character_palettes.gd")
const VehicleParts = preload("res://scripts/vehicle_parts.gd")
const CarModels = preload("res://scripts/car_models.gd")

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


## The seat (where the riding pose's hip is pinned), in the bike's art
## pixels for a bike facing right (mirrored for left), scaled with the bike;
## end_hip is the hip height seen from the front or back.
const SEATS := {
    "motorcycle": {"hip": Vector2(-2.5, -28.5), "end_hip": -26.0},
}

## Draws the vehicle at `foot` with the player seated on it. `atlas` is the
## player's display atlas (CharacterVariants.display_region cells); null
## draws the vehicle alone.
static func draw_ride(canvas: CanvasItem, foot: Vector2, kind: String, facing: String, col: Color, t: float, moving: bool, atlas: Texture2D, driver: Dictionary = {}) -> void:
    var p := foot.round()
    var k := VehicleScale.SCALE
    var side := facing in ["left", "right"]
    var right := facing == "right"
    var vehicle := func(draw: Callable) -> void:
        canvas.draw_set_transform(p, 0.0, Vector2(k, k))
        draw.call()
        canvas.draw_set_transform(Vector2.ZERO)
    var is_model := CarModels.has_model(kind)
    vehicle.call(func() -> void: _shadow(canvas, Vector2.ZERO, 30.0 if is_model else 24.0))
    if is_model:
        # v0.215 Every car (car_models.gd), the player at the wheel: their
        # own sprite through the glass, or a drawn head in their colours.
        var who := {}
        if atlas != null:
            who["atlas"] = atlas
        if not driver.is_empty():
            who["look"] = driver
        if side:
            vehicle.call(func() -> void: CarModels.side(canvas, Vector2.ZERO, right, kind, col, t, moving, who))
        else:
            vehicle.call(func() -> void: CarModels.end(canvas, Vector2.ZERO, kind, col, facing == "down", who))
        return
    # The motorcycle (the only bike).
    if side:
        var grip := ride_point("grip", right)
        var peg := ride_point("foot", right)
        vehicle.call(func() -> void: _moto_side(canvas, Vector2.ZERO, right, col, t, moving, grip, peg))
        _rider(canvas, p, facing, atlas)
        vehicle.call(func() -> void: _moto_front_side(canvas, Vector2.ZERO, right, col))
    elif facing == "down":
        _rider(canvas, p, "down", atlas)
        vehicle.call(func() -> void: _moto_front(canvas, Vector2.ZERO, col, t))
    else:
        vehicle.call(func() -> void: _moto_back_bars(canvas, Vector2.ZERO))
        _rider(canvas, p, "up", atlas)
        vehicle.call(func() -> void: _moto_back(canvas, Vector2.ZERO, col))

## Where the rider's hips sit on the bike (screen point), for tests.
static func seat_point(foot: Vector2, kind: String, facing: String) -> Vector2:
    var seat: Dictionary = SEATS.get(kind, SEATS["motorcycle"])
    var k := VehicleScale.SCALE
    if facing in ["left", "right"]:
        var hip: Vector2 = seat["hip"]
        return foot.round() + Vector2(hip.x * (1.0 if facing == "right" else -1.0), hip.y) * k
    return foot.round() + Vector2(0.0, float(seat["end_hip"]) * k)

## A point of the riding pose ("grip" or "foot") in the bike's art pixels
## for a bike facing right: the pose's offset from its hip, laid from the
## seat (so the bars and pegs meet the hands and boots of the pose).
static func ride_point(key: String, right: bool) -> Vector2:
    var pts: Dictionary = Palettes.RIDE_POINTS.get("right" if right else "left", {})
    var seat: Vector2 = SEATS["motorcycle"]["hip"]
    if not pts.has(key):
        return seat
    var d: Vector2 = (pts[key] as Vector2) - (pts["hip"] as Vector2)
    var k := Variants.WORLD_SCALE / VehicleScale.SCALE
    return seat + Vector2(d.x * (1.0 if right else -1.0), d.y) * k

## The player's riding pose with its hip on the seat.
static func _rider(canvas: CanvasItem, p: Vector2, facing: String, atlas: Texture2D) -> void:
    if atlas == null:
        return
    var pts: Dictionary = Palettes.RIDE_POINTS.get(facing, {})
    var pin: Vector2 = pts.get("hip", Vector2(Palettes.CAST_FOOT.x, 62.0))
    var hip := seat_point(p, "motorcycle", facing)
    var cell := Variants.display_region(facing, Palettes.RIDE_POSE)
    var s := Variants.WORLD_SCALE
    var dest := Rect2((hip - pin * s).round(), (cell.size * s).round())
    canvas.draw_texture_rect_region(atlas, dest, cell)

static func _shadow(canvas: CanvasItem, p: Vector2, rx: float) -> void:
    var pts := PackedVector2Array()
    for i in range(18):
        var a := TAU * float(i) / 18.0
        pts.append(p + Vector2(cos(a) * rx, -2.0 + sin(a) * 6.0))
    canvas.draw_colored_polygon(pts, Color(0.02, 0.03, 0.035, 0.3))

# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# The motorcycle: a naked sport bike. v0.207 drew it; v0.215 redrew it in
# the same detail as the cars (car_models.gd): smooth glossy bodywork, a
# chrome exhaust with heat-blued headers, wave brake discs, cast wheels,
# the chain and sprockets, a finned engine and the cockpit. Drawn at art
# size round the ground point; draw_ride scales it. Side on it is about 62
# long and 41 tall; the seat, bars and pegs meet the rider's pose
# (SEATS, ride_point).
# ---------------------------------------------------------------------------

const GOLD_DARK := Color("a87a2c")
const ALLOY := Color("8a9096")
const ALLOY_DARK := Color("3a3f44")
const BLACK := Color("15181a")

## A shaded polygon given as [x, y] pairs for a right-facing bike.
static func _poly(canvas: CanvasItem, p: Vector2, s: float, xy: Array, top: Color, bottom: Color) -> void:
    var poly := VehicleParts.pts(p, s, xy)
    var y0 := INF
    var y1 := -INF
    for v in poly:
        y0 = minf(y0, v.y)
        y1 = maxf(y1, v.y)
    VehicleParts.shaded(canvas, poly, top, bottom, y0, y1)

## A smooth outline (points [x, y] or [x, y, 1] for a sharp corner) cached
## per part and facing.
static func _curve(p: Vector2, s: float, key: String, xy: Array, passes: int = 2) -> PackedVector2Array:
    return CarModels._shape("moto|%s|%d" % [key, int(s)], p, s, xy, passes)

static func _ybounds(xy: Array) -> Vector2:
    var y0 := INF
    var y1 := -INF
    for v in xy:
        y0 = minf(y0, float(v[1]))
        y1 = maxf(y1, float(v[1]))
    return Vector2(y0, y1)

## Glossy paint on a smooth panel: a sky reflection, a bright highlight band
## a third of the way down, the colour, then dark underneath.
static func _gloss(canvas: CanvasItem, p: Vector2, s: float, key: String, xy: Array, col: Color, passes: int = 2) -> void:
    var b := _ybounds(xy)
    var h := b.y - b.x
    var stops := [[b.x, col.lightened(0.42)], [b.x + h * 0.2, col.lightened(0.16)], [b.x + h * 0.3, col.lightened(0.55)], [b.x + h * 0.4, col.lightened(0.12)],
        [b.x + h * 0.72, col.darkened(0.12)], [b.y, col.darkened(0.48)]]
    CarModels.paint(canvas, _curve(p, s, key, xy, passes), stops, p.y, CarModels._key(p, "moto|%s|%d" % [key, int(s)]))

## Polished metal: bright bands where it catches the sky and the road.
static func _chrome(canvas: CanvasItem, p: Vector2, s: float, key: String, xy: Array, passes: int = 2, tint: Color = Color.WHITE) -> void:
    var b := _ybounds(xy)
    var h := b.y - b.x
    var stops := [[b.x, Color("dfe4e7") * tint], [b.x + h * 0.25, Color("8a9096") * tint], [b.x + h * 0.42, Color("f6f8f9") * tint], [b.x + h * 0.62, Color("6d7478") * tint],
        [b.x + h * 0.85, Color("aab2b8") * tint], [b.y, Color("3a3f44") * tint]]
    CarModels.paint(canvas, _curve(p, s, key, xy, passes), stops, p.y, CarModels._key(p, "moto|%s|%d" % [key, int(s)]))

## A cast wheel: tyre with a rounded, lit profile and tread, the rim lip and
## its stripe in the bike's colour, a wave-cut drilled brake disc, Y-split
## spokes turning while it rides (blurred at speed), the hub, the valve.
static func _moto_wheel(canvas: CanvasItem, c: Vector2, r: float, t: float, moving: bool, col: Color, disc_r: float, caliper_at: float) -> void:
    var spin := fmod(t * 9.0, TAU) if moving else 0.0
    canvas.draw_circle(c, r, TYRE)
    canvas.draw_arc(c, r - 0.9, PI * 1.08, PI * 1.92, 14, Color("3a3f45"), 1.0)
    canvas.draw_arc(c, r - 0.4, PI * 0.2, PI * 0.8, 10, Color("050607"), 0.8)
    var tread := PackedVector2Array()
    for k in range(16):
        var a := spin + TAU * float(k) / 16.0
        var o := Vector2(cos(a), sin(a))
        var o2 := Vector2(cos(a + 0.12), sin(a + 0.12))
        tread.append(c + o * (r - 1.6))
        tread.append(c + o2 * r)
    canvas.draw_multiline(tread, Color("07080a"), 0.6)
    canvas.draw_circle(c, r * 0.8, Color("23272c"))
    # Sidewall lettering, a few light dashes that turn with the tyre.
    var letters := PackedVector2Array()
    for k2 in range(6):
        var a2 := spin + 0.3 + float(k2) * 0.16
        letters.append(c + Vector2(cos(a2), sin(a2)) * r * 0.75)
        letters.append(c + Vector2(cos(a2 + 0.08), sin(a2 + 0.08)) * r * 0.75)
    canvas.draw_multiline(letters, Color(1, 1, 1, 0.22), 0.5)
    var rim := r * 0.7
    canvas.draw_circle(c, rim, Color("c9cdd1"))
    canvas.draw_arc(c, rim - 0.2, PI * 1.1, PI * 1.9, 10, Color.WHITE, 0.4)
    canvas.draw_arc(c, rim - 0.7, 0.0, TAU, 28, col, 0.7)
    canvas.draw_circle(c, rim - 1.1, Color("17191c"))
    if disc_r > 0.0:
        # A wave rotor: the outline scalloped, the drillings, the carrier.
        var wave := PackedVector2Array()
        for k3 in range(25):
            var a3 := spin + TAU * float(k3) / 24.0
            wave.append(c + Vector2(cos(a3), sin(a3)) * (disc_r - (0.0 if k3 % 2 == 0 else 0.5)))
        CarModels.fill(canvas, wave, PackedColorArray([Color("b9c0c6")]))
        canvas.draw_arc(c, disc_r - 1.0, 0.0, TAU, 20, Color("8f979d"), 1.0)
        var holes := PackedVector2Array()
        for k4 in range(12):
            var a4 := spin + TAU * float(k4) / 12.0
            var hc := c + Vector2(cos(a4), sin(a4)) * (disc_r - 1.6)
            holes.append(hc - Vector2(0.25, 0.0))
            holes.append(hc + Vector2(0.25, 0.0))
        canvas.draw_multiline(holes, Color("4a5056"), 0.5)
        canvas.draw_circle(c, disc_r * 0.6, GOLD_DARK)
        canvas.draw_circle(c, disc_r * 0.5, Color("2b2f34"))
    # Y spokes: each spoke splits in two near the rim.
    var shade := PackedVector2Array()
    var lit := PackedVector2Array()
    for k5 in range(5):
        var a5 := spin + TAU * float(k5) / 5.0
        var d := Vector2(cos(a5), sin(a5))
        var nrm := Vector2(-d.y, d.x)
        var mid := c + d * rim * 0.55
        shade.append(c + d * rim * 0.26 - nrm * 0.3)
        shade.append(mid - nrm * 0.3)
        lit.append(c + d * rim * 0.26 + nrm * 0.25)
        lit.append(mid + nrm * 0.25)
        for off: float in [-0.22, 0.22]:
            var d2 := Vector2(cos(a5 + off), sin(a5 + off))
            shade.append(mid - nrm * 0.25)
            shade.append(c + d2 * (rim - 1.0) - nrm * 0.25)
            lit.append(mid + nrm * 0.2)
            lit.append(c + d2 * (rim - 1.0) + nrm * 0.2)
    canvas.draw_multiline(shade, Color("2a2e33"), 1.3)
    canvas.draw_multiline(lit, Color("6d7478"), 0.5)
    if moving:
        canvas.draw_arc(c, rim * 0.62, 0.0, TAU, 20, Color(0.2, 0.22, 0.25, 0.45), rim * 0.55)
    canvas.draw_circle(c, rim * 0.3, Color("2b2f34"))
    canvas.draw_circle(c, rim * 0.22, ALLOY)
    canvas.draw_circle(c, rim * 0.12, VehicleParts.CHROME)
    var valve := c + Vector2(cos(spin + 1.0), sin(spin + 1.0)) * (rim - 1.4)
    canvas.draw_circle(valve, 0.4, Color("d9a441"))
    if disc_r > 0.0:
        # A radial four-pot caliper, its pads, the braided brake line.
        var cd := Vector2(cos(caliper_at), sin(caliper_at))
        var cn := Vector2(-cd.y, cd.x)
        var cp := c + cd * (disc_r - 1.4)
        var body := PackedVector2Array([cp - cn * 2.2 - cd * 1.3, cp + cn * 2.2 - cd * 1.3, cp + cn * 1.8 + cd * 1.6, cp - cn * 1.8 + cd * 1.6])
        CarModels.fill(canvas, body, PackedColorArray([CALIPER]))
        canvas.draw_line(cp - cn * 2.0 - cd * 1.1, cp + cn * 2.0 - cd * 1.1, CALIPER.lightened(0.45), 0.5)
        canvas.draw_circle(cp + cn * 1.0, 0.35, Color("e8ecee"))
        canvas.draw_circle(cp - cn * 1.0, 0.35, Color("e8ecee"))

## Side on, everything behind the rider: wheels, swing arm, chain, shock,
## exhaust, engine, radiator, trellis frame, tank, seat, tail, and the bars
## swept back to the pose's `grip` and the peg under its boot (`peg`).
static func _moto_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool, grip: Vector2, peg: Vector2) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    var rear: Vector2 = P.call(-21.0, -10.5)
    var front: Vector2 = P.call(22.0, -10.5)
    var dark := col.darkened(0.35)
    # Contact shadows under the tyres.
    VehicleParts.ground_shadow(canvas, P.call(-21.0, -0.3), 7.0, 1.3)
    VehicleParts.ground_shadow(canvas, P.call(22.0, -0.3), 6.5, 1.2)
    # Wheels (the front caliper sits behind the fork, the rear one under the
    # swing arm).
    _moto_wheel(canvas, rear, 10.5, t, moving, col, 4.8, PI * 0.25 if right else PI * 0.75)
    _moto_wheel(canvas, front, 10.5, t, moving, col, 6.6, PI * 1.25 if right else PI * 1.75)
    # Sprockets with their teeth, and the chain: two runs of links.
    var spin := fmod(t * 9.0, TAU) if moving else 0.0
    canvas.draw_circle(rear, 3.8, Color("5d6469"))
    canvas.draw_circle(rear, 2.6, Color("2b2f34"))
    var teeth := PackedVector2Array()
    for k in range(14):
        var a := spin + TAU * float(k) / 14.0
        teeth.append(rear + Vector2(cos(a), sin(a)) * 3.4)
        teeth.append(rear + Vector2(cos(a), sin(a)) * 4.2)
    canvas.draw_multiline(teeth, Color("6d7478"), 0.6)
    var fs: Vector2 = P.call(-2.0, -15.0)
    canvas.draw_circle(fs, 1.9, Color("5d6469"))
    for run in [[fs + Vector2(0.0, -1.9), rear + Vector2(0.0, -4.0)], [fs + Vector2(0.0, 1.9), rear + Vector2(0.0, 4.0)]]:
        var a0: Vector2 = run[0]
        var a1: Vector2 = run[1]
        canvas.draw_line(a0, a1, Color("2a2e33"), 1.2)
        var links := PackedVector2Array()
        var n := int(a0.distance_to(a1) / 1.2)
        var ph := fmod(t * 6.0, 1.0) if moving else 0.0
        for k2 in range(n):
            var f := (float(k2) + ph) / float(maxi(n, 1))
            var q := a0.lerp(a1, f)
            links.append(q - (a1 - a0).normalized() * 0.3)
            links.append(q + (a1 - a0).normalized() * 0.3)
        canvas.draw_multiline(links, Color("9aa2a8"), 0.7)
    # Swing arm: a cast beam with a lit top edge, the chain adjuster.
    _chrome(canvas, p, s, "arm", [[-2, -18.2], [-12, -15.6], [-21.5, -12.6, 1], [-21.5, -8.6, 1], [-12, -11.2], [-2, -13.8]], 1, Color(0.55, 0.57, 0.6))
    canvas.draw_line(P.call(-3.0, -17.8), P.call(-20.0, -12.4), Color("aab2b8"), 0.5)
    canvas.draw_rect(VehicleParts.rc(p, s, -21.8, -12.2, 2.6, 2.4), ALLOY_DARK, true)
    canvas.draw_circle(rear, 1.3, VehicleParts.CHROME)
    canvas.draw_circle(rear, 0.6, ALLOY_DARK)
    # Rear shock: the gold spring, the body and its piggyback reservoir.
    canvas.draw_line(P.call(-6.0, -26.0), P.call(-10.0, -15.5), Color("2a2e33"), 1.8)
    canvas.draw_line(P.call(-6.2, -25.8), P.call(-9.6, -16.6), Color("8a9096"), 0.4)
    var coil := PackedVector2Array()
    for k3 in range(7):
        var cc: Vector2 = P.call(-6.4 - float(k3) * 0.58, -24.6 + float(k3) * 1.45)
        coil.append(cc + Vector2(-1.5, 0.45))
        coil.append(cc + Vector2(1.5, -0.45))
    canvas.draw_multiline(coil, GOLD, 0.9)
    _poly(canvas, p, s, [[-4.6, -26.4], [-2.6, -26.0], [-2.8, -21.8], [-4.8, -22.2]], Color("e0e4e6"), Color("6d7478"))
    # Exhaust: headers out of the head, heat-blued where they bend, round
    # the engine into a collector, then the underslung can.
    var hdr := VehicleParts.pts(p, s, [[10, -20], [11, -13], [8, -9.5], [-4, -9.2], [-9, -11]])
    canvas.draw_polyline(hdr, Color("2a2e33"), 2.2)
    var grad := PackedColorArray([Color("d8b06a"), Color("8f7aa8"), Color("8a9096"), Color("aab2b8")])
    for k4 in range(hdr.size() - 1):
        canvas.draw_line(hdr[k4], hdr[k4 + 1], grad[k4], 1.4)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[10.3, -19], [11.2, -13.4], [8.2, -10]]), Color(1, 1, 1, 0.5), 0.4)
    _chrome(canvas, p, s, "can", [[-9, -13.2], [-17, -16.6], [-24, -19.8], [-25.8, -15.8], [-18, -12.4], [-10, -9.0]], 2)
    # A perforated heat shield over the can, the carbon end cap.
    _poly(canvas, p, s, [[-12.5, -14.2], [-19.5, -17.2], [-20.2, -15.6], [-13.2, -12.6]], Color("4a5056"), Color("23272b"))
    var perf := PackedVector2Array()
    for k5 in range(4):
        var hp: Vector2 = P.call(-14.0 - float(k5) * 1.6, -14.0 - float(k5) * 0.7)
        perf.append(hp)
        perf.append(hp + Vector2(0.5, 0.0))
    canvas.draw_multiline(perf, Color("0e1012"), 0.6)
    _poly(canvas, p, s, [[-24, -19.8], [-26.8, -20.6], [-28.0, -17.0], [-25.8, -15.8]], CARBON.lightened(0.2), CARBON)
    canvas.draw_circle(P.call(-27.2, -18.6), 1.0, Color("0a0b0d"))
    canvas.draw_circle(P.call(-27.2, -18.6), 0.4, Color("5a3a20"))
    # Engine: crankcase, the finned cylinder and head, the cam cover's bolts,
    # the clutch cover with its bolt ring, the oil sight glass, the
    # sprocket cover.
    _poly(canvas, p, s, [[-4, -22], [8, -23], [10.5, -16], [7, -11], [-3, -11], [-5.5, -15]], Color("8a9096"), Color("2a2e33"))
    _poly(canvas, p, s, [[1, -27], [9.5, -27.5], [11.5, -21], [3, -20.5]], Color("9aa2a8"), Color("3a3f44"))
    var fins := PackedVector2Array()
    for k6 in range(5):
        var y := -26.2 + float(k6) * 1.2
        fins.append(P.call(1.6 + float(k6) * 0.3, y))
        fins.append(P.call(10.2 + float(k6) * 0.3, y - 0.3))
    canvas.draw_multiline(fins, Color("2a2e33"), 0.5)
    _poly(canvas, p, s, [[1.5, -29.0], [9.5, -29.4], [10.0, -27.4], [1.2, -27.0]], Color("2b2f34"), BLACK)
    for bx in [2.6, 5.4, 8.2]:
        canvas.draw_circle(P.call(float(bx), -28.2), 0.35, VehicleParts.CHROME)
    var cl: Vector2 = P.call(1.5, -15.5)
    canvas.draw_circle(cl, 3.6, Color("6d7478"))
    canvas.draw_circle(cl, 2.9, Color("d0d4d7"))
    canvas.draw_arc(cl, 2.9, PI * 1.1, PI * 1.6, 6, Color.WHITE, 0.5)
    var bolts := PackedVector2Array()
    for k7 in range(6):
        var a7 := TAU * float(k7) / 6.0 + 0.3
        var bp := cl + Vector2(cos(a7), sin(a7)) * 2.3
        bolts.append(bp - Vector2(0.2, 0.0))
        bolts.append(bp + Vector2(0.2, 0.0))
    canvas.draw_multiline(bolts, Color("5d6469"), 0.5)
    canvas.draw_circle(cl, 0.9, Color("ffb347").darkened(0.3))
    canvas.draw_circle(cl, 0.5, Color("ffd27a"))
    _poly(canvas, p, s, [[-4.4, -20.6], [-0.4, -20.8], [-0.6, -17.2], [-4.4, -17.4]], Color("3a3f44"), BLACK)
    # Radiator in front of the engine, a shroud in the bike's colour.
    _poly(canvas, p, s, [[10, -29], [13.5, -29], [13.5, -18.5], [10.5, -18]], Color("3a3f44"), BLACK)
    var core := PackedVector2Array()
    for k8 in range(7):
        var ry := -28.2 + float(k8) * 1.45
        core.append(P.call(10.4, ry))
        core.append(P.call(13.2, ry))
    canvas.draw_multiline(core, Color("5d6469"), 0.4)
    _gloss(canvas, p, s, "shroud", [[12.6, -30.0], [15.2, -30.4], [15.6, -25.0], [13.4, -21.6, 1], [12.4, -22.6]], col, 1)
    # Trellis frame from the steering head to the swing-arm pivot, welded.
    var fr: Array = [[[13.5, -33], [4, -27.5]], [[14, -28.5], [5, -22]], [[4, -27.5], [5, -22]], [[4, -27.5], [-3, -26]],
        [[5, -22], [-2, -17]], [[-3, -26], [-2, -17]], [[4, -27.5], [-2, -17]], [[-3, -26], [-14, -25]]]
    var tube := PackedVector2Array()
    var tube_lit := PackedVector2Array()
    var welds := PackedVector2Array()
    for seg in fr:
        tube.append(P.call(float(seg[0][0]), float(seg[0][1])))
        tube.append(P.call(float(seg[1][0]), float(seg[1][1])))
        tube_lit.append(P.call(float(seg[0][0]), float(seg[0][1]) - 0.35))
        tube_lit.append(P.call(float(seg[1][0]), float(seg[1][1]) - 0.35))
        welds.append(P.call(float(seg[0][0]), float(seg[0][1])))
    canvas.draw_multiline(tube, CALIPER.darkened(0.15), 1.1)
    canvas.draw_multiline(tube_lit, CALIPER.lightened(0.4), 0.35)
    for w in welds:
        canvas.draw_circle(w, 0.6, CALIPER.darkened(0.3))
    canvas.draw_circle(P.call(-2.0, -17.0), 1.4, ALLOY_DARK)
    canvas.draw_circle(P.call(-2.0, -17.0), 0.7, VehicleParts.CHROME)
    # Side panel under the seat with the bike's number, the subframe.
    _gloss(canvas, p, s, "panel", [[0.5, -27.2], [-13.2, -27.6], [-12.2, -23.4], [-1.0, -22.4]], col, 1)
    canvas.draw_rect(VehicleParts.rc(p, s, -9.0, -26.4, 4.0, 2.2), Color("e8ecee"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, -8.4, -26.0, 0.8, 1.4), BLACK, true)
    canvas.draw_rect(VehicleParts.rc(p, s, -6.8, -26.0, 0.8, 1.4), BLACK, true)
    canvas.draw_line(P.call(-12.0, -23.5), P.call(-19.0, -26.5), Color("3a3f44"), 0.9)
    # Tank: sculpted and glossy, the knee recess, the race stripe, the badge
    # and the flush fuel cap.
    _gloss(canvas, p, s, "tank", [[1, -28.5], [2.6, -32.6], [5.5, -35.0], [9.0, -35.8], [12.6, -35.2], [14.6, -31.4], [12.2, -27.0, 1], [2.5, -26.4, 1]], col, 3)
    _poly(canvas, p, s, [[3.5, -29.4], [8.5, -30.0], [9.2, -27.6], [3.6, -27.2]], Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.30))
    canvas.draw_polyline(VehicleParts.pts(p, s, [[2.2, -31.2], [7.5, -33.0], [13.6, -32.2]]), Color(1, 1, 1, 0.9), 0.8)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[2.6, -30.4], [7.6, -32.2], [13.8, -31.4]]), col.darkened(0.5), 0.4)
    canvas.draw_rect(VehicleParts.rc(p, s, 8.5, -30.6, 3.2, 1.5), Color("e8ecee"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 8.9, -30.3, 2.4, 0.9), col.darkened(0.25), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 9.2, -36.4, 2.6, 0.9), ALLOY, true)
    canvas.draw_rect(VehicleParts.rc(p, s, 9.6, -36.2, 1.8, 0.4), Color("e8ecee"), true)
    # Seat: the rider's stitched pad, the pillion pad stepped up behind.
    _poly(canvas, p, s, [[-15.5, -29.8], [0, -29.0], [2.5, -27.2], [0, -26.6], [-15, -26.5]], Color("3a3f45"), SEAT)
    canvas.draw_line(P.call(-15.0, -29.5), P.call(0.0, -28.8), Color("6a7076"), 0.4)
    var stitch := PackedVector2Array()
    for k9 in range(7):
        var sx: float = -14.0 + float(k9) * 2.1
        stitch.append(P.call(sx, -28.0))
        stitch.append(P.call(sx + 1.0, -27.95))
    canvas.draw_multiline(stitch, Color("8a9096"), 0.3)
    # Tail cowl sweeping up, glossy, the LED tail lamp, the plate hanger
    # with the plate and its lamp, the signals.
    _gloss(canvas, p, s, "tail", [[-15, -26.5, 1], [-16.6, -29.8], [-21.5, -31.8], [-29.0, -34.0], [-30.4, -32.2, 1], [-24.5, -27.4]], col, 2)
    _poly(canvas, p, s, [[-17, -30.0], [-22.5, -31.9], [-22.2, -30.4], [-16.8, -28.8]], Color("2b2f34"), BLACK)
    VehicleParts.lamp(canvas, VehicleParts.rc(p, s, -31.2, -34.0, 1.8, 2.2), VehicleParts.TAIL)
    canvas.draw_rect(VehicleParts.rc(p, s, -31.0, -33.7, 0.6, 1.6), Color("ffb0a8"), true)
    canvas.draw_line(P.call(-24.0, -27.5), P.call(-29.0, -21.5), Color("2a2e33"), 1.0)
    canvas.draw_rect(VehicleParts.rc(p, s, -30.8, -23.2, 1.4, 4.8), Color("eceee6"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, -30.8, -23.2, 1.4, 0.6), Color("2a5d8f"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, -29.6, -24.0, 1.0, 0.6), Color("fff4c8"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, -27.8, -24.6, 1.8, 1.0), VehicleParts.AMBER, true)
    canvas.draw_line(P.call(-26.0, -24.1), P.call(-24.0, -24.6), Color("2a2e33"), 0.5)
    # Rear hugger over the tyre.
    canvas.draw_arc(rear, 11.6, PI * 1.08 if right else PI * 1.62, PI * 1.38 if right else PI * 1.92, 8, Color("2a2e33"), 1.4)
    canvas.draw_arc(rear, 12.2, PI * 1.12 if right else PI * 1.64, PI * 1.34 if right else PI * 1.88, 6, Color("4a5056"), 0.4)
    # Kickstand folded up, the rear brake pedal.
    canvas.draw_line(P.call(-3.0, -12.0), P.call(-10.0, -10.4), Color("2a2e33"), 0.9)
    # The rider's foot peg on its hanger under the boot, the gear lever.
    var pg: Vector2 = P.call(peg.x, peg.y)
    _poly(canvas, p, s, [[peg.x - 1.0, peg.y - 0.6], [-1.0, -19.0], [-3.2, -17.4], [peg.x - 2.4, peg.y + 0.4]], Color("c9cdd1"), Color("6d7478"))
    canvas.draw_line(pg + Vector2(-2.0, 0.0), pg + Vector2(2.0, 0.0), Color("2a2e33"), 1.6)
    canvas.draw_line(pg + Vector2(-1.6, -0.5), pg + Vector2(1.6, -0.5), Color("5d6469"), 0.4)
    canvas.draw_line(pg + Vector2(0.0, -1.0), pg + Vector2(4.5 * s, -2.0), Color("aab2b8"), 0.6)
    # Bars swept back from the top clamp to the grip, the lever, the mirror.
    var gp: Vector2 = P.call(grip.x, grip.y)
    canvas.draw_line(P.call(14.5, -35.4), gp, Color("2a2e33"), 1.3)
    canvas.draw_line(P.call(14.5, -35.7), gp + Vector2(0.0, -0.3), Color("6d7478"), 0.3)
    canvas.draw_line(gp, gp + Vector2(-1.6 * s, 0.4), Color("15181a"), 1.9)
    canvas.draw_line(gp + Vector2(0.4 * s, 0.8), gp + Vector2(3.0 * s, 1.6), Color("aab2b8"), 0.5)
    canvas.draw_line(P.call(12.0, -35.2), P.call(10.5, -40.5), Color("3a3f44"), 0.6)
    _poly(canvas, p, s, [[8.5, -41.6], [12.5, -41.8], [12.0, -40.0], [9.0, -40.0]], Color("3a3f44"), BLACK)
    canvas.draw_line(P.call(9.2, -41.4), P.call(12.0, -41.5), Color("9fc2dc"), 0.4)

## Side on, in front of the rider: the fork, the front fender, the headlamp
## under its flyscreen and the dash.
static func _moto_front_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color) -> void:
    var s := 1.0 if right else -1.0
    var P := func(x: float, y: float) -> Vector2: return VehicleParts.pt(p, s, x, y)
    # Upside-down fork: anodised gold outer tubes with a bright edge, black
    # stanchions with a chrome glint, the axle clamp and its bolts, the
    # triple clamps, the brake line down to the caliper.
    canvas.draw_line(P.call(14.0, -35.0), P.call(18.2, -23.0), GOLD_DARK, 2.8)
    canvas.draw_line(P.call(14.2, -35.0), P.call(18.4, -23.0), GOLD, 1.6)
    canvas.draw_line(P.call(13.6, -35.0), P.call(17.8, -23.0), GOLD.lightened(0.5), 0.5)
    canvas.draw_line(P.call(18.2, -23.0), P.call(22.0, -11.5), Color("1e2124"), 1.9)
    canvas.draw_line(P.call(17.8, -22.6), P.call(21.4, -12.0), Color("aab2b8"), 0.4)
    _poly(canvas, p, s, [[20.0, -13.6], [23.8, -13.6], [23.8, -9.6], [20.4, -9.6]], Color("6d7478"), Color("2a2e33"))
    canvas.draw_circle(P.call(21.2, -12.4), 0.35, VehicleParts.CHROME)
    canvas.draw_circle(P.call(21.2, -10.8), 0.35, VehicleParts.CHROME)
    canvas.draw_line(P.call(12.5, -35.2), P.call(16.0, -34.6), Color("aab2b8"), 1.2)
    canvas.draw_line(P.call(14.2, -29.6), P.call(17.0, -29.0), Color("aab2b8"), 1.0)
    canvas.draw_polyline(VehicleParts.pts(p, s, [[15.0, -31.0], [17.6, -24.0], [19.4, -17.0], [19.6, -13.8]]), Color("2a2e33"), 0.6)
    # Front fender hugging the tyre, glossy.
    canvas.draw_arc(P.call(22.0, -10.5), 11.6, PI * 1.32 if right else PI * 1.18, PI * 1.82 if right else PI * 1.68, 10, col.darkened(0.15), 1.6)
    canvas.draw_arc(P.call(22.0, -10.5), 12.1, PI * 1.36 if right else PI * 1.22, PI * 1.62 if right else PI * 1.64, 8, col.lightened(0.5), 0.5)
    # Headlamp: an angular LED unit, its projector and daytime light bar.
    _poly(canvas, p, s, [[16.5, -35], [22, -34], [23.5, -30], [21, -27.5], [17.5, -28.5]], Color("33373c"), BLACK)
    var hl := VehicleParts.rc(p, s, 20.8, -32.8, 2.4, 3.2)
    VehicleParts.lamp(canvas, hl, LAMP)
    canvas.draw_circle(hl.get_center(), 0.8, Color.WHITE)
    canvas.draw_line(P.call(18.0, -29.2), P.call(21.4, -28.2), Color("e8f6ff"), 0.6)
    canvas.draw_rect(VehicleParts.rc(p, s, 19.0, -31.2, 1.6, 0.9), VehicleParts.AMBER, true)
    # Flyscreen: tinted glass with a reflection.
    var fs := VehicleParts.pts(p, s, [[15.5, -38.5], [19.5, -37.5], [21.5, -34.5], [16.5, -35]])
    VehicleParts.shaded(canvas, fs, Color(0.35, 0.45, 0.55, 0.85), Color(0.12, 0.16, 0.2, 0.9), -38.5, -34.5)
    canvas.draw_line(P.call(16.0, -38.2), P.call(19.5, -37.3), Color(1, 1, 1, 0.55), 0.4)
    # The TFT dash with its readouts.
    canvas.draw_rect(VehicleParts.rc(p, s, 12.4, -37.7, 3.2, 2.2), BLACK, true)
    canvas.draw_rect(VehicleParts.rc(p, s, 12.8, -37.3, 2.4, 1.4), Color("103040"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 12.9, -37.2, 1.4, 0.4), Color("7fd8ff"), true)
    canvas.draw_rect(VehicleParts.rc(p, s, 12.9, -36.6, 2.0, 0.3), Color("39ff75"), true)


## From the front: rider first, then this over the rider's middle: tyre and
## fender, the fork with its calipers, the radiator and engine between the
## shins, the headlamp, flyscreen, bars, mirrors and signals.
static func _moto_front(canvas: CanvasItem, p: Vector2, col: Color, t: float) -> void:
    # Engine and radiator between the legs, behind the wheel.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-6, -24), p + Vector2(6, -24), p + Vector2(6.5, -9), p + Vector2(-6.5, -9)]), Color("4a4f54"), Color("1e2124"), -24.0, -9.0)
    var core := PackedVector2Array()
    for k in range(7):
        core.append(p + Vector2(-5.5, -23.2 + float(k) * 2.0))
        core.append(p + Vector2(5.5, -23.2 + float(k) * 2.0))
    canvas.draw_multiline(core, Color("5d6469"), 0.4)
    for sx: float in [-1.0, 1.0]:
        canvas.draw_polyline(PackedVector2Array([p + Vector2(sx * 2.0, -12.0), p + Vector2(sx * 3.5, -8.0), p + Vector2(sx * 2.5, -5.0)]), Color("b48a5a"), 1.1)
        canvas.draw_polyline(PackedVector2Array([p + Vector2(sx * 1.8, -12.0), p + Vector2(sx * 3.2, -8.2)]), Color(1, 1, 1, 0.35), 0.4)
        # Radiator shrouds in the bike's colour either side.
        _gloss(canvas, p, sx, "fshroud", [[6.0, -25.0], [8.6, -24.4], [8.2, -17.0, 1], [6.2, -18.0]], col, 1)
    _moto_tyre_end(canvas, p, 3.6, t, false)
    # Fork legs with the calipers, the fender over the tyre.
    for sx2: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx2 * 5.5, -28.0), p + Vector2(sx2 * 5.5, -19.0), GOLD_DARK, 2.4)
        canvas.draw_line(p + Vector2(sx2 * 5.5 - 0.2, -28.0), p + Vector2(sx2 * 5.5 - 0.2, -19.0), GOLD, 1.4)
        canvas.draw_line(p + Vector2(sx2 * 5.5 - 0.7, -28.0), p + Vector2(sx2 * 5.5 - 0.7, -19.0), GOLD.lightened(0.5), 0.4)
        canvas.draw_line(p + Vector2(sx2 * 5.5, -19.0), p + Vector2(sx2 * 5.5, -10.0), Color("1e2124"), 1.7)
        canvas.draw_line(p + Vector2(sx2 * 5.5 - 0.5, -19.0), p + Vector2(sx2 * 5.5 - 0.5, -10.5), Color("8a9096"), 0.3)
        canvas.draw_rect(Rect2(p + Vector2(sx2 * 5.5 - 1.7, -14.2), Vector2(3.4, 3.8)), CALIPER, true)
        canvas.draw_rect(Rect2(p + Vector2(sx2 * 5.5 - 1.7, -14.2), Vector2(3.4, 0.9)), CALIPER.lightened(0.4), true)
        canvas.draw_line(p + Vector2(sx2 * 4.0, -15.0), p + Vector2(sx2 * 3.6, -10.0), Color("b9c0c6"), 0.6)
    _gloss(canvas, p, 1.0, "ffender", [[-4.8, -22.5], [0.0, -23.2], [4.8, -22.5], [4.2, -18.5, 1], [-4.2, -18.5, 1]], col, 1)
    # Bars between the gloves, with the triple clamp and its bolts.
    canvas.draw_line(p + Vector2(-9.5, -23.0), p + Vector2(9.5, -23.0), Color("2a2e33"), 1.3)
    canvas.draw_line(p + Vector2(-9.5, -23.3), p + Vector2(9.5, -23.3), Color("6d7478"), 0.3)
    canvas.draw_rect(Rect2(p + Vector2(-6.5, -22.2), Vector2(13.0, 1.2)), Color("aab2b8"), true)
    for bx: float in [-4.5, 4.5]:
        canvas.draw_circle(p + Vector2(bx, -21.6), 0.35, Color("3a3f44"))
    # Headlamp: one wide LED lens, two projectors, the light bar over it, low
    # between the fork legs, under a small flyscreen.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-5, -29), p + Vector2(5, -29), p + Vector2(4.2, -23.5), p + Vector2(-4.2, -23.5)]), Color("3a3f44"), BLACK, -29.0, -23.5)
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-3.6, -27.4), p + Vector2(3.6, -27.4), p + Vector2(3.0, -24.6), p + Vector2(-3.0, -24.6)]), Color("fff6d8"), LAMP, -27.4, -24.6)
    for px: float in [-1.6, 1.6]:
        canvas.draw_circle(p + Vector2(px, -26.0), 0.9, Color.WHITE)
        canvas.draw_circle(p + Vector2(px, -26.0), 0.45, Color("d8f0ff"))
    canvas.draw_line(p + Vector2(-4.0, -28.4), p + Vector2(4.0, -28.4), Color("e8f6ff"), 0.5)
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-3.2, -32.5), p + Vector2(3.2, -32.5), p + Vector2(4.4, -29), p + Vector2(-4.4, -29)]), Color(0.35, 0.45, 0.55, 0.85), Color(0.12, 0.16, 0.2, 0.9), -32.5, -29.0)
    canvas.draw_line(p + Vector2(-1.0, -32.2), p + Vector2(-2.2, -29.4), Color(1, 1, 1, 0.5), 0.5)
    # Mirrors on stalks off the bar ends, the levers, the signals on the fork.
    for sx4: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx4 * 8.0, -23.5), p + Vector2(sx4 * 11.0, -33.0), Color("3a3f44"), 0.6)
        VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(sx4 * 9.0, -35.2), p + Vector2(sx4 * 13.5, -35.2), p + Vector2(sx4 * 13.0, -33.0), p + Vector2(sx4 * 9.5, -33.0)]), Color("3a3f44"), BLACK, -35.2, -33.0)
        canvas.draw_line(p + Vector2(sx4 * 9.4, -34.8), p + Vector2(sx4 * 13.0, -34.8), Color("9fc2dc"), 0.4)
        canvas.draw_line(p + Vector2(sx4 * 6.5, -22.4), p + Vector2(sx4 * 9.6, -21.6), Color("aab2b8"), 0.5)
        VehicleParts.lamp(canvas, Rect2(p + Vector2(sx4 * 7.5 - 0.9, -27.0), Vector2(1.8, 1.4)), VehicleParts.AMBER)

## A tyre seen end on: rounded (dark at the edges, lit across the crown),
## with chevron tread that scrolls while it rides, and the fender shadow.
static func _moto_tyre_end(canvas: CanvasItem, p: Vector2, hw: float, t: float, scroll: bool) -> void:
    var r := Rect2(p + Vector2(-hw, -21.0), Vector2(hw * 2.0, 21.0))
    CarModels._rounded(canvas, r, hw * 0.6, TYRE)
    canvas.draw_rect(Rect2(Vector2(p.x - hw * 0.55, r.position.y + 1.0), Vector2(hw * 1.1, r.size.y - 2.0)), Color("2b2f34"), true)
    canvas.draw_rect(Rect2(Vector2(p.x - hw * 0.2, r.position.y + 1.0), Vector2(hw * 0.4, r.size.y - 2.0)), Color("3a3f45"), true)
    var chev := PackedVector2Array()
    var ph := fmod(t * 20.0, 3.5)
    for k in range(6):
        var y := -2.4 - float(k) * 3.5 + ph
        if y < r.position.y + 1.0:
            continue
        chev.append(p + Vector2(-hw, y))
        chev.append(p + Vector2(0.0, y - 1.2))
        chev.append(p + Vector2(0.0, y - 1.2))
        chev.append(p + Vector2(hw, y))
    canvas.draw_multiline(chev, Color("0a0b0d"), 0.7)
    canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(0, 0, 0, 0.35), true)

## From behind: the bars and mirrors, drawn before the rider.
static func _moto_back_bars(canvas: CanvasItem, p: Vector2) -> void:
    canvas.draw_line(p + Vector2(-9.5, -23.0), p + Vector2(9.5, -23.0), Color("2a2e33"), 1.3)
    for sx: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx * 8.0, -23.5), p + Vector2(sx * 11.0, -33.0), Color("3a3f44"), 0.6)
        VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(sx * 9.0, -35.2), p + Vector2(sx * 13.5, -35.2), p + Vector2(sx * 13.0, -33.0), p + Vector2(sx * 9.5, -33.0)]), Color("6d7478"), Color("2a2e33"), -35.2, -33.0)
        canvas.draw_line(p + Vector2(sx * 9.4, -35.0), p + Vector2(sx * 13.0, -35.0), Color("aab2b8"), 0.4)

## From behind, over the rider's seat: the wide rear tyre, swing arm, the
## exhaust can, the tail cowl with its LED lamp, the plate and signals.
static func _moto_back(canvas: CanvasItem, p: Vector2, col: Color) -> void:
    _moto_tyre_end(canvas, p, 4.8, 0.0, false)
    # Swing arm legs, the caliper, the chain on the left.
    for sx: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx * 6.0, -17.0), p + Vector2(sx * 6.0, -9.0), Color("4a5056"), 1.8)
        canvas.draw_line(p + Vector2(sx * 6.0 - 0.6, -17.0), p + Vector2(sx * 6.0 - 0.6, -9.0), Color("aab2b8"), 0.4)
    canvas.draw_circle(p + Vector2(-6.0, -10.5), 1.3, CALIPER)
    canvas.draw_line(p + Vector2(-5.2, -16.0), p + Vector2(-5.2, -9.0), Color("9aa2a8"), 0.6)
    # Exhaust can on the right: chrome with a carbon cap and the outlet.
    _chrome(canvas, p, 1.0, "bcan", [[6.5, -17.4, 1], [10.6, -17.4, 1], [10.8, -10.8, 1], [6.4, -10.8, 1]], 0)
    canvas.draw_circle(p + Vector2(8.6, -14.0), 2.0, CARBON)
    canvas.draw_circle(p + Vector2(8.6, -14.0), 1.2, Color("0a0b0d"))
    canvas.draw_arc(p + Vector2(8.6, -14.0), 1.9, PI * 1.1, PI * 1.6, 6, Color("5d6469"), 0.4)
    # Hugger, plate hanger and plate with its lamp.
    VehicleParts.shaded(canvas, PackedVector2Array([p + Vector2(-5.5, -20), p + Vector2(5.5, -20), p + Vector2(4.8, -16.5), p + Vector2(-4.8, -16.5)]), Color("3a3f44"), BLACK, -20.0, -16.5)
    canvas.draw_rect(Rect2(p + Vector2(-0.8, -23.0), Vector2(1.6, 4.0)), Color("2a2e33"), true)
    CarModels._plate(canvas, p + Vector2(0.0, -17.6), 8.4, 4.6)
    canvas.draw_rect(Rect2(p + Vector2(-1.0, -20.6), Vector2(2.0, 0.6)), Color("fff4c8"), true)
    for sx2: float in [-1.0, 1.0]:
        canvas.draw_line(p + Vector2(sx2 * 2.0, -22.0), p + Vector2(sx2 * 6.5, -22.5), Color("2a2e33"), 0.6)
        VehicleParts.lamp(canvas, Rect2(p + Vector2(sx2 * 6.5 - 0.9, -23.2), Vector2(1.8, 1.4)), VehicleParts.AMBER)
    # Tail cowl under the rider's seat, glossy, its split LED lamp.
    _gloss(canvas, p, 1.0, "btail", [[-6.0, -27.6, 1], [6.0, -27.6, 1], [5.0, -24.0], [4.0, -23.0, 1], [-4.0, -23.0, 1], [-5.0, -24.0]], col, 1)
    for sx3: float in [-1.0, 1.0]:
        canvas.draw_polyline(PackedVector2Array([p + Vector2(sx3 * 0.8, -24.4), p + Vector2(sx3 * 4.2, -25.6)]), TAIL, 1.2)
        canvas.draw_polyline(PackedVector2Array([p + Vector2(sx3 * 0.8, -24.7), p + Vector2(sx3 * 4.2, -25.9)]), Color("ffb0a8"), 0.3)
    canvas.draw_line(p + Vector2(-4.0, -25.8), p + Vector2(4.0, -25.8), Color(1.0, 0.6, 0.6, 0.6), 0.4)
