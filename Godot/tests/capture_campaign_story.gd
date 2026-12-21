extends SceneTree
func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("STORY PROOF FAIL: " + message)
    quit(1)

func _run() -> void:
    set_meta("hashrace_company_idx", 0)
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_run_goal", "survive")
    set_meta("hashrace_run_market", "bull")
    set_meta("hashrace_run_power", "market")
    set_meta("hashrace_run_region", "center")
    var packed := load("res://scenes/world.tscn") as PackedScene
    var world := packed.instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(14):
        await process_frame
    # A controlled distressed rival fixture drives the same director and actual journal used by players.
    var rivals: Array = world.get("rivals")
    rivals[0]["receivership"] = true
    world.get("campaign_story").state["next"] = 0.0
    world.call("_story_tick")
    world.call("_story_open")
    for i in range(12):
        await process_frame
    var window := world.get("story_window") as Window
    if window == null or not window.visible:
        _fail("live journal did not open")
        return
    var description := window.find_child("StoryDescription", true, false) as Label
    if description == null or not description.text.contains("receivership") or not description.text.contains("ASICs"):
        _fail("journal does not render actual rival details")
        return
    await create_timer(0.25).timeout
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        _fail("no rendered viewport")
        return
    var dir := ProjectSettings.globalize_path("res://../visual-proof")
    DirAccess.make_dir_recursive_absolute(dir)
    if image.save_png(dir + "/hashrace-story-journal.png") != OK:
        _fail("PNG save failed")
        return
    world.call("_story_close")
    await process_frame
    if is_instance_valid(world.get("story_window")):
        _fail("journal failed to close")
        return
    print("STORY PROOF PASS")
    quit(0)
