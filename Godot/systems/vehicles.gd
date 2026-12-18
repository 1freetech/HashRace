extends RefCounted

# v0.205 Personal vehicles. You buy them once and ride them anywhere you
# can walk, steering them yourself (WASD); V gets on and off. v0.207 dropped
# the e-bike: the motorcycle and the company car remain.

const ORDER := ["motorcycle", "car"]

## speed = top speed as a multiple of walking (PlayerWalker.SPEED).
const KINDS := {
    "motorcycle": {"name": "Motorcycle", "price": 14000.0, "speed": 2.6, "color": Color("d8483a"),
        "blurb": "Fast and nimble: twice and a half walking pace."},
    "car": {"name": "Company Car", "price": 42000.0, "speed": 3.3, "color": Color("2a5d8f"),
        "blurb": "The quickest way round a map, and it keeps the rain off."},
}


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
