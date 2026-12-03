extends RefCounted
## Original owner-supplied kVA Transformer sprite sheet in four facings.

const ITEM_ID := "kva_transformer"
const ATLAS_PATH := "res://art/electrical/kva_transformer_atlas.png"
const CELL_SIZE := Vector2i(96, 96)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
const VISIBLE_REGION := Vector2i(96, 96)
const TOP_MARGIN := Vector2i.ZERO
const SIZE := Vector2(110, 110)
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(542, 321), Vector2(-541, 311), Vector2(551, -298),
    Vector2(-554, -301), Vector2(518, 441), Vector2(-517, 442),
    Vector2(496, 188), Vector2(-498, 194), Vector2(512, -193), Vector2(-532, -186),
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
    return Rect2(base + Vector2(-49, -18), Vector2(98, 22))
