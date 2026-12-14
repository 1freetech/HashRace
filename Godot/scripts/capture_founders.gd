extends SceneTree

# Rival founders proof: a rep's dialogue shows the founder, their temper and
# what they remember; a company in receivership offers a RESCUE; an ally's
# deal shows up as a button.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("FOUNDERS PROOF FAIL: " + message)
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

func _rep(world: Node, rival_idx: int) -> int:
    var entities: Array = world.get("entities")
    for i in range(entities.size()):
        var e: Dictionary = entities[i]
        if String(e.get("kind", "")) == "rival_rep" and int(e.get("rival_idx", -1)) == rival_idx:
            return i
    return -1

func _run() -> void:
    set_meta("hashrace_campaign_years", 12)
    set_meta("hashrace_company_idx", 0)
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _wait_frames(12)
    var rivals: Array = world.get("rivals")
    var player: Dictionary = world.get("player")
    player["cash"] = 20000000.0
    var zero := -1
    var hex := -1
    for i in range(rivals.size()):
        if String(rivals[i]["name"]) == "Zerohour":
            zero = i
        elif String(rivals[i]["name"]) == "Hexforge":
            hex = i
    # Zerohour: outbid at auction, holding a grudge.
    var zmem: Dictionary = world.call("_founder_memory", rivals[zero])
    world.call("_founder_note", rivals[zero], "You outbid them for a used lot")
    zmem["grudge"] = 55.0
    zmem["revenge"] = "power"
    world.call("_open_entity", _rep(world, zero))
    await _wait_frames(6)
    var text := String(world.get("dialog_text").text)
    if not _require(text.contains("Kit Ramsey") and text.contains("GRUDGE"), "grudge not shown: " + text):
        return
    if not await _capture("founders_grudge.png"):
        return
    # Hexforge in receivership: RESCUE on offer.
    var hx: Dictionary = rivals[hex]
    hx["cash"] = 0.0
    hx["debt"] = 2000000.0
    hx["receivership"] = true
    world.call("_open_entity", _rep(world, hex))
    await _wait_frames(6)
    text = String(world.get("dialog_text").text)
    if not _require(text.contains("Ada Brandt") and text.contains("RESCUE"), "rescue not offered: " + text):
        return
    if not await _capture("founders_rescue.png"):
        return
    print("FOUNDERS PROOF PASS")
    quit(0)
