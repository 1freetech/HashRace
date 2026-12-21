extends RefCounted
## Contracts, free agency and the draft. Pure data and maths (no scene or UI),
## driven by the world's franchise layer.
##
## Every employee signs a contract of 1-20 years. How long depends on talent
## (companies lock elite people up for a long time; marginal ones get a year or
## two) and on the person's own story: each has a persona that decides what
## they want (security, money, winning, learning, a team to lead, loyalty, a
## small company where the work is theirs, or a chance to prove themselves).
##
## Free agents shop themselves to every company. Rivals make offers that fit
## their own needs and the agent's strengths; the agent signs with the offer
## that suits them best on their decision day. The player negotiates face to
## face on the negotiation screen, where the agent's ask depends on the best
## competing offer, the contract length and what the player's company offers
## them besides money.
##
## The draft is held every 1 June, right after graduation: the class is
## announced on 1 March so scouts can work through it, companies pick in
## reverse order of last season's standings, and undrafted graduates become
## free agents.

const FStaff = preload("res://systems/franchise_staff.gd")

const MAX_YEARS := 20
const RETIRE_TARGET_AGE := 64
const DRAFT_ANNOUNCE := Vector2i(3, 1)  # month, day
const DRAFT_DAY := Vector2i(6, 1)
const DRAFT_ROUNDS := 2
const FA_POOL_MIN := 7
const FA_POOL_MAX := 14

## What each persona weighs when choosing between offers. `term` is the part of
## the market's term range they prefer (0 = shortest, 1 = longest); money,
## win, learn, role, loyal and small are weights; greed and patience feed the
## negotiation screen.
const PERSONAS := {
    "security": {"name": "Security seeker", "term": [0.6, 1.0], "money": 1.0, "win": 0.3, "learn": 0.4, "role": 0.3, "loyal": 0.6, "small": 0.0, "greed": 30,
        "want": "a long deal and a place to settle; will give up some salary for years"},
    "prove_it": {"name": "Bets on themself", "term": [0.0, 0.2], "money": 1.0, "win": 0.3, "learn": 0.8, "role": 1.0, "loyal": 0.1, "small": 0.2, "greed": 55,
        "want": "a short deal, a real role and the chance to cash in later"},
    "money": {"name": "Top dollar", "term": [0.2, 0.8], "money": 1.7, "win": 0.2, "learn": 0.1, "role": 0.2, "loyal": 0.0, "small": 0.0, "greed": 80,
        "want": "the biggest salary on the table"},
    "winner": {"name": "Wants to win", "term": [0.25, 0.6], "money": 0.8, "win": 1.6, "learn": 0.3, "role": 0.3, "loyal": 0.2, "small": 0.0, "greed": 45,
        "want": "a company with trophies in the case"},
    "learner": {"name": "Lifelong learner", "term": [0.3, 0.7], "money": 0.8, "win": 0.3, "learn": 1.6, "role": 0.4, "loyal": 0.3, "small": 0.0, "greed": 35,
        "want": "the best training facility they can find"},
    "leader": {"name": "Wants to lead", "term": [0.35, 0.75], "money": 0.9, "win": 0.4, "learn": 0.2, "role": 1.6, "loyal": 0.3, "small": 0.3, "greed": 50,
        "want": "to be the top person in their field on the roster"},
    "loyal": {"name": "Loyal", "term": [0.5, 1.0], "money": 0.8, "win": 0.4, "learn": 0.3, "role": 0.3, "loyal": 1.8, "small": 0.0, "greed": 25,
        "want": "to stay with people who backed them; gives a hometown discount"},
    "builder": {"name": "Startup builder", "term": [0.3, 0.7], "money": 0.8, "win": 0.2, "learn": 0.3, "role": 1.0, "loyal": 0.3, "small": 1.4, "greed": 40,
        "want": "a smaller company where their work changes the outcome"},
}
const PERSONA_ORDER := ["security", "prove_it", "money", "winner", "learner", "leader", "loyal", "builder"]

## Fictional schools for the draft class.
const SCHOOLS := ["Cascade Polytechnic", "Satoshi State University", "Northgate Institute of Technology", "Ridgeline A&M",
    "Lakeshore Technical College", "Prairie State University", "Harborview Engineering School", "Granite Peak University",
    "Sunbelt Institute of Energy", "Frontier Mines College", "Coastal Digital University", "Ironwood Polytechnic"]
const DEGREES := {
    "mining_ops": "B.S. Industrial Engineering", "electrical": "B.S. Electrical Engineering",
    "semiconductor": "M.S. Computer Engineering", "network": "B.S. Network Systems", "mechanical": "B.S. Mechanical Engineering",
    "finance": "B.S. Finance", "construction": "B.S. Construction Management", "leadership": "B.A. Organizational Leadership",
    "cybersecurity": "B.S. Cybersecurity",
}
## Backstory hooks. {n}, {m}, {place} and {school} are filled per person.
const HOOKS := [
    "Grew up rewiring irrigation pumps on a family farm in {place}.",
    "Built a {n}-GPU rig in a dorm closet and ran it until the breaker gave up.",
    "Spent {m} summers as an apprentice lineworker in {place}.",
    "Started in data-center remote hands, swapping {n} drives a night.",
    "Captained the robotics team that took the {place} regional title.",
    "Taught themself firmware by bricking and un-bricking an old S9 {n} times.",
    "Came over from oil-field automation, where flare-gas generators were the day job.",
    "Worked as a cleanroom technician at a chip fab for {m} years.",
    "Wrote a pool-switching script that has been forked {n} times.",
    "Grew up in {place}, where the hydro dam is the biggest employer in town.",
    "Taught high-school physics for {m} years before switching careers.",
    "Served {m} years as a military communications specialist.",
    "Wrote their thesis on immersion-cooling fluids and still keeps a beaker of it on their desk.",
    "Interned in a grid operator's control room during a record heatwave.",
    "Won {m} hackathons on mining-pool security.",
    "Ran the night shift at a {n} MW hosting site at twenty-two.",
    "Learned welding from a parent who built grain silos in {place}.",
    "Kept a {n}-node home lab running on a balcony solar setup.",
    "Restored vintage tube radios as a teenager, {n} and counting.",
    "Left a big-bank trading desk after {m} years to work on hard assets.",
]
const PLACES := ["West Texas", "the Quebec north", "eastern Washington", "the Nordic coast", "the Paraguayan border", "the Kazakh steppe",
    "upstate New York", "the Wyoming plains", "the Icelandic highlands", "the Ohio valley", "the Alberta oil patch", "the Georgia piedmont"]
const QUOTES := {
    "security": ["I want somewhere I can stay {lo} years or more and build something.", "Stability matters to me. Give me years, not promises."],
    "prove_it": ["Give me {lo} or {hi} years and I'll show you a {pot}.", "Short deal. Bet on me, then pay me what I'm worth."],
    "money": ["My agent handles the numbers. Bring your best one.", "I know what I'm worth. The market will tell us."],
    "winner": ["I want my name on a trophy. Show me your case.", "I'll go where the winning is."],
    "learner": ["First question: what does your training lab look like?", "I want to be better in three years than I am today."],
    "leader": ["I want to run a team, not sit on one.", "Put me in charge of the hardest problem you have."],
    "loyal": ["I remember who gave me my first job.", "I don't jump ship for a few dollars."],
    "builder": ["I'd rather be employee number ten than number ten thousand.", "Small team, big responsibility. That's my kind of shop."],
}
const ETHIC_GRADES := [[1.15, "Relentless worker (scouted: learns fast)"], [1.03, "Strong work ethic"], [0.95, "Steady worker"], [0.0, "Coasts when unsupervised (scouted: learns slowly)"]]

# -- profile ------------------------------------------------------------------------

## Give an employee a persona, a work ethic and a stable backstory if missing.
static func ensure_profile(emp: Dictionary, rng: RandomNumberGenerator) -> void:
    if not emp.has("persona"):
        var age := int(emp.get("age", 30))
        var pool: Array = PERSONA_ORDER.duplicate()
        # The young lean prove-it and learner; veterans lean security and loyalty.
        if age <= 26:
            pool += ["prove_it", "learner", "builder"]
        elif age >= 45:
            pool += ["security", "loyal", "leader"]
        emp["persona"] = String(pool[rng.randi_range(0, pool.size() - 1)])
    if not emp.has("work_ethic"):
        emp["work_ethic"] = snappedf(clampf(1.0 + rng.randfn(0.0, 0.1), 0.8, 1.25), 0.01)
    if not emp.has("bio"):
        var hook := String(HOOKS[rng.randi_range(0, HOOKS.size() - 1)]).format({
            "n": rng.randi_range(3, 40), "m": rng.randi_range(2, 6), "place": PLACES[rng.randi_range(0, PLACES.size() - 1)]})
        var quote := String((QUOTES[String(emp["persona"])] as Array)[rng.randi_range(0, 1)])
        emp["bio"] = {"hook": hook, "quote": quote}

static func persona(emp: Dictionary) -> Dictionary:
    return PERSONAS.get(String(emp.get("persona", "money")), PERSONAS["money"])

# -- contract terms -------------------------------------------------------------------

## The longest deal anyone would offer: talent buys years, age takes them away.
static func market_max_years(emp: Dictionary) -> int:
    var talent := clampf((float(maxi(FStaff.overall(emp), int(emp.get("pot", 60)))) - 52.0) / 38.0, 0.0, 1.0)
    var by_talent := 1 + int(round(talent * float(MAX_YEARS - 1)))
    var by_age := maxi(1, RETIRE_TARGET_AGE - int(emp.get("age", 30)))
    return clampi(mini(by_talent, by_age), 1, MAX_YEARS)

## The range of years this person wants, from their persona and the market.
static func term_range(emp: Dictionary) -> Vector2i:
    var top := market_max_years(emp)
    var t: Array = persona(emp)["term"]
    var lo := 1 + int(floor(float(top - 1) * float(t[0])))
    var hi := 1 + int(ceil(float(top - 1) * float(t[1])))
    return Vector2i(clampi(lo, 1, top), clampi(maxi(lo, hi), 1, top))

## 1.0 inside the wanted range, falling 0.12 a year outside it.
static func term_fit(emp: Dictionary, years: int) -> float:
    var r := term_range(emp)
    var miss := maxi(r.x - years, years - r.y)
    return clampf(1.0 - 0.12 * float(maxi(0, miss)), 0.0, 1.0)

## Fair annual salary for a deal of `years`: long deals for people still
## growing pay for part of the growth up front.
static func market_salary(emp: Dictionary, years: int = 1) -> float:
    var ovr := float(FStaff.overall(emp))
    var growth := maxf(0.0, float(int(emp.get("pot", 60))) - ovr) * clampf(float(years) / 8.0, 0.0, 1.0) * 0.45
    return FStaff.salary_for_rating(ovr + growth)

## Paid on signing.
static func signing_bonus(salary: float, years: int, rookie: bool = false) -> float:
    var share := 0.35 if rookie else 0.15 + minf(0.25, float(years) * 0.02)
    return round(salary * share / 500.0) * 500.0

static func make_contract(salary: float, years: int, year: int, kind: String, bonus: float = 0.0) -> Dictionary:
    var s := roundf(salary / 100.0) * 100.0
    return {"salary": s, "years": years, "start": year, "end": year + years - 1, "kind": kind, "bonus": bonus,
        "total": contract_total(s, years, bonus)}

## v0.209 What a deal is worth in dollars: every year's salary plus the
## signing bonus.
static func contract_total(salary: float, years: int, bonus: float = 0.0) -> float:
    return salary * float(maxi(0, years)) + bonus

## A contract's dollar value (older saves carry no "total").
static func total_of(c: Dictionary) -> float:
    if c.has("total"):
        return float(c["total"])
    return contract_total(float(c.get("salary", 0.0)), int(c.get("years", 0)), float(c.get("bonus", 0.0)))

## Still to be paid on a contract: the salary for the years left.
static func remaining_value(emp: Dictionary, year: int) -> float:
    var c: Dictionary = emp.get("contract", {})
    return float(c.get("salary", 0.0)) * float(years_left(emp, year))

## v0.210 Cutting someone under contract: half of what is still owed.
## v0.213 Clauses you can add to a deal. `mult` scales the salary they ask.
const CLAUSES := {
    "team_option": {"name": "Team option", "short": "+1 yr option", "mult": 1.05,
        "desc": "You may add one more year at the same salary in the last year."},
    "incentive": {"name": "Uptime bonus", "short": "uptime bonus", "mult": 0.94,
        "desc": "A lower base; pays 12% of salary at season end if fleet uptime was 97%+."},
    "no_poach": {"name": "No-poach", "short": "no-poach", "mult": 1.08,
        "desc": "Rivals can't approach them while the deal runs."},
}
const CLAUSE_ORDER := ["team_option", "incentive", "no_poach"]
const INCENTIVE_SHARE := 0.12
const INCENTIVE_UPTIME := 0.97

static func clause_mult(clauses: Dictionary) -> float:
    var m := 1.0
    for k in CLAUSE_ORDER:
        if bool(clauses.get(k, false)):
            m *= float(CLAUSES[k]["mult"])
    return m

## The clauses on someone's current deal ("used" counts for a spent option).
static func has_clause(emp: Dictionary, key: String) -> bool:
    var c: Dictionary = (emp.get("contract", {}) as Dictionary).get("clauses", {})
    var v: Variant = c.get(key, false)
    return v is bool and bool(v)

static func clause_text(clauses: Dictionary) -> String:
    var parts: Array = []
    for k in CLAUSE_ORDER:
        var v: Variant = clauses.get(k, false)
        if v is String:
            parts.append("option used")
        elif v is bool and bool(v):
            parts.append(String(CLAUSES[k]["short"]))
    return ", ".join(parts)

const BUYOUT_SHARE := 0.5

static func buyout(emp: Dictionary, year: int) -> float:
    if bool(emp.get("founder", false)):
        return 0.0
    return roundf(remaining_value(emp, year) * BUYOUT_SHARE / 500.0) * 500.0

## v0.210 A rival's bid for someone on your roster: above market, for a term
## they like, to pry them loose.
static func poach_offer(emp: Dictionary, company: Dictionary, key: String, rng: RandomNumberGenerator, day: float) -> Dictionary:
    var r := term_range(emp)
    var years := clampi(rng.randi_range(r.x, r.y), 1, MAX_YEARS)
    var salary := maxf(market_salary(emp, years), float((emp.get("contract", {}) as Dictionary).get("salary", 0.0))) * rng.randf_range(1.12, 1.35)
    return {"key": key, "company": String(company.get("name", key)), "salary": roundf(salary / 500.0) * 500.0, "years": years, "day": day,
        "need": 0.5, "poach": true}

## "5 yrs, $82.5K" with an optional breakdown, the way sports deals are told.
static func deal_text(salary: float, years: int, bonus: float, money: Callable, breakdown: bool = true) -> String:
    var head := "%d yr%s, %s" % [years, "" if years == 1 else "s", String(money.call(contract_total(salary, years, bonus)))]
    if not breakdown:
        return head
    return head + " (%s a year%s)" % [String(money.call(salary)), (" + %s bonus" % String(money.call(bonus))) if bonus > 0.0 else ""]

## Years left including the current season (0 = expired).
static func years_left(emp: Dictionary, year: int) -> int:
    var c: Dictionary = emp.get("contract", {})
    if c.is_empty():
        return 0
    return maxi(0, int(c["end"]) - year + 1)

static func expiring(emp: Dictionary, year: int) -> bool:
    return not bool(emp.get("founder", false)) and years_left(emp, year) <= 1

## A starting contract for staff who join the game already employed.
static func initial_contract(emp: Dictionary, rng: RandomNumberGenerator, year: int) -> Dictionary:
    if bool(emp.get("founder", false)):
        return {"salary": 0.0, "years": 0, "start": year, "end": 9999, "kind": "founder", "bonus": 0.0}
    var r := term_range(emp)
    var total := rng.randi_range(r.x, r.y)
    var done := rng.randi_range(0, maxi(0, total - 1))
    var c := make_contract(market_salary(emp, total), total, year - done, "signed")
    return c

# -- company appeal ---------------------------------------------------------------------

## What a company offers this person beyond money. `company` carries:
## prestige, trophies_recent, facility, staff (Array), small (0..1), loyal (bool).
static func appeal(emp: Dictionary, company: Dictionary) -> Dictionary:
    var spec := String(emp["specialty"])
    var best_same := 0
    for raw in company.get("staff", []):
        var other: Dictionary = raw
        if int(other.get("id", -1)) != int(emp.get("id", -2)) and String(other["specialty"]) == spec:
            best_same = maxi(best_same, FStaff.overall(other))
    var ovr := FStaff.overall(emp)
    var role := 1.0 if ovr > best_same else (0.55 if ovr >= best_same - 5 else 0.2)
    return {
        "win": clampf(float(company.get("prestige", 0.0)) / 10.0 + 0.15 * float(company.get("trophies_recent", 0)), 0.0, 1.0),
        "learn": clampf(float(int(company.get("facility", 0))) / 5.0, 0.0, 1.0),
        "role": role,
        "loyal": 1.0 if bool(company.get("loyal", false)) else 0.0,
        "small": clampf(float(company.get("small", 0.5)), 0.0, 1.0),
    }

## Everything but money, in salary-ratio units.
static func non_money(emp: Dictionary, company: Dictionary, years: int) -> float:
    var p := persona(emp)
    var a := appeal(emp, company)
    var v := 0.35 * term_fit(emp, years)
    for k in ["win", "learn", "role", "loyal", "small"]:
        v += 0.12 * float(p[k]) * float(a[k])
    return v

## How much the agent likes an offer: money (relative to fair value) plus fit.
static func utility(emp: Dictionary, salary: float, years: int, company: Dictionary) -> float:
    var fair := maxf(1.0, market_salary(emp, years))
    return float(persona(emp)["money"]) * (salary / fair) + non_money(emp, company, years)

## The annual salary that beats the best competing offer for this company.
## `desperation` (0..0.3) grows the longer someone sits unsigned.
static func asking_salary(emp: Dictionary, years: int, company: Dictionary, best_rival_utility: float, desperation: float = 0.0) -> float:
    var fair := market_salary(emp, years)
    var p := persona(emp)
    var mw := float(p["money"])
    var walkaway := mw * (1.0 - desperation) + 0.35
    var target := maxf(walkaway, best_rival_utility + 0.02)
    var ratio := (target - non_money(emp, company, years)) / mw
    ratio += float(p["greed"]) * 0.0015
    return round(fair * clampf(ratio, 0.8, 1.8) / 100.0) * 100.0

# -- rival offers and decisions -----------------------------------------------------------

## A rival's offer: priced off need (a hole at the agent's specialty) and cash.
static func rival_offer(emp: Dictionary, company: Dictionary, key: String, rng: RandomNumberGenerator, day: float) -> Dictionary:
    var spec := String(emp["specialty"])
    var team := float(FStaff.specialty_rating(company.get("staff", []), spec))
    var need := clampf((float(FStaff.overall(emp)) - team) / 20.0, -0.3, 0.6)
    var r := term_range(emp)
    var top := market_max_years(emp)
    # Companies like long deals for stars and short ones for everyone else.
    var years := clampi(rng.randi_range(r.x, r.y) + (1 if need > 0.3 else 0), 1, top)
    var salary := market_salary(emp, years) * clampf(0.86 + need * 0.25 + rng.randf_range(-0.05, 0.08), 0.75, 1.25)
    return {"key": key, "company": String(company.get("name", key)), "salary": round(salary / 500.0) * 500.0, "years": years, "day": day,
        "need": need}

## Whether a rival wants this agent at all.
static func rival_interest(emp: Dictionary, company: Dictionary, cash: float) -> bool:
    var spec := String(emp["specialty"])
    var team := float(FStaff.specialty_rating(company.get("staff", []), spec))
    var ovr := float(FStaff.overall(emp))
    var upside := float(int(emp.get("pot", 60))) - ovr
    return cash > market_salary(emp, 2) * 3.0 and (ovr > team - 2.0 or upside >= 14.0)

## The best offer by the agent's own utility. `companies` maps key -> company
## context (see appeal()).
static func best_offer(emp: Dictionary, offers: Array, companies: Dictionary) -> Dictionary:
    var best: Dictionary = {}
    var best_u := -1.0
    for raw in offers:
        var o: Dictionary = raw
        var u := utility(emp, float(o["salary"]), int(o["years"]), companies.get(String(o["key"]), {}))
        if u > best_u:
            best_u = u
            best = o.duplicate()
            best["utility"] = u
    return best

# -- the draft ----------------------------------------------------------------------------

## A graduating class: 21-23, no experience, a school and a degree.
static func draft_class(rng: RandomNumberGenerator, next_id: Callable, year: int, size: int, quality: float) -> Array:
    var out: Array = []
    var names := {}
    for i in range(size):
        # A few gems, a solid middle, and late-round projects.
        var q := clampf(quality + rng.randfn(0.0, 0.12) + (0.18 if rng.randf() < 0.12 else 0.0), 0.15, 0.95)
        var emp := FStaff.generate(rng, int(next_id.call()), year, "", rng.randi_range(21, 23), q)
        emp["experience"] = 0
        var guard := 0
        while names.has(String(emp["name"])) and guard < 20:
            guard += 1
            emp["name"] = "%s %s" % [FStaff.FIRST_NAMES[rng.randi_range(0, FStaff.FIRST_NAMES.size() - 1)], FStaff.LAST_NAMES[rng.randi_range(0, FStaff.LAST_NAMES.size() - 1)]]
        names[String(emp["name"])] = true
        emp["school"] = String(SCHOOLS[rng.randi_range(0, SCHOOLS.size() - 1)])
        emp["degree"] = String(DEGREES[String(emp["specialty"])])
        emp["draft_year"] = year
        ensure_profile(emp, rng)
        FStaff.update_title(emp)
        out.append(emp)
    return out

## Scouting range on potential: narrows with the facility, prestige and scouting.
static func scout_range(emp: Dictionary, rng: RandomNumberGenerator, spread: int) -> void:
    var pot := int(emp["pot"])
    var lo := maxi(FStaff.overall(emp), pot - rng.randi_range(0, spread))
    emp["pot_lo"] = lo
    emp["pot_hi"] = mini(FStaff.MAX_RATING, lo + spread)

## Draft value to a company: ceiling first, current ability second, plus need.
static func draft_value(emp: Dictionary, team_staff: Array, rng: RandomNumberGenerator) -> float:
    var pot := float(int(emp.get("pot_hi", emp["pot"])) + int(emp.get("pot_lo", emp["pot"]))) * 0.5
    var team := float(FStaff.specialty_rating(team_staff, String(emp["specialty"])))
    var need := clampf((float(FStaff.overall(emp)) - team) / 10.0, -1.0, 2.0)
    return pot * 0.65 + float(FStaff.overall(emp)) * 0.35 + need * 1.5 + rng.randf_range(-2.0, 2.0)

## Rookie scale: pick 1 earns the most and signs longest.
static func rookie_contract(emp: Dictionary, pick: int, year: int) -> Dictionary:
    var fair := market_salary(emp, 4)
    var salary := fair * clampf(1.3 - 0.015 * float(pick - 1), 0.95, 1.3)
    var years := 5 if pick <= 5 else (4 if pick <= 12 else 3)
    return make_contract(salary, years, year, "rookie", signing_bonus(salary, years, true))

# -- the scouting report -------------------------------------------------------------------

static func _attr_name(attr: String) -> String:
    return String(FStaff.ATTRIBUTE_NAMES[attr]).to_lower().replace("asic", "ASIC")

static func grade(v: int) -> String:
    if v >= 85:
        return "elite"
    if v >= 75:
        return "polished"
    if v >= 65:
        return "solid"
    if v >= 55:
        return "serviceable"
    return "raw"

static func ethic_text(emp: Dictionary) -> String:
    var w := float(emp.get("work_ethic", 1.0))
    for g in ETHIC_GRADES:
        if w >= float(g[0]):
            return String(g[1])
    return "Steady worker"

## A report unique to this person: background, tools, holes, ceiling, what
## they want and the contract they are after. `scouted` reveals work ethic.
static func report(emp: Dictionary, year: int, scouted: bool, hof_names: Array = []) -> Array:
    var lines: Array = []
    var spec_info: Dictionary = FStaff.SPECIALTIES[String(emp["specialty"])]
    var bio: Dictionary = emp.get("bio", {})
    if emp.has("school"):
        lines.append("%s, %s. %s" % [String(emp["degree"]), String(emp["school"]), String(bio.get("hook", ""))])
    else:
        var where := (" Most recently at %s." % String(emp["from"])) if emp.has("from") else ""
        lines.append("%d years in the industry.%s %s" % [int(emp.get("experience", 0)), where, String(bio.get("hook", ""))])
    # Tools: best two of the attributes that matter for the job; the hole.
    var keys: Array = []
    for k in [String(spec_info["primary"])] + Array(spec_info["secondary"]) + ["leadership", "security", "networking", "research"]:
        if not keys.has(k):
            keys.append(k)
    var attrs: Dictionary = emp["attrs"]
    var ranked := keys.duplicate()
    ranked.sort_custom(func(a, b) -> bool: return int(attrs[a]) > int(attrs[b]))
    var top: String = ranked[0]
    var second: String = ranked[1]
    lines.append("Best tool: %s %s (%d). Also %s in %s (%d)." % [grade(int(attrs[top])), _attr_name(top), int(attrs[top]),
        grade(int(attrs[second])), _attr_name(second), int(attrs[second])])
    var core: Array = [String(spec_info["primary"])] + Array(spec_info["secondary"])
    core.sort_custom(func(a, b) -> bool: return int(attrs[a]) < int(attrs[b]))
    lines.append("Needs work: %s (%d)." % [_attr_name(core[0]), int(attrs[core[0]])])
    var pot_mid := int(round(float(int(emp.get("pot_lo", emp["pot"])) + int(emp.get("pot_hi", emp["pot"]))) * 0.5))
    var ladder: Array = spec_info["titles"]
    var ceiling_rank := 0 if pot_mid < 64 else (1 if pot_mid < 75 else (2 if pot_mid < 84 else (3 if pot_mid < 91 else 4)))
    var comp := ""
    if not hof_names.is_empty() and pot_mid >= 80:
        comp = " Scouts see a young %s." % String(hof_names[absi(int(emp["id"])) % hof_names.size()])
    lines.append("Ceiling: %s if development goes right.%s" % [String(ladder[ceiling_rank]), comp])
    var r := term_range(emp)
    var p := persona(emp)
    var quote := String(bio.get("quote", "")).format({"lo": r.x, "hi": r.y, "pot": "%d" % pot_mid})
    lines.append("%s: wants %s. \u201c%s\u201d" % [String(p["name"]), String(p["want"]), quote])
    lines.append("Looking for %s." % (("%d-%d years" % [r.x, r.y]) if r.x != r.y else ("%d year%s" % [r.x, "" if r.x == 1 else "s"])))
    if scouted:
        lines.append("Character: %s." % ethic_text(emp))
    return lines

# -- negotiation lines ------------------------------------------------------------------

## Line banks for the negotiation screen, voiced for a person negotiating
## their own contract. {name} {company} {target} {you} {ask} {amount} {years}.
static func negotiation_lines(emp: Dictionary, extension: bool, rookie: bool = false) -> Dictionary:
    var pid := String(emp.get("persona", "money"))
    var openers := {
        "security": ["Thanks for having me. I'll be straight: I'm looking for a home, not a stop.", "I've moved enough. I want a deal I can plan a life around."],
        "prove_it": ["I know my numbers today. I know what they'll be in two years. Let's talk.", "Short and fair. Then watch me work."],
        "money": ["My agent's on the line. We've got numbers from other shops, so let's be efficient.", "Respect the market and we'll get along fine."],
        "winner": ["I've seen the league table. Convince me you're building a winner.", "Trophies first, then money. But I do want the money."],
        "learner": ["Before salary: tell me about your training lab and your mentors.", "I want to grow here. Show me how."],
        "leader": ["I want ownership of a problem. Pay is part of that.", "Give me a team and a mandate and I'll deliver."],
        "loyal": ["You know me, and I know you. Let's keep this simple.", "I'd like to make this work. I mean that."],
        "builder": ["I like small teams where the work matters. Tell me where I fit.", "I'm here because you're not a giant. Don't make me regret it."],
    }
    if extension:
        openers[pid] = ["Good timing. My deal is up soon and I've been thinking about what's next."] + Array(openers[pid])
    if rookie:
        openers[pid] = ["Thanks for the shot. I just walked out of graduation and I'm ready to work."]
    return {
        "openers": openers.get(pid, openers["money"]),
        "ask": ["My number is {ask} a year for {years}.", "For {years}, I need {ask} a year.", "{ask} a year, {years}. That's where I am."],
        "pitch": ["You walk them through the training ladder and who they'd learn from.", "You show them where they slot in the roster and what they'd own.",
            "You point to the trophy case and the league table.", "You talk about the long game: growth, titles and a path to the C-suite.",
            "You mention the other candidates for the role, politely."],
        "talk_win": ["Okay, that matters to me. I can do {ask}.", "Fair. Let's say {ask}.", "You've done your homework. {ask} works."],
        "talk_lose": ["I hear you, but {ask} is my number.", "Nice pitch. Still {ask}.", "That doesn't change my value. {ask}."],
        "floor": ["{ask} is as low as I go. I have other offers.", "I can't go below {ask}. That's the truth."],
        "counter": ["Closer. Meet me at {ask}.", "We're near. {ask} and we're done.", "Getting there: {ask}."],
        "lowball": ["{amount}? I'll pretend I didn't hear that.", "That's not a serious offer for someone like me.", "{amount} is an insult, honestly."],
        "final": ["{ask} is my final number. After that I sign elsewhere.", "Last call: {ask}, or I take the other offer."],
        "walkout": ["I'm going to take another offer. Good luck out there.", "We're too far apart. I'm signing elsewhere."],
        "accept": ["Deal. Where do I sign?", "Done. Let's get to work, {you}.", "You've got yourself an engineer."],
    }
