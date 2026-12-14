extends RefCounted
## What happens inside a day. Power prices move by the hour (cheap overnight,
## a dip at solar noon, an expensive 4-9 pm peak), solar and wind follow the
## sun and the night, afternoons get hot, and the grid sometimes calls a
## curtailment window. A run policy decides which hours the fleet mines.
##
## The economy still settles in whole chunks of time (a day at midnight, or a
## turn). window() integrates these hourly curves over the chunk and returns
## three factors that scale the chunk's settlement:
##   hash: share of the day's hashrate actually produced (policy + heat)
##   energy: share of hours the fleet drew power
##   power: power bill relative to a flat price all day (includes energy)
## With the ALWAYS policy, no heat and no curtailment, all three are 1.0,
## so day-averaged balance is unchanged.

## $/kWh multiplier by hour of day (0..23), mean exactly 1.0 after norm.
const RAW_PRICE := [0.72, 0.70, 0.68, 0.68, 0.70, 0.78, 0.92, 1.02, 1.00, 0.92, 0.84, 0.80,
    0.80, 0.82, 0.88, 1.00, 1.38, 1.62, 1.70, 1.58, 1.30, 1.08, 0.92, 0.80]
const PEAK_START := 16
const PEAK_END := 21
const POLICIES := ["always", "skip_peak", "smart"]
const POLICY_NAMES := {"always": "ALWAYS ON", "skip_peak": "SKIP 4-9 PM PEAK", "smart": "SMART (only profitable hours)"}
## Air-cooled machines lose 2% of hashrate per degree C above this, +4 C per
## cooling level.
const HEAT_THRESHOLD_C := 32.0
const HEAT_LOSS_PER_C := 0.02
## A temperate site: mean 14 C, +-11 C over the year (warmest late July),
## +-6 C over the day (warmest 15:00).
const MEAN_C := 14.0
const SEASON_C := 11.0
const DAY_C := 6.0

static func _price_mean() -> float:
    var s := 0.0
    for p in RAW_PRICE:
        s += float(p)
    return s / float(RAW_PRICE.size())

static func price(hour: int) -> float:
    return float(RAW_PRICE[posmod(hour, 24)]) / _price_mean()

static func is_peak(hour: int) -> bool:
    var h := posmod(hour, 24)
    return h >= PEAK_START and h < PEAK_END

## Solar output as a share of nameplate at this hour (0 at night).
static func solar(hour_f: float) -> float:
    return maxf(0.0, sin(PI * (hour_f - 6.0) / 12.0))

## Wind output as a share of its daily mean: stronger at night.
static func wind(hour_f: float) -> float:
    return 1.0 + 0.25 * cos(TAU * (hour_f - 3.0) / 24.0)

## Air temperature (C) on campaign day `day` (0 = 1 Jan) at hour_f.
static func temperature(day: float, hour_f: float, bonus: float = 0.0) -> float:
    var doy := fposmod(day, 365.25)
    return MEAN_C + SEASON_C * cos(TAU * (doy - 205.0) / 365.25) + DAY_C * cos(TAU * (hour_f - 15.0) / 24.0) + bonus

static func heat_derate(temp_c: float, cooling_level: int, air_share: float) -> float:
    var threshold := HEAT_THRESHOLD_C + 4.0 * float(maxi(0, cooling_level))
    return clampf(air_share, 0.0, 1.0) * clampf((temp_c - threshold) * HEAT_LOSS_PER_C, 0.0, 0.5)

## Price multiplier from curtailment windows at absolute day t.
## windows: [{"start": day, "end": day, "mult": x}]
static func curtail_mult(t: float, windows: Array) -> float:
    var m := 1.0
    for raw in windows:
        var w: Dictionary = raw
        if t >= float(w["start"]) and t < float(w["end"]):
            m = maxf(m, float(w.get("mult", 3.0)))
    return m

## Does the fleet run this hour? breakeven: revenue per kWh / flat $/kWh.
static func runs(policy: String, hour: int, p: float, breakeven: float, curtailed: bool, dr_enrolled: bool) -> bool:
    if curtailed and dr_enrolled:
        return false
    match policy:
        "skip_peak":
            return not is_peak(hour)
        "smart":
            return breakeven >= p
    return true

## Integrate the hourly curves over [start_day, start_day + span_days).
## ctx: policy, breakeven, cooling_level, air_share, heat_bonus, windows,
## dr_enrolled. Long spans use one representative day at the midpoint season.
static func window(start_day: float, span_days: float, ctx: Dictionary) -> Dictionary:
    if span_days <= 0.0:
        return {"hash": 1.0, "energy": 1.0, "power": 1.0}
    var policy := String(ctx.get("policy", "always"))
    var breakeven := float(ctx.get("breakeven", 99.0))
    var cooling := int(ctx.get("cooling_level", 0))
    var air := float(ctx.get("air_share", 1.0))
    var bonus := float(ctx.get("heat_bonus", 0.0))
    var windows: Array = ctx.get("windows", [])
    var dr := bool(ctx.get("dr_enrolled", false))
    # A fixed contract is a flat price: no curve, no curtailment premium.
    var flat := bool(ctx.get("flat", false))
    var t0 := start_day
    var t1 := start_day + span_days
    if span_days > 3.0:
        # Representative day: whole days repeat the same hourly shape.
        t0 = floorf(start_day + span_days * 0.5)
        t1 = t0 + 1.0
        windows = []
    var w_total := 0.0
    var hash_sum := 0.0
    var energy := 0.0
    var power := 0.0
    var t := t0
    var guard := 0
    while t < t1 - 1e-9 and guard < 200:
        guard += 1
        var hour_start := floorf(t * 24.0 + 1e-9) / 24.0
        var step_end := minf(t1, hour_start + 1.0 / 24.0)
        var w := step_end - t
        var hour := int(floorf(fposmod(t, 1.0) * 24.0 + 1e-9)) % 24
        var cm := 1.0 if flat else curtail_mult(t, windows)
        var p := 1.0 if flat else price(hour) * cm
        if runs(policy, hour, p, breakeven, cm > 1.0, dr):
            var temp := temperature(t, float(hour) + 0.5, bonus)
            hash_sum += w * (1.0 - heat_derate(temp, cooling, air))
            energy += w
            power += w * p
        w_total += w
        t = step_end
    if w_total <= 0.0:
        return {"hash": 1.0, "energy": 1.0, "power": 1.0}
    return {"hash": hash_sum / w_total, "energy": energy / w_total, "power": power / w_total}
