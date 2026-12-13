extends SceneTree

# Walk filmstrip: the player walking on a region map, one cell per drawn
# frame, so the stride can be judged (boots planted, legs alternating, arms
# swinging). Writes visual-proof/walk-<facing>.png for each facing.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_walk_strip.gd

const OUT_DIR := "res://../visual-proof"
## Crop around the player at the default zoom (1 texel = 1 screen px), shown
## UP times larger, PER_ROW cells a row.
const CELL := Vector2i(100, 112)
const UP := 3
const SHOTS := 16
const PER_ROW := 8
## Frames of walking between shots (at 60 FPS).
const EVERY := 2

func _initialize() -> void:
    call_deferred("_run")

func _settle(n: int) -> void:
    for _i in range(n):
        await process_frame

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(10)
    root.remove_child(world)
    set_meta("hashrace_region_id", "west")
    set_meta("hashrace_region_world", world)
    var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(region)
    current_scene = region
    region.set("gate_cooldown", 9999.0)
    region.call("set_zoom_index", 2)
    await _settle(4)
    var road_y: float = load("res://scripts/region_catalog.gd").FRONTIER_SPLIT.y
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var dirs := {"left": Vector2(-1.0, 0.0), "right": Vector2(1.0, 0.0), "down": Vector2(0.0, 1.0), "up": Vector2(0.0, -1.0)}
    var wanted := OS.get_environment("HASHRACE_WALK")
    var facings: Array = ["left", "right"] if wanted == "" else Array(wanted.split(","))
    for f in facings:
        region.set("rep_pos", Vector2(2400.0, road_y) if f in ["left", "right"] else Vector2(2300.0, road_y - 140.0))
        region.call("debug_walk", Vector2.ZERO, 1)
        # Let the camera settle on the player, then stop the map's own frame
        # update (it would halt the walk: no key is held) and drive the walk
        # from here.
        region.set_process(true)
        await _settle(20)
        region.set_process(false)
        region.queue_redraw()
        await _settle(2)
        # The camera stays put while the strip walks, so a slide shows as a
        # boot moving against the road markings.
        var rows := int(ceil(float(SHOTS) / float(PER_ROW)))
        var strip := Image.create(CELL.x * PER_ROW, (CELL.y + 14) * rows, false, Image.FORMAT_RGBA8)
        strip.fill(Color(0.1, 0.1, 0.1))
        for k in range(SHOTS):
            region.call("debug_walk", dirs[f], EVERY)
            region.queue_redraw()
            await _settle(2)
            var shot := root.get_texture().get_image()
            var xf: Transform2D = region.get_viewport().get_canvas_transform()
            var p: Vector2 = xf * (region.get("rep_pos") as Vector2)
            var r := Rect2i(Vector2i(int(p.x) - CELL.x / 2, int(p.y) - CELL.y + 60), CELL)
            r = r.intersection(Rect2i(Vector2i.ZERO, shot.get_size()))
            var at := Vector2i((k % PER_ROW) * CELL.x, (k / PER_ROW) * (CELL.y + 14))
            strip.blit_rect(shot, r, at)
            var pose := int(region.call("current_pose"))
            strip.fill_rect(Rect2i(at.x + 4, at.y + CELL.y + 3, 8 + pose * 8, 8), Color(1.0, 0.8, 0.2) if pose > 0 else Color(0.6, 0.6, 0.6))
        strip.resize(strip.get_width() * UP, strip.get_height() * UP, Image.INTERPOLATE_NEAREST)
        var path := ProjectSettings.globalize_path("%s/walk-%s.png" % [OUT_DIR, f])
        strip.save_png(path)
        print("WALK STRIP: ", path)
    region.queue_free()
    world.queue_free()
    print("WALK STRIP PASS")
    quit(0)
