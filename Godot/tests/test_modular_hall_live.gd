extends SceneTree

const Hall := preload("res://scripts/modular_mining_hall.gd")

var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _expect(ok: bool, what: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL ", what)

func _press(world, label: String) -> bool:
    for button in world.action_row.get_children():
        if button is Button and not button.is_queued_for_deletion() and button.text == label:
            button.pressed.emit()
            return true
    return false

func _draw(world) -> void:
    world.queue_redraw()
    await process_frame
    await process_frame

func _run() -> void:
    var world = load("res://scenes/world.tscn").instantiate()
    root.add_child(world)
    current_scene = world
    await _draw(world)
    var inventory: InfrastructureInventory = world.infrastructure_inventory
    _expect(not world.has_meta("hashrace_modular_hall_rendered_facing"), "C-01 starts in place")
    _expect(Hall.atlas().get_size() == Vector2(590.0, 500.0), "all four source angles import")
    world.player["cash"] = 849999.0
    world._activate_workspace("infrastructure")
    _expect(_press(world, "FACILITIES"), "market link is present")
    _expect(_press(world, "BUY + DEPLOY HALL"), "purchase action available")
    _expect(inventory.quantity(Hall.ITEM_ID) == 0 and world.player["cash"] == 849999.0, "unaffordable purchase does not mutate")
    world.player["cash"] = 2000000.0
    world.player["machines"] = Hall.BASE_MACHINE_SLOTS
    world.player["mw"] = 50.0
    world._buy_machines()
    _expect(world.player["cash"] == 2000000.0 and world.player["machines"] == Hall.BASE_MACHINE_SLOTS, "slot-full order changes neither money nor machines")
    _expect(_press(world, "BUY + DEPLOY HALL"), "market button can purchase hall")
    _expect(inventory.deployed_quantity(Hall.ITEM_ID) == 1 and world.player["cash"] == 1150000.0, "price deducted exactly once")
    _expect(not inventory.purchase_and_deploy(Hall.ITEM_ID, world.player) and world.player["cash"] == 1150000.0, "occupied pad prevents duplicate buy")
    _expect(Hall.machine_slots(world.player) == 2400, "real additional slots")
    var expanded := {"acres": 6.0, "machine_capacity": 1200}
    _expect(Hall.machine_slots(expanded) == 4400, "land expansions allow growth past a single hall")
    await _draw(world)
    _expect(world.get_meta("hashrace_modular_hall_rendered_facing", -1) == 1, "live render uses initial down frame")
    for facing in [2, 3, 0, 1]:
        _expect(_press(world, "TURN " + Hall.FACINGS[facing]), "angle switch")
        await _draw(world)
        _expect(world.get_meta("hashrace_modular_hall_rendered_facing", -1) == facing, "actual live draw used requested frame")
    world.player["mw"] = 0.0
    world._buy_machines()
    _expect(world.player["cash"] == 1150000.0 and world.player["machines"] == Hall.BASE_MACHINE_SLOTS, "extra slots do not substitute for energy")
    world.player["mw"] = 50.0
    world._buy_machines()
    _expect(world.player["machines"] == Hall.BASE_MACHINE_SLOTS + 10, "same transaction succeeds with deployed facility")
    _expect(_press(world, "STORE HALL"), "storage action available")
    _expect(inventory.deployed_quantity(Hall.ITEM_ID) == 1, "cannot strand active installed miners")
    world.player["machines"] = Hall.BASE_MACHINE_SLOTS
    _expect(_press(world, "STORE HALL"), "can return to storage after making space")
    await _draw(world)
    _expect(not world.has_meta("hashrace_modular_hall_rendered_facing"), "storage restores C-01 renderer")
    _expect(inventory.stored_quantity(Hall.ITEM_ID) == 1 and Hall.machine_slots(world.player) == 1200, "storage removes capacity")
    _expect(_press(world, "DEPLOY HALL"), "stored hall can be redeployed")
    await _draw(world)
    _expect(inventory.deployed_quantity(Hall.ITEM_ID) == 1 and world.get_meta("hashrace_modular_hall_rendered_facing", -1) == 1, "redeployment restores capacity and art")
    if failures == 0:
        print("PASS modular mining hall market, capacity, four rendered angles and storage")
    quit(1 if failures > 0 else 0)
