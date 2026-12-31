extends "res://scripts/world_v158.gd"

# Hash Race v0.159: promote the previously unused cable-tray cell from the
# electrical distribution source sheet into a real stationary live-world PNG.
# The live layer now also replaces v0.158's procedural facility bodies with an
# authored 3x3 pixel building sheet while preserving the numbered inheritance.
const V159_CABLE_TRAY_REVISION := 2
const V159_CABLE_TRAY_PATH := "res://art/electrical/cable_tray.png"
const V159_CABLE_TRAY_SHA256 := "e9cdcb9d3254793f8c299b75526441a90401eb30051ed67d8408048e1d8f9a96"
const FacilityBuildingSheet = preload("res://scripts/facility_building_sheet.gd")
const V166_FACILITY_SHEET: Texture2D = preload("res://art/buildings/facility_buildings_sheet.svg")
const V166_SPRITE_BUILDING_REVISION := 1
var v159_cable_tray_texture: Texture2D

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    v159_cable_tray_texture = _v128_load_texture(V159_CABLE_TRAY_PATH)
    super._ready()
    set_meta("hashrace_v159_cable_tray_live", v159_cable_tray_texture != null)
    set_meta("hashrace_v159_cable_tray_ground_footprint", Rect2(-47.0, -7.0, 94.0, 14.0))
    set_meta("hashrace_v166_sprite_buildings", debug_v166_sprite_buildings_ready())
    queue_redraw()

func _v115_draw_live_site(origin: Vector2) -> void:
    super._v115_draw_live_site(origin)
    # Runtime proof from the first v0.159 head showed the tray directly beneath
    # an NPC. Keep the static sprite, but move it onto clear grass below the
    # distribution side so no character stands on the asset or its footprint.
    _v159_draw_cable_tray(origin + Vector2(20.0, 220.0))

func _v159_draw_cable_tray(center: Vector2) -> void:
    if v159_cable_tray_texture == null:
        return
    var size_value := Vector2(96.0, 96.0)
    var dest := Rect2(center - size_value * Vector2(0.5, 0.82), size_value)
    draw_ellipse_shadow(center + Vector2(0.0, 4.0), 45.0, 7.0)
    draw_texture_rect(v159_cable_tray_texture, dest, false)

# Replace the inherited rectangle/vent/door drawing with authored sprite frames.
# Entity positions, WorldScale collision sizes, selection radii, and interaction
# anchors remain inherited, so this is a visual replacement rather than a new
# placement system.
# Where a building's 160x128 frame lands in the world.
func facility_dest(entity: Dictionary) -> Rect2:
    var pos := Vector2(entity.get("pos", Vector2.ZERO))
    var footprint := WorldScale.size_for_kind(String(entity.get("kind", "partner")))
    var aspect := float(FacilityBuildingSheet.FRAME_SIZE.y) / float(FacilityBuildingSheet.FRAME_SIZE.x)
    var width := footprint.x * 0.92
    var height := width * aspect
    var max_height := footprint.y * 1.08
    if height > max_height:
        height = max_height
        width = height / aspect

    # Preserve v0.158's established building ground line so sprites sit exactly
    # where collision, doors, NPC representatives, and roads already expect them.
    var ground_y := pos.y + footprint.y * 0.38
    return Rect2(
        VisualStack.snap_to_pixel(Vector2(pos.x - width * 0.5, ground_y - height)),
        Vector2(round(width), round(height))
    )

# Called when a building's daylight picture is down, before its name plate.
# The live world lays the lit windows, signs and neon over it after dark.
func _draw_facility_night(_entity: Dictionary, _idx: int, _dest: Rect2, _accent: Color) -> void:
    pass

# A colour that stays as bright at night as by day. The live world undoes its
# night tint here, for neon signs and lit words.
func night_bright(color: Color) -> Color:
    return color

func _v158_draw_facility(entity: Dictionary, idx: int, accent: Color) -> void:
    var pos := Vector2(entity.get("pos", Vector2.ZERO))
    var kind := String(entity.get("kind", "partner"))
    var footprint := WorldScale.size_for_kind(kind)
    _selection_ring(pos, idx, WorldScale.selection_radius(kind))

    var frame := FacilityBuildingSheet.frame_for(entity)
    var source := FacilityBuildingSheet.frame_rect(frame)
    var dest := facility_dest(entity)
    var ground_y := pos.y + footprint.y * 0.38

    # Ground the authored sprite: a cast shadow to the lower right (light comes
    # from the upper left, matching the sheet), a concrete apron and a short
    # walkway from the entrance. No translucent proof slab or marker bar.
    var unit := dest.size / Vector2(FacilityBuildingSheet.FRAME_SIZE)
    var span := FacilityBuildingSheet.content_span(frame)
    var rival_variant := 0
    var variant_tex: Texture2D = null
    if frame == FacilityBuildingSheet.FRAME_RIVAL_HQ:
        variant_tex = FacilityBuildingSheet.rival_variant_texture()
        if variant_tex != null:
            rival_variant = FacilityBuildingSheet.rival_variant(entity)
    if rival_variant > 0:
        span = FacilityBuildingSheet.RIVAL_VARIANT_SPAN[rival_variant - 1]
    var x0 := dest.position.x + span.x * unit.x
    var x1 := dest.position.x + span.y * unit.x
    var roof_y := dest.position.y + dest.size.y * 0.36
    var shadow := PackedVector2Array([
        Vector2(x1 - unit.x * 2.0, roof_y),
        Vector2(x1 + unit.x * 12.0, roof_y + unit.y * 10.0),
        Vector2(x1 + unit.x * 12.0, ground_y + unit.y * 4.0),
        Vector2(x0 + unit.x * 10.0, ground_y + unit.y * 4.0),
        Vector2(x0 + unit.x * 4.0, ground_y - 2.0),
        Vector2(x1 - unit.x * 2.0, ground_y - 2.0),
    ])
    draw_colored_polygon(shadow, Color(0.05, 0.10, 0.06, 0.24))
    var apron := Rect2(
        VisualStack.snap_to_pixel(Vector2(x0 - unit.x * 3.0, ground_y - unit.y * 4.0)),
        Vector2(roundf(x1 - x0 + unit.x * 6.0), roundf(unit.y * 7.0 + 4.0))
    )
    draw_rect(apron, Color("8d918a"), true)
    draw_rect(Rect2(apron.position, Vector2(apron.size.x, 2.0)), Color("b4b8ae"), true)
    draw_rect(Rect2(Vector2(apron.position.x, apron.end.y - 2.0), Vector2(apron.size.x, 2.0)), Color("62675f"), true)
    var walk_w := roundf(unit.x * 24.0)
    var door_frame_x := float(FacilityBuildingSheet.DOOR_X[frame])
    if rival_variant > 0:
        door_frame_x = float(FacilityBuildingSheet.RIVAL_VARIANT_DOOR_X[rival_variant - 1])
    var door_x := dest.position.x + door_frame_x * unit.x
    var walk_len := roundf(unit.y * 9.0)
    # Run the walkway on to the sidewalk when a street is just below the door.
    var probe_y := apron.end.y
    while probe_y < apron.end.y + 150.0:
        var probe_cell := Vector2i(int(door_x / ART_TILE_SIZE), int(probe_y / ART_TILE_SIZE))
        var probe_tile := int(art_cells.get(probe_cell, TILE_GRASS))
        if probe_tile == TILE_ROAD or probe_tile == TILE_ROAD_TEMP:
            walk_len = maxf(walk_len, float(probe_cell.y) * ART_TILE_SIZE - apron.end.y)
            break
        if probe_tile == TILE_WATER:
            break
        probe_y += 8.0
    var walk := Rect2(VisualStack.snap_to_pixel(Vector2(door_x - walk_w * 0.5, apron.end.y)), Vector2(walk_w, walk_len))
    draw_rect(walk, Color("9a9d94"), true)
    draw_rect(Rect2(walk.position, Vector2(2.0, walk.size.y)), Color("b4b8ae"), true)
    draw_rect(Rect2(Vector2(walk.end.x - 2.0, walk.position.y), Vector2(2.0, walk.size.y)), Color("6d7169"), true)

    if rival_variant > 0:
        draw_texture_rect_region(variant_tex, dest, FacilityBuildingSheet.rival_variant_rect(rival_variant))
    else:
        draw_texture_rect_region(V166_FACILITY_SHEET, dest, source)

    # Company identity lives on the building itself: rival HQs repaint their
    # facade band and stack bands; the player HQ keeps its authored accent.
    if rival_variant > 0:
        for accent_rect in FacilityBuildingSheet.RIVAL_VARIANT_ACCENT[rival_variant - 1]:
            _v159_paint_frame_rect(dest, unit, accent_rect, accent.darkened(0.05))
    elif frame == FacilityBuildingSheet.FRAME_RIVAL_HQ:
        var band := accent.darkened(0.05)
        for accent_rect in FacilityBuildingSheet.RIVAL_ACCENT:
            _v159_paint_frame_rect(dest, unit, accent_rect, band)
        _v159_paint_frame_rect(dest, unit, Rect2(25.0, 22.0, 6.0, 2.0), band.darkened(0.3))
        _v159_paint_frame_rect(dest, unit, Rect2(129.0, 22.0, 6.0, 2.0), band.darkened(0.3))
    elif frame != FacilityBuildingSheet.FRAME_COMMAND_CENTER:
        # Small company pennant on the apron keeps partner identity readable.
        var pole := VisualStack.snap_to_pixel(Vector2(x1 + unit.x * 4.0, ground_y - 2.0))
        draw_rect(Rect2(pole + Vector2(0.0, -26.0), Vector2(2.0, 26.0)), Color("2a3036"), true)
        draw_rect(Rect2(pole + Vector2(2.0, -26.0), Vector2(12.0, 8.0)), accent, true)
        draw_rect(Rect2(pole + Vector2(2.0, -26.0), Vector2(12.0, 2.0)), accent.lightened(0.3), true)

    _draw_facility_night(entity, idx, dest, accent)

    # Name plates sit just above the roofline so the player and street
    # representatives never stand on top of them.
    _draw_building_name(entity, idx, accent, dest.position.y - 4.0 - pos.y, maxf(dest.size.x + 28.0, footprint.x + 28.0))

func _v159_paint_frame_rect(dest: Rect2, unit: Vector2, frame_rect: Rect2, color: Color) -> void:
    draw_rect(Rect2(dest.position + frame_rect.position * unit, frame_rect.size * unit), color, true)

func debug_v166_sprite_buildings_ready() -> bool:
    return V166_SPRITE_BUILDING_REVISION == 1 \
        and FacilityBuildingSheet.valid_texture(V166_FACILITY_SHEET) \
        and FacilityBuildingSheet.frame_rect(FacilityBuildingSheet.FRAME_LAND_OFFICE).size == Vector2(160.0, 128.0)

func debug_v159_ready() -> bool:
    return V159_CABLE_TRAY_REVISION == 2 \
        and ResourceLoader.exists(V159_CABLE_TRAY_PATH) \
        and v159_cable_tray_texture != null \
        and v159_cable_tray_texture.get_width() == 128 \
        and v159_cable_tray_texture.get_height() == 128 \
        and debug_v158_ready()
