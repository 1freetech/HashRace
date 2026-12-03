extends RefCounted
## The four approved views are variations of a single buyable AI operations rack.

const ITEM_ID := "ai_rack_system"
const ATLAS_PATH := "res://art/energy/ai_rack_system_atlas.png"
const CELL_SIZE := Vector2i(160, 160)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
const SIZE := Vector2(91, 91)
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(346, -130), Vector2(355, 245), Vector2(-352, 313),
    Vector2(-404, 103), Vector2(400, 116), Vector2(-378, -194),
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
    # The cabinet footprint stays on its own service plinth when turned.
    return Rect2(base + Vector2(-27, -12), Vector2(54, 13))
