extends RefCounted
## The silicon operations lead uses an original, independent 3-column × 4-row atlas.
const SHEET: Texture2D = preload("res://art/sprites/juno_kade_12frame.png")
const PROFILE_IDX := 1
const CELL := Vector2i(160, 240)
const ROWS := {"down":0, "left":1, "right":2, "up":3}

static func matches(entity: Dictionary) -> bool:
    return String(entity.get("kind", "")) == "rival_rep" and int(entity.get("profile_idx", -1)) == PROFILE_IDX

static func frame(facing: String, walking: bool, pose: int) -> Vector2i:
    return Vector2i([0, 1, 0, 2][posmod(pose, 4)] if walking else 0, int(ROWS.get(facing, 0)))

static func region(cell: Vector2i) -> Rect2:
    return Rect2(cell * CELL, CELL)
