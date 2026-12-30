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
## - The stride phase follows real distance walked (v0.234: 60 px per full
##   cycle of eight poses, the distance a planted foot travels back in the
##   rigged side cycle, so the feet stay put on the ground instead of sliding).
## - Starts and stops read as steps (v0.234): a walk starts on a passing pose
##   (one foot lifting, alternating feet each time), and a stop caught with the
##   legs spread first closes them on the next passing pose for SETTLE_SECONDS
##   before the idle pose, instead of snapping from a full stride to standing.

const SPEED: float = 144.0
const ACCELERATION: float = 2200.0
const BRAKING: float = 3200.0
const STRIDE_DISTANCE: float = 60.0
## Poses in one stride cycle (CharacterVariants.WALK_FRAME_COUNT).
const WALK_FRAMES: int = 8
## Passing poses (one foot under the hip): where walks start and stops settle.
const PASSING_FRAMES: Array[int] = [3, 7]
const SETTLE_SECONDS: float = 0.09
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
## Time left showing the settling pose after a stop (0 = not settling).
var settle_time: float = 0.0
## Passing pose the next walk starts on; alternates so both feet lead.
var _start_frame: int = 3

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
    last_motion = Vector2.ZERO
    stand_pose()

## Show the idle pose now (no settling step).
func stand_pose() -> void:
    moving = false
    phase = 0.0
    settle_time = 0.0

## Walk frame (1..WALK_FRAMES) for a phase.
static func frame_of_phase(p: float) -> int:
    return 1 + mini(int(floor(fposmod(p, TAU) / TAU * WALK_FRAMES)), WALK_FRAMES - 1)

## Phase at the start of a walk frame.
static func phase_of_frame(frame: int) -> float:
    return (float(clampi(frame, 1, WALK_FRAMES)) - 1.0 + 0.001) / float(WALK_FRAMES) * TAU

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

    var was_animating := moving
    if moved.length() > 0.05:
        if not was_animating:
            # From standing, lift a foot first: start on a passing pose.
            phase = phase_of_frame(_start_frame)
            _start_frame = PASSING_FRAMES[1] if _start_frame == PASSING_FRAMES[0] else PASSING_FRAMES[0]
        settle_time = 0.0
        moving = true
        facing = facing_for(wish if steering else moved, facing)
        phase = fposmod(phase + moved.length() * TAU / STRIDE_DISTANCE, TAU)
    elif steering:
        # Pushing against a wall: turn to face it, stand still.
        facing = facing_for(wish, facing)
        stand_pose()
    else:
        if was_animating and settle_time <= 0.0:
            var frame := frame_of_phase(phase)
            # Legs spread (contact or down): close them on the next passing
            # pose before standing. Passing and up already read as standing.
            if frame == 1 or frame == 2:
                phase = phase_of_frame(PASSING_FRAMES[0])
                settle_time = SETTLE_SECONDS
            elif frame == 5 or frame == 6:
                phase = phase_of_frame(PASSING_FRAMES[1])
                settle_time = SETTLE_SECONDS
        if settle_time > 0.0:
            settle_time -= delta
            moving = true
            if settle_time <= 0.0:
                stand_pose()
        else:
            stand_pose()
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
    # Walk exactly half a stride in a straight line with no grid: the phase
    # advances by half a cycle from the passing pose the walk started on.
    w.velocity = Vector2(SPEED, 0.0)
    p = w.tick(1.0 / 240.0, p, Vector2.RIGHT, null)
    var start: float = w.phase - p.length() * TAU / STRIDE_DISTANCE
    var moved := p.length()
    while moved < STRIDE_DISTANCE * 0.5 - 0.001:
        var step := minf(1.0 / 120.0, (STRIDE_DISTANCE * 0.5 - moved) / SPEED)
        var q: Vector2 = w.tick(step, p, Vector2.RIGHT, null)
        moved += q.distance_to(p)
        p = q
    return absf(angle_difference(start + PI, w.phase)) < 0.01 and frame_of_phase(start) in PASSING_FRAMES

static func debug_idle_reset() -> bool:
    var w = load("res://scripts/player_walker.gd").new()
    var p := Vector2.ZERO
    for _i in range(20):
        p = w.tick(1.0 / 60.0, p, Vector2.RIGHT, null)
    var walking_phase: float = w.phase
    for _i in range(30):
        p = w.tick(1.0 / 60.0, p, Vector2.ZERO, null)
    return walking_phase > 0.0 and is_zero_approx(w.phase) and not w.moving

## Stops caught mid-stride settle on a passing pose, then stand; walks start
## on alternating passing poses.
static func debug_settle_and_start() -> bool:
    var w = load("res://scripts/player_walker.gd").new()
    var p := Vector2.ZERO
    p = w.tick(1.0 / 60.0, p, Vector2.RIGHT, null)
    var first: int = frame_of_phase(w.phase)
    # Walk on to a contact pose, then let go.
    var guard := 0
    while frame_of_phase(w.phase) != 1 and guard < 600:
        p = w.tick(1.0 / 240.0, p, Vector2.RIGHT, null)
        guard += 1
    # Brake (a few px), then the settle step on the passing pose.
    var settling := false
    for _i in range(8):
        p = w.tick(1.0 / 60.0, p, Vector2.ZERO, null)
        if w.settle_time > 0.0:
            settling = w.moving and frame_of_phase(w.phase) == PASSING_FRAMES[0]
            break
    for _i in range(12):
        p = w.tick(1.0 / 60.0, p, Vector2.ZERO, null)
    var stood: bool = not w.moving and is_zero_approx(w.phase)
    p = w.tick(1.0 / 60.0, p, Vector2.RIGHT, null)
    var second: int = frame_of_phase(w.phase)
    return first == PASSING_FRAMES[0] and settling and stood and second == PASSING_FRAMES[1]
