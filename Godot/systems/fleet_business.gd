extends RefCounted
## v0.225 Companies your fleet grows into. Pure rules: no scene or state.
##
## LOGISTICS: once you run enough trucks (box trucks, heavy-duty trucks and
## your pickup) and have hauled enough loads on service runs, you can found
## a freight company. Its trucks take outside freight contracts each month,
## and your own crews ride with it (service-run crews cost less, arrive
## sooner).
##
## FIELD REPAIR: with a training facility that has trainers (Lv2, or Lv1
## and a retired employee working as a Trainer) and a cargo van, you can
## found a mobile hashboard repair company. Its vans fix other miners'
## hashboards for a fee, and your own board and PSU faults get a cheap,
## fast crew.
##
## Figures are monthly and in the same dollars as the rest of the game:
## a 26-foot box truck grosses about $20K a month on regional freight, a
## driver costs about $5K; a field repair van runs about 18 board jobs a
## month at about $1,400 each, and a technician costs about $6.5K.

const KINDS := {
    "logistics": {"name": "Logistics", "suffix": "Logistics", "found": 250000.0, "need_trucks": 3, "need_runs": 12,
        "blurb": "Your trucks haul outside freight between jobs. Service-run crews cost 30% less and arrive a day sooner."},
    "repair": {"name": "Field Repair", "suffix": "Field Repair", "found": 180000.0, "need_vans": 1, "need_facility": 1,
        "blurb": "Your vans repair other miners' hashboards on site. Your own board and PSU faults get a half-price, next-day crew."},
}
const ORDER := ["logistics", "repair"]

## Freight earning per vehicle a month at full use; wages per vehicle.
const FREIGHT := {"boxtruck": 20000.0, "heavy": 15000.0, "pickup": 6000.0}
const DRIVER_MONTH := 5000.0
const FREIGHT_RUNNING := 0.32
const REPAIR_JOBS := 18.0
const REPAIR_TICKET := 1400.0
const TECH_MONTH := 6500.0
const REPAIR_PARTS := 0.30
## Utilisation climbs with the company's level (1-5).
const BASE_USE := 0.55
const USE_PER_LEVEL := 0.08
## Market value: this many years of profit, plus the trucks.
const VALUE_YEARS := 4.0
## Crew discount and days saved on your own service runs.
const LOGI_CREW_MULT := 0.7
const REPAIR_CREW_MULT := 0.5

static func info(kind: String) -> Dictionary:
    return KINDS.get(kind, {})

static func utilisation(level: int) -> float:
    return minf(0.95, BASE_USE + USE_PER_LEVEL * float(clampi(level, 1, 5)))

## Level from months trading and the size of its fleet.
static func level_for(months: int, units: int) -> int:
    return clampi(1 + months / 6 + maxi(0, units - 3) / 3, 1, 5)

## Trucks counted for freight: {kind: count}.
static func freight_units(counts: Dictionary) -> int:
    var n := 0
    for k in FREIGHT.keys():
        n += int(counts.get(k, 0))
    return n

## {revenue, cost, profit, units} for a month of freight.
static func logistics_month(counts: Dictionary, level: int) -> Dictionary:
    var use := utilisation(level)
    var rev := 0.0
    var units := 0
    for k in FREIGHT.keys():
        var n := int(counts.get(k, 0))
        units += n
        rev += float(FREIGHT[k]) * float(n) * use
    var cost := float(units) * DRIVER_MONTH + rev * FREIGHT_RUNNING
    return {"revenue": rev, "cost": cost, "profit": rev - cost, "units": units, "use": use}

## {revenue, cost, profit, units} for a month of field repair. skill = the
## best diagnostics rating on your staff (0-99).
static func repair_month(vans: int, level: int, skill: float) -> Dictionary:
    var use := utilisation(level)
    var quality := clampf(0.8 + (skill - 50.0) / 125.0, 0.8, 1.2)
    var jobs := REPAIR_JOBS * float(vans) * use
    var rev := jobs * REPAIR_TICKET * quality
    var cost := float(vans) * TECH_MONTH + rev * REPAIR_PARTS
    return {"revenue": rev, "cost": cost, "profit": rev - cost, "units": vans, "jobs": jobs, "use": use, "quality": quality}

## Can you found it? {ok, why, lines: [[text, met]]}. fleet = {kind: count};
## runs = service runs done; facility = training facility level;
## trainers = retired staff working as Trainers; relaxed = a founding
## charter halves the bar.
static func requirements(kind: String, fleet: Dictionary, runs: int, facility: int, trainers: int, relaxed: bool) -> Dictionary:
    var lines: Array = []
    match kind:
        "logistics":
            var need_t := 2 if relaxed else int(KINDS["logistics"]["need_trucks"])
            var need_r := 6 if relaxed else int(KINDS["logistics"]["need_runs"])
            var t := freight_units(fleet)
            lines.append(["%d of %d trucks (box trucks, heavy-duty trucks, your pickup)" % [mini(t, need_t), need_t], t >= need_t])
            lines.append(["%d of %d service runs hauled" % [mini(runs, need_r), need_r], runs >= need_r])
        "repair":
            var vans := int(fleet.get("van", 0))
            lines.append(["A cargo van (%d owned)" % vans, vans >= 1])
            lines.append(["A training facility (Lv%d)" % facility, facility >= 1])
            var trained := facility >= 2 or trainers >= 1 or relaxed
            lines.append(["Trainers: facility Lv2, or a retired employee working as a Trainer", trained])
    var ok := true
    var why := ""
    for l in lines:
        if not bool(l[1]):
            ok = false
            if why == "":
                why = "Needs: " + String(l[0]) + "."
    return {"ok": ok, "why": why, "lines": lines}

static func value(profit_month: float, units: int, unit_price: float) -> float:
    return maxf(0.0, profit_month) * 12.0 * VALUE_YEARS + float(units) * unit_price * 0.55
