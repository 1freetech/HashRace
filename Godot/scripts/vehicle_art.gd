extends RefCounted

# v0.205 The player's own vehicles, drawn under (or around) the rider in HQ
# City and on the region maps. Side views facing left/right, front and back
# views facing down/up. `rider` draws the player figure at a foot point; the
# bikes call it so the rider sits on them, the car keeps its driver inside.

const GridScenery = preload("res://scripts/grid_scenery.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")

const TYRE := Color("1d2024")
const HUB := Color("8a9096")
const STEEL := Color("5d6469")
const SEAT := Color("15181c")
const GLASS := Color("27384a")
const GLASS_HI := Color("6d8aa3")
const LAMP := Color("ffe08a")
const TAIL := Color("ff4d4d")

## How far up the rider sits (pixels) on each vehicle.
static func rider_lift(kind: String) -> float:
    match kind:
        "ebike":
            return 12.0
        "motorcycle":
            return 15.0
    return 0.0

## Draws the vehicle at `foot` with the rider (a Callable taking the foot
## point the figure should stand on), in the right order for the view.
static func draw_ride(canvas: CanvasItem, foot: Vector2, kind: String, facing: String, col: Color, t: float, moving: bool, rider: Callable) -> void:
    var p := foot.round()
    var k := draw_scale(kind)
    var side := facing in ["left", "right"]
    var right := facing == "right"
    var lift := Vector2(0.0, -rider_lift(kind) * k)
    # The vehicle art is drawn at road-traffic size and scaled by the one
    # vehicle scale every car, bus and truck uses (vehicle_scale.gd); the
    # rider is drawn unscaled.
    var vehicle := func(draw: Callable) -> void:
        canvas.draw_set_transform(p, 0.0, Vector2(k, k))
        draw.call()
        canvas.draw_set_transform(Vector2.ZERO)
    vehicle.call(func() -> void: _shadow(canvas, Vector2.ZERO, 30.0 if kind == "car" else 22.0))
    match kind:
        "car":
            if side:
                # Scales itself, exactly like the cars in traffic.
                GridScenery.draw_road_vehicle(canvas, p, right, "car", col, t, moving)
            else:
                vehicle.call(func() -> void: _car_end(canvas, Vector2.ZERO, col, facing == "down"))
        "motorcycle":
            if side:
                vehicle.call(func() -> void: _moto_side(canvas, Vector2.ZERO, right, col, t, moving))
                rider.call(p + lift + Vector2((-4.0 if right else 4.0) * k, 0.0))
                vehicle.call(func() -> void: _moto_bars_side(canvas, Vector2.ZERO, right, col))
            else:
                rider.call(p + lift)
                vehicle.call(func() -> void: _bike_end(canvas, Vector2.ZERO, col, facing == "down", true))
        _:
            if side:
                vehicle.call(func() -> void: _ebike_side(canvas, Vector2.ZERO, right, col, t, moving))
                rider.call(p + lift + Vector2((-3.0 if right else 3.0) * k, 0.0))
            else:
                rider.call(p + lift)
                vehicle.call(func() -> void: _bike_end(canvas, Vector2.ZERO, col, facing == "down", false))

## Every vehicle shares one scale (vehicle_scale.gd).
static func draw_scale(_kind: String) -> float:
    return VehicleScale.SCALE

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

## The city bus heading up or down the screen: a tall box with the big
## windscreen (front, coming down) or the back window and lamps (going up).
static func draw_bus_end(canvas: CanvasItem, foot: Vector2, col: Color, front: bool) -> void:
    VehicleScale.draw(canvas, foot, func(o: Vector2) -> void: _bus_end_1x(canvas, o, col, front))

static func _bus_end_1x(canvas: CanvasItem, foot: Vector2, col: Color, front: bool) -> void:
    var p := foot.round()
    _shadow(canvas, p, 40.0)
    for dx in [-34.0, 26.0]:
        canvas.draw_rect(Rect2(Vector2(p.x + dx, p.y - 12.0), Vector2(8.0, 12.0)), TYRE, true)
    var body := Rect2(Vector2(p.x - 36.0, p.y - 78.0), Vector2(72.0, 68.0))
    canvas.draw_rect(body, col, true)
    canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 4.0)), col.lightened(0.3), true)
    var glass := Rect2(Vector2(p.x - 30.0, p.y - 70.0), Vector2(60.0, 28.0 if front else 22.0))
    canvas.draw_rect(glass, GLASS, true)
    canvas.draw_rect(Rect2(glass.position, Vector2(glass.size.x, 4.0)), GLASS_HI, true)
    if front:
        canvas.draw_rect(Rect2(Vector2(p.x - 24.0, p.y - 76.0), Vector2(48.0, 5.0)), Color("ffb347"), true)
        for dx2 in [-32.0, 24.0]:
            canvas.draw_rect(Rect2(Vector2(p.x + dx2, p.y - 30.0), Vector2(8.0, 6.0)), LAMP, true)
    else:
        for dx3 in [-32.0, 26.0]:
            canvas.draw_rect(Rect2(Vector2(p.x + dx3, p.y - 32.0), Vector2(6.0, 8.0)), TAIL, true)
    canvas.draw_rect(Rect2(Vector2(p.x - 36.0, p.y - 22.0), Vector2(72.0, 10.0)), Color("e6e6e0"), true)

## A bus stop on the kerb: pole, the round BUS sign, a little shelter
## bench and its name. near = the player is close enough to press E.
static func draw_bus_stop(canvas: CanvasItem, base: Vector2, name: String, near: bool, font: Font) -> void:
    var p := base.round()
    # Bench, pole and sign at the street-furniture scale that goes with the
    # vehicles (vehicle_scale.gd); the name tag below stays at text size.
    canvas.draw_set_transform(p, 0.0, Vector2.ONE * VehicleScale.STOP_SCALE)
    canvas.draw_rect(Rect2(Vector2(-22.0, -30.0), Vector2(30.0, 4.0)), Color("8a6a48"), true)
    canvas.draw_rect(Rect2(Vector2(-20.0, -26.0), Vector2(3.0, 26.0)), STEEL, true)
    canvas.draw_rect(Rect2(Vector2(3.0, -26.0), Vector2(3.0, 26.0)), STEEL, true)
    canvas.draw_rect(Rect2(Vector2(14.0, -70.0), Vector2(3.0, 70.0)), Color("c9cdd0"), true)
    canvas.draw_circle(Vector2(15.5, -76.0), 11.0, Color("1e5aa8"))
    canvas.draw_circle(Vector2(15.5, -76.0), 8.0, Color("f4f6f8"))
    canvas.draw_string(font, Vector2(7.5, -72.5), "BUS", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 7, Color("1e5aa8"))
    canvas.draw_set_transform(Vector2.ZERO)
    var label := name.to_upper()
    var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x + 14.0
    var box := Rect2(Vector2(p.x - w * 0.5, p.y + 4.0), Vector2(w, 18.0))
    canvas.draw_rect(box, Color(0.0, 0.0, 0.0, 0.8), true)
    canvas.draw_rect(box, Color("8fd3ff") if near else Color("1e5aa8"), false, 1.0)
    canvas.draw_string(font, box.position + Vector2(7.0, 13.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("8fd3ff") if near else Color.WHITE)
