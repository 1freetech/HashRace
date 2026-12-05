extends RefCounted
## Brief acknowledgement steps for working representatives. Dialogue and
## targeting keep the original entity anchors; only the sprite's feet move.

# A real greeting step: two full strides toward you at a relaxed walk.
const REACH := 26.0
const START_RANGE := 152.0
const RESET_RANGE := 172.0
const SPEED := 42.0
# Distance-based cadence like the player (72 px cycle at player scale): one
# pose every 11 px, about 3.8 poses/s, so feet plant instead of skating.
const STRIDE_PER_POSE := 11.0
const DIRECTIONS := ["down", "up", "left", "right"]

var offset := Vector2.ZERO
var direction := "down"
var distance_walked := 0.0
var walking := false
var greeted := false
var draw_facing := "down"

static func face(vector: Vector2, fallback: String) -> String:
    if vector.length_squared() <= 1.0:
        return fallback if fallback in DIRECTIONS else "down"
    if absf(vector.x) > absf(vector.y):
        return "right" if vector.x > 0.0 else "left"
    return "down" if vector.y > 0.0 else "up"

static func unit(facing: String) -> Vector2:
    match facing:
        "left": return Vector2.LEFT
        "right": return Vector2.RIGHT
        "up": return Vector2.UP
        _: return Vector2.DOWN

func step(delta: float, toward_player: Vector2, fallback: String, allow_approach: bool) -> void:
    var near := toward_player.length_squared() <= START_RANGE * START_RANGE
    if not greeted and allow_approach and near and toward_player.length_squared() > 16.0 * 16.0:
        greeted = true
        direction = face(toward_player, fallback)
    if greeted and (not allow_approach or toward_player.length_squared() >= RESET_RANGE * RESET_RANGE):
        greeted = false
    var target := unit(direction) * REACH if greeted else Vector2.ZERO
    var next := offset.move_toward(target, SPEED * delta)
    var movement := next - offset
    walking = movement.length_squared() > 0.000001
    distance_walked = distance_walked + movement.length() if walking else 0.0
    offset = next
    if walking:
        draw_facing = face(movement * 100.0, direction)
    elif near:
        draw_facing = face(toward_player, direction)
    else:
        draw_facing = face(Vector2.ZERO, fallback)

func walk_pose() -> int:
    return int(floor(distance_walked / STRIDE_PER_POSE)) % 4
