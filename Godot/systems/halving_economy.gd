extends RefCounted
## Campaign economics. No scene, UI or persistent state dependencies.
const BUILDUP_DAYS := 365.0
const RECOVERY_DAYS := 180.0
const SHARE_TARGET := 0.0001

static func phase(days: float, next_day: float, halvings: int, last_day: float) -> String:
    if halvings > 0 and days - last_day < RECOVERY_DAYS:
        return "RECOVERY"
    if next_day - days <= BUILDUP_DAYS:
        return "BUILDUP"
    return "NORMAL"

static func purchase_factor(stage: String) -> float:
    match stage:
        "BUILDUP": return 1.20
        "RECOVERY": return 0.70
    return 1.0

## Scenario markets shape the first halving cycle only; afterwards the base
## market carries on. Crash starts at half price (set at campaign start) and
## then recovers; bear grinds down; bull runs up. The halving phase still
## adds its build-up rally and post-cut hangover in every cycle.
const SCENARIO_DAYS := 1460.0

static func scenario_drift(market: String) -> float:
    match market:
        "bull": return 0.15
        "bear": return -0.12
        "crash": return 0.05
        # v0.225 Unlocked scenarios (systems/legacy.gd).
        "supercycle": return 0.32
        "winter": return -0.22
        "hashwar": return 0.04
    return 0.0

static func market_factor(market: String, stage: String, days: float, start_day: float = 0.0) -> float:
    var span := maxf(days, 0.0)
    var scenario_span := clampf(SCENARIO_DAYS - maxf(start_day, 0.0), 0.0, span)
    var phase_drift := 0.0
    if stage == "BUILDUP":
        phase_drift = 0.18
    elif stage == "RECOVERY":
        phase_drift = -0.12
    return exp((scenario_drift(market) * scenario_span + phase_drift * span) / 365.0)

## Typical network fleet efficiency improves about 10% a year, from 25 J/TH.
static func network_jth(elapsed_days: float) -> float:
    return maxf(8.0, 25.0 * pow(0.9, maxf(elapsed_days, 0.0) / 365.0))

## Revenue per TH/s per day against the typical fleet's power cost.
static func network_margin_ratio(btc: float, network: float, reward: float, power: float, elapsed_days: float) -> float:
    var hashprice := 144.0 * maxf(0.0, reward) * maxf(0.0, btc) / maxf(1.0, network)
    var cost := network_jth(elapsed_days) / 1000.0 * 24.0 * maxf(0.001, power)
    return hashprice / cost

## Capitulation: when the typical machine loses money, miners switch off and
## network hashrate shrinks, which raises every survivor's share.
static func capitulation_factor(ratio: float, days: float) -> float:
    if ratio >= 1.0:
        return 1.0
    return maxf(0.85, exp(2.0 * log(maxf(ratio, 0.5)) * maxf(days, 0.0) / 365.0))

static func machine_quote(th: float, kw: float, price: float, power: float, btc: float, network: float, reward: float, uptime: float, ops: float = 0.38) -> Dictionary:
    var hours := 24.0 * clampf(uptime, 0.0, 1.0)
    var gross := maxf(0.0, th) / maxf(1.0, network) * 144.0 * maxf(0.0, reward) * maxf(0.0, btc) * clampf(uptime, 0.0, 1.0)
    var energy := maxf(0.0, kw) * hours
    var profit := gross - energy * maxf(0.0, power) - ops
    return {"gross": gross, "energy": energy, "profit": profit,
        "breakeven": maxf(0.0, gross - ops) / energy if energy > 0.0 else 0.0,
        "payback_days": maxf(0.0, price) / profit if profit > 0.0 else -1.0,
        "jth": kw * 1000.0 / th if th > 0.0 else 0.0}

static func rival_margin(rival: Dictionary, catalog: Array, btc: float, network: float, reward: float, power: float) -> float:
    var tier := clampi(int(rival.get("tech_level", 0)) / 12, 0, catalog.size() - 1)
    var m: Dictionary = catalog[tier]
    var kw := float(m["kw"]) * 1.06
    var capacity := int(floor(maxf(0.0, float(rival.get("mw", 0.0))) * 1000.0 / kw))
    var count := clampi(int(rival.get("machines", 0)), 0, capacity)
    var q := machine_quote(float(m["th"]), kw, float(m["price"]), power, btc, network, reward, 0.955)
    # A machine whose power costs more than it earns is switched off, but its
    # site, staff and maintenance (ops) are still paid.
    var per_machine := maxf(0.0, float(q["gross"]) - float(q["energy"]) * power) - 0.38
    return float(count) * per_machine - float(rival.get("debt", 0.0)) * 0.08 / 365.0

static func goal_met(goal: String, share: float, halvings: int, acquired_top: bool) -> bool:
    match goal:
        "share": return share >= SHARE_TARGET
        "survive": return halvings >= 3
        "acquire": return acquired_top
    return false

## Daily margin of a fleet held as model lots on `capacity_kw` of power: the
## most efficient machines get the power first, machines that cannot cover
## their power switch off, and every installed machine pays its 0.38 $/day
## operating cost. Debt interest comes off the top.
static func lots_margin(lots: Array, capacity_kw: float, debt: float, btc: float, network: float, reward: float, power: float) -> float:
    var hashprice := 144.0 * maxf(0.0, reward) * maxf(0.0, btc) / maxf(1.0, network) * 0.955
    var ordered := lots.duplicate()
    ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["jth"]) < float(b["jth"]))
    var room := maxf(0.0, capacity_kw)
    var total := 0.0
    for raw in ordered:
        var lot: Dictionary = raw
        var count := int(lot["count"])
        var unit_kw := float(lot["kw"]) * 1.06
        var running := mini(count, int(floor(room / maxf(0.001, unit_kw))))
        room -= float(running) * unit_kw
        var margin := float(lot["th"]) * hashprice - unit_kw * 24.0 * power
        total += float(running) * maxf(0.0, margin) - float(count) * 0.38
    return total - maxf(0.0, debt) * 0.08 / 365.0

## Expansion: when the typical machine earns well over its power cost,
## miners deploy more hardware and network hashrate grows faster, pulling
## revenue per TH/s back toward a sustainable margin. With capitulation this
## keeps hashprice in a band instead of letting BTC price run away with it.
const EXPANSION_RATIO := 2.0
const EXPANSION_RATE := 0.9

static func expansion_factor(ratio: float, days: float) -> float:
    if ratio <= EXPANSION_RATIO:
        return 1.0
    return minf(1.25, exp(EXPANSION_RATE * log(ratio / EXPANSION_RATIO) * maxf(days, 0.0) / 365.0))
