extends SceneTree

# v0.193 proof: live-news parsing and the HASHWIRE/LIVE toggle, gear upgrades
# that change negotiations, and reps who remember lowballs, closes and pitches
# you walked past.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"
const SAMPLE := '[{"title":{"rendered":"OSSEC.021: Van der Pauw Sheet Resistance"}},{"title":{"rendered":"Miner signs 50&#8197;MW hosting deal &amp; expands"}},{"title":{"rendered":"Hashrate hits new high"}}]'

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("V194 DEPTH PROOF FAIL: " + message)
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

func _open_deal(world: Node, rival_idx: int) -> Node:
    var scene := world.call("_v165_start_rival_deal", rival_idx, "asics") as Node
    if scene == null:
        return null
    for _f in range(240):
        if bool(scene.get("negotiation_active")):
            break
        await process_frame
    return scene

func _run() -> void:
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    await _wait_frames(20)

    # Live news parsing (offline sample) and the toggle.
    var parsed: Array = world.call("v194_parse_live", SAMPLE)
    if not _require(parsed.size() == 2 and not String(parsed[0]).contains("OSSEC") and String(parsed[0]).contains("& expands"), "live news parser kept tutorials or failed to decode: %s" % str(parsed)):
        return
    var start_mode := String(world.get("v194_news_mode"))
    var toggled := String(world.call("v194_toggle_news"))
    if not _require(toggled != start_mode, "news toggle did not switch modes"):
        return
    if toggled == "live":
        world.call("v194_toggle_news")
    await _wait_frames(2)

    # Gear upgrades spend game cash and feed negotiations.
    var player: Dictionary = world.get("player")
    player["cash"] = 500000.0
    var cash_before := float(player["cash"])
    world.call("v194_upgrade_gear", "scouter")
    world.call("v194_upgrade_gear", "scouter")
    world.call("v194_upgrade_gear", "tablet")
    var gear: Dictionary = world.call("_v194_gear_context")
    if not _require(int(gear["gear_leverage"]) == 10 and int(gear["gear_reputation"]) == 5, "gear did not upgrade: %s" % str(gear)):
        return
    if not _require(is_equal_approx(cash_before - float(player["cash"]), 34000.0), "gear did not cost $34,000 of game cash"):
        return
    world.call("_show_wardrobe")
    await _wait_frames(6)
    if not _capture("v194-wardrobe-gear.png"):
        return
    world.call("_hide_wardrobe")

    # First deal: lowball, then close. The rep should remember both.
    var scene := await _open_deal(world, 0)
    if not _require(scene != null and bool(scene.get("negotiation_active")), "rival deal did not open"):
        return
    if not _require(int(scene.get("player_leverage")) >= 10, "gear leverage did not reach the negotiation"):
        return
    (scene.get("amount_input") as LineEdit).text = "500"
    scene.call("_counter_offer")
    for _i in range(12):
        if bool(scene.get("resolved")):
            break
        scene.call("_make_offer")
    await _wait_frames(4)
    scene.emit_signal("scene_closed", scene.get("last_result"))
    scene.queue_free()
    await _wait_frames(6)
    var memory: Array = world.call("debug_v194_memory", "rival:0")
    var types: Array = []
    for raw in memory:
        types.append(String(Dictionary(raw)["type"]))
    if not _require(types.has("lowballed"), "rep did not remember the lowball: %s" % str(types)):
        return

    # Second meeting: they bring it up.
    var again := await _open_deal(world, 0)
    if not _require(again != null and String(again.get("memory_line")) != "", "rep had nothing to say about last time"):
        return
    if not _require((again.get("dialogue") as RichTextLabel).text.contains(String(again.get("memory_line")).substr(0, 20)), "memory line not spoken in the negotiation"):
        return
    await _wait_frames(30)
    if not _capture("v194-rep-remembers.png"):
        return
    again.call("_walk_away")
    again.emit_signal("scene_closed", again.get("last_result"))
    again.queue_free()
    await _wait_frames(6)

    # Walking past a pitch is remembered as well.
    var entities: Array = world.get("entities")
    var rep_index := -1
    for i in range(entities.size()):
        if String(Dictionary(entities[i]).get("kind", "")) == "partner_rep":
            rep_index = i
            break
    world.set("rep_pos", Vector2(Dictionary(entities[rep_index])["pos"]) + Vector2(-100.0, 30.0))
    var hailer := String(world.call("debug_v192_force_hail"))
    if not _require(hailer != "", "no rep hailed"):
        return
    var hails: Dictionary = world.get("v192_hails")
    var mkey := String(Dictionary(hails[hailer]).get("mkey", ""))
    world.call("_v192_update_hails", 10.0)
    var ignored: Array = world.call("debug_v194_memory", mkey)
    if not _require(not ignored.is_empty() and String(Dictionary(ignored[0])["type"]) == "ignored", "ignored pitch was not remembered (%s)" % mkey):
        return

    # Real fetch, informational only: CI runners have internet, sandboxes may not.
    if String(world.get("v194_news_mode")) != "live":
        world.call("v194_toggle_news")
    for _f in range(600):
        await process_frame
        var status := String(world.get("v194_live_status"))
        if status == "ok" or status == "offline":
            break
    var live_items: Array = world.get("v194_live_items")
    print("V194 LIVE NEWS STATUS: %s, %d headlines%s" % [String(world.get("v194_live_status")), live_items.size(), (": " + String(live_items[0])) if not live_items.is_empty() else ""])
    world.call("v194_toggle_news")

    print("V194 DEPTH PROOF PASS: live news parsed and toggled, gear upgrades bought and applied, reps remember lowballs and ignored pitches and bring them up.")
    quit(0)
