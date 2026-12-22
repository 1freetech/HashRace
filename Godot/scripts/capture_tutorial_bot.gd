extends SceneTree

# Tutorial robot proof: BOLT walking up to the player, the dialogue box with
# a page fully typed, and BOLT parked by the HQ afterwards.

const OUTPUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("TUTORIAL PROOF FAIL: " + message)
    quit(1)

func _capture(filename: String) -> bool:
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        _fail("empty frame for " + filename)
        return false
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
    return image.save_png(ProjectSettings.globalize_path(OUTPUT_DIR + "/" + filename)) == OK

func _wait_state(world: Node, wanted: String, seconds: float) -> bool:
    var until := Time.get_ticks_msec() + int(seconds * 1000.0)
    while Time.get_ticks_msec() < until:
        await process_frame
        if String(world.get_meta("hashrace_tutorial_state", "")) == wanted:
            return true
    return false

func _key(code: Key) -> void:
    var down := InputEventKey.new()
    down.keycode = code
    down.pressed = true
    Input.parse_input_event(down)

func _run() -> void:
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    set_meta("hashrace_tutorial", true)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    if not await _wait_state(world, "approach", 6.0):
        _fail("BOLT did not set off")
        return
    for i in range(4):
        await process_frame
    if not await _capture("tutorial-approach.png"):
        return
    if not await _wait_state(world, "talk", 12.0):
        _fail("BOLT never arrived")
        return
    var bot: Node2D = world.get("tutorial_bot")
    _key(KEY_SPACE)
    for i in range(6):
        await process_frame
    _key(KEY_SPACE)
    for i in range(80):
        await process_frame
    if not await _capture("tutorial-talk.png"):
        return
    _key(KEY_ESCAPE)
    if not await _wait_state(world, "parked", 12.0):
        _fail("BOLT did not park")
        return
    world.set("rep_pos", bot.position + Vector2(44.0, 6.0))
    for i in range(20):
        await process_frame
    if not await _capture("tutorial-parked.png"):
        return
    # v0.228 E opens BOLT's talk menu; 1 asks for advice.
    _key(KEY_E)
    if not await _wait_state(world, "menu", 3.0):
        _fail("E did not open BOLT's menu")
        return
    for i in range(10):
        await process_frame
    if not await _capture("bolt-menu.png"):
        return
    _key(KEY_1)
    if not await _wait_state(world, "talk", 8.0):
        _fail("BOLT did not give advice")
        return
    _key(KEY_SPACE)
    for i in range(20):
        await process_frame
    if not await _capture("bolt-advice.png"):
        return
    print("TUTORIAL PROOF PASS: approach, dialogue, parked, talk menu, advice")
    quit(0)
