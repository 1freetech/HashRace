extends RefCounted
## The living economy's shocks. Each event has a yearly chance, a duration
## and effects the world reads while it is active. Pure data and rules; the
## world rolls them as time settles and applies the multipliers.
##
## Effects:
##   power_market  x market power price (a fixed contract shields you)
##   power_all     x every power price (a tax: contracts do not shield)
##   asic_price    x new-machine list prices
##   fees          x transaction fees (applied at start, removed at end)
##   heat          + degrees C on every hour
##   curtail       x the daily chance of a grid curtailment call
##   rate          + federal rate (one-off at start)
##   moratorium    no new mining builds in one region
##   season        only starts between these days of the year

const EVENTS: Array = [
    {"id": "energy_crisis", "name": "Energy crisis", "per_year": 0.22, "days": [60, 180], "alert": "pause",
        "effects": {"power_market": 1.35}, "news": "ENERGY CRISIS: gas shortfall sends wholesale power up 35%; fixed contracts are shielded"},
    {"id": "carbon_fee", "name": "Carbon fee", "per_year": 0.10, "days": [365, 730], "alert": "pause",
        "effects": {"power_all": 1.07}, "news": "REGULATION: carbon fee adds 7% to every power bill"},
    {"id": "moratorium", "name": "Mining moratorium", "per_year": 0.09, "days": [180, 365], "alert": "pause",
        "effects": {"moratorium": true}, "news": "REGULATION: %s declares a moratorium on new mining loads"},
    {"id": "chip_breakthrough", "name": "Chip breakthrough", "per_year": 0.14, "days": [150, 210], "alert": "notify",
        "effects": {"asic_price": 0.85}, "news": "BREAKTHROUGH: new packaging yields cut ASIC prices 15%"},
    {"id": "fab_shortage", "name": "Fab shortage", "per_year": 0.14, "days": [120, 240], "alert": "notify",
        "effects": {"asic_price": 1.25}, "news": "SUPPLY SHOCK: wafer shortage lifts ASIC prices 25%"},
    {"id": "fee_spike", "name": "Fee spike", "per_year": 0.45, "days": [7, 30], "alert": "notify",
        "effects": {"fees": 3.0}, "news": "MEMPOOL FRENZY: transaction fees triple"},
    {"id": "heatwave", "name": "Heatwave", "per_year": 0.7, "days": [7, 14], "alert": "notify", "season": [150, 250],
        "effects": {"heat": 8.0, "curtail": 3.0}, "news": "HEATWAVE: afternoons above 38 C; air-cooled fleets throttle, grid on alert"},
    {"id": "grid_emergency", "name": "Grid emergency", "per_year": 0.25, "days": [14, 30], "alert": "notify",
        "effects": {"curtail": 4.0}, "news": "GRID EMERGENCY: operator expects daily curtailment calls"},
    {"id": "rate_shock", "name": "Rate shock", "per_year": 0.12, "days": [1, 1], "alert": "notify",
        "effects": {"rate": 0.015}, "news": "RATE SHOCK: central bank hikes 150 basis points"},
]
## Daily chance of a curtailment call on an ordinary day.
const BASE_CURTAIL_PER_DAY := 0.02
## A curtailment call: price multiplier during the window.
const CURTAIL_MULT := 3.0

static func find(id: String) -> Dictionary:
    for e in EVENTS:
        if String((e as Dictionary)["id"]) == id:
            return e
    return {}

## Chance that an event with yearly chance p starts within `days`.
static func chance(per_year: float, days: float) -> float:
    return 1.0 - pow(1.0 - clampf(per_year, 0.0, 0.999), maxf(0.0, days) / 365.25)

static func in_season(def: Dictionary, day: float) -> bool:
    if not def.has("season"):
        return true
    var doy := fposmod(day, 365.25)
    var s: Array = def["season"]
    return doy >= float(s[0]) and doy <= float(s[1])

## Roll the events that start during a chunk of `days` ending at `day`.
## active: list of running events (an event never stacks with itself).
## roll: a Callable returning a float in [0, 1).
static func roll_starts(day: float, days: float, active: Array, roll: Callable) -> Array:
    var started: Array = []
    for raw in EVENTS:
        var def: Dictionary = raw
        if is_active(active, String(def["id"])) or not in_season(def, day):
            continue
        if float(roll.call()) < chance(float(def["per_year"]), days):
            var span: Array = def["days"]
            var length := lerpf(float(span[0]), float(span[1]), float(roll.call()))
            started.append({"id": String(def["id"]), "start": day, "end": day + length})
    return started

static func is_active(active: Array, id: String) -> bool:
    for raw in active:
        if String((raw as Dictionary)["id"]) == id:
            return true
    return false

## Product (or sum, for heat) of one effect across running events.
static func effect(active: Array, key: String, neutral: float = 1.0) -> float:
    var v := neutral
    for raw in active:
        var def := find(String((raw as Dictionary)["id"]))
        var fx: Dictionary = def.get("effects", {})
        if not fx.has(key):
            continue
        if key == "heat" or key == "rate":
            v += float(fx[key])
        else:
            v *= float(fx[key])
    return v

## Curtailment windows that start during a chunk: [{start, end, mult}].
## A call is announced for the late afternoon: 17:00 to 20:00.
static func roll_curtailment(chunk_start: float, days: float, curtail_mult: float, roll: Callable) -> Array:
    var out: Array = []
    if days > 3.0:
        return out
    var d := floorf(chunk_start)
    while d < chunk_start + days:
        var start := d + 17.0 / 24.0
        if start >= chunk_start and float(roll.call()) < BASE_CURTAIL_PER_DAY * curtail_mult:
            out.append({"start": start, "end": d + 20.0 / 24.0, "mult": CURTAIL_MULT})
        d += 1.0
    return out
