extends SceneTree

# Dev tool: one picture of each whole region map with a 200 px coordinate
# grid, for placing things by eye. HASHRACE_MAPS=north,east limits the list.
# Run: godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_full_maps.gd

const OUT_DIR := "res://../visual-proof"
const Catalog = preload("res://scripts/region_catalog.gd")

const GRID_SRC := """extends Node2D
var size := Vector2.ZERO
var step := 200.0
var zoom := 1.0
func _draw() -> void:
    var font := ThemeDB.fallback_font
    var x := 0.0
    while x <= size.x:
        draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(1, 0, 1, 0.55), 1.0 / zoom)
        draw_string(font, Vector2(x + 4.0, 24.0 / zoom), str(int(x)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14.0 / zoom), Color(1, 0.3, 1))
        x += step
    var y := 0.0
    while y <= size.y:
        draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(1, 0, 1, 0.55), 1.0 / zoom)
        draw_string(font, Vector2(4.0, y - 4.0), str(int(y)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14.0 / zoom), Color(1, 0.3, 1))
        y += step
"""

func _initialize() -> void:
    call_deferred("_run")

func _settle(frames: int = 10) -> void:
    for _i in range(frames):
        await process_frame
    await create_timer(0.15).timeout

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(12)
    root.remove_child(world)
    var wanted := OS.get_environment("HASHRACE_MAPS")
    var regions: Array = []
    if wanted == "":
        for rid in Catalog.REGIONS.keys():
            if String(rid) != Catalog.CENTER:
                regions.append(String(rid))
    else:
        regions = Array(wanted.split(","))
    var grid_script := GDScript.new()
    grid_script.source_code = GRID_SRC
    grid_script.reload()
    var shots: Array = []
    for region_id in regions:
        set_meta("hashrace_region_id", region_id)
        set_meta("hashrace_region_world", world)
        var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
        root.add_child(region)
        current_scene = region
        region.set("gate_cooldown", 9999.0)
        await _settle(6)
        var size: Vector2 = region.get("map_size")
        var view := Vector2(root.get_visible_rect().size)
        var zoom := minf(view.x / size.x, view.y / (size.y + 120.0))
        var cam: Camera2D = region.get("camera")
        cam.limit_left = -100000
        cam.limit_top = -100000
        cam.limit_right = 100000
        cam.limit_bottom = 100000
        cam.zoom = Vector2.ONE * zoom
        region.set("rep_pos", Vector2(size.x * 0.5, size.y * 0.5 - 60.0))
        region.set("hover_pinned", true)
        (region.get("ui") as CanvasLayer).visible = false
        var grid := Node2D.new()
        grid.set_script(grid_script)
        grid.set("size", size)
        grid.set("zoom", zoom)
        grid.z_index = 100
        region.add_child(grid)
        await _settle(8)
        var path := ProjectSettings.globalize_path("%s/full-%s.png" % [OUT_DIR, region_id])
        root.get_texture().get_image().save_png(path)
        shots.append(path)
        root.remove_child(region)
        region.queue_free()
        await _settle(2)
    root.add_child(world)
    world.queue_free()
    print("FULL MAPS PASS: %s" % ", ".join(PackedStringArray(shots)))
    quit(0)
