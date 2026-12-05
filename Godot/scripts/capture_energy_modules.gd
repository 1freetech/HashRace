extends SceneTree
## Runtime proof for the dedicated Gas Turbine and Nuclear SMR campus modules,
## and for removal of the archive utility props.
## Run: xvfb-run -a godot --audio-driver Dummy --path Godot --rendering-method gl_compatibility --script res://scripts/capture_energy_modules.gd

const GasTurbineArt = preload("res://scripts/gas_turbine_art.gd")
const NuclearSmrArt = preload("res://scripts/nuclear_smr_art.gd")
const OUTPUT_DIR := "res://../visual-proof/energy-modules"
const MODULES := {
    "gas_turbine": {"art": GasTurbineArt, "prefix": "gas_turbine"},
    "nuclear_smr": {"art": NuclearSmrArt, "prefix": "nuclear_smr"},
}

var scene: Node2D

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("ENERGY MODULE PROOF FAIL: " + message)
    quit(1)

func _frames(count: int) -> void:
    for _i in range(count):
        await process_frame

func _shot(name: String) -> bool:
    scene.queue_redraw()
    await _frames(6)
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        return false
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
    return image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT_DIR, name])) == OK

func _run() -> void:
    var packed := load("res://scenes/world.tscn") as PackedScene
    if packed == null:
        _fail("world scene missing")
        return
    scene = packed.instantiate() as Node2D
    root.add_child(scene)
    await _frames(12)
    await create_timer(0.25).timeout

    if scene.get_node_or_null("ArchiveSpriteProps") != null:
        _fail("archive utility props are still in the live world")
        return
    if not (scene.call("_archive_prop_visual_bounds") as Array).is_empty():
        _fail("archive prop bounds still reserve campus space")
        return

    var inventory = scene.get("infrastructure_inventory")
    var company: Dictionary = scene.get("player")
    var nav = scene.get("grid_nav")
    if inventory == null or company.is_empty() or nav == null:
        _fail("inventory/company/navigation unavailable")
        return
    company["cash"] = 50000000.0
    if not await _shot("campus-without-archive-props"):
        _fail("cannot capture base campus")
        return

    for item_id in MODULES:
        var art: GDScript = MODULES[item_id]["art"]
        var prefix: String = MODULES[item_id]["prefix"]
        var price := float(inventory.item(item_id)["price"])
        var mw_before := float(company.get("mw", 0.0))
        var cash_before := float(company["cash"])
        scene.call("_campus_power_action", item_id, "buy")
        await _frames(3)
        var pad: Vector2 = scene.get(prefix + "_pad")
        var cells: Array = (scene.get(prefix + "_owned_cells") as Array).duplicate()
        if inventory.deployed_quantity(item_id) != 1 or pad == Vector2.ZERO or cells.is_empty():
            _fail("%s did not deploy onto a campus pad" % item_id)
            return
        if not is_equal_approx(float(company["cash"]), cash_before - price):
            _fail("%s purchase charged the wrong amount" % item_id)
            return
        if float(company.get("mw", 0.0)) <= mw_before:
            _fail("%s did not add site MW" % item_id)
            return
        for cell in cells:
            if nav.is_walkable(cell):
                _fail("%s plinth is not solid" % item_id)
                return
        # The character must still be able to walk all the way around the unit.
        var foot: Rect2 = art.ground(pad)
        var around := [pad + Vector2(0, 30), pad + Vector2(-foot.size.x * 0.5 - 30, -6), pad + Vector2(foot.size.x * 0.5 + 30, -6)]
        for i in range(around.size()):
            for j in range(i + 1, around.size()):
                if nav.find_path(around[i], around[j]).is_empty():
                    _fail("%s cuts off walking around its plinth" % item_id)
                    return
        if nav.find_path(scene.get("rep_pos"), pad + Vector2(0, 36)).is_empty():
            _fail("%s is not reachable on foot" % item_id)
            return
        # A second unit must be refused (one pad per module) without charging.
        var cash_after := float(company["cash"])
        if inventory.purchase_and_deploy(item_id, company) or not is_equal_approx(float(company["cash"]), cash_after):
            _fail("%s allowed a second pad or charged for it" % item_id)
            return

        scene.set("rep_pos", pad + Vector2(0, 70))
        scene.set_meta("hashrace_whole_map_camera_target", pad + Vector2(0, -50))
        scene.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 2.0)
        var regions := {}
        for i in range(4):
            if i > 0:
                scene.call("_turn_dedicated_power", item_id)
            if int(scene.get(prefix + "_facing")) != (1 + i) % 4 or scene.get(prefix + "_pad") != pad:
                _fail("%s turning moved the unit or skipped a facing" % item_id)
                return
            regions[art.texture(int(scene.get(prefix + "_facing"))).region] = true
            var panel = scene.get("dialog_panel")
            if panel is Control:
                (panel as Control).hide()
            if not await _shot("%s-%s" % [item_id, String(art.FACINGS[int(scene.get(prefix + "_facing"))]).to_lower()]):
                _fail("cannot capture " + item_id)
                return
            if scene.get(prefix + "_rect") != art.destination(pad):
                _fail("%s sprite was not drawn in the live game" % item_id)
                return
        if regions.size() != 4:
            _fail("%s did not show four distinct facings" % item_id)
            return

        scene.call("_campus_power_action", item_id, "store")
        await _frames(3)
        if scene.get(prefix + "_pad") != Vector2.ZERO or inventory.stored_quantity(item_id) != 1:
            _fail("%s storage did not clear its pad" % item_id)
            return
        for cell in cells:
            if not nav.is_walkable(cell):
                _fail("%s storage left collision behind" % item_id)
                return
        scene.call("_campus_power_action", item_id, "deploy")
        await _frames(3)
        if inventory.deployed_quantity(item_id) != 1 or scene.get(prefix + "_pad") == Vector2.ZERO:
            _fail("%s could not redeploy from storage" % item_id)
            return

    # Both units live at once must not overlap.
    var gas_rect: Rect2 = GasTurbineArt.destination(scene.get("gas_turbine_pad"))
    var smr_rect: Rect2 = NuclearSmrArt.destination(scene.get("nuclear_smr_pad"))
    if gas_rect.intersects(smr_rect):
        _fail("gas turbine and SMR pads overlap")
        return
    var mid: Vector2 = (gas_rect.get_center() + smr_rect.get_center()) * 0.5
    scene.set_meta("hashrace_whole_map_camera_target", mid)
    scene.set_meta("hashrace_whole_map_camera_zoom", Vector2.ONE * 1.0)
    if not await _shot("both-modules"):
        _fail("cannot capture combined view")
        return
    print("pads: gas=%s smr=%s" % [scene.get("gas_turbine_pad"), scene.get("nuclear_smr_pad")])
    print("ENERGY MODULE PROOF PASS: archive props removed; gas turbine + nuclear SMR buy/deploy/turn/store/redeploy rendered with walkable rings; " + ProjectSettings.globalize_path(OUTPUT_DIR))
    quit(0)
