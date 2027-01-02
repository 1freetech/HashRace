extends Node2D

# v0.193 outer region map (Partner Ridge, Frontier, Supply Port, Grid &
# Government). The live HQ City world is preserved by SceneManager while you
# are here; every action calls back into it, so the economy never forks.

const Catalog = preload("res://scripts/region_catalog.gd")
const Units = preload("res://systems/units.gd")
const Sites = preload("res://scripts/site_modules.gd")
const MapWidget = preload("res://scripts/region_world_map.gd")
const CameraBar = preload("res://scripts/camera_bar.gd")
const Variants = preload("res://scripts/character_variants.gd")
const Custom = preload("res://scripts/character_customization.gd")
const PlayerWalker = preload("res://scripts/player_walker.gd")
const PlayerSheet = preload("res://scripts/default_player_sprite_sheet.gd")
const Scenery = preload("res://scripts/region_scenery.gd")
const SiteCampus = preload("res://scripts/site_campus.gd")
const OilPumpjackArt = preload("res://scripts/oil_pumpjack.gd")
const PortScenery = preload("res://scripts/port_scenery.gd")
const GridScenery = preload("res://scripts/grid_scenery.gd")
const RidgeScenery = preload("res://scripts/ridge_scenery.gd")
const CityScenery = preload("res://scripts/city_scenery.gd")
const FrontierScenery = preload("res://scripts/frontier_scenery.gd")
const RegionGround = preload("res://scripts/region_ground.gd")
const RegionWater = preload("res://scripts/region_water.gd")
const HubScenery = preload("res://scripts/hub_scenery.gd")
const Corner = preload("res://scripts/corner_catalog.gd")
const CodexCard = preload("res://scripts/codex_card.gd")
const PortCargo = preload("res://scripts/port_cargo.gd")
const LotCatalog = preload("res://scripts/lot_catalog.gd")
const Landmarks = preload("res://scripts/landmark_catalog.gd")
const LotScenery = preload("res://scripts/lot_scenery.gd")
const Night = preload("res://scripts/region_night.gd")
const NightLights = preload("res://scripts/night_lights.gd")
const FacilityNight = preload("res://scripts/facility_night.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")
const GameClock = preload("res://systems/game_clock.gd")
const Vehicles = preload("res://systems/vehicles.gd")
const VehicleArt = preload("res://scripts/vehicle_art.gd")
const CarModels = preload("res://scripts/car_models.gd")
const VehicleShop = preload("res://scripts/vehicle_shop.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const REGION_SCENE := "res://scenes/region.tscn"
## Camera zoom steps, as HQ City (- / = / 0, Ctrl+wheel). The Frontier adds
## two wider steps so a whole 10 GW campus fits on screen.
const ZOOM_LEVELS: Array[float] = [0.35, 0.5, 0.6, 0.75, 0.9, 1.0, 1.25, 1.5, 2.0]
const ZOOM_DEFAULT := 0.75
const ZOOM_GLIDE_SECONDS := 0.18
## A fast wheel spin stops at the widest view; the next step after this pause
## opens the all-maps view.
const PAST_WIDEST_PAUSE_MS := 350

const TILE := 48.0
## Same walk as HQ City: the player moves through player_walker.gd (144 px/s,
## quick start and stop, wall slide, corner slip, one 4-frame cycle per 72 px),
## so every map has the same stride, speed and feel.
const WALK_SPEED := PlayerWalker.SPEED
const INTERACT_PAD := 70.0
const HUD_TOP_PAD := 110.0

var region_id: String = "west"
var map_size: Vector2 = Vector2(2400.0, 1500.0)
var world = null
var rep_pos: Vector2 = Vector2.ZERO
var facing: String = "down"
var step_phase: float = 0.0
var moving: bool = false
var walker = PlayerWalker.new()
var buildings: Array = []
var camera: Camera2D
## Road gates off this map: {pos, to, dir, label, style}. gates[0] is the
## main exit (HQ City for the cross regions); exit_gate is its position.
var gates: Array = []
var exit_gate: Vector2 = Vector2.ZERO
var gate_cooldown: float = 1.0
## On-screen-size atlas (60x90 cells), as HQ City draws the player.
var player_texture: Texture2D

# Set dressing (region_scenery.gd): baked ground plus standing objects.
var layout: Dictionary = {}
var ground_texture: Texture2D
var ground_rect: Rect2
var props: Array = []          # trees, lamps, fountains, flags, benches, cars ...
var solids: Array[Rect2] = []  # extra collision from props
var walkers: Array = []        # pedestrians on the sidewalks
var people: Array = []         # standing cast members
var cast_texture: Texture2D
# Frontier sites (site_campus.gd): one plan per claim, rebuilt when the site
# changes; solids from those plans; scenery solids inside claims, which stop
# counting once a compound is built over them.
## Indexed by site (Catalog.site_count() entries); third-party facilities on
## this map follow at facility_base + k, k into facility_ids.
var site_plans: Array = []
var site_sigs: Array = []
var site_solids: Array[Rect2] = []
var plot_solids: Array = []
var facility_base: int = 0
var facility_ids: Array = []
# Mouse-hover codex: what the pointer is over and the card showing it.
var codex: Control
var hover_ref: Dictionary = {}
var hover_rect: Rect2 = Rect2()
var hover_refresh: float = 0.0
## Set by debug_hover_at: keeps a card up without a real mouse (tours).
var hover_pinned: bool = false
## This map's steps: the first fits the whole region, then ZOOM_LEVELS above it.
var zoom_levels: Array[float] = []
var zoom_index: int = 0
var zoom_glide: Tween
var last_zoom_ms := -PAST_WIDEST_PAUSE_MS
# Supply Port: yard fences ({a, b} segments) and trucks driving the roads.
var fences: Array = []
var traffic: Array = []
## Supply Port cargo (port_cargo.gd): the visit's layout, when it was laid
## out (seconds), what is where this frame, and which of your boxes the
## cranes have already reported landed.
var port_plan: Dictionary = {}
var port_sig: String = ""
var port_t0: float = 0.0
var port_state: Dictionary = {}
var port_reported: Dictionary = {}
# Open lots (lot_catalog.gd): what stands on each, laid out again when it
# changes. Scenery on a lot comes down once a business is started there.
var lots: Array = []
var lot_states: Array = []
var lot_sigs: Array = []
var lot_props: Array = []
var lot_ground: Array = []
var lot_solids: Array[Rect2] = []
var lot_tree_solids: Array = []
## Neon Bay landmarks you can buy on this map (landmark_catalog.gd).
var landmarks: Array = []
## The light of the hour you arrived at (see _build_sky).
var sky_hour := 12.0
var sky_night := 0.0
var sky: CanvasModulate
var sky_rooms: RefCounted
var night_lights: Node2D

var ui: CanvasLayer
var top_label: Label
var prompt_label: Label
var turn_button: Button
var length_button: Button
var panel: Panel
var panel_title: Label
var panel_body: Label
var panel_grid: GridContainer
var panel_msg: Label
var open_building: Dictionary = {}
# v0.205 Your own vehicles.
var vehicle_shop: CanvasLayer
var flash_text: String = ""
var flash_time: float = 0.0
var minimap: Control
## Built only to be photographed for the all-maps view: no player figure.
var picture_only := false
var world_map: Control

func _ready() -> void:
    var tree := get_tree()
    if tree.has_meta("hashrace_region_id"):
        region_id = String(tree.get_meta("hashrace_region_id"))
    if tree.has_meta("hashrace_region_world"):
        world = tree.get_meta("hashrace_region_world")
    if not Catalog.REGIONS.has(region_id) or region_id == Catalog.CENTER:
        region_id = Catalog.WEST
    map_size = Catalog.map_size(region_id)
    buildings = Catalog.buildings(region_id).duplicate()
    lots = LotCatalog.lots(region_id)
    for k in range(lots.size()):
        var ld: Dictionary = lots[k]
        buildings.append({"kind": "lot", "lot_idx": k, "id": "lot_%s" % String(ld["id"]), "name": String(ld["name"]).to_upper(), "rect": ld["rect"]})
    landmarks = Landmarks.in_region(region_id)
    for k in range(landmarks.size()):
        var mark: Dictionary = landmarks[k]
        buildings.append({"kind": "landmark", "landmark_idx": k, "id": "landmark_%s" % String(mark["id"]), "name": String(mark["name"]).to_upper(), "rect": mark["rect"]})
    layout = Catalog.layout(region_id)
    facility_base = Catalog.site_count()
    facility_ids = Corner.facilities_in(region_id)
    _place_exit()
    var baked := Scenery.bake_ground(layout, map_size, HUD_TOP_PAD + 2.0)
    ground_rect = baked["rect"]
    var ground := RegionGround.new()
    ground.name = "RegionGround"
    add_child(ground)
    ground_texture = ground.grow(baked["texture"], ground_rect, layout)
    _build_floor()
    cast_texture = Variants.cast_texture()
    # The gravel compound texture tiles.
    texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
    _build_set_dressing()
    _refresh_site_plans()
    # Arrive at the gate from the region you came from (else the main one),
    # a few steps in along its road.
    var arrive: Dictionary = gates[0]
    if tree.has_meta("hashrace_region_from"):
        var from := String(tree.get_meta("hashrace_region_from"))
        tree.remove_meta("hashrace_region_from")
        for g in gates:
            if String((g as Dictionary)["to"]) == from:
                arrive = g
    var gate_pos: Vector2 = arrive["pos"]
    rep_pos = gate_pos - Vector2(arrive["dir"]) * 170.0
    facing = PlayerWalker.facing_for(rep_pos - gate_pos, "down")
    camera = Camera2D.new()
    _fit_zoom_levels()
    set_zoom(ZOOM_DEFAULT)
    if not picture_only:
        WideLayout.changed.connect(_on_screen_changed)
    camera.limit_left = 0
    # The HUD bar covers about 80 screen px (about 107 world px at 0.75 zoom),
    # so let the camera rise above the map edge; _draw fills that band with ground.
    camera.limit_top = -int(HUD_TOP_PAD)
    camera.limit_right = int(map_size.x)
    camera.limit_bottom = int(map_size.y)
    add_child(camera)
    camera.make_current()
    camera.position = rep_pos
    if not picture_only:
        _build_player_texture()
        _build_sky()
    _build_ui()
    _refresh_hud()

## The painted ground and the living water on it lie behind everything _draw
## puts on the map.
func _build_floor() -> void:
    var region_floor := RegionWater.new()
    region_floor.name = "Floor"
    region_floor.show_behind_parent = true
    add_child(region_floor)
    region_floor.setup(ground_texture, ground_rect, layout, not picture_only)

# -- after dark ----------------------------------------------------------------
# The company's clock stands still while you are out in a region, so a region
# keeps the light of the hour you left HQ City at: drive out in the evening and
# the lamps are on. END TURN moves the date by whole days, not the hour, and the
# hour comes along when you drive on to the next region. What shines is in
# region_night.gd. The pictures in the all-maps view are daylight.

func _build_sky() -> void:
    var tree := get_tree()
    var pace := GameClock.LIVE
    if world != null:
        if world.has_method("clock_now"):
            sky_hour = GameClock.hour_of(float(world.call("clock_now")))
        var speed: Variant = world.get("clock_speed")
        if speed != null:
            pace = int(speed) if int(speed) != GameClock.PAUSE else int(world.get("clock_resume_speed"))
    if tree.has_meta("hashrace_region_hour"):
        sky_hour = float(tree.get_meta("hashrace_region_hour"))
        tree.remove_meta("hashrace_region_hour")
    sky_night = GameClock.night(sky_hour / 24.0, pace)
    var light := GameClock.light(sky_hour / 24.0, pace)
    if light == Color(1, 1, 1):
        return
    sky = CanvasModulate.new()
    sky.name = "DayNight"
    sky.color = light
    add_child(sky)
    if sky_night <= 0.0:
        return
    night_lights = NightLights.new()
    add_child(night_lights)
    var rooms: Array = []
    for i in range(buildings.size()):
        var b: Dictionary = buildings[i]
        if b.has("foot") and not b.has("custom_h"):
            var foot: Vector2 = b["foot"]
            rooms.append({"idx": i, "frame": _night_frame(b), "share": 0.7 if sky_hour >= 17.0 and sky_hour < 22.0 else 0.3,
                "seed": int(foot.x * 7.0 + foot.y * 13.0), "racks": true})
    sky_rooms = FacilityNight.new()
    sky_rooms.rebuild(rooms, int(sky_hour) / 3)

static func _night_frame(b: Dictionary) -> int:
    var variant := int(b.get("variant", 0))
    if variant > 0 and FacilitySheet.rival_variant_texture() != null:
        return FacilitySheet.COLUMNS * FacilitySheet.ROWS + variant - 1
    return int(b.get("frame", FacilitySheet.FRAME_PARTNER_OFFICE))

func apply_scene_spawn(_spawn_name: String, _payload: Dictionary) -> void:
    gate_cooldown = 1.0

## The exit back to HQ City sits on the edge that faces the centre region;
## road gates to the corner regions follow (corner maps have only those).
func _place_exit() -> void:
    gates.clear()
    match region_id:
        Catalog.NORTH:
            # Bottom of Ridge Avenue, the road down to HQ City.
            gates.append({"pos": Vector2(Catalog.RIDGE_AVENUE_X + Scenery.ROAD_W * 0.5, map_size.y - 60.0), "to": Catalog.CENTER, "dir": Vector2.DOWN})
        Catalog.SOUTH:
            # Top of Capitol Avenue, the road up to HQ City.
            gates.append({"pos": Vector2(Catalog.GRID_AVENUE_X + Scenery.ROAD_W * 0.5, 60.0), "to": Catalog.CENTER, "dir": Vector2.UP})
        Catalog.WEST:
            gates.append({"pos": Vector2(map_size.x - 70.0, Catalog.FRONTIER_SPLIT.y), "to": Catalog.CENTER, "dir": Vector2.RIGHT})
        Catalog.EAST:
            # West end of Port Road, the road back to HQ City.
            gates.append({"pos": Vector2(60.0, Catalog.PORT_ROAD_Y + Scenery.ROAD_W * 0.5), "to": Catalog.CENTER, "dir": Vector2.LEFT})
    for g in Catalog.side_gates(region_id):
        gates.append((g as Dictionary).duplicate())
    if gates.is_empty():
        gates.append({"pos": map_size * 0.5, "to": Catalog.CENTER, "dir": Vector2.DOWN})
    for g in gates:
        var gd: Dictionary = g
        gd["label"] = String(Catalog.region(String(gd["to"]))["name"])
    exit_gate = Vector2(gates[0]["pos"])

func _build_player_texture() -> void:
    if world == null:
        return
    var state: Dictionary = world.get("player")
    var image := Variants.build_compact_image(Custom.look_for(state))
    if image != null:
        player_texture = ImageTexture.create_from_image(Variants.display_image(image))

# ---------------------------------------------------------------------------
# Set dressing
# ---------------------------------------------------------------------------

func _in_any(p: Vector2, rects: Array) -> bool:
    for r in rects:
        if (r as Rect2).has_point(p):
            return true
    return false

## Trees, lamps, small gardens, plaza furniture and people from the layout.
## Deterministic, so a region looks the same every visit.
func _build_set_dressing() -> void:
    props.clear()
    solids.clear()
    walkers.clear()
    people.clear()
    traffic.clear()
    fences = layout.get("fences", [])
    var roads: Array = layout.get("roads", [])
    var avoid: Array = []
    for r in roads:
        avoid.append((r["rect"] as Rect2).grow(Scenery.WALK_W + 8.0))
    for p in layout.get("plazas", []):
        avoid.append((p as Rect2).grow(10.0))
    for l in layout.get("gardens", []):
        avoid.append((l as Rect2).grow(14.0))
    # A long river of many thin bands gives one clearance rect instead.
    for w in layout.get("water_avoid", layout.get("water", [])):
        avoid.append((w as Rect2).grow(18.0))
    for k in layout.get("keep_clear", []):
        avoid.append(k)
    plot_solids.clear()
    for b in buildings:
        var bd: Dictionary = b
        if String(bd["kind"]) in ["site", "facility", "lot", "landmark"]:
            # Open land: scenery stands on it until a compound or a business
            # is built (a facility's compound is there from the start).
            continue
        if bd.has("foot"):
            var dest: Rect2 = Scenery.facility_parts(bd)["dest"]
            avoid.append(dest.grow_individual(26.0, -dest.size.y * 0.30, 44.0, float(bd.get("walk", 0.0)) + 30.0))
        else:
            avoid.append((bd["rect"] as Rect2).grow(48.0))
    for k in range(gates.size()):
        var gp: Vector2 = gates[k]["pos"]
        avoid.append(Rect2(gp - Vector2(150.0, 120.0), Vector2(300.0, 220.0)))
        var sign_rect := _gate_sign_rect(k)
        avoid.append(sign_rect.grow_individual(30.0, 0.0, 30.0, _gate_post_h(k) + 30.0))
        for post in _gate_posts(k):
            solids.append(Rect2(Vector2(post) - Vector2(6.0, 10.0), Vector2(12.0, 10.0)))

    # Fixed furniture.
    for raw in layout.get("props", []):
        var p: Dictionary = (raw as Dictionary).duplicate()
        p["base"] = p["pos"]
        var kind := String(p["kind"])
        match kind:
            "fountain":
                var radius := float(p.get("radius", 60.0))
                solids.append(Rect2(Vector2(p["base"]) - Vector2(radius + 4.0, radius * 0.84 + 6.0), Vector2(radius * 2.0 + 8.0, radius * 0.84 + 8.0)))
                avoid.append(Rect2(Vector2(p["base"]) - Vector2(radius + 30.0, radius + 60.0), Vector2(radius * 2.0 + 60.0, radius + 80.0)))
            "bench":
                solids.append(Rect2(Vector2(p["base"]) - Vector2(20.0, 12.0), Vector2(40.0, 12.0)))
            "planter":
                solids.append(Rect2(Vector2(p["base"]) - Vector2(22.0, 14.0), Vector2(44.0, 14.0)))
                p["texture"] = Scenery.scenery_texture(3, 1)
            "flag":
                solids.append(Rect2(Vector2(p["base"]) - Vector2(6.0, 6.0), Vector2(12.0, 6.0)))
            "monument":
                solids.append(Rect2(Vector2(p["base"]) - Vector2(100.0, 22.0), Vector2(200.0, 22.0)))
                avoid.append(Rect2(Vector2(p["base"]) - Vector2(150.0, 90.0), Vector2(300.0, 120.0)))
            "lamp":
                p["texture"] = Scenery.lamp_texture()
                solids.append(Rect2(Vector2(p["base"]) - Vector2(5.0, 6.0), Vector2(10.0, 6.0)))
                avoid.append(Rect2(Vector2(p["base"]) - Vector2(30.0, 40.0), Vector2(60.0, 50.0)))
        props.append(p)

    # Yard fences: solid, and kept clear of trees.
    for seg in fences:
        var a: Vector2 = seg["a"]
        var b: Vector2 = seg["b"]
        if is_equal_approx(a.y, b.y):
            solids.append(Rect2(Vector2(minf(a.x, b.x), a.y - 6.0), Vector2(absf(b.x - a.x), 8.0)))
        else:
            solids.append(Rect2(Vector2(a.x - 4.0, minf(a.y, b.y)), Vector2(8.0, absf(b.y - a.y))))
        avoid.append(Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x), absf(b.y - a.y))).grow(18.0))

    # Vehicles on the roads, spread out along their lanes: trucks at the
    # port, cars, vans and buses in town (a lane's "kinds" cycle).
    for raw in layout.get("traffic", []):
        var lane: Dictionary = raw
        var n := int(lane.get("count", 2))
        var kinds: Array = lane.get("kinds", ["truck"])
        var x0 := float(lane.get("x0", -160.0))
        var x1 := float(lane.get("x1", map_size.x + 160.0))
        for k in range(n):
            var h := Scenery._hash(k, int(lane["y"]), 91)
            var vkind := String(kinds[k % kinds.size()])
            if vkind == "car":
                vkind = GridScenery.traffic_model(h / 3)
            traffic.append({"x": x0 + (x1 - x0) * (float(k) + float(h % 40) / 100.0) / float(n), "y": float(lane["y"]),
                "dir": float(lane.get("dir", 1.0)), "speed": float(lane.get("speed", 90.0)) * (0.8 if vkind == "bus" else 1.0),
                "x0": x0, "x1": x1, "kind": vkind, "len": FrontierScenery.TANKER_LEN if vkind == "tanker" else GridScenery.vehicle_len(vkind),
                "color": GridScenery.vehicle_color(vkind, h / 7),
                "cab": PortScenery.CAB_COLORS[h % PortScenery.CAB_COLORS.size()], "box": PortScenery.box_color(k, h % 7, 3), "moving": true})

    # Landmarks: wind turbines, pumpjacks, flare stacks, snow drifts.
    for raw in layout.get("decor", []):
        var d: Dictionary = (raw as Dictionary).duplicate()
        d["base"] = d["pos"]
        var base: Vector2 = d["base"]
        match String(d["kind"]):
            "turbine":
                _add_solid(Rect2(base - Vector2(14.0, 8.0), Vector2(28.0, 10.0)), base)
                avoid.append(Rect2(base - Vector2(60.0, 50.0), Vector2(120.0, 70.0)))
            "pumpjack":
                _add_solid(OilPumpjackArt.ground(base), base)
                avoid.append(Rect2(base - Vector2(90.0, 60.0), Vector2(180.0, 80.0)))
            "flare":
                _add_solid(Rect2(base - Vector2(12.0, 8.0), Vector2(24.0, 10.0)), base)
                avoid.append(Rect2(base - Vector2(40.0, 30.0), Vector2(80.0, 50.0)))
            _:
                var dkind := String(d["kind"])
                if FrontierScenery.KINDS.has(dkind) or HubScenery.KINDS.has(dkind):
                    # Frontier and hub pieces may stand on a claim: their
                    # collision and their whole ground footprint clear
                    # together once a compound reaches any part of them.
                    var ffp: Dictionary = FrontierScenery.footprint(d) if FrontierScenery.KINDS.has(dkind) else HubScenery.footprint(d)
                    var ground := Rect2()
                    for s in ffp["solids"]:
                        ground = s if ground.size.x <= 0.0 else ground.merge(s)
                    if ground.size.x <= 0.0:
                        var v: Rect2 = ffp["vis"]
                        ground = Rect2(Vector2(v.position.x, base.y - 20.0), Vector2(v.size.x, 24.0))
                    d["ground"] = ground
                    for s in ffp["solids"]:
                        _add_solid(s, base, ground)
                    if (ffp["avoid"] as Rect2).size.x > 0.0:
                        avoid.append(ffp["avoid"])
                    d["vis"] = ffp["vis"]
                    d["shadow"] = ffp["shadow"]
                    d["sort"] = ffp["sort"]
                elif PortScenery.KINDS.has(dkind) or GridScenery.KINDS.has(dkind) or RidgeScenery.KINDS.has(dkind) or CityScenery.KINDS.has(dkind):
                    var fp: Dictionary = {}
                    if PortScenery.KINDS.has(dkind):
                        fp = PortScenery.footprint(d)
                    elif GridScenery.KINDS.has(dkind):
                        fp = GridScenery.footprint(d)
                    elif CityScenery.KINDS.has(dkind):
                        fp = CityScenery.footprint(d)
                    else:
                        fp = RidgeScenery.footprint(d)
                    for s in fp["solids"]:
                        solids.append(s)
                    if (fp["avoid"] as Rect2).size.x > 0.0:
                        avoid.append(fp["avoid"])
                    d["vis"] = fp["vis"]
                    d["shadow"] = fp["shadow"]
                    d["sort"] = fp["sort"]
        d["plot"] = _plot_index(base)
        d["lot"] = _lot_index(base)
        props.append(d)
    # The landmarks you can buy are pieces standing here already.
    for p in props:
        for mark in landmarks:
            if String(p["kind"]) == String(mark["piece"][0]) and Vector2(p["base"]).is_equal_approx(mark["piece"][1]):
                p["landmark"] = String(mark["id"])

    # Small gardens between the offices: trees behind the path, and benches,
    # planters and shrubs in front of it, clear of the way down to the road.
    var lot_index := 0
    for l in layout.get("gardens", []):
        var lot: Rect2 = l
        var way := Scenery.lot_way(lot).grow(18.0)
        # Planters on paved ground and in the desert, where no tree would grow.
        var potted: bool = Scenery.lot_paved(layout, lot) or not (layout.get("scatter_kinds", [0]) as Array).has(0)
        var x := lot.position.x + 26.0
        var spot := 0
        while x < lot.end.x - 12.0:
            for behind in [true, false]:
                var h := Scenery._hash(lot_index, spot, 3 if behind else 9)
                var base := Vector2(x + 1.0, lot.position.y + 44.0 if behind else lot.end.y - 10.0)
                if h % 5 == 0 or (not behind and way.has_point(base)):
                    continue
                if potted or (not behind and spot % 3 == 2):
                    props.append({"kind": "planter", "base": base, "texture": Scenery.scenery_texture(3, h % 3)})
                    solids.append(Rect2(base - Vector2(16.0, 14.0), Vector2(32.0, 14.0)))
                elif not behind and spot % 3 == 0:
                    props.append({"kind": "bench", "base": base})
                    solids.append(Rect2(base - Vector2(16.0, 12.0), Vector2(32.0, 12.0)))
                else:
                    var grows: int = [0, 2, 0][h % 3] if behind else 3
                    props.append({"kind": "tree", "base": base, "tree_kind": grows, "texture": Scenery.scenery_texture(grows, (h / 7) % 3), "plot": -1, "lot": -1})
                    if behind:
                        solids.append(Rect2(base - Vector2(10.0, 14.0), Vector2(20.0, 14.0)))
            x += 72.0
            spot += 1
        lot_index += 1

    # Trees, shrubs and rocks on a 48 px lattice, dense in forest zones.
    var forest: Array = layout.get("forest", [])
    var forest_kinds: Array = layout.get("forest_kinds", [1, 0])
    var scatter_kinds: Array = layout.get("scatter_kinds", [0, 2, 3])
    var scatter := float(layout.get("scatter", 0.05))
    var scatter_zones: Array = layout.get("scatter_zones", [])
    var top := int(floorf(-HUD_TOP_PAD / TILE))
    for cy in range(top, int(map_size.y / TILE) + 1):
        for cx in range(0, int(map_size.x / TILE) + 1):
            var h := Scenery._hash(cx, cy, int(layout.get("seed", 7)))
            var jitter := Vector2(float(h % 19) - 9.0, float((h / 19) % 15) - 7.0)
            var base := (Vector2((float(cx) + 0.5) * TILE, (float(cy) + 0.5) * TILE) + jitter + Vector2(0.0, 12.0)).round()
            if base.x < 8.0 or base.x > map_size.x - 8.0 or base.y > map_size.y - 4.0:
                continue
            if _in_any(base, avoid) or _by_lot_sign(base):
                continue
            var in_forest := _in_any(base, forest)
            var roll := float(h % 1000) / 1000.0
            var kinds: Array = forest_kinds if in_forest else scatter_kinds
            var density := 0.6 if in_forest else scatter
            # Woods with their own trees and density (a biome's forest).
            for fz in layout.get("forest_zones", []):
                if (fz["rect"] as Rect2).has_point(base):
                    in_forest = true
                    kinds = fz["kinds"]
                    density = float(fz.get("density", 0.6))
                    break
            if not in_forest:
                for z in scatter_zones:
                    if (z["rect"] as Rect2).has_point(base):
                        kinds = z["kinds"]
                        density = float(z["density"])
                        break
            var plot := _plot_index(base)
            var on_lot := _lot_index(base)
            if roll < density:
                var kind := int(kinds[(h / 1000) % kinds.size()])
                props.append({"kind": "tree", "base": base, "tree_kind": kind, "texture": Scenery.scenery_texture(kind, (h / 7) % 3), "plot": plot, "lot": on_lot})
                if kind <= 2:
                    _add_solid(Rect2(base - Vector2(10.0, 14.0), Vector2(20.0, 16.0)), base)
            elif not in_forest and roll > 0.985 and not bool(layout.get("paved", false)):
                var small := 3 if h % 4 != 0 else 4
                props.append({"kind": "tree", "base": base, "tree_kind": small, "texture": Scenery.scenery_texture(small, (h / 7) % 3), "plot": plot, "lot": on_lot})

    # Street lamps on the sidewalk every four tiles, alternating sides.
    var crossings := Scenery.intersections(roads)
    if bool(layout.get("lamps", false)):
        for r in roads:
            var rr: Rect2 = r["rect"]
            var horizontal := String(r["dir"]) == "h"
            var along := 96.0
            var side := 0
            var length := rr.size.x if horizontal else rr.size.y
            while along < length - 48.0:
                var base := Vector2.ZERO
                if horizontal:
                    base = Vector2(rr.position.x + along, rr.position.y - 3.0 if side % 2 == 0 else rr.end.y + Scenery.WALK_W - 1.0)
                else:
                    base = Vector2(rr.position.x - Scenery.WALK_W + 3.0 if side % 2 == 0 else rr.end.x + Scenery.WALK_W - 3.0, rr.position.y + along)
                var clear := true
                for c in crossings:
                    if (c as Rect2).grow(70.0).has_point(base):
                        clear = false
                for l in layout.get("gardens", []):
                    if (l as Rect2).grow_individual(0.0, 0.0, 0.0, 70.0).has_point(base):
                        clear = false
                for g in gates:
                    if base.distance_to(Vector2(g["pos"])) <= 140.0:
                        clear = false
                if clear:
                    props.append({"kind": "lamp", "base": base, "texture": Scenery.lamp_texture()})
                along += 192.0
                side += 1

    # Pedestrians walk up and down the sidewalks.
    var lanes: Array = []
    for r in roads:
        var rr: Rect2 = r["rect"]
        if String(r["dir"]) == "h":
            lanes.append([Vector2(rr.position.x + 60.0, rr.position.y - Scenery.WALK_W * 0.5 + 4.0), Vector2(rr.end.x - 60.0, rr.position.y - Scenery.WALK_W * 0.5 + 4.0)])
            lanes.append([Vector2(rr.position.x + 60.0, rr.end.y + Scenery.WALK_W * 0.5 + 4.0), Vector2(rr.end.x - 60.0, rr.end.y + Scenery.WALK_W * 0.5 + 4.0)])
        else:
            lanes.append([Vector2(rr.position.x - Scenery.WALK_W * 0.5, rr.position.y + 60.0), Vector2(rr.position.x - Scenery.WALK_W * 0.5, rr.end.y - 120.0)])
            lanes.append([Vector2(rr.end.x + Scenery.WALK_W * 0.5, rr.position.y + 60.0), Vector2(rr.end.x + Scenery.WALK_W * 0.5, rr.end.y - 120.0)])
    var cast_count := maxi(1, Variants.cast_size())
    var walker_count := int(layout.get("walkers", 0))
    for i in range(walker_count):
        if lanes.is_empty() or cast_texture == null:
            break
        var lane: Array = lanes[i % lanes.size()]
        var h := Scenery._hash(i, 77, int(layout.get("seed", 7)))
        var a: Vector2 = lane[0]
        var b: Vector2 = lane[1]
        # Each walker paces a stretch of 500-900 px of its lane.
        var span := 500.0 + float(h % 400)
        var start_t := float((h / 401) % 1000) / 1000.0
        var total := a.distance_to(b)
        var s0 := clampf(start_t * total, 0.0, maxf(0.0, total - span))
        var p0 := a.lerp(b, s0 / maxf(total, 1.0))
        var p1 := a.lerp(b, minf(1.0, (s0 + span) / maxf(total, 1.0)))
        walkers.append({"a": p0, "b": p1, "pos": p0.lerp(p1, float(h % 100) / 100.0), "to_b": h % 2 == 0,
            "speed": 52.0 + float(h % 20), "person": (h / 13) % cast_count, "phase": 0.0,
            "facing": "right", "moving": true, "pause": 0.0})
    for raw in layout.get("people", []):
        var person: Dictionary = (raw as Dictionary).duplicate()
        person["person"] = Scenery._hash(int(Vector2(person["pos"]).x), int(Vector2(person["pos"]).y), 5) % cast_count
        # On a claim, people leave once the compound reaches them.
        person["base"] = person["pos"]
        person["plot"] = _plot_index(person["pos"])
        person["lot"] = _lot_index(person["pos"])
        people.append(person)
        _add_solid(Rect2(Vector2(person["pos"]) - Vector2(12.0, 10.0), Vector2(24.0, 12.0)), person["pos"])

## Site index (site_plans index) of the land claim containing p, or -1.
## layout "plot_sites" maps each plot rect to its site; by default plot i is
## site i (the Frontier's four claims).
func _plot_index(p: Vector2) -> int:
    var plots: Array = layout.get("plots", [])
    var ids: Array = layout.get("plot_sites", [])
    for i in range(plots.size()):
        if (plots[i] as Rect2).has_point(p):
            return int(ids[i]) if i < ids.size() else i
    return -1

## Open lot (index into lots) whose land holds p, or -1. Scenery just off
## the edge counts (more along the front, where it would stand over the
## yard), so nothing hangs over a business.
func _lot_index(p: Vector2) -> int:
    for k in range(lots.size()):
        if (lots[k]["rect"] as Rect2).grow_individual(10.0, 10.0, 10.0, 30.0).has_point(p):
            return k
    return -1

## True where a tree would hide a lot's sign: on it, or just in front.
func _by_lot_sign(p: Vector2) -> bool:
    for ld in lots:
        var keep: Rect2 = LotCatalog.sign_keep_out(ld)
        if keep.grow_individual(10.0, 10.0, 10.0, 70.0).has_point(p):
            return true
    return false

## True once a business (or its building site) stands on lot k.
func _lot_cleared(k: int) -> bool:
    return k >= 0 and k < lot_states.size() and String((lot_states[k] as Dictionary).get("biz", "")) != ""

## Collision for scenery: inside a claim or an open lot it only counts until
## built over. ground: the piece's whole footprint, when it is bigger than a point.
func _add_solid(rect: Rect2, base: Vector2, ground: Rect2 = Rect2()) -> void:
    var on_lot := _lot_index(base)
    if on_lot >= 0:
        lot_tree_solids.append({"rect": rect, "lot": on_lot})
        return
    if _plot_index(base) >= 0:
        plot_solids.append({"rect": rect, "base": base, "ground": ground})
    else:
        solids.append(rect)

## True once a site compound reaches any part of area.
func _cleared_area(area: Rect2) -> bool:
    for plan in site_plans:
        if plan is Dictionary and bool((plan as Dictionary).get("claimed", false)) and ((plan as Dictionary)["dev"] as Rect2).grow(10.0).intersects(area):
            return true
    return false

## True once a site compound covers p (scenery there is cleared).
func _cleared(p: Vector2) -> bool:
    for plan in site_plans:
        if plan is Dictionary and bool((plan as Dictionary).get("claimed", false)) and ((plan as Dictionary)["dev"] as Rect2).grow(10.0).has_point(p):
            return true
    return false

func _site_signature(site: Dictionary) -> String:
    var total := 0.0
    var days := 0.0
    var modules: Array = site.get("modules", [])
    for m in modules:
        total += float((m as Dictionary).get("mw", 0.0))
        days += float((m as Dictionary).get("days_left", 0.0))
    return "%s|%d|%.2f|%.3f|%.1f" % [str(site.get("claimed", false)), modules.size(), float(site.get("grid_limit_mw", 0.0)), total, days]

## A third-party facility as a site SiteCampus can lay out: always built,
## every pod finished.
static func facility_site(fi: int) -> Dictionary:
    var f: Dictionary = Corner.FACILITIES[fi]
    var modules: Array = []
    for spec in f["pods"]:
        var o: Dictionary = Sites.option(int(spec[0]), String(spec[1]))
        modules.append({"style": String(spec[1]), "tier": int(spec[0]), "mw": float(o["mw"]), "label": String(o["label"]), "days_left": 0.0})
    return {"claimed": true, "grid_limit_mw": float(f["grid_mw"]), "modules": modules, "permit": "approved"}

## Re-plan any site that changed (bought, finished, demolished, substation
## delivered). Facilities are planned once. Cheap when nothing changed.
func _refresh_site_plans(unstick: bool = false) -> void:
    if world == null:
        return
    var changed := false
    while site_plans.size() < facility_base + facility_ids.size():
        site_plans.append({})
        site_sigs.append("")
    for b in buildings:
        var bd: Dictionary = b
        var kind := String(bd["kind"])
        if kind == "facility":
            var k := facility_ids.find(int(bd["facility_idx"]))
            if k >= 0 and String(site_sigs[facility_base + k]) == "":
                var f: Dictionary = Corner.FACILITIES[int(bd["facility_idx"])]
                var fax: Vector2 = f["axes"]
                site_plans[facility_base + k] = SiteCampus.plan(facility_site(int(bd["facility_idx"])), bd["rect"], fax.x, fax.y, false)
                site_sigs[facility_base + k] = "facility"
                changed = true
            continue
        if kind != "site":
            continue
        var i := int(bd["site_idx"])
        var site: Dictionary = world.call("rgn_site", i)
        var sig := _site_signature(site)
        if String(site_sigs[i]) == sig:
            continue
        site_sigs[i] = sig
        var def: Dictionary = Catalog.site_def(i)
        var axes: Vector2 = def["axes"]
        site_plans[i] = SiteCampus.plan(site, bd["rect"], axes.x, axes.y, String(def.get("id", "")) == "arctic")
        changed = true
    if not changed:
        return
    site_solids.clear()
    for plan in site_plans:
        if plan is Dictionary and (plan as Dictionary).get("claimed", false):
            for r in (plan as Dictionary)["solids"]:
                site_solids.append(r)
    _rebuild_site_workers()
    if unstick and _blocked(rep_pos):
        _unstick()

## A few site workers pace the service lanes: more on bigger sites.
func _rebuild_site_workers() -> void:
    var kept: Array = []
    for w in walkers:
        if not (w as Dictionary).has("site"):
            kept.append(w)
    walkers = kept
    if cast_texture == null:
        return
    var cast_count := maxi(1, Variants.cast_size())
    for i in range(site_plans.size()):
        var plan: Dictionary = site_plans[i]
        if not bool(plan.get("claimed", false)) or float(plan.get("total_mw", 0.0)) <= 0.0:
            continue
        var paths: Array = SiteCampus.worker_paths(plan)
        if paths.is_empty():
            continue
        var count := clampi(1 + int(log(float(plan["total_mw"]) + 1.0) / log(10.0) * 2.0), 1, 9)
        for k in range(count):
            var path: Array = paths[k % paths.size()]
            var h := Scenery._hash(i, k, 91)
            var a: Vector2 = path[0]
            var b: Vector2 = path[1]
            walkers.append({"a": a, "b": b, "pos": a.lerp(b, float(h % 100) / 100.0), "to_b": h % 2 == 0,
                "speed": 46.0 + float(h % 18), "person": (h / 13) % cast_count, "phase": 0.0,
                "facing": "right", "moving": true, "pause": 0.0, "site": i})

## If a new building lands on the player, step to the nearest free spot.
func _unstick() -> void:
    for radius in range(16, 640, 16):
        for k in range(16):
            var a := TAU * float(k) / 16.0
            var p := rep_pos + Vector2(cos(a), sin(a)) * float(radius)
            if world_is_walkable(p):
                rep_pos = p
                return

func _update_walkers(delta: float) -> void:
    for w in walkers:
        if float(w["pause"]) > 0.0:
            w["pause"] = float(w["pause"]) - delta
            w["moving"] = false
            w["phase"] = 0.0
            continue
        var target: Vector2 = w["b"] if bool(w["to_b"]) else w["a"]
        var pos: Vector2 = w["pos"]
        var step := minf(float(w["speed"]) * delta, pos.distance_to(target))
        var motion := (target - pos).normalized() * step
        w["pos"] = pos + motion
        w["moving"] = motion.length() > 0.05
        if bool(w["moving"]):
            w["facing"] = PlayerWalker.facing_for(motion, String(w["facing"]))
            w["phase"] = fposmod(float(w["phase"]) + motion.length() * TAU / PlayerWalker.STRIDE_DISTANCE, TAU)
        else:
            w["phase"] = 0.0
        if (w["pos"] as Vector2).distance_to(target) < 0.5:
            w["to_b"] = not bool(w["to_b"])
            w["pause"] = 0.8 + fmod(float(w["speed"]) * 0.37, 2.2)

## Lay a lot out again when what stands on it changed: bought, a build
## started or moved on, opened, demolished or sold.
func _refresh_lots() -> void:
    if world == null or lots.is_empty() or not world.has_method("rgn_lot_state"):
        return
    while lot_states.size() < lots.size():
        lot_states.append({})
        lot_sigs.append("")
    var changed := false
    for k in range(lots.size()):
        var s: Dictionary = world.call("rgn_lot_state", String(lots[k]["id"]))
        var sig := "%s|%s|%.2f|%d" % [str(s["owned"]), String(s["biz"]), snappedf(float(s["progress"]), 0.02), int(s.get("level", 0))]
        if sig != String(lot_sigs[k]):
            lot_sigs[k] = sig
            lot_states[k] = s
            changed = true
    if not changed:
        return
    lot_props.clear()
    lot_ground.clear()
    lot_solids.clear()
    var company := String(world.call("_rgn_company"))
    for k in range(lots.size()):
        var s: Dictionary = lot_states[k]
        if String(s.get("biz", "")) == "":
            continue
        var comp := LotCatalog.compose(lots[k], String(s["biz"]), company, 1.0 if float(s.get("days_left", 0.0)) <= 0.0 else float(s["progress"]), int(s.get("level", 1)))
        lot_ground.append_array(comp["ground"])
        for raw in comp["decor"]:
            var d: Dictionary = (raw as Dictionary).duplicate()
            d["base"] = d["pos"]
            d["on_lot"] = k
            var fp := _decor_footprint(d)
            if fp.is_empty():
                continue
            d["vis"] = fp["vis"]
            d["shadow"] = fp["shadow"]
            d["sort"] = fp["sort"]
            for sr in fp["solids"]:
                lot_solids.append(sr)
            lot_props.append(d)
    if _blocked(rep_pos):
        _unstick()

## Footprint of any scenery piece, from whichever set draws it.
func _decor_footprint(d: Dictionary) -> Dictionary:
    var kind := String(d["kind"])
    if LotScenery.KINDS.has(kind):
        return LotScenery.footprint(d)
    if HubScenery.KINDS.has(kind):
        return HubScenery.footprint(d)
    if PortScenery.KINDS.has(kind):
        return PortScenery.footprint(d)
    if GridScenery.KINDS.has(kind):
        return GridScenery.footprint(d)
    if RidgeScenery.KINDS.has(kind):
        return RidgeScenery.footprint(d)
    if CityScenery.KINDS.has(kind):
        return CityScenery.footprint(d)
    if FrontierScenery.KINDS.has(kind):
        return FrontierScenery.footprint(d)
    return {}

## The Supply Port's cargo. Lay it out again when an order changes (a new
## order or a turn passed), work out where every box is this frame, and tell
## the world about each of your boxes a crane has just set down on the quay.
func _update_port() -> void:
    if region_id != Catalog.EAST or world == null or not world.has_method("rgn_port_manifest"):
        return
    var manifest: Array = world.call("rgn_port_manifest")
    var sig := ""
    for m in manifest:
        var e: Dictionary = m
        sig += "%d:%d:%s:%.3f|" % [int(e["id"]), int(e["boxes"]), str(e["berthed"]), float(e["days_left"])]
    var now := float(Time.get_ticks_msec()) / 1000.0
    if port_plan.is_empty() or sig != port_sig:
        port_sig = sig
        port_t0 = now
        port_reported.clear()
        var crane_bases: Array = []
        var holds: Array = []
        var ship := Rect2()
        for p in props:
            match String(p["kind"]):
                "crane":
                    crane_bases.append(p["base"])
                "ship":
                    ship = p["rect"]
                "hold":
                    holds.append(p["base"])
        if ship.size.x <= 0.0:
            return
        port_plan = PortCargo.plan(ship, crane_bases, manifest, world.call("rgn_port_company"), holds)
    var tv := now - port_t0
    port_state = PortCargo.frame(port_plan, tv, now)
    port_state["t"] = now
    var plan_cranes: Array = port_plan["cranes"]
    for k in range(plan_cranes.size()):
        var landed := PortCargo.landed_by(plan_cranes[k], tv)
        var pile: Array = (port_state["cranes"][k] as Dictionary)["pile"]
        for m in range(mini(landed, pile.size())):
            var key := "%d:%d" % [k, m]
            if port_reported.has(key):
                continue
            port_reported[key] = true
            var box: Dictionary = pile[m]
            if bool(box.get("yours", false)):
                world.call("rgn_port_land", int(box["order"]))

# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------

func _style(bg: Color, border: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(2)
    s.set_corner_radius_all(8)
    return s

func _button(text: String, size_value: Vector2) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = size_value
    b.size = size_value
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 11)
    return b

func _build_ui() -> void:
    var region: Dictionary = Catalog.region(region_id)
    var accent: Color = region["accent"]
    ui = CanvasLayer.new()
    ui.layer = 10
    add_child(ui)

    var bar := Panel.new()
    bar.position = Vector2(12.0, 10.0)
    bar.size = Vector2(1416.0, 64.0)
    bar.add_theme_stylebox_override("panel", _style(Color("071018e6"), accent.darkened(0.3)))
    bar.set_meta("wide_layout", "stretch")
    ui.add_child(bar)
    var title := Label.new()
    title.position = Vector2(14.0, 4.0)
    title.size = Vector2(700.0, 26.0)
    title.text = "%s  //  %s" % [String(region["name"]), String(region["subtitle"])]
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", accent)
    bar.add_child(title)
    top_label = Label.new()
    top_label.position = Vector2(14.0, 32.0)
    top_label.size = Vector2(980.0, 24.0)
    top_label.add_theme_font_size_override("font_size", 12)
    top_label.add_theme_color_override("font_color", Color("dffaff"))
    bar.add_child(top_label)
    length_button = _button("TURN", Vector2(170.0, 44.0))
    length_button.position = Vector2(1040.0, 10.0)
    length_button.pressed.connect(_on_cycle_length)
    bar.add_child(length_button)
    length_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    turn_button = _button("END TURN", Vector2(190.0, 44.0))
    turn_button.position = Vector2(1216.0, 10.0)
    turn_button.pressed.connect(_on_end_turn)
    bar.add_child(turn_button)
    turn_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)

    prompt_label = Label.new()
    prompt_label.set_meta("wide_layout", "left")
    prompt_label.position = Vector2(12.0, 80.0)
    prompt_label.add_theme_font_size_override("font_size", 13)
    prompt_label.add_theme_color_override("font_color", Color("ffffff"))
    # A dark strip behind the hint, so it reads over grass, roads and signs.
    var hint_back := StyleBoxFlat.new()
    hint_back.bg_color = Color(0.0, 0.0, 0.0, 0.9)
    hint_back.set_corner_radius_all(4)
    hint_back.content_margin_left = 8.0
    hint_back.content_margin_right = 8.0
    prompt_label.add_theme_stylebox_override("normal", hint_back)
    ui.add_child(prompt_label)

    panel = Panel.new()
    panel.position = Vector2(40.0, 560.0)
    panel.size = Vector2(1360.0, 330.0)
    panel.add_theme_stylebox_override("panel", _style(Color("071018f2"), accent))
    panel.visible = false
    ui.add_child(panel)
    panel_title = Label.new()
    panel_title.position = Vector2(18.0, 10.0)
    panel_title.size = Vector2(1200.0, 28.0)
    panel_title.add_theme_font_size_override("font_size", 18)
    panel_title.add_theme_color_override("font_color", accent)
    panel.add_child(panel_title)
    var close := _button("CLOSE  [Esc]", Vector2(120.0, 30.0))
    close.position = Vector2(1226.0, 10.0)
    close.pressed.connect(_close_panel)
    panel.add_child(close)
    panel_body = Label.new()
    panel_body.position = Vector2(18.0, 42.0)
    panel_body.size = Vector2(1324.0, 86.0)
    panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    panel_body.add_theme_font_size_override("font_size", 12)
    panel_body.add_theme_color_override("font_color", Color("dffaff"))
    panel.add_child(panel_body)
    panel_grid = GridContainer.new()
    panel_grid.position = Vector2(18.0, 132.0)
    panel_grid.columns = 5
    panel_grid.add_theme_constant_override("h_separation", 8)
    panel_grid.add_theme_constant_override("v_separation", 6)
    panel.add_child(panel_grid)
    panel_msg = Label.new()
    panel_msg.position = Vector2(18.0, 290.0)
    panel_msg.size = Vector2(1324.0, 36.0)
    panel_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    panel_msg.add_theme_font_size_override("font_size", 12)
    panel_msg.add_theme_color_override("font_color", Color("ffcf72"))
    panel.add_child(panel_msg)

    minimap = MapWidget.new()
    minimap.set("compact", true)
    minimap.set("world", world)
    minimap.set("current_region", region_id)
    minimap.position = Vector2(1260.0, 84.0)
    minimap.size = Vector2(168.0, 84.0)
    minimap.tooltip_text = "G: world map"
    minimap.connect("open_requested", _toggle_world_map)
    ui.add_child(minimap)
    var camera_bar := CameraBar.new()
    camera_bar.position = minimap.position + Vector2(0.0, minimap.size.y + 4.0)
    camera_bar.zoom_in_pressed.connect(zoom_in)
    camera_bar.zoom_out_pressed.connect(zoom_out)
    ui.add_child(camera_bar)

    codex = CodexCard.new()
    codex.name = "CodexCard"
    codex.visible = false
    codex.set_meta("wide_layout", "free")
    ui.add_child(codex)

    world_map = MapWidget.new()
    world_map.set("compact", false)
    world_map.set("world", world)
    world_map.set("current_region", region_id)
    world_map.position = Vector2(120.0, 90.0)
    world_map.size = Vector2(1200.0, 700.0)
    world_map.visible = false
    world_map.connect("travel_requested", travel_to)
    ui.add_child(world_map)

func _refresh_hud() -> void:
    if world == null:
        top_label.text = "No live company world attached."
        return
    top_label.text = String(world.call("rgn_company_line"))
    length_button.text = "TURN: %s\n[click to change]" % String(world.call("turn_length_name"))
    var pending := bool(world.get("live_quarter_confirmation_pending"))
    turn_button.text = "CONFIRM TURN" if pending else "END TURN"
    if bool(world.get("campaign_complete")):
        turn_button.text = "CAMPAIGN COMPLETE"
        turn_button.disabled = true

func _on_cycle_length() -> void:
    if world == null:
        return
    _show_msg(String(world.call("rgn_cycle_turn_length")))
    _refresh_hud()

func _on_end_turn() -> void:
    if world == null:
        return
    var text := String(world.call("rgn_region_end_turn"))
    _refresh_hud()
    if open_building.is_empty():
        _open_info("TURN", text)
    else:
        _reopen()
        _show_msg(text)

func _show_msg(text: String) -> void:
    panel_msg.text = text
    if not panel.visible:
        _open_info("NEWS", text)

func _open_info(title_text: String, body_text: String) -> void:
    open_building = {}
    panel_title.text = title_text
    panel_body.text = body_text
    panel_msg.text = ""
    _set_actions([])
    panel.visible = true

func _close_panel() -> void:
    panel.visible = false
    open_building = {}

func _toggle_world_map() -> void:
    world_map.visible = not world_map.visible

func _set_actions(actions: Array) -> void:
    # A panel with no buttons uses the room for text (the title registry).
    panel_body.size.y = 86.0 if not actions.is_empty() else 236.0
    for child in panel_grid.get_children():
        child.queue_free()
    for a in actions:
        var action: Dictionary = a
        var b := _button(String(action["label"]), Vector2(258.0, 44.0))
        b.disabled = bool(action.get("disabled", false))
        b.pressed.connect(_run_action.bind(action["call"]))
        panel_grid.add_child(b)

func _run_action(callback: Callable) -> void:
    var result: Variant = callback.call()
    _refresh_hud()
    _reopen()
    if result is String:
        panel_msg.text = String(result)

func _reopen() -> void:
    if not open_building.is_empty():
        var keep := panel_msg.text
        _open(open_building)
        panel_msg.text = keep

# ---------------------------------------------------------------------------
# Building panels
# ---------------------------------------------------------------------------

func _w(method: String, args: Array = []) -> Variant:
    return world.callv(method, args)

func _wa(method: String, args: Array = []) -> Callable:
    # v0.232 Whatever it buys also says what it did for the company's ratings.
    return func() -> String: return String(world.call("impact_run", method, args))

func _world_action(method: String, args: Array = []) -> Callable:
    return func() -> String: return String(world.call("rgn_run_world_action", method, args))

func _building_name(b: Dictionary) -> String:
    if String(b.get("kind", "")) == "partner" and world != null:
        var info: Dictionary = _w("rgn_partner_info", [int(b["partner_idx"])])
        return String(info.get("name", "PARTNER")).to_upper()
    if String(b.get("kind", "")) == "site":
        return String(Catalog.site_def(int(b["site_idx"]))["name"])
    if String(b.get("kind", "")) == "facility":
        return String(Corner.FACILITIES[int(b["facility_idx"])]["name"])
    return String(b.get("name", "BUILDING"))

func _open(b: Dictionary) -> void:
    if world == null:
        return
    open_building = b
    panel.visible = true
    panel_title.text = _building_name(b)
    panel_msg.text = ""
    var money := func(v: float) -> String: return String(world.call("_rgn_money", v))
    var actions: Array = []
    match String(b["kind"]):
        "partner":
            var idx := int(b["partner_idx"])
            var p: Dictionary = _w("rgn_partner_info", [idx])
            panel_title.text = "%s  //  %s" % [String(p["name"]), String(p["sector"])]
            panel_body.text = "%s\nPrice at list (reputation-adjusted): %s  •  Status: %s\nWant a better price? Their representative also walks HQ City and will negotiate terms face to face." % [String(p["boost"]), money.call(float(p["price"])), "SIGNED" if bool(p["signed"]) else "AVAILABLE"]
            if not bool(p["signed"]):
                actions.append({"label": "SIGN AT LIST PRICE", "call": _world_action("_sign_partner", [idx])})
        "lender":
            panel_body.text = "Lenders' Row: banks compare your assets, reputation and the Fed rate. Bigger, steadier companies unlock bigger and cheaper loans."
            actions.append({"label": "TAKE LOAN", "call": _world_action("_take_loan")})
            actions.append({"label": "REPAY DEBT", "call": _world_action("_repay_debt")})
        "chips":
            panel_body.text = "Silicon Campus: fund chip programs (wafer deal, co-designed silicon, captive manufacturing). Each level cuts machine prices."
            actions.append({"label": "FUND NEXT CHIP LEVEL", "call": _world_action("_upgrade_chips")})
        "cooling_rnd", "cooling_dealer":
            panel_body.text = "Cooling: better cooling raises uptime and unlocks hydro-class miners. Halls and snow sites already cool better than containers in hot plains."
            actions.append({"label": "UPGRADE COOLING", "call": _world_action("_upgrade_cooling")})
        "asic_market":
            var m: Dictionary = _w("rgn_machine_info")
            var model_note := ""
            if m.has("jth"):
                var payback := "unprofitable now" if float(m["payback_days"]) < 0.0 else "payback %d days" % int(float(m["payback_days"]))
                model_note = "MODEL %d/%d: %s%s • %s cooled • %.0f TH/s • %.2f kW • %.1f J/TH (frontier %.1f) • %s each\nNow $%.2f/day per machine, %s • after next halving $%.2f/day.\n" % [int(m["model_idx"]) + 1, int(m["model_count"]), String(m["name"]), " (projected)" if bool(m["projected"]) else "", String(m["cooling"]), float(m["th"]), float(m["kw"]), float(m["jth"]), float(m["frontier_jth"]), money.call(float(m["unit_price"])), float(m["profit_day"]), payback, float(m["profit_after_cut"])]
                actions.append({"label": "◀ PREV MODEL", "call": _wa("rgn_asic_cycle", [-1])})
                actions.append({"label": "NEXT MODEL ▶", "call": _wa("rgn_asic_cycle", [1])})
            var platform_text := "Platform: %s • %.0f TH/s • %.2f kW • %s each.\nFleet %s / %s slots • room for %s more (limited by slots and energized MW).\nBUY installs today. BY SEA is 12%% cheaper: the miners come off the factory in 40 ft containers (400 a box) on the HASH TRADER, sit at this port's quay for the last 20 days and are installed after 45." % [String(m["name"]), float(m["th"]), float(m["kw"]), money.call(float(m["unit_price"])), str(int(m["fleet"])), str(int(m["slots"])), str(int(m["room"]))]
            if model_note != "":
                platform_text = platform_text.substr(platform_text.find("\n") + 1)
            panel_body.text = model_note + platform_text
            for n in [10, 100, 1000, 10000, 100000]:
                actions.append({"label": "BUY %s" % _group(n), "call": _wa("rgn_buy_miners", [n])})
            actions.append({"label": "FILL ALL ROOM", "call": _wa("rgn_fill_miners")})
            if not bool(m["top"]):
                actions.append({"label": "UNLOCK NEXT PLATFORM", "call": _world_action("_upgrade_machine_tier")})
            if world.has_method("rgn_asic_lots_info"):
                for row in _w("rgn_asic_lots_info"):
                    var lot: Dictionary = row
                    actions.append({"label": "PLACE %s\n%s" % [String(lot["name"]), String(lot["site_name"]).left(26)], "call": _wa("rgn_asic_place_cycle", [String(lot["id"])])})
            if world.has_method("rgn_order_sea_miners"):
                for n2 in [1000, 10000, 100000]:
                    var boxes := int(ceil(float(n2) / 400.0))
                    actions.append({"label": "SHIP %s BY SEA\n%d box%s • 45 days" % [_group(n2), boxes, "" if boxes == 1 else "es"], "call": _wa("rgn_order_sea_miners", [n2])})
        "used_auction":
            panel_body.text = "Used miner auction: the model picked at the ASIC Market, 35% off. Shipped in 30 days; about 5% arrive dead."
            for n in [100, 1000, 10000]:
                actions.append({"label": "BID ON %s USED" % _group(n), "call": _wa("rgn_order_used_miners", [n])})
            if world.has_method("rgn_asic_lots_info"):
                var sale_lines: Array = []
                for row in _w("rgn_asic_lots_info"):
                    var lot: Dictionary = row
                    var q: Dictionary = lot["sale"]
                    if q.is_empty() or int(q["count"]) <= 0:
                        continue
                    sale_lines.append("%s × %s: %s each from %s" % [_group(int(lot["count"])), String(lot["name"]), money.call(float(q["unit"])), String(q["buyer"])])
                    var half := maxi(1, int(lot["count"]) / 2)
                    actions.append({"label": "SELL %s %s" % [_group(half), String(lot["name"])], "call": _wa("rgn_asic_sell", [String(lot["id"]), half])})
                    actions.append({"label": "SELL ALL %s" % String(lot["name"]), "call": _wa("rgn_asic_sell", [String(lot["id"]), int(lot["count"])])})
                if not sale_lines.is_empty():
                    panel_body.text += "\nSELL: rivals buy machines their strategy would buy (weak companies take cheap air, strong ones only efficient); otherwise a broker pays half. Prices run +20% before a halving, -30% after.\n" + "\n".join(sale_lines)
        "transformer_yard":
            panel_body.text = "Transformer yard: big power transformers have long lead times. A site can only build up to its grid limit; order the next substation early."
            for i in range(Catalog.site_count()):
                var site: Dictionary = _w("rgn_site", [i])
                if bool(site["claimed"]):
                    var sname := String(Catalog.site_def(i)["name"])
                    var step: Dictionary = Sites.next_grid_step(float(site["grid_limit_mw"]))
                    var label := "%s: AT 10 GW" % sname if step.is_empty() else "%s TO %s" % [sname, Sites.format_mw(float(step["limit_mw"]))]
                    actions.append({"label": label, "call": _wa("rgn_order_grid", [i]), "disabled": step.is_empty()})
            if actions.is_empty():
                panel_body.text += "\nClaim a site on the Frontier (west) or buy a parcel in Sage Flats first."
        "scrap":
            panel_body.text = "Scrap & recycler: your least efficient miners go first, for 10% of their used-market value, to free slots and power."
            for n in [10, 100, 1000]:
                actions.append({"label": "SCRAP %s" % _group(n), "call": _wa("rgn_scrap_miners", [n])})
        "dock":
            var lines: Array = []
            if world.has_method("rgn_port_manifest_lines"):
                lines.append_array(world.call("rgn_port_manifest_lines"))
            for o in world.get("rgn_orders"):
                var order: Dictionary = o
                if String(order.get("kind", "")) in ["used_miners", "sea_miners"]:
                    continue
                lines.append("%s - %d days" % [String(order.get("label", "")), int(ceil(float(order.get("days_left", 0.0))))])
            panel_body.text = "Container dock: everything on its way. Your containers are company orange with your name on them; the cranes lift them off the HASH TRADER and stack them on the quay, then they wait in the customs hold until delivery. Hover any box for its number and contents.\n" + ("\n".join(PackedStringArray(lines)) if not lines.is_empty() else "Nothing on order. Ship miners by sea at the ASIC market, or bid on a used lot at the auction.")
        "grid_operator":
            var dr := bool(world.get("rgn_dr_enrolled"))
            panel_body.text = "Grid operator: enroll in demand response and get paid to switch off during heat waves and grid emergencies. Status: %s." % ("ENROLLED" if dr else "not enrolled")
            actions.append({"label": "LEAVE PROGRAM" if dr else "ENROLL IN DEMAND RESPONSE", "call": _wa("rgn_toggle_dr")})
        "contract_desk":
            var fixed := float(world.get("rgn_fixed_price"))
            panel_body.text = "Power contract desk: lock a fixed price (longer = cheaper) or stay on market power.\nCurrent: %s." % (("FIXED $%.4f/kWh" % fixed) if fixed > 0.0 else "market power")
            for y in [1, 3, 5, 10]:
                actions.append({"label": "FIX PRICE %d YR" % y, "call": _wa("rgn_sign_fixed", [y]), "disabled": fixed > 0.0})
            actions.append({"label": "BREAK CONTRACT", "call": _wa("rgn_release_contract"), "disabled": fixed <= 0.0})
            # v0.217 The hashprice desk trades here too.
            panel_body.text += "\nHASHPRICE DESK: sell your hashrate forward (swaps) or buy a floor under it (puts). Also K anywhere."
            actions.append({"label": "HASHPRICE DESK\nswaps and floors", "call": func() -> String:
                open_ops_desk("market")
                return ""})
        "permits":
            panel_body.text = "Permits office: any single module of 100 MW or more needs a large-load permit for its site. Reputation improves approval odds."
            for i in range(Catalog.site_count()):
                var site2: Dictionary = _w("rgn_site", [i])
                if bool(site2["claimed"]):
                    actions.append({"label": "%s: %s" % [String(Catalog.site_def(i)["name"]), String(site2.get("permit", "none")).to_upper()], "call": _wa("rgn_order_permit", [i])})
            if actions.is_empty():
                panel_body.text += "\nClaim a site on the Frontier (west) or buy a parcel in Sage Flats first."
        "county":
            panel_body.text = "County hall: neighbours care about noise, water and jobs. A community fund raises your company reputation (better permits, partners and loans)."
            actions.append({"label": "COMMUNITY FUND", "call": _wa("rgn_community_fund")})
        "site":
            _open_site(int(b["site_idx"]), actions, money)
        "lot":
            _open_lot(int(b["lot_idx"]), actions, money)
        "landmark":
            _open_landmark(int(b["landmark_idx"]), actions, money)
        "facility":
            _open_facility(int(b["facility_idx"]), actions, money)
        "land_office":
            var ids: Array = Catalog.sites_in(region_id)
            panel_body.text = "Land market today: %s per %s (it moves with the economy; each parcel prices at its own multiple). BUY = freehold, the land is yours. LEASE = a small signing fee and yearly ground rent; the owner keeps the land and you can buy it out later. Sell any site here or from its own panel." % [money.call(Units.per_land(float(world.get("land_price_per_acre")))), Units.land_unit()]
            for i in ids:
                var sname := String(Catalog.site_def(i)["name"])
                var site: Dictionary = _w("rgn_site", [i])
                if bool(site["claimed"]):
                    var sale: Dictionary = _w("rgn_sale_quote", [i])
                    actions.append({"label": "SELL %s\n%s" % [sname, money.call(float(sale["value"]))], "call": _wa("rgn_sell_site", [i])})
                    if String(site.get("land", "own")) == "lease":
                        actions.append({"label": "BUY OUT %s LAND\n%s" % [sname, money.call(float(_w("rgn_land_value", [i])))], "call": _wa("rgn_buy_land", [i])})
                else:
                    var lq: Dictionary = _w("rgn_lease_quote", [i])
                    actions.append({"label": "BUY %s\n%s" % [sname, money.call(float(_w("rgn_claim_cost", [i])))], "call": _wa("rgn_claim_site", [i])})
                    actions.append({"label": "LEASE %s\n%s + %s/yr" % [sname, money.call(float(lq["fee"])), money.call(float(lq["rent"]))], "call": _wa("rgn_lease_site", [i])})
        "registry":
            panel_body.text = "PUBLIC RECORD — who owns the land, the pods and the machines on every site you hold or use:\n" + String(_w("rgn_registry_text"))
        "tech_hub":
            var hub_lines: Array = []
            for ti in range(Corner.TECH_PARTNERS.size()):
                var tp: Dictionary = _w("rgn_tech_info", [ti])
                if String(tp["hub"]) != region_id:
                    continue
                hub_lines.append("%s (%s): %s" % [String(tp["name"]), String(tp["sector"]), String(tp["boost"])])
                actions.append({"label": "%s\n%s" % [String(tp["name"]).to_upper(), "SIGNED" if bool(tp["signed"]) else money.call(float(tp["price"]))],
                    "call": _wa("rgn_sign_tech", [ti]), "disabled": bool(tp["signed"])})
            panel_body.text = "Technology partnerships. Each one is a one-off fee for a lasting perk:\n" + "\n".join(PackedStringArray(hub_lines))
            panel_body.size.y = 120.0
        "tech":
            var tp2: Dictionary = _w("rgn_tech_info", [int(b["tech_idx"])])
            panel_title.text = "%s  //  %s" % [String(tp2["name"]).to_upper(), String(tp2["sector"])]
            panel_body.text = "%s\nPartnership fee: %s  •  Status: %s" % [String(tp2["boost"]), money.call(float(tp2["price"])), "SIGNED" if bool(tp2["signed"]) else "AVAILABLE"]
            if not bool(tp2["signed"]):
                actions.append({"label": "SIGN PARTNERSHIP\n%s" % money.call(float(tp2["price"])), "call": _wa("rgn_sign_tech", [int(b["tech_idx"])])})
        "hosting_exchange":
            panel_body.text = "HOSTING: a host runs your miners for one all-in price per kWh (power included); you pay an install fee. A RENTED POD: rent per MW a month, you run your own miners and pay power at that site's price. Either way you buy (Supply Port) or lease (Equipment Finance) the miners."
            for fi in facility_ids:
                var f: Dictionary = Corner.FACILITIES[fi]
                for j in range((f["pods"] as Array).size()):
                    var pod: Dictionary = _w("rgn_facility_pod", [fi, j])
                    if bool(pod["open"]) and actions.size() < 10:
                        actions.append(_pod_action(fi, j, pod, money))
            var deals: Array = world.get("rgn_deals")
            for k in range(mini(deals.size(), 5)):
                var d: Dictionary = deals[k]
                var df: Dictionary = Corner.FACILITIES[Corner.facility_index(String(d["facility"]))]
                actions.append({"label": "END %s\n%s at %s" % ["HOSTING" if String(d["kind"]) == "hosted" else "POD RENTAL", Sites.format_mw(float(d["mw"])), String(df["name"])], "call": _wa("rgn_end_deal", [k])})
        "tenant_desk":
            panel_body.text = "Put your own pods to work for others. LEASE OUT: a tenant rents the pod for %s per MW a month, brings its own miners and pays its own power. HOST CLIENTS: you run a client's miners and they pay you $%.3f/kWh all-in while you pay the grid. RECALL takes a pod back. Your miners must fit in what is left." % [
                money.call(float(_w("rgn_pod_rent_rate"))), float(_w("rgn_host_rate"))]
            for i in range(Catalog.site_count()):
                var site3: Dictionary = _w("rgn_site", [i])
                if not bool(site3["claimed"]) or (site3["modules"] as Array).is_empty() or actions.size() >= 15:
                    continue
                var sn := String(Catalog.site_def(i)["name"])
                var u: Dictionary = _w("rgn_site_uses", [i])
                actions.append({"label": "LEASE OUT POD\n%s (%d yours)" % [sn, int(u["self"])], "call": _wa("rgn_lease_out_pod", [i]), "disabled": int(u["self"]) <= 0})
                actions.append({"label": "HOST CLIENTS\n%s" % sn, "call": _wa("rgn_host_clients", [i]), "disabled": int(u["self"]) <= 0})
                actions.append({"label": "RECALL A POD\n%s (%d out)" % [sn, int(u["lease_out"]) + int(u["host_out"])], "call": _wa("rgn_recall_pod", [i]),
                    "disabled": int(u["lease_out"]) + int(u["host_out"]) <= 0})
            if actions.is_empty():
                panel_body.text += "\nYou have no finished pods yet. Build some on your sites first."
        "equipment_finance":
            var leased := int(world.get("rgn_leased_miners"))
            panel_body.text = "%s leases miners instead of selling them: no purchase price, %s per miner a month (about 34%% of the price a year). They count in your fleet but stay the lender's property: return them any time; they cannot be scrapped.\nYou lease %s miners now (%s a month)." % [
                String(_w("rgn_miner_lessor")), money.call(float(_w("rgn_miner_lease_payment"))), _group(leased), money.call(float(_w("rgn_miner_lease_payment")) * float(leased))]
            for n in [100, 1000, 10000]:
                actions.append({"label": "LEASE %s MINERS" % _group(n), "call": _wa("rgn_lease_miners", [n])})
            actions.append({"label": "LEASE TO FILL ROOM", "call": _wa("rgn_lease_miners", [int(_w("rgn_miner_room"))])})
            for n2 in [1000, 1000000000]:
                actions.append({"label": "RETURN %s" % ("ALL" if n2 > 100000 else _group(n2)), "call": _wa("rgn_return_leased", [n2]), "disabled": leased <= 0})
        # Westlands buildings: the places the game's desks live.
        "stock_exchange":
            panel_body.text = "Westgate Stock Exchange: take your company public, buy and sell shares in rivals, and spin off subsidiaries. Also O anywhere."
            actions.append({"label": "YOUR STOCK", "call": _desk(open_stock_desk, ["stock"])})
            actions.append({"label": "THE MARKET", "call": _desk(open_stock_desk, ["market"])})
            actions.append({"label": "SUBSIDIARIES", "call": _desk(open_stock_desk, ["subs"])})
        "newsroom":
            panel_body.text = "HASHWIRE: the mining news network. Read the headlines, change your brand and logo, or rename the company. Also I anywhere."
            actions.append({"label": "HEADLINES", "call": _desk(open_news_desk, ["news"])})
            actions.append({"label": "BRAND & LOGO", "call": _desk(open_news_desk, ["brand"])})
            actions.append({"label": "COMPANY NAME", "call": _desk(open_news_desk, ["name"])})
        "pool_hq":
            panel_body.text = "Mining Pool HQ: choose the pool your hashrate mines with, or found your own pool and run it. Also F8 at HQ City."
            actions.append({"label": "CHOOSE A POOL", "call": _desk(open_pool_desk, ["market"])})
            actions.append({"label": "YOUR OWN POOL", "call": _desk(open_pool_desk, ["pool"])})
            actions.append({"label": "HOW POOLS WORK", "call": _desk(open_pool_desk, ["how"])})
        "league":
            panel_body.text = "League Tower: every mining company ranked on hashrate, cash, value and debt. Also L anywhere."
            actions.append({"label": "LEAGUE TABLE", "call": _desk(open_leaderboard, [])})
            actions.append({"label": "YOUR CAREER", "call": _desk(open_career_desk, ["score"])})
        "dealer":
            panel_body.text = "Motor Row: cars and bikes to get around faster, and work trucks and vans for service runs. Also V anywhere."
            actions.append({"label": "SHOWROOM", "call": _desk(open_vehicle_shop, [])})
        "parts":
            panel_body.text = "Parts Depot: every part, rack, cooler and spare in the catalog, delivered or loaded for a run. Also B anywhere."
            actions.append({"label": "PARTS CATALOG", "call": _desk(open_shop_catalog, [])})
        "service_depot":
            panel_body.text = "Field Service Depot: send crews and trucks out to fix and refit your sites. Also J anywhere."
            actions.append({"label": "SERVICE RUNS", "call": _desk(open_ops_desk, ["service"])})
            actions.append({"label": "HASHPRICE MARKET", "call": _desk(open_ops_desk, ["market"])})
        "research":
            panel_body.text = "Research Institute: your company's ratings, the research program and the scouting book on rival founders. Also C anywhere."
            actions.append({"label": "RESEARCH PROGRAM", "call": _desk(open_impact_desk, ["research"])})
            actions.append({"label": "COMPANY RATINGS", "call": _desk(open_impact_desk, ["ratings"])})
            actions.append({"label": "SCOUTING REPORTS", "call": _desk(open_impact_desk, ["people"])})
        "talent":
            panel_body.text = "Staff & Careers: hire an operations manager, set the rules they follow and read their reports. Also F10 at HQ City."
            actions.append({"label": "YOUR MANAGER", "call": _desk(open_om_desk, ["manager"])})
            actions.append({"label": "MANAGER RULES", "call": _desk(open_om_desk, ["rules"])})
            actions.append({"label": "MILESTONES", "call": _desk(open_career_desk, ["milestones"])})
        "talent_center":
            var region_id := String(b.get("metro", ""))
            var t: Dictionary = _w("metro_talent_info", [region_id]) if world.has_method("metro_talent_info") else {}
            if not t.is_empty():
                var fair := "ready now" if float(t["wait_days"]) <= 0.0 else "next in %d days" % int(ceil(float(t["wait_days"])))
                panel_body.text = "%s: %s\nLocal fields: %s. Every new year the class graduates into free agency; each partner you sign here trains them better (%d/%d signed).\nJob fair: %d graduates join the market for %s (%s). %d local free agents now." % [
                    String(t["school"]), String(t["pitch"]), ", ".join(t["specialty_names"]), int(t["signed"]), int(t["partners"]),
                    int(t["size"]), money.call(float(t["cost"])), fair, int(t["local"])]
                actions.append({"label": "HOLD A JOB FAIR", "call": _wa("metro_job_fair", [region_id])})
            actions.append({"label": "FREE AGENTS", "call": _desk(open_franchise_desk, ["free_agency"])})
            actions.append({"label": "YOUR ROSTER", "call": _desk(open_franchise_desk, ["roster"])})
        "chip_lab":
            panel_body.text = "Polytech Chip Lab: design your own mining ASIC, build machines around it and sell them. Also F9 at HQ City."
            actions.append({"label": "DESIGN A CHIP", "call": _desk(open_chip_lab, ["design"])})
            actions.append({"label": "PRODUCTION", "call": _desk(open_chip_lab, ["production"])})
    # v0.217 Service runs: load parts or miners at a store, unload at a site.
    if world.has_method("runs_actions"):
        var run_kind := String(b["kind"])
        var run_site := int(b.get("site_idx", -1)) if run_kind == "site" else -1
        var extra: Array = []
        for raw in world.call("runs_actions", run_kind, run_site):
            var ra: Dictionary = raw
            extra.append({"label": String(ra["label"]), "call": _wa(String(ra["method"]), ra["args"])})
        if not extra.is_empty():
            actions = extra + actions
    _set_actions(actions)
    if world.has_method("runs_place_note") and panel_msg.text == "":
        panel_msg.text = String(world.call("runs_place_note", String(b["kind"]), int(b.get("site_idx", -1)) if String(b["kind"]) == "site" else -1))
    # More room for the words where there are only a few buttons.
    if String(b["kind"]) in ["tech_hub", "landmark"] or (String(b["kind"]) == "lot" and actions.size() <= 5):
        panel_body.size.y = 120.0
        panel_grid.position.y = 166.0
    else:
        panel_grid.position.y = 132.0

## A panel button that opens one of the game's desks over the map.
func _desk(opener: Callable, args: Array) -> Callable:
    return func() -> String:
        _close_panel()
        opener.callv(args)
        return ""

## A button to take open pod j at facility fi.
func _pod_action(fi: int, j: int, pod: Dictionary, money: Callable) -> Dictionary:
    var f: Dictionary = Corner.FACILITIES[fi]
    var mw := float(pod["mw"])
    if String(pod["deal"]) == "vacant_host":
        return {"label": "HOST %s @ %s\n$%.3f/kWh • fee %s" % [Sites.format_mw(mw), String(f["operator"]).to_upper(), float(pod["price"]), money.call(mw * 12000.0)],
            "call": _wa("rgn_take_pod", [fi, j])}
    return {"label": "RENT %s POD @ %s\n%s/month" % [Sites.format_mw(mw), String(f["operator"]).to_upper(), money.call(float(pod["price"]) * mw)],
        "call": _wa("rgn_take_pod", [fi, j])}

func _open_facility(fi: int, actions: Array, money: Callable) -> void:
    var f: Dictionary = Corner.FACILITIES[fi]
    var price := ""
    if float(f["rent"]) > 0.0:
        price += "Pods rent for %s per MW a month, power at market x%.2f paid by the renter. " % [money.call(float(f["rent"])), float(f["power"])]
    if float(f["rate"]) > 0.0:
        price += "Hosting is $%.3f/kWh all-in, power included (install fee %s per MW). " % [float(f["rate"]), money.call(12000.0)]
    panel_body.text = "%s  •  operated by %s  •  land: %s (%s)\n%s\n%sHover over any pod to see who rents it and whose miners are inside." % [
        String(f["name"]), String(f["operator"]), String(f["land_owner"]), String(f["land_terms"]), String(f["pitch"]), price]
    for j in range((f["pods"] as Array).size()):
        var pod: Dictionary = _w("rgn_facility_pod", [fi, j])
        if bool(pod["open"]):
            actions.append(_pod_action(fi, j, pod, money))
        elif bool(pod["yours"]):
            actions.append({"label": "END YOUR %s\n%s" % ["HOSTING" if String(pod["deal"]) == "vacant_host" else "POD RENTAL", Sites.format_mw(float(pod["mw"]))],
                "call": _wa("rgn_end_deal_at", [fi, j])})
    if actions.is_empty():
        panel_body.text += "\nEvery pod here is taken."

## An open lot: buy it, then build one business on it (a button each, with
## its cost, build days and what it nets a month here), demolish or sell.
func _open_lot(k: int, actions: Array, money: Callable) -> void:
    var ld: Dictionary = lots[k]
    var id := String(ld["id"])
    var s: Dictionary = _w("rgn_lot_state", [id])
    var acres := float(_w("rgn_lot_acres", [id]))
    var cash := float((world.get("player") as Dictionary).get("cash", 0.0))
    panel_title.text = "%s  //  %s OF OPEN LAND" % [String(ld["name"]).to_upper(), Units.land(acres).to_upper()]
    if not bool(s["owned"]):
        var price := float(_w("rgn_lot_price", [id]))
        panel_body.text = "Unclaimed land owned by %s: nobody has built here. BUY it for %s (%s at %s a %s, x%.1f for the location), then build one business on it. Once open it earns every day: its revenue less upkeep and the power it draws. Hover the lot to see what would pay best here." % [
            String(ld["owner"]), money.call(price), Units.land(acres), money.call(Units.per_land(float(world.get("land_price_per_acre")))), Units.land_unit(), float(ld.get("mult", 1.0))]
        panel_body.text += _region_edges()
        actions.append({"label": "BUY THE LOT\n%s" % money.call(price), "call": _wa("rgn_buy_lot", [id]), "disabled": cash < price})
        return
    var biz := String(s["biz"])
    if biz == "":
        panel_body.text = "Your lot, empty. Pick a business to build: COST • DAYS TO BUILD • NET A MONTH once it is open (revenue less upkeep and power at today's price). Every business starts at Lv1 and grows in place, one level at a time, as far as this lot has room (UP TO)."
        panel_body.text += _region_edges()
        for bid in LotCatalog.ids():
            var q: Dictionary = _w("rgn_biz_quote", [id, String(bid), 1])
            var top := LotCatalog.max_level(ld, String(bid))
            var levels := LotCatalog.level_count(String(bid))
            if String(bid) == "training":
                var elsewhere := String(_w("franchise_facility_lot", [])) != ""
                actions.append({"label": "TRAINING ROOM (up to Lv%d of %d)\n%s • %dd • staff XP" % [top, levels, money.call(float(q["cost"])), int(q["days"])],
                    "call": _wa("rgn_build_business", [id, "training"]), "disabled": cash < float(q["cost"]) or elsewhere})
                continue
            if String(bid) == "rnd":
                actions.append({"label": "R&D LAB (up to Lv%d of %d)\n%s • %dd • faster research" % [top, levels, money.call(float(q["cost"])), int(q["days"])],
                    "call": _wa("rgn_build_business", [id, "rnd"]), "disabled": cash < float(q["cost"]) or String(_w("rnd_lab_lot")) != ""})
                continue
            actions.append({"label": "%s (up to Lv%d of %d)\n%s • %dd • %s/mo" % [String(q["name"]).to_upper(), top, levels, money.call(float(q["cost"])), int(q["days"]), money.call(float(q["net"]))],
                "call": _wa("rgn_build_business", [id, String(bid)]), "disabled": cash < float(q["cost"])})
        actions.append({"label": "SELL THE LOT\n%s" % money.call(float(_w("rgn_lot_sale_value", [id]))), "call": _wa("rgn_sell_lot", [id])})
        return
    var level := int(s["level"])
    var b: Dictionary = LotCatalog.level_spec(biz, level)
    var running := int(s["running"])
    var q2: Dictionary = _w("rgn_biz_quote", [id, biz, maxi(1, running)])
    var status := "OPEN"
    if bool(s["upgrading"]):
        status = "UPGRADING TO Lv%d • %d%% • done in %d days (Lv%d keeps running)" % [level, int(float(s["progress"]) * 100.0), int(ceil(float(s["days_left"]))), running]
    elif not bool(s["open"]):
        status = "UNDER CONSTRUCTION • %d%% • opens in %d days" % [int(float(s["progress"]) * 100.0), int(ceil(float(s["days_left"])))]
    panel_title.text = "%s  //  %s" % [String(LotCatalog.title(biz, String(world.call("_rgn_company")))), String(ld["name"]).to_upper()]
    panel_body.text = "%s Lv%d of %d  •  %s\n%s\nRevenue %s a month • upkeep %s • power %s • NET %s a month%s." % [
        String(b["name"]), level, int(s["levels"]), status, String(b["blurb"]), money.call(float(q2["revenue"])), money.call(float(q2["upkeep"])), money.call(float(q2["energy"])),
        money.call(float(q2["net"])), "" if bool(s["open"]) else " once open"]
    _level_lot(id, biz, s, actions, money, cash)
    var armed := String(world.get("rgn_demolish_armed")) == id
    actions.append({"label": ("CONFIRM: DEMOLISH\nno money back" if armed else "DEMOLISH\n%s" % String(b["name"]).to_upper()), "call": _wa("rgn_demolish_business", [id])})
    actions.append({"label": "SELL LOT AND BUSINESS\n%s" % money.call(float(_w("rgn_lot_sale_value", [id]))), "call": _wa("rgn_sell_lot", [id])})

## A landmark: buy it, or see what it earns and sell it.
func _open_landmark(k: int, actions: Array, money: Callable) -> void:
    var mark: Dictionary = landmarks[k]
    var id := String(mark["id"])
    var q: Dictionary = _w("rgn_landmark_quote", [id])
    var owned := bool(_w("rgn_landmark_owned", [id]))
    panel_title.text = "%s  //  %s" % [String(mark["name"]).to_upper(), "YOURS" if owned else "FOR SALE"]
    var earns := "Rent %s a month • upkeep %s • power %s • NET %s a month. Price and rent follow the land market." % [
        money.call(float(q["rent"])), money.call(float(q["upkeep"])), money.call(float(q["energy"])), money.call(float(q["net"]))]
    if owned:
        panel_body.text = "%s\nBENEFIT: %s\n%s" % [String(mark["blurb"]), String(mark["gain"]), earns]
        var armed := String(world.get("rgn_demolish_armed")) == id
        actions.append({"label": ("CONFIRM: SELL IT\n%s" if armed else "SELL\n%s") % money.call(float(_w("rgn_landmark_sale_value", [id]))), "call": _wa("rgn_sell_landmark", [id])})
        return
    panel_body.text = "%s Owner: %s.\nBENEFIT, for as long as it is yours: %s\n%s It pays back in about %d months, and it will carry your name." % [
        String(mark["blurb"]), String(mark["owner"]), String(mark["gain"]), earns, int(ceil(float(q["payback"])))]
    var cash := float((world.get("player") as Dictionary).get("cash", 0.0))
    actions.append({"label": "BUY %s\n%s" % [String(mark["name"]).to_upper(), money.call(float(q["price"]))], "call": _wa("rgn_buy_landmark", [id]), "disabled": cash < float(q["price"])})

## The region's strong and weak points, for a lot's menu.
func _region_edges() -> String:
    var good := String(_w("rgn_region_good", [region_id, 5]))
    var bad := String(_w("rgn_region_bad", [region_id, 5]))
    var out := ""
    if good != "":
        out += "\nGOOD HERE: %s." % good
    if bad != "":
        out += "\nWATCH OUT: %s." % bad
    return out

## What stands on the lot can grow: the next level if the lot has room for
## it, or the lots that do.
func _level_lot(id: String, biz: String, s: Dictionary, actions: Array, money: Callable, cash: float) -> void:
    var level := int(s["level"])
    var top := int(s["max_level"])
    if biz == "rnd":
        panel_body.text += "\nResearch points x%.2f, chip design x%.2f. Press C, RESEARCH, for the program." % [float(_w("research_points_mult")), float(_w("research_design_speed"))]
    if biz == "training":
        var spec := LotCatalog.training_spec(level)
        panel_body.text += "\nStaff XP x%.2f at Lv%d." % [float(spec["mult"]), level]
    panel_body.text += " This lot has room up to Lv%d of %d." % [top, int(s["levels"])]
    if float(s["days_left"]) > 0.0 or level >= int(s["levels"]):
        return
    if level + 1 > top:
        var lots_for: Array = _w("rgn_lots_for_level", [biz, level + 1])
        var shown: Array = lots_for.slice(0, 3)
        var more := "" if lots_for.size() <= 3 else " +%d more" % (lots_for.size() - 3)
        panel_body.text += " Lv%d needs a bigger lot: %s%s." % [level + 1, ", ".join(shown), more]
        return
    var q: Dictionary = _w("rgn_biz_quote", [id, biz, level + 1])
    var gain := "XP x%.2f" % float(LotCatalog.training_spec(level + 1)["mult"]) if biz == "training" else "%s/mo" % money.call(float(q["net"]))
    if biz == "rnd":
        gain = "research x%.1f" % Research.lab_speed(level + 1)
    actions.append({"label": "UPGRADE: %s Lv%d\n%s • %dd • %s" % [String(q["name"]).to_upper(), level + 1, money.call(float(q["cost"])), int(ceil(float(q["days"]))), gain],
        "call": _wa("rgn_upgrade_business", [id]), "disabled": cash < float(q["cost"])})

func _open_site(i: int, actions: Array, money: Callable) -> void:
    var biome: Dictionary = Catalog.site_def(i)
    var site: Dictionary = _w("rgn_site", [i])
    var cap := float(_w("rgn_site_cap", [i]))
    if not bool(site["claimed"]):
        var lq: Dictionary = _w("rgn_lease_quote", [i])
        panel_body.text = "%s\nOwned by %s.  Power x%.2f • uptime %+.1f%% • build cost x%.2f • up to %s.\nBUY the %s site outright for %s, or GROUND-LEASE it: %s to sign and about %s a year in rent while %s keeps the land." % [
            String(biome["note"]), String(biome.get("seller", "")), float(biome["power"]), float(biome["uptime"]) * 100.0, float(biome["capex"]), Sites.format_mw(cap), Units.land(20.0, 0),
            money.call(float(_w("rgn_claim_cost", [i]))), money.call(float(lq["fee"])), money.call(float(lq["rent"])), String(biome.get("seller", "the owner"))]
        actions.append({"label": "BUY THE LAND\n%s" % money.call(float(_w("rgn_claim_cost", [i]))), "call": _wa("rgn_claim_site", [i])})
        actions.append({"label": "GROUND-LEASE IT\n%s + %s/yr" % [money.call(float(lq["fee"])), money.call(float(lq["rent"]))], "call": _wa("rgn_lease_site", [i])})
        return
    var live := float(_w("rgn_site_mw", [i, false]))
    var total := float(_w("rgn_site_mw", [i, true]))
    var tier := Sites.highest_tier(total)
    var next_unlock := ""
    if tier + 1 < Sites.TIERS.size():
        next_unlock = "  •  next sizes unlock at %s" % Sites.format_mw(float(Sites.TIERS[tier + 1]["unlock_mw"]))
    var u: Dictionary = _w("rgn_site_uses", [i])
    var leased := String(site.get("land", "own")) == "lease"
    panel_body.text = "%s\nLIVE %s  •  BUILDING %s  •  GRID LIMIT %s  •  CAP %s  •  PERMIT %s  •  LAND %s\nPODS: %d mining for you, %d leased out, %d hosting clients. Tier %s%s. MODULAR = cheap, fast, mines right away. HALL = cheaper per MW and cooler, but nothing mines until finished." % [
        String(biome["note"]), Sites.format_mw(live), Sites.format_mw(total - live), Sites.format_mw(float(site["grid_limit_mw"])), Sites.format_mw(cap),
        String(site.get("permit", "none")).to_upper(), ("LEASED from %s" % String(site.get("landlord", ""))) if leased else "FREEHOLD (yours)",
        int(u["self"]), int(u["lease_out"]), int(u["host_out"]), String(Sites.TIERS[tier]["name"]), next_unlock]
    for o in Sites.options_for(total):
        var opt: Dictionary = o
        var q: Dictionary = _w("rgn_module_quote", [i, int(opt["tier"]), String(opt["style"])])
        actions.append({"label": "%s %s\n%s • %dd" % ["MOD" if String(opt["style"]) == "modular" else "HALL",String(q["label"]), money.call(float(q["cost"])), int(ceil(float(q["days"])))],
            "call": _wa("rgn_build_module", [i, int(opt["tier"]), String(opt["style"])])})
    actions.append({"label": "ORDER SUBSTATION", "call": _wa("rgn_order_grid", [i])})
    actions.append({"label": "DEMOLISH SMALLEST CONTAINER", "call": _wa("rgn_demolish_module", [i])})
    actions.append({"label": "LEASE OUT A POD\n%s/MW-month" % money.call(float(_w("rgn_pod_rent_rate"))), "call": _wa("rgn_lease_out_pod", [i]), "disabled": int(u["self"]) <= 0})
    actions.append({"label": "HOST CLIENT MINERS\n$%.3f/kWh all-in" % float(_w("rgn_host_rate")), "call": _wa("rgn_host_clients", [i]), "disabled": int(u["self"]) <= 0})
    actions.append({"label": "RECALL A POD", "call": _wa("rgn_recall_pod", [i]), "disabled": int(u["lease_out"]) + int(u["host_out"]) <= 0})
    if leased:
        actions.append({"label": "BUY OUT THE LAND\n%s" % money.call(float(_w("rgn_land_value", [i]))), "call": _wa("rgn_buy_land", [i])})
    var sale: Dictionary = _w("rgn_sale_quote", [i])
    actions.append({"label": "SELL SITE\n%s to %s" % [money.call(float(sale["value"])), String(sale["buyer"])], "call": _wa("rgn_sell_site", [i])})

func _group(n: int) -> String:
    return String(world.call("_rgn_group", n)) if world != null else str(n)

# ---------------------------------------------------------------------------
# Movement and travel
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
    var motion := Vector2.ZERO
    var typing := get_viewport().gui_get_focus_owner() != null
    if world != null:
        walker.speed_scale = float(world.call("vehicle_speed_scale"))
    if not typing and not world_map.visible and not (is_instance_valid(shop_catalog) and shop_catalog.visible) \
            and not (is_instance_valid(leaderboard) and leaderboard.visible) and not (is_instance_valid(stock_desk) and stock_desk.visible) \
            and not (is_instance_valid(news_desk) and news_desk.visible) and not (is_instance_valid(impact_desk) and impact_desk.visible):
        if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
            motion.y -= 1.0
        if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
            motion.y += 1.0
        if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
            motion.x -= 1.0
        if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
            motion.x += 1.0
    _refresh_site_plans(true)
    _refresh_lots()
    _update_port()
    motion = _fishing_process(motion, delta)
    _step_walk(motion, delta)
    _update_walkers(delta)
    _update_traffic(delta)
    camera.position = rep_pos
    var near := _nearest_building()
    if near.is_empty():
        prompt_label.text = "WASD / arrows to walk  •  E to use a building  •  V ride / get off (SHIFT+V dealer)  •  G world map  •  wheel or - / = zoom  •  green signs lead to other regions"
    else:
        prompt_label.text = "E  •  %s" % _building_name(near)
    if is_instance_valid(fishing) and fishing.active():
        prompt_label.text = "SPACE to cast, hook and reel  •  let go when it pulls  •  SHIFT+F tackle box  •  walk away or Esc to stop"
    if flash_time > 0.0:
        flash_time -= delta
        prompt_label.text = flash_text
    prompt_label.size = Vector2.ZERO  # hug the text
    if gate_cooldown > 0.0:
        gate_cooldown -= delta
    else:
        for g in gates:
            if rep_pos.distance_to(Vector2(g["pos"])) <= 70.0:
                gate_cooldown = 3.0
                travel_to(String(g["to"]))
                break
    _update_hover(delta)
    if world != null and world.has_method("runs_tick"):
        # The rush clock runs while you drive, not while a panel is open.
        if not panel.visible and not (is_instance_valid(ops_desk) and ops_desk.visible) and not (is_instance_valid(shop_catalog) and shop_catalog.visible):
            world.call("runs_tick", delta)
        _runs_hud()
    queue_redraw()

## Same movement as HQ City (player_walker.gd): the walker slides along walls,
## slips round corners, and drives the walk phase by the distance actually
## moved, so the feet never cycle while the body is stopped against a wall.
func _step_walk(raw: Vector2, delta: float) -> void:
    walker.facing = facing
    var was_at := rep_pos
    var speed_before: float = walker.velocity.length()
    rep_pos = walker.tick(delta, rep_pos, raw, self)
    if world != null and world.has_method("runs_motion") and bool(world.call("runs_motion", speed_before, walker.velocity.length())):
        _flash("BUMP! Cargo at %d%%." % int(roundf(float((world.call("runs_cargo") as Dictionary).get("condition", 1.0)) * 100.0)))
    if world != null and world.has_method("vehicle_add_distance"):
        world.call("vehicle_add_distance", (rep_pos - was_at).length())
    facing = walker.facing
    moving = walker.moving
    step_phase = walker.phase

## The sheet column drawn this frame.
func current_pose() -> int:
    return Variants.walk_pose(facing, Variants.walk_frame(moving, step_phase))

## Validator hook: walk for some frames and list the poses drawn.
func debug_walk(raw: Vector2, frames: int, delta: float = 1.0 / 60.0) -> Array:
    var poses: Array = []
    for _i in range(frames):
        _step_walk(raw, delta)
        poses.append(current_pose())
    return poses

## Navigation hook for PlayerWalker.slide (the HQ City API name).
func world_is_walkable(pos: Vector2) -> bool:
    if not Rect2(Vector2(30.0, 40.0), map_size - Vector2(60.0, 60.0)).has_point(pos):
        return false
    return not _blocked(pos)

func _blocked(pos: Vector2) -> bool:
    for b in buildings:
        var bd: Dictionary = b
        if String(bd["kind"]) in ["site", "facility", "lot", "landmark"]:
            continue
        var r: Rect2 = bd["rect"]
        if (r if bd.has("foot") else r.grow(-8.0)).has_point(pos):
            return true
    for s in solids:
        if s.has_point(pos):
            return true
    for s in lot_solids:
        if s.has_point(pos):
            return true
    for ts in lot_tree_solids:
        if (ts["rect"] as Rect2).has_point(pos) and not _lot_cleared(int(ts["lot"])):
            return true
    for s in site_solids:
        if s.has_point(pos):
            return true
    for ps in plot_solids:
        if (ps["rect"] as Rect2).has_point(pos):
            var ground: Rect2 = ps.get("ground", Rect2())
            if not (_cleared_area(ground) if ground.size.x > 0.0 else _cleared(ps["base"])):
                return true
    if _in_any(pos, layout.get("water", [])) and not _in_any(pos, layout.get("bridges", [])):
        return true
    for v in traffic:
        if _truck_rect(v).has_point(pos):
            return true
    return false

## Ground footprint of a driving vehicle.
func _truck_rect(v: Dictionary) -> Rect2:
    var l := float(v.get("len", PortScenery.TRUCK_LEN))
    var ts := VehicleScale.SCALE
    return Rect2(Vector2(float(v["x"]) - l * 0.5, float(v["y"]) - 26.0 * ts), Vector2(l, 24.0 * ts))

## Vehicles drive their lane and wrap round at the map ends. Each one stops
## for the player and keeps its distance from the vehicle ahead.
func _update_traffic(delta: float) -> void:
    for i in range(traffic.size()):
        var v: Dictionary = traffic[i]
        var dir := float(v["dir"])
        var x := float(v["x"])
        var y := float(v["y"])
        var l := float(v.get("len", PortScenery.TRUCK_LEN))
        var front := x + dir * l * 0.5
        var blocked := false
        # Brake for the player anywhere from the tail to just past the nose,
        # so a vehicle never drives into them and pins them.
        if rep_pos.y > y - 34.0 and rep_pos.y < y + 6.0:
            var ahead := (rep_pos.x - front) * dir
            if ahead > -l - 6.0 and ahead < 64.0:
                blocked = true
        if not blocked:
            for j in range(traffic.size()):
                if j == i or not is_equal_approx(float(traffic[j]["y"]), y):
                    continue
                var gap := (float(traffic[j]["x"]) - x) * dir
                var other := float(traffic[j].get("len", PortScenery.TRUCK_LEN))
                if gap > 0.0 and gap < (l + other) * 0.5 + 60.0:
                    blocked = true
                    break
        v["moving"] = not blocked
        if blocked:
            continue
        x += dir * float(v["speed"]) * delta
        if dir > 0.0 and x > float(v["x1"]):
            x = float(v["x0"])
        elif dir < 0.0 and x < float(v["x0"]):
            x = float(v["x1"])
        v["x"] = x

# ---------------------------------------------------------------------------
# Mouse-hover codex: who owns the land, the site, each pod and the machines
# ---------------------------------------------------------------------------

## What stands at world point p: {"ref": codex ref, "rect": world rect}.
## Pods and site buildings first (the front-most one), then offices, then
## the plot of land itself.
func _hover_target(p: Vector2) -> Dictionary:
    # Supply Port: your containers (the one on a crane hook first), then the ship.
    if not port_state.is_empty():
        var hit: Dictionary = {}
        for h in port_state.get("hits", []):
            var hd: Dictionary = h
            if (hd["rect"] as Rect2).grow(2.0).has_point(p) and (hit.is_empty() or String(hd["where"]) == "crane"):
                hit = hd
        if not hit.is_empty():
            var box: Dictionary = hit["box"]
            return {"ref": {"type": "container", "order": int(box["order"]), "n": int(box["n"]), "where": String(hit["where"])}, "rect": hit["rect"]}
        var ship: Rect2 = port_plan.get("ship", Rect2())
        if ship.has_point(p):
            return {"ref": {"type": "port_ship"}, "rect": ship}
    # v0.232 The people: everyone has a scouting report.
    for group in [walkers, people]:
        for raw in group:
            var body := Rect2(Vector2(raw["pos"]) + Vector2(-17.0, -72.0), Vector2(34.0, 76.0))
            if body.has_point(p) and not ((raw as Dictionary).has("plot") and _prop_cleared(raw)):
                return {"ref": {"type": "person", "cast": int(raw["person"])}, "rect": body}
    var best: Dictionary = {}
    var best_foot := -INF
    for si in range(site_plans.size()):
        var plan: Dictionary = site_plans[si]
        if not bool(plan.get("claimed", false)) or not (plan["dev"] as Rect2).grow(260.0).has_point(p):
            continue
        for it in plan["items"]:
            var item: Dictionary = it
            if (item["rect"] as Rect2).has_point(p) and float(item["foot"]) > best_foot:
                best_foot = float(item["foot"])
                best = {"si": si, "item": item}
    if not best.is_empty():
        var si := int(best["si"])
        var item: Dictionary = best["item"]
        var rect: Rect2 = item["rect"]
        if si >= facility_base:
            var fi := int(facility_ids[si - facility_base])
            if item.has("module"):
                return {"ref": {"type": "facility_module", "facility": fi, "module": int(item["module"])}, "rect": rect}
            return {"ref": {"type": "facility", "facility": fi}, "rect": rect}
        if item.has("module"):
            return {"ref": {"type": "module", "site": si, "module": int(item["module"])}, "rect": rect}
        var part := String(item["kind"])
        if part in ["trailer", "ops", "center"]:
            part = "office"
        return {"ref": {"type": "site_part", "site": si, "part": part, "level": int(item.get("level", 0))}, "rect": rect}
    for b in buildings:
        var bd: Dictionary = b
        if not bd.has("foot"):
            continue
        var dest: Rect2 = Scenery.facility_parts(bd)["dest"]
        if dest.has_point(p):
            return {"ref": {"type": "building", "kind": String(bd["kind"]), "name": _building_name(bd), "accent": bd.get("accent", Color("8fd3ff")),
                "partner_idx": int(bd.get("partner_idx", -1)), "tech_idx": int(bd.get("tech_idx", -1))}, "rect": dest}
    # Open lots: the land, or a business standing on it (even its roof
    # above the lot's back edge).
    for lp in lot_props:
        var lpd: Dictionary = lp
        if (lpd["vis"] as Rect2).has_point(p):
            var lk := int(lpd["on_lot"])
            return {"ref": {"type": "lot", "id": String(lots[lk]["id"])}, "rect": lots[lk]["rect"]}
    for k in range(lots.size()):
        if (lots[k]["rect"] as Rect2).has_point(p):
            return {"ref": {"type": "lot", "id": String(lots[k]["id"])}, "rect": lots[k]["rect"]}
    for mark in landmarks:
        if (mark["area"] as Rect2).has_point(p):
            return {"ref": {"type": "landmark", "id": String(mark["id"])}, "rect": mark["area"]}
    for b in buildings:
        var bd: Dictionary = b
        if (bd["rect"] as Rect2).has_point(p):
            match String(bd["kind"]):
                "site":
                    return {"ref": {"type": "site", "site": int(bd["site_idx"])}, "rect": bd["rect"]}
                "facility":
                    return {"ref": {"type": "facility", "facility": int(bd["facility_idx"])}, "rect": bd["rect"]}
    return {}

## Show the codex card for whatever is under the mouse (hidden over the HUD
## and panels). The card text refreshes a few times a second.
func _update_hover(delta: float) -> void:
    if world == null or not is_instance_valid(codex) or hover_pinned:
        return
    var over_ui := get_viewport().gui_get_hovered_control() != null
    var mouse := get_viewport().get_mouse_position()
    var inside := get_viewport_rect().has_point(mouse)
    if over_ui or not inside or world_map.visible or (is_instance_valid(fishing) and fishing.active()):
        hover_ref = {}
        codex.visible = false
        return
    var hit := _hover_target(get_global_mouse_position())
    var ref: Dictionary = hit.get("ref", {})
    hover_refresh -= delta
    if ref != hover_ref or hover_refresh <= 0.0:
        hover_refresh = 0.25
        hover_ref = ref
        hover_rect = hit.get("rect", Rect2())
        if ref.is_empty():
            codex.visible = false
        else:
            codex.call("show_card", world.call("rgn_codex", ref))
    if codex.visible:
        codex.call("place_near", mouse, get_viewport_rect().size)

## Tour/validator hook: hover world point p and return the card shown.
func debug_hover_at(p: Vector2) -> Dictionary:
    var hit := _hover_target(p)
    hover_pinned = true
    hover_ref = hit.get("ref", {})
    hover_rect = hit.get("rect", Rect2())
    if hover_ref.is_empty() or world == null:
        codex.visible = false
        return {}
    var card: Dictionary = world.call("rgn_codex", hover_ref)
    codex.call("show_card", card)
    var screen := get_viewport().get_canvas_transform() * p
    codex.call("place_near", screen, get_viewport_rect().size)
    return card

func _nearest_building() -> Dictionary:
    for b in buildings:
        var bd: Dictionary = b
        if (bd["rect"] as Rect2).grow(INTERACT_PAD).has_point(rep_pos):
            return bd
    return {}

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey:
        var k := event as InputEventKey
        if not k.pressed or k.echo:
            return
        match k.keycode:
            KEY_E, KEY_ENTER, KEY_SPACE:
                var near := _nearest_building()
                if not near.is_empty():
                    _open(near)
                get_viewport().set_input_as_handled()
            KEY_V:
                if world != null and get_viewport().gui_get_focus_owner() == null:
                    var msg := "" if k.shift_pressed else String(world.call("vehicle_toggle"))
                    if msg == "":
                        open_vehicle_shop()
                    else:
                        _flash(msg)
                    _refresh_hud()
                get_viewport().set_input_as_handled()
            KEY_ESCAPE:
                if world_map.visible:
                    world_map.visible = false
                else:
                    _close_panel()
                get_viewport().set_input_as_handled()
            KEY_G:
                _toggle_world_map()
                get_viewport().set_input_as_handled()
            KEY_J, KEY_K:
                if get_viewport().gui_get_focus_owner() == null:
                    open_ops_desk("service" if k.keycode == KEY_J else "market")
                get_viewport().set_input_as_handled()
            KEY_B:
                if get_viewport().gui_get_focus_owner() == null and not k.echo:
                    open_shop_catalog()
                get_viewport().set_input_as_handled()
            KEY_I:
                if get_viewport().gui_get_focus_owner() == null and not k.echo:
                    if is_instance_valid(news_desk) and news_desk.visible:
                        news_desk.call("close")
                    else:
                        open_news_desk("news")
                get_viewport().set_input_as_handled()
            KEY_C:
                if get_viewport().gui_get_focus_owner() == null and not k.echo:
                    if is_instance_valid(impact_desk) and impact_desk.visible:
                        impact_desk.call("close")
                    else:
                        open_impact_desk()
                get_viewport().set_input_as_handled()
            KEY_O:
                if get_viewport().gui_get_focus_owner() == null and not k.echo:
                    if is_instance_valid(stock_desk) and stock_desk.visible:
                        stock_desk.call("close")
                    else:
                        open_stock_desk()
                get_viewport().set_input_as_handled()
            KEY_L:
                if get_viewport().gui_get_focus_owner() == null and not k.echo:
                    if is_instance_valid(leaderboard) and leaderboard.visible:
                        leaderboard.call("close")
                    else:
                        open_leaderboard()
                get_viewport().set_input_as_handled()
            KEY_MINUS, KEY_KP_SUBTRACT:
                zoom_out()
                get_viewport().set_input_as_handled()
            KEY_EQUAL, KEY_KP_ADD:
                zoom_in()
                get_viewport().set_input_as_handled()
            KEY_0:
                set_zoom(ZOOM_DEFAULT)
                get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        # Over a panel the wheel scrolls that panel, not the camera.
        if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and get_viewport().gui_get_hovered_control() == null:
            if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
                zoom_in()
            else:
                zoom_out()
            get_viewport().set_input_as_handled()

## Jumps to the step nearest this camera zoom (1.0 = one map pixel per UI pixel).
## The widest step fills the screen with the map: no wider, on any shape of screen.
func _fit_zoom_levels() -> void:
    var view := get_viewport_rect().size
    var fit := maxf(view.x / map_size.x, view.y / map_size.y)
    zoom_levels = [fit if WideLayout.extra() > 0.0 else minf(fit, ZOOM_DEFAULT)]
    for level in ZOOM_LEVELS:
        if level > fit * 1.1:
            zoom_levels.append(level)

func _on_screen_changed() -> void:
    var was := zoom_levels[zoom_index]
    _fit_zoom_levels()
    set_zoom(was)

func set_zoom(value: float) -> void:
    var best := 0
    for i in range(zoom_levels.size()):
        if absf(zoom_levels[i] - value) < absf(zoom_levels[best] - value):
            best = i
    set_zoom_index(best)

func set_zoom_index(value: int) -> void:
    zoom_index = clampi(value, 0, zoom_levels.size() - 1)
    if zoom_glide != null:
        zoom_glide.kill()
        zoom_glide = null
    if is_instance_valid(camera):
        camera.zoom = Vector2.ONE * zoom_levels[zoom_index]

func zoom_in() -> void:
    _glide_zoom(zoom_index + 1)

## One step back; past the widest view this opens the all-maps view.
func zoom_out() -> void:
    if zoom_index == 0:
        if Time.get_ticks_msec() - last_zoom_ms >= PAST_WIDEST_PAUSE_MS:
            WorldAtlas.open()
        return
    _glide_zoom(zoom_index - 1)

func _glide_zoom(value: int) -> void:
    last_zoom_ms = Time.get_ticks_msec()
    var from := camera.zoom
    set_zoom_index(value)
    var target := camera.zoom
    if target.is_equal_approx(from):
        return
    camera.zoom = from
    zoom_glide = create_tween()
    zoom_glide.tween_property(camera, "zoom", target, ZOOM_GLIDE_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func travel_to(target: String) -> void:
    if SceneManager.is_transitioning():
        return
    world_map.visible = false
    if target == region_id:
        return
    if target == Catalog.CENTER:
        var back := Vector2.ZERO
        if world != null:
            back = world.call("rgn_return_position", region_id)
        SceneManager.return_to_previous("", {"world_position": back})
        return
    get_tree().set_meta("hashrace_region_id", target)
    get_tree().set_meta("hashrace_region_from", region_id)
    get_tree().set_meta("hashrace_region_hour", sky_hour)
    SceneManager.transition_to(REGION_SCENE, "", false, {"region": target})

# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _hash(x: int, y: int) -> int:
    var h := x * 374761393 + y * 668265263
    h = (h ^ (h >> 13)) * 1274126177
    return absi(h ^ (h >> 16))


func _draw() -> void:
    var font := ThemeDB.fallback_font
    var region: Dictionary = Catalog.region(region_id)
    var accent: Color = region["accent"]
    var view := _view_rect()
    if sky_night > 0.0:
        Night.begin(sky_night, sky.color, int(sky_hour), region_id)
    # 1. The flat ground (grass, sidewalks, roads, plazas, lots) and the water
    # are already there: see _build_floor.
    _draw_region_decor()
    var t := float(Time.get_ticks_msec()) / 1000.0
    # Frontier compounds: gravel, roads, lanes and pads lie on the ground.
    for plan in site_plans:
        var pd: Dictionary = plan
        if bool(pd.get("claimed", false)) and view.intersects((pd["dev"] as Rect2).grow(140.0)):
            SiteCampus.draw_ground(self, pd)
    # In the city an open lot is bare ground between the buildings.
    if bool(layout.get("paved", false)):
        for k in range(lots.size()):
            if not _lot_cleared(k) and view.intersects(lots[k]["rect"]):
                LotScenery.draw_ground(self, {"rect": (lots[k]["rect"] as Rect2).grow(-5.0), "kind": "vacant"})
    # Business pads and building sites on open lots.
    for g in lot_ground:
        if view.intersects((g["rect"] as Rect2).grow(10.0)):
            LotScenery.draw_ground(self, g)
    # 2. Shadows under everything that stands up.
    for b in buildings:
        var bd: Dictionary = b
        if bd.has("foot") and view.intersects(Scenery.facility_parts(bd)["dest"]):
            Scenery.draw_facility_shadow(self, bd)
    for p in props:
        if String(p["kind"]) == "tree" and int(p["tree_kind"]) <= 2 and view.has_point(p["base"]) and not _prop_cleared(p):
            Scenery.draw_tree_shadow(self, p["texture"], p["base"])
        elif p.has("shadow") and (p["shadow"] as Rect2).size.x > 0.0 and view.intersects(p["shadow"]) and not _prop_cleared(p):
            PortScenery.draw_shadow(self, p["shadow"], Vector2(p["base"]).y)
    for p in lot_props:
        if (p["shadow"] as Rect2).size.x > 0.0 and view.intersects(p["shadow"]):
            PortScenery.draw_shadow(self, p["shadow"], Vector2(p["base"]).y)
    for plan in site_plans:
        var pd: Dictionary = plan
        if bool(pd.get("claimed", false)):
            for it in pd["items"]:
                if view.intersects(it["rect"]):
                    SiteCampus.draw_shadow(self, it)
    _draw_exit_chevrons()
    # 3. Unclaimed land: survey stakes at the corners.
    for b in buildings:
        var bd: Dictionary = b
        if String(bd["kind"]) == "site" and not _site_claimed(int(bd["site_idx"])):
            var r: Rect2 = bd["rect"]
            for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
                if view.has_point(c):
                    SiteCampus.draw_stake(self, c, t)
    # Open lots nobody has built on: stakes at the corners too.
    for k in range(lots.size()):
        if _lot_cleared(k):
            continue
        var lr: Rect2 = lots[k]["rect"]
        for c in [lr.position, Vector2(lr.end.x, lr.position.y), Vector2(lr.position.x, lr.end.y), lr.end]:
            if view.has_point(c):
                SiteCampus.draw_stake(self, c, t)
    # 4. Everything standing, depth-sorted with the player by ground line.
    var items: Array = []
    for i in range(buildings.size()):
        var bd: Dictionary = buildings[i]
        if String(bd["kind"]) == "lot":
            items.append([LotCatalog.sign_base(lots[int(bd["lot_idx"])]).y, 12, int(bd["lot_idx"])])
            continue
        if String(bd["kind"]) == "landmark":
            # A banner hangs just in front of its tower; a sign has its own foot.
            var mark: Dictionary = landmarks[int(bd["landmark_idx"])]
            items.append([Vector2(mark["sign"]).y if mark.has("sign") else Vector2(mark["piece"][1]).y + 0.5, 13, int(bd["landmark_idx"])])
            continue
        if String(bd["kind"]) == "site":
            items.append([_site_sign_base(int(bd["site_idx"])).y, 8, i])
            continue
        if String(bd["kind"]) == "facility":
            items.append([_plot_sign_base(bd["rect"], Corner.FACILITIES[int(bd["facility_idx"])]["axes"], _facility_drive_x(int(bd["facility_idx"]))).y, 8, i])
            continue
        var ground_y: float = Vector2(bd["foot"]).y if bd.has("foot") else (bd["rect"] as Rect2).end.y
        items.append([ground_y, 0, i])
    for i in range(props.size()):
        var pr: Dictionary = props[i]
        var seen: bool = view.intersects(pr["vis"]) if pr.has("vis") else view.has_point(pr["base"])
        if seen and not _prop_cleared(pr):
            items.append([float(pr.get("sort", Vector2(pr["base"]).y)), 1, i])
    for j in range(fences.size()):
        var a: Vector2 = fences[j]["a"]
        var b2: Vector2 = fences[j]["b"]
        if is_equal_approx(a.y, b2.y):
            if view.intersects(Rect2(Vector2(minf(a.x, b2.x), a.y - 40.0), Vector2(absf(b2.x - a.x), 44.0))):
                items.append([a.y, 9, j, -1])
        else:
            var y := minf(a.y, b2.y)
            var k := 0
            while y < maxf(a.y, b2.y):
                if view.has_point(Vector2(a.x, y)):
                    items.append([minf(y + 40.0, maxf(a.y, b2.y)), 9, j, k])
                y += 40.0
                k += 1
    for i in range(traffic.size()):
        if view.grow(120.0).has_point(Vector2(float(traffic[i]["x"]), float(traffic[i]["y"]))):
            items.append([float(traffic[i]["y"]), 10, i])
    for i in range(lot_props.size()):
        if view.intersects(lot_props[i]["vis"]):
            items.append([float(lot_props[i]["sort"]), 11, i])
    for si in range(site_plans.size()):
        var pd: Dictionary = site_plans[si]
        if not bool(pd.get("claimed", false)) or not view.intersects((pd["dev"] as Rect2).grow(300.0)):
            continue
        var its: Array = pd["items"]
        for j in range(its.size()):
            if view.intersects((its[j]["rect"] as Rect2).grow(80.0)):
                items.append([float(its[j]["foot"]), 6, si, j])
        var fence: Array = pd["fence"]
        for j in range(fence.size()):
            var a: Vector2 = fence[j]["a"]
            var b2: Vector2 = fence[j]["b"]
            if is_equal_approx(a.y, b2.y):
                items.append([a.y, 7, si, j, -1])
            else:
                # Fences running down the screen sort in 40 px pieces.
                var y0 := minf(a.y, b2.y)
                var y1 := maxf(a.y, b2.y)
                var k := 0
                var y := y0
                while y < y1:
                    if view.has_point(Vector2(a.x, y)):
                        items.append([minf(y + 40.0, y1), 7, si, j, k])
                    y += 40.0
                    k += 1
    for i in range(walkers.size()):
        if view.has_point(walkers[i]["pos"]):
            items.append([Vector2(walkers[i]["pos"]).y, 2, i])
    for i in range(people.size()):
        if not _prop_cleared(people[i]):
            items.append([Vector2(people[i]["pos"]).y, 3, i])
    items.append([rep_pos.y, 4, 0])
    for k in range(gates.size()):
        items.append([_gate_sign_rect(k).end.y + _gate_post_h(k), 5, k])
    items.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
    for it in items:
        match int(it[1]):
            0:
                var bd: Dictionary = buildings[int(it[2])]
                if String(bd.get("custom", "")) == "county_hall":
                    GridScenery.draw_county_hall(self, Scenery.facility_parts(bd)["dest"], t, font)
                elif bd.has("foot"):
                    Night.hide((Scenery.facility_parts(bd)["dest"] as Rect2).grow_individual(-16.0, -30.0, -16.0, 0.0))
                    Scenery.draw_facility(self, bd, Color(bd.get("accent", accent)))
                    if Night.on():
                        Night.facility(self, sky_rooms, int(it[2]), _night_frame(bd), Scenery.facility_parts(bd)["dest"], Color(bd.get("accent", accent)))
                else:
                    _draw_building(bd, font, accent)
            1:
                _draw_prop(props[int(it[2])])
            2:
                var w: Dictionary = walkers[int(it[2])]
                _draw_cast(int(w["person"]), String(w["facing"]), Variants.walk_pose(String(w["facing"]), Variants.walk_frame(bool(w["moving"]), float(w["phase"]))), w["pos"])
            3:
                var person: Dictionary = people[int(it[2])]
                _draw_cast(int(person["person"]), String(person["facing"]), 0, person["pos"])
            4:
                _draw_player()
            5:
                _draw_gate_sign(int(it[2]), font)
            6:
                SiteCampus.draw_item(self, site_plans[int(it[2])]["items"][int(it[3])], font, t)
            7:
                var seg: Dictionary = site_plans[int(it[2])]["fence"][int(it[3])]
                var a: Vector2 = seg["a"]
                var b: Vector2 = seg["b"]
                if int(it[4]) < 0:
                    SiteCampus.draw_fence_h(self, minf(a.x, b.x), maxf(a.x, b.x), a.y)
                else:
                    var y0 := minf(a.y, b.y) + 40.0 * float(it[4])
                    SiteCampus.draw_fence_v(self, a.x, y0, minf(y0 + 40.0, maxf(a.y, b.y)))
            8:
                var sb: Dictionary = buildings[int(it[2])]
                if String(sb["kind"]) == "facility":
                    _draw_facility_sign(sb, font)
                else:
                    _draw_site_sign(int(sb["site_idx"]), font)
            9:
                var fa: Vector2 = fences[int(it[2])]["a"]
                var fb: Vector2 = fences[int(it[2])]["b"]
                if int(it[3]) < 0:
                    SiteCampus.draw_fence_h(self, minf(fa.x, fb.x), maxf(fa.x, fb.x), fa.y)
                else:
                    var fy := minf(fa.y, fb.y) + 40.0 * float(it[3])
                    SiteCampus.draw_fence_v(self, fa.x, fy, minf(fy + 40.0, maxf(fa.y, fb.y)))
            10:
                var v: Dictionary = traffic[int(it[2])]
                var vpos := Vector2(float(v["x"]), float(v["y"]))
                if Night.on():
                    Night.hide(Night.vehicle_body(vpos, String(v.get("kind", "truck")), float(v.get("len", PortScenery.TRUCK_LEN))))
                if String(v.get("kind", "truck")) == "truck":
                    PortScenery.draw_road_truck(self, vpos, float(v["dir"]) > 0.0, v["cab"], v["box"], t, bool(v["moving"]))
                elif String(v["kind"]) == "tanker":
                    FrontierScenery.draw_tanker(self, vpos, float(v["dir"]) > 0.0, v["cab"], t, bool(v["moving"]))
                else:
                    GridScenery.draw_road_vehicle(self, vpos, float(v["dir"]) > 0.0, String(v["kind"]), v["color"], t, bool(v["moving"]))
                if Night.on():
                    var vkind := String(v.get("kind", "truck"))
                    Night.vehicle(vpos, float(v["dir"]) > 0.0, vkind, float(v.get("len", PortScenery.TRUCK_LEN)), CarModels.SIDE.get(vkind, {}) if vkind != "van" else {})
            11:
                _draw_prop(lot_props[int(it[2])])
            12:
                _draw_lot_sign(int(it[2]), font)
            13:
                _draw_landmark_sign(int(it[2]), font)
    # 5. Overhead lines hang above everything on the ground.
    for line in layout.get("lines", []):
        GridScenery.draw_wires(self, line, view)
    for pl in layout.get("pole_lines", []):
        var live: Array = []
        for b in pl["bases"]:
            # A pole on a claim comes down with the rest of the scenery.
            if not _cleared(b):
                live.append(b)
            elif live.size() > 1:
                FrontierScenery.draw_pole_wires(self, live, String(pl["dir"]), view)
                live = []
            else:
                live = []
        if live.size() > 1:
            FrontierScenery.draw_pole_wires(self, live, String(pl["dir"]), view)
    if layout.has("span_signal"):
        var ss: Array = layout["span_signal"]
        if view.grow(200.0).has_point((Vector2(ss[0]) + Vector2(ss[1])) * 0.5):
            FrontierScenery.draw_span_signal(self, ss[0], ss[1], t)
            if Night.on():
                var flash := (Vector2(ss[0]) + Vector2(ss[1])) * 0.5 + Vector2(0.0, -204.0 if fmod(t, 1.2) < 0.6 else -182.0)
                Night.glow(flash, 30.0, Color(1.0, 0.68, 0.10) if fmod(t, 1.2) < 0.6 else Night.RED, 0.9)
    # 6. Name plates stay readable on top.
    _draw_name_plates(font, accent)
    # 7. Whatever the mouse is over glows, so the codex card is easy to tie
    # to the thing it describes.
    if not hover_ref.is_empty() and hover_rect.size.x > 0.0:
        var glow := 0.55 + 0.45 * sin(t * 5.0)
        var hc: Color = (codex.get("card") as Dictionary).get("accent", accent) if is_instance_valid(codex) else accent
        draw_rect(hover_rect.grow(4.0), Color(hc.r, hc.g, hc.b, 0.18 * glow), true)
        draw_rect(hover_rect.grow(4.0), Color(hc.r, hc.g, hc.b, 0.85 * glow), false, 2.0 / camera.zoom.x)
    if Night.on():
        night_lights.set_lights(Night.finish(), sky_night)

## Direction off the map toward HQ City (the main gate).
func _exit_dir() -> Vector2:
    return Vector2(gates[0]["dir"]) if not gates.is_empty() else Vector2.DOWN

const EXIT_SIGN_POST := 76.0
## An overhead gantry's board sits this far above the road.
const GANTRY_H := 176.0

func _gate_post_h(k: int) -> float:
    return GANTRY_H if String(gates[k].get("style", "")) == "gantry" else EXIT_SIGN_POST

## Green highway sign for gate k: the board rect. A roadside sign's two
## posts stand EXIT_SIGN_POST below it on the grass, so it never floats over
## a car park or a road; a gantry spans its highway on two posts.
func _gate_sign_rect(k: int) -> Rect2:
    var g: Dictionary = gates[k]
    var font := ThemeDB.fallback_font
    var label := String(g.get("label", ""))
    var w := maxf(220.0, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 90.0)
    var dir: Vector2 = g["dir"]
    var pos: Vector2 = g["pos"]
    if String(g.get("style", "")) == "gantry":
        var at := float(g.get("at", pos.y))
        return Rect2(Vector2(roundf(pos.x - w * 0.5), at - GANTRY_H - 66.0), Vector2(w, 66.0))
    var side := Vector2(-dir.y, dir.x) * (-1.0 if bool(g.get("flip", false)) else 1.0)
    var ground: Vector2 = g["sign"] if g.has("sign") else pos + dir * 20.0 + side * (w * 0.5 + 80.0)
    var r := Rect2(Vector2(ground.x - w * 0.5, ground.y - EXIT_SIGN_POST - 66.0), Vector2(w, 66.0))
    r.position.x = clampf(r.position.x, 8.0, map_size.x - w - 8.0)
    r.position.y = clampf(r.position.y, -HUD_TOP_PAD + 90.0, map_size.y - EXIT_SIGN_POST - 70.0)
    return r

## Ground points of gate k's posts.
func _gate_posts(k: int) -> Array:
    var r := _gate_sign_rect(k)
    if String(gates[k].get("style", "")) == "gantry":
        var cx := float(gates[k]["pos"].x)
        return [Vector2(cx - 62.0, r.end.y + GANTRY_H), Vector2(cx + 62.0, r.end.y + GANTRY_H)]
    return [Vector2(r.position.x + 24.0, r.end.y + EXIT_SIGN_POST), Vector2(r.end.x - 24.0, r.end.y + EXIT_SIGN_POST)]

## Pulsing chevrons on each gate's road pointing off the map.
func _draw_exit_chevrons() -> void:
    var t := float(Time.get_ticks_msec()) / 1000.0
    for g in gates:
        var dir: Vector2 = g["dir"]
        var side := Vector2(-dir.y, dir.x)
        for k in range(3):
            var phase := fmod(t * 1.2 + float(k) / 3.0, 1.0)
            var c: Vector2 = Vector2(g["pos"]) - dir * 40.0 + dir * (phase * 60.0)
            var alpha := sin(phase * PI) * 0.85
            draw_colored_polygon(PackedVector2Array([c + dir * 12.0, c - dir * 8.0 + side * 22.0, c - dir * 18.0 + side * 22.0, c + dir * 2.0, c - dir * 18.0 - side * 22.0, c - dir * 8.0 - side * 22.0]), Night.lit(Color(0.39, 1.0, 0.55, alpha)))

func _draw_gate_sign(k: int, font: Font) -> void:
    var g: Dictionary = gates[k]
    var label := String(g.get("label", ""))
    var dir: Vector2 = g["dir"]
    var side := Vector2(-dir.y, dir.x)
    var r := _gate_sign_rect(k)
    var gantry := String(g.get("style", "")) == "gantry"
    var post_h := _gate_post_h(k)
    for p in _gate_posts(k):
        var base: Vector2 = p
        var post := Rect2(Vector2(base.x - 3.0, r.end.y - (10.0 if gantry else 0.0)), Vector2(6.0 if gantry else 4.0, post_h + (10.0 if gantry else 0.0)))
        draw_rect(Rect2(Vector2(base.x + 2.0, base.y - 3.0), Vector2(12.0, 3.0)), Color(0.0, 0.0, 0.0, 0.22), true)
        draw_rect(post, Color("6d7478"), true)
        draw_rect(Rect2(post.position, Vector2(1.0, post.size.y)), Color("a3abaf"), true)
        if gantry:
            draw_rect(Rect2(Vector2(base.x - 7.0, base.y - 6.0), Vector2(14.0, 6.0)), Color("8a9094"), true)
    if gantry:
        # The truss the board hangs on, spanning the highway.
        var posts := _gate_posts(k)
        var x0 := float(posts[0].x)
        var x1 := float(posts[1].x)
        var y := r.end.y + 6.0
        draw_rect(Rect2(Vector2(x0 - 3.0, y), Vector2(x1 - x0 + 6.0, 3.0)), Color("80878b"), true)
        draw_rect(Rect2(Vector2(x0 - 3.0, y + 14.0), Vector2(x1 - x0 + 6.0, 3.0)), Color("80878b"), true)
        var x := x0
        while x < x1 - 1.0:
            draw_line(Vector2(x, y + 2.0), Vector2(minf(x + 14.0, x1), y + 15.0), Color("6d7478"), 2.0)
            x += 14.0
    draw_rect(Rect2(r.position + Vector2(4.0, 5.0), r.size), Color(0.0, 0.0, 0.0, 0.3), true)
    draw_rect(r, Night.lit(Color("1d6b3a"), 0.8), true)
    draw_rect(r.grow(-3.0), Night.lit(Color("f2f5f0")), false, 2.0)
    Night.sign_glow(r, Color(0.45, 1.0, 0.62), 0.24)
    draw_string(font, Vector2(r.position.x + 54.0, r.position.y + 32.0), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60.0, 24, Night.lit(Color("f2f5f0")))
    draw_string(font, Vector2(r.position.x + 54.0, r.position.y + 54.0), "walk on to travel", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60.0, 15, Night.lit(Color("cfe8d6")))
    var a := r.position + Vector2(28.0, 33.0)
    draw_colored_polygon(PackedVector2Array([a + dir * 16.0, a - dir * 2.0 + side * 14.0, a - dir * 2.0 + side * 5.0, a - dir * 16.0 + side * 5.0, a - dir * 16.0 - side * 5.0, a - dir * 2.0 - side * 5.0, a - dir * 2.0 - side * 14.0]), Night.lit(Color("f2f5f0")))

## World rect the camera can currently see, with a margin for tall sprites.
func _view_rect() -> Rect2:
    var half := get_viewport_rect().size * 0.5
    if is_instance_valid(camera):
        half /= camera.zoom
    var center := camera.get_screen_center_position() if is_instance_valid(camera) and camera.is_inside_tree() else rep_pos
    return Rect2(center - half, half * 2.0).grow_individual(160.0, 120.0, 160.0, 260.0)

## Scenery on a claim disappears once that site's compound covers it, and on
## an open lot once a business is started there.
func _prop_cleared(p: Dictionary) -> bool:
    if _lot_cleared(int(p.get("lot", -1))):
        return true
    var plot := int(p.get("plot", -1))
    if plot < 0 or plot >= site_plans.size():
        return false
    var plan: Dictionary = site_plans[plot]
    if not bool(plan.get("claimed", false)):
        return false
    if p.has("ground"):
        return (plan["dev"] as Rect2).grow(10.0).intersects(p["ground"])
    return (plan["dev"] as Rect2).grow(10.0).has_point(p["base"])

func _site_claimed(i: int) -> bool:
    return i < site_plans.size() and bool((site_plans[i] as Dictionary).get("claimed", false))

## Where a plot's sign stands: on the verge beside its drive. North plots:
## on the verge below the fence; south plots: just outside the fence, the
## board standing in front of the road.
func _plot_sign_base(plot: Rect2, axes: Vector2, drive_x: float) -> Vector2:
    var x := drive_x + axes.x * 190.0
    var y := plot.end.y + 98.0 if axes.y < 0.0 else plot.position.y - 8.0
    return Vector2(roundf(x), roundf(y))

func _site_sign_base(i: int) -> Vector2:
    var def: Dictionary = Catalog.site_def(i)
    var plot: Rect2 = def["rect"]
    var axes: Vector2 = def["axes"]
    var drive_x := (plot.end.x if axes.x < 0.0 else plot.position.x) + axes.x * 28.0
    if _site_claimed(i):
        drive_x = ((site_plans[i] as Dictionary)["drive"] as Rect2).get_center().x
    return _plot_sign_base(plot, axes, drive_x)

func _facility_drive_x(fi: int) -> float:
    var k := facility_ids.find(fi)
    var plan: Dictionary = site_plans[facility_base + k] if k >= 0 and facility_base + k < site_plans.size() else {}
    if plan.has("drive"):
        return (plan["drive"] as Rect2).get_center().x
    var f: Dictionary = Corner.FACILITIES[fi]
    var r: Rect2 = f["rect"]
    return (r.end.x if Vector2(f["axes"]).x < 0.0 else r.position.x) + Vector2(f["axes"]).x * 28.0

func _draw_site_sign(i: int, font: Font) -> void:
    var base := _site_sign_base(i)
    if not _view_rect().has_point(base):
        return
    var def: Dictionary = Catalog.site_def(i)
    var name_text := String(def["name"])
    var near := (def["rect"] as Rect2).grow(INTERACT_PAD).has_point(rep_pos)
    var cap := Sites.format_mw(float(world.call("rgn_site_cap", i))) if world != null else "10 GW"
    if not _site_claimed(i):
        SiteCampus.draw_site_sign(self, font, base, "%s  •  FOR SALE" % name_text, "%s  •  up to %s  •  press E to buy or lease" % [String(def.get("seller", "Open land")), cap], Color("ffcf72"), near)
        return
    var live := 0.0
    var total := float((site_plans[i] as Dictionary).get("total_mw", 0.0))
    var grid := 0.0
    var leased := false
    if world != null:
        live = float(world.call("rgn_site_mw", i, false))
        var site: Dictionary = world.call("rgn_site", i)
        grid = float(site.get("grid_limit_mw", 0.0))
        leased = String(site.get("land", "own")) == "lease"
    var line := "%s live  •  grid %s  •  cap %s" % [Sites.format_mw(live), Sites.format_mw(grid), cap]
    if total - live > 0.01:
        line += "  •  %s building" % Sites.format_mw(total - live)
    SiteCampus.draw_site_sign(self, font, base, "%s%s" % [name_text, "  •  LEASED LAND" if leased else ""], line, Color("64ff8c"), near)

## An open lot's sign: for sale, yours and empty, coming soon, or the
## business's name and what it makes a month.
func _draw_lot_sign(k: int, font: Font) -> void:
    var ld: Dictionary = lots[k]
    var base := LotCatalog.sign_base(ld)
    if not _view_rect().has_point(base):
        return
    var info: Dictionary = {"title": String(ld["name"]).to_upper(), "line": String(ld["owner"]), "state": "sale"}
    if world != null and world.has_method("rgn_lot_sign"):
        info = _said("lot " + String(ld["id"]), Callable(world, "rgn_lot_sign").bind(String(ld["id"])))
    var accent := Color("ffcf72")
    match String(info["state"]):
        "empty", "open":
            accent = Color("64ff8c")
        "building":
            accent = Color("ffb347")
    var near := (ld["rect"] as Rect2).grow(INTERACT_PAD).has_point(rep_pos)
    LotScenery.draw_sign(self, font, base, String(info["title"]), String(info["line"]), accent, near)

## A landmark's price or what it earns: a banner on a tower, a sign by
## everything else.
func _draw_landmark_sign(k: int, font: Font) -> void:
    var mark: Dictionary = landmarks[k]
    if world == null or not world.has_method("rgn_landmark_sign") or not _view_rect().intersects((mark["area"] as Rect2).grow(80.0)):
        return
    var info: Dictionary = world.call("rgn_landmark_sign", String(mark["id"]))
    var accent := Color("64ff8c") if String(info["state"]) == "open" else Color("ffcf72")
    var near := (mark["rect"] as Rect2).grow(INTERACT_PAD).has_point(rep_pos)
    if mark.has("sign"):
        LotScenery.draw_sign(self, font, mark["sign"], String(info["title"]), String(info["line"]), accent, near)
    else:
        LotScenery.draw_banner(self, font, Vector2(mark["piece"][1]) + Vector2(0.0, -96.0), String(info["title"]), String(info["line"]), accent, near)

## The name on a landmark: its own, or your company's once you own it.
func _landmark_named(p: Dictionary) -> Dictionary:
    if world == null or not world.has_method("rgn_landmark_owned"):
        return p
    var id := String(p["landmark"])
    var title := Landmarks.display_name(id, String(world.call("_rgn_company")), bool(world.call("rgn_landmark_owned", id)))
    if title == "":
        return p
    var out := p.duplicate()
    out["text" if String(p["kind"]) == "monument" else "name"] = title
    return out

func _draw_facility_sign(b: Dictionary, font: Font) -> void:
    var fi := int(b["facility_idx"])
    var f: Dictionary = Corner.FACILITIES[fi]
    var base := _plot_sign_base(b["rect"], f["axes"], _facility_drive_x(fi))
    if not _view_rect().has_point(base):
        return
    var open := 0
    if world != null:
        for j in range((f["pods"] as Array).size()):
            if bool((world.call("rgn_facility_pod", fi, j) as Dictionary).get("open", false)):
                open += 1
    var line := "%s  •  %s" % [String(f["operator"]), ("%d pods open  •  press E" % open) if open > 0 else "fully let"]
    SiteCampus.draw_site_sign(self, font, base, String(f["name"]), line, Color("ff7ab8"), (b["rect"] as Rect2).grow(INTERACT_PAD).has_point(rep_pos))

func _draw_prop(piece: Dictionary) -> void:
    if Night.on() and piece.has("shadow") and (piece["shadow"] as Rect2).size.x > 60.0:
        Night.hide((piece["shadow"] as Rect2).grow(-8.0))
    _draw_prop_day(piece)
    if Night.on():
        var lit := piece
        if not port_state.is_empty() and String(piece["kind"]) == "crane":
            lit = piece.duplicate()
            lit["cargo"] = (port_state["cranes"] as Array)[int(piece.get("crane", 0))]
        Night.dress(self, lit, float(port_state["t"]) if not port_state.is_empty() and String(piece["kind"]) in ["crane", "ship"] else float(Time.get_ticks_msec()) / 1000.0)

func _draw_prop_day(piece: Dictionary) -> void:
    var p := _landmark_named(piece) if piece.has("landmark") else piece
    match String(p["kind"]):
        "turbine":
            Scenery.draw_turbine(self, p["base"], float(p.get("phase", 0.0)))
        "pumpjack":
            Scenery.draw_pumpjack(self, p["base"], int(p.get("facing", 2)))
        "flare":
            Scenery.draw_flare(self, p["base"], float(p.get("phase", 0.0)))
        "drift":
            Scenery.draw_drift(self, p["base"], float(p.get("size", 60.0)))
        "tree", "lamp":
            Scenery.draw_tree(self, p["texture"], p["base"])
        "fountain":
            Scenery.draw_fountain(self, p["base"], float(p.get("radius", 60.0)))
        "flag":
            Scenery.draw_flag(self, p["base"], Color(p.get("color", Color.WHITE)))
        "bench":
            Scenery.draw_bench(self, p["base"])
        "planter":
            Scenery.draw_planter(self, p["base"], p.get("texture"))
        "monument":
            Scenery.draw_monument(self, ThemeDB.fallback_font, p["base"], String(p.get("text", "")), Color(p.get("color", Color.WHITE)))
        _:
            if LotScenery.KINDS.has(String(p["kind"])):
                LotScenery.draw(self, p, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font)
            elif FrontierScenery.KINDS.has(String(p["kind"])):
                FrontierScenery.draw(self, p, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font)
            elif HubScenery.KINDS.has(String(p["kind"])):
                var hp := p
                if p.has("tech_idx") and world != null:
                    # A partner sign shows whether its deal is signed.
                    hp = p.duplicate()
                    hp["signed"] = bool((_w("rgn_tech_info", [int(p["tech_idx"])]) as Dictionary).get("signed", false))
                HubScenery.draw(self, hp, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font)
            elif PortScenery.KINDS.has(String(p["kind"])):
                var pk := String(p["kind"])
                if not port_state.is_empty() and pk in ["crane", "ship", "hold"]:
                    # Cranes, the ship and the hold draw the cargo where
                    # port_cargo.gd says it is this frame.
                    var pd: Dictionary = p.duplicate()
                    match pk:
                        "crane":
                            pd["cargo"] = (port_state["cranes"] as Array)[int(p.get("crane", 0))]
                        "ship":
                            pd["cargo"] = port_state
                        "hold":
                            pd["boxes"] = ((port_state["hold"] as Array)[int(p.get("slot", 0))] as Array).duplicate()
                    PortScenery.draw(self, pd, float(port_state["t"]), ThemeDB.fallback_font)
                else:
                    PortScenery.draw(self, p, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font)
            elif GridScenery.KINDS.has(String(p["kind"])):
                var lines: Array = []
                if String(p["kind"]) == "board":
                    var feed := String(p.get("feed", ""))
                    lines = _said("board " + feed, _board_lines.bind(feed))
                GridScenery.draw(self, p, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font, lines)
            elif RidgeScenery.KINDS.has(String(p["kind"])):
                var d := p
                if String(p["kind"]) == "logo_sign" and world != null:
                    # The partner's live name, sector and whether its deal is signed.
                    var info: Dictionary = _w("rgn_partner_info", [int(p["partner_idx"])])
                    d = p.duplicate()
                    d["name"] = String(info.get("name", ""))
                    d["sector"] = String(info.get("sector", ""))
                    d["signed"] = bool(info.get("signed", false))
                RidgeScenery.draw(self, d, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font)
            elif CityScenery.KINDS.has(String(p["kind"])):
                CityScenery.draw(self, p, float(Time.get_ticks_msec()) / 1000.0, ThemeDB.fallback_font)

## What a board or a lot's sign says. The company's books take a while to work
## it out, so it is asked a few times a second and not for every frame, and not
## for all signs in the same frame.
var said := {}

func _said(key: String, ask: Callable) -> Variant:
    var now := Time.get_ticks_msec()
    var last: Variant = said.get(key)
    if last == null or now >= int(last[0]):
        last = [now + 400 + absi(key.hash()) % 200, ask.call()]
        said[key] = last
    return last[1]

## Live text for the Grid & Government boards. "market": the power price
## now, cycling through what each frontier biome pays, and the player's
## contract. "grid": demand response and the player's energized load.
func _board_lines(feed: String) -> Array:
    var amber := Color("ffb347")
    var green := Color("64ff8c")
    var dim := Color("9fb3b8")
    if feed in ["rates", "chips", "cooling", "partners"]:
        return _ridge_board_lines(feed)
    if feed in ["land", "hosting"] or feed.begins_with("tech_"):
        return _hub_board_lines(feed)
    if feed == "btc":
        return _btc_board_lines()
    if world == null or not world.has_method("rgn_power_board"):
        return [{"text": "NO SIGNAL", "color": dim, "size": 15}]
    var board: Dictionary = world.call("rgn_power_board")
    var market := float(board["market"])
    match feed:
        "market":
            var t := float(Time.get_ticks_msec()) / 1000.0
            var biomes: Array = Catalog.BIOMES
            var bi: Dictionary = biomes[int(t / 2.5) % biomes.size()]
            var mine := "YOUR POWER: FIXED $%.3f until %s" % [float(board["fixed"]), String(board["fixed_until"])] if float(board["fixed"]) > 0.0 else "YOUR POWER: MARKET PRICE"
            return [
                {"text": "MARKET  $%.3f / kWh" % market, "color": amber, "size": 16},
                {"text": "%s  $%.3f / kWh" % [String(bi["name"]).to_upper(), market * float(bi["power"])], "color": Color("8fd3ff"), "size": 12},
                {"text": mine, "color": green if float(board["fixed"]) > 0.0 else dim, "size": 12},
            ]
        "grid":
            var mw := float(world.call("rgn_energized_site_mw")) if world.has_method("rgn_energized_site_mw") else 0.0
            var enrolled := bool(board["dr"])
            return [
                {"text": "DEMAND RESPONSE: %s" % ("ENROLLED" if enrolled else "OPEN"), "color": green if enrolled else amber, "size": 15},
                {"text": "Curtail on peaks, paid $%d / MW-day" % int(board["dr_rate"]), "color": Color("8fd3ff"), "size": 12},
                {"text": "Your sites: %s energized" % Sites.format_mw(mw), "color": dim, "size": 12},
            ]
    return []

## Live text for Partner Ridge's boards. "rates": the Fed rate, the best
## lender the company qualifies for, and its debt. "chips": the chip
## programme's level and next step. "cooling": the cooling level and next
## upgrade. "partners": deals signed, cycling through each partner.
func _ridge_board_lines(feed: String) -> Array:
    var amber := Color("ffb347")
    var green := Color("64ff8c")
    var blue := Color("8fd3ff")
    var dim := Color("9fb3b8")
    if world == null or not world.has_method("rgn_ridge_board"):
        return [{"text": "NO SIGNAL", "color": dim, "size": 15}]
    var b: Dictionary = world.call("rgn_ridge_board")
    match feed:
        "rates":
            var offer := String(b["offer"])
            var debt := float(b["debt"])
            return [
                {"text": "FED RATE  %.2f%%" % (float(b["fed"]) * 100.0), "color": amber, "size": 15},
                {"text": "BEST LOAN %.2f%%  •  %s" % [float(b["offer_rate"]) * 100.0, offer.to_upper()] if offer != "" else "NO LENDER YET  •  grow your assets",
                    "color": blue if offer != "" else dim, "size": 12},
                {"text": "YOUR DEBT %s at %.2f%%  •  room %s" % [_w("_rgn_money", [debt]), float(b["debt_rate"]) * 100.0, _w("_rgn_money", [float(b["room"])])] if debt > 0.0
                    else "NO DEBT  •  can borrow %s" % _w("_rgn_money", [float(b["room"])]), "color": green if debt <= 0.0 else dim, "size": 12},
            ]
        "chips":
            var level := int(b["chip_level"])
            return [
                {"text": "CHIP PROGRAMME  LEVEL %d / 3" % level, "color": amber, "size": 15},
                {"text": "NEXT: %s  %s" % [String(b["chip_next"]).to_upper(), _w("_rgn_money", [float(b["chip_cost"])])] if level < 3 else "CAPTIVE FAB RUNNING",
                    "color": blue if level < 3 else green, "size": 12},
                {"text": "Machine discount now %d%%" % int(roundf(float(b["discount"]) * 100.0)), "color": dim, "size": 12},
            ]
        "cooling":
            var level := int(b["cooling_level"])
            return [
                {"text": "YOUR COOLING: %s" % String(b["cooling"]).to_upper(), "color": amber, "size": 15},
                {"text": "NEXT: %s  %s" % [String(b["cooling_next"]).to_upper(), _w("_rgn_money", [float(b["cooling_cost"])])] if level < 2 else "TOP TIER INSTALLED",
                    "color": blue if level < 2 else green, "size": 12},
                {"text": "Level %d / 2  •  better cooling, more uptime" % level, "color": dim, "size": 12},
            ]
        "partners":
            var t := float(Time.get_ticks_msec()) / 1000.0
            var n := int(b["partners"])
            var info: Dictionary = _w("rgn_partner_info", [int(t / 2.5) % maxi(1, n)])
            var signed := bool(info.get("signed", false))
            return [
                {"text": "DEALS SIGNED  %d / %d" % [int(b["signed"]), n], "color": amber, "size": 15},
                {"text": "%s  •  %s" % [String(info.get("name", "")).to_upper(), "SIGNED" if signed else _w("_rgn_money", [float(info.get("price", 0.0))])],
                    "color": green if signed else blue, "size": 12},
                {"text": String(info.get("boost", "")), "color": dim, "size": 12},
            ]
    return []

## Live text for the corner hubs' boards. "land": today's price per acre,
## cycling through each parcel here (for sale, or whose it is). "hosting":
## open pods across the exchange, cycling one at a time, and your deals.
## "tech_nw" / "tech_ne": partnerships signed in that hub, cycling each.
func _hub_board_lines(feed: String) -> Array:
    var amber := Color("ffb347")
    var green := Color("64ff8c")
    var blue := Color("8fd3ff")
    var dim := Color("9fb3b8")
    if world == null or not world.has_method("rgn_tech_info"):
        return [{"text": "NO SIGNAL", "color": dim, "size": 15}]
    var t := float(Time.get_ticks_msec()) / 1000.0
    match feed:
        "land":
            var ids: Array = Catalog.sites_in(region_id)
            var i := int(ids[int(t / 2.5) % ids.size()]) if not ids.is_empty() else 0
            var def: Dictionary = Catalog.site_def(i)
            var site: Dictionary = _w("rgn_site", [i])
            var line2 := ""
            var col := blue
            if not bool(site.get("claimed", false)):
                var lq: Dictionary = _w("rgn_lease_quote", [i])
                line2 = "%s  BUY %s  •  LEASE %s/yr" % [String(def["name"]), _w("_rgn_money", [float(_w("rgn_claim_cost", [i]))]), _w("_rgn_money", [float(lq["rent"])])]
            elif String(site.get("land", "own")) == "lease":
                line2 = "%s  LEASED TO YOU by %s" % [String(def["name"]), String(site.get("landlord", ""))]
                col = green
            else:
                line2 = "%s  YOURS  •  FREEHOLD" % String(def["name"])
                col = green
            return [
                {"text": "LAND  %s / %s" % [_w("_rgn_money", [Units.per_land(float(world.get("land_price_per_acre")))]), Units.land_unit().to_upper()], "color": amber, "size": 15},
                {"text": line2, "color": col, "size": 12},
                {"text": "Owner of record: %s" % ("you" if bool(site.get("claimed", false)) and String(site.get("land", "own")) != "lease" else String(def.get("seller", ""))), "color": dim, "size": 12},
            ]
        "hosting":
            var open: Array = []
            for fi in range(Corner.FACILITIES.size()):
                var f: Dictionary = Corner.FACILITIES[fi]
                for j in range((f["pods"] as Array).size()):
                    var pod: Dictionary = _w("rgn_facility_pod", [fi, j])
                    if bool(pod.get("open", false)):
                        open.append([f, pod])
            var deals: Array = world.get("rgn_deals")
            var line2 := "NO OPEN PODS  •  check back after the quarter"
            if not open.is_empty():
                var o: Array = open[int(t / 2.5) % open.size()]
                var od: Dictionary = o[1]
                var price := "$%.3f/kWh all-in" % float(od["price"]) if String(od["deal"]) == "vacant_host" else "%s/MW-mo + power" % _w("_rgn_money", [float(od["price"])])
                line2 = "%s  %s  •  %s" % [String((o[0] as Dictionary)["name"]), Sites.format_mw(float(od["mw"])), price]
            return [
                {"text": "OPEN PODS  %d" % open.size(), "color": amber, "size": 15},
                {"text": line2, "color": blue, "size": 12},
                {"text": "Your deals: %d  •  hosted and rented pods" % deals.size(), "color": green if not deals.is_empty() else dim, "size": 12},
            ]
        _ when feed.begins_with("tech_"):
            var hub := Catalog.NORTHWEST if feed == "tech_nw" else (Catalog.NORTHEAST if feed == "tech_ne" else feed.substr(5))
            var idx: Array = []
            var signed := 0
            for ti in range(Corner.TECH_PARTNERS.size()):
                if String(Corner.TECH_PARTNERS[ti]["hub"]) == hub:
                    idx.append(ti)
                    if bool((_w("rgn_tech_info", [ti]) as Dictionary).get("signed", false)):
                        signed += 1
            var info: Dictionary = _w("rgn_tech_info", [int(idx[int(t / 2.5) % idx.size()])])
            var is_signed := bool(info.get("signed", false))
            return [
                {"text": "PARTNERSHIPS SIGNED  %d / %d" % [signed, idx.size()], "color": amber, "size": 15},
                {"text": "%s  •  %s" % [String(info.get("name", "")).to_upper(), "SIGNED" if is_signed else _w("_rgn_money", [float(info.get("price", 0.0))])],
                    "color": green if is_signed else blue, "size": 12},
                {"text": String(info.get("boost", "")), "color": dim, "size": 12},
            ]
    return []

## Westgate's market board: the BTC price, the network and the
## next halving.
func _btc_board_lines() -> Array:
    if world == null:
        return [{"text": "NO SIGNAL", "color": Color("9fb3b8"), "size": 15}]
    var price := float(world.get("btc_price"))
    var eh := float(world.get("network_hashrate_th")) / 1000000.0
    var reward := float(world.get("block_subsidy_btc"))
    return [
        {"text": "BTC  $%s" % _group(int(round(price))), "color": Color("ffb347"), "size": 15},
        {"text": "NETWORK %.0f EH/s  •  SUBSIDY %.4f BTC" % [eh, reward], "color": Color("8fd3ff"), "size": 12},
        {"text": String(_w("rgn_next_event_label")) if world.has_method("rgn_next_event_label") else "", "color": Color("9fb3b8"), "size": 12},
    ]

func _draw_cast(person: int, cast_facing: String, pose: int, foot_pos: Vector2) -> void:
    if cast_texture == null:
        return
    var foot := foot_pos.round()
    Night.hide(Rect2(foot + Vector2(-20.0, -96.0), Vector2(40.0, 92.0)))
    Scenery.draw_person(self, cast_texture, Variants.cast_region(person, cast_facing, pose), Variants.world_rect(foot), foot)

## Name plate over the nearest building (bright) and the rest (dim), like
## HQ City's plates, so every building can be found from a distance.
func _draw_name_plates(font: Font, accent: Color) -> void:
    var near := _nearest_building()
    for b in buildings:
        var bd: Dictionary = b
        if not bd.has("foot"):
            continue
        var dest: Rect2 = Scenery.facility_parts(bd)["dest"]
        var highlighted := not near.is_empty() and String(near.get("id", "")) == String(bd.get("id", ""))
        Scenery.draw_name_plate(self, font, _building_name(bd), Vector2(dest.get_center().x, dest.position.y + 8.0), Color(bd.get("accent", accent)), highlighted)

## Flat region decor drawn on the ground layer (none yet: each region's
## landmarks are depth-sorted decor pieces from its layout).
func _draw_region_decor() -> void:
    pass

func _draw_building(b: Dictionary, font: Font, accent: Color) -> void:
    var r: Rect2 = b["rect"]
    var base: Color = b["color"]
    draw_rect(Rect2(r.position + Vector2(8.0, r.size.y - 6.0), Vector2(r.size.x - 4.0, 14.0)), Color(0.0, 0.0, 0.0, 0.3), true)
    draw_rect(r, base, true)
    draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.32)), base.lightened(0.18), true)
    draw_rect(r, base.darkened(0.5), false, 3.0)
    # Windows.
    var wy := r.position.y + r.size.y * 0.42
    while wy < r.end.y - 40.0:
        var wx := r.position.x + 18.0
        while wx < r.end.x - 30.0:
            draw_rect(Rect2(Vector2(wx, wy), Vector2(18.0, 12.0)), Color("9fd8ff") if _hash(int(wx), int(wy)) % 4 != 0 else Color("23323a"), true)
            wx += 32.0
        wy += 26.0
    var door := Vector2(r.get_center().x, r.end.y)
    draw_rect(Rect2(door - Vector2(18.0, 40.0), Vector2(36.0, 40.0)), Color("101820"), true)
    var near := (b["rect"] as Rect2).grow(INTERACT_PAD).has_point(rep_pos)
    draw_rect(Rect2(r.position + Vector2(-10.0, -36.0), Vector2(r.size.x + 20.0, 32.0)), Color(0.0, 0.0, 0.0, 0.65), true)
    draw_string(font, r.position + Vector2(-6.0, -13.0), _building_name(b), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 12.0, 19, accent if near else Color.WHITE)
    if near:
        draw_rect(r.grow(6.0), Color(accent.r, accent.g, accent.b, 0.8), false, 2.0)

func _draw_player() -> void:
    draw_set_transform(Vector2.ZERO)
    if is_instance_valid(fishing) and fishing.active():
        fishing.draw_figure(self)
        return
    var t := float(Time.get_ticks_msec()) / 1000.0
    var riding := String(world.call("vehicle_riding")) if world != null else ""
    if riding != "":
        Night.hide(Rect2(rep_pos + Vector2(-70.0, -96.0), Vector2(140.0, 86.0)) if facing in ["left", "right"] else Rect2(rep_pos + Vector2(-50.0, -110.0), Vector2(100.0, 100.0)))
        VehicleArt.draw_ride(self, rep_pos.round(), riding, facing, world.call("vehicle_color", riding), t, moving, player_texture, world.call("vehicle_driver_look"))
        Night.ride(rep_pos.round(), facing, riding, CarModels.SIDE.get(riding, {}), CarModels.ENDS.get(riding, {}))
        return
    # Identical to HQ City's _draw_player_figure: distance-synced walk frame,
    # eight-pose cycle with the passing bob, on-screen-size atlas, pixel-snapped feet.
    var pose := current_pose()
    var foot := rep_pos.round()
    Night.hide(Rect2(foot + Vector2(-20.0, -96.0), Vector2(40.0, 92.0)))
    var shadow := PackedVector2Array()
    for i in range(20):
        var a := TAU * float(i) / 20.0
        shadow.append(foot + Vector2(1.0, -2.0) + Vector2(cos(a) * 21.0, sin(a) * 6.0))
    draw_colored_polygon(shadow, Color(0.02, 0.03, 0.035, 0.28))
    if player_texture != null:
        var rect := Variants.world_rect(foot)
        if Variants.is_lifted_pose(pose):
            rect.position.y -= 1.0  # passing and up poses: the walk bob
        draw_texture_rect_region(player_texture, rect, Variants.display_region(facing, pose))
    else:
        draw_rect(Rect2(rep_pos - Vector2(12.0, 60.0), Vector2(24.0, 40.0)), Color("101923"), true)
        draw_rect(Rect2(rep_pos - Vector2(10.0, 80.0), Vector2(20.0, 20.0)), Color("c47b4c"), true)
        draw_rect(Rect2(rep_pos - Vector2(12.0, 20.0), Vector2(8.0, 20.0)), Color("070b11"), true)
        draw_rect(Rect2(rep_pos - Vector2(-4.0, 20.0), Vector2(8.0, 20.0)), Color("070b11"), true)

# ---------------------------------------------------------------------------
# v0.205 Your own vehicles
# ---------------------------------------------------------------------------

## A short note in the prompt bar (vehicle on/off messages).
func _flash(text: String) -> void:
    flash_text = text
    flash_time = 2.5
    if panel.visible:
        panel_msg.text = text

## v0.217 The market and service desk, opened over this map.
const OpsDesk = preload("res://scripts/ops_desk.gd")
var ops_desk: CanvasLayer
var runs_hud: Label

func _runs_hud() -> void:
    if not is_instance_valid(runs_hud):
        runs_hud = Label.new()
        runs_hud.position = Vector2(300.0, 118.0)
        runs_hud.size = Vector2(840.0, 24.0)
        runs_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        runs_hud.add_theme_font_size_override("font_size", 14)
        runs_hud.add_theme_color_override("font_color", Color("ffcf72"))
        runs_hud.add_theme_color_override("font_outline_color", Color.BLACK)
        runs_hud.add_theme_constant_override("outline_size", 5)
        runs_hud.set_meta("neon_skip", true)
        ui.add_child(runs_hud)
    runs_hud.text = String(world.call("runs_status_line"))

func open_ops_desk(which: String) -> void:
    if world == null:
        return
    if not is_instance_valid(ops_desk):
        ops_desk = OpsDesk.new(world)
        add_child(ops_desk)
    ops_desk.call("open", which)

## v0.218 The picture shop catalog, over the map.
const ShopCatalog = preload("res://scripts/shop_catalog.gd")
var shop_catalog: CanvasLayer

func open_shop_catalog(category: String = "") -> void:
    if world == null:
        return
    if not is_instance_valid(shop_catalog):
        shop_catalog = ShopCatalog.new(world)
        add_child(shop_catalog)
    shop_catalog.call("open", category)

## v0.221 The financial leaderboard, over the map.
const Leaderboard = preload("res://scripts/leaderboard.gd")
var leaderboard: CanvasLayer

func open_leaderboard() -> void:
    if world == null:
        return
    if not is_instance_valid(leaderboard):
        leaderboard = Leaderboard.new()
        add_child(leaderboard)
        leaderboard.call("setup", world)
    leaderboard.call("open")

func open_vehicle_shop() -> void:
    if world == null:
        return
    if not is_instance_valid(vehicle_shop):
        vehicle_shop = VehicleShop.new(world)
        add_child(vehicle_shop)
    vehicle_shop.call("open")

func debug_region_ready() -> bool:
    return Catalog.REGIONS.has(region_id) and not buildings.is_empty() and is_instance_valid(panel)

## v0.222 The stock desk, over the map.
const StockDesk = preload("res://scripts/stock_desk.gd")
var stock_desk: CanvasLayer

func open_stock_desk(tab: String = "") -> void:
    if world == null:
        return
    if not is_instance_valid(stock_desk):
        stock_desk = StockDesk.new()
        add_child(stock_desk)
        stock_desk.call("setup", world)
    stock_desk.call("open", tab)

## v0.223 The HASHWIRE desk and your company name, over the map.
const NewsDesk = preload("res://scripts/news_desk.gd")
var news_desk: CanvasLayer

## v0.232 Company ratings, the research program and the scouting book.
const Research = preload("res://systems/research_program.gd")
const ImpactDesk = preload("res://scripts/impact_desk.gd")
var impact_desk: CanvasLayer

func open_impact_desk(tab: String = "", person: String = "") -> void:
    if world == null:
        return
    if not is_instance_valid(impact_desk):
        impact_desk = ImpactDesk.new()
        add_child(impact_desk)
        impact_desk.call("setup", world)
    impact_desk.call("open", tab, person)

## Desks that live on HQ City, opened over a region map from the
## Westlands buildings. Each is built once against the live company.
const PoolDesk = preload("res://scripts/pool_desk.gd")
const OmDesk = preload("res://scripts/om_desk.gd")
const ChipLab = preload("res://scripts/chip_lab.gd")
const CareerDesk = preload("res://scripts/career_desk.gd")
const FranchisePanel = preload("res://scripts/franchise_panel.gd")
var world_desks: Dictionary = {}

func _world_desk(key: String, script: GDScript, tab: String) -> void:
    if world == null:
        return
    var desk: CanvasLayer = world_desks.get(key)
    if not is_instance_valid(desk):
        desk = script.new()
        add_child(desk)
        desk.call("setup", world)
        world_desks[key] = desk
    desk.call("open", tab)

func open_pool_desk(tab: String = "") -> void:
    _world_desk("pool", PoolDesk, tab)

func open_om_desk(tab: String = "") -> void:
    _world_desk("om", OmDesk, tab)

func open_chip_lab(tab: String = "") -> void:
    _world_desk("chip", ChipLab, tab)

func open_franchise_desk(tab: String = "") -> void:
    if world != null and world.has_method("franchise_ensure"):
        world.call("franchise_ensure")
    _world_desk("franchise", FranchisePanel, tab)

func open_career_desk(tab: String = "") -> void:
    _world_desk("career", CareerDesk, tab)

func open_news_desk(tab: String = "", cat: String = "") -> void:
    if world == null:
        return
    if not is_instance_valid(news_desk):
        news_desk = NewsDesk.new()
        add_child(news_desk)
        news_desk.call("setup", world)
    news_desk.call("open", tab, cat)

# ---------------------------------------------------------------------------
# Fishing (systems/fishing.gd, scripts/fishing_spot.gd): this map is its host
# ---------------------------------------------------------------------------

const FishingSpot = preload("res://scripts/fishing_spot.gd")
const FishingDesk = preload("res://scripts/fishing_desk.gd")
var fishing: Node

## Runs the fishing and returns the walk for this frame: none while seated.
func _fishing_process(motion: Vector2, delta: float) -> Vector2:
    if world == null or not world.has_method("fishing_state"):
        return motion
    if fishing == null:
        fishing = FishingSpot.new()
        add_child(fishing)
        fishing.setup(self)
    var desk: CanvasLayer = world_desks.get("fishing")
    if is_instance_valid(desk) and desk.visible:
        return Vector2.ZERO
    var seated: bool = fishing.active()
    fishing.advance(delta, motion != Vector2.ZERO)
    return Vector2.ZERO if seated else motion

func fishing_open_box(tab: String = "") -> void:
    var fresh := not is_instance_valid(world_desks.get("fishing"))
    _world_desk("fishing", FishingDesk, tab)
    if fresh:
        (world_desks["fishing"] as CanvasLayer).visibility_changed.connect(func() -> void:
            if is_instance_valid(fishing):
                fishing.retackle())

func fishing_world() -> Node:
    return world

func fishing_foot() -> Vector2:
    return rep_pos

func fishing_facing() -> String:
    return facing

func fishing_place(foot: Vector2, way: String) -> void:
    walker.halt()
    rep_pos = foot
    facing = way
    walker.facing = way
    moving = false

## What there is to fish in at a point: open water that nothing is built over,
## or the ice of a frozen lake.
func fishing_water_at(point: Vector2) -> String:
    if not Rect2(Vector2(0.0, -HUD_TOP_PAD), map_size + Vector2(0.0, HUD_TOP_PAD)).has_point(point):
        return ""
    var near: Dictionary = _fishing_rects(rep_pos if point.distance_to(rep_pos) < FISHING_NEAR else point)
    for w in near["water"]:
        if (w[0] as Rect2).has_point(point):
            return "" if _in_any(point, near["built"]) else _fishing_kind(int(w[1]))
    return "ice" if _in_any(point, near["ice"]) else ""

const FISHING_NEAR := 300.0
var fishing_built: Array = []
var fishing_near := {}
var fishing_near_at := Vector2.INF

## The water, the ice and what is built within reach of a point. A river is a
## hundred thin rectangles, so they are only sorted out once in a while.
func _fishing_rects(at: Vector2) -> Dictionary:
    if not fishing_near.is_empty() and at.distance_to(fishing_near_at) < 40.0:
        return fishing_near
    if fishing_built.is_empty():
        fishing_built = RegionWater.built_rects(layout)
    var reach := Rect2(at, Vector2.ZERO).grow(FISHING_NEAR + 60.0)
    var here := func(r: Rect2) -> bool: return r.intersects(reach)
    var water: Array = []
    var all: Array = layout.get("water", [])
    for i in range(all.size()):
        if here.call(all[i]):
            water.append([all[i], i])
    fishing_near = {"water": water, "ice": (layout.get("ice", []) as Array).filter(here), "built": fishing_built.filter(here)}
    fishing_near_at = at
    return fishing_near

## A layout may name its fish ("water_fish", one for each water rect);
## otherwise the sea, a current or neither tells.
func _fishing_kind(index: int) -> String:
    var named: Array = layout.get("water_fish", [])
    if index < named.size():
        return String(named[index])
    if float(layout.get("water_sea", 0.0)) > 0.3:
        return "harbour"
    var flow: Variant = layout.get("water_flow", Vector2.ZERO)
    return "river" if ((flow as Array)[index] if flow is Array else flow) != Vector2.ZERO else "lake"

func fishing_can_stand(foot: Vector2) -> bool:
    return world_is_walkable(foot)

func fishing_free() -> bool:
    if panel.visible or world_map.visible or SceneManager.is_transitioning():
        return false
    for desk in [ops_desk, shop_catalog, leaderboard, stock_desk, news_desk, impact_desk]:
        if is_instance_valid(desk) and desk.visible:
            return false
    for key in world_desks:
        if is_instance_valid(world_desks[key]) and (world_desks[key] as CanvasLayer).visible and String(key) != "fishing":
            return false
    return true

func fishing_atlas() -> Texture2D:
    return player_texture

func fishing_say(text: String) -> void:
    _flash(text)
