extends SceneTree

# Widescreen windows have no side bars: the canvas grows, the map fills it, the
# HUD follows the screen edges and still takes clicks, big screens stay whole.

const SHAPES := {"16:10": Vector2i(1440, 900), "16:9": Vector2i(1920, 1080), "21:9": Vector2i(3440, 1440), "32:9": Vector2i(5120, 1440), "5:4": Vector2i(1280, 1024)}

var failures := 0
var wide: Node

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        printerr("WIDE LAYOUT FAIL: " + message)

func _frames(count: int) -> void:
    for i in range(count):
        await process_frame

func _shape(id: String) -> Vector2:
    root.size = SHAPES[id]
    await _frames(4)
    return root.get_visible_rect().size

func _screen_rect(control: Control) -> Rect2:
    return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

func _click(at: Vector2) -> void:
    for pressed in [true, false]:
        var motion := InputEventMouseMotion.new()
        motion.position = at
        motion.global_position = at
        root.push_input(motion, true)
        var event := InputEventMouseButton.new()
        event.position = at
        event.global_position = at
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = pressed
        root.push_input(event, true)
        await _frames(2)

## Every panel that is on screen on the 1440 canvas must be on screen here too.
func _on_screen(where: String, view: Vector2) -> void:
    for control: Control in wide.get("tracked"):
        if not control.is_visible_in_tree() or control.size.x > view.x or control.position.x < 0.0:
            continue
        var rect := _screen_rect(control)
        _check(rect.position.x >= -1.0 and rect.end.x <= view.x + 1.0, "%s: %s is off screen at %s" % [where, control.name, rect])

## 16:10 keeps its own widest step, which shows all of HQ City at once.
func _camera_covers(where: String, camera: Camera2D, map: Vector2, view: Vector2) -> void:
    if view.x <= 1441.0:
        return
    _check(view.x / camera.zoom.x <= map.x + 1.0, "%s: the map must fill the screen, zoom %s" % [where, camera.zoom.x])

func _run() -> void:
    wide = root.get_node("WideLayout")
    # The new-campaign screen: centred, and lists open under their own button.
    var setup := (load("res://scenes/campaign_setup.tscn") as PackedScene).instantiate()
    root.add_child(setup)
    var setup_view := await _shape("21:9")
    var list: OptionButton = setup.get("company_option")
    var panel_rect := _screen_rect(list.get_parent() as Control)
    _check(absf(panel_rect.get_center().x - setup_view.x * 0.5) < 2.0, "the campaign panel is centred, got %s" % panel_rect)
    list.show_popup()
    await _frames(2)
    var button_x := _screen_rect(list).position.x * float(root.size.x) / setup_view.x
    var popup := list.get_popup()
    var popup_x := float(popup.position.x) * (float(root.size.x) / setup_view.x if popup.is_embedded() else 1.0)
    _check(absf(popup_x - button_x) < 4.0, "a list opens under its button: list %s, button %s" % [popup_x, button_x])
    popup.hide()
    setup.free()
    await _shape("16:10")
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_tutorial", false)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _frames(20)
    world.call("clock_set_speed", 0)
    var controller: Node = world.get("camera_proportion_controller")
    var camera: Camera2D = world.get("camera")
    var map: Vector2 = controller.get("world_size")
    var minimap: Control = world.find_child("RegionMinimap", true, false)
    var menu: Control = world.find_child("NavigationButton", true, false)
    var bar: Control = world.find_child("CameraBar", true, false)
    var ticker: Control = world.find_child("HashwireTicker", true, false).get_child(0)
    var home := {}
    for id: String in SHAPES:
        var view := await _shape(id)
        var ratio := float(SHAPES[id].x) / float(SHAPES[id].y)
        _check(absf(view.y - 900.0) < 1.0, "%s: the canvas stays 900 high, got %s" % [id, view])
        _check(absf(view.x - maxf(1440.0, 900.0 * ratio)) < 2.0, "%s: the canvas must be as wide as the screen, got %s" % [id, view])
        _check(is_equal_approx(menu.position.x, 14.0) and is_equal_approx(_screen_rect(menu).position.x, 14.0), "%s: the menu stays at the left edge" % id)
        var gap := view.x - _screen_rect(minimap).end.x
        home[id] = gap
        _check(absf(gap - float(home["16:10"])) < 1.0, "%s: the minimap follows the right edge, gap %s" % [id, gap])
        _check(absf(view.x - _screen_rect(ticker).end.x - 14.0) < 1.0, "%s: the news ticker reaches across the screen" % id)
        _on_screen("HQ " + id, view)
        controller.call("set_zoom_index", 0)
        _camera_covers("HQ " + id, camera, map, view)
        controller.call("reset_zoom")
        _camera_covers("HQ start " + id, camera, map, view)
        # A real click on the moved + button.
        var was := camera.zoom.x
        await _click(_screen_rect(bar.get_child(1) as Control).get_center())
        await create_timer(0.3).timeout
        _check(camera.zoom.x > was, "%s: the + button takes clicks where it is drawn" % id)
        controller.call("reset_zoom")
        # The all-maps view shows all nine regions.
        var atlas := root.get_node("WorldAtlas")
        atlas.call("open")
        _check(atlas.visible, "%s: the all-maps view opens" % id)
        atlas.call("set_step", 2)
        await create_timer(0.8).timeout
        for region in (load("res://scripts/region_catalog.gd") as GDScript).get("GRID_CELL"):
            _check(Rect2(0.0, 62.0, view.x, 838.0).encloses(atlas.call("_cell_rect", region)), "%s: %s fits on the all-maps view" % [id, region])
        _on_screen("Maps " + id, view)
        atlas.call("close")
        await _frames(2)
        # The big desks open centred and whole.
        for opener in ["open_shop_catalog", "open_news_desk", "open_stock_desk", "open_leaderboard", "open_career_desk", "open_ops_desk", "open_pool_desk", "open_chip_lab", "open_om_desk", "open_vehicle_shop", "open_difficulty", "open_franchise"]:
            if not world.has_method(opener):
                continue
            world.call(opener)
            await _frames(3)
            _on_screen("%s %s" % [opener, id], view)
            for layer in world.get_children():
                if layer is CanvasLayer and layer.has_method("close_catalog"):
                    layer.call("close_catalog")
                elif layer is CanvasLayer and layer.has_method("close"):
                    layer.call("close")
            await _frames(1)
    # Back on 16:10 nothing is moved.
    await _shape("16:10")
    for control: Control in wide.get("tracked"):
        _check(not control.offset_transform_enabled, "16:10 keeps every panel in place, %s moved" % control.name)

    # Every region, at every shape.
    for region_id in ["east", "west", "north", "south"]:
        set_meta("hashrace_region_id", region_id)
        set_meta("hashrace_region_world", world)
        if world.get_parent() != null:
            root.remove_child(world)
        var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
        root.add_child(region)
        current_scene = region
        await _frames(6)
        for id: String in SHAPES:
            var view := await _shape(id)
            _on_screen("%s %s" % [region_id, id], view)
            region.call("set_zoom", 0.1)
            _camera_covers("%s %s" % [region_id, id], region.get("camera"), region.get("map_size"), view)
            var turn: Control = region.get("turn_button")
            _check(absf(view.x - _screen_rect(turn).end.x - 22.0) < 1.5, "%s %s: END TURN stays at the right edge, got %s" % [region_id, id, _screen_rect(turn)])
        region.queue_free()
        await _frames(2)
    # HQ was off the tree while the window changed; it must fit when you return.
    var back := await _shape("21:9")
    root.add_child(world)
    current_scene = world
    await _frames(4)
    _on_screen("back in HQ", back)
    _check(absf(back.x - _screen_rect(minimap).end.x - float(home["16:10"])) < 1.0, "back in HQ the minimap is at the right edge")
    var toast: Control = world.get("toast_label")
    _check(absf(_screen_rect(toast).get_center().x - back.x * 0.5) < 2.0, "back in HQ messages are centred")
    world.free()
    print("WIDE LAYOUT %s" % ("PASS" if failures == 0 else "FAILED (%d)" % failures))
    quit(0 if failures == 0 else 1)
