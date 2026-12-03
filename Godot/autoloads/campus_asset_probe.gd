extends Node
## Makes real in-game purchases on the actual desktop executable.

const ARG := "--campus-asset-proof"
const DIESEL := "diesel_generator"
const HYDROGEN := "hydrogen_fuel_cell"

func _ready() -> void:
    if OS.get_cmdline_user_args().has(ARG):
        call_deferred("_run")

func _check(ok: bool, reason: String) -> bool:
    if not ok:
        push_error("CAMPUS ASSET PROOF FAIL: " + reason)
        get_tree().quit(1)
    return ok

func _frames(count: int) -> void:
    for _i in range(count):
        await get_tree().process_frame

func _button(root: Node, title: String) -> Button:
    for node in root.find_children("*", "Button", true, false):
        if node.text == title and node.visible and not node.is_queued_for_deletion():
            return node as Button
    return null

func _use_inventory(world: Node, inventory: InfrastructureInventory, item: String, action: String) -> bool:
    if not _check(not inventory.item(item).is_empty(), "shop listing absent for " + item):
        return false
    world.call("_activate_workspace", "infrastructure")
    await _frames(2)
    var row := world.get("action_row") as HBoxContainer
    var shop := _button(row, "DIESEL / HYDROGEN")
    if not _check(shop != null, "infrastructure navigation did not expose the campus power shop"):
        return false
    shop.pressed.emit()
    await _frames(2)
    var listing := _button(row, "DIESEL GENERATOR" if item == DIESEL else "HYDROGEN FUEL CELL")
    if not _check(listing != null, "source is not purchasable in the normal shop: " + item):
        return false
    listing.pressed.emit()
    await _frames(2)
    var button := _button(row, action)
    if not _check(button != null, "missing %s for %s" % [action, item]):
        return false
    button.pressed.emit()
    await _frames(2)
    return true

func _capture(name: String) -> bool:
    var folder := "user://campus-asset-proof"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    var img := get_tree().root.get_texture().get_image()
    return _check(img != null and not img.is_empty() and img.save_png("%s/%s.png" % [folder, name]) == OK, "cannot capture " + name)

func _run() -> void:
    var tree := get_tree()
    await _frames(5)
    var menu := tree.current_scene
    var start := _button(menu, "START MINING RACE") if menu != null else null
    if not _check(start != null, "default menu did not launch"):
        return
    start.pressed.emit()
    await _frames(15)
    var world := tree.current_scene as Node2D
    if not _check(world != null and world.scene_file_path == "res://scenes/world.tscn", "wrong world"):
        return
    var inventory := world.get("infrastructure_inventory") as InfrastructureInventory
    if not _check(inventory != null, "no campaign inventory"):
        return
    var company: Dictionary = world.get("player")
    # Seed purchase money in the probe only. The buttons still charge list prices.
    company["cash"] = 50_000_000.0
    var initial_cash := float(company["cash"])
    var initial_mw := float(company["mw"])
    var diesel_price := float(inventory.item(DIESEL)["price"])
    var hydrogen_price := float(inventory.item(HYDROGEN)["price"])
    var diesel_mw := float(inventory.item_resource(DIESEL).power_output_mw)
    var hydrogen_mw := float(inventory.item_resource(HYDROGEN).power_output_mw)
    var hq: Vector2 = world.call("_player_hq_center")
    var origin: Vector2 = world.call("_energy_campus_origin")
    var area := origin + Vector2(135, -160)
    world.set("rep_pos", origin + Vector2(0, 65))
    world.set_meta("hashrace_whole_map_capture_camera", true)
    world.set_meta("hashrace_whole_map_camera_target", area)
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 1.65)
    var graphical := DisplayServer.get_name() != "headless"

    if not await _use_inventory(world, inventory, DIESEL, "BUY + DEPLOY"):
        return
    if not _check(inventory.deployed_quantity(DIESEL) == 1 and is_equal_approx(float(company["mw"]), initial_mw + diesel_mw), "diesel purchase did not add a deployed power unit"):
        return
    if not await _use_inventory(world, inventory, HYDROGEN, "BUY + DEPLOY"):
        return
    if not _check(inventory.deployed_quantity(HYDROGEN) == 1 and is_equal_approx(float(company["mw"]), initial_mw + diesel_mw + hydrogen_mw) and is_equal_approx(float(company["cash"]), initial_cash - diesel_price - hydrogen_price), "hydrogen purchase did not add power and charge the displayed prices"):
        return
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var diesel_cell := Vector2i(-1, -1)
    var hydrogen_cell := Vector2i(-1, -1)
    var previous_owned: Array = []
    var old_hydrogen_center := Vector2.ZERO
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        var diesel: Rect2 = world.get("v165_diesel_rect")
        var hydrogen: Rect2 = world.get("hydrogen_rect")
        var diesel_foot: Rect2 = world.get("v165_diesel_footprint")
        var hydrogen_foot: Rect2 = world.get("hydrogen_foot")
        diesel_cell = nav.world_to_cell(diesel_foot.get_center())
        hydrogen_cell = nav.world_to_cell(hydrogen_foot.get_center())
        old_hydrogen_center = hydrogen_foot.get_center()
        previous_owned = (world.get("hydrogen_owned_cells") as Array).duplicate()
        if not _check(diesel.size.x > 0.0 and hydrogen.size.x > 0.0 and not diesel.intersects(hydrogen) and not nav.is_walkable(diesel_cell) and not nav.is_walkable(hydrogen_cell), "both purchased sprites must appear separately with solid equipment feet"):
            return
        if not _capture("diesel-hydrogen-deployed"):
            return
    if not await _use_inventory(world, inventory, DIESEL, "STORE 1"):
        return
    if not _check(inventory.stored_quantity(DIESEL) == 1 and inventory.deployed_quantity(DIESEL) == 0 and world.call("_v114_primary_energy_id", hq) == HYDROGEN and is_equal_approx(float(company["mw"]), initial_mw + hydrogen_mw), "storing diesel should expose the active hydrogen unit and remove only diesel MW"):
        return
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        var new_hydrogen: Rect2 = world.get("hydrogen_foot")
        var rebuilt := new_hydrogen.size.x > 0.0 and new_hydrogen.get_center().distance_to(old_hydrogen_center) >= 100.0
        var remaining: Array = []
        for cell in previous_owned:
            if not nav.is_walkable(cell):
                remaining.append(cell)
        if not _check(rebuilt and not nav.world_is_walkable(new_hydrogen.get_center()) and remaining.is_empty(), "hydrogen slot/owned-footprint mismatch: old=%s new=%s previous_owned=%s still_blocked=%s" % [old_hydrogen_center, new_hydrogen, previous_owned, remaining]):
            return
        if not _capture("hydrogen-primary"):
            return
    if not await _use_inventory(world, inventory, HYDROGEN, "STORE 1"):
        return
    if not _check(inventory.stored_quantity(HYDROGEN) == 1 and inventory.deployed_quantity(HYDROGEN) == 0 and is_equal_approx(float(company["mw"]), initial_mw), "storing hydrogen should restore baseline power"):
        return
    if graphical and not _check((world.get("hydrogen_owned_cells") as Array).is_empty() and (world.get("v165_diesel_owned_blocked_cells") as Array).is_empty(), "stored equipment left invisible collision"):
        return
    print("CAMPUS ASSET PROOF PASS: menu, two real purchases, recorded cash and MW, storage; display=", DisplayServer.get_name())
    tree.quit(0)
