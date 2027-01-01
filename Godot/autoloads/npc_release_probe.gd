extends Node
## Opt-in gameplay check for the exact executable shipped to players.

const ARG := "--npc-release-proof"
const WORLD := "res://scenes/world.tscn"
const Placement := preload("res://scripts/campus_npc_placement.gd")
const Art := preload("res://scripts/campus_npc_art.gd")
const Imani := preload("res://scripts/imani_vale_art.gd")
const Juno := preload("res://scripts/juno_kade_art.gd")
const Rook := preload("res://scripts/rook_calder_art.gd")
const CastPalettes := preload("res://scripts/character_palettes.gd")
const Motion := preload("res://scripts/campus_npc_motion.gd")

func _ready() -> void:
    if OS.get_cmdline_user_args().has(ARG):
        call_deferred("_run")

func _check(ok: bool, detail: String) -> bool:
    if not ok:
        push_error("NPC RELEASE PROOF FAIL: " + detail)
        get_tree().quit(1)
    return ok

func _frames(count: int) -> void:
    for _i in range(count):
        await get_tree().process_frame

func _run() -> void:
    await _frames(4)
    var tree := get_tree()
    var setup := tree.current_scene
    if not _check(setup != null and setup.scene_file_path == "res://scenes/campaign_setup.tscn", "default campaign menu did not open"):
        return
    var start: Button
    for item in setup.find_children("*", "Button", true, false):
        if item.text == "START MINING RACE":
            start = item as Button
            break
    if not _check(start != null, "start control missing"):
        return
    start.pressed.emit()
    await _frames(15)
    var world := tree.current_scene as Node2D
    if not _check(world != null and world.scene_file_path == WORLD and bool(world.call("debug_v165_runtime_ready")), "campaign did not start the actual gameplay world"):
        return
    world.set("computer_offer_next_seconds", 3600.0)
    # A new campaign opens with BOLT's tutorial, which holds the floor until
    # the player skips it (Esc) or reads it through. Skip it like a player.
    for _i in range(40):
        if bool(world.call("tutorial_talking")):
            break
        await tree.create_timer(0.05).timeout
    if bool(world.call("tutorial_talking")):
        var esc := InputEventKey.new()
        esc.keycode = KEY_ESCAPE
        esc.pressed = true
        Input.parse_input_event(esc)
        await _frames(2)
        var esc_up := InputEventKey.new()
        esc_up.keycode = KEY_ESCAPE
        esc_up.pressed = false
        Input.parse_input_event(esc_up)
        await _frames(4)
    if not _check(not bool(world.call("tutorial_talking")), "Esc did not skip the tutorial"):
        return
    var before: Vector2 = world.get("rep_pos")
    for key in [KEY_S, KEY_A, KEY_W, KEY_D]:
        var pressed := InputEventKey.new()
        pressed.keycode = key
        pressed.pressed = true
        Input.parse_input_event(pressed)
        await tree.create_timer(0.22).timeout
        var released := InputEventKey.new()
        released.keycode = key
        released.pressed = false
        Input.parse_input_event(released)
        if Vector2(world.get("rep_pos")).distance_to(before) > 4.0:
            break
    if not _check(Vector2(world.get("rep_pos")).distance_to(before) > 4.0, "movement input did not move the character from %s to %s" % [before, world.get("rep_pos")]):
        return

    var entities: Array = world.get("entities")
    var by_role := {}
    for idx in range(entities.size()):
        var role := int(world.call("_campus_role_for", entities[idx]))
        if role >= 0:
            by_role[role] = idx
    if not _check(by_role.size() == Art.ROLE_COUNT, "all roles were not attached to existing representatives"):
        return
    var textures: Dictionary = world.get("campus_role_textures")
    var hashes := {}
    for role in range(Art.ROLE_COUNT):
        var role_frames: Dictionary = textures.get(role, {})
        if not _check(role_frames.size() == 4, "role lacks directional sprite art: %d" % role):
            return
        for direction in ["down", "up", "left", "right"]:
            var sprite := role_frames[direction] as Texture2D
            # Campus staff use the shared chibi build at on-screen size.
            if not _check(sprite != null and sprite.get_size() == Vector2(CastPalettes.CAST_CELL), "role frame size or texture invalid"):
                return
        var idle_pixel_hash := (role_frames["down"] as Texture2D).get_image().get_data().hex_encode().sha256_text()
        hashes[idle_pixel_hash] = true
    if not _check(hashes.size() == Art.ROLE_COUNT, "roles are not visibly distinct"):
        return

    # Use the normal target interaction path; do not change any NPC's location.
    var representative_index: int = by_role[1]
    world.call("_open_entity", representative_index)
    await _frames(3)
    var title := world.get("dialog_title") as Label
    if not _check(title != null and not title.text.is_empty(), "NPC interaction did not open dialogue"):
        return

    if DisplayServer.get_name() != "headless":
        var dialog := world.get("dialog_panel") as Control
        if dialog != null:
            dialog.hide()
        var output := "user://npc-release-proof"
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
        var cam := world.get("camera") as Camera2D
        if not _check(cam != null, "no gameplay camera"):
            return
        for role in range(Art.ROLE_COUNT):
            var npc: Dictionary = entities[by_role[role]]
            var pos: Vector2 = npc["pos"]
            world.set("rep_pos", pos + Vector2(80.0, 60.0))
            world.set_meta("hashrace_whole_map_capture_camera", true)
            world.set_meta("hashrace_whole_map_camera_target", pos)
            world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.0)
            var drawn: Dictionary = world.get("campus_roles_drawn")
            drawn.clear()
            world.queue_redraw()
            await _frames(4)
            drawn = world.get("campus_roles_drawn")
            if not _check(drawn.has(role), "role %d did not enter the live draw pass" % role):
                return
            var rendered := tree.root.get_texture().get_image()
            var screen := world.get_global_transform_with_canvas() * (pos + Vector2(0, 5))
            var viewport_bounds := Rect2i(Vector2i.ZERO, rendered.get_size())
            var sprite_zone := Rect2i(Vector2i(screen) - Vector2i(65, 102), Vector2i(130, 205)).intersection(viewport_bounds)
            if not _check(sprite_zone.size.x >= 70 and sprite_zone.size.y >= 120, "role %d not sufficiently inside viewport" % role):
                return
            if not _check(rendered.get_region(sprite_zone).save_png("%s/role-%d.png" % [output, role]) == OK, "could not write rendered role proof"):
                return
    if not await _check_npc_access(world, before):
        return
    if not await _check_utility_operator(world, before):
        return
    if not await _check_rival_sprite(world, before, Juno, "Juno Siliconia", "juno", "juno-kade-approach"):
        return
    if not await _check_rival_sprite(world, before, Imani, "Aurelia Voltana", "imani", "imani-vale-approach"):
        return
    if not await _check_rival_sprite(world, before, Rook, "Rufus Concretus", "rook", "rook-calder-approach"):
        return
    print("NPC RELEASE PROOF PASS: default campaign, movement, eight distinct portraits, authored utility operator plus Juno Siliconia, Aurelia Voltana and Rufus Concretus, and reachable relocated NPC dialogue; display=", DisplayServer.get_name(), "; relocated=", (world.get("relocated_npc_anchors") as Dictionary).size())
    tree.quit(0)

func _check_npc_access(world: Node2D, from: Vector2) -> bool:
    var moved: Dictionary = world.get("relocated_npc_anchors")
    var entities: Array = world.get("entities")
    var grid: Variant = world.get("grid_nav")
    var graphical := DisplayServer.get_name() != "headless"
    var shots := {0:"shore-energy", 2:"shore-treasury", 4:"shore-finance", 6:"catering-coordinator", 7:"event-coordinator"}
    var checked_roles := {}
    var panel := world.get("dialog_panel") as Control
    for i in range(entities.size()):
        var entity: Dictionary = entities[i]
        if entity.kind not in ["partner_rep", "rival_rep"]:
            continue
        var anchor: Vector2 = entity.pos
        if not _check(Placement.on_land(world, anchor) and not grid.find_path(from, anchor).is_empty(), "unreachable representative: " + String(entity.name)):
            return false
        var role := int(world.call("_campus_role_for", entity))
        if not moved.has(i) and role not in [6, 7]:
            continue
        if moved.has(i) and not _check(entity.npc_visual_seed_anchor == moved[i] and moved[i] != anchor, "moved representative lost its appearance seed"):
            return false
        world.call("_activate_workspace", "world")
        world.set("selected_entity_idx", -1)
        var stand := Vector2.INF
        # A sideways approach keeps both sprites visible in the real capture.
        for delta in [Vector2(62, 0), Vector2(-62, 0), Vector2(51, 0), Vector2(-51, 0), Vector2(45, 38), Vector2(-45, 38), Vector2(0, 49), Vector2(0, -49)]:
            var at: Vector2 = anchor + delta
            if not grid.world_is_walkable(at) or grid.find_path(from, at).is_empty():
                continue
            if role in [6, 7] and not grid.world_is_walkable(anchor + Vector2(0, 43) + Motion.unit(Motion.face(delta, "down")) * Motion.REACH):
                continue
            world.set("rep_pos", at)
            if world.call("_nearest_entity") == i and world.call("_entity_in_interact_range", i):
                stand = at
                break
        if not _check(stand != Vector2.INF, "no nearby E interaction for " + String(entity.name)):
            return false
        if shots.has(role):
            var actors: Dictionary = world.get("campus_role_motion")
            var actor := Motion.new()
            actors[role] = actor
            world.call("_update_campus_role_motion", 0.07)
            if not _check(actor.walking and Placement.on_land(world, anchor + actor.offset), "named participant did not step along clear land"):
                return false
            checked_roles[role] = true
            if graphical:
                world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(0, -36))
                world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 1.55)
                panel.hide()
                world.queue_redraw()
                await _frames(4)
                var shot := get_tree().root.get_texture().get_image()
                if not _check(shot != null and not shot.is_empty() and shot.save_png("user://npc-release-proof/" + shots[role] + ".png") == OK, "failed to capture the actual NPC approach"):
                    return false
        var e := InputEventKey.new()
        e.keycode = KEY_E
        e.pressed = true
        Input.parse_input_event(e)
        await _frames(2)
        var title := world.get("dialog_title") as Label
        if not _check(int(world.get("selected_entity_idx")) == i and title.text.to_lower().contains(String(entity.name).to_lower()), "E did not open the original representative dialogue: " + String(entity.name) + " got " + title.text):
            return false
        var up := InputEventKey.new()
        up.keycode = KEY_E
        up.pressed = false
        Input.parse_input_event(up)
    return _check(checked_roles.size() == shots.size(), "not all selected representative interactions were exercised")

func _check_utility_operator(world: Node2D, from: Vector2) -> bool:
    var list: Array = world.get("entities")
    var grid: Variant = world.get("grid_nav")
    var operator_idx := -1
    for i in range(list.size()):
        if world.call("_is_utility_field_operator", list[i]):
            operator_idx = i
            break
    if not _check(operator_idx >= 0, "utility operator missing from default world"):
        return false
    var npc: Dictionary = list[operator_idx]
    var anchor: Vector2 = npc.pos
    var motion: RefCounted = world.get("field_operator_motion")
    for facing in {"down": 0, "left": 1, "right": 2, "up": 3}:
        motion.draw_facing = facing
        motion.walking = false
        var row: int = {"down": 0, "left": 1, "right": 2, "up": 3}[facing]
        if not _check(world.call("_field_operator_frame", motion) == Vector2i(0, row), "utility idle facing maps to the wrong sprite row"):
            return false
        motion.walking = true
        motion.distance_walked = 2.0
        if not _check(world.call("_field_operator_frame", motion) == Vector2i(1, row), "utility walk phase did not use authored pose"):
            return false
    var panel := world.get("dialog_panel") as Control
    panel.hide()
    world.set("selected_entity_idx", -1)
    world.call("_activate_workspace", "world")
    var stand := Vector2.INF
    for step in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
        var candidate: Vector2 = anchor + step * 65.0
        var step_foot: Vector2 = anchor + Vector2(0.0, 43.0) + step * Motion.REACH
        if not grid.world_is_walkable(step_foot) or not grid.world_is_walkable(candidate) or grid.find_path(from, candidate).is_empty():
            continue
        world.set("rep_pos", candidate)
        if world.call("_nearest_entity") == operator_idx and world.call("_entity_in_interact_range", operator_idx):
            stand = candidate
            break
    if not _check(stand != Vector2.INF, "utility operator cannot be approached through walkable terrain"):
        return false
    var actor := Motion.new()
    world.set("field_operator_motion", actor)
    world.call("_update_campus_role_motion", 0.10)
    var walking_frame: Vector2i = world.call("_field_operator_frame", actor)
    if not _check(actor.walking and actor.offset.length() > 0 and walking_frame.x > 0 and grid.world_is_walkable(anchor + Vector2(0, 43) + actor.offset), "utility sprite did not walk on clear ground"):
        return false
    if DisplayServer.get_name() != "headless":
        world.set_meta("hashrace_whole_map_capture_camera", true)
        world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(0, -14))
        world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
        # Held for the camera, like the named rivals' step below.
        await _frames(3)
        actor = Motion.new()
        world.set("field_operator_motion", actor)
        world.call("_update_campus_role_motion", 0.10)
        world.set("field_operator_frame_drawn", Vector2i(-1, -1))
        world.set_process(false)
        for _frame in range(8):
            world.queue_redraw()
            await _frames(1)
            var drawn: Vector2i = world.get("field_operator_frame_drawn")
            if drawn.x > 0 and drawn.y == walking_frame.y:
                break
        world.set_process(true)
        var drawn_frame: Vector2i = world.get("field_operator_frame_drawn")
        if not _check(drawn_frame.x > 0 and drawn_frame.y == walking_frame.y, "authored utility walk frame was not rendered"):
            return false
        var shot := get_tree().root.get_texture().get_image()
        if not _check(shot != null and not shot.is_empty() and shot.save_png("user://npc-release-proof/utility-operator-approach.png") == OK, "utility operator gameplay capture failed"):
            return false
    var key := InputEventKey.new()
    key.keycode = KEY_E
    key.pressed = true
    Input.parse_input_event(key)
    await _frames(2)
    var title := world.get("dialog_title") as Label
    var released := InputEventKey.new()
    released.keycode = KEY_E
    released.pressed = false
    Input.parse_input_event(released)
    return _check(int(world.get("selected_entity_idx")) == operator_idx and title.text.to_lower().contains(String(npc.name).to_lower()), "walking sprite must preserve E and the original utility dialogue")

func _check_rival_sprite(world: Node2D, from: Vector2, art: Script, name: String, key: String, capture: String) -> bool:
    var entities: Array = world.get("entities")
    var grid: Variant = world.get("grid_nav")
    var rival_idx := -1
    for i in range(entities.size()):
        if art.matches(entities[i]):
            if not _check(rival_idx == -1 and entities[i].name == name, name + " identity not unique"):
                return false
            rival_idx = i
    var sheet: Texture2D = art.sheet()
    if not _check(rival_idx >= 0 and sheet != null and sheet.get_size() == Vector2(480, 960), name + " absent or atlas invalid"):
        return false
    var src := sheet.get_image()
    var frames := {}
    for facing in art.ROWS:
        for pose in [0, 1, 3]:
            var cell: Vector2i = art.frame(facing, pose != 0, pose)
            var image := src.get_region(Rect2i(art.region(cell)))
            frames[image.get_data().hex_encode().sha256_text()] = true
    if not _check(frames.size() == 12, name + " requires twelve distinct idle and step frames"):
        return false
    var entity: Dictionary = entities[rival_idx]
    var anchor: Vector2 = entity.pos
    var panel := world.get("dialog_panel") as Control
    world.call("_activate_workspace", "world")
    panel.hide()
    world.set("selected_entity_idx", -1)
    var stand := Vector2.INF
    for delta in [Vector2(62,0), Vector2(-62,0), Vector2(51,0), Vector2(-51,0), Vector2(45,38), Vector2(-45,38), Vector2(0,51), Vector2(0,-51)]:
        var candidate: Vector2 = anchor + delta
        var leading := Motion.unit(Motion.face(delta, "down")) * Motion.REACH
        if not grid.world_is_walkable(candidate) or grid.find_path(from, candidate).is_empty() or not grid.world_is_walkable(anchor + Vector2(0,43) + leading):
            continue
        world.set("rep_pos", candidate)
        if world.call("_nearest_entity") == rival_idx and world.call("_entity_in_interact_range", rival_idx):
            stand = candidate
            break
    if not _check(stand != Vector2.INF, name + " lacks a clear approach in the default campaign"):
        return false
    var actor := Motion.new()
    world.set(key + "_motion", actor)
    world.call("_update_campus_role_motion", 0.12)
    if not _check(actor.walking and actor.offset.length() > 0 and grid.world_is_walkable(anchor + Vector2(0,43) + actor.offset), name + " did not take a safe visible greeting step"):
        return false
    if DisplayServer.get_name() != "headless":
        world.set_meta("hashrace_whole_map_capture_camera", true)
        world.set_meta("hashrace_whole_map_camera_target", anchor + Vector2(0,-14))
        world.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.1)
        # The camera moves over first. Then the same step is taken again and
        # held while it is drawn: a whole greeting lasts 0.3 s, and at 11 or 12
        # frames a second every drawn frame fell between two steps.
        await _frames(3)
        actor = Motion.new()
        world.set(key + "_motion", actor)
        world.call("_update_campus_role_motion", 0.12)
        if not _check(actor.walking, name + " did not repeat the greeting step for the camera"):
            return false
        world.set(key + "_frame_drawn", Vector2i(-1, -1))
        world.set_process(false)
        for _i in range(14):
            world.queue_redraw()
            await _frames(1)
            if Vector2i(world.get(key + "_frame_drawn")).x > 0:
                break
        world.set_process(true)
        if not _check(Vector2i(world.get(key + "_frame_drawn")).x > 0, name + " walking frame was not rendered"):
            return false
        var shot := get_tree().root.get_texture().get_image()
        if not _check(shot != null and not shot.is_empty() and shot.save_png("user://npc-release-proof/" + capture + ".png") == OK, name + " capture failed"):
            return false
    var e := InputEventKey.new()
    e.keycode = KEY_E
    e.pressed = true
    Input.parse_input_event(e)
    await _frames(2)
    var up := InputEventKey.new()
    up.keycode = KEY_E
    up.pressed = false
    Input.parse_input_event(up)
    var title := world.get("dialog_title") as Label
    var actions := world.get("action_row") as Control
    # The deal types sit behind MAKE A DEAL.
    for node in actions.get_children():
        if node is Button and not node.is_queued_for_deletion() and (node as Button).text == "MAKE A DEAL":
            (node as Button).pressed.emit()
            await _frames(2)
            break
    var labels := []
    for node in actions.get_children():
        if node is Button and not node.is_queued_for_deletion():
            labels.append(node.text)
    return _check(world.get("selected_entity_idx") == rival_idx and title.text.contains(name) and "HOSTING CONTRACT" in labels and "POWER CONTRACT" in labels and "BUY ASIC LOT" in labels, name + "’s existing rival negotiation menu did not open")
