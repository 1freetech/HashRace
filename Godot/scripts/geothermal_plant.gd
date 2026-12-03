extends RefCounted
## The four approved views are variations of a single buyable geothermal generator.

const ITEM_ID := "geothermal_generator"
const ATLAS_PATH := "res://art/energy/geothermal_atlas.png"
const CELL_SIZE := Vector2i(270, 253)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
const SIZE := Vector2(152, 142)
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(-365, 112), Vector2(0, 310), Vector2(372, 125),
    Vector2(-390, -205), Vector2(375, -245), Vector2(0, -255),
    Vector2(120, -360), Vector2(-120, -360), Vector2(322, 290),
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
    return Rect2(base + Vector2(-57, -22), Vector2(114, 25))
