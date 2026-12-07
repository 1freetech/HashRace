extends SceneTree

# v0.192 proof: a nearby rep hails the player with a pitch bubble, talking to
# them opens with that pitch beside their portrait, an unsolicited supplier
# offer opens the battle screen with a pitch, and the typed COUNTER OFFER and
# NEGOTIATE commands drive the deal.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("V192 ENCOUNTER PROOF FAIL: " + message)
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
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    await _wait_frames(16)

    var entities: Array = world.get("entities")
    var rep_index := -1
    for i in range(entities.size()):
        if String((entities[i] as Dictionary).get("kind", "")) == "partner_rep":
            rep_index = i
            break
    if not _require(rep_index >= 0, "no partner rep in the world"):
        return
    var rep: Dictionary = entities[rep_index]
    world.set("rep_pos", Vector2(rep["pos"]) + Vector2(-110.0, 40.0))
    var camera := world.get("camera") as Camera2D
    if camera != null:
        camera.position = Vector2(rep["pos"]) + Vector2(0.0, -40.0)
    await _wait_frames(4)
    var hailer := String(world.call("debug_v192_force_hail"))
    if not _require(hailer != "", "no nearby rep hailed the player"):
        return
    var hails: Dictionary = world.get("v192_hails")
    var hail_text := String(Dictionary(hails[hailer])["text"])
    await _wait_frames(20)
    if not _capture("v192-street-hail.png"):
        return

    var talk_index := rep_index
    for i in range(entities.size()):
        if String((entities[i] as Dictionary).get("name", "")) == hailer:
            talk_index = i
    world.call("_open_entity", talk_index)
    await _wait_frames(3)
    var dialog_text := world.get("dialog_text") as Label
    if not _require(dialog_text != null and dialog_text.text.begins_with("“" + hail_text), "dialog does not open with the rep's pitch"):
        return
    if not _capture("v192-rep-pitch-dialog.png"):
        return
    world.call("_close_dialog") if world.has_method("_close_dialog") else null

    var scene := world.call("_launch_computer_company_offer", 0) as Node
    if not _require(scene != null, "computer company encounter did not open"):
        return
    for _f in range(180):
        if bool(scene.get("negotiation_active")):
            break
        await process_frame
    if not _require(bool(scene.get("negotiation_active")), "encounter negotiation did not open"):
        return
    var dialogue := scene.get("dialogue") as RichTextLabel
    if not _require(dialogue.text.contains("approaches you"), "unsolicited encounter does not open with an approach"):
        return
    if not _require(float(scene.get("opponent_offer")) > 0.0, "counterparty did not state an ask"):
        return
    var amount_input := scene.get("amount_input") as LineEdit
    var patience_before := int(scene.get("patience"))
    if not _require(int(scene.get("patience_max")) == 10 and patience_before >= 2 and patience_before <= 10, "patience is not rated out of 10"):
        return
    amount_input.text = "$1,000"
    scene.call("_counter_offer")
    await _wait_frames(2)
    if not _require(is_equal_approx(float(scene.get("player_offer")), 1000.0), "typed counter amount was not used"):
        return
    if not _require(int(scene.get("patience")) == patience_before - 2 or bool(scene.get("resolved")), "lowball did not cost patience"):
        return
    if not bool(scene.get("resolved")):
        scene.call("_negotiate")
        await _wait_frames(40)
    if not _require(int(scene.get("talk_count")) >= 1 or bool(scene.get("resolved")), "NEGOTIATE did not run a talk round"):
        return
    await _wait_frames(30)
    if not _capture("v192-encounter-negotiation.png"):
        return
    print("V192 ENCOUNTER PROOF PASS: street hail, pitch dialog, unsolicited encounter opener, typed counter offer, negotiate talk round, patience.")
    quit(0)
