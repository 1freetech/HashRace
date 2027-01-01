extends SceneTree

# The natural ground on the region maps (region_ground.gd): the open land of
# each kind at normal zoom, one close-up of each, and how long the map took to
# load and to draw. HASHRACE_GROUND=west-snow,east-verge limits the list.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_region_ground.gd

const OUT_DIR := "res://../visual-proof"

## Name: [region, world point, camera zoom].
const SPOTS := {
    "west-plains": ["west", Vector2(1300.0, 1080.0), 0.75],
    "west-river": ["west", Vector2(900.0, 240.0), 0.75],
    "west-valley": ["west", Vector2(4050.0, 1240.0), 0.75],
    "west-oil": ["west", Vector2(1500.0, 3080.0), 0.75],
    "west-snow": ["west", Vector2(4150.0, 2750.0), 0.75],
    "west-crossroads": ["west", Vector2(3000.0, 2100.0), 0.5],
    "north-woods": ["north", Vector2(1960.0, 1840.0), 0.75],
    "north-lake": ["north", Vector2(640.0, 1840.0), 0.75],
    "east-verge": ["east", Vector2(700.0, 330.0), 0.75],
    "south-square": ["south", Vector2(1500.0, 980.0), 0.75],
    "southwest-sage": ["southwest", Vector2(2500.0, 800.0), 0.75],
    "southwest-wash": ["southwest", Vector2(2200.0, 2260.0), 0.75],
    "northwest-lots": ["northwest", Vector2(1800.0, 1700.0), 0.75],
    "northeast-park": ["northeast", Vector2(1400.0, 1700.0), 0.75],
    "southeast-green": ["southeast", Vector2(1800.0, 1500.0), 0.75],
    "close-plains": ["west", Vector2(900.0, 1000.0), 2.0],
    "close-valley": ["west", Vector2(3700.0, 1150.0), 2.0],
    "close-oil": ["west", Vector2(1330.0, 2980.0), 2.0],
    "close-snow": ["west", Vector2(3900.0, 2620.0), 2.0],
    "close-sage": ["southwest", Vector2(2640.0, 1080.0), 2.0],
    "close-lawn": ["east", Vector2(560.0, 420.0), 2.0],
}

func _initialize() -> void:
    call_deferred("_run")

func _settle(frames: int = 10) -> void:
    for _i in range(frames):
        await process_frame
    await create_timer(0.1).timeout

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(12)
    root.remove_child(world)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var wanted := OS.get_environment("HASHRACE_GROUND")
    var names: Array = SPOTS.keys() if wanted == "" else Array(wanted.split(","))
    var region: Node2D
    var region_id := ""
    for spot_name in names:
        var spot: Array = SPOTS[spot_name]
        if String(spot[0]) != region_id:
            if region != null:
                root.remove_child(region)
                region.queue_free()
            region_id = String(spot[0])
            set_meta("hashrace_region_id", region_id)
            set_meta("hashrace_region_world", world)
            var started := Time.get_ticks_usec()
            region = (load("res://scenes/region.tscn") as PackedScene).instantiate() as Node2D
            root.add_child(region)
            var built := Time.get_ticks_usec()
            current_scene = region
            region.set("gate_cooldown", 9999.0)
            await process_frame
            await RenderingServer.frame_post_draw
            print("%s: built in %.0f ms, first picture after %.0f ms" % [region_id, float(built - started) / 1000.0, float(Time.get_ticks_usec() - started) / 1000.0])
            (region.get("ui") as CanvasLayer).visible = false
            await _settle(4)
        region.call("set_zoom", float(spot[2]))
        region.set("rep_pos", spot[1])
        (region.get("camera") as Camera2D).position = spot[1]
        region.queue_redraw()
        await _settle(4)
        root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/ground-%s.png" % [OUT_DIR, spot_name]))
    root.remove_child(region)
    region.queue_free()
    root.add_child(world)
    world.queue_free()
    print("REGION GROUND PROOF PASS: %d pictures" % names.size())
    quit(0)
