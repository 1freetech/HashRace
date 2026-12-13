extends SceneTree

# v0.193 visual proof: campaign setup, HQ City HUD (calendar + minimap +
# gates), the world map, and every outer region with a panel open.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v193_regions.gd

const OUT_DIR := "res://../visual-proof"

var shots: Array = []

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("HASH RACE V193 CAPTURE FAIL: " + message)
    quit(1)

func _settle(frames: int = 10) -> void:
    for _i in range(frames):
        await process_frame
    await create_timer(0.15).timeout

func _shot(name: String) -> void:
    var image: Image = root.get_texture().get_image()
    if image == null or image.is_empty():
        _fail("no image for " + name)
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var path := ProjectSettings.globalize_path("%s/v193-%s.png" % [OUT_DIR, name])
    image.save_png(path)
    shots.append(path)

func _run() -> void:
    # 1. Campaign setup with the any-length campaign entry.
    var setup := (load("res://scenes/campaign_setup.tscn") as PackedScene).instantiate()
    root.add_child(setup)
    await _settle(6)
    var spin := setup.get("years_spin") as SpinBox
    spin.value = 114
    await _settle(4)
    await _shot("1-setup")
    setup.queue_free()
    await _settle(2)

    # 2. HQ City with a mid-game company.
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(16)
    var player: Dictionary = world.get("player")
    player["cash"] = 4.0e9
    world.set("player", player)
    world.set("rgn_gate_cooldown", 9999.0)
    _build_demo_sites(world)
    world.call("_refresh_ui")
    var gates: Dictionary = world.call("_rgn_gate_points")
    var near_gate: Vector2 = gates["north"] + Vector2(0.0, 220.0)
    world.set("rep_pos", near_gate)
    world.set("click_target", near_gate)
    await _settle(14)
    await _shot("2-hq-city")

    # 3. World map.
    world.call("rgn_toggle_world_map")
    await _settle(8)
    await _shot("3-world-map")
    world.call("rgn_toggle_world_map")

    # 4-7. Each outer region, with the live world detached like SceneManager does.
    root.remove_child(world)
    for spec in [["west", "site", 0, "4-frontier"], ["east", "asic_market", -1, "5-supply-port"], ["south", "contract_desk", -1, "6-grid-government"], ["north", "partner", 1, "7-partner-ridge"]]:
        var region_id := String(spec[0])
        set_meta("hashrace_region_id", region_id)
        set_meta("hashrace_region_world", world)
        var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
        root.add_child(region)
        current_scene = region
        await _settle(6)
        var target: Dictionary = {}
        for b in region.get("buildings"):
            var bd: Dictionary = b
            if String(bd["kind"]) == String(spec[1]) and (int(spec[2]) < 0 or int(bd.get("site_idx", bd.get("partner_idx", -1))) == int(spec[2])):
                target = bd
                break
        if target.is_empty():
            _fail("no %s building in %s" % [spec[1], region_id])
            return
        var r: Rect2 = target["rect"]
        region.set("rep_pos", Vector2(r.get_center().x, r.end.y + 40.0) if String(spec[1]) != "site" else Vector2(r.get_center().x, r.position.y + 420.0))
        region.set("gate_cooldown", 9999.0)
        await _settle(6)
        region.call("_open", target)
        await _settle(8)
        await _shot(String(spec[3]))
        root.remove_child(region)
        region.queue_free()
        await _settle(2)

    root.add_child(world)
    world.queue_free()
    print("HASH RACE V193 CAPTURE PASS: %s" % ", ".join(PackedStringArray(shots)))
    quit(0)

## Wind Plains grows past 100 MW with containers and halls; one hall is still
## being built. River Valley holds a few containers.
func _build_demo_sites(world: Node) -> void:
    var sites: Array = world.get("rgn_sites")
    for i in [0, 1]:
        world.call("rgn_claim_site", i)
    var wind: Dictionary = sites[0]
    wind["grid_limit_mw"] = 1000.0
    wind["permit"] = "approved"
    sites[0] = wind
    world.set("rgn_sites", sites)
    for _k in range(3):
        world.call("rgn_build_module", 0, 0, "modular")
    for _k in range(2):
        world.call("rgn_build_module", 0, 0, "hall")
    world.call("_rgn_advance", 130.0)
    # 13 MW + 2 x 2.5 MW + 4 x 25 MW = 118 MW, past the 100 MW campus tier.
    for _k in range(2):
        world.call("rgn_build_module", 0, 1, "modular")
    for _k in range(4):
        world.call("rgn_build_module", 0, 1, "hall")
    world.call("_rgn_advance", 190.0)
    for _k in range(3):
        world.call("rgn_build_module", 0, 2, "modular")
    world.call("rgn_build_module", 0, 2, "hall")
    world.call("_rgn_advance", 280.0)
    world.call("rgn_build_module", 0, 2, "hall")
    world.call("rgn_build_module", 0, 2, "modular")
    for _k in range(4):
        world.call("rgn_build_module", 1, 0, "modular")
    world.call("_rgn_advance", 25.0)
    world.call("rgn_buy_miners", 20000)
    world.call("rgn_order_grid", 1)
