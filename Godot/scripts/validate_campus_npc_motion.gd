extends SceneTree

const Motion = preload("res://scripts/campus_npc_motion.gd")

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("CAMPUS NPC MOTION PROOF FAIL: " + message)
    quit(1)
    return false

func _run() -> void:
    for direction in Motion.DIRECTIONS:
        var state := Motion.new()
        var unit := Motion.unit(direction)
        state.step(0.08, unit * 120.0, "left", false)
        if not _require(state.offset == Vector2.ZERO and state.draw_facing == direction, "blocked step lost idle facing"):
            return
        state.step(0.08, unit * 120.0, "left", true)
        if not _require(state.walking and state.draw_facing == direction and state.walk_pose() == 0, "missing directional walk frame"):
            return
        # Distance-based cadence: one pose per STRIDE_PER_POSE pixels walked.
        state.step(Motion.STRIDE_PER_POSE / Motion.SPEED, unit * 120.0, "left", true)
        if not _require(state.walking and state.walk_pose() == 1, "walk cycle did not advance with distance"):
            return
        state.step(1.0, unit * 120.0, "left", true)
        state.step(0.08, unit * 120.0, "left", true)
        if not _require(not state.walking and state.offset == unit * Motion.REACH, "bounded step did not settle to idle"):
            return
        state.step(1.0, unit * 200.0, "left", true)
        if not _require(state.offset == Vector2.ZERO and not state.greeted, "departing player did not reset the motion"):
            return

    if change_scene_to_file("res://scenes/campaign_setup.tscn") != OK:
        _require(false, "campaign menu failed")
        return
    await process_frame
    await process_frame
    current_scene.call("start_campaign")
    await process_frame
    await process_frame
    var world := current_scene
    if not _require(world.scene_file_path == "res://scenes/world.tscn", "not the live world"):
        return
    var actors: Dictionary = world.get("campus_role_motion")
    var sheets: Dictionary = world.get("campus_walk_textures")
    var entities: Array = world.get("entities")
    var nav: Variant = world.get("grid_nav")
    var candidates := 0
    for i in range(entities.size()):
        var entity: Dictionary = entities[i]
        var role := int(world.call("_campus_role_for", entity))
        if role < 0:
            continue
        for direction in Motion.DIRECTIONS:
            var poses: Array = sheets[role][direction]
            if not _require(poses.size() == 4 and poses[0].get_image().get_data() != poses[1].get_image().get_data(), "missing distinct stride from cached sheet"):
                return
        var anchor: Vector2 = entity["pos"]
        for direction in Motion.DIRECTIONS:
            var unit := Motion.unit(direction)
            if not nav.world_is_walkable(anchor + Vector2(0, 43) + unit * Motion.REACH):
                continue
            world.set("rep_pos", anchor + unit * 120.0)
            actors[role] = Motion.new()
            world.call("_update_campus_role_motion", 0.08)
            var state: Motion = actors[role]
            if not _require(state.walking and state.draw_facing == direction and Vector2(entities[i]["pos"]) == anchor, "live campus motion changed the interaction anchor"):
                return
            candidates += 1
            break
    if not _require(candidates > 0, "no live representative has enough clear room to step"):
        return
    print("CAMPUS NPC MOTION PROOF PASS: 6 cached role sheets; four directions, obstruction, and stable dialogue anchors; live representatives exercised=", candidates)
    quit(0)
