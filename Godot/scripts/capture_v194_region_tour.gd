extends SceneTree

# v0.194 region tour: walks the camera through each outer region with no panel
# open, so the set dressing (buildings, trees, streets, people) can be judged
# the way a player sees it. On the Frontier the four claims are filled with
# demo sites of very different size (1 MW, ~110 MW, ~1.3 GW, 10 GW) with
# some modules still under construction.
# Pick regions with HASHRACE_TOUR=north,east,...
# Run (needs a display): godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v194_region_tour.gd

const OUT_DIR := "res://../visual-proof"
const Sites = preload("res://scripts/site_modules.gd")
const LotCatalog = preload("res://scripts/lot_catalog.gd")

## "<region>-lots" tours: what each open lot holds (business, build progress;
## missing = still for sale).
const DEMO_LOTS := {
    "E1": ["freight", 1.0], "E2": ["repair", 1.0], "E3": ["diner", 0.45],
    "N1": ["office", 1.0], "N2": ["", 0.0],
    "S1": ["battery", 1.0],
    "NW1": ["ai", 1.0], "NW2": ["hosting", 1.0], "NW3": ["office", 0.6],
    "NE1": ["greenhouse", 1.0], "NE2": ["solar", 1.0],
    "SE1": ["office", 1.0], "SE2": ["hosting", 0.3], "SE3": ["freight", 1.0],
    "SW1": ["diner", 1.0], "SW2": ["solar", 0.7],
}

## Spot = Vector2 (default zoom) or [Vector2, zoom index, name].
const SPOTS := {
    "north": [
        [Vector2(1500.0, 1050.0), 0, "overview"],
        [Vector2(1500.0, 1880.0), 2, "entrance"],
        [Vector2(1500.0, 420.0), 2, "ridge-center"],
        [Vector2(1500.0, 470.0), 3, "towers-close"],
        [Vector2(430.0, 440.0), 2, "summit-partners"],
        [Vector2(820.0, 880.0), 2, "silicon-campus"],
        [Vector2(2180.0, 880.0), 2, "cooling-lab"],
        [Vector2(500.0, 1380.0), 2, "food-truck-court"],
        [Vector2(1820.0, 1380.0), 2, "lenders-row"],
        [Vector2(640.0, 1840.0), 2, "lake"],
        [Vector2(2100.0, 1840.0), 2, "picnic-woods"],
    ],
    "east": [
        [Vector2(1072.0, 900.0), 1, "overview"],
        [Vector2(420.0, 690.0), 2, "entrance"],
        [Vector2(1650.0, 690.0), 2, "cooling"],
        [Vector2(2500.0, 690.0), 2, "transformers"],
        [Vector2(960.0, 1180.0), 2, "scrap"],
        [Vector2(1520.0, 1180.0), 2, "warehouse"],
        [Vector2(2240.0, 1010.0), 3, "terminal"],
        [Vector2(2400.0, 1300.0), 2, "quay"],
        [Vector2(2420.0, 1250.0), 3, "crane-close"],
        [Vector2(520.0, 1420.0), 2, "waterfront"],
    ],
    "south": [
        [Vector2(1500.0, 1100.0), 0, "overview"],
        [Vector2(1500.0, 300.0), 2, "entrance"],
        [Vector2(700.0, 520.0), 2, "grid-operator"],
        [Vector2(2150.0, 520.0), 2, "contract-desk"],
        [Vector2(1500.0, 980.0), 2, "county-hall"],
        [Vector2(1500.0, 1190.0), 3, "square"],
        [Vector2(520.0, 1000.0), 2, "substation"],
        [Vector2(2480.0, 1000.0), 2, "battery"],
        [Vector2(520.0, 1680.0), 2, "solar"],
        [Vector2(1700.0, 1680.0), 2, "power-station"],
        [Vector2(2450.0, 1680.0), 2, "cooling-towers"],
        [Vector2(1300.0, 2080.0), 2, "pylons"],
    ],
    "west": [
        [Vector2(3000.0, 2100.0), 0, "overview"],
        [Vector2(2560.0, 1990.0), 2, "1mw"],
        [Vector2(3900.0, 1640.0), 1, "110mw"],
        [Vector2(3420.0, 1990.0), 2, "110mw-close"],
        [Vector2(1650.0, 3000.0), 0, "1gw"],
        [Vector2(2380.0, 2330.0), 2, "1gw-close"],
        [Vector2(4500.0, 3150.0), 0, "10gw"],
        [Vector2(3700.0, 2330.0), 2, "10gw-close"],
        [Vector2(1900.0, 1560.0), 1, "farm-beside-1mw"],
    ],
    # v0.196: the port with your cargo in. A 5th entry sets how many seconds
    # into the visit the shot is taken, so cranes can be caught mid-lift.
    # Hover "box:<where>" = one of your containers (aboard, crane, landed).
    # Visit times never go back, as in play (landed boxes stay landed).
    "east-cargo": [
        [Vector2(2300.0, 1380.0), 2, "hover-aboard", "box:aboard", 2.0],
        [Vector2(2300.0, 1380.0), 2, "hover-ship", "ship", 2.5],
        [Vector2(2240.0, 1300.0), 1, "quay", "", 4.0],
        [Vector2(1950.0, 1330.0), 3, "crane-lift", "", 1.2 + 13.0 * 0.45],
        [Vector2(1950.0, 1330.0), 3, "crane-carry", "", 1.2 + 13.0 * 2.62],
        [Vector2(1950.0, 1330.0), 3, "crane-set", "", 1.2 + 13.0 * 2.8],
        [Vector2(2300.0, 1330.0), 2, "all-landed", "", 60.0],
        [Vector2(1450.0, 1330.0), 3, "hold", "box:hold", 60.0],
    ],
    # The same map before anything is claimed: the open land a new player
    # walks onto.
    "west-open": [
        [Vector2(3000.0, 2100.0), 0, "overview"],
        [Vector2(782.0, 1730.0), 2, "farm"],
        [Vector2(1760.0, 1500.0), 2, "fields"],
        [Vector2(3000.0, 2060.0), 2, "crossroads"],
        [Vector2(3000.0, 200.0), 2, "bridge"],
        [Vector2(4600.0, 520.0), 2, "dam-hydro"],
        [Vector2(3900.0, 700.0), 2, "valley-cabin"],
        [Vector2(900.0, 2700.0), 2, "tank-battery"],
        [Vector2(1840.0, 3420.0), 2, "drilling-rig"],
        [Vector2(4680.0, 3200.0), 2, "frozen-lake"],
        [Vector2(5560.0, 2100.0), 2, "entrance"],
        [Vector2(5400.0, 3600.0), 1, "snow-woods"],
        [Vector2(3000.0, 3980.0), 2, "gate-sage-flats"],
    ],
    # v0.195 corner regions. A 4th entry hovers the mouse codex over
    # something: "pod" = the first pod of the map's first facility,
    # "site:<i>" = player site i's land, "building:<id>" = that building.
    "southwest": [
        [Vector2(2700.0, 1500.0), 0, "overview"],
        [Vector2(2640.0, 1230.0), 2, "town"],
        [Vector2(3220.0, 1260.0), 3, "gas-station"],
        [Vector2(2200.0, 1290.0), 3, "diner-land-office"],
        [Vector2(2700.0, 760.0), 2, "sage-mesa"],
        [Vector2(820.0, 820.0), 1, "mesa-top"],
        [Vector2(4380.0, 820.0), 1, "coyote-ridge"],
        [Vector2(700.0, 2360.0), 2, "dry-creek-ranch"],
        [Vector2(2200.0, 2260.0), 1, "wash-sagebrush"],
        [Vector2(4370.0, 2250.0), 1, "red-mesa-pods"],
        [Vector2(5100.0, 1560.0), 2, "gate-south"],
        [Vector2(1900.0, 230.0), 2, "gate-frontier"],
        [Vector2(4370.0, 2000.0), 2, "hover-pod", "pod"],
        [Vector2(820.0, 900.0), 2, "hover-parcel", "site:4"],
        [Vector2(2400.0, 1250.0), 2, "hover-land-office", "building:land_office"],
    ],
    "northwest": [
        [Vector2(1800.0, 1150.0), 1, "overview"],
        [Vector2(1600.0, 900.0), 2, "plaza"],
        [Vector2(520.0, 860.0), 2, "meshpool-vector"],
        [Vector2(2380.0, 860.0), 2, "foundry-coldplate"],
        [Vector2(3200.0, 780.0), 2, "lumen"],
        [Vector2(1800.0, 1760.0), 1, "park-lots"],
        [Vector2(3100.0, 900.0), 2, "hover-lumen", "building:tech_lumen"],
    ],
    "northeast": [
        [Vector2(1800.0, 1150.0), 1, "overview"],
        [Vector2(760.0, 860.0), 2, "exchange-halcyon"],
        [Vector2(2000.0, 860.0), 2, "gridstack-rapid"],
        [Vector2(3150.0, 860.0), 2, "thermal"],
        [Vector2(2320.0, 1760.0), 2, "flarestack-pilot"],
        [Vector2(2320.0, 1600.0), 2, "hover-pod", "pod"],
    ],
    "southeast": [
        [Vector2(1800.0, 1150.0), 1, "overview"],
        [Vector2(1250.0, 900.0), 2, "exchange-plaza"],
        [Vector2(2750.0, 820.0), 2, "finance-quay"],
        [Vector2(900.0, 1760.0), 1, "northwind"],
        [Vector2(2700.0, 1760.0), 1, "basin"],
        [Vector2(900.0, 1600.0), 2, "hover-pod", "pod"],
    ],
}

## World point to hover for a tour code (see SPOTS).
func _hover_point(region: Node, code: String) -> Vector2:
    if code.begins_with("box:"):
        var state: Dictionary = region.get("port_state")
        for h in state.get("hits", []):
            if String((h as Dictionary)["where"]) == code.substr(4):
                return ((h as Dictionary)["rect"] as Rect2).get_center()
    if code == "ship":
        var plan: Dictionary = region.get("port_plan")
        var r: Rect2 = plan.get("ship", Rect2())
        return Vector2(r.end.x - 260.0, r.end.y - 60.0)
    if code == "pod":
        var plans: Array = region.get("site_plans")
        var base := int(region.get("facility_base"))
        for k in range(base, plans.size()):
            var plan: Dictionary = plans[k]
            for it in plan.get("items", []):
                if (it as Dictionary).has("module"):
                    return ((it as Dictionary)["rect"] as Rect2).get_center()
    if code.begins_with("lot:"):
        var lot_def: Dictionary = LotCatalog.lot(code.substr(4))
        return (lot_def["rect"] as Rect2).get_center()
    if code.begins_with("site:"):
        var def: Dictionary = (load("res://scripts/region_catalog.gd")).site_def(int(code.substr(5)))
        return (def["rect"] as Rect2).get_center()
    if code.begins_with("building:"):
        for b in region.get("buildings"):
            if String((b as Dictionary).get("id", "")) == code.substr(9):
                var r: Rect2 = (b as Dictionary)["rect"]
                return r.get_center() + Vector2(0.0, -40.0)
    return Vector2.ZERO

var shots: Array = []

func _initialize() -> void:
    call_deferred("_run")

func _settle(frames: int = 10) -> void:
    for _i in range(frames):
        await process_frame
    await create_timer(0.15).timeout

func _module(tier: int, style: String, progress: float = 1.0, arctic: bool = false) -> Dictionary:
    var o: Dictionary = Sites.option(tier, style)
    var days := float(o["days"]) * (1.2 if arctic else 1.0)
    return {"style": style, "tier": tier, "mw": float(o["mw"]), "label": String(o["label"]),
        "days_left": 0.0 if progress >= 1.0 else days * (1.0 - progress), "cost": 0.0}

func _repeat(out: Array, count: int, tier: int, style: String, arctic: bool = false) -> void:
    for _i in range(count):
        out.append(_module(tier, style, 1.0, arctic))

## Four claims at four very different sizes.
func _demo_sites(world: Node) -> void:
    var sites: Array = world.get("rgn_sites")
    # Wind Plains: the first 1 MW container beside the site trailer.
    sites[0] = {"claimed": true, "grid_limit_mw": 10.0, "permit": "none", "modules": [_module(0, "modular")]}
    # River Valley: ~110 MW, containers growing into sheds and mining halls.
    var valley: Array = []
    _repeat(valley, 10, 0, "modular")
    _repeat(valley, 6, 1, "modular")
    _repeat(valley, 2, 0, "hall")
    _repeat(valley, 2, 1, "hall")
    valley.append(_module(1, "hall", 0.4))
    valley.append(_module(1, "modular", 0.6))
    sites[1] = {"claimed": true, "grid_limit_mw": 250.0, "permit": "approved", "modules": valley}
    # Oil Fields: ~1.3 GW campus with a hall frame and a pod row going up.
    var oil: Array = []
    _repeat(oil, 10, 0, "modular")
    _repeat(oil, 8, 1, "modular")
    _repeat(oil, 2, 0, "hall")
    _repeat(oil, 4, 1, "hall")
    _repeat(oil, 6, 2, "modular")
    _repeat(oil, 8, 2, "hall")
    _repeat(oil, 3, 3, "modular")
    oil.append(_module(3, "modular", 0.55))
    oil.append(_module(2, "hall", 0.3))
    oil.append(_module(2, "hall", 0.12))
    sites[2] = {"claimed": true, "grid_limit_mw": 3000.0, "permit": "approved", "modules": oil}
    # Snow Country: a full 10 GW gigasite, one mega-hall still being clad.
    var snow: Array = []
    _repeat(snow, 10, 0, "modular", true)
    _repeat(snow, 4, 1, "hall", true)
    _repeat(snow, 4, 2, "modular", true)
    _repeat(snow, 9, 2, "hall", true)
    _repeat(snow, 9, 3, "modular", true)
    _repeat(snow, 16, 3, "hall", true)
    snow.append(_module(3, "hall", 0.82, true))
    sites[3] = {"claimed": true, "grid_limit_mw": 10000.0, "permit": "approved", "modules": snow}
    world.set("rgn_sites", sites)

## Every lot in DEMO_LOTS bought, with its business open or part built.
func _demo_lots(world: Node) -> void:
    var held: Dictionary = {}
    for id in DEMO_LOTS.keys():
        var spec: Array = DEMO_LOTS[id]
        var biz := String(spec[0])
        var left := 0.0
        if biz != "":
            left = float(LotCatalog.business(biz)["days"]) * (1.0 - float(spec[1]))
        held[id] = {"biz": biz, "days_left": left, "paid": 100000.0, "built": float(LotCatalog.business(biz).get("cost", 0.0))}
    world.set("rgn_lots", held)

## A shot in front of each lot of a map, then a hover card on the first one
## with a business and one still for sale.
func _lot_spots(map_id: String) -> Array:
    var out: Array = []
    var hovered_biz := false
    var hovered_sale := false
    for l in LotCatalog.lots(map_id):
        var r: Rect2 = (l as Dictionary)["rect"]
        var id := String((l as Dictionary)["id"])
        var pos := Vector2(r.get_center().x, r.end.y + 70.0)
        out.append([pos, 2, id.to_lower()])
        var has_biz := DEMO_LOTS.has(id) and String(DEMO_LOTS[id][0]) != ""
        if has_biz and not hovered_biz:
            hovered_biz = true
            out.append([pos, 2, "hover-%s" % id.to_lower(), "lot:%s" % id])
        elif not has_biz and not hovered_sale:
            hovered_sale = true
            out.append([pos, 2, "hover-%s" % id.to_lower(), "lot:%s" % id])
        # The panel E opens: build choices on an empty lot of yours, the
        # business on one with a business, buying on one for sale.
        if id in ["N2", "E1", "S2"]:
            out.append([pos, 2, "panel-%s" % id.to_lower(), "open:lot_%s" % id])
    return out

## Two orders at the Supply Port: a used lot of 4,000 (10 boxes, 4 already
## landed) and 5,000 new miners by sea (13 boxes, 1 landed).
func _demo_cargo(world: Node) -> void:
    var orders: Array = world.get("rgn_orders")
    orders.append({"kind": "used_miners", "count": 4000, "days_left": 12.0, "label": "Used miner lot (4,000) arrives"})
    orders.append({"kind": "sea_miners", "count": 5000, "days_left": 18.0, "label": "5,000 by sea arrive"})
    world.set("rgn_orders", orders)
    world.call("_rgn_stamp_orders")

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    await _settle(12)
    var fresh: Array = (world.get("rgn_sites") as Array).duplicate(true)
    _demo_sites(world)
    var demo: Array = (world.get("rgn_sites") as Array).duplicate(true)
    root.remove_child(world)
    var wanted := OS.get_environment("HASHRACE_TOUR")
    var regions: Array = ["north", "east", "south", "west", "west-open"] if wanted == "" else Array(wanted.split(","))
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
    for region_id in regions:
        var map_id := "west" if region_id == "west-open" else String(region_id)
        if region_id == "east-cargo":
            map_id = "east"
            _demo_cargo(world)
        var lot_tour := String(region_id).ends_with("-lots")
        if lot_tour:
            map_id = String(region_id).trim_suffix("-lots")
            _demo_lots(world)
        if map_id == "west":
            world.set("rgn_sites", (fresh if region_id == "west-open" else demo).duplicate(true))
        set_meta("hashrace_region_id", map_id)
        set_meta("hashrace_region_world", world)
        var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
        root.add_child(region)
        current_scene = region
        region.set("gate_cooldown", 9999.0)
        await _settle(6)
        var spots: Array = _lot_spots(map_id) if lot_tour else SPOTS.get(region_id, [])
        for i in range(spots.size()):
            var spot = spots[i]
            var pos: Vector2 = spot if spot is Vector2 else spot[0]
            var zoom := 2 if spot is Vector2 else int(spot[1])
            var label := str(i + 1) if spot is Vector2 else "%d-%s" % [i + 1, String(spot[2])]
            region.call("set_zoom", [0.35, 0.5, 0.75, 1.0, 1.5][zoom])
            region.set("rep_pos", pos)
            region.set("facing", "down")
            # No stray codex card from wherever the real mouse is.
            region.set("hover_pinned", true)
            region.set("hover_ref", {})
            (region.get("codex") as Control).visible = false
            if not (spot is Vector2) and (spot as Array).size() > 4:
                region.set("port_t0", float(Time.get_ticks_msec()) / 1000.0 - float(spot[4]))
            await _settle(8)
            if not (spot is Vector2) and (spot as Array).size() > 4:
                # Settling took a moment: pin the visit clock again.
                region.set("port_t0", float(Time.get_ticks_msec()) / 1000.0 - float(spot[4]))
                await process_frame
                await process_frame
            var opened := false
            if not (spot is Vector2) and (spot as Array).size() > 3 and String(spot[3]).begins_with("open:"):
                # A building's panel, as pressing E in front of it opens it.
                for bd in region.get("buildings"):
                    if String((bd as Dictionary).get("id", "")) == String(spot[3]).substr(5):
                        region.call("_open", bd)
                        opened = true
                        await _settle(3)
                        break
            elif not (spot is Vector2) and (spot as Array).size() > 3 and String(spot[3]) != "":
                var hp := _hover_point(region, String(spot[3]))
                if hp != Vector2.ZERO:
                    region.call("debug_hover_at", hp)
                    await _settle(3)
            var path := ProjectSettings.globalize_path("%s/v194-%s-%s.png" % [OUT_DIR, region_id, label])
            root.get_texture().get_image().save_png(path)
            shots.append(path)
            if opened:
                region.call("_close_panel")
        root.remove_child(region)
        region.queue_free()
        await _settle(2)
    root.add_child(world)
    world.queue_free()
    print("HASH RACE V194 TOUR PASS: %s" % ", ".join(PackedStringArray(shots)))
    quit(0)
