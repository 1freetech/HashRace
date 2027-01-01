extends RefCounted
class_name HashRaceWestCatalog

const Scenery = preload("res://scripts/region_scenery.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")
const Corner = preload("res://scripts/corner_catalog.gd")

# The Westlands: nine regions west of Neon Bay and the old 3 x 3 map
# (the board is 7 x 3). Every place is here for a reason a real miner would know, or
# because the game already had the system but nowhere on the map to walk to:
#
#   OLD STATION     a retired coal plant: its 500 MW grid connection is still
#                   live, so the yard builds big and cheap (Greenidge-style).
#   EMBER CALDERA   geothermal steam under a volcano: firm, cheap, green power.
#   CASCADE DAM     a hydro dam and its public utility (fixed-price contracts).
#   SUNBASIN SOLAR  curtailed midday solar; the solar dispatch pays miners to
#                   switch off when the grid is short (demand response).
#   CANYON POLYTECH the university: research, the chip lab, staff and repairs.
#   WESTGATE        the city: stock exchange, the HASHWIRE newsroom, the
#                   mining-pool HQ and the league tower.
#   MESQUITE GAS HUB a pipeline hub where gas sometimes trades below zero.
#   BLACKROCK LANDFILL landfill methane and the e-waste recycler.
#   IRONWORKS       the rail freight yard, motor row, the parts depot and the
#                   field-service depot.
#
# Each map uses the hub plan: a main street across the middle, buildings on
# its north side, land or a downtown on its south side, and a lane up and/or
# down to the next region.

const OLDSTATION := "oldstation"
const CALDERA := "caldera"
const CASCADE := "cascade"
const SUNBASIN := "sunbasin"
const POLYTECH := "polytech"
const WESTGATE := "westgate"
const GASHUB := "gashub"
const LANDFILL := "landfill"
const IRONWORKS := "ironworks"

const IDS: Array = [OLDSTATION, CALDERA, CASCADE, SUNBASIN, POLYTECH, WESTGATE, GASHUB, LANDFILL, IRONWORKS]

## Board cell of each Westlands region (columns 0-2 of the 7 x 3 board).
const CELLS := {
    "oldstation": Vector2i(0, 0), "caldera": Vector2i(1, 0), "cascade": Vector2i(2, 0),
    "sunbasin": Vector2i(0, 1), "polytech": Vector2i(1, 1), "westgate": Vector2i(2, 1),
    "gashub": Vector2i(0, 2), "landfill": Vector2i(1, 2), "ironworks": Vector2i(2, 2),
}
## Neon Bay's districts, east of column 2, row by row.
const EAST_OF: Array = ["neonheights", "neoncore", "neonfoundry"]

## Names, colours and blurbs are in region_catalog.gd REGIONS.

## v0.236 the maps run further south: a second street (South Road) with
## two more parcels below it, so every Westlands map sells four plots.
const SIZE := Vector2(3600.0, 3580.0)
const ROAD_Y := 1100.0
const SOUTH_Y := 2280.0
const LANE_X := 1768.0

static func has(region_id: String) -> bool:
    return CELLS.has(region_id)

## The region at board cell c, old map included.
static func at_cell(c: Vector2i) -> String:
    if c.x == 3 and c.y >= 0 and c.y < 3:
        return String(EAST_OF[c.y])
    for id: String in CELLS:
        if CELLS[id] == c:
            return id
    return ""

## Roads between neighbouring Westlands regions, and on into Neon Bay.
static func links() -> Array:
    var out: Array = []
    for id: String in IDS:
        var c: Vector2i = CELLS[id]
        out.append([id, at_cell(c + Vector2i(1, 0))])
        if c.y < 2:
            out.append([id, at_cell(c + Vector2i(0, 1))])
    return out

static func _lane_up(region_id: String) -> bool:
    return (CELLS[region_id] as Vector2i).y > 0

static func _lane_down(region_id: String) -> bool:
    return (CELLS[region_id] as Vector2i).y < 2

## Main street east (toward Neon Bay and HQ City) first, then west, then the lane.
static func gates(region_id: String) -> Array:
    if not has(region_id):
        return []
    var c: Vector2i = CELLS[region_id]
    var mid := ROAD_Y + 32.0
    var lane := LANE_X + 32.0
    var out: Array = [{"pos": Vector2(SIZE.x - 60.0, mid), "to": at_cell(c + Vector2i(1, 0)), "dir": Vector2.RIGHT}]
    if c.x > 0:
        out.append({"pos": Vector2(60.0, mid), "to": at_cell(c - Vector2i(1, 0)), "dir": Vector2.LEFT})
    if c.y > 0:
        out.append({"pos": Vector2(lane, 64.0), "to": at_cell(c - Vector2i(0, 1)), "dir": Vector2.UP, "sign": Vector2(2030.0, 270.0)})
    if c.y < 2:
        out.append({"pos": Vector2(lane, SIZE.y - 60.0), "to": at_cell(c + Vector2i(0, 1)), "dir": Vector2.DOWN})
    return out

# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

## One building on the north side of the main street. spec = [id, kind,
## name, x, frame, variant, accent, width].
static func _b(spec: Array) -> Dictionary:
    var w := float(spec[7]) if spec.size() > 7 else Corner.HQ_SERVICE_W
    return Corner._facility({"id": String(spec[0]), "kind": String(spec[1]), "name": String(spec[2]), "accent": Color(spec[6]), "color": Color("4d5a66")},
        Vector2(float(spec[3]), ROAD_Y - 48.0), w, int(spec[4]), ROAD_Y - Scenery.WALK_W, int(spec[5]))

static func _tech(id: String, x: float, frame: int, variant: int = 0) -> Dictionary:
    var i := Corner.tech_index(id)
    var tp: Dictionary = Corner.TECH_PARTNERS[i]
    return Corner._facility({"id": "tech_%s" % id, "kind": "tech", "tech_idx": i, "name": String(tp["name"]).to_upper(),
        "accent": tp["accent"], "color": Color("4d6d8a")},
        Vector2(x, ROAD_Y - 48.0), Corner.HQ_PARTNER_W, frame, ROAD_Y - Scenery.WALK_W, variant)

const MAIN_W := 280.0

static func buildings(region_id: String) -> Array:
    match region_id:
        OLDSTATION:
            return [_b(["interconnect", "transformer_yard", "INTERCONNECT OFFICE", 520.0, FacilitySheet.FRAME_POWER_UTILITY, 2, "c8c0a0"])]
        CALDERA:
            return [_b(["caldera_land", "land_office", "CALDERA CO-OP", 520.0, FacilitySheet.FRAME_LAND_OFFICE, 0, "ff7a4a", MAIN_W]),
                _tech("magma", 1240.0, FacilitySheet.FRAME_POWER_UTILITY, 1)]
        CASCADE:
            return [_b(["pud", "contract_desk", "CASCADE PUD", 760.0, FacilitySheet.FRAME_POWER_UTILITY, 0, "6fd3ff", MAIN_W])]
        SUNBASIN:
            return [_b(["dispatch", "grid_operator", "SOLAR DISPATCH", 1200.0, FacilitySheet.FRAME_POWER_UTILITY, 1, "ffd84d", MAIN_W]),
                _tech("sunvault", 2420.0, FacilitySheet.FRAME_PARTNER_OFFICE, 2)]
        POLYTECH:
            return [_b(["institute", "research", "RESEARCH INSTITUTE", 460.0, FacilitySheet.FRAME_AI_LAB, 0, "7fe3ff", MAIN_W]),
                _b(["staff_office", "talent", "STAFF & CAREERS", 1180.0, FacilitySheet.FRAME_PARTNER_OFFICE, 1, "ffb347"]),
                _tech("boardfix", 2300.0, FacilitySheet.FRAME_MACHINE_MARKET, 0),
                _b(["chip_lab", "chip_lab", "POLYTECH CHIP LAB", 2980.0, FacilitySheet.FRAME_SEMICONDUCTOR_FAB, 0, "ffd166", MAIN_W])]
        WESTGATE:
            return [_b(["exchange", "stock_exchange", "WESTGATE STOCK EXCHANGE", 520.0, FacilitySheet.FRAME_BANK, 1, "64ff8c", MAIN_W]),
                _b(["newsroom", "newsroom", "HASHWIRE NEWSROOM", 1200.0, FacilitySheet.FRAME_AI_LAB, 2, "ff5a5a"]),
                _b(["pool_hq", "pool_hq", "MINING POOL HQ", 2360.0, FacilitySheet.FRAME_COMMAND_CENTER, 1, "7fe3ff", MAIN_W]),
                _b(["league", "league", "LEAGUE TOWER", 3040.0, FacilitySheet.FRAME_RIVAL_HQ, 2, "ffd84d", MAIN_W])]
        GASHUB:
            return [_tech("mesquite", 640.0, FacilitySheet.FRAME_POWER_UTILITY, 2)]
        LANDFILL:
            return [_b(["ewaste", "scrap", "E-WASTE RECYCLER", 460.0, FacilitySheet.FRAME_MACHINE_MARKET, 2, "b8d86a"]),
                _tech("vesper", 1260.0, FacilitySheet.FRAME_POWER_UTILITY, 0)]
        IRONWORKS:
            return [_b(["dealer", "dealer", "MOTOR ROW DEALER", 460.0, FacilitySheet.FRAME_MACHINE_MARKET, 1, "ffb347", MAIN_W]),
                _b(["parts", "parts", "PARTS DEPOT", 1140.0, FacilitySheet.FRAME_MACHINE_MARKET, 0, "52e7ff"]),
                _b(["service", "service_depot", "FIELD SERVICE DEPOT", 2320.0, FacilitySheet.FRAME_COMMAND_CENTER, 2, "ff9f6b", MAIN_W])]
    return []

# ---------------------------------------------------------------------------
# Layouts
# ---------------------------------------------------------------------------

## The street plan every Westlands map shares: the main street, the lane,
## forest along the top and bottom edges (gaps for the lane), lamps and
## traffic. Each region adds its own decor and ground on top.
static func _base(region_id: String, seed_value: int, grass: Color) -> Dictionary:
    var w := SIZE.x
    var road := Scenery.ROAD_W
    var roads: Array = [{"rect": Rect2(0.0, ROAD_Y, w, road), "dir": "h"}, {"rect": Rect2(0.0, SOUTH_Y, w, road), "dir": "h"}]
    var up := _lane_up(region_id)
    var down := _lane_down(region_id)
    # The lane always reaches South Road; it runs on off the map where
    # there is a region below.
    var top := -200.0 if up else ROAD_Y
    var bottom := SIZE.y + 10.0 if down else SOUTH_Y + road
    roads.append({"rect": Rect2(LANE_X, top, road, bottom - top), "dir": "v"})
    var forest: Array = []
    if up:
        forest.append(Rect2(0.0, -112.0, LANE_X - 40.0, 240.0))
        forest.append(Rect2(LANE_X + road + 40.0, -112.0, w - LANE_X - road - 40.0, 240.0))
    else:
        forest.append(Rect2(0.0, -112.0, w, 240.0))
    var foot := SIZE.y - 150.0
    if down:
        forest.append(Rect2(0.0, foot, LANE_X - 40.0, 200.0))
        forest.append(Rect2(LANE_X + road + 40.0, foot, w - LANE_X - road - 40.0, 200.0))
    else:
        forest.append(Rect2(0.0, foot, w, 200.0))
    var lane_verges: Array = []
    if down:
        lane_verges.append({"rect": Rect2(LANE_X - 80.0, ROAD_Y + 120.0, 56.0, 1000.0), "kinds": [0, 2], "density": 0.5})
        lane_verges.append({"rect": Rect2(LANE_X + road + 24.0, ROAD_Y + 120.0, 56.0, 1000.0), "kinds": [0, 2], "density": 0.5})
    return {
        "seed": seed_value,
        "grass": grass,
        "roads": roads,
        "forest": forest,
        "forest_kinds": [0, 2, 1, 0],
        "scatter": 0.03,
        "scatter_kinds": [0, 2, 3, 0],
        "scatter_zones": lane_verges,
        "keep_clear": [],
        "lamps": true,
        "walkers": 6,
        "fences": [],
        "decor": [],
        "people": [],
        "props": [],
        "lots": [],
        "plazas": [],
        "pavement": [],
        "trails": [],
        "traffic": Corner._traffic(ROAD_Y, ["car", "truck", "van"], ["car", "van", "truck"]) + _south_traffic(),
    }

## South Road's lighter traffic: work trucks out to the parcels.
static func _south_traffic() -> Array:
    return Corner._traffic(SOUTH_Y, ["truck", "van", "car"], ["car", "truck"], 2)

## A transmission line of pylons from x0 to x1 along y.
static func _pylons(decor: Array, x0: float, x1: float, y: float, step: float = 380.0, skip: Array = []) -> Array:
    var bases: Array = []
    var x := x0
    while x <= x1:
        var clear := true
        for s: float in skip:
            if absf(x - s) < 120.0:
                clear = false
        if clear:
            bases.append(Vector2(x, y))
            decor.append({"kind": "pylon", "pos": Vector2(x, y)})
        x += step
    return bases

## Survey stakes on the region's open parcels.
static func _stake_parcels(decor: Array, region_id: String) -> void:
    for pd in Corner.PARCELS:
        if String(pd["region"]) == region_id:
            Corner._stakes(decor, pd["rect"])

## Desert or rocky scatter over the land south of the street, off the
## roads, the parcels' corners, signs and site drives.
static func _south_scatter(decor: Array, region_id: String, kinds: Array, salt: int, step: float = 160.0) -> void:
    var clear: Array = [Rect2(0.0, ROAD_Y - 70.0, SIZE.x, Scenery.ROAD_W + 140.0), Rect2(0.0, SOUTH_Y - 70.0, SIZE.x, Scenery.ROAD_W + 140.0), Rect2(LANE_X - 60.0, -200.0, Scenery.ROAD_W + 120.0, SIZE.y + 400.0)]
    for pd in Corner.PARCELS + Corner.FACILITIES:
        if String(pd["region"]) != region_id:
            continue
        var r: Rect2 = pd["rect"]
        var axes: Vector2 = pd["axes"]
        for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
            clear.append(Rect2(c - Vector2(50.0, 50.0), Vector2(100.0, 100.0)))
        var sx := (r.end.x if axes.x < 0.0 else r.position.x) + axes.x * 218.0
        clear.append(Rect2(Vector2(sx - 230.0, r.position.y - 10.0), Vector2(460.0, 100.0)))
        var dx := (r.end.x if axes.x < 0.0 else r.position.x) + axes.x * 28.0
        clear.append(Rect2(Vector2(dx - 70.0, r.position.y - 120.0), Vector2(140.0, 280.0)))
    Corner._scatter(decor, Rect2(0.0, ROAD_Y + 140.0, SIZE.x, SIZE.y - ROAD_Y - 260.0), step, clear, salt, kinds)

## A live board on a pair of posts.
static func _board(decor: Array, x: float, y: float, feed: String, name: String, accent: Color) -> void:
    decor.append({"kind": "board", "pos": Vector2(x, y), "w": 280.0, "h": 72.0, "feed": feed, "name": name, "accent": accent})

static func layout(region_id: String) -> Dictionary:
    match region_id:
        OLDSTATION:
            return _oldstation()
        CALDERA:
            return _caldera()
        CASCADE:
            return _cascade()
        SUNBASIN:
            return _sunbasin()
        POLYTECH:
            return _polytech()
        WESTGATE:
            return _westgate()
        GASHUB:
            return _gashub()
        LANDFILL:
            return _landfill()
        IRONWORKS:
            return _ironworks()
    return {}

## Old Station: the retired Northfork coal plant behind the street (its
## boiler house and two stacks, the coal wagons still on the spur) and its
## live 500 MW switchyard; the Ash Pond Yard, the Old Coal Yard and Station
## 4's pods in the old turbine hall's yard south of the street.
static func _oldstation() -> Dictionary:
    var lay := _base(OLDSTATION, 83, Color("5b6150"))
    var decor: Array = lay["decor"]
    var yard := Rect2(2380.0, 560.0, 1080.0, 400.0)
    var fences: Array = []
    Corner._fence_box(fences, yard, 2860.0, 2940.0)
    decor.append({"kind": "turbine_hall", "pos": Vector2(1500.0, 880.0), "w": 560.0, "wall": 170.0, "roof": 70.0, "name": "NORTHFORK STATION  •  COAL UNITS RETIRED"})
    decor.append({"kind": "chimney", "pos": Vector2(1880.0, 720.0), "h": 340.0, "phase": 0.4})
    decor.append({"kind": "chimney", "pos": Vector2(2060.0, 740.0), "h": 300.0, "phase": 1.9})
    decor.append({"kind": "wagons", "pos": Vector2(480.0, 640.0), "count": 7, "sd": 3})
    decor.append({"kind": "wagons", "pos": Vector2(560.0, 470.0), "count": 6, "sd": 8})
    # The switchyard: breakers under the gantry, the control house.
    decor.append({"kind": "gantry", "pos": Vector2(2900.0, 700.0), "span": 700.0, "h": 150.0, "drop": 710.0})
    for k in range(6):
        decor.append({"kind": "breaker", "pos": Vector2(2520.0 + float(k) * 150.0, 900.0), "up": 760.0})
    decor.append({"kind": "transformer", "pos": Vector2(2460.0, 900.0), "level": 2})
    decor.append({"kind": "control_house", "pos": Vector2(3300.0, 900.0), "w": 200.0, "h": 90.0, "name": "SWITCHYARD  •  500 MW"})
    decor.append({"kind": "danger_sign", "pos": Vector2(2560.0, yard.end.y + 1.0)})
    decor.append({"kind": "plate", "pos": Vector2(2700.0, yard.end.y + 1.0), "w": 300.0, "name": "NORTHFORK SWITCHYARD", "line": "Still energized  •  500 MW to the grid", "accent": Color("c8c0a0")})
    var line := _pylons(decor, 2500.0, 3500.0, 420.0, 330.0)
    _board(decor, 1040.0, 1000.0, "land", "OLD STATION  •  LAND", Color("c8c0a0"))
    _stake_parcels(decor, OLDSTATION)
    _south_scatter(decor, OLDSTATION, ["rock", "sage", "rock"], 83, 190.0)
    lay["fences"] = fences
    lay["lines"] = [line]
    lay["gravel"] = [Rect2(300.0, 420.0, 900.0, 260.0)]
    lay["pavement"] = [{"rect": yard, "kind": "concrete"}, {"rect": Rect2(1180.0, 720.0, 1000.0, 180.0), "kind": "concrete"}]
    lay["keep_clear"] = [yard.grow(16.0), Rect2(1160.0, 380.0, 1060.0, 540.0), Rect2(300.0, 380.0, 940.0, 340.0), Rect2(880.0, 900.0, 320.0, 140.0)]
    lay["traffic"] = Corner._traffic(ROAD_Y, ["truck", "car", "van"], ["car", "truck"], 2) + _south_traffic()
    lay["people"] = [{"pos": Vector2(1360.0, 1000.0), "facing": "up"}, {"pos": Vector2(3180.0, 1000.0), "facing": "left"}, {"pos": Vector2(700.0, 980.0), "facing": "right"}]
    return lay

## Ember Caldera: Ember Peak and its spire behind the Caldera Co-op and
## Magma Thermal; the Ember geothermal plant (turbine hall, steam vents,
## cooling towers) feeding a line east; the Steam Field and the Caldera Rim
## on lava rock south of the street.
static func _caldera() -> Dictionary:
    var lay := _base(CALDERA, 89, Color("6a5a48"))
    var decor: Array = lay["decor"]
    decor.append({"kind": "butte", "pos": Vector2(820.0, 700.0), "w": 1100.0, "h": 440.0, "sd": 3, "name": "EMBER PEAK"})
    decor.append({"kind": "butte", "pos": Vector2(1560.0, 600.0), "w": 240.0, "h": 260.0, "sd": 7, "spire": true})
    decor.append({"kind": "turbine_hall", "pos": Vector2(2500.0, 860.0), "w": 440.0, "wall": 130.0, "roof": 60.0, "name": "EMBER GEOTHERMAL  •  300 MW"})
    decor.append({"kind": "chimney", "pos": Vector2(2140.0, 760.0), "h": 150.0, "phase": 0.2})
    decor.append({"kind": "chimney", "pos": Vector2(2240.0, 640.0), "h": 120.0, "phase": 1.1})
    decor.append({"kind": "cooling_tower", "pos": Vector2(3000.0, 740.0), "w": 200.0, "h": 220.0, "phase": 0.6})
    decor.append({"kind": "cooling_tower", "pos": Vector2(3300.0, 820.0), "w": 160.0, "h": 180.0, "phase": 2.1})
    decor.append({"kind": "tech_sign", "pos": Vector2(1240.0 - 82.0, ROAD_Y - 16.0), "tech_idx": Corner.tech_index("magma")})
    var line := _pylons(decor, 2200.0, 3500.0, 420.0, 360.0)
    _board(decor, 1840.0 + 150.0, 1000.0, "land", "EMBER CALDERA  •  LAND", Color("ff7a4a"))
    _stake_parcels(decor, CALDERA)
    _south_scatter(decor, CALDERA, ["rock", "rock", "sage", "rock"], 89, 150.0)
    lay["lines"] = [line]
    lay["pavement"] = [{"rect": Rect2(2060.0, 820.0, 1400.0, 120.0), "kind": "concrete"}]
    lay["keep_clear"] = [Rect2(200.0, 200.0, 1520.0, 560.0), Rect2(2040.0, 300.0, 1520.0, 660.0), Rect2(1880.0, 900.0, 320.0, 140.0)]
    lay["scatter"] = 0.012
    lay["scatter_kinds"] = [3, 4, 3]
    lay["walkers"] = 3
    lay["people"] = [{"pos": Vector2(2300.0, 1000.0), "facing": "up"}, {"pos": Vector2(980.0, 1010.0), "facing": "right"}]
    return lay

## Cascade Dam: the reservoir in the north-west, the dam and its 1,200 MW
## powerhouse, the river running east under the woods and a line carrying
## the power away; the Cascade PUD office on the street. Tailrace Bench,
## Reservoir Point and Spillway Hosting south of the street.
static func _cascade() -> Dictionary:
    var lay := _base(CASCADE, 97, Color("4f8a55"))
    var decor: Array = lay["decor"]
    var lake := Rect2(-10.0, -200.0, 1340.0, 640.0)
    var river := Rect2(1374.0, 300.0, SIZE.x - 1364.0, 96.0)
    var dam := Rect2(1330.0, -40.0, 44.0, 470.0)
    decor.append({"kind": "dam", "pos": Vector2(dam.position.x + 22.0, dam.end.y), "rect": dam, "spill": river})
    decor.append({"kind": "powerhouse", "pos": Vector2(1580.0, 640.0), "w": 300.0, "name": "CASCADE HYDRO  •  1,200 MW", "intake": Vector2(dam.end.x, 420.0)})
    decor.append({"kind": "gantry", "pos": Vector2(2000.0, 700.0), "span": 300.0, "h": 150.0, "drop": 710.0})
    decor.append({"kind": "transformer", "pos": Vector2(1900.0, 840.0), "level": 2})
    decor.append({"kind": "transformer", "pos": Vector2(2100.0, 840.0), "level": 2})
    var line := _pylons(decor, 2300.0, 3500.0, 640.0, 300.0)
    decor.append({"kind": "cabin", "pos": Vector2(2700.0, 900.0), "w": 190.0, "sd": 2})
    decor.append({"kind": "deer", "pos": Vector2(3100.0, 880.0), "flip": false, "sd": 1})
    decor.append({"kind": "deer", "pos": Vector2(3180.0, 920.0), "flip": true, "sd": 4})
    for k in range(5):
        decor.append({"kind": "reeds", "pos": Vector2(200.0 + float(k) * 230.0, lake.end.y + 6.0), "sd": k})
    _board(decor, 1220.0, 1000.0, "land", "CASCADE DAM  •  LAND", Color("6fd3ff"))
    _stake_parcels(decor, CASCADE)
    lay["water"] = [lake, river]
    lay["water_flow"] = [Vector2.ZERO, Vector2(28.0, 0.0)]
    lay["water_fish"] = ["reservoir", "river"]
    lay["water_avoid"] = [lake.grow(30.0), river.grow(30.0)]
    lay["lines"] = [line]
    lay["forest"] = (lay["forest"] as Array) + [Rect2(2300.0, 420.0, 1300.0, 160.0), Rect2(3400.0, 1240.0, 200.0, 1000.0)]
    lay["scatter"] = 0.07
    lay["keep_clear"] = [Rect2(1300.0, 380.0, 1000.0, 560.0), Rect2(2540.0, 760.0, 360.0, 200.0), Rect2(1060.0, 900.0, 320.0, 140.0)]
    lay["people"] = [{"pos": Vector2(980.0, 1000.0), "facing": "left"}, {"pos": Vector2(1500.0, 760.0), "facing": "down"}, {"pos": Vector2(600.0, 600.0), "facing": "up"}]
    return lay

## Sunbasin Solar: rows of panels either side of the lane, the dispatch
## centre and Sunvault's battery yard on the street, the inverter station;
## Solar Flats and the Playa Edge on the sand south of the street.
static func _sunbasin() -> Dictionary:
    var lay := _base(SUNBASIN, 101, Color("c4a46c"))
    var decor: Array = lay["decor"]
    for spans: Array in [[160.0, 1660.0], [1940.0, 3480.0]]:
        var y := 300.0
        while y <= 760.0:
            decor.append({"kind": "pv_row", "pos": Vector2(float(spans[0]), y), "len": float(spans[1]) - float(spans[0]),
                "area": Rect2(Vector2(float(spans[0]), y - 50.0), Vector2(float(spans[1]) - float(spans[0]), 56.0))})
            y += 92.0
    for k in range(4):
        decor.append({"kind": "battery", "pos": Vector2(2700.0 + float(k) * 172.0, 960.0), "sd": k})
    decor.append({"kind": "kva", "pos": Vector2(1560.0, 950.0), "idx": 1, "w": 62.0})
    decor.append({"kind": "control_house", "pos": Vector2(660.0, 960.0), "w": 200.0, "h": 90.0, "name": "INVERTERS  •  800 MW"})
    decor.append({"kind": "tech_sign", "pos": Vector2(2420.0 - 82.0, ROAD_Y - 16.0), "tech_idx": Corner.tech_index("sunvault")})
    decor.append({"kind": "plate", "pos": Vector2(2960.0, 1000.0), "w": 260.0, "name": "SUNVAULT STORAGE", "line": "400 MW  •  1,600 MWh", "accent": Color("ffd84d")})
    _stake_parcels(decor, SUNBASIN)
    _south_scatter(decor, SUNBASIN, ["cactus", "sage", "sage", "rock"], 101, 150.0)
    lay["pavement"] = [{"rect": Rect2(2620.0, 880.0, 760.0, 100.0), "kind": "concrete"}]
    lay["keep_clear"] = [Rect2(140.0, 200.0, 1540.0, 620.0), Rect2(1920.0, 200.0, 1580.0, 620.0), Rect2(2600.0, 860.0, 800.0, 140.0), Rect2(500.0, 860.0, 300.0, 140.0)]
    lay["forest"] = []
    lay["scatter"] = 0.012
    lay["scatter_kinds"] = [4, 3, 4]
    lay["flowers"] = [Color("efe0a8"), Color("e0784a"), Color("d8c070")]
    lay["rural"] = true
    lay["walkers"] = 2
    lay["people"] = [{"pos": Vector2(900.0, 1000.0), "facing": "right"}, {"pos": Vector2(2600.0, 1010.0), "facing": "up"}]
    return lay

## Canyon Polytech: the campus behind the Research Institute, the staff
## office, Boardfix's repair lab and the chip lab (the bell tower, the
## materials lab, the court and the quad); the Research Park Lot and the
## campus green south of the street.
static func _polytech() -> Dictionary:
    var lay := _base(POLYTECH, 107, Color("5f9a55"))
    var decor: Array = lay["decor"]
    decor.append({"kind": "glass_tower", "pos": Vector2(460.0, 820.0), "w": 180.0, "h": 300.0, "style": "spire", "glass": "teal"})
    decor.append({"kind": "glass_tower", "pos": Vector2(820.0, 760.0), "w": 140.0, "h": 220.0, "style": "slant", "glass": "blue"})
    decor.append({"kind": "water_tower", "pos": Vector2(1500.0, 700.0), "h": 220.0, "name": "POLYTECH", "accent": Color("7fe3ff")})
    decor.append({"kind": "fab_hall", "pos": Vector2(2620.0, 760.0), "w": 360.0, "wall": 92.0, "roof": 80.0, "name": "BOARDFIX  •  REPAIR BENCHES"})
    decor.append({"kind": "fab_hall", "pos": Vector2(3240.0, 780.0), "w": 340.0, "wall": 92.0, "roof": 80.0, "name": "CLEAN ROOM  •  CHIP LAB"})
    var court := Rect2(2000.0, 420.0, 300.0, 180.0)
    decor.append({"kind": "court", "pos": court.position, "size": court.size, "color": Color("3f7f6a")})
    decor.append({"kind": "bike_rack", "pos": Vector2(1000.0, 1010.0), "n": 4, "sd": 1})
    decor.append({"kind": "food_truck", "pos": Vector2(1990.0, 1010.0), "name": "TERMINAL VELOCITY TACOS"})
    decor.append({"kind": "tech_sign", "pos": Vector2(2300.0 - 82.0, ROAD_Y - 16.0), "tech_idx": Corner.tech_index("boardfix")})
    # The campus green south of the street, with the quad and the gazebo.
    var quad := Rect2(420.0, 1400.0, 900.0, 520.0)
    decor.append({"kind": "gazebo", "pos": Vector2(870.0, 1720.0)})
    decor.append({"kind": "statue", "pos": Vector2(870.0, 1500.0), "flip": false})
    decor.append({"kind": "glass_tower", "pos": Vector2(300.0, 2100.0), "w": 160.0, "h": 260.0, "style": "slant", "glass": "teal"})
    decor.append({"kind": "glass_tower", "pos": Vector2(1460.0, 2120.0), "w": 160.0, "h": 240.0, "style": "spire", "glass": "blue"})
    decor.append({"kind": "trail_sign", "pos": Vector2(1400.0, 1340.0), "name": "CAMPUS GREEN", "line": "Students and staff only"})
    _stake_parcels(decor, POLYTECH)
    lay["plazas"] = [quad]
    lay["pavement"] = [{"rect": court.grow(14.0), "kind": "asphalt"}]
    lay["lots"] = [Rect2(1220.0, 860.0, 260.0, 140.0)]
    lay["keep_clear"] = [quad.grow(20.0), court.grow(30.0), Rect2(300.0, 400.0, 700.0, 460.0), Rect2(1360.0, 420.0, 300.0, 320.0),
        Rect2(2420.0, 560.0, 1080.0, 260.0), Rect2(180.0, 1780.0, 300.0, 360.0), Rect2(1340.0, 1800.0, 260.0, 360.0)]
    lay["walkers"] = 14
    lay["props"] = [
        {"kind": "fountain", "pos": Vector2(870.0, 1600.0), "radius": 48.0},
        {"kind": "bench", "pos": Vector2(700.0, 1620.0)},
        {"kind": "bench", "pos": Vector2(1040.0, 1620.0)},
        {"kind": "monument", "pos": Vector2(870.0, ROAD_Y + Scenery.ROAD_W + Scenery.WALK_W + 40.0), "text": "CANYON POLYTECH", "color": Color("7fe3ff")},
        {"kind": "flag", "pos": Vector2(560.0, 1430.0), "color": Color("7fe3ff")},
        {"kind": "flag", "pos": Vector2(1180.0, 1430.0), "color": Color("ffb347")},
    ]
    lay["people"] = [
        {"pos": Vector2(800.0, 1560.0), "facing": "right"}, {"pos": Vector2(940.0, 1560.0), "facing": "left"},
        {"pos": Vector2(1100.0, 1800.0), "facing": "up"}, {"pos": Vector2(2150.0, 660.0), "facing": "up"},
        {"pos": Vector2(2050.0, 1050.0), "facing": "up"}, {"pos": Vector2(1650.0, 1000.0), "facing": "down"},
    ]
    return lay

## Westgate: the stock exchange, the HASHWIRE newsroom and its mast, the
## mining-pool HQ and the league tower along Market Street with the
## skyline behind; downtown south of the street (City Square, towers,
## parking and the pool's server hall).
static func _westgate() -> Dictionary:
    var lay := _base(WESTGATE, 113, Color("4f7f55"))
    var decor: Array = lay["decor"]
    for spec: Array in [[260.0, 820.0, 150.0, 280.0, "slant", "blue"], [820.0, 760.0, 200.0, 380.0, "spire", "teal"],
            [1480.0, 800.0, 160.0, 300.0, "slant", "teal"], [2060.0, 790.0, 180.0, 360.0, "spire", "blue"],
            [2700.0, 780.0, 220.0, 420.0, "spire", "teal"], [3380.0, 820.0, 160.0, 300.0, "slant", "blue"]]:
        decor.append({"kind": "glass_tower", "pos": Vector2(float(spec[0]), float(spec[1])), "w": float(spec[2]), "h": float(spec[3]), "style": spec[4], "glass": spec[5]})
    decor.append({"kind": "radio_mast", "pos": Vector2(1420.0, 520.0)})
    _board(decor, 1980.0, 1000.0, "btc", "WESTGATE  •  MARKETS", Color("64ff8c"))
    # Downtown, south of Market Street.
    var square := Rect2(360.0, 1320.0, 1120.0, 560.0)
    var parking := Rect2(2000.0, 1300.0, 360.0, 140.0)
    decor.append({"kind": "data_center", "pos": Vector2(2900.0, 1720.0), "w": 760.0, "name": "POOL SERVERS  •  STRATUM", "accent": Color("7fe3ff")})
    decor.append({"kind": "glass_tower", "pos": Vector2(2180.0, 2140.0), "w": 200.0, "h": 360.0, "style": "spire", "glass": "blue"})
    decor.append({"kind": "glass_tower", "pos": Vector2(3300.0, 2160.0), "w": 180.0, "h": 300.0, "style": "slant", "glass": "teal"})
    decor.append({"kind": "food_truck", "pos": Vector2(1560.0, 1500.0), "name": "BLOCK REWARD BURGERS"})
    decor.append({"kind": "atm", "pos": Vector2(1540.0, 1360.0)})
    decor.append({"kind": "statue", "pos": Vector2(920.0, 1460.0), "flip": true})
    lay["plazas"] = [square]
    lay["lots"] = [parking, Rect2(560.0, 860.0, 200.0, 140.0)]
    lay["pavement"] = [{"rect": Rect2(2460.0, 1500.0, 900.0, 260.0), "kind": "concrete"}]
    lay["keep_clear"] = [square.grow(20.0), Rect2(2440.0, 1300.0, 960.0, 480.0), Rect2(1980.0, 1760.0, 420.0, 420.0), Rect2(3140.0, 1800.0, 360.0, 380.0),
        Rect2(100.0, 380.0, 3480.0, 480.0), Rect2(1840.0, 900.0, 300.0, 140.0)]
    lay["scatter"] = 0.03
    lay["walkers"] = 22
    lay["traffic"] = Corner._traffic(ROAD_Y, ["car", "bus", "van", "car"], ["car", "car", "van", "bus"], 4) + _south_traffic()
    lay["props"] = [
        {"kind": "fountain", "pos": Vector2(920.0, 1640.0), "radius": 64.0},
        {"kind": "monument", "pos": Vector2(920.0, ROAD_Y + Scenery.ROAD_W + Scenery.WALK_W + 40.0), "text": "WESTGATE", "color": Color("64ff8c")},
        {"kind": "bench", "pos": Vector2(700.0, 1680.0)}, {"kind": "bench", "pos": Vector2(1140.0, 1680.0)},
        {"kind": "planter", "pos": Vector2(500.0, 1360.0)}, {"kind": "planter", "pos": Vector2(1340.0, 1360.0)},
        {"kind": "lamp", "pos": Vector2(600.0, 1500.0)}, {"kind": "lamp", "pos": Vector2(1240.0, 1500.0)},
        {"kind": "flag", "pos": Vector2(420.0, 1400.0), "color": Color("64ff8c")}, {"kind": "flag", "pos": Vector2(1420.0, 1400.0), "color": Color("ffd84d")},
    ]
    lay["people"] = [
        {"pos": Vector2(820.0, 1600.0), "facing": "right"}, {"pos": Vector2(1020.0, 1600.0), "facing": "left"},
        {"pos": Vector2(1500.0, 1540.0), "facing": "right"}, {"pos": Vector2(900.0, 1800.0), "facing": "up"},
        {"pos": Vector2(2200.0, 1480.0), "facing": "left"}, {"pos": Vector2(480.0, 1040.0), "facing": "up"},
        {"pos": Vector2(3080.0, 1040.0), "facing": "up"}, {"pos": Vector2(1300.0, 1040.0), "facing": "left"},
    ]
    return lay

## Mesquite Gas Hub: the pipelines' compressor station (gensets, tanks and
## a flare), pumpjacks on the leases and a rig drilling; Mesquite
## Midstream's office on the street. Compressor Pad and Pipeline Row south.
static func _gashub() -> Dictionary:
    var lay := _base(GASHUB, 127, Color("a08a5c"))
    var decor: Array = lay["decor"]
    var station := Rect2(2300.0, 520.0, 1160.0, 420.0)
    var fences: Array = []
    Corner._fence_box(fences, station, 2840.0, 2920.0)
    for k in range(4):
        decor.append({"kind": "genset", "pos": Vector2(2440.0 + float(k) * 150.0, 720.0), "w": 120.0})
    decor.append({"kind": "oil_tanks", "pos": Vector2(3200.0, 900.0), "n": 2})
    decor.append({"kind": "tank", "pos": Vector2(3300.0, 700.0), "idx": 1, "w": 80.0})
    decor.append({"kind": "flare", "pos": Vector2(3400.0, 640.0), "phase": 0.3})
    decor.append({"kind": "plate", "pos": Vector2(2560.0, station.end.y + 1.0), "w": 280.0, "name": "MESQUITE HUB  •  COMPRESSORS", "line": "Six pipelines meet here", "accent": Color("ff9f4a")})
    for spec: Array in [[300.0, 520.0, 1], [700.0, 760.0, 2], [1080.0, 480.0, 3], [1460.0, 720.0, 1], [2060.0, 420.0, 2]]:
        decor.append({"kind": "pumpjack", "pos": Vector2(float(spec[0]), float(spec[1])), "facing": int(spec[2])})
    decor.append({"kind": "derrick", "pos": Vector2(1300.0, 360.0), "h": 300.0, "name": "MESQUITE 4"})
    decor.append({"kind": "flare", "pos": Vector2(900.0, 620.0), "phase": 1.4})
    decor.append({"kind": "tech_sign", "pos": Vector2(640.0 - 82.0, ROAD_Y - 16.0), "tech_idx": Corner.tech_index("mesquite")})
    _board(decor, 1240.0, 1000.0, "land", "MESQUITE HUB  •  LAND", Color("ff9f4a"))
    _stake_parcels(decor, GASHUB)
    _south_scatter(decor, GASHUB, ["sage", "cactus", "sage", "rock", "tumbleweed"], 127, 170.0)
    lay["fences"] = fences
    lay["pavement"] = [{"rect": station, "kind": "concrete"}]
    lay["gravel"] = [Rect2(1180.0, 300.0, 240.0, 100.0)]
    lay["trails"] = [{"rect": Rect2(0.0, 250.0, 2280.0, 40.0), "kind": "dirt"}]
    lay["keep_clear"] = [station.grow(20.0), Rect2(200.0, 300.0, 1980.0, 560.0), Rect2(1140.0, 900.0, 320.0, 140.0)]
    lay["forest"] = []
    lay["scatter"] = 0.012
    lay["scatter_kinds"] = [4, 3, 4]
    lay["rural"] = true
    lay["walkers"] = 2
    lay["traffic"] = Corner._traffic(ROAD_Y, ["tanker", "truck", "car"], ["truck", "tanker", "van"], 3) + _south_traffic()
    lay["people"] = [{"pos": Vector2(2880.0, 1000.0), "facing": "up"}, {"pos": Vector2(820.0, 1000.0), "facing": "right"}]
    return lay

## Blackrock Landfill: the tip and its scrap piles behind the e-waste
## recycler and Vesper Methane, the methane gensets and the flare; the Gas
## Well Field, Recycling Row and the methane pods south of the street.
static func _landfill() -> Dictionary:
    var lay := _base(LANDFILL, 131, Color("6a7a4a"))
    var decor: Array = lay["decor"]
    var tip := Rect2(140.0, 300.0, 1560.0, 560.0)
    for spec: Array in [[320.0, 520.0, 1], [620.0, 460.0, 2], [920.0, 560.0, 3], [1220.0, 480.0, 4], [1520.0, 560.0, 5]]:
        decor.append({"kind": "scrap", "pos": Vector2(float(spec[0]), float(spec[1])), "sd": int(spec[2])})
    decor.append({"kind": "bales", "pos": Vector2(500.0, 800.0), "sd": 2})
    decor.append({"kind": "bales", "pos": Vector2(780.0, 820.0), "sd": 6})
    decor.append({"kind": "gulls", "pos": Vector2(900.0, 400.0), "sd": 2})
    decor.append({"kind": "gulls", "pos": Vector2(1400.0, 380.0), "sd": 5})
    var plant := Rect2(2200.0, 560.0, 1260.0, 380.0)
    var fences: Array = []
    Corner._fence_box(fences, plant, 2780.0, 2860.0)
    for k in range(6):
        decor.append({"kind": "genset", "pos": Vector2(2320.0 + float(k) * 150.0, 760.0), "w": 120.0, "name": "CH4" if k == 0 else ""})
    decor.append({"kind": "flare", "pos": Vector2(3320.0, 700.0), "phase": 0.9})
    decor.append({"kind": "plate", "pos": Vector2(2500.0, plant.end.y + 1.0), "w": 300.0, "name": "VESPER METHANE", "line": "Landfill gas to power  •  30 MW", "accent": Color("b8d86a")})
    decor.append({"kind": "tech_sign", "pos": Vector2(1260.0 - 82.0, ROAD_Y - 16.0), "tech_idx": Corner.tech_index("vesper")})
    _board(decor, 1960.0 + 120.0, 1000.0, "land", "BLACKROCK  •  LAND", Color("b8d86a"))
    _stake_parcels(decor, LANDFILL)
    _south_scatter(decor, LANDFILL, ["rock", "sage"], 131, 200.0)
    lay["fences"] = fences
    lay["gravel"] = [tip]
    lay["pavement"] = [{"rect": plant, "kind": "concrete"}]
    lay["keep_clear"] = [tip.grow(30.0), plant.grow(20.0), Rect2(1920.0, 900.0, 320.0, 140.0)]
    lay["walkers"] = 2
    lay["traffic"] = Corner._traffic(ROAD_Y, ["truck", "truck", "van"], ["truck", "car"], 2) + _south_traffic()
    lay["people"] = [{"pos": Vector2(1000.0, 940.0), "facing": "up"}, {"pos": Vector2(2900.0, 1000.0), "facing": "up"}]
    return lay

## Ironworks Junction: the freight yard behind motor row (wagons on the
## sidings, the freight shed, containers and a truck loading), the field
## service depot's vans; the Railside Lot and the dealer's forecourt south.
static func _ironworks() -> Dictionary:
    var lay := _base(IRONWORKS, 137, Color("5c8f5a"))
    var decor: Array = lay["decor"]
    var yard := Rect2(140.0, 300.0, 1560.0, 520.0)
    for k in range(3):
        decor.append({"kind": "wagons", "pos": Vector2(220.0 + float(k) * 80.0, 420.0 + float(k) * 130.0), "count": 9 - k, "sd": 11 + k})
    decor.append({"kind": "warehouse", "pos": Vector2(2620.0, 840.0), "w": 440.0, "wall": 100.0, "roof": 90.0, "name": "IRONWORKS FREIGHT", "accent": Color("ffb347"), "sd": 3})
    decor.append({"kind": "semi", "pos": Vector2(2930.0, 960.0), "color": Color("c8402e"), "len": 92.0})
    for spec: Array in [[3160.0, 2, 2, 51], [3380.0, 2, 3, 52]]:
        decor.append({"kind": "stack", "pos": Vector2(float(spec[0]), 860.0), "cols": int(spec[1]), "tiers": int(spec[2]), "sd": int(spec[3])})
    decor.append({"kind": "laydown", "pos": Vector2(2140.0, 980.0), "variant": "pallets"})
    for k in range(3):
        decor.append({"kind": "parked", "vehicle": "van", "pos": Vector2(2080.0 + float(k) * 70.0, 840.0), "right": k % 2 == 0, "color": Color("ff9f6b")})
    # The dealer's forecourt and the parts depot's loading lot.
    var forecourt := Rect2(220.0, 1300.0, 1300.0, 140.0)
    decor.append({"kind": "billboard", "pos": Vector2(900.0, 1680.0), "w": 300.0, "name": "MOTOR ROW", "line": "Trucks  •  vans  •  cars  •  press V", "accent": Color("ffb347")})
    _stake_parcels(decor, IRONWORKS)
    lay["lots"] = [forecourt, Rect2(780.0, 860.0, 200.0, 140.0)]
    lay["gravel"] = [yard]
    lay["pavement"] = [{"rect": Rect2(2360.0, 820.0, 1120.0, 200.0), "kind": "concrete"}]
    lay["keep_clear"] = [yard.grow(20.0), forecourt.grow(20.0), Rect2(2340.0, 560.0, 1160.0, 460.0), Rect2(2040.0, 780.0, 300.0, 120.0), Rect2(700.0, 1560.0, 420.0, 160.0)]
    lay["walkers"] = 6
    lay["traffic"] = Corner._traffic(ROAD_Y, ["truck", "van", "car", "truck"], ["van", "car", "truck"], 3) + _south_traffic()
    lay["people"] = [{"pos": Vector2(600.0, 1260.0), "facing": "down"}, {"pos": Vector2(2440.0, 1000.0), "facing": "up"}, {"pos": Vector2(1300.0, 1000.0), "facing": "left"}]
    return lay
