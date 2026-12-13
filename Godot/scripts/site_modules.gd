extends RefCounted
class_name HashRaceSiteModules

# v0.193 West Frontier mining sites.
#
# A site grows from its first 1 MW container to a hard 10 GW cap. Every
# purchase builds exactly one module. Module size scales with the site: as
# the site's total MW crosses a tier threshold, bigger containers/pods and
# bigger halls unlock, so a 10 GW campus is ~20-40 modules instead of 10,000.
#
# Two build styles:
#   MODULAR - containers and pods. Cheap per unit, fast, mines as soon as each
#             one lands, can be demolished for salvage. Higher cost per MW,
#             weaker cooling (slightly higher power use, a bit less uptime).
#   HALL    - one big building. Big upfront cost and long build, mines nothing
#             until finished, but cheaper per MW, denser land use and better
#             cooling at scale.

const SITE_CAP_MW := 10000.0
## MW a site can energize before it needs a substation upgrade.
const STARTING_GRID_LIMIT_MW := 10.0
## Substation steps ordered from the East port transformer yard.
const GRID_STEPS: Array = [
    {"limit_mw": 50.0, "cost_per_mw": 42000.0, "lead_days": 150.0, "name": "69 kV substation"},
    {"limit_mw": 250.0, "cost_per_mw": 38000.0, "lead_days": 240.0, "name": "138 kV substation"},
    {"limit_mw": 1000.0, "cost_per_mw": 34000.0, "lead_days": 365.0, "name": "345 kV substation"},
    {"limit_mw": 3000.0, "cost_per_mw": 31000.0, "lead_days": 540.0, "name": "345 kV double bank"},
    {"limit_mw": 10000.0, "cost_per_mw": 28000.0, "lead_days": 730.0, "name": "765 kV gigasite yard"},
]
## Single modules at or above this size need a large-load permit (South).
const PERMIT_THRESHOLD_MW := 100.0

const TIERS: Array = [
    {"name": "STARTER", "unlock_mw": 0.0,
        "modular": {"label": "1 MW container", "mw": 1.0, "cost_per_mw": 220000.0, "days": 21.0},
        "hall": {"label": "5 MW steel shed", "mw": 5.0, "cost_per_mw": 168000.0, "days": 120.0}},
    {"name": "INDUSTRIAL", "unlock_mw": 10.0,
        "modular": {"label": "2.5 MW hydro container", "mw": 2.5, "cost_per_mw": 210000.0, "days": 30.0},
        "hall": {"label": "25 MW mining hall", "mw": 25.0, "cost_per_mw": 158000.0, "days": 180.0}},
    {"name": "CAMPUS", "unlock_mw": 100.0,
        "modular": {"label": "10 MW container pod", "mw": 10.0, "cost_per_mw": 200000.0, "days": 45.0},
        "hall": {"label": "100 MW hall", "mw": 100.0, "cost_per_mw": 148000.0, "days": 270.0}},
    {"name": "MEGA", "unlock_mw": 1000.0,
        "modular": {"label": "50 MW pod row", "mw": 50.0, "cost_per_mw": 190000.0, "days": 60.0},
        "hall": {"label": "500 MW mega-hall", "mw": 500.0, "cost_per_mw": 138000.0, "days": 365.0}},
]

## MW per acre of land each style needs.
const LAND_DENSITY := {"modular": 5.0, "hall": 8.0}
## Relative power use: halls cool better than containers.
const STYLE_POWER_FACTOR := {"modular": 1.03, "hall": 0.97}
## Uptime change per style (containers suffer more in heat waves).
const STYLE_UPTIME := {"modular": -0.004, "hall": 0.006}
## Machine slots each energized MW adds (about 3 kW per miner).
const SLOTS_PER_MW := 300
## Salvage share returned when a modular unit is demolished.
const SALVAGE_SHARE := 0.25

static func highest_tier(site_mw: float) -> int:
    var best := 0
    for i in range(TIERS.size()):
        if site_mw >= float(TIERS[i]["unlock_mw"]):
            best = i
    return best

static func option(tier: int, style: String) -> Dictionary:
    var t: Dictionary = TIERS[clampi(tier, 0, TIERS.size() - 1)]
    return t[style]

## Every module the site can buy right now (smaller sizes stay available).
static func options_for(site_mw: float) -> Array:
    var out: Array = []
    for tier in range(highest_tier(site_mw) + 1):
        for style in ["modular", "hall"]:
            var o: Dictionary = option(tier, style).duplicate()
            o["tier"] = tier
            o["style"] = style
            o["tier_name"] = String(TIERS[tier]["name"])
            out.append(o)
    return out

static func acres_for(mw: float, style: String) -> float:
    return mw / float(LAND_DENSITY.get(style, 5.0))

static func slots_for(mw: float) -> int:
    return int(roundf(mw * float(SLOTS_PER_MW)))

## Next substation step above the current limit, or {} at the 10 GW yard.
static func next_grid_step(current_limit_mw: float) -> Dictionary:
    for step in GRID_STEPS:
        if float(step["limit_mw"]) > current_limit_mw + 0.01:
            return step
    return {}

static func format_mw(mw: float) -> String:
    if mw >= 1000.0:
        return "%.2f GW" % (mw / 1000.0)
    if mw >= 10.0:
        return "%.0f MW" % mw
    return "%.1f MW" % mw
