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
    "motorcycle": {"name": "Motorcycle", "price": 14000.0, "speed": 2.6, "color": Color("d8483a"), "body": "bike",
        "blurb": "Fast and nimble: twice and a half walking pace."},
    "hatch": {"name": "City Hatchback", "price": 24000.0, "speed": 2.9, "color": Color("e0b12a"), "body": "car",
        "blurb": "Small, cheap to run and easy to park. A roof over your head."},
    "car": {"name": "Company Sedan", "price": 42000.0, "speed": 3.3, "color": Color("2a5d8f"), "body": "car",
        "blurb": "The quickest way round a map, and it keeps the rain off."},
    "pickup": {"name": "Pickup Truck", "price": 55000.0, "speed": 3.4, "color": Color("c8402e"), "body": "car",
        "blurb": "A tool box in the bed and a tow hitch for the site."},
    "suv": {"name": "Executive SUV", "price": 68000.0, "speed": 3.5, "color": Color("2d3a33"), "body": "car",
        "blurb": "Tall, roomy and black-clad: arrive at the county hall in style."},
    "ev": {"name": "Electric Sedan", "price": 85000.0, "speed": 3.8, "color": Color("e9ecef"), "body": "car",
        "blurb": "Silent and quick off the line. Charges on your own power."},
    "sports": {"name": "Sports Coupe", "price": 140000.0, "speed": 4.4, "color": Color("ff7a1a"), "body": "car",
        "blurb": "Low, loud and the fastest thing on the map."},
}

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
