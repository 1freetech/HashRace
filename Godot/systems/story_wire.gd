extends RefCounted
## v0.232 HASHWIRE's newsroom. Reporters follow what really happens in the
## campaign: every story needs its flags to be true on the day it runs, is
## written from the live numbers, and does not repeat for `gap` days. Some
## stories are first parts: `then` runs `after` days later, if its own flags
## still hold. Pure rules; world_v165.gd supplies the context and posts.

## Days between stories (picked at random in this range).
const EVERY := Vector2(5.0, 11.0)

const STORIES := [
    # Your company.
    {"id": "climb", "if": ["first"], "gap": 200, "cat": "MARKETS", "t": "PROFILE: How {you} became the most valuable miner on the map"},
    {"id": "underdog", "if": ["last"], "gap": 200, "cat": "MARKETS", "t": "OPINION: Don't write off {you} just yet"},
    {"id": "ratings", "if": ["strong_dept"], "gap": 120, "cat": "STAFF", "t": "Industry survey rates {you}'s {strong} team {strong_rating} out of 99"},
    {"id": "gap", "if": ["weak_dept"], "gap": 150, "cat": "STAFF", "t": "Analysts: {weak} is the weak link at {you}"},
    {"id": "star", "if": ["star"], "gap": 90, "cat": "STAFF", "t": "Q&A with {you}'s {star}, {star_job}: \"{star_quote}\""},
    {"id": "happy", "if": ["high_morale"], "gap": 180, "cat": "STAFF", "t": "{you} named one of the best places to work in mining"},
    {"id": "tired", "if": ["low_morale"], "gap": 120, "cat": "STAFF", "t": "Staff at {you} describe long shifts and short tempers", "then": "tired2", "after": 45},
    {"id": "cashpile", "if": ["cash"], "gap": 150, "cat": "MARKETS", "t": "What will {you} do with its cash? Bankers have ideas"},
    {"id": "debt", "if": ["debt"], "gap": 120, "cat": "MARKETS", "t": "Bond desk: {you}'s debt now outweighs its cash", "then": "debt2", "after": 60},
    {"id": "famous", "if": ["famous"], "gap": 240, "cat": "REBRANDS", "t": "Schoolchildren can now draw the {you} logo from memory, survey finds"},
    {"id": "fleet", "if": ["big_fleet"], "gap": 180, "cat": "MARKETS", "t": "BY THE NUMBERS: {you} runs {machines} machines. That's a lot of fans"},
    {"id": "robots", "if": ["robots"], "gap": 200, "cat": "MARKETS", "t": "Night shift at {you} includes a robot. Colleagues call it punctual"},
    {"id": "chip", "if": ["chip"], "gap": 240, "cat": "MARKETS", "t": "INSIDE: The {you} chip that has the big makers paying attention"},
    # Research.
    {"id": "lab", "if": ["lab"], "gap": 160, "cat": "MARKETS", "t": "INSIDE THE LAB: {you}'s engineers chase {next}", "then": "lab2", "after": 40},
    {"id": "patents", "if": ["patents"], "gap": 200, "cat": "MARKETS", "t": "{you} now holds {patents}. Lawyers are delighted"},
    {"id": "nolab", "if": ["no_lab", "rich_enough"], "gap": 240, "cat": "MARKETS", "t": "OPINION: {you} buys the best machines. Why not invent them?"},
    # The market and the halving.
    {"id": "up", "if": ["price_up"], "gap": 45, "cat": "MARKETS", "t": "Bitcoin climbs {move}% in a month to {btc}; miners rush for hardware"},
    {"id": "down", "if": ["price_down"], "gap": 45, "cat": "MARKETS", "t": "Bitcoin slides {move}% in a month to {btc}; older machines go dark"},
    {"id": "flat", "if": ["price_flat"], "gap": 120, "cat": "MARKETS", "t": "Quiet month: bitcoin holds near {btc} and traders discover hobbies"},
    {"id": "halving", "if": ["halving_near"], "gap": 60, "cat": "MARKETS", "t": "{halving_days} DAYS: Who survives the next halving?"},
    {"id": "after", "if": ["halving_fresh"], "gap": 300, "cat": "MARKETS", "t": "After the halving: the same electricity now earns half the coins"},
    # Rivals.
    {"id": "leader", "if": ["rival_leads"], "gap": 100, "cat": "MARKETS", "t": "{leader} still sets the pace. \"{leader_quote}\" says {leader_founder}"},
    {"id": "feud", "if": ["grudge"], "gap": 90, "cat": "DEALS", "t": "FEUD WATCH: {grudge_founder} of {grudge_company} on {you}: \"{grudge_quote}\"", "then": "feud2", "after": 50},
    {"id": "friends", "if": ["ally"], "gap": 180, "cat": "DEALS", "t": "{ally_founder} of {ally_company} on {you}: \"{ally_quote}\""},
    {"id": "struggle", "if": ["rival_weak"], "gap": 80, "cat": "MARKETS", "t": "Suppliers ask {weak_company} for payment up front"},
    # The towns.
    {"id": "local", "if": ["bought"], "gap": 60, "cat": "DEALS", "t": "Locals line the road as {bought} arrives for {you}"},
    {"id": "jobs", "if": ["people"], "gap": 200, "cat": "STAFF", "t": "Mining town: {people} people now work at {you}"},
]
## Second parts: only ever run as a follow-up.
const FOLLOW := {
    "tired2": [{"if": ["low_morale"], "cat": "STAFF", "t": "Six weeks on, morale at {you} has not recovered"},
        {"if": [], "cat": "STAFF", "t": "Six weeks on, spirits lift at {you}: \"They listened\""}],
    "debt2": [{"if": ["debt"], "cat": "MARKETS", "t": "Two months later, {you} is still deep in debt"},
        {"if": [], "cat": "MARKETS", "t": "{you} quiets the doubters: debt is back under control"}],
    "lab2": [{"if": ["breakthrough"], "cat": "MARKETS", "t": "It works: {you}'s lab delivers {breakthrough}"},
        {"if": ["lab"], "cat": "MARKETS", "t": "Still no breakthrough at {you}'s lab. \"Soon,\" says the research lead"}],
    "feud2": [{"if": ["grudge"], "cat": "DEALS", "t": "No peace yet between {grudge_founder} and {you}"},
        {"if": [], "cat": "DEALS", "t": "Old rivals, new manners: the feud with {you} cools"}],
}

static func _true(needs: Array, flags: Dictionary) -> bool:
    for f in needs:
        if not bool(flags.get(f, false)):
            return false
    return true

static func new_state(day: float) -> Dictionary:
    return {"next": day + 3.0, "seen": {}, "queue": []}

static func write(story: Dictionary, ctx: Dictionary) -> Dictionary:
    return {"text": String(story["t"]).format(ctx), "cat": String(story["cat"])}

## Stories that run by `day`: due follow-ups first, then at most one new one.
static func update(state: Dictionary, day: float, ctx: Dictionary, rng: RandomNumberGenerator) -> Array:
    var out: Array = []
    var flags: Dictionary = ctx.get("flags", {})
    var later: Array = []
    for raw in state["queue"]:
        var q: Dictionary = raw
        if float(q["day"]) > day:
            later.append(q)
            continue
        for part in FOLLOW.get(String(q["id"]), []):
            if _true((part as Dictionary)["if"], flags):
                out.append(write(part, ctx))
                break
    state["queue"] = later
    if day < float(state["next"]):
        return out
    state["next"] = day + rng.randf_range(EVERY.x, EVERY.y)
    var seen: Dictionary = state["seen"]
    var pool: Array = []
    for raw in STORIES:
        var s: Dictionary = raw
        if _true(s["if"], flags) and day - float(seen.get(String(s["id"]), -100000.0)) >= float(s["gap"]):
            pool.append(s)
    if pool.is_empty():
        return out
    var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
    seen[String(pick["id"])] = day
    if pick.has("then"):
        later.append({"id": String(pick["then"]), "day": day + float(pick["after"])})
    out.append(write(pick, ctx))
    return out
