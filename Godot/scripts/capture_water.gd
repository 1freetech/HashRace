extends SceneTree

# Every stretch of water in the game (shaders/water.gdshaderinc): the sea round
# HQ City by day and by night, the harbour, the lakes, the rivers and the dams,
# at normal zoom and close up. HASHRACE_WATER=hq-east,east-ship limits the list.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_water.gd

const OUT_DIR := "res://../visual-proof"
const GameClock = preload("res://systems/game_clock.gd")

## Name: [region ("" is HQ City), world point, camera zoom, hour].
const SPOTS := {
    "hq-east": ["", Vector2(2560.0, 480.0), 0.75, 12.0],
    "hq-south": ["", Vector2(1500.0, 1720.0), 0.75, 12.0],
    "hq-close": ["", Vector2(2660.0, 720.0), 2.0, 12.0],
    "hq-night": ["", Vector2(2560.0, 480.0), 0.75, 23.0],
    "hq-map": ["", Vector2(1500.0, 950.0), 0.45, 12.0],
    "east-harbour": ["east", Vector2(700.0, 1500.0), 0.75, 12.0],
    "east-ship": ["east", Vector2(2300.0, 1560.0), 0.75, 12.0],
    "east-pier": ["east", Vector2(560.0, 1560.0), 2.0, 12.0],
    "east-buoy": ["east", Vector2(1260.0, 1660.0), 2.0, 12.0],
    "north-lake": ["north", Vector2(640.0, 1860.0), 0.75, 12.0],
    "north-close": ["north", Vector2(420.0, 1930.0), 2.0, 12.0],
    "west-river": ["west", Vector2(3560.0, 260.0), 0.75, 12.0],
    "west-dam": ["west", Vector2(4340.0, 180.0), 2.0, 12.0],
    "west-close": ["west", Vector2(3480.0, 120.0), 2.0, 12.0],
    "cascade-lake": ["cascade", Vector2(900.0, 300.0), 0.75, 12.0],
    "cascade-dam": ["cascade", Vector2(1420.0, 350.0), 2.0, 12.0],
    "cascade-river": ["cascade", Vector2(2300.0, 360.0), 0.75, 12.0],
    "southeast-bay": ["southeast", Vector2(3060.0, 420.0), 0.75, 12.0],
}

var world: Node2D

func _initialize() -> void:
    call_deferred("_run")

func _settle(frames: int = 8) -> void:
    for _i in range(frames):
        await process_frame
    await create_timer(0.1).timeout

func _save(spot_name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/water-%s.png" % [OUT_DIR, spot_name]))

func _shoot_city(spot_name: String, at: Vector2, zoom: float, hour: float) -> void:
    (world.get("player") as Dictionary)["clock_day"] = hour / 24.0
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_set_speed", GameClock.PAUSE)
    # The live camera keeps this framing instead of following the player.
    world.set_meta("hashrace_whole_map_capture_camera", true)
    world.set_meta("hashrace_whole_map_camera_target", at)
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * zoom)
    var camera := world.get("camera") as Camera2D
    camera.position_smoothing_enabled = false
    camera.position = at
    camera.zoom = Vector2.ONE * zoom
    camera.force_update_scroll()
    for _i in range(6):
        for child in world.get_children():
            if child is CanvasLayer:
                (child as CanvasLayer).visible = false
        await process_frame
    await _save(spot_name)

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    set_meta("hashrace_company_idx", 0)
    world = (load("res://scenes/world.tscn") as PackedScene).instantiate() as Node2D
    root.add_child(world)
    current_scene = world
    await _settle(14)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var wanted := OS.get_environment("HASHRACE_WATER")
    var names: Array = SPOTS.keys() if wanted == "" else Array(wanted.split(","))
    var region: Node2D
    var region_id := ""
    for spot_name in names:
        var spot: Array = SPOTS[spot_name]
        if String(spot[0]) == "":
            await _shoot_city(spot_name, spot[1], float(spot[2]), float(spot[3]))
            continue
        if String(spot[0]) != region_id:
            if region != null:
                root.remove_child(region)
                region.queue_free()
            if world.is_inside_tree():
                root.remove_child(world)
            region_id = String(spot[0])
            set_meta("hashrace_region_id", region_id)
            set_meta("hashrace_region_world", world)
            region = (load("res://scenes/region.tscn") as PackedScene).instantiate() as Node2D
            root.add_child(region)
            current_scene = region
            region.set("gate_cooldown", 9999.0)
            await _settle(4)
            (region.get("ui") as CanvasLayer).visible = false
        region.call("set_zoom", float(spot[2]))
        # Nobody stands in the picture.
        region.set_process(false)
        region.set("rep_pos", Vector2(-900.0, -900.0))
        (region.get("camera") as Camera2D).position = spot[1]
        region.queue_redraw()
        await _settle(4)
        await _save(spot_name)
    if region != null:
        root.remove_child(region)
        region.queue_free()
        root.add_child(world)
    world.queue_free()
    print("WATER PROOF PASS: %d pictures" % names.size())
    quit(0)
