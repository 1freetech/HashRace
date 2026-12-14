extends RefCounted
## ASIC catalog: real machines on sale when the campaign opens (2027), plus a
## projected generation that ships at every halving. Pure data and maths: no
## scene, UI or save dependencies.
##
## Real specs are manufacturers' published nominal figures (approximate).
## Future machines are projections, not announced products, so they carry
## neutral epoch names ("E5 Hydro" = the machine of halving epoch 5, 2028-32).

## The 2026 efficiency frontier (top hydro unit: 1,300 TH/s at 8.9 J/TH).
const FRONTIER_JTH_2026 := 8.9
## Network fleet efficiency improves about 10% a year (halving_economy uses the
## same metric), so each 4-year epoch multiplies the gap to the physical floor
## by 0.9^4. Improvement slows as chips approach the floor.
const EPOCH_GAIN := 0.6561
const FLOOR_JTH := 2.0
## Halving epoch in force when the campaign opens (2024-2028).
const START_EPOCH := 4
## Hashrate per unit grows about 40% a generation (S19 Pro to S21 to S21 XP).
const TH_GROWTH := 1.4

const REAL_MODELS: Array = [
    {"id": "s19j_pro", "name": "Antminer S19j Pro", "maker": "Bitmain", "year": 2021, "cooling": "air", "th": 104.0, "kw": 3.068},
    {"id": "m50s", "name": "WhatsMiner M50S", "maker": "MicroBT", "year": 2022, "cooling": "air", "th": 126.0, "kw": 3.276},
    {"id": "s19_xp", "name": "Antminer S19 XP", "maker": "Bitmain", "year": 2022, "cooling": "air", "th": 140.0, "kw": 3.010},
    {"id": "s19_xp_hyd", "name": "Antminer S19 XP Hyd", "maker": "Bitmain", "year": 2022, "cooling": "hydro", "th": 255.0, "kw": 5.304},
    {"id": "a1366", "name": "Avalon A1366", "maker": "Canaan", "year": 2023, "cooling": "air", "th": 130.0, "kw": 3.250},
    {"id": "s21", "name": "Antminer S21", "maker": "Bitmain", "year": 2023, "cooling": "air", "th": 200.0, "kw": 3.500},
    {"id": "s21_hyd", "name": "Antminer S21 Hyd", "maker": "Bitmain", "year": 2023, "cooling": "hydro", "th": 335.0, "kw": 5.360},
    {"id": "m60s", "name": "WhatsMiner M60S", "maker": "MicroBT", "year": 2023, "cooling": "air", "th": 186.0, "kw": 3.441},
    {"id": "m63s", "name": "WhatsMiner M63S", "maker": "MicroBT", "year": 2023, "cooling": "hydro", "th": 390.0, "kw": 7.215},
    {"id": "m66s", "name": "WhatsMiner M66S", "maker": "MicroBT", "year": 2023, "cooling": "immersion", "th": 298.0, "kw": 5.513},
    {"id": "a1466", "name": "Avalon A1466", "maker": "Canaan", "year": 2024, "cooling": "air", "th": 150.0, "kw": 3.230},
    {"id": "a1566", "name": "Avalon A1566", "maker": "Canaan", "year": 2024, "cooling": "air", "th": 185.0, "kw": 3.420},
    {"id": "s21_plus", "name": "Antminer S21+", "maker": "Bitmain", "year": 2024, "cooling": "air", "th": 216.0, "kw": 3.564},
    {"id": "s21_pro", "name": "Antminer S21 Pro", "maker": "Bitmain", "year": 2024, "cooling": "air", "th": 234.0, "kw": 3.510},
    {"id": "s21_xp", "name": "Antminer S21 XP", "maker": "Bitmain", "year": 2024, "cooling": "air", "th": 270.0, "kw": 3.645},
    {"id": "s21_xp_imm", "name": "Antminer S21 XP Imm", "maker": "Bitmain", "year": 2024, "cooling": "immersion", "th": 300.0, "kw": 4.050},
    {"id": "s21_xp_hyd", "name": "Antminer S21 XP Hyd", "maker": "Bitmain", "year": 2024, "cooling": "hydro", "th": 473.0, "kw": 5.676},
    {"id": "s23_hyd", "name": "Antminer S23 Hyd", "maker": "Bitmain", "year": 2025, "cooling": "hydro", "th": 580.0, "kw": 5.510},
    {"id": "s23_hyd_3u", "name": "Antminer S23 Hyd 3U", "maker": "Bitmain", "year": 2026, "cooling": "hydro", "th": 1300.0, "kw": 11.570},
]

## Best real unit per cooling type: the base each projected generation grows from.
const GEN_BASE := {"air": 270.0, "immersion": 300.0, "hydro": 1300.0}
## Every halving ships a range, not just a flagship. Most buyers run air:
## three air tiers trade efficiency for a lower price, as today's lineup does
## against the 8.9 J/TH hydro frontier (S21 XP 13.5 = 1.5x, S21 Pro 15 = 1.7x,
## S21 17.5 = 2.0x). th_share scales the air base unit; jth_mult the frontier.
const GEN_LINEUP: Array = [
    {"suffix": "air_lite", "label": "Air Lite", "cooling": "air", "th_share": 0.7, "jth_mult": 1.9},
    {"suffix": "air", "label": "Air", "cooling": "air", "th_share": 0.8, "jth_mult": 1.6},
    {"suffix": "air_pro", "label": "Air Pro", "cooling": "air", "th_share": 1.0, "jth_mult": 1.35},
    {"suffix": "immersion", "label": "Immersion", "cooling": "immersion", "th_share": 1.0, "jth_mult": 1.05},
    {"suffix": "hydro", "label": "Hydro", "cooling": "hydro", "th_share": 1.0, "jth_mult": 1.0},
]

## Price per TH/s by J/TH while the frontier is FRONTIER_JTH_2026, anchored
## to the Luxor Hashrate Index tiers (Nov 15 2026): <14 J/TH $18.28,
## 14-19 $6.03, 19-25 $2.74, 25-38 $1.60 per TH (points at tier midpoints).
## Later frontiers scale a machine's J/TH onto this 2026 curve.
const PRICE_POINTS: Array = [[8.9, 23.0], [11.8, 18.28], [16.5, 6.03], [22.0, 2.74], [31.5, 1.60], [42.75, 0.50], [76.0, 0.15]]

static func frontier_jth(halvings: int) -> float:
    return FLOOR_JTH + (FRONTIER_JTH_2026 - FLOOR_JTH) * pow(EPOCH_GAIN, maxi(0, halvings))

static func _with_jth(model: Dictionary) -> Dictionary:
    var m := model.duplicate()
    m["jth"] = float(m["kw"]) * 1000.0 / maxf(1.0, float(m["th"]))
    m["projected"] = bool(m.get("projected", false))
    return m

## The projected machines released at the halving that opens epoch
## START_EPOCH + gen (gen 1 = the 2028 halving).
static func generation(gen: int) -> Array:
    var out: Array = []
    if gen < 1:
        return out
    var epoch := START_EPOCH + gen
    var frontier := frontier_jth(gen)
    for raw in GEN_LINEUP:
        var tier: Dictionary = raw
        var cooling := String(tier["cooling"])
        var th := float(GEN_BASE[cooling]) * float(tier["th_share"]) * pow(TH_GROWTH, gen)
        var jth := frontier * float(tier["jth_mult"])
        out.append(_with_jth({
            "id": "e%d_%s" % [epoch, String(tier["suffix"])],
            "name": "E%d %s" % [epoch, String(tier["label"])],
            "maker": "Projected", "year": 2024 + 4 * epoch - 16, "cooling": cooling,
            "th": snappedf(th, 1.0), "kw": snappedf(th * jth / 1000.0, 0.001),
            "projected": true, "gen": gen,
        }))
    return out

## Every model released by the time `halvings` subsidy cuts have happened.
static func released(halvings: int) -> Array:
    var out: Array = []
    for m in REAL_MODELS:
        out.append(_with_jth(m))
    for gen in range(1, maxi(0, halvings) + 1):
        out.append_array(generation(gen))
    return out

static func best_jth(models: Array) -> float:
    var best := INF
    for m in models:
        best = minf(best, float((m as Dictionary)["jth"]))
    return best if best < INF else FRONTIER_JTH_2026

static func find(models: Array, id: String) -> Dictionary:
    for m in models:
        if String((m as Dictionary)["id"]) == id:
            return m
    return {}

## Price per TH/s for a machine `jth` when the frontier is `frontier`. A TH/s
## gets cheaper as the whole industry gets more efficient.
static func price_per_th(jth: float, frontier: float) -> float:
    var r := maxf(FRONTIER_JTH_2026, jth / maxf(0.1, frontier) * FRONTIER_JTH_2026)
    var value := float((PRICE_POINTS[-1] as Array)[1])
    for i in range(PRICE_POINTS.size() - 1):
        var a: Array = PRICE_POINTS[i]
        var b: Array = PRICE_POINTS[i + 1]
        if r <= float(b[0]):
            var t := (r - float(a[0])) / (float(b[0]) - float(a[0]))
            value = exp(lerpf(log(float(a[1])), log(float(b[1])), t))
            break
    return value * frontier / FRONTIER_JTH_2026

static func unit_price(model: Dictionary, frontier: float) -> float:
    return float(model["th"]) * price_per_th(float(model["jth"]), frontier)

## Hydro and immersion machines need the top cooling level.
static func cooling_ok(model: Dictionary, cooling_level: int) -> bool:
    return String(model["cooling"]) == "air" or cooling_level >= 2

## Machines still worth selling new: within 3.5x of the frontier's J/TH.
static func on_sale(models: Array, cooling_level: int) -> Array:
    var frontier := best_jth(models)
    var out: Array = []
    for m in models:
        var model: Dictionary = m
        if float(model["jth"]) <= frontier * 3.5 and cooling_ok(model, cooling_level):
            out.append(model)
    out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["jth"]) > float(b["jth"]))
    return out

## Rivals run the model their research level reaches; the list grows at each
## halving, so a rival that stops researching falls behind the frontier.
static func rival_model(models: Array, tech_level: int) -> Dictionary:
    var ladder: Array = models.duplicate()
    ladder.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["jth"]) > float(b["jth"]))
    var idx := clampi(tech_level / 6, 0, ladder.size() - 1)
    return ladder[idx]

## Daily profit of one machine on power at `power` $/kWh, before its fixed
## operating cost. A machine that cannot cover its power is switched off.
static func power_margin(model: Dictionary, hashprice: float, power: float) -> float:
    return float(model["th"]) * hashprice - float(model["kw"]) * 1.06 * 24.0 * power

## What a company buys depends on its standing (the rival bands):
##   DISTRESSED / STRETCHED: survival, the cheapest air machine that earns;
##   STABLE: payback, the air machine that pays for itself fastest;
##   STRONG: efficiency, the most efficient air machine it can afford;
##   DOMINANT: frontier, the most efficient machine of any cooling.
## Everyone keeps a reserve: a model costing more than cash / 50 is out of
## reach, so small companies stay on cheap air whatever their band.
const BAND_STRATEGY := {"DISTRESSED": "survival", "STRETCHED": "survival", "STABLE": "payback", "STRONG": "efficiency", "DOMINANT": "frontier"}

static func strategy_model(models: Array, band: String, cash: float, hashprice: float, power: float) -> Dictionary:
    var strategy := String(BAND_STRATEGY.get(band, "payback"))
    var frontier := best_jth(models)
    var pool := on_sale(models, 2 if strategy == "frontier" else 0)
    var priced: Array = []
    for m in pool:
        var model: Dictionary = (m as Dictionary).duplicate()
        model["price"] = unit_price(model, frontier)
        model["daily"] = power_margin(model, hashprice, power) - 0.38
        priced.append(model)
    if priced.is_empty():
        return {}
    var affordable := priced.filter(func(m: Dictionary) -> bool: return float(m["price"]) * 50.0 <= cash)
    if affordable.is_empty():
        # Nothing fits the reserve: the cheapest machine on sale.
        affordable = [priced.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if float(a["price"]) <= float(b["price"]) else b)]
    var earning := affordable.filter(func(m: Dictionary) -> bool: return float(m["daily"]) > 0.0)
    if earning.is_empty():
        earning = affordable
    var best: Dictionary = earning[0]
    for m in earning:
        var model: Dictionary = m
        match strategy:
            "survival":
                if float(model["price"]) < float(best["price"]):
                    best = model
            "payback":
                if _payback(model) < _payback(best):
                    best = model
            _:
                if float(model["jth"]) < float(best["jth"]):
                    best = model
    best["strategy"] = strategy
    return best

static func _payback(model: Dictionary) -> float:
    return float(model["price"]) / float(model["daily"]) if float(model["daily"]) > 0.0 else INF
