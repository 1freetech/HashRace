extends RefCounted

# Neon Bay's landmarks: the towers, squares and works its three districts are
# known for. Each one can be bought. They are the dearest real estate in the
# game and pay back more slowly than a business on a lot, but a landmark
#   * pays rent every month (it follows the land market, like its price),
#   * carries your name for the whole city to see,
#   * and gives one benefit nothing else gives ("perk").
#
# A landmark is a piece of scenery that stands on its map already: "piece" is
# its kind and place in metro_catalog.gd, "area" what the mouse points at,
# "rect" where you walk up to it and "sign" the foot of its sign. Towers hang
# a banner on the facade instead. "yours" follows your company's name on it.

const LotCatalog = preload("res://scripts/lot_catalog.gd")

## The land price (per acre) the prices and rents below are meant for.
const LAND_BASE := 8000.0

const LANDMARKS: Array = [
    {"id": "LH1", "region": "neonheights", "name": "Heights Spire", "kind": "tower", "yours": "SPIRE", "owner": "Lattice Property Trust",
        "price": 34000000.0, "rent": 1130000.0, "upkeep": 250000.0, "kw": 900.0, "load": 0.6, "perk": "research", "value": 1.10,
        "piece": ["glass_tower", Vector2(2720.0, 780.0)], "area": Rect2(2600.0, 20.0, 240.0, 760.0), "rect": Rect2(2600.0, 744.0, 240.0, 46.0),
        "blurb": "54 floors of AI labs and chip designers. Your own engineers work next door to them.",
        "gain": "Your research runs 10% faster."},
    {"id": "LH2", "region": "neonheights", "name": "Heights Plaza", "kind": "plaza", "yours": "PLAZA", "owner": "Neon Heights District",
        "price": 4200000.0, "rent": 130000.0, "upkeep": 28000.0, "kw": 20.0, "load": 0.5, "perk": "footfall", "value": 1.15,
        "piece": ["monument", Vector2(2780.0, 1310.0)], "area": Rect2(2580.0, 1250.0, 760.0, 300.0), "rect": Rect2(2640.0, 1290.0, 280.0, 60.0), "sign": Vector2(2690.0, 1412.0),
        "blurb": "The square in front of the offices: food trucks, open-air concerts and product launches.",
        "gain": "Your businesses in Neon Heights take in 15% more."},
    {"id": "LH3", "region": "neonheights", "name": "Sky Dish", "kind": "works", "owner": "Neon Relay Co-op",
        "price": 7500000.0, "rent": 242000.0, "upkeep": 50000.0, "kw": 60.0, "load": 0.9, "perk": "pod_rent", "value": 1.08,
        "piece": ["dish", Vector2(1990.0, 560.0)], "area": Rect2(1930.0, 430.0, 120.0, 140.0), "rect": Rect2(1900.0, 540.0, 180.0, 60.0), "sign": Vector2(1896.0, 640.0),
        "blurb": "The satellite dish every trading desk and cloud firm in the city sends its data through.",
        "gain": "Tenants pay 8% more rent for your pods, on every site."},
    {"id": "LC1", "region": "neoncore", "name": "Bay One", "kind": "tower", "yours": "ONE", "owner": "Meridian Bay Holdings",
        "price": 60000000.0, "rent": 1960000.0, "upkeep": 440000.0, "kw": 1500.0, "load": 0.6, "perk": "loan", "value": -0.005,
        "piece": ["glass_tower", Vector2(2080.0, 780.0)], "area": Rect2(1950.0, 0.0, 260.0, 780.0), "rect": Rect2(1950.0, 744.0, 260.0, 46.0),
        "blurb": "The tallest tower on the map. Three banks rent the top floors, and they know their landlord.",
        "gain": "New loans cost you 0.5 points less interest."},
    {"id": "LC2", "region": "neoncore", "name": "Bull Plaza", "kind": "plaza", "yours": "PLAZA", "owner": "Neon Bay District",
        "price": 6500000.0, "rent": 200000.0, "upkeep": 44000.0, "kw": 30.0, "load": 0.5, "perk": "footfall", "value": 1.15,
        "piece": ["monument", Vector2(2760.0, 1310.0)], "area": Rect2(2580.0, 1250.0, 780.0, 320.0), "rect": Rect2(2620.0, 1290.0, 280.0, 60.0), "sign": Vector2(2660.0, 1412.0),
        "blurb": "The fountain and the bronze bull. Every trader in the city has lunch here.",
        "gain": "Your businesses in Neon Bay Core take in 15% more."},
    {"id": "LC3", "region": "neoncore", "name": "Ledger Tower", "kind": "tower", "yours": "TOWER", "owner": "Goldleaf Estates",
        "price": 16000000.0, "rent": 535000.0, "upkeep": 118000.0, "kw": 500.0, "load": 0.6, "perk": "power", "value": 0.985,
        "piece": ["glass_tower", Vector2(2330.0, 2350.0)], "area": Rect2(2230.0, 1970.0, 200.0, 380.0), "rect": Rect2(2230.0, 2314.0, 200.0, 46.0),
        "blurb": "Power traders fill it from the lobby to the roof, and they buy for their landlord too.",
        "gain": "Your whole company pays 1.5% less for market power."},
    {"id": "LF1", "region": "neonfoundry", "name": "Foundry Tower", "kind": "tower", "yours": "WORKS", "owner": "Foundry Union Trust",
        "price": 18000000.0, "rent": 595000.0, "upkeep": 130000.0, "kw": 500.0, "load": 0.6, "perk": "build", "value": 0.92,
        "piece": ["glass_tower", Vector2(2720.0, 780.0)], "area": Rect2(2620.0, 180.0, 200.0, 600.0), "rect": Rect2(2620.0, 744.0, 200.0, 46.0),
        "blurb": "Head office of half the builders in the city. Their landlord gets their best price.",
        "gain": "Businesses on your lots cost 8% less to build and upgrade, in every region."},
    {"id": "LF2", "region": "neonfoundry", "name": "Foundry Square", "kind": "plaza", "yours": "SQUARE", "owner": "Neon Foundry District",
        "price": 2400000.0, "rent": 75000.0, "upkeep": 16000.0, "kw": 15.0, "load": 0.5, "perk": "footfall", "value": 1.15,
        "piece": ["monument", Vector2(2900.0, 1310.0)], "area": Rect2(2580.0, 1250.0, 760.0, 290.0), "rect": Rect2(2760.0, 1290.0, 280.0, 60.0), "sign": Vector2(2680.0, 1344.0),
        "blurb": "Where three shifts of factory workers eat, drink coffee and talk shop.",
        "gain": "Your businesses in Neon Foundry take in 15% more."},
    {"id": "LF3", "region": "neonfoundry", "name": "Cooling Works", "kind": "works", "owner": "Coldstack District Cooling",
        "price": 9500000.0, "rent": 335000.0, "upkeep": 70000.0, "kw": 700.0, "load": 0.8, "perk": "uptime", "value": 0.002,
        "piece": ["cooling_tower", Vector2(2140.0, 600.0)], "area": Rect2(2050.0, 400.0, 180.0, 200.0), "rect": Rect2(2050.0, 560.0, 180.0, 60.0), "sign": Vector2(2140.0, 690.0),
        "blurb": "Chills the whole Foundry through pipes under the streets. Its crews look after your machines as well.",
        "gain": "Your whole fleet runs 0.2% more of the time."},
]

static func in_region(region_id: String) -> Array:
    return LANDMARKS.filter(func(l: Dictionary) -> bool: return String(l["region"]) == region_id)

static func landmark(id: String) -> Dictionary:
    for l in LANDMARKS:
        if String((l as Dictionary)["id"]) == id:
            return l
    return {}

## What its big sign says: its own name, or yours once you own it. The
## districts' monuments keep the district's name until then ("").
static func display_name(id: String, company: String, owned: bool) -> String:
    var l := landmark(id)
    if not owned:
        return "" if String(l["kind"]) == "plaza" else String(l["name"]).to_upper()
    return ("%s %s" % [LotCatalog.brand(company), String(l.get("yours", ""))]).strip_edges()
