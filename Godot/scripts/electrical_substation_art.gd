extends RefCounted
## The owner blueprint electrical substation has four original views and an independent service pad.

const ITEM_ID := "electrical_substation"
const ATLAS_PATH := "res://art/energy/electrical_substation_atlas.png"
const CELL_SIZE := Vector2i(176, 176)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
const VISIBLE_REGION := Vector2i(176, 104)
const TOP_MARGIN := Vector2i(0, 72)
const SIZE := Vector2(156, 92)
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(418, 274), Vector2(-465, 267), Vector2(422, -227),
    Vector2(535, -123), Vector2(-534, -93), Vector2(-456, 394),
]
static var _textures: Array[AtlasTexture] = []

static func texture(facing: int) -> AtlasTexture:
    if _textures.is_empty():
        var atlas := load(ATLAS_PATH) as Texture2D if ResourceLoader.exists(ATLAS_PATH) else null
        if atlas == null or Vector2i(atlas.get_size()) != CELL_SIZE * 2:
            return null
        for i in range(FACINGS.size()):
            var part := AtlasTexture.new()
            part.atlas = atlas
            part.region = Rect2(Vector2i(i % 2, i >> 1) * CELL_SIZE + TOP_MARGIN, VISIBLE_REGION)
            part.filter_clip = true
            _textures.append(part)
    return _textures[posmod(facing, FACINGS.size())]

static func destination(base: Vector2) -> Rect2:
    return Rect2(base - SIZE * Vector2(0.5, 0.98), SIZE)

static func ground(base: Vector2) -> Rect2:
    # A shared service platform supports both the narrow and wide rotations.
    return Rect2(base + Vector2(-71, -13), Vector2(142, 16))
