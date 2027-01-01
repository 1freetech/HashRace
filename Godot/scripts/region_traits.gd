extends RefCounted

# What each region is good and bad at.
#
# No place is best at everything. A lot downtown in Neon Bay earns far more
# from offices, diners and AI, but the land, the builders, the wages and the
# power all cost more there. Sage Flats is the other way round: cheap land
# and quick sun, and hardly anybody to rent an office to.
#
# TRAITS holds what a region does to a business on one of its lots, on top of
# the customers it finds there ("fit" in lot_catalog.gd) and the sun (SUN).
# Everything is a multiplier, and a region without an entry is average (1.0):
#   build     what a business and its upgrades cost to build
#   days      how long they take to build
#   upkeep    wages and running costs
#   power     the price of the power they draw
#   research  research points, when your R&D building stands here
#   xp        staff XP, when your training facility stands here
#
# good() and bad() turn the same numbers into the short words the world map,
# the lot menus and the hover cards show, so text and rules can't disagree.

const LotCatalog = preload("res://scripts/lot_catalog.gd")
const Catalog = preload("res://scripts/region_catalog.gd")

const TRAITS := {
    # Neon Bay, the metropolis: everything costs more, and the customers,
    # the labs and the talent are next door.
    "neonheights": {"build": 1.30, "days": 1.15, "upkeep": 1.25, "power": 1.15, "research": 1.20},
    "neoncore": {"build": 1.35, "days": 1.20, "upkeep": 1.30, "power": 1.15, "xp": 1.05},
    "neonfoundry": {"build": 1.20, "upkeep": 1.20, "power": 1.10, "xp": 1.15},
    # The old map.
    "north": {"build": 1.10, "upkeep": 1.05, "research": 1.05},
    "south": {"power": 0.90, "days": 1.20},
    "east": {"build": 0.92, "upkeep": 1.12},
    "northwest": {"build": 1.06, "upkeep": 1.05, "research": 1.10},
    "northeast": {"power": 0.82, "days": 1.10},
    "southwest": {"build": 0.88, "upkeep": 0.90, "days": 1.10},
    "southeast": {"power": 1.06, "days": 0.90},
    # The Westlands towns.
    "polytech": {"research": 1.12, "xp": 1.10, "upkeep": 1.05},
    "westgate": {"build": 1.06, "upkeep": 1.10},
    "ironworks": {"build": 0.90, "days": 0.90, "power": 1.05},
}
const KEYS := ["build", "days", "upkeep", "power", "research", "xp"]

## Sun hours of an average region; solar is good or bad against this.
const SUN_AVERAGE := 0.21
## Lots at or under this land multiple are cheap, at or over the other dear.
const CHEAP_LAND := 2.5
const DEAR_LAND := 8.0
## The words for a business's customers.
const TRADE := {"diner": "diners", "repair": "repair", "office": "offices", "freight": "freight", "greenhouse": "greenhouses",
    "battery": "storage", "ai": "AI", "hosting": "hosting"}

static func value(region_id: String, key: String) -> float:
    return float((TRAITS.get(region_id, {}) as Dictionary).get(key, 1.0))

static func _pct(mult: float) -> int:
    return int(roundf((mult - 1.0) * 100.0))

static func _signed(n: int) -> String:
    return ("+%d%%" % n) if n > 0 else ("-%d%%" % absi(n))

## Everything worth saying about a region: [weight, good?, words].
static func _facts(region_id: String) -> Array:
    var out: Array = []
    var region_lots: Array = LotCatalog.lots(region_id)
    if not region_lots.is_empty():
        for raw in LotCatalog.BUSINESSES:
            var b: Dictionary = raw
            var n := _pct(float((b["fit"] as Dictionary).get(region_id, 1.0)))
            if n != 0 and TRADE.has(String(b["id"])):
                out.append([absi(n), n > 0, "%s %s" % [String(TRADE[String(b["id"])]), _signed(n)]])
        var sun := _pct(float(LotCatalog.SUN.get(region_id, SUN_AVERAGE)) / SUN_AVERAGE)
        if absi(sun) >= 10:
            out.append([absi(sun), sun > 0, "solar %s" % _signed(sun)])
        var words := {"build": "building costs", "days": "build time", "upkeep": "wages", "power": "power price"}
        for key: String in words:
            var n := _pct(value(region_id, key))
            if n != 0:
                out.append([absi(n), n < 0, "%s %s" % [String(words[key]), _signed(n)]])
        for pair in [["research", "R&D lab"], ["xp", "staff training"]]:
            var n := _pct(value(region_id, String(pair[0])))
            if n != 0:
                out.append([absi(n) + 20, n > 0, "%s %s" % [String(pair[1]), _signed(n)]])
        var land := 0.0
        for l in region_lots:
            land += float((l as Dictionary).get("mult", 1.0)) / float(region_lots.size())
        if land <= CHEAP_LAND:
            out.append([60, true, "cheap land (x%.1f)" % land])
        elif land >= DEAR_LAND:
            out.append([60, false, "dear land (x%.0f)" % land])
    # Claims and parcels for mining sites have their own terms.
    var sites: Array = Catalog.sites_in(region_id)
    if not sites.is_empty():
        var low := 9.0
        var up := -1.0
        var down := 1.0
        var dear := 0.0
        for i in sites:
            var d: Dictionary = Catalog.site_def(int(i))
            low = minf(low, float(d.get("power", 1.0)))
            up = maxf(up, float(d.get("uptime", 0.0)))
            down = minf(down, float(d.get("uptime", 0.0)))
            dear = maxf(dear, float(d.get("capex", 1.0)))
        if _pct(low) < 0:
            out.append([absi(_pct(low)), true, "site power up to %d%% cheaper" % absi(_pct(low))])
        if up >= 0.004:
            out.append([12, true, "site uptime up to +%.1f%%" % (up * 100.0)])
        if down <= -0.004:
            out.append([14, false, "site uptime as low as -%.1f%%" % (absf(down) * 100.0)])
        if _pct(dear) >= 4:
            out.append([_pct(dear), false, "site building up to %d%% dearer" % _pct(dear)])
    if region_id == Catalog.CENTER:
        out.append([20, true, "banks, rivals and your HQ in one place"])
        out.append([20, false, "no lots for a business"])
    return out

static func _pick(region_id: String, good_ones: bool, most: int) -> Array:
    var rows: Array = _facts(region_id).filter(func(f: Array) -> bool: return bool(f[1]) == good_ones)
    rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
    var out: Array = []
    for f in rows.slice(0, most):
        out.append(String(f[2]))
    return out

## The region's strong points, biggest first ("offices +110%").
static func good(region_id: String, most: int = 99) -> Array:
    return _pick(region_id, true, most)

## Its weak points, biggest first ("building costs +35%").
static func bad(region_id: String, most: int = 99) -> Array:
    return _pick(region_id, false, most)

static func line(words: Array) -> String:
    return ", ".join(PackedStringArray(words))
