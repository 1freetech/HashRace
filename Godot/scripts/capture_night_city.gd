extends SceneTree

# HQ City after dark (facility_night.gd, night_lights.gd): the whole city, the
# player's HQ and campus, and a close-up of every kind of building, at dusk, in
# the evening and late at night, with the fleet running and standing still.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_night_city.gd

const OUT_DIR := "res://../visual-proof"
const GameClock = preload("res://systems/game_clock.gd")
const FacilityNight = preload("res://scripts/facility_night.gd")
const ModularMiningHall = preload("res://scripts/modular_mining_hall.gd")

var world: Node2D
var written := 0

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("NIGHT CITY PROOF FAIL: " + message)
    quit(1)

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
    for child in world.get_children():
        if child is CanvasLayer:
            (child as CanvasLayer).visible = false
    for _i in range(5):
        await process_frame
    for child in world.get_children():
        if child is CanvasLayer:
            (child as CanvasLayer).visible = false
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, file]))
    written += 1

func _run() -> void:
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    world = (load("res://scenes/world.tscn") as PackedScene).instantiate() as Node2D
    root.add_child(world)
    current_scene = world
    for _i in range(14):
        await process_frame
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var entities: Array = world.get("entities")
    var hq := Vector2((entities[0] as Dictionary)["pos"])
    for e in entities:
        if String((e as Dictionary).get("kind", "")) == "hq":
            hq = Vector2((e as Dictionary)["pos"])
    var middle := Vector2(1500.0, 950.0)
    _at_hour(12.0)
    await _shoot("night-city-0-noon", middle, 0.45)
    _at_hour(19.0)
    await _shoot("night-city-1-dusk", middle, 0.45)
    _at_hour(21.5)
    await _shoot("night-city-2-evening", middle, 0.45)
    _at_hour(23.5)
    await _shoot("night-city-3-late", middle, 0.45)
    await _shoot("night-hq", hq + Vector2(0.0, 40.0), 1.6)
    if world.has_meta("hashrace_v157_container_pos"):
        await _shoot("night-campus", (world.get_meta("hashrace_v157_container_pos") as Vector2) + Vector2(180.0, 190.0), 1.3)
    # The fleet skips the evening price peak: the racks go dark, the lamps stay.
    while String(world.call("clock_policy")) != "skip_peak":
        world.call("clock_cycle_policy")
    _at_hour(20.0)
    await _shoot("night-hq-fleet-off", hq + Vector2(0.0, 40.0), 1.6)
    while String(world.call("clock_policy")) != "always":
        world.call("clock_cycle_policy")
    # The container upgraded to a modular mining hall.
    var player: Dictionary = world.get("player")
    player["cash"] = 50000000.0
    if not bool((world.get("infrastructure_inventory") as Object).call("purchase_and_deploy", ModularMiningHall.ITEM_ID, player)):
        _fail("could not put up a mining hall")
        return
    _at_hour(23.5)
    await _shoot("night-hall", (world.get_meta("hashrace_v157_container_pos") as Vector2) + Vector2(-20.0, -20.0), 2.2)
    # One of every building at closing time.
    _at_hour(20.0)
    var seen := {}
    for raw in entities:
        var e: Dictionary = raw
        if not String(e.get("kind", "")) in ["rival", "partner", "machines", "power", "bank", "land"]:
            continue
        var frame := FacilityNight.frame_of(e)
        if seen.has(frame):
            continue
        seen[frame] = true
        await _shoot("night-building-%02d" % frame, Vector2(e["pos"]), 2.6)
    print("NIGHT CITY PROOF PASS: %d pictures, %d building designs" % [written, seen.size()])
    quit(0)
