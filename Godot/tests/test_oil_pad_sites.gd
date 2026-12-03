extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene := load("res://scenes/world.tscn") as PackedScene
    var failed := false
    for company in range(10):
        set_meta("hashrace_company_idx", company)
        var world = scene.instantiate()
        root.add_child(world)
        current_scene = world
        await process_frame
        await process_frame
        var pad: Vector2 = world.call("_find_pumpjack_pad")
        if pad == Vector2.ZERO:
            printerr("No clear oil system pad for starting company ", company)
            failed = true
        else:
            print("Oil pad for company ", company, ": ", pad)
        root.remove_child(world)
        world.free()
        current_scene = null
        await process_frame
    quit(1 if failed else 0)
