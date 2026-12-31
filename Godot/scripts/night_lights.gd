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

func set_lights(points: Array, value: float) -> void:
    lights = points
    strength = clampf(value, 0.0, 1.0)
    visible = strength > 0.001
    queue_redraw()

func _draw() -> void:
    if strength <= 0.001:
        return
    for raw in lights:
        var l: Dictionary = raw
        var c: Color = l["color"]
        var a := c.a * strength
        var pos: Vector2 = l["pos"]
        match String(l.get("shape", "glow")):
            "pool":
                # Light thrown on the ground: a flattened ellipse.
                var s: Vector2 = l["size"]
                draw_texture_rect(_pool, Rect2(pos - s * 0.5, s), false, Color(c.r * a, c.g * a, c.b * a, 1.0))
            "halo":
                # Haze around lit glass or neon. The panes themselves are part
                # of the building's picture (scripts/facility_night.gd).
                var s: Vector2 = l["size"]
                draw_texture_rect(_glow, Rect2(pos - s * 0.5, s), false, Color(c.r * a, c.g * a, c.b * a, 1.0))
            _:
                var r := float(l.get("radius", 24.0))
                draw_texture_rect(_glow, Rect2(pos - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.r * a, c.g * a, c.b * a, 1.0))
