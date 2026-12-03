extends RefCounted
## The four approved views are variations of a single buyable LPG generator.

const ITEM_ID := "lpg_generator"
const ATLAS_PATH := "res://art/energy/lpg_generator_atlas.png"
const CELL_SIZE := Vector2i(260, 266)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
const SIZE := Vector2(110, 112)
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(-330, -80), Vector2(320, 35), Vector2(-250, 265),
    Vector2(260, 310), Vector2(380, -120), Vector2(-390, 100),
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
    return Rect2(base + Vector2(-44, -13), Vector2(88, 14))
