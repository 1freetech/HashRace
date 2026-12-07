extends RefCounted
## Dedicated campus pad art for the buyable Nuclear SMR Campus.
## Hand-drawn from scratch by tools/draw_energy_modules.py (four facings,
## shared ground line at y=122 of each 128 px cell).

const ITEM_ID := "nuclear_smr"
const ATLAS_PATH := "res://art/energy/nuclear_smr_atlas.png"
const CELL_SIZE := Vector2i(128, 128)
const FACINGS := ["UP", "DOWN", "LEFT", "RIGHT"]
# 65 MW reads as the largest single generation block on the campus.
const SIZE := Vector2(160, 160)
# Unused by placement (see _find_spread_energy_pad) but kept for the shared art API.
const PAD_OFFSETS: Array[Vector2] = [
    Vector2(0, 360), Vector2(-420, 260), Vector2(420, 260),
    Vector2(-440, -260), Vector2(440, -260), Vector2(0, -380),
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
    return Rect2(base - SIZE * Vector2(0.5, 0.96), SIZE)

static func ground(base: Vector2) -> Rect2:
    # Shared reactor skid across all four rotations.
    return Rect2(base + Vector2(-70, -20), Vector2(140, 21))
