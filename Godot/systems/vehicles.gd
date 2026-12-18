extends RefCounted

# v0.205 Personal vehicles. You buy them once and ride them anywhere you
# can walk, steering them yourself (WASD); V gets on and off. Public transit
# (the city bus, region_map.gd) drives itself.

const ORDER := ["ebike", "motorcycle", "car"]

## speed = top speed as a multiple of walking (PlayerWalker.SPEED).
const KINDS := {
    "ebike": {"name": "E-bike", "price": 1800.0, "speed": 1.7, "color": Color("2fbf71"),
        "blurb": "Quiet, cheap, rides on paths and grass."},
    "motorcycle": {"name": "Motorcycle", "price": 14000.0, "speed": 2.6, "color": Color("d8483a"),
        "blurb": "Fast and nimble: twice and a half walking pace."},
    "car": {"name": "Company Car", "price": 42000.0, "speed": 3.3, "color": Color("2a5d8f"),
        "blurb": "The quickest way round a map, and it keeps the rain off."},
}

## The city bus: fare per ride and how fast it drives (px/s).
const BUS_FARE := 3.0
const BUS_SPEED := 420.0

static func info(kind: String) -> Dictionary:
    return KINDS.get(kind, {})

static func speed(kind: String) -> float:
    return float(info(kind).get("speed", 1.0))

## The fastest of the vehicles owned ("" if none).
static func best(owned: Array) -> String:
    var best_kind := ""
    for k in ORDER:
        if owned.has(k):
            best_kind = String(k)
    return best_kind
