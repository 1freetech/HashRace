extends RefCounted

# v0.217 The hashprice market. Hashprice is what one unit of hashrate earns
# a day: $/PH/day = 144 blocks x (subsidy + fees) x BTC price / network PH.
# It falls as the network grows, halves (less the fee share) at a halving,
# and swings with the Bitcoin price and fees. Miners hedge it like real
# miners do:
#   SWAP  - sell a share of your hashrate forward at a fixed $/PH/day. Each
#           day you receive (strike - hashprice) x PH: positive when
#           hashprice falls, negative when it rallies. The desk holds 10% of
#           the notional as collateral until it ends.
#   FLOOR - buy a put: pay a premium up front; each day you receive
#           max(0, strike - hashprice) x PH. No downside past the premium.
# The desk prices both off its own forward curve: today's hashprice drifting
# down with network growth, cut at the next halving.

const DESKS: Array = ["Blockrate Desk", "Hashwave Capital", "Northgate Derivatives", "Satstream Markets"]
## The desk's expected network growth: hashprice drifts down about 33% a
## year at a steady Bitcoin price.
const DECAY_PER_DAY := 0.0011
## Annual volatility of hashprice the desk charges for.
const VOL := 0.65
const SWAP_COLLATERAL := 0.10
const FLOOR_MARKUP := 1.15
const MAX_HEDGE_SHARE := 0.90
const TERMS: Array = [90, 180, 365]
const SHARES: Array = [0.25, 0.5]
const FLOOR_LEVELS: Array = [0.7, 0.8, 0.9]

static func hashprice_ph(reward_btc: float, btc: float, network_th: float) -> float:
    return 144.0 * maxf(0.0, reward_btc) * maxf(0.0, btc) / maxf(1.0, network_th) * 1000.0

## Hashprice after a halving, as a share of before: the subsidy halves, the
## fees don't.
static func halving_cut(subsidy: float, fees: float) -> float:
    var total := maxf(1e-9, subsidy + fees)
    return clampf((subsidy * 0.5 + fees) / total, 0.0, 1.0)

## The desk's average expected hashprice over the next `days`, given the
## next halving `to_halving` days away (-1 = none left) and its cut.
static func curve_average(spot: float, days: float, to_halving: float, cut: float) -> float:
    var t := maxf(1.0, days)
    var d := DECAY_PER_DAY
    var h := t if to_halving < 0.0 else clampf(to_halving, 0.0, t)
    var before := (1.0 - exp(-d * h)) / d
    var after := (exp(-d * h) - exp(-d * t)) / d
    return spot * (before + cut * after) / t

## The desk's spread for a swap of `days`: 3% plus about 0.4% a month.
static func swap_spread(days: float) -> float:
    return 0.03 + 0.004 * days / 30.0

static func swap_strike(spot: float, days: float, to_halving: float, cut: float) -> float:
    return curve_average(spot, days, to_halving, cut) * (1.0 - swap_spread(days))

static func _ncdf(x: float) -> float:
    # Abramowitz and Stegun 7.1.26.
    var z := absf(x) / sqrt(2.0)
    var t := 1.0 / (1.0 + 0.3275911 * z)
    var y := 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-z * z)
    return 0.5 * (1.0 + (y if x >= 0.0 else -y))

## Fair value of a put on the average over `days` (per PH-day).
static func put_value(forward: float, strike: float, days: float) -> float:
    var f := maxf(1e-6, forward)
    var k := maxf(1e-6, strike)
    # Averaging over the term cuts the variance to about a third.
    var s := VOL * sqrt(maxf(1.0, days) / 365.0 / 3.0)
    var d1 := (log(f / k) + 0.5 * s * s) / s
    var d2 := d1 - s
    return maxf(0.0, k * _ncdf(-d2) - f * _ncdf(-d1))

## Premium per PH-day for a floor at `level` of today's hashprice.
static func floor_premium(spot: float, level: float, days: float, to_halving: float, cut: float) -> float:
    var f := curve_average(spot, days, to_halving, cut)
    return put_value(f, spot * level, days) * FLOOR_MARKUP

## One day's settlement of a hedge at hashprice `hp` (positive = paid to you).
static func daily_payout(hedge: Dictionary, hp: float) -> float:
    var ph := float(hedge.get("ph", 0.0))
    var k := float(hedge.get("strike", 0.0))
    if String(hedge.get("kind", "")) == "floor":
        return maxf(0.0, k - hp) * ph
    return (k - hp) * ph

## What closing a hedge early is worth to you now (negative = you pay).
static func close_value(hedge: Dictionary, spot: float, left_days: float, to_halving: float, cut: float) -> float:
    if left_days <= 0.0:
        return 0.0
    var ph := float(hedge.get("ph", 0.0))
    var k := float(hedge.get("strike", 0.0))
    var f := curve_average(spot, left_days, to_halving, cut)
    if String(hedge.get("kind", "")) == "floor":
        # The desk buys it back below fair value.
        return put_value(f, k, left_days) * ph * left_days * 0.7
    var mtm := (k - f) * ph * left_days
    return mtm * 0.97 if mtm > 0.0 else mtm

## A distressed rival's miners: 40 to 60% off the used value, the worse
## its position the deeper the cut.
static func fire_sale_price(unit_value: float, score: float) -> float:
    return maxf(1.0, unit_value * clampf(0.6 + 0.25 * score, 0.4, 0.6))
