extends RefCounted
## The four approved views are variations of a single buyable coal power block.

const ITEM_ID := "coal_plant"
const ATLAS_PATH := "res://art/energy/coal_plant_atlas.png"
const CELL_SIZE := Vector2i(260, 260)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
const SIZE := Vector2(124, 124)
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(353, -190), Vector2(-380, 105), Vector2(353, 147),
    Vector2(-318, 321), Vector2(423, -64), Vector2(385, 331),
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
            part.region = Rect2(Vector2i(i % 2, i >> 1) * CELL_SIZE, CELL_SIZE)
            part.filter_clip = true
            _textures.append(part)
    return _textures[posmod(facing, FACINGS.size())]

static func destination(base: Vector2) -> Rect2:
    return Rect2(base - SIZE * Vector2(0.5, 0.98), SIZE)

static func ground(base: Vector2) -> Rect2:
    # Shared base across all four rotations; only the thin equipment plinth is solid.
    return Rect2(base + Vector2(-49, -14), Vector2(98, 15))
