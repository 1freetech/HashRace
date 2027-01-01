extends Node2D

# The floor of one region map: its painted ground (region_ground.gd) and living
# water (shaders/region_water.gdshader) in the harbour, the lakes and the
# rivers, under everything that stands. Collision still comes from the layout's
# "water" rects; this only decides how they look.
#
# The waves move in steps, FPS times a second. Each step the water in sight is
# painted once on a small canvas, one pixel per texel, with the ground round it.
# Every frame in between only shows that picture, and the ground is not drawn a
# second time under it, so a frame costs about what it did with still water.
#
# A layout can say how its water moves:
#   "water_flow": the current of each water rect in world px a second (one
#                 Vector2 for all, or an Array in step with "water")
#   "water_sea":  0 a sheltered lake to 1 open sea
#   "water_bank": the colour of its natural banks

const SHADER := preload("res://shaders/region_water.gdshader")
const WHITE_WATER := preload("res://shaders/white_water.gdshader")
const WaterNoise = preload("res://scripts/water_noise.gd")
const Scenery = preload("res://scripts/region_scenery.gd")

const TEXEL := 2.0
const FPS := 6.0
## The clock starts over after this many seconds, before the numbers in the
## shader grow too large to be exact.
const CLOCK_SPAN := 3600.0
## The canvas reaches this far past the screen, so that walking does not need a
## new picture every frame.
const AHEAD := 64.0
## Ground kept on the canvas round each part that shows, for the sprite filter
## to look at along the edge.
const EDGE := 8.0
## The widest blur is a mip level whose texel is this many world px.
const COARSEST := 64.0
## Room round the water for its bank, in world px.
const MARGIN := 24.0
const WATER := Color(1.0, 0.0, 1.0)
const BUILT := Color(1.0, 1.0, 0.0)

## Everything built that can stand in or beside water. A road counts where it
## crosses, so that the land beside it stays land.
static func built_rects(layout: Dictionary) -> Array:
    var out: Array = []
    for item in layout.get("pavement", []):
        out.append((item as Dictionary)["rect"])
    for key in ["gravel", "plazas", "bridges"]:
        for item in layout.get(key, []):
            out.append(item)
    for q in layout.get("quay", []):
        out.append(q)
        if quay_faces_viewer(layout, q):
            out.append(quay_face(q))
    for item in layout.get("roads", []):
        var road: Rect2 = ((item as Dictionary)["rect"] as Rect2).grow(Scenery.WALK_W)
        for w in layout.get("water", []):
            if road.intersects(w):
                out.append(road.intersection(w))
    for d in layout.get("decor", []):
        if String((d as Dictionary)["kind"]) == "dam":
            out.append((d as Dictionary)["rect"])
    return out

## A quay with its water to the south shows the face of its wall.
static func quay_faces_viewer(layout: Dictionary, quay: Rect2) -> bool:
    for w in layout.get("water", []):
        if (w as Rect2).intersects(Rect2(quay.position.x, quay.end.y + 1.0, quay.size.x, 2.0)):
            return true
    return false

static func quay_face(quay: Rect2) -> Rect2:
    return Rect2(quay.position.x, quay.end.y, quay.size.x, Scenery.QUAY_FACE)

## Water rects that touch make one body: [{"rects": Array, "bounds": Rect2,
## "flow": Vector2}].
static func bodies(layout: Dictionary) -> Array:
    var out: Array = []
    var water: Array = layout.get("water", [])
    var flow: Variant = layout.get("water_flow", Vector2.ZERO)
    for i in range(water.size()):
        var rect: Rect2 = water[i]
        var body := {"rects": [rect], "bounds": rect, "flow": (flow as Array)[i] if flow is Array else flow}
        for k in range(out.size() - 1, -1, -1):
            var other: Dictionary = out[k]
            if other["flow"] != body["flow"] or not (other["bounds"] as Rect2).intersects(rect.grow(1.0)):
                continue
            for r in other["rects"]:
                if (r as Rect2).intersects(rect.grow(1.0)):
                    body["rects"] = (other["rects"] as Array) + (body["rects"] as Array)
                    body["bounds"] = (other["bounds"] as Rect2).merge(body["bounds"])
                    out.remove_at(k)
                    break
        out.append(body)
    return out

## The shore picture of one body over area (colours: see the shader). Water
## that reaches the edge of the map goes on past it.
static func shore_image(body: Dictionary, built: Array, area: Rect2, map_rect: Rect2) -> Image:
    var image := Image.create_empty(int(area.size.x / TEXEL), int(area.size.y / TEXEL), false, Image.FORMAT_RGB8)
    for raw in body["rects"]:
        var r: Rect2 = raw
        _fill(image, area, r.grow_individual(
            COARSEST * 2.0 if r.position.x <= map_rect.position.x else 0.0, COARSEST * 2.0 if r.position.y <= map_rect.position.y else 0.0,
            COARSEST * 2.0 if r.end.x >= map_rect.end.x else 0.0, COARSEST * 2.0 if r.end.y >= map_rect.end.y else 0.0), WATER)
    for r in built:
        if (r as Rect2).intersects(area):
            _fill(image, area, r, BUILT)
    image.generate_mipmaps()
    return image

static func _fill(image: Image, area: Rect2, rect: Rect2, color: Color) -> void:
    var from := ((rect.position - area.position) / TEXEL).floor()
    var to := ((rect.end - area.position) / TEXEL).ceil()
    image.fill_rect(Rect2i(Vector2i(from), Vector2i(to - from)), color)

var ground: Texture2D
var ground_rect := Rect2()
## The parts of the map that show plain ground, and those that show the canvas
## (one rectangle for each body of water, with its banks).
var dry: Array = []
var wet: Array = []
var paints: Array = []
var canvas: SubViewport
## What the canvas shows of the map, and the size of the view it was cut for.
var window := Rect2()
var window_view := Vector2.ZERO
var step := -1

## live: the water moves, seen through the viewport's camera; otherwise it is
## drawn directly, for a still picture.
func setup(picture: Texture2D, map_rect: Rect2, layout: Dictionary, live: bool = true) -> void:
    ground = picture
    ground_rect = map_rect
    dry = [map_rect]
    if DisplayServer.get_name() == "headless" or layout.get("water", []).is_empty():
        return
    var home: Node = self
    if live:
        canvas = SubViewport.new()
        canvas.name = "WaterCanvas"
        canvas.disable_3d = true
        canvas.gui_disable_input = true
        canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
        canvas.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
        add_child(canvas)
        home = canvas
    var built := built_rects(layout)
    for body in bodies(layout):
        var bounds: Rect2 = body["bounds"]
        var seen := bounds.grow(MARGIN).intersection(map_rect)
        if seen.size.x < TEXEL or seen.size.y < TEXEL:
            continue
        # Whole texels at every mip level, so the blurs stay in place.
        var area := Rect2((seen.position / COARSEST).floor() * COARSEST, Vector2.ZERO)
        area.end = (seen.end / COARSEST).ceil() * COARSEST
        var paint := ShaderMaterial.new()
        paint.shader = SHADER
        var shore := {"shore_map": ImageTexture.create_from_image(shore_image(body, built, area, map_rect)),
            "origin": area.position, "extent": area.size, "flow": body["flow"]}
        for key: String in shore:
            paint.set_shader_parameter(key, shore[key])
        paint.set_shader_parameter("sea", float(layout.get("water_sea", 0.0)))
        paint.set_shader_parameter("bank", layout.get("water_bank", Color("7a7050")))
        if live:
            _add_ground(seen.grow(EDGE).intersection(map_rect))
        _add_sheet(home, seen, paint)
        for d in layout.get("decor", []):
            var decor: Dictionary = d
            if String(decor["kind"]) == "dam" and (decor["rect"] as Rect2).grow(30.0).intersects(bounds) and body["flow"] != Vector2.ZERO:
                var spill := spill_of(decor, body)
                var foam := ShaderMaterial.new()
                foam.shader = WHITE_WATER
                foam.set_shader_parameter("spill", Vector4(spill.position.x, spill.position.y, spill.size.x, spill.size.y))
                for key: String in shore:
                    foam.set_shader_parameter(key, shore[key])
                _add_sheet(home, spill, foam)
        if live:
            wet.append(seen)
            dry = without(dry, seen)

## What is left of rects once hole is cut out of them.
static func without(rects: Array, hole: Rect2) -> Array:
    var out: Array = []
    for raw in rects:
        var r: Rect2 = raw
        var cut := r.intersection(hole)
        if not cut.has_area():
            out.append(r)
            continue
        for part: Rect2 in [Rect2(r.position, Vector2(r.size.x, cut.position.y - r.position.y)),
                Rect2(Vector2(r.position.x, cut.end.y), Vector2(r.size.x, r.end.y - cut.end.y)),
                Rect2(Vector2(r.position.x, cut.position.y), Vector2(cut.position.x - r.position.x, cut.size.y)),
                Rect2(Vector2(cut.end.x, cut.position.y), Vector2(r.end.x - cut.end.x, cut.size.y))]:
            if part.has_area():
                out.append(part)
    return out

## The painted ground of one part of the map, on the canvas under its water.
func _add_ground(part: Rect2) -> void:
    var pixel := ground.get_size() / ground_rect.size
    var under := Sprite2D.new()
    under.texture = ground
    under.centered = false
    under.region_enabled = true
    under.region_rect = Rect2((part.position - ground_rect.position) * pixel, part.size * pixel)
    under.position = part.position
    under.scale = Vector2.ONE / pixel
    # Pixel for pixel: the HD sprite filter works on the way to the screen.
    under.material = CanvasItemMaterial.new()
    canvas.add_child(under)

func _add_sheet(home: Node, area: Rect2, paint: ShaderMaterial) -> void:
    var sheet := Polygon2D.new()
    sheet.polygon = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
    paint.set_shader_parameter("water_noise", WaterNoise.picture())
    sheet.material = paint
    home.add_child(sheet)
    paints.append(paint)

func _process(_delta: float) -> void:
    if canvas == null:
        return
    var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
    var in_sight := _wet_within(view.grow(EDGE))
    if not in_sight.has_area():
        return
    var now := int(float(Time.get_ticks_msec()) / 1000.0 * FPS)
    var moved := not window.encloses(in_sight) or not view.size.is_equal_approx(window_view)
    if now == step and not moved:
        return
    step = now
    if moved:
        # Only the water in sight and a little more, in steps of 32 pixels so
        # that the canvas seldom changes size.
        var part := _wet_within(view.grow(AHEAD))
        canvas.size = Vector2i((part.size / TEXEL / 32.0).ceil() * 32.0) + Vector2i(32, 32)
        window = Rect2((part.position / TEXEL).floor() * TEXEL, Vector2(canvas.size) * TEXEL)
        window_view = view.size
        canvas.canvas_transform = Transform2D(0.0, Vector2.ONE / TEXEL, 0.0, -window.position / TEXEL)
        queue_redraw()
    for paint: ShaderMaterial in paints:
        paint.set_shader_parameter("clock", fmod(float(step) / FPS, CLOCK_SPAN))
    canvas.render_target_update_mode = SubViewport.UPDATE_ONCE

## The box round every wet part inside area, with its edge.
func _wet_within(area: Rect2) -> Rect2:
    var out := Rect2()
    for raw: Rect2 in wet:
        var part := raw.grow(EDGE).intersection(area)
        if part.has_area():
            out = out.merge(part) if out.has_area() else part
    return out

func _draw() -> void:
    if ground == null:
        return
    var pixel := ground.get_size() / ground_rect.size
    for part: Rect2 in dry:
        draw_texture_rect_region(ground, part, Rect2((part.position - ground_rect.position) * pixel, part.size * pixel))
    for raw: Rect2 in wet:
        var part := raw.intersection(window)
        if part.has_area():
            draw_texture_rect_region(canvas.get_texture(), part, Rect2((part.position - window.position) / TEXEL, part.size / TEXEL))

## Where the white water below a dam runs.
static func spill_of(dam: Dictionary, body: Dictionary) -> Rect2:
    var wall: Rect2 = dam["rect"]
    var flow: Vector2 = body["flow"]
    var reach := 300.0
    var river: Rect2 = body["bounds"]
    var x := wall.position.x - reach if flow.x < 0.0 else wall.end.x
    var top := maxf(wall.position.y, river.position.y)
    return Rect2(x, top, reach, minf(wall.end.y, river.end.y) - top)
