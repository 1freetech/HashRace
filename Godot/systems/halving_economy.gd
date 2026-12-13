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

static func market_factor(market: String, stage: String, days: float) -> float:
    var drift := 0.0
    match market:
        "bull": drift = 0.15
        "bear": drift = -0.12
        "crash": drift = -0.30
    if stage == "BUILDUP":
        drift += 0.18
    elif stage == "RECOVERY":
        drift -= 0.12
    return exp(drift * maxf(days, 0.0) / 365.0)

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
    return float(count) * maxf(0.0, float(q["profit"])) - float(rival.get("debt", 0.0)) * 0.08 / 365.0

static func goal_met(goal: String, share: float, halvings: int, acquired_top: bool) -> bool:
    match goal:
        "share": return share >= SHARE_TARGET
        "survive": return halvings >= 3
        "acquire": return acquired_top
    return false
