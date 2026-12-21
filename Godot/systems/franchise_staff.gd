extends RefCounted
## Franchise staff: employees, ratings, development and careers. Pure data and
## maths (no scene or UI), driven by the world's franchise layer.
##
## Every employee has ten attributes (0-99), a specialty, an overall rating
## (OVR) computed from the attributes that matter for that specialty, and a
## potential rating (POT). XP buys attribute points: 100 XP a point up to the
## employee's potential, more above it, so potential sets the expected ceiling
## and the speed of growth without fixing the outcome. Potential itself moves
## a little every season with training and results.
##
## Ratings feed the company through bounded team effects (team_effects):
## staff improve uptime, reliability, research and costs within realistic
## limits. They never change machine specs or bypass power limits.

const ATTRIBUTES := ["electrical", "diagnostics", "networking", "mechanical", "research",
    "operations", "finance", "construction", "leadership", "security"]
const ATTRIBUTE_NAMES := {
    "electrical": "Electrical engineering", "diagnostics": "ASIC diagnostics",
    "networking": "Networking", "mechanical": "Cooling + mechanical",
    "research": "Research", "operations": "Operational efficiency",
    "finance": "Finance", "construction": "Construction",
    "leadership": "Leadership", "security": "Cybersecurity",
}

## Specialty -> the attributes that make up its OVR (primary counts triple,
## secondaries count 1.5) and its title ladder.
const SPECIALTIES := {
    "mining_ops": {"name": "Mining Operations", "primary": "operations", "secondary": ["diagnostics", "electrical"],
        "effect": "Higher uptime and productivity",
        "titles": ["Junior Technician", "Mining Technician", "Senior Mining Engineer", "Director of Mining Operations", "Chief Operating Officer"]},
    "electrical": {"name": "Electrical Engineering", "primary": "electrical", "secondary": ["diagnostics", "construction"],
        "effect": "Power distribution reliability: fewer equipment faults",
        "titles": ["Junior Electrician", "Electrical Engineer", "Senior Electrical Engineer", "Director of Power Systems", "Chief Power Officer"]},
    "semiconductor": {"name": "Semiconductor Engineering", "primary": "research", "secondary": ["diagnostics", "electrical"],
        "effect": "Research: firmware tuning and patents that cut fleet power",
        "titles": ["Junior Chip Designer", "Semiconductor Engineer", "Senior Chip Architect", "Director of Silicon", "Chief Technology Officer"]},
    "network": {"name": "Network Engineering", "primary": "networking", "secondary": ["security", "operations"],
        "effect": "Less connectivity downtime: uptime",
        "titles": ["Junior Network Tech", "Network Engineer", "Senior Network Engineer", "Director of Networks", "Chief Information Officer"]},
    "mechanical": {"name": "Mechanical Engineering", "primary": "mechanical", "secondary": ["operations", "construction"],
        "effect": "Cooling reliability: fewer faults, smaller heat derates",
        "titles": ["Junior Mechanic", "Mechanical Engineer", "Senior Thermal Engineer", "Director of Cooling", "Chief Engineering Officer"]},
    "finance": {"name": "Finance", "primary": "finance", "secondary": ["leadership", "operations"],
        "effect": "Cheaper debt and better capital management",
        "titles": ["Junior Analyst", "Financial Analyst", "Senior Treasury Manager", "Director of Finance", "Chief Financial Officer"]},
    "construction": {"name": "Construction Engineering", "primary": "construction", "secondary": ["electrical", "mechanical"],
        "effect": "Faster, cheaper facility builds",
        "titles": ["Junior Site Engineer", "Construction Engineer", "Senior Project Engineer", "Director of Construction", "Chief Infrastructure Officer"]},
    "leadership": {"name": "Leadership", "primary": "leadership", "secondary": ["operations", "finance"],
        "effect": "Faster employee development and better retention",
        "titles": ["Team Lead", "Operations Manager", "Senior Manager", "Vice President", "Chief Executive Officer"]},
    "cybersecurity": {"name": "Cybersecurity", "primary": "security", "secondary": ["networking", "research"],
        "effect": "Fewer security incidents",
        "titles": ["Junior Security Analyst", "Security Engineer", "Senior Security Engineer", "Director of Security", "Chief Security Officer"]},
}
const SPECIALTY_ORDER := ["mining_ops", "electrical", "semiconductor", "network", "mechanical",
    "finance", "construction", "leadership", "cybersecurity"]

## Rating a specialty falls back to when nobody covers it (outside contractors).
const CONTRACTOR_RATING := 45.0
const XP_PER_POINT := 100
const MAX_RATING := 99
const RETIRE_AGE_MIN := 60
const RETIRE_AGE_MAX := 68

## Training facilities: purchasable infrastructure that multiplies XP.
const FACILITIES := [
    {"level": 0, "name": "No training facility", "cost": 0.0, "mult": 0.85},
    {"level": 1, "name": "Training Room", "cost": 25000.0, "mult": 1.00},
    {"level": 2, "name": "Technical Laboratory", "cost": 150000.0, "mult": 1.25},
    {"level": 3, "name": "Engineering Academy", "cost": 750000.0, "mult": 1.50},
    {"level": 4, "name": "Research University", "cost": 5000000.0, "mult": 1.75},
    {"level": 5, "name": "Advanced Technology Institute", "cost": 25000000.0, "mult": 2.00},
]

const FIRST_NAMES := ["Marcus", "Ada", "Kenji", "Priya", "Tomas", "Leila", "Darius", "Mei", "Oskar", "Nia",
    "Rafael", "Ingrid", "Kofi", "Yara", "Elias", "Sana", "Viktor", "Amara", "Jonah", "Lucia",
    "Teo", "Freya", "Malik", "Hana", "Silas", "Zuri", "Anton", "Rosa", "Idris", "Noor",
    "Cyrus", "Elena", "Ravi", "Maren", "Dante", "Aiko", "Felix", "Imani", "Lars", "Selin"]
const LAST_NAMES := ["Voltarius", "Hashworth", "Kilowski", "Ampere", "Sterling", "Okonkwo", "Blockman", "Ferro",
    "Nakamura", "Quarry", "Delacroix", "Watts", "Coldbrook", "Ironside", "Halvorsen", "Mbeki",
    "Silicato", "Gridley", "Thorne", "Castellan", "Joulesby", "Ravensworth", "Tesslar", "Oduya",
    "Merkle", "Brightwater", "Kovac", "Lindqvist", "Ashdown", "Vance", "Rahimi", "Coppersmith",
    "Dynamo", "Petrova", "Nonceford", "Solano", "Whitlock", "Arclight", "Fenwick", "Strand"]

# -- creation ----------------------------------------------------------------------

## A new employee. `quality` (0..1) skews ratings and potential upward.
static func generate(rng: RandomNumberGenerator, next_id: int, year: int, specialty: String = "",
        age: int = -1, quality: float = 0.5) -> Dictionary:
    var spec: String = specialty if SPECIALTIES.has(specialty) else SPECIALTY_ORDER[rng.randi_range(0, SPECIALTY_ORDER.size() - 1)]
    var a := age if age > 0 else rng.randi_range(21, 44)
    var experience := maxi(0, a - 22 - rng.randi_range(0, 3))
    # Younger employees start lower but can have more headroom.
    var base := 46.0 + quality * 10.0 + float(mini(experience, 18)) * 0.9 + rng.randf_range(-5.0, 6.0)
    var info: Dictionary = SPECIALTIES[spec]
    var attrs := {}
    for key in ATTRIBUTES:
        var v := base - 14.0 + rng.randf_range(-7.0, 7.0)
        if key == String(info["primary"]):
            v = base + rng.randf_range(0.0, 8.0)
        elif key in info["secondary"]:
            v = base - 4.0 + rng.randf_range(-5.0, 5.0)
        attrs[key] = clampi(int(round(v)), 25, 92)
    var emp := {
        "id": next_id, "name": "%s %s" % [FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)], LAST_NAMES[rng.randi_range(0, LAST_NAMES.size() - 1)]],
        "age": a, "experience": experience, "specialty": spec, "attrs": attrs, "xp": 0, "xp_total": 0,
        "pot": 0, "hired_year": year, "rank": 0, "title": "", "history": [], "awards": [],
        "certs": [], "stats": {"repairs": 0, "projects": 0, "research": 0.0, "outages": 0, "trainings": 0},
        "train_ready_day": 0.0, "peak_ovr": 0, "retired": false,
    }
    var ovr := overall(emp)
    # Potential: higher for the young and for high-quality pools; never below OVR.
    var headroom := rng.randf_range(2.0, 14.0) + float(maxi(0, 30 - a)) * rng.randf_range(0.6, 1.6) + quality * 8.0
    if rng.randf() < 0.08 + quality * 0.12:
        headroom += rng.randf_range(6.0, 14.0)  # the rare high-ceiling prospect
    emp["pot"] = clampi(int(round(float(ovr) + headroom)), ovr, MAX_RATING)
    emp["peak_ovr"] = ovr
    update_title(emp)
    log_season(emp, year)
    return emp

## The salary an employee earns a year: their contract, or the market rate by
## rating for people without one. Founders work for equity.
static func salary(emp: Dictionary) -> float:
    if bool(emp.get("founder", false)):
        return 0.0
    var c: Dictionary = emp.get("contract", {})
    if not c.is_empty():
        return float(c.get("salary", 0.0))
    return salary_for_rating(float(overall(emp)))

## Market pay for a rating, at real-world levels (v0.210): about $38K at 40
## OVR (a site technician), $56K at 55, $87K at 65, $166K at 80, $240K at 90
## and $310K at 99 (the best in the industry).
static func salary_for_rating(o: float) -> float:
    var d := maxf(0.0, o - 40.0)
    return roundf((38000.0 + d * d * 79.0) / 500.0) * 500.0

static func signing_bonus(emp: Dictionary) -> float:
    return round((salary(emp) * 0.25 + float(int(emp.get("pot", 60)) - 60) * 400.0) / 500.0) * 500.0 + 2500.0

# -- ratings -----------------------------------------------------------------------

static func overall(emp: Dictionary) -> int:
    var info: Dictionary = SPECIALTIES.get(String(emp.get("specialty", "mining_ops")), SPECIALTIES["mining_ops"])
    var attrs: Dictionary = emp.get("attrs", {})
    var total := 0.0
    var weight := 0.0
    for key in ATTRIBUTES:
        var w := 0.35
        if key == String(info["primary"]):
            w = 3.0
        elif key in info["secondary"]:
            w = 1.5
        total += float(attrs.get(key, 50)) * w
        weight += w
    return clampi(int(round(total / weight)), 1, MAX_RATING)

## XP cost of the next point in `attr`: 100 up to potential, rising above it.
static func point_cost(emp: Dictionary, attr: String) -> int:
    var v := int((emp["attrs"] as Dictionary).get(attr, 50))
    var over := maxi(0, v + 1 - int(emp.get("pot", 70)))
    return int(XP_PER_POINT * (1.0 + 0.35 * float(over)))

## Spend XP on one attribute point. Returns false if short of XP or maxed.
static func upgrade(emp: Dictionary, attr: String) -> bool:
    var attrs: Dictionary = emp["attrs"]
    if not attrs.has(attr) or int(attrs[attr]) >= MAX_RATING:
        return false
    var cost := point_cost(emp, attr)
    if int(emp.get("xp", 0)) < cost:
        return false
    emp["xp"] = int(emp["xp"]) - cost
    attrs[attr] = int(attrs[attr]) + 1
    emp["peak_ovr"] = maxi(int(emp.get("peak_ovr", 0)), overall(emp))
    return true

## Spend banked XP where it raises OVR most (AI rivals, and the AUTO button).
static func auto_develop(emp: Dictionary) -> int:
    var info: Dictionary = SPECIALTIES[String(emp["specialty"])]
    var order: Array = [String(info["primary"])] + Array(info["secondary"]) + ["leadership"]
    var spent := 0
    var guard := 0
    while guard < 200:
        guard += 1
        var best := ""
        var best_cost := 1 << 30
        for i in range(order.size()):
            var attr: String = order[i]
            var weight := 3.0 if i == 0 else 1.5
            var c := int(float(point_cost(emp, attr)) / weight)
            if int((emp["attrs"] as Dictionary)[attr]) < MAX_RATING and c < best_cost:
                best = attr
                best_cost = c
        if best == "" or not upgrade(emp, best):
            break
        spent += 1
    return spent

## XP gain multiplier from age and potential: the young and the gifted learn faster.
static func learn_rate(emp: Dictionary) -> float:
    var age := int(emp.get("age", 30))
    var age_f := clampf(1.35 - float(age - 22) * 0.025, 0.55, 1.35)
    var gap := float(int(emp.get("pot", 70)) - overall(emp))
    var pot_f := clampf(0.85 + gap * 0.02, 0.7, 1.4)
    # Work ethic (scouted, hidden until then) is the part potential can't see.
    return age_f * pot_f * float(emp.get("work_ethic", 1.0))

static func add_xp(emp: Dictionary, amount: float) -> int:
    var gained := int(round(maxf(0.0, amount) * learn_rate(emp)))
    emp["xp"] = int(emp.get("xp", 0)) + gained
    emp["xp_total"] = int(emp.get("xp_total", 0)) + gained
    return gained

static func facility(level: int) -> Dictionary:
    return FACILITIES[clampi(level, 0, FACILITIES.size() - 1)]

# -- careers -----------------------------------------------------------------------

## Title by rating and years: Junior -> Engineer -> Senior -> Director -> Chief.
static func update_title(emp: Dictionary) -> bool:
    var o := overall(emp)
    var yrs := int(emp.get("experience", 0))
    var rank := 0
    if o >= 64:
        rank = 1
    if o >= 75 and yrs >= 4:
        rank = 2
    if o >= 84 and yrs >= 8:
        rank = 3
    if o >= 91 and yrs >= 12:
        rank = 4
    var titles: Array = SPECIALTIES[String(emp["specialty"])]["titles"]
    var changed := rank > int(emp.get("rank", 0)) or String(emp.get("title", "")) == ""
    if rank > int(emp.get("rank", 0)) or String(emp.get("title", "")) == "":
        emp["rank"] = maxi(rank, int(emp.get("rank", 0)))
        emp["title"] = String(titles[int(emp["rank"])])
    return changed

static func log_season(emp: Dictionary, year: int) -> void:
    var hist: Array = emp.get("history", [])
    if not hist.is_empty() and int((hist[-1] as Dictionary)["year"]) == year:
        hist[-1] = {"year": year, "ovr": overall(emp), "title": String(emp["title"])}
    else:
        hist.append({"year": year, "ovr": overall(emp), "title": String(emp["title"])})
    emp["history"] = hist

## A new calendar year: everyone ages, potential drifts, veterans decline,
## some retire. Returns the list of employees who retired.
static func new_year(staff: Array, rng: RandomNumberGenerator, year: int, facility_level: int) -> Array:
    var retired: Array = []
    for raw in staff:
        var emp: Dictionary = raw
        emp["age"] = int(emp["age"]) + 1
        emp["experience"] = int(emp["experience"]) + 1
        # Potential drifts: training and facilities nudge it up, luck both ways.
        var drift := rng.randf_range(-3.0, 3.0) + float(facility_level) * 0.4 + (1.0 if int(emp["stats"].get("trainings", 0)) > 0 else 0.0)
        if int(emp["age"]) > 32:
            drift -= float(int(emp["age"]) - 32) * 0.25
        emp["pot"] = clampi(int(round(float(int(emp["pot"])) + drift)), overall(emp), MAX_RATING)
        # After 55, skills slip a little every year.
        if int(emp["age"]) > 55:
            var attrs: Dictionary = emp["attrs"]
            for i in range(2):
                var key: String = ATTRIBUTES[rng.randi_range(0, ATTRIBUTES.size() - 1)]
                attrs[key] = maxi(20, int(attrs[key]) - rng.randi_range(1, 2))
        update_title(emp)
        log_season(emp, year)
        var age := int(emp["age"])
        if age >= RETIRE_AGE_MIN and (age >= RETIRE_AGE_MAX or rng.randf() < 0.18 + float(age - RETIRE_AGE_MIN) * 0.08):
            emp["retired"] = true
            emp["retired_year"] = year
            retired.append(emp)
    for emp in retired:
        staff.erase(emp)
    return retired

## Hall of Fame: an elite career (peak 90+) or a decorated one.
static func hall_of_fame(emp: Dictionary) -> bool:
    return int(emp.get("peak_ovr", 0)) >= 90 or (emp.get("awards", []) as Array).size() >= 2

## What a Hall of Famer does after retiring.
static func alumni_role(emp: Dictionary) -> String:
    var attrs: Dictionary = emp["attrs"]
    if int(attrs.get("leadership", 0)) >= 80 or String(emp["specialty"]) == "leadership":
        return "Trainer"
    if String(emp["specialty"]) == "finance" or int(attrs.get("finance", 0)) >= 80:
        return "Board member"
    return "Consultant"

# -- team effects ------------------------------------------------------------------

## Team rating in a specialty: the best person counts most, depth helps.
static func specialty_rating(staff: Array, spec: String, alumni_bonus: float = 0.0) -> float:
    var ratings: Array = []
    for raw in staff:
        var emp: Dictionary = raw
        if String(emp["specialty"]) == spec:
            ratings.append(float(overall(emp)) + morale_rating_shift(emp))
    ratings.sort()
    ratings.reverse()
    var r := CONTRACTOR_RATING
    if ratings.size() == 1:
        r = float(ratings[0])
    elif ratings.size() >= 2:
        r = float(ratings[0]) * 0.75 + float(ratings[1]) * 0.25
    return minf(99.0, r + alumni_bonus)

## 0 at or below a contractor-level professional (45), 1 at elite (95).
## Staff only add: an empty or green roster costs nothing beyond payroll.
static func skill(rating: float) -> float:
    return clampf((rating - CONTRACTOR_RATING) / 50.0, 0.0, 1.0)

## Bounded company effects from a roster. Every effect is a modest real-world
## lever: staff never change machine specs or bypass power limits.
##   uptime_bonus        added to fleet uptime (max +2.5 points)
##   fault_mult          equipment fault chance multiplier (0.6..1.1)
##   power_mult          fleet power bill from firmware tuning (0.96..1.0)
##   debt_mult           interest cost multiplier (0.8..1.05)
##   build_mult          facility build time and cost (0.8..1.05)
##   xp_mult             staff development speed (0.95..1.25)
##   incident_chance     monthly security incident chance (0.01..0.06)
##   research_per_day    research points a day toward patents
static func team_effects(staff: Array, patents: int = 0, alumni: Dictionary = {}) -> Dictionary:
    var r := {}
    for spec in SPECIALTY_ORDER:
        r[spec] = specialty_rating(staff, spec, float(alumni.get(spec, 0.0)))
    var ops := skill(r["mining_ops"])
    var net := skill(r["network"])
    var elec := skill(r["electrical"])
    var mech := skill(r["mechanical"])
    var semi := skill(r["semiconductor"])
    var fin := skill(r["finance"])
    var con := skill(r["construction"])
    var lead := skill(r["leadership"])
    var cyber := skill(r["cybersecurity"])
    return {
        "ratings": r,
        "uptime_bonus": clampf(0.012 * ops + 0.007 * net + 0.006 * elec, -0.006, 0.025),
        "fault_mult": clampf(1.0 - 0.22 * elec - 0.18 * mech, 0.6, 1.1),
        # Firmware autotuning and patents: at most a 4% cut in power per TH.
        "power_mult": clampf(1.0 - 0.015 * maxf(0.0, semi) - 0.005 * float(patents), 0.96, 1.0),
        "debt_mult": clampf(1.0 - 0.2 * fin, 0.8, 1.05),
        "build_mult": clampf(1.0 - 0.2 * con, 0.8, 1.05),
        "xp_mult": clampf(1.0 + 0.25 * lead, 0.95, 1.25),
        "incident_chance": clampf(0.05 * (1.0 - 0.8 * cyber), 0.01, 0.06),
        "research_per_day": maxf(0.0, (r["semiconductor"] - 35.0) / 60.0),
    }

## A daily XP share for each employee from ordinary operations.
static func daily_xp(staff: Array, days: float, facility_mult: float, xp_mult: float) -> void:
    for raw in staff:
        add_xp(raw, 1.2 * days * facility_mult * xp_mult * morale_xp_mult(raw))

## Hand event XP (a repair, a build, an outage) to the best-suited employees.
static func event_xp(staff: Array, attrs: Array, amount: float, stat_key: String, facility_mult: float) -> String:
    var best: Dictionary = {}
    var best_score := -1.0
    for raw in staff:
        var emp: Dictionary = raw
        var s := 0.0
        for a in attrs:
            s += float((emp["attrs"] as Dictionary).get(a, 0))
        if s > best_score:
            best_score = s
            best = emp
    if best.is_empty():
        return ""
    add_xp(best, amount * facility_mult)
    var st: Dictionary = best["stats"]
    st[stat_key] = st.get(stat_key, 0) + 1
    return String(best["name"])

# -- morale (v0.212) ---------------------------------------------------------------------
## 0-100; 70 is neutral. Happy people work and learn a little better, unhappy
## ones slip and listen when rivals call.
const MORALE_NEUTRAL := 70

static func morale(emp: Dictionary) -> int:
    return int(emp.get("morale", 80 if bool(emp.get("founder", false)) else MORALE_NEUTRAL))

static func set_morale(emp: Dictionary, value: float, why: String = "") -> void:
    emp["morale"] = clampi(int(round(value)), 0, 100)
    if why != "":
        emp["morale_why"] = why

static func shift_morale(emp: Dictionary, delta: float, why: String = "") -> void:
    set_morale(emp, float(morale(emp)) + delta, why)

## Points added to (or taken from) their working rating: -5 when miserable,
## +2 when fired up.
static func morale_rating_shift(emp: Dictionary) -> float:
    return clampf(float(morale(emp) - MORALE_NEUTRAL) * 0.1, -5.0, 2.0)

static func morale_xp_mult(emp: Dictionary) -> float:
    return clampf(0.75 + float(morale(emp)) / 280.0, 0.75, 1.1)

static func mood(m: int) -> String:
    if m >= 85:
        return "Fired up"
    if m >= 68:
        return "Happy"
    if m >= 52:
        return "Content"
    if m >= 35:
        return "Unhappy"
    return "Miserable"

static func average_morale(staff: Array) -> float:
    if staff.is_empty():
        return float(MORALE_NEUTRAL)
    var t := 0.0
    for raw in staff:
        t += float(morale(raw))
    return t / float(staff.size())

static func payroll_per_day(staff: Array) -> float:
    var total := 0.0
    for raw in staff:
        total += salary(raw)
    return total / 365.0

static func average_ovr(staff: Array) -> float:
    if staff.is_empty():
        return 0.0
    var t := 0.0
    for raw in staff:
        t += float(overall(raw))
    return t / float(staff.size())

static func average_experience(staff: Array) -> float:
    if staff.is_empty():
        return 0.0
    var t := 0.0
    for raw in staff:
        t += float(int((raw as Dictionary)["experience"]))
    return t / float(staff.size())

## Roster size a company can carry: grows with the fleet.
static func roster_cap(machines: int) -> int:
    return clampi(4 + int(float(machines) / 120.0), 4, 30)
