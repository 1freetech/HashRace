extends SceneTree

# Camera steps in HQ City and the regions, the all-maps view, and the
# native-resolution display settings.

var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        printerr("CAMERA VIEWS FAIL: " + message)

func _frames(count: int) -> void:
    for i in range(count):
        await process_frame

func _key(code: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    root.push_input(event)

func _wheel(at: Vector2, button: MouseButton) -> void:
    var motion := InputEventMouseMotion.new()
    motion.position = at
    motion.global_position = at
    root.push_input(motion, true)  # canvas coordinates: headless windows are tiny
    await _frames(2)
    var event := InputEventMouseButton.new()
    event.position = at
    event.global_position = at
    event.button_index = button
    event.pressed = true
    root.push_input(event, true)

func _state(world: Node) -> String:
    return JSON.stringify([world.get("player"), world.get("rgn_sites"), world.get("rgn_orders"), world.get("elapsed_campaign_days")])

func _run() -> void:
    _check(String(ProjectSettings.get_setting("display/window/stretch/mode")) == "canvas_items", "the game must draw at the screen's resolution")
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_tutorial", false)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _frames(12)
    world.call("clock_set_speed", 0)
    var atlas := root.get_node("WorldAtlas")
    var controller: Node = world.get("camera_proportion_controller")
    var camera: Camera2D = world.get("camera")
    _check((world as CanvasItem).material != null, "the HQ map must use the HD sprite filter")
    _check(is_equal_approx(camera.zoom.x, 0.75), "HQ starts at the usual 0.75 view")
    var start := int(controller.get("zoom_index"))
    await _wheel(Vector2(500.0, 600.0), MOUSE_BUTTON_WHEEL_UP)
    _check(int(controller.get("zoom_index")) == start + 1, "the wheel zooms in over the map")
    await _wheel(Vector2(1200.0, 120.0), MOUSE_BUTTON_WHEEL_DOWN)
    _check(int(controller.get("zoom_index")) == start + 1, "the wheel leaves the camera alone over a panel")
    for i in range(12):
        controller.call("zoom_out")
    _check(int(controller.get("zoom_index")) == 0 and not atlas.visible, "a fast spin stops at the widest view")
    await create_timer(0.4).timeout
    controller.call("set_zoom_index", 0)
    _check(3000.0 * camera.zoom.x <= 1440.0 and 1900.0 * camera.zoom.y <= 900.0, "the widest view shows all of HQ City")
    _check(not atlas.visible, "stepping to the widest view keeps the map closed")
    _key(KEY_MINUS)
    await _frames(6)
    _check(atlas.visible, "one more step back opens the all-maps view")
    _check(world.process_mode == Node.PROCESS_MODE_DISABLED, "the game pauses under the all-maps view")
    var before := _state(world)
    _key(KEY_MINUS)
    _check(int(atlas.get("step")) == 2, "the next step shows the whole game map")
    await create_timer(0.8).timeout
    for id in (load("res://scripts/region_catalog.gd") as GDScript).get("GRID_CELL"):
        var cell: Rect2 = atlas.call("_cell_rect", id)
        _check(Rect2(0.0, 62.0, 1440.0, 838.0).encloses(cell), "%s must be fully on screen, got %s" % [id, cell])
        _check(String(atlas.call("_region_at", cell.get_center())) == String(id), "%s must be clickable" % id)
    # Every region can be built off-screen without touching the company.
    for id in ["north", "west", "east", "south", "northwest", "northeast", "southwest", "southeast"]:
        await atlas.call("_picture_region", id, world)
    _check(_state(world) == before, "looking at the maps must not change the company")
    _check(not has_meta("hashrace_region_id"), "the travel target must not leak out of the picture pass")
    _key(KEY_ESCAPE)
    _check(not atlas.visible and world.process_mode != Node.PROCESS_MODE_DISABLED, "Esc returns to a running game")

    # Travel from the view, then the same camera steps in a region.
    atlas.call("open")
    await _frames(6)
    atlas.call("_travel", "west")
    var until := Time.get_ticks_msec() + 15000
    while (current_scene == world or current_scene == null or bool(root.get_node("SceneManager").call("is_transitioning"))) and Time.get_ticks_msec() < until:
        await process_frame
    var region := current_scene
    _check(region != null and String(region.get("region_id")) == "west", "clicking a region travels there")
    if region != null and region != world:
        var levels: Array = region.get("zoom_levels")
        for i in range(1, levels.size()):
            _check(float(levels[i]) > float(levels[i - 1]), "zoom steps must rise")
        region.call("set_zoom_index", 0)
        _check(float(region.get("camera").zoom.x) < 0.25, "the Frontier's widest view shows the whole region")
        region.call("zoom_out")
        await _frames(4)
        _check(atlas.visible and String(atlas.get("current_region")) == "west", "a region also opens the all-maps view")
        atlas.call("set_step", 0)
        atlas.call("set_step", -1)
        _check(not atlas.visible, "zooming in past one region returns to the game")
    # HQ City waits detached while you are in a region; free it before quitting.
    root.get_node("SceneManager").call("clear_preserved_scenes")
    if is_instance_valid(region):
        region.queue_free()
    await _frames(3)
    if failures == 0:
        print("CAMERA VIEWS PASS")
    quit(1 if failures > 0 else 0)
