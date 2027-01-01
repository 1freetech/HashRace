extends RefCounted

# Open lots: the unclaimed land on each region map, and the businesses a
# company can build on it.
#
# A lot is a staked plot of grass, desert or woods nobody has built on. Some
# lie between two offices on a main street: those were car parks once. It
# belongs to the local land owner until the company BUYS it (acres x the
# land market x the lot's location multiple). An owned lot takes one
# business. Each business costs a fixed sum, takes days to build, then earns
# every day: a monthly revenue (scaled by how well it suits the region), less
# upkeep and the power it draws at market price. Solar sells what it makes;
# a hosting yard bills its clients' kilowatt-hours.
#
# compose() lays a business (or its building site) out inside its lot from
# the same scenery pieces the maps use, so it looks like it belongs there.

const GridScenery = preload("res://scripts/grid_scenery.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const SiteCampus = preload("res://scripts/site_campus.gd")
const FStaff = preload("res://systems/franchise_staff.gd")

## Area of one acre on the map, in px^2.
const ACRE_PX := 40000.0
## Hours in an average month.
const MONTH_HOURS := 730.5
const DAYS_PER_MONTH := 30.4375

const LOTS := {
    "east": [
        {"id": "E1", "name": "Lighthouse Hill", "rect": Rect2(240.0, 130.0, 460.0, 230.0), "owner": "Port of Meridian", "mult": 5.0},
        {"id": "E2", "name": "Gull Meadow", "rect": Rect2(860.0, 130.0, 460.0, 230.0), "owner": "Port of Meridian", "mult": 5.0},
        {"id": "E3", "name": "Pinecrest Rise", "rect": Rect2(1440.0, 130.0, 460.0, 230.0), "owner": "Port of Meridian", "mult": 5.0},
        {"id": "E4", "name": "Market Corner", "rect": Rect2(592.0, 384.0, 198.0, 208.0), "owner": "Port of Meridian", "mult": 6.0},
    ],
    "north": [
        {"id": "N1", "name": "Campus Green", "rect": Rect2(380.0, 720.0, 290.0, 200.0), "owner": "Partner Ridge Development", "mult": 7.0},
        {"id": "N2", "name": "Lab Annex", "rect": Rect2(2330.0, 720.0, 320.0, 200.0), "owner": "Partner Ridge Development", "mult": 7.0},
        {"id": "N3", "name": "Lakeside Woods", "rect": Rect2(2440.0, 1720.0, 460.0, 300.0), "owner": "Ridge County Parks", "mult": 5.0},
        {"id": "N4", "name": "Summit Corner", "rect": Rect2(776.0, 300.0, 288.0, 252.0), "owner": "Partner Ridge Development", "mult": 8.0},
        {"id": "N5", "name": "Ring Plaza Corner", "rect": Rect2(1938.0, 300.0, 288.0, 252.0), "owner": "Partner Ridge Development", "mult": 8.0},
        {"id": "N6", "name": "Avenue Corner", "rect": Rect2(1247.0, 1280.0, 198.0, 250.0), "owner": "Partner Ridge Development", "mult": 8.0},
    ],
    "south": [
        {"id": "S1", "name": "Capitol Green", "rect": Rect2(1040.0, 230.0, 380.0, 260.0), "owner": "Southgate Municipal", "mult": 5.0},
        {"id": "S2", "name": "Permit Row", "rect": Rect2(2740.0, 230.0, 230.0, 280.0), "owner": "Southgate Municipal", "mult": 5.0},
        {"id": "S3", "name": "Mast Green", "rect": Rect2(44.0, 292.0, 276.0, 260.0), "owner": "Southgate Municipal", "mult": 6.0},
        {"id": "S4", "name": "Contract Corner", "rect": Rect2(2151.0, 290.0, 226.0, 250.0), "owner": "Southgate Municipal", "mult": 6.0},
    ],
    "northwest": [
        {"id": "NW1", "name": "North Meadow", "rect": Rect2(100.0, 270.0, 480.0, 220.0), "owner": "Compute Park Trust", "mult": 6.0},
        {"id": "NW2", "name": "Firmware Field", "rect": Rect2(680.0, 300.0, 420.0, 260.0), "owner": "Compute Park Trust", "mult": 6.0},
        {"id": "NW3", "name": "Foundry Green", "rect": Rect2(1980.0, 280.0, 400.0, 300.0), "owner": "Compute Park Trust", "mult": 6.0},
        {"id": "NW4", "name": "Innovation Corner", "rect": Rect2(859.0, 800.0, 226.0, 240.0), "owner": "Compute Park Trust", "mult": 7.0},
        {"id": "NW5", "name": "Cloud Row", "rect": Rect2(2694.0, 838.0, 292.0, 202.0), "owner": "Compute Park Trust", "mult": 7.0},
        {"id": "NW6", "name": "Fernwood Edge", "rect": Rect2(3222.0, 1320.0, 348.0, 280.0), "owner": "Compute Park Trust", "mult": 5.0},
    ],
    "northeast": [
        {"id": "NE1", "name": "Pylon Meadow", "rect": Rect2(80.0, 430.0, 480.0, 220.0), "owner": "Energy Tech Park Authority", "mult": 4.0},
        {"id": "NE2", "name": "Greenhouse Rise", "rect": Rect2(2820.0, 430.0, 560.0, 260.0), "owner": "Energy Tech Park Authority", "mult": 4.0},
        {"id": "NE3", "name": "Gridstack Corner", "rect": Rect2(1384.0, 832.0, 192.0, 208.0), "owner": "Energy Tech Park Authority", "mult": 5.0},
    ],
    "southeast": [
        {"id": "SE1", "name": "Exchange Green", "rect": Rect2(60.0, 270.0, 420.0, 430.0), "owner": "Hosting Exchange Holdings", "mult": 6.0},
        {"id": "SE2", "name": "Broker's Meadow", "rect": Rect2(800.0, 280.0, 560.0, 330.0), "owner": "Hosting Exchange Holdings", "mult": 6.0},
        {"id": "SE3", "name": "Harbour View", "rect": Rect2(1940.0, 250.0, 560.0, 340.0), "owner": "Hosting Exchange Holdings", "mult": 6.0},
        {"id": "SE4", "name": "Tenant Row", "rect": Rect2(708.0, 834.0, 226.0, 206.0), "owner": "Hosting Exchange Holdings", "mult": 7.0},
    ],
    "southwest": [
        {"id": "SW1", "name": "Windmill Flat", "rect": Rect2(1980.0, 260.0, 420.0, 300.0), "owner": "Sage County", "mult": 1.5},
        {"id": "SW2", "name": "Ranch Corner", "rect": Rect2(4960.0, 1720.0, 380.0, 260.0), "owner": "Sage County", "mult": 1.5},
        {"id": "SW3", "name": "Registry Corner", "rect": Rect2(2944.0, 1236.0, 216.0, 208.0), "owner": "Sage County", "mult": 2.0},
    ],
    "polytech": [
        {"id": "PT1", "name": "Campus Corner", "rect": Rect2(1326.0, 760.0, 340.0, 280.0), "owner": "Canyon Polytech", "mult": 4.0},
    ],
    "westgate": [
        {"id": "WG1", "name": "Westgate Common", "rect": Rect2(1980.0, 1250.0, 440.0, 280.0), "owner": "City of Westgate", "mult": 6.0},
        {"id": "WG2", "name": "Exchange Corner", "rect": Rect2(690.0, 800.0, 320.0, 240.0), "owner": "City of Westgate", "mult": 7.0},
    ],
    "neoncore": [
        {"id": "NC1", "name": "Pump House Corner", "rect": Rect2(3162.0, 2010.0, 194.0, 260.0), "owner": "Neon Bay District", "mult": 15.0},
        {"id": "NC2", "name": "Ledger Street", "rect": Rect2(1232.0, 1276.0, 290.0, 256.0), "owner": "Neon Bay District", "mult": 20.0},
        {"id": "NC3", "name": "Harbor Street", "rect": Rect2(344.0, 2010.0, 330.0, 316.0), "owner": "Neon Bay District", "mult": 16.0},
    ],
    "neonheights": [
        {"id": "NH1", "name": "Model Garden Corner", "rect": Rect2(2572.0, 2030.0, 226.0, 270.0), "owner": "Neon Heights District", "mult": 14.0},
        {"id": "NH2", "name": "Nanowafer Yard", "rect": Rect2(1522.0, 2040.0, 214.0, 264.0), "owner": "Neon Heights District", "mult": 14.0},
        {"id": "NH3", "name": "Neural Block", "rect": Rect2(1392.0, 1276.0, 336.0, 256.0), "owner": "Neon Heights District", "mult": 18.0},
    ],
    "neonfoundry": [
        {"id": "NF1", "name": "Container Yard", "rect": Rect2(2572.0, 1996.0, 226.0, 320.0), "owner": "Neon Foundry District", "mult": 11.0},
        {"id": "NF2", "name": "Rivet Lot", "rect": Rect2(392.0, 2010.0, 282.0, 316.0), "owner": "Neon Foundry District", "mult": 11.0},
        {"id": "NF3", "name": "Pallet Block", "rect": Rect2(1412.0, 1276.0, 316.0, 256.0), "owner": "Neon Foundry District", "mult": 13.0},
    ],
    "ironworks": [
        {"id": "IW1", "name": "Motor Row West", "rect": Rect2(230.0, 1240.0, 500.0, 270.0), "owner": "Ironworks Freight", "mult": 3.0},
        {"id": "IW2", "name": "Motor Row East", "rect": Rect2(1070.0, 1240.0, 460.0, 270.0), "owner": "Ironworks Freight", "mult": 3.0},
        {"id": "IW3", "name": "Depot Yard", "rect": Rect2(622.0, 836.0, 376.0, 204.0), "owner": "Ironworks Freight", "mult": 3.5},
    ],
}

## What can be built on a lot. rev = monthly revenue before the region fit;
## kw = power drawn (paid at market price, x load x hours); sell_kw = solar
## output sold; host_kw = client miners billed per kWh.
const BUSINESSES: Array = [
    {"id": "diner", "name": "Diner & Fuel Stop", "short": "DINER", "cost": 240000.0, "days": 20.0, "rev": 38000.0, "upkeep": 24000.0, "kw": 40.0, "load": 0.7,
        "ground": "asphalt", "fit": {"southwest": 1.5, "east": 1.2, "south": 1.1, "polytech": 1.2, "ironworks": 1.2, "westgate": 1.2, "northwest": 0.9, "northeast": 0.8,
            "neonheights": 1.8, "neoncore": 1.9, "neonfoundry": 1.7},
        "blurb": "Coffee, burgers and diesel for site crews and truckers."},
    {"id": "repair", "name": "ASIC Repair Shop", "short": "REPAIR", "cost": 380000.0, "days": 25.0, "rev": 44000.0, "upkeep": 22000.0, "kw": 60.0, "load": 0.8,
        "ground": "asphalt", "fit": {"east": 1.3, "southeast": 1.2, "northeast": 1.1, "ironworks": 1.2, "polytech": 1.1, "north": 0.9, "neonheights": 1.2, "neonfoundry": 1.7},
        "blurb": "Fixes hashboards and fans for the region, your fleet first: +0.1% uptime (up to three shops)."},
    {"id": "office", "name": "Co-working Offices", "short": "OFFICES", "cost": 950000.0, "days": 45.0, "rev": 78000.0, "upkeep": 30000.0, "kw": 120.0, "load": 0.6,
        "ground": "concrete", "fit": {"north": 1.4, "northwest": 1.3, "southeast": 1.3, "south": 1.1, "westgate": 1.4, "southwest": 0.6, "ironworks": 0.7, "northeast": 0.8,
            "neonheights": 1.8, "neoncore": 2.0, "neonfoundry": 1.4},
        "blurb": "Desks and meeting rooms let by the month to start-ups and brokers."},
    {"id": "freight", "name": "Freight Depot", "short": "FREIGHT", "cost": 1100000.0, "days": 40.0, "rev": 90000.0, "upkeep": 36000.0, "kw": 90.0, "load": 0.7,
        "ground": "asphalt", "fit": {"east": 1.5, "southeast": 1.2, "southwest": 1.1, "ironworks": 1.4, "north": 0.8, "polytech": 0.8, "westgate": 0.9,
            "neonheights": 0.7, "neoncore": 0.7, "neonfoundry": 1.3},
        "blurb": "Cross-dock warehouse: containers in, trucks out."},
    {"id": "greenhouse", "name": "Heat-recovery Greenhouse", "short": "GREENS", "cost": 680000.0, "days": 35.0, "rev": 52000.0, "upkeep": 18000.0, "kw": 60.0, "load": 0.8,
        "ground": "gravel", "fit": {"northeast": 1.4, "north": 1.1, "southwest": 0.9, "neonheights": 0.9, "neoncore": 0.9},
        "blurb": "An immersion tank of miners heats the glass: tomatoes and herbs all winter."},
    {"id": "solar", "name": "Solar Farm (1.5 MW)", "short": "SOLAR", "cost": 650000.0, "days": 50.0, "rev": 0.0, "upkeep": 4000.0, "kw": 0.0, "load": 0.0,
        "sell_kw": 1500.0, "ground": "gravel", "fit": {},
        "blurb": "Sells its power under a long-term contract at about twice the market price. Best in the desert sun."},
    {"id": "battery", "name": "Battery Storage (4 MWh)", "short": "STORAGE", "cost": 1300000.0, "days": 45.0, "rev": 60000.0, "upkeep": 8000.0, "kw": 20.0, "load": 1.0,
        "ground": "gravel", "fit": {"south": 1.3, "northeast": 1.2, "neoncore": 1.4},
        "blurb": "Paid by the grid operator to steady the frequency and cover the evening peak."},
    {"id": "ai", "name": "AI Inference Hall", "short": "AI", "cost": 4800000.0, "days": 90.0, "rev": 360000.0, "upkeep": 70000.0, "kw": 1400.0, "load": 0.85,
        "ground": "concrete", "fit": {"northwest": 1.3, "northeast": 1.15, "north": 1.1, "southeast": 1.1, "westgate": 1.1, "southwest": 0.75, "east": 0.9, "ironworks": 0.9,
            "neonheights": 1.6, "neoncore": 1.45, "neonfoundry": 1.2},
        "blurb": "GPU racks rented by the hour to AI companies. Big, hungry, very profitable."},
    {"id": "hosting", "name": "Hosting Yard (1 MW)", "short": "HOSTING", "cost": 520000.0, "days": 35.0, "rev": 15000.0, "upkeep": 4000.0, "kw": 0.0, "load": 0.92,
        "host_kw": 1000.0, "ground": "gravel", "fit": {"southeast": 1.2, "northwest": 1.1},
        "blurb": "Containers of clients' miners. They pay a monthly fee and the hosting rate per kWh (at least your power cost + 1.5¢); you pay the grid."},
    {"id": "training", "name": "Training Facility", "short": "TRAINING", "cost": 25000.0, "days": 14.0, "rev": 0.0, "upkeep": 400.0, "kw": 15.0, "load": 0.5,
        "ground": "concrete", "fit": {},
        "blurb": "Where your staff learn: XP x1.00 as a Training Room, up to x2.00 as an Advanced Technology Institute. It grows in place, one level at a time, if the lot is big enough. One per company."},
    {"id": "rnd", "name": "R&D Lab", "short": "R&D LAB", "cost": 450000.0, "days": 40.0, "rev": 0.0, "upkeep": 9000.0, "kw": 60.0, "load": 0.8,
        "ground": "concrete", "fit": {},
        "blurb": "Where your engineers work toward the most powerful, most efficient miner: patents and chip designs come faster, and breakthroughs make every chip you design better. One per company."},
]

## The training facility, level by level (cost and XP multiplier come from
## franchise_staff.gd FACILITIES). Each level is a bigger campus and needs a
## lot with room for it: build-zone width (lot width - 28 px) and acres.
## days = build time; upkeep a month; kw drawn while open.
const TRAINING := [
    {},
    {"days": 14.0, "upkeep": 400.0, "kw": 15.0, "min_w": 150.0, "min_acres": 0.0},
    {"days": 30.0, "upkeep": 2500.0, "kw": 60.0, "min_w": 260.0, "min_acres": 1.4},
    {"days": 60.0, "upkeep": 12000.0, "kw": 200.0, "min_w": 352.0, "min_acres": 2.4},
    {"days": 120.0, "upkeep": 60000.0, "kw": 600.0, "min_w": 392.0, "min_acres": 3.0},
    {"days": 180.0, "upkeep": 200000.0, "kw": 1500.0, "min_w": 432.0, "min_acres": 3.6},
]

static func training_spec(level: int) -> Dictionary:
    var lv := clampi(level, 1, TRAINING.size() - 1)
    var spec: Dictionary = (TRAINING[lv] as Dictionary).duplicate()
    var fac := FStaff.facility(lv)
    spec["level"] = lv
    spec["name"] = String(fac["name"])
    spec["cost"] = float(fac["cost"])
    spec["mult"] = float(fac["mult"])
    return spec

## Whether a training facility of `level` fits on the lot.
static func training_fits(lot_def: Dictionary, level: int) -> bool:
    if lot_def.is_empty() or level < 1 or level >= TRAINING.size():
        return false
    var spec: Dictionary = TRAINING[level]
    var r: Rect2 = lot_def["rect"]
    return r.size.x - 28.0 >= float(spec["min_w"]) and acres(lot_def) >= float(spec["min_acres"])

## The biggest training facility the lot can hold (0 if none).
static func training_max_level(lot_def: Dictionary) -> int:
    var best := 0
    for lv in range(1, TRAINING.size()):
        if training_fits(lot_def, lv):
            best = lv
    return best

## The building names on a training campus, by level.
const TRAINING_SIGNS := ["", "TRAINING", "TECH LAB", "ACADEMY", "UNIVERSITY", "INSTITUTE"]

## v0.204 Every business grows in place, one level at a time, as far as its
## lot has room. LEVELS[biz][n-1] is level n: name, sign word, scale (revenue,
## upkeep, power drawn, power sold and hosting all x scale of Lv1), build
## days, and what the lot needs. Buildings need min_acres and a build zone
## wide enough for the level's row of buildings (_level_row); solar, storage
## and hosting need room for `fill` (solar: metres of panel rows; storage:
## battery units; hosting: containers, 1 MW each). An upgrade costs the Lv1
## price x the scale it adds x UPGRADE_PREMIUM; it builds while the level
## below keeps running. Training levels are TRAINING above.
const UPGRADE_PREMIUM := 1.1
const LEVELS := {
    "diner": [
        {"name": "Diner & Fuel Stop", "sign": "DINER", "scale": 1.0, "days": 20.0},
        {"name": "Truck Stop", "sign": "TRUCK STOP", "scale": 2.2, "days": 35.0, "min_acres": 1.5},
        {"name": "Travel Plaza", "sign": "TRAVEL PLAZA", "scale": 4.0, "days": 55.0, "min_acres": 2.4},
    ],
    "repair": [
        {"name": "ASIC Repair Shop", "sign": "REPAIR", "scale": 1.0, "days": 25.0},
        {"name": "ASIC Repair Center", "sign": "REPAIR CTR", "scale": 2.2, "days": 40.0, "min_acres": 1.5},
        {"name": "Refurbishment Plant", "sign": "REFURB", "scale": 4.0, "days": 60.0, "min_acres": 2.4},
    ],
    "office": [
        {"name": "Co-working Offices", "sign": "OFFICES", "scale": 1.0, "days": 45.0},
        {"name": "Office Block", "sign": "OFFICE BLOCK", "scale": 2.2, "days": 75.0, "min_acres": 1.5},
        {"name": "Office Campus", "sign": "CAMPUS", "scale": 4.0, "days": 120.0, "min_acres": 2.4},
    ],
    "freight": [
        {"name": "Freight Depot", "sign": "FREIGHT", "scale": 1.0, "days": 40.0},
        {"name": "Distribution Center", "sign": "DISTRIBUTION", "scale": 2.2, "days": 60.0, "min_acres": 1.5},
        {"name": "Logistics Hub", "sign": "LOGISTICS", "scale": 4.0, "days": 90.0, "min_acres": 2.4},
    ],
    "greenhouse": [
        {"name": "Heat-recovery Greenhouse", "sign": "GREENS", "scale": 1.0, "days": 35.0},
        {"name": "Greenhouse Range", "sign": "GREENHOUSES", "scale": 2.2, "days": 50.0, "min_acres": 1.5},
        {"name": "Agri-tech Campus", "sign": "AGRI-TECH", "scale": 4.0, "days": 75.0, "min_acres": 2.4},
    ],
    "solar": [
        {"name": "Solar Farm (1.5 MW)", "sign": "SOLAR 1.5MW", "scale": 1.0, "days": 50.0, "fill": 180.0},
        {"name": "Solar Farm (3 MW)", "sign": "SOLAR 3MW", "scale": 2.0, "days": 65.0, "fill": 600.0},
        {"name": "Solar Farm (5 MW)", "sign": "SOLAR 5MW", "scale": 10.0 / 3.0, "days": 90.0, "fill": 1000.0},
        {"name": "Solar Farm (8 MW)", "sign": "SOLAR 8MW", "scale": 16.0 / 3.0, "days": 120.0, "fill": 1600.0},
        {"name": "Solar Farm (11 MW)", "sign": "SOLAR 11MW", "scale": 22.0 / 3.0, "days": 150.0, "fill": 2200.0},
    ],
    "battery": [
        {"name": "Battery Storage (4 MWh)", "sign": "STORAGE", "scale": 1.0, "days": 45.0, "fill": 1.0},
        {"name": "Battery Storage (8 MWh)", "sign": "STORAGE 8", "scale": 2.0, "days": 60.0, "fill": 2.0},
        {"name": "Battery Storage (16 MWh)", "sign": "STORAGE 16", "scale": 4.0, "days": 90.0, "fill": 4.0},
        {"name": "Battery Storage (32 MWh)", "sign": "STORAGE 32", "scale": 8.0, "days": 120.0, "fill": 8.0},
    ],
    "ai": [
        {"name": "AI Inference Hall", "sign": "AI", "scale": 1.0, "days": 90.0},
        {"name": "AI Campus", "sign": "AI CAMPUS", "scale": 2.2, "days": 150.0, "min_acres": 2.4},
        {"name": "AI Supercluster", "sign": "SUPERCLUSTER", "scale": 4.0, "days": 240.0, "min_acres": 3.4},
    ],
    "hosting": [
        {"name": "Hosting Yard (1 MW)", "sign": "HOSTING", "scale": 1.0, "days": 35.0, "fill": 1.0},
        {"name": "Hosting Yard (2 MW)", "sign": "HOSTING 2MW", "scale": 2.0, "days": 45.0, "fill": 2.0},
        {"name": "Hosting Yard (4 MW)", "sign": "HOSTING 4MW", "scale": 4.0, "days": 60.0, "fill": 4.0},
        {"name": "Hosting Yard (7 MW)", "sign": "HOSTING 7MW", "scale": 7.0, "days": 90.0, "fill": 7.0},
        {"name": "Hosting Yard (11 MW)", "sign": "HOSTING 11MW", "scale": 11.0, "days": 120.0, "fill": 11.0},
    ],
    "rnd": [
        {"name": "R&D Lab", "sign": "R&D LAB", "scale": 1.0, "days": 40.0},
        {"name": "R&D Center", "sign": "R&D CENTER", "scale": 2.6, "days": 70.0, "min_acres": 1.5},
        {"name": "Silicon Research Campus", "sign": "SILICON LAB", "scale": 6.0, "days": 110.0, "min_acres": 2.4},
        {"name": "Advanced Computing Institute", "sign": "R&D INST", "scale": 14.0, "days": 160.0, "min_acres": 3.0},
    ],
}
const FILL_KINDS := ["solar", "battery", "hosting"]

static func level_count(biz_id: String) -> int:
    if biz_id == "training":
        return TRAINING.size() - 1
    return (LEVELS.get(biz_id, []) as Array).size()

## Business biz_id at level n: the BUSINESSES entry scaled to that level,
## with "level", "levels", "name", "sign", "cost" (to build this level: Lv1
## new, or the upgrade from n-1), "days" and the lot it needs.
static func level_spec(biz_id: String, level: int) -> Dictionary:
    var b := business(biz_id)
    if b.is_empty():
        return {}
    var n := level_count(biz_id)
    var lv := clampi(level, 1, maxi(1, n))
    var spec: Dictionary = b.duplicate(true)
    spec["level"] = lv
    spec["levels"] = n
    if biz_id == "training":
        var t := training_spec(lv)
        for k in t.keys():
            spec[k] = t[k]
        spec["sign"] = TRAINING_SIGNS[lv]
        spec["rev"] = 0.0
        return spec
    var row: Dictionary = (LEVELS[biz_id] as Array)[lv - 1]
    var sc := float(row["scale"])
    spec["name"] = String(row["name"])
    spec["sign"] = String(row["sign"])
    spec["scale"] = sc
    spec["days"] = float(row["days"])
    spec["min_acres"] = float(row.get("min_acres", 0.0))
    spec["fill"] = float(row.get("fill", 0.0))
    for k in ["rev", "upkeep", "kw", "sell_kw", "host_kw"]:
        if b.has(k):
            spec[k] = float(b[k]) * sc
    if lv > 1:
        var below := float(((LEVELS[biz_id] as Array)[lv - 2] as Dictionary)["scale"])
        spec["cost"] = roundf(float(b["cost"]) * (sc - below) * UPGRADE_PREMIUM / 1000.0) * 1000.0
    return spec

## Whether level n of biz_id fits on the lot. Lv1 of everything fits every
## lot (the validator lays each out on all of them).
static func level_fits(lot_def: Dictionary, biz_id: String, level: int) -> bool:
    if lot_def.is_empty() or level < 1 or level > level_count(biz_id):
        return false
    if biz_id == "training":
        return training_fits(lot_def, level)
    if level == 1:
        return true
    var spec := level_spec(biz_id, level)
    if biz_id in FILL_KINDS:
        return fill_capacity(lot_def, biz_id) >= float(spec["fill"]) - 0.5
    var r: Rect2 = lot_def["rect"]
    return acres(lot_def) >= float(spec["min_acres"]) and row_width(_level_row(r, biz_id, level, "BRAND", "BRAND", 0)) <= r.size.x - 28.0

## The highest level of biz_id the lot has room for.
static func max_level(lot_def: Dictionary, biz_id: String) -> int:
    var best := 0
    for lv in range(1, level_count(biz_id) + 1):
        if level_fits(lot_def, biz_id, lv):
            best = lv
    return best

## How much solar (row length), storage (units) or hosting (containers) the
## lot can hold.
static func fill_capacity(lot_def: Dictionary, biz_id: String) -> float:
    var c := compose(lot_def, biz_id, "X", 1.0, 0)
    var total := 0.0
    for d in c["decor"]:
        match String(d["kind"]):
            "pv_row":
                total += float(d["len"])
            "battery", "miner_box":
                total += 1.0
    return total

## Width a row of buildings takes in the build zone (left margin 8, gaps 16,
## right margin 4).
static func row_width(pieces: Array) -> float:
    if pieces.is_empty():
        return 0.0
    var w := 12.0 + 16.0 * float(pieces.size() - 1)
    for p in pieces:
        w += float((p as Dictionary)["fw"])
    return w

## Lays a row of buildings out left to right along the back of the zone.
static func _place_row(decor: Array, zone: Rect2, by: float, pieces: Array) -> void:
    var x := zone.position.x + 8.0
    for p in pieces:
        var d: Dictionary = (p as Dictionary).duplicate()
        var fw := float(d["fw"])
        d["pos"] = Vector2(roundf(x + float(d.get("off", fw * 0.5))), by)
        d.erase("fw")
        d.erase("off")
        decor.append(d)
        x += fw + 16.0

## The buildings of level 2+ of a building business, left to right. fw =
## the ground the piece takes; off = where its base point sits from its
## left edge (half of fw unless given).
static func _level_row(r: Rect2, biz_id: String, level: int, brand_name: String, name: String, sd: int) -> Array:
    var z := zones(r)
    var zone: Rect2 = z["zone"]
    var tower_h := clampf(zone.end.y - 4.0 - r.position.y + 50.0, 130.0, 250.0)
    match biz_id:
        "diner":
            var gw := 150.0 if level == 2 else 220.0
            var dw := 110.0 if level == 2 else 130.0
            return [
                {"kind": "gas_station", "w": gw, "fw": gw, "name": "%s FUEL" % brand_name, "main": true, "frame": Vector2(gw, 150.0)},
                {"kind": "diner", "w": dw, "fw": dw, "name": name, "main": true, "frame": Vector2(dw, 120.0)},
            ]
        "repair":
            var w1 := 160.0 if level == 2 else 220.0
            var w2 := 100.0 if level == 2 else 120.0
            return [
                {"kind": "warehouse", "w": w1, "fw": w1, "wall": 100.0 if level == 2 else 110.0, "roof": 34.0, "name": "%s %s" % [brand_name, "REPAIR" if level == 2 else "REFURB"], "accent": Color("ff7a1a"), "sd": sd,
                    "main": true, "frame": Vector2(w1, 124.0)},
                {"kind": "warehouse", "w": w2, "fw": w2, "wall": 80.0, "roof": 28.0, "name": "TEST BAY" if level == 2 else "REPAIR", "accent": Color("ff7a1a"), "sd": sd + 1,
                    "main": true, "frame": Vector2(w2, 100.0)},
            ]
        "office":
            var tw1 := 90.0 if level == 2 else 140.0
            var tw2 := 90.0 if level == 2 else 110.0
            var h1 := minf(tower_h, 180.0) if level == 2 else tower_h
            var h2 := roundf(h1 * 0.8)
            return [
                {"kind": "glass_tower", "w": tw1, "h": h1, "fw": tw1 + 36.0, "off": 18.0 + tw1 * 0.5, "style": "stepped" if h1 > 180.0 else "flat", "glass": "teal",
                    "name": brand_name, "main": true, "frame": Vector2(tw1 + 36.0, h1 * 0.85)},
                {"kind": "glass_tower", "w": tw2, "h": h2, "fw": tw2 + 36.0, "off": 18.0 + tw2 * 0.5, "style": "flat", "glass": "blue" if level == 3 else "teal",
                    "name": "", "main": true, "frame": Vector2(tw2 + 36.0, h2 * 0.85)},
            ]
        "freight":
            if level == 2:
                return [{"kind": "warehouse", "w": 270.0, "fw": 270.0, "wall": 110.0, "roof": 36.0, "name": name, "accent": Color("2a5d8f"), "sd": sd,
                    "main": true, "frame": Vector2(270.0, 136.0)}]
            return [
                {"kind": "warehouse", "w": 240.0, "fw": 240.0, "wall": 116.0, "roof": 38.0, "name": name, "accent": Color("2a5d8f"), "sd": sd,
                    "main": true, "frame": Vector2(240.0, 140.0)},
                {"kind": "warehouse", "w": 110.0, "fw": 110.0, "wall": 90.0, "roof": 30.0, "name": "CROSS-DOCK", "accent": Color("2a5d8f"), "sd": sd + 1,
                    "main": true, "frame": Vector2(110.0, 110.0)},
            ]
        "greenhouse":
            if level == 2:
                return [
                    {"kind": "greenhouse", "w": 136.0, "fw": 136.0, "name": brand_name, "sd": sd, "main": true, "frame": Vector2(136.0, 110.0)},
                    {"kind": "immersion", "fw": 124.0, "off": 46.0, "sd": sd},
                ]
            return [
                {"kind": "greenhouse", "w": 120.0, "fw": 120.0, "name": brand_name, "sd": sd, "main": true, "frame": Vector2(120.0, 110.0)},
                {"kind": "greenhouse", "w": 100.0, "fw": 100.0, "name": "", "sd": sd + 1, "main": true, "frame": Vector2(100.0, 110.0)},
                {"kind": "immersion", "fw": 124.0, "off": 46.0, "sd": sd},
            ]
        "ai":
            if level == 2:
                return [
                    {"kind": "data_center", "w": 230.0, "fw": 230.0, "name": "%s AI" % brand_name, "accent": Color("b48cff"), "main": true, "frame": Vector2(230.0, 150.0)},
                    {"kind": "transformer", "level": 1, "fw": 112.0},
                ]
            return [
                {"kind": "data_center", "w": 220.0, "fw": 220.0, "name": "%s AI" % brand_name, "accent": Color("b48cff"), "main": true, "frame": Vector2(220.0, 150.0)},
                {"kind": "data_center", "w": 140.0, "fw": 140.0, "name": "", "accent": Color("b48cff"), "main": true, "frame": Vector2(140.0, 150.0)},
                {"kind": "transformer", "level": 1, "fw": 112.0},
            ]
        "rnd":
            var cy := Color("35c9ff")
            if level == 2:
                return [
                    {"kind": "glass_tower", "w": 100.0, "h": minf(tower_h, 170.0), "fw": 136.0, "off": 68.0, "style": "flat", "glass": "blue", "name": brand_name,
                        "main": true, "frame": Vector2(136.0, minf(tower_h, 170.0) * 0.85)},
                    {"kind": "warehouse", "w": 130.0, "fw": 130.0, "wall": 90.0, "roof": 28.0, "name": "CLEAN ROOM", "accent": cy, "sd": sd, "main": true, "frame": Vector2(130.0, 110.0)},
                ]
            if level == 3:
                return [
                    {"kind": "data_center", "w": 190.0, "fw": 190.0, "name": "%s R&D" % brand_name, "accent": cy, "main": true, "frame": Vector2(190.0, 150.0)},
                    {"kind": "glass_tower", "w": 104.0, "h": tower_h, "fw": 140.0, "off": 70.0, "style": "stepped" if tower_h > 180.0 else "flat", "glass": "blue", "name": brand_name,
                        "main": true, "frame": Vector2(140.0, tower_h * 0.85)},
                ]
            return [
                {"kind": "data_center", "w": 190.0, "fw": 190.0, "name": "%s R&D" % brand_name, "accent": cy, "main": true, "frame": Vector2(190.0, 150.0)},
                {"kind": "glass_tower", "w": 104.0, "h": tower_h, "fw": 140.0, "off": 70.0, "style": "stepped" if tower_h > 180.0 else "flat", "glass": "blue", "name": brand_name,
                    "main": true, "frame": Vector2(140.0, tower_h * 0.85)},
                {"kind": "dish", "fw": 60.0, "sd": sd},
            ]
    return []

## Solar capacity factor by region (sunshine).
const SUN := {"southwest": 0.29, "south": 0.24, "east": 0.21, "southeast": 0.22, "northeast": 0.2, "northwest": 0.19, "north": 0.19, "west": 0.22,
    "polytech": 0.26, "westgate": 0.22, "ironworks": 0.21, "neonheights": 0.13, "neoncore": 0.13, "neonfoundry": 0.16}
## Solar sells at this multiple of the market price (contract + certificates).
const SOLAR_PREMIUM := 2.0
## Hosting clients pay at least your power cost plus this, per kWh.
const HOST_MARGIN := 0.015
## The lot sign's corner (front left), kept clear of everything else.
const SIGN_ZONE := 190.0
const SIGN_H := 56.0
## A freight truck on the map (scaled with every vehicle).
const TRUCK_LEN := 176.0 * VehicleScale.SCALE

static func lots(region_id: String) -> Array:
    return LOTS.get(region_id, [])

## Every lot on every map, each with its "region".
static func all_lots() -> Array:
    var out: Array = []
    for rid in LOTS.keys():
        for l in LOTS[rid]:
            var lot: Dictionary = (l as Dictionary).duplicate()
            lot["region"] = String(rid)
            out.append(lot)
    return out

static func lot(id: String) -> Dictionary:
    for l in all_lots():
        if String((l as Dictionary)["id"]) == id:
            return l
    return {}

static func acres(lot_def: Dictionary) -> float:
    var r: Rect2 = lot_def["rect"]
    return r.size.x * r.size.y / ACRE_PX

static func business(id: String) -> Dictionary:
    for b in BUSINESSES:
        if String((b as Dictionary)["id"]) == id:
            return b
    return {}

static func ids() -> Array:
    var out: Array = []
    for b in BUSINESSES:
        out.append(String((b as Dictionary)["id"]))
    return out

## Brand shown on a business: the company's first word, upper case.
static func brand(company: String) -> String:
    var word := company.strip_edges().split(" ", false)
    var b := String(word[0]) if not word.is_empty() else "HASH"
    return b.to_upper().substr(0, 10)

static func title(biz_id: String, company: String) -> String:
    var b := business(biz_id)
    if b.is_empty():
        return ""
    return "%s %s" % [brand(company), String(b["short"])]

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

## Where the lot's sign stands: the front-left corner (ground point).
static func sign_base(lot_def: Dictionary) -> Vector2:
    var r: Rect2 = lot_def["rect"]
    return Vector2(roundf(r.position.x + 14.0 + minf(SIGN_ZONE, r.size.x - 28.0) * 0.5), r.end.y - 6.0)

## Ground the sign and its board take up; nothing else stands there, and no
## tree just in front of it.
static func sign_keep_out(lot_def: Dictionary) -> Rect2:
    var r: Rect2 = lot_def["rect"]
    return Rect2(Vector2(r.position.x, r.end.y - SIGN_H - 10.0), Vector2(minf(SIGN_ZONE + 14.0, r.size.x), SIGN_H + 10.0))

## The parts of a lot: the inset area, the build zone at the back and the
## yard along the front (parking, deliveries, the sign).
static func zones(r: Rect2) -> Dictionary:
    var a := r.grow(-14.0)
    var yard_h := clampf(a.size.y * 0.3, 56.0, 100.0)
    var zone := Rect2(a.position, Vector2(a.size.x, a.size.y - yard_h))
    var yard := Rect2(Vector2(a.position.x, a.end.y - yard_h), Vector2(a.size.x, yard_h))
    return {"a": a, "zone": zone, "yard": yard}

## Bases (bottom centre) of a grid of pieces drawn w x h, stepped by step,
## centred across area, back to front, clear of the keep-out rects.
static func _grid(area: Rect2, w: float, h: float, step: Vector2, keep_out: Array) -> Array:
    var out: Array = []
    var cols := int(floor((area.size.x - w) / step.x)) + 1
    if cols < 1:
        return out
    var x0 := area.position.x + (area.size.x - (w + float(cols - 1) * step.x)) * 0.5 + w * 0.5
    var y := area.position.y + h
    while y <= area.end.y + 0.5:
        for c in range(cols):
            var x := x0 + float(c) * step.x
            var box := Rect2(Vector2(x - w * 0.5, y - h), Vector2(w, h))
            if not _hits(box, keep_out):
                out.append(Vector2(roundf(x), roundf(y)))
        y += step.y
    return out

## The fuller of two grids: across the whole area around the reserved
## corner, or in the strip left of it (better on narrow lots).
static func _best_grid(area: Rect2, w: float, h: float, step: Vector2, sign_out: Rect2, reserve: Rect2) -> Array:
    var around := _grid(area, w, h, step, [sign_out, reserve])
    var strip := Rect2(area.position, Vector2(reserve.position.x - 6.0 - area.position.x, area.size.y))
    var beside := _grid(strip, w, h, step, [sign_out]) if strip.size.x >= w else []
    return beside if beside.size() > around.size() else around

static func _hits(box: Rect2, rects: Array) -> bool:
    for k in rects:
        if (k as Rect2).intersects(box):
            return true
    return false

## A business on its lot: {"ground": [{rect, kind, yard}], "decor": [scenery
## dicts]}. A decor may carry "box" (its drawn rect, for overlap tests) and
## "main" (the building a site raises as a steel frame first).
## progress < 1 draws the building site instead.
static func compose(lot_def: Dictionary, biz_id: String, company: String, progress: float, level: int = 1) -> Dictionary:
    var r: Rect2 = lot_def["rect"]
    var z := zones(r)
    var a: Rect2 = z["a"]
    var zone: Rect2 = z["zone"]
    var yard: Rect2 = z["yard"]
    var b := business(biz_id)
    var ground: Array = []
    var decor: Array = []
    if b.is_empty():
        return {"ground": ground, "decor": decor}
    var name := title(biz_id, company)
    var brand_name := brand(company)
    # level 0 = no cap (how much a fill lot can hold); buildings draw Lv1.
    var cap_all := level <= 0
    level = clampi(level, 1, maxi(1, level_count(biz_id)))
    var spec := level_spec(biz_id, level)
    if level >= 2 and biz_id != "training":
        name = "%s %s" % [brand_name, String(spec["sign"])]
    var fill := INF if cap_all else float(spec.get("fill", 0.0))
    var lv_row := _level_row(r, biz_id, level, brand_name, name, absi(hash(String(lot_def["id"]))) % 97) if level >= 2 else []
    var sd := absi(hash(String(lot_def["id"]))) % 97
    var by := zone.end.y - 4.0
    var sign_out := sign_keep_out(lot_def)
    var cars_x0 := sign_out.end.x + 8.0
    var front_y := yard.end.y - 8.0
    # Between two offices: the street's own transformer serves solar and
    # hosting, so the panels and containers get the whole lot.
    var narrow := a.size.x < 200.0
    ground.append({"rect": a, "kind": String(b["ground"]), "yard": yard})
    match biz_id:
        "diner":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var w := minf(196.0, zone.size.x - 24.0)
                var dx := zone.position.x + w * 0.5 + 16.0
                decor.append({"kind": "diner", "pos": Vector2(dx, by), "w": w, "name": name, "main": true, "frame": Vector2(w, 120.0)})
                if zone.end.x - (dx + w * 0.5) >= 150.0:
                    decor.append({"kind": "picnic", "pos": Vector2(roundf((dx + w * 0.5 + zone.end.x) * 0.5), by), "umbrella": Color("d8483a")})
        "repair":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var yard_room := zone.size.x >= 300.0
                var w := minf(zone.size.x - (150.0 if yard_room else 24.0), 160.0)
                decor.append({"kind": "warehouse", "pos": Vector2(zone.position.x + w * 0.5 + 10.0, by), "w": w, "wall": 100.0, "roof": 34.0,
                    "name": name, "accent": Color("ff7a1a"), "sd": sd, "main": true, "frame": Vector2(w, 120.0)})
                if yard_room:
                    decor.append({"kind": "laydown", "pos": Vector2(zone.end.x - 62.0, by), "variant": "pallets"})
                    decor.append({"kind": "bin", "pos": Vector2(zone.end.x - 66.0, by - 52.0), "color": Color("3d7a4a"), "sd": sd})
        "office":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var w := clampf(zone.size.x * 0.42, 120.0, 170.0)
                var h := clampf(by - r.position.y + 50.0, 130.0, 250.0)
                decor.append({"kind": "glass_tower", "pos": Vector2(zone.position.x + w * 0.5 + 34.0, by), "w": w, "h": h, "style": "stepped" if h > 180.0 else "flat",
                    "glass": "teal", "name": brand_name, "main": true, "frame": Vector2(w + 36.0, h * 0.85)})
                var bx := zone.position.x + w + 100.0
                var racks := mini(4, int(floor((zone.end.x - 4.0 - bx - 10.0) / 28.0)))
                if racks >= 2:
                    decor.append({"kind": "bike_rack", "pos": Vector2(bx, by), "n": racks, "sd": sd})
        "freight":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var w := minf(zone.size.x - 30.0, 240.0)
                decor.append({"kind": "warehouse", "pos": Vector2(zone.get_center().x, by), "w": w, "wall": 100.0, "roof": 34.0,
                    "name": name, "accent": Color("2a5d8f"), "sd": sd, "main": true, "frame": Vector2(w, 128.0)})
            var tx := cars_x0 + TRUCK_LEN * 0.5
            var k := 0
            while tx + TRUCK_LEN * 0.5 < a.end.x - 4.0 and k < level + 1:
                decor.append({"kind": "truck", "pos": Vector2(tx, front_y + 2.0), "right": k % 2 == 0, "cab": Color("e6e6e0") if k == 0 else Color("c8402e"), "box": Color("2a5d8f") if k == 0 else Color("e0ddd2")})
                tx += TRUCK_LEN + 24.0
                k += 1
            # A yard too short for a semi side on (vehicles are in proportion
            # with people, vehicle_scale.gd) runs box vans instead.
            if k == 0:
                var van_len := GridScenery.vehicle_len("van")
                var vx := cars_x0 + van_len * 0.5
                while vx + van_len * 0.5 < a.end.x - 4.0 and k < level + 1:
                    decor.append({"kind": "parked", "vehicle": "van", "pos": Vector2(vx, front_y + 2.0), "right": k % 2 == 0, "color": Color("e9ecef")})
                    vx += van_len + 20.0
                    k += 1
        "greenhouse":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var w := clampf(zone.size.x - 150.0, 60.0, 110.0)
                decor.append({"kind": "greenhouse", "pos": Vector2(zone.position.x + w * 0.5 + 8.0, by), "w": w, "name": name, "sd": sd, "main": true, "frame": Vector2(w, 110.0)})
                # Between two offices there is only room for the glass.
                if zone.end.x - 146.0 > zone.position.x + w + 8.0:
                    decor.append({"kind": "immersion", "pos": Vector2(zone.end.x - 76.0, by), "sd": sd})
            if a.end.x - cars_x0 > 120.0:
                decor.append({"kind": "laydown", "pos": Vector2(a.end.x - 60.0, front_y), "variant": "pallets"})
        "solar":
            var kva := Rect2(Vector2(a.end.x - 84.0, a.position.y), Vector2(84.0, 80.0))
            if narrow:
                kva = Rect2()
            else:
                decor.append({"kind": "kva", "pos": Vector2(a.end.x - 46.0, a.position.y + 74.0), "w": 72.0, "idx": sd % 2, "area": kva})
            var y := a.position.y + 52.0
            while y <= a.end.y - 2.0:
                var x0 := a.position.x + 8.0
                var x1 := a.end.x - 8.0
                var row := Rect2(Vector2(x0, y - 50.0), Vector2(x1 - x0, 56.0))
                if row.intersects(sign_out):
                    x0 = sign_out.end.x + 8.0
                if not narrow and row.intersects(kva):
                    x1 = kva.position.x - 8.0
                # Only as many panels as this level has, from the back.
                if x1 - x0 > fill:
                    x1 = x0 + maxf(fill, 120.0)
                if x1 - x0 >= 120.0 and fill > 0.0:
                    decor.append({"kind": "pv_row", "pos": Vector2(x0, y), "len": x1 - x0, "area": Rect2(Vector2(x0, y - 50.0), Vector2(x1 - x0, 56.0))})
                    fill -= x1 - x0
                y += 58.0
        "battery":
            var tf := Rect2(Vector2(a.end.x - 96.0, a.end.y - 104.0), Vector2(96.0, 104.0))
            decor.append({"kind": "transformer", "pos": Vector2(a.end.x - 48.0, a.end.y - 4.0), "level": 0, "area": tf})
            var n := 0
            for p in _best_grid(a.grow(-4.0), 156.0, 70.0, Vector2(164.0, 74.0), sign_out, tf):
                if float(n) >= fill:
                    break
                decor.append({"kind": "battery", "pos": p, "sd": sd + n, "area": Rect2(p + Vector2(-78.0, -66.0), Vector2(156.0, 70.0))})
                n += 1
        "ai":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var w := minf(zone.size.x - 120.0, 170.0)
                decor.append({"kind": "data_center", "pos": Vector2(zone.position.x + w * 0.5 + 6.0, by), "w": w, "name": name, "accent": Color("b48cff"),
                    "main": true, "frame": Vector2(w, 150.0)})
                decor.append({"kind": "transformer", "pos": Vector2(zone.end.x - 58.0, by), "level": 1})
                for k2 in range(2):
                    var cx := zone.end.x - 152.0 - 70.0 * float(k2)
                    if cx - 30.0 > zone.position.x + w + 16.0:
                        decor.append({"kind": "cooler", "pos": Vector2(cx, by), "w": 60.0, "idx": k2})
        "rnd":
            if not lv_row.is_empty():
                _place_row(decor, zone, by, lv_row)
            else:
                var w := minf(170.0, zone.size.x - 20.0)
                decor.append({"kind": "data_center", "pos": Vector2(roundf(zone.position.x + w * 0.5 + 8.0), by), "w": w,
                    "name": "R&D LAB", "accent": Color("35c9ff"), "sd": sd, "main": true, "frame": Vector2(w, 134.0)})
        "training":
            _training_campus(decor, r, zone, a, by, brand_name, clampi(level, 1, TRAINING.size() - 1), sd)
        "hosting":
            var kva2 := Rect2(Vector2(a.end.x - 84.0, a.position.y), Vector2(84.0, 80.0))
            if narrow:
                kva2 = Rect2()
            else:
                decor.append({"kind": "kva", "pos": Vector2(a.end.x - 46.0, a.position.y + 74.0), "w": 72.0, "idx": sd % 2, "area": kva2})
            var boxes := 0
            for p in _best_grid(a.grow(-4.0), 104.0, 73.0, Vector2(112.0, 80.0), sign_out, kva2):
                if float(boxes) >= fill:
                    break
                boxes += 1
                decor.append({"kind": "miner_box", "pos": p, "area": Rect2(p + Vector2(-52.0, -73.0), Vector2(104.0, 73.0))})
    if progress >= 1.0:
        return {"ground": ground, "decor": decor}
    return _building_site(lot_def, z, decor, progress)

## A training campus, laid out left to right along the back of the lot:
## Lv1 a small training hall, Lv2 a tech lab, Lv3 an academy tower and lab,
## Lv4 a bigger stepped tower and research hall, Lv5 a compute centre, the
## tower and an antenna dish. training_fits() guarantees the room.
static func _training_campus(decor: Array, r: Rect2, zone: Rect2, a: Rect2, by: float, brand_name: String, level: int, sd: int) -> void:
    var green := Color("2fbf71")
    var x := zone.position.x + 8.0
    var tower_h := clampf(by - r.position.y + 50.0, 130.0, 230.0)
    match level:
        1:
            var w := minf(170.0, zone.size.x - 20.0)
            decor.append({"kind": "warehouse", "pos": Vector2(roundf(x + w * 0.5), by), "w": w, "wall": 70.0, "roof": 26.0,
                "name": "%s TRAINING" % brand_name, "accent": green, "sd": sd, "main": true, "frame": Vector2(w, 96.0)})
            x += w + 16.0
            if (zone.end.x - 4.0 - x) >= 130.0:
                decor.append({"kind": "picnic", "pos": Vector2(roundf(x + 60.0), by), "umbrella": green})
        2:
            var w := minf(210.0, zone.size.x - 40.0)
            decor.append({"kind": "warehouse", "pos": Vector2(roundf(x + w * 0.5), by), "w": w, "wall": 86.0, "roof": 30.0,
                "name": "%s TECH LAB" % brand_name, "accent": green, "sd": sd, "main": true, "frame": Vector2(w, 116.0)})
            x += w + 16.0
            if (zone.end.x - 4.0 - x) >= 110.0:
                decor.append({"kind": "bike_rack", "pos": Vector2(roundf(x + 14.0), by), "n": 3, "sd": sd})
        3, 4:
            var tw := 130.0 if level == 3 else 140.0
            decor.append({"kind": "glass_tower", "pos": Vector2(roundf(x + 18.0 + tw * 0.5), by), "w": tw, "h": tower_h if level == 4 else minf(tower_h, 170.0),
                "style": "stepped" if level == 4 else "flat", "glass": "teal", "name": brand_name, "main": true,
                "frame": Vector2(tw + 36.0, (tower_h if level == 4 else minf(tower_h, 170.0)) * 0.85)})
            x += tw + 36.0 + 16.0
            var lw := minf(170.0 if level == 3 else 200.0, (zone.end.x - 4.0 - x) - 6.0)
            decor.append({"kind": "warehouse", "pos": Vector2(roundf(x + lw * 0.5), by), "w": lw, "wall": 90.0, "roof": 30.0,
                "name": "LABS" if level == 3 else "RESEARCH", "accent": green, "sd": sd, "main": true, "frame": Vector2(lw, 120.0)})
            x += lw + 16.0
            if (zone.end.x - 4.0 - x) >= 110.0:
                decor.append({"kind": "bike_rack", "pos": Vector2(roundf(x + 14.0), by), "n": 3, "sd": sd})
        5:
            var dw := 200.0
            decor.append({"kind": "data_center", "pos": Vector2(roundf(x + dw * 0.5), by), "w": dw, "name": "%s INSTITUTE" % brand_name, "accent": green,
                "main": true, "frame": Vector2(dw, 150.0)})
            x += dw + 16.0
            var tw2 := 140.0
            decor.append({"kind": "glass_tower", "pos": Vector2(roundf(x + 18.0 + tw2 * 0.5), by), "w": tw2, "h": tower_h, "style": "stepped", "glass": "teal",
                "name": brand_name, "main": true, "frame": Vector2(tw2 + 36.0, tower_h * 0.85)})
            x += tw2 + 36.0 + 16.0
            if (zone.end.x - 4.0 - x) >= 60.0:
                decor.append({"kind": "dish", "pos": Vector2(roundf(x + 30.0), by), "sd": sd})
                x += 76.0
            if (zone.end.x - 4.0 - x) >= 110.0:
                decor.append({"kind": "bike_rack", "pos": Vector2(roundf(x + 14.0), by), "n": 3, "sd": sd})

## The same lot while it is being built: bare dirt; the main building as a
## steel frame rising with the build under a tower crane; the rest arriving
## piece by piece (from the back); deliveries and site cabins in the yard.
static func _building_site(lot_def: Dictionary, z: Dictionary, decor: Array, progress: float) -> Dictionary:
    var a: Rect2 = z["a"]
    var zone: Rect2 = z["zone"]
    var yard: Rect2 = z["yard"]
    var site_ground: Array = [{"rect": a, "kind": "dirt", "yard": yard}]
    var out: Array = []
    var extras: Array = []
    var main_found := false
    for d in decor:
        var dd: Dictionary = d
        if bool(dd.get("main", false)):
            main_found = true
            var fr: Vector2 = dd["frame"]
            out.append({"kind": "lot_frame", "pos": dd["pos"], "w": fr.x, "h": fr.y, "progress": progress})
        elif String(dd["kind"]) not in ["parked", "truck"]:
            extras.append(dd)
    # With a building, its equipment comes once the frame is up; without one
    # (solar, storage, hosting) the yard fills from the start.
    var share := clampf((progress - 0.25) / 0.7, 0.0, 1.0) if main_found else clampf(progress / 0.9, 0.0, 1.0)
    var arrive := int(floor(float(extras.size()) * share))
    var taken: Array = []
    for k in range(arrive):
        out.append(extras[k])
        var box: Rect2 = (extras[k] as Dictionary).get("area", Rect2())
        if box.size.x > 0.0:
            taken.append(box)
    if main_found:
        out.append({"kind": "lot_crane", "pos": Vector2(zone.end.x - 40.0, zone.end.y - 8.0), "h": clampf(zone.size.y + 120.0, 170.0, 240.0), "jib": clampf(zone.size.x * 0.55, 120.0, 240.0)})
    # Site cabin, materials and a delivery along the yard, where still free.
    var lx := sign_keep_out(lot_def).end.x + 8.0
    var foot := yard.end.y - 8.0
    var placed := 0
    for v in ["porta", "pallets", "truck", "pipes"]:
        var sz: Vector2 = SiteCampus.LAYDOWN_SIZES[v]
        if lx + sz.x > a.end.x - (60.0 if main_found else 0.0):
            break
        var box2 := Rect2(Vector2(lx, foot - sz.y), sz)
        if not _hits(box2, taken):
            out.append({"kind": "laydown", "pos": Vector2(roundf(lx + sz.x * 0.5), foot), "variant": v})
            placed += 1
        lx += sz.x + 16.0
    if placed == 0 and not main_found:
        # A narrow lot: the site cabin and materials go at the back.
        var back := zone.position.y + 66.0
        var bx := a.position.x + 8.0
        for v2 in ["porta", "pallets"]:
            var sz2: Vector2 = SiteCampus.LAYDOWN_SIZES[v2]
            if bx + sz2.x <= a.end.x - 4.0 and not _hits(Rect2(Vector2(bx, back - sz2.y), sz2), taken):
                out.append({"kind": "laydown", "pos": Vector2(roundf(bx + sz2.x * 0.5), back), "variant": v2})
            bx += sz2.x + 14.0
    return {"ground": site_ground, "decor": out}
