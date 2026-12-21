extends RefCounted

# v0.217 Service runs. Sites call in faults; parts come from the Supply
# Port (east). Drive there, load the crates, and drive them to the site, or
# send a crew, which costs more and takes days. A fault switches off part of
# the site until it's fixed and gets worse the longer it waits. Pickup
# deals are ASIC allocations at a discount: as many as you can haul.
#
# Crates ride in your vehicle (systems/vehicles.gd CARGO); every hard knock
# while you carry them breaks some, less in a vehicle with good HANDLING.
# The rush clock is real seconds from loading: beat it for a bonus.

const FAULTS := {
    "hashboards": {"name": "Hashboard failures", "pickup": "asic_market", "crates": [3, 8], "loss": [0.03, 0.07], "part": 2500.0,
        "blurb": "Chips on a batch of hashboards have burned out. New boards are at the ASIC Market."},
    "psu": {"name": "Power supplies burned out", "pickup": "asic_market", "crates": [2, 6], "loss": [0.02, 0.05], "part": 1800.0,
        "blurb": "A run of PSUs failed after a voltage sag. Replacements are at the ASIC Market."},
    "fans": {"name": "Fan wall failure", "pickup": "cooling_dealer", "crates": [2, 5], "loss": [0.05, 0.10], "part": 1200.0,
        "blurb": "A fan wall is down and the hall is throttling. Fans are at Immersion & Cooling."},
    "pump": {"name": "Cooling pump failure", "pickup": "cooling_dealer", "crates": [1, 3], "loss": [0.12, 0.25], "part": 6000.0,
        "blurb": "A coolant pump seized. Machines are shutting down on heat. Pumps are at Immersion & Cooling."},
    "breaker": {"name": "Switchgear tripped", "pickup": "transformer_yard", "crates": [1, 2], "loss": [0.18, 0.35], "part": 9000.0,
        "blurb": "A main breaker failed and won't reset. A replacement is at the Transformer Yard."},
    "network": {"name": "Pool link down", "pickup": "", "crates": [0, 0], "loss": [0.30, 0.55], "part": 0.0,
        "blurb": "The site's uplink is down and its miners can't reach the pool. Someone has to go and reset it on site."},
}
const FAULT_ORDER: Array = ["hashboards", "psu", "fans", "pump", "breaker", "network"]
## How often each kind comes up (fans and pumps more in a heatwave).
const WEIGHTS := {"hashboards": 3.0, "psu": 2.5, "fans": 2.0, "pump": 1.0, "breaker": 0.8, "network": 1.5}

## Faults per site per year at the default difficulty.
const PER_SITE_YEAR := 5.0
const MAX_OPEN := 3
## After this many days a fault gets worse (more machines off); after the
## second step it starts killing machines.
const ESCALATE_DAYS := 5.0
const MAX_LOSS := 0.6
const DEAD_SHARE := 0.01
## A crew: call-out fee + labour per crate, on top of the parts.
const CREW_FEE := 6000.0
const CREW_PER_CRATE := 1500.0
const CREW_DAYS := 3.0
## Seconds for a rush: a base, plus each map crossed on the way.
const RUSH_BASE := 50.0
const RUSH_PER_HOP := 45.0
const BUMP_DAMAGE := 0.08
const PICKUP_DEAL_DAYS := 6.0
const PICKUP_DISCOUNT := 0.25
const RUSH_BONUS_SHARE := 0.05

static func fault(kind: String) -> Dictionary:
    return FAULTS.get(kind, {})

static func chance(rate_per_year: float, days: float) -> float:
    return 1.0 - exp(-maxf(0.0, rate_per_year) * maxf(0.0, days) / 365.0)

## Pick a fault kind with `roll` in [0, 1).
static func pick_kind(roll: float, heatwave: bool) -> String:
    var total := 0.0
    for k in FAULT_ORDER:
        total += _weight(String(k), heatwave)
    var at := clampf(roll, 0.0, 0.9999) * total
    for k in FAULT_ORDER:
        at -= _weight(String(k), heatwave)
        if at < 0.0:
            return String(k)
    return "hashboards"

static func _weight(kind: String, heatwave: bool) -> float:
    var w := float(WEIGHTS[kind])
    if heatwave and kind in ["fans", "pump"]:
        w *= 3.0
    return w

## A new job. rolls = three floats in [0, 1).
static func make_fault(kind: String, site_idx: int, day: float, site_mw: float, rolls: Array) -> Dictionary:
    var f := fault(kind)
    var span: Array = f["crates"]
    # Bigger sites need more parts.
    var size_mult := clampf(1.0 + log(maxf(1.0, site_mw)) / log(10.0) * 0.5, 1.0, 3.0)
    var crates := 0
    if int(span[1]) > 0:
        crates = maxi(1, int(roundf(lerpf(float(span[0]), float(span[1]), float(rolls[0])) * size_mult)))
    var loss_span: Array = f["loss"]
    return {"type": "fault", "kind": kind, "site": site_idx, "day": day, "crates": crates, "delivered": 0,
        "loss": lerpf(float(loss_span[0]), float(loss_span[1]), float(rolls[1])), "next_step": day + ESCALATE_DAYS,
        "steps": 0, "crew_until": -1.0, "pickup": String(f["pickup"]), "status": "open"}

## A pickup deal: `units` miners of `model` at a discount, `per_unit` each.
static func make_pickup(model: Dictionary, units: int, per_unit: float, day: float) -> Dictionary:
    return {"type": "pickup", "model": model.duplicate(), "units": units, "unit_price": per_unit, "day": day,
        "until": day + PICKUP_DEAL_DAYS, "pickup": "asic_market", "status": "open"}

static func crew_quote(job: Dictionary, fault_mult: float) -> Dictionary:
    var f := fault(String(job["kind"]))
    var left := maxi(0, int(job["crates"]) - int(job.get("delivered", 0)))
    var cost := CREW_FEE + float(left) * (float(f["part"]) + CREW_PER_CRATE)
    # Better maintenance staff (a lower fault multiplier) get there sooner.
    var days := CREW_DAYS * clampf(fault_mult, 0.5, 1.5)
    return {"cost": cost, "days": days}

## The share of a site switched off by a job right now.
static func current_loss(job: Dictionary) -> float:
    if String(job.get("type", "")) != "fault" or String(job.get("status", "")) == "fixed":
        return 0.0
    var crates := int(job["crates"])
    var done := 1.0 if crates <= 0 else 0.0
    if crates > 0:
        done = clampf(float(job.get("delivered", 0)) / float(crates), 0.0, 1.0)
    return float(job["loss"]) * (1.0 - done)

## Escalate overdue faults: returns "worse", "dead" or "".
static func escalate(job: Dictionary, day: float) -> String:
    if String(job.get("type", "")) != "fault" or String(job.get("status", "")) == "fixed":
        return ""
    if float(job.get("crew_until", -1.0)) >= 0.0 or day < float(job["next_step"]):
        return ""
    job["steps"] = int(job["steps"]) + 1
    job["next_step"] = day + ESCALATE_DAYS
    job["loss"] = minf(MAX_LOSS, float(job["loss"]) * 1.5)
    return "dead" if int(job["steps"]) >= 2 else "worse"

## Crates broken by knocks: rounds toward the damage.
static func broken(crates: int, condition: float) -> int:
    return clampi(int(roundf(float(crates) * (1.0 - clampf(condition, 0.0, 1.0)))), 0, crates)

static func bump_damage(speed_scale: float, handling: float) -> float:
    return BUMP_DAMAGE * clampf(speed_scale / 3.0, 0.4, 1.6) / maxf(0.2, handling)

## Seconds allowed for a rush across `hops` maps, at difficulty `rush`.
static func rush_seconds(hops: int, rush: float) -> float:
    return (RUSH_BASE + RUSH_PER_HOP * float(maxi(0, hops))) * maxf(0.1, rush)

## Map crossings between two regions on the 3x3 world grid.
static func hops(grid: Dictionary, from_region: String, to_region: String) -> int:
    if not grid.has(from_region) or not grid.has(to_region):
        return 2
    var a: Vector2i = grid[from_region]
    var b: Vector2i = grid[to_region]
    return absi(a.x - b.x) + absi(a.y - b.y)
