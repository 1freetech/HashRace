extends RefCounted

# The region maps after dark. HQ City has its own night
# (facility_night.gd, night_lights.gd); this gives the other maps theirs.
#
# region_map.gd calls begin() before it draws a frame and finish() after it.
# In between, the scenery knows how dark it is:
#   * windows ask room() whether somebody is in, and get a lit room or a dark
#     pane (building_parts.gd, the towers and the mid-rises);
#   * lamps, signs, screens and flames are drawn in lit() colours, with the
#     night tint undone, so they shine while the map round them is dark;
#   * the light they throw is collected in lights, and night_lights.gd lays it
#     over the map as soft additive glows.
# dress() adds what belongs to one kind of scenery: cabin lights on a crane,
# flood lights on a mast, the red lamps on a cooling tower.
#
# By day level is 0: nothing here draws anything and every colour comes back
# as it was, so the maps look exactly as they do without this file.

const LAMP := Color(1.0, 0.86, 0.55)
const WARM := Color(1.0, 0.80, 0.48)
const FLOOD := Color(1.0, 0.95, 0.82)
const RED := Color(1.0, 0.28, 0.20)
const GREEN := Color(0.35, 1.0, 0.55)
const CYAN := Color(0.35, 0.85, 1.0)
## Rooms: [the light by the ceiling, the light lower down, the glow outside].
const ROOMS: Array = [
    [Color("fff2c8"), Color("eeb35a"), Color(1.0, 0.78, 0.42)],
    [Color("fff8e4"), Color("f2d596"), Color(1.0, 0.88, 0.62)],
    [Color("f1f8ff"), Color("b9d4ea"), Color(0.72, 0.88, 1.0)],
    [Color("ffd58a"), Color("c97a38"), Color(1.0, 0.64, 0.30)],
    [Color("a8c8ff"), Color("5a78c8"), Color(0.45, 0.60, 1.0)],
]
## What an empty room does to the pane: the sky is gone from the glass.
const DARK_PANE := Color(0.03, 0.05, 0.13)
## Which rooms are lit changes every this many hours.
const SHIFT := 3
## The port's gantry cranes, as port_scenery.gd builds them.
const CRANE_SPAN := 190.0
const CRANE_H := 330.0
const CRANE_BOOM := 92.0
## The mining halls and offices on a claim wear HQ City's night pictures.
const HALL_NIGHT: Texture2D = preload("res://art/buildings/modular_mining_hall_night.png")
const FacilityNight = preload("res://scripts/facility_night.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")

static var level := 0.0
static var tint := Color.WHITE
static var hour := 12
static var lights: Array = []
## The lamps among lights by the part of the map they stand in, for hide().
static var _lamps := {}
## Painted windows, worked out once: [[[rect, colour], ...], glow or null].
static var _rooms := {}
static var _rooms_for := ""

## amount: 0 by day to 1 at night. light: the tint that lies over the map.
## map: which map this is, so that no other map's windows are remembered.
static func begin(amount: float, light: Color, at_hour: int, map: String = "") -> void:
    level = clampf(amount, 0.0, 1.0)
    tint = light
    hour = at_hour
    lights = []
    _lamps.clear()
    var now := "%s %d %.3f %s" % [map, hour, level, light]
    if now != _rooms_for:
        _rooms_for = now
        _rooms.clear()

## Back to daylight, for everything else that uses the same art. Returns the
## light collected since begin().
static func finish() -> Array:
    var out := lights
    level = 0.0
    tint = Color.WHITE
    lights = []
    _lamps.clear()
    return out

static func on() -> bool:
    return level > 0.0

## A colour that keeps its full strength after dark.
static func lit(color: Color, strength: float = 1.0) -> Color:
    if level <= 0.0:
        return color
    var full := Color(color.r / tint.r, color.g / tint.g, color.b / tint.b, color.a)
    return full if strength >= 1.0 else color.lerp(full, strength)

## A lit colour laid over what is there already, as strong as the night.
static func over(color: Color, alpha: float = 1.0) -> Color:
    return Color(color.r / tint.r, color.g / tint.g, color.b / tint.b, color.a * alpha * level)

## How many rooms are lit at this hour. Streets empty out after ten.
static func share(evening: float = 0.58, late: float = 0.24) -> float:
    return evening if hour >= 17 and hour < 22 else late

static func pick(key: int, salt: int = 0) -> int:
    @warning_ignore("integer_division")
    var h := key * 374761393 + (hour / SHIFT) * 668265263 + salt * 1274126177
    h = (h ^ (h >> 13)) * 1103515245
    return absi(h ^ (h >> 16))

# ---------------------------------------------------------------------------
# Light
# ---------------------------------------------------------------------------

static func glow(at: Vector2, radius: float, color: Color, alpha: float = 1.0) -> void:
    if level <= 0.0:
        return
    _add_lamp({"shape": "glow", "pos": at, "radius": radius, "color": Color(color.r, color.g, color.b, alpha)})

## A light that is gone when something stands in front of it.
static func _add_lamp(l: Dictionary) -> void:
    lights.append(l)
    var at: Vector2 = l["pos"]
    var place := Vector2i(int(at.x) >> 6, int(at.y) >> 6)
    if _lamps.has(place):
        (_lamps[place] as Array).append(l)
    else:
        _lamps[place] = [l]

static func halo(at: Vector2, size: Vector2, color: Color, alpha: float = 0.25) -> void:
    if level > 0.0:
        lights.append({"shape": "halo", "pos": at, "size": size, "color": Color(color.r, color.g, color.b, alpha)})

## Light on the ground.
static func pool(at: Vector2, size: Vector2, color: Color, alpha: float = 0.6) -> void:
    if level > 0.0:
        lights.append({"shape": "pool", "pos": at, "size": size, "color": Color(color.r, color.g, color.b, alpha)})

## A beam from at, this long and this wide at its far end, along angle.
static func beam(at: Vector2, length: float, width: float, angle: float, color: Color, alpha: float = 0.5) -> void:
    if level > 0.0:
        _add_lamp({"shape": "beam", "pos": at, "size": Vector2(length, width), "angle": angle, "color": Color(color.r, color.g, color.b, alpha)})

## Something solid is about to be drawn over body: lamps and lit windows behind
## it no longer show. Their light on the ground and in the air stays.
static func hide(body: Rect2) -> void:
    if level <= 0.0:
        return
    for y in range(int(body.position.y) >> 6, (int(body.end.y) >> 6) + 1):
        for x in range(int(body.position.x) >> 6, (int(body.end.x) >> 6) + 1):
            var here: Variant = _lamps.get(Vector2i(x, y))
            if here == null:
                continue
            for l: Dictionary in here:
                if body.has_point(l["pos"]):
                    l["color"] = Color(0, 0, 0, 0)

## The head of a lamp: a bright core in its haze.
static func lamp(at: Vector2, radius: float = 30.0, color: Color = LAMP, alpha: float = 0.8) -> void:
    if level > 0.0:
        glow(at, radius, color, alpha)
        glow(at, maxf(5.0, radius * 0.24), Color(lerpf(color.r, 1.0, 0.6), lerpf(color.g, 1.0, 0.6), lerpf(color.b, 1.0, 0.6)), 1.0)

## A warning lamp that blinks or burns.
static func beacon(at: Vector2, burning: bool = true, color: Color = RED) -> void:
    if level > 0.0 and burning:
        glow(at, 16.0, color, 0.75)
        glow(at, 4.5, Color(1.0, 0.75, 0.65) if color == RED else Color.WHITE, 1.0)

## A street lamp like HQ City's: its head, and its light on the pavement.
static func street_lamp(base: Vector2) -> void:
    if level > 0.0:
        lamp(base + Vector2(7.0, -55.0), 36.0, LAMP, 0.95)
        pool(base + Vector2(6.0, 4.0), Vector2(176.0, 78.0), Color(1.0, 0.80, 0.48), 0.82)

# ---------------------------------------------------------------------------
# Windows
# ---------------------------------------------------------------------------

## One window after dark: a lit room, or a dark pane. chance: how likely
## somebody is in (below 0: by the hour). mood: which ROOMS light (below 0:
## by the room). glass: the pane itself, when it has not been drawn yet.
## Returns whether it is lit.
static func room(canvas: CanvasItem, r: Rect2, key: int, chance: float = -1.0, mood: int = -1, haze: bool = true, glass: Color = Color(0, 0, 0, 0)) -> bool:
    if level <= 0.0 or r.size.x <= 0.0 or r.size.y <= 0.0:
        return false
    var painted: Variant = _rooms.get(r.position)
    if painted == null:
        var h := pick(key)
        if float(h % 1000) / 1000.0 >= (share() if chance < 0.0 else chance):
            painted = [[[r, glass.lerp(DARK_PANE, 0.52 * level) if glass.a > 0.0 else Color(DARK_PANE, 0.52 * level)]], null]
        else:
            if mood < 0:
                mood = [0, 0, 0, 1, 1, 1, 2, 3, 3, 4][(h / 1000) % 10]
            painted = [_paint_room(r, mood, h / 7), ROOMS[mood][2]]
            if glass.a > 0.0 and level < 1.0:
                (painted[0] as Array).push_front([r, glass])
        _rooms[r.position] = painted
    for part: Array in painted[0]:
        canvas.draw_rect(part[0], part[1], true)
    if painted[1] == null:
        return false
    if haze:
        halo(r.get_center(), r.size * 1.5 + Vector2(26.0, 26.0), painted[1], 0.20)
    return true

## The light inside: bright under the ceiling, then the wall, then whatever
## stands at the window.
static func _paint_room(r: Rect2, mood: int, h: int) -> Array:
    var c: Array = ROOMS[mood]
    var out := [[r, over(c[1])], [Rect2(r.position, Vector2(r.size.x, ceilf(r.size.y * 0.42))), over(c[0])]]
    if r.size.x < 9.0 or r.size.y < 9.0:
        return out
    var dark := over((c[1] as Color).darkened(0.55), 0.85)
    match h % 6:
        0:
            # A desk with a screen on it.
            out.append([Rect2(Vector2(r.position.x + 1.0, r.end.y - 3.0), Vector2(r.size.x - 2.0, 3.0)), dark])
            out.append([Rect2(Vector2(r.position.x + roundf(r.size.x * 0.5), r.end.y - 7.0), Vector2(5.0, 4.0)), dark])
        1:
            # Somebody at the window.
            var x := r.position.x + roundf(r.size.x * 0.3)
            out.append([Rect2(Vector2(x + 1.0, r.end.y - 9.0), Vector2(3.0, 3.0)), dark])
            out.append([Rect2(Vector2(x, r.end.y - 6.0), Vector2(5.0, 6.0)), dark])
        2:
            # The blind half way down.
            out.append([Rect2(r.position, Vector2(r.size.x, roundf(r.size.y * 0.4))), over((c[1] as Color).darkened(0.18))])
        3:
            # A shelf or a plant.
            out.append([Rect2(Vector2(r.end.x - 5.0, r.end.y - 8.0), Vector2(4.0, 8.0)), dark])
    return out

## The warm light of a shop, lobby or hall behind a run of glass.
static func shop(canvas: CanvasItem, r: Rect2, color: Color = WARM, strength: float = 0.62) -> void:
    if level <= 0.0:
        return
    canvas.draw_rect(r, over(color, strength), true)
    canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(4.0, r.size.y))), over(color.lerp(Color.WHITE, 0.6), 0.85), true)
    halo(r.get_center(), r.size + Vector2(44.0, 44.0), color, 0.22)

## Light from a doorway on the step and the ground in front.
static func doorway(at: Vector2, width: float = 110.0, color: Color = WARM, alpha: float = 0.55) -> void:
    if level > 0.0:
        pool(at + Vector2(0.0, 8.0), Vector2(width, width * 0.46), color, alpha)

## A sign or a screen: its colours are drawn lit, this is the haze round it.
static func sign_glow(r: Rect2, color: Color, alpha: float = 0.20) -> void:
    halo(r.get_center(), r.size * 1.2 + Vector2(40.0, 40.0), color, alpha)

## One floor of an office tower: dark, lit from end to end, or a few rooms
## where somebody is still working. tops: how high each column of glass goes.
static func tower_floor(canvas: CanvasItem, x0: float, cw: float, y: float, hh: float, tops: Array, row: int, key: int) -> void:
    if level <= 0.0 or hh < 9.0:
        return
    var painted: Variant = _rooms.get(Vector2(x0, y))
    if painted == null:
        painted = _paint_floor(x0, cw, y, hh, tops, row, key)
        _rooms[Vector2(x0, y)] = painted
    for part: Array in painted:
        canvas.draw_rect(part[0], part[1], true)

static func _paint_floor(x0: float, cw: float, y: float, hh: float, tops: Array, row: int, key: int) -> Array:
    var out: Array = []
    var n := tops.size()
    var h := pick(key * 31 + row, 1)
    var whole := h % 11 < (2 if hour >= 17 and hour < 22 else 1)
    var chance := int(share(0.50, 0.20) * 100.0)
    var c: Array = ROOMS[[1, 1, 0, 2, 0, 1, 2, 1][(h / 11) % 8]]
    var k := 0
    while k < n:
        var hk := pick(key + row * 57 + k * 131, 2)
        var run := 1 + hk % 4
        if float(tops[k]) > y + 0.5:
            k += 1
            continue
        if not whole and (hk / 7) % 100 >= chance:
            k += run
            continue
        var end := n if whole else mini(n, k + run)
        while end > k + 1 and float(tops[end - 1]) > y + 0.5:
            end -= 1
        var r := Rect2(Vector2(roundf(x0 + float(k) * cw) + 2.0, y + 1.0), Vector2(roundf(float(end - k) * cw) - 3.0, hh - 5.0))
        var dim := 0.86 if (hk / 700) % 3 > 0 else 0.55
        out.append([r, over(c[1], dim)])
        if dim > 0.6:
            out.append([Rect2(r.position, Vector2(r.size.x, 3.0)), over(c[0], dim)])
        k = end
    return out

## A tower's crown in neon, the haze of its offices and its glow in the sky.
static func tower_crown(canvas: CanvasItem, x0: float, cw: float, tops: Array, bottom: float, key: int) -> void:
    if level <= 0.0:
        return
    var c: Color = [Color("4fe8ff"), Color("ff5ad0"), Color("7dffa8"), Color("ffb040"), Color("9a8cff")][(absi(key) / 50 + absi(key) / 7) % 5]
    var n := tops.size()
    var peak := bottom
    for k in range(n):
        var top := float(tops[k])
        peak = minf(peak, top)
        canvas.draw_rect(Rect2(Vector2(roundf(x0 + float(k) * cw), top - 4.0), Vector2(ceilf(cw), 3.0)), over(c), true)
        # The step to the next column is lit too.
        if k > 0 and absf(float(tops[k - 1]) - top) > 1.0:
            var hi := minf(top, float(tops[k - 1]))
            canvas.draw_rect(Rect2(Vector2(roundf(x0 + float(k) * cw) - 1.0, hi - 4.0), Vector2(3.0, absf(float(tops[k - 1]) - top) + 2.0)), over(c), true)
    var w := cw * float(n)
    halo(Vector2(x0 + w * 0.5, peak + 4.0), Vector2(w * 1.3, 100.0), c, 0.46)

## A building from HQ City's sheet: its night picture (facility_night.gd), its
## neon in the tenant's colour, and the light from its door and front.
static func facility(canvas: CanvasItem, rooms: RefCounted, idx: int, frame: int, dest: Rect2, accent: Color) -> void:
    if level <= 0.0 or not bool(rooms.call("has", idx)):
        return
    rooms.call("draw", canvas, idx, dest, over(Color.WHITE))
    var unit := dest.size / Vector2(FacilitySheet.FRAME_SIZE)
    for raw in FacilityNight.rival_bands(frame):
        var band: Rect2 = raw
        var r := Rect2((dest.position + band.position * unit).round(), (band.size * unit).round())
        canvas.draw_rect(r.grow_individual(0.0, 2.0, 0.0, 2.0), over(accent, 0.3), true)
        canvas.draw_rect(r, over(accent), true)
        canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(1.0, unit.y))), over(accent.lerp(Color.WHITE, 0.55)), true)
    var front: Variant = _rooms.get(idx)
    if front == null:
        var before := lights
        lights = rooms.call("glows", idx, dest, accent)
        var door := Vector2(dest.position.x + FacilityNight.door_x(frame) * unit.x, dest.end.y)
        pool(door + Vector2(0.0, 11.0), Vector2(150.0, 56.0), WARM, 0.80)
        front = lights
        lights = before
        _rooms[idx] = front
    lights.append_array(front)

# ---------------------------------------------------------------------------
# Vehicles
# ---------------------------------------------------------------------------

## What a vehicle in traffic covers of the street behind it.
static func vehicle_body(at: Vector2, kind: String, length: float) -> Rect2:
    var high: float = {"bus": 138.0, "van": 122.0, "truck": 144.0, "tanker": 130.0}.get(kind, 84.0)
    return Rect2(at.x - length * 0.5 + 6.0, at.y - high, length - 12.0, high - 12.0)

## Head and tail lights for a vehicle driving sideways: at is the ground under
## its middle, length its length on the map. side: the lamps of a car, from
## car_models.gd (SIDE), in the pixels it is drawn in.
static func vehicle(at: Vector2, right: bool, kind: String, length: float, side: Dictionary = {}) -> void:
    if level <= 0.0:
        return
    var s := 1.0 if right else -1.0
    var head := Vector2(length * 0.5 - 4.0, -56.0)
    var tail := Vector2(-length * 0.5 + 2.0, -54.0)
    if kind == "bus":
        head.y = -40.0
        tail.y = -46.0
    elif side.has("head"):
        var h: Array = side["head"]
        var b: Array = side["tail"]
        head = Vector2(float(h[0]) + float(h[2]), float(h[1]) + float(h[3]) * 0.5) * 2.0
        tail = Vector2(float(b[0]), float(b[1]) + float(b[3]) * 0.5) * 2.0
    _headlight(at, at + Vector2(head.x * s, head.y), right)
    glow(at + Vector2(tail.x * s, tail.y), 15.0, RED, 0.8)
    pool(at + Vector2((tail.x - 14.0) * s, -4.0), Vector2(60.0, 22.0), RED, 0.25)
    if kind == "bus":
        halo(at + Vector2(0.0, -88.0), Vector2(length * 1.05, 92.0), WARM, 0.22)

## A lamp at head, its beam, and where the beam falls on the road ahead.
static func _headlight(at: Vector2, head: Vector2, right: bool) -> void:
    var s := 1.0 if right else -1.0
    glow(head, 20.0, FLOOD, 0.75)
    glow(head, 6.0, Color.WHITE, 1.0)
    beam(head + Vector2(s * 2.0, 4.0), 200.0, 84.0, 0.15 if right else PI - 0.15, FLOOD, 0.40)
    pool(Vector2(head.x + s * 84.0, at.y - 4.0), Vector2(160.0, 40.0), FLOOD, 0.36)

## The same for the player's own car or motorcycle, which also drives up and
## down the screen. end: the car seen from the front (car_models.gd, ENDS).
static func ride(at: Vector2, facing: String, kind: String, side: Dictionary, end: Dictionary) -> void:
    if level <= 0.0:
        return
    if facing in ["left", "right"]:
        var right := facing == "right"
        if not side.is_empty():
            vehicle(at, right, kind, 176.0, side)
            return
        var s := 1.0 if right else -1.0
        _headlight(at, at + Vector2(s * 50.0, -63.0), right)
        glow(at + Vector2(-s * 60.0, -64.0), 13.0, RED, 0.8)
        return
    # A car has a lamp on each side, a motorcycle one in the middle.
    var lamps := [0.0]
    var y := -46.0
    if not end.is_empty():
        var x := (float(end["hw"]) - 9.0) * 2.0
        lamps = [-x, x]
        y = (float(end["body_y"]) + 5.0) * 2.0
    var wide := 110.0 if end.is_empty() else 190.0
    for x: float in lamps:
        if facing == "down":
            lamp(at + Vector2(x, y), 20.0, FLOOD, 0.8)
        else:
            glow(at + Vector2(x, y - 4.0), 14.0, RED, 0.8)
    pool(at + (Vector2(0.0, 62.0) if facing == "down" else Vector2(0.0, -168.0)), Vector2(wide, 120.0), FLOOD, 0.38)

# ---------------------------------------------------------------------------
# What shines on each kind of scenery
# ---------------------------------------------------------------------------

## Common kinds that never shine.
const DULL := {"tree": true, "street_tree": true, "hydrant": true, "street_sign": true, "bench": true, "planter": true, "flag": true,
    "stack": true, "drift": true, "pylon": true, "power_pole": true, "pv_row": true, "sage": true, "cactus": true, "rock": true,
    "reeds": true, "lily": true, "hay": true, "rail_fence": true, "laydown": true, "bales": true, "bin": true}

## Drawn right after the piece, so whatever stands in front still hides it.
static func dress(canvas: CanvasItem, d: Dictionary, t: float) -> void:
    if level <= 0.0 or DULL.has(d["kind"]):
        return
    var p: Vector2 = (d.get("pos", d.get("base", Vector2.ZERO)) as Vector2).round()
    match String(d["kind"]):
        "lamp":
            street_lamp(p)
        # Plazas and parks.
        "fountain":
            var r := float(d.get("radius", 60.0))
            var c := p - Vector2(0.0, r * 0.42)
            halo(c, Vector2(r * 2.2, r * 1.1), CYAN, 0.42)
            glow(c + Vector2(0.0, -30.0), r * 0.7, Color(0.75, 0.92, 1.0), 0.35)
        "monument":
            for x: float in [-52.0, 52.0]:
                glow(p + Vector2(x, -4.0), 26.0, LAMP, 0.5)
            halo(p + Vector2(0.0, -28.0), Vector2(230.0, 90.0), LAMP, 0.30)
        "statue", "bull":
            for x: float in [-26.0, 26.0]:
                glow(p + Vector2(x, 0.0), 14.0, LAMP, 0.9)
            halo(p + Vector2(0.0, -56.0), Vector2(130.0, 150.0), LAMP, 0.34)
        "gazebo":
            for k in range(13):
                var a := float(k) / 12.0 * PI
                var at := p + Vector2(cos(a) * 92.0, -116.0 + sin(a) * 30.0)
                canvas.draw_rect(Rect2(at + Vector2(-1.0, 0.0), Vector2(3.0, 3.0)), over(Color("ffe9b0")), true)
                glow(at, 9.0, LAMP, 0.8)
            halo(p + Vector2(0.0, -50.0), Vector2(230.0, 130.0), WARM, 0.45)
            pool(p + Vector2(0.0, -6.0), Vector2(290.0, 110.0), WARM, 0.35)
        "picnic":
            if Color(d.get("umbrella", Color(0, 0, 0, 0))).a > 0.0:
                lamp(p + Vector2(0.0, -46.0), 26.0, WARM, 0.55)
        "court":
            var size: Vector2 = d.get("size", Vector2(260.0, 170.0))
            pool(p + size * 0.5, size * Vector2(1.5, 1.7), FLOOD, 0.34)
        "loop":
            var c := p + Vector2(0.0, -72.0)
            canvas.draw_arc(c, 51.0, 0.0, TAU, 48, over(Color("8fe8ff")), 2.0)
            halo(c, Vector2(170.0, 170.0), CYAN, 0.34)
        "atm":
            canvas.draw_rect(Rect2(p + Vector2(-19.0, -88.0), Vector2(38.0, 2.0)), over(Color("ffe9a8")), true)
            canvas.draw_rect(Rect2(p + Vector2(-11.0, -62.0), Vector2(22.0, 16.0)), over(Color("8fdcff"), 0.75), true)
            halo(p + Vector2(0.0, -56.0), Vector2(70.0, 70.0), CYAN, 0.42)
            glow(p + Vector2(0.0, -82.0), 26.0, LAMP, 0.35)
        "food_truck":
            var x0 := p.x - 88.0
            var hatch := Rect2(Vector2(x0 + 14.0, p.y - 54.0), Vector2(78.0, 18.0))
            canvas.draw_rect(hatch, over(Color("ffd890"), 0.42), true)
            canvas.draw_rect(Rect2(hatch.position, Vector2(78.0, 2.0)), over(Color("fff4d0")), true)
            # A string of bulbs along the roof.
            for k in range(9):
                var at := Vector2(x0 + 4.0 + float(k) * 15.0, p.y - 93.0 + 2.0 * float(k % 2))
                var c: Color = [Color("ffe9b0"), Color("ff8a6a"), Color("8fe8ff")][k % 3]
                canvas.draw_rect(Rect2(at, Vector2(3.0, 3.0)), over(c), true)
                glow(at + Vector2(1.0, 1.0), 8.0, c, 0.7)
            halo(hatch.get_center(), Vector2(150.0, 90.0), WARM, 0.50)
            pool(Vector2(x0 + 52.0, p.y + 10.0), Vector2(200.0, 70.0), WARM, 0.60)
            glow(Vector2(x0 + 108.0, p.y - 81.0), 20.0, GREEN, 0.35)
        # Signs and notices.
        "logo_sign", "tech_sign":
            lamp(p + Vector2(-44.0, -2.0), 20.0, LAMP, 0.6)
            lamp(p + Vector2(38.0, -2.0), 20.0, LAMP, 0.6)
            halo(p + Vector2(-4.0, -22.0), Vector2(170.0, 64.0), LAMP, 0.34)
        "board":
            var w := float(d.get("w", 300.0))
            var h := float(d.get("h", 76.0))
            sign_glow(Rect2(p + Vector2(-w * 0.5, -56.0 - h), Vector2(w, h)), Color(d.get("accent", Color("ffb347"))), 0.24)
        "billboard":
            var w := float(d.get("w", 260.0))
            for k in range(3):
                var at := p + Vector2((float(k) - 1.0) * w * 0.32, -116.0)
                canvas.draw_rect(Rect2(at + Vector2(-4.0, 0.0), Vector2(8.0, 3.0)), over(Color("fff4d0")), true)
                glow(at, 13.0, LAMP, 0.9)
            halo(p + Vector2(0.0, -160.0), Vector2(w * 1.25, 170.0), LAMP, 0.55)
            canvas.draw_rect(Rect2(p + Vector2(-w * 0.5, -192.0), Vector2(w, 74.0)), over(Color("fff0d0"), 0.30), true)
        "notice_board", "trail_sign":
            glow(p + Vector2(0.0, -50.0), 40.0, LAMP, 0.35)
        # The city.
        "bus_stop":
            var x0 := p.x - 56.0
            canvas.draw_rect(Rect2(Vector2(x0 + 2.0, p.y - 73.0), Vector2(74.0, 2.0)), over(Color("f4fbff")), true)
            canvas.draw_rect(Rect2(Vector2(x0 + 78.0, p.y - 68.0), Vector2(30.0, 50.0)), over(Color("ffffff"), 0.35), true)
            halo(p + Vector2(-14.0, -44.0), Vector2(150.0, 100.0), Color(0.85, 0.94, 1.0), 0.34)
            halo(p + Vector2(37.0, -44.0), Vector2(64.0, 86.0), Color(d.get("accent", Color("2f8fd8"))), 0.34)
            pool(p + Vector2(0.0, 2.0), Vector2(190.0, 54.0), Color(0.85, 0.94, 1.0), 0.40)
        "kiosk":
            canvas.draw_rect(Rect2(p + Vector2(-28.0, -50.0), Vector2(56.0, 26.0)), over(Color("ffd890"), 0.34), true)
            canvas.draw_rect(Rect2(p + Vector2(-28.0, -50.0), Vector2(56.0, 2.0)), over(Color("fff4d0")), true)
            halo(p + Vector2(0.0, -40.0), Vector2(120.0, 80.0), WARM, 0.45)
            pool(p + Vector2(0.0, 6.0), Vector2(150.0, 52.0), WARM, 0.45)
        "metro":
            var accent := Color(d.get("accent", Color("2f8fd8")))
            glow(p + Vector2(-72.0, -106.0), 40.0, accent, 0.85)
            halo(p + Vector2(0.0, -44.0), Vector2(150.0, 90.0), LAMP, 0.45)
            canvas.draw_rect(Rect2(p + Vector2(-50.0, -94.0), Vector2(100.0, 2.0)), over(Color("fff4d0")), true)
        "cafe_tables":
            for k in range(int(d.get("n", 2))):
                var at := p + Vector2(float(k) * 52.0, -27.0)
                canvas.draw_rect(Rect2(at + Vector2(4.0, 0.0), Vector2(2.0, 4.0)), over(Color("ffe9b0")), true)
                glow(at + Vector2(5.0, 0.0), 18.0, WARM, 0.6)
        "traffic_light":
            var phase := fmod(t + (6.0 if bool(d.get("cross", false)) else 0.0), 12.0)
            var state := 0 if phase < 5.0 else (1 if phase < 6.0 else 2)
            var c: Color = [Color("4fe07a"), Color("ffb02e"), Color("ff4a3d")][state]
            var at := p + Vector2(-18.0 if bool(d.get("flip", false)) else 18.0, -94.0 + [20.0, 10.0, 0.0][state])
            canvas.draw_circle(at, 4.0, over(c))
            glow(at, 20.0, c, 0.7)
        # Works, yards and power.
        "warehouse":
            _warehouse(canvas, p, d)
        "fab_hall":
            _fab_hall(p, d)
        "turbine_hall":
            _wall_wash(p, float(d.get("w", 400.0)), FLOOD, 0.30)
        "data_center":
            _data_center(canvas, p, d, t)
        "mech_tower":
            var w := 110.0 * float(int(d.get("cells", 2)))
            halo(p + Vector2(0.0, -110.0), Vector2(w * 1.1, 120.0), Color(0.7, 0.9, 1.0), 0.26)
            _wall_wash(p, w, FLOOD, 0.26)
        "control_house":
            doorway(p + Vector2(-float(d.get("w", 200.0)) * 0.5 + 37.0, 0.0), 90.0)
        "booth":
            canvas.draw_rect(Rect2(p + Vector2(-20.0, -50.0), Vector2(40.0, 18.0)), over(Color("ffe2a4"), 0.85), true)
            halo(p + Vector2(0.0, -40.0), Vector2(100.0, 70.0), WARM, 0.45)
            pool(p + Vector2(0.0, 4.0), Vector2(120.0, 46.0), WARM, 0.45)
        "battery":
            for k in range(3):
                glow(p + Vector2(1.0 + float(k) * 9.0, -30.0), 6.0, GREEN, 0.7)
            halo(p + Vector2(12.0, -41.0), Vector2(60.0, 30.0), Color(0.30, 0.75, 1.0), 0.45)
            canvas.draw_rect(Rect2(p + Vector2(-3.0, -44.0), Vector2(30.0, 6.0)), over(Color("5fc8ff")), true)
        "transformer", "kva":
            glow(p + Vector2(14.0, -34.0), 8.0, Color(1.0, 0.75, 0.3), 0.8)
        "cooler", "hrsg", "baler":
            glow(p + Vector2(0.0, -40.0), 7.0, CYAN, 0.7)
        "immersion":
            canvas.draw_rect(Rect2(p + Vector2(-44.0, -62.0), Vector2(88.0, 8.0)), over(Color("46c8ff"), 0.6), true)
            halo(p + Vector2(0.0, -62.0), Vector2(150.0, 84.0), Color(0.25, 0.75, 1.0), 0.60)
        "genset":
            glow(p + Vector2(float(d.get("w", 120.0)) * 0.5 - 12.0, -46.0), 7.0, Color(1.0, 0.75, 0.3), 0.8)
        "test_rig":
            var w := float(d.get("w", 220.0))
            halo(p + Vector2(0.0, -48.0), Vector2(w * 1.15, 96.0), GREEN, 0.28)
            pool(p + Vector2(0.0, 6.0), Vector2(w * 1.2, 50.0), Color(0.45, 0.95, 1.0), 0.34)
        "smr":
            _smr(p, d, t)
        "greenhouse":
            _greenhouse(canvas, p, d)
        "chimney":
            var h := float(d.get("h", 240.0))
            for y: float in [h + 6.0, h * 0.55]:
                beacon(p + Vector2(0.0, -y), fmod(t, 1.6) < 0.9)
        "cooling_tower":
            var w := float(d.get("w", 280.0))
            var h := float(d.get("h", 300.0))
            # Lit from the ground, with a ring of red lamps on the rim.
            for x: float in [-0.34, 0.0, 0.34]:
                glow(p + Vector2(w * x, -22.0), w * 0.34, LAMP, 0.40)
            halo(p + Vector2(0.0, -h * 0.34), Vector2(w * 0.95, h * 0.95), LAMP, 0.20)
            for x: float in [-0.30, 0.0, 0.30]:
                beacon(p + Vector2(w * x, -h + (6.0 if x == 0.0 else 0.0)), fmod(t + 0.4, 1.8) < 1.0)
        "radio_mast":
            for y: float in [306.0, 205.0, 110.0]:
                beacon(p + Vector2(0.0, -y), fmod(t, 1.5) < 0.8)
        "lightning_mast":
            beacon(p + Vector2(0.0, -float(d.get("h", 170.0))), fmod(t, 2.2) < 0.5)
        "water_tower":
            var h := float(d.get("h", 220.0))
            halo(p + Vector2(0.0, -h + 50.0), Vector2(150.0, 150.0), LAMP, 0.34)
            glow(p + Vector2(0.0, -6.0), 46.0, LAMP, 0.5)
            beacon(p + Vector2(0.0, -h - 14.0), fmod(t, 1.6) < 0.8)
        "dish":
            glow(p + Vector2(0.0, -10.0), 34.0, LAMP, 0.45)
        "radar":
            halo(p + Vector2(0.0, -190.0), Vector2(120.0, 120.0), Color(0.8, 0.9, 1.0), 0.28)
            beacon(p + Vector2(0.0, -234.0), fmod(t, 1.6) < 0.8)
            doorway(p + Vector2(62.0, 0.0), 80.0)
            glow(p + Vector2(62.0, -52.0), 24.0, LAMP, 0.6)
        "turbine":
            if fmod(t + float(d.get("phase", 0.0)), 2.0) < 0.9:
                beacon(p + Vector2(7.0, -252.0))
        # The port.
        "crane":
            _gantry(canvas, p, d, t)
        "ship":
            _ship(canvas, d, t)
        "mast":
            var head := p + Vector2(0.0, -278.0)
            for k in range(4):
                canvas.draw_rect(Rect2(head + Vector2(-23.0 + float(k) * 12.5, -5.0), Vector2(9.0, 9.0)), over(Color("fffbe8")), true)
            glow(head, 62.0, FLOOD, 0.9)
            for a: float in [PI * 0.5 - 0.42, PI * 0.5 + 0.42]:
                beam(head, 330.0, 250.0, a, FLOOD, 0.16)
            pool(p + Vector2(0.0, 0.0), Vector2(560.0, 250.0), FLOOD, 0.50)
        "yard_crane":
            var span := float(d.get("span", 400.0))
            for x: float in [-span * 0.34, span * 0.34]:
                lamp(p + Vector2(x, -float(d.get("h", 240.0)) + 14.0), 26.0, FLOOD, 0.7)
            pool(p + Vector2(0.0, -10.0), Vector2(span * 1.2, 110.0), FLOOD, 0.38)
        "lighthouse":
            _lighthouse(canvas, p, t)
        "buoy":
            var red := bool(d.get("red", true))
            if fmod(t + p.x * 0.003, 2.4) < 1.0:
                beacon(p + Vector2(0.0, -36.0), true, RED if red else GREEN)
        # The country.
        "barn":
            lamp(p + Vector2(0.0, -102.0), 34.0, LAMP, 0.85)
            pool(p + Vector2(0.0, 12.0), Vector2(250.0, 96.0), LAMP, 0.60)
        "farmhouse":
            pool(p + Vector2(-20.0, 10.0), Vector2(float(d.get("w", 210.0)) * 1.3, 74.0), WARM, 0.45)
        "cabin":
            _cabin(canvas, p, d)
        "ice_hut":
            canvas.draw_rect(Rect2(p + Vector2(-20.0, -58.0), Vector2(14.0, 10.0)), over(Color("ffd890")), true)
            glow(p + Vector2(-13.0, -53.0), 34.0, WARM, 0.75)
            pool(p + Vector2(-8.0, 4.0), Vector2(130.0, 44.0), WARM, 0.45)
        "powerhouse":
            _wall_wash(p, float(d.get("w", 320.0)), FLOOD, 0.34)
        "dam":
            var r: Rect2 = d["rect"]
            var y := r.position.y + 20.0
            while y < r.end.y:
                lamp(Vector2(r.get_center().x, y), 34.0, LAMP, 0.7)
                y += 110.0
        "derrick":
            _derrick(canvas, p, d, t)
        "oil_tanks":
            var w := float(int(d.get("n", 4))) * 100.0
            for x: float in [-w * 0.34, w * 0.34]:
                lamp(p + Vector2(x, -156.0), 30.0, LAMP, 0.7)
            pool(p + Vector2(0.0, 4.0), Vector2(w * 1.15, 90.0), LAMP, 0.36)
        "pumpjack":
            glow(p + Vector2(30.0, -16.0), 9.0, GREEN, 0.8)
            pool(p + Vector2(0.0, 0.0), Vector2(150.0, 46.0), LAMP, 0.22)
        "flare":
            var phase := float(d.get("phase", 0.0))
            var flick := 0.80 + 0.14 * sin(t * 13.0 + phase) + 0.08 * sin(t * 29.0 + phase * 2.0)
            var top := p + Vector2(0.0, -112.0)
            glow(top, 120.0 * flick, Color(1.0, 0.50, 0.16), 0.70)
            glow(top, 26.0 * flick, Color(1.0, 0.85, 0.50), 1.0)
            pool(p + Vector2(0.0, 2.0), Vector2(330.0, 150.0) * flick, Color(1.0, 0.50, 0.18), 0.55)
        "gas_station":
            _gas_station(canvas, p, d)
        "diner":
            _diner(canvas, p, d, t)
        "auction_tent":
            var w := float(d.get("w", 290.0))
            halo(p + Vector2(0.0, -62.0), Vector2(w * 1.1, 130.0), WARM, 0.48)
            pool(p + Vector2(0.0, -4.0), Vector2(w * 1.25, 100.0), WARM, 0.45)
            for k in range(int(w / 20.0)):
                var at := p + Vector2(-w * 0.5 + 10.0 + float(k) * 20.0, -80.0)
                canvas.draw_rect(Rect2(at, Vector2(3.0, 3.0)), over(Color("ffe9b0")), true)
                glow(at, 8.0, LAMP, 0.7)
        "lot_crane":
            beacon(p + Vector2(0.0, -float(d.get("h", 200.0)) - 30.0), fmod(t, 1.6) < 0.9)
        "lot_frame":
            var w := float(d.get("w", 200.0))
            for x: float in [-w * 0.3, w * 0.3]:
                lamp(p + Vector2(x, -18.0), 30.0, FLOOD, 0.6)
            pool(p, Vector2(w * 1.3, 90.0), FLOOD, 0.42)

## Lamps along the foot of a wall, lighting it from below.
static func _wall_wash(p: Vector2, w: float, color: Color, alpha: float) -> void:
    var n := maxi(1, int(w / 130.0))
    for k in range(n):
        var at := p + Vector2((float(k) + 0.5) / float(n) * w - w * 0.5, 0.0)
        halo(at + Vector2(0.0, -34.0), Vector2(150.0, 130.0), color, alpha)
    pool(p + Vector2(0.0, 6.0), Vector2(w * 1.15, 70.0), color, alpha)

static func _warehouse(canvas: CanvasItem, p: Vector2, d: Dictionary) -> void:
    var w := float(d.get("w", 400.0))
    var wall_h := float(d.get("wall", 104.0))
    var roof_d := float(d.get("roof", 96.0))
    var x0 := roundf(p.x - w * 0.5)
    # The skylights show the hall is at work.
    var x := x0 - 6.0 + 40.0
    while x < x0 + w + 6.0 - 70.0:
        for y: float in [12.0, roundf(roof_d * 0.62)]:
            canvas.draw_rect(Rect2(Vector2(x, p.y - wall_h - roof_d + y), Vector2(34.0, 16.0)), over(Color("ffe4a8"), 0.72), true)
        x += 96.0
    # A lamp over every other dock door, and its light on the yard.
    var dx := x0 + 34.0 + 23.0
    var n := 0
    while dx + 23.0 < x0 + w - 60.0:
        if n % 2 == 0:
            lamp(Vector2(dx, p.y - 74.0), 24.0, LAMP, 0.75)
            pool(Vector2(dx, p.y + 12.0), Vector2(150.0, 62.0), LAMP, 0.45)
        dx += 74.0
        n += 1

static func _fab_hall(p: Vector2, d: Dictionary) -> void:
    var w := float(d.get("w", 540.0))
    var wall := float(d.get("wall", 110.0))
    # Clean rooms glow yellow: the light the chips are printed in.
    halo(p + Vector2(0.0, -wall + 13.0), Vector2(w * 1.02, 74.0), Color(1.0, 0.84, 0.30), 0.40)
    _wall_wash(p, w, Color(0.72, 0.86, 1.0), 0.26)

static func _data_center(canvas: CanvasItem, p: Vector2, d: Dictionary, t: float) -> void:
    var w := float(d.get("w", 600.0))
    var x0 := roundf(p.x - w * 0.5)
    var accent := Color(d.get("accent", Color("b48cff")))
    var band := Rect2(Vector2(x0, p.y - 92.0), Vector2(w, 4.0))
    canvas.draw_rect(band, over(accent), true)
    halo(band.get_center(), Vector2(w * 1.04, 60.0), accent, 0.38)
    for k in range(int(w / 12.0)):
        if pick(k, int(t * 2.0)) % 7 != 0:
            canvas.draw_rect(Rect2(Vector2(x0 + 6.0 + float(k) * 12.0, p.y - 38.0), Vector2(4.0, 2.0)), over(Color("64ff8c")), true)
    halo(Vector2(p.x, p.y - 37.0), Vector2(w, 34.0), GREEN, 0.20)
    doorway(Vector2(x0 + 63.0, p.y), 130.0)

static func _smr(p: Vector2, d: Dictionary, t: float) -> void:
    var w := float(d.get("w", 400.0))
    var x0 := p.x - w * 0.5
    var cx := x0 + w * 0.22 + 6.0
    # The dome is lit from below; its building glows a little round the foot.
    halo(Vector2(cx, p.y - 110.0), Vector2(w * 0.52, 200.0), Color(0.80, 0.92, 1.0), 0.30)
    _wall_wash(Vector2(x0 + w * 0.70, p.y), w * 0.58, FLOOD, 0.24)
    pool(Vector2(cx, p.y + 4.0), Vector2(w * 0.6, 66.0), Color(0.80, 0.92, 1.0), 0.45)
    beacon(Vector2(x0 + w - 27.0, p.y - 236.0), fmod(t + 0.5, 1.8) < 0.9)
    beacon(Vector2(cx, p.y - 163.0 - w * 0.154), fmod(t, 1.8) < 0.9)

static func _greenhouse(canvas: CanvasItem, p: Vector2, d: Dictionary) -> void:
    var w := float(d.get("w", 300.0))
    var wall := Rect2(Vector2(roundf(p.x - w * 0.5), p.y - 70.0), Vector2(w, 58.0))
    # Grow lights: the whole house glows pink.
    canvas.draw_rect(wall, over(Color("ff6ac8"), 0.34), true)
    for k in range(int(w / 40.0)):
        canvas.draw_rect(Rect2(Vector2(wall.position.x + 13.0 + float(k) * 40.0, wall.position.y + 12.0), Vector2(14.0, 2.0)), over(Color("ffd8f4")), true)
    halo(p + Vector2(0.0, -52.0), Vector2(w * 1.25, 190.0), Color(1.0, 0.36, 0.78), 0.55)
    pool(p + Vector2(0.0, 8.0), Vector2(w * 1.3, 84.0), Color(1.0, 0.40, 0.80), 0.55)

static func _gantry(canvas: CanvasItem, p: Vector2, d: Dictionary, t: float) -> void:
    var span := CRANE_SPAN
    var gy := p.y - CRANE_H - 18.0
    var cargo: Dictionary = d.get("cargo", {})
    var tx := roundf(float(cargo.get("tx", p.x)))
    if not (cargo.get("carry", {}) as Dictionary).is_empty():
        hide(Rect2(tx - 60.0, float(cargo.get("sy", p.y)) + 4.0, 120.0, 46.0))
    # Flood lights under the girder, the driver's cab, the lamp on the A-frame.
    for x: float in [-CRANE_BOOM * 0.55 - span * 0.5, -span * 0.25, span * 0.25]:
        lamp(Vector2(p.x + x, gy + 20.0), 30.0, FLOOD, 0.75)
    beam(Vector2(p.x, gy + 20.0), CRANE_H, span * 1.5, PI * 0.5, FLOOD, 0.13)
    pool(p + Vector2(0.0, -8.0), Vector2(span * 1.9, 120.0), FLOOD, 0.44)
    canvas.draw_rect(Rect2(Vector2(tx - 11.0, gy + 32.0), Vector2(22.0, 9.0)), over(Color("ffe2a4")), true)
    glow(Vector2(tx, gy + 36.0), 24.0, WARM, 0.6)
    beacon(Vector2(p.x, gy - 96.0), fmod(t + float(d.get("phase", 0.0)), 1.6) < 0.8)

static func _ship(canvas: CanvasItem, d: Dictionary, t: float) -> void:
    var r: Rect2 = d["rect"]
    var bob := roundf(sin(t * 0.7) * 1.5)
    var deck := r.end.y + bob - 104.0
    var acc := Rect2(Vector2(r.position.x + 70.0, deck - 250.0), Vector2(140.0, 250.0))
    # Cabins where somebody is still up, and the bridge, dim and green.
    var y := acc.position.y + 50.0
    var n := 0
    while y < deck - 20.0:
        var x := acc.position.x + 12.0
        while x < acc.end.x - 22.0:
            if pick(n, 5) % 100 < 52:
                canvas.draw_rect(Rect2(Vector2(x, y), Vector2(10.0, 8.0)), over(Color("ffdf9c")), true)
            x += 18.0
            n += 1
        y += 30.0
    halo(Vector2(acc.get_center().x, acc.position.y + 140.0), Vector2(190.0, 250.0), WARM, 0.24)
    canvas.draw_rect(Rect2(Vector2(acc.position.x - 24.0, acc.position.y + 10.0), Vector2(188.0, 12.0)), over(Color("5fd0b8"), 0.6), true)
    halo(Vector2(acc.get_center().x, acc.position.y + 16.0), Vector2(250.0, 60.0), Color(0.35, 0.9, 0.75), 0.30)
    beacon(Vector2(acc.get_center().x, acc.position.y - 48.0), fmod(t, 1.4) < 0.8)
    # Deck lights along the stacks, and the light on the foremast.
    var bx := r.position.x + 250.0
    while bx < r.end.x - 160.0:
        glow(Vector2(bx, deck - 4.0), 30.0, LAMP, 0.45)
        bx += 126.0
    lamp(Vector2(r.end.x - 110.0, deck - 98.0), 26.0, FLOOD, 0.8)

static func _lighthouse(canvas: CanvasItem, p: Vector2, t: float) -> void:
    var a := t * 1.1
    var at := p + Vector2(0.0, -189.0)
    canvas.draw_rect(Rect2(at + Vector2(-13.0, -13.0), Vector2(26.0, 26.0)), over(Color("fff2b8"), 0.9), true)
    var way := Vector2(cos(a), sin(a) * 0.35)
    # Two beams, turning; the one that comes past the viewer is the stronger.
    for s: float in [1.0, -1.0]:
        var dir := way * s
        beam(at, 620.0 * maxf(0.35, dir.length()), 190.0, dir.angle(), Color(1.0, 0.94, 0.70), 0.52 + 0.20 * sin(a) * s)
    lamp(at, 74.0 + 26.0 * maxf(0.0, sin(a)), Color(1.0, 0.92, 0.62), 0.95)
    canvas.draw_rect(Rect2(p + Vector2(-3.0, -98.0), Vector2(6.0, 9.0)), over(Color("ffdf9c")), true)
    glow(p + Vector2(0.0, -94.0), 16.0, WARM, 0.6)
    pool(p + Vector2(0.0, 2.0), Vector2(170.0, 60.0), WARM, 0.30)

static func _cabin(canvas: CanvasItem, p: Vector2, d: Dictionary) -> void:
    var w := float(d.get("w", 190.0))
    var x0 := roundf(p.x - w * 0.5)
    for x: float in [x0 + 22.0, x0 + w - 58.0]:
        var win := Rect2(Vector2(x, p.y - 64.0), Vector2(34.0, 28.0))
        canvas.draw_rect(win, over(Color("ffc868"), 0.62), true)
        canvas.draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), Color("5e3a20"), 2.0)
        canvas.draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), Color("5e3a20"), 2.0)
        halo(win.get_center(), Vector2(96.0, 88.0), WARM, 0.55)
        pool(Vector2(win.get_center().x, p.y + 14.0), Vector2(110.0, 50.0), WARM, 0.55)
    lamp(Vector2(p.x + 24.0, p.y - 40.0), 24.0, LAMP, 0.8)

static func _derrick(canvas: CanvasItem, p: Vector2, d: Dictionary, t: float) -> void:
    var h := float(d.get("h", 380.0))
    var floor_y := p.y - 56.0
    # Lamps up both legs of the mast, work lights on the floor.
    for k in range(1, 6):
        var f := float(k) / 6.0
        for s: float in [-1.0, 1.0]:
            var at := Vector2(p.x + s * lerpf(50.0, 14.0, f), floor_y - h * f)
            canvas.draw_rect(Rect2(at - Vector2(1.0, 1.0), Vector2(3.0, 3.0)), over(Color("fff4d0")), true)
            glow(at, 15.0, FLOOD, 0.75)
    halo(Vector2(p.x, floor_y - 30.0), Vector2(230.0, 130.0), FLOOD, 0.40)
    pool(p + Vector2(0.0, 4.0), Vector2(430.0, 130.0), FLOOD, 0.50)
    canvas.draw_rect(Rect2(Vector2(p.x - 74.0, floor_y - 34.0), Vector2(20.0, 14.0)), over(Color("ffe2a4")), true)
    glow(Vector2(p.x - 64.0, floor_y - 27.0), 22.0, WARM, 0.6)
    beacon(Vector2(p.x, floor_y - h - 24.0), fmod(t, 1.4) < 0.8)

static func _gas_station(canvas: CanvasItem, p: Vector2, d: Dictionary) -> void:
    var w := float(d.get("w", 340.0))
    var canopy := Rect2(Vector2(p.x - w * 0.5 + 6.0, p.y - 152.0), Vector2(w * 0.58 - 6.0, 24.0))
    # Soffit lights over the pumps: the brightest spot on the road.
    for k in range(int(canopy.size.x / 40.0)):
        canvas.draw_rect(Rect2(Vector2(canopy.position.x + 14.0 + float(k) * 40.0, canopy.end.y + 1.0), Vector2(14.0, 3.0)), over(Color("ffffff")), true)
    canvas.draw_rect(Rect2(canopy.position + Vector2(0.0, 8.0), Vector2(canopy.size.x, 8.0)), over(Color("ff5a3a"), 0.45), true)
    beam(Vector2(canopy.get_center().x, canopy.end.y - 4.0), 130.0, canopy.size.x * 1.3, PI * 0.5, FLOOD, 0.34)
    pool(Vector2(canopy.get_center().x, p.y - 30.0), Vector2(canopy.size.x * 1.5, 120.0), FLOOD, 0.80)
    halo(canopy.get_center(), canopy.size + Vector2(70.0, 60.0), FLOOD, 0.34)
    # The shop behind them.
    var shop_rect := Rect2(Vector2(p.x + w * 0.12, p.y - 136.0), Vector2(w * 0.36, 76.0))
    shop(canvas, Rect2(shop_rect.position + Vector2(8.0, 28.0), Vector2(shop_rect.size.x - 44.0, 40.0)), Color("ffe2a4"), 0.5)
    canvas.draw_rect(Rect2(Vector2(shop_rect.end.x - 30.0, shop_rect.position.y + 28.0), Vector2(20.0, 46.0)), over(Color("ffe2a4"), 0.5), true)
    doorway(Vector2(shop_rect.get_center().x, shop_rect.end.y), 150.0)
    # The price sign on its pole.
    var sign := Rect2(Vector2(p.x - w * 0.5 - 26.0, p.y - 210.0), Vector2(60.0, 66.0))
    canvas.draw_rect(sign.grow(-3.0), over(Color("ffead0")), false, 1.0)
    for row in range(2):
        canvas.draw_rect(Rect2(sign.position + Vector2(9.0, 25.0 + float(row) * 20.0), Vector2(28.0, 10.0)), over(Color("ff5a34"), 0.30), true)
    sign_glow(sign, Color(1.0, 0.36, 0.22), 0.42)

static func _diner(canvas: CanvasItem, p: Vector2, d: Dictionary, t: float) -> void:
    var w := float(d.get("w", 260.0))
    var x0 := roundf(p.x - w * 0.5)
    var band := Rect2(Vector2(x0 + 10.0, p.y - 68.0), Vector2(w - 70.0, 34.0))
    canvas.draw_rect(Rect2(band.position, Vector2(band.size.x, 20.0)), over(Color("fff0b8"), 0.62), true)
    canvas.draw_rect(Rect2(band.position + Vector2(0.0, 20.0), Vector2(band.size.x, 14.0)), over(Color("ffb066"), 0.34), true)
    halo(band.get_center(), band.size + Vector2(70.0, 70.0), WARM, 0.45)
    pool(Vector2(band.get_center().x, p.y + 10.0), Vector2(w * 1.2, 84.0), WARM, 0.60)
    # Neon: a teal tube under the parapet and the sign on the roof.
    canvas.draw_rect(Rect2(Vector2(x0, p.y - 78.0), Vector2(w, 2.0)), over(Color("4ff0e0")), true)
    halo(Vector2(p.x, p.y - 78.0), Vector2(w * 1.08, 40.0), Color(0.25, 1.0, 0.9), 0.40)
    if fmod(t, 3.0) < 2.6:
        halo(Vector2(p.x + 16.0, p.y - 134.0), Vector2(190.0, 90.0), Color(1.0, 0.32, 0.56), 0.60)

# ---------------------------------------------------------------------------
# The player's sites (site_campus.gd)
# ---------------------------------------------------------------------------

## A machine or building on a claim or a tenant's pod, after it is drawn. Only
## what is finished shines; a building site has its work lights.
static func site_item(canvas: CanvasItem, it: Dictionary, t: float, hall_src: Rect2) -> void:
    if level <= 0.0:
        return
    var r: Rect2 = it["rect"]
    var foot := float(it["foot"])
    var s := float(it.get("s", 1.0))
    var middle := Vector2(r.get_center().x, foot)
    if float(it.get("progress", 1.0)) < 1.0:
        lamp(Vector2(r.position.x + 8.0, foot - 30.0 * s), 30.0, FLOOD, 0.6)
        lamp(Vector2(r.end.x - 8.0, foot - 30.0 * s), 30.0, FLOOD, 0.6)
        pool(middle, Vector2(r.size.x * 1.25, 84.0 * s + 20.0), FLOOD, 0.45)
        return
    match String(it["kind"]):
        "container":
            box(canvas, Vector2(r.position.x, foot - 73.0 * s), s, false)
            pool(middle + Vector2(0.0, 4.0), Vector2(r.size.x * 1.1, 40.0 * s), GREEN, 0.30)
        "hydro":
            box(canvas, Vector2(r.position.x, foot - 73.0 * s), s, true)
            pool(middle + Vector2(0.0, 4.0), Vector2(r.size.x * 1.1, 40.0 * s), CYAN, 0.32)
        "pod", "podrow":
            halo(r.get_center(), r.size * Vector2(1.05, 1.1), CYAN, 0.24)
            pool(middle + Vector2(0.0, 4.0), Vector2(r.size.x * 1.1, 46.0 * s), CYAN, 0.30)
        "shed":
            for k in range(2):
                var x := r.position.x + r.size.x * (0.2 + 0.42 * float(k)) + 19.0 * s
                lamp(Vector2(x, foot - 54.0 * s), 24.0 * s + 6.0, LAMP, 0.7)
            canvas.draw_rect(Rect2(Vector2(r.position.x, r.position.y + roundf(r.size.y * 0.42) + 4.0), Vector2(r.size.x, roundf(5.0 * s))), over(Color("ff9a4a")), true)
            pool(middle + Vector2(0.0, 4.0), Vector2(r.size.x * 1.1, 54.0 * s), WARM, 0.45)
        "hall25", "hall100", "mega":
            canvas.draw_texture_rect_region(HALL_NIGHT, r, hall_src, over(Color.WHITE))
            halo(r.get_center() + Vector2(0.0, r.size.y * 0.06), r.size * Vector2(1.0, 0.9), Color(1.0, 0.54, 0.20), 0.26)
            pool(middle + Vector2(0.0, 2.0), Vector2(r.size.x * 1.1, 70.0 * s), Color(1.0, 0.58, 0.24), 0.45)
        "ops", "center":
            var frame := FacilitySheet.FRAME_PARTNER_OFFICE if String(it["kind"]) == "ops" else FacilitySheet.FRAME_COMMAND_CENTER
            canvas.draw_texture_rect_region(FacilityNight.NIGHT_SHEET, r, FacilitySheet.frame_rect(frame), over(Color.WHITE))
            halo(r.get_center() + Vector2(0.0, r.size.y * 0.12), r.size * Vector2(1.0, 0.8), WARM, 0.24)
            pool(middle + Vector2(0.0, 4.0), Vector2(r.size.x * 1.05, 64.0 * s), WARM, 0.55)
        "trailer":
            lamp(Vector2(r.position.x + r.size.x * 0.69, foot - r.size.y * 0.92), 24.0, LAMP, 0.8)
            pool(Vector2(r.position.x + r.size.x * 0.69, foot + 4.0), Vector2(120.0 * s, 46.0 * s), LAMP, 0.55)
        "substation":
            var yard := foot - r.size.y * 0.66
            for x: float in [r.position.x + 12.0 * s, r.end.x - 12.0 * s]:
                lamp(Vector2(x, yard - 24.0 * s), 30.0 * s + 8.0, FLOOD, 0.7)
            pool(Vector2(middle.x, foot - r.size.y * 0.24), Vector2(r.size.x * 1.1, r.size.y * 0.7), FLOOD, 0.36)

## The machines inside one 40 ft box: green behind the louvres, or the blue
## of the fans on a hydro box. at is its top left corner.
static func box(canvas: CanvasItem, at: Vector2, s: float, hydro: bool) -> void:
    if level > 0.0:
        # Only the part of the picture that holds something.
        var part := Rect2(10.0, 15.0, 44.0, 52.0) if hydro else Rect2(8.0, 21.0, 88.0, 39.0)
        canvas.draw_texture_rect_region(_box_picture(hydro), Rect2(at + part.position * s, part.size * s), part, over(Color.WHITE))

## A claim can hold hundreds of boxes, so their light is one small picture.
static var _boxes := {}

static func _box_picture(hydro: bool) -> Texture2D:
    if _boxes.has(hydro):
        return _boxes[hydro]
    var image := Image.create_empty(104, 73, false, Image.FORMAT_RGBA8)
    if hydro:
        # Three blue fans, and the yellow lamp on the switch box.
        for y in [24, 41, 58]:
            for dy in range(-7, 8):
                for dx in range(-7, 8):
                    var far := sqrt(float(dx * dx + dy * dy))
                    if far < 2.6:
                        image.set_pixel(18 + dx, y + dy, Color("d8f8ff"))
                    elif far < 7.3:
                        image.set_pixel(18 + dx, y + dy, Color(Color("46d8ff"), 0.50))
        image.fill_rect(Rect2i(49, 34, 4, 4), Color("ffd23a"))
    else:
        # Racks blinking green behind the louvres, and the blue switch lamp.
        for k in range(3):
            var louvre := Rect2i(9 + roundi(27.2 * float(k)), 22, 22, 37)
            image.fill_rect(louvre, Color(Color("36d878"), 0.30))
            for row in range(4):
                image.fill_rect(Rect2i(louvre.position + Vector2i(2, 4 + 9 * row), Vector2i(18, 1)), Color(Color("9affc0"), 0.75 if (k * 5 + row * 3) % 4 != 0 else 0.25))
        image.fill_rect(Rect2i(92, 40, 3, 3), Color("8fd8ff"))
    image.generate_mipmaps()
    _boxes[hydro] = ImageTexture.create_from_image(image)
    return _boxes[hydro]
