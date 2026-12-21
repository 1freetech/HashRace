extends RefCounted
## v0.226 Run your own mining pool. Pure rules: no scene or state.
##
## How a real pool works, in short: miners point their machines at your
## servers and send "shares" (proof they are working). When anyone in the
## pool finds a block, the reward comes to you and you pay the miners for
## their work, keeping a fee.
##
## The pool finds blocks in proportion to its share of the network's
## hashrate, about 4,320 blocks a month across the whole network, but the
## count in any one month is luck: a pool expecting 10 blocks finds 6 one
## month and 14 the next (a Poisson spread). WHO carries that luck is the
## payout scheme:
##   FPPS  you pay members for every share at the expected rate, block
##         reward and transaction fees, whatever you find. You carry the
##         luck. Miners love it, so it charges the highest fee.
##   PPS+  the same for the block subsidy; transaction fees are shared by
##         luck. A little less risk for you, a little less appeal.
##   PPLNS members are paid out of the blocks you actually find. They
##         carry the luck, you only keep the fee: safe for a new pool, but
##         miners want a lower fee for the swings.
## Servers decide stale shares (work that arrives too late to count) and
## how well the pool rides out an attack.

const BLOCKS_PER_MONTH := 4320.0
## Hashrate that shops around for a pool: small miners, hosting clients and
## home miners, as a share of the network. The rest is locked into the big
## incumbent pools.
const ADDRESSABLE := 0.08
## How strongly the incumbent pools pull against you (in appeal points).
const INCUMBENTS := 10.0
## Members move this share of the way to where they want to be each month.
const DRIFT := 0.3
const FOUND_COST := 400000.0
const NEED_TH := 2000.0  # 2 PH/s of your own

const SCHEMES := {
    "fpps": {"name": "FPPS", "appeal": 1.3, "risk": 1.0, "fee_norm": 2.5,
        "blurb": "Full Pay Per Share: you pay members for every share, block reward and transaction fees, whatever the pool finds. You carry all the luck. Miners' favourite."},
    "pps": {"name": "PPS+", "appeal": 1.2, "risk": 0.95, "fee_norm": 2.2,
        "blurb": "Pay Per Share Plus: a fixed payout for the block reward; transaction fees are shared from blocks actually found. You carry most of the luck."},
    "pplns": {"name": "PPLNS", "appeal": 0.9, "risk": 0.0, "fee_norm": 1.0,
        "blurb": "Pay Per Last N Shares: members are paid from the blocks the pool actually finds. They carry the luck; you just keep the fee. The safe start."},
}
const SCHEME_ORDER := ["pplns", "pps", "fpps"]

const TIERS := {
    "basic": {"name": "Basic", "cost": 20000.0, "stale": 0.015, "ddos": 0.12, "appeal": 0.85,
        "blurb": "Two rented servers in one data centre and an on-call engineer. Cheap, but a DDoS attack can knock you off line."},
    "redundant": {"name": "Redundant", "cost": 55000.0, "stale": 0.007, "ddos": 0.04, "appeal": 1.0,
        "blurb": "Servers in three data centres with failover, DDoS filtering and a small ops team."},
    "global": {"name": "Global", "cost": 140000.0, "stale": 0.003, "ddos": 0.01, "appeal": 1.12,
        "blurb": "Stratum servers on four continents, low latency everywhere, 24/7 staff. Fewest stale shares."},
}
const TIER_ORDER := ["basic", "redundant", "global"]

const FEE_MIN := 0.5
const FEE_MAX := 4.0

## One-click setups for players who don't want to tune.
const PRESETS := {
    "starter": {"name": "Starter", "scheme": "pplns", "fee": 1.0, "tier": "basic", "blurb": "Low risk and low cost while you build a name. Recommended for a first pool."},
    "balanced": {"name": "Balanced", "scheme": "pps", "fee": 2.2, "tier": "redundant", "blurb": "A steady payout miners like and solid servers. Needs a cash reserve for bad-luck months."},
    "premium": {"name": "Premium", "scheme": "fpps", "fee": 2.8, "tier": "global", "blurb": "The full-service pool big miners look for. Highest appeal, highest running cost and luck risk."},
}
const PRESET_ORDER := ["starter", "balanced", "premium"]

## Members that join get a name, for the members list.
const MEMBER_NAMES := ["Harbor Hash Co-op", "Prairie Pods", "Glacier Bit Farm", "Two Rivers Hosting", "Copperline Mining",
    "Night Owl Miners", "Basalt Digital", "Ridgeback Hash", "Old Mill Compute", "Solstice Hosting", "Tidewater Bits", "Kestrel Mining",
    "Lantern Hash", "Iron Gate Pods", "Driftwood Data", "Summit Home Miners"]

static func scheme(id: String) -> Dictionary:
    return SCHEMES.get(id, SCHEMES["pplns"])

static func tier(id: String) -> Dictionary:
    return TIERS.get(id, TIERS["basic"])

## How much a miner shopping for a pool wants this one (about 0.5 to 3).
static func appeal(scheme_id: String, fee: float, tier_id: String, rep: float, total_th: float) -> float:
    var s := scheme(scheme_id)
    var fee_f := exp(-(fee - float(s["fee_norm"])) * 0.55)
    var rep_f := 0.6 + clampf(rep, 0.0, 100.0) / 100.0 * 0.8
    var size_f := 1.0 + 0.15 * log(1.0 + total_th / 100000.0) / log(10.0)
    return float(s["appeal"]) * fee_f * float(tier(tier_id)["appeal"]) * rep_f * size_f

## Member hashrate the pool settles at with this appeal.
static func target_th(app: float, network_th: float, rivals_mult: float = 1.0) -> float:
    return network_th * ADDRESSABLE * app / (app + INCUMBENTS * rivals_mult)

## Blocks the pool should find in a month.
static func expected_blocks(pool_th: float, network_th: float) -> float:
    return pool_th / maxf(1.0, network_th) * BLOCKS_PER_MONTH

## A Poisson draw from a unit roll stream (rng: RandomNumberGenerator).
static func poisson(lam: float, rng: RandomNumberGenerator) -> int:
    if lam <= 0.0:
        return 0
    if lam > 40.0:
        return maxi(0, roundi(rng.randfn(lam, sqrt(lam))))
    var l := exp(-lam)
    var k := 0
    var p := 1.0
    while true:
        p *= rng.randf()
        if p <= l:
            break
        k += 1
    return k

## The month's books. found = blocks actually found (after stale shares).
## reward_usd = one block (subsidy + fees) in dollars; fee_share = the part
## of a block that is transaction fees. Members' share m of the pool.
static func month_books(scheme_id: String, fee_pct: float, tier_id: String, member_th: float, own_th: float,
        network_th: float, found: float, reward_usd: float, fee_share: float) -> Dictionary:
    var pool_th := member_th + own_th
    var lam := expected_blocks(pool_th, network_th)
    var m := member_th / maxf(1.0, pool_th)
    var f := fee_pct / 100.0
    var fixed := 0.0
    match scheme_id:
        "fpps":
            fixed = 1.0
        "pps":
            fixed = 1.0 - fee_share
        _:
            fixed = 0.0
    # Members are paid the fixed part at the expected rate and the rest from
    # blocks found; the pool keeps the fee on both.
    var member_gross_expected := lam * m * reward_usd
    var paid_fixed := member_gross_expected * fixed * (1.0 - f)
    var found_member := found * m * reward_usd
    var paid_luck := found_member * (1.0 - fixed) * (1.0 - f)
    var revenue := found_member - paid_fixed - paid_luck
    var cost := float(tier(tier_id)["cost"])
    return {"expected": lam, "found": found, "luck": (found / lam) if lam > 0.0 else 1.0, "member_share": m,
        "member_paid": paid_fixed + paid_luck, "revenue": revenue, "cost": cost, "profit": revenue - cost,
        "fee_income": member_gross_expected * f}

## What the pool earns in a month of perfectly average luck.
static func average_profit(scheme_id: String, fee_pct: float, tier_id: String, member_th: float, own_th: float,
        network_th: float, reward_usd: float, fee_share: float) -> float:
    var lam := expected_blocks(member_th + own_th, network_th) * (1.0 - float(tier(tier_id)["stale"]))
    return float(month_books(scheme_id, fee_pct, tier_id, member_th, own_th, network_th, lam, reward_usd, fee_share)["profit"])

## A bad month (about 1 in 40): how far below average the pool can land.
static func bad_month(scheme_id: String, member_th: float, own_th: float, network_th: float, reward_usd: float, fee_share: float) -> float:
    var lam := expected_blocks(member_th + own_th, network_th)
    var m := member_th / maxf(1.0, member_th + own_th)
    var s := scheme(scheme_id)
    var exposure := float(s["risk"])
    if scheme_id == "pps":
        exposure = 1.0 - fee_share
    return 2.0 * sqrt(maxf(lam, 0.0)) * m * reward_usd * exposure

## Cash a scheme that carries the luck needs on hand: three bad-luck sigma.
static func reserve_needed(scheme_id: String, member_th: float, own_th: float, network_th: float, reward_usd: float, fee_share: float) -> float:
    if scheme_id == "pplns":
        return 0.0
    return bad_month(scheme_id, member_th, own_th, network_th, reward_usd, fee_share) * 1.5

static func risk_label(bad: float, avg: float) -> String:
    if bad <= 0.0:
        return "NONE"
    var r := bad / maxf(1.0, absf(avg) + 1.0)
    if r < 1.0:
        return "LOW"
    if r < 4.0:
        return "MEDIUM"
    return "HIGH"

## A pool is worth about two years of its average month.
static func value(avg_month_profit: float) -> float:
    return maxf(0.0, avg_month_profit) * 24.0
