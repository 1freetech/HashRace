extends RefCounted
## v0.229 The operations manager (OM) and the robots you can buy or lease.
## Pure data and maths. The OM is a person from your roster or a robot, and
## runs the day-to-day by the rules you set. How well depends on the ratings
## that matter for the job, on the same 0-99 scale for people and machines.

## Weight of each attribute in the operations-manager rating.
const WEIGHTS := {"operations": 0.40, "leadership": 0.20, "diagnostics": 0.15, "finance": 0.15, "electrical": 0.10}

## The rating from which the job starts paying off, and where it tops out.
const SKILL_FLOOR := 40.0
const SKILL_TOP := 95.0

## The extra pay for taking the job, as a share of market pay for the rating.
const ALLOWANCE := 0.12

const SPEC_ROWS := [["maker", "Maker"], ["type", "Type"], ["height", "Height / weight"], ["battery", "Battery"],
    ["speed", "Walks / lifts"], ["compute", "On-board AI"], ["sensors", "Sensors"], ["weather", "Weather rating"]]

## attrs use the staff attribute names. can_lead: it can hold the OM job.
## patrol: how much it cuts equipment faults while on site duty.
const ROBOTS: Array = [
    {"id": "patch", "name": "Patch P2", "maker": "Kestrel Dynamics", "price": 74000.0, "upkeep": 650.0, "can_lead": false, "patrol": 0.05,
        "attrs": {"electrical": 48, "diagnostics": 71, "networking": 52, "mechanical": 44, "research": 20, "operations": 46, "finance": 10, "construction": 25, "leadership": 8, "security": 74},
        "type": "Four-legged inspector", "height": 0.70, "weight": 33.0, "battery": "1.5 h, docks itself", "speed": 1.6, "payload": 14.0, "compute": "70 TOPS", "sensors": "Thermal, 360° lidar, microphone", "weather": "IP54 (dust and rain)",
        "desc": "Walks the halls day and night and finds hot boards and dead fans early. It can't manage people or money."},
    {"id": "steward", "name": "Steward S1", "maker": "Northlight Automata", "price": 145000.0, "upkeep": 1200.0, "can_lead": true, "patrol": 0.04,
        "attrs": {"electrical": 58, "diagnostics": 64, "networking": 62, "mechanical": 50, "research": 40, "operations": 66, "finance": 63, "construction": 40, "leadership": 52, "security": 60},
        "type": "Humanoid", "height": 1.68, "weight": 58.0, "battery": "4 h, 1 h charge", "speed": 1.3, "payload": 15.0, "compute": "275 TOPS", "sensors": "Stereo depth, touch hands", "weather": "Indoor (IP42)",
        "desc": "The entry-level manager. A trained person still beats it, but it never takes a night off."},
    {"id": "foreman", "name": "Foreman F3", "maker": "Ironvale Robotics", "price": 290000.0, "upkeep": 2300.0, "can_lead": true, "patrol": 0.07,
        "attrs": {"electrical": 78, "diagnostics": 77, "networking": 66, "mechanical": 80, "research": 45, "operations": 77, "finance": 60, "construction": 82, "leadership": 68, "security": 66},
        "type": "Humanoid, hard-hat rated", "height": 1.75, "weight": 74.0, "battery": "6 h, swap pack", "speed": 1.5, "payload": 25.0, "compute": "550 TOPS", "sensors": "Thermal camera, lidar, torque hands", "weather": "IP65 (dust-tight, washdown)",
        "desc": "Proven on construction sites. It swaps power supplies and hashboards itself."},
    {"id": "haulmark", "name": "Haulmark H5", "maker": "Ironvale Robotics", "price": 385000.0, "upkeep": 3400.0, "can_lead": true, "patrol": 0.12,
        "attrs": {"electrical": 84, "diagnostics": 80, "networking": 58, "mechanical": 93, "research": 35, "operations": 70, "finance": 42, "construction": 91, "leadership": 50, "security": 78},
        "type": "Heavy humanoid", "height": 1.95, "weight": 128.0, "battery": "8 h, swap pack", "speed": 1.2, "payload": 60.0, "compute": "400 TOPS", "sensors": "Thermal camera, lidar, load cells", "weather": "IP67 (outdoor, all weather)",
        "desc": "Carries a full miner crate in each hand. Excellent on site duty, an average manager."},
    {"id": "overseer", "name": "Overseer O7", "maker": "Northlight Automata", "price": 640000.0, "upkeep": 5200.0, "can_lead": true, "patrol": 0.08,
        "attrs": {"electrical": 80, "diagnostics": 87, "networking": 90, "mechanical": 70, "research": 72, "operations": 88, "finance": 85, "construction": 62, "leadership": 79, "security": 88},
        "type": "Humanoid, control-room grade", "height": 1.80, "weight": 70.0, "battery": "8 h, 40 min charge", "speed": 1.7, "payload": 20.0, "compute": "2,000 TOPS", "sensors": "Thermal, lidar, live SCADA link", "weather": "IP65 (dust-tight, washdown)",
        "desc": "Reads every meter on every site at once. It picks the profitable hours each day and waits for the right moment to buy power."},
    {"id": "paragon", "name": "Paragon X9", "maker": "Aurelian Machines", "price": 1450000.0, "upkeep": 9800.0, "can_lead": true, "patrol": 0.12,
        "attrs": {"electrical": 93, "diagnostics": 96, "networking": 95, "mechanical": 91, "research": 90, "operations": 97, "finance": 95, "construction": 88, "leadership": 92, "security": 95},
        "type": "Flagship humanoid", "height": 1.83, "weight": 66.0, "battery": "16 h, 20 min charge", "speed": 2.2, "payload": 35.0, "compute": "8,000 TOPS", "sensors": "Everything, down to chip level", "weather": "IP68 (submersible)",
        "desc": "The best operations manager money can buy, and priced like it. Few companies need one."},
]

## Leasing: a share of the price every month, service included.
const LEASE_RATE := 0.035
## What a used robot sells for: a first drop, then a little less every year.
const RESALE := 0.62
const RESALE_YEAR := 0.80
## Firmware: +2 to every rating, once a year, three times at most.
const FIRMWARE_SHARE := 0.06
const FIRMWARE_GAIN := 2
const FIRMWARE_MAX := 3
## Faults never fall more than this however many robots patrol.
const PATROL_CAP := 0.30

## Rules: each option is [id, name, plain-words explanation].
const REPAIR_RULES := [
    ["off", "LEAVE FAULTS TO ME", "You decide on every fault: haul the parts yourself or send a crew from the service board (J)."],
    ["10k", "UP TO $10K A MONTH", "Sends crews until $10K has been spent this month, then asks you."],
    ["50k", "UP TO $50K A MONTH", "Sends crews until $50K has been spent this month, then asks you. Enough for a small company."],
    ["250k", "UP TO $250K A MONTH", "For companies with several big sites."],
    ["any", "ALWAYS FIX IT", "Sends a crew to every fault as long as you have the cash."],
]
const REPAIR_BUDGET := {"off": 0.0, "10k": 10000.0, "50k": 50000.0, "250k": 250000.0, "any": 1.0e15}
const HOUR_RULES := [
    ["auto", "PICK THE BEST HOURS", "Compares always-on, skipping the 4-9 pm peak and profitable-hours-only, and runs whichever earns most."],
    ["manual", "LEAVE IT TO ME", "Keeps whatever run schedule you set on the clock panel."],
]
const MACHINE_RULES := [
    ["keep", "KEEP OLD MACHINES", "Machines that lose money are switched off and kept. They can run again if the bitcoin price rises."],
    ["sell", "SELL AFTER 30 DAYS OFF", "Sells machines that have been switched off for 30 days in a row, to whoever pays most. Frees rack space and cash."],
]
const POWER_RULES := [
    ["off", "I BUY THE POWER", "Never signs a power contract for you."],
    ["1", "1-YEAR CONTRACTS", "Fixes your power price for a year at a small discount, when power is no dearer than usual."],
    ["3", "3-YEAR CONTRACTS", "A bigger discount for a longer commitment. Breaking it early costs a fee."],
    ["5", "5-YEAR CONTRACTS", "The biggest discount. You keep this price even if power gets cheaper."],
]
const REPORT_RULES := [
    ["weekly", "WEEKLY", "Walks up with a report every week of game time, but never more than once every four minutes you play."],
    ["monthly", "MONTHLY", "Walks up with a report once a month of game time, but never more than once every four minutes you play."],
    ["urgent", "ONLY IF I'M NEEDED", "Only walks up when something needs your decision."],
    ["off", "I'LL ASK", "Never walks up. Press E next to them, or read the reports here."],
]
const DEFAULT_RULES := {"repairs": "50k", "hours": "auto", "machines": "keep", "power": "off", "reports": "monthly"}
const RECOMMENDED := {"repairs": "50k", "hours": "auto", "machines": "keep", "power": "1", "reports": "monthly"}

static func robot(id: String) -> Dictionary:
    for r in ROBOTS:
        if String((r as Dictionary)["id"]) == id:
            return r
    return {}

## The OM rating (0-99) from any attribute set.
static func rating(attrs: Dictionary, shift: float = 0.0) -> int:
    var sum := 0.0
    for key in WEIGHTS:
        sum += float(attrs.get(key, 0)) * float(WEIGHTS[key])
    return clampi(int(roundf(sum + shift)), 0, 99)

## A robot's ratings with its firmware updates.
static func robot_attrs(model: Dictionary, firmware: int) -> Dictionary:
    var out := {}
    for key in model.get("attrs", {}):
        out[key] = mini(99, int(model["attrs"][key]) + firmware * FIRMWARE_GAIN)
    return out

## Overall rating of a robot: the mean of its six best ratings, since nobody
## buys an inspection dog for its accounting.
static func robot_ovr(model: Dictionary, firmware: int = 0) -> int:
    var values: Array = robot_attrs(model, firmware).values()
    values.sort()
    values.reverse()
    var sum := 0.0
    for i in range(6):
        sum += float(values[i])
    return int(roundf(sum / 6.0))

static func stars(ovr: int) -> String:
    var n := clampi(int(roundf((float(ovr) - 40.0) / 11.0)), 1, 5)
    return "★".repeat(n) + "☆".repeat(5 - n)

static func skill(om_rating: int) -> float:
    return clampf((float(om_rating) - SKILL_FLOOR) / (SKILL_TOP - SKILL_FLOOR), 0.0, 1.0)

## What a rating buys. Robots react in half the time: they don't sleep.
static func perks(om_rating: int, is_robot: bool) -> Dictionary:
    var s := skill(om_rating)
    return {
        "respond_days": lerpf(3.0, 0.5, s) * (0.5 if is_robot else 1.0),
        "crew_mult": 1.0 - 0.15 * s,
        "check_days": lerpf(14.0, 1.0, s),
        "uptime": 0.006 * s,
        "power_cut": 0.03 * s,
    }

static func lease_month(model: Dictionary) -> float:
    return roundf(float(model["price"]) * LEASE_RATE / 50.0) * 50.0

static func resale(model: Dictionary, age_days: float) -> float:
    return float(model["price"]) * RESALE * pow(RESALE_YEAR, maxf(0.0, age_days) / 365.25)

static func firmware_cost(model: Dictionary) -> float:
    return roundf(float(model["price"]) * FIRMWARE_SHARE / 100.0) * 100.0
