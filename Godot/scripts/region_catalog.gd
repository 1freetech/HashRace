extends RefCounted
class_name HashRaceRegionCatalog

# v0.193 five-region world. HQ City (the existing live world) sits in the
# middle; four outer regions hang off its edges like a classic world map.
# v0.195 fills the corners of the 3 x 3 map (corner_catalog.gd): two
# tech-partnership hubs in the north, the Sage Flats land exchange in the
# south-west and the Hosting Exchange in the south-east. Corner regions are
# reached by road from their two neighbours, or from the world map.

const Scenery = preload("res://scripts/region_scenery.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")
const Corner = preload("res://scripts/corner_catalog.gd")
const West = preload("res://scripts/west_catalog.gd")
const Metro = preload("res://scripts/metro_catalog.gd")

const CENTER := "center"
const NORTH := "north"
const SOUTH := "south"
const EAST := "east"
const WEST := "west"
const NORTHWEST := "northwest"
const NORTHEAST := "northeast"
const SOUTHWEST := "southwest"
const SOUTHEAST := "southeast"

const ORDER: Array = ["oldstation", "caldera", "cascade", "neonheights", NORTHWEST, NORTH, NORTHEAST,
    "sunbasin", "polytech", "westgate", "neoncore", WEST, CENTER, EAST,
    "gashub", "landfill", "ironworks", "neonfoundry", SOUTHWEST, SOUTH, SOUTHEAST]
const CORNERS: Array = [NORTHWEST, NORTHEAST, SOUTHWEST, SOUTHEAST]
## The Westlands (west_catalog.gd): nine more regions west of the old
## map. They share the corner hubs' plumbing (parcels, facilities, partners).
const WESTLANDS: Array = ["oldstation", "caldera", "cascade", "sunbasin", "polytech", "westgate", "gashub", "landfill", "ironworks"]
## Neon Bay (metro_catalog.gd): the tech megalopolis, three districts in
## the middle column between the Westlands and the old map.
const METRO: Array = ["neonheights", "neoncore", "neonfoundry"]

## The board is 7 columns x 3 rows: the Westlands, Neon Bay in the middle,
## then the old 3 x 3 map.
const GRID_COLS := 7
const GRID_ROWS := 3

## Map-screen cell of each region.
const GRID_CELL := {
    "oldstation": Vector2i(0, 0),
    "caldera": Vector2i(1, 0),
    "cascade": Vector2i(2, 0),
    "neonheights": Vector2i(3, 0),
    "northwest": Vector2i(4, 0),
    "north": Vector2i(5, 0),
    "northeast": Vector2i(6, 0),
    "sunbasin": Vector2i(0, 1),
    "polytech": Vector2i(1, 1),
    "westgate": Vector2i(2, 1),
    "neoncore": Vector2i(3, 1),
    "west": Vector2i(4, 1),
    "center": Vector2i(5, 1),
    "east": Vector2i(6, 1),
    "gashub": Vector2i(0, 2),
    "landfill": Vector2i(1, 2),
    "ironworks": Vector2i(2, 2),
    "neonfoundry": Vector2i(3, 2),
    "southwest": Vector2i(4, 2),
    "south": Vector2i(5, 2),
    "southeast": Vector2i(6, 2),
}

## Roads between neighbouring regions (drawn on the world map).
const LINKS: Array = [["center", "north"], ["center", "south"], ["center", "east"], ["center", "west"],
    ["northwest", "north"], ["northwest", "west"], ["northeast", "north"], ["northeast", "east"],
    ["southwest", "west"], ["southwest", "south"], ["southeast", "south"], ["southeast", "east"],
    ["oldstation", "caldera"], ["oldstation", "sunbasin"], ["caldera", "cascade"], ["caldera", "polytech"],
    ["cascade", "neonheights"], ["cascade", "westgate"], ["sunbasin", "polytech"], ["sunbasin", "gashub"],
    ["polytech", "westgate"], ["polytech", "landfill"], ["westgate", "neoncore"], ["westgate", "ironworks"],
    ["gashub", "landfill"], ["landfill", "ironworks"], ["ironworks", "neonfoundry"],
    ["neonheights", "northwest"], ["neonheights", "neoncore"], ["neoncore", "west"], ["neoncore", "neonfoundry"], ["neonfoundry", "southwest"]]

## Corner hubs and Westlands maps: built from parcels, facilities and
## partners rather than a hand-made region of their own.
static func is_hub(region_id: String) -> bool:
    return CORNERS.has(region_id) or WESTLANDS.has(region_id) or METRO.has(region_id)

const REGIONS := {
    "center": {
        "name": "HQ CITY", "subtitle": "League headquarters, banks and rivals",
        "blurb": "Every mining company's headquarters, the banks and the league office. Mergers, treasury and rivals live here.",
        "ground": Color("173f35"), "ground_alt": Color("11342d"), "accent": Color("64ff8c"), "road": Color("24343b"),
    },
    "north": {
        "name": "PARTNER RIDGE", "subtitle": "Partnerships, lenders and chip programs",
        "blurb": "Glass towers and research campuses. Sign partners, borrow from lenders and fund chip development.",
        "ground": Color("2c3f52"), "ground_alt": Color("24364a"), "accent": Color("8fd3ff"), "road": Color("3a4654"),
    },
    "west": {
        "name": "THE FRONTIER", "subtitle": "Build sites from 1 MW to 10 GW",
        "blurb": "Open land in four power markets. Claim a site, then build containers or halls one module at a time.",
        "ground": Color("6b5a3a"), "ground_alt": Color("5e4f33"), "accent": Color("ffcf72"), "road": Color("4a4032"),
    },
    "east": {
        "name": "SUPPLY PORT", "subtitle": "Miners, transformers, cooling and scrap",
        "blurb": "Container docks and supplier yards. Buy miners in bulk, order transformers with long lead times, sell scrap.",
        "ground": Color("31454d"), "ground_alt": Color("2a3c43"), "accent": Color("52e7ff"), "road": Color("2a3236"),
    },
    "south": {
        "name": "GRID & GOVERNMENT", "subtitle": "Grid operator, contracts and permits",
        "blurb": "The grid operator, power contract desk, permits office and county hall. Get paid to curtail, lock power prices, win permits.",
        "ground": Color("3d3f2a"), "ground_alt": Color("343622"), "accent": Color("ff9f6b"), "road": Color("3a3a30"),
    },
    "northwest": {
        "name": "COMPUTE PARK", "subtitle": "AI, firmware, cooling and chip partnerships",
        "blurb": "A tech park of partner labs. Sign technology partners and buy premium park land.",
        "ground": Color("2f4a3a"), "ground_alt": Color("28402f"), "accent": Color("b48cff"), "road": Color("3a4654"),
    },
    "northeast": {
        "name": "ENERGY TECH PARK", "subtitle": "Nuclear, flare gas, heat and storage partnerships",
        "blurb": "Energy-technology partners, behind-the-meter land and a flare-gas hosting pilot.",
        "ground": Color("39492c"), "ground_alt": Color("314025"), "accent": Color("c6f26b"), "road": Color("3a3a30"),
    },
    "southwest": {
        "name": "SAGE FLATS", "subtitle": "Land exchange: buy, lease and sell parcels",
        "blurb": "Desert ranchland for sale or ground lease, the county land office, the title registry and a pod yard for rent.",
        "ground": Color("8a7148"), "ground_alt": Color("7c653f"), "accent": Color("ff8f5a"), "road": Color("4a4032"),
    },
    "southeast": {
        "name": "HOSTING EXCHANGE", "subtitle": "Hosting, pod rentals, tenants and miner leasing",
        "blurb": "Place miners with a host, rent pods, find tenants for your own pods and lease miners.",
        "ground": Color("2f4550"), "ground_alt": Color("283c46"), "accent": Color("ff7ab8"), "road": Color("2a3236"),
    },
    # The Westlands (west_catalog.gd).
    "oldstation": {
        "name": "OLD STATION", "subtitle": "A retired coal plant's live grid hookup", "tag": "OS",
        "blurb": "A closed coal plant. Its 500 MW grid connection still works: build big on the ash pond yard or rent pods in the old turbine hall.",
        "ground": Color("4a4a40"), "ground_alt": Color("404036"), "accent": Color("c8c0a0"), "road": Color("33332e"),
    },
    "caldera": {
        "name": "EMBER CALDERA", "subtitle": "Geothermal steam under a volcano", "tag": "EC",
        "blurb": "Volcano steam drives turbines day and night. Firm, cheap power and green credentials, on rough land.",
        "ground": Color("5a4638"), "ground_alt": Color("4e3c30"), "accent": Color("ff7a4a"), "road": Color("3a302a"),
    },
    "cascade": {
        "name": "CASCADE DAM", "subtitle": "Hydro dam, utility contracts and hosting", "tag": "CD",
        "blurb": "A big hydro dam and its public utility. Cheap steady power, cold lake water and fixed-price contracts.",
        "ground": Color("2f5a40"), "ground_alt": Color("285036"), "accent": Color("6fd3ff"), "road": Color("34403c"),
    },
    "sunbasin": {
        "name": "SUNBASIN SOLAR", "subtitle": "Curtailed solar and demand response", "tag": "SB",
        "blurb": "A desert solar farm makes more at noon than the grid can take. Mine on the spare power, get paid to switch off.",
        "ground": Color("9a8250"), "ground_alt": Color("8c7546"), "accent": Color("ffd84d"), "road": Color("4a4032"),
    },
    "polytech": {
        "name": "CANYON POLYTECH", "subtitle": "Research, chip lab, staff and repairs", "tag": "PT",
        "blurb": "The university: company research, the chip lab, the operations staff office and a hashboard repair lab.",
        "ground": Color("2f4f3a"), "ground_alt": Color("284530"), "accent": Color("7fe3ff"), "road": Color("3a4654"),
    },
    "westgate": {
        "name": "WESTGATE", "subtitle": "Stock exchange, newsroom, pool HQ, league", "tag": "WG",
        "blurb": "The western city: list and trade on the stock exchange, make the news, run a mining pool and check the league.",
        "ground": Color("2c3f52"), "ground_alt": Color("24364a"), "accent": Color("64ff8c"), "road": Color("2a3236"),
    },
    "gashub": {
        "name": "MESQUITE GAS HUB", "subtitle": "Pipeline gas that sometimes costs nothing", "tag": "GH",
        "blurb": "Where the pipelines meet. When they are full, gas trades below zero: gas-fired mining at the cheapest power on the map.",
        "ground": Color("7a6644"), "ground_alt": Color("6e5a3c"), "accent": Color("ff9f4a"), "road": Color("4a4032"),
    },
    "landfill": {
        "name": "BLACKROCK LANDFILL", "subtitle": "Landfill methane and e-waste recycling", "tag": "LF",
        "blurb": "Methane from the landfill runs gensets instead of leaking. The recycler next door buys your old miners.",
        "ground": Color("4f5a3a"), "ground_alt": Color("455032"), "accent": Color("b8d86a"), "road": Color("3a3a30"),
    },
    "neonheights": {
        "name": "NEON HEIGHTS", "subtitle": "AI, cloud and chip design  •  10 partners", "tag": "NH",
        "blurb": "Neon Bay's tech district: ten AI, cloud and chip companies to partner with, and a talent center for semiconductor, network and security engineers.",
        "ground": Color("2a3a4a"), "ground_alt": Color("243344"), "accent": Color("b48cff"), "road": Color("262c33"),
    },
    "neoncore": {
        "name": "NEON BAY CORE", "subtitle": "Power trading, finance, heat  •  10 partners", "tag": "NC",
        "blurb": "Neon Bay's financial district: ten power-trading, pool-software, heat and security companies, and a talent center for finance people, leaders and electrical engineers.",
        "ground": Color("27384a"), "ground_alt": Color("213042"), "accent": Color("64ff8c"), "road": Color("262c33"),
    },
    "neonfoundry": {
        "name": "NEON FOUNDRY", "subtitle": "Cooling, power and refurbishing  •  10 partners", "tag": "NF",
        "blurb": "Neon Bay's hardware district: ten cooling, power-supply, transformer and refurbishing companies, and a talent center for mechanical and construction engineers and mining operators.",
        "ground": Color("3a3a40"), "ground_alt": Color("323238"), "accent": Color("ffb347"), "road": Color("2a2c30"),
    },
    "ironworks": {
        "name": "IRONWORKS JUNCTION", "subtitle": "Rail freight, vehicles, parts and service", "tag": "IW",
        "blurb": "The rail freight yard and motor row: buy trucks and cars, stock parts and send service crews out to your sites.",
        "ground": Color("3f4a4a"), "ground_alt": Color("374242"), "accent": Color("ffb347"), "road": Color("2a3236"),
    },
}

## West Frontier power markets. power = price multiplier on the site's MW,
## uptime = uptime change, capex = build cost multiplier.
const BIOMES: Array = [
    {"id": "wind", "name": "WIND PLAINS", "note": "Cheap wind-heavy grid. Heat waves and curtailment.",
        "power": 0.82, "uptime": -0.012, "capex": 1.00,
        "ground": Color("8a7b48"), "ground_alt": Color("7d6f40"), "detail": Color("a39257")},
    {"id": "hydro", "name": "RIVER VALLEY", "note": "Cheap stable hydro and cold water cooling. Scarce land.",
        "power": 0.70, "uptime": 0.010, "capex": 1.12,
        "ground": Color("3f6b45"), "ground_alt": Color("365e3c"), "detail": Color("4f8a8f")},
    {"id": "flare", "name": "OIL FIELDS", "note": "Stranded gas is nearly free power. Remote, generator upkeep.",
        "power": 0.55, "uptime": -0.022, "capex": 1.06,
        "ground": Color("5b4a35"), "ground_alt": Color("4f402e"), "detail": Color("2b2520")},
    {"id": "arctic", "name": "SNOW COUNTRY", "note": "Free cooling all year. Costly to build in, harder to staff.",
        "power": 0.90, "uptime": 0.014, "capex": 1.18,
        "ground": Color("c9d6dd"), "ground_alt": Color("b8c7cf"), "detail": Color("e9f1f4")},
]
## Who owns each Frontier claim before a company buys or leases it.
const FRONTIER_SELLERS: Array = ["Halvorsen Farm", "Cedar Falls Water District", "Redrock Petroleum", "Northreach Timber Co."]

## Every site a company can build on: the four Frontier claims, then the
## corner-region parcels (corner_catalog.gd).
static func site_count() -> int:
    return BIOMES.size() + Corner.PARCELS.size()

## One site's terms: name, note, power/uptime/capex, cap, land multiplier,
## seller, map region, plot rect and growth axes.
static func site_def(i: int) -> Dictionary:
    if i < BIOMES.size():
        var d: Dictionary = (BIOMES[clampi(i, 0, BIOMES.size() - 1)] as Dictionary).duplicate()
        d["region"] = WEST
        d["seller"] = String(FRONTIER_SELLERS[i])
        d["cap_mw"] = 10000.0
        d["land_mult"] = 1.0
        d["grid_mw"] = 10.0
        d["rect"] = frontier_plot(i)
        d["axes"] = frontier_axes(i)
        return d
    return (Corner.PARCELS[clampi(i - BIOMES.size(), 0, Corner.PARCELS.size() - 1)] as Dictionary).duplicate()

## Site indices on one map.
static func sites_in(region_id: String) -> Array:
    var out: Array = []
    for i in range(site_count()):
        if String(site_def(i)["region"]) == region_id:
            out.append(i)
    return out

## Road gates to neighbouring outer regions, besides each cross region's
## main exit to HQ City. pos = trigger point on the road, dir = off the map,
## style "gantry" = an overhead sign across a highway (where claims crowd the
## verges), sign = where the sign stands when the default spot is taken.
static func side_gates(region_id: String) -> Array:
    match region_id:
        WEST:
            # The highway also runs on west into Neon Bay; its sign stands
            # on the north verge in front of the wind claim.
            return [{"pos": Vector2(FRONTIER_SPLIT.x, 64.0), "to": NORTHWEST, "dir": Vector2.UP, "style": "gantry", "at": 214.0},
                {"pos": Vector2(FRONTIER_SPLIT.x, FRONTIER_SIZE.y - 60.0), "to": SOUTHWEST, "dir": Vector2.DOWN, "style": "gantry", "at": FRONTIER_SIZE.y - 150.0},
                {"pos": Vector2(60.0, FRONTIER_SPLIT.y), "to": "neoncore", "dir": Vector2.LEFT, "sign": Vector2(240.0, FRONTIER_SPLIT.y - 40.0)}]
        NORTH:
            return [{"pos": Vector2(60.0, RIDGE_WAY_Y + 32.0), "to": NORTHWEST, "dir": Vector2.LEFT},
                {"pos": Vector2(RIDGE_SIZE.x - 60.0, RIDGE_WAY_Y + 32.0), "to": NORTHEAST, "dir": Vector2.RIGHT}]
        SOUTH:
            return [{"pos": Vector2(60.0, GRID_CIVIC_Y + 32.0), "to": SOUTHWEST, "dir": Vector2.LEFT},
                {"pos": Vector2(GRID_SIZE.x - 60.0, GRID_CIVIC_Y + 32.0), "to": SOUTHEAST, "dir": Vector2.RIGHT}]
        EAST:
            # Both signs stand on the north verge, in front of the yard fences:
            # south of Port Road is the fenced terminal, south of Quay Road
            # the crane apron.
            return [{"pos": Vector2(PORT_SIZE.x - 60.0, PORT_ROAD_Y + 32.0), "to": NORTHEAST, "dir": Vector2.RIGHT, "sign": Vector2(2830.0, 628.0)},
                {"pos": Vector2(PORT_SIZE.x - 60.0, QUAY_ROAD_Y + 32.0), "to": SOUTHEAST, "dir": Vector2.RIGHT, "sign": Vector2(2830.0, 1140.0)}]
    if WESTLANDS.has(region_id):
        return West.gates(region_id)
    if METRO.has(region_id):
        return Metro.gates(region_id)
    var out: Array = Corner.gates(region_id)
    # The main street of Compute Park and Exchange Road in Sage Flats
    # run on west into Neon Bay.
    match region_id:
        NORTHWEST:
            out.append({"pos": Vector2(60.0, Corner.HUB_ROAD_Y + 32.0), "to": "neonheights", "dir": Vector2.LEFT})
        SOUTHWEST:
            out.append({"pos": Vector2(60.0, Corner.SAGE_ROAD_Y + 32.0), "to": "neonfoundry", "dir": Vector2.LEFT, "sign": Vector2(240.0, Corner.SAGE_ROAD_Y - 20.0)})
    return out

const MAP_SIZE := Vector2(2400.0, 1500.0)
## The Frontier is much bigger: four land claims around one crossroads, each
## large enough to hold a 10 GW campus drawn on HQ City's scale.
const FRONTIER_SIZE := Vector2(6000.0, 4200.0)
const FRONTIER_SPLIT := Vector2(3000.0, 2100.0)
## Verge between a claim and the main road (the site drive crosses it).
const FRONTIER_ROAD_GAP := 110.0
const FRONTIER_EDGE := 130.0

## Supply Port: a harbour district. Port Road runs in from HQ City past the
## supplier storefronts; Quay Road runs along the docks behind the scrap yard,
## the warehouse and the container terminal; then the rail line, the quay
## apron with its cranes, and the harbour.
const PORT_SIZE := Vector2(3000.0, 1800.0)
const PORT_ROAD_Y := 640.0
const QUAY_ROAD_Y := 1150.0
const PORT_LINK_X := 1040.0
const PORT_QUAY_Y := 1460.0
## A ship-to-shore crane works the ship bay this far to the left of it.
const PORT_CRANE_REACH := 156.0

## Grid & Government: Capitol Avenue comes down from HQ City to Main Street
## (the grid operator, the power contract desk, the permits office); the
## civic block below holds County Hall on its square between two side
## streets, with the substation west and the grid battery east; Civic Road
## runs along the solar farm and the power station, and a transmission line
## crosses the meadow along the bottom of the map.
const GRID_SIZE := Vector2(3000.0, 2200.0)
const GRID_LINE_Y := 2150.0
const GRID_MAIN_Y := 600.0
const GRID_CIVIC_Y := 1300.0
const GRID_AVENUE_X := 1468.0
const GRID_SIDE_X: Array = [1040.0, 1896.0]
const GRID_HALL_FOOT := Vector2(1500.0, 1090.0)

static func map_size(region_id: String) -> Vector2:
    if region_id == WEST:
        return FRONTIER_SIZE
    if region_id == EAST:
        return PORT_SIZE
    if region_id == SOUTH:
        return GRID_SIZE
    if region_id == NORTH:
        return RIDGE_SIZE
    if region_id == SOUTHWEST:
        return Corner.SAGE_SIZE
    if CORNERS.has(region_id):
        return Corner.HUB_SIZE
    if WESTLANDS.has(region_id):
        return West.SIZE
    if METRO.has(region_id):
        return Metro.SIZE
    return MAP_SIZE

## Land claim i (0 NW wind, 1 NE valley, 2 SW oil, 3 SE snow).
static func frontier_plot(i: int) -> Rect2:
    var col := i % 2
    var row := int(i / 2)
    var half := 32.0
    var x0 := FRONTIER_EDGE if col == 0 else FRONTIER_SPLIT.x + half + FRONTIER_ROAD_GAP
    var x1 := FRONTIER_SPLIT.x - half - FRONTIER_ROAD_GAP if col == 0 else FRONTIER_SIZE.x - FRONTIER_EDGE
    var y0 := FRONTIER_EDGE + 20.0 if row == 0 else FRONTIER_SPLIT.y + half + FRONTIER_ROAD_GAP
    var y1 := FRONTIER_SPLIT.y - half - FRONTIER_ROAD_GAP if row == 0 else FRONTIER_SIZE.y - FRONTIER_EDGE
    return Rect2(x0, y0, x1 - x0, y1 - y0)

## Growth direction of claim i: away from the crossroads (+1 east/south).
static func frontier_axes(i: int) -> Vector2:
    return Vector2(-1.0 if i % 2 == 0 else 1.0, -1.0 if int(i / 2) == 0 else 1.0)

## Quadrant i of the Frontier, road centre lines included.
static func frontier_quadrant(i: int) -> Rect2:
    var col := i % 2
    var row := int(i / 2)
    return Rect2(0.0 if col == 0 else FRONTIER_SPLIT.x, -200.0 if row == 0 else FRONTIER_SPLIT.y,
        FRONTIER_SPLIT.x if col == 0 else FRONTIER_SIZE.x - FRONTIER_SPLIT.x,
        FRONTIER_SPLIT.y + 200.0 if row == 0 else FRONTIER_SIZE.y - FRONTIER_SPLIT.y)

## Buildings per outer region. rect is in region-map pixels. action ids are
## resolved by region_map.gd against the live world.
## A building drawn from the HQ City facility sheet. foot = centre of its
## ground line, w = sprite width, walk = walkway length to the sidewalk.
## rect is the collision footprint (lower part of the sprite) that movement,
## interaction and the capture tools use.
static func _facility(entry: Dictionary, foot: Vector2, w: float, frame: int, sidewalk_y: float, variant: int = 0) -> Dictionary:
    entry["foot"] = foot
    entry["w"] = w
    entry["frame"] = frame
    entry["variant"] = variant
    var unit_y := w / 160.0
    entry["walk"] = maxf(0.0, sidewalk_y - (foot.y + unit_y * 3.0 + 4.0))
    entry["rect"] = Scenery.facility_collision(entry)
    return entry

const PARTNER_ACCENTS: Array = [Color("52e7ff"), Color("ffcf72"), Color("ff7a7a"), Color("bd8cff"), Color("ff9f6b"), Color("64ff8c"), Color("6fb3ff"), Color("f7d154"), Color("e58fb4")]

## Partner Ridge, north to south: Ridge Center's glass towers on Summit Road
## with partner offices either side; Silicon Campus and the Cooling Lab on
## Partner Way; Partner Park's offices, the food truck, the court and
## Lenders' Row on Park Drive; Ridge Park's lake, gazebo and woods, where
## Ridge Avenue runs down to HQ City.
const RIDGE_SIZE := Vector2(3000.0, 2100.0)
const RIDGE_AVENUE_X := 1468.0
const RIDGE_SUMMIT_Y := 600.0
const RIDGE_WAY_Y := 1080.0
const RIDGE_PARK_Y := 1560.0
## [partner idx, x, road y] for the nine partner offices.
const RIDGE_PARTNERS: Array = [[0, 230.0, 600.0], [1, 640.0, 600.0], [2, 2360.0, 600.0], [3, 2770.0, 600.0],
    [5, 160.0, 1560.0], [6, 620.0, 1560.0], [7, 1120.0, 1560.0], [4, 2400.0, 1560.0], [8, 2800.0, 1560.0]]
const RIDGE_SILICON := Rect2(700.0, 712.0, 680.0, 328.0)
const RIDGE_LAB := Rect2(1620.0, 712.0, 680.0, 328.0)
## Facility widths HQ City draws (WorldScaleRules footprint x 0.92).
const HQ_PARTNER_W := 228.0
const HQ_SERVICE_W := 243.0
const HQ_MAIN_W := 280.0

static func buildings(region_id: String) -> Array:
    match region_id:
        NORTH:
            var out: Array = []
            for spec: Array in RIDGE_PARTNERS:
                var i := int(spec[0])
                var road_y := float(spec[2])
                # The frame HQ City gives this partner (FacilitySheet.frame_for),
                # at HQ City's width, so the office looks the same downtown.
                var frame := FacilitySheet.FRAME_SEMICONDUCTOR_FAB
                if i % 3 == 1:
                    frame = FacilitySheet.FRAME_AI_LAB
                elif i % 3 == 2:
                    frame = FacilitySheet.FRAME_PARTNER_OFFICE
                out.append(_facility({"id": "partner_%d" % i, "kind": "partner", "partner_idx": i,
                    "accent": PARTNER_ACCENTS[i], "color": Color("4d6d8a")},
                    Vector2(float(spec[1]), road_y - 48.0), HQ_PARTNER_W, frame, road_y - Scenery.WALK_W))
            var way_foot := RIDGE_WAY_Y - 48.0
            out.append(_facility({"id": "chips", "kind": "chips", "name": "SILICON CAMPUS", "accent": Color("8fd3ff"), "color": Color("4b5f80")},
                Vector2(220.0, way_foot), HQ_MAIN_W, FacilitySheet.FRAME_SEMICONDUCTOR_FAB, RIDGE_WAY_Y - Scenery.WALK_W))
            out.append(_facility({"id": "rnd", "kind": "cooling_rnd", "name": "COOLING LAB", "accent": Color("52e7ff"), "color": Color("3f6070")},
                Vector2(2800.0, way_foot), HQ_MAIN_W, FacilitySheet.FRAME_RIVAL_HQ, RIDGE_WAY_Y - Scenery.WALK_W, 2))
            out.append(_facility({"id": "lender", "kind": "lender", "name": "LENDERS' ROW", "accent": Color("ffcf72"), "color": Color("5a6b7a")},
                Vector2(1980.0, RIDGE_PARK_Y - 48.0), HQ_SERVICE_W, FacilitySheet.FRAME_BANK, RIDGE_PARK_Y - Scenery.WALK_W))
            return out
        EAST:
            # Storefronts on Port Road, the scrap office and the dock office on
            # Quay Road, all at HQ City's facility widths.
            var row1 := PORT_ROAD_Y - 48.0
            var row2 := QUAY_ROAD_Y - 48.0
            var walk1 := PORT_ROAD_Y - Scenery.WALK_W
            var walk2 := QUAY_ROAD_Y - Scenery.WALK_W
            return [
                _facility({"id": "asic", "kind": "asic_market", "name": "ASIC MARKET", "accent": Color("52e7ff"), "color": Color("335566")},
                    Vector2(450.0, row1), HQ_SERVICE_W, FacilitySheet.FRAME_MACHINE_MARKET, walk1),
                _facility({"id": "used", "kind": "used_auction", "name": "USED MINER AUCTION", "accent": Color("ffcf72"), "color": Color("55513a")},
                    Vector2(930.0, row1), HQ_SERVICE_W, FacilitySheet.FRAME_LAND_OFFICE, walk1),
                _facility({"id": "cooling", "kind": "cooling_dealer", "name": "IMMERSION & COOLING", "accent": Color("6fd3ff"), "color": Color("2f5a6a")},
                    Vector2(1310.0, row1), HQ_SERVICE_W, FacilitySheet.FRAME_AI_LAB, walk1),
                _facility({"id": "transformer", "kind": "transformer_yard", "name": "TRANSFORMER YARD", "accent": Color("f7d154"), "color": Color("4a5a3a")},
                    Vector2(1920.0, row1), HQ_SERVICE_W, FacilitySheet.FRAME_POWER_UTILITY, walk1),
                _facility({"id": "scrap", "kind": "scrap", "name": "SCRAP & RECYCLER", "accent": Color("ff9f6b"), "color": Color("5a4a40")},
                    Vector2(230.0, row2), HQ_PARTNER_W, FacilitySheet.FRAME_PARTNER_OFFICE, walk2),
                _facility({"id": "dock", "kind": "dock", "name": "CONTAINER DOCK", "accent": Color("52e7ff"), "color": Color("3a4a55")},
                    Vector2(1730.0, row2), HQ_MAIN_W, FacilitySheet.FRAME_COMMAND_CENTER, walk2),
            ]
        SOUTH:
            # Three offices on Main Street at HQ City's widths, and County
            # Hall, drawn by grid_scenery.gd, at the head of its square.
            var row := GRID_MAIN_Y - 48.0
            var walk := GRID_MAIN_Y - Scenery.WALK_W
            return [
                _facility({"id": "iso", "kind": "grid_operator", "name": "GRID OPERATOR", "accent": Color("ff9f6b"), "color": Color("5a4a2a")},
                    Vector2(560.0, row), HQ_MAIN_W, FacilitySheet.FRAME_POWER_UTILITY, walk),
                _facility({"id": "ppa", "kind": "contract_desk", "name": "POWER CONTRACT DESK", "accent": Color("f7d154"), "color": Color("4a4a30")},
                    Vector2(2000.0, row), HQ_MAIN_W, FacilitySheet.FRAME_RIVAL_HQ, walk, 1),
                _facility({"id": "permits", "kind": "permits", "name": "PERMITS OFFICE", "accent": Color("8fd3ff"), "color": Color("504530")},
                    Vector2(2500.0, row), HQ_SERVICE_W, FacilitySheet.FRAME_BANK, walk),
                _facility({"id": "county", "kind": "county", "name": "COUNTY HALL", "accent": Color("ffcf72"), "color": Color("5a3f2f"),
                    "custom": "county_hall", "custom_h": 400.0, "pennant": false},
                    GRID_HALL_FOOT, 480.0, FacilitySheet.FRAME_BANK, GRID_HALL_FOOT.y),
            ]
        WEST:
            return site_buildings(WEST)
    if CORNERS.has(region_id):
        return site_buildings(region_id) + Corner.buildings(region_id)
    if WESTLANDS.has(region_id):
        return site_buildings(region_id) + West.buildings(region_id)
    if METRO.has(region_id):
        return site_buildings(region_id) + Metro.buildings(region_id)
    return []

## Claims and parcels on a map, then the third-party facilities there.
static func site_buildings(region_id: String) -> Array:
    var out: Array = []
    for i in sites_in(region_id):
        var d := site_def(i)
        out.append({"id": "site_%d" % i, "kind": "site", "site_idx": i, "rect": d["rect"], "color": Color(d["detail"])})
    for fi in Corner.facilities_in(region_id):
        var f: Dictionary = Corner.FACILITIES[fi]
        out.append({"id": "facility_%s" % String(f["id"]), "kind": "facility", "facility_idx": fi, "rect": f["rect"], "color": Color("8d8e86")})
    return out

## Ground, streets and set dressing per region (see region_scenery.gd).
## roads: asphalt rects (sidewalks are added on both long sides).
## forest: dense tree zones; scatter: chance of a tree on open lawn tiles.
## props: fountains, flags, benches and planters; people: standing cast.
static func layout(region_id: String) -> Dictionary:
    match region_id:
        NORTH:
            return _ridge_layout()
        SOUTH:
            return _grid_layout()
        EAST:
            return _port_layout()
        WEST:
            return _frontier_layout()
    if is_hub(region_id):
        # Scenery on a parcel or facility plot clears as its compound grows:
        # plot_sites maps each plot to its site_plans index (facilities follow
        # the sites).
        var lay: Dictionary = Corner.layout(region_id) if CORNERS.has(region_id) else (Metro.layout(region_id) if METRO.has(region_id) else West.layout(region_id))
        var plots: Array = []
        var ids: Array = []
        for i in sites_in(region_id):
            plots.append(site_def(i)["rect"])
            ids.append(i)
        var fac: Array = Corner.facilities_in(region_id)
        for k in range(fac.size()):
            plots.append(Corner.FACILITIES[fac[k]]["rect"])
            ids.append(site_count() + k)
        lay["plots"] = plots
        lay["plot_sites"] = ids
        return lay
    return {}

## The Frontier: two rural highways crossing, four biomes with their own
## ground, trees and landmarks. A river runs along the top under the
## highway bridge, dammed above the valley's hydro powerhouse; the Wind
## Plains carry a wind farm and a working farm, the Oil Fields their lease
## roads, pumpjacks, flares, a drilling rig and tank battery, and Snow
## Country a frozen lake with ice-fishing shacks. Poles, a flashing signal
## and road signs line the highways, and trucks and tankers drive them.
## Anything standing inside a claim is cleared as that site's fenced
## compound grows over it.
static func _frontier_layout() -> Dictionary:
    var zones: Array = []
    var scatter_zones: Array = []
    var kinds: Array = [[3, 3, 4, 0, 3], [0, 2, 0, 1, 3, 2], [4, 3, 4, 3], [1, 1, 1, 4, 1, 3]]
    var density: Array = [0.035, 0.09, 0.03, 0.1]
    for i in range(BIOMES.size()):
        var q := frontier_quadrant(i)
        zones.append({"rect": q, "color": BIOMES[i]["ground"]})
        scatter_zones.append({"rect": q, "kinds": kinds[i], "density": density[i]})
    var road_y := FRONTIER_SPLIT.y
    var decor: Array = []
    var people: Array = []
    var keep: Array = []
    var trails: Array = []
    var fields: Array = []
    var gravel: Array = []

    # The river along the top, in 48 px bands that wander a little.
    var river: Array = []
    var river_deep: Array = []
    var rx := 0.0
    while rx < FRONTIER_SIZE.x:
        var span := _frontier_river(rx + 24.0)
        river.append(Rect2(rx, span.x, 48.0, span.y - span.x))
        river_deep.append(Rect2(rx, span.x + 16.0, 48.0, span.y - span.x - 32.0))
        rx += 48.0
    # The highway bridge, and the dam above the valley's powerhouse.
    var bridge := Rect2(FRONTIER_SPLIT.x - 44.0, 4.0, 88.0, 156.0)
    decor.append({"kind": "bridge", "pos": Vector2(FRONTIER_SPLIT.x, bridge.end.y), "rect": bridge})
    var dam_x := 4380.0
    var dam_span := _frontier_river(dam_x + 22.0)
    decor.append({"kind": "dam", "pos": Vector2(dam_x + 22.0, dam_span.y + 12.0), "rect": Rect2(dam_x, dam_span.x - 14.0, 44.0, dam_span.y - dam_span.x + 26.0)})

    # Wind Plains: a working farm by the highway, fields, and the wind farm
    # on the higher ground behind.
    fields.append({"rect": Rect2(180.0, 940.0, 980.0, 250.0), "kind": "plowed"})
    fields.append({"rect": Rect2(1320.0, 1180.0, 860.0, 360.0), "kind": "wheat"})
    fields.append({"rect": Rect2(1320.0, 1600.0, 860.0, 300.0), "kind": "mown"})
    fields.append({"rect": Rect2(1240.0, 540.0, 900.0, 200.0), "kind": "wheat"})
    trails.append({"rect": Rect2(400.0, 1580.0, 860.0, 110.0), "kind": "dirt"})
    trails.append({"rect": Rect2(760.0, 1690.0, 44.0, road_y - 32.0 - 1690.0), "kind": "dirt"})
    decor.append({"kind": "farmhouse", "pos": Vector2(520.0, 1584.0), "w": 210.0})
    decor.append({"kind": "barn", "pos": Vector2(890.0, 1580.0), "w": 260.0, "name": "HALVORSEN FARM"})
    decor.append({"kind": "silo", "pos": Vector2(1090.0, 1578.0), "w": 64.0, "h": 230.0})
    decor.append({"kind": "silo", "pos": Vector2(1166.0, 1576.0), "w": 54.0, "h": 190.0, "color": Color("b9b3a4"), "dome": Color("c9a23a")})
    decor.append({"kind": "tractor", "pos": Vector2(1080.0, 1664.0), "color": Color("3d7a3a")})
    var pasture := Rect2(180.0, 1730.0, 520.0, 200.0)
    decor.append({"kind": "rail_fence", "pos": pasture.position, "len": pasture.size.x})
    decor.append({"kind": "rail_fence", "pos": Vector2(pasture.position.x, pasture.end.y), "len": pasture.size.x})
    decor.append({"kind": "rail_fence", "pos": Vector2(pasture.position.x, pasture.end.y - 4.0), "v_len": pasture.size.y - 8.0})
    decor.append({"kind": "rail_fence", "pos": Vector2(pasture.end.x, pasture.end.y - 4.0), "v_len": pasture.size.y - 8.0})
    decor.append({"kind": "windpump", "pos": Vector2(250.0, 1830.0), "h": 210.0})
    for c in [[Vector2(430.0, 1812.0), false, 0], [Vector2(560.0, 1892.0), true, 1], [Vector2(400.0, 1906.0), false, 3], [Vector2(620.0, 1800.0), true, 2]]:
        decor.append({"kind": "cow", "pos": c[0], "flip": c[1], "sd": c[2]})
    decor.append({"kind": "hay", "pos": Vector2(1420.0, 1720.0), "n": 3})
    decor.append({"kind": "hay", "pos": Vector2(1720.0, 1840.0), "n": 2})
    decor.append({"kind": "hay", "pos": Vector2(1980.0, 1700.0), "n": 3})
    decor.append({"kind": "combine", "pos": Vector2(1420.0, 1440.0), "span": 640.0})
    people.append({"pos": Vector2(930.0, 1650.0), "facing": "down"})
    for fd in fields:
        keep.append((fd["rect"] as Rect2).grow(10.0))
    keep.append(Rect2(380.0, 1300.0, 900.0, 400.0))
    keep.append(Rect2(1300.0, 1160.0, 900.0, 760.0))
    for gx in range(6):
        for gy in range(4):
            var h := Scenery._hash(gx, gy, 211)
            var p := Vector2(270.0 + float(gx) * 470.0 + float(h % 90) - 45.0, 340.0 + float(gy) * 480.0 + float((h / 90) % 80) - 40.0).round()
            if Rect2(130.0, 880.0, 2150.0, 1100.0).has_point(p) or Rect2(1180.0, 480.0, 1020.0, 330.0).has_point(p):
                continue
            decor.append({"kind": "turbine", "pos": p, "phase": float(h % 628) / 100.0})

    # River Valley: the dam's powerhouse, woods, cabins, and life on the river.
    var dam_bottom := dam_span.y
    decor.append({"kind": "powerhouse", "pos": Vector2(4470.0, 440.0), "w": 300.0, "name": "CEDAR FALLS HYDRO",
        "intake": Vector2(dam_x - 12.0, dam_bottom + 4.0)})
    trails.append({"rect": Rect2(4450.0, 446.0, 40.0, road_y - 32.0 - 446.0), "kind": "dirt"})
    trails.append({"rect": Rect2(3820.0, 1000.0, 630.0, 36.0), "kind": "dirt"})
    decor.append({"kind": "cabin", "pos": Vector2(3840.0, 994.0), "w": 190.0, "sd": 2})
    decor.append({"kind": "cabin", "pos": Vector2(5420.0, 640.0), "w": 200.0, "sd": 5})
    var canoe_x := 3720.0
    var canoe_span := _frontier_river(canoe_x)
    decor.append({"kind": "canoe", "pos": Vector2(canoe_x, roundf((canoe_span.x + canoe_span.y) * 0.5) + 10.0), "sd": 1})
    var duck_x := 5200.0
    var duck_span := _frontier_river(duck_x)
    decor.append({"kind": "ducks", "pos": Vector2(duck_x, roundf((duck_span.x + duck_span.y) * 0.5)), "n": 5, "sd": 3})
    for k in range(10):
        var bx := 3260.0 + float(k) * 260.0 + float(Scenery._hash(k, 2, 241) % 80)
        if absf(bx - dam_x) < 160.0:
            continue
        decor.append({"kind": "reeds", "pos": Vector2(bx, _frontier_river(bx).y + 6.0).round(), "sd": k})
    for k in range(6):
        var bx := 300.0 + float(k) * 420.0 + float(Scenery._hash(k, 4, 241) % 120)
        decor.append({"kind": "reeds", "pos": Vector2(bx, _frontier_river(bx).y + 6.0).round(), "sd": k + 20})
    for dd in [[Vector2(4260.0, 760.0), false, 0], [Vector2(4350.0, 800.0), true, 1], [Vector2(5640.0, 1080.0), true, 3]]:
        decor.append({"kind": "deer", "pos": dd[0], "flip": dd[1], "sd": dd[2]})
    people.append({"pos": Vector2(3600.0, 206.0), "facing": "up"})
    var forest_zones: Array = [
        {"rect": Rect2(3180.0, 190.0, 900.0, 520.0), "kinds": [0, 2, 0, 1, 2], "density": 0.45},
        {"rect": Rect2(4980.0, 860.0, 880.0, 1080.0), "kinds": [0, 2, 1, 0, 1], "density": 0.45},
        {"rect": Rect2(5080.0, 190.0, 780.0, 300.0), "kinds": [1, 0, 1, 2], "density": 0.4},
        {"rect": Rect2(3180.0, 3360.0, 760.0, 690.0), "kinds": [1, 1, 1, 1, 4], "density": 0.5},
        {"rect": Rect2(5260.0, 2300.0, 440.0, 420.0), "kinds": [1, 1, 1, 4], "density": 0.45},
        {"rect": Rect2(5050.0, 3560.0, 300.0, 480.0), "kinds": [1, 1, 1, 4], "density": 0.45},
    ]
    keep.append(Rect2(3560.0, 760.0, 920.0, 300.0))

    # Oil Fields: lease roads between the pumpjacks, a tank battery with a
    # tanker loading, and a drilling rig on its pad.
    var lease: Array = [Rect2(1180.0, road_y + 32.0, 44.0, 1820.0), Rect2(220.0, 2600.0, 2560.0, 40.0), Rect2(220.0, 3330.0, 2560.0, 40.0)]
    for r in lease:
        trails.append({"rect": r, "kind": "dirt"})
    var rig_pad := Rect2(1450.0, 3236.0, 500.0, 94.0)
    gravel.append(rig_pad)
    decor.append({"kind": "derrick", "pos": Vector2(1700.0, 3318.0), "h": 380.0, "name": "RIG 7"})
    decor.append({"kind": "oil_tanks", "pos": Vector2(640.0, 2590.0), "n": 4})
    decor.append({"kind": "tanker", "pos": Vector2(980.0, 2634.0), "right": false, "cab": Color("c8402e")})
    people.append({"pos": Vector2(1110.0, 2668.0), "facing": "left"})
    people.append({"pos": Vector2(1560.0, 3392.0), "facing": "up"})
    var oil_keep: Array = [Rect2(360.0, 2400.0, 560.0, 260.0), Rect2(1440.0, 2820.0, 520.0, 560.0), Rect2(860.0, 2580.0, 260.0, 80.0)]
    for r in lease:
        oil_keep.append((r as Rect2).grow(20.0))
    var oil := frontier_quadrant(2)
    for gx in range(7):
        for gy in range(5):
            var h := Scenery._hash(gx, gy, 223)
            if h % 5 == 0:
                continue
            var p := Vector2(oil.position.x + 230.0 + float(gx) * 400.0 + float(h % 120) - 60.0, road_y + 340.0 + float(gy) * 370.0 + float((h / 120) % 90) - 45.0).round()
            var ground := Rect2(p - Vector2(90.0, 60.0), Vector2(180.0, 80.0))
            var hit := false
            for r in oil_keep:
                if (r as Rect2).intersects(ground):
                    hit = true
                    break
            if not hit:
                decor.append({"kind": "flare" if h % 6 == 0 else "pumpjack", "pos": p, "facing": 2 + h % 2, "phase": float(h % 628) / 100.0})
    for r in oil_keep:
        keep.append(r)

    # Snow Country: a frozen lake with ice-fishing shacks and snowmobiles,
    # log cabins, the weather station, and pine woods.
    var lake_c := Vector2(4600.0, 3250.0)
    var ice := _lake_bands(lake_c, 560.0, 240.0, 0.0)
    trails.append({"rect": Rect2(4560.0, road_y + 32.0, 48.0, lake_c.y - 230.0 - road_y - 32.0), "kind": "snow"})
    for hut in [[Vector2(4420.0, 3180.0), Color("c8402e"), 1], [Vector2(4660.0, 3310.0), Color("2f6f9a"), 2], [Vector2(4900.0, 3170.0), Color("3d7a4a"), 3], [Vector2(4990.0, 3380.0), Color("e0782a"), 4]]:
        decor.append({"kind": "ice_hut", "pos": hut[0], "color": hut[1], "sd": hut[2]})
    decor.append({"kind": "snowmobile", "pos": Vector2(4520.0, 3270.0), "color": Color("e0b12a")})
    decor.append({"kind": "snowmobile", "pos": Vector2(4800.0, 3236.0), "color": Color("c8402e"), "flip": true})
    people.append({"pos": Vector2(4740.0, 3330.0), "facing": "down"})
    decor.append({"kind": "cabin", "pos": Vector2(3820.0, 2800.0), "w": 190.0, "snowy": true, "sd": 7})
    decor.append({"kind": "cabin", "pos": Vector2(5440.0, 2960.0), "w": 180.0, "snowy": true, "sd": 9})
    decor.append({"kind": "radar", "pos": Vector2(5560.0, 3840.0)})
    for dd in [[Vector2(4080.0, 2660.0), false, 3], [Vector2(4170.0, 2700.0), true, 4]]:
        decor.append({"kind": "deer", "pos": dd[0], "flip": dd[1], "sd": dd[2]})
    var lake_box := Rect2(lake_c - Vector2(600.0, 270.0), Vector2(1200.0, 540.0))
    keep.append(lake_box)
    var snow := frontier_quadrant(3)
    for k in range(46):
        var h := Scenery._hash(k, 3, 229)
        var p := Vector2(snow.position.x + 80.0 + float(h % int(snow.size.x - 160.0)), snow.position.y + 80.0 + float((h / 3001) % int(snow.size.y - 160.0))).round()
        if lake_box.grow(40.0).has_point(p) or Rect2(4540.0, road_y, 90.0, 1000.0).has_point(p):
            continue
        decor.append({"kind": "drift", "pos": p, "size": 40.0 + float(h % 70)})

    # The highways: a pole line along each, the flashing signal over the
    # crossroads, a fingerpost, speed limits, mile markers and the county
    # sign that greets you coming in from HQ City.
    var lanes_x: Array = [782.0, 4470.0]
    var ew_bases: Array = []
    var px := 120.0
    while px < 5400.0:
        var x := px
        for lx in lanes_x:
            if absf(x - float(lx)) < 60.0:
                x = float(lx) + 70.0
        if absf(x - FRONTIER_SPLIT.x) > 560.0:
            ew_bases.append(Vector2(x, road_y - 84.0))
        px += 300.0
    var west_line: Array = []
    var east_line: Array = []
    for b in ew_bases:
        if (b as Vector2).x < FRONTIER_SPLIT.x:
            west_line.append(b)
        else:
            east_line.append(b)
    var ns_north: Array = []
    var ns_south: Array = []
    # The N-S lines stop short of the gantry signs at the map edges.
    var py := 410.0
    while py < 1900.0:
        ns_north.append(Vector2(FRONTIER_SPLIT.x + 80.0, py))
        py += 300.0
    py = road_y + 340.0
    while py < FRONTIER_SIZE.y - 300.0:
        ns_south.append(Vector2(FRONTIER_SPLIT.x + 80.0, py))
        py += 300.0
    var pole_lines: Array = [{"bases": west_line, "dir": "ew"}, {"bases": east_line, "dir": "ew"},
        {"bases": ns_north, "dir": "ns"}, {"bases": ns_south, "dir": "ns"}]
    for pl in pole_lines:
        for b in pl["bases"]:
            var near_lane := false
            for lx in lanes_x:
                if absf((b as Vector2).x - float(lx)) < 160.0 and String(pl["dir"]) == "ew":
                    near_lane = true
            decor.append({"kind": "power_pole", "pos": b, "dir": pl["dir"], "transformer": near_lane})
    var sig_a := Vector2(FRONTIER_SPLIT.x - 70.0, road_y - 58.0)
    var sig_b := Vector2(FRONTIER_SPLIT.x + 70.0, road_y + 60.0)
    decor.append({"kind": "signal_pole", "pos": sig_a})
    decor.append({"kind": "signal_pole", "pos": sig_b})
    decor.append({"kind": "fingerpost", "pos": Vector2(FRONTIER_SPLIT.x + 92.0, road_y - 60.0), "arms": [
        ["WIND PLAINS", -1, Color("8a6a20")], ["RIVER VALLEY", 1, Color("2f6f4a")],
        ["OIL FIELDS", -1, Color("6e4a2a")], ["SNOW COUNTRY", 1, Color("3a6a8a")]]})
    # Signs stand on the north verge, between the poles, so they rise over
    # open land rather than over the traffic.
    decor.append({"kind": "road_sign", "pos": Vector2(3870.0, road_y - 62.0), "style": "speed", "name": "55"})
    decor.append({"kind": "road_sign", "pos": Vector2(2400.0, road_y - 62.0), "style": "speed", "name": "55"})
    for mm in [[1170.0, "11"], [2170.0, "12"], [4170.0, "14"], [5070.0, "15"]]:
        decor.append({"kind": "road_sign", "pos": Vector2(float(mm[0]), road_y - 58.0), "style": "mile", "name": mm[1]})
    decor.append({"kind": "road_sign", "pos": Vector2(5580.0, road_y - 62.0), "style": "enter", "w": 260.0,
        "name": "FRONTIER COUNTY", "line": "Wind  •  Hydro  •  Gas  •  Cold"})

    var plots: Array = []
    for i in range(BIOMES.size()):
        plots.append(frontier_plot(i))
    for t in trails:
        keep.append((t["rect"] as Rect2).grow(10.0))
    keep.append(rig_pad.grow(10.0))
    return {"seed": 53, "grass": Color(BIOMES[0]["ground"]), "grass_zones": zones, "flowers": [Color("f2f0e6"), Color("e8c34f"), Color("8f9bdc")], "rural": true,
        "roads": [{"rect": Rect2(0.0, road_y - 32.0, FRONTIER_SIZE.x, Scenery.ROAD_W), "dir": "h"},
            {"rect": Rect2(FRONTIER_SPLIT.x - 32.0, -200.0, Scenery.ROAD_W, FRONTIER_SIZE.y + 200.0), "dir": "v"}],
        "water": river, "water_flow": Vector2(-26.0, 0.0), "water_deep": river_deep, "water_avoid": [Rect2(0.0, 0.0, FRONTIER_SIZE.x, 150.0)],
        "bridges": [bridge], "fields": fields, "ice": ice, "trails": trails, "gravel": gravel,
        "scatter_zones": scatter_zones, "scatter": 0.0, "forest_zones": forest_zones, "keep_clear": keep,
        "decor": decor, "people": people, "plots": plots, "pole_lines": pole_lines, "span_signal": [sig_a, sig_b],
        "traffic": [{"y": road_y - 2.0, "dir": -1.0, "count": 3, "speed": 120.0, "kinds": ["truck", "car", "tanker"]},
            {"y": road_y + 28.0, "dir": 1.0, "count": 3, "speed": 110.0, "kinds": ["tanker", "van", "truck"]}],
        "lamps": false, "walkers": 0}

## The river's [top, bottom] at x: a gentle meander along the map's top.
static func _frontier_river(x: float) -> Vector2:
    var top := roundf(34.0 + sin(x * 0.0021) * 9.0 + sin(x * 0.0057 + 1.3) * 5.0)
    var bottom := roundf(124.0 + sin(x * 0.0017 + 2.1) * 9.0 + sin(x * 0.0049) * 5.0)
    return Vector2(top, bottom)

## Chain-link fence round three or four sides of r, with a gate gap
## [gate_a, gate_b] in the bottom side (the side facing the road).
static func _fence_box(out: Array, r: Rect2, gate_a: float, gate_b: float, top: bool = true) -> void:
    if top:
        out.append({"a": r.position, "b": Vector2(r.end.x, r.position.y)})
    out.append({"a": r.position, "b": Vector2(r.position.x, r.end.y)})
    out.append({"a": Vector2(r.end.x, r.position.y), "b": r.end})
    if gate_a > r.position.x:
        out.append({"a": Vector2(r.position.x, r.end.y), "b": Vector2(minf(gate_a, r.end.x), r.end.y)})
    if gate_b < r.end.x:
        out.append({"a": Vector2(gate_b, r.end.y), "b": r.end})

## The Supply Port, north to south: a wooded hill and the tank farm; the
## storefronts, the cooling dealer's demo lot and the fenced transformer yard
## on Port Road; the scrap yard, the warehouse and its truck court, the dock
## office and the container terminal on Quay Road; the rail line, the crane
## apron and the waterfront promenade with its pier; the harbour, a moored
## container ship, a tug and the lighthouse on the breakwater.
static func _port_layout() -> Dictionary:
    var w := PORT_SIZE.x
    var road_y := PORT_ROAD_Y
    var quay_road := QUAY_ROAD_Y
    var edge := PORT_QUAY_Y
    var scrap_yard := Rect2(380.0, 760.0, 620.0, 340.0)
    var court := Rect2(1124.0, 940.0, 410.0, 196.0)
    var terminal := Rect2(1900.0, 740.0, 1080.0, 390.0)
    var tx_yard := Rect2(2080.0, 300.0, 880.0, 300.0)
    var tank_farm := Rect2(2080.0, 90.0, 880.0, 180.0)
    var demo_lot := Rect2(1450.0, 430.0, 320.0, 170.0)
    var rail := Rect2(1120.0, 1234.0, w - 1120.0, 30.0)
    var apron := Rect2(1120.0, 1268.0, w - 1120.0, edge - 14.0 - 1268.0)
    var pier := Rect2(640.0, edge - 14.0, 70.0, 170.0)
    var fences: Array = []
    _fence_box(fences, scrap_yard, 920.0, 990.0)
    _fence_box(fences, terminal, 1940.0, 2120.0)
    _fence_box(fences, tx_yard, 2100.0, 2200.0)
    _fence_box(fences, tank_farm, tank_farm.end.x, tank_farm.end.x, false)
    fences.append({"a": Vector2(apron.position.x, apron.position.y + 2.0), "b": Vector2(w - 4.0, apron.position.y + 2.0)})
    fences.append({"a": Vector2(apron.position.x, apron.position.y + 2.0), "b": Vector2(apron.position.x, edge - 14.0)})
    var paint: Array = []
    for y: float in [1404.0, 1436.0]:
        paint.append({"rect": Rect2(apron.position.x, y, apron.size.x, 3.0), "color": Color("4a4f52")})
    paint.append({"rect": Rect2(apron.position.x, apron.position.y + 22.0, apron.size.x, 2.0), "color": Color("e2b43c")})
    for x: float in [1160.0, 1234.0, 1308.0, 1382.0, 1456.0]:
        paint.append({"rect": Rect2(x, court.position.y + 12.0, 2.0, 150.0), "color": Color("e4e7e2")})
    var lx := terminal.position.x + 40.0
    while lx < terminal.end.x - 30.0:
        paint.append({"rect": Rect2(lx, 1099.0, 20.0, 3.0), "color": Color("e2b43c")})
        lx += 40.0
    var decor: Array = []
    # Tank farm and transformer sales yard.
    for k in range(4):
        decor.append({"kind": "tank", "pos": Vector2(2180.0 + float(k) * 200.0, 262.0), "idx": k, "w": 150.0})
    for spec: Array in [[2200.0, 2], [2400.0, 2], [2590.0, 1], [2760.0, 1], [2890.0, 1]]:
        decor.append({"kind": "transformer", "pos": Vector2(float(spec[0]), 440.0), "level": int(spec[1])})
    for spec: Array in [[2270.0, "kva", 0], [2350.0, "kva", 1], [2450.0, "transformer", 0], [2540.0, "transformer", 0], [2630.0, "kva", 0], [2740.0, "transformer", 1], [2870.0, "transformer", 0]]:
        decor.append({"kind": String(spec[1]), "pos": Vector2(float(spec[0]), 560.0), "level": int(spec[2]), "idx": int(spec[2])})
    decor.append({"kind": "yard_crane", "pos": Vector2(2440.0, 586.0), "span": 520.0, "h": 250.0})
    decor.append({"kind": "laydown", "pos": Vector2(2150.0, 400.0), "variant": "drums"})
    # Cooling dealer's demo lot.
    decor.append({"kind": "immersion", "pos": Vector2(1510.0, 520.0), "sd": 1})
    decor.append({"kind": "immersion", "pos": Vector2(1660.0, 520.0), "sd": 2})
    decor.append({"kind": "cooler", "pos": Vector2(1482.0, 596.0), "idx": 0, "w": 58.0})
    decor.append({"kind": "cooler", "pos": Vector2(1546.0, 596.0), "idx": 1, "w": 58.0})
    decor.append({"kind": "cooler", "pos": Vector2(1676.0, 596.0), "idx": 3, "w": 104.0})
    # Scrap yard.
    decor.append({"kind": "scrap", "pos": Vector2(520.0, 880.0), "w": 230.0, "h": 110.0, "sd": 3})
    decor.append({"kind": "scrap", "pos": Vector2(830.0, 862.0), "w": 200.0, "h": 96.0, "sd": 5})
    decor.append({"kind": "grapple", "pos": Vector2(660.0, 990.0), "phase": 0.0})
    decor.append({"kind": "bin", "pos": Vector2(450.0, 1070.0), "color": Color("3d7a4a"), "sd": 1})
    decor.append({"kind": "bin", "pos": Vector2(580.0, 1072.0), "color": Color("2a5d8f"), "sd": 2})
    decor.append({"kind": "baler", "pos": Vector2(770.0, 1068.0)})
    decor.append({"kind": "bales", "pos": Vector2(930.0, 960.0), "sd": 4})
    # Warehouse, its truck court and two rigs on the docks.
    decor.append({"kind": "warehouse", "pos": Vector2(1330.0, 940.0), "w": 380.0, "wall": 104.0, "roof": 96.0, "name": "PIER 9 FREIGHT", "accent": Color("ff7a1a"), "sd": 4})
    decor.append({"kind": "semi", "pos": Vector2(1197.0, 1112.0), "color": Color("c8402e"), "len": 128.0})
    decor.append({"kind": "semi", "pos": Vector2(1345.0, 1112.0), "color": Color("2a5d8f"), "len": 128.0})
    decor.append({"kind": "laydown", "pos": Vector2(1478.0, 1096.0), "variant": "pallets"})
    # Container terminal: two rows of blocks, light masts, the gatehouse.
    for spec: Array in [[2130.0, 862.0, 3, 2, 11], [2560.0, 862.0, 3, 2, 12], [2880.0, 862.0, 1, 2, 13],
            [2130.0, 1062.0, 3, 3, 21], [2560.0, 1062.0, 3, 3, 22], [2880.0, 1062.0, 1, 3, 23]]:
        decor.append({"kind": "stack", "pos": Vector2(float(spec[0]), float(spec[1])), "cols": int(spec[2]), "tiers": int(spec[3]), "sd": int(spec[4])})
    decor.append({"kind": "mast", "pos": Vector2(2345.0, 872.0)})
    decor.append({"kind": "mast", "pos": Vector2(2770.0, 1074.0)})
    decor.append({"kind": "truck", "pos": Vector2(2600.0, 1116.0), "right": false, "cab": Color("e6e6e0"), "box": Color("b23a2e")})
    decor.append({"kind": "booth", "pos": Vector2(2096.0, 1126.0), "arm": -150.0})
    # Rail, crane apron, ship and harbour. The cranes stand east of the dock
    # office so their booms never cross its door. Each works the ship bay
    # PORT_CRANE_REACH to its left (bays every 126 px from 310 px past the
    # stern) and stacks what it lifts between its legs; landed boxes wait in
    # the customs hold on the west apron (port_cargo.gd).
    var ship := Rect2(1560.0, edge, 1340.0, 1730.0 - edge)
    decor.append({"kind": "wagons", "pos": Vector2(2050.0, 1258.0), "count": 6, "sd": 5})
    for k in range(3):
        var bay_centre := ship.position.x + 310.0 + 126.0 * float(k * 3)
        decor.append({"kind": "crane", "pos": Vector2(bay_centre + PORT_CRANE_REACH, 1438.0), "phase": float(k) * 0.33, "crane": k})
    decor.append({"kind": "hold", "pos": Vector2(1290.0, 1352.0), "slot": 0})
    decor.append({"kind": "hold", "pos": Vector2(1580.0, 1352.0), "slot": 1})
    decor.append({"kind": "truck", "pos": Vector2(1800.0, 1400.0), "right": true, "cab": Color("c8402e"), "box": Color("2a5d8f")})
    decor.append({"kind": "ship", "pos": Vector2(ship.get_center().x, ship.end.y), "rect": ship, "name": "HASH TRADER", "quay": edge - 8.0})
    decor.append({"kind": "tug", "pos": Vector2(1260.0, 1690.0)})
    decor.append({"kind": "lighthouse", "pos": Vector2(150.0, 1636.0)})
    for spec: Array in [[900.0, 1700.0, false], [1080.0, 1764.0, true], [2950.0, 1766.0, true], [420.0, 1740.0, false]]:
        decor.append({"kind": "buoy", "pos": Vector2(float(spec[0]), float(spec[1])), "red": bool(spec[2])})
    decor.append({"kind": "gulls", "pos": Vector2(1700.0, 1560.0), "sd": 1})
    decor.append({"kind": "gulls", "pos": Vector2(800.0, 1250.0), "sd": 2})
    return {
        "seed": 47,
        "grass": Color("5b8a52"),
        "roads": [
            {"rect": Rect2(0.0, road_y, w, Scenery.ROAD_W), "dir": "h"},
            {"rect": Rect2(0.0, quay_road, w, Scenery.ROAD_W), "dir": "h"},
            {"rect": Rect2(PORT_LINK_X, road_y, Scenery.ROAD_W, quay_road + Scenery.ROAD_W - road_y), "dir": "v"},
        ],
        "lots": [Rect2(598.0, 452.0, 184.0, 140.0)],
        "plazas": [Rect2(0.0, 1370.0, 1120.0, 76.0)],
        "pavement": [{"rect": court, "kind": "asphalt"}, {"rect": terminal, "kind": "asphalt"}, {"rect": tx_yard, "kind": "concrete"},
            {"rect": tank_farm, "kind": "concrete"}, {"rect": demo_lot, "kind": "concrete"}, {"rect": apron, "kind": "concrete"},
            {"rect": pier, "kind": "boards"}],
        "gravel": [scrap_yard, Rect2(0.0, 1614.0, 270.0, 34.0)],
        "quay": [Rect2(0.0, edge - 14.0, w, 14.0)],
        "rails": [rail],
        "paint": paint,
        "water_sea": 0.7,
        "water": [Rect2(0.0, edge, 640.0, PORT_SIZE.y - edge), Rect2(710.0, edge, w - 710.0, PORT_SIZE.y - edge), Rect2(640.0, pier.end.y, 70.0, PORT_SIZE.y - pier.end.y)],
        "forest": [Rect2(0.0, -112.0, 2060.0, 240.0)],
        "forest_kinds": [1, 1, 0, 2],
        "scatter": 0.05,
        "scatter_kinds": [0, 0, 2, 3],
        "keep_clear": [scrap_yard.grow(20.0), court, terminal.grow(20.0), tx_yard.grow(20.0), tank_farm.grow(20.0), demo_lot.grow(10.0),
            apron, rail.grow(6.0), Rect2(1118.0, 718.0, 420.0, 230.0), pier],
        "lamps": true,
        "walkers": 10,
        "fences": fences,
        "decor": decor,
        "traffic": [
            {"y": road_y + 60.0, "dir": 1.0, "count": 2, "speed": 96.0},
            {"y": road_y + 30.0, "dir": -1.0, "count": 2, "speed": 88.0},
            {"y": quay_road + 60.0, "dir": 1.0, "count": 2, "speed": 80.0},
            {"y": quay_road + 30.0, "dir": -1.0, "count": 1, "speed": 84.0},
        ],
        "props": [
            {"kind": "monument", "pos": Vector2(190.0, 800.0), "text": "SUPPLY PORT", "color": Color("52e7ff")},
            {"kind": "bench", "pos": Vector2(300.0, 1394.0)},
            {"kind": "bench", "pos": Vector2(520.0, 1394.0)},
            {"kind": "bench", "pos": Vector2(880.0, 1394.0)},
            {"kind": "lamp", "pos": Vector2(180.0, 1376.0)},
            {"kind": "lamp", "pos": Vector2(410.0, 1376.0)},
            {"kind": "lamp", "pos": Vector2(780.0, 1376.0)},
            {"kind": "lamp", "pos": Vector2(1010.0, 1376.0)},
            {"kind": "planter", "pos": Vector2(1100.0, 600.0)},
            {"kind": "planter", "pos": Vector2(1150.0, 600.0)},
        ],
        "people": [
            {"pos": Vector2(1240.0, 1060.0), "facing": "left"},
            {"pos": Vector2(1420.0, 1052.0), "facing": "down"},
            {"pos": Vector2(900.0, 1000.0), "facing": "left"},
            {"pos": Vector2(2240.0, 520.0), "facing": "down"},
            {"pos": Vector2(1600.0, 598.0), "facing": "left"},
            {"pos": Vector2(675.0, 1600.0), "facing": "down"},
            {"pos": Vector2(330.0, 1430.0), "facing": "right"},
        ],
    }

## Fence round r with the gate gap [gate_a, gate_b] in the top side, for a
## yard whose road runs above it.
static func _fence_box_top(out: Array, r: Rect2, gate_a: float, gate_b: float) -> void:
    out.append({"a": Vector2(r.position.x, r.end.y), "b": r.end})
    out.append({"a": r.position, "b": Vector2(r.position.x, r.end.y)})
    out.append({"a": Vector2(r.end.x, r.position.y), "b": r.end})
    out.append({"a": r.position, "b": Vector2(gate_a, r.position.y)})
    out.append({"a": Vector2(gate_b, r.position.y), "b": Vector2(r.end.x, r.position.y)})

## Grid & Government, north to south: the grid operator with its comms
## tower and demand-response board, the region monument, the contract desk
## with its live price board, the permits office and its queue; County Hall
## on its square between the fenced substation and the grid battery yard;
## the solar farm and the gas power station with its cooling towers on
## Civic Road; a transmission line along the bottom.
static func _grid_layout() -> Dictionary:
    var w := GRID_SIZE.x
    var main_y := GRID_MAIN_Y
    var civic_y := GRID_CIVIC_Y
    var road := Scenery.ROAD_W
    var sub := Rect2(70.0, 720.0, 900.0, 560.0)
    var bess := Rect2(2030.0, 720.0, 900.0, 560.0)
    var solar := Rect2(70.0, 1440.0, 900.0, 470.0)
    var plant := Rect2(1120.0, 1440.0, 1810.0, 470.0)
    var square := Rect2(1118.0, GRID_HALL_FOOT.y, 764.0, civic_y - Scenery.WALK_W - GRID_HALL_FOOT.y)
    var fences: Array = []
    _fence_box(fences, sub, 120.0, 230.0)
    _fence_box(fences, bess, 2820.0, 2920.0)
    _fence_box_top(fences, solar, 500.0, 590.0)
    _fence_box_top(fences, plant, 2050.0, 2140.0)
    var decor: Array = []
    # Main Street: the grid operator's comms tower and board, the live
    # price board by the contract desk, the permits notice board.
    decor.append({"kind": "radio_mast", "pos": Vector2(365.0, 540.0)})
    decor.append({"kind": "board", "pos": Vector2(870.0, 582.0), "w": 300.0, "h": 76.0, "feed": "grid",
        "name": "GRID OPERATOR  •  LIVE", "accent": Color("ff9f6b")})
    decor.append({"kind": "board", "pos": Vector2(1690.0, 582.0), "w": 300.0, "h": 76.0, "feed": "market",
        "name": "POWER CONTRACT DESK  •  LIVE PRICES", "accent": Color("f7d154")})
    decor.append({"kind": "notice_board", "pos": Vector2(2690.0, 570.0), "sd": 3})
    # Substation: line-entry gantry and switches, bus, breakers between the
    # transformers, lightning masts, and its signs on the road fence.
    decor.append({"kind": "control_house", "pos": Vector2(230.0, 878.0), "w": 200.0, "h": 90.0, "name": "CONTROL ROOM"})
    decor.append({"kind": "gantry", "pos": Vector2(620.0, 862.0), "span": 400.0, "h": 150.0, "drop": 872.0})
    for spec: Array in [[520.0, true], [620.0, true], [720.0, false]]:
        decor.append({"kind": "switch", "pos": Vector2(float(spec[0]), 930.0), "closed": bool(spec[1])})
    decor.append({"kind": "bus", "pos": Vector2(130.0, 1010.0), "len": 800.0, "h": 54.0})
    for x: float in [330.0, 540.0, 730.0, 880.0]:
        decor.append({"kind": "breaker", "pos": Vector2(x, 1100.0), "up": 952.0})
    for spec: Array in [[330.0, 2], [540.0, 2], [730.0, 1], [880.0, 1]]:
        decor.append({"kind": "transformer", "pos": Vector2(float(spec[0]), 1262.0), "level": int(spec[1])})
    decor.append({"kind": "lightning_mast", "pos": Vector2(96.0, 780.0), "h": 170.0})
    decor.append({"kind": "lightning_mast", "pos": Vector2(944.0, 1000.0), "h": 160.0})
    decor.append({"kind": "plate", "pos": Vector2(520.0, sub.end.y + 1.0), "w": 300.0, "name": "SOUTHGATE SUBSTATION",
        "line": "345 kV  •  feeds HQ City and the Frontier", "accent": Color("f7d154")})
    for x: float in [300.0, 760.0]:
        decor.append({"kind": "danger_sign", "pos": Vector2(x, sub.end.y + 1.0)})
    # Grid battery: four rows of battery containers.
    for row in range(4):
        for k in range(5):
            decor.append({"kind": "battery", "pos": Vector2(2120.0 + float(k) * 170.0, 850.0 + float(row) * 120.0), "sd": row * 5 + k})
    decor.append({"kind": "plate", "pos": Vector2(2400.0, bess.end.y + 1.0), "w": 300.0, "name": "GRID BATTERY",
        "line": "400 MW  •  1,600 MWh of storage", "accent": Color("64ff8c")})
    decor.append({"kind": "danger_sign", "pos": Vector2(2620.0, bess.end.y + 1.0)})
    # Solar farm: seven rows each side of an aisle, inverters at the row ends.
    for row in range(7):
        var y := 1510.0 + float(row) * 62.0
        decor.append({"kind": "pv_row", "pos": Vector2(100.0, y), "len": 340.0})
        decor.append({"kind": "pv_row", "pos": Vector2(590.0, y), "len": 350.0})
        if row % 2 == 1:
            decor.append({"kind": "kva", "pos": Vector2(478.0, y), "idx": (row / 2) % 2, "w": 60.0})
    decor.append({"kind": "plate", "pos": Vector2(300.0, solar.position.y + 1.0), "w": 300.0, "name": "SOUTHGATE SOLAR",
        "line": "120 MW  •  sends power to the grid by day", "accent": Color("f7d154")})
    # Power station: turbine hall, two boilers and stacks, step-up
    # transformers, two cooling towers, tanks, the gatehouse.
    decor.append({"kind": "turbine_hall", "pos": Vector2(1560.0, 1800.0), "w": 460.0, "wall": 150.0, "roof": 70.0, "name": "TURBINE HALL  •  UNITS 1 & 2"})
    for x: float in [1850.0, 1960.0]:
        decor.append({"kind": "chimney", "pos": Vector2(x, 1700.0), "h": 240.0, "phase": x * 0.01})
        decor.append({"kind": "hrsg", "pos": Vector2(x, 1800.0), "h": 170.0})
    decor.append({"kind": "transformer", "pos": Vector2(1215.0, 1640.0), "level": 2})
    decor.append({"kind": "transformer", "pos": Vector2(1215.0, 1880.0), "level": 2})
    decor.append({"kind": "cooling_tower", "pos": Vector2(2300.0, 1890.0), "w": 280.0, "h": 300.0, "phase": 0.0})
    decor.append({"kind": "cooling_tower", "pos": Vector2(2620.0, 1890.0), "w": 280.0, "h": 300.0, "phase": 3.7})
    decor.append({"kind": "tank", "pos": Vector2(2850.0, 1660.0), "idx": 2, "w": 120.0})
    decor.append({"kind": "tank", "pos": Vector2(2850.0, 1890.0), "idx": 3, "w": 120.0})
    decor.append({"kind": "booth", "pos": Vector2(2186.0, 1478.0), "arm": -120.0})
    decor.append({"kind": "laydown", "pos": Vector2(2080.0, 1880.0), "variant": "pipes"})
    decor.append({"kind": "plate", "pos": Vector2(1700.0, plant.position.y + 1.0), "w": 340.0, "name": "SOUTHGATE GENERATING STATION",
        "line": "1,200 MW gas  •  two cooling towers", "accent": Color("ff9f6b")})
    decor.append({"kind": "danger_sign", "pos": Vector2(1400.0, plant.position.y + 1.0)})
    # County Hall's square: two statues of the county's electrical pioneer.
    decor.append({"kind": "statue", "pos": Vector2(1250.0, 1250.0), "flip": false})
    decor.append({"kind": "statue", "pos": Vector2(1750.0, 1250.0), "flip": true})
    # The transmission line across the meadow below the plants.
    var pylons: Array = []
    for k in range(8):
        pylons.append(Vector2(140.0 + float(k) * 380.0, GRID_LINE_Y))
    for pb in pylons:
        decor.append({"kind": "pylon", "pos": pb})
    return {
        "seed": 43,
        "grass": Color("6d8f48"),
        "roads": [
            {"rect": Rect2(0.0, main_y, w, road), "dir": "h"},
            {"rect": Rect2(0.0, civic_y, w, road), "dir": "h"},
            {"rect": Rect2(GRID_AVENUE_X, 0.0, road, main_y + road), "dir": "v"},
            {"rect": Rect2(float(GRID_SIDE_X[0]), main_y, road, civic_y + road - main_y), "dir": "v"},
            {"rect": Rect2(float(GRID_SIDE_X[1]), main_y, road, civic_y + road - main_y), "dir": "v"},
        ],
        "lots": [Rect2(130.0, 412.0, 188.0, 140.0), Rect2(1340.0, 1456.0, 336.0, 118.0)],
        "plazas": [square],
        "pavement": [{"rect": bess, "kind": "concrete"}, {"rect": plant, "kind": "concrete"}],
        "gravel": [sub],
        "forest": [Rect2(0.0, -112.0, w, 352.0)],
        "forest_kinds": [0, 2, 0, 3, 2],
        "scatter": 0.05,
        "scatter_kinds": [0, 2, 3, 0],
        # County Hall stands on a clear lawn with rows of trees either side.
        "scatter_zones": [
            {"rect": Rect2(1112.0, 700.0, 138.0, 372.0), "kinds": [0, 2], "density": 0.55},
            {"rect": Rect2(1750.0, 700.0, 138.0, 372.0), "kinds": [0, 2], "density": 0.55},
        ],
        "keep_clear": [sub.grow(20.0), bess.grow(20.0), solar.grow(14.0), plant.grow(20.0), square,
            Rect2(0.0, civic_y + road, w, solar.position.y - civic_y - road), Rect2(1250.0, civic_y - 640.0, 500.0, 430.0)],
        "lamps": true,
        "walkers": 12,
        "fences": fences,
        "decor": decor,
        "lines": [pylons],
        "traffic": [
            {"y": main_y + 60.0, "dir": 1.0, "count": 3, "speed": 110.0, "kinds": ["car", "van", "car", "bus"]},
            {"y": main_y + 30.0, "dir": -1.0, "count": 3, "speed": 104.0, "kinds": ["car", "car", "van"]},
            {"y": civic_y + 60.0, "dir": 1.0, "count": 2, "speed": 96.0, "kinds": ["car", "truck", "van"]},
            {"y": civic_y + 30.0, "dir": -1.0, "count": 2, "speed": 100.0, "kinds": ["bus", "car"]},
        ],
        "props": [
            {"kind": "monument", "pos": Vector2(1290.0, 562.0), "text": "GRID & GOVERNMENT", "color": Color("ff9f6b")},
            {"kind": "fountain", "pos": Vector2(1500.0, 1206.0), "radius": 54.0},
            {"kind": "flag", "pos": Vector2(1214.0, 1108.0), "color": Color("ff9f6b")},
            {"kind": "flag", "pos": Vector2(1786.0, 1108.0), "color": Color("f2f0e6")},
            {"kind": "bench", "pos": Vector2(1190.0, 1176.0)},
            {"kind": "bench", "pos": Vector2(1810.0, 1176.0)},
            {"kind": "bench", "pos": Vector2(1400.0, 1276.0)},
            {"kind": "bench", "pos": Vector2(1600.0, 1276.0)},
            {"kind": "planter", "pos": Vector2(1150.0, 1110.0)},
            {"kind": "planter", "pos": Vector2(1850.0, 1110.0)},
            {"kind": "planter", "pos": Vector2(1150.0, 1262.0)},
            {"kind": "planter", "pos": Vector2(1850.0, 1262.0)},
            {"kind": "lamp", "pos": Vector2(1300.0, 1160.0)},
            {"kind": "lamp", "pos": Vector2(1700.0, 1160.0)},
        ],
        "people": [
            {"pos": Vector2(2500.0, 582.0), "facing": "up"},
            {"pos": Vector2(2546.0, 594.0), "facing": "left"},
            {"pos": Vector2(2590.0, 594.0), "facing": "left"},
            {"pos": Vector2(2634.0, 594.0), "facing": "left"},
            {"pos": Vector2(1052.0, 596.0), "facing": "left"},
            {"pos": Vector2(1430.0, 1140.0), "facing": "down"},
            {"pos": Vector2(1572.0, 1150.0), "facing": "left"},
            {"pos": Vector2(1330.0, 1262.0), "facing": "right"},
            {"pos": Vector2(1676.0, 1200.0), "facing": "up"},
            {"pos": Vector2(436.0, 1066.0), "facing": "right"},
            {"pos": Vector2(2375.0, 1140.0), "facing": "down"},
            {"pos": Vector2(552.0, 1760.0), "facing": "down"},
            {"pos": Vector2(2090.0, 1700.0), "facing": "left"},
        ],
    }

## Partner Ridge, north to south (see RIDGE_SIZE): Ridge Center's three
## glass towers and fountain plaza between partner offices on Summit Road;
## Silicon Campus's fab and the Cooling Lab's test yard either side of the
## avenue on Partner Way, each with its live board; Partner Park's offices,
## ByteBite's food truck, Overclock's court, the bus stop and Lenders' Row
## with its bull on Park Drive; Ridge Park's lake, pier, gazebo, picnic lawn
## and woods, where Ridge Avenue runs down to HQ City.
static func _ridge_layout() -> Dictionary:
    var w := RIDGE_SIZE.x
    var road := Scenery.ROAD_W
    var walk := Scenery.WALK_W
    var summit := RIDGE_SUMMIT_Y
    var way := RIDGE_WAY_Y
    var park := RIDGE_PARK_Y
    var center := Rect2(1080.0, 380.0, 840.0, summit - walk - 380.0)
    var lenders := Rect2(1546.0, 1290.0, 294.0, park - walk - 1290.0)
    var food := Rect2(290.0, 1400.0, 200.0, park - walk - 1400.0)
    var court := Rect2(760.0, 1290.0, 220.0, 220.0)
    var lake_c := Vector2(630.0, 1862.0)
    var lake := _lake_bands(lake_c, 430.0, 186.0, 0.0)
    var pier: Array = [Rect2(598.0, 1646.0, 52.0, 190.0), Rect2(556.0, 1830.0, 136.0, 56.0)]
    var woods := Rect2(2380.0, 1660.0, 620.0, 460.0)
    var fences: Array = []
    _fence_box(fences, RIDGE_SILICON, 1250.0, 1340.0)
    _fence_box(fences, RIDGE_LAB, 1660.0, 1750.0)
    var decor: Array = []
    # Ridge Center: three glass towers at the head of the avenue, the live
    # partner board and a steel loop on the plaza.
    # Heights keep each crown below the HUD with the camera at the top.
    decor.append({"kind": "glass_tower", "pos": Vector2(1220.0, 404.0), "w": 170.0, "h": 264.0, "style": "stepped", "glass": "teal"})
    decor.append({"kind": "glass_tower", "pos": Vector2(1500.0, 396.0), "w": 230.0, "h": 330.0, "style": "spire", "glass": "blue", "name": "PARTNER RIDGE CENTER"})
    decor.append({"kind": "glass_tower", "pos": Vector2(1780.0, 404.0), "w": 170.0, "h": 292.0, "style": "slant", "glass": "green"})
    decor.append({"kind": "board", "pos": Vector2(1240.0, 574.0), "w": 250.0, "h": 72.0, "feed": "partners",
        "name": "PARTNER RIDGE  •  DEALS", "accent": Color("8fd3ff")})
    decor.append({"kind": "loop", "pos": Vector2(1790.0, 560.0)})
    # A low stone sign with each partner's colour and deal status, left of
    # its walkway.
    for spec: Array in RIDGE_PARTNERS:
        decor.append({"kind": "logo_sign", "pos": Vector2(float(spec[1]) - 82.0, float(spec[2]) - 16.0), "partner_idx": int(spec[0]),
            "accent": PARTNER_ACCENTS[int(spec[0])]})
    # Silicon Campus: the fab with its roof plant, the campus water tower,
    # dry coolers and a gas tank, the sign on the fence, the chip board.
    decor.append({"kind": "fab_hall", "pos": Vector2(960.0, 900.0), "w": 440.0, "wall": 96.0, "roof": 84.0, "name": "SILICON CAMPUS  •  FAB 1"})
    decor.append({"kind": "water_tower", "pos": Vector2(1290.0, 880.0), "h": 190.0, "name": "SILICON", "accent": Color("2f7fd0")})
    for k in range(4):
        decor.append({"kind": "cooler", "pos": Vector2(1000.0 + float(k) * 58.0, 1024.0), "idx": k % 2, "w": 50.0})
    decor.append({"kind": "tank", "pos": Vector2(1222.0, 1026.0), "idx": 0, "w": 54.0})
    decor.append({"kind": "plate", "pos": Vector2(850.0, RIDGE_SILICON.end.y + 1.0), "w": 260.0, "name": "SILICON CAMPUS",
        "line": "Wafer deals  •  custom ASICs  •  own fab", "accent": Color("8fd3ff")})
    decor.append({"kind": "board", "pos": Vector2(530.0, way - 18.0), "w": 270.0, "h": 72.0, "feed": "chips",
        "name": "SILICON CAMPUS  •  CHIP PROGRAMME", "accent": Color("8fd3ff")})
    # Cooling Lab: a three-cell cooling tower, immersion tanks on test,
    # dry coolers, a transformer, its sign and its board.
    decor.append({"kind": "mech_tower", "pos": Vector2(2060.0, 860.0), "cells": 3})
    for k in range(3):
        decor.append({"kind": "immersion", "pos": Vector2(1840.0 + float(k) * 140.0, 980.0), "sd": k + 2})
    decor.append({"kind": "kva", "pos": Vector2(1690.0, 880.0), "idx": 1, "w": 62.0})
    decor.append({"kind": "cooler", "pos": Vector2(1780.0, 880.0), "idx": 2, "w": 90.0})
    decor.append({"kind": "cooler", "pos": Vector2(2254.0, 1000.0), "idx": 3, "w": 80.0})
    decor.append({"kind": "plate", "pos": Vector2(1960.0, RIDGE_LAB.end.y + 1.0), "w": 280.0, "name": "COOLING LAB  •  TEST YARD",
        "line": "Immersion  •  hydro loops  •  fan walls", "accent": Color("52e7ff")})
    decor.append({"kind": "board", "pos": Vector2(2470.0, way - 18.0), "w": 270.0, "h": 72.0, "feed": "cooling",
        "name": "COOLING LAB  •  UPGRADES", "accent": Color("52e7ff")})
    # Partner Park: ByteBite's food truck, Overclock's half court, the bus
    # stop on Partner Way, Lenders' Row's bull, rate board and cash machine.
    decor.append({"kind": "food_truck", "pos": Vector2(390.0, 1484.0), "name": "BYTEBITE EATS"})
    decor.append({"kind": "picnic", "pos": Vector2(390.0, 1330.0), "umbrella": Color("e8563a")})
    decor.append({"kind": "court", "pos": court.position, "size": court.size, "color": Color("3f7f6a")})
    decor.append({"kind": "hoop", "pos": Vector2(court.get_center().x, court.position.y + 10.0)})
    decor.append({"kind": "board", "pos": Vector2(1693.0, 1384.0), "w": 284.0, "h": 72.0, "feed": "rates",
        "name": "LENDERS' ROW  •  RATES", "accent": Color("ffcf72")})
    decor.append({"kind": "bull", "pos": Vector2(1680.0, 1508.0), "flip": false})
    decor.append({"kind": "atm", "pos": Vector2(1806.0, 1440.0)})
    decor.append({"kind": "bike_rack", "pos": Vector2(2130.0, 1538.0), "n": 4, "sd": 3})
    # Ridge Park: boats, ducks, reeds and lilies on the lake, a viewer on
    # the pier, the gazebo, picnic tables and the trailhead into the woods.
    decor.append({"kind": "gazebo", "pos": Vector2(1250.0, 1882.0)})
    decor.append({"kind": "boat", "pos": Vector2(390.0, 1890.0), "color": Color("e8563a"), "sd": 1})
    decor.append({"kind": "boat", "pos": Vector2(880.0, 1940.0), "color": Color("2f7fd0"), "sd": 4})
    decor.append({"kind": "ducks", "pos": Vector2(700.0, 1972.0), "n": 5, "sd": 2})
    # Reeds where the shore turns, on both sides; lilies in the shallows.
    for k in range(lake.size()):
        if k in [2, 7, 12, 16]:
            var band: Rect2 = lake[k]
            decor.append({"kind": "reeds", "pos": Vector2(band.position.x + 16.0, band.end.y), "sd": k})
            decor.append({"kind": "reeds", "pos": Vector2(band.end.x - 16.0, band.end.y), "sd": k + 20})
    for k in range(3):
        var pad: Vector2 = [Vector2(330.0, 1960.0), Vector2(960.0, 1840.0), Vector2(500.0, 1730.0)][k]
        decor.append({"kind": "lily", "pos": pad, "sd": k})
    decor.append({"kind": "telescope", "pos": Vector2(580.0, 1880.0)})
    decor.append({"kind": "trail_sign", "pos": Vector2(2346.0, 1868.0), "name": "RIDGE WOODS", "line": "Loop trail  •  1.2 mi"})
    for spec: Array in [[1700.0, 1760.0, Color("f7d154")], [1960.0, 1740.0, Color(0.0, 0.0, 0.0, 0.0)], [2170.0, 1770.0, Color("2f7fd0")],
            [1990.0, 1970.0, Color("e8563a")], [2210.0, 1990.0, Color(0.0, 0.0, 0.0, 0.0)]]:
        decor.append({"kind": "picnic", "pos": Vector2(float(spec[0]), float(spec[1])), "umbrella": spec[2]})
    return {
        "seed": 41,
        "grass": Color("58974b"),
        "roads": [
            {"rect": Rect2(0.0, summit, w, road), "dir": "h"},
            {"rect": Rect2(0.0, way, w, road), "dir": "h"},
            {"rect": Rect2(0.0, park, w, road), "dir": "h"},
            {"rect": Rect2(RIDGE_AVENUE_X, summit, road, RIDGE_SIZE.y - summit), "dir": "v"},
        ],
        "lots": [Rect2(800.0, 440.0, 240.0, 140.0), Rect2(1960.0, 440.0, 240.0, 140.0), Rect2(1250.0, 1400.0, 190.0, 140.0)],
        "plazas": [center, lenders, Rect2(1096.0, 1884.0, 358.0, 28.0), Rect2(1546.0, 1840.0, 760.0, 28.0)],
        "pavement": [{"rect": RIDGE_SILICON, "kind": "concrete"}, {"rect": RIDGE_LAB, "kind": "concrete"}, {"rect": food, "kind": "concrete"},
            {"rect": pier[0], "kind": "boards"}, {"rect": pier[1], "kind": "boards"}],
        "water": lake,
        "water_deep": _lake_bands(lake_c, 430.0, 186.0, 24.0),
        "bridges": pier,
        "forest": [Rect2(0.0, -112.0, w, 400.0), woods, Rect2(0.0, 1660.0, 150.0, 460.0)],
        "forest_kinds": [1, 1, 1, 0, 2],
        "scatter": 0.06,
        "scatter_kinds": [0, 0, 2, 1, 3, 3],
        # Rows of trees line the avenue past the research campuses.
        "scatter_zones": [
            {"rect": Rect2(1392.0, 690.0, 62.0, 360.0), "kinds": [0, 2], "density": 0.6},
            {"rect": Rect2(1546.0, 690.0, 62.0, 360.0), "kinds": [0, 2], "density": 0.6},
        ],
        "keep_clear": [RIDGE_SILICON.grow(16.0), RIDGE_LAB.grow(16.0), food.grow(10.0), court.grow(8.0), Rect2(582.0, 1630.0, 84.0, 50.0)],
        "lamps": true,
        "walkers": 14,
        "fences": fences,
        "decor": decor,
        "traffic": [
            {"y": summit + 60.0, "dir": 1.0, "count": 3, "speed": 104.0, "kinds": ["car", "van", "car"]},
            {"y": summit + 30.0, "dir": -1.0, "count": 3, "speed": 98.0, "kinds": ["car", "bus", "car"]},
            {"y": way + 60.0, "dir": 1.0, "count": 2, "speed": 100.0, "kinds": ["van", "car"]},
            {"y": way + 30.0, "dir": -1.0, "count": 2, "speed": 96.0, "kinds": ["bus", "car"]},
            {"y": park + 60.0, "dir": 1.0, "count": 2, "speed": 100.0, "kinds": ["car", "car", "van"]},
            {"y": park + 30.0, "dir": -1.0, "count": 2, "speed": 104.0, "kinds": ["car", "van"]},
        ],
        "props": [
            {"kind": "fountain", "pos": Vector2(1500.0, 522.0), "radius": 54.0},
            {"kind": "flag", "pos": Vector2(1098.0, 436.0), "color": Color("8fd3ff")},
            {"kind": "flag", "pos": Vector2(1902.0, 436.0), "color": Color("64ff8c")},
            {"kind": "bench", "pos": Vector2(1400.0, 470.0)},
            {"kind": "bench", "pos": Vector2(1600.0, 470.0)},
            {"kind": "planter", "pos": Vector2(1100.0, 576.0)},
            {"kind": "planter", "pos": Vector2(1900.0, 576.0)},
            {"kind": "lamp", "pos": Vector2(1400.0, 552.0)},
            {"kind": "lamp", "pos": Vector2(1600.0, 552.0)},
            {"kind": "planter", "pos": Vector2(1572.0, 1312.0)},
            {"kind": "bench", "pos": Vector2(1600.0, 1440.0)},
            {"kind": "bench", "pos": Vector2(1150.0, 1934.0)},
            {"kind": "bench", "pos": Vector2(1380.0, 1934.0)},
            {"kind": "bench", "pos": Vector2(2600.0, 1480.0)},
            {"kind": "monument", "pos": Vector2(1720.0, 2010.0), "text": "PARTNER RIDGE", "color": Color("8fd3ff")},
        ],
        "people": [
            {"pos": Vector2(1424.0, 562.0), "facing": "right"},
            {"pos": Vector2(1578.0, 558.0), "facing": "left"},
            {"pos": Vector2(1700.0, 476.0), "facing": "down"},
            {"pos": Vector2(302.0, 1534.0), "facing": "right"},
            {"pos": Vector2(1760.0, 960.0), "facing": "right"},
            {"pos": Vector2(820.0, 1440.0), "facing": "up"},
            {"pos": Vector2(904.0, 1404.0), "facing": "down"},
            {"pos": Vector2(1440.0, 1200.0), "facing": "left"},
            {"pos": Vector2(1764.0, 1452.0), "facing": "right"},
            {"pos": Vector2(1300.0, 1062.0), "facing": "left"},
            {"pos": Vector2(674.0, 1880.0), "facing": "down"},
            {"pos": Vector2(1890.0, 1752.0), "facing": "right"},
        ],
    }

## A lake as 20 px horizontal bands tracing an oval round c, every band
## nudged sideways by the same gentle wobble so the shore is not a perfect
## oval. inset > 0 traces the deep water that far inside the shore.
static func _lake_bands(c: Vector2, rx: float, ry: float, inset: float) -> Array:
    var out: Array = []
    var ix := rx - inset
    var iy := ry - inset
    var y0 := c.y - iy
    while y0 < c.y + iy - 0.5:
        var y1 := minf(y0 + 20.0, c.y + iy)
        var mid := (y0 + y1) * 0.5
        var f := clampf(absf(mid - c.y) / iy, 0.0, 1.0)
        var hw := roundf(ix * sqrt(1.0 - f * f))
        var dx := roundf(sin(mid * 0.018) * 22.0 + sin(mid * 0.041) * 9.0)
        out.append(Rect2(c.x - hw + dx, roundf(y0), hw * 2.0, roundf(y1) - roundf(y0)))
        y0 = y1
    return out

static func region(region_id: String) -> Dictionary:
    return REGIONS.get(region_id, REGIONS[CENTER])

static func neighbour_direction(region_id: String) -> String:
    match region_id:
        NORTH:
            return "N"
        SOUTH:
            return "S"
        EAST:
            return "E"
        WEST:
            return "W"
        NORTHWEST:
            return "NW"
        NORTHEAST:
            return "NE"
        SOUTHWEST:
            return "SW"
        SOUTHEAST:
            return "SE"
    return String(region(region_id).get("tag", ""))
