extends RefCounted
## The people behind the rival companies. Every rival has a founder with a
## personality (an archetype) and a memory of what you did to them:
##
## - Outbid a founder at a used-machine auction and they hold a grudge: the
##   next power deal you sign, they undercut you for the same supply.
## - Rescue a founder's company from receivership and they become an ally who
##   sends you deals and never bids against you.
## - Buy a company out and its founder cashes out, then comes back a year or so
##   later with a new company and a grudge.
##
## Pure data and rules; world_v165 applies them to rivals and the player.

## Indexed by company profile (scripts/company_profiles.gd), so it lines up
## with COMPANY_REPS and the towns.
const FOUNDERS: Array = [
    {"name": "Mara Quill", "archetype": "grinder", "comeback": "Vanta Reborn"},
    {"name": "Lux Moreau", "archetype": "showboat", "comeback": "Afterglow Hash"},
    {"name": "Tessa Arkwright", "archetype": "dealmaker", "comeback": "Second Arc Capital"},
    {"name": "Bram Kowal", "archetype": "grinder", "comeback": "Comet Tail Hash"},
    {"name": "Kit Ramsey", "archetype": "risk_taker", "comeback": "Zero Day Mining"},
    {"name": "Sol Navarro", "archetype": "vulture", "comeback": "Blue Ember Mining"},
    {"name": "Wren Okafor", "archetype": "contrarian", "comeback": "Static Ridge"},
    {"name": "Remy Laurent", "archetype": "dealmaker", "comeback": "Offset Mining"},
    {"name": "Ada Brandt", "archetype": "engineer", "comeback": "Forgeworks Digital"},
    {"name": "Gideon Pryce", "archetype": "old_money", "comeback": "Era Two Hash"},
]

## bid: appetite at used auctions (0..1). grudge: how hard a slight lands.
## forgive: grudge points that fade each month. deal_rate: monthly chance an
## ally sends a deal. leverage: share of cash borrowed in a pre-halving boom.
## revenge: how much a grudge raises your next power price, at full grudge.
const ARCHETYPES := {
    "risk_taker": {"label": "Risk-taker", "bid": 0.9, "grudge": 1.4, "forgive": 2.0, "deal_rate": 0.20, "leverage": 0.25, "revenge": 0.14},
    "engineer": {"label": "Cautious engineer", "bid": 0.3, "grudge": 0.6, "forgive": 6.0, "deal_rate": 0.25, "leverage": 0.06, "revenge": 0.05},
    "showboat": {"label": "Showboat", "bid": 0.75, "grudge": 1.1, "forgive": 3.0, "deal_rate": 0.20, "leverage": 0.18, "revenge": 0.09},
    "grinder": {"label": "Grinder", "bid": 0.45, "grudge": 0.8, "forgive": 4.0, "deal_rate": 0.20, "leverage": 0.12, "revenge": 0.06},
    "dealmaker": {"label": "Dealmaker", "bid": 0.5, "grudge": 0.7, "forgive": 5.0, "deal_rate": 0.35, "leverage": 0.12, "revenge": 0.07},
    "vulture": {"label": "Vulture", "bid": 0.8, "grudge": 1.0, "forgive": 2.0, "deal_rate": 0.15, "leverage": 0.10, "revenge": 0.10},
    "contrarian": {"label": "Contrarian", "bid": 0.6, "grudge": 0.9, "forgive": 3.0, "deal_rate": 0.20, "leverage": 0.15, "revenge": 0.08},
    "old_money": {"label": "Old money", "bid": 0.55, "grudge": 1.2, "forgive": 1.0, "deal_rate": 0.20, "leverage": 0.08, "revenge": 0.09},
}

## What each kind of founder says. Moods: neutral, grudge, ally, outbid (you
## just beat them), won (they beat you), revenge (they undercut you), rescued,
## deal (an ally's offer), return (back with a new company), dominant.
const LINES := {
    "risk_taker": {
        "neutral": "Fortune favors the leveraged. Talk fast.",
        "grudge": "You paid up to beat me. Hope it was worth it.",
        "ally": "You bet on me when nobody would. I don't forget that.",
        "outbid": "Enjoy those machines. I'll see you at the utility.",
        "won": "All in. Every time.",
        "revenge": "Signed the utility's block before you could. Nothing personal. It's personal.",
        "rescued": "Best trade you'll ever make. Watch.",
        "deal": "Moving hardware off the books. You get first look.",
        "return": "You bought my company. You didn't buy me.",
        "dominant": "Told you. Max leverage, max hash.",
    },
    "engineer": {
        "neutral": "Show me the J/TH and we can talk.",
        "grudge": "You outbid me on a lot I had modeled. Noted.",
        "ally": "Your bailout kept forty engineers employed. Ask what you need.",
        "outbid": "Overpaying for used silicon. Interesting choice.",
        "won": "We had the numbers. You didn't.",
        "revenge": "We offered the utility a cleaner load profile. They took it.",
        "rescued": "We'll repay this. With interest, on schedule.",
        "deal": "We're retiring units that still have life. Tested, logged, yours.",
        "return": "New shop, better designs. And a long memory.",
        "dominant": "Efficiency compounds. That's all this is.",
    },
    "showboat": {
        "neutral": "Cameras are on. Smile.",
        "grudge": "Everyone saw what you did at that auction. Everyone.",
        "ally": "Partners! Let's get a photo.",
        "outbid": "Cute bid. Watch the headlines.",
        "won": "Another lot, another press release.",
        "revenge": "The utility wanted a household name. That's me.",
        "rescued": "Comeback of the decade. You're in the documentary.",
        "deal": "Exclusive for my favorite partner. Don't tell the press. Do tell the press.",
        "return": "Did you miss me? The market did.",
        "dominant": "Biggest hashrate on the continent. Say it with me.",
    },
    "grinder": {
        "neutral": "Keep the fans spinning and the bills paid.",
        "grudge": "That lot was ours. We'll remember the price.",
        "ally": "You helped. We help back.",
        "outbid": "Fine. There'll be other lots.",
        "won": "Steady wins it.",
        "revenge": "We got to the utility first. That's just business.",
        "rescued": "We'll earn this back.",
        "deal": "Got some spare units. Fair price.",
        "return": "Back to work. Different name, same grind.",
        "dominant": "Showed up every day. That's the secret.",
    },
    "dealmaker": {
        "neutral": "Everything's negotiable. What are you offering?",
        "grudge": "You broke an unspoken deal at that auction.",
        "ally": "My best partner. Let's do another one.",
        "outbid": "Next time, call me first and we split the lot.",
        "won": "Closed it. Always close.",
        "revenge": "I made the utility a better offer. You know how this works.",
        "rescued": "I owe you one. I always pay my debts.",
        "deal": "Got a deal with your name on it.",
        "return": "New company, new terms. Same table.",
        "dominant": "Every deal on the board went through us.",
    },
    "vulture": {
        "neutral": "Who's bleeding this quarter?",
        "grudge": "You took my carcass. I'll find yours.",
        "ally": "Strange times. You saved a vulture.",
        "outbid": "You paid retail for scrap.",
        "won": "Bought at the bottom. As always.",
        "revenge": "Your power deal had a soft spot. I bought it.",
        "rescued": "Didn't think I'd ever be the one picked up.",
        "deal": "Picked up a distressed lot. Splitting it with you.",
        "return": "You fed on me once. I remember the taste.",
        "dominant": "Every downturn made me bigger.",
    },
    "contrarian": {
        "neutral": "If everyone's buying, I'm selling.",
        "grudge": "You bid with the crowd. I'll bet against you.",
        "ally": "You went against consensus to save us. Respect.",
        "outbid": "You'll regret it at the next capitulation.",
        "won": "Nobody wanted it. That's why I did.",
        "revenge": "Took the contract you were sure of. Consensus is a trap.",
        "rescued": "Didn't see that coming. Neither did anyone.",
        "deal": "Buying when others panic. Want in?",
        "return": "Bet against me again. I dare you.",
        "dominant": "Wrong until we were right.",
    },
    "old_money": {
        "neutral": "My family was in energy before you were born.",
        "grudge": "Bad manners at auction. My board noticed.",
        "ally": "You'll find our family remembers its friends.",
        "outbid": "How very eager of you.",
        "won": "Patience, young founder.",
        "revenge": "The utility board and I go back decades.",
        "rescued": "An unexpected kindness. It will be repaid.",
        "deal": "A small favor among friends.",
        "return": "The name changes. The family endures.",
        "dominant": "As it was, so it shall be.",
    },
}

## The founder of a company profile, with its archetype's parameters merged in.
static func founder_for(profile_idx: int) -> Dictionary:
    var f: Dictionary = (FOUNDERS[posmod(profile_idx, FOUNDERS.size())] as Dictionary).duplicate(true)
    var a: Dictionary = ARCHETYPES.get(String(f["archetype"]), ARCHETYPES["grinder"])
    for key in a:
        f[key] = a[key]
    return f

static func archetype(name: String) -> Dictionary:
    return ARCHETYPES.get(name, ARCHETYPES["grinder"])

static func new_memory() -> Dictionary:
    return {"grudge": 0.0, "ally": false, "revenge": "", "log": [], "rescue_owed": 0.0, "offer": {}}

static func line(archetype_name: String, mood: String) -> String:
    var lines: Dictionary = LINES.get(archetype_name, LINES["grinder"])
    return String(lines.get(mood, lines["neutral"]))

## The founder's attitude toward you, from memory.
static func mood(memory: Dictionary) -> String:
    if bool(memory.get("ally", false)):
        return "ally"
    if float(memory.get("grudge", 0.0)) >= 20.0:
        return "grudge"
    return "neutral"

## Record an event in a founder's memory (most recent first, last 6 kept).
static func remember(memory: Dictionary, entry: String) -> void:
    var entries: Array = memory.get("log", [])
    entries.push_front(entry)
    while entries.size() > 6:
        entries.pop_back()
    memory["log"] = entries

## Add a grudge, scaled by the founder's temper; it carries a revenge.
static func wrong(memory: Dictionary, archetype_name: String, points: float, revenge_kind: String) -> void:
    if bool(memory.get("ally", false)):
        # An ally takes a slight as a strain, not a feud.
        memory["ally"] = points < 30.0
        points *= 0.5
    memory["grudge"] = clampf(float(memory.get("grudge", 0.0)) + points * float(archetype(archetype_name)["grudge"]), 0.0, 100.0)
    if float(memory["grudge"]) >= 20.0 and revenge_kind != "":
        memory["revenge"] = revenge_kind

## A month passes: grudges fade; one that fades below 10 drops its revenge.
static func cool(memory: Dictionary, archetype_name: String) -> bool:
    var before := float(memory.get("grudge", 0.0))
    memory["grudge"] = maxf(0.0, before - float(archetype(archetype_name)["forgive"]))
    if float(memory["grudge"]) < 10.0 and String(memory.get("revenge", "")) != "":
        memory["revenge"] = ""
        return true
    return false

## How much a grudge raises your next power price (a fraction).
static func revenge_pct(memory: Dictionary, archetype_name: String) -> float:
    var g := clampf(float(memory.get("grudge", 0.0)), 0.0, 100.0)
    return float(archetype(archetype_name)["revenge"]) * (0.5 + g / 200.0)

## A founder's appetite for a used lot: temper, grudge and standing.
## candidates: [{idx, archetype, cash, score, ally, grudge}]. need: lot cost.
## Returns the hungriest bidder's idx (or -1) and its appetite.
static func auction_bidder(candidates: Array, need: float) -> Dictionary:
    var best := {"idx": -1, "appetite": 0.0}
    for raw in candidates:
        var c: Dictionary = raw
        if bool(c.get("ally", false)) or float(c.get("cash", 0.0)) < need * 0.5:
            continue
        var appetite := float(archetype(String(c["archetype"]))["bid"]) * (1.0 + 0.5 * clampf(float(c.get("score", 0.0)), -1.0, 1.0))
        appetite += clampf(float(c.get("grudge", 0.0)), 0.0, 100.0) / 200.0
        if appetite > float(best["appetite"]):
            best = {"idx": int(c["idx"]), "appetite": appetite}
    return best

## What it costs to beat a bidder: a premium on the lot price.
static func auction_premium(appetite: float) -> float:
    return clampf(0.04 + 0.12 * appetite, 0.04, 0.2)

## A bailout big enough to clear receivership: six months of the company's
## running cost plus a third of its debt, never under $50k.
static func rescue_cost(monthly_opex: float, debt: float) -> float:
    return maxf(50000.0, monthly_opex * 6.0 + debt / 3.0)
