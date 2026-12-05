extends RefCounted
## One-view assets from Matthan's original six-sprite pack. These are alternate
## designs of existing simulated equipment, not additional generators or pads.

const FILES := {
    "dry_cooler": "cooling_container.png",
    "kva_transformer": "kva_transformer_alt.png",
    "methane_generator": "methane_rig.png",
}
const ART_DIR := "res://art/energy/owner_modules/"
static var _frames: Dictionary = {}

static func frame(item_id: String) -> Texture2D:
    if _frames.has(item_id):
        return _frames[item_id]
    if not FILES.has(item_id):
        return null
    var resource := ART_DIR + String(FILES[item_id])
    if not ResourceLoader.exists(resource, "Texture2D"):
        return null
    var source := load(resource) as Texture2D
    if source == null:
        return null
    var visible := source.get_image().get_used_rect()
    if visible.size.x <= 0 or visible.size.y <= 0:
        return null
    var cropped := AtlasTexture.new()
    cropped.atlas = source
    cropped.region = Rect2(visible)
    cropped.filter_clip = true
    _frames[item_id] = cropped
    return cropped

static func destination(frame_texture: Texture2D, standard: Rect2, foot: Rect2) -> Rect2:
    var pixels := frame_texture.get_size()
    var limit := Vector2(minf(standard.size.x, foot.size.x), standard.size.y)
    var ratio := minf(limit.x / pixels.x, limit.y / pixels.y)
    var size := (pixels * ratio).floor()
    return Rect2(Vector2(foot.get_center().x - size.x * 0.5, foot.end.y - size.y - 1.0).round(), size)
