extends SceneTree
const Placement := preload("res://scripts/campus_npc_placement.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/world.tscn") as PackedScene
    for company in range(10):
        set_meta("hashrace_company_idx", company)
        var world = packed.instantiate()
        root.add_child(world)
        current_scene = world
        await process_frame
        await process_frame
        var entries: Dictionary = world.relocated_npc_anchors
        print("company ", company, " moved ", entries.size())
        var spawn: Vector2 = world.rep_pos
        for idx in range(world.entities.size()):
            var e: Dictionary = world.entities[idx]
            if e.kind != "partner_rep" and e.kind != "rival_rep":
                continue
            if entries.has(idx):
                if company == 0:
                    print("shift ", idx, " ", e.name, " role=", world._campus_role_for(e), " ", entries[idx], " -> ", e.pos)
            if not Placement.on_land(world, e.pos) or world.grid_nav.find_path(spawn, e.pos).is_empty():
                printerr("LAND FAIL ", company, " ", e.name, " ", e.pos)
                quit(2)
                return
        root.remove_child(world)
        world.free()
        current_scene = null
    print("SHORE PLACEMENT PASS: all ten starting companies")
    quit()
