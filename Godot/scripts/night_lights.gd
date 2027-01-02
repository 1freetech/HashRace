extends Node2D
class_name HashRaceNightLights

# Electric light after dark. The world hands this node a list of light points
# (street lamp heads, the haze around lit windows and neon, status LEDs) and a
# strength between 0 (day) and 1 (night). Each point is drawn as an additive,
# unshaded glow: unshaded keeps it out of the day/night CanvasModulate, so a
# lamp stays bright while the map around it darkens.

var lights: Array = []
var strength := 0.0
var _glow: Texture2D
var _pool: Texture2D
var _beam: Texture2D

func _ready() -> void:
    name = "NightLights"
    z_index = 50
    # Light is soft: the world's pixel filter would show as stripes in it.
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    var mat := CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    material = mat
    _glow = _radial(Color(1, 1, 1, 1), 0.0)
    _pool = _radial(Color(1, 1, 1, 0.55), 0.15)
    _beam = _cone()

static func _radial(center: Color, hold: float) -> Texture2D:
    var g := Gradient.new()
    g.set_color(0, center)
    g.set_offset(0, hold)
    g.set_color(1, Color(center.r, center.g, center.b, 0.0))
    # Fades like light does: fast at first, then so gently that no edge shows.
    for stop in [[0.16, 0.66], [0.32, 0.38], [0.50, 0.18], [0.70, 0.06], [0.86, 0.015]]:
        g.add_point(hold + (1.0 - hold) * float(stop[0]), Color(center.r, center.g, center.b, center.a * float(stop[1])))
    var tex := GradientTexture2D.new()
    tex.gradient = g
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    tex.width = 64
    tex.height = 64
    return tex

## A beam that leaves the left edge as a point and widens to the right: strong
## along its middle and at its lamp, gone at its sides and its far end.
static func _cone() -> Texture2D:
    const SIZE := Vector2i(96, 48)
    var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
    for y in range(SIZE.y):
        for x in range(SIZE.x):
            var far := (float(x) + 0.5) / float(SIZE.x)
            var side := absf((float(y) + 0.5) / float(SIZE.y) * 2.0 - 1.0) / (0.06 + 0.94 * far)
            var a := pow(maxf(0.0, 1.0 - side), 1.4) * pow(1.0 - far, 1.3)
            image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
    return ImageTexture.create_from_image(image)

func set_lights(points: Array, value: float) -> void:
    lights = points
    strength = clampf(value, 0.0, 1.0)
    visible = strength > 0.001
    queue_redraw()

func _draw() -> void:
    if strength <= 0.001:
        return
    # One texture after the other, so that they go to the screen in three
    # batches. Light adds up the same in any order.
    var glows: Array = []
    var beams: Array = []
    for raw in lights:
        var l: Dictionary = raw
        var c: Color = l["color"]
        var a := c.a * strength
        if a <= 0.0:
            continue
        var tint := Color(c.r * a, c.g * a, c.b * a, 1.0)
        match String(l.get("shape", "glow")):
            "pool":
                # Light thrown on the ground: a flattened ellipse.
                var s: Vector2 = l["size"]
                draw_texture_rect(_pool, Rect2(Vector2(l["pos"]) - s * 0.5, s), false, tint)
            "beam":
                beams.append([l, tint])
            "halo":
                # Haze around lit glass or neon. The panes themselves are part
                # of the building's picture (scripts/facility_night.gd).
                var s: Vector2 = l["size"]
                glows.append([Rect2(Vector2(l["pos"]) - s * 0.5, s), tint])
            _:
                var r := float(l.get("radius", 24.0))
                glows.append([Rect2(Vector2(l["pos"]) - Vector2(r, r), Vector2(r, r) * 2.0), tint])
    for g: Array in glows:
        draw_texture_rect(_glow, g[0], false, g[1])
    for b: Array in beams:
        # Head lamps, flood lights and the lighthouse.
        var s: Vector2 = b[0]["size"]
        draw_set_transform(b[0]["pos"], float(b[0]["angle"]))
        draw_texture_rect(_beam, Rect2(Vector2(0.0, -s.y * 0.5), s), false, b[1])
    draw_set_transform(Vector2.ZERO)
