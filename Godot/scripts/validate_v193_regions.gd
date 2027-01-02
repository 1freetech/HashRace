extends SceneTree

# v0.193 runtime proof: calendar/halving math, turn lengths, Frontier site
# modules (1 MW to 10 GW), early event stops, and the region scene.
# Run: godot --headless --path Godot --script res://scripts/validate_v193_regions.gd

func _initialize() -> void:
    call_deferred("_run")

func _fail(message: String) -> void:
    push_error("HASH RACE V193 REGIONS FAIL: " + message)
    quit(1)

## The solid ground a scenery piece takes (its module's footprint).
func _solids(d: Dictionary, modules: Dictionary) -> Array:
    var mod = modules.get(String(d["kind"]))
    if mod == null:
        return []
    var fp: Dictionary = mod.footprint(d)
    return fp.get("solids", [])

## Open lots (v0.197): every lot clear of the map's buildings and claims;
## every business lays out inside every lot from known scenery; buying,
## building, opening, earning, demolishing and selling.
func _check_lots(world: Node) -> bool:
    var lot_catalog = load("res://scripts/lot_catalog.gd")
    var catalog = load("res://scripts/region_catalog.gd")
    var known: Array = []
    var modules: Dictionary = {}
    for path in ["lot_scenery", "hub_scenery", "port_scenery", "grid_scenery", "ridge_scenery", "frontier_scenery"]:
        var mod = load("res://scripts/%s.gd" % path)
        known.append_array(mod.KINDS)
        for kind in mod.KINDS:
            if not modules.has(kind):
                modules[kind] = mod
    var all_lots: Array = lot_catalog.all_lots()
    if all_lots.size() < 45:
        _fail("expected open lots on every map, found %d" % all_lots.size())
        return false
    var lot_ids := {}
    for l in all_lots:
        var lr: Rect2 = l["rect"]
        var rid := String(l["region"])
        if lot_ids.has(l["id"]):
            _fail("two lots are called %s" % String(l["id"]))
            return false
        lot_ids[l["id"]] = true
        if not Rect2(Vector2.ZERO, catalog.map_size(rid)).encloses(lr):
            _fail("lot %s runs off the %s map" % [String(l["id"]), rid])
            return false
        for other_lot in all_lots:
            if String(other_lot["region"]) == rid and String(other_lot["id"]) != String(l["id"]) and (other_lot["rect"] as Rect2).intersects(lr):
                _fail("lots %s and %s overlap" % [String(l["id"]), String(other_lot["id"])])
                return false
        for road in catalog.layout(rid).get("roads", []):
            if (road["rect"] as Rect2).intersects(lr):
                _fail("lot %s lies on a road" % String(l["id"]))
                return false
        for garden in catalog.layout(rid).get("gardens", []):
            if (garden as Rect2).intersects(lr):
                _fail("lot %s covers a garden" % String(l["id"]))
                return false
        for bd in catalog.buildings(rid):
            if (bd["rect"] as Rect2).intersects(lr):
                _fail("lot %s overlaps %s on %s" % [String(l["id"]), String(bd.get("name", bd["kind"])), rid])
                return false
        for plot in catalog.layout(rid).get("plots", []):
            if (plot as Rect2).intersects(lr):
                _fail("lot %s overlaps a claim on %s" % [String(l["id"]), rid])
                return false
        for bid in lot_catalog.ids():
            for progress in [0.3, 0.7, 1.0]:
                var comp: Dictionary = lot_catalog.compose(l, String(bid), "Vantablock Mining", progress)
                if (comp["decor"] as Array).is_empty():
                    _fail("%s on lot %s lays out nothing at %d%%" % [String(bid), String(l["id"]), int(progress * 100.0)])
                    return false
                for d in comp["decor"]:
                    if not known.has(String(d["kind"])):
                        _fail("%s on lot %s uses unknown scenery %s" % [String(bid), String(l["id"]), String(d["kind"])])
                        return false
                    if not lr.grow(2.0).has_point(d["pos"]):
                        _fail("%s on lot %s puts a %s outside the lot at %s" % [String(bid), String(l["id"]), String(d["kind"]), str(d["pos"])])
                        return false
        # v0.204: every business grows in place. Each level the lot has room
        # for lays out inside it from known scenery, with no two pieces'
        # solid ground overlapping and nothing off the lot; solar, storage
        # and hosting draw as much as the level says.
        for bid in lot_catalog.ids():
            for lv in range(1, lot_catalog.level_count(String(bid)) + 1):
                if not lot_catalog.level_fits(l, String(bid), lv):
                    continue
                for progress in [0.5, 1.0]:
                    var tc: Dictionary = lot_catalog.compose(l, String(bid), "Vantablock Mining", progress, lv)
                    var where := "%s Lv%d on lot %s at %d%%" % [String(bid), lv, String(l["id"]), int(progress * 100.0)]
                    var solids: Array = []
                    var drawn := 0.0
                    for d in tc["decor"]:
                        var kind := String(d["kind"])
                        if not known.has(kind):
                            _fail("%s uses unknown scenery %s" % [where, kind])
                            return false
                        if not lr.grow(2.0).has_point(d["pos"]):
                            _fail("%s puts a %s outside the lot at %s" % [where, kind, str(d["pos"])])
                            return false
                        if kind == "pv_row":
                            drawn += float(d["len"])
                        elif kind in ["battery", "miner_box"]:
                            drawn += 1.0
                        for sr in _solids(d, modules):
                            if not lr.grow(2.0).encloses(sr):
                                _fail("%s: the %s stands off the lot (%s)" % [where, kind, str(sr)])
                                return false
                            if kind == "lot_crane":
                                continue
                            for other in solids:
                                if (other[0] as Rect2).intersection(sr).get_area() > 4.0:
                                    _fail("%s: the %s overlaps the %s" % [where, kind, String(other[1])])
                                    return false
                        if kind != "lot_crane":
                            for sr in _solids(d, modules):
                                solids.append([sr, kind])
                    var spec: Dictionary = lot_catalog.level_spec(String(bid), lv)
                    if progress >= 1.0 and float(spec.get("fill", 0.0)) > 0.0 and drawn < float(spec["fill"]) - 0.5:
                        _fail("%s draws %.0f of the %.0f it needs" % [where, drawn, float(spec["fill"])])
                        return false
        if lot_catalog.max_level(l, "training") < 1 or lot_catalog.max_level(l, "solar") < 1:
            _fail("lot %s has no room for a Lv1 business" % String(l["id"]))
            return false

    var player: Dictionary = world.get("player")
    player["cash"] = 5.0e10
    world.set("player", player)
    var cash0 := float(player["cash"])
    var price := float(world.call("rgn_lot_price", "E1"))
    var bought := String(world.call("rgn_buy_lot", "E1"))
    if not bought.begins_with("Bought") or absf(cash0 - price - float((world.get("player") as Dictionary)["cash"])) > 1.0:
        _fail("buying lot E1 for %.0f failed: %s" % [price, bought])
        return false
    var built := String(world.call("rgn_build_business", "E1", "freight"))
    if not built.begins_with("Building"):
        _fail("could not build a freight depot on E1: " + built)
        return false
    var st: Dictionary = world.call("rgn_lot_state", "E1")
    if bool(st["open"]) or float(st["days_left"]) < 39.0:
        _fail("a new freight depot should take 40 days, state %s" % str(st))
        return false
    var stops: Array = world.call("_rgn_events")
    if not stops.any(func(e): return String(e["label"]).contains("Freight Depot")):
        _fail("a business opening should be a turn stop")
        return false
    world.call("_rgn_advance", 41.0)
    st = world.call("rgn_lot_state", "E1")
    if not bool(st["open"]):
        _fail("freight depot did not open after its build days: %s" % str(st))
        return false
    var q: Dictionary = world.call("rgn_biz_quote", "E1", "freight")
    if float(q["net"]) <= 0.0 or float(q["fit"]) < 1.4:
        _fail("a freight depot by the port should pay: %s" % str(q))
        return false
    var flows: Dictionary = world.call("rgn_lot_flows")
    if absf(float(flows["net"]) * lot_catalog.DAYS_PER_MONTH - float(q["net"])) > 1.0:
        _fail("daily lot flows do not add up to the monthly net")
        return false
    var preview: Dictionary = world.call("_scaled_financial_preview", 10.0)
    if absf(float(preview.get("biz_revenue", 0.0)) - float(flows["revenue"]) * 10.0) > 1.0:
        _fail("turn preview leaves out business revenue")
        return false
    var codex: Dictionary = world.call("rgn_codex", {"type": "lot", "id": "E1"})
    if codex.is_empty():
        _fail("hovering a lot shows no codex card")
        return false
    var first := String(world.call("rgn_demolish_business", "E1"))
    if String((world.call("rgn_lot_state", "E1") as Dictionary)["biz"]) != "freight" or not first.contains("again"):
        _fail("one press of DEMOLISH must only warn: " + first)
        return false
    var cash1 := float((world.get("player") as Dictionary)["cash"])
    var worth := float(world.call("rgn_lot_sale_value", "E1"))
    world.call("rgn_sell_lot", "E1")
    if world.call("rgn_lot_owned", "E1") or absf(float((world.get("player") as Dictionary)["cash"]) - cash1 - worth) > 1.0:
        _fail("selling lot E1 should pay %.0f and hand it back" % worth)
        return false
    if String(world.get("rgn_demolish_armed")) != "":
        _fail("selling a lot must disarm its demolition")
        return false

    # v0.204: a business grows in place. The upgrade waits for the build,
    # the level below keeps earning while the next goes up, repair uptime
    # counts levels, and a lot too small for the next level says so.
    world.call("rgn_buy_lot", "E3")
    world.call("rgn_build_business", "E3", "repair")
    var early := String(world.call("rgn_upgrade_business", "E3"))
    if not early.contains("still being built"):
        _fail("upgrading a business still being built should wait: " + early)
        return false
    world.call("_rgn_advance", 26.0)
    var up := String(world.call("rgn_upgrade_business", "E3"))
    var st3: Dictionary = world.call("rgn_lot_state", "E3")
    if not up.begins_with("Upgrading") or int(st3["level"]) != 2 or int(st3["running"]) != 1 or not bool(st3["open"]) or not bool(st3["upgrading"]):
        _fail("upgrading the repair shop should build Lv2 while Lv1 runs: %s %s" % [up, str(st3)])
        return false
    var lv1q: Dictionary = world.call("rgn_biz_quote", "E3", "repair", 1)
    var fl: Dictionary = world.call("rgn_lot_flows")
    if absf(float(fl["net"]) * lot_catalog.DAYS_PER_MONTH - float(lv1q["net"])) > 1.0:
        _fail("during an upgrade the lot should earn at Lv1")
        return false
    world.call("_rgn_advance", 41.0)
    if int(world.call("rgn_lot_running_level", "E3")) != 2 or int(world.call("_rgn_open_levels", "repair")) != 2:
        _fail("the repair center should run at Lv2 once built")
        return false
    world.call("rgn_upgrade_business", "E3")
    world.call("_rgn_advance", 61.0)
    var top := String(world.call("rgn_upgrade_business", "E3"))
    if int(world.call("rgn_lot_running_level", "E3")) != 3 or not top.contains("as big as it gets"):
        _fail("a Lv3 refurbishment plant is the top: %s" % top)
        return false
    world.call("rgn_buy_lot", "N1")
    world.call("rgn_build_business", "N1", "diner")
    world.call("_rgn_advance", 21.0)
    var small := String(world.call("rgn_upgrade_business", "N1"))
    if not small.contains("no room") or int(world.call("rgn_lot_running_level", "N1")) != 1:
        _fail("N1 (1.45 acres) has no room for a truck stop: " + small)
        return false
    world.call("rgn_sell_lot", "E3")
    world.call("rgn_sell_lot", "N1")

    # On the map: a business stands on its lot and its scenery is cleared.
    world.call("rgn_buy_lot", "E2")
    world.call("rgn_build_business", "E2", "repair")
    world.get_tree().set_meta("hashrace_region_id", "east")
    var east := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(east)
    await process_frame
    await process_frame
    if (east.get("lot_props") as Array).is_empty():
        _fail("the repair shop's building site is not on the East map")
        return false
    var k := -1
    var map_lots: Array = east.get("lots")
    for i in range(map_lots.size()):
        if String(map_lots[i]["id"]) == "E2":
            k = i
    for p in east.get("props"):
        if int((p as Dictionary).get("lot", -1)) == k and not bool(east.call("_prop_cleared", p)):
            _fail("scenery still stands on lot E2 under the building site")
            return false
    east.queue_free()
    world.call("rgn_sell_lot", "E2")
    return true

## The open land under every map (region_ground.gd): the drawn pieces fit their
## cells, and the baked ground marks each kind of land and nothing it should not.
func _check_ground() -> bool:
    var ground = load("res://scripts/region_ground.gd")
    var scenery = load("res://scripts/region_scenery.gd")
    var catalog = load("res://scripts/region_catalog.gd")
    if ground.MOTIFS.size() != ground.LAWN - ground.SAND + 1:
        _fail("ground motifs must cover every kind of land")
        return false
    for kind in ground.MOTIFS:
        if kind.size() != 6:
            _fail("each kind of land needs six motifs")
            return false
        for motif in kind:
            for line in motif:
                if motif.size() > ground.MOTIF_SIZE.y or String(line).length() > ground.MOTIF_SIZE.x:
                    _fail("a ground motif is too big for its cell: %s" % str(motif))
                    return false
                for glyph in String(line):
                    if not String(ground.TONES).contains(glyph):
                        _fail("a ground motif uses an unknown tone: %s" % glyph)
                        return false
    for rid in catalog.REGIONS.keys():
        if String(rid) == catalog.CENTER:
            continue
        var layout: Dictionary = catalog.layout(String(rid))
        var baked: Dictionary = scenery.bake_ground(layout, catalog.map_size(String(rid)), 112.0)
        var image: Image = (baked["texture"] as Texture2D).get_image()
        var origin: Vector2 = (baked["rect"] as Rect2).position
        var open_land := 0
        for y in range(0, image.get_height(), 16):
            for x in range(0, image.get_width(), 16):
                var mark := image.get_pixel(x, y).a8
                if mark < ground.SOFT:
                    _fail("%s has see-through ground at texel %d, %d" % [String(rid), x, y])
                    return false
                if mark < 255:
                    open_land += 1
        if open_land == 0:
            _fail("%s has no open land" % String(rid))
            return false
        for road in layout.get("roads", []):
            var at: Vector2 = (((road["rect"] as Rect2).intersection(baked["rect"]).get_center() - origin) / scenery.BAKE_SCALE).floor()
            if image.get_pixelv(Vector2i(at)).a8 != 255:
                _fail("%s grows grass on a road" % String(rid))
                return false
    var biomes: Array = []
    for biome in catalog.BIOMES:
        biomes.append(ground.kind_for(biome["ground"]))
    if biomes != [ground.PRAIRIE, ground.MEADOW, ground.SOIL, ground.SNOW]:
        _fail("the Frontier's four biomes must keep their own ground, got %s" % str(biomes))
        return false
    return true

func _pipes_apart(rid: String, d: Dictionary) -> bool:
    var scenery = load("res://scripts/frontier_scenery.gd")
    var runs: Array = []
    var pipes: Dictionary = scenery.penstocks((d["pos"] as Vector2).round(), float(d["w"]), d["intake"])
    var lines: Array = pipes["lines"]
    for k in range(lines.size()):
        for i in range(lines[k].size() - 1):
            runs.append([k, Rect2(lines[k][i].min(lines[k][i + 1]), (lines[k][i + 1] - lines[k][i]).abs()).grow(scenery.PIPE_R)])
    for a in runs:
        for b in runs:
            # What the valve house covers does not show.
            var shared := (a[1] as Rect2).intersection(b[1])
            if a[0] != b[0] and shared.has_area() and not (pipes["house"] as Rect2).encloses(shared):
                _fail("%s's penstocks %d and %d cross" % [rid, int(a[0]), int(b[0])])
                return false
    return true

## The water on every map (region_water.gd): the picture the shader reads must
## agree with the "water" rects that collision uses, stop at whatever is built,
## and know which way each river runs. HQ's sea must match its tile map.
func _check_water() -> bool:
    var water = load("res://scripts/region_water.gd")
    var catalog = load("res://scripts/region_catalog.gd")
    var bodies_seen := {}
    for rid in catalog.REGIONS.keys():
        if String(rid) == catalog.CENTER:
            continue
        var layout: Dictionary = catalog.layout(String(rid))
        var rects: Array = layout.get("water", [])
        var flow: Variant = layout.get("water_flow", Vector2.ZERO)
        if flow is Array and (flow as Array).size() != rects.size():
            _fail("%s needs one current for each water rect" % String(rid))
            return false
        var bodies: Array = water.bodies(layout)
        bodies_seen[String(rid)] = bodies.size()
        var built: Array = water.built_rects(layout)
        var size: Vector2 = catalog.map_size(String(rid))
        var map_rect := Rect2(0.0, -114.0, size.x, size.y + 114.0)
        var counted := 0
        for body in bodies:
            counted += (body["rects"] as Array).size()
            var step: float = water.COARSEST
            var area := Rect2(((body["bounds"] as Rect2).position / step).floor() * step - Vector2.ONE * step, Vector2.ZERO)
            area.end = ((body["bounds"] as Rect2).end / step).ceil() * step + Vector2.ONE * step
            var image: Image = water.shore_image(body, built, area, map_rect)
            for r in body["rects"]:
                var at: Vector2 = (r as Rect2).get_center()
                var stands := built.any(func(b: Rect2) -> bool: return b.grow(2.0).has_point(at))
                var texel := image.get_pixelv(Vector2i(((at - area.position) / water.TEXEL).floor()))
                if texel.r8 != 255 or (texel.g8 == 255) == (texel.b8 == 255) or (not stands and texel.b8 != 255):
                    _fail("%s has no water where its water rect %s is" % [String(rid), str(r)])
                    return false
            # Just outside the water, on the map, is land.
            var beyond := (body["bounds"] as Rect2).grow(30.0)
            for at: Vector2 in [beyond.position, Vector2(beyond.end.x, beyond.position.y), beyond.end, Vector2(beyond.position.x, beyond.end.y)]:
                var dry := map_rect.has_point(at) and not rects.any(func(w: Rect2) -> bool: return w.has_point(at))
                if dry and image.get_pixelv(Vector2i(((at - area.position) / water.TEXEL).floor())).b8 != 0:
                    _fail("%s floods the land beside its water" % String(rid))
                    return false
        if counted != rects.size():
            _fail("%s lost a stretch of water" % String(rid))
            return false
        # Ground and water share the map between them: no gap, no overlap.
        var dry: Array = [map_rect]
        for body in bodies:
            dry = water.without(dry, (body["bounds"] as Rect2).grow(water.MARGIN).intersection(map_rect))
        for y in range(-100, int(size.y), 90):
            for x in range(5, int(size.x), 90):
                var at := Vector2(x, y)
                var shown := dry.filter(func(part: Rect2) -> bool: return part.has_point(at)).size()
                var covered := bodies.any(func(b: Dictionary) -> bool: return (b["bounds"] as Rect2).grow(water.MARGIN).has_point(at))
                if shown != (0 if covered else 1):
                    _fail("%s draws its ground %d times at %s" % [String(rid), shown, str(at)])
                    return false
        # The pipes from a dam to its powerhouse never cross or touch.
        for d in layout.get("decor", []):
            if String(d["kind"]) == "powerhouse" and not _pipes_apart(String(rid), d):
                return false
    # One harbour, one lake, one long river, a reservoir with its river, a bay.
    for want in [[catalog.EAST, 1], [catalog.NORTH, 1], [catalog.WEST, 1], ["cascade", 2], ["southeast", 1]]:
        if int(bodies_seen.get(String(want[0]), 0)) != int(want[1]):
            _fail("%s should have %d bodies of water, has %d" % [String(want[0]), int(want[1]), int(bodies_seen.get(String(want[0]), 0))])
            return false
    var layer = load("res://scripts/campus_terrain_layer.gd").new()
    layer.columns = 5
    layer.rows = 3
    var sea: Image = layer._sea_image({Vector2i(4, 2): layer.TILE_WATER, Vector2i(0, 0): 0})
    # Tile (4, 2) is the map's corner: land before it, sea in it, the far
    # shore past the edge.
    var corner: Vector2i = Vector2i(4 + layer.SEA_ROUND, 2 + layer.SEA_ROUND) * layer.SEA_DETAIL
    var last: Vector2i = corner + Vector2i.ONE * (layer.SEA_DETAIL - 1)
    if sea.get_pixelv(corner).r8 != 255 or sea.get_pixelv(last).r8 != 255 \
            or sea.get_pixelv(corner - Vector2i.ONE).r8 != 0 or sea.get_pixelv(last + Vector2i.ONE).r8 != 0:
        _fail("HQ's sea must match its tile map and end at a far shore")
        return false
    layer.free()
    return true

## A region map at this hour of the company's clock.
func _region_at(world: Node, region_id: String, hour: float, speed: int = 1) -> Node:
    (world.get("player") as Dictionary)["clock_day"] = floorf(float(world.get("elapsed_campaign_days"))) + 1.0 + hour / 24.0
    world.set("clock_speed", speed)
    set_meta("hashrace_region_id", region_id)
    set_meta("hashrace_region_world", world)
    var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(region)
    await process_frame
    await process_frame
    return region

## After dark (region_night.gd): a region has the light of the hour you left
## HQ City at, its lamps and windows shine, and by day nothing has changed.
func _check_night(world: Node) -> bool:
    var night = load("res://scripts/region_night.gd")
    var region := await _region_at(world, "south", 12.0)
    if region.get("sky") != null or region.get("night_lights") != null or night.lit(Color.RED) != Color.RED:
        _fail("a region must look as it always did at noon")
        return false
    region.queue_free()
    for region_id: String in ["neoncore", "east", "west", "southwest"]:
        region = await _region_at(world, region_id, 21.5)
        var lamps: Node = region.get("night_lights")
        if region.get("sky") == null or lamps == null or float(region.get("sky_night")) < 1.0:
            _fail("%s must be dark at half past nine in the evening" % region_id)
            return false
        region.set("rep_pos", Vector2(region.get("map_size")) * 0.5)
        region.call("queue_redraw")
        await process_frame
        await process_frame
        if (lamps.get("lights") as Array).size() < 10:
            _fail("only %d lights shine in %s at night" % [(lamps.get("lights") as Array).size(), region_id])
            return false
        if night.level != 0.0 or not (night.lights as Array).is_empty():
            _fail("the night of %s must not reach anything drawn after it" % region_id)
            return false
        # A turn is whole days: the date moves on, the hour does not.
        (world.get("player") as Dictionary)["clock_day"] = float(world.get("elapsed_campaign_days")) + 31.0
        await process_frame
        if absf(float(region.get("sky_hour")) - 21.5) > 0.01:
            _fail("the hour in a region must not jump when a turn ends")
            return false
        region.queue_free()
    # The hour comes along to the next region, once.
    set_meta("hashrace_region_hour", 21.5)
    region = await _region_at(world, "south", 12.0)
    if absf(float(region.get("sky_hour")) - 21.5) > 0.01 or has_meta("hashrace_region_hour"):
        _fail("driving on to the next region must keep the hour")
        return false
    region.queue_free()
    # At a day a second and faster HQ City stays in daylight, and so do these.
    region = await _region_at(world, "south", 21.5, 3)
    if region.get("sky") != null:
        _fail("fast clock speeds must stay in daylight")
        return false
    region.queue_free()
    # Lamps behind something solid are hidden, the others are not.
    night.begin(1.0, Color(0.5, 0.5, 0.7), 21)
    night.lamp(Vector2(100.0, 100.0))
    night.lamp(Vector2(400.0, 100.0))
    night.hide(Rect2(60.0, 60.0, 80.0, 80.0))
    var left: Array = (night.finish() as Array).filter(func(l: Dictionary) -> bool: return (l["color"] as Color).a > 0.0)
    if left.is_empty() or left.any(func(l: Dictionary) -> bool: return Vector2(l["pos"]).x < 200.0):
        _fail("a lamp must disappear behind what stands in front of it, and only that one")
        return false
    return true

func _run() -> void:
    if not _check_ground() or not _check_water():
        return
    set_meta("hashrace_campaign_years", 114)
    var packed := load("res://scenes/world.tscn") as PackedScene
    if packed == null:
        _fail("world.tscn did not load")
        return
    var world := packed.instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(4):
        await process_frame

    if not world.has_method("debug_rgn_ready") or not bool(world.call("debug_rgn_ready")):
        _fail("region layer did not initialize")
        return
    if int(world.get("campaign_years")) != 114:
        _fail("campaign length past 100 years was clamped: %d" % int(world.get("campaign_years")))
        return

    # Calendar and block clock.
    if String(world.call("rgn_date_text", 0.0)) != "1 JAN 2027":
        _fail("calendar does not open on 1 JAN 2027: " + String(world.call("rgn_date_text", 0.0)))
        return
    if absf(float(world.get("block_subsidy_btc")) - 3.125) > 0.0001:
        _fail("opening subsidy is not 3.125 BTC")
        return
    var first_halving := float(world.call("rgn_next_halving_day"))
    var halving_year := int(world.call("rgn_date_dict", first_halving)["year"])
    if halving_year != 2028:
        _fail("first halving should land in 2028, got %d" % halving_year)
        return
    var last_day := (2140.0 - 2027.0) * 365.25
    var height := int(world.call("rgn_block_height", last_day + 400.0))
    if int(world.call("rgn_subsidy_sats", height)) != 0:
        _fail("subsidy should be zero by 2141")
        return

    # Turn lengths include WEEK and YEAR.
    var names: Array = []
    for idx in range(6):
        world.call("_set_turn_length", idx)
        names.append(String(world.call("turn_length_name")))
    if names != ["DAY", "WEEK", "MONTH", "QUARTER", "YEAR", "CUSTOM"]:
        _fail("turn lengths are wrong: %s" % str(names))
        return
    world.call("_set_turn_length", 4)
    if float(world.call("turn_length_days")) > first_halving + 0.02:
        _fail("a YEAR turn does not stop early at the halving")
        return

    # Sites: claim, build, cap and tier unlocks.
    var player: Dictionary = world.get("player")
    player["cash"] = 5.0e10
    world.set("player", player)
    var claim := String(world.call("rgn_claim_site", 0))
    if not claim.begins_with("SITE CLAIMED"):
        _fail("could not claim a site: " + claim)
        return
    var options: Array = world.call("rgn_site_options", 0)
    if options.size() != 2:
        _fail("a new site should offer exactly the 1 MW container and 5 MW shed")
        return
    var mw_before := float((world.get("player") as Dictionary)["mw"])
    var build := String(world.call("rgn_build_module", 0, 0, "modular"))
    if not build.begins_with("BUILD STARTED"):
        _fail("could not start a 1 MW container: " + build)
        return
    world.call("_set_turn_length", 2)
    world.call("_end_quarter")
    world.call("_end_quarter")
    var mw_after := float((world.get("player") as Dictionary)["mw"])
    if mw_after < mw_before + 0.99:
        _fail("1 MW container did not energize after its build time (%.2f -> %.2f)" % [mw_before, mw_after])
        return
    var blocked := String(world.call("rgn_build_module", 0, 0, "hall"))
    if blocked.begins_with("BUILD STARTED") and float(world.call("rgn_site_mw", 0, true)) > 10.001:
        _fail("grid limit was ignored")
        return
    if float(load("res://scripts/site_modules.gd").SITE_CAP_MW) != 10000.0:
        _fail("site cap must be 10 GW")
        return

    # Region scene loads with the live world attached.
    world.get_tree().set_meta("hashrace_region_id", "west")
    world.get_tree().set_meta("hashrace_region_world", world)
    var region_scene := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(region_scene)
    await process_frame
    if not bool(region_scene.call("debug_region_ready")):
        _fail("region scene did not build")
        return

    # Walk: the HQ City walker (player_walker.gd), the eight-pose cycle in
    # every facing (the side ones rigged), synced to distance, and no treadmill
    # when blocked.
    var variants = load("res://scripts/character_variants.gd")
    var cycle := [1, 2, 3, 4, 5, 6, 7, 8]
    var expected := {"down": cycle, "up": cycle, "left": cycle, "right": cycle}
    for facing in expected:
        var got: Array = []
        for f in range(1, 9):
            got.append(variants.walk_pose(facing, f))
        if got != expected[facing] or variants.walk_pose(facing, 0) != 0:
            _fail("%s walk order drifted: %s" % [facing, str(got)])
            return
    if not is_equal_approx(float(load("res://scripts/region_map.gd").WALK_SPEED), float(load("res://scripts/world_overworld.gd").WALK_SPEED)):
        _fail("region walk speed differs from HQ City")
        return
    # Walk along the Frontier's main road, clear of scenery and compounds.
    var road_y: float = load("res://scripts/region_catalog.gd").FRONTIER_SPLIT.y
    region_scene.set("rep_pos", Vector2(2400.0, road_y))
    var start: Vector2 = region_scene.get("rep_pos")
    # 31 frames at 60 FPS: 3 frames speeding up (3.7 px), then 28 at 144 px/s
    # (2.4 px each) = 70.9 px: one 60 px cycle and a bit, starting on the
    # passing pose 3.
    var poses: Array = region_scene.call("debug_walk", Vector2(-1.0, 0.0), 31)
    var travelled := start.x - float((region_scene.get("rep_pos") as Vector2).x)
    if absf(travelled - 70.9) > 0.5:
        _fail("31 frames of walking should cover 70.9 px, got %.1f" % travelled)
        return
    var order: Array = []
    for p in poses:
        if order.is_empty() or int(order[-1]) != int(p):
            order.append(int(p))
    if order != [3, 4, 5, 6, 7, 8, 1, 2, 3, 4]:
        _fail("70.9 px of walking should draw 3..8, 1..4, drew %s" % str(order))
        return
    # The walker brakes in a few frames, settles the step, then stands.
    region_scene.call("debug_walk", Vector2.ZERO, 14)
    if int(region_scene.call("current_pose")) != 0 or float(region_scene.get("step_phase")) != 0.0:
        _fail("stopping must return to the standing pose")
        return
    region_scene.set("rep_pos", Vector2(30.2, road_y))
    var against: Array = region_scene.call("debug_walk", Vector2(-1.0, 0.0), 20)
    if against.any(func(p): return int(p) != 0):
        _fail("walking into the map edge must not move the feet")
        return
    region_scene.queue_free()

    var lots_ok := await _check_lots(world)
    if not lots_ok:
        return

    var night_ok := await _check_night(world)
    if not night_ok:
        return

    print("HASH RACE V193 REGIONS PASS: calendar 2027-2140, block-height halvings, Day-Year turns with early stops, 1 MW-10 GW sites, region scene, HQ-matched walk with alternating side steps, open lots and businesses that grow in place.")
    quit(0)
