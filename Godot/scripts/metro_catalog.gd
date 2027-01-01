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
#
# Every district is laid out as real city blocks, the way top-down city
# games and town RPGs build a downtown that reads at a glance:
#   * a street hierarchy: Main Street and Neon Avenue (the two through
#     streets with traffic), Tower Row behind Main Street, the lane, and
#     cross streets that cut the strips into blocks. Some cross streets stop
#     at Main Street (T junctions) and do not line up north and south of it,
#     as in an old city grown block by block;
#   * a street wall: the partner offices and talent center are fronted by
#     mid-rises shoulder to shoulder, each with a shop on the ground floor,
#     so every street has something to look at;
#   * paved ground everywhere, broken by a few parks that each have a
#     reason (a square in front of the offices, a pocket park by the metro);
#   * the tallest glass towers in the middle, along Tower Row, lower brick
#     and stone buildings toward the edges and south of the avenue;
#   * street furniture on a rhythm: lamps, trees in grates, bus stops where
#     the buses run, signals at every crossing, hydrants, kiosks, and a
#     metro entrance beside the lane.

## Tower Row: the back street north of Main Street that the towers face.
const BACK_Y := 800.0
## Cross streets north of Main Street (from Tower Row) and south of it (to
## the bottom of the map). 2500 and 3410 run straight through.
const NORTH_X: Array = [1020.0, 2500.0, 3410.0]
const SOUTH_X: Array = [740.0, 2500.0, 3410.0]
const BACK_X0 := 988.0
const BACK_X1 := 3442.0
## Building lines: where the fronts of the mid-rises stand.
const MAIN_LINE := ROAD_Y - 48.0
const AVE_LINE := AVE_Y - 48.0
const MID_LINE := 1520.0
const SOUTH_LINE := 2340.0

## Each district's look: facade styles, shops on the ground floors, sign
## colours, and how tall its mid-rises run.
const LOOK := {
    "neonheights": {"styles": ["glass", "stucco", "concrete", "glass", "stucco", "concrete"],
        "shops": ["NEURAL BREW", "GPU OUTLET", "BYTE BAGELS", "CLOUD 9 CAFE", "CHIPSET SUPPLY", "QUANTUM YOGA", "SILICON SUSHI",
            "PIXEL PRINTS", "STACK BOOKS", "VR ARCADE", "MESH BAR", "LATTICE DELI", "CO-WORK 42", "LENS & LIGHT"],
        "accents": [Color("b48cff"), Color("52e7ff"), Color("ff7ab8"), Color("c6f26b"), Color("ffb347")], "floors": [3, 6],
        "neon_every": 3, "ads": ["CLOUD 9", "GPU NOW", "THINK FAST", "NEON HEIGHTS"]},
    "neoncore": {"styles": ["stone", "glass", "stone", "brick", "stone", "stucco"],
        "shops": ["BAY SAVINGS", "LEDGER LUNCH", "COLD WALLET COFFEE", "HALVING HOUSE", "BLOCK & BARREL", "SATS DELI", "MERIDIAN LAW",
            "TICKER NEWS", "VOLT TRADERS", "ESPRESSO MARGIN", "BAYSIDE TAILOR", "NODE PHARMACY", "GOLDLEAF BISTRO", "CUSTODY TRUST"],
        "accents": [Color("64ff8c"), Color("ffd84d"), Color("52e7ff"), Color("e8563a"), Color("8fb8ff")], "floors": [4, 7],
        "neon_every": 3, "ads": ["HODL", "BAY BANK", "VOLTMARKET", "STACK SATS"]},
    "neonfoundry": {"styles": ["brick", "brick", "concrete", "brick", "stucco"],
        "shops": ["COPPER TOOLS", "HEX BOLT SUPPLY", "LUNCH PAIL DINER", "FAN & FIN", "WELDERS HALL", "RACK PARTS", "THE RIVET",
            "CABLE CO.", "PALLET HOUSE", "FOUNDRY GYM", "SPARK PLUG BAR", "COOLANT DEPOT", "SOLDER & SONS", "WORKWEAR"],
        "accents": [Color("ffb347"), Color("ff9f6b"), Color("52e7ff"), Color("e8563a"), Color("c6f26b")], "floors": [2, 5],
        "neon_every": 5, "ads": ["COPPERLINE", "BUILT HERE", "HIRING"]},
}
## Words on the neon blade signs, and their tube colours.
const NEON_WORDS: Array = ["BAR", "OPEN", "24H", "SUSHI", "HOTEL", "LIVE", "CAFE", "RAMEN", "PIZZA", "CLUB", "NOODLE", "JAZZ"]
const NEON_COLORS: Array = [Color("ff4fd8"), Color("52e7ff"), Color("ffd84d"), Color("64ff8c"), Color("ff6b4f"), Color("b48cff")]
const FOOD_WORDS: Array = ["CAFE", "COFFEE", "BREW", "DELI", "BISTRO", "LUNCH", "DINER", "SUSHI", "BAGELS", "BAR", "ESPRESSO"]
## Street names on the corner blades: cross streets by x, streets by y.
const STREET_X := {740: "HARBOR ST", 1020: "LEDGER ST", 1800: "NEON LN", 2500: "BAY ST", 3410: "RELAY ST"}
const STREET_Y := {800: "TOWER ROW", 1100: "MAIN ST", 1800: "NEON AVE"}

static func _serves_food(shop: String) -> bool:
    for wd: String in FOOD_WORDS:
        if shop.contains(wd):
            return true
    return false

## Mid-rise widths, used in turn so a street wall never repeats exactly.
const WIDTHS: Array = [132.0, 156.0, 112.0, 176.0, 144.0, 120.0, 164.0, 104.0]

## The street plan the three districts share.
static func _base(region_id: String, seed_value: int, grass: Color) -> Dictionary:
    var w := SIZE.x
    var road := Scenery.ROAD_W
    var y := row(region_id)
    var bottom := SIZE.y + 10.0
    var roads: Array = [{"rect": Rect2(0.0, ROAD_Y, w, road), "dir": "h"}, {"rect": Rect2(0.0, AVE_Y, w, road), "dir": "h"},
        {"rect": Rect2(BACK_X0, BACK_Y, BACK_X1 - BACK_X0, road), "dir": "h"}]
    var top := -200.0 if y > 0 else ROAD_Y
    var lane_bottom := bottom if y < 2 else AVE_Y + road
    roads.append({"rect": Rect2(LANE_X, top, road, lane_bottom - top), "dir": "v"})
    for x: float in NORTH_X:
        var through := SOUTH_X.has(x)
        roads.append({"rect": Rect2(x - road * 0.5, BACK_Y, road, (bottom if through else ROAD_Y + road) - BACK_Y), "dir": "v"})
    for x: float in SOUTH_X:
        if not NORTH_X.has(x):
            roads.append({"rect": Rect2(x - road * 0.5, ROAD_Y, road, bottom - ROAD_Y), "dir": "v"})
    var decor: Array = []
    # A tech-partner sign on the sidewalk in front of every office.
    var ids := partners(region_id)
    for k in range(ids.size()):
        var street := ROAD_Y if k < MAIN_X.size() - 1 else AVE_Y
        var x := float(MAIN_X[k + 1]) if k < MAIN_X.size() - 1 else float(AVE_X[k - (MAIN_X.size() - 1)])
        decor.append({"kind": "tech_sign", "pos": Vector2(x - 82.0, street - 16.0), "tech_idx": Corner.tech_index(String(ids[k]))})
    decor.append({"kind": "board", "pos": Vector2(1980.0, 1000.0), "w": 280.0, "h": 72.0, "feed": "tech_%s" % region_id,
        "name": "%s  •  PARTNERS" % String(NAME[region_id]), "accent": ACCENT[region_id]})
    var traffic: Array = Corner._traffic(ROAD_Y, ["car", "bus", "van", "car", "car"], ["car", "car", "bus", "van"], 4)
    traffic += Corner._traffic(AVE_Y, ["car", "van", "car", "truck"], ["bus", "car", "car", "van"], 3)
    return {
        "seed": seed_value,
        "grass": grass,
        "roads": roads,
        "city_ground": [Rect2(0.0, -400.0, w, SIZE.y + 400.0)],
        # Paved: no stray shrubs or rocks on the slabs, only park trees.
        "paved": true,
        "parks": [],
        "forest": [],
        "forest_kinds": [0, 2],
        "forest_zones": [],
        "scatter": 0.0,
        "scatter_kinds": [0, 2],
        "scatter_zones": [],
        "keep_clear": [],
        "lamps": true,
        "walkers": 54,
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

## The towers along the north side of Tower Row: [x, w, h, "style/glass"].
static func _skyline(decor: Array, keep: Array, specs: Array, foot: float) -> void:
    for s: Array in specs:
        _tower(decor, float(s[0]), foot + float(s[4]) if s.size() > 4 else foot, float(s[1]), float(s[2]), String(s[3]).get_slice("/", 0), String(s[3]).get_slice("/", 1))
    keep.append(Rect2(0.0, 120.0, SIZE.x, foot - 100.0))

## Crowds standing about: [x, y, facing].
static func _crowd(people: Array, spots: Array) -> void:
    for s: Array in spots:
        people.append({"pos": Vector2(float(s[0]), float(s[1])), "facing": String(s[2])})

## Spans of street a building line must leave free: the cross streets
## (with their sidewalks), the lane, and any extra [x0, x1] given.
static func _street_gaps(xs: Array, lane: bool, extra: Array) -> Array:
    var out: Array = []
    for x: float in xs:
        out.append(Vector2(x - 32.0 - Scenery.WALK_W - 12.0, x + 32.0 + Scenery.WALK_W + 12.0))
    if lane:
        out.append(Vector2(LANE_X - Scenery.WALK_W - 12.0, LANE_X + 64.0 + Scenery.WALK_W + 12.0))
    for e: Vector2 in extra:
        out.append(e)
    return out

## A street wall: mid-rises side by side along a building line from x0 to
## x1, in every gap the blocked spans leave. Returns the next seed.
static func _wall(decor: Array, region_id: String, line: float, x0: float, x1: float, blocked: Array, sd: int, floors: Vector2i = Vector2i(-1, -1)) -> int:
    var look: Dictionary = LOOK[region_id]
    var fr: Array = look["floors"]
    var f0 := int(fr[0]) if floors.x < 0 else floors.x
    var f1 := int(fr[1]) if floors.y < 0 else floors.y
    var spans: Array = [Vector2(x0, x1)]
    for b: Vector2 in blocked:
        var next: Array = []
        for s: Vector2 in spans:
            if b.y <= s.x or b.x >= s.y:
                next.append(s)
                continue
            if b.x > s.x:
                next.append(Vector2(s.x, b.x))
            if b.y < s.y:
                next.append(Vector2(b.y, s.y))
        spans = next
    for s: Vector2 in spans:
        var x := s.x
        while s.y - x >= 96.0:
            var w := float(WIDTHS[sd % WIDTHS.size()])
            if x + w > s.y or s.y - (x + w) < 96.0:
                w = s.y - x if s.y - x <= 200.0 else minf(w, s.y - x - 96.0)
            var styles: Array = look["styles"]
            var shops: Array = look["shops"]
            var accents: Array = look["accents"]
            var h := (sd * 2654435761) & 0x7fffffff
            var floors_n := f0 + h % (f1 - f0 + 1)
            var shop := String(shops[sd % shops.size()])
            var accent: Color = accents[(sd / 2) % accents.size()]
            var m := {"kind": "midrise", "pos": Vector2(roundf(x + w * 0.5), line), "w": roundf(w),
                "floors": floors_n, "style": String(styles[sd % styles.size()]), "shop": shop,
                "accent": accent, "awning": h % 3 != 0, "sd": sd * 17 + 3}
            # Neon Bay at night: blade signs on some corners, billboards on
            # some roofs (fewer in the Foundry).
            if floors_n >= 3 and (h / 7) % int(look["neon_every"]) == 0:
                m["neon"] = String(NEON_WORDS[(h / 13) % NEON_WORDS.size()])
                m["neon_color"] = NEON_COLORS[(h / 17) % NEON_COLORS.size()]
            elif floors_n >= 3 and w >= 120.0 and (h / 11) % 6 == 0:
                var ads: Array = look["ads"]
                m["roof_sign"] = String(ads[(h / 19) % ads.size()])
            decor.append(m)
            # Tables out front of the cafes and delis.
            if w >= 128.0 and _serves_food(shop):
                decor.append({"kind": "cafe_tables", "pos": Vector2(roundf(x + 34.0), line + 30.0), "n": 2 if w < 160.0 else 3, "accent": accent, "sd": sd})
            x += w + (0.0 if h % 4 else 6.0)
            sd += 1
    return sd

## Street trees in grates along y, every step, kept off crossings and the
## given [x0, x1] spans.
static func _trees(decor: Array, y: float, x0: float, x1: float, step: float, skip: Array) -> void:
    var x := x0
    var k := 0
    while x <= x1:
        var ok := true
        for s: Vector2 in skip:
            if x >= s.x - 30.0 and x <= s.y + 30.0:
                ok = false
        if ok:
            decor.append({"kind": "street_tree", "pos": Vector2(x, y), "sd": k * 7 + int(y)})
        x += step
        k += 1

## Signals on two corners of every crossing of a through street, plus a
## hydrant on a third corner.
static func _signals(decor: Array, roads: Array) -> void:
    for c in Scenery.intersections(roads):
        var r: Rect2 = c
        # Only the busy streets get signals: Main Street and Neon Avenue.
        if absf(r.position.y - ROAD_Y) > 1.0 and absf(r.position.y - AVE_Y) > 1.0:
            continue
        decor.append({"kind": "traffic_light", "pos": Vector2(r.position.x - 20.0, r.end.y + 26.0), "flip": false, "cross": false})
        decor.append({"kind": "traffic_light", "pos": Vector2(r.end.x + 20.0, r.position.y - 4.0), "flip": true, "cross": true})
        decor.append({"kind": "hydrant", "pos": Vector2(r.end.x + 62.0, r.end.y + 26.0)})

## Corner name blades on every crossing, and the road markings the city
## paints: stop lines before the signals, manhole covers, curb drains.
static func _street_furniture(lay: Dictionary) -> void:
    var decor: Array = lay["decor"]
    var paint: Array = lay.get("paint", [])
    var roads: Array = lay["roads"]
    for c in Scenery.intersections(roads):
        var r: Rect2 = c
        var cx := int(roundf(r.get_center().x))
        var cy := int(roundf(r.position.y))
        var nx := ""
        for k in STREET_X.keys():
            if absi(int(k) - cx) < 40:
                nx = String(STREET_X[k])
        decor.append({"kind": "street_sign", "pos": Vector2(r.end.x + 24.0, r.end.y + 30.0), "a": String(STREET_Y.get(cy, "")), "b": nx})
        if cy == int(ROAD_Y) or cy == int(AVE_Y):
            paint.append({"rect": Rect2(r.position.x - 36.0, r.position.y + 34.0, 4.0, 28.0), "color": Color("e4e7e2")})
            paint.append({"rect": Rect2(r.end.x + 32.0, r.position.y + 2.0, 4.0, 28.0), "color": Color("e4e7e2")})
    for rd in roads:
        var rr: Rect2 = rd["rect"]
        var horizontal := String(rd["dir"]) == "h"
        var length := rr.size.x if horizontal else rr.size.y
        var along := 210.0
        var k := 0
        while along < length - 60.0:
            var at := rr.position + (Vector2(along, 14.0 if k % 2 == 0 else 42.0) if horizontal else Vector2(14.0 if k % 2 == 0 else 42.0, along))
            var near := false
            for c in Scenery.intersections(roads):
                if (c as Rect2).grow(70.0).has_point(at):
                    near = true
            if not near:
                if k % 3 == 0:
                    # A manhole cover: dark iron with a lighter rim.
                    paint.append({"rect": Rect2(at - Vector2(7.0, 5.0), Vector2(14.0, 10.0)), "color": Color("5d6265")})
                    paint.append({"rect": Rect2(at - Vector2(5.0, 3.0), Vector2(10.0, 6.0)), "color": Color("33373a")})
                else:
                    # A drain in the gutter.
                    var g := (Rect2(Vector2(at.x - 8.0, rr.end.y - 6.0), Vector2(16.0, 4.0)) if horizontal else Rect2(Vector2(rr.end.x - 6.0, at.y - 8.0), Vector2(4.0, 16.0)))
                    paint.append({"rect": g, "color": Color("26292b")})
            along += 280.0
            k += 1
    lay["paint"] = paint

static func layout(region_id: String) -> Dictionary:
    match region_id:
        HEIGHTS:
            return _heights()
        CORE:
            return _core()
        FOUNDRY:
            return _foundry()
    return {}

## The city fabric every district shares: street walls on Main Street and
## Neon Avenue, the trees, signals and bus stops, the metro by the lane, and
## the pocket park beside it. mid_blocks: [x0, x1] blocks between Main
## Street and the avenue that get a row of mid-rises; south_blocks: the same
## below the avenue. keep_main/keep_ave: extra spans the walls leave free.
static func _fabric(lay: Dictionary, region_id: String, mid_blocks: Array, south_blocks: Array, keep_main: Array, keep_ave: Array) -> void:
    var decor: Array = lay["decor"]
    var y := row(region_id)
    var sd := 11 + y * 101
    # Street walls between the offices. The gates' green signs keep the
    # west end of Main Street and the east end clear.
    var main_block: Array = _street_gaps(NORTH_X, y > 0, keep_main + [Vector2(0.0, 250.0), Vector2(1846.0, 2190.0), Vector2(3480.0, 3600.0)])
    for x: float in MAIN_X:
        main_block.append(Vector2(x - Corner.HQ_PARTNER_W * 0.5 - 8.0 - (26.0 if x == float(MAIN_X[0]) else 0.0), x + Corner.HQ_PARTNER_W * 0.5 + 8.0 + (26.0 if x == float(MAIN_X[0]) else 0.0)))
    sd = _wall(decor, region_id, MAIN_LINE, 0.0, SIZE.x, main_block, sd, Vector2i(2, 4))
    var ave_block: Array = _street_gaps(SOUTH_X, true, keep_ave + [Vector2(3500.0, 3600.0)])
    for x: float in AVE_X:
        ave_block.append(Vector2(x - Corner.HQ_PARTNER_W * 0.5 - 8.0, x + Corner.HQ_PARTNER_W * 0.5 + 8.0))
    sd = _wall(decor, region_id, AVE_LINE, 0.0, SIZE.x, ave_block, sd, Vector2i(2, 4))
    # Mid-block and south rows.
    for b: Vector2 in mid_blocks:
        sd = _wall(decor, region_id, MID_LINE, b.x, b.y, [], sd, Vector2i(int(LOOK[region_id]["floors"][0]), mini(6, int(LOOK[region_id]["floors"][1]))))
    for b: Vector2 in south_blocks:
        sd = _wall(decor, region_id, SOUTH_LINE, b.x, b.y, [], sd, Vector2i(int(LOOK[region_id]["floors"][0]) + 2, int(LOOK[region_id]["floors"][1]) + 3))
    # Trees on the south side of both streets and down the cross streets.
    var crossings: Array = _street_gaps(SOUTH_X, true, [Vector2(0.0, 160.0), Vector2(3440.0, 3600.0)])
    _trees(decor, ROAD_Y + 64.0 + Scenery.WALK_W + 26.0, 120.0, SIZE.x - 120.0, 168.0, crossings + [Vector2(1200.0, 1380.0), Vector2(2860.0, 3040.0)])
    _trees(decor, AVE_Y + 64.0 + Scenery.WALK_W + 26.0, 120.0, SIZE.x - 120.0, 168.0, crossings + [Vector2(1040.0, 1220.0), Vector2(2940.0, 3120.0), Vector2(1900.0, 2160.0)])
    # Bus stops where the buses run (the fronts of the busiest blocks).
    decor.append({"kind": "bus_stop", "pos": Vector2(1290.0, ROAD_Y + 64.0 + Scenery.WALK_W + 22.0), "name": "MAIN ST", "accent": ACCENT[region_id]})
    decor.append({"kind": "bus_stop", "pos": Vector2(2950.0, ROAD_Y + 64.0 + Scenery.WALK_W + 22.0), "name": "MAIN ST", "accent": ACCENT[region_id]})
    decor.append({"kind": "bus_stop", "pos": Vector2(1130.0, AVE_Y + 64.0 + Scenery.WALK_W + 22.0), "name": "NEON AVE", "accent": ACCENT[region_id]})
    decor.append({"kind": "bus_stop", "pos": Vector2(3030.0, AVE_Y + 64.0 + Scenery.WALK_W + 22.0), "name": "NEON AVE", "accent": ACCENT[region_id]})
    _signals(decor, lay["roads"])
    _street_furniture(lay)
    # The metro: an entrance on the corner of the lane and Main Street, so
    # the district's stop is where its streets meet.
    decor.append({"kind": "metro", "pos": Vector2(1960.0, ROAD_Y + 64.0 + Scenery.WALK_W + 96.0), "name": "%s STN" % String(NAME[region_id]), "accent": Color("2f8fd8")})
    decor.append({"kind": "kiosk", "pos": Vector2(2140.0, ROAD_Y + 64.0 + Scenery.WALK_W + 96.0), "name": "NEWS", "accent": ACCENT[region_id], "sd": y})
    # The pocket park behind the metro, in the block between the lane and
    # the 2500 cross street: lawn, trees and benches.
    var park := Rect2(1872.0, 1344.0, 576.0, 240.0)
    (lay["parks"] as Array).append(park)
    lay["grass_zones"] = [{"rect": park, "color": Color("4f8a45")}]
    (lay["forest_zones"] as Array).append({"rect": park.grow(-24.0), "kinds": [0, 2, 0, 1], "density": 0.16})
    var props: Array = lay["props"]
    props.append({"kind": "bench", "pos": Vector2(2000.0, 1580.0)})
    props.append({"kind": "bench", "pos": Vector2(2300.0, 1580.0)})

## Neon Heights: AI labs and chip designers under a skyline of teal glass;
## Nimbus Cloud's server halls and the dish farm north of Tower Row, the
## Nanowafer fab, the GPU hall and two new towers going up south of the
## avenue, and the Heights plaza in front of the offices.
static func _heights() -> Dictionary:
    var lay := _base(HEIGHTS, 151, Color("3d5a4a"))
    var decor: Array = lay["decor"]
    var keep: Array = lay["keep_clear"]
    _skyline(decor, keep, [[180.0, 160.0, 520.0, "spire/teal"], [520.0, 200.0, 640.0, "slant/blue"], [820.0, 180.0, 580.0, "stepped/teal"],
        [1280.0, 220.0, 700.0, "spire/blue"], [1560.0, 200.0, 560.0, "stepped/teal"], [2720.0, 240.0, 760.0, "spire/teal"], [3000.0, 180.0, 560.0, "slant/teal"],
        [3220.0, 160.0, 660.0, "stepped/blue"], [3530.0, 120.0, 480.0, "slant/blue"]], BACK_Y - 20.0)
    decor.append({"kind": "dish", "pos": Vector2(1990.0, 560.0), "big": true})
    decor.append({"kind": "radio_mast", "pos": Vector2(2390.0, 760.0)})
    decor.append({"kind": "data_center", "pos": Vector2(2140.0, 760.0), "w": 300.0, "name": "NIMBUS AI CLOUD", "accent": Color("9f8cff")})
    # South of Neon Avenue: the fab, the GPU hall, new towers going up.
    decor.append({"kind": "fab_hall", "pos": Vector2(1240.0, 2300.0), "w": 520.0, "wall": 110.0, "roof": 90.0, "name": "NANOWAFER FAB  •  3 NM"})
    _tower(decor, 2300.0, 2340.0, 200.0, 360.0, "spire", "teal")
    decor.append({"kind": "data_center", "pos": Vector2(2950.0, 2300.0), "w": 520.0, "name": "MODEL GARDEN  •  GPU HALL", "accent": Color("c6f26b")})
    decor.append({"kind": "lot_crane", "pos": Vector2(3530.0, 2300.0), "h": 230.0, "jib": 120.0})
    # Between the streets: the Heights plaza, food trucks, bikes.
    var plaza := Rect2(2580.0, 1250.0, 760.0, 300.0)
    decor.append({"kind": "food_truck", "pos": Vector2(3190.0, 1400.0), "name": "TENSOR TACOS"})
    decor.append({"kind": "food_truck", "pos": Vector2(1640.0, 2100.0), "name": "NEURAL NOODLES"})
    decor.append({"kind": "bike_rack", "pos": Vector2(820.0, 1250.0), "n": 5, "sd": 3})
    decor.append({"kind": "bike_rack", "pos": Vector2(2620.0, 2000.0), "n": 4, "sd": 6})
    decor.append({"kind": "statue", "pos": Vector2(2960.0, 1360.0), "flip": false})
    lay["plazas"] = [plaza]
    keep.append_array([plaza.grow(20.0)])
    lay["props"] = [
        {"kind": "fountain", "pos": Vector2(2960.0, 1470.0), "radius": 56.0},
        {"kind": "monument", "pos": Vector2(2780.0, 1310.0), "text": "NEON HEIGHTS", "color": Color("b48cff")},
        {"kind": "bench", "pos": Vector2(2720.0, 1470.0)}, {"kind": "bench", "pos": Vector2(3090.0, 1500.0)},
        {"kind": "planter", "pos": Vector2(2640.0, 1290.0)}, {"kind": "planter", "pos": Vector2(3240.0, 1520.0)},
        {"kind": "flag", "pos": Vector2(2600.0, 1540.0), "color": Color("b48cff")}, {"kind": "flag", "pos": Vector2(3320.0, 1540.0), "color": Color("7fe3ff")},
    ]
    _fabric(lay, HEIGHTS, [Vector2(40.0, 680.0), Vector2(800.0, 1720.0)],
        [Vector2(40.0, 680.0), Vector2(800.0, 960.0)], [], [])
    var people: Array = lay["people"]
    _crowd(people, [[2860.0, 1420.0, "right"], [3060.0, 1420.0, "left"], [2780.0, 1520.0, "up"], [3140.0, 1380.0, "left"],
        [2000.0, 1300.0, "up"], [600.0, 1230.0, "right"], [1000.0, 1230.0, "left"], [2160.0, 1230.0, "down"],
        [1900.0, 1960.0, "left"], [3000.0, 1960.0, "right"], [2200.0, 1500.0, "up"]])
    return lay

## Neon Bay Core: the financial district. The tallest towers on the map,
## the charging bull and the markets board, the power-trading floor and the
## heat network's pumping station; the Core plaza between the streets.
static func _core() -> Dictionary:
    var lay := _base(CORE, 157, Color("37524a"))
    var decor: Array = lay["decor"]
    var keep: Array = lay["keep_clear"]
    _skyline(decor, keep, [[200.0, 180.0, 620.0, "stepped/blue"], [560.0, 240.0, 760.0, "spire/blue"], [860.0, 160.0, 600.0, "slant/green"],
        [1280.0, 240.0, 740.0, "stepped/teal"], [1580.0, 200.0, 680.0, "spire/green"], [2080.0, 260.0, 780.0, "spire/blue"], [2340.0, 140.0, 520.0, "slant/teal"],
        [2720.0, 240.0, 720.0, "stepped/green"], [3010.0, 180.0, 640.0, "spire/teal"], [3240.0, 140.0, 560.0, "slant/blue"], [3530.0, 120.0, 520.0, "stepped/blue"]], BACK_Y - 20.0)
    decor.append({"kind": "board", "pos": Vector2(1980.0, 1700.0), "w": 280.0, "h": 72.0, "feed": "btc", "name": "NEON BAY  •  MARKETS", "accent": Color("64ff8c")})
    decor.append({"kind": "bull", "pos": Vector2(3060.0, 1420.0), "flip": true})
    decor.append({"kind": "atm", "pos": Vector2(1560.0, 1290.0)})
    decor.append({"kind": "atm", "pos": Vector2(1620.0, 1290.0)})
    # South of Neon Avenue: the trading floor, the heat network, towers.
    decor.append({"kind": "data_center", "pos": Vector2(1250.0, 2300.0), "w": 640.0, "name": "TRADING FLOOR  •  GRIDWISE", "accent": Color("64ff8c")})
    decor.append({"kind": "turbine_hall", "pos": Vector2(2800.0, 2320.0), "w": 420.0, "wall": 110.0, "roof": 60.0, "name": "CITYLOOP HEAT  •  PUMPS"})
    decor.append({"kind": "chimney", "pos": Vector2(3080.0, 2200.0), "h": 140.0, "phase": 0.7})
    _tower(decor, 2330.0, 2350.0, 200.0, 380.0, "stepped", "green")
    var plaza := Rect2(2580.0, 1250.0, 780.0, 320.0)
    decor.append({"kind": "food_truck", "pos": Vector2(1640.0, 2100.0), "name": "SATOSHI'S SUBS"})
    lay["plazas"] = [plaza]
    lay["lots"] = [Rect2(3110.0, 2170.0, 230.0, 120.0)]
    keep.append_array([plaza.grow(20.0)])
    lay["props"] = [
        {"kind": "fountain", "pos": Vector2(2800.0, 1440.0), "radius": 64.0},
        {"kind": "monument", "pos": Vector2(2760.0, 1310.0), "text": "NEON BAY", "color": Color("64ff8c")},
        {"kind": "bench", "pos": Vector2(2640.0, 1520.0)}, {"kind": "bench", "pos": Vector2(2960.0, 1520.0)}, {"kind": "bench", "pos": Vector2(3240.0, 1520.0)},
        {"kind": "lamp", "pos": Vector2(2620.0, 1290.0)}, {"kind": "lamp", "pos": Vector2(3320.0, 1290.0)},
        {"kind": "flag", "pos": Vector2(2600.0, 1560.0), "color": Color("64ff8c")}, {"kind": "flag", "pos": Vector2(3340.0, 1560.0), "color": Color("ffd84d")},
    ]
    _fabric(lay, CORE, [Vector2(40.0, 680.0), Vector2(800.0, 1500.0)],
        [Vector2(40.0, 680.0), Vector2(800.0, 920.0), Vector2(3460.0, 3560.0)], [], [Vector2(1846.0, 2190.0)])
    var people: Array = lay["people"]
    _crowd(people, [[2700.0, 1400.0, "right"], [2900.0, 1400.0, "left"], [3140.0, 1460.0, "up"], [3240.0, 1380.0, "left"],
        [1560.0, 1350.0, "up"], [1660.0, 1370.0, "up"], [440.0, 1230.0, "right"], [900.0, 1230.0, "left"], [2160.0, 1230.0, "up"],
        [2200.0, 1960.0, "left"], [1500.0, 1960.0, "right"], [3360.0, 1420.0, "left"]])
    return lay

## Neon Foundry: the hardware district. Factory halls and a cooling tower
## along Tower Row, brick lofts and workshops on every street, the
## transformer works' test yard, the refurb shop and container stacks south
## of the avenue, and a little square where the workers eat.
static func _foundry() -> Dictionary:
    var lay := _base(FOUNDRY, 163, Color("4a5248"))
    var decor: Array = lay["decor"]
    var keep: Array = lay["keep_clear"]
    _skyline(decor, keep, [[200.0, 160.0, 460.0, "slant/blue"], [560.0, 200.0, 560.0, "stepped/teal"],
        [2720.0, 200.0, 600.0, "spire/teal"], [3530.0, 120.0, 500.0, "stepped/blue"]], BACK_Y - 20.0)
    decor.append({"kind": "fab_hall", "pos": Vector2(1340.0, 780.0), "w": 520.0, "wall": 120.0, "roof": 90.0, "name": "IRONCLAD POWER  •  PSU LINE"})
    decor.append({"kind": "fab_hall", "pos": Vector2(3100.0, 780.0), "w": 400.0, "wall": 120.0, "roof": 90.0, "name": "MODULAR WORKS  •  RACKS"})
    decor.append({"kind": "cooling_tower", "pos": Vector2(2140.0, 600.0), "w": 180.0, "h": 200.0, "phase": 0.4})
    decor.append({"kind": "chimney", "pos": Vector2(1660.0, 560.0), "h": 200.0, "phase": 1.3})
    decor.append({"kind": "mech_tower", "pos": Vector2(2380.0, 760.0), "cells": 2})
    # Brick lofts and workshops along the north side of Tower Row, between
    # the halls: the district's older streets.
    _wall(decor, FOUNDRY, BACK_Y - 20.0, 680.0, 3460.0, [Vector2(BACK_X0 - 30.0, BACK_X0 + 94.0), Vector2(1060.0, 1620.0), Vector2(1622.0, 1700.0),
        Vector2(1722.0, 1846.0), Vector2(2020.0, 2470.0), Vector2(2454.0, 2546.0), Vector2(2600.0, 2840.0), Vector2(2880.0, 3320.0), Vector2(3364.0, 3460.0)], 300, Vector2i(3, 6))
    # South of Neon Avenue: transformer test yard, refurb shop, containers.
    var yard := Rect2(820.0, 1980.0, 860.0, 320.0)
    for k in range(3):
        decor.append({"kind": "transformer", "pos": Vector2(920.0 + float(k) * 240.0, 2220.0), "level": 2})
    decor.append({"kind": "control_house", "pos": Vector2(1580.0, 2240.0), "w": 160.0, "h": 80.0, "name": "COPPERLINE TEST BAY"})
    decor.append({"kind": "warehouse", "pos": Vector2(2180.0, 2320.0), "w": 460.0, "wall": 100.0, "roof": 90.0, "name": "BOARDWORKS REFURB", "accent": Color("ff9f6b"), "sd": 5})
    decor.append({"kind": "semi", "pos": Vector2(2700.0, 2080.0), "color": Color("2e6ac8"), "len": 92.0})
    for spec: Array in [[2900.0, 2, 3, 61], [3180.0, 2, 2, 62]]:
        decor.append({"kind": "stack", "pos": Vector2(float(spec[0]), 2300.0), "cols": int(spec[1]), "tiers": int(spec[2]), "sd": int(spec[3])})
    # Between the streets: the workers' square, canteen truck, parked vans.
    var square := Rect2(2580.0, 1250.0, 760.0, 290.0)
    decor.append({"kind": "food_truck", "pos": Vector2(3190.0, 1400.0), "name": "FLUX CAPACITOR COFFEE"})
    decor.append({"kind": "laydown", "pos": Vector2(1480.0, 2080.0), "variant": "pallets"})
    lay["plazas"] = [square]
    lay["gravel"] = [yard]
    lay["pavement"] = [{"rect": Rect2(2560.0, 1980.0, 800.0, 360.0), "kind": "concrete"}]
    keep.append_array([square.grow(20.0), yard.grow(20.0)])
    lay["traffic"] = Corner._traffic(ROAD_Y, ["truck", "car", "van", "bus", "car"], ["van", "truck", "car", "car"], 4) \
        + Corner._traffic(AVE_Y, ["truck", "van", "truck", "car"], ["car", "truck", "van"], 3)
    lay["props"] = [
        {"kind": "monument", "pos": Vector2(2900.0, 1310.0), "text": "NEON FOUNDRY", "color": Color("ffb347")},
        {"kind": "bench", "pos": Vector2(2760.0, 1440.0)}, {"kind": "bench", "pos": Vector2(3040.0, 1440.0)},
        {"kind": "planter", "pos": Vector2(2640.0, 1290.0)}, {"kind": "planter", "pos": Vector2(3280.0, 1520.0)},
        {"kind": "flag", "pos": Vector2(2620.0, 1520.0), "color": Color("ffb347")},
    ]
    _fabric(lay, FOUNDRY, [Vector2(40.0, 680.0), Vector2(800.0, 1720.0)],
        [Vector2(40.0, 680.0), Vector2(1880.0, 1940.0), Vector2(3460.0, 3560.0)], [], [])
    var people: Array = lay["people"]
    _crowd(people, [[2860.0, 1380.0, "right"], [2980.0, 1380.0, "left"], [3200.0, 1400.0, "up"], [2000.0, 1300.0, "up"],
        [1000.0, 1230.0, "left"], [2160.0, 1230.0, "down"], [2600.0, 1960.0, "up"], [1900.0, 1960.0, "left"]])
    return lay
