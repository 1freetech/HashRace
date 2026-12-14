extends SceneTree

# Real-time clock proof: the clock panel by day, the evening price peak with
# an event running, and night lighting at live speed.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"
const GameClock = preload("res://systems/game_clock.gd")

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("CLOCK PROOF FAIL: " + message)
    quit(1)
    return false

func _wait_frames(count: int) -> void:
    for _frame in range(count):
        await process_frame

func _capture(filename: String) -> bool:
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        return _require(false, "rendered frame was empty: " + filename)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
    return _require(image.save_png(ProjectSettings.globalize_path(OUTPUT_DIR + "/" + filename)) == OK, "could not save " + filename)

func _run() -> void:
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _wait_frames(12)
    world.set("econ_roll_override", 0.99)
    var panel: Control = world.get("clock_panel")
    if not _require(panel != null and panel.visible, "clock panel missing"):
        return
    await _wait_frames(4)
    if not await _capture("clock-day.png"):
        return
    # Evening peak with a heatwave running.
    var player: Dictionary = world.get("player")
    player["econ_events"] = [{"id": "heatwave", "start": 0.0, "end": 30.0, "until_text": "31 JAN 2027"}]
    player["clock_day"] = 17.5 / 24.0
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_set_speed", GameClock.PAUSE)
    await _wait_frames(4)
    var text := String((world.get("clock_info_label") as Label).text)
    if not _require(text.contains("PEAK") and text.contains("Heatwave"), "peak/event not shown: " + text):
        return
    if not await _capture("clock-peak.png"):
        return
    player["clock_day"] = 23.0 / 24.0
    await _wait_frames(4)
    var tint: Color = (world.get("clock_modulate") as CanvasModulate).color
    if not _require(tint.b > tint.r and tint.r < 0.6, "night tint missing: %s" % str(tint)):
        return
    var level := float(world.get_meta("hashrace_night_level", 0.0))
    var count := int(world.get_meta("hashrace_night_light_count", 0))
    if not _require(level > 0.99 and count >= 30, "night lights missing: level %.2f, %d lights" % [level, count]):
        return
    var lights: Array = (world.get("night_lights") as Node2D).get("lights")
    var kinds := {}
    for l in lights:
        kinds[String((l as Dictionary)["kind"])] = true
    for k in ["lamp", "window", "door", "prop"]:
        if not _require(kinds.has(k), "no %s lights at night" % k):
            return
    if not await _capture("clock-night.png"):
        return
    # Daylight switches the lights off again.
    player["clock_day"] = 1.0 + 12.0 / 24.0
    world.call("clock_set_speed", GameClock.LIVE)
    world.call("clock_set_speed", GameClock.PAUSE)
    await _wait_frames(3)
    if not _require(float(world.get_meta("hashrace_night_level", 1.0)) == 0.0 and not (world.get("night_lights") as Node2D).visible, "lights still on at noon"):
        return
    print("CLOCK PROOF PASS")
    quit(0)
