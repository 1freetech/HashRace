extends RefCounted
class_name HashRaceDefaultPlayerSpriteSheet

const SHEET_PATH := "res://art/characters/default_player_sheet.png"
const SHEET_SIZE := Vector2i(1536, 1024)
const FRAME_SIZE := Vector2i(160, 240)
const FOOT_ANCHOR := Vector2i(80, 232)
const WALK_FRAME_COUNT := 4
const EFFECTIVE_FRAME_COUNT := 20
const WALK_FPS := 8.0
const SHEET_SHA256 := "2a05fdf8fac364b48ae4c0ca5a0a5573a0439a42c7d2c01e372986f5cfdcd211"

# Keep the exact approved 32-pose source binary from current main. Runtime uses
# the last visually proven five poses per direction (one idle + four alternating-leg walk poses) at 8 FPS.
const FRAME_REGIONS := {
    "down": [Rect2i(58,41,125,216), Rect2i(250,40,125,219), Rect2i(434,41,125,217), Rect2i(618,40,124,218), Rect2i(803,41,124,217), Rect2i(983,40,125,218), Rect2i(1167,40,124,219), Rect2i(1354,40,124,218)],
    "left": [Rect2i(60,273,131,221), Rect2i(251,273,128,221), Rect2i(436,273,131,221), Rect2i(618,273,135,221), Rect2i(803,274,131,221), Rect2i(988,273,130,221), Rect2i(1170,274,133,220), Rect2i(1354,274,128,220)],
    "right": [Rect2i(54,511,132,225), Rect2i(246,511,133,225), Rect2i(432,511,133,225), Rect2i(614,511,133,225), Rect2i(802,511,134,225), Rect2i(985,511,137,225), Rect2i(1161,511,142,225), Rect2i(1355,511,133,225)],
    "up": [Rect2i(56,745,131,222), Rect2i(245,745,130,225), Rect2i(431,745,128,225), Rect2i(614,745,130,225), Rect2i(798,745,129,225), Rect2i(979,745,131,225), Rect2i(1163,745,133,225), Rect2i(1354,745,130,222)],
}
# v0.193 walk cycle: stride, pass, stride, pass, chosen per facing from the
# seven authored walking poses (the sheet is not a clean numeric cycle).
# Facing down/up the two strides lift opposite feet (down: 1 left, 2 right;
# up: 1 right, 3 left). The side rows always lead with the same leg, so the
# two widest strides alternate with the two passing poses, giving two steps
# per 72 px cycle instead of the old 1-3-5-7 order (one stride, then the
# passing pose twice in a row). tools/generate_character_variants.py bakes
# the same order, with the idle head on every walk pose, into the runtime art.
const WALK_SOURCE_ORDER := {
    "down": [1, 3, 2, 4],
    "left": [2, 3, 5, 4],
    "right": [5, 2, 6, 4],
    "up": [1, 4, 3, 5],
}

## Source pose (0 = idle) of runtime frame 0..4 for a facing.
static func source_index(facing: String, frame: int) -> int:
    var safe_facing := facing if WALK_SOURCE_ORDER.has(facing) else "down"
    var f := clampi(frame, 0, WALK_FRAME_COUNT)
    return 0 if f == 0 else int(WALK_SOURCE_ORDER[safe_facing][f - 1])

static func load_texture() -> Texture2D:
    # Runtime only accepts Godot's imported project resource. Do not fall back
    # to filesystem Image.load(): that path is not guaranteed in exported games.
    if not ResourceLoader.exists(SHEET_PATH):
        return null
    var imported := load(SHEET_PATH) as Texture2D
    if imported == null or Vector2i(imported.get_size()) != SHEET_SIZE:
        return null
    return imported

static func build_customized_texture(skin: Color, suit: Color, scouter: Color) -> Texture2D:
    var source_texture := load_texture()
    if source_texture == null:
        return null
    var image := source_texture.get_image()
    if image == null or image.is_empty() or image.get_size() != SHEET_SIZE:
        return null

    # Work only inside the 32 exact source regions. This keeps transparent
    # spacing and every pixel outside a character crop visually untouched. The
    # runtime uses the five visually proven poses per direction, so those 20 regions need
    # a derived palette texture.
    for facing in ["down", "left", "right", "up"]:
        var regions: Array = FRAME_REGIONS[facing]
        for frame in range(WALK_FRAME_COUNT + 1):
            var region: Rect2i = regions[source_index(facing, frame)]
            for y in range(region.position.y, region.end.y):
                for x in range(region.position.x, region.end.x):
                    var pixel := image.get_pixel(x, y)
                    if pixel.a < 0.55:
                        continue
                    var local_y := y - region.position.y
                    if _is_scouter_pixel(pixel, local_y, region.size.y):
                        image.set_pixel(x, y, _retint(pixel, scouter, 0.82))
                    elif _is_suit_pixel(pixel):
                        image.set_pixel(x, y, _retint(pixel, suit, 0.88))
                    elif _is_skin_pixel(pixel, local_y, region.size.y):
                        image.set_pixel(x, y, _retint(pixel, skin, 0.48))
    return ImageTexture.create_from_image(image)

static func _is_suit_pixel(pixel: Color) -> bool:
    return pixel.h >= 0.025 and pixel.h <= 0.115 and pixel.s >= 0.78 and pixel.v >= 0.48

static func _is_skin_pixel(pixel: Color, local_y: int, frame_height: int) -> bool:
    return local_y < int(float(frame_height) * 0.48) \
        and pixel.h >= 0.025 and pixel.h <= 0.115 \
        and pixel.s >= 0.34 and pixel.s < 0.78 \
        and pixel.v >= 0.20 and pixel.v <= 0.78

static func _is_scouter_pixel(pixel: Color, local_y: int, frame_height: int) -> bool:
    return local_y < int(float(frame_height) * 0.48) \
        and pixel.h >= 0.22 and pixel.h <= 0.48 \
        and pixel.s >= 0.45 and pixel.v >= 0.28

static func _retint(source: Color, target: Color, reference_value: float) -> Color:
    var shade := clampf(source.v / reference_value, 0.28, 1.22)
    var value := clampf(target.v * shade, 0.0, 1.0)
    return Color.from_hsv(target.h, target.s, value, source.a)

static func build_frames() -> SpriteFrames:
    return build_frames_from_texture(load_texture())

static func build_customized_frames(skin: Color, suit: Color, scouter: Color) -> SpriteFrames:
    return build_frames_from_texture(build_customized_texture(skin, suit, scouter))

static func build_frames_from_texture(texture: Texture2D) -> SpriteFrames:
    if texture == null:
        return null
    var frames := SpriteFrames.new()
    if frames.has_animation(&"default"):
        frames.remove_animation(&"default")
    for facing in ["down", "left", "right", "up"]:
        var regions: Array = FRAME_REGIONS[facing]
        _add_animation(frames, StringName("idle_" + facing), texture, [regions[0]], 1.0, true)
        var walk_regions: Array = []
        for source_index in WALK_SOURCE_ORDER[facing]:
            walk_regions.append(regions[int(source_index)])
        _add_animation(frames, StringName("walk_" + facing), texture, walk_regions, WALK_FPS, true)
    return frames

static func frame_region(facing: String, frame: int) -> Rect2i:
    var safe_facing := facing if FRAME_REGIONS.has(facing) else "down"
    var regions: Array = FRAME_REGIONS[safe_facing]
    return regions[source_index(safe_facing, frame)]

static func walk_frame(moving: bool, step_phase: float) -> int:
    if not moving:
        return 0
    return 1 + mini(int(floor(fposmod(step_phase, TAU) / TAU * WALK_FRAME_COUNT)), WALK_FRAME_COUNT - 1)

# Horizontal body anchor of one source crop, in crop pixels. Crops are sized to
# their silhouette, so a bounding-box centre drifts with the hair and the
# swinging limbs. The neck band (38%-46% of the crop height, between the head
# and the shoulders) is the one part no arm or leg swings through, so the live
# world centres each pose on it: head and neck stay within half a screen pixel
# across every walk frame in all four directions. (v0.189 used a 45%-80% torso
# band, which the swinging arms pulled sideways, so the head wobbled ~4 px.)
static var _body_anchor_cache: Dictionary = {}

static func body_anchor_x(region: Rect2i) -> float:
    if _body_anchor_cache.has(region):
        return float(_body_anchor_cache[region])
    var fallback := float(region.size.x) * 0.5
    var texture := load_texture()
    if texture == null:
        return fallback
    var image := texture.get_image()
    if image == null or image.is_empty():
        return fallback
    if image.is_compressed():
        image.decompress()
    var total := 0.0
    var count := 0
    var y0 := region.position.y + int(float(region.size.y) * 0.38)
    var y1 := region.position.y + int(float(region.size.y) * 0.46)
    for y in range(y0, y1):
        for x in range(region.position.x, region.end.x):
            if image.get_pixel(x, y).a > 0.55:
                total += float(x - region.position.x)
                count += 1
    var anchor := fallback if count == 0 else roundf(total / float(count))
    _body_anchor_cache[region] = anchor
    return anchor

static func frame_offset(region: Rect2i) -> Vector2:
    return Vector2(floor((FRAME_SIZE.x - region.size.x) * 0.5), FOOT_ANCHOR.y - region.size.y)

static func debug_ready() -> bool:
    var texture := load_texture()
    return texture != null and Vector2i(texture.get_size()) == SHEET_SIZE \
        and FRAME_REGIONS.size() == 4 and FRAME_REGIONS["down"].size() == 8 \
        and (WALK_FRAME_COUNT + 1) * FRAME_REGIONS.size() == EFFECTIVE_FRAME_COUNT \
        and WALK_SOURCE_ORDER.size() == 4 \
        and WALK_SOURCE_ORDER["left"].size() == WALK_FRAME_COUNT \
        and WALK_SOURCE_ORDER["right"].size() == WALK_FRAME_COUNT

static func _add_animation(frames: SpriteFrames, name: StringName, texture: Texture2D, regions: Array, fps: float, loop: bool) -> void:
    frames.add_animation(name)
    frames.set_animation_speed(name, fps)
    frames.set_animation_loop(name, loop)
    for region in regions:
        var atlas := AtlasTexture.new()
        atlas.atlas = texture
        atlas.region = region
        atlas.margin = Rect2(frame_offset(region), Vector2(FRAME_SIZE - region.size))
        atlas.filter_clip = true
        frames.add_frame(name, atlas)
