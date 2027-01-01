extends SceneTree

# The world map (region_world_map.gd): the G-key screen from HQ City at noon,
# at dusk and at night, with the mouse on another region, the same screen and
# the corner minimap in a region, and a widescreen window.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_world_map.gd

const OUT_DIR := "res://../visual-proof"
const GameClock = preload("res://systems/game_clock.gd")

var world: Node
var written := 0

func _initialize() -> void:
    call_deferred("_run")

func _shoot(file: String) -> void:
    for _i in range(6):
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, file]))
    written += 1

func _at_hour(hour: float) -> void:
    (world.get("player") as Dictionary)["clock_day"] = 20.0 + hour / 24.0
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_set_speed", GameClock.PAUSE)

func _run() -> void:
    root.size = Vector2i(1440, 900)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for _i in range(14):
        await process_frame
    # Something to report: sites at work, one being built, miners on order.
    var player: Dictionary = world.get("player")
    player["cash"] = 4.0e9
    for site in [0, 1]:
        world.call("rgn_claim_site", site)
        for _i in range(3):
            world.call("rgn_build_module", site, 0, "modular")
    world.call("_refresh_ui")
    await _shoot("world-map-0-minimap")
    var map: Control = world.get("rgn_world_map")
    world.call("rgn_toggle_world_map")
    _at_hour(12.0)
    await _shoot("world-map-1-noon")
    map.set("hovered", "cascade")
    await _shoot("world-map-2-hover")
    map.set("hovered", "")
    _at_hour(19.2)
    await _shoot("world-map-3-dusk")
    _at_hour(23.0)
    await _shoot("world-map-4-night")
    root.size = Vector2i(2560, 1080)
    await _shoot("world-map-5-wide")
    root.size = Vector2i(1440, 900)
    _at_hour(12.0)
    world.call("rgn_toggle_world_map")
    root.remove_child(world)
    set_meta("hashrace_region_id", "southeast")
    set_meta("hashrace_region_world", world)
    var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(region)
    current_scene = region
    region.set("gate_cooldown", 9999.0)
    await _shoot("world-map-6-region")
    region.call("_toggle_world_map")
    await _shoot("world-map-7-from-region")
    print("WORLD MAP PROOF PASS: %d pictures" % written)
    quit(0)
