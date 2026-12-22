extends SceneTree

# BOLT, the tutorial robot: walks up to the player on a new campaign, holds
# the clock and walking while it talks, pages with SPACE, finishes, parks by
# the HQ, replays on E nearby, skips on Esc, and does not start on a loaded
# campaign that already finished it.

const GameClock = preload("res://systems/game_clock.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("TUTORIAL BOT FAIL: " + message)
    quit(1)

func _key(code: Key) -> void:
    var down := InputEventKey.new()
    down.keycode = code
    down.pressed = true
    Input.parse_input_event(down)
    var up := InputEventKey.new()
    up.keycode = code
    up.pressed = false
    Input.parse_input_event(up)

func _wait_state(world: Node, wanted: String, seconds: float) -> bool:
    var until := Time.get_ticks_msec() + int(seconds * 1000.0)
    while Time.get_ticks_msec() < until:
        await process_frame
        if String(world.get_meta("hashrace_tutorial_state", "")) == wanted:
            return true
    return false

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
    for i in range(6):
        await process_frame
    var bot: Node2D = world.get("tutorial_bot")
    if bot == null:
        _fail("BOLT was not created")
        return
    if not await _wait_state(world, "approach", 4.0):
        _fail("BOLT did not set off towards the player")
        return
    var start_pos := bot.position
    var player: Vector2 = world.get("rep_pos")
    if start_pos.distance_to(player) < 150.0:
        _fail("BOLT should walk in from a distance (started %.0f px away)" % start_pos.distance_to(player))
        return
    if not await _wait_state(world, "talk", 12.0):
        _fail("BOLT never reached the player (at %s, player %s)" % [bot.position, player])
        return
    if bot.position.distance_to(player) > 80.0:
        _fail("BOLT should stop next to the player (%.0f px)" % bot.position.distance_to(player))
        return
    # While BOLT talks the clock and walking hold still.
    world.call("clock_set_speed", GameClock.LIVE)
    if bool(world.call("_clock_can_run")):
        _fail("the clock should hold while BOLT talks")
        return
    Input.action_press("ui_right")
    if world.call("_walk_input") != Vector2.ZERO:
        _fail("walking should hold while BOLT talks")
        return
    var dialog: CanvasLayer = bot.get("talk_layer")
    if not dialog.visible:
        _fail("the tutorial dialogue is not showing")
        return
    # SPACE first completes the typing line, then turns the page.
    var pages: Array = bot.get("PAGES")
    for i in range(pages.size() * 2 + 4):
        if String(world.get_meta("hashrace_tutorial_state", "")) != "talk":
            break
        var before := int(bot.get("page"))
        _key(KEY_SPACE)
        await process_frame
        await process_frame
        if int(bot.get("page")) < before:
            _fail("pages went backwards")
            return
    if String(world.get_meta("hashrace_tutorial_state", "")) == "talk":
        _fail("SPACE never reached the end of the tutorial (page %d)" % int(bot.get("page")))
        return
    if int(world.get_meta("hashrace_tutorial_pages_seen", 0)) != pages.size():
        _fail("all %d pages should have been read (%d)" % [pages.size(), int(world.get_meta("hashrace_tutorial_pages_seen", 0))])
        return
    var p: Dictionary = world.get("player")
    if not bool(p.get("tutorial_done", false)) or not bool(world.call("_clock_can_run")):
        _fail("finishing should mark the tutorial done and free the clock")
        return
    if not await _wait_state(world, "parked", 12.0):
        _fail("BOLT should park by the HQ")
        return
    var spot: Vector2 = world.call("tutorial_park_spot")
    if bot.position.distance_to(spot) > 1.0:
        _fail("BOLT parked at %s, not by the HQ (%s)" % [bot.position, spot])
        return
    # Replay from the parked robot, then skip with Esc.
    world.set("rep_pos", bot.position + Vector2(40.0, 0.0))
    _key(KEY_E)
    await process_frame
    if String(world.get_meta("hashrace_tutorial_state", "")) != "menu":
        _fail("E next to the parked robot should open its talk menu")
        return
    _key(KEY_4)
    await process_frame
    await process_frame
    var state := String(world.get_meta("hashrace_tutorial_state", ""))
    if state != "approach" and state != "talk":
        _fail("4 TUTORIAL in BOLT's menu should replay the tutorial (%s)" % state)
        return
    if not await _wait_state(world, "talk", 8.0):
        _fail("the replay never started talking")
        return
    _key(KEY_ESCAPE)
    await process_frame
    if not await _wait_state(world, "parked", 12.0):
        _fail("Esc should end the tutorial and send BOLT back to park")
        return
    # Far from the robot, E does nothing to it.
    world.set("rep_pos", bot.position + Vector2(400.0, 0.0))
    _key(KEY_E)
    await process_frame
    if String(world.get_meta("hashrace_tutorial_state", "")) != "parked":
        _fail("E far from the robot should not start the tutorial")
        return
    Input.action_release("ui_right")
    print("TUTORIAL BOT PASS: walks in, holds clock and walking, %d pages on SPACE, parks by HQ, E opens its menu, 4 replays, skips on Esc" % pages.size())
    quit(0)
