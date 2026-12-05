extends Node
## Makes real in-game purchases on the actual desktop executable.

const OWNER_ARG := "--owner-modules-proof"
const OwnerModuleArt = preload("res://scripts/owner_campus_module_art.gd")
const ARG := "--campus-asset-proof"
const KVA_ARG := "--kva-transformer-proof"
const Kva = preload("res://scripts/kva_transformer_art.gd")
const KVA := Kva.ITEM_ID
const FUEL_ARG := "--fuel-reserve-proof"
const DIESEL := "diesel_generator"
const HYDROGEN := "hydrogen_fuel_cell"
const OIL := "oil_field"
const GEOTHERMAL := "geothermal_generator"
const LpgArt = preload("res://scripts/lpg_generator_art.gd")
const LPG := LpgArt.ITEM_ID
const MethaneArt = preload("res://scripts/methane_generator_art.gd")
const METHANE := MethaneArt.ITEM_ID
const CoalArt = preload("res://scripts/coal_plant_art.gd")
const COAL := CoalArt.ITEM_ID
const DryCooler = preload("res://scripts/dry_cooler_art.gd")
const HydroLoop = preload("res://scripts/hydro_loop_art.gd")
const LOOP := HydroLoop.ITEM_ID
const Substation = preload("res://scripts/electrical_substation_art.gd")
const SUBSTATION := Substation.ITEM_ID
const Backup = preload("res://scripts/backup_generator_art.gd")
const BACKUP := Backup.ITEM_ID
const FuelTank = preload("res://scripts/fuel_tank_art.gd")
const TANK := FuelTank.ITEM_ID
const COOLER := DryCooler.ITEM_ID
const AiRack = preload("res://scripts/ai_operations_rack_art.gd")
const RACK := AiRack.ITEM_ID
const HallArt = preload("res://scripts/modular_mining_hall.gd")
const GeothermalArt = preload("res://scripts/geothermal_plant.gd")
const Placement = preload("res://scripts/campus_npc_placement.gd")
const WorldScale = preload("res://scripts/world_scale_rules.gd")
const PumpArt = preload("res://scripts/oil_pumpjack.gd")

func _ready() -> void:
    if OS.get_cmdline_user_args().has(OWNER_ARG):
        call_deferred("_run_owner_modules_proof")
    elif OS.get_cmdline_user_args().has(KVA_ARG):
        call_deferred("_run_kva_proof")
    elif OS.get_cmdline_user_args().has(FUEL_ARG):
        call_deferred("_run_fuel_proof")
    elif OS.get_cmdline_user_args().has(ARG):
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
    var names := {DIESEL:"DIESEL GENERATOR", HYDROGEN:"HYDROGEN FUEL CELL", OIL:"OIL FIELD + GENERATOR", GEOTHERMAL:"GEOTHERMAL POWER BLOCK", LPG:"LPG 6 MW", METHANE:"METHANE 8 MW", COAL:"COAL 40 MW", COOLER:"C-01 DRY COOLER", RACK:"AI OPERATIONS RACK", LOOP:"HYDRO COOLING LOOP", SUBSTATION:"ELECTRICAL SUBSTATION", BACKUP:"POWER CONTAINER"}
    var route := ["ENERGY MARKET", "MORE SOURCES", names[COAL]] if item == COAL else ["ENERGY MARKET" if item == LPG else "DIESEL / HYDROGEN", names.get(item, "")]
    if item in [COOLER, RACK, LOOP, SUBSTATION]:
        route = ["FACILITIES", names[item]]
    elif item == KVA:
        route = ["FACILITIES", names[SUBSTATION], "KVA TRANSFORMER"]
    elif item == TANK:
        route = ["DIESEL / HYDROGEN", names[DIESEL], "FUEL RESERVE"]
    elif item == BACKUP:
        route = [names[item]]
    for label in route:
        var listing := _button(row, label)
        if not _check(listing != null, "source is not purchasable in the normal shop: " + label):
            return false
        if item in [LPG, METHANE, COAL, COOLER, RACK, LOOP, SUBSTATION, BACKUP, TANK, KVA] and DisplayServer.get_name() != "headless" and not _check(get_tree().root.get_visible_rect().encloses(listing.get_global_rect()), "Power shop button is off screen: " + label):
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
    var world := get_tree().current_scene
    if not _check(world != null and not world.call("_negotiation_is_active"), "unrelated negotiation obscured " + name):
        return false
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
    # The exported visual probe may take longer than the live offer timer on
    # slower render workers. Postpone that unrelated random overlay in the
    # probe only so the actual rendered power equipment stays visible.
    world.set("computer_offer_next_seconds", 3600.0)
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
    if not await _geothermal(world, inventory, company, initial_mw, graphical):
        return
    if not await _dedicated_source(world, inventory, company, graphical, LpgArt, "lpg", 6.0, 5.7):
        return
    if not await _dedicated_source(world, inventory, company, graphical, MethaneArt, "methane", 8.0, 7.36):
        return
    if not await _dedicated_source(world, inventory, company, graphical, CoalArt, "coal", 40.0, 34.4):
        return
    if not await _dry_cooler(world, inventory, company, graphical):
        return
    if not await _ai_rack(world, inventory, company, graphical):
        return
    if not await _hydro_loop(world, inventory, company, graphical):
        return
    if not await _substation(world, inventory, company, graphical):
        return
    if not await _backup(world, inventory, company, graphical):
        return
    print("CAMPUS ASSET PROOF PASS: power container cash, 2 MW rated, 0.70 MW average, four views and owned pad; electrical substation cash, modeled uptime and no added MW; hydro loop cash, 1.2 MW thermal, independent pad and storage; AI rack cash, 35 kW load, 30 kW heat, uptime bonus and clean storage; dry cooler cash, 450 kW cooling, lower heat, no generation and clean storage; coal cash, 40 MW, 34.4 MW average, four views and independent pad; methane cash, 8 MW, 7.36 MW average, four views and independent pad; LPG cash, 6 MW, 5.7 MW average, four views, separate pad and storage; geothermal cash, 25 MW, 23.25 MW average, four views, independent pads; power purchases, cash/MW, displacement, four pumpjack views, owned-cell storage and redeploy; display=", DisplayServer.get_name())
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

func _geothermal(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, baseline_mw: float, graphical: bool) -> bool:
    var item = inventory.item_resource(GEOTHERMAL)
    var geo_price: float = item.price
    var initial_cash := float(company["cash"])
    var initial_average := inventory.current_energy_output_mw()
    var nav: Variant = world.get("grid_nav")
    var panel := world.get("dialog_panel") as Control
    var row := world.get("action_row") as HBoxContainer
    # Reserve the expansion hall first. Its original C-01 footprint stays live.
    world.call("_activate_workspace", "infrastructure")
    for label in ["FACILITIES", "BUY + DEPLOY HALL"]:
        await _frames(2)
        var action := _button(row, label)
        if not _check(action != null, "facility market routing missing at " + label):
            return false
        action.pressed.emit()
    await _frames(2)
    if not _check(inventory.deployed_quantity(HallArt.ITEM_ID) == 1, "could not buy hall before geothermal"):
        return false
    var hall_slots := int(company["machine_capacity"])
    var after_hall_cash := float(company["cash"])
    var oil_cells: Array = (world.get("pumpjack_owned_cells") as Array).duplicate()
    var oil_pad: Vector2 = world.get("pumpjack_pad")
    var oil_mw := float(inventory.item_resource(OIL).power_output_mw)
    if not _check(after_hall_cash < initial_cash and hall_slots >= 1200 and oil_pad != Vector2.ZERO, "oil and hall need to be present for the geothermal overlap test"):
        return false
    company["cash"] = geo_price - 1.0
    world.call("_activate_workspace", "infrastructure")
    for label in ["ENERGY MARKET", "MORE SOURCES", "GEOTHERMAL 25 MW", "BUY + DEPLOY"]:
        await _frames(2)
        var action := _button(row, label)
        if not _check(action != null, "geothermal market routing missing at " + label):
            return false
        # Buttons must be clickable, not merely present in the control tree.
        if graphical and not _check(get_tree().root.get_visible_rect().encloses(action.get_global_rect()), "geothermal market button is off screen: " + label):
            return false
        action.pressed.emit()
    await _frames(2)
    if not _check(inventory.quantity(GEOTHERMAL) == 0 and is_equal_approx(float(company["cash"]), geo_price - 1.0), "unaffordable geothermal purchase changed funds or stock"):
        return false
    company["cash"] = after_hall_cash
    # Also prove inventory cannot charge for a deployment rejected by the map.
    var map_guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var rejected := not inventory.purchase_and_deploy(GEOTHERMAL, company)
    inventory.campus_pad_available = map_guard
    if not _check(rejected and inventory.quantity(GEOTHERMAL) == 0 and is_equal_approx(float(company["cash"]), after_hall_cash), "a rejected pad must not charge cash or create stock"):
        return false

    if not await _use_inventory(world, inventory, GEOTHERMAL, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("geothermal_pad")
    var cells: Array = (world.get("geothermal_owned_cells") as Array).duplicate()
    if not _check(inventory.deployed_quantity(GEOTHERMAL) == 1 and anchor != Vector2.ZERO and not cells.is_empty() and is_equal_approx(float(company["cash"]), after_hall_cash - geo_price) and is_equal_approx(float(company["mw"]), baseline_mw + oil_mw + 25.0) and is_equal_approx(inventory.current_energy_output_mw() - initial_average, 23.25), "geothermal cash, deployed capacity or average output is incorrect"):
        return false
    var geo_rect := GeothermalArt.destination(anchor)
    var origin: Vector2 = world.call("_energy_campus_origin")
    var hall_center: Vector2 = world.call("_v168_container_position", origin)
    var cap: float = world.call("_v114_capacity_mw_for_site", world.call("_player_hq_center"))
    var container_size: Vector2 = world.call("_v128_container_size", cap)
    if not _check(not geo_rect.intersects(PumpArt.destination(oil_pad)) and not geo_rect.intersects(HallArt.destination(hall_center, container_size)), "geothermal art overlaps the installed hall or oil plant"):
        return false
    for raw_bounds in world.call("_archive_prop_visual_bounds"):
        if not _check(not geo_rect.intersects(raw_bounds), "geothermal sprite overlaps an independently rendered archive prop"):
            return false
    if not _check(not inventory.purchase_and_deploy(GEOTHERMAL, company) and is_equal_approx(float(company["cash"]), after_hall_cash - geo_price), "duplicate geothermal pad charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in oil_cells, "geothermal cells are not solid and exclusively owned"):
            return false
    var view_position := _find_power_view_position(world, anchor, nav, geo_rect)
    if not _check(view_position != Vector2.INF, "no reachable clear ground beside the deployed geothermal unit"):
        return false
    world.set("rep_pos", view_position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(3, -30))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.0)
    var frames := ["UP", "DOWN", "LEFT", "RIGHT"]
    var regions := {}
    for i in range(frames.size()):
        if i > 0 and not await _use_inventory(world, inventory, GEOTHERMAL, "TURN " + frames[i]):
            return false
        var art := GeothermalArt.texture(i)
        if not _check(art != null and int(world.get("geothermal_facing")) == i and world.get("geothermal_pad") == anchor and world.get("geothermal_owned_cells") == cells, "geothermal turning moved the unit or its collision"):
            return false
        regions[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("geothermal_rect") == geo_rect, "geothermal sprite was not drawn in the live game") or not _capture("geothermal-" + frames[i].to_lower()):
                return false
    if not _check(regions.size() == 4, "geothermal art did not supply distinct frames"):
        return false

    if not await _use_inventory(world, inventory, GEOTHERMAL, "STORE 1"):
        return false
    if not _check(world.get("geothermal_pad") == Vector2.ZERO and inventory.stored_quantity(GEOTHERMAL) == 1 and is_equal_approx(float(company["mw"]), baseline_mw + oil_mw) and is_equal_approx(inventory.current_energy_output_mw(), initial_average), "storage did not remove geothermal output and leave oil output"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "geothermal storage left collision behind"):
            return false
    for cell in oil_cells:
        if not _check(not nav.is_walkable(cell), "geothermal storage cleared oil collision"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _check(world.get("geothermal_rect") == Rect2(), "stored geothermal plant remains visible") or not _capture("geothermal-stored"):
            return false

    # Reverse deployment order: first stored geothermal, then the existing oil.
    if not await _use_inventory(world, inventory, OIL, "STORE 1") or not await _use_inventory(world, inventory, GEOTHERMAL, "DEPLOY STORED"):
        return false
    var again: Vector2 = world.get("geothermal_pad")
    var again_cells: Array = (world.get("geothermal_owned_cells") as Array).duplicate()
    if not await _use_inventory(world, inventory, OIL, "DEPLOY STORED"):
        return false
    var oil_again: Vector2 = world.get("pumpjack_pad")
    if not _check(inventory.deployed_quantity(GEOTHERMAL) == 1 and again != Vector2.ZERO and oil_again != Vector2.ZERO and not GeothermalArt.destination(again).intersects(PumpArt.destination(oil_again)) and int(company["machine_capacity"]) == hall_slots and world.get("geothermal_owned_cells") == again_cells and is_equal_approx(float(company["mw"]), baseline_mw + oil_mw + 25.0) and is_equal_approx(float(company["cash"]), after_hall_cash - geo_price), "reverse-order redeployment changes pads, machines, cash or capacity"):
        return false
    for cell in again_cells:
        if not _check(not nav.is_walkable(cell), "oil redeployment cleared geothermal collision"):
            return false
    if graphical:
        var middle := (again + oil_again) * 0.5
        world.set("rep_pos", middle + Vector2(5, 64))
        world.set_meta("hashrace_whole_map_camera_target", middle + Vector2(0, -30))
        world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 0.9)
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _check(world.get("geothermal_rect") == GeothermalArt.destination(again) and world.get("pumpjack_rect") == PumpArt.destination(oil_again), "coexisting equipment did not render"):
            return false
        if not _capture("geothermal-and-oil"):
            return false
    return true


func _dedicated_source(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool, module: GDScript, key: String, nameplate_delta: float, average_delta: float) -> bool:
    var item: String = module.ITEM_ID
    var price: float = inventory.item_resource(item).price
    var cash := float(company["cash"])
    var baseline := float(company["mw"])
    var average := inventory.current_energy_output_mw()
    var nav: Variant = world.get("grid_nav")
    var panel := world.get("dialog_panel") as Control
    var geo_pad: Vector2 = world.get("geothermal_pad")
    var oil_pad: Vector2 = world.get("pumpjack_pad")
    var neighbors: Array = world.get("geothermal_owned_cells") + world.get("pumpjack_owned_cells")
    var previous_lpg_pad: Vector2 = world.get("lpg_pad")
    var previous_methane_pad: Vector2 = world.get("methane_pad")
    var preceding_main_source: String = world.call("_v114_primary_energy_id", world.call("_player_hq_center"))
    if item == COAL:
        neighbors.append_array(world.get("methane_owned_cells"))
    if item in [METHANE, COAL]:
        neighbors.append_array(world.get("lpg_owned_cells"))
    var origin: Vector2 = world.call("_energy_campus_origin")
    var hall_center: Vector2 = world.call("_v168_container_position", origin)
    var capacity: float = world.call("_v114_capacity_mw_for_site", world.call("_player_hq_center"))
    var hall_size: Vector2 = world.call("_v128_container_size", capacity)
    var fixed_bounds: Array[Rect2] = [GeothermalArt.destination(geo_pad), PumpArt.destination(oil_pad), HallArt.destination(hall_center, hall_size)]
    if item in [METHANE, COAL]:
        fixed_bounds.append(LpgArt.destination(previous_lpg_pad))
    if item == COAL:
        fixed_bounds.append(MethaneArt.destination(previous_methane_pad))
    for bounds in world.call("_archive_prop_visual_bounds"):
        fixed_bounds.append(bounds)
    if not _check(geo_pad != Vector2.ZERO and oil_pad != Vector2.ZERO and inventory.deployed_quantity(HallArt.ITEM_ID) == 1, "preceding installs missing"):
        return false

    company["cash"] = price - 1.0
    if not await _use_inventory(world, inventory, item, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(item) == 0 and is_equal_approx(float(company["cash"]), price - 1.0) and is_equal_approx(float(company["mw"]), baseline), key + ": insufficient-cash purchase changed stock, cash or nameplate output"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var rejected := not inventory.purchase_and_deploy(item, company)
    inventory.campus_pad_available = guard
    if not _check(rejected and inventory.quantity(item) == 0 and is_equal_approx(float(company["cash"]), cash), key + ": unavailable pad still accepted payment"):
        return false

    if not await _use_inventory(world, inventory, item, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get(key + "_pad")
    var cells: Array = (world.get(key + "_owned_cells") as Array).duplicate()
    if not _check(inventory.deployed_quantity(item) == 1 and anchor != Vector2.ZERO and not cells.is_empty() and is_equal_approx(float(company["cash"]), cash - price) and is_equal_approx(float(company["mw"]), baseline + nameplate_delta) and is_equal_approx(inventory.current_energy_output_mw() - average, average_delta), key + ": did not charge list price or supply expected nameplate/average output"):
        return false
    if item == COAL and not _check(previous_methane_pad != Vector2.ZERO and preceding_main_source == world.call("_v114_primary_energy_id", world.call("_player_hq_center")) and COAL not in world.call("_v117_deployed_energy_ids"), "Coal duplicated or replaced the contracted power visual"):
        return false
    var rect: Rect2 = module.destination(anchor)
    for bounds in fixed_bounds:
        if not _check(not rect.intersects(bounds), key + ": art overlaps previously deployed or archive equipment"):
            return false
    if not _check(not inventory.purchase_and_deploy(item, company) and is_equal_approx(float(company["cash"]), cash - price), "duplicate item deployment charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in neighbors, key + ": foundation is not solid and independently owned"):
            return false

    var view_position := _find_power_view_position(world, anchor, nav, rect)
    if not _check(view_position != Vector2.INF, key + ": generator cannot be reached on foot"):
        return false
    world.set("rep_pos", view_position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -26))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
    var regions := {}
    for i in range(module.FACINGS.size()):
        var facing: String = module.FACINGS[i]
        if i > 0 and not await _use_inventory(world, inventory, item, "TURN " + facing):
            return false
        var art: AtlasTexture = module.texture(i)
        if not _check(art != null and int(world.get(key + "_facing")) == i and world.get(key + "_pad") == anchor and world.get(key + "_owned_cells") == cells, "turning the item art changed the pad"):
            return false
        regions[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get(key + "_rect") == rect, key + ": art not drawn on the live map") or not _capture(key + "-" + facing.to_lower()):
                return false
    if not _check(regions.size() == 4, key + ": art does not have four distinct views"):
        return false

    if not await _use_inventory(world, inventory, item, "STORE 1"):
        return false
    if not _check(world.get(key + "_pad") == Vector2.ZERO and world.get(key + "_rect") == Rect2() and inventory.stored_quantity(item) == 1 and is_equal_approx(float(company["mw"]), baseline) and is_equal_approx(inventory.current_energy_output_mw(), average), "stored item was visible or kept producing power"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), key + ": storage left a stale blocked cell"):
            return false
    for cell in neighbors:
        if not _check(not nav.is_walkable(cell), key + ": storage cleared someone else's pad"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _capture(key + "-stored"):
            return false
    if not await _use_inventory(world, inventory, item, "DEPLOY STORED"):
        return false
    return _check(inventory.deployed_quantity(item) == 1 and world.get(key + "_pad") != Vector2.ZERO and is_equal_approx(float(company["cash"]), cash - price) and is_equal_approx(float(company["mw"]), baseline + nameplate_delta) and world.get("pumpjack_pad") == oil_pad and world.get("geothermal_pad") == geo_pad and (item not in [METHANE, COAL] or world.get("lpg_pad") == previous_lpg_pad) and (item != COAL or world.get("methane_pad") == previous_methane_pad), key + ": redeployment repurchased equipment or disturbed other pads")


func _dry_cooler(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool) -> bool:
    var initial_machines := int(company["machines"])
    # Use a thermal load above ambient but below the model's ceiling.
    var sample := maxi(16, initial_machines)
    company["machines"] = sample
    var temp: float = world.call("_facility_temperature_c")
    while temp < 35.0 and sample < 8192:
        sample *= 2
        company["machines"] = sample
        temp = world.call("_facility_temperature_c")
    if not _check(temp >= 35.0 and temp < 90.0, "could not set a test load inside the linear thermal range"):
        return false
    var cash := float(company["cash"])
    var mw := float(company["mw"])
    var cap := inventory.total_cooling_capacity_mw()
    var generation := inventory.current_energy_output_mw()
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var neighbor_cells: Array = world.get("coal_owned_cells") + world.get("lpg_owned_cells") + world.get("methane_owned_cells") + world.get("geothermal_owned_cells") + world.get("pumpjack_owned_cells")
    if not _check(not neighbor_cells.is_empty(), "missing coexisting systems before cooler test"):
        return false
    company["cash"] = 71999.0
    if not await _use_inventory(world, inventory, COOLER, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(COOLER) == 0 and company["cash"] == 71999.0, "unaffordable cooling unit changed cash or inventory"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var denied := not inventory.purchase_and_deploy(COOLER, company)
    inventory.campus_pad_available = guard
    if not _check(denied and company["cash"] == cash and inventory.quantity(COOLER) == 0, "unavailable cooler pad still allowed payment"):
        return false
    if not await _use_inventory(world, inventory, COOLER, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("cooler_pad")
    var rect := DryCooler.destination(anchor)
    var cells: Array = (world.get("cooler_owned_cells") as Array).duplicate()
    if not _check(anchor != Vector2.ZERO and not cells.is_empty() and inventory.deployed_quantity(COOLER) == 1 and company["cash"] == cash - 72000.0 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap + 0.45) and is_equal_approx(world.call("_facility_temperature_c"), temp - 2.34) and is_equal_approx(inventory.current_energy_output_mw(), generation) and company["mw"] == mw, "cooler did not charge, cool, or leave power generation unchanged"):
        return false
    if not _check(not inventory.purchase_and_deploy(COOLER, company) and company["cash"] == cash - 72000.0, "duplicate cooler charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in neighbor_cells, "cooler footprint is not independently solid"):
            return false
    for bounds in world.call("_archive_prop_visual_bounds"):
        if not _check(not rect.intersects(bounds), "cooler overlaps archive props"):
            return false
    var position := _find_power_view_position(world, anchor, nav, rect)
    if not _check(position != Vector2.INF, "dry cooler has no walkable approach"):
        return false
    world.set("rep_pos", position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -38))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
    var frames := {}
    for index in range(4):
        var rotation := (index + 2) % 4
        var facing: String = DryCooler.FACINGS[rotation]
        if index > 0 and not await _use_inventory(world, inventory, COOLER, "TURN " + facing):
            return false
        var art := DryCooler.texture(rotation)
        if not _check(art != null and world.get("cooler_facing") == rotation and world.get("cooler_pad") == anchor and world.get("cooler_owned_cells") == cells, "cooler rotation altered the service platform"):
            return false
        frames[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("cooler_rect") == rect, "cooler not drawn in current scene") or not _capture("dry-cooler-" + facing.to_lower()):
                return false
    if not _check(frames.size() == 4, "missing an approved cooler direction"):
        return false
    if not await _use_inventory(world, inventory, COOLER, "STORE 1"):
        return false
    if not _check(world.get("cooler_pad") == Vector2.ZERO and world.get("cooler_rect") == Rect2() and inventory.stored_quantity(COOLER) == 1 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap) and is_equal_approx(world.call("_facility_temperature_c"), temp), "stored cooler kept cooling or rendering"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "stored cooler left a solid cell"):
            return false
    for cell in neighbor_cells:
        if not _check(not nav.is_walkable(cell), "storing the cooler cleared a different system"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _capture("dry-cooler-stored"):
            return false
    if not await _use_inventory(world, inventory, COOLER, "DEPLOY STORED"):
        return false
    var ok: bool = inventory.deployed_quantity(COOLER) == 1 and world.get("cooler_pad") != Vector2.ZERO and company["cash"] == cash - 72000.0 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap + 0.45) and is_equal_approx(inventory.current_energy_output_mw(), generation)
    company["machines"] = initial_machines
    return _check(ok, "redeploying a stored cooler charged again or failed to restore cooling")


func _ai_rack(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool) -> bool:
    var initial_machines := int(company["machines"])
    # Use a thermal load above ambient but below the model's ceiling.
    var sample := maxi(16, initial_machines)
    company["machines"] = sample
    var temp: float = world.call("_facility_temperature_c")
    while temp < 35.0 and sample < 8192:
        sample *= 2
        company["machines"] = sample
        temp = world.call("_facility_temperature_c")
    if not _check(temp >= 35.0 and temp < 90.0, "could not set a test load inside the linear thermal range"):
        return false
    var cash := float(company["cash"])
    var mw := float(company["mw"])
    var cap := inventory.total_cooling_capacity_mw()
    var load := inventory.total_deployed_miner_load_mw()
    var heat := inventory.total_deployed_heat_mw()
    var uptime := inventory.deployed_uptime_bonus()
    var effective_load: float = world.call("_machine_load_kw")
    var generation := inventory.current_energy_output_mw()
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var neighbor_cells: Array = world.get("coal_owned_cells") + world.get("lpg_owned_cells") + world.get("methane_owned_cells") + world.get("geothermal_owned_cells") + world.get("pumpjack_owned_cells") + world.get("cooler_owned_cells")
    if not _check(not neighbor_cells.is_empty(), "missing coexisting systems before rack test"):
        return false
    company["cash"] = 164999.0
    if not await _use_inventory(world, inventory, RACK, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(RACK) == 0 and company["cash"] == 164999.0, "unaffordable cooling unit changed cash or inventory"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var denied := not inventory.purchase_and_deploy(RACK, company)
    inventory.campus_pad_available = guard
    if not _check(denied and company["cash"] == cash and inventory.quantity(RACK) == 0, "unavailable rack pad still allowed payment"):
        return false
    if not await _use_inventory(world, inventory, RACK, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("ai_rack_pad")
    var rect := AiRack.destination(anchor)
    var cells: Array = (world.get("ai_rack_owned_cells") as Array).duplicate()
    if not _check(anchor != Vector2.ZERO and not cells.is_empty() and inventory.deployed_quantity(RACK) == 1 and company["cash"] == cash - 165000.0 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap) and is_equal_approx(inventory.total_deployed_miner_load_mw(), load + 0.035) and is_equal_approx(inventory.total_deployed_heat_mw(), heat + 0.030) and is_equal_approx(inventory.deployed_uptime_bonus(), uptime + 0.004) and is_equal_approx(world.call("_facility_temperature_c"), temp + 0.156) and is_equal_approx(world.call("_machine_load_kw"), effective_load + 35.0) and is_equal_approx(inventory.current_energy_output_mw(), generation) and company["mw"] == mw, "rack did not charge, change load and heat, or leave generation unchanged"):
        return false
    if not _check(not inventory.purchase_and_deploy(RACK, company) and company["cash"] == cash - 165000.0, "duplicate rack charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in neighbor_cells, "rack footprint is not independently solid"):
            return false
    for bounds in world.call("_archive_prop_visual_bounds"):
        if not _check(not rect.intersects(bounds), "rack overlaps archive props"):
            return false
    var position := _find_power_view_position(world, anchor, nav, rect)
    if not _check(position != Vector2.INF, "dry rack has no walkable approach"):
        return false
    world.set("rep_pos", position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -26))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
    var frames := {}
    for index in range(4):
        var rotation := index
        var facing: String = AiRack.FACINGS[rotation]
        if index > 0 and not await _use_inventory(world, inventory, RACK, "TURN " + facing):
            return false
        var art := AiRack.texture(rotation)
        if not _check(art != null and world.get("ai_rack_facing") == rotation and world.get("ai_rack_pad") == anchor and world.get("ai_rack_owned_cells") == cells, "rack rotation altered the service platform"):
            return false
        frames[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("ai_rack_rect") == rect, "rack not drawn in current scene") or not _capture("ai-rack-" + facing.to_lower()):
                return false
    if not _check(frames.size() == 4, "missing an approved rack direction"):
        return false
    if not await _use_inventory(world, inventory, RACK, "STORE 1"):
        return false
    if not _check(world.get("ai_rack_pad") == Vector2.ZERO and world.get("ai_rack_rect") == Rect2() and inventory.stored_quantity(RACK) == 1 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap) and is_equal_approx(world.call("_facility_temperature_c"), temp) and is_equal_approx(world.call("_machine_load_kw"), effective_load) and is_equal_approx(inventory.deployed_uptime_bonus(), uptime), "stored rack kept effects or rendering"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "stored rack left a solid cell"):
            return false
    for cell in neighbor_cells:
        if not _check(not nav.is_walkable(cell), "storing the rack cleared a different system"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _capture("ai-rack-stored"):
            return false
    if not await _use_inventory(world, inventory, RACK, "DEPLOY STORED"):
        return false
    var ok: bool = inventory.deployed_quantity(RACK) == 1 and world.get("ai_rack_pad") != Vector2.ZERO and company["cash"] == cash - 165000.0 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap) and is_equal_approx(inventory.total_deployed_miner_load_mw(), load + 0.035) and is_equal_approx(inventory.total_deployed_heat_mw(), heat + 0.030) and is_equal_approx(inventory.deployed_uptime_bonus(), uptime + 0.004) and is_equal_approx(inventory.current_energy_output_mw(), generation)
    company["machines"] = initial_machines
    return _check(ok, "redeploying a stored rack charged again or failed to restore load and heat")


func _find_power_view_position(world: Node2D, anchor: Vector2, nav, plant: Rect2) -> Vector2:
    var no_cover: Array[Rect2] = [plant]
    for bounds in world.call("_archive_prop_visual_bounds"):
        no_cover.append(bounds)
    var ground_origin: Vector2 = world.call("_energy_campus_origin")
    no_cover.append(Rect2(ground_origin + Vector2(-384, -332), Vector2(316, 272)))
    for data in world.get("entities"):
        var entity: Dictionary = data
        if WorldScale.is_building_kind(entity["kind"]):
            no_cover.append(WorldScale.visual_rect(entity["kind"], entity["pos"]))
    for offset in [Vector2(75, 42), Vector2(-75, 42), Vector2(56, 68), Vector2(-56, 68), Vector2(0, 78), Vector2(112, 15), Vector2(-112, 15), Vector2(88, -32), Vector2(-88, -32)]:
        var point: Vector2 = anchor + offset
        if not Placement.on_land(world, point) or nav.find_path(world.get("rep_pos"), point).is_empty():
            continue
        var figure := Rect2(point - Vector2(24, 28), Vector2(48, 72))
        var clear := true
        for bounds in no_cover:
            if figure.intersects(bounds):
                clear = false
                break
        if clear:
            return point
    return Vector2.INF

func _hydro_loop(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool) -> bool:
    var initial_machines := int(company["machines"])
    # Use a thermal load above ambient but below the model's ceiling.
    var sample := maxi(16, initial_machines)
    company["machines"] = sample
    var temp: float = world.call("_facility_temperature_c")
    while temp < 35.0 and sample < 8192:
        sample *= 2
        company["machines"] = sample
        temp = world.call("_facility_temperature_c")
    if not _check(temp >= 35.0 and temp < 90.0, "could not set a test load inside the linear thermal range"):
        return false
    var cash := float(company["cash"])
    var mw := float(company["mw"])
    var prev_efficiency := float(company.get("inventory_efficiency_multiplier", 1.0))
    var cooling_level := int(company["cooling_level"])
    var cap := inventory.total_cooling_capacity_mw()
    var generation := inventory.current_energy_output_mw()
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var neighbor_cells: Array = world.get("coal_owned_cells") + world.get("lpg_owned_cells") + world.get("methane_owned_cells") + world.get("geothermal_owned_cells") + world.get("pumpjack_owned_cells") + world.get("cooler_owned_cells") + world.get("ai_rack_owned_cells")
    if not _check(not neighbor_cells.is_empty(), "missing coexisting systems before loop test"):
        return false
    company["cash"] = 279999.0
    if not await _use_inventory(world, inventory, LOOP, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(LOOP) == 0 and company["cash"] == 279999.0, "unaffordable cooling unit changed cash or inventory"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var denied := not inventory.purchase_and_deploy(LOOP, company)
    inventory.campus_pad_available = guard
    if not _check(denied and company["cash"] == cash and inventory.quantity(LOOP) == 0, "unavailable loop pad still allowed payment"):
        return false
    if not await _use_inventory(world, inventory, LOOP, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("hydro_loop_pad")
    var rect := HydroLoop.destination(anchor)
    var cells: Array = (world.get("hydro_loop_owned_cells") as Array).duplicate()
    if not _check(anchor != Vector2.ZERO and not cells.is_empty() and inventory.deployed_quantity(LOOP) == 1 and company["cash"] == cash - 280000.0 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap + 1.2) and is_equal_approx(world.call("_facility_temperature_c"), temp - 6.24) and is_equal_approx(inventory.current_energy_output_mw(), generation) and company["mw"] == mw and company["cooling_level"] == cooling_level and is_equal_approx(float(company.get("inventory_efficiency_multiplier", 1.0)), prev_efficiency * 0.96), "loop did not charge, cool, or leave power generation unchanged"):
        return false
    if not _check(not inventory.purchase_and_deploy(LOOP, company) and company["cash"] == cash - 280000.0, "duplicate loop charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in neighbor_cells, "loop footprint is not independently solid"):
            return false
    for bounds in world.call("_archive_prop_visual_bounds"):
        if not _check(not rect.intersects(bounds), "loop overlaps archive props"):
            return false
    var bounds: Array[Rect2] = []
    bounds.assign(world.call("_archive_prop_visual_bounds"))
    var position: Vector2 = world.call("_hydro_loop_approach", anchor, bounds)
    if not _check(position != Vector2.INF and not nav.find_path(world.get("rep_pos"), position).is_empty(), "hydro loop has no walkable approach"):
        return false
    world.set("rep_pos", position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -38))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
    var frames := {}
    for index in range(4):
        var rotation := (index + 2) % 4
        var facing: String = HydroLoop.FACINGS[rotation]
        if index > 0 and not await _use_inventory(world, inventory, LOOP, "TURN " + facing):
            return false
        var art := HydroLoop.texture(rotation)
        if not _check(art != null and world.get("hydro_loop_facing") == rotation and world.get("hydro_loop_pad") == anchor and world.get("hydro_loop_owned_cells") == cells, "loop rotation altered the service platform"):
            return false
        frames[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("hydro_loop_rect") == rect, "loop not drawn in current scene") or not _capture("hydro-loop-" + facing.to_lower()):
                return false
    if not _check(frames.size() == 4, "missing an approved loop direction"):
        return false
    if not await _use_inventory(world, inventory, LOOP, "STORE 1"):
        return false
    if not _check(world.get("hydro_loop_pad") == Vector2.ZERO and world.get("hydro_loop_rect") == Rect2() and inventory.stored_quantity(LOOP) == 1 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap) and is_equal_approx(world.call("_facility_temperature_c"), temp) and is_equal_approx(float(company.get("inventory_efficiency_multiplier", 1.0)), prev_efficiency), "stored loop kept cooling or rendering"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "stored loop left a solid cell"):
            return false
    for cell in neighbor_cells:
        if not _check(not nav.is_walkable(cell), "storing the loop cleared a different system"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _capture("hydro-loop-stored"):
            return false
    if not await _use_inventory(world, inventory, LOOP, "DEPLOY STORED"):
        return false
    var ok: bool = inventory.deployed_quantity(LOOP) == 1 and world.get("hydro_loop_pad") != Vector2.ZERO and company["cash"] == cash - 280000.0 and is_equal_approx(inventory.total_cooling_capacity_mw(), cap + 1.2) and is_equal_approx(inventory.current_energy_output_mw(), generation)
    company["machines"] = initial_machines
    return _check(ok, "redeploying a stored loop charged again or failed to restore cooling")



func _substation(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool) -> bool:
    # Exercise marginal uptime below the model ceiling, independent of purchased generation.
    var initial_source := int(company["energy_idx"])
    var initial_cooling := int(company["cooling_level"])
    company["energy_idx"] = 4
    company["cooling_level"] = 0
    var cash := float(company["cash"])
    var mw := float(company["mw"])
    var old_bonus: float = inventory.deployed_uptime_bonus()
    var old_uptime: float = world.call("_uptime")
    var generation := inventory.current_energy_output_mw()
    var effective: float = world.call("_effective_available_mw")
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var neighbor_cells: Array = world.get("coal_owned_cells") + world.get("lpg_owned_cells") + world.get("methane_owned_cells") + world.get("geothermal_owned_cells") + world.get("pumpjack_owned_cells") + world.get("cooler_owned_cells") + world.get("ai_rack_owned_cells") + world.get("hydro_loop_owned_cells")
    if not _check(not neighbor_cells.is_empty(), "missing coexisting systems before substation test"):
        return false
    company["cash"] = 239999.0
    if not await _use_inventory(world, inventory, SUBSTATION, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(SUBSTATION) == 0 and company["cash"] == 239999.0, "unaffordable substation changed cash or inventory"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var denied := not inventory.purchase_and_deploy(SUBSTATION, company)
    inventory.campus_pad_available = guard
    if not _check(denied and company["cash"] == cash and inventory.quantity(SUBSTATION) == 0, "unavailable substation pad still allowed payment"):
        return false
    if not await _use_inventory(world, inventory, SUBSTATION, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("substation_pad")
    var rect := Substation.destination(anchor)
    var cells: Array = (world.get("substation_owned_cells") as Array).duplicate()
    if not _check(anchor != Vector2.ZERO and not cells.is_empty() and inventory.deployed_quantity(SUBSTATION) == 1 and company["cash"] == cash - 240000.0 and is_equal_approx(inventory.deployed_uptime_bonus(), old_bonus + 0.008) and is_equal_approx(world.call("_uptime"), minf(old_uptime + 0.008, 0.999)) and world.call("_uptime") > old_uptime and is_equal_approx(inventory.current_energy_output_mw(), generation) and is_equal_approx(world.call("_effective_available_mw"), effective) and company["mw"] == mw, "substation did not charge or improve uptime, or incorrectly added MW"):
        return false
    if not _check(not inventory.purchase_and_deploy(SUBSTATION, company) and company["cash"] == cash - 240000.0, "duplicate substation charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in neighbor_cells, "substation footprint is not independently solid"):
            return false
    for bounds in world.call("_archive_prop_visual_bounds"):
        if not _check(not rect.intersects(bounds), "substation overlaps archive props"):
            return false
    var bounds: Array[Rect2] = []
    bounds.assign(world.call("_archive_prop_visual_bounds"))
    var position: Vector2 = world.call("_substation_approach", anchor, bounds)
    if not _check(position != Vector2.INF and not nav.find_path(world.get("rep_pos"), position).is_empty(), "substation has no walkable approach"):
        return false
    world.set("rep_pos", position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -38))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
    var frames := {}
    for index in range(4):
        var rotation := (index + 2) % 4
        var facing: String = Substation.FACINGS[rotation]
        if index > 0 and not await _use_inventory(world, inventory, SUBSTATION, "TURN " + facing):
            return false
        var art := Substation.texture(rotation)
        if not _check(art != null and world.get("substation_facing") == rotation and world.get("substation_pad") == anchor and world.get("substation_owned_cells") == cells, "substation rotation altered the service platform"):
            return false
        frames[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("substation_rect") == rect, "substation not drawn in current scene") or not _capture("substation-" + facing.to_lower()):
                return false
    if not _check(frames.size() == 4, "missing an approved substation direction"):
        return false
    if not await _use_inventory(world, inventory, SUBSTATION, "STORE 1"):
        return false
    if not _check(world.get("substation_pad") == Vector2.ZERO and world.get("substation_rect") == Rect2() and inventory.stored_quantity(SUBSTATION) == 1 and is_equal_approx(inventory.deployed_uptime_bonus(), old_bonus) and is_equal_approx(world.call("_uptime"), old_uptime), "stored substation kept its effect or rendering"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "stored substation left a solid cell"):
            return false
    for cell in neighbor_cells:
        if not _check(not nav.is_walkable(cell), "storing the substation cleared a different system"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _capture("substation-stored"):
            return false
    if not await _use_inventory(world, inventory, SUBSTATION, "DEPLOY STORED"):
        return false
    var ok: bool = inventory.deployed_quantity(SUBSTATION) == 1 and world.get("substation_pad") != Vector2.ZERO and company["cash"] == cash - 240000.0 and is_equal_approx(inventory.deployed_uptime_bonus(), old_bonus + 0.008) and is_equal_approx(inventory.current_energy_output_mw(), generation) and is_equal_approx(world.call("_effective_available_mw"), effective)
    company["energy_idx"] = initial_source
    company["cooling_level"] = initial_cooling
    return _check(ok, "redeploying a stored substation charged again or did not restore reliability")


func _backup(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool) -> bool:
    # Exercise marginal uptime below the model ceiling, independent of purchased generation.
    var initial_source := int(company["energy_idx"])
    var initial_cooling := int(company["cooling_level"])
    company["energy_idx"] = 4
    company["cooling_level"] = 0
    var cash := float(company["cash"])
    var mw := float(company["mw"])
    var old_bonus: float = inventory.deployed_uptime_bonus()
    var old_uptime: float = world.call("_uptime")
    var generation := inventory.current_energy_output_mw()
    var effective: float = world.call("_effective_available_mw")
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    var neighbor_cells: Array = world.get("coal_owned_cells") + world.get("lpg_owned_cells") + world.get("methane_owned_cells") + world.get("geothermal_owned_cells") + world.get("pumpjack_owned_cells") + world.get("cooler_owned_cells") + world.get("ai_rack_owned_cells") + world.get("hydro_loop_owned_cells") + world.get("substation_owned_cells")
    if not _check(not neighbor_cells.is_empty(), "missing coexisting systems before backup test"):
        return false
    company["cash"] = 209999.0
    if not await _use_inventory(world, inventory, BACKUP, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(BACKUP) == 0 and company["cash"] == 209999.0, "unaffordable backup changed cash or inventory"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var denied := not inventory.purchase_and_deploy(BACKUP, company)
    inventory.campus_pad_available = guard
    if not _check(denied and company["cash"] == cash and inventory.quantity(BACKUP) == 0, "unavailable backup pad still allowed payment"):
        return false
    if not await _use_inventory(world, inventory, BACKUP, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("backup_pad")
    var rect := Backup.destination(anchor)
    var cells: Array = (world.get("backup_owned_cells") as Array).duplicate()
    if not _check(anchor != Vector2.ZERO and not cells.is_empty() and inventory.deployed_quantity(BACKUP) == 1 and company["cash"] == cash - 210000.0 and is_equal_approx(inventory.deployed_uptime_bonus(), old_bonus + 0.005) and is_equal_approx(world.call("_uptime"), minf(old_uptime + 0.005, 0.999)) and world.call("_uptime") > old_uptime and is_equal_approx(inventory.current_energy_output_mw(), generation + 0.7) and is_equal_approx(world.call("_effective_available_mw"), effective + 0.7) and is_equal_approx(company["mw"], mw + 2.0), "backup did not charge or improve uptime, or added the wrong MW"):
        return false
    if not _check(not inventory.purchase_and_deploy(BACKUP, company) and company["cash"] == cash - 210000.0, "duplicate backup charged cash"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in neighbor_cells, "backup footprint is not independently solid"):
            return false
    for bounds in world.call("_archive_prop_visual_bounds"):
        if not _check(not rect.intersects(bounds), "backup overlaps archive props"):
            return false
    var bounds: Array[Rect2] = []
    bounds.assign(world.call("_archive_prop_visual_bounds"))
    var position: Vector2 = world.call("_dedicated_equipment_approach", rect, anchor, bounds)
    if not _check(position != Vector2.INF and not nav.find_path(world.get("rep_pos"), position).is_empty(), "backup has no walkable approach"):
        return false
    world.set("rep_pos", position)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -38))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
    var frames := {}
    for index in range(4):
        var rotation := (index + 2) % 4
        var facing: String = Backup.FACINGS[rotation]
        if index > 0 and not await _use_inventory(world, inventory, BACKUP, "TURN " + facing):
            return false
        var art := Backup.texture(rotation)
        if not _check(art != null and world.get("backup_facing") == rotation and world.get("backup_pad") == anchor and world.get("backup_owned_cells") == cells, "backup rotation altered the service platform"):
            return false
        frames[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get("backup_rect") == rect, "backup not drawn in current scene") or not _capture("backup-" + facing.to_lower()):
                return false
    if not _check(frames.size() == 4, "missing an approved backup direction"):
        return false
    if not await _use_inventory(world, inventory, BACKUP, "STORE 1"):
        return false
    if not _check(world.get("backup_pad") == Vector2.ZERO and world.get("backup_rect") == Rect2() and inventory.stored_quantity(BACKUP) == 1 and is_equal_approx(inventory.deployed_uptime_bonus(), old_bonus) and is_equal_approx(world.call("_uptime"), old_uptime) and is_equal_approx(inventory.current_energy_output_mw(), generation) and is_equal_approx(world.call("_effective_available_mw"), effective) and is_equal_approx(company["mw"], mw), "stored backup kept its effect or rendering"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "stored backup left a solid cell"):
            return false
    for cell in neighbor_cells:
        if not _check(not nav.is_walkable(cell), "storing the backup cleared a different system"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(6)
        if not _capture("backup-stored"):
            return false
    if not await _use_inventory(world, inventory, BACKUP, "DEPLOY STORED"):
        return false
    var ok: bool = inventory.deployed_quantity(BACKUP) == 1 and world.get("backup_pad") != Vector2.ZERO and company["cash"] == cash - 210000.0 and is_equal_approx(inventory.deployed_uptime_bonus(), old_bonus + 0.005) and is_equal_approx(inventory.current_energy_output_mw(), generation + 0.7) and is_equal_approx(world.call("_effective_available_mw"), effective + 0.7)
    company["energy_idx"] = initial_source
    company["cooling_level"] = initial_cooling
    return _check(ok, "redeploying a stored backup charged again or did not restore output and reliability")

func _run_fuel_proof() -> void:
    var tree := get_tree()
    await _frames(5)
    var menu := tree.current_scene
    var start := _button(menu, "START MINING RACE") if menu != null else null
    if not _check(start != null, "default menu missing in fuel proof"):
        return
    start.pressed.emit()
    await _frames(15)
    var world := tree.current_scene as Node2D
    if not _check(world != null and world.scene_file_path == "res://scenes/world.tscn", "wrong world in fuel proof"):
        return
    var inventory := world.get("infrastructure_inventory") as InfrastructureInventory
    if not _check(inventory != null, "no default campaign inventory in fuel proof"):
        return
    var company: Dictionary = world.get("player")
    company["cash"] = 50_000_000.0
    world.set("computer_offer_next_seconds", 3600.0)
    var origin: Vector2 = world.call("_energy_campus_origin")
    world.set("rep_pos", origin + Vector2(0,65))
    world.set_meta("hashrace_whole_map_capture_camera", true)
    world.set_meta("hashrace_whole_map_camera_target", origin)
    if not await _use_inventory(world, inventory, BACKUP, "BUY + DEPLOY"):
        return
    if not await _use_inventory(world, inventory, DIESEL, "BUY + DEPLOY"):
        return
    if not await _use_inventory(world, inventory, DIESEL, "STORE 1"):
        return
    print("FUEL RESERVE PROOF: started default 2D campaign, installed a neighbor and stored diesel")
    if not await _fuel_tank(world, inventory, company, DisplayServer.get_name() != "headless"):
        return
    print("FUEL RESERVE PROOF PASS: paid finite diesel reserve, no new nameplate, settlement only, four facings and owned pad; display=", DisplayServer.get_name())
    tree.quit(0)

func _fuel_tank(world: Node2D, inventory: InfrastructureInventory, company: Dictionary, graphical: bool) -> bool:
    var cash := float(company["cash"])
    var nominal := float(company["mw"])
    var current := inventory.current_energy_output_mw()
    var near: Array = world.get("backup_owned_cells") + world.get("substation_owned_cells") + world.get("pumpjack_owned_cells") + world.get("cooler_owned_cells")
    company["cash"] = 37999.0
    if not await _use_inventory(world, inventory, TANK, "BUY + DEPLOY"):
        return false
    if not _check(inventory.quantity(TANK) == 0 and company["cash"] == 37999.0, "unaffordable fuel tank changed cash or inventory"):
        return false
    company["cash"] = cash
    var guard := inventory.campus_pad_available
    inventory.campus_pad_available = func(_id: String) -> bool: return false
    var refused := not inventory.purchase_and_deploy(TANK, company)
    inventory.campus_pad_available = guard
    if not _check(refused and inventory.quantity(TANK) == 0 and company["cash"] == cash, "a blocked tank pad still allowed payment"):
        return false
    if not await _use_inventory(world, inventory, TANK, "BUY + DEPLOY"):
        return false
    var anchor: Vector2 = world.get("fuel_tank_pad")
    var rect := FuelTank.destination(anchor)
    var cells: Array = world.get("fuel_tank_owned_cells").duplicate()
    var nav: Variant = world.get("grid_nav")
    if not _check(anchor != Vector2.ZERO and not cells.is_empty() and company["cash"] == cash - 38000.0 and inventory.deployed_quantity(TANK) == 1 and is_zero_approx(world.call("_reserved_fuel_mwh")) and is_equal_approx(company["mw"], nominal) and is_equal_approx(inventory.current_energy_output_mw(), current), "buy did not install empty tank without increasing passive generation"):
        return false
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and cell not in near, "fuel tank footprint is not independently solid"):
            return false
    var eligible_cash := float(company["cash"])
    company["cash"] = 659.0
    if not await _use_inventory(world, inventory, TANK, "FILL RESERVE"):
        return false
    if not _check(company["cash"] == 659.0 and is_zero_approx(world.call("_reserved_fuel_mwh")), "unaffordable fill changed cash or stock"):
        return false
    company["cash"] = eligible_cash
    if not await _use_inventory(world, inventory, TANK, "FILL RESERVE"):
        return false
    if not _check(company["cash"] == eligible_cash - 660.0 and is_equal_approx(world.call("_reserved_fuel_mwh"), 6.0), "normal fill did not charge and supply six reserve MWh"):
        return false
    var bounds: Array[Rect2] = []
    bounds.assign(world.call("_archive_prop_visual_bounds"))
    var approach: Vector2 = world.call("_dedicated_equipment_approach", rect, anchor, bounds)
    if not _check(approach != Vector2.INF and not nav.find_path(world.get("rep_pos"), approach).is_empty(), "fuel tank lacks reachable service approach"):
        return false
    world.set("rep_pos", approach)
    world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(0, -36))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.04)
    var panel := world.get("dialog_panel") as Control
    print("FUEL RESERVE PROOF: purchased, installed and filled tank through the shop")
    var poses := {}
    for step in range(4):
        var i := (step + 2) % 4
        var facing := String(FuelTank.FACINGS[i])
        if step > 0 and not await _use_inventory(world, inventory, TANK, "TURN " + facing):
            return false
        var art := FuelTank.texture(i)
        if not _check(art != null and world.get("fuel_tank_facing") == i and world.get("fuel_tank_pad") == anchor and world.get("fuel_tank_owned_cells") == cells, "rotating fuel tank moved collision"):
            return false
        poses[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(5)
            if not _check(world.get("fuel_tank_rect") == rect, "fuel tank was not drawn") or not _capture("fuel-tank-" + facing.to_lower()):
                return false
    print("FUEL RESERVE PROOF: checked all four facings")
    if not _check(poses.size() == 4, "missing distinct fuel tank frames"):
        return false
    company["machines"] = 1
    var unit_kw: float = world.call("_machine_load_kw")
    company["machines"] = ceili((float(world.call("_generation_without_storage_mw")) + 1.0) * 1000.0 / unit_kw)
    var without_diesel: Dictionary = world.call("_period_dispatch", 1.0)
    if not _check(is_zero_approx(without_diesel["fuel_draw_mwh"]), "reserve invented power without diesel"):
        return false
    if not await _use_inventory(world, inventory, TANK, "STORE 1"):
        return false
    if not _check(inventory.stored_quantity(TANK) == 1 and world.get("fuel_tank_pad") == Vector2.ZERO and world.get("fuel_tank_rect") == Rect2() and is_equal_approx(world.call("_reserved_fuel_mwh"), 6.0), "store erased fuel or did not hide tank"):
        return false
    for cell in cells:
        if not _check(nav.is_walkable(cell), "stored fuel tank left blocked cells"):
            return false
    for cell in near:
        if not _check(not nav.is_walkable(cell), "storing tank removed another object's collision"):
            return false
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(5)
        if not _capture("fuel-tank-stored"):
            return false
    if not await _use_inventory(world, inventory, DIESEL, "DEPLOY STORED"):
        return false
    var stressed_fleet := ceili((float(world.call("_generation_without_storage_mw")) + 1.0) * 1000.0 / unit_kw)
    company["machines"] = stressed_fleet
    var before: Dictionary = world.call("_period_dispatch", 1.0)
    var after_diesel_cash := float(company["cash"])
    if not _check(is_zero_approx(before["fuel_draw_mwh"]), "stored tank supplied dispatch"):
        return false
    if not await _use_inventory(world, inventory, TANK, "DEPLOY STORED"):
        return false
    company["machines"] = 0
    if not _check(is_zero_approx(world.call("_period_dispatch", 1.0)["fuel_draw_mwh"]), "reserve burned at no mining demand"):
        return false
    company["machines"] = stressed_fleet
    var active: Dictionary = world.call("_period_dispatch", 1.0)
    var again: Dictionary = world.call("_scaled_financial_preview", 1.0)
    if not _check(company["cash"] == after_diesel_cash and is_equal_approx(active["fuel_draw_mwh"], 1.44) and is_equal_approx(again["fuel_draw_mwh"], 1.44) and active["mining_service_ratio"] > before["mining_service_ratio"] and is_equal_approx(world.call("_reserved_fuel_mwh"), 6.0), "reserve preview exceeded diesel headroom or changed real stock/cash"):
        return false
    var elapsed: float = world.get("elapsed_campaign_days")
    world.set("live_quarter_confirmation_pending", false)
    world.call("_end_quarter")
    if not _check(world.get("elapsed_campaign_days") == elapsed and is_equal_approx(world.call("_reserved_fuel_mwh"), 6.0), "first end-turn click consumed stock"):
        return false
    world.call("_end_quarter")
    return _check(world.get("elapsed_campaign_days") > elapsed and float(world.call("_reserved_fuel_mwh")) < 6.0 and float(world.call("_reserved_fuel_mwh")) >= 0.0, "confirmed turn did not consume finite stock")

func _run_kva_proof() -> void:
    var tree := get_tree()
    await _frames(5)
    var start := _button(tree.current_scene, "START MINING RACE")
    if not _check(start != null, "no campaign menu"):
        return
    start.pressed.emit()
    await _frames(15)
    var world := tree.current_scene as Node2D
    if not _check(world != null and world.scene_file_path == "res://scenes/world.tscn", "wrong KVA world"):
        return
    var inventory := world.get("infrastructure_inventory") as InfrastructureInventory
    var company: Dictionary = world.get("player")
    var nav = world.get("grid_nav")
    var cash := 50_000_000.0
    company["cash"] = cash
    world.set("computer_offer_next_seconds", 3600.0)
    var origin: Vector2 = world.call("_energy_campus_origin")
    world.set("rep_pos", origin + Vector2(0, 65))
    world.set_meta("hashrace_whole_map_capture_camera", true)
    world.set_meta("hashrace_whole_map_camera_target", origin)
    if not await _use_inventory(world, inventory, SUBSTATION, "BUY + DEPLOY"):
        return
    cash = float(company["cash"])
    var neighbor: Array = world.get("substation_owned_cells").duplicate()
    var mw := float(company["mw"])
    var supply: float = world.call("_generation_without_storage_mw")
    var baseline: Dictionary = world.call("_scaled_financial_preview", 1.0)
    var price := float(inventory.item(KVA)["price"])
    company["cash"] = price - 1.0
    if not await _use_inventory(world, inventory, KVA, "BUY + DEPLOY"):
        return
    if not _check(inventory.quantity(KVA) == 0 and is_equal_approx(company["cash"], price - 1.0), "unaffordable purchase changed state"):
        return
    company["cash"] = cash
    if not await _use_inventory(world, inventory, KVA, "BUY + DEPLOY"):
        return
    var active: Dictionary = world.call("_scaled_financial_preview", 1.0)
    var rate: float = world.call("_effective_power_cost")
    var credit := float(active["feeder_saving"])
    if not _check(inventory.deployed_quantity(KVA) == 1 and is_equal_approx(company["cash"], cash - price) and is_equal_approx(company["mw"], mw) and is_equal_approx(world.call("_generation_without_storage_mw"), supply) and credit > 0.0 and credit <= 2.0 * 24.0 * 1000.0 * rate * 0.02 + 0.001 and is_equal_approx(float(baseline["power_cost"]) - float(active["power_cost"]), credit) and is_equal_approx(baseline["mined_btc"], active["mined_btc"]), "wrong transformer cash, feeder cap, or unchanged generation"):
        return
    var pad: Vector2 = world.get("kva_transformer_pad")
    var cells: Array = world.get("kva_transformer_owned_cells").duplicate()
    if not _check(pad != Vector2.ZERO and not cells.is_empty() and not neighbor.is_empty(), "missing independent transformer footprint"):
        return
    for cell in cells:
        if not _check(not nav.is_walkable(cell) and not neighbor.has(cell), "transformer overlaps neighbor or is walk-through"):
            return
    var footprint: Array[Rect2] = [Kva.ground(pad)]
    var reached: Vector2 = world.call("_dedicated_equipment_approach", Kva.destination(pad), pad, footprint)
    if not _check(reached != Vector2.INF and not nav.find_path(world.get("rep_pos"), reached).is_empty(), "transformer pad has no reachable approach"):
        return
    world.set("rep_pos", reached)
    world.set_meta("hashrace_whole_map_camera_target", pad + Vector2(0.0, -36.0))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.04)
    var graphical := DisplayServer.get_name() != "headless"
    var panel := world.get("dialog_panel") as Control
    var poses := {}
    for step in range(4):
        var i := (step + 2) % 4
        var facing := String(Kva.FACINGS[i])
        if step > 0 and not await _use_inventory(world, inventory, KVA, "TURN " + facing):
            return
        var art := Kva.texture(i)
        if not _check(art != null and world.get("kva_transformer_facing") == i and world.get("kva_transformer_pad") == pad and world.get("kva_transformer_owned_cells") == cells, "rotating transformer moved collision"):
            return
        poses[art.region] = true
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(5)
            if not _check(world.get("kva_transformer_rect") == Kva.destination(pad), "transformer was not drawn") or not _capture("kva-transformer-" + facing.to_lower()):
                return
    if not _check(poses.size() == 4, "four transformer frames not distinct"):
        return
    company["mw"] = 0.0
    var off_grid: Dictionary = world.call("_scaled_financial_preview", 1.0)
    company["mw"] = mw
    if not _check(is_zero_approx(off_grid["feeder_saving"]), "no grid purchase but feeder credited"):
        return
    if not await _use_inventory(world, inventory, KVA, "STORE 1"):
        return
    var stored: Dictionary = world.call("_scaled_financial_preview", 1.0)
    if not _check(inventory.stored_quantity(KVA) == 1 and world.get("kva_transformer_pad") == Vector2.ZERO and world.get("kva_transformer_rect") == Rect2() and is_zero_approx(stored["feeder_saving"]), "storage left render or saving"):
        return
    for cell in cells:
        if not _check(nav.is_walkable(cell), "storing transformer left a blocked cell"):
            return
    for cell in neighbor:
        if not _check(not nav.is_walkable(cell), "storing transformer cleared the substation"):
            return
    if graphical:
        panel.hide()
        world.queue_redraw()
        await _frames(5)
        if not _capture("kva-transformer-stored"):
            return
    if not await _use_inventory(world, inventory, KVA, "DEPLOY STORED"):
        return
    if not _check(is_equal_approx(company["cash"], cash - price), "redeployment charged a second purchase"):
        return
    var days: float = world.call("turn_length_days")
    var forecast: Dictionary = world.call("_scaled_financial_preview", days)
    world.call("_end_quarter")
    if not _check(is_equal_approx(company["cash"], cash - price), "advance preview changed cash"):
        return
    world.call("_end_quarter")
    if not _check(forecast["feeder_saving"] > 0 and is_equal_approx(company["cash"], cash - price + float(forecast["profit"])), "confirmed turn did not apply the feeder savings"):
        return
    print("KVA TRANSFORMER PROOF PASS: paid deployment, four facings, grid-only bounded saving and owned collision; display=", DisplayServer.get_name())
    tree.quit(0)

func _run_owner_modules_proof() -> void:
    await _frames(5)
    var start := _button(get_tree().current_scene, "START MINING RACE")
    if not _check(start != null, "owner modules: menu missing"):
        return
    start.pressed.emit()
    await _frames(15)
    var world := get_tree().current_scene as Node2D
    var inventory := world.get("infrastructure_inventory") as InfrastructureInventory
    var company: Dictionary = world.get("player")
    var panel := world.get("dialog_panel") as Control
    var nav: Variant = world.get("grid_nav")
    company["cash"] = 25000000.0
    var graphical := DisplayServer.get_name() != "headless"
    for spec in [[METHANE, MethaneArt, "methane"], [COOLER, DryCooler, "cooler"], [KVA, Kva, "kva_transformer"]]:
        var id: String = spec[0]
        var art: GDScript = spec[1]
        var key: String = spec[2]
        var cash_before := float(company["cash"])
        var price: float = inventory.item_resource(id).price
        if not await _use_inventory(world, inventory, id, "BUY + DEPLOY"):
            return
        var anchor: Vector2 = world.get(key + "_pad")
        var owned: Array = (world.get(key + "_owned_cells") as Array).duplicate()
        if not _check(anchor != Vector2.ZERO and owned.size() > 0 and inventory.deployed_quantity(id) == 1             and is_equal_approx(float(company["cash"]), cash_before - price), id + ": not actually bought and deployed"):
            return
        var cash := float(company["cash"])
        var nameplate := float(company["mw"])
        var average := inventory.current_energy_output_mw()
        var cooling := inventory.total_cooling_capacity_mw()
        if not await _use_inventory(world, inventory, id, "ORIGINAL DESIGN"):
            return
        var texture := OwnerModuleArt.frame(id)
        var normal: Rect2 = art.destination(anchor)
        var foot: Rect2 = art.ground(anchor)
        var rendered: Rect2 = world.call("_rendered_module_destination", id, texture, normal, foot)
        if not _check(texture != null and world.call("_owner_module_art_selected", id)             and world.call("_rendered_module_frame", id, art.texture(0)) == texture, id + ": wrong artwork selected"):
            return
        if not _check(rendered.size.x <= foot.size.x and rendered.size.y <= normal.size.y             and rendered.end.y <= foot.end.y and world.get(key + "_pad") == anchor             and world.get(key + "_owned_cells") == owned and float(company["cash"]) == cash             and is_equal_approx(float(company["mw"]), nameplate) and is_equal_approx(inventory.current_energy_output_mw(), average)             and is_equal_approx(inventory.total_cooling_capacity_mw(), cooling), id + ": design changed cost, output or collision"):
            return
        var view := _find_power_view_position(world, anchor, nav, rendered)
        if not _check(view != Vector2.INF, id + ": deployed module is not reachable"):
            return
        if graphical:
            world.set("rep_pos", view)
            world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(1, -26))
            world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
            panel.hide()
            world.queue_redraw()
            await _frames(6)
            if not _check(world.get(key + "_rect") == rendered, id + ": alternate was not drawn")                 or not _capture("owner-" + key):
                return
        if not await _use_inventory(world, inventory, id, "STORE 1"):
            return
        if not _check(inventory.stored_quantity(id) == 1 and world.get(key + "_pad") == Vector2.ZERO             and (world.get(key + "_owned_cells") as Array).is_empty(), id + ": storage did not release collision"):
            return
        if not await _use_inventory(world, inventory, id, "DEPLOY STORED"):
            return
        if not _check(float(company["cash"]) == cash and world.call("_owner_module_art_selected", id), id + ": stored design was lost or charged twice"):
            return
        if not await _use_inventory(world, inventory, id, "FOUR-VIEW DESIGN"):
            return
        if not _check(not world.call("_owner_module_art_selected", id), id + ": cannot restore directional art"):
            return
    print("OWNER MODULES PROOF PASS: three original assets, real purchase/store/redeploy, same pads and operating effects")
    get_tree().quit(0)
