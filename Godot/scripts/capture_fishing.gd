extends SceneTree

# Fishing (scripts/fishing_spot.gd): the tag by the water, every step of a cast
# in all four directions and on the ice, a catch, the tackle box, the log and
# the shop page. HASHRACE_FISHING=lake-wait,ice-fight limits the list.
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_fishing.gd

const OUT_DIR := "res://../visual-proof"
const Fishing = preload("res://systems/fishing.gd")

## Name: [region ("" is HQ City), where to stand, facing, moment, fish, zoom].
const SHOTS := {
    "hq-tag": ["", Vector2(490.0, 1752.0), "down", "tag", "", 1.0],
    "hq-ready": ["", Vector2(490.0, 1752.0), "down", "ready", "", 1.0],
    "hq-fight": ["", Vector2(2560.0, 690.0), "right", "run", "striper", 1.0],
    "hq-landed": ["", Vector2(2560.0, 690.0), "right", "landed", "moonfish", 1.0],
    "lake-power": ["north", Vector2(600.0, 1870.0), "left", "power", "", 1.0],
    "lake-wait": ["north", Vector2(600.0, 1870.0), "left", "wait", "", 1.0],
    "lake-bite": ["north", Vector2(600.0, 1870.0), "left", "bite", "", 1.0],
    "lake-landed": ["north", Vector2(600.0, 1870.0), "left", "landed", "largemouth", 1.0],
    "river-fight": ["west", Vector2(3480.0, 146.0), "up", "fight", "salmon", 1.0],
    "ice-wait": ["west", Vector2(4500.0, 3380.0), "right", "wait", "", 1.0],
    "ice-landed": ["west", Vector2(4400.0, 3380.0), "down", "landed", "char", 1.0],
    "harbour-wait": ["east", Vector2(680.0, 1590.0), "down", "wait", "", 1.0],
    "harbour-boot": ["east", Vector2(680.0, 1590.0), "right", "landed", "boot", 1.0],
    "reservoir-fight": ["cascade", Vector2(700.0, 470.0), "up", "run", "laketrout", 1.0],
}

var world: Node

func _initialize() -> void:
    call_deferred("_run")

func _save(shot: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/fishing-%s.png" % [OUT_DIR, shot]))

func _advance(spot: Node, seconds: float, held: bool = false) -> void:
    var t := 0.0
    while t < seconds:
        t += 1.0 / 60.0
        spot.held = held
        spot.advance(1.0 / 60.0, false)

func _pose(host: Node, moment: String, fish: String) -> void:
    var spot: Node = host.get("fishing")
    if moment == "tag":
        spot.look_in = 0.0
        spot.advance(0.1, false)
        return
    spot.start()
    if not spot.active():
        push_error("FISHING PROOF: no water at %s" % str(host.call("fishing_foot")))
        return
    _advance(spot, 0.6)
    if moment == "ready":
        return
    spot.press()
    if moment == "power":
        _advance(spot, 0.95, true)
        return
    _advance(spot, 0.9, true)
    spot.release()
    await process_frame
    _advance(spot, 0.8)
    if moment == "wait":
        _advance(spot, 0.9)
        return
    var s: Fishing.Session = spot.session
    s.wait_for = s.clock
    _advance(spot, 0.05)
    if moment == "bite":
        return
    spot.press()
    var sp := Fishing.species(fish)
    var cm := lerpf(float(sp["cm"][0]), float(sp["cm"][1]), 0.62)
    s.catch_info = {"id": fish, "cm": cm, "kg": Fishing.weight(sp, cm), "size": 0.62}
    s.run_left = 9.0
    s.line = 0.6
    s.tension = 0.45
    _advance(spot, 0.5, true)
    if moment == "fight":
        return
    if moment == "run":
        s.running = true
        s.tension = 0.7
        _advance(spot, 0.45, false)
        return
    s.line = 0.01
    _advance(spot, 1.0, true)

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    set_meta("hashrace_company_idx", 0)
    world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for _i in range(16):
        await process_frame
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    var player: Dictionary = world.get("player")
    player["tutorial_done"] = true
    if is_instance_valid(world.get("tutorial_bot")):
        world.get("tutorial_bot").queue_free()
        world.set("tutorial_bot", null)
    for id in ["cane", "spinning"]:
        world.call("fishing_buy_rod", id)
    var log_rng := RandomNumberGenerator.new()
    log_rng.seed = 4
    var wanted := OS.get_environment("HASHRACE_FISHING")
    var names: Array = SHOTS.keys() if wanted == "" else Array(wanted.split(","))
    var region: Node2D
    var region_id := ""
    for shot in names:
        if not SHOTS.has(shot):
            continue
        var spec: Array = SHOTS[shot]
        var host: Node = world
        if String(spec[0]) != "":
            if String(spec[0]) != region_id:
                if region != null:
                    root.remove_child(region)
                    region.queue_free()
                if world.is_inside_tree():
                    root.remove_child(world)
                region_id = String(spec[0])
                set_meta("hashrace_region_id", region_id)
                set_meta("hashrace_region_world", world)
                region = (load("res://scenes/region.tscn") as PackedScene).instantiate() as Node2D
                root.add_child(region)
                current_scene = region
                region.set("gate_cooldown", 9999.0)
                for _i in range(6):
                    await process_frame
            host = region
            region.call("set_zoom", float(spec[5]))
        var spot: Node = host.get("fishing")
        spot.stop()
        host.call("fishing_place", spec[1], spec[2])
        for _i in range(3):
            await process_frame
        await _pose(host, String(spec[3]), String(spec[4]))
        if host == world:
            (world.get("camera") as Camera2D).reset_smoothing()
        for _i in range(3):
            await process_frame
        await _save(String(shot))
        spot.stop()
    if region != null:
        root.remove_child(region)
        region.queue_free()
        root.add_child(world)
        current_scene = world
    # A log with some history for the desk.
    var st: Dictionary = world.call("fishing_state")
    for i in range(60):
        var water := String(Fishing.WATERS.keys()[i % 6])
        Fishing.record(st, Fishing.pick(water, "worm", "spinning", float(i % 24), 0.6, log_rng), 1.0, water)
    for tab in ["tackle", "log", "waters"]:
        if wanted == "" or ("desk-" + tab) in names:
            world.call("fishing_open_box", tab)
            for _i in range(4):
                await process_frame
            await _save("desk-" + tab)
    if is_instance_valid(world.get("fishing_desk")):
        world.get("fishing_desk").call("close")
    if wanted == "" or "shop" in names:
        world.call("open_shop_catalog", "LEISURE")
        for _i in range(6):
            await process_frame
        await _save("shop")
    print("FISHING PROOF PASS")
    world.queue_free()
    quit(0)
