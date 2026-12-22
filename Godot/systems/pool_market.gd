extends RefCounted
## v0.226 The mining pool market: the pools the network's hashrate points
## at, each with its own payout scheme, fee and incentive. Pure data and
## rules; the month-to-month state lives in player["pool_market"].
##
## Where hashrate goes decides market share:
##   LOCKED    most hashrate stays put (big farms on long contracts, pools
##             run by miners themselves): each pool's loyal base.
##   SHOPPING  about 8% of the network (small miners, hosting clients,
##             home miners) shops around and moves each month toward the
##             pools that appeal most (mining_pool.gd appeal: scheme, fee,
##             servers, reputation, size).
##   FLEETS    every company's machines, yours and each rival's, point at
##             one pool. Rivals move when another pool is clearly better.
## A little hashrate mines solo or on tiny pools.
##
## Your own machines earn through the pool you choose. The game's mining
## revenue has always been net of a 2.0% pool fee, so Lantern (2.0%, no
## incentive, a locked fee) changes nothing; a cheaper pool or a good
## incentive earns more, a dearer one less.

const POOL = preload("res://systems/mining_pool.gd")

const BASELINE_FEE := 2.0
const SOLO := 0.046

## incentive: kind and amount. promo = fee-free days for new members;
## loyalty = fee rebate (points) after `after` days; bonus = extra revenue
## (points of the block reward) from transaction-fee sharing or merge mining.
const POOLS := [
    {"id": "ironvault", "name": "Ironvault Pool", "scheme": "fpps", "fee": 2.5, "tier": "global", "rep": 85.0, "base": 0.27, "color": Color("9aa7b4"),
        "incentive": {"kind": "none"}, "pitch": "The biggest pool on the network: the smoothest payouts there are, at a full FPPS fee."},
    {"id": "lantern", "name": "Lantern Mining Pool", "scheme": "pps", "fee": 2.0, "tier": "redundant", "rep": 78.0, "base": 0.19, "color": Color("ffb347"), "fixed": true,
        "incentive": {"kind": "none"}, "pitch": "The steady one: a 2.0% fee locked since launch. Most new miners start here."},
    {"id": "stratum9", "name": "Stratum Nine", "scheme": "fpps", "fee": 1.6, "tier": "global", "rep": 70.0, "base": 0.14, "color": Color("7fe3ff"),
        "incentive": {"kind": "promo", "days": 90}, "pitch": "Aggressive and growing: a cheap FPPS fee and the first 90 days free for new members."},
    {"id": "meridian", "name": "Meridian Hash", "scheme": "fpps", "fee": 2.8, "tier": "global", "rep": 80.0, "base": 0.12, "color": Color("c792ea"),
        "incentive": {"kind": "bonus", "amount": 1.5}, "pitch": "A premium fee, but its block templates win more transaction fees: +1.5% on the reward."},
    {"id": "copperhash", "name": "Copperhash", "scheme": "pplns", "fee": 0.9, "tier": "redundant", "rep": 65.0, "base": 0.08, "color": Color("e07b39"),
        "incentive": {"kind": "none"}, "pitch": "A lean PPLNS pool: you share the luck and pay under 1%."},
    {"id": "openhash", "name": "OpenHash Collective", "scheme": "pplns", "fee": 0.0, "tier": "basic", "rep": 58.0, "base": 0.04, "color": Color("64ff8c"),
        "incentive": {"kind": "none"}, "pitch": "Non-custodial: payouts go straight from each block to members' wallets, no fee. Small, with basic servers."},
    {"id": "halcyon", "name": "Halcyon Pool", "scheme": "pps", "fee": 2.2, "tier": "redundant", "rep": 72.0, "base": 0.06, "color": Color("5ab0ff"),
        "incentive": {"kind": "loyalty", "amount": 0.6, "after": 180}, "pitch": "Rewards staying: after six months 0.6 points of the fee come back to you."},
    {"id": "granite", "name": "Granite Pool", "scheme": "fpps", "fee": 3.0, "tier": "global", "rep": 75.0, "base": 0.05, "color": Color("b0b0a0"),
        "incentive": {"kind": "bonus", "amount": 1.0}, "pitch": "Merge-mines a second chain on the same work: +1.0% on top, for a 3.0% fee."},
]
const DEFAULT := "lantern"

## Hosting firms that run other people's machines and move them in bulk.
const HOSTS := ["Two Rivers Hosting", "Northgate Colocation", "Basin Power Hosting", "Kiln Data", "Prairie Hash Hosting", "Fjordline Hosting"]

static func info(id: String) -> Dictionary:
    for p in POOLS:
        if String(p["id"]) == id:
            return p
    return {}

static func incentive_text(inc: Dictionary) -> String:
    match String(inc.get("kind", "none")):
        "promo":
            return "%d days fee-free for new members" % int(inc["days"])
        "loyalty":
            return "%.1f-point fee rebate after %d days" % [float(inc["amount"]), int(inc["after"])]
        "bonus":
            return "+%.1f%% extra reward" % float(inc["amount"])
    return "none"

## The fee you actually pay and any bonus, `days` after joining.
static func effective(fee: float, inc: Dictionary, days: float, promo_days: float = 0.0) -> Dictionary:
    var f := fee
    var bonus := 0.0
    match String(inc.get("kind", "none")):
        "promo":
            if days < float(inc["days"]):
                f = 0.0
        "loyalty":
            if days >= float(inc["after"]):
                f = maxf(0.0, f - float(inc["amount"]))
        "bonus":
            bonus = float(inc["amount"])
    if promo_days > 0.0:
        f = maxf(0.0, f - 0.5)
    return {"fee": f, "bonus": bonus}

## Your mining revenue next to the game's baseline (net of a 2% fee).
static func revenue_mult(fee_now: float, bonus: float) -> float:
    return (1.0 - fee_now / 100.0 + bonus / 100.0) / (1.0 - BASELINE_FEE / 100.0)

## Each pool's locked share of the network.
static func locked_share(base: float) -> float:
    return base * (1.0 - POOL.ADDRESSABLE)

static func trend_text(delta_pts: float) -> String:
    if absf(delta_pts) < 0.02:
        return "→ steady"
    return ("▲ +%.2f pts" if delta_pts > 0.0 else "▼ %.2f pts") % delta_pts
