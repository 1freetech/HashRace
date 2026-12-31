extends RefCounted

# HQ City's buildings after dark. Every building has its own lit picture: the
# rooms behind its glass, signs, neon and the light on its walls, painted by
# tools/generate_facility_night_sheet.py. Which rooms are lit changes a few
# times a night, so the pictures are put together once per change on a single
# atlas and each building then costs one draw call.

const Data = preload("res://scripts/facility_night_data.gd")
const Sheet = preload("res://scripts/facility_building_sheet.gd")
const NIGHT_SHEET: Texture2D = preload("res://art/buildings/facility_night_sheet.png")
const SLOTS := 6
## Rooms that keep working at night whatever the building's opening hours.
const ALL_NIGHT := ["servers", "cleanroom", "racks", "tanks", "skylight"]

var texture: ImageTexture
var rebuilds := 0
var _source: Image
var _cells := {}  # entity index -> cell on the atlas
var _frames := {}  # entity index -> frame on the night sheet
var _lit := {}  # entity index -> [[kind, Rect2i], ...]
var _signature := ""

## Night sheet frame: the nine facility frames, then the rival HQ variants.
static func frame_of(entity: Dictionary) -> int:
    var frame := Sheet.frame_for(entity)
    if frame == Sheet.FRAME_RIVAL_HQ and Sheet.rival_variant_texture() != null:
        var variant := Sheet.rival_variant(entity)
        if variant > 0:
            return Sheet.COLUMNS * Sheet.ROWS + variant - 1
    return frame

static func door_x(frame: int) -> float:
    var facilities := Sheet.COLUMNS * Sheet.ROWS
    return float(Sheet.DOOR_X[frame]) if frame < facilities else float(Sheet.RIVAL_VARIANT_DOOR_X[frame - facilities])

static func span(frame: int) -> Vector2:
    var facilities := Sheet.COLUMNS * Sheet.ROWS
    return Sheet.content_span(frame) if frame < facilities else Sheet.RIVAL_VARIANT_SPAN[frame - facilities]

## Rival HQs paint these bands in their company colour.
static func rival_bands(frame: int) -> Array:
    var facilities := Sheet.COLUMNS * Sheet.ROWS
    if frame == Sheet.FRAME_RIVAL_HQ:
        return Sheet.RIVAL_ACCENT
    return Sheet.RIVAL_VARIANT_ACCENT[frame - facilities] if frame >= facilities else []

## buildings: [{idx, frame, share, seed, racks}]. share is how many rooms are
## lit, racks whether the machines in the building are hashing.
func rebuild(buildings: Array, period: int) -> void:
    var signature := "%d|%s" % [period, str(buildings)]
    if signature == _signature:
        return
    _signature = signature
    rebuilds += 1
    _cells.clear()
    _frames.clear()
    _lit.clear()
    if buildings.is_empty():
        return
    if _source == null:
        _source = NIGHT_SHEET.get_image()
        if _source != null and _source.get_format() != Image.FORMAT_RGBA8:
            _source.convert(Image.FORMAT_RGBA8)
    var size := Sheet.FRAME_SIZE
    var rows := ceili(float(buildings.size()) / float(SLOTS))
    var atlas := Image.create(size.x * SLOTS, size.y * rows, false, Image.FORMAT_RGBA8)
    for i in range(buildings.size()):
        var b: Dictionary = buildings[i]
        var idx := int(b["idx"])
        var frame := int(b["frame"])
        @warning_ignore("integer_division")
        var cell := Vector2i(i % SLOTS, i / SLOTS) * size
        _cells[idx] = Rect2(Vector2(cell), Vector2(size))
        _frames[idx] = frame
        if _source != null:
            @warning_ignore("integer_division")
            var from := Vector2i(frame % Sheet.COLUMNS, frame / Sheet.COLUMNS) * size
            atlas.blit_rect(_source, Rect2i(from, size), cell)
        var lit: Array = []
        var panes: Array = Data.PANES[frame]
        for p in range(panes.size()):
            var kind := String(panes[p][0])
            var rect: Rect2i = panes[p][1]
            var share := float(b["share"])
            if kind in ALL_NIGHT:
                share = 0.92 if kind != "racks" or bool(b["racks"]) else 0.0
            if float(absi(hash(Vector3i(int(b["seed"]), p, period))) % 100) / 100.0 < share:
                lit.append(panes[p])
            else:
                atlas.fill_rect(Rect2i(cell + rect.position, rect.size), Color(0, 0, 0, 0))
        _lit[idx] = lit
    if texture != null and texture.get_size() == Vector2(atlas.get_size()):
        texture.update(atlas)
    else:
        texture = ImageTexture.create_from_image(atlas)

func has(idx: int) -> bool:
    return texture != null and _cells.has(idx)

func lit_panes(idx: int) -> int:
    return (_lit.get(idx, []) as Array).size()

func draw(canvas: CanvasItem, idx: int, dest: Rect2, color: Color) -> void:
    if has(idx):
        canvas.draw_texture_rect_region(texture, dest, _cells[idx], color)

## The soft light around this building's glass, neon and lamps, for
## night_lights.gd. Neighbouring lit rooms of one kind share one glow.
func glows(idx: int, dest: Rect2, accent: Color) -> Array:
    var out: Array = []
    if not _cells.has(idx):
        return out
    var frame := int(_frames[idx])
    var unit := dest.size / Vector2(Sheet.FRAME_SIZE)
    var run := Rect2i()
    var run_kind := ""
    for raw in (_lit[idx] as Array) + [["", Rect2i()]]:
        var kind := String(raw[0])
        var rect: Rect2i = raw[1]
        if kind == run_kind and rect.position.y == run.position.y and rect.position.x - run.end.x <= 3:
            run = run.merge(rect)
            continue
        if run_kind != "":
            var c: Color = Data.GLOW[run_kind]
            out.append({"shape": "halo", "pos": dest.position + Vector2(run.get_center()) * unit, "size": Vector2(run.size) * unit * 1.25 + Vector2(40.0, 40.0),
                "color": Color(c.r, c.g, c.b, 0.22), "kind": "window"})
        run = rect
        run_kind = kind
    var bands: Array = Data.NEON[frame]
    for band in bands:
        out.append(_band_glow(dest, unit, band[0], band[1]))
    for rect in rival_bands(frame):
        if (rect as Rect2).size.x > 20.0:
            out.append(_band_glow(dest, unit, rect, accent))
    for lamp in Data.LAMPS[frame]:
        var c: Color = lamp[1]
        out.append({"shape": "glow", "pos": dest.position + (lamp[0] as Vector2) * unit + Vector2(0.0, unit.y * 0.5), "radius": 11.0, "color": Color(c.r, c.g, c.b, 0.85), "kind": "mast"})
    return out

func _band_glow(dest: Rect2, unit: Vector2, rect: Rect2, c: Color) -> Dictionary:
    return {"shape": "halo", "pos": dest.position + rect.get_center() * unit, "size": rect.size * unit + Vector2(30.0, 40.0), "color": Color(c.r, c.g, c.b, 0.34), "kind": "neon"}
