extends RefCounted

# v0.205 Personal vehicles. You buy them once and ride them anywhere you
# can walk, steering them yourself (WASD); V gets on and off. v0.207 dropped
# the e-bike; v0.209 added a range of cars.

## Cheapest first; each step up costs more and goes faster. v0.209 added the
## car range: "car" (the company sedan) keeps its key so old saves keep it.
const ORDER := ["motorcycle", "hatch", "car", "pickup", "suv", "ev", "sports"]

## speed = top speed as a multiple of walking (PlayerWalker.SPEED);
## body = "bike" or "car" (drawn by car_models.gd, or the sedan).
const KINDS := {
    "motorcycle": {"upkeep": 900.0, "fuel": 0.8, "name": "Motorcycle", "price": 14000.0, "speed": 2.6, "color": Color("d8483a"), "body": "bike",
        "blurb": "Fast and nimble: twice and a half walking pace."},
    "hatch": {"upkeep": 1400.0, "fuel": 1.0, "name": "City Hatchback", "price": 24000.0, "speed": 2.9, "color": Color("e0b12a"), "body": "car",
        "blurb": "Small, cheap to run and easy to park. A roof over your head."},
    "car": {"upkeep": 2100.0, "fuel": 1.4, "name": "Company Sedan", "price": 42000.0, "speed": 3.3, "color": Color("2a5d8f"), "body": "car",
        "blurb": "The quickest way round a map, and it keeps the rain off."},
    "pickup": {"upkeep": 2600.0, "fuel": 2.0, "name": "Pickup Truck", "price": 55000.0, "speed": 3.4, "color": Color("c8402e"), "body": "car",
        "blurb": "A tool box in the bed and a tow hitch for the site."},
    "suv": {"upkeep": 3200.0, "fuel": 2.2, "name": "Executive SUV", "price": 68000.0, "speed": 3.5, "color": Color("2d3a33"), "body": "car",
        "blurb": "Tall, roomy and black-clad: arrive at the county hall in style."},
    "ev": {"upkeep": 2800.0, "fuel": 0.4, "name": "Electric Sedan", "price": 85000.0, "speed": 3.8, "color": Color("e9ecef"), "body": "car",
        "blurb": "Silent and quick off the line. Charges on your own power."},
    "sports": {"upkeep": 6500.0, "fuel": 3.0, "name": "Sports Coupe", "price": 140000.0, "speed": 4.4, "color": Color("ff7a1a"), "body": "car",
        "blurb": "Low, loud and the fastest thing on the map."},
}

## v0.213 upkeep = insurance and servicing a year, charged daily for every
## vehicle you own; fuel = $ per kilometre ridden (charging, for the EV).
## A map kilometre is KM_PX pixels of travel.
const KM_PX := 1000.0
const RESALE := 0.55
const RESPRAY_COST := 800.0

## Respray colours; index 0 is the factory colour.
const PAINTS := [
    {"name": "Factory", "color": null},
    {"name": "Racing Red", "color": Color("d8402e")},
    {"name": "Midnight Blue", "color": Color("1f3a6b")},
    {"name": "Forest Green", "color": Color("2f6b3a")},
    {"name": "Pearl White", "color": Color("eef0f2")},
    {"name": "Graphite", "color": Color("3a3f44")},
    {"name": "Sunburst Yellow", "color": Color("e8b923")},
    {"name": "Hash Orange", "color": Color("ff7a1a")},
    {"name": "Neon Lime", "color": Color("39ff14")},
]

static func paint_color(kind: String, idx: int) -> Color:
    var pnt: Dictionary = PAINTS[clampi(idx, 0, PAINTS.size() - 1)]
    if pnt["color"] == null:
        return Color(info(kind).get("color", Color.WHITE))
    return Color(pnt["color"])

static func upkeep(kind: String) -> float:
    return float(info(kind).get("upkeep", 0.0))

static func fuel_per_km(kind: String) -> float:
    return float(info(kind).get("fuel", 0.0))

static func info(kind: String) -> Dictionary:
    return KINDS.get(kind, {})

static func is_car(kind: String) -> bool:
    return String(info(kind).get("body", "")) == "car"

static func speed(kind: String) -> float:
    return float(info(kind).get("speed", 1.0))

## The fastest of the vehicles owned ("" if none).
static func best(owned: Array) -> String:
    var best_kind := ""
    for k in ORDER:
        if owned.has(k):
            best_kind = String(k)
    return best_kind
