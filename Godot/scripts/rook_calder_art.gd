extends RefCounted
## The site infrastructure lead uses an player-model crew sheet (5 poses x 4 facings) from tools/generate_character_variants.py.
const SHEET_PATH := "res://art/sprites/rook_calder_12frame.png"
const PROFILE_IDX := 3
const CELL := Vector2i(160, 240)
const ROWS := {"down":0, "left":1, "right":2, "up":3}

static var _cached_sheet: Texture2D

static func sheet() -> Texture2D:
    if _cached_sheet == null and ResourceLoader.exists(SHEET_PATH):
        _cached_sheet = load(SHEET_PATH) as Texture2D
    return _cached_sheet

static func matches(entity: Dictionary) -> bool:
    return String(entity.get("kind", "")) == "rival_rep" and int(entity.get("profile_idx", -1)) == PROFILE_IDX

static func frame(facing: String, walking: bool, pose: int) -> Vector2i:
    # Column 0 is idle; columns 1-4 are the player's four-pose walk cycle.
    return Vector2i(1 + posmod(pose, 4) if walking else 0, int(ROWS.get(facing, 0)))

static func region(cell: Vector2i) -> Rect2:
    return Rect2(cell * CELL, CELL)
