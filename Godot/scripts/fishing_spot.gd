extends Node

# Fishing on the map: finds the water in front of you, sits you down on a
# cooler with a rod, and draws the cast, the bobber, the fight and the catch.
# The rules are in systems/fishing.gd.
#
# HQ City (world_v165.gd) and the region maps (region_map.gd) each own one and
# act as its host. A host answers:
#   fishing_world() the campaign             fishing_foot() where the feet are
#   fishing_facing()                         fishing_place(foot, facing)
#   fishing_water_at(point) -> "lake"... ""  fishing_can_stand(foot)
#   fishing_free() nothing else is going on  fishing_atlas() the player's sheet
#   fishing_say(text)                        fishing_open_box(tab)
# and calls draw_figure() in place of its own standing player while active().

const Fishing = preload("res://systems/fishing.gd")
const Variants = preload("res://scripts/character_variants.gd")
const Palettes = preload("res://scripts/character_palettes.gd")
const FishArt = preload("res://scripts/fishing_art.gd")
const Hud = preload("res://scripts/fishing_hud.gd")
const Units = preload("res://systems/units.gd")

const WAYS := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
## Feet to shoreline when seated, by the way you face: side on the boots
## reach forward.
const GAP := {"up": 12.0, "down": 16.0, "left": 30.0, "right": 30.0}
const LOOK_AHEAD := 84.0
const LOOK_BACK := 56.0
const MAX_REACH := 210.0
const MIN_REACH := 48.0
const ICE_HOLE := 54.0
const STEP := 4.0
## Facing away or towards you, the line goes out to the rod's side, or the
## bobber would be behind the player's own head.
const ASIDE := 46.0
const ROD_LENGTH := 92.0
## Which way the rod points: held low, held high, and swung back for the cast.
const POSES := {
    "right": [Vector2(0.95, -0.30), Vector2(0.50, -0.87), Vector2(-0.62, -0.78)],
    "left": [Vector2(-0.95, -0.30), Vector2(-0.50, -0.87), Vector2(0.62, -0.78)],
    "up": [Vector2(0.30, -0.95), Vector2(0.52, -0.80), Vector2(0.72, 0.16)],
    "down": [Vector2(0.62, 0.36), Vector2(0.66, -0.52), Vector2(0.52, -0.84)],
}
## The hand on the rod in the riding pose, in display-cell pixels, for the
## views that have no "grip" of their own (Palettes.RIDE_POINTS).
const HANDS := {"up": Vector2(46.0, 65.0), "down": Vector2(46.0, 66.0)}

var host: Node
var hud: Control
var layer: CanvasLayer
var session: Fishing.Session
var spot: Dictionary = {}       # what find_spot() saw last
var seat := Vector2.ZERO        # the feet, on the cooler
var facing := "down"
var held := false
var time := 0.0
var look_in := 0.0
var walk_lock := false          # still holding a walk key from before
var lift := 0.0                 # the rod: 0 low, 1 high
var swing := 0.0                # 1 swung back
var bend := 0.0
var bob := Vector2.ZERO         # the bobber
var from_tip := Vector2.ZERO    # where the cast left the rod
var dip := 0.0
var rings: Array = []           # ripples: [point, age, size]
var drops: Array = []           # spray: [point, velocity, age]
var result: Dictionary = {}     # {"first", "best"} of the last catch
var tip := Vector2.ZERO

func setup(owner_host: Node) -> void:
    host = owner_host
    name = "Fishing"
    layer = CanvasLayer.new()
    layer.layer = 40
    add_child(layer)
    hud = Hud.new()
    hud.set("spot", self)
    layer.add_child(hud)

## Leaving for another map ends the sitting: HQ City waits outside the tree and
## you come back somewhere else on it.
func _exit_tree() -> void:
    if active():
        stop()

func active() -> bool:
    return session != null

func world() -> Node:
    return host.call("fishing_world")

func state() -> Dictionary:
    var w := world()
    return w.call("fishing_state") if w != null else Fishing.blank_state()

# ---------------------------------------------------------------------------
# Finding water
# ---------------------------------------------------------------------------

func _water(p: Vector2) -> String:
    return String(host.call("fishing_water_at", p))

## The best place to fish from here: {"facing", "seat", "shore", "reach",
## "water"}, or {} when there is no water in front of you. The way you face
## comes first.
func find_spot() -> Dictionary:
    var foot: Vector2 = host.call("fishing_foot")
    var ways: Array = [String(host.call("fishing_facing"))]
    for way in ["down", "up", "left", "right"]:
        if not way in ways:
            ways.append(way)
    for way in ways:
        var found := _look(foot, String(way))
        if not found.is_empty():
            return found
    return {}

func _look(foot: Vector2, way: String) -> Dictionary:
    var dir: Vector2 = WAYS[way]
    if _water(foot) == "ice":
        # Out on the ice you cut your own hole.
        var hole := foot + dir * ICE_HOLE + Vector2(_aside(way) * 0.7, 0.0)
        for off: Vector2 in [Vector2.ZERO, Vector2(28.0, 0.0), Vector2(-28.0, 0.0), Vector2(0.0, 14.0), Vector2(0.0, -14.0), Vector2(0.0, 40.0)]:
            # Clear ice, not under a hut or a snowmobile.
            if _water(hole + off) != "ice" or not bool(host.call("fishing_can_stand", hole + off)):
                return {}
        return {"facing": way, "seat": foot, "shore": hole, "reach": 0.0, "water": "ice"}
    var d := -LOOK_BACK
    var before := _water(foot + dir * (d - STEP))
    while d <= LOOK_AHEAD:
        var here := _water(foot + dir * d)
        if here != "" and here != "ice" and before == "":
            var reach := 0.0
            while reach < MAX_REACH and _water(foot + dir * (d + reach + STEP)) == here:
                reach += STEP
            var at := (foot + dir * (d - float(GAP[way]))).round()
            # Both knees need dry ground, and the line clear water beside it.
            var side := dir.orthogonal() * 12.0
            if reach >= MIN_REACH and _water(at) == "" and _water(at + side) == "" and _water(at - side) == "" \
                    and _water(foot + dir * (d + 30.0) + side) == here and _water(foot + dir * (d + 30.0) - side) == here \
                    and bool(host.call("fishing_can_stand", at)):
                var out := Vector2(_aside(way), 0.0)
                if _water(foot + dir * (d + 30.0) + out * 1.4) != here or _water(foot + dir * (d + minf(reach, 176.0) - 10.0) + out) != here:
                    out = Vector2.ZERO
                return {"facing": way, "seat": at, "shore": foot + dir * d + out, "reach": reach, "water": here}
        before = here
        d += STEP
    return {}

static func _aside(way: String) -> float:
    return ASIDE if way in ["up", "down"] else 0.0

# ---------------------------------------------------------------------------
# Starting, stopping and the button
# ---------------------------------------------------------------------------

## F by the water. False when there is nothing to fish in here.
func start() -> bool:
    if active() or world() == null or not bool(host.call("fishing_free")):
        return false
    spot = find_spot()
    if spot.is_empty():
        return false
    var s := state()
    if String(s["rod"]) == "":
        host.call("fishing_open_box", "tackle")
        host.call("fishing_say", "You need a rod first. A cane pole costs $%d." % int(Fishing.RODS[0]["price"]))
        return true
    if String(world().call("vehicle_riding")) != "":
        world().call("vehicle_dismount")
    facing = String(spot["facing"])
    seat = spot["seat"]
    host.call("fishing_place", seat, facing)
    session = Fishing.Session.new()
    session.setup(String(spot["water"]), String(s["rod"]), String(s["bait"]), float(world().call("fishing_hour")))
    held = false
    walk_lock = true
    lift = 0.6
    swing = 0.0
    bend = 0.0
    rings.clear()
    drops.clear()
    result = {}
    bob = _target(0.0)
    return true

## Reel in and stand up.
func stop() -> void:
    session = null
    held = false
    look_in = 0.4
    hud.queue_redraw()

func press() -> void:
    if not active():
        return
    held = true
    if session.phase == "ready" and String(session.water) == "ice":
        # Nothing to throw: the line just goes down the hole.
        session.press()
        session.power = 0.5
        session.release()
        _cast_line()
        return
    session.press()

func release() -> void:
    held = false
    if active() and session.phase == "power":
        session.release()
        _cast_line()

func _cast_line() -> void:
    if session.phase != "cast":
        return
    from_tip = tip if tip != Vector2.ZERO else seat + Vector2(0.0, -60.0)
    var s := state()
    s["casts"] = int(s["casts"]) + 1

## A new rod or bait from the tackle box counts from the next cast.
func retackle() -> void:
    if not active():
        return
    var s := state()
    session.rod_id = String(s["rod"])
    session.bait_id = String(s["bait"])

func _input_blocked() -> bool:
    return get_viewport().gui_get_focus_owner() != null

func _unhandled_input(event: InputEvent) -> void:
    if host == null or not host.is_inside_tree():
        return
    var down := false
    var up := false
    if event is InputEventKey:
        var k := event as InputEventKey
        if k.echo:
            if active() and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
                get_viewport().set_input_as_handled()
            return
        if k.keycode == KEY_F and k.pressed and not _input_blocked():
            if k.shift_pressed:
                host.call("fishing_open_box", "")
                get_viewport().set_input_as_handled()
                return
            if active():
                down = true
            elif start():
                get_viewport().set_input_as_handled()
                return
            else:
                return
        elif k.keycode == KEY_F and not k.pressed:
            up = true
        elif k.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
            down = k.pressed
            up = not k.pressed
        elif k.keycode == KEY_ESCAPE and k.pressed and active():
            stop()
            get_viewport().set_input_as_handled()
            return
    elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
        down = (event as InputEventMouseButton).pressed
        up = not down
    elif event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X and not active():
        if event.is_pressed() and start():
            get_viewport().set_input_as_handled()
        return
    elif event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A:
        down = event.is_pressed()
        up = not down
    if not active() or not (down or up) or _input_blocked():
        return
    if down:
        press()
    else:
        release()
    get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# Every frame
# ---------------------------------------------------------------------------

## Called by the host. steering: the walk keys are held.
func advance(delta: float, steering: bool) -> void:
    time += delta
    if not active():
        look_in -= delta
        if look_in <= 0.0:
            look_in = 0.2
            var found := find_spot() if world() != null and bool(host.call("fishing_free")) else {}
            if found.is_empty() != spot.is_empty():
                hud.queue_redraw()
            spot = found
        if not spot.is_empty():
            hud.queue_redraw()
        return
    if not steering:
        walk_lock = false
    if (steering and not walk_lock) or not bool(host.call("fishing_free")):
        stop()
        return
    session.hour = float(world().call("fishing_hour"))
    session.tick(delta, held)
    for e in session.events:
        _on_event(String(e))
    _move_rod(delta)
    _move_bobber(delta)
    for ring in rings:
        ring[1] += delta
    rings = rings.filter(func(r: Array) -> bool: return float(r[1]) < 1.6)
    for drop in drops:
        drop[2] += delta
        drop[1] += Vector2(0.0, 260.0) * delta
        drop[0] += (drop[1] as Vector2) * delta
    drops = drops.filter(func(d: Array) -> bool: return float(d[2]) < 0.6)
    hud.queue_redraw()

func _on_event(event: String) -> void:
    match event:
        "splash":
            rings.append([bob, 0.0, 26.0])
            _spray(bob, 7, 60.0)
        "nibble":
            dip = 0.45
            rings.append([bob, 0.0, 14.0])
        "bite":
            dip = 1.0
            rings.append([bob, 0.0, 30.0])
            _spray(bob, 5, 50.0)
        "missed":
            host.call("fishing_say", "Too slow: it took the bait. Fresh one's on, keep waiting.")
        "early":
            host.call("fishing_say", "Reeled in with nothing on. Wait until the bobber goes under.")
        "hooked", "run":
            rings.append([bob, 0.0, 34.0])
            _spray(bob, 11, 95.0)
        "landed":
            _spray(bob, 16, 120.0)
            rings.append([bob, 0.0, 40.0])
            result = world().call("fishing_log_catch", session.catch_info, session.water)
        "snapped", "slack":
            _spray(bob, 9, 80.0)
            rings.append([bob, 0.0, 34.0])

func _spray(at: Vector2, count: int, speed: float) -> void:
    for i in range(count):
        var a := -PI * (0.18 + 0.64 * float(i) / float(maxi(count - 1, 1))) + sin(time * 13.0 + float(i) * 2.4) * 0.16
        drops.append([at + Vector2(cos(a) * 4.0, 0.0), Vector2(cos(a) * 0.62, sin(a)) * speed * (0.6 + 0.4 * absf(sin(float(i) * 5.1 + time))), 0.0])

func _move_rod(delta: float) -> void:
    var want_lift := 0.55
    var want_swing := 0.0
    var want_bend := 0.0
    match session.phase:
        "power":
            want_lift = 1.0
            want_swing = 0.35 + 0.65 * session.power
        "cast":
            want_lift = 0.0
        "wait":
            want_lift = 0.18
        "bite":
            want_lift = 0.05
            want_bend = 0.35 + 0.15 * sin(time * 26.0)
        "fight":
            want_lift = 0.95 if held else 0.65
            want_bend = 0.25 + 0.75 * session.tension + (0.12 * sin(time * 21.0) if session.running else 0.0)
        "landed":
            want_lift = 1.0
            want_bend = 0.22
    lift = lerpf(lift, want_lift, 1.0 - exp(-delta * 10.0))
    swing = lerpf(swing, want_swing, 1.0 - exp(-delta * (22.0 if session.phase == "cast" else 9.0)))
    bend = lerpf(bend, want_bend, 1.0 - exp(-delta * 12.0))

## Where the bobber lands for a cast of this power.
func _target(power: float) -> Vector2:
    var dir: Vector2 = WAYS[facing]
    var shore: Vector2 = spot.get("shore", seat + dir * 30.0)
    if String(spot.get("water", "")) == "ice":
        return shore
    var reach := float(spot.get("reach", 100.0))
    return shore + dir * lerpf(24.0, maxf(30.0, minf(reach - 14.0, 176.0)), power)

func _move_bobber(delta: float) -> void:
    dip = maxf(0.0, dip - delta * (1.6 if session.phase != "bite" else 0.0))
    var goal := _target(session.distance)
    match session.phase:
        "cast":
            var k := clampf(session.clock / Fishing.Session.CAST_SECONDS, 0.0, 1.0)
            bob = from_tip.lerp(goal, k) + Vector2(0.0, -46.0 * sin(k * PI) * (0.25 if session.water == "ice" else 1.0))
        "wait", "bite":
            bob = goal
            if session.phase == "wait" and fmod(session.clock, 2.2) < delta:
                rings.append([bob, 0.3, 13.0])
        "fight":
            # The fish works sideways while the line comes in.
            var dir: Vector2 = WAYS[facing]
            var near := _target(0.0) - dir * 6.0
            var weave := sin(time * (4.6 if session.running else 1.7)) * (20.0 if session.running else 11.0) * (0.35 + 0.65 * session.line)
            if session.water == "ice":
                weave *= 0.12
            var to := near.lerp(goal, session.line) + dir.orthogonal() * weave
            bob = bob.lerp(to, 1.0 - exp(-delta * 9.0))
            if fmod(time, 0.24) < delta:
                rings.append([bob, 0.1, 18.0 if session.running else 11.0])
            if session.running and fmod(time, 0.16) < delta:
                _spray(bob, 3, 62.0)

# ---------------------------------------------------------------------------
# Drawing, on the host's canvas in the player's place
# ---------------------------------------------------------------------------

func _hand(hip: Vector2) -> Vector2:
    var pts: Dictionary = Palettes.RIDE_POINTS.get(facing, {})
    var grip: Vector2 = pts.get("grip", HANDS.get(facing, Vector2(46.0, 65.0)))
    return hip + (grip - (pts["hip"] as Vector2)) * Variants.WORLD_SCALE

func _rod_way() -> Vector2:
    var pose: Array = POSES[facing]
    var way := (pose[0] as Vector2).lerp(pose[1], lift)
    return way.lerp(pose[2], swing).normalized() * lerpf(1.0, 0.9, swing)

## The seated player with everything in hand.
func draw_figure(canvas: CanvasItem) -> void:
    var foot := seat.round()
    var pts: Dictionary = Palettes.RIDE_POINTS.get(facing, {})
    var hip := foot + Vector2(0.0, -23.0)
    var hand := _hand(hip)
    _draw_water_things(canvas)
    var shade := PackedVector2Array()
    for i in range(20):
        var a := TAU * float(i) / 20.0
        shade.append(foot + Vector2(1.0, -1.0) + Vector2(cos(a) * 27.0, sin(a) * 7.0))
    canvas.draw_colored_polygon(shade, Color(0.02, 0.03, 0.035, 0.28))
    if facing != "up":
        FishArt.draw_cooler(canvas, foot + Vector2(0.0, 1.0))
    # The rod lies under the gloves.
    var way := _rod_way()
    var straight := hand + way * ROD_LENGTH
    var pull := (bob - straight).normalized() if session.phase in ["bite", "fight"] else Vector2.DOWN
    tip = straight + pull * bend * 30.0 - way * bend * 14.0
    FishArt.draw_rod(canvas, session.rod(), hand, way, tip, ROD_LENGTH, time * 9.0 if held and session.phase == "fight" else 0.0)
    _draw_line(canvas)
    var atlas: Texture2D = host.call("fishing_atlas")
    if atlas != null:
        var cell := Variants.display_region(facing, Palettes.RIDE_POSE)
        var s := Variants.WORLD_SCALE
        canvas.draw_texture_rect_region(atlas, Rect2((hip - (pts["hip"] as Vector2) * s).round(), (cell.size * s).round()), cell)
    if facing == "up":
        FishArt.draw_cooler(canvas, foot + Vector2(0.0, 3.0))
    if session.phase == "landed":
        _draw_catch(canvas)

func _draw_water_things(canvas: CanvasItem) -> void:
    if session.water == "ice":
        FishArt.draw_hole(canvas, spot["shore"], time)
    if session.phase == "fight":
        # The fish under the surface.
        var info := session.catch_info
        var k := clampf(float(info["cm"]) / 95.0, 0.34, 0.95) * (0.4 if session.water == "ice" else 1.0)
        var heading := -1.0 if cos(time * (4.6 if session.running else 1.7)) > 0.0 else 1.0
        FishArt.draw_shadow(canvas, String(info["id"]), bob + Vector2(heading * -14.0 * k, 9.0), k, heading < 0.0, time)
    for ring in rings:
        var f := float(ring[1]) / 1.6
        FishArt.draw_ring(canvas, ring[0], lerpf(5.0, float(ring[2]), sqrt(f)) * (0.45 if session.water == "ice" else 1.0), 0.75 * (1.0 - f))
    if session.phase in ["cast", "wait", "bite"]:
        FishArt.draw_bobber(canvas, bob, session.phase != "cast", dip, time)
    for drop in drops:
        var a := 1.0 - float(drop[2]) / 0.6
        canvas.draw_rect(Rect2((drop[0] as Vector2).round(), Vector2(2.0, 3.0)), Color(0.90, 0.97, 1.0, 0.9 * a), true)

func _draw_line(canvas: CanvasItem) -> void:
    var pale := Color(0.93, 0.97, 0.95, 0.78)
    match session.phase:
        "ready", "power", "lost":
            # A short end hangs from the tip with the bobber on it.
            var hang := tip + Vector2(sin(time * 2.1) * 3.0, 24.0)
            canvas.draw_line(tip, hang, pale, 1.0)
            if session.phase != "lost":
                FishArt.draw_bobber(canvas, hang + Vector2(0.0, 6.0), false, 0.0, time)
        "landed":
            canvas.draw_line(tip, tip + Vector2(sin(time * 2.6) * 2.0, 18.0), pale, 1.0)
        _:
            var end := bob + Vector2(0.0, -8.0 if session.phase in ["cast", "wait"] else -1.0)
            var sag := 16.0 * (1.0 - session.tension) if session.phase == "fight" else (4.0 if session.phase == "bite" else 20.0)
            var last := tip
            for i in range(1, 13):
                var k := float(i) / 12.0
                var p := tip.lerp(end, k) + Vector2(0.0, sag * 4.0 * k * (1.0 - k))
                canvas.draw_line(last, p, pale, 1.0)
                last = p

## The catch comes out of the water and hangs from the line.
func _draw_catch(canvas: CanvasItem) -> void:
    var info := session.catch_info
    var k := clampf(float(info["cm"]) / 110.0, 0.36, 1.0)
    var out := clampf(session.clock / 0.45, 0.0, 1.0)
    var hang := tip + Vector2(sin(time * 2.6) * 2.0, 18.0)
    var at := bob.lerp(hang, 1.0 - pow(1.0 - out, 2.0)) + Vector2(0.0, -20.0 * sin(out * PI))
    var flap := sin(time * 15.0) * 0.16 * maxf(0.0, 1.0 - session.clock / 2.5) + sin(time * 2.6) * 0.05
    FishArt.draw_hanging(canvas, String(info["id"]), at, k, flap)
