extends SceneTree

# Dev tool (Neon Bay): street-level pictures of the three city districts at
# the default play zoom, plus each whole map with no grid.
# HASHRACE_MAPS=neoncore limits the list.
# Run: xvfb-run -a godot --path Godot --rendering-method gl_compatibility --resolution 1440x900 --script res://scripts/capture_neon_streets.gd

const OUT_DIR := "res://../visual-proof"
const SPOTS := [Vector2(700.0, 1150.0), Vector2(2500.0, 1150.0), Vector2(1200.0, 1700.0), Vector2(2900.0, 1900.0), Vector2(2100.0, 700.0)]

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
    var regions: Array = ["neonheights", "neoncore", "neonfoundry"] if wanted == "" else Array(wanted.split(","))
    var shots: Array = []
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    for region_id in regions:
        set_meta("hashrace_region_id", region_id)
        set_meta("hashrace_region_world", world)
        var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
        root.add_child(region)
        current_scene = region
        region.set("gate_cooldown", 9999.0)
        await _settle(6)
        (region.get("ui") as CanvasLayer).visible = false
        var size: Vector2 = region.get("map_size")
        var cam: Camera2D = region.get("camera")
        for k in range(SPOTS.size()):
            region.set("rep_pos", SPOTS[k])
            region.call("set_zoom", 0.75)
            await _settle(8)
            var path := ProjectSettings.globalize_path("%s/street-%s-%d.png" % [OUT_DIR, region_id, k])
            root.get_texture().get_image().save_png(path)
            shots.append(path)
        cam.limit_left = -100000
        cam.limit_top = -100000
        cam.limit_right = 100000
        cam.limit_bottom = 100000
        var view := Vector2(root.get_visible_rect().size)
        cam.zoom = Vector2.ONE * minf(view.x / size.x, view.y / size.y)
        region.set("rep_pos", size * 0.5)
        await _settle(8)
        var whole := ProjectSettings.globalize_path("%s/whole-%s.png" % [OUT_DIR, region_id])
        root.get_texture().get_image().save_png(whole)
        shots.append(whole)
        root.remove_child(region)
        region.queue_free()
        await _settle(2)
    root.add_child(world)
    world.queue_free()
    print("NEON STREETS PASS: %s" % ", ".join(PackedStringArray(shots)))
    quit(0)
