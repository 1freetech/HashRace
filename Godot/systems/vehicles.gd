extends RefCounted

# v0.205 Personal vehicles. You buy them once and ride them anywhere you
# can walk, steering them yourself (WASD); V gets on and off. v0.207 dropped
# the e-bike; v0.209 added a range of cars.

## Cheapest first; each step up costs more and goes faster. v0.209 added the
## car range: "car" (the company sedan) keeps its key so old saves keep it.
## v0.225 adds two luxury cars at the top (unlocked by campaign milestones,
## systems/legacy.gd) and a separate line of work vehicles (WORK): slower,
## built to haul, and you can run as many of each as you like (a fleet).
const ORDER := ["motorcycle", "hatch", "car", "pickup", "suv", "ev", "sports", "grand", "hyper"]
const WORK := ["van", "heavy", "boxtruck"]
const ALL := ["motorcycle", "hatch", "car", "pickup", "suv", "ev", "sports", "grand", "hyper", "van", "heavy", "boxtruck"]

## speed = top speed as a multiple of walking (PlayerWalker.SPEED);
## top_kmh = top speed in km/h for the dealer card (v0.214);
## body = "bike" or "car" (drawn by car_models.gd, or the sedan).
const KINDS := {
    "motorcycle": {"top_kmh": 160.0, "upkeep": 900.0, "fuel": 0.8, "name": "Motorcycle", "price": 14000.0, "speed": 2.6, "color": Color("d8483a"), "body": "bike",
        "blurb": "Fast and nimble: twice and a half walking pace."},
    "hatch": {"top_kmh": 175.0, "upkeep": 1400.0, "fuel": 1.0, "name": "City Hatchback", "price": 24000.0, "speed": 2.9, "color": Color("e0b12a"), "body": "car",
        "blurb": "Small, cheap to run and easy to park. A roof over your head."},
    "car": {"top_kmh": 200.0, "upkeep": 2100.0, "fuel": 1.4, "name": "Company Sedan", "price": 42000.0, "speed": 3.3, "color": Color("2a5d8f"), "body": "car",
        "blurb": "The quickest way round a map, and it keeps the rain off."},
    "pickup": {"top_kmh": 205.0, "upkeep": 2600.0, "fuel": 2.0, "name": "Pickup Truck", "price": 55000.0, "speed": 3.4, "color": Color("c8402e"), "body": "car",
        "blurb": "A tool box in the bed and a tow hitch for the site."},
    "suv": {"top_kmh": 210.0, "upkeep": 3200.0, "fuel": 2.2, "name": "Executive SUV", "price": 68000.0, "speed": 3.5, "color": Color("2d3a33"), "body": "car",
        "blurb": "Tall, roomy and black-clad: arrive at the county hall in style."},
    "ev": {"top_kmh": 225.0, "upkeep": 2800.0, "fuel": 0.4, "name": "Electric Sedan", "price": 85000.0, "speed": 3.8, "color": Color("e9ecef"), "body": "car",
        "blurb": "Silent and quick off the line. Charges on your own power."},
    "sports": {"top_kmh": 290.0, "upkeep": 6500.0, "fuel": 3.0, "name": "Sports Coupe", "price": 140000.0, "speed": 4.4, "color": Color("ff7a1a"), "body": "car",
        "blurb": "Low, loud and quick: the fastest thing most people will ever drive."},
    "grand": {"top_kmh": 305.0, "upkeep": 11000.0, "fuel": 3.4, "name": "Luxury Grand Tourer", "price": 240000.0, "speed": 4.6, "color": Color("5a1f2b"), "body": "car",
        "blurb": "Hand-stitched leather, a V12 and a long bonnet. Bankers return your calls."},
    "hyper": {"top_kmh": 350.0, "upkeep": 24000.0, "fuel": 4.2, "name": "Hypercar", "price": 520000.0, "speed": 5.0, "color": Color("d9a441"), "body": "car",
        "blurb": "Carbon tub, active aero, and the fastest thing on the map by a distance."},
    "van": {"top_kmh": 160.0, "upkeep": 3000.0, "fuel": 1.6, "name": "Cargo Van", "price": 46000.0, "speed": 3.0, "color": Color("e9ecef"), "body": "car", "work": true,
        "blurb": "A high roof, a sliding door and racking for parts. The tool a field tech lives in."},
    "heavy": {"top_kmh": 185.0, "upkeep": 4600.0, "fuel": 2.8, "name": "Heavy-Duty Crew Truck", "price": 88000.0, "speed": 3.3, "color": Color("2f4a3a"), "body": "car", "work": true,
        "blurb": "A crew cab, dual rear wheels and a gooseneck hitch: hauls a transformer skid."},
    "boxtruck": {"top_kmh": 130.0, "upkeep": 7200.0, "fuel": 3.6, "name": "Box Truck", "price": 98000.0, "speed": 2.6, "color": Color("f2f2ee"), "body": "car", "work": true,
        "blurb": "A 26-foot box with a roll-up door and a lift gate. Your logo on the side."},
}

## v0.225 The dealer unlocks a vehicle the first time your cash reaches its
## price: make the money and it's on the showroom floor (world_v165.gd
## vehicle_unlock_check). It stays unlocked for the rest of the campaign.
static func is_work(kind: String) -> bool:
    return bool(info(kind).get("work", false))

## The cash on hand that unlocks a vehicle at the dealer.
static func unlock_cash(kind: String) -> float:
    return float(info(kind).get("price", 0.0))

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
    for k in ALL:
        if owned.has(k) and (best_kind == "" or speed(String(k)) > speed(best_kind)):
            best_kind = String(k)
    return best_kind

static func top_kmh(kind: String) -> float:
    return float(info(kind).get("top_kmh", 0.0))

## v0.217 Service runs. cargo = crates one trip carries (a crate is a box of
## spare parts or three ASIC miners); on foot you carry one. handling = how
## well the load rides out a bump (higher = less damage per knock): the
## pickup has a bed and tie-downs, the motorcycle a backpack.
const CARGO := {"motorcycle": 1, "sports": 2, "hyper": 1, "grand": 3, "hatch": 4, "car": 5, "ev": 5, "suv": 8, "pickup": 16,
    "van": 28, "heavy": 24, "boxtruck": 60}
const HANDLING := {"motorcycle": 0.5, "sports": 0.7, "hyper": 0.75, "grand": 1.0, "hatch": 0.85, "car": 1.0, "ev": 1.0, "suv": 1.1, "pickup": 1.3,
    "van": 1.25, "heavy": 1.5, "boxtruck": 1.4}
const MINERS_PER_CRATE := 3

static func cargo(kind: String) -> int:
    return int(CARGO.get(kind, 1))

static func handling(kind: String) -> float:
    return float(HANDLING.get(kind, 0.8))
