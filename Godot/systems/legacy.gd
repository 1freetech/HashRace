extends RefCounted
## v0.225 Legacy: milestones you earn in any campaign, kept in a profile on
## this computer (user://hashrace_legacy.json) and carried into every new
## campaign. Each milestone unlocks something: vehicles at the dealer, extra
## logos and palettes, founding charters and market scenarios on the setup
## screen. A campaign's scorecard grades the run when it ends.

const FILE := "user://hashrace_legacy.json"
## Tests point the profile somewhere else so they never touch a player's.
static var path_override := ""

## id: name, how to earn it, what it unlocks.
const MILESTONES := [
    {"id": "first_ipo", "name": "Ring the Bell", "how": "Take your company public.", "unlocks": ["pal_legacy"]},
    {"id": "first_buyout", "name": "Corporate Appetite", "how": "Buy out or merge with a rival company.", "unlocks": ["veh_grand"]},
    {"id": "three_buyouts", "name": "Consolidator", "how": "Absorb three rival companies in one campaign.", "unlocks": ["ch_raider", "sc_hashwar"]},
    {"id": "fend_off", "name": "Poison Pill", "how": "Defeat a hostile takeover bid for your company.", "unlocks": ["ch_fortress"]},
    {"id": "halving_in_debt", "name": "Leveraged Survivor", "how": "Get through a halving while you owe more than you hold in cash.", "unlocks": ["sc_winter"]},
    {"id": "award_sweep", "name": "Clean Sweep", "how": "Win five or more league awards in one season.", "unlocks": ["veh_hyper"]},
    {"id": "road_warrior", "name": "Road Warrior", "how": "Complete 25 service runs.", "unlocks": ["veh_heavy"]},
    {"id": "logistics", "name": "Freight Empire", "how": "Found a logistics company from your truck fleet.", "unlocks": ["ch_freight"]},
    {"id": "repair_co", "name": "Field Service", "how": "Found a mobile hashboard repair company.", "unlocks": ["ch_repair"]},
    {"id": "objective", "name": "Mission Accomplished", "how": "Complete a campaign's victory objective.", "unlocks": ["sc_supercycle"]},
    {"id": "exahash", "name": "Exahash Club", "how": "Run 1 EH/s (1,000,000 TH/s) of your own hashrate.", "unlocks": ["logo_legacy"]},
    {"id": "unicorn", "name": "Unicorn", "how": "Reach a company value of $1 billion.", "unlocks": ["ch_public"]},
    {"id": "best_year", "name": "Banner Year", "how": "Earn $25 million of profit in one calendar year.", "unlocks": ["pal_gold"]},
    {"id": "finish", "name": "Long Haul", "how": "Play a campaign to the end of its calendar.", "unlocks": ["logo_veteran"]},
]

## What each unlock is, for the profile screen.
const UNLOCKS := {
    "veh_grand": {"kind": "vehicle", "name": "Luxury Grand Tourer at the dealer"},
    "veh_hyper": {"kind": "vehicle", "name": "Hypercar at the dealer"},
    "veh_heavy": {"kind": "vehicle", "name": "Heavy-Duty Crew Truck at the dealer"},
    "pal_legacy": {"kind": "palette", "name": "Logo palettes: Opening Bell and Ticker"},
    "pal_gold": {"kind": "palette", "name": "Logo palettes: Bullion and Black Gold"},
    "logo_legacy": {"kind": "logo", "name": "Logos: Exahash Crown and Laurel"},
    "logo_veteran": {"kind": "logo", "name": "Logos: Veteran Star and Freight Wheel"},
    "ch_freight": {"kind": "charter", "name": "Founding charter: Freight Heritage"},
    "ch_repair": {"kind": "charter", "name": "Founding charter: Repair Shop Roots"},
    "ch_raider": {"kind": "charter", "name": "Founding charter: Corporate Raider"},
    "ch_fortress": {"kind": "charter", "name": "Founding charter: Fortress Board"},
    "ch_public": {"kind": "charter", "name": "Founding charter: Public Pedigree"},
    "sc_winter": {"kind": "scenario", "name": "Market scenario: Long Winter"},
    "sc_supercycle": {"kind": "scenario", "name": "Market scenario: Supercycle"},
    "sc_hashwar": {"kind": "scenario", "name": "Market scenario: Hash War"},
}

## Founding charters: how a new campaign starts. "standard" is always open.
const CHARTERS := {
    "standard": {"name": "Standard", "unlock": "", "blurb": "Start as the company you picked."},
    "freight": {"name": "Freight Heritage", "unlock": "ch_freight", "blurb": "Start with a box truck and a cargo van, and found a logistics company with half the trucks."},
    "repair": {"name": "Repair Shop Roots", "unlock": "ch_repair", "blurb": "Start with a cargo van and a level 1 training facility: the repair company is one step away."},
    "raider": {"name": "Corporate Raider", "unlock": "ch_raider", "blurb": "Start with $5M more cash and $5M more debt, and rival buyouts cost 10% less."},
    "fortress": {"name": "Fortress Board", "unlock": "ch_fortress", "blurb": "A staggered board: hostile bidders need 10 points more of your stock to bid."},
    "public": {"name": "Public Pedigree", "unlock": "ch_public", "blurb": "Start with brand reputation 45 and half-price IPO fees."},
}
const CHARTER_ORDER := ["standard", "freight", "repair", "raider", "fortress", "public"]

## Scenario markets the setup screen adds once unlocked.
const SCENARIOS := {
    "winter": {"name": "Long Winter", "unlock": "sc_winter"},
    "supercycle": {"name": "Supercycle", "unlock": "sc_supercycle"},
    "hashwar": {"name": "Hash War", "unlock": "sc_hashwar"},
}

static func path() -> String:
    return path_override if path_override != "" else FILE

static func load_profile() -> Dictionary:
    var out := {"earned": {}, "runs": []}
    if not FileAccess.file_exists(path()):
        return out
    var f := FileAccess.open(path(), FileAccess.READ)
    if f == null:
        return out
    var data: Variant = JSON.parse_string(f.get_as_text())
    if data is Dictionary:
        out["earned"] = (data as Dictionary).get("earned", {}) if (data as Dictionary).get("earned", {}) is Dictionary else {}
        out["runs"] = (data as Dictionary).get("runs", []) if (data as Dictionary).get("runs", []) is Array else []
    return out

static func save_profile(profile: Dictionary) -> void:
    var f := FileAccess.open(path(), FileAccess.WRITE)
    if f != null:
        f.store_string(JSON.stringify(profile, "  "))

static func milestone(id: String) -> Dictionary:
    for m in MILESTONES:
        if String(m["id"]) == id:
            return m
    return {}

static func earned(profile: Dictionary, id: String) -> bool:
    return (profile.get("earned", {}) as Dictionary).has(id)

static func unlocked(profile: Dictionary, unlock: String) -> bool:
    if unlock == "":
        return true
    for m in MILESTONES:
        if (m["unlocks"] as Array).has(unlock) and earned(profile, String(m["id"])):
            return true
    return false

## Which milestone opens an unlock (for "earn X to unlock" hints).
static func source_of(unlock: String) -> Dictionary:
    for m in MILESTONES:
        if (m["unlocks"] as Array).has(unlock):
            return m
    return {}

## Records a milestone; returns false if it was already earned.
static func earn(profile: Dictionary, id: String, company: String, day: float) -> bool:
    if earned(profile, id) or milestone(id).is_empty():
        return false
    (profile["earned"] as Dictionary)[id] = {"company": company, "day": day, "date": Time.get_date_string_from_system()}
    save_profile(profile)
    return true

static func unlocked_list(profile: Dictionary) -> Array:
    var out: Array = []
    for k in UNLOCKS.keys():
        if unlocked(profile, String(k)):
            out.append(String(k))
    return out

# --- the scorecard -------------------------------------------------------------

## Points for a run from its stats (all plain numbers):
## value, peak_th, best_year, awards, buyouts, defended, halvings, ipo,
## objective, runs_done, fleet_cos, taken_over.
static func score(stats: Dictionary) -> int:
    var pts := 0.0
    pts += clampf(log(maxf(1.0, float(stats.get("value", 0.0))) / 1.0e6) / log(10.0), 0.0, 4.0) * 120.0
    pts += clampf(log(maxf(1.0, float(stats.get("peak_th", 0.0))) / 1.0e3) / log(10.0), 0.0, 4.0) * 60.0
    pts += clampf(float(stats.get("best_year", 0.0)) / 5.0e6, 0.0, 10.0) * 12.0
    pts += minf(float(stats.get("awards", 0)), 30.0) * 8.0
    pts += minf(float(stats.get("buyouts", 0)), 9.0) * 25.0
    pts += minf(float(stats.get("defended", 0)), 5.0) * 20.0
    pts += minf(float(stats.get("halvings", 0)), 6.0) * 30.0
    pts += 40.0 if bool(stats.get("ipo", false)) else 0.0
    pts += 150.0 if bool(stats.get("objective", false)) else 0.0
    pts += minf(float(stats.get("runs_done", 0)), 100.0) * 1.0
    pts += float(stats.get("fleet_cos", 0)) * 35.0
    if bool(stats.get("taken_over", false)):
        pts *= 0.6
    return int(roundf(pts))

static func grade(points: int) -> String:
    if points >= 1100:
        return "S"
    if points >= 800:
        return "A"
    if points >= 550:
        return "B"
    if points >= 300:
        return "C"
    return "D"

## Adds a finished run to the profile's history (newest first, last 20).
static func record_run(profile: Dictionary, entry: Dictionary) -> void:
    var runs: Array = profile.get("runs", [])
    runs.push_front(entry)
    while runs.size() > 20:
        runs.pop_back()
    profile["runs"] = runs
    save_profile(profile)
