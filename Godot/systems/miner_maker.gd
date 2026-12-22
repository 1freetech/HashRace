extends RefCounted
## v0.227 Your own miner brand: sell the machines your chips power to the
## rest of the network, against the established makers. Pure rules.
##
## Every month the world's miners buy new machines: growth plus replacing
## worn-out ones, about 2.5% of the installed fleet. Air and hydro are
## separate markets. Buyers compare each maker's best offer on value (what a
## machine earns over its life per dollar of price and site capacity), then
## weigh brand trust, the
## warranty and how long they would wait for delivery. A logit turns those
## scores into market shares.
##
## You set each model's price (against what a machine that good normally
## sells for), its warranty and your monthly production capacity. Orders
## beyond capacity wait in a backlog; a long wait costs orders and trust.
## Machines fail in the field and come back under warranty; now and then a
## bad batch fails far more often. Shipping on time builds trust.

const DEMAND_SHARE := 0.025
const AVG_TH := 200.0
const SEGMENTS := {"air": 0.65, "hydro": 0.35}
const SENSITIVITY := 6.0
const LIFE_DAYS := 900.0
const BUYER_POWER := 0.06
## What a buyer spends on site capacity (power, cooling, racks) per kW a
## machine draws: why efficient machines win even at a higher price.
const INFRA_PER_KW := 650.0

const LAUNCH_COST := 5000000.0
const START_TRUST := 0.6
const MAX_TRUST := 1.2
const BRAND_TRUST := {"Bitmain": 1.15, "MicroBT": 1.0, "Canaan": 0.75}
const MAKER_COLORS := {"Bitmain": Color("f0b429"), "MicroBT": Color("2f7fd8"), "Canaan": Color("1aa0c8"), "Others": Color("5a636c")}

## [months, label, appeal, blurb]
const WARRANTIES := {
    "6": {"months": 6, "name": "6 months", "appeal": 0.88, "blurb": "The cheapest to carry; buyers notice."},
    "12": {"months": 12, "name": "1 year", "appeal": 1.0, "blurb": "What every big maker offers."},
    "24": {"months": 24, "name": "2 years", "appeal": 1.12, "blurb": "Wins buyers, but you repair twice as long."},
}
const WARRANTY_ORDER := ["6", "12", "24"]
## Units a month; reserving fab and assembly lines costs a fee per unit of capacity.
const CAPACITIES := [1000, 3000, 8000, 20000]
const CAPACITY_FEE := 35.0
const PRICE_MIN := 0.70
const PRICE_MAX := 1.30
const PRICE_STEP := 0.05

const FIELD_FAIL_YEAR := 0.04
const REPAIR_SHARE := 0.55
const BAD_BATCH_FAIL := 0.12
const CANCEL_SHARE := 0.15

static func warranty(id: String) -> Dictionary:
    return WARRANTIES.get(id, WARRANTIES["12"])

static func segment(cooling: String) -> String:
    return "air" if cooling == "air" else "hydro"

## Profit over a machine's life per dollar it takes to buy and house it:
## what buyers compare.
static func value(th: float, kw: float, price: float, usd_per_th_day: float) -> float:
    var day := th * usd_per_th_day - kw * 24.0 * BUYER_POWER
    return maxf(0.0, day * LIFE_DAYS) / maxf(1.0, price + kw * INFRA_PER_KW)

static func lead_factor(lead_months: float) -> float:
    return 1.0 / (1.0 + 0.35 * maxf(0.0, lead_months - 1.0))

## offers: [{maker, value, trust, warranty, lead}] -> the same offers with "share".
static func shares(offers: Array) -> Array:
    var best := 0.0
    for o in offers:
        best = maxf(best, float(o["value"]))
    var total := 0.0
    for o in offers:
        var rel := float(o["value"]) / maxf(0.0001, best)
        var w := float(o["trust"]) * float(o.get("warranty", 1.0)) * lead_factor(float(o.get("lead", 1.0))) * exp(SENSITIVITY * (rel - 1.0))
        o["w"] = w
        total += w
    for o in offers:
        o["share"] = float(o["w"]) / maxf(0.0001, total)
    return offers

static func demand_units(network_th: float, seg: String) -> float:
    return network_th / AVG_TH * DEMAND_SHARE * float(SEGMENTS.get(seg, 0.5))

## Chance a month's production is a bad batch: worse on less mature nodes.
static func bad_batch_chance(node_yield: float) -> float:
    return clampf((1.0 - node_yield) * 0.25, 0.01, 0.15)

## Repair cost this month for machines still under warranty.
static func claims(units: float, fail_year: float, unit_cost: float) -> float:
    return units * fail_year / 12.0 * unit_cost * REPAIR_SHARE

static func trust_label(t: float) -> String:
    if t >= 1.05:
        return "trusted"
    if t >= 0.85:
        return "established"
    if t >= 0.7:
        return "known"
    return "new and unproven"

# --- Building a machine around a chip ------------------------------------------
# A chip is a die. A machine is three hashboards of those dies, a power
# supply, fans or cold plates, a control board and firmware, in a chassis.
# Each choice moves hashrate, power, build cost and how buyers see it.

const MACHINE_NRE := 1500000.0
const MACHINE_DAYS := 60.0
const RENAME_COST := 250000.0

## chips per hashboard
const BOARDS := {
    "compact": {"name": "Compact (fewer chips)", "th": 0.80, "kw": 0.80, "cost": 0.82, "appeal": 1.0, "nre": 0.0, "blurb": "Fewer chips a board: cheaper, cooler, less hashrate."},
    "standard": {"name": "Standard", "th": 1.0, "kw": 1.0, "cost": 1.0, "appeal": 1.0, "nre": 0.0, "blurb": "The usual three boards of chips."},
    "dense": {"name": "Dense (more chips)", "th": 1.20, "kw": 1.22, "cost": 1.18, "appeal": 1.0, "nre": 300000.0, "blurb": "More chips a board: more hashrate in the same rack slot, a little less efficient."},
}
const BOARD_ORDER := ["compact", "standard", "dense"]
## clock and voltage the factory sets
const TUNES := {
    "eco": {"name": "Eco clocks", "th": 0.85, "kw": 0.765, "cost": 1.0, "appeal": 1.0, "nre": 0.0, "blurb": "Lower clocks and voltage: 15% less hashrate, 10% better J/TH."},
    "stock": {"name": "Stock clocks", "th": 1.0, "kw": 1.0, "cost": 1.0, "appeal": 1.0, "nre": 0.0, "blurb": "The chip at its designed clock."},
    "turbo": {"name": "Turbo clocks", "th": 1.12, "kw": 1.21, "cost": 1.0, "appeal": 1.0, "nre": 0.0, "blurb": "Pushed hard: 12% more hashrate, 8% worse J/TH."},
}
const TUNE_ORDER := ["eco", "stock", "turbo"]
const PSUS := {
    "standard": {"name": "Standard PSU (94%)", "th": 1.0, "kw": 1.0, "parts": 0.0, "appeal": 1.0, "nre": 0.0, "blurb": "A 94%-efficient supply: what most machines ship with."},
    "titanium": {"name": "Titanium PSU (96.5%)", "th": 1.0, "kw": 0.974, "parts": 120.0, "appeal": 1.02, "nre": 0.0, "blurb": "2.5 points more efficient: less power lost as heat, $120 more a machine."},
}
const PSU_ORDER := ["standard", "titanium"]
const THERMALS := {
    "standard": {"name": "Standard fans / plates", "th": 1.0, "kw": 1.0, "parts": 0.0, "appeal": 1.0, "nre": 0.0, "blurb": "Four high-speed fans (air) or stock cold plates (hydro)."},
    "premium": {"name": "Quiet fans / premium plates", "th": 1.0, "kw": 0.985, "parts": 90.0, "appeal": 1.04, "nre": 200000.0, "blurb": "Quieter, cooler chips and a bit less power: hosting sites like it."},
}
const THERMAL_ORDER := ["standard", "premium"]
const FIRMWARES := {
    "stock": {"name": "Stock firmware", "th": 1.0, "kw": 1.0, "parts": 0.0, "appeal": 1.0, "nre": 0.0, "blurb": "Runs the machine; nothing fancy."},
    "autotune": {"name": "Autotuning firmware", "th": 1.0, "kw": 0.97, "parts": 0.0, "appeal": 1.05, "nre": 800000.0, "blurb": "Tunes every chip's voltage on its own, and lets owners pick power modes: 3% better J/TH."},
}
const FIRMWARE_ORDER := ["stock", "autotune"]

static func machine_spec(die: Dictionary, choice: Dictionary) -> Dictionary:
    var th := float(die["th"])
    var kw := float(die["kw"])
    var cost := 1.0
    var parts := 0.0
    var appeal := 1.0
    var nre := MACHINE_NRE
    for pair in [[BOARDS, "boards"], [TUNES, "tune"], [PSUS, "psu"], [THERMALS, "thermal"], [FIRMWARES, "firmware"]]:
        var o: Dictionary = (pair[0] as Dictionary)[String(choice[pair[1]])]
        th *= float(o["th"])
        kw *= float(o["kw"])
        cost *= float(o.get("cost", 1.0))
        parts += float(o.get("parts", 0.0))
        appeal *= float(o["appeal"])
        nre += float(o["nre"])
    return {"th": th, "kw": kw, "jth": kw * 1000.0 / maxf(1.0, th), "cost_mult": cost, "parts": parts, "appeal": appeal, "nre": nre}

static func valid_name(n: String) -> bool:
    var t := n.strip_edges()
    return t.length() >= 2 and t.length() <= 24
