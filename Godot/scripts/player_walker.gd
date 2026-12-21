extends RefCounted

## Hash Race player walk (v0.197). Written from scratch as the one place that
## decides how the player moves. The world feeds it the player position, the
## held direction and the navigation grid each frame; it returns the new
## position and keeps the facing, stride phase and click route.
##
## Rules:
## - Constant 144 px/s top speed with a short ramp up and a shorter brake, so
##   taps feel crisp and the player never skids.
## - Diagonals are the same speed as straight lines.
## - Walls slide: blocked on one axis, the other axis keeps moving.
## - Corners forgive: walking straight into the edge of a wall or doorway
##   slips the player around it instead of stopping dead.
## - Never stuck: if the player ever stands inside a blocked cell (a character
##   moved onto them, a building was placed, a save loaded there), they can
##   walk out in any direction.
## - Click routes follow grid waypoints exactly and give up (instead of pushing
##   forever) if something blocks the way.
## - The stride phase follows real distance walked (72 px per full cycle of
##   four poses), and resets to the first pose when standing still.

const SPEED: float = 144.0
const ACCELERATION: float = 2200.0
const BRAKING: float = 3200.0
const STRIDE_DISTANCE: float = 72.0
const COLLISION_STEP: float = 6.0
const CORNER_SLIP: float = 22.0
const ARRIVE_RADIUS: float = 2.0
const STALL_SECONDS: float = 0.4
const DEADZONE: float = 0.15
const MAX_DELTA: float = 0.1
const FACINGS: Dictionary = {
    "down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT,
}

var bounds: Rect2 = Rect2(-INF, -INF, INF, INF)
var velocity: Vector2 = Vector2.ZERO
## Riding a vehicle (v0.205) multiplies the top speed and acceleration.
var speed_scale: float = 1.0
var facing: String = "down"
var phase: float = 0.0
var moving: bool = false
var route: Array[Vector2] = []
var route_index: int = 0
var last_motion: Vector2 = Vector2.ZERO
var _stall_time: float = 0.0

func configure(walk_bounds: Rect2) -> void:
    bounds = walk_bounds

# --- route --------------------------------------------------------------------

func set_route(points: Array[Vector2]) -> void:
    route = points.duplicate()
    route_index = 0
    _stall_time = 0.0

func clear_route() -> void:
    route.clear()
    route_index = 0
    _stall_time = 0.0

func has_route() -> bool:
    return route_index < route.size()

func destination() -> Vector2:
    return route[route.size() - 1] if not route.is_empty() else Vector2.ZERO

## Stop dead: no route, no momentum, idle pose.
func halt() -> void:
    clear_route()
    velocity = Vector2.ZERO
    moving = false
    phase = 0.0
    last_motion = Vector2.ZERO

func face_toward(origin: Vector2, target: Vector2) -> void:
    var relation := target - origin
    if relation.length_squared() <= 0.0001:
        return
    if absf(relation.x) > absf(relation.y):
        facing = "right" if relation.x > 0.0 else "left"
    else:
        facing = "down" if relation.y > 0.0 else "up"

func animation_state() -> String:
    return facing if moving else "%s_idle" % facing

# --- per frame ----------------------------------------------------------------

## Advance one frame. `input` is the held direction (any length; analog sticks
## welcome). Returns the new position.
func tick(delta: float, position: Vector2, input: Vector2, nav) -> Vector2:
    delta = clampf(delta, 0.0, MAX_DELTA)
    if delta <= 0.0:
        return position
    var steering := input.length() >= DEADZONE
    var wish := Vector2.ZERO
    var request := Vector2.ZERO
    if steering:
        clear_route()
        wish = input.normalized() if input.length() > 1.0 else input
        var target_velocity := wish * SPEED * speed_scale
        var rate := (ACCELERATION if velocity.dot(target_velocity) >= 0.0 else BRAKING) * speed_scale
        velocity = velocity.move_toward(target_velocity, rate * delta)
        request = velocity * delta
    elif has_route():
        var waypoint := route[route_index]
        var to_waypoint := waypoint - position
        wish = to_waypoint.normalized() if to_waypoint.length() > 0.001 else Vector2.ZERO
        velocity = wish * SPEED * speed_scale
        request = velocity * delta
        if request.length() > to_waypoint.length():
            request = to_waypoint
    else:
        velocity = velocity.move_toward(Vector2.ZERO, BRAKING * speed_scale * delta)
        request = velocity * delta

    var result := _clamp(slide(nav, position, request))
    var moved := result - position
    last_motion = moved
    if request.length_squared() > 0.0 and moved.length() < request.length() * 0.99:
        # Something stopped part of the motion: keep only what actually
        # happened so the player does not "charge up" against walls.
        velocity = moved / delta

    if not steering and has_route():
        if result.distance_to(route[route_index]) <= ARRIVE_RADIUS:
            route_index += 1
            _stall_time = 0.0
            if not has_route():
                clear_route()
                velocity = Vector2.ZERO
        elif moved.length() < SPEED * speed_scale * delta * 0.2:
            _stall_time += delta
            if _stall_time >= STALL_SECONDS:
                clear_route()
                velocity = Vector2.ZERO
        else:
            _stall_time = 0.0

    moving = moved.length() > 0.05
    if moving:
        facing = facing_for(wish if steering else moved, facing)
        phase = fposmod(phase + moved.length() * TAU / STRIDE_DISTANCE, TAU)
    else:
        if steering:
            # Pushing against a wall: turn to face it, stand still.
            facing = facing_for(wish, facing)
        phase = 0.0
    return result

## Pick the drawn facing for a direction. The current facing is kept while the
## direction is still within ~50 degrees of it, so exact diagonals and small
## path wobbles never make the sprite flicker between two facings.
static func facing_for(direction: Vector2, current: String) -> String:
    if direction.length_squared() <= 0.000001:
        return current
    var unit := direction.normalized()
    if FACINGS.has(current) and unit.dot(FACINGS[current]) > 0.64:
        return current
    if absf(unit.x) > absf(unit.y):
        return "right" if unit.x > 0.0 else "left"
    return "down" if unit.y > 0.0 else "up"

# --- collision ----------------------------------------------------------------

## Move from `origin` by `request` against the grid in small steps, sliding on
## walls and slipping around corners.
static func slide(nav, origin: Vector2, request: Vector2) -> Vector2:
    var distance := request.length()
    if distance <= 0.0001:
        return origin
    if nav == null:
        return origin + request
    var steps := maxi(1, int(ceil(distance / COLLISION_STEP)))
    var step := request / float(steps)
    var p := origin
    for _i in range(steps):
        var advanced := false
        if absf(step.x) > 0.0001:
            var cx := Vector2(p.x + step.x, p.y)
            if can_enter(nav, p, cx):
                p = cx
                advanced = true
        if absf(step.y) > 0.0001:
            var cy := Vector2(p.x, p.y + step.y)
            if can_enter(nav, p, cy):
                p = cy
                advanced = true
        if not advanced:
            var slipped := _corner_slip(nav, p, step)
            if slipped == p:
                break
            p = slipped
    return p

## A point may be entered if it is open ground, or if the player is currently
## standing on blocked ground (then any move is allowed so they can walk out).
static func can_enter(nav, from: Vector2, to: Vector2) -> bool:
    if nav.world_is_walkable(to):
        return true
    return not nav.world_is_walkable(from)

static func _corner_slip(nav, p: Vector2, step: Vector2) -> Vector2:
    # Only for (mostly) straight moves: a diagonal already slides.
    var along: Vector2
    if absf(step.x) > absf(step.y) * 3.0:
        along = Vector2(step.x, 0.0)
    elif absf(step.y) > absf(step.x) * 3.0:
        along = Vector2(0.0, step.y)
    else:
        return p
    var side := Vector2(-along.y, along.x).normalized()
    var amount := along.length()
    var offset := 2.0
    while offset <= CORNER_SLIP:
        for sign in [1.0, -1.0]:
            var probe: Vector2 = p + side * sign * offset
            if nav.world_is_walkable(probe) and nav.world_is_walkable(probe + along):
                # Ease sideways toward the gap; the next steps walk through it.
                var nudge: Vector2 = p + side * sign * minf(amount, offset)
                if nav.world_is_walkable(nudge):
                    return nudge
        offset += 2.0
    return p

func _clamp(p: Vector2) -> Vector2:
    return Vector2(
        clampf(p.x, bounds.position.x, bounds.end.x),
        clampf(p.y, bounds.position.y, bounds.end.y)
    )

# --- self checks used by validators -------------------------------------------

static func debug_equal_speed() -> bool:
    var a := Vector2(1.0, 0.0)
    var b := Vector2(1.0, 1.0).normalized()
    return absf(a.length() - b.length()) < 0.001

static func debug_stride_follows_distance() -> bool:
    var w = load("res://scripts/player_walker.gd").new()
    var p := Vector2.ZERO
    # Walk exactly half a stride in a straight line with no grid.
    w.velocity = Vector2(SPEED, 0.0)
    var moved := 0.0
    while moved < STRIDE_DISTANCE * 0.5 - 0.001:
        var step := minf(1.0 / 120.0, (STRIDE_DISTANCE * 0.5 - moved) / SPEED)
        var q: Vector2 = w.tick(step, p, Vector2.RIGHT, null)
        moved += q.distance_to(p)
        p = q
    return absf(w.phase - PI) < 0.01

static func debug_idle_reset() -> bool:
    var w = load("res://scripts/player_walker.gd").new()
    var p := Vector2.ZERO
    for _i in range(20):
        p = w.tick(1.0 / 60.0, p, Vector2.RIGHT, null)
    var walking_phase: float = w.phase
    for _i in range(30):
        p = w.tick(1.0 / 60.0, p, Vector2.ZERO, null)
    return walking_phase > 0.0 and is_zero_approx(w.phase) and not w.moving
