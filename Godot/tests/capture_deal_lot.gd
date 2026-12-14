extends SceneTree
func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("DEAL LOT PROOF FAIL: " + message)
    quit(1)

func _run() -> void:
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(16):
        await process_frame
    var player: Dictionary = world.get("player")
    var rivals: Array = world.get("rivals")
    player["cash"] = 10000000.0
    var scene := world.call("_v165_start_rival_deal", 0, "asics") as Node
    if scene == null or String(scene.get("sheet_unit")) != "used ASIC":
        _fail("no live lot sheet")
        return
    var before := float(scene.get("sheet_qty"))
    var initial_value := float(scene.get("deal_value_usd"))
    scene.call("change_quantity", 1)
    var agreed := int(scene.get("sheet_qty"))
    if agreed <= int(before) or float(scene.get("deal_value_usd")) <= initial_value:
        _fail("quantity does not rescale")
        return
    for i in range(20):
        await process_frame
    if DisplayServer.get_name() != "headless":
        var img := root.get_texture().get_image()
        var dir := ProjectSettings.globalize_path("res://../visual-proof")
        DirAccess.make_dir_recursive_absolute(dir)
        if img == null or img.is_empty() or img.save_png(dir + "/hashrace-deal-lot.png") != OK:
            _fail("render failed")
            return
    var previous := int(player["machines"])
    var seller_before := int(rivals[0]["machines"])
    var cash_before := float(player["cash"])
    var seller_cash := float(rivals[0]["cash"])
    var amount := float(scene.get("deal_value_usd"))
    scene.call("_resolve", true, "offer_accepted", amount, 1)
    if int(player["machines"]) != previous + agreed or int(rivals[0]["machines"]) != seller_before - agreed:
        _fail("fleet transfer does not conserve quantities")
        return
    if not is_equal_approx(float(player["cash"]), cash_before - amount) or not is_equal_approx(float(rivals[0]["cash"]), seller_cash + amount):
        _fail("cash transfer does not conserve payment")
        return
    print("DEAL LOT PROOF PASS")
    quit(0)
