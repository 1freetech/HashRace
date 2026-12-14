extends RefCounted
## A mining company's standing from its own books, the same way for rivals
## and the player. Nothing here is relative to another company.
##
## score -1 (distressed) to +1 (dominant), from six parts:
##   runway 25%:     cash against 180 days of running costs;
##   leverage 15%:   debt against assets;
##   margin 20%:     yearly operating margin against assets (after interest);
##   trend 15%:      cash this month against last month;
##   efficiency 15%: fleet J/TH against the frontier;
##   scale 10%:      total assets ($1M is neutral, $30M+ is large).
## Bands use the same thresholds as the rival profiles.

static func evaluate(cash: float, debt: float, daily_margin: float, daily_opex: float, assets: float, fleet_jth: float, frontier_jth: float, last_cash: float) -> Dictionary:
    var a := maxf(assets, 10000.0)
    var runway := clampf(log(maxf(cash, 1000.0) / maxf(daily_opex * 180.0, 1000.0)) / log(2.0) / 2.0, -1.0, 1.0)
    if cash < 0.0:
        runway = -1.0
    var leverage := clampf(1.0 - 2.0 * maxf(debt, 0.0) / a, -1.0, 1.0)
    var margin := clampf(daily_margin * 365.0 / a, -1.0, 1.0)
    var trend := clampf((cash - last_cash) / maxf(absf(last_cash), 1000.0) * 4.0, -1.0, 1.0)
    var efficiency := 0.0
    if fleet_jth > 0.0 and frontier_jth > 0.0:
        efficiency = clampf(1.0 - (fleet_jth / frontier_jth - 1.0) / 1.5, -1.0, 1.0)
    var scale := clampf(log(a / 1000000.0) / log(10.0) / 1.5, -1.0, 1.0)
    var score := clampf(0.25 * runway + 0.15 * leverage + 0.20 * margin + 0.15 * trend + 0.15 * efficiency + 0.10 * scale, -1.0, 1.0)
    var reasons: Array[String] = []
    if runway <= -0.5:
        reasons.append("out of cash" if cash <= 0.0 else "under 3 months of cash")
    elif runway >= 0.75:
        reasons.append("cash-rich")
    if leverage <= -0.3:
        reasons.append("heavy debt")
    if margin <= -0.1:
        reasons.append("losing money")
    elif margin >= 0.5:
        reasons.append("high margins")
    if trend <= -0.5:
        reasons.append("cash falling")
    elif trend >= 0.5:
        reasons.append("cash growing")
    if efficiency <= -0.3:
        reasons.append("old, inefficient fleet")
    elif efficiency >= 0.6:
        reasons.append("frontier fleet")
    if scale >= 0.6:
        reasons.append("large operator")
    elif scale <= -0.6:
        reasons.append("small operator")
    return {"score": score, "band": band(score), "reason": ", ".join(reasons) if not reasons.is_empty() else "steady books",
        "parts": {"runway": runway, "leverage": leverage, "margin": margin, "trend": trend, "efficiency": efficiency, "scale": scale}}

static func band(score: float) -> String:
    if score <= -0.45:
        return "DISTRESSED"
    if score < -0.15:
        return "STRETCHED"
    if score < 0.2:
        return "STABLE"
    if score < 0.5:
        return "STRONG"
    return "DOMINANT"

## Installed fleet's average J/TH, weighted by hashrate.
static func fleet_jth(lots: Array) -> float:
    var th := 0.0
    var kw := 0.0
    for raw in lots:
        var lot: Dictionary = raw
        th += float(lot["count"]) * float(lot["th"])
        kw += float(lot["count"]) * float(lot["kw"])
    return kw * 1000.0 / th if th > 0.0 else 0.0
