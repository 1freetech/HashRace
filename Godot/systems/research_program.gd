extends RefCounted
## v0.232 The research program: an R&D building and your people working
## toward the most powerful, most efficient mining machine. Pure rules.
##
## An R&D building ("rnd" on a lot, lot_catalog.gd) multiplies the research
## points your silicon team earns. The research lead, one of your employees,
## multiplies them again. The points do three jobs:
##   1. patents (franchise_league.gd), as before, only sooner;
##   2. breakthroughs, below: each makes every chip you design from then on
##      draw less power and hash more;
##   3. the building and the lead also shorten chip and machine design, and
##      raise the odds that a new chip works first time.
## Without a building the old rules are unchanged: patents and nothing else.

const FStaff = preload("res://systems/franchise_staff.gd")

const LAB_SPEED := [1.0, 1.3, 1.6, 2.0, 2.5]
const LEAD_SPEED := 0.4
const MAX_DESIGN_SPEED := 1.8

## In order. cost = research points; lab = the building level it needs.
## jth and th multiply what your own chips are designed to.
const BREAKTHROUGHS := [
    {"id": "voltage", "name": "Near-threshold voltage", "cost": 40.0, "lab": 1, "jth": 0.985, "th": 1.0,
        "blurb": "Hashing cores that stay stable on less voltage."},
    {"id": "clock", "name": "Per-core clock tuning", "cost": 70.0, "lab": 1, "jth": 0.99, "th": 1.015,
        "blurb": "Every core runs at its own best speed, not the slowest one's."},
    {"id": "board", "name": "Low-loss hashboard", "cost": 110.0, "lab": 2, "jth": 0.985, "th": 1.01,
        "blurb": "Shorter power paths waste less before it reaches the chips."},
    {"id": "coldplate", "name": "Direct-to-die cooling", "cost": 160.0, "lab": 2, "jth": 0.985, "th": 1.02,
        "blurb": "Cooler silicon leaks less current and clocks higher."},
    {"id": "core", "name": "Custom SHA-256 core", "cost": 220.0, "lab": 3, "jth": 0.98, "th": 1.02,
        "blurb": "A hashing pipeline drawn by hand, gate by gate."},
    {"id": "stack", "name": "Stacked voltage domains", "cost": 300.0, "lab": 4, "jth": 0.975, "th": 1.025,
        "blurb": "Chips in series share one supply: the state of the art."},
]

static func lab_speed(lab: int) -> float:
    return float(LAB_SPEED[clampi(lab, 0, LAB_SPEED.size() - 1)])

## The research skill of whoever leads the program, 0..1.
static func lead_skill(emp: Dictionary) -> float:
    if emp.is_empty():
        return 0.0
    return FStaff.skill(float((emp["attrs"] as Dictionary)["research"]))

## Multiplier on research points.
static func points_mult(lab: int, lead: float) -> float:
    return lab_speed(lab) * (1.0 + LEAD_SPEED * lead) if lab > 0 else 1.0

## How fast chip and machine projects move.
static func design_speed(lab: int, lead: float) -> float:
    if lab <= 0:
        return 1.0
    return clampf(1.0 + 0.12 * float(lab) + 0.25 * lead, 1.0, MAX_DESIGN_SPEED)

## Added to the chance that first silicon works.
static func success_bonus(lab: int, lead: float) -> float:
    return clampf(0.015 * float(lab) + 0.03 * lead, 0.0, 0.09) if lab > 0 else 0.0

static func new_state() -> Dictionary:
    return {"done": 0, "points": 0.0, "lead": -1}

static func next(state: Dictionary) -> Dictionary:
    var n := int(state.get("done", 0))
    return BREAKTHROUGHS[n] if n < BREAKTHROUGHS.size() else {}

## Why the next breakthrough can't move, or "".
static func blocked(state: Dictionary, lab: int) -> String:
    var b := next(state)
    if b.is_empty():
        return "Every breakthrough on the board is yours."
    if lab <= 0:
        return "Needs an R&D building: buy a lot and build one."
    if lab < int(b["lab"]):
        return "Needs the R&D building at Lv%d (yours is Lv%d)." % [int(b["lab"]), lab]
    return ""

## Research points arrive. Returns the breakthroughs finished.
static func advance(state: Dictionary, pts: float, lab: int) -> Array:
    var out: Array = []
    if blocked(state, lab) != "":
        return out
    state["points"] = float(state.get("points", 0.0)) + pts
    while blocked(state, lab) == "" and float(state["points"]) >= float(next(state)["cost"]):
        var b := next(state)
        state["points"] = float(state["points"]) - float(b["cost"])
        state["done"] = int(state["done"]) + 1
        out.append(b)
    if blocked(state, lab) != "":
        # Nothing left to work on at this level: no banking ahead.
        state["points"] = 0.0
    return out

## What the finished breakthroughs do to a new chip design.
static func chip_mult(state: Dictionary) -> Dictionary:
    var jth := 1.0
    var th := 1.0
    for i in range(mini(int(state.get("done", 0)), BREAKTHROUGHS.size())):
        jth *= float(BREAKTHROUGHS[i]["jth"])
        th *= float(BREAKTHROUGHS[i]["th"])
    return {"jth": jth, "th": th}

static func apply(spec: Dictionary, state: Dictionary) -> Dictionary:
    var m := chip_mult(state)
    var th := snappedf(float(spec["th"]) * float(m["th"]), 1.0)
    var jth := snappedf(float(spec["jth"]) * float(m["jth"]), 0.01)
    return {"th": th, "jth": jth, "kw": snappedf(th * jth / 1000.0, 0.001)}
