extends SceneTree

# The region maps after dark (region_night.gd): every whole map, then places
# that shine at the play zoom, and what a frame costs there by day and by night.
#   HASHRACE_MAPS=neoncore,east  limits the maps
#   HASHRACE_HOUR=12.0           shows another hour (21.5 otherwise)
#   HASHRACE_TIMING=1            measures frames instead of taking pictures
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_region_night.gd

const OUT_DIR := "res://../visual-proof"
const GameClock = preload("res://systems/game_clock.gd")
const Catalog = preload("res://scripts/region_catalog.gd")

## Region: [[name, world point, camera zoom], ...].
const SPOTS := {
    "north": [["ridge", Vector2(1500.0, 620.0), 0.75], ["lake", Vector2(700.0, 1750.0), 0.75]],
    "south": [["hall", Vector2(1500.0, 950.0), 0.9], ["station", Vector2(2300.0, 1750.0), 0.75]],
    "east": [["quay", Vector2(2300.0, 1500.0), 0.75], ["lighthouse", Vector2(760.0, 1700.0), 0.75]],
    "west": [["farm", Vector2(900.0, 1420.0), 0.9], ["oil", Vector2(1700.0, 2900.0), 0.75], ["cabin", Vector2(4100.0, 2850.0), 0.75]],
    "neoncore": [["towers", Vector2(1500.0, 700.0), 0.6], ["street", Vector2(2500.0, 1150.0), 0.9], ["close", Vector2(700.0, 1560.0), 1.5]],
    "neonheights": [["street", Vector2(1200.0, 1150.0), 0.9]],
    "neonfoundry": [["street", Vector2(1200.0, 1700.0), 0.9]],
    "southwest": [["diner", Vector2(2150.0, 1400.0), 0.9]],
    "northeast": [["smr", Vector2(1400.0, 1100.0), 0.75]],
}

var world: Node

func _initialize() -> void:
    call_deferred("_run")

func _settle(frames: int = 8) -> void:
    for _i in range(frames):
        await process_frame

func _open(region_id: String, hour: float) -> Node2D:
    (world.get("player") as Dictionary)["clock_day"] = hour / 24.0
    world.set("clock_resume_speed", GameClock.HOUR)
    set_meta("hashrace_region_id", region_id)
    set_meta("hashrace_region_world", world)
    var region := (load("res://scenes/region.tscn") as PackedScene).instantiate() as Node2D
    root.add_child(region)
    current_scene = region
    region.set("gate_cooldown", 9999.0)
    (region.get("ui") as CanvasLayer).visible = false
    await _settle(4)
    return region

func _close(region: Node2D) -> void:
    root.remove_child(region)
    region.queue_free()
    await _settle(2)

func _look(region: Node2D, at: Vector2, zoom: float) -> void:
    var cam: Camera2D = region.get("camera")
    region.set("rep_pos", at)
    cam.position = at
    cam.zoom = Vector2.ONE * zoom
    cam.force_update_scroll()
    await _settle(8)
    await RenderingServer.frame_post_draw

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(12)
    root.remove_child(world)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var wanted := OS.get_environment("HASHRACE_MAPS")
    var maps: Array = Catalog.REGIONS.keys().filter(func(id: String) -> bool: return id != Catalog.CENTER) if wanted == "" else Array(wanted.split(","))
    var hour := float(OS.get_environment("HASHRACE_HOUR")) if OS.get_environment("HASHRACE_HOUR") != "" else 21.5
    if OS.get_environment("HASHRACE_TIMING") != "":
        await _time_frames(maps, hour)
        world.free()
        quit(0)
        return
    var written := 0
    for region_id: String in maps:
        var region := await _open(region_id, hour)
        for spot: Array in SPOTS.get(region_id, []):
            await _look(region, spot[1], float(spot[2]))
            root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/region-night-%s-%s.png" % [OUT_DIR, region_id, spot[0]]))
            written += 1
        var cam: Camera2D = region.get("camera")
        cam.limit_left = -100000
        cam.limit_top = -100000
        cam.limit_right = 100000
        cam.limit_bottom = 100000
        var size: Vector2 = region.get("map_size")
        var view := Vector2(root.get_visible_rect().size)
        await _look(region, size * 0.5, minf(view.x / size.x, view.y / size.y))
        root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/region-night-%s.png" % [OUT_DIR, region_id]))
        written += 1
        await _close(region)
    root.add_child(world)
    world.queue_free()
    print("REGION NIGHT PASS: %d pictures at %s" % [written, GameClock.clock_text(hour / 24.0)])
    quit(0)

## Milliseconds a frame at the play zoom, by day and at this hour.
func _time_frames(maps: Array, hour: float) -> void:
    for region_id: String in maps:
        var spent := [0.0, 0.0]
        for turn in range(6):
            var region := await _open(region_id, 12.0 if turn % 2 == 0 else hour)
            var at: Vector2 = (SPOTS.get(region_id, [["", Vector2(region.get("map_size")) * 0.5, 0.75]]) as Array)[0][1]
            await _look(region, at, 0.75)
            await _settle(10)
            var started := Time.get_ticks_usec()
            await _settle(50)
            spent[turn % 2] += float(Time.get_ticks_usec() - started) / 150000.0
            await _close(region)
        print("%s  noon %.1f ms  %s %.1f ms" % [region_id, spent[0], GameClock.clock_text(hour / 24.0), spent[1]])
