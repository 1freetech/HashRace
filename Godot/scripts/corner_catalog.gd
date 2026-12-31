extends RefCounted
class_name HashRaceCornerCatalog

const Scenery = preload("res://scripts/region_scenery.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")

# v0.195 corner regions of the 3 x 3 world map:
#   NW  COMPUTE PARK      - tech partnerships: AI cloud, firmware, cooling,
#                           chip design, a mining pool; two premium land lots.
#   NE  ENERGY TECH PARK  - tech partnerships: nuclear, flare gas, heat reuse,
#                           storage, transformers; two land lots and a
#                           flare-gas hosting pilot.
#   SW  SAGE FLATS        - the land exchange: four parcels to buy, lease and
#                           sell, a land office, the title registry and a
#                           pod-rental yard.
#   SE  HOSTING EXCHANGE  - hosting, pod rentals, tenants for your own pods
#                           and miner leasing, with two hosting campuses.
#
# Also the data every map shares: the extra land parcels (player sites 4+,
# after the four Frontier claims), third-party facilities (pods owned by other
# companies that can be rented or hosted in) and the tech partners.

const NORTHWEST := "northwest"
const NORTHEAST := "northeast"
const SOUTHWEST := "southwest"
const SOUTHEAST := "southeast"

## Sage Flats: Exchange Road runs east-west; Mesa Road comes down from the
## Frontier; Arroyo Road crosses further east. Four parcels and the Red Mesa
## pod yard sit in the blocks; the town faces Exchange Road.
const SAGE_SIZE := Vector2(5400.0, 3000.0)
const SAGE_ROAD_Y := 1468.0
const SAGE_MESA_X := 1768.0
const SAGE_ARROYO_X := 3668.0

## The three hubs share one plan: a main street across the middle with the
## partner buildings on its north side, a lane down to the next region, and
## land or facilities on the south side.
const HUB_SIZE := Vector2(3600.0, 2400.0)
const HUB_ROAD_Y := 1100.0
const HUB_LANE_X := 1768.0

## Land parcels a company can buy or ground-lease. They become player sites
## 4, 5, ... (the four Frontier claims are 0-3). power = price multiplier on
## the market, uptime = uptime change, capex = build cost multiplier,
## land_mult = price per acre against the land market, cap_mw = most the
## parcel can hold, grid_mw = grid service included with the land.
const PARCELS: Array = [
    {"id": "mesa", "name": "MESA TOP", "region": SOUTHWEST, "seller": "Vasquez Ranch Trust",
        "note": "High mesa wind on cheap dry land. Dust storms in spring.",
        "power": 0.80, "uptime": -0.006, "capex": 1.00, "cap_mw": 2000.0, "land_mult": 0.75, "grid_mw": 10.0,
        "rect": Rect2(140.0, 260.0, 1518.0, 1098.0), "axes": Vector2(-1.0, -1.0), "detail": Color("c9ad74")},
    {"id": "coyote", "name": "COYOTE RIDGE", "region": SOUTHWEST, "seller": "State Land Board",
        "note": "State trust land: the cheapest acres in the county.",
        "power": 0.86, "uptime": 0.002, "capex": 0.96, "cap_mw": 1000.0, "land_mult": 0.60, "grid_mw": 10.0,
        "rect": Rect2(3842.0, 260.0, 1058.0, 1098.0), "axes": Vector2(1.0, -1.0), "detail": Color("c9ad74")},
    {"id": "drycreek", "name": "DRY CREEK", "region": SOUTHWEST, "seller": "Dry Creek Cattle Co.",
        "note": "Sunny ranchland beside a dry creek. Hot summers.",
        "power": 0.76, "uptime": -0.010, "capex": 1.02, "cap_mw": 1000.0, "land_mult": 0.70, "grid_mw": 10.0,
        "rect": Rect2(140.0, 1642.0, 1518.0, 1228.0), "axes": Vector2(-1.0, 1.0), "detail": Color("c9ad74")},
    {"id": "sagebrush", "name": "SAGEBRUSH FLAT", "region": SOUTHWEST, "seller": "Sage Flats Land Exchange",
        "note": "Flat, wide and beside the 138 kV line: builds cheap and big.",
        "power": 0.84, "uptime": -0.004, "capex": 0.94, "cap_mw": 5000.0, "land_mult": 0.90, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 1642.0, 1616.0, 1228.0), "axes": Vector2(1.0, 1.0), "detail": Color("c9ad74")},
    {"id": "parklot_a", "name": "PARK LOT A", "region": NORTHWEST, "seller": "Compute Park Authority",
        "note": "Premium tech-park land: fiber, staff and partners next door.",
        "power": 1.00, "uptime": 0.004, "capex": 1.08, "cap_mw": 500.0, "land_mult": 2.20, "grid_mw": 10.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("8fd3a0")},
    {"id": "parklot_b", "name": "PARK LOT B", "region": NORTHWEST, "seller": "Compute Park Authority",
        "note": "Beside the Lumen AI campus: lease pods to AI at premium rents.",
        "power": 0.96, "uptime": 0.004, "capex": 1.06, "cap_mw": 1000.0, "land_mult": 1.90, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 1274.0, 1258.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8fd3a0")},
    {"id": "reactor", "name": "REACTOR ROW", "region": NORTHEAST, "seller": "Halcyon Nuclear",
        "note": "Behind the reactor's meter: very cheap firm power, pricey land.",
        "power": 0.62, "uptime": 0.008, "capex": 1.12, "cap_mw": 2000.0, "land_mult": 2.40, "grid_mw": 50.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("a8d07a")},
    {"id": "greenhouse", "name": "GREENHOUSE LOT", "region": NORTHEAST, "seller": "Thermal Loop",
        "note": "Pipe your miners' heat to the greenhouses next door.",
        "power": 0.92, "uptime": 0.002, "capex": 1.00, "cap_mw": 500.0, "land_mult": 1.60, "grid_mw": 10.0,
        "rect": Rect2(2800.0, 1274.0, 660.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("a8d07a")},
    # The Westlands: nine new regions west of the old map (west_catalog.gd).
    {"id": "tailrace", "name": "TAILRACE BENCH", "region": "cascade", "seller": "Cascade Public Utility District",
        "note": "Below the dam on the utility's own line: cheap, steady hydro.",
        "power": 0.60, "uptime": 0.010, "capex": 1.10, "cap_mw": 2000.0, "land_mult": 1.50, "grid_mw": 50.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("7fb08a")},
    {"id": "reservoir", "name": "RESERVOIR POINT", "region": "cascade", "seller": "Lakeshore Orchards",
        "note": "Cold lake water to cool with. Orchard land, so it is small.",
        "power": 0.66, "uptime": 0.014, "capex": 1.08, "cap_mw": 1000.0, "land_mult": 1.30, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 1274.0, 760.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("7fb08a")},
    {"id": "steamfield", "name": "STEAM FIELD", "region": "caldera", "seller": "Caldera Geothermal Co-op",
        "note": "Volcano steam turns turbines day and night: firm, cheap and green.",
        "power": 0.58, "uptime": 0.010, "capex": 1.14, "cap_mw": 1000.0, "land_mult": 1.20, "grid_mw": 50.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("9a6a52")},
    {"id": "rimrock", "name": "CALDERA RIM", "region": "caldera", "seller": "Ember County",
        "note": "Lava rock on the crater's edge. Cheap acres, a long haul in.",
        "power": 0.70, "uptime": 0.004, "capex": 1.06, "cap_mw": 500.0, "land_mult": 0.90, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 1274.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("9a6a52")},
    {"id": "ashpond", "name": "ASH POND YARD", "region": "oldstation", "seller": "Northfork Power (retired)",
        "note": "A closed coal plant's yard: its 500 MW grid connection is still live.",
        "power": 0.84, "uptime": 0.004, "capex": 0.90, "cap_mw": 3000.0, "land_mult": 0.80, "grid_mw": 500.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("8d8a80")},
    {"id": "coalyard", "name": "OLD COAL YARD", "region": "oldstation", "seller": "Northfork Power (retired)",
        "note": "Flat, paved and on the rail spur: builds cheap, grid already there.",
        "power": 0.82, "uptime": -0.004, "capex": 0.92, "cap_mw": 1000.0, "land_mult": 0.70, "grid_mw": 250.0,
        "rect": Rect2(1942.0, 1274.0, 760.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8d8a80")},
    {"id": "solarflats", "name": "SOLAR FLATS", "region": "sunbasin", "seller": "Sunbasin Solar Partners",
        "note": "Midday solar the grid can't take is nearly free. Nights cost more.",
        "power": 0.72, "uptime": -0.012, "capex": 0.98, "cap_mw": 2000.0, "land_mult": 0.60, "grid_mw": 50.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("d8c48a")},
    {"id": "playa", "name": "PLAYA EDGE", "region": "sunbasin", "seller": "Basin Land Trust",
        "note": "Dry lake bed beside the solar farm: the cheapest flat land there is.",
        "power": 0.78, "uptime": -0.008, "capex": 0.96, "cap_mw": 1000.0, "land_mult": 0.50, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 1274.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("d8c48a")},
    {"id": "compressor", "name": "COMPRESSOR PAD", "region": "gashub", "seller": "Mesquite Midstream",
        "note": "Where the pipelines meet, gas is sometimes worth less than nothing.",
        "power": 0.52, "uptime": -0.020, "capex": 1.04, "cap_mw": 1000.0, "land_mult": 0.80, "grid_mw": 10.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("b49a70")},
    {"id": "pipeline", "name": "PIPELINE ROW", "region": "gashub", "seller": "Hollis Ranch",
        "note": "Ranch land along the trunk line: gas-fired power, room to grow.",
        "power": 0.60, "uptime": -0.014, "capex": 1.02, "cap_mw": 2000.0, "land_mult": 0.90, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 1274.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("b49a70")},
    {"id": "gaswell", "name": "GAS WELL FIELD", "region": "landfill", "seller": "Blackrock Waste Authority",
        "note": "Landfill methane runs your gensets instead of leaking. Small but cheap.",
        "power": 0.56, "uptime": -0.016, "capex": 1.02, "cap_mw": 200.0, "land_mult": 0.60, "grid_mw": 10.0,
        "rect": Rect2(140.0, 1274.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("8a8a5a")},
    {"id": "recycling", "name": "RECYCLING ROW", "region": "landfill", "seller": "Blackrock Waste Authority",
        "note": "Beside the e-waste plant: grid power, cheap land, scrap next door.",
        "power": 0.86, "uptime": 0.000, "capex": 0.98, "cap_mw": 500.0, "land_mult": 0.70, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 1274.0, 760.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8a8a5a")},
    {"id": "railside", "name": "RAILSIDE LOT", "region": "ironworks", "seller": "Ironworks Rail Co.",
        "note": "Next to the freight yard: miners arrive by rail, no trucking.",
        "power": 0.88, "uptime": 0.000, "capex": 0.96, "cap_mw": 500.0, "land_mult": 1.10, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 1274.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8d8e86")},
    {"id": "researchpark", "name": "RESEARCH PARK LOT", "region": "polytech", "seller": "Canyon Polytech Foundation",
        "note": "University land with fiber and students to staff it.",
        "power": 0.94, "uptime": 0.004, "capex": 1.04, "cap_mw": 500.0, "land_mult": 1.60, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 1274.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8fd3a0")},
    # v0.236 South Road: two more parcels on every Westlands map.
    {"id": "coolingpond", "name": "COOLING POND", "region": "oldstation", "seller": "Northfork Power (retired)",
        "note": "The plant's old cooling pond, drained and graded. Pond water still cools whatever you build.",
        "power": 0.80, "uptime": 0.008, "capex": 0.98, "cap_mw": 2000.0, "land_mult": 0.80, "grid_mw": 250.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("8a9a8a")},
    {"id": "slaghill", "name": "SLAG HILL", "region": "oldstation", "seller": "Northfork Power (retired)",
        "note": "Brownfield ash land beside the switchyard line: almost free acres, a short tie-in.",
        "power": 0.84, "uptime": -0.004, "capex": 0.94, "cap_mw": 1000.0, "land_mult": 0.45, "grid_mw": 250.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8d8e86")},
    {"id": "fumarole", "name": "FUMAROLE FLATS", "region": "caldera", "seller": "Ember Geothermal",
        "note": "Steam vents a mile from the plant: a second geothermal tap of its own.",
        "power": 0.62, "uptime": 0.006, "capex": 1.12, "cap_mw": 1000.0, "land_mult": 1.30, "grid_mw": 50.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("b07a5a")},
    {"id": "obsidian", "name": "OBSIDIAN BENCH", "region": "caldera", "seller": "Caldera Co-op",
        "note": "Cheap lava-rock bench on the co-op's line. Hot ground, so cooling works harder.",
        "power": 0.72, "uptime": -0.006, "capex": 1.00, "cap_mw": 500.0, "land_mult": 0.60, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("6a5a48")},
    {"id": "lowercascade", "name": "LOWER CASCADE", "region": "cascade", "seller": "Cascade Public Utility District",
        "note": "Below the second weir on the river: more firm hydro off the utility's grid.",
        "power": 0.64, "uptime": 0.008, "capex": 1.08, "cap_mw": 1500.0, "land_mult": 1.40, "grid_mw": 50.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("7fb08a")},
    {"id": "pinehollow", "name": "PINE HOLLOW", "region": "cascade", "seller": "Cascade Timber Co.",
        "note": "Cold, shaded logging land: miners run cool all year, but the line is small.",
        "power": 0.78, "uptime": 0.012, "capex": 1.04, "cap_mw": 500.0, "land_mult": 0.90, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("4f8a55")},
    {"id": "mirage", "name": "MIRAGE FLATS", "region": "sunbasin", "seller": "Sunbasin Solar Partners",
        "note": "More curtailed midday solar, sold cheap when the grid can't take it.",
        "power": 0.66, "uptime": -0.008, "capex": 0.98, "cap_mw": 2000.0, "land_mult": 0.70, "grid_mw": 50.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("d8c070")},
    {"id": "batteryrow", "name": "BATTERY ROW", "region": "sunbasin", "seller": "Sunvault Storage",
        "note": "Beside the battery yard: the storage rides you through grid dips.",
        "power": 0.78, "uptime": 0.006, "capex": 1.02, "cap_mw": 1000.0, "land_mult": 1.00, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("c4a46c")},
    {"id": "airstrip", "name": "OLD AIRSTRIP", "region": "polytech", "seller": "Canyon Polytech Foundation",
        "note": "The campus's retired airstrip: flat, paved and close to the repair lab.",
        "power": 0.86, "uptime": 0.006, "capex": 0.96, "cap_mw": 500.0, "land_mult": 1.00, "grid_mw": 10.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("8d8e86")},
    {"id": "testbed", "name": "GRID TESTBED", "region": "polytech", "seller": "Canyon Polytech Foundation",
        "note": "The engineering school's microgrid testbed: students run your switchgear.",
        "power": 0.84, "uptime": 0.004, "capex": 1.00, "cap_mw": 500.0, "land_mult": 1.10, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("7fe3ff")},
    {"id": "harbor", "name": "HARBOR INDUSTRIAL", "region": "westgate", "seller": "Westgate Port Authority",
        "note": "City industrial park: dear land, but the district heating loop buys your heat.",
        "power": 0.92, "uptime": 0.004, "capex": 1.06, "cap_mw": 500.0, "land_mult": 1.60, "grid_mw": 50.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("64ff8c")},
    {"id": "eastyards", "name": "EAST RAIL YARDS", "region": "westgate", "seller": "Westgate Redevelopment Agency",
        "note": "Old rail yards the city wants rebuilt: a tax break on a big brownfield.",
        "power": 0.88, "uptime": 0.000, "capex": 0.94, "cap_mw": 1000.0, "land_mult": 1.20, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("8d8e86")},
    {"id": "stranded", "name": "STRANDED WELLS", "region": "gashub", "seller": "Mesquite Midstream",
        "note": "Wells with no pipeline out: their gas is nearly free if you burn it here.",
        "power": 0.58, "uptime": -0.010, "capex": 1.04, "cap_mw": 500.0, "land_mult": 0.65, "grid_mw": 10.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("a08a5c")},
    {"id": "cavern", "name": "SALT CAVERN", "region": "gashub", "seller": "Mesquite Gas Storage",
        "note": "Over the gas storage cavern: fuel on hand even when the pipelines are short.",
        "power": 0.74, "uptime": 0.006, "capex": 1.02, "cap_mw": 1000.0, "land_mult": 0.80, "grid_mw": 50.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("ff9f4a")},
    {"id": "cellseven", "name": "CELL 7 CAP", "region": "landfill", "seller": "Blackrock Waste Authority",
        "note": "A capped landfill cell: nobody else can build on it, so the acres are cheap.",
        "power": 0.80, "uptime": -0.002, "capex": 0.96, "cap_mw": 500.0, "land_mult": 0.40, "grid_mw": 10.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("6a7a4a")},
    {"id": "compost", "name": "COMPOST WORKS", "region": "landfill", "seller": "Blackrock Waste Authority",
        "note": "Beside the compost digesters: their biogas runs your gensets.",
        "power": 0.72, "uptime": 0.000, "capex": 1.00, "cap_mw": 200.0, "land_mult": 0.70, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("b8d86a")},
    {"id": "foundryrow", "name": "FOUNDRY ROW", "region": "ironworks", "seller": "Ironworks Rail Co.",
        "note": "An old steel foundry's lot, with the heavy power line it needed still in.",
        "power": 0.82, "uptime": 0.000, "capex": 0.98, "cap_mw": 2000.0, "land_mult": 0.90, "grid_mw": 250.0,
        "rect": Rect2(140.0, 2454.0, 1518.0, 926.0), "axes": Vector2(-1.0, 1.0), "detail": Color("c8402e")},
    {"id": "grainyard", "name": "GRAIN ELEVATOR YARD", "region": "ironworks", "seller": "Plains Grain Co-op",
        "note": "The co-op's rail siding: cheap land and trains that bring the miners in.",
        "power": 0.86, "uptime": 0.002, "capex": 0.95, "cap_mw": 500.0, "land_mult": 0.75, "grid_mw": 10.0,
        "rect": Rect2(1942.0, 2454.0, 1518.0, 926.0), "axes": Vector2(1.0, 1.0), "detail": Color("c9ad74")},
]

## Pods owned by other companies. Each pod is [tier, style, deal, client]:
## deal "rent" = a tenant rents the pod and brings its own machines (pays its
## own power); "hosted" = the operator runs a client's machines for an
## all-in price per kWh; "self" = the operator mines for itself;
## "vacant_rent" / "vacant_host" = open for the player to rent or host in.
## rent = $ per MW per month for a rented pod; rate = all-in $ per kWh.
const FACILITIES: Array = [
    {"id": "redmesa", "name": "RED MESA PODS", "region": SOUTHWEST, "operator": "Red Mesa Colo",
        "land_owner": "Vasquez Ranch Trust", "land_terms": "30-year ground lease to Red Mesa Colo",
        "pitch": "Pods for rent: bring your own miners, pay rent and your own power.",
        "power": 0.80, "uptime": -0.006, "grid_mw": 250.0, "rent": 8200.0, "rate": 0.0,
        "rect": Rect2(3842.0, 1642.0, 1058.0, 1228.0), "axes": Vector2(1.0, 1.0),
        "pods": [[2, "modular", "rent", "Emberline Compute"], [2, "modular", "rent", "Emberline Compute"],
            [2, "modular", "rent", "Parallax Digital Works"], [2, "modular", "vacant_rent", ""],
            [2, "modular", "rent", "Lattice Energy Labs"], [2, "modular", "vacant_rent", ""],
            [1, "modular", "rent", "ArcCurrent Systems"], [1, "modular", "vacant_rent", ""],
            [1, "modular", "rent", "BlueLoop Compute"], [1, "modular", "vacant_rent", ""]]},
    {"id": "flarestack", "name": "FLARESTACK PILOT", "region": NORTHEAST, "operator": "Flarestack Systems",
        "land_owner": "Redrock Petroleum", "land_terms": "surface lease to Flarestack Systems",
        "pitch": "Flare-gas hosting: your miners run on gas that would be burned off.",
        "power": 0.55, "uptime": -0.018, "grid_mw": 50.0, "rent": 0.0, "rate": 0.052,
        "rect": Rect2(1942.0, 1274.0, 760.0, 926.0), "axes": Vector2(1.0, 1.0),
        "pods": [[1, "modular", "hosted", "Helix Circuit Labs"], [1, "modular", "hosted", "Helix Circuit Labs"],
            [1, "modular", "hosted", "Helix Circuit Labs"], [1, "modular", "hosted", "SignalPeak Systems"],
            [1, "modular", "vacant_host", ""], [1, "modular", "vacant_host", ""],
            [0, "modular", "self", "Flarestack Systems"], [0, "modular", "vacant_host", ""]]},
    {"id": "northwind", "name": "NORTHWIND HOSTING", "region": SOUTHEAST, "operator": "Northwind Hosting",
        "land_owner": "Northwind Hosting", "land_terms": "freehold",
        "pitch": "Hosting: they run your miners for one all-in price per kWh.",
        "power": 0.84, "uptime": 0.004, "grid_mw": 1000.0, "rent": 0.0, "rate": 0.066,
        "rect": Rect2(140.0, 1274.0, 1518.0, 976.0), "axes": Vector2(-1.0, 1.0),
        "pods": [[3, "modular", "hosted", "BlueLoop Compute"], [3, "modular", "hosted", "SignalPeak Systems"],
            [3, "modular", "vacant_host", ""], [3, "modular", "hosted", "Epoch Harbor Holdings"],
            [2, "modular", "hosted", "Meridian Node Group"], [2, "modular", "vacant_host", ""],
            [2, "modular", "hosted", "Helix Circuit Labs"], [2, "modular", "vacant_host", ""],
            [2, "modular", "hosted", "Lattice Energy Labs"], [2, "modular", "vacant_host", ""]]},
    {"id": "basin", "name": "BASIN COLO", "region": SOUTHEAST, "operator": "Basin Colo",
        "land_owner": "Harbor Port Authority", "land_terms": "ground lease to Basin Colo",
        "pitch": "Colocation: rent a pod and bring your miners, or let Basin host them.",
        "power": 0.78, "uptime": -0.012, "grid_mw": 250.0, "rent": 7600.0, "rate": 0.059,
        "rect": Rect2(1942.0, 1274.0, 1518.0, 976.0), "axes": Vector2(1.0, 1.0),
        "pods": [[1, "hall", "rent", "StoneGrid Infrastructure"], [1, "hall", "hosted", "38 retail hosting clients"],
            [2, "modular", "vacant_rent", ""], [2, "modular", "rent", "Parallax Digital Works"],
            [2, "modular", "vacant_host", ""], [2, "modular", "hosted", "ArcCurrent Systems"],
            [2, "modular", "vacant_rent", ""], [2, "modular", "vacant_host", ""]]},
    # Westlands facilities.
    {"id": "spillway", "name": "SPILLWAY HOSTING", "region": "cascade", "operator": "Spillway Hosting",
        "land_owner": "Cascade Public Utility District", "land_terms": "ground lease to Spillway Hosting",
        "pitch": "Hydro hosting under the dam: one of the cheapest all-in rates anywhere.",
        "power": 0.60, "uptime": 0.010, "grid_mw": 250.0, "rent": 0.0, "rate": 0.049,
        "rect": Rect2(2800.0, 1274.0, 660.0, 926.0), "axes": Vector2(1.0, 1.0),
        "pods": [[2, "modular", "hosted", "BlueLoop Compute"], [2, "modular", "hosted", "Meridian Node Group"],
            [2, "modular", "vacant_host", ""], [1, "modular", "hosted", "Helix Circuit Labs"],
            [1, "modular", "vacant_host", ""], [1, "modular", "vacant_host", ""]]},
    {"id": "station4", "name": "STATION 4 COLO", "region": "oldstation", "operator": "Station 4 Colo",
        "land_owner": "Northfork Power (retired)", "land_terms": "lease of the old turbine hall",
        "pitch": "Pods in a closed power plant: rent one and bring your miners.",
        "power": 0.84, "uptime": 0.004, "grid_mw": 500.0, "rent": 7400.0, "rate": 0.0,
        "rect": Rect2(2800.0, 1274.0, 660.0, 926.0), "axes": Vector2(1.0, 1.0),
        "pods": [[2, "hall", "rent", "StoneGrid Infrastructure"], [2, "modular", "vacant_rent", ""],
            [2, "modular", "rent", "Epoch Harbor Holdings"], [2, "modular", "vacant_rent", ""],
            [1, "modular", "rent", "ArcCurrent Systems"], [1, "modular", "vacant_rent", ""]]},
    {"id": "methane", "name": "METHANE PODS", "region": "landfill", "operator": "Vesper Methane",
        "land_owner": "Blackrock Waste Authority", "land_terms": "gas rights lease to Vesper Methane",
        "pitch": "Landfill-gas hosting: your miners burn methane that would leak.",
        "power": 0.56, "uptime": -0.016, "grid_mw": 50.0, "rent": 0.0, "rate": 0.050,
        "rect": Rect2(2800.0, 1274.0, 660.0, 926.0), "axes": Vector2(1.0, 1.0),
        "pods": [[1, "modular", "hosted", "Parallax Digital Works"], [1, "modular", "vacant_host", ""],
            [1, "modular", "vacant_host", ""], [0, "modular", "self", "Vesper Methane"], [0, "modular", "vacant_host", ""]]},
]

## Tech partners in the two hubs. perk / value:
##   rent_bonus  pods you lease out earn this much more rent
##   efficiency  every miner draws this share less power
##   uptime      added to uptime everywhere
##   machine_discount  cheaper miners
##   hash        more BTC for the same hashrate (pool fees)
##   power       grid power price multiplier
##   flare       Oil Fields / flare-gas power multiplier
##   heat        $ earned per MWh your miners use (heat sold)
##   dr          uptime + demand-response pays this much more
##   grid_lead   substation lead-time multiplier
const TECH_PARTNERS: Array = [
    {"id": "lumen", "hub": NORTHWEST, "name": "Lumen AI Cloud", "sector": "AI CLOUD", "cost": 1200000.0,
        "perk": "rent_bonus", "value": 0.60, "accent": Color("b48cff"),
        "boost": "Leases idle pods for AI inference: pods you lease out earn 60% more rent."},
    {"id": "vector", "hub": NORTHWEST, "name": "Vector Firmware", "sector": "FIRMWARE", "cost": 350000.0,
        "perk": "efficiency", "value": 0.04, "accent": Color("52e7ff"),
        "boost": "Autotuning firmware: every miner draws 4% less power."},
    {"id": "coldplate", "hub": NORTHWEST, "name": "Coldplate Labs", "sector": "IMMERSION COOLING", "cost": 600000.0,
        "perk": "uptime", "value": 0.008, "accent": Color("6fd3ff"),
        "boost": "Immersion and direct-to-chip cooling: +0.8% uptime on every site."},
    {"id": "foundry", "hub": NORTHWEST, "name": "Foundry Nine", "sector": "CHIP DESIGN", "cost": 900000.0,
        "perk": "machine_discount", "value": 0.06, "accent": Color("ffcf72"),
        "boost": "Wafer allocation: new miners cost 6% less."},
    {"id": "meshpool", "hub": NORTHWEST, "name": "MeshPool", "sector": "MINING POOL", "cost": 250000.0,
        "perk": "hash", "value": 0.02, "accent": Color("ff9f6b"),
        "boost": "Lower pool fees and better block templates: +2% BTC mined."},
    {"id": "halcyon", "hub": NORTHEAST, "name": "Halcyon Nuclear", "sector": "SMALL REACTORS", "cost": 2500000.0,
        "perk": "power", "value": 0.92, "accent": Color("c6f26b"),
        "boost": "Firm nuclear power deal: all your grid power costs 8% less."},
    {"id": "flarestack", "hub": NORTHEAST, "name": "Flarestack Systems", "sector": "FLARE GAS", "cost": 450000.0,
        "perk": "flare", "value": 0.75, "accent": Color("ff7a1a"),
        "boost": "Flare-gas gensets: power at Oil Fields costs 25% less."},
    {"id": "thermal", "hub": NORTHEAST, "name": "Thermal Loop", "sector": "HEAT REUSE", "cost": 400000.0,
        "perk": "heat", "value": 3.5, "accent": Color("ff9f6b"),
        "boost": "Sells your miners' heat to greenhouses: earn $3.50 per MWh you use."},
    {"id": "gridstack", "hub": NORTHEAST, "name": "Gridstack Storage", "sector": "BATTERY STORAGE", "cost": 700000.0,
        "perk": "dr", "value": 0.30, "accent": Color("64ff8c"),
        "boost": "Batteries ride through grid events: +0.5% uptime, demand response pays 30% more."},
    {"id": "rapid", "hub": NORTHEAST, "name": "Rapid Interconnect", "sector": "TRANSFORMERS", "cost": 500000.0,
        "perk": "grid_lead", "value": 0.65, "accent": Color("f7d154"),
        "boost": "Reserved transformer slots: substations arrive 35% sooner."},
    # Westlands partners. site_power = power price multiplier on the
    # listed parcels only.
    {"id": "magma", "hub": "caldera", "name": "Magma Thermal", "sector": "GEOTHERMAL", "cost": 650000.0,
        "perk": "site_power", "value": 0.85, "sites": ["steamfield", "rimrock"], "accent": Color("ff7a4a"),
        "boost": "Drills new steam wells: power at Steam Field and Caldera Rim costs 15% less."},
    {"id": "sunvault", "hub": "sunbasin", "name": "Sunvault Storage", "sector": "SOLAR + BATTERIES", "cost": 550000.0,
        "perk": "site_power", "value": 0.86, "sites": ["solarflats", "playa"], "accent": Color("ffd84d"),
        "boost": "Stores midday solar for the night: power at Solar Flats and Playa Edge costs 14% less."},
    {"id": "mesquite", "hub": "gashub", "name": "Mesquite Midstream", "sector": "GAS PIPELINES", "cost": 480000.0,
        "perk": "site_power", "value": 0.85, "sites": ["compressor", "pipeline"], "accent": Color("ff9f4a"),
        "boost": "Buys you gas at the hub when it trades below zero: Compressor Pad and Pipeline Row power costs 15% less."},
    {"id": "vesper", "hub": "landfill", "name": "Vesper Methane", "sector": "LANDFILL GAS", "cost": 300000.0,
        "perk": "site_power", "value": 0.82, "sites": ["gaswell"], "accent": Color("b8d86a"),
        "boost": "More gas wells on the landfill: power at the Gas Well Field costs 18% less."},
    {"id": "boardfix", "hub": "polytech", "name": "Boardfix Repair Lab", "sector": "HASHBOARD REPAIR", "cost": 420000.0,
        "perk": "uptime", "value": 0.006, "accent": Color("7fe3ff"),
        "boost": "Student technicians fix dead hashboards in days, not weeks: +0.6% uptime on every site."},
    # Neon Bay megalopolis: ten partners in each of its three districts,
    # twice a tech park's five, each district with its own field.
    {"id": "nimbus", "hub": "neonheights", "name": "Nimbus Cloud", "sector": "AI CLOUD", "cost": 900000.0,
        "perk": "rent_bonus", "value": 0.20, "accent": Color("9f8cff"),
        "boost": "Rents spare pods for AI training: pods you lease out earn 20% more rent."},
    {"id": "nanowafer", "hub": "neonheights", "name": "Nanowafer Labs", "sector": "CHIP DESIGN", "cost": 800000.0,
        "perk": "machine_discount", "value": 0.03, "accent": Color("ffd166"),
        "boost": "Shared tape-outs with the big buyers: new miners cost 3% less."},
    {"id": "tensorforge", "hub": "neonheights", "name": "Tensor Forge", "sector": "AI CHIPS", "cost": 700000.0,
        "perk": "efficiency", "value": 0.015, "accent": Color("b48cff"),
        "boost": "Power-gating tricks from AI silicon: miners draw 1.5% less power."},
    {"id": "qubitharbor", "hub": "neonheights", "name": "Qubit Harbor", "sector": "QUANTUM-SAFE KEYS", "cost": 500000.0,
        "perk": "uptime", "value": 0.002, "accent": Color("7fe3ff"),
        "boost": "Locks down your fleet's keys and firmware: +0.2% uptime."},
    {"id": "latencyzero", "hub": "neonheights", "name": "Latency Zero", "sector": "EDGE NETWORK", "cost": 300000.0,
        "perk": "hash", "value": 0.004, "accent": Color("52e7ff"),
        "boost": "Edge relays next to every pool: +0.4% BTC mined."},
    {"id": "hashgrid", "hub": "neonheights", "name": "Hashgrid Analytics", "sector": "FLEET SOFTWARE", "cost": 400000.0,
        "perk": "efficiency", "value": 0.02, "accent": Color("64d8ff"),
        "boost": "Fleet analytics retune every machine: miners draw 2% less power."},
    {"id": "photon", "hub": "neonheights", "name": "Photon Interconnect", "sector": "OPTICAL LINKS", "cost": 350000.0,
        "perk": "hash", "value": 0.003, "accent": Color("8fd3ff"),
        "boost": "Optical backhaul from your sites: +0.3% BTC mined."},
    {"id": "synapse", "hub": "neonheights", "name": "Synapse Robotics", "sector": "ROBOT TECHNICIANS", "cost": 600000.0,
        "perk": "uptime", "value": 0.003, "accent": Color("ffb347"),
        "boost": "Robots reseat and swap hashboards around the clock: +0.3% uptime."},
    {"id": "cortex", "hub": "neonheights", "name": "Cortex Vision", "sector": "MACHINE VISION", "cost": 450000.0,
        "perk": "uptime", "value": 0.002, "accent": Color("ff7ab8"),
        "boost": "Cameras spot failing fans before they stop: +0.2% uptime."},
    {"id": "modelgarden", "hub": "neonheights", "name": "Model Garden", "sector": "AI MARKETPLACE", "cost": 500000.0,
        "perk": "rent_bonus", "value": 0.10, "accent": Color("c6f26b"),
        "boost": "Lists your idle pods to AI start-ups: leased pods earn 10% more rent."},
    {"id": "gridwise", "hub": "neoncore", "name": "Gridwise AI", "sector": "ENERGY TRADING", "cost": 1500000.0,
        "perk": "power", "value": 0.97, "accent": Color("64ff8c"),
        "boost": "AI buys your power in the cheapest hours: grid power costs 3% less."},
    {"id": "ampereflex", "hub": "neoncore", "name": "AmpereFlex", "sector": "DEMAND RESPONSE", "cost": 500000.0,
        "perk": "dr", "value": 0.15, "accent": Color("f7d154"),
        "boost": "Bids your load into grid programs automatically: demand response pays 15% more."},
    {"id": "stratum", "hub": "neoncore", "name": "Stratum Works", "sector": "POOL SOFTWARE", "cost": 350000.0,
        "perk": "hash", "value": 0.01, "accent": Color("ff9f6b"),
        "boost": "Faster job switching, fewer stale shares: +1% BTC mined."},
    {"id": "sentinel", "hub": "neoncore", "name": "Sentinel Cyber", "sector": "CYBERSECURITY", "cost": 550000.0,
        "perk": "uptime", "value": 0.003, "accent": Color("ff5a5a"),
        "boost": "Keeps attackers off your fleet: +0.3% uptime."},
    {"id": "voltmarket", "hub": "neoncore", "name": "Voltmarket", "sector": "POWER EXCHANGE", "cost": 900000.0,
        "perk": "power", "value": 0.98, "accent": Color("52e7ff"),
        "boost": "Wholesale power at exchange prices: grid power costs 2% less."},
    {"id": "forecast", "hub": "neoncore", "name": "Forecast Labs", "sector": "WEATHER AI", "cost": 300000.0,
        "perk": "dr", "value": 0.10, "accent": Color("8fd3ff"),
        "boost": "Sees heat waves coming: demand response pays 10% more."},
    {"id": "peakshave", "hub": "neoncore", "name": "Peakshave Software", "sector": "PEAK SHAVING", "cost": 400000.0,
        "perk": "power", "value": 0.985, "accent": Color("b8d86a"),
        "boost": "Trims your load in the priciest hours: grid power costs 1.5% less."},
    {"id": "blockspace", "hub": "neoncore", "name": "Blockspace Brokers", "sector": "FEE MARKETS", "cost": 450000.0,
        "perk": "hash", "value": 0.006, "accent": Color("ffd84d"),
        "boost": "Better transaction selection in your blocks: +0.6% BTC mined."},
    {"id": "kiln", "hub": "neoncore", "name": "Kiln Heat Co.", "sector": "DISTRICT HEATING", "cost": 450000.0,
        "perk": "heat", "value": 1.5, "accent": Color("ff7a4a"),
        "boost": "Pipes miner heat into city towers: earn $1.50 per MWh you use."},
    {"id": "cityloop", "hub": "neoncore", "name": "Cityloop Thermal", "sector": "HEAT NETWORK", "cost": 350000.0,
        "perk": "heat", "value": 1.0, "accent": Color("ff9f4a"),
        "boost": "Sells your heat to the city's hot-water loop: earn $1.00 per MWh you use."},
    {"id": "frostline", "hub": "neonfoundry", "name": "Frostline Systems", "sector": "COOLING CONTROLS", "cost": 450000.0,
        "perk": "uptime", "value": 0.004, "accent": Color("6fd3ff"),
        "boost": "Smart fan and pump control: +0.4% uptime on every site."},
    {"id": "switchgear", "hub": "neonfoundry", "name": "Switchgear.io", "sector": "GRID ENGINEERING", "cost": 600000.0,
        "perk": "grid_lead", "value": 0.85, "accent": Color("ffb347"),
        "boost": "Pre-engineered substation designs: substations arrive 15% sooner."},
    {"id": "ironclad", "hub": "neonfoundry", "name": "Ironclad Power", "sector": "POWER SUPPLIES", "cost": 650000.0,
        "perk": "efficiency", "value": 0.015, "accent": Color("c8c0a0"),
        "boost": "High-efficiency power supplies: miners draw 1.5% less power."},
    {"id": "dielectric", "hub": "neonfoundry", "name": "Dielectric Labs", "sector": "IMMERSION FLUIDS", "cost": 400000.0,
        "perk": "uptime", "value": 0.003, "accent": Color("52e7ff"),
        "boost": "Cleaner immersion fluid, fewer hot spots: +0.3% uptime."},
    {"id": "modularworks", "hub": "neonfoundry", "name": "Modular Works", "sector": "RACKS AND PSUs", "cost": 500000.0,
        "perk": "machine_discount", "value": 0.015, "accent": Color("8d8e86"),
        "boost": "Bulk racks and PSUs: new miners cost 1.5% less."},
    {"id": "copperline", "hub": "neonfoundry", "name": "Copperline Transformers", "sector": "TRANSFORMERS", "cost": 700000.0,
        "perk": "grid_lead", "value": 0.90, "accent": Color("f7d154"),
        "boost": "A slot on the transformer line: substations arrive 10% sooner."},
    {"id": "airflow", "hub": "neonfoundry", "name": "Airflow Dynamics", "sector": "FAN DESIGN", "cost": 350000.0,
        "perk": "efficiency", "value": 0.01, "accent": Color("9fb3b8"),
        "boost": "Quieter, leaner fans: miners draw 1% less power."},
    {"id": "boardworks", "hub": "neonfoundry", "name": "Boardworks Refurb", "sector": "HASHBOARD REFURB", "cost": 450000.0,
        "perk": "machine_discount", "value": 0.02, "accent": Color("ff9f6b"),
        "boost": "Refurbished boards in new machines: new miners cost 2% less."},
    {"id": "printedparts", "hub": "neonfoundry", "name": "Printed Parts Co.", "sector": "3D-PRINTED SPARES", "cost": 250000.0,
        "perk": "uptime", "value": 0.002, "accent": Color("b48cff"),
        "boost": "Spare shrouds and brackets printed overnight: +0.2% uptime."},
    {"id": "thermosiphon", "hub": "neonfoundry", "name": "Thermosiphon Co.", "sector": "HEAT EXCHANGERS", "cost": 400000.0,
        "perk": "heat", "value": 1.0, "accent": Color("ff7a4a"),
        "boost": "Heat exchangers that sell your heat to local industry: earn $1.00 per MWh you use."},
]

## Companies that rent, host with or buy from you.
const TENANTS: Array = ["Emberline Compute", "Helix Circuit Labs", "ArcCurrent Systems", "BlueLoop Compute",
    "SignalPeak Systems", "Parallax Digital Works", "Lattice Energy Labs", "Epoch Harbor Holdings", "Meridian Node Group"]

static func tech_index(id: String) -> int:
    for i in range(TECH_PARTNERS.size()):
        if String(TECH_PARTNERS[i]["id"]) == id:
            return i
    return -1

static func facility_index(id: String) -> int:
    for i in range(FACILITIES.size()):
        if String(FACILITIES[i]["id"]) == id:
            return i
    return -1

## Facilities on one map, in FACILITIES order.
static func facilities_in(region_id: String) -> Array:
    var out: Array = []
    for i in range(FACILITIES.size()):
        if String(FACILITIES[i]["region"]) == region_id:
            out.append(i)
    return out

# ---------------------------------------------------------------------------
# Roads off each corner map
# ---------------------------------------------------------------------------

## pos = trigger point on the road, dir = off the map. Sage Flats: Mesa Road
## north to the Frontier, Exchange Road east to Grid & Government. The hubs:
## their main street off one side and their lane off the top or bottom.
static func gates(region_id: String) -> Array:
    var mid := HUB_ROAD_Y + 32.0
    var lane := HUB_LANE_X + 32.0
    match region_id:
        SOUTHWEST:
            # The Frontier sign stands lower, on Mesa Road's east verge, so the
            # HUD never hides it.
            return [{"pos": Vector2(SAGE_MESA_X + 32.0, 64.0), "to": "west", "dir": Vector2.UP, "sign": Vector2(2010.0, 270.0)},
                {"pos": Vector2(SAGE_SIZE.x - 60.0, SAGE_ROAD_Y + 32.0), "to": "south", "dir": Vector2.RIGHT}]
        NORTHWEST:
            return [{"pos": Vector2(lane, HUB_SIZE.y - 60.0), "to": "west", "dir": Vector2.DOWN},
                {"pos": Vector2(HUB_SIZE.x - 60.0, mid), "to": "north", "dir": Vector2.RIGHT}]
        NORTHEAST:
            return [{"pos": Vector2(60.0, mid), "to": "north", "dir": Vector2.LEFT},
                {"pos": Vector2(lane, HUB_SIZE.y - 60.0), "to": "east", "dir": Vector2.DOWN}]
        SOUTHEAST:
            return [{"pos": Vector2(60.0, mid), "to": "south", "dir": Vector2.LEFT},
                {"pos": Vector2(lane, 64.0), "to": "east", "dir": Vector2.UP, "sign": Vector2(2030.0, 270.0)}]
    return []

# ---------------------------------------------------------------------------
# Buildings (HQ City facility sprites at HQ City's widths)
# ---------------------------------------------------------------------------

const HQ_PARTNER_W := 228.0
const HQ_SERVICE_W := 243.0
const HQ_MAIN_W := 280.0
## Sage Flats town, on the north side of Exchange Road.
const SAGE_LAND_X := 2360.0
const SAGE_REGISTRY_X := 2800.0
## [tech id, x, frame, variant] along each hub's main street.
const NW_TECH: Array = [["meshpool", 300.0, 4, 0], ["vector", 720.0, 3, 0], ["foundry", 2120.0, 2, 0], ["coldplate", 2560.0, 3, 1], ["lumen", 3120.0, 1, 0]]
const NE_TECH: Array = [["halcyon", 880.0, 1, 1], ["flarestack", 1260.0, 4, 0], ["gridstack", 1700.0, 0, 0], ["rapid", 2300.0, 6, 0], ["thermal", 2950.0, 3, 2]]

## Same as region_catalog's: foot = centre of the ground line, w = sprite
## width, walk = walkway to the sidewalk, rect = collision footprint.
static func _facility(entry: Dictionary, foot: Vector2, w: float, frame: int, sidewalk_y: float, variant: int = 0) -> Dictionary:
    entry["foot"] = foot
    entry["w"] = w
    entry["frame"] = frame
    entry["variant"] = variant
    var unit_y := w / 160.0
    entry["walk"] = maxf(0.0, sidewalk_y - (foot.y + unit_y * 3.0 + 4.0))
    entry["rect"] = Scenery.facility_collision(entry)
    return entry

## A tech partner's office (kind "tech", tech_idx into TECH_PARTNERS).
static func _tech(spec: Array) -> Dictionary:
    var i := tech_index(String(spec[0]))
    var tp: Dictionary = TECH_PARTNERS[i]
    return _facility({"id": "tech_%s" % String(spec[0]), "kind": "tech", "tech_idx": i, "name": String(tp["name"]).to_upper(),
        "accent": tp["accent"], "color": Color("4d6d8a")},
        Vector2(float(spec[1]), HUB_ROAD_Y - 48.0), HQ_PARTNER_W, int(spec[2]), HUB_ROAD_Y - Scenery.WALK_W, int(spec[3]))

static func buildings(region_id: String) -> Array:
    var out: Array = []
    var hub_foot := HUB_ROAD_Y - 48.0
    var hub_walk := HUB_ROAD_Y - Scenery.WALK_W
    match region_id:
        SOUTHWEST:
            var row := SAGE_ROAD_Y - 48.0
            var walk := SAGE_ROAD_Y - Scenery.WALK_W
            out.append(_facility({"id": "land_office", "kind": "land_office", "name": "LAND OFFICE", "accent": Color("ff8f5a"), "color": Color("6a4a30")},
                Vector2(SAGE_LAND_X, row), HQ_MAIN_W, FacilitySheet.FRAME_LAND_OFFICE, walk))
            out.append(_facility({"id": "registry", "kind": "registry", "name": "TITLE & REGISTRY", "accent": Color("ffcf72"), "color": Color("5a4a3a")},
                Vector2(SAGE_REGISTRY_X, row), HQ_SERVICE_W, FacilitySheet.FRAME_BANK, walk))
        NORTHWEST:
            for spec: Array in NW_TECH:
                out.append(_tech(spec))
            out.append(_facility({"id": "innovation", "kind": "tech_hub", "name": "INNOVATION CENTER", "accent": Color("b48cff"), "color": Color("4b4f80")},
                Vector2(1250.0, hub_foot), HQ_MAIN_W, FacilitySheet.FRAME_COMMAND_CENTER, hub_walk))
        NORTHEAST:
            for spec: Array in NE_TECH:
                out.append(_tech(spec))
            out.append(_facility({"id": "energy_exchange", "kind": "tech_hub", "name": "ENERGY EXCHANGE", "accent": Color("c6f26b"), "color": Color("4a5a30")},
                Vector2(520.0, hub_foot), HQ_MAIN_W, FacilitySheet.FRAME_POWER_UTILITY, hub_walk, 1))
        SOUTHEAST:
            out.append(_facility({"id": "tenant_desk", "kind": "tenant_desk", "name": "TENANT DESK", "accent": Color("ffcf72"), "color": Color("5a4a3a")},
                Vector2(560.0, hub_foot), HQ_SERVICE_W, FacilitySheet.FRAME_PARTNER_OFFICE, hub_walk, 1))
            out.append(_facility({"id": "hosting_exchange", "kind": "hosting_exchange", "name": "HOSTING EXCHANGE", "accent": Color("ff7ab8"), "color": Color("5a3a4a")},
                Vector2(1100.0, hub_foot), HQ_MAIN_W, FacilitySheet.FRAME_COMMAND_CENTER, hub_walk, 2))
            out.append(_facility({"id": "equipment_finance", "kind": "equipment_finance", "name": "EQUIPMENT FINANCE", "accent": Color("52e7ff"), "color": Color("33505a")},
                Vector2(2300.0, hub_foot), HQ_SERVICE_W, FacilitySheet.FRAME_BANK, hub_walk))
    return out

# ---------------------------------------------------------------------------
# Layouts (same keys as region_catalog's; plots are added there)
# ---------------------------------------------------------------------------

static func layout(region_id: String) -> Dictionary:
    match region_id:
        SOUTHWEST:
            return _sage_layout()
        NORTHWEST:
            return _compute_layout()
        NORTHEAST:
            return _energy_layout()
        SOUTHEAST:
            return _hosting_layout()
    return {}

static func _fence_box(out: Array, r: Rect2, gate_a: float, gate_b: float) -> void:
    out.append({"a": r.position, "b": Vector2(r.end.x, r.position.y)})
    out.append({"a": r.position, "b": Vector2(r.position.x, r.end.y)})
    out.append({"a": Vector2(r.end.x, r.position.y), "b": r.end})
    if gate_a > r.position.x:
        out.append({"a": Vector2(r.position.x, r.end.y), "b": Vector2(minf(gate_a, r.end.x), r.end.y)})
    if gate_b < r.end.x:
        out.append({"a": Vector2(gate_b, r.end.y), "b": r.end})

static func _hit(p: Vector2, rects: Array) -> bool:
    for r in rects:
        if (r as Rect2).has_point(p):
            return true
    return false

## Desert plants on a jittered lattice over area, skipping clear rects.
## kinds cycle by hash; about two cells in three get one.
static func _scatter(decor: Array, area: Rect2, step: float, clear: Array, salt: int, kinds: Array) -> void:
    var gx := 0
    var x := area.position.x + step * 0.5
    while x < area.end.x:
        var gy := 0
        var y := area.position.y + step * 0.5
        while y < area.end.y:
            var h := Scenery._hash(gx, gy, salt)
            var jit := int(step * 0.6)
            var p := Vector2(x + float(h % jit) - step * 0.3, y + float((h / 97) % jit) - step * 0.3).round()
            if h % 3 != 0 and not _hit(p, clear):
                decor.append({"kind": String(kinds[(h / 13) % kinds.size()]), "pos": p, "sd": h % 97, "flip": h % 2 == 0,
                    "h": 64.0 + float(h % 56)})
            y += step
            gy += 1
        x += step
        gx += 1

## Orange-flagged survey stakes at a parcel's corners.
static func _stakes(decor: Array, r: Rect2) -> void:
    for c: Vector2 in [r.position + Vector2(10.0, 14.0), Vector2(r.end.x - 10.0, r.position.y + 14.0),
            Vector2(r.position.x + 10.0, r.end.y - 6.0), r.end - Vector2(10.0, 6.0)]:
        decor.append({"kind": "stake", "pos": c})

## Traffic both ways along a main street whose rect top is y.
static func _traffic(y: float, kinds_a: Array, kinds_b: Array, count: int = 3) -> Array:
    return [{"y": y + 60.0, "dir": 1.0, "count": count, "speed": 108.0, "kinds": kinds_a},
        {"y": y + 30.0, "dir": -1.0, "count": count, "speed": 100.0, "kinds": kinds_b}]

## Sage Flats, north to south: Mesa Top and Coyote Ridge on the high ground
## either side of Mesa Road; the town on Exchange Road (the diner, the land
## office, the title registry, the gas station) with the land auction, the
## water tower and Sage Mesa behind it; Dry Creek's ranch, the wash and its
## cottonwoods, Sagebrush Flat beside the 138 kV line, and Red Mesa's pod yard
## on Arroyo Road. Cactus, sagebrush and survey stakes on the open parcels
## clear as compounds are built over them.
static func _sage_layout() -> Dictionary:
    var w := SAGE_SIZE.x
    var road_y := SAGE_ROAD_Y
    var road := Scenery.ROAD_W
    var decor: Array = []
    var people: Array = []
    var fences: Array = []
    var trails: Array = []
    var keep: Array = []
    var parcels: Array = []
    for pd in PARCELS:
        if String(pd["region"]) == SOUTHWEST:
            parcels.append(pd["rect"])
    var redmesa: Rect2 = FACILITIES[facility_index("redmesa")]["rect"]
    # Arroyo Road, graded dirt, down the east side and across Exchange Road;
    # the dry creek's sandy wash between Dry Creek and Sagebrush Flat.
    var arroyo := Rect2(SAGE_ARROYO_X + 4.0, 170.0, 56.0, SAGE_SIZE.y - 160.0)
    trails.append({"rect": arroyo, "kind": "dirt"})
    var wash := Rect2(1700.0, road_y + road + 64.0, 210.0, SAGE_SIZE.y - road_y - road - 54.0)
    trails.append({"rect": wash, "kind": "wash"})
    # The town on Exchange Road.
    var station := Rect2(3176.0, 1300.0, 352.0, road_y - 1300.0)
    var lot := Rect2(2516.0, 1262.0, 148.0, 140.0)
    decor.append({"kind": "diner", "pos": Vector2(2046.0, 1410.0), "w": 196.0, "name": "MESA DINER"})
    decor.append({"kind": "gas_station", "pos": Vector2(3352.0, 1428.0), "w": 340.0, "name": "SAGE GAS"})
    decor.append({"kind": "auction_tent", "pos": Vector2(2580.0, 1112.0), "w": 290.0, "name": "LAND AUCTION  •  SATURDAY 10 AM"})
    decor.append({"kind": "water_tower", "pos": Vector2(3340.0, 1150.0), "h": 210.0, "name": "SAGE FLATS", "accent": Color("ff8f5a")})
    decor.append({"kind": "billboard", "pos": Vector2(2066.0, 1180.0), "w": 270.0, "name": "LAND FOR SALE OR LEASE", "line": "Sage Flats Land Exchange  •  see the Land Office",
        "accent": Color("ff8f5a")})
    decor.append({"kind": "board", "pos": Vector2(2994.0, 1166.0), "w": 270.0, "h": 72.0, "feed": "land", "name": "SAGE FLATS  •  LAND PRICES", "accent": Color("ff8f5a")})
    decor.append({"kind": "windpump", "pos": Vector2(2150.0, 880.0), "h": 200.0})
    decor.append({"kind": "butte", "pos": Vector2(2770.0, 780.0), "w": 760.0, "h": 300.0, "sd": 3, "name": "SAGE MESA"})
    decor.append({"kind": "butte", "pos": Vector2(3430.0, 700.0), "w": 210.0, "h": 230.0, "sd": 7, "spire": true})
    decor.append({"kind": "tumbleweed", "pos": Vector2(1940.0, 1450.0), "span": 1500.0, "sd": 1})
    decor.append({"kind": "tumbleweed", "pos": Vector2(300.0, 1452.0), "span": 1300.0, "sd": 4})
    # Two bidders by the tent, looking in; the auctioneer is at the podium.
    people.append({"pos": Vector2(2404.0, 1118.0), "facing": "right"})
    people.append({"pos": Vector2(2758.0, 1122.0), "facing": "left"})
    people.append({"pos": Vector2(1990.0, 1446.0), "facing": "right"})
    people.append({"pos": Vector2(3260.0, 1410.0), "facing": "left"})
    # Mesa Top: the flat-topped mesa itself and a smaller butte.
    decor.append({"kind": "butte", "pos": Vector2(600.0, 840.0), "w": 620.0, "h": 270.0, "sd": 1, "name": "MESA TOP"})
    decor.append({"kind": "butte", "pos": Vector2(1280.0, 640.0), "w": 260.0, "h": 190.0, "sd": 5})
    # Coyote Ridge: a long low ridge, a coyote on the rocks.
    decor.append({"kind": "butte", "pos": Vector2(4390.0, 640.0), "w": 720.0, "h": 200.0, "sd": 2})
    decor.append({"kind": "coyote", "pos": Vector2(4180.0, 1040.0), "sd": 2})
    # Beyond Coyote Ridge: another butte, a windpump and a few cattle.
    decor.append({"kind": "butte", "pos": Vector2(5160.0, 1180.0), "w": 360.0, "h": 250.0, "sd": 6})
    decor.append({"kind": "windpump", "pos": Vector2(5110.0, 2300.0), "h": 210.0})
    for c: Array in [[Vector2(5060.0, 2470.0), false, 1], [Vector2(5240.0, 2420.0), true, 2], [Vector2(5190.0, 2600.0), false, 4]]:
        decor.append({"kind": "cow", "pos": c[0], "flip": c[1], "sd": c[2]})
    # Dry Creek Cattle Co.: barn, corral, windpump, hay and cattle.
    decor.append({"kind": "barn", "pos": Vector2(560.0, 2290.0), "w": 260.0, "name": "DRY CREEK CATTLE CO."})
    decor.append({"kind": "silo", "pos": Vector2(780.0, 2286.0), "w": 56.0, "h": 200.0, "color": Color("b9b3a4"), "dome": Color("9aa3a8")})
    var corral := Rect2(300.0, 2440.0, 560.0, 240.0)
    decor.append({"kind": "rail_fence", "pos": corral.position, "len": corral.size.x})
    decor.append({"kind": "rail_fence", "pos": Vector2(corral.position.x, corral.end.y), "len": corral.size.x})
    decor.append({"kind": "rail_fence", "pos": Vector2(corral.position.x, corral.end.y - 4.0), "v_len": corral.size.y - 8.0})
    decor.append({"kind": "rail_fence", "pos": Vector2(corral.end.x, corral.end.y - 4.0), "v_len": corral.size.y - 8.0})
    for c: Array in [[Vector2(420.0, 2540.0), false, 0], [Vector2(560.0, 2620.0), true, 3], [Vector2(700.0, 2530.0), false, 5], [Vector2(780.0, 2650.0), true, 2]]:
        decor.append({"kind": "cow", "pos": c[0], "flip": c[1], "sd": c[2]})
    decor.append({"kind": "windpump", "pos": Vector2(1080.0, 2380.0), "h": 210.0})
    decor.append({"kind": "hay", "pos": Vector2(960.0, 2620.0), "n": 3})
    decor.append({"kind": "tractor", "pos": Vector2(1000.0, 2320.0), "color": Color("c8402e")})
    trails.append({"rect": Rect2(540.0, 2300.0, 40.0, 140.0), "kind": "dirt"})
    people.append({"pos": Vector2(640.0, 2360.0), "facing": "down"})
    keep.append(Rect2(380.0, 2000.0, 560.0, 330.0))
    keep.append(corral.grow(12.0))
    # The 138 kV line along the bottom, past Sagebrush Flat.
    var pylons: Array = []
    var px := 260.0
    while px < w - 100.0:
        if absf(px - 1805.0) > 180.0 and absf(px - (SAGE_ARROYO_X + 32.0)) > 140.0:
            pylons.append(Vector2(px, SAGE_SIZE.y - 30.0))
        px += 420.0
    for pb in pylons:
        decor.append({"kind": "pylon", "pos": pb})
    # A wooden pole line along the north verge of Exchange Road, past the
    # parcels (the town has its own service).
    var west_line: Array = []
    var east_line: Array = []
    var x := 140.0
    while x < w - 200.0:
        var skip := x > 1640.0 and x < 3760.0
        for avoid_x: float in [1440.0, 1630.0, 3870.0, 4060.0]:
            if absf(x - avoid_x) < 110.0:
                skip = true
        if not skip:
            (west_line if x < 2000.0 else east_line).append(Vector2(x, road_y - 52.0))
        x += 300.0
    var pole_lines: Array = [{"bases": west_line, "dir": "ew"}, {"bases": east_line, "dir": "ew"}]
    for b in west_line + east_line:
        decor.append({"kind": "power_pole", "pos": b, "dir": "ew", "transformer": false})
    # Road furniture: the fingerpost at Mesa Road, speed limits, the county
    # sign coming in from Grid & Government.
    decor.append({"kind": "fingerpost", "pos": Vector2(1716.0, road_y - 30.0), "arms": [
        ["THE FRONTIER", -1, Color("8a6a20")], ["GRID & GOVT", 1, Color("6e4a2a")], ["LAND OFFICE", 1, Color("8a3a20")]]})
    decor.append({"kind": "road_sign", "pos": Vector2(900.0, road_y - 30.0), "style": "speed", "name": "45"})
    decor.append({"kind": "road_sign", "pos": Vector2(4560.0, road_y - 30.0), "style": "speed", "name": "45"})
    decor.append({"kind": "road_sign", "pos": Vector2(4980.0, road_y - 30.0), "style": "enter", "w": 260.0,
        "name": "SAGE FLATS", "line": "Land for sale or lease"})
    # Survey stakes on every open parcel; cactus, sagebrush and rocks over
    # the desert, kept off the roads, the town, the ranch and the pod yard.
    for r in parcels:
        _stakes(decor, r)
    var clear: Array = [Rect2(0.0, road_y - 70.0, w, road + 140.0), Rect2(SAGE_MESA_X - 50.0, -200.0, road + 100.0, road_y + 200.0),
        arroyo.grow(40.0), wash.grow(24.0), Rect2(1900.0, 1060.0, 1700.0, 420.0), redmesa.grow(30.0), corral.grow(30.0),
        Rect2(380.0, 2000.0, 820.0, 400.0), Rect2(1600.0, -200.0, 700.0, 500.0), Rect2(5020.0, 1300.0, 400.0, 500.0),
        Rect2(5000.0, 2160.0, 320.0, 520.0), Rect2(2000.0, 760.0, 260.0, 160.0)]
    for pd in PARCELS + [FACILITIES[facility_index("redmesa")]]:
        if String(pd["region"]) != SOUTHWEST:
            continue
        var r: Rect2 = pd["rect"]
        var axes: Vector2 = pd["axes"]
        # Survey corners stay readable.
        for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
            clear.append(Rect2(c - Vector2(50.0, 50.0), Vector2(100.0, 100.0)))
        # So does the plot's sign: south plots stand it just inside the top
        # fence line (north plots' signs are on the road verge).
        if axes.y > 0.0:
            var sx := (r.end.x if axes.x < 0.0 else r.position.x) + axes.x * 218.0
            clear.append(Rect2(Vector2(sx - 230.0, r.position.y - 10.0), Vector2(460.0, 100.0)))
        # And the site drive down to the road.
        var dx := (r.end.x if axes.x < 0.0 else r.position.x) + axes.x * 28.0
        clear.append(Rect2(Vector2(dx - 70.0, r.position.y - 120.0 if axes.y > 0.0 else r.end.y - 160.0), Vector2(140.0, 280.0)))
    for bt in decor:
        if String(bt["kind"]) == "butte":
            var bw := float(bt["w"])
            var bp: Vector2 = bt["pos"]
            clear.append(Rect2(Vector2(bp.x - bw * 0.5 - 60.0, bp.y - float(bt["h"]) - 20.0), Vector2(bw + 120.0, float(bt["h"]) + 70.0)))
    _scatter(decor, Rect2(0.0, 40.0, w, SAGE_SIZE.y - 40.0), 150.0, clear, 61, ["cactus", "sage", "sage", "cactus", "sage", "rock"])
    for r in [Rect2(2000.0, -200.0, 1560.0, 900.0)]:
        _scatter(decor, r, 170.0, clear, 67, ["sage", "cactus", "rock"])
    keep.append(station.grow(16.0))
    keep.append(lot.grow(10.0))
    keep.append(wash.grow(-30.0))
    for t in trails:
        keep.append((t["rect"] as Rect2).grow(10.0))
    return {
        "seed": 59,
        "grass": Color("c4a46c"),
        "flowers": [Color("efe0a8"), Color("e0784a"), Color("d8c070")],
        "rural": true,
        "roads": [{"rect": Rect2(0.0, road_y, w, road), "dir": "h"},
            {"rect": Rect2(SAGE_MESA_X, -200.0, road, road_y + 200.0), "dir": "v"}],
        "lots": [lot],
        "pavement": [{"rect": station, "kind": "concrete"}],
        "trails": trails,
        "fences": fences,
        "decor": decor,
        "people": people,
        "lines": [pylons],
        "pole_lines": pole_lines,
        "forest": [],
        "scatter": 0.014,
        "scatter_kinds": [4, 3, 4],
        "scatter_zones": [{"rect": Rect2(1640.0, road_y + road + 60.0, 330.0, SAGE_SIZE.y), "kinds": [0, 2, 0], "density": 0.2}],
        "keep_clear": keep,
        "lamps": false,
        "walkers": 0,
        "traffic": _traffic(road_y, ["truck", "car", "tanker", "van"], ["car", "truck", "van"]),
        "props": [
            {"kind": "lamp", "pos": Vector2(2176.0, road_y - 10.0)},
            {"kind": "lamp", "pos": Vector2(3060.0, road_y - 10.0)},
            {"kind": "bench", "pos": Vector2(2116.0, road_y - 18.0)},
            {"kind": "flag", "pos": Vector2(2232.0, 1238.0), "color": Color("ff8f5a")},
            {"kind": "planter", "pos": Vector2(2694.0, road_y - 20.0)},
            {"kind": "planter", "pos": Vector2(2908.0, road_y - 20.0)},
        ],
    }

## Compute Park: five partner labs and the Innovation Center along Park Way,
## each with its campus behind (MeshPool's dish farm, Vector's firmware test
## containers, the Innovation Center's tower and plaza, Foundry Nine's design
## lab, Coldplate's cooling yard and Lumen AI's inference data centre); Park
## Lot A and B for sale south of the street either side of the lane down to
## the Frontier.
static func _compute_layout() -> Dictionary:
    var w := HUB_SIZE.x
    var road_y := HUB_ROAD_Y
    var road := Scenery.ROAD_W
    var walk := Scenery.WALK_W
    var lane_x := HUB_LANE_X
    var plaza := Rect2(1420.0, 780.0, 560.0, road_y - walk - 780.0)
    var mesh_yard := Rect2(90.0, 520.0, 470.0, 290.0)
    var cold_yard := Rect2(2420.0, 480.0, 400.0, 320.0)
    var lumen_yard := Rect2(2870.0, 330.0, 700.0, 500.0)
    var fences: Array = []
    _fence_box(fences, mesh_yard, 280.0, 340.0)
    _fence_box(fences, cold_yard, 2600.0, 2660.0)
    _fence_box(fences, lumen_yard, 3080.0, 3160.0)
    var decor: Array = []
    for spec: Array in NW_TECH:
        decor.append({"kind": "tech_sign", "pos": Vector2(float(spec[1]) - 82.0, road_y - 16.0), "tech_idx": tech_index(String(spec[0]))})
    # MeshPool: the dish farm and its network hut.
    decor.append({"kind": "dish", "pos": Vector2(160.0, 720.0), "sd": 0})
    decor.append({"kind": "dish", "pos": Vector2(310.0, 680.0), "sd": 1, "big": true})
    decor.append({"kind": "dish", "pos": Vector2(470.0, 740.0), "sd": 2})
    decor.append({"kind": "genset", "pos": Vector2(470.0, 620.0), "w": 100.0, "name": "NOC"})
    decor.append({"kind": "plate", "pos": Vector2(325.0, mesh_yard.end.y + 1.0), "w": 250.0, "name": "MESHPOOL", "line": "Pool servers  •  block templates", "accent": Color("ff9f6b")})
    # Vector Firmware: test containers with racks of miners being tuned.
    decor.append({"kind": "test_rig", "pos": Vector2(720.0, 800.0), "w": 220.0, "name": "VECTOR  •  FIRMWARE TEST"})
    decor.append({"kind": "bike_rack", "pos": Vector2(610.0, 862.0), "n": 3, "sd": 2})
    # Innovation Center: the tower behind and the park plaza with its board.
    decor.append({"kind": "glass_tower", "pos": Vector2(1250.0, 810.0), "w": 200.0, "h": 360.0, "style": "spire", "glass": "blue"})
    decor.append({"kind": "glass_tower", "pos": Vector2(1880.0, 770.0), "w": 150.0, "h": 260.0, "style": "slant", "glass": "teal"})
    decor.append({"kind": "board", "pos": Vector2(1640.0, 820.0), "w": 300.0, "h": 76.0, "feed": "tech_nw", "name": "COMPUTE PARK  •  PARTNERS", "accent": Color("b48cff")})
    # Foundry Nine: the design lab and its clean-room plant.
    decor.append({"kind": "fab_hall", "pos": Vector2(2180.0, 800.0), "w": 380.0, "wall": 92.0, "roof": 80.0, "name": "FOUNDRY NINE  •  DESIGN LAB"})
    # Coldplate Labs: cooling tower, immersion tanks on test, dry coolers.
    decor.append({"kind": "mech_tower", "pos": Vector2(2540.0, 660.0), "cells": 2})
    decor.append({"kind": "immersion", "pos": Vector2(2560.0, 790.0), "sd": 3})
    decor.append({"kind": "immersion", "pos": Vector2(2700.0, 790.0), "sd": 4})
    decor.append({"kind": "cooler", "pos": Vector2(2750.0, 660.0), "idx": 2, "w": 90.0})
    decor.append({"kind": "plate", "pos": Vector2(2520.0, cold_yard.end.y + 1.0), "w": 190.0, "name": "COLDPLATE LABS", "line": "Immersion test yard", "accent": Color("6fd3ff")})
    # Lumen AI: the inference hall, its chillers, gensets and transformer.
    decor.append({"kind": "data_center", "pos": Vector2(3220.0, 760.0), "w": 600.0, "name": "LUMEN AI  •  INFERENCE CAMPUS", "accent": Color("b48cff")})
    for k in range(4):
        decor.append({"kind": "genset", "pos": Vector2(2980.0 + float(k) * 140.0, 470.0), "w": 120.0})
    decor.append({"kind": "transformer", "pos": Vector2(3500.0, 560.0), "level": 1})
    decor.append({"kind": "plate", "pos": Vector2(3380.0, lumen_yard.end.y + 1.0), "w": 280.0, "name": "LUMEN AI CLOUD", "line": "Rents mining pods for AI inference", "accent": Color("b48cff")})
    # Park Lot A and B: survey stakes and the "future site" boards.
    for pd in PARCELS:
        if String(pd["region"]) == NORTHWEST:
            _stakes(decor, pd["rect"])
    var lots: Array = [Rect2(862.0, 900.0, 220.0, 140.0), Rect2(2700.0, 900.0, 270.0, 140.0), Rect2(3300.0, 1480.0, 250.0, 140.0)]
    return {
        "seed": 71,
        "grass": Color("5f9a55"),
        "roads": [{"rect": Rect2(0.0, road_y, w, road), "dir": "h"},
            {"rect": Rect2(lane_x, road_y, road, HUB_SIZE.y - road_y + 10.0), "dir": "v"}],
        "lots": lots,
        "plazas": [plaza],
        "pavement": [{"rect": mesh_yard, "kind": "concrete"}, {"rect": cold_yard, "kind": "concrete"}, {"rect": lumen_yard, "kind": "concrete"}],
        "forest": [Rect2(0.0, -112.0, w, 300.0), Rect2(0.0, 2236.0, lane_x - 40.0, 200.0), Rect2(lane_x + road + 40.0, 2236.0, w, 200.0),
            Rect2(3240.0, 1680.0, 360.0, 560.0)],
        "forest_kinds": [0, 2, 1, 0],
        "scatter": 0.06,
        "scatter_kinds": [0, 2, 3, 0],
        "scatter_zones": [{"rect": Rect2(lane_x - 80.0, road_y + 120.0, 56.0, 1100.0), "kinds": [0, 2], "density": 0.6},
            {"rect": Rect2(lane_x + road + 24.0, road_y + 120.0, 56.0, 1100.0), "kinds": [0, 2], "density": 0.6}],
        "keep_clear": [plaza, mesh_yard.grow_individual(16.0, 16.0, 16.0, 70.0), cold_yard.grow(16.0), lumen_yard.grow(16.0), Rect2(560.0, 600.0, 360.0, 260.0),
            Rect2(1100.0, 400.0, 300.0, 420.0), Rect2(1960.0, 540.0, 440.0, 270.0), Rect2(1800.0, 480.0, 180.0, 300.0)],
        "lamps": true,
        "walkers": 12,
        "fences": fences,
        "decor": decor,
        "traffic": _traffic(road_y, ["car", "van", "bus", "car"], ["car", "car", "van"]),
        "props": [
            {"kind": "fountain", "pos": Vector2(1700.0, 980.0), "radius": 54.0},
            {"kind": "monument", "pos": Vector2(1700.0, road_y - walk - 6.0), "text": "COMPUTE PARK", "color": Color("b48cff")},
            {"kind": "bench", "pos": Vector2(1500.0, 1000.0)},
            {"kind": "bench", "pos": Vector2(1900.0, 1000.0)},
            {"kind": "planter", "pos": Vector2(1446.0, 1066.0)},
            {"kind": "planter", "pos": Vector2(1954.0, 1066.0)},
            {"kind": "lamp", "pos": Vector2(1560.0, 930.0)},
            {"kind": "lamp", "pos": Vector2(1840.0, 930.0)},
            {"kind": "flag", "pos": Vector2(1440.0, 820.0), "color": Color("b48cff")},
            {"kind": "flag", "pos": Vector2(1934.0, 820.0), "color": Color("52e7ff")},
        ],
        "people": [
            {"pos": Vector2(1610.0, 1040.0), "facing": "up"},
            {"pos": Vector2(1660.0, 1046.0), "facing": "up"},
            {"pos": Vector2(1790.0, 940.0), "facing": "left"},
            {"pos": Vector2(1520.0, 900.0), "facing": "right"},
            {"pos": Vector2(860.0, 850.0), "facing": "left"},
            {"pos": Vector2(2640.0, 720.0), "facing": "down"},
            {"pos": Vector2(3060.0, 790.0), "facing": "right"},
            {"pos": Vector2(2940.0, 1250.0), "facing": "left"},
        ],
    }

## Energy Tech Park: the Energy Exchange and five energy partners on Reactor
## Road with their plant behind (Halcyon's reactor and cooling tower,
## Flarestack's flare, Gridstack's battery yard, Rapid Interconnect's
## transformer yard and Thermal Loop's greenhouses), a transmission line
## along the top; Reactor Row, the Flarestack hosting pilot and the
## Greenhouse Lot south of the road, with a gas well and tank battery below.
static func _energy_layout() -> Dictionary:
    var w := HUB_SIZE.x
    var road_y := HUB_ROAD_Y
    var road := Scenery.ROAD_W
    var walk := Scenery.WALK_W
    var lane_x := HUB_LANE_X
    var grid_yard := Rect2(1460.0, 540.0, 640.0, 290.0)
    var tx_yard := Rect2(2150.0, 560.0, 600.0, 270.0)
    var plaza := Rect2(2448.0, 880.0, 360.0, road_y - walk - 880.0)
    var well_pad := Rect2(2120.0, 2240.0, 640.0, 120.0)
    var fences: Array = []
    _fence_box(fences, grid_yard, 1680.0, 1740.0)
    _fence_box(fences, tx_yard, 2300.0, 2360.0)
    var decor: Array = []
    for spec: Array in NE_TECH:
        decor.append({"kind": "tech_sign", "pos": Vector2(float(spec[1]) - 82.0, road_y - 16.0), "tech_idx": tech_index(String(spec[0]))})
    # The Energy Exchange's live power board above its roof line.
    decor.append({"kind": "board", "pos": Vector2(520.0, 800.0), "w": 300.0, "h": 76.0, "feed": "tech_ne", "name": "ENERGY EXCHANGE  •  PARTNERS", "accent": Color("c6f26b")})
    # Halcyon Nuclear: the reactor, its turbine hall and a cooling tower.
    decor.append({"kind": "smr", "pos": Vector2(900.0, 800.0), "w": 400.0, "name": "HALCYON  •  UNIT 1"})
    decor.append({"kind": "cooling_tower", "pos": Vector2(1210.0, 640.0), "w": 170.0, "h": 190.0, "phase": 1.3})
    # Flarestack: a flare and a gas genset by its office.
    decor.append({"kind": "flare", "pos": Vector2(1420.0, 800.0), "phase": 0.7})
    # Gridstack Storage: two rows of battery containers and their inverter.
    for row in range(2):
        for k in range(3):
            decor.append({"kind": "battery", "pos": Vector2(1570.0 + float(k) * 172.0, 680.0 + float(row) * 130.0), "sd": row * 3 + k})
    decor.append({"kind": "kva", "pos": Vector2(2050.0, 700.0), "idx": 1, "w": 62.0})
    decor.append({"kind": "plate", "pos": Vector2(1560.0, grid_yard.end.y + 1.0), "w": 200.0, "name": "GRIDSTACK", "line": "200 MW  •  800 MWh", "accent": Color("64ff8c")})
    # Rapid Interconnect: transformers on the yard under the gantry crane.
    for spec: Array in [[2250.0, 2], [2440.0, 2], [2620.0, 1]]:
        decor.append({"kind": "transformer", "pos": Vector2(float(spec[0]), 800.0), "level": int(spec[1])})
    decor.append({"kind": "kva", "pos": Vector2(2700.0, 680.0), "idx": 0, "w": 60.0})
    decor.append({"kind": "yard_crane", "pos": Vector2(2450.0, 826.0), "span": 520.0, "h": 230.0})
    decor.append({"kind": "plate", "pos": Vector2(2620.0, tx_yard.end.y + 1.0), "w": 220.0, "name": "RAPID INTERCONNECT", "line": "Reserved transformer slots", "accent": Color("f7d154")})
    # Thermal Loop: two greenhouses warmed by waste heat, the heat store.
    decor.append({"kind": "greenhouse", "pos": Vector2(2960.0, 830.0), "w": 300.0, "sd": 1})
    decor.append({"kind": "greenhouse", "pos": Vector2(3360.0, 830.0), "w": 320.0, "sd": 2, "name": "THERMAL LOOP"})
    decor.append({"kind": "tank", "pos": Vector2(3160.0, 820.0), "idx": 1, "w": 80.0})
    # The transmission line along the top of the park.
    var pylons: Array = []
    for k in range(9):
        pylons.append(Vector2(160.0 + float(k) * 410.0, 420.0))
    for pb in pylons:
        decor.append({"kind": "pylon", "pos": pb})
    # South: stakes on the land lots; a gas well, pumpjack and tank battery
    # below the Flarestack pilot (where its gas comes from).
    for pd in PARCELS:
        if String(pd["region"]) == NORTHEAST:
            _stakes(decor, pd["rect"])
    decor.append({"kind": "oil_tanks", "pos": Vector2(2260.0, 2350.0), "n": 2})
    decor.append({"kind": "pumpjack", "pos": Vector2(2520.0, 2348.0), "facing": 3, "phase": 0.4})
    decor.append({"kind": "flare", "pos": Vector2(2700.0, 2340.0), "phase": 2.1})
    var trails: Array = [{"rect": Rect2(2040.0, 2290.0, 760.0, 40.0), "kind": "dirt"}]
    return {
        "seed": 73,
        "grass": Color("729a4e"),
        "roads": [{"rect": Rect2(0.0, road_y, w, road), "dir": "h"},
            {"rect": Rect2(lane_x, road_y, road, HUB_SIZE.y - road_y + 10.0), "dir": "v"}],
        "lots": [Rect2(1392.0, 900.0, 176.0, 140.0)],
        "plazas": [plaza],
        "pavement": [{"rect": grid_yard, "kind": "concrete"}, {"rect": tx_yard, "kind": "concrete"}],
        "gravel": [well_pad, Rect2(700.0, 560.0, 460.0, 250.0)],
        "trails": trails,
        "forest": [Rect2(0.0, -112.0, w, 230.0), Rect2(0.0, 2236.0, lane_x - 40.0, 200.0), Rect2(2900.0, 2236.0, 700.0, 200.0), Rect2(3480.0, 1240.0, 120.0, 1000.0)],
        "forest_kinds": [0, 2, 1, 0, 2],
        "scatter": 0.05,
        "scatter_kinds": [0, 2, 3, 3],
        "keep_clear": [grid_yard.grow(16.0), tx_yard.grow(16.0), plaza, well_pad.grow(20.0), Rect2(0.0, 300.0, w, 150.0),
            Rect2(690.0, 460.0, 620.0, 360.0), Rect2(1330.0, 640.0, 140.0, 200.0), Rect2(2780.0, 640.0, 760.0, 210.0)],
        "lamps": true,
        "walkers": 10,
        "fences": fences,
        "decor": decor,
        "lines": [pylons],
        "traffic": _traffic(road_y, ["truck", "car", "van"], ["car", "tanker", "van"]),
        "props": [
            {"kind": "monument", "pos": Vector2(2628.0, road_y - walk - 6.0), "text": "ENERGY TECH PARK", "color": Color("c6f26b")},
            {"kind": "bench", "pos": Vector2(2520.0, 960.0)},
            {"kind": "bench", "pos": Vector2(2736.0, 960.0)},
            {"kind": "planter", "pos": Vector2(2470.0, 900.0)},
            {"kind": "planter", "pos": Vector2(2786.0, 900.0)},
            {"kind": "lamp", "pos": Vector2(2628.0, 920.0)},
            {"kind": "planter", "pos": Vector2(704.0, road_y - walk - 10.0)},
            {"kind": "flag", "pos": Vector2(700.0, 900.0), "color": Color("c6f26b")},
        ],
        "people": [
            {"pos": Vector2(2580.0, 1010.0), "facing": "up"},
            {"pos": Vector2(2680.0, 1000.0), "facing": "left"},
            {"pos": Vector2(2160.0, 860.0), "facing": "right"},
            {"pos": Vector2(1040.0, 860.0), "facing": "up"},
            {"pos": Vector2(3160.0, 962.0), "facing": "up"},
            {"pos": Vector2(2420.0, 2380.0), "facing": "right"},
        ],
    }

## Hosting Exchange: the Tenant Desk, the Hosting Exchange and Equipment
## Finance on Harbor Street, the exchange tower and plaza between them,
## Apex's miner warehouse up Harbor Road and the container quay on the bay;
## Northwind Hosting's and Basin Colo's campuses south of the street.
static func _hosting_layout() -> Dictionary:
    var w := HUB_SIZE.x
    var road_y := HUB_ROAD_Y
    var road := Scenery.ROAD_W
    var walk := Scenery.WALK_W
    var lane_x := HUB_LANE_X
    var bay_x := 2640.0
    var quay_y := 640.0
    var apron := Rect2(bay_x, quay_y + 14.0, w - bay_x, 210.0)
    var plaza := Rect2(1290.0, 800.0, 440.0, road_y - walk - 800.0)
    var court := Rect2(1880.0, 860.0, 280.0, 180.0)
    var fences: Array = []
    fences.append({"a": Vector2(bay_x, apron.end.y), "b": Vector2(w - 4.0, apron.end.y)})
    var decor: Array = []
    decor.append({"kind": "board", "pos": Vector2(1100.0, 820.0), "w": 340.0, "h": 76.0, "feed": "hosting", "name": "HOSTING EXCHANGE  •  OPEN PODS", "accent": Color("ff7ab8")})
    decor.append({"kind": "glass_tower", "pos": Vector2(620.0, 820.0), "w": 190.0, "h": 330.0, "style": "stepped", "glass": "teal", "name": "EXCHANGE TOWER"})
    decor.append({"kind": "glass_tower", "pos": Vector2(1560.0, 790.0), "w": 160.0, "h": 280.0, "style": "slant", "glass": "blue"})
    # Apex Equipment Finance: its miner warehouse with pallets of leased
    # miners waiting to ship, a truck loading.
    decor.append({"kind": "warehouse", "pos": Vector2(2300.0, 820.0), "w": 400.0, "wall": 100.0, "roof": 90.0, "name": "APEX  •  MINER POOL", "accent": Color("52e7ff"), "sd": 2})
    decor.append({"kind": "laydown", "pos": Vector2(1950.0, 980.0), "variant": "pallets"})
    decor.append({"kind": "laydown", "pos": Vector2(2080.0, 980.0), "variant": "pallets"})
    # Backed up to the warehouse's east dock, on its own apron.
    decor.append({"kind": "semi", "pos": Vector2(2462.0, 954.0), "color": Color("2a5d8f"), "len": 92.0})
    # The container quay on the bay.
    for spec: Array in [[2780.0, 2, 2, 41], [3060.0, 2, 3, 42], [3420.0, 2, 2, 43]]:
        decor.append({"kind": "stack", "pos": Vector2(float(spec[0]), apron.end.y - 6.0), "cols": int(spec[1]), "tiers": int(spec[2]), "sd": int(spec[3])})
    decor.append({"kind": "mast", "pos": Vector2(2920.0, apron.end.y - 10.0)})
    decor.append({"kind": "tug", "pos": Vector2(3000.0, 420.0)})
    decor.append({"kind": "buoy", "pos": Vector2(2840.0, 300.0), "red": true})
    decor.append({"kind": "buoy", "pos": Vector2(3360.0, 220.0), "red": false})
    decor.append({"kind": "gulls", "pos": Vector2(3150.0, 560.0), "sd": 3})
    return {
        "seed": 79,
        "grass": Color("5c8f5a"),
        "roads": [{"rect": Rect2(0.0, road_y, w, road), "dir": "h"},
            {"rect": Rect2(lane_x, -200.0, road, road_y + 200.0), "dir": "v"}],
        "lots": [Rect2(700.0, 900.0, 240.0, 140.0)],
        "plazas": [plaza],
        "pavement": [{"rect": apron, "kind": "concrete"}, {"rect": court, "kind": "asphalt"},
            {"rect": Rect2(2428.0, 812.0, 68.0, road_y - walk - 812.0), "kind": "asphalt"}],
        "quay": [Rect2(bay_x, quay_y, w - bay_x, 14.0)],
        "water_sea": 0.7,
        "water": [Rect2(bay_x, -200.0, w - bay_x, quay_y + 200.0)],
        "forest": [Rect2(0.0, -112.0, lane_x - 40.0, 260.0), Rect2(lane_x + road + 40.0, -112.0, bay_x - lane_x - road - 80.0, 200.0),
            Rect2(0.0, 2290.0, w, 200.0), Rect2(3480.0, 1240.0, 120.0, 1000.0)],
        "forest_kinds": [0, 2, 0, 1],
        "scatter": 0.05,
        "scatter_kinds": [0, 2, 3, 0],
        "keep_clear": [plaza, apron, court.grow(10.0), Rect2(2080.0, 560.0, 460.0, 300.0), Rect2(1860.0, 900.0, 320.0, 140.0), Rect2(2410.0, 800.0, 110.0, 300.0),
            Rect2(500.0, 420.0, 260.0, 420.0), Rect2(1460.0, 480.0, 220.0, 330.0), Rect2(900.0, 640.0, 400.0, 200.0)],
        "lamps": true,
        "walkers": 12,
        "fences": fences,
        "decor": decor,
        "traffic": _traffic(road_y, ["car", "van", "truck", "bus"], ["car", "van", "car"]),
        "props": [
            {"kind": "fountain", "pos": Vector2(1510.0, 990.0), "radius": 52.0},
            {"kind": "monument", "pos": Vector2(1510.0, road_y - walk - 6.0), "text": "HOSTING EXCHANGE", "color": Color("ff7ab8")},
            {"kind": "bench", "pos": Vector2(1350.0, 1010.0)},
            {"kind": "bench", "pos": Vector2(1670.0, 1010.0)},
            {"kind": "planter", "pos": Vector2(1312.0, 1066.0)},
            {"kind": "planter", "pos": Vector2(1708.0, 1066.0)},
            {"kind": "lamp", "pos": Vector2(1400.0, 930.0)},
            {"kind": "lamp", "pos": Vector2(1620.0, 930.0)},
            {"kind": "flag", "pos": Vector2(1300.0, 830.0), "color": Color("ff7ab8")},
        ],
        "people": [
            {"pos": Vector2(1440.0, 1040.0), "facing": "up"},
            {"pos": Vector2(1580.0, 1046.0), "facing": "left"},
            {"pos": Vector2(1510.0, 900.0), "facing": "down"},
            {"pos": Vector2(2010.0, 1030.0), "facing": "right"},
            {"pos": Vector2(2650.0, 820.0), "facing": "down"},
            {"pos": Vector2(1760.0, 1240.0), "facing": "right"},
            {"pos": Vector2(830.0, 860.0), "facing": "left"},
        ],
    }
