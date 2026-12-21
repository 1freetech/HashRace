extends RefCounted
## v0.226 Design your own mining chip. Pure rules: no scene or state.
##
## A real bitcoin ASIC goes from idea to a machine in your racks like this:
##   1 ARCHITECTURE   pick how many SHA-256 hashing cores per chip, the
##                    voltage and clock you aim for.
##   2 RTL DESIGN     engineers write the logic (the "register transfer
##                    level" code) for the cores and the controller.
##   3 VERIFICATION   simulate and emulate the design to catch bugs before
##                    they are burned into silicon.
##   4 PHYSICAL       place and route billions of transistors for the
##                    chosen process node; close timing and power.
##   TAPE-OUT         send the design to the foundry and pay for the mask
##                    set (the stencils every wafer is printed with): the
##                    biggest single bill, and bigger at smaller nodes.
##   FAB              the foundry runs the first wafers: about 3 months.
##   BRING-UP         first silicon is tested. It works, has a minor bug
##                    (fixable with a cheaper "metal-layer" respin, or ship
##                    it a little slower), or a major bug (full respin).
##   PRODUCTION       order wafers, package the chips onto hashboards and
##                    build them into miners, about 2 months a batch, at
##                    well under what the same machine costs to buy.
##
## J/TH (joules per terahash) is how much energy a chip burns per unit of
## work: lower is better. A node's efficiency is set against the best
## machine of the same cooling on sale when the project starts.

const NODES := {
    "7nm": {"name": "7 nm (mature)", "nre": 8000000.0, "months": 5.0, "jth": 1.30, "yield": 0.92, "success": 0.78,
        "blurb": "A proven, cheap process. Your chip trails the best machines but costs far less to build."},
    "5nm": {"name": "5 nm", "nre": 20000000.0, "months": 6.0, "jth": 0.98, "yield": 0.85, "success": 0.68,
        "blurb": "Level with today's best machines at a mid-sized mask bill. A sensible first chip."},
    "3nm": {"name": "3 nm", "nre": 45000000.0, "months": 8.0, "jth": 0.88, "yield": 0.75, "success": 0.58,
        "blurb": "Beats every machine on sale. Masks are expensive and first silicon is riskier."},
    "2nm": {"name": "2 nm (leading edge)", "nre": 90000000.0, "months": 10.0, "jth": 0.78, "yield": 0.62, "success": 0.48, "needs_shipped": 1,
        "blurb": "The frontier. Foundries only sell leading-edge capacity to teams that have shipped a chip."},
}
const NODE_ORDER := ["7nm", "5nm", "3nm", "2nm"]

const FOCUS := {
    "efficiency": {"name": "Efficiency", "jth": 0.92, "th": 0.85, "blurb": "Lower voltage, more cores at a gentler clock: the best J/TH, a little less hashrate a machine."},
    "balanced": {"name": "Balanced", "jth": 1.0, "th": 1.0, "blurb": "The middle road most chip teams take."},
    "hashrate": {"name": "Hashrate", "jth": 1.10, "th": 1.25, "blurb": "Push the clock: more terahash a machine (fewer slots used), at a higher power bill."},
}
const FOCUS_ORDER := ["efficiency", "balanced", "hashrate"]

const TEAMS := {
    "lean": {"name": "Lean (25 engineers)", "month_cost": 400000.0, "time": 1.35, "success": -0.10, "blurb": "Cheapest a month, but slower and easier to miss a bug."},
    "standard": {"name": "Standard (60 engineers)", "month_cost": 900000.0, "time": 1.0, "success": 0.0, "blurb": "A typical bitcoin ASIC team."},
    "large": {"name": "Large (120 engineers)", "month_cost": 1700000.0, "time": 0.75, "success": 0.08, "blurb": "Faster and safer, at nearly twice the payroll."},
}
const TEAM_ORDER := ["lean", "standard", "large"]

const VERIFY := {
    "standard": {"name": "Standard", "months": 0.0, "success": 0.0, "blurb": "Simulation of the main paths."},
    "thorough": {"name": "Thorough", "months": 1.0, "success": 0.12, "blurb": "An extra month of emulation on FPGA boards: catches far more bugs before tape-out."},
}
const VERIFY_ORDER := ["standard", "thorough"]

const COOLING := {
    "air": {"name": "Air-cooled", "blurb": "Fits any site."},
    "hydro": {"name": "Hydro-cooled", "blurb": "Far more hashrate a machine and a better J/TH; needs the top cooling level to run."},
}
const COOLING_ORDER := ["air", "hydro"]

## Phases before tape-out, as shares of the design time.
const PHASES := [["architecture", "Architecture", 0.20], ["rtl", "RTL design", 0.35], ["verification", "Verification", 0.25], ["physical", "Physical design", 0.20]]
const FAB_MONTHS := 3.0
const METAL_RESPIN := {"nre": 0.15, "months": 2.0, "success": 0.25}
const FULL_RESPIN := {"nre": 0.50, "months": 4.0, "success": 0.15}
const MINOR_SHARE := 0.65
const SHIP_AS_IS_JTH := 1.12
## Building your own costs this share of what the same machine sells for,
## at the node's normal yield (worse yield, more dies thrown away).
const BUILD_SHARE := 0.42
const BATCH_DAYS := 60.0
const BATCHES := [100, 500, 2000, 5000]
const SELL_SHARE := 0.88
const SELL_CAP_MONTH := 2000
const FOUND_COST := 2000000.0
const NEED_VALUE := 20000000.0

static func node(id: String) -> Dictionary:
    return NODES.get(id, NODES["5nm"])

static func design_months(node_id: String, team_id: String, verify_id: String) -> float:
    return float(node(node_id)["months"]) * float(TEAMS[team_id]["time"]) + float(VERIFY[verify_id]["months"])

## First-pass success: the node's odds, the team, verification, experience.
static func success_chance(node_id: String, team_id: String, verify_id: String, shipped: int) -> float:
    return clampf(float(node(node_id)["success"]) + float(TEAMS[team_id]["success"]) + float(VERIFY[verify_id]["success"])
        + minf(0.10, 0.05 * float(shipped)), 0.05, 0.97)

## What the chip will be: TH/s and kW a machine, from the best machine of
## the same cooling on sale (best = {"th", "jth"}).
static func spec(node_id: String, focus_id: String, best: Dictionary) -> Dictionary:
    var n := node(node_id)
    var f: Dictionary = FOCUS[focus_id]
    var th := float(best["th"]) * float(f["th"])
    var jth := float(best["jth"]) * float(n["jth"]) * float(f["jth"])
    return {"th": snappedf(th, 1.0), "jth": snappedf(jth, 0.01), "kw": snappedf(th * jth / 1000.0, 0.001)}

## Total cost to first silicon (team payroll for the design and fab time,
## plus the mask set).
static func budget(node_id: String, team_id: String, verify_id: String) -> Dictionary:
    var months := design_months(node_id, team_id, verify_id)
    var payroll := float(TEAMS[team_id]["month_cost"]) * (months + FAB_MONTHS)
    var nre := float(node(node_id)["nre"])
    return {"months": months + FAB_MONTHS, "design_months": months, "payroll": payroll, "nre": nre, "total": payroll + nre}

## The phase a project is in at `progress` (0..1 of the design time).
static func phase_at(progress: float) -> Dictionary:
    var acc := 0.0
    for p in PHASES:
        acc += float(p[2])
        if progress < acc - 0.0001:
            return {"id": String(p[0]), "name": String(p[1])}
    return {"id": "tapeout", "name": "Ready to tape out"}

## Bring-up result from a roll in 0..1: "pass", "minor" or "major".
static func bring_up(chance: float, roll: float, roll2: float) -> String:
    if roll < chance:
        return "pass"
    return "minor" if roll2 < MINOR_SHARE else "major"

static func build_cost(market_price: float, node_id: String) -> float:
    var y := float(node(node_id)["yield"])
    return market_price * BUILD_SHARE * 0.85 / maxf(0.3, y)

static func risk_label(chance: float) -> String:
    if chance >= 0.75:
        return "LOW"
    if chance >= 0.6:
        return "MEDIUM"
    return "HIGH"
