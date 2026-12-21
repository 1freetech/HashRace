extends SceneTree

# v0.192 market proof: companies trade with each other and the HASHWIRE reel
# reports it; a distressed rival negotiates softly and offers a fire sale; a
# dominant rival opens higher.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("V193 MARKET PROOF FAIL: " + message)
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

func _close(scene: Node) -> void:
    scene.call("_walk_away")
    scene.emit_signal("scene_closed", {})
    scene.queue_free()
    await _wait_frames(4)

func _run() -> void:
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    await _wait_frames(20)

    world.call("debug_v193_run_market_months", 6)
    var news: Array = world.call("debug_v193_news")
    if not _require(news.size() >= 6, "market months produced only %d headlines" % news.size()):
        return
    var rivals: Array = world.get("rivals")
    var named := 0
    for raw in news:
        var text := String(Dictionary(raw)["text"])
        for r in rivals:
            if text.contains(String(Dictionary(r)["name"])):
                named += 1
                break
    if not _require(named >= 3, "headlines do not name the companies doing the deals"):
        return
    var label := world.get("v193_ticker_label") as Label
    label.text = String(world.call("_v193_ticker_text"))
    world.set("v193_ticker_x", 8.0)
    await _wait_frames(3)
    if not _capture("v193-hashwire-ticker.png"):
        return

    # Distressed: cash collapsed and losing money.
    var weak_idx := -1
    var strong_idx := -1
    # The collapse lands on the rival running the oldest, least efficient fleet.
    var worst_eff := INF
    for i in range(rivals.size()):
        if bool(Dictionary(rivals[i]).get("merged", false)):
            continue
        var eff := float(Dictionary(world.call("_v193_rival_position", rivals[i]).get("parts", {})).get("efficiency", 0.0))
        if eff < worst_eff:
            worst_eff = eff
            weak_idx = i
    for i in range(rivals.size()):
        if i != weak_idx and strong_idx < 0 and not bool(Dictionary(rivals[i]).get("merged", false)):
            strong_idx = i
    var weak: Dictionary = rivals[weak_idx]
    weak["v193_start_cash"] = maxf(float(weak["cash"]), 200000.0)
    weak["cash"] = float(weak["v193_start_cash"]) * 0.12
    # Standing is read from the rival's own books: a collapse means little
    # cash, falling cash and heavy debt.
    weak["debt"] = float(weak["v193_start_cash"]) * 3.0
    Dictionary(weak["personality"])["last_cash"] = float(weak["cash"]) * 1.6
    var weak_pos: Dictionary = world.call("_v193_rival_position", weak)
    if not _require(String(weak_pos["band"]) == "DISTRESSED", "collapsed rival is %s, not DISTRESSED" % String(weak_pos["band"])):
        return
    var scene := await _open_deal(world, weak_idx)
    if not _require(scene != null and bool(scene.get("negotiation_active")), "distressed rival deal did not open"):
        return
    var dialogue := (scene.get("dialogue") as RichTextLabel).text
    if not _require(String(scene.get("position_band")) == "DISTRESSED", "battle screen did not receive the rival's position"):
        return
    var greed := int(scene.get("opponent_greed"))
    var neutral_ask := roundf(float(scene.get("deal_value_usd")) * (0.92 + float(greed) * 0.003) / 100.0) * 100.0
    if not _require(float(scene.get("opponent_offer")) < neutral_ask, "distressed rival did not open below a neutral ask"):
        return
    if not _require(float(scene.get("fire_sale_price")) > 0.0 and dialogue.contains("sell the whole company"), "distressed rival did not float a fire sale"):
        return
    await _wait_frames(30)
    if not _capture("v193-distressed-negotiation.png"):
        return
    await _close(scene)

    # Dominant: cash tripled and far bigger than the player.
    var strong: Dictionary = rivals[strong_idx]
    strong["v193_start_cash"] = maxf(float(strong["cash"]), 100000.0)
    strong["cash"] = float(strong["v193_start_cash"]) * 4.0
    strong["machines"] = int(strong["machines"]) * 6
    Dictionary(strong["personality"])["last_cash"] = float(strong["cash"]) * 0.8
    var strong_scene := await _open_deal(world, strong_idx)
    if not _require(strong_scene != null and bool(strong_scene.get("negotiation_active")), "dominant rival deal did not open"):
        return
    var band := String(strong_scene.get("position_band"))
    if not _require(band == "STRONG" or band == "DOMINANT", "rich rival read as %s" % band):
        return
    var strong_greed := int(strong_scene.get("opponent_greed"))
    var strong_neutral := roundf(float(strong_scene.get("deal_value_usd")) * (0.92 + float(strong_greed) * 0.003) / 100.0) * 100.0
    if not _require(float(strong_scene.get("opponent_offer")) > strong_neutral, "dominant rival did not open above a neutral ask"):
        return
    if not _require(String(strong_scene.get("opponent_name")) != String(strong["name"]), "rival deal shows the company, not its representative"):
        return
    await _wait_frames(30)
    if not _capture("v193-dominant-negotiation.png"):
        return
    await _close(strong_scene)

    var fire_price := float(world.call("_v193_rival_sale_price", weak))
    print("V193 MARKET PROOF PASS: %d headlines (%d naming companies), distressed rival opens low with fire sale ~$%d, %s rival opens above neutral, reps named." % [news.size(), named, int(fire_price), band])
    quit(0)
