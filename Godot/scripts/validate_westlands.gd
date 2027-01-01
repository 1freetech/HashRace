extends SceneTree

# Westlands and Neon Bay proof: the board is 7 x 3 with every cell filled; every
# road between neighbours has a gate at both ends; on every region map the
# player can walk from where they arrive to every gate and every building;
# every building's panel opens with something to do, the new desks open over
# the map, the new parcels can be bought and built on, and the new partners'
# perks reach the power price. Neon Bay's three districts each hold ten
# partners and a talent center whose job fairs and yearly classes bring
# local graduates in the district's fields into free agency.
# Run: godot --headless --path Godot --script res://scripts/validate_westlands.gd

const STEP := 24.0

var failures: Array = []

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    if not ok:
        failures.append(message)
        push_error("WESTLANDS FAIL: " + message)

## Grid cells the player can reach from start, by 4-way steps of STEP px.
func _reach(region: Node, start: Vector2) -> Dictionary:
    var size: Vector2 = region.get("map_size")
    var seen := {}
    var origin := Vector2i((start / STEP).round())
    var queue: Array[Vector2i] = [origin]
    seen[origin] = true
    var head := 0
    var limit := Vector2i(int(size.x / STEP) + 1, int(size.y / STEP) + 1)
    while head < queue.size():
        var c: Vector2i = queue[head]
        head += 1
        for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var n := c + d
            if n.x < 0 or n.y < 0 or n.x > limit.x or n.y > limit.y or seen.has(n):
                continue
            if not bool(region.call("world_is_walkable", Vector2(n) * STEP)):
                continue
            seen[n] = true
            queue.append(n)
    return seen

func _reached_near(seen: Dictionary, rect: Rect2) -> bool:
    for c: Vector2i in seen:
        if rect.has_point(Vector2(c) * STEP):
            return true
    return false

## The map screen: every region can be clicked where it is painted, its
## whole status line fits its name plate, and roads match the board.
func _check_world_map(world: Node, catalog: GDScript) -> void:
    var map: Control = world.get("rgn_world_map")
    var mini: Control = world.get("rgn_minimap")
    var data = load("res://scripts/world_map_data.gd")
    var screen = load("res://scripts/region_world_map.gd")
    var paper: Rect2 = map.call("map_rect")
    _check(Rect2(Vector2.ZERO, map.size).encloses(paper), "the painted map is larger than its screen")
    _check(Vector2(screen.DAY_MAP.get_size()) * 2.0 == paper.size, "the painted map does not fit the board")
    var rows := {}
    var columns := {}
    for link in catalog.LINKS:
        var a: Vector2i = catalog.GRID_CELL[link[0]]
        var b: Vector2i = catalog.GRID_CELL[link[1]]
        if a.y == b.y:
            rows[int(a.y * data.CELL.y + data.ROAD.y)] = true
        else:
            columns[int(a.x * data.CELL.x + data.ROAD.x)] = true
    _check(rows.size() == data.ACROSS.size() and columns.size() == data.DOWN.size(), "the painted roads do not match the board's")
    var went: Array = []
    var note := func(id: String) -> void: went.append(id)
    map.disconnect("travel_requested", Callable(world, "rgn_travel_to"))
    map.connect("travel_requested", note)
    map.visible = true
    var long_lines := ["12/12 sites yours • 10.0 GW live • partner signed", "120 deliveries on the way • room for 1,234,567 miners",
        "Consolidated Hashrate Holdings of North America • 10000 MW", "4/4 parcels yours • land $1,234,567/hectare", "120 hosted/rented deals • 120 of your pods leased out • 1,234,567 leased miners"]
    for id: String in catalog.GRID_CELL:
        long_lines.append(String(world.call("rgn_region_status", id)))
        var middle: Vector2 = paper.position + (Vector2(catalog.GRID_CELL[id] as Vector2i) + Vector2(0.5, 0.5)) * data.CELL * 2.0
        var click := InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_LEFT
        click.pressed = true
        click.position = middle
        map.call("_gui_input", click)
        _check(went.size() > 0 and went.back() == id, "a click on %s's picture does not go there" % id)
        var small: Vector2 = (Vector2(catalog.GRID_CELL[id] as Vector2i) + Vector2(0.5, 0.5)) * mini.size / Vector2(catalog.GRID_COLS, catalog.GRID_ROWS)
        _check(String(mini.call("_get_tooltip", small)).begins_with(String(catalog.REGIONS[id]["name"])), "the minimap does not name %s" % id)
    for status: String in long_lines:
        var lines: PackedStringArray = map.call("status_lines", status)
        _check(lines.size() <= 3, "'%s' needs %d rows on its plate" % [status, lines.size()])
        _check(" ".join(lines).replace(" • ", " ") == status.replace(" • ", " "), "the plate drops words of '%s'" % status)
        for line in lines:
            _check(ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, screen.text_size(lines)).x <= screen.PLATE_WIDTH - 12.0, "'%s' runs off its plate" % line)
    map.visible = false
    map.disconnect("travel_requested", note)
    map.connect("travel_requested", Callable(world, "rgn_travel_to"))

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for i in range(4):
        await process_frame
    var catalog = load("res://scripts/region_catalog.gd")
    var corner = load("res://scripts/corner_catalog.gd")

    # The board: 7 x 3, every cell one region.
    var cells: Dictionary = catalog.GRID_CELL
    _check(cells.size() == 21, "the board should hold 21 regions, has %d" % cells.size())
    _check(catalog.GRID_COLS * catalog.GRID_ROWS == 21, "the board is not 7 x 3")
    for id in ["neonheights", "neoncore", "neonfoundry"]:
        _check((cells.get(id, Vector2i(-1, -1)) as Vector2i).x == 3, "%s is not in the middle column" % id)
    var taken := {}
    for id: String in cells:
        var c: Vector2i = cells[id]
        _check(c.x >= 0 and c.x < catalog.GRID_COLS and c.y >= 0 and c.y < catalog.GRID_ROWS, "%s sits off the board" % id)
        _check(not taken.has(c), "%s and %s share a cell" % [id, String(taken.get(c, ""))])
        taken[c] = id
        _check(catalog.REGIONS.has(id), "%s has no name" % id)
        _check(catalog.neighbour_direction(id) != "" or id == "center", "%s has no minimap tag" % id)
    for link in catalog.LINKS:
        var a: Vector2i = cells[link[0]]
        var b: Vector2i = cells[link[1]]
        _check(absi(a.x - b.x) + absi(a.y - b.y) == 1, "road %s-%s joins regions that are not neighbours" % [link[0], link[1]])
    _check_world_map(world, catalog)
    var sites_before: int = (world.get("rgn_sites") as Array).size()
    _check(sites_before == catalog.site_count(), "the company tracks %d sites, the catalog has %d" % [sites_before, catalog.site_count()])

    # Every road has a gate at both ends (HQ City's are on its own map).
    var gates_of := {}
    for id: String in cells:
        if id == "center":
            continue
        gates_of[id] = []
        for g in catalog.side_gates(id):
            (gates_of[id] as Array).append(String(g["to"]))
    for id in ["north", "south", "east", "west"]:
        (gates_of[id] as Array).append("center")
    for link in catalog.LINKS:
        for pair in [[link[0], link[1]], [link[1], link[0]]]:
            if String(pair[0]) == "center":
                continue
            _check((gates_of[pair[0]] as Array).has(pair[1]), "%s has no road gate to %s" % [pair[0], pair[1]])

    # Walk every map: from each arrival point to every gate and building.
    var opened := 0
    for id: String in cells:
        if id == "center":
            continue
        world.get_tree().set_meta("hashrace_region_id", id)
        world.get_tree().set_meta("hashrace_region_world", world)
        var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
        root.add_child(region)
        await process_frame
        _check(bool(region.call("debug_region_ready")), "%s did not build" % id)
        # The gardens between the offices were car parks once. Traffic drives
        # by; nobody parks.
        for p in region.get("props"):
            _check(not String(p["kind"]) in ["car", "parked"], "a vehicle is parked on %s's map" % id)
        region.set("traffic", [])
        var gates: Array = region.get("gates")
        var start: Vector2 = Vector2(gates[0]["pos"]) - Vector2(gates[0]["dir"]) * 170.0
        _check(bool(region.call("world_is_walkable", start)), "%s: the arrival point %s is blocked" % [id, start])
        var seen := _reach(region, start)
        for g in gates:
            _check(_reached_near(seen, Rect2(Vector2(g["pos"]) - Vector2(66.0, 66.0), Vector2(132.0, 132.0))),
                "%s: cannot walk to the gate to %s" % [id, String(g["to"])])
            var back: Vector2 = Vector2(g["pos"]) - Vector2(g["dir"]) * 170.0
            _check(bool(region.call("world_is_walkable", back)), "%s: arriving from %s lands on something solid at %s" % [id, String(g["to"]), back])
        for b in region.get("buildings"):
            var bd: Dictionary = b
            var r: Rect2 = (bd["rect"] as Rect2).grow(float(region.get("INTERACT_PAD")) - 6.0)
            _check(_reached_near(seen, r), "%s: cannot walk up to %s" % [id, String(bd.get("name", bd.get("id", bd["kind"])))])
            if String(bd["kind"]) in ["site", "facility", "lot"]:
                continue
            region.call("_open", bd)
            var grid: Node = region.get("panel_grid")
            var body: Label = region.get("panel_body")
            _check(body.text.length() > 20, "%s: %s's panel says nothing" % [id, String(bd["kind"])])
            _check(grid.get_child_count() > 0 or String(bd["kind"]) in ["registry", "transformer_yard", "tenant_desk"], "%s: %s's panel has no buttons" % [id, String(bd["kind"])])
            opened += 1
            region.call("_close_panel")
        region.queue_free()
        await process_frame

    # The Westlands' own desks open over a region map.
    world.get_tree().set_meta("hashrace_region_id", "westgate")
    world.get_tree().set_meta("hashrace_region_world", world)
    var city := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(city)
    await process_frame
    for spec in [["open_pool_desk", "market"], ["open_om_desk", "manager"], ["open_chip_lab", "design"], ["open_career_desk", "score"],
            ["open_stock_desk", "market"], ["open_news_desk", "news"], ["open_impact_desk", "research"], ["open_leaderboard", null],
            ["open_vehicle_shop", null], ["open_shop_catalog", ""]]:
        var was_up := {}
        for child in city.get_children():
            if child is CanvasLayer and (child as CanvasLayer).visible:
                was_up[child] = true
        if spec[1] == null:
            city.call(spec[0])
        else:
            city.call(spec[0], spec[1])
        await process_frame
        var shown := false
        for child in city.get_children():
            if child is CanvasLayer and (child as CanvasLayer).visible and not was_up.has(child):
                shown = true
                if child.has_method("close_catalog"):
                    child.call("close_catalog")
                elif child.has_method("close"):
                    child.call("close")
                else:
                    (child as CanvasLayer).visible = false
        _check(shown, "%s does not show over the Westgate map" % String(spec[0]))
    city.queue_free()
    await process_frame

    # South Road: every Westlands map sells its two southern parcels too.
    var west = load("res://scripts/west_catalog.gd")
    for id: String in west.IDS:
        var south := 0
        for i in catalog.sites_in(id):
            if (catalog.site_def(i)["rect"] as Rect2).position.y > float(west.SOUTH_Y):
                south += 1
        _check(south == 2, "%s has %d parcels on South Road, not 2" % [id, south])

    # Neon Bay: ten partners and a talent center in every district.
    var metro = load("res://scripts/metro_catalog.gd")
    for id: String in metro.IDS:
        var techs := 0
        var centers := 0
        for b in catalog.buildings(id):
            if String(b["kind"]) == "tech":
                techs += 1
            elif String(b["kind"]) == "talent_center":
                centers += 1
        _check(techs == 10, "%s has %d tech partners, not 10" % [id, techs])
        _check(centers == 1, "%s has no talent center" % id)
    world.call("franchise_ensure")
    var fr: Dictionary = world.get("franchise")
    (world.get("player") as Dictionary)["cash"] = 1.0e10
    var pool_before := (fr["prospects"] as Array).size()
    var fair := String(world.call("metro_job_fair", "neonheights"))
    _check(fair.begins_with("JOB FAIR"), "the Neon Heights job fair did not run: %s" % fair)
    var locals := 0
    for emp in fr["prospects"]:
        if String((emp as Dictionary).get("metro", "")) == "neonheights":
            locals += 1
            _check(String(emp["specialty"]) in ["semiconductor", "network", "cybersecurity"], "a Neon Heights graduate studied %s" % String(emp["specialty"]))
            _check(String(emp.get("degree", "")) != "", "a Neon Heights graduate has no degree for the scouting report")
    _check(locals >= 4 and (fr["prospects"] as Array).size() >= pool_before + 4, "the job fair brought %d local free agents" % locals)
    _check(not String(world.call("metro_job_fair", "neonheights")).begins_with("JOB FAIR"), "a second job fair ran the same month")
    fr["metro_year"] = 0
    var before_class := (fr["prospects"] as Array).size()
    world.call("_metro_new_class")
    _check((fr["prospects"] as Array).size() == before_class + 3, "the yearly class should bring one graduate per district")
    world.get_tree().set_meta("hashrace_region_id", "neoncore")
    world.get_tree().set_meta("hashrace_region_world", world)
    var core := (load("res://scenes/region.tscn") as PackedScene).instantiate()
    root.add_child(core)
    await process_frame
    core.call("open_franchise_desk", "free_agency")
    await process_frame
    var fa_up := false
    for child in core.get_children():
        if child is CanvasLayer and (child as CanvasLayer).visible and child.has_method("close"):
            fa_up = true
            child.call("close")
    _check(fa_up, "free agency does not open over Neon Bay")
    core.queue_free()
    await process_frame

    # A new parcel can be bought and built on; a partner's perk reaches it.
    var steam := -1
    for i in range(catalog.site_count()):
        if String(catalog.site_def(i).get("id", "")) == "steamfield":
            steam = i
    _check(steam >= 0, "Steam Field is not a site")
    var player: Dictionary = world.get("player")
    player["cash"] = 1.0e10
    var claim := String(world.call("rgn_claim_site", steam))
    _check(bool((world.call("rgn_site", steam) as Dictionary)["claimed"]), "buying Steam Field failed: %s" % claim)
    var before := float(world.call("_rgn_site_power", steam))
    world.call("rgn_sign_tech", corner.tech_index("magma"))
    var after := float(world.call("_rgn_site_power", steam))
    _check(absf(after - before * 0.85) < 1.0e-6, "Magma Thermal should cut Steam Field power 15%%: %.5f -> %.5f" % [before, after])
    var other := float(world.call("_rgn_site_power", 0))
    world.call("rgn_sign_tech", corner.tech_index("sunvault"))
    _check(is_equal_approx(other, float(world.call("_rgn_site_power", 0))), "a Westlands partner changed power on the Wind Plains")
    # Two uptime partners both count.
    var up0 := float(world.call("_rgn_perk", "uptime", 0.0))
    world.call("rgn_sign_tech", corner.tech_index("coldplate"))
    world.call("rgn_sign_tech", corner.tech_index("boardfix"))
    _check(absf(float(world.call("_rgn_perk", "uptime", 0.0)) - up0 - 0.014) < 1.0e-6, "Coldplate and Boardfix uptime should add up")
    var q: Dictionary = world.call("rgn_module_quote", steam, 0, "modular")
    var built := String(world.call("rgn_build_module", steam, 0, "modular"))
    _check(built.begins_with("BUILD STARTED") or float(world.call("rgn_site_mw", steam, true)) > 0.0, "no module started on Steam Field: %s (%s)" % [built, str(q)])

    if failures.is_empty():
        print("WESTLANDS PASS: 7 x 3 board, 21 regions, Neon Bay talent and partners, every road gated both ways, every gate and building reachable on foot, %d building panels, new desks, parcels and partner perks." % opened)
        quit(0)
    else:
        print("WESTLANDS FAIL: %d problems" % failures.size())
        quit(1)
