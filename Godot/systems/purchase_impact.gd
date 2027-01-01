extends RefCounted
## v0.232 What every purchase does for the company and its people. Pure
## rules: no scene or state.
##
## The company has nine departments (the staff specialties). A department's
## rating is its people plus its GEAR: points from everything the company
## owns. Gear is worked out from what you hold right now, so it makes no
## difference how a thing was bought, and selling it takes the points away.
##
##   gear = GEAR_CAP x (1 - e^(-points / GEAR_CAP))
##
## Every purchase therefore always adds something, but the tenth copy adds
## far less than the first, and gear alone never makes a department elite.
## The rating then works through the same bounded levers as staff
## (franchise_staff.gd team_effects): uptime, faults, power, interest, build
## time, XP, security and research.
##
## The people gain too. The first time a kind of thing arrives, the person
## who runs that department takes it over and gains +1 in the matching skill
## for good; every later one gives them hands-on XP.

const FStaff = preload("res://systems/franchise_staff.gd")

const GEAR_CAP := 14.0
## Points for one of each shop item, by department.
const ITEMS := {
    "asic_gen1": {"mining_ops": 0.4},
    "asic_s19": {"mining_ops": 0.6},
    "asic_s21": {"mining_ops": 0.8, "semiconductor": 0.3},
    "asic_hydro": {"mining_ops": 0.9, "mechanical": 0.4},
    "ai_rack_system": {"semiconductor": 2.4, "network": 1.2},
    "backup_gen": {"electrical": 1.6, "mining_ops": 0.8},
    "battery": {"electrical": 2.2, "finance": 0.6},
    "coal_plant": {"electrical": 2.6, "mechanical": 1.0},
    "container": {"mining_ops": 0.8, "construction": 0.5},
    "core_switch": {"network": 1.8, "cybersecurity": 0.6},
    "diesel_generator": {"electrical": 1.4, "mechanical": 0.8},
    "dry_cooler": {"mechanical": 1.8},
    "electrical_substation": {"electrical": 2.6, "construction": 0.6},
    "fiber": {"network": 2.0},
    "fire_system": {"cybersecurity": 1.0, "mechanical": 0.8},
    "fuel_tank": {"mechanical": 0.8, "electrical": 0.4},
    "gas_turbine": {"electrical": 2.0, "mechanical": 1.4},
    "geothermal_generator": {"electrical": 2.6, "construction": 1.2},
    "hydro_loop": {"mechanical": 2.4, "semiconductor": 0.8},
    "hydro_turbine": {"electrical": 2.4, "mechanical": 1.2},
    "hydrogen_fuel_cell": {"electrical": 2.0, "semiconductor": 1.0},
    "immersion_tank": {"mechanical": 2.0, "semiconductor": 0.6},
    "kva_transformer": {"electrical": 1.4},
    "lpg_generator": {"electrical": 1.4, "mechanical": 0.8},
    "methane_generator": {"electrical": 1.6, "mechanical": 0.8},
    "microturbine": {"electrical": 1.2, "mechanical": 0.8},
    "modular_dc": {"mining_ops": 1.6, "construction": 1.2},
    "monitoring": {"network": 1.4, "mining_ops": 1.0},
    "nuclear_smr": {"electrical": 3.6, "leadership": 1.6},
    "oil_field": {"electrical": 1.4, "finance": 1.4},
    "pdu": {"electrical": 1.0, "network": 0.4},
    "pump_skid": {"mechanical": 1.4},
    "repair_lab": {"mechanical": 1.8, "semiconductor": 0.8},
    "security": {"cybersecurity": 2.6},
    "semi_deal": {"semiconductor": 2.8, "finance": 0.8},
    "solar_array": {"electrical": 1.6, "finance": 0.6},
    "spares": {"mechanical": 0.8, "mining_ops": 0.6},
    "switchgear": {"electrical": 1.8},
    "thermal_camera": {"mechanical": 0.8, "electrical": 0.6},
    "transformer_1mw": {"electrical": 1.2},
    "transformer_5mw": {"electrical": 2.0},
    "warehouse": {"mining_ops": 1.8, "construction": 1.0},
    "wind_farm": {"electrical": 2.2, "finance": 0.6},
}
const VEHICLES := {
    "motorcycle": {"mining_ops": 0.4}, "hatch": {"mining_ops": 0.5}, "car": {"leadership": 0.6},
    "pickup": {"mining_ops": 0.8, "construction": 0.4}, "suv": {"leadership": 1.0}, "ev": {"leadership": 0.8, "electrical": 0.4},
    "sports": {"leadership": 1.0, "finance": 0.3}, "grand": {"finance": 1.6, "leadership": 0.8}, "hyper": {"leadership": 1.8, "finance": 1.2},
    "van": {"mechanical": 1.0, "network": 0.4}, "heavy": {"construction": 1.4, "electrical": 0.6}, "boxtruck": {"mining_ops": 1.2, "construction": 0.4},
}
const ROBOTS := {
    "patch": {"cybersecurity": 1.4, "mining_ops": 0.8}, "steward": {"mining_ops": 1.2, "finance": 0.6},
    "foreman": {"construction": 1.6, "mechanical": 1.2}, "haulmark": {"mechanical": 2.0, "construction": 1.6},
    "overseer": {"network": 1.8, "cybersecurity": 1.4, "mining_ops": 1.2}, "paragon": {"leadership": 2.2, "mining_ops": 1.8, "semiconductor": 1.0},
}
## Per level of a business on a lot.
const BUSINESSES := {
    "diner": {"leadership": 0.5}, "repair": {"mechanical": 1.2}, "office": {"leadership": 0.8, "finance": 0.6},
    "freight": {"construction": 1.0, "mining_ops": 0.4}, "greenhouse": {"mechanical": 0.9}, "solar": {"electrical": 1.0},
    "battery": {"electrical": 0.9, "finance": 0.4}, "ai": {"semiconductor": 1.2, "network": 0.8}, "hosting": {"network": 0.7, "finance": 0.5},
    "training": {"leadership": 1.0}, "rnd": {"semiconductor": 2.4},
}
const PARTNERS := {
    "utility": {"electrical": 1.6}, "land": {"construction": 1.4}, "infra": {"construction": 1.6}, "semi": {"semiconductor": 2.0},
    "finance": {"finance": 2.0}, "food": {"leadership": 0.9}, "sports": {"leadership": 1.2}, "energy": {"electrical": 1.8}, "treasury": {"finance": 1.6},
}
## Everything else you can pay for, one each.
const OTHER := {
    "site": {"construction": 1.0, "leadership": 0.4}, "lot": {"construction": 0.5}, "landmark": {"leadership": 2.0, "finance": 1.2}, "module": {"construction": 0.35, "mining_ops": 0.35},
    "cooling": {"mechanical": 2.4}, "company": {"leadership": 2.4, "finance": 1.6}, "stake": {"finance": 0.8},
    "pool": {"network": 2.4, "cybersecurity": 0.8}, "chip_lab": {"semiconductor": 2.4}, "maker": {"finance": 1.2, "leadership": 1.0},
    "fleet_co": {"leadership": 1.0, "finance": 0.6}, "tech": {"semiconductor": 1.0, "network": 0.6},
}
## Miners, by the size of the fleet, and grid capacity, by the megawatt:
## each one counts, on a curve.
const FLEET_POINTS := 1.7
const GRID_POINTS := 1.4
## A machine at this J/TH or worse teaches the silicon team nothing.
const EFFICIENCY_BASE := 34.0

## What each department's rating changes, in plain words.
const LEVERS := {
    "mining_ops": "more uptime", "electrical": "more uptime, fewer faults", "semiconductor": "faster research, lower power bill",
    "network": "more uptime", "mechanical": "fewer faults", "finance": "cheaper debt", "construction": "faster, cheaper building",
    "leadership": "staff learn faster", "cybersecurity": "fewer security incidents",
}

## Points for one unit of a ledger key ("item:solar_array", "vehicle:van"...).
static func points(key: String) -> Dictionary:
    var group := key.get_slice(":", 0)
    var id := key.get_slice(":", 1)
    match group:
        "item":
            return ITEMS.get(id, {"mining_ops": 0.5})
        "vehicle":
            return VEHICLES.get(id, {"leadership": 0.5})
        "robot":
            return ROBOTS.get(id, {"mining_ops": 1.0})
        "biz":
            return BUSINESSES.get(id.get_slice("@", 0), {"finance": 0.5})
        "partner":
            return PARTNERS.get(id, {"leadership": 0.8})
    return OTHER.get(group, {})

## The points one line of the ledger is worth, all units together.
static func line_points(key: String, n: float) -> Dictionary:
    if n <= 0.0:
        return {}
    if key == "fleet":
        return {"mining_ops": FLEET_POINTS * log(1.0 + n) / log(10.0)}
    if key == "grid":
        return {"electrical": GRID_POINTS * log(1.0 + n) / log(10.0)}
    if key == "best_jth":
        # The most efficient machine in your racks: n is its J/TH.
        return {"semiconductor": 3.0 * clampf((EFFICIENCY_BASE - n) / 24.0, 0.0, 1.0)}
    var out := {}
    var per := points(key)
    for dept in per:
        out[dept] = float(per[dept]) * n
    return out

static func raw(ledger: Dictionary) -> Dictionary:
    var out := {}
    for key in ledger:
        var pts := line_points(String(key), float(ledger[key]))
        for dept in pts:
            out[dept] = float(out.get(dept, 0.0)) + float(pts[dept])
    return out

static func curve(p: float) -> float:
    return GEAR_CAP * (1.0 - exp(-maxf(0.0, p) / GEAR_CAP))

## Rating points each department gets from what the company owns.
static func gear(ledger: Dictionary) -> Dictionary:
    var r := raw(ledger)
    var out := {}
    for dept in FStaff.SPECIALTY_ORDER:
        out[dept] = curve(float(r.get(dept, 0.0)))
    return out

## What buying `key` (n more) would add to each department now.
static func gain(ledger: Dictionary, key: String, n: float = 1.0) -> Dictionary:
    var before := gear(ledger)
    var next := ledger.duplicate()
    if key == "best_jth":
        next[key] = minf(float(ledger.get(key, 999.0)), n)
    else:
        next[key] = float(ledger.get(key, 0.0)) + n
    var after := gear(next)
    var out := {}
    for dept in after:
        var d := float(after[dept]) - float(before[dept])
        if d > 0.0:
            out[dept] = d
    return out

## "Electrical +1.4, Finance +0.5" (biggest first).
static func gain_text(g: Dictionary, limit: int = 3) -> String:
    var keys := g.keys()
    keys.sort_custom(func(a, b) -> bool: return float(g[a]) > float(g[b]))
    var parts: Array[String] = []
    for dept in keys.slice(0, limit):
        var v := float(g[dept])
        parts.append("%s +%s" % [dept_name(String(dept)).trim_suffix(" Engineering"), ("%.1f" % v) if v >= 0.05 else "%.2f" % maxf(0.01, v)])
    return ", ".join(parts)

static func dept_name(dept: String) -> String:
    return String((FStaff.SPECIALTIES.get(dept, {"name": dept.capitalize()}) as Dictionary)["name"])

## The department a thing belongs to: whoever runs it takes the thing over.
static func home(key: String) -> String:
    var pts := line_points(key, 1.0)
    var best := "mining_ops"
    var most := -1.0
    for dept in pts:
        if float(pts[dept]) > most:
            most = float(pts[dept])
            best = String(dept)
    return best

## The skill that grows when the department gets new kit.
static func skill_for(dept: String) -> String:
    return String((FStaff.SPECIALTIES[dept] as Dictionary)["primary"])

## Who takes it over: the department's own person with the most to learn, or
## the best all-rounder at it when the department has nobody.
static func operator(staff: Array, dept: String) -> Dictionary:
    var attr := skill_for(dept)
    var mine: Dictionary = {}
    var any: Dictionary = {}
    for raw_emp in staff:
        var emp: Dictionary = raw_emp
        var v := int((emp["attrs"] as Dictionary)[attr])
        if String(emp["specialty"]) == dept and (mine.is_empty() or v < int((mine["attrs"] as Dictionary)[attr])):
            mine = emp
        if any.is_empty() or v > int((any["attrs"] as Dictionary)[attr]):
            any = emp
    return mine if not mine.is_empty() else any

## Hands-on XP for a repeat purchase.
const REPEAT_XP := 30.0

## A rival's gear, from what it is known to run. The same curve as yours.
static func rival_ledger(rival: Dictionary) -> Dictionary:
    var out := {"fleet": float(rival.get("machines", 0)), "grid": float(rival.get("mw", 0.0))}
    out["module"] = float(rival.get("mw", 0.0)) / 2.5
    out["tech"] = float(rival.get("tech_level", 0))
    return out

## The company's overall rating: the average of its nine departments.
static func company_rating(ratings: Dictionary) -> float:
    var t := 0.0
    for dept in FStaff.SPECIALTY_ORDER:
        t += float(ratings.get(dept, FStaff.CONTRACTOR_RATING))
    return t / float(FStaff.SPECIALTY_ORDER.size())

static func company_grade(r: float) -> String:
    for g in [[85.0, "A+"], [78.0, "A"], [71.0, "B+"], [64.0, "B"], [57.0, "C+"], [50.0, "C"]]:
        if r >= float(g[0]):
            return String(g[1])
    return "D"
