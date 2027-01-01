extends SceneTree

# The grounds of HQ City's buildings (city_grounds.gd): the whole city by day
# and at night, each block up close, and the player's HQ with its trophy case.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_city_grounds.gd

const OUT_DIR := "res://../visual-proof"
const GameClock = preload("res://systems/game_clock.gd")
const BLOCKS := {"north-west": Vector2(760.0, 340.0), "north-east": Vector2(2080.0, 320.0), "west": Vector2(700.0, 800.0),
    "hq": Vector2(1950.0, 780.0), "south-west": Vector2(700.0, 1420.0), "south-east": Vector2(2450.0, 1440.0)}

var world: Node2D
var written := 0

func _initialize() -> void:
    call_deferred("_run")

func _at_hour(hour: float) -> void:
    (world.get("player") as Dictionary)["clock_day"] = hour / 24.0
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_set_speed", GameClock.PAUSE)

func _shoot(file: String, at: Vector2, zoom: float) -> void:
    # The live camera keeps this framing instead of following the player.
    world.set_meta("hashrace_whole_map_capture_camera", true)
    world.set_meta("hashrace_whole_map_camera_target", at)
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * zoom)
    var camera := world.get("camera") as Camera2D
    camera.position_smoothing_enabled = false
    camera.position = at
    camera.zoom = Vector2.ONE * zoom
    camera.force_update_scroll()
    for _i in range(5):
        for child in world.get_children():
            if child is CanvasLayer:
                (child as CanvasLayer).visible = false
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, file]))
    written += 1

func _run() -> void:
    root.size = Vector2i(1440, 900)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    world = (load("res://scenes/world.tscn") as PackedScene).instantiate() as Node2D
    root.add_child(world)
    current_scene = world
    for _i in range(16):
        await process_frame
    if world.get("city_grounds") == null:
        push_error("CITY GROUNDS PROOF FAIL: no grounds layer")
        quit(1)
        return
    _at_hour(12.0)
    await _shoot("grounds-city", Vector2(1500.0, 950.0), 0.47)
    for block in BLOCKS:
        await _shoot("grounds-" + String(block), BLOCKS[block], 1.2)
    await _shoot("grounds-hq-close", Vector2(1800.0, 760.0), 2.4)
    _at_hour(21.5)
    await _shoot("grounds-city-night", Vector2(1500.0, 950.0), 0.47)
    await _shoot("grounds-hq-night", BLOCKS["hq"], 1.2)
    print("CITY GROUNDS PROOF PASS: %d pictures" % written)
    quit(0)
