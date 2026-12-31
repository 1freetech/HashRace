extends SceneTree

# Fishing (systems/fishing.gd, scripts/fishing_spot.gd): the rules, a full
# session on every map that has water, the tackle box, the save, and that the
# company never notices.

const Fishing = preload("res://systems/fishing.gd")
const Catalog = preload("res://scripts/region_catalog.gd")
const Shop = preload("res://systems/shop_catalog_data.gd")
const Units = preload("res://systems/units.gd")

const DT := 1.0 / 60.0

var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    if not failed:
        failed = true
        push_error("FISHING FAIL: " + message)
        quit(1)

func _check(ok: bool, message: String) -> bool:
    if not ok:
        _fail(message)
    return ok

## Plays one session to the end. careful: lets go when the fish pulls.
func _play(session: Fishing.Session, policy: String) -> String:
    var t := 0.0
    var held := false
    session.press()
    while t < 120.0:
        t += DT
        match session.phase:
            "power":
                if session.clock > 0.7:
                    session.release()
            "bite":
                if session.clock > 0.3:
                    session.press()
            "fight":
                held = policy == "mash" or (policy == "careful" and (session.tension < 0.35 if session.running else session.tension < 0.75))
            "landed", "lost":
                return session.phase
        session.tick(DT, held)
    return "timeout"

func _rules() -> bool:
    var ids := {}
    for s in Fishing.SPECIES:
        if not _check(not ids.has(s["id"]), "%s is listed twice" % String(s["id"])):
            return false
        ids[s["id"]] = true
        if not _check(float(s["cm"][0]) <= float(s["cm"][1]) and float(s["pull"]) > 0.0 and not (s["in"] as Array).is_empty(), "%s has bad numbers" % String(s["id"])):
            return false
        for w in s["in"]:
            if not _check(Fishing.WATERS.has(w), "%s lives in unknown water %s" % [String(s["id"]), String(w)]):
                return false
    for w in Fishing.WATERS:
        var legends := Fishing.living_in(String(w)).filter(func(s: Dictionary) -> bool: return int(s["rarity"]) == Fishing.LEGEND)
        if not _check(legends.size() == 1 and Fishing.living_in(String(w)).size() >= 4, "%s needs a legend and at least three other fish" % String(w)):
            return false
    # A salmon-sized salmon, not a kitten or a cow.
    var kg := Fishing.weight(Fishing.species("salmon"), 90.0)
    if not _check(kg > 7.0 and kg < 12.0, "a 90 cm salmon should weigh about 9 kg, not %.1f" % kg):
        return false
    var worm: Dictionary = Fishing.odds("lake", "worm", "cane", 12.0)
    var dough: Dictionary = Fishing.odds("lake", "dough", "cane", 12.0)
    var night: Dictionary = Fishing.odds("lake", "dough", "cane", 23.0)
    var carbon: Dictionary = Fishing.odds("lake", "dough", "carbon", 12.0, 1.0)
    if not _check(float(dough["carp"]) > float(worm["carp"]) and float(night["catfish"]) > float(dough["catfish"]) and float(carbon["genesis"]) > float(dough["genesis"]),
            "bait, hour, rod and distance must all matter"):
        return false
    for r in Fishing.RODS:
        var landed := 0
        var mashed := 0
        for i in range(60):
            for policy: String in ["careful", "mash"]:
                var session := Fishing.Session.new()
                session.setup(String(Fishing.WATERS.keys()[i % 6]), String(r["id"]), String(Fishing.BAITS[i % 3]["id"]), float(i % 24), i + 1)
                var end := _play(session, policy)
                if not _check(end != "timeout", "a session never ended"):
                    return false
                if policy == "careful":
                    landed += int(end == "landed")
                elif end == "landed":
                    mashed += 1
        if not _check(landed >= 54, "%s: playing well landed only %d of 60" % [String(r["name"]), landed]):
            return false
        if not _check(mashed <= 30, "%s: just holding the button landed %d of 60" % [String(r["name"]), mashed]):
            return false
    # Missing a bite only costs time; reeling in early is free.
    var s := Fishing.Session.new()
    s.setup("lake", "cane", "worm", 12.0, 9)
    s.press()
    s.release()
    var seen := {}
    for _i in range(60 * 14):
        s.tick(DT, false)
        for e in s.events:
            seen[e] = true
    if not _check(seen.has("bite") and seen.has("missed") and s.phase in ["wait", "bite"], "a missed bite must go back to waiting"):
        return false
    s._go("wait")
    s.press()
    return _check(s.phase == "ready", "SPACE while waiting must reel in")

func _records() -> bool:
    var broken := {"fishing": {"rods": "oops", "rod": "carbon", "log": []}}
    var st := Fishing.state_of(broken)
    if not _check(st["rods"] == [] and st["rod"] == "" and st["log"] == {} and st["bait"] == "worm", "a damaged record must be repaired"):
        return false
    var a := Fishing.record(st, {"id": "perch", "cm": 20.0, "kg": 0.1}, 3.0, "lake")
    var b := Fishing.record(st, {"id": "perch", "cm": 18.0, "kg": 0.1}, 4.0, "lake")
    var c := Fishing.record(st, {"id": "perch", "cm": 25.0, "kg": 0.2}, 5.0, "ice")
    Fishing.record(st, {"id": "boot", "cm": 30.0, "kg": 1.0}, 5.0, "ice")
    return _check(a["first"] and not b["first"] and not b["best"] and c["best"] and int(st["log"]["perch"]["n"]) == 3 and float(st["log"]["perch"]["cm"]) == 25.0
        and Fishing.species_caught(st) == 1 and Fishing.total_caught(st) == 3, "the log counts and keeps the biggest")

func _key(code: Key, down: bool, shift: bool = false) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = down
    e.shift_pressed = shift
    root.push_input(e)

func _frames(n: int) -> void:
    for _i in range(n):
        await process_frame

## Fishes with the keys from wherever the host's player stands until something
## is landed. Returns "" when all went well.
func _fish_here(host: Node, want: String) -> String:
    var spot: Node = host.get("fishing")
    var found: Dictionary = spot.find_spot()
    if found.is_empty():
        return "no water in reach"
    if String(found["water"]) != want:
        return "found %s, wanted %s" % [String(found["water"]), want]
    _key(KEY_F, true)
    _key(KEY_F, false)
    await _frames(2)
    if not spot.active():
        return "F did not start"
    if String(host.call("fishing_water_at", spot.seat)) == want and want != "ice":
        return "the cooler stands in the water"
    var tries := 0
    while tries < 6:
        tries += 1
        _key(KEY_SPACE, true)
        spot.advance(0.4, false)
        _key(KEY_SPACE, false)
        var t := 0.0
        var held := false
        while t < 90.0 and spot.active() and not spot.session.phase in ["landed", "lost", "ready"]:
            t += DT
            var s: Fishing.Session = spot.session
            match s.phase:
                "bite":
                    if not held:
                        _key(KEY_SPACE, true)
                        held = true
                "fight":
                    var want_hold := s.tension < 0.35 if s.running else s.tension < 0.75
                    if want_hold != held:
                        _key(KEY_SPACE, want_hold)
                        held = want_hold
            spot.advance(DT, false)
        if held:
            _key(KEY_SPACE, false)
        if not spot.active():
            return "the session ended by itself"
        if spot.session.phase == "landed":
            if String(host.call("fishing_water_at", spot.bob)) == "" and want != "ice":
                return "the bobber came down on land"
            spot.advance(0.7, false)
            _key(KEY_SPACE, true)
            _key(KEY_SPACE, false)
            if spot.session.phase != "ready":
                return "SPACE after a catch must get ready for the next cast"
            _key(KEY_ESCAPE, true)
            _key(KEY_ESCAPE, false)
            return "Esc must end it" if spot.active() else ""
        spot.advance(0.7, false)
        _key(KEY_SPACE, true)
        _key(KEY_SPACE, false)
    return "nothing landed in %d casts" % tries

## Every walkable shore point near which fishing starts, up to a few.
func _shores(host: Node, size: Vector2, want: String) -> Array:
    var out: Array = []
    var y := 60.0
    while y < size.y - 40.0 and out.size() < 3:
        var x := 60.0
        while x < size.x - 40.0 and out.size() < 3:
            var p := Vector2(x, y)
            if String(host.call("fishing_water_at", p)) == (want if want == "ice" else "") and bool(host.call("fishing_can_stand", p)):
                host.call("fishing_place", p, "down")
                var found: Dictionary = host.get("fishing").find_spot()
                if not found.is_empty() and String(found["water"]) == want:
                    out.append(p)
                    x += 700.0
            x += 44.0
        y += 36.0 if out.is_empty() else 300.0
    return out

func _run() -> void:
    if not _rules() or not _records():
        return
    if not _check(Units.length(25.4) == "25.4 cm" or Units.imperial(), "length text"):
        return
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _frames(20)
    var player: Dictionary = world.get("player")
    player["tutorial_done"] = true
    # The walk-up tutorial would be mid-sentence.
    if is_instance_valid(world.get("tutorial_bot")):
        world.get("tutorial_bot").queue_free()
        world.set("tutorial_bot", null)
    await _frames(4)
    var spot: Node = world.get("fishing")
    if not _check(spot != null, "HQ City has no fishing"):
        return
    # No rod yet: F at the beach opens the tackle box instead.
    var beach := _shores(world, Vector2(3000.0, 1900.0), "sea")
    if not _check(not beach.is_empty(), "nowhere to fish in HQ City"):
        return
    world.call("fishing_place", beach[0], "down")
    _key(KEY_F, true)
    _key(KEY_F, false)
    if not _check(not spot.active() and is_instance_valid(world.get("fishing_desk")) and world.get("fishing_desk").visible, "without a rod F must open the tackle box"):
        return
    # Buying: the price of a rod is the only money that ever moves.
    var cash := float(player["cash"])
    player["cash"] = 10.0
    if not _check(String(world.call("fishing_buy_rod", "cane")).contains("costs") and world.call("fishing_state")["rods"] == [], "a rod needs its price"):
        return
    player["cash"] = cash
    world.call("fishing_buy_rod", "cane")
    if not _check(is_equal_approx(float(player["cash"]), cash - 45.0) and String(world.call("fishing_state")["rod"]) == "cane", "buying the cane pole"):
        return
    world.call("fishing_buy_rod", "cane")
    if not _check(is_equal_approx(float(player["cash"]), cash - 45.0), "a rod is only paid for once"):
        return
    for tab in ["tackle", "log", "waters"]:
        world.call("fishing_open_box", tab)
        await _frames(1)
    world.get("fishing_desk").call("close")
    # The shop sells them too, and no other category lost its place.
    var rods: Array = (world.call("shop_entries") as Array).filter(func(e: Dictionary) -> bool: return String(e["cat"]) == "LEISURE")
    if not _check(rods.size() == Fishing.RODS.size() and Shop.category_label("LEISURE") == "LEISURE", "the shop's leisure page"):
        return
    world.call("shop_buy", "rod:carbon", "rod_buy", 0)
    if not _check("carbon" in world.call("fishing_state")["rods"], "buying a rod in the shop"):
        return
    world.call("fishing_use_bait", "lure")
    # HQ City's beaches.
    cash = float(player["cash"])
    for p in beach:
        world.call("fishing_place", p, "down")
        await _frames(1)
        var why: String = await _fish_here(world, "sea")
        if not _check(why == "", "HQ City at %s: %s" % [str(p), why]):
            return
    # Walking off ends it, and a sales call waits while you sit there.
    world.call("fishing_place", beach[0], "down")
    spot.start()
    if not _check(spot.active() and bool(world.call("_v228_busy")), "calls must wait while you fish"):
        return
    spot.advance(DT, false)
    spot.advance(DT, true)
    if not _check(not spot.active() and not bool(world.call("_v228_busy")), "walking away must end it"):
        return
    # The region maps: every kind of water can be reached and fished. Leaving
    # HQ City stands you up, and its meters fit the window when you are back.
    spot.start()
    root.remove_child(world)
    if not _check(not spot.active(), "leaving the map must end it"):
        return
    var left := {"harbour": ["east", "southeast"], "lake": ["north"], "river": ["west", "cascade"], "reservoir": ["cascade"], "ice": ["west"]}
    for want in left:
        for rid in left[want]:
            set_meta("hashrace_region_id", rid)
            set_meta("hashrace_region_world", world)
            var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
            root.add_child(region)
            current_scene = region
            region.set("gate_cooldown", 99999.0)
            await _frames(3)
            var shores := _shores(region, Catalog.map_size(String(rid)), String(want))
            if not _check(not shores.is_empty(), "%s: no way to reach the %s" % [rid, want]):
                return
            for p in shores:
                region.call("fishing_place", p, "down")
                await _frames(1)
                var why: String = await _fish_here(region, String(want))
                if not _check(why == "", "%s %s at %s: %s" % [rid, want, str(p), why]):
                    return
            root.remove_child(region)
            region.queue_free()
    await _frames(2)
    var was := root.size
    root.size = was + Vector2i(320, 0)
    await _frames(2)
    root.add_child(world)
    if not _check(spot.hud.size.is_equal_approx(root.get_visible_rect().size), "the meters must fit the window, got %s for %s" % [spot.hud.size, root.get_visible_rect().size]):
        return
    root.size = was
    await _frames(2)
    if not _check(spot.hud.size.is_equal_approx(root.get_visible_rect().size), "the meters must follow the window"):
        return
    if not _check(is_equal_approx(float(player["cash"]), cash), "fishing must not move any money"):
        return
    var st: Dictionary = world.call("fishing_state")
    if not _check(Fishing.total_caught(st) > 0 and int(st["casts"]) > 0, "catches must reach the log"):
        return
    # The save carries it all.
    var copy: Dictionary = bytes_to_var(var_to_bytes(player))
    if not _check(copy["fishing"] == player["fishing"] and Fishing.state_of(copy)["rods"].size() == 2, "the log must survive a save"):
        return
    print("FISHING PASS: %d fish and %d finds, %d kinds caught on six waters" % [Fishing.fish_count(), Fishing.SPECIES.size() - Fishing.fish_count(), Fishing.species_caught(st)])
    world.queue_free()
    quit(0)
