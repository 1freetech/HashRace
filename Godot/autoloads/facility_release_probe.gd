extends Node

const Hall := preload("res://scripts/modular_mining_hall.gd")
const Motion := preload("res://scripts/campus_npc_motion.gd")

func _ready() -> void:
    if OS.get_cmdline_user_args().has("--facility-release-proof"):
        call_deferred("_run")

func _ok(condition: bool, detail: String) -> bool:
    if not condition:
        push_error("FACILITY RELEASE PROOF FAIL: " + detail)
        get_tree().quit(1)
    return condition

func _frames(n: int) -> void:
    for _i in range(n):
        await get_tree().process_frame

func _press(parent: Node, name: String) -> bool:
    for candidate in parent.find_children("*", "Button", true, false):
        var button := candidate as Button
        if button.text == name and not button.is_queued_for_deletion():
            button.pressed.emit()
            return true
    return _ok(false, "missing UI button " + name)

func _capture(name: String) -> bool:
    var folder := ProjectSettings.globalize_path("user://facility-release-proof")
    DirAccess.make_dir_recursive_absolute(folder)
    var frame := get_tree().root.get_texture().get_image()
    return _ok(frame != null and not frame.is_empty() and frame.save_png(folder + "/" + name + ".png") == OK, "failed to capture " + name)

func _run() -> void:
    var tree := get_tree()
    await _frames(5)
    if not _ok(tree.current_scene != null and tree.current_scene.scene_file_path == "res://scenes/campaign_setup.tscn", "wrong entrypoint"):
        return
    if not _press(tree.current_scene, "START MINING RACE"):
        return
    await _frames(15)
    var world := tree.current_scene as Node2D
    if not _ok(world != null and world.scene_file_path == "res://scenes/world.tscn", "wrong live campaign"):
        return
    var inv := world.get("infrastructure_inventory") as InfrastructureInventory
    var company: Dictionary = world.get("player")
    var panel := world.get("dialog_panel") as Control
    var row := world.get("action_row") as Control
    company["cash"] = 2_000_000.0
    company["mw"] = 50.0
    company["machines"] = Hall.BASE_MACHINE_SLOTS
    var origin: Vector2 = world.call("_energy_campus_origin")
    world.set("rep_pos", origin + Vector2(-75.0, 45.0))
    world.set_meta("hashrace_whole_map_capture_camera", true)
    world.set_meta("hashrace_whole_map_camera_target", origin + Vector2(-170.0, -165.0))
    world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 1.55)
    world.call("_activate_workspace", "infrastructure")
    await _frames(2)
    if not _press(row, "FACILITIES"):
        return
    await _frames(2)
    if not _press(row, "BUY + DEPLOY HALL"):
        return
    await _frames(2)
    if not _ok(inv.deployed_quantity(Hall.ITEM_ID) == 1 and Hall.machine_slots(company) == 2400 and company["cash"] == 1_150_000.0, "purchase failed to charge cash and add miner slots"):
        return
    var hall_center: Vector2 = world.call("_v168_container_position", origin)
    world.set_meta("hashrace_whole_map_camera_target", hall_center)
    var graphical := DisplayServer.get_name() != "headless"
    for facing in [1, 2, 3, 0]:
        if facing != 1:
            if not _press(row, "TURN " + Hall.FACINGS[facing]):
                return
        if graphical:
            panel.hide()
            world.queue_redraw()
            await _frames(4)
            if not _ok(world.get_meta("hashrace_modular_hall_rendered_facing", -1) == facing, "the chosen hall sprite was not drawn"):
                return
            var collision := world.get_node_or_null("PhysicalCampusCollision")
            var solid: Rect2 = collision.get("container_rect") if collision != null else Rect2()
            if not _ok(solid.size.x > 0.0 and absf(solid.get_center().x - hall_center.x) < 1.0, "hall artwork and owned collision moved separately"):
                return
            if not _capture("hall-" + Hall.FACINGS[facing].to_lower()):
                return
    company["machines"] = Hall.BASE_MACHINE_SLOTS + 10
    if not _press(row, "STORE HALL"):
        return
    if not _ok(inv.deployed_quantity(Hall.ITEM_ID) == 1, "storage accepted despite installed miners"):
        return
    company["machines"] = Hall.BASE_MACHINE_SLOTS
    if not _press(row, "STORE HALL"):
        return
    if not _ok(inv.stored_quantity(Hall.ITEM_ID) == 1 and Hall.machine_slots(company) == 1200, "storage failed to return to baseline capacity"):
        return

    var nav: Variant = world.get("grid_nav")
    var actors: Dictionary = world.get("campus_role_motion")
    var exercised := 0
    for entry in (world.get("entities") as Array):
        var role := int(world.call("_campus_role_for", entry))
        if role < 0:
            continue
        var anchor: Vector2 = entry["pos"]
        for facing in Motion.DIRECTIONS:
            var direction := Motion.unit(facing)
            if not nav.world_is_walkable(anchor + Vector2(0, 43) + direction * Motion.REACH):
                continue
            world.set("rep_pos", anchor + direction * 120.0)
            world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(0, 22))
            actors[role] = Motion.new()
            world.call("_update_campus_role_motion", 0.08)
            var actor: Motion = actors[role]
            if not _ok(actor.walking and actor.draw_facing == facing and Vector2(entry["pos"]) == anchor, "NPC did not take a directional step without moving its dialogue anchor"):
                return
            exercised += 1
            if graphical and exercised == 1:
                panel.hide()
                world.queue_redraw()
                await _frames(2)
                if not _capture("npc-approach"):
                    return
            break
    if not _ok(exercised > 0, "no safe representative could exercise approach motion"):
        return
    print("FACILITY RELEASE PROOF PASS: live hall purchase/rotation/storage and NPC steps; display=", DisplayServer.get_name(), "; tested NPCs=", exercised)
    tree.quit(0)
