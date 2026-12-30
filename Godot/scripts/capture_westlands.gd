extends SceneTree

# Dev tool (Westlands): pictures of the 6 x 3 board. The all-maps view at the
# whole-map step from HQ City, then the G-key world map and the minimap on
# a Westlands map.
# Run: xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_westlands.gd

const OUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _settle(frames: int = 10) -> void:
    for _i in range(frames):
        await process_frame
    await create_timer(0.2).timeout

func _shot(name: String) -> String:
    await RenderingServer.frame_post_draw
    var path := ProjectSettings.globalize_path(OUT_DIR).path_join(name)
    DirAccess.make_dir_recursive_absolute(path.get_base_dir())
    root.get_viewport().get_texture().get_image().save_png(path)
    return path

func _run() -> void:
    root.size = Vector2i(1440, 900)
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(20)
    var atlas := root.get_node("WorldAtlas")
    atlas.call("open")
    atlas.call("set_step", 2)
    # Pictures of every map are drawn one by one; give them time.
    var until := Time.get_ticks_msec() + 90000
    while (atlas.get("pictures") as Dictionary).size() < 21 and Time.get_ticks_msec() < until:
        await process_frame
    await _settle(30)
    var shots: Array = [await _shot("westlands-atlas.png")]
    atlas.call("close")
    await _settle(4)
    root.remove_child(world)
    set_meta("hashrace_region_id", "westgate")
    set_meta("hashrace_region_world", world)
    var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(region)
    current_scene = region
    region.set("gate_cooldown", 9999.0)
    await _settle(12)
    shots.append(await _shot("westlands-westgate-street.png"))
    region.call("_toggle_world_map")
    await _settle(6)
    shots.append(await _shot("westlands-world-map.png"))
    print("WESTLANDS CAPTURE: " + ", ".join(PackedStringArray(shots)))
    quit(0)
