extends SceneTree

# v0.196 proof: deal sheets say what changes hands; quantity changes rescale
# prices and are what actually gets delivered; selling to a rival works; the
# buy/sell menus describe the options.

const WORLD_SCENE := "res://scenes/world.tscn"
const OUTPUT_DIR := "res://../visual-proof"

func _initialize() -> void:
    call_deferred("_run")

func _require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error("V197 DEAL SHEET PROOF FAIL: " + message)
    quit(1)
    return false

func _wait_frames(count: int) -> void:
    for _frame in range(count):
        await process_frame

func _capture(filename: String) -> bool:
    var image := root.get_texture().get_image()
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
    return _require(image != null and image.save_png(ProjectSettings.globalize_path(OUTPUT_DIR + "/" + filename)) == OK, "could not save " + filename)

func _open(world: Node, rival_idx: int, kind: String) -> Node:
    var scene := world.call("_v165_start_rival_deal", rival_idx, kind) as Node
    if scene == null:
        return null
    for _f in range(240):
        if bool(scene.get("negotiation_active")):
            break
        await process_frame
    return scene

func _close_deal(scene: Node) -> void:
    for _i in range(16):
        if bool(scene.get("resolved")):
            break
        scene.call("_make_offer")
    await _wait_frames(3)
    scene.emit_signal("scene_closed", scene.get("last_result"))
    scene.queue_free()
    await _wait_frames(4)

func _run() -> void:
    var world := (load(WORLD_SCENE) as PackedScene).instantiate()
    root.add_child(world)
    await _wait_frames(24)
    var player: Dictionary = world.get("player")
    player["cash"] = 900000.0
    player["machines"] = 120
    player["mw"] = 1.2

    # Menus explain what's on offer.
    var rep: Dictionary = world.call("_v195_rep_entity_for", 0)
    world.call("_v197_trade_menu", 0, rep, "buy")
    var menu_text := (world.get("dialog_text") as Label).text
    if not _require(menu_text.contains("HOSTING") and menu_text.contains("per MW"), "buy menu does not describe the options"):
        return

    # Hosting: grow the lot, and that many slots arrive.
    var hosting := await _open(world, 0, "hosting")
    if not _require(hosting != null and String(hosting.get("sheet_unit")) == "hosted slot", "hosting deal has no deal sheet"):
        return
    var value_before := float(hosting.get("deal_value_usd"))
    var ask_before := float(hosting.get("opponent_offer"))
    var qty_before := float(hosting.get("sheet_qty"))
    hosting.call("change_quantity", 2)
    var qty_after := float(hosting.get("sheet_qty"))
    if not _require(qty_after > qty_before and float(hosting.get("deal_value_usd")) > value_before and float(hosting.get("opponent_offer")) > ask_before, "quantity change did not rescale the deal"):
        return
    await _wait_frames(30)
    if not _capture("v197-deal-sheet-buying.png"):
        return
    var machines_before := int(player["machines"])
    await _close_deal(hosting)
    if not _require(int(Dictionary(world.get("player"))["machines"]) - machines_before == int(qty_after), "hosting delivered %d slots, not the %d agreed" % [int(Dictionary(world.get("player"))["machines"]) - machines_before, int(qty_after)]):
        return

    # Power: shrink the lot, and that much power arrives.
    player = world.get("player")
    var power := await _open(world, 1, "power")
    power.call("change_quantity", -1)
    var mw_agreed := float(power.get("sheet_qty"))
    var mw_before := float(player["mw"])
    await _close_deal(power)
    if not _require(absf(float(Dictionary(world.get("player"))["mw"]) - mw_before - mw_agreed) < 0.0001, "power delivered does not match the agreed MW"):
        return

    # Selling miners to a rival.
    player = world.get("player")
    var sale := await _open(world, 2, "sell_asics")
    if not _require(sale != null and String(sale.get("direction")) == "sell", "sell deal did not open in sell mode"):
        return
    var sold := int(sale.get("sheet_qty"))
    var state_text := (sale.get("offer_state_label") as Label).text
    if not _require(float(sale.get("opponent_offer")) > 0.0 and state_text.contains("THEIR BID"), "buyer did not make a bid: " + state_text):
        return
    await _wait_frames(30)
    if not _capture("v197-deal-sheet-selling.png"):
        return
    var cash_before := float(player["cash"])
    var fleet_before := int(player["machines"])
    await _close_deal(sale)
    player = world.get("player")
    if not _require(int(player["machines"]) == fleet_before - sold and float(player["cash"]) > cash_before, "sale did not move miners out and cash in"):
        return
    print("V197 DEAL SHEET PROOF PASS: menus explain options, quantity rescales prices, agreed hosting slots and MW delivered, %d miners sold for cash." % sold)
    quit(0)
