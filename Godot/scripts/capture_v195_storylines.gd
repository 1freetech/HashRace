extends SceneTree

# v0.194 proof: rival feuds and alliances, rival offers and rep favours (kept,
# broken and ignored), bloc pricing, the standings and storylines screens, and
# saving, loading and continuing a campaign.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("V195 STORYLINE PROOF FAIL: " + message)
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

func _memory_types(world: Node, key: String) -> Array:
    var out: Array = []
    for raw in world.call("debug_v194_memory", key):
        out.append(String(Dictionary(raw)["type"]))
    return out

func _run() -> void:
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    await _wait_frames(24)
    var player: Dictionary = world.get("player")
    player["cash"] = 600000.0

    # Feud and alliance form from tie shifts, and make the news.
    var ties: Dictionary = world.get("v195_ties")
    ties["0:1"] = -35
    ties["2:3"] = 35
    ties["2:4"] = -35
    world.call("_v195_shift_tie", 0, 1, -10, "scarce grid power")
    world.call("_v195_shift_tie", 2, 3, 10, "a power deal")
    world.call("_v195_shift_tie", 2, 4, -10, "a fire sale")
    var news: Array = world.call("debug_v193_news")
    var feud_news := false
    var alliance_news := false
    for raw in news:
        var text := String(Dictionary(raw)["text"])
        feud_news = feud_news or text.begins_with("FEUD:")
        alliance_news = alliance_news or text.begins_with("ALLIANCE:")
    if not _require(feud_news and alliance_news, "feud and alliance were not reported on HASHWIRE"):
        return
    if not _require(not bool(world.call("_v195_can_trade", (world.get("rivals") as Array)[0], (world.get("rivals") as Array)[1])), "feuding rivals still trade with each other"):
        return
    world.call("debug_v193_run_market_months", 3)

    # A joint venture offer, delivered and accepted.
    var offers: Array = world.get("v195_offers")
    var turn := int(world.get("turn"))
    offers.append({"id": 900, "kind": "joint_venture", "rival": 5, "made": turn, "expires": turn + 2, "cost": 30000.0, "mw": 0.25, "pitch": "Let's build something bigger than either of us."})
    (world.get("v195_queue") as Array).append(900)
    world.call("_v195_deliver")
    await _wait_frames(4)
    var dialog_title := world.get("dialog_title") as Label
    if not _require(dialog_title != null and dialog_title.text.begins_with("INCOMING"), "rival offer was not delivered"):
        return
    if not _capture("v195-rival-offer.png"):
        return
    var mw_before := float(player.get("mw", 0.0))
    if not _require(String(world.call("v195_answer_offer", 900, true)) == "accepted" and float(player["mw"]) > mw_before, "joint venture did not add capacity"):
        return

    # Joining an alliance changes prices with members and their enemies.
    offers.append({"id": 901, "kind": "alliance_invite", "rival": 2, "bloc": [2, 3], "made": turn, "expires": turn + 2, "pitch": "Join us."})
    world.call("v195_answer_offer", 901, true)
    var member: Dictionary = world.call("_v195_bloc_context", {"rival_idx": 3})
    var enemy: Dictionary = world.call("_v195_bloc_context", {"rival_idx": 4})
    if not _require(float(member.get("bloc_ask", 0.0)) < 0.0 and float(enemy.get("bloc_ask", 0.0)) > 0.0, "alliance pricing did not apply"):
        return

    # An offer left to expire is remembered as ignored.
    offers.append({"id": 902, "kind": "buyout", "rival": 6, "made": turn - 3, "expires": turn - 1, "machines": 2, "price": 1400.0, "pitch": "Sell to us."})
    world.call("_v195_expire")
    if not _require(_memory_types(world, "rival:6").has("ignored"), "unanswered offer was not remembered"):
        return

    # Favours: one kept, one broken.
    var requests: Array = world.get("v195_requests")
    requests.append({"id": 903, "key": "rival:7", "rep": "Test Rep", "kind": "capacity", "status": "active", "made": turn, "due": turn + 2, "target_mw": float(player["mw"]) - 0.01, "reward": 8000.0, "ask": "Grow."})
    requests.append({"id": 904, "key": "rival:8", "rep": "Other Rep", "kind": "exclusive", "status": "active", "made": turn, "due": turn + 2, "enemy": 1, "reward": 6000.0, "ask": "No deals with them."})
    world.call("_v195_note_player_deal", {"success": true, "rival_idx": 1})
    world.call("_v195_check_requests")
    if not _require(_memory_types(world, "rival:7").has("kept_word"), "kept promise was not remembered"):
        return
    if not _require(_memory_types(world, "rival:8").has("broke_word"), "broken promise was not remembered"):
        return
    var line := String(Dictionary(world.call("_v194_memory_context", "rival:8"))["memory_line"])
    if not _require(line.contains("broke"), "broken promise does not change what the rep says"):
        return

    # Screens.
    world.call("_v195_close_dialog")
    world.set("v196_profile", 0)
    world.call("_activate_workspace", "league")
    await _wait_frames(4)
    if not _capture("v195-league-standings.png"):
        return
    world.call("_activate_workspace", "storylines")
    await _wait_frames(4)
    if not _capture("v195-storylines-journal.png"):
        return
    world.call("_activate_workspace", "world")

    # Save, change, load.
    player["cash"] = 123456.0
    if not _require(bool(world.call("v196_save", "1")), "save failed"):
        return
    player["cash"] = 1.0
    if not _require(bool(world.call("v196_load", "1")), "load failed"):
        return
    var reloaded: Dictionary = world.get("player")
    if not _require(is_equal_approx(float(reloaded["cash"]), 123456.0), "load did not restore cash"):
        return
    if not _require(_memory_types(world, "rival:8").has("broke_word") and not (world.get("v195_story_log") as Array).is_empty(), "load did not restore memories and storylines"):
        return

    # Continue from the start screen: a fresh world picks up the save.
    world.queue_free()
    await _wait_frames(4)
    set_meta("hashrace_load_slot", "1")
    var fresh := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(fresh)
    await _wait_frames(30)
    if not _require(is_equal_approx(float(Dictionary(fresh.get("player"))["cash"]), 123456.0), "continue did not load the saved campaign"):
        return
    print("V195 STORYLINE PROOF PASS: feuds and alliances on HASHWIRE, feuding rivals stop trading, offers delivered and accepted, alliance pricing, ignored offers and kept/broken favours remembered, standings and journal screens, save/load and continue.")
    quit(0)
