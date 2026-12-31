extends RefCounted
class_name HashRaceMetroCatalog

const Scenery = preload("res://scripts/region_scenery.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")
const Corner = preload("res://scripts/corner_catalog.gd")

# Neon Bay: the tech megalopolis in the middle of the 7 x 3 board, between
# the Westlands and the old map. Every road between the two halves of the
# board runs through it, which is why it grew: power from the west, miners
# and money from the east. Three districts, each with its own field:
#
#   NEON HEIGHTS   AI, cloud and chip design. Ten companies that make your
#                  machines cheaper, leaner and better connected. Its schools
#                  turn out semiconductor, network and security engineers.
#   NEON BAY CORE  the financial district: power trading, pool software,
#                  heat networks and cybersecurity. Its graduates are
#                  finance people, leaders and electrical engineers.
#   NEON FOUNDRY   the hardware district: cooling, power supplies,
#                  transformers and refurbishing. It trains mechanical and
#                  construction engineers and mining operators.
#
# Each district signs ten tech partners, twice a tech park's five, and has
# a talent center where its local graduates join the free-agent market.
#
# The plan: Main Street across the middle (gates east and west), Neon
# Avenue below it and the lane north/south, buildings on the north side of
# both streets, towers everywhere else.

const HEIGHTS := "neonheights"
const CORE := "neoncore"
const FOUNDRY := "neonfoundry"

const IDS: Array = [HEIGHTS, CORE, FOUNDRY]
const COLUMN := 3

## Board cell of each district (column 3, the middle of 0-6).
const CELLS := {"neonheights": Vector2i(3, 0), "neoncore": Vector2i(3, 1), "neonfoundry": Vector2i(3, 2)}
## Neighbours row by row: the Westlands' east column, the old map's west column.
const WEST_OF: Array = ["cascade", "westgate", "ironworks"]
const EAST_OF: Array = ["northwest", "west", "southwest"]

## Who graduates in each district, and where from.
const TALENT := {
    "neonheights": {"school": "Neon Heights Institute of Technology", "specialties": ["semiconductor", "network", "cybersecurity"],
        "pitch": "AI labs and chip start-ups: semiconductor, network and cybersecurity engineers."},
    "neoncore": {"school": "Neon Bay School of Business", "specialties": ["finance", "leadership", "electrical"],
        "pitch": "Trading floors and power desks: finance people, leaders and electrical engineers."},
    "neonfoundry": {"school": "Foundry Technical College", "specialties": ["mechanical", "construction", "mining_ops"],
        "pitch": "Factories and repair shops: mechanical and construction engineers and mining operators."},
}
## A job fair: this many people, and the wait before the next one.
const FAIR_SIZE := 4
const FAIR_DAYS := 30.0

const SIZE := Vector2(3600.0, 2400.0)
const ROAD_Y := 1100.0
const AVE_Y := 1800.0
const LANE_X := 1768.0
## Where the buildings stand on each street (lane kept clear).
const MAIN_X: Array = [420.0, 820.0, 1220.0, 2300.0, 2700.0, 3120.0]
const AVE_X: Array = [520.0, 960.0, 1400.0, 2300.0, 2860.0]

static func has(region_id: String) -> bool:
    return CELLS.has(region_id)

static func row(region_id: String) -> int:
    return (CELLS[region_id] as Vector2i).y

## Roads within the column and out to both neighbours.
static func links() -> Array:
    var out: Array = []
    for k in range(IDS.size()):
        out.append([String(WEST_OF[k]), String(IDS[k])])
        out.append([String(IDS[k]), String(EAST_OF[k])])
        if k < IDS.size() - 1:
            out.append([String(IDS[k]), String(IDS[k + 1])])
    return out

## Main Street east (toward HQ City) first, then west, then the lane.
static func gates(region_id: String) -> Array:
    if not has(region_id):
        return []
    var y := row(region_id)
    var mid := ROAD_Y + 32.0
    var lane := LANE_X + 32.0
    var out: Array = [{"pos": Vector2(SIZE.x - 60.0, mid), "to": String(EAST_OF[y]), "dir": Vector2.RIGHT},
        {"pos": Vector2(60.0, mid), "to": String(WEST_OF[y]), "dir": Vector2.LEFT}]
    if y > 0:
        out.append({"pos": Vector2(lane, 64.0), "to": String(IDS[y - 1]), "dir": Vector2.UP, "sign": Vector2(2030.0, 270.0)})
    if y < 2:
        out.append({"pos": Vector2(lane, SIZE.y - 60.0), "to": String(IDS[y + 1]), "dir": Vector2.DOWN, "sign": Vector2(2030.0, SIZE.y - 200.0)})
    return out

## The district's ten partners, in catalog order.
static func partners(region_id: String) -> Array:
    var out: Array = []
    for p in Corner.TECH_PARTNERS:
        if String(p["hub"]) == region_id:
            out.append(String(p["id"]))
    return out

# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

const MAIN_W := 280.0

static func _tech(id: String, x: float, street_y: float, frame: int, variant: int = 0) -> Dictionary:
    var i := Corner.tech_index(id)
    var tp: Dictionary = Corner.TECH_PARTNERS[i]
    return Corner._facility({"id": "tech_%s" % id, "kind": "tech", "tech_idx": i, "name": String(tp["name"]).to_upper(),
        "accent": tp["accent"], "color": Color("4d6d8a")},
        Vector2(x, street_y - 48.0), Corner.HQ_PARTNER_W, frame, street_y - Scenery.WALK_W, variant)

const FRAMES := {
    "neonheights": [FacilitySheet.FRAME_AI_LAB, FacilitySheet.FRAME_SEMICONDUCTOR_FAB, FacilitySheet.FRAME_PARTNER_OFFICE],
    "neoncore": [FacilitySheet.FRAME_BANK, FacilitySheet.FRAME_PARTNER_OFFICE, FacilitySheet.FRAME_POWER_UTILITY],
    "neonfoundry": [FacilitySheet.FRAME_MACHINE_MARKET, FacilitySheet.FRAME_SEMICONDUCTOR_FAB, FacilitySheet.FRAME_POWER_UTILITY, FacilitySheet.FRAME_COMMAND_CENTER],
}
const CENTER_FRAME := {"neonheights": FacilitySheet.FRAME_AI_LAB, "neoncore": FacilitySheet.FRAME_BANK, "neonfoundry": FacilitySheet.FRAME_COMMAND_CENTER}
const ACCENT := {"neonheights": Color("b48cff"), "neoncore": Color("64ff8c"), "neonfoundry": Color("ffb347")}
const NAME := {"neonheights": "NEON HEIGHTS", "neoncore": "NEON BAY CORE", "neonfoundry": "NEON FOUNDRY"}

static func buildings(region_id: String) -> Array:
    if not has(region_id):
        return []
    var out: Array = [Corner._facility({"id": "talent_%s" % region_id, "kind": "talent_center", "metro": region_id,
        "name": "%s TALENT CENTER" % String(NAME[region_id]), "accent": ACCENT[region_id], "color": Color("4d5a66")},
        Vector2(float(MAIN_X[0]), ROAD_Y - 48.0), MAIN_W, int(CENTER_FRAME[region_id]), ROAD_Y - Scenery.WALK_W, row(region_id))]
    var ids := partners(region_id)
    var frames: Array = FRAMES[region_id]
    for k in range(ids.size()):
        var frame := int(frames[k % frames.size()])
        var variant := (k + row(region_id)) % 3
        if k < MAIN_X.size() - 1:
            out.append(_tech(String(ids[k]), float(MAIN_X[k + 1]), ROAD_Y, frame, variant))
        elif k - (MAIN_X.size() - 1) < AVE_X.size():
            out.append(_tech(String(ids[k]), float(AVE_X[k - (MAIN_X.size() - 1)]), AVE_Y, frame, variant))
    return out

# ---------------------------------------------------------------------------
# Layouts
# ---------------------------------------------------------------------------

## The street plan the three districts share: Main Street, Neon Avenue, the
## lane, sidewalks full of people and both streets jammed with traffic.
static func _base(region_id: String, seed_value: int, grass: Color) -> Dictionary:
    var w := SIZE.x
    var road := Scenery.ROAD_W
    var y := row(region_id)
    var roads: Array = [{"rect": Rect2(0.0, ROAD_Y, w, road), "dir": "h"}, {"rect": Rect2(0.0, AVE_Y, w, road), "dir": "h"}]
    var top := -200.0 if y > 0 else ROAD_Y
    var bottom := SIZE.y + 10.0 if y < 2 else AVE_Y + road
    roads.append({"rect": Rect2(LANE_X, top, road, bottom - top), "dir": "v"})
    var decor: Array = []
    # A tech-partner sign on the sidewalk in front of every office.
    var ids := partners(region_id)
    for k in range(ids.size()):
        var street := ROAD_Y if k < MAIN_X.size() - 1 else AVE_Y
        var x := float(MAIN_X[k + 1]) if k < MAIN_X.size() - 1 else float(AVE_X[k - (MAIN_X.size() - 1)])
        decor.append({"kind": "tech_sign", "pos": Vector2(x - 82.0, street - 16.0), "tech_idx": Corner.tech_index(String(ids[k]))})
    decor.append({"kind": "board", "pos": Vector2(1980.0, 1000.0), "w": 280.0, "h": 72.0, "feed": "tech_%s" % region_id,
        "name": "%s  •  PARTNERS" % String(NAME[region_id]), "accent": ACCENT[region_id]})
    var traffic: Array = Corner._traffic(ROAD_Y, ["car", "bus", "van", "car", "car"], ["car", "car", "bus", "van"], 9)
    traffic += Corner._traffic(AVE_Y, ["car", "van", "car", "truck"], ["bus", "car", "car", "van"], 8)
    return {
        "seed": seed_value,
        "grass": grass,
        "roads": roads,
        "forest": [],
        "forest_kinds": [0, 2],
        "scatter": 0.006,
        "scatter_kinds": [0, 2],
        "scatter_zones": [],
        "keep_clear": [],
        "lamps": true,
        "walkers": 34,
        "fences": [],
        "decor": decor,
        "people": [],
        "props": [],
        "lots": [],
        "plazas": [],
        "pavement": [],
        "trails": [],
        "traffic": traffic,
    }

static func _tower(decor: Array, x: float, foot: float, w: float, h: float, style: String, glass: String) -> void:
    decor.append({"kind": "glass_tower", "pos": Vector2(x, foot), "w": w, "h": h, "style": style, "glass": glass})

## A skyline of towers along y, skipping the lane.
static func _skyline(decor: Array, keep: Array, specs: Array, foot: float) -> void:
    for s: Array in specs:
        _tower(decor, float(s[0]), foot + float(s[4]) if s.size() > 4 else foot, float(s[1]), float(s[2]), String(s[3]).get_slice("/", 0), String(s[3]).get_slice("/", 1))
    keep.append(Rect2(0.0, 120.0, SIZE.x, foot - 100.0))

## Crowds standing about: [x, y, facing].
static func _crowd(people: Array, spots: Array) -> void:
    for s: Array in spots:
        people.append({"pos": Vector2(float(s[0]), float(s[1])), "facing": String(s[2])})

static func layout(region_id: String) -> Dictionary:
    match region_id:
        HEIGHTS:
            return _heights()
        CORE:
            return _core()
        FOUNDRY:
            return _foundry()
    return {}

## Neon Heights: AI labs and chip designers under a skyline of teal glass;
## Nimbus Cloud's server halls and the dish farm north of Main Street, the
## Nanowafer fab and two new towers going up (cranes) south of the avenue.
static func _heights() -> Dictionary:
    var lay := _base(HEIGHTS, 151, Color("3d5a4a"))
    var decor: Array = lay["decor"]
    var keep: Array = lay["keep_clear"]
    _skyline(decor, keep, [[180.0, 160.0, 520.0, "spire/teal"], [560.0, 200.0, 640.0, "slant/blue"], [960.0, 180.0, 580.0, "stepped/teal"],
        [1360.0, 220.0, 700.0, "spire/blue"], [2340.0, 240.0, 760.0, "spire/teal"], [2780.0, 180.0, 560.0, "slant/teal"],
        [3180.0, 200.0, 660.0, "stepped/blue"], [3480.0, 140.0, 480.0, "slant/blue"]], 780.0)
    decor.append({"kind": "dish", "pos": Vector2(1580.0, 520.0), "big": true})
    decor.append({"kind": "dish", "pos": Vector2(2000.0, 560.0), "big": true})
    decor.append({"kind": "radio_mast", "pos": Vector2(1580.0, 820.0)})
    decor.append({"kind": "data_center", "pos": Vector2(2100.0, 360.0), "w": 300.0, "name": "NIMBUS AI CLOUD", "accent": Color("9f8cff")})
    decor.append({"kind": "billboard", "pos": Vector2(1560.0, 1500.0), "w": 260.0, "name": "NOW HIRING", "line": "Chip designers  •  network  •  security", "accent": Color("b48cff")})
    # South of Neon Avenue: the fab, towers and new towers going up.
    decor.append({"kind": "fab_hall", "pos": Vector2(700.0, 2240.0), "w": 520.0, "wall": 110.0, "roof": 90.0, "name": "NANOWAFER FAB  •  3 NM"})
    _tower(decor, 1320.0, 2320.0, 200.0, 340.0, "spire", "teal")
    decor.append({"kind": "lot_crane", "pos": Vector2(2300.0, 2260.0), "h": 230.0, "jib": 200.0})
    decor.append({"kind": "lot_frame", "pos": Vector2(2420.0, 2260.0)})
    _tower(decor, 2800.0, 2320.0, 220.0, 360.0, "slant", "blue")
    decor.append({"kind": "data_center", "pos": Vector2(3260.0, 2240.0), "w": 520.0, "name": "MODEL GARDEN  •  GPU HALL", "accent": Color("c6f26b")})
    # Between the streets: the Heights plaza, food trucks, bikes, the EV lot.
    var plaza := Rect2(2420.0, 1260.0, 760.0, 300.0)
    decor.append({"kind": "food_truck", "pos": Vector2(2200.0, 1320.0), "name": "NEURAL NOODLES"})
    decor.append({"kind": "food_truck", "pos": Vector2(3340.0, 1320.0), "name": "TENSOR TACOS"})
    decor.append({"kind": "bike_rack", "pos": Vector2(700.0, 1260.0), "n": 5, "sd": 3})
    decor.append({"kind": "bike_rack", "pos": Vector2(1140.0, 1960.0), "n": 4, "sd": 6})
    decor.append({"kind": "statue", "pos": Vector2(2800.0, 1360.0), "flip": false})
    for k in range(5):
        decor.append({"kind": "parked", "vehicle": "car", "pos": Vector2(300.0 + float(k) * 90.0, 1940.0), "right": k % 2 == 0, "color": Color("e9ecef")})
    lay["plazas"] = [plaza]
    lay["lots"] = [Rect2(260.0, 1880.0, 480.0, 120.0)]
    lay["pavement"] = [{"rect": Rect2(1460.0, 300.0, 720.0, 420.0), "kind": "concrete"}]
    keep.append_array([plaza.grow(20.0), Rect2(200.0, 1960.0, 3400.0, 400.0), Rect2(1440.0, 1240.0, 300.0, 340.0), Rect2(2100.0, 1240.0, 240.0, 160.0), Rect2(3240.0, 1240.0, 260.0, 160.0)])
    lay["props"] = [
        {"kind": "fountain", "pos": Vector2(2800.0, 1460.0), "radius": 56.0},
        {"kind": "monument", "pos": Vector2(1100.0, ROAD_Y + Scenery.ROAD_W + Scenery.WALK_W + 40.0), "text": "NEON HEIGHTS", "color": Color("b48cff")},
        {"kind": "bench", "pos": Vector2(2560.0, 1460.0)}, {"kind": "bench", "pos": Vector2(3040.0, 1460.0)},
        {"kind": "planter", "pos": Vector2(2480.0, 1300.0)}, {"kind": "planter", "pos": Vector2(3120.0, 1300.0)},
        {"kind": "flag", "pos": Vector2(2440.0, 1540.0), "color": Color("b48cff")}, {"kind": "flag", "pos": Vector2(3160.0, 1540.0), "color": Color("7fe3ff")},
    ]
    var people: Array = lay["people"]
    _crowd(people, [[2700.0, 1420.0, "right"], [2900.0, 1420.0, "left"], [2620.0, 1520.0, "up"], [2240.0, 1420.0, "left"],
        [3300.0, 1400.0, "up"], [600.0, 1240.0, "right"], [1000.0, 1240.0, "left"], [2140.0, 1240.0, "down"],
        [480.0, 1960.0, "up"], [1900.0, 1980.0, "left"], [3000.0, 1960.0, "right"], [1200.0, 1500.0, "up"]])
    return lay

## Neon Bay Core: the financial district. The tallest towers on the map,
## the charging bull and the markets board, the power-trading floor and the
## heat network's pumping station; the Core plaza between the streets.
static func _core() -> Dictionary:
    var lay := _base(CORE, 157, Color("37524a"))
    var decor: Array = lay["decor"]
    var keep: Array = lay["keep_clear"]
    _skyline(decor, keep, [[200.0, 180.0, 620.0, "stepped/blue"], [600.0, 240.0, 760.0, "spire/blue"], [1040.0, 200.0, 680.0, "slant/green"],
        [1440.0, 220.0, 720.0, "stepped/teal"], [2300.0, 260.0, 780.0, "spire/blue"], [2760.0, 220.0, 700.0, "stepped/green"],
        [3180.0, 240.0, 740.0, "spire/teal"], [3500.0, 140.0, 520.0, "slant/blue"]], 780.0)
    decor.append({"kind": "radio_mast", "pos": Vector2(1620.0, 760.0)})
    decor.append({"kind": "board", "pos": Vector2(1980.0, 1700.0), "w": 280.0, "h": 72.0, "feed": "btc", "name": "NEON BAY  •  MARKETS", "accent": Color("64ff8c")})
    decor.append({"kind": "bull", "pos": Vector2(2900.0, 1420.0), "flip": true})
    decor.append({"kind": "atm", "pos": Vector2(1560.0, 1300.0)})
    decor.append({"kind": "atm", "pos": Vector2(1620.0, 1300.0)})
    decor.append({"kind": "billboard", "pos": Vector2(800.0, 1520.0), "w": 300.0, "name": "VOLTMARKET", "line": "Power by the hour  •  trade it here", "accent": Color("52e7ff")})
    # South of Neon Avenue: the trading floor, the heat network, towers.
    decor.append({"kind": "data_center", "pos": Vector2(700.0, 2240.0), "w": 640.0, "name": "TRADING FLOOR  •  GRIDWISE", "accent": Color("64ff8c")})
    decor.append({"kind": "turbine_hall", "pos": Vector2(2450.0, 2260.0), "w": 420.0, "wall": 110.0, "roof": 60.0, "name": "CITYLOOP HEAT  •  PUMPS"})
    decor.append({"kind": "chimney", "pos": Vector2(2740.0, 2140.0), "h": 140.0, "phase": 0.7})
    _tower(decor, 1360.0, 2320.0, 220.0, 360.0, "stepped", "green")
    _tower(decor, 3200.0, 2320.0, 240.0, 380.0, "spire", "blue")
    var plaza := Rect2(2420.0, 1260.0, 860.0, 320.0)
    decor.append({"kind": "food_truck", "pos": Vector2(3420.0, 1320.0), "name": "BLOCK REWARD BURGERS"})
    decor.append({"kind": "food_truck", "pos": Vector2(1200.0, 1980.0), "name": "SATOSHI'S SUBS"})
    for k in range(6):
        decor.append({"kind": "parked", "vehicle": "car" if k % 3 else "van", "pos": Vector2(2900.0 + float(k) * 90.0, 1960.0), "right": k % 2 == 1, "color": Color("1c2228")})
    lay["plazas"] = [plaza, Rect2(260.0, 1240.0, 380.0, 220.0)]
    lay["lots"] = [Rect2(2860.0, 1880.0, 600.0, 120.0)]
    lay["pavement"] = [{"rect": Rect2(2180.0, 2120.0, 640.0, 180.0), "kind": "concrete"}]
    keep.append_array([plaza.grow(20.0), Rect2(200.0, 1980.0, 3400.0, 380.0), Rect2(1440.0, 1240.0, 300.0, 340.0), Rect2(240.0, 1220.0, 420.0, 400.0)])
    lay["props"] = [
        {"kind": "fountain", "pos": Vector2(2640.0, 1440.0), "radius": 64.0},
        {"kind": "monument", "pos": Vector2(1100.0, ROAD_Y + Scenery.ROAD_W + Scenery.WALK_W + 40.0), "text": "NEON BAY", "color": Color("64ff8c")},
        {"kind": "bench", "pos": Vector2(2480.0, 1520.0)}, {"kind": "bench", "pos": Vector2(2800.0, 1520.0)}, {"kind": "bench", "pos": Vector2(3140.0, 1520.0)},
        {"kind": "planter", "pos": Vector2(300.0, 1280.0)}, {"kind": "planter", "pos": Vector2(600.0, 1280.0)},
        {"kind": "lamp", "pos": Vector2(2460.0, 1300.0)}, {"kind": "lamp", "pos": Vector2(3240.0, 1300.0)},
        {"kind": "flag", "pos": Vector2(2440.0, 1560.0), "color": Color("64ff8c")}, {"kind": "flag", "pos": Vector2(3260.0, 1560.0), "color": Color("ffd84d")},
    ]
    var people: Array = lay["people"]
    _crowd(people, [[2560.0, 1400.0, "right"], [2740.0, 1400.0, "left"], [2980.0, 1460.0, "up"], [3100.0, 1380.0, "left"],
        [1560.0, 1360.0, "up"], [1660.0, 1380.0, "up"], [440.0, 1340.0, "right"], [600.0, 1240.0, "down"],
        [900.0, 1240.0, "left"], [2140.0, 1240.0, "up"], [2200.0, 1960.0, "left"], [1500.0, 1960.0, "right"],
        [3000.0, 1240.0, "right"], [3360.0, 1420.0, "left"]])
    return lay

## Neon Foundry: the hardware district. Factory halls and a cooling tower
## behind Main Street, the transformer works' test yard, container stacks
## and trucks loading along Neon Avenue, and a new tower going up.
static func _foundry() -> Dictionary:
    var lay := _base(FOUNDRY, 163, Color("4a5248"))
    var decor: Array = lay["decor"]
    var keep: Array = lay["keep_clear"]
    _skyline(decor, keep, [[200.0, 160.0, 460.0, "slant/blue"], [580.0, 200.0, 560.0, "stepped/teal"],
        [2340.0, 200.0, 600.0, "spire/teal"], [3420.0, 160.0, 500.0, "stepped/blue"]], 780.0)
    decor.append({"kind": "fab_hall", "pos": Vector2(1150.0, 760.0), "w": 520.0, "wall": 120.0, "roof": 90.0, "name": "IRONCLAD POWER  •  PSU LINE"})
    decor.append({"kind": "fab_hall", "pos": Vector2(2900.0, 760.0), "w": 560.0, "wall": 120.0, "roof": 90.0, "name": "MODULAR WORKS  •  RACKS"})
    decor.append({"kind": "cooling_tower", "pos": Vector2(1560.0, 500.0), "w": 180.0, "h": 200.0, "phase": 0.4})
    decor.append({"kind": "chimney", "pos": Vector2(1380.0, 520.0), "h": 200.0, "phase": 1.3})
    decor.append({"kind": "mech_tower", "pos": Vector2(2040.0, 560.0), "cells": 2})
    decor.append({"kind": "billboard", "pos": Vector2(1560.0, 1500.0), "w": 260.0, "name": "APPRENTICES WANTED", "line": "Mechanical  •  construction  •  ops", "accent": Color("ffb347")})
    # South of Neon Avenue: transformer test yard, containers, a new tower.
    var yard := Rect2(240.0, 1980.0, 900.0, 300.0)
    for k in range(3):
        decor.append({"kind": "transformer", "pos": Vector2(360.0 + float(k) * 260.0, 2200.0), "level": 2})
    decor.append({"kind": "control_house", "pos": Vector2(1040.0, 2220.0), "w": 180.0, "h": 80.0, "name": "COPPERLINE TEST BAY"})
    decor.append({"kind": "warehouse", "pos": Vector2(2450.0, 2260.0), "w": 460.0, "wall": 100.0, "roof": 90.0, "name": "BOARDWORKS REFURB", "accent": Color("ff9f6b"), "sd": 5})
    decor.append({"kind": "semi", "pos": Vector2(2800.0, 2000.0), "color": Color("2e6ac8"), "len": 92.0})
    for spec: Array in [[3100.0, 2, 3, 61], [3320.0, 2, 2, 62]]:
        decor.append({"kind": "stack", "pos": Vector2(float(spec[0]), 2240.0), "cols": int(spec[1]), "tiers": int(spec[2]), "sd": int(spec[3])})
    decor.append({"kind": "lot_crane", "pos": Vector2(1500.0, 2280.0), "h": 240.0, "jib": 210.0})
    decor.append({"kind": "lot_frame", "pos": Vector2(1400.0, 2280.0)})
    # Between the streets: parked vans, the canteen trucks, a little square.
    var square := Rect2(2440.0, 1260.0, 600.0, 280.0)
    decor.append({"kind": "food_truck", "pos": Vector2(3260.0, 1320.0), "name": "FLUX CAPACITOR COFFEE"})
    decor.append({"kind": "laydown", "pos": Vector2(3300.0, 1500.0), "variant": "pallets"})
    for k in range(5):
        decor.append({"kind": "parked", "vehicle": "van", "pos": Vector2(500.0 + float(k) * 80.0, 1300.0), "right": k % 2 == 0, "color": Color("ffb347")})
    lay["plazas"] = [square]
    lay["lots"] = [Rect2(440.0, 1240.0, 440.0, 120.0)]
    lay["gravel"] = [yard]
    lay["pavement"] = [{"rect": Rect2(860.0, 640.0, 2400.0, 180.0), "kind": "concrete"}, {"rect": Rect2(2200.0, 1980.0, 1300.0, 320.0), "kind": "concrete"}]
    keep.append_array([square.grow(20.0), yard.grow(20.0), Rect2(1200.0, 1980.0, 2400.0, 380.0), Rect2(1440.0, 1240.0, 300.0, 340.0), Rect2(3200.0, 1240.0, 300.0, 320.0)])
    lay["traffic"] = Corner._traffic(ROAD_Y, ["truck", "car", "van", "bus", "car"], ["van", "truck", "car", "car"], 9) \
        + Corner._traffic(AVE_Y, ["truck", "van", "truck", "car"], ["car", "truck", "van"], 8)
    lay["props"] = [
        {"kind": "monument", "pos": Vector2(1100.0, ROAD_Y + Scenery.ROAD_W + Scenery.WALK_W + 40.0), "text": "NEON FOUNDRY", "color": Color("ffb347")},
        {"kind": "bench", "pos": Vector2(2600.0, 1440.0)}, {"kind": "bench", "pos": Vector2(2880.0, 1440.0)},
        {"kind": "planter", "pos": Vector2(2480.0, 1300.0)}, {"kind": "planter", "pos": Vector2(3000.0, 1300.0)},
        {"kind": "flag", "pos": Vector2(2460.0, 1520.0), "color": Color("ffb347")},
    ]
    var people: Array = lay["people"]
    _crowd(people, [[2700.0, 1380.0, "right"], [2820.0, 1380.0, "left"], [3200.0, 1400.0, "up"], [620.0, 1420.0, "up"],
        [1000.0, 1240.0, "left"], [2140.0, 1240.0, "down"], [1600.0, 1360.0, "right"], [2600.0, 1960.0, "up"],
        [800.0, 1960.0, "down"], [3000.0, 1960.0, "left"]])
    return lay
