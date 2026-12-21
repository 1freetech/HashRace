extends SceneTree
const Save = preload("res://systems/campaign_save.gd")

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("LIVE CAMPAIGN FAIL: " + message)
    quit(1)

func _run() -> void:
    set_meta("hashrace_campaign_regression", true)
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "fixed")
    set_meta("hashrace_run_region", "center")
    var slot := Save.slot(self)
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(slot + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
    var packed := load("res://scenes/world.tscn") as PackedScene
    var world := packed.instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(8):
        await process_frame
    if not bool(world.get("run_ready")) or not bool(world.get("run_active")):
        _fail("configured campaign not active")
        return
    var boundary := float(world.call("rgn_next_halving_day"))
    world.set("elapsed_campaign_days", boundary - 0.5)
    world.call("_rgn_sync_chain")
    world.set("turn_length_idx", 0)
    world.call("_recalculate_campaign_turns")
    var pre := float(world.get("block_subsidy_btc"))
    if String(world.call("_run_phase")) != "BUILDUP":
        _fail("not in buildup")
        return
    world.call("_end_quarter")
    if float(world.get("elapsed_campaign_days")) >= boundary or not bool(world.get("live_quarter_confirmation_pending")):
        _fail("preview advanced time or did not arm")
        return
    world.call("_end_quarter")
    if not is_equal_approx(float(world.get("block_subsidy_btc")), pre * 0.5) or int(world.get("run_halvings")) != 1:
        _fail("settlement did not register exactly one subsidy cut")
        return
    if String(world.call("_run_phase")) != "RECOVERY":
        _fail("recovery phase not activated")
        return
    var state := Save.read(slot)
    if state.is_empty() or int(state.get("run_halvings", -1)) != 1:
        _fail("confirmed turn did not autosave")
        return
    var saved_player: Dictionary = state["player"]
    if not is_equal_approx(float(saved_player.get("equipment_last_fault_check_day", -1)), float(state["elapsed_campaign_days"])) or float(saved_player.get("equipment_next_fault_check_day", -1)) <= float(state["elapsed_campaign_days"]):
        _fail("autosave did not flush the settled equipment reliability clock")
        return
    if not bool(world.call("_run_save")):
        _fail("manual save failed")
        return
    state = Save.read(slot)
    var expected_story: Dictionary = state.get("campaign_story", {}).duplicate(true)
    if expected_story.is_empty():
        _fail("story director missing from save")
        return
    var expected_player: Dictionary = state["player"].duplicate(true)
    var expected_rivals: Array = state["rivals"].duplicate(true)
    if change_scene_to_file("res://scenes/campaign_setup.tscn") != OK:
        _fail("setup scene load failed")
        return
    await scene_changed
    current_scene.call("_run_load")
    await scene_changed
    world = current_scene
    for i in range(8):
        await process_frame
    if world.get("player") != expected_player or world.get("rivals") != expected_rivals:
        _print_diff("player", expected_player, world.get("player"))
        _print_diff("rivals", expected_rivals, world.get("rivals"))
        _fail("player or rival state changed during restore")
        return
    if world.get("campaign_story").state != expected_story:
        _fail("story director state did not round-trip")
        return
    if int(world.get("run_halvings")) != 1 or String(world.call("_run_phase")) != "RECOVERY" or not is_equal_approx(float(world.get("elapsed_campaign_days")), float(state["elapsed_campaign_days"])):
        _fail("halving state or calendar did not round-trip")
        return
    if not is_equal_approx(float(world.get("block_subsidy_btc")), pre * 0.5):
        _fail("restored subsidy incorrect")
        return
    world.call("_run_report")
    current_scene = null
    world.queue_free()
    for i in range(4):
        await process_frame
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(slot + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
    print("LIVE CAMPAIGN PASS: setup, preview, settlement, halving, autosave, manual save, menu load, restored state")
    quit(0)

func _print_diff(path: String, expected: Variant, actual: Variant) -> void:
    if expected is Dictionary and actual is Dictionary:
        for key in expected:
            if not actual.has(key):
                print("RESTORE DIFF ", path, ".", key, " missing")
            else:
                _print_diff(path + "." + str(key), expected[key], actual[key])
        for key in actual:
            if not expected.has(key):
                print("RESTORE DIFF ", path, ".", key, " unexpected ", str(actual[key]))
    elif expected is Array and actual is Array:
        if expected.size() != actual.size():
            print("RESTORE DIFF ", path, " size ", expected.size(), " -> ", actual.size())
        for i in range(mini(expected.size(), actual.size())):
            _print_diff(path + "[" + str(i) + "]", expected[i], actual[i])
    elif expected != actual:
        print("RESTORE DIFF ", path, " expected ", str(expected), " actual ", str(actual))
