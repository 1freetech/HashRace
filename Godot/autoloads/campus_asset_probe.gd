extends Node
## Makes real in-game purchases on the actual desktop executable.

const ARG := "--campus-asset-proof"
const DIESEL := "diesel_generator"
const HYDROGEN := "hydrogen_fuel_cell"
const OIL := "oil_field"
const PumpArt = preload("res://scripts/oil_pumpjack.gd")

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
    var names := {DIESEL:"DIESEL GENERATOR", HYDROGEN:"HYDROGEN FUEL CELL", OIL:"OIL FIELD + GENERATOR"}
    var listing := _button(row, names.get(item, ""))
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
    if not await _pumpjack(world, inventory, company, initial_mw, graphical):
        return
    print("CAMPUS ASSET PROOF PASS: power purchases, cash/MW, displacement, four pumpjack views, owned-cell storage and redeploy; display=", DisplayServer.get_name())
    tree.quit(0)

func _pumpjack(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, baseline_mw: float, graphical: bool) -> bool:
    var price := float(inventory.item(OIL)["price"])
    var cash := float(company["cash"])
    var output := float(inventory.item_resource(OIL).power_output_mw)
    company["cash"] = price - 1.0
    world.call("_activate_workspace", "infrastructure")
    var row := world.get("action_row") as HBoxContainer
    for label in ["ENERGY MARKET", "MORE SOURCES", "OIL 25 MW", "BUY + DEPLOY"]:
        await _frames(2)
        var button := _button(row, label)
        if not _check(button != null, "Oil Field missing from normal market route at " + label):
            return false
        button.pressed.emit()
    await _frames(2)
    if not _check(inventory.quantity(OIL) == 0 and float(company["cash"]) == price - 1.0, "an unaffordable pumpjack must not be bought or charge cash"):
        return false
    company["cash"] = cash
    if not await _use_inventory(world, inventory, OIL, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("pumpjack_pad")
    var footprint: Array = (world.get("pumpjack_owned_cells") as Array).duplicate()
    if not _check(inventory.deployed_quantity(OIL) == 1 and anchor != Vector2.ZERO and not footprint.is_empty() and is_equal_approx(float(company["mw"]), baseline_mw + output) and is_equal_approx(float(company["cash"]), cash - price), "oil deployment did not buy one functional unit on a clear pad"):
        return false
    if not _check(not inventory.purchase_and_deploy(OIL, company) and is_equal_approx(float(company["cash"]), cash - price), "duplicate pad purchase charged cash"):
        return false
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var hq: Vector2 = world.call("_player_hq_center")
    var unrelated_cell: Vector2i = nav.world_to_cell(hq)
    var original_walkability: bool = nav.is_walkable(unrelated_cell)
    world.set("rep_pos", anchor + Vector2(12, 86))
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(4, -12))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.0)
    var regions := {}
    var frames := ["UP", "DOWN", "LEFT", "RIGHT"]
    for i in range(frames.size()):
        if i > 0 and not await _use_inventory(world, inventory, OIL, "TURN " + frames[i]):
            return false
        var art := PumpArt.texture(i)
        if not _check(int(world.get("pumpjack_facing")) == i and art != null and world.get("pumpjack_pad") == anchor and (world.get("pumpjack_owned_cells") as Array) == footprint, "rotation must keep position and footprint"):
            return false
        regions[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("pumpjack_rect") == PumpArt.destination(anchor), "purchased pumpjack did not draw"):
                return false
            if not _capture("pumpjack-" + frames[i].to_lower()):
                return false
    if not _check(regions.size() == 4, "art must supply four distinct regions"):
        return false
    for cell in footprint:
        if not _check(not nav.is_walkable(cell), "pumpjack plinth does not block walking"):
            return false
    if not await _use_inventory(world, inventory, OIL, "STORE 1"):
        return false
    if not _check(is_equal_approx(float(company["mw"]), baseline_mw) and inventory.stored_quantity(OIL) == 1 and world.get("pumpjack_pad") == Vector2.ZERO and nav.is_walkable(unrelated_cell) == original_walkability, "storage did not remove only the pumpjack and its capacity"):
        return false
    for cell in footprint:
        if not _check(nav.is_walkable(cell), "storage failed to release its own collision"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _check(world.get("pumpjack_rect") == Rect2(), "stored pumpjack visible") or not _capture("pumpjack-stored"):
            return false
    if not await _use_inventory(world, inventory, OIL, "DEPLOY STORED"):
        return false
    return _check(inventory.deployed_quantity(OIL) == 1 and is_equal_approx(float(company["mw"]), baseline_mw + output) and is_equal_approx(float(company["cash"]), cash - price), "redeploy must restore power without rebuying the equipment")
