extends RefCounted
## v0.223 Company names: how a name reads to investors, look-alike checks
## against rivals (trademark disputes), rival rebrand names, merged names,
## and the HASHWIRE news categories.

const MIN_LEN := 3
const MAX_LEN := 28
## A rename: legal + filings, signage at HQ and every claimed site.
const RENAME_BASE := 40000.0
const RENAME_PER_SITE := 12000.0
## Renaming again inside a year costs investors' patience.
const FATIGUE_DAYS := 365.0
const FATIGUE_STEP := 3
## Market reaction: each point of score moves the share price 1.2%, fading.
const SENTIMENT_PER_POINT := 0.012
const SENTIMENT_FADE_DAYS := 45.0
## Hype names pop, then sag below where they started.
const HYPE_SAG := 0.05
const HYPE_SAG_START := 30.0
const HYPE_SAG_DAYS := 150.0
## A look-alike name: the rival sues; settle or be forced back.
const DISPUTE_DAYS := 30.0
const DISPUTE_MIN := 150000.0
const DISPUTE_MCAP_SHARE := 0.01
const DISPUTE_FINE_MULT := 2.0
## Rivals rebrand: distressed ones to shed the past, dominant ones to go big.
const RIVAL_DISTRESS_CHANCE := 0.06
const RIVAL_DOMINANT_CHANCE := 0.02
const RIVAL_MERGE_RENAME_CHANCE := 0.5
const RIVAL_RENAME_COOLDOWN := 365.0

const INDUSTRY := ["hash", "mining", "miner", "mine", "block", "bit", "sat", "sats", "grid", "power", "compute", "digital",
    "energy", "joule", "watt", "asic", "node", "chain", "volt", "core", "rig", "forge", "ledger"]
const HYPE := ["ai", "quantum", "meta", "metaverse", "moon", "lambo", "nft", "web3", "gpt", "rocket", "hyper", "420", "69", "x"]
const CORPORATE := ["inc", "corp", "corporation", "holdings", "group", "co", "ltd", "llc", "partners", "industries",
    "systems", "labs", "works", "capital", "technologies", "global"]

## The news categories, in tab order.
const CATEGORIES := ["DEALS", "STOCK", "REBRANDS", "STAFF", "MARKETS"]
const CATEGORY_COLORS := {"DEALS": Color("ffb347"), "STOCK": Color("7fe3ff"), "REBRANDS": Color("e98bff"),
    "STAFF": Color("64ff8c"), "MARKETS": Color("ffe066")}

const RIVAL_PREFIX := ["Nova", "Apex", "Iron", "Solar", "Crimson", "Vector", "Summit", "Atlas", "Cobalt", "Ember",
    "Granite", "Helios", "Onyx", "Pioneer", "Quarry", "Radiant", "Sable", "Titan", "Vanta", "Zenith", "Polar", "Delta"]
const RIVAL_SUFFIX := ["Hash", "Compute", "Digital", "Grid", "Mining", "Energy", "Systems", "Labs", "Works", "Forge",
    "Power", "Ledger", "Node", "Core"]
const BIG_SUFFIX := ["Global", "Holdings", "Group", "Industries", "International"]

static func clean(name: String) -> String:
    var out := ""
    var space := false
    for i in range(name.length()):
        var ch := name[i]
        var ok := (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch in ["-", ".", "'", "&"]
        if ch == " ":
            space = out != ""
        elif ok:
            if space:
                out += " "
                space = false
            out += ch
    return out

static func key(name: String) -> String:
    var out := ""
    var low := name.to_lower()
    for i in range(low.length()):
        var ch := low[i]
        if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
            out += ch
    return out

static func words(name: String) -> Array:
    var out: Array = []
    for w in name.to_lower().replace("-", " ").replace(".", " ").split(" ", false):
        out.append(String(w))
    return out

static func distance(a: String, b: String) -> int:
    var prev: Array = []
    for j in range(b.length() + 1):
        prev.append(j)
    for i in range(1, a.length() + 1):
        var cur: Array = [i]
        for j in range(1, b.length() + 1):
            var cost := 0 if a[i - 1] == b[j - 1] else 1
            cur.append(mini(mini(int(prev[j]) + 1, int(cur[j - 1]) + 1), int(prev[j - 1]) + cost))
        prev = cur
    return int(prev[b.length()])

## Is `name` close enough to `other` for a trademark claim?
static func similar(name: String, other: String) -> bool:
    var a := key(name)
    var b := key(other)
    if a == "" or b == "":
        return false
    if a == b:
        return true
    if mini(a.length(), b.length()) >= 5 and (a.begins_with(b) or b.begins_with(a)):
        return true
    if mini(a.length(), b.length()) >= 5 and distance(a, b) <= 2:
        return true
    # The distinctive first word reused ("Parallax Mining" vs "Parallax").
    var wa: Array = words(name)
    var wb: Array = words(other)
    return not wa.is_empty() and not wb.is_empty() and String(wa[0]) == String(wb[0]) and String(wa[0]).length() >= 5 \
        and not CORPORATE.has(String(wa[0])) and not INDUSTRY.has(String(wa[0]))

## How a name reads. others: {name: idx} of active rivals. history: your past
## names. recent: renames inside FATIGUE_DAYS.
## Returns {ok, why, name, score, hype, notes: [], similar_idx, similar_name, comeback}.
static func assess(raw: String, current: String, others: Dictionary, history: Array, recent: int) -> Dictionary:
    var name := clean(raw)
    var out := {"ok": false, "why": "", "name": name, "score": 0, "hype": false, "notes": [], "similar_idx": -1, "similar_name": "", "comeback": false}
    if name.length() < MIN_LEN:
        out["why"] = "A name needs at least %d letters." % MIN_LEN
        return out
    if name.length() > MAX_LEN:
        out["why"] = "Keep it to %d characters." % MAX_LEN
        return out
    if key(name) == key(current):
        out["why"] = "That's already your name."
        return out
    for other in others.keys():
        if key(String(other)) == key(name):
            out["why"] = "%s already trades under that name." % String(other)
            return out
    var notes: Array = []
    var score := 0
    var ws := words(name)
    var industry := false
    var hype := false
    var corporate := false
    for w in ws:
        var s := String(w)
        if INDUSTRY.has(s) or (s.length() > 4 and (s.begins_with("hash") or s.begins_with("bit") or s.begins_with("block"))):
            industry = true
        if HYPE.has(s):
            hype = true
        if CORPORATE.has(s):
            corporate = true
    if industry:
        score += 2
        notes.append("+2  Investors get it: it sounds like a miner.")
    if corporate:
        score += 1
        notes.append("+1  Sounds established.")
    if hype:
        score += 3
        notes.append("+3  Hype word: a quick pop, then the market sags below where it started.")
    if ws.size() > 4 or name.length() > 22:
        score -= 2
        notes.append("-2  A mouthful: nobody will remember it.")
    if name == name.to_upper() and key(name).length() > 5:
        score -= 1
        notes.append("-1  ALL CAPS reads as shouting.")
    var digits := false
    for i in range(name.length()):
        if name[i] >= "0" and name[i] <= "9":
            digits = true
    if digits and not hype:
        score -= 1
        notes.append("-1  Numbers in the name look like a shell company.")
    for past in history:
        if key(String(past)) == key(name):
            out["comeback"] = true
            score += 1
            notes.append("+1  The old name is back: the old guard loves it.")
            break
    if recent > 0:
        score -= FATIGUE_STEP * recent
        notes.append("-%d  Rebrand fatigue: you renamed %d time%s in the past year." % [FATIGUE_STEP * recent, recent, "" if recent == 1 else "s"])
    if not industry and not hype and not corporate and score == 0 and ws.size() <= 2:
        score += 1
        notes.append("+1  Short and clean.")
    for other in others.keys():
        if similar(name, String(other)):
            out["similar_idx"] = int(others[other])
            out["similar_name"] = String(other)
            notes.append("!!  Close to %s: expect a trademark claim." % String(other))
            break
    out["ok"] = true
    out["score"] = clampi(score, -10, 10)
    out["hype"] = hype
    out["notes"] = notes
    return out

## Share-price multiplier `days` after a rename with `score` (hype or not).
static func sentiment(score: int, hype: bool, days: float) -> float:
    if days < 0.0:
        return 1.0
    var m := 1.0 + float(score) * SENTIMENT_PER_POINT * exp(-days / SENTIMENT_FADE_DAYS)
    if hype and days > HYPE_SAG_START:
        var t := days - HYPE_SAG_START
        m -= HYPE_SAG * clampf(t / 30.0, 0.0, 1.0) * exp(-t / HYPE_SAG_DAYS)
    return m

static func analyst_line(score: int, hype: bool, similar_name: String) -> String:
    if similar_name != "":
        return "Lawyers at %s are already reading it closely" % similar_name
    if hype:
        return "Analysts: \"a buzzword, not a business plan\""
    if score >= 3:
        return "Analysts: \"a name that sounds like hashrate\""
    if score >= 1:
        return "Analysts shrug: \"fine, clean, forgettable\""
    if score >= -2:
        return "Analysts: \"we'll need a minute with this one\""
    return "Analysts: \"another rebrand? what are they hiding?\""

static func rival_quip(score: int, hype: bool, rng_pick: int) -> String:
    var good := ["Smart move. We'll still out-hash them.", "Nice name. Shame about the J/TH.", "They finally hired a branding agency."]
    var bad := ["New name, same old hashrate.", "Did they lose a bet?", "We'll send flowers to the old logo."]
    var hyped := ["They put AI in a Bitcoin miner's name. Bold.", "Wake me when the hype pays the power bill."]
    var pool: Array = hyped if hype else (good if score >= 2 else bad)
    return String(pool[rng_pick % pool.size()])

## A fresh name for a rival that isn't taken.
static func rival_name(seed: int, taken: Array) -> String:
    for k in range(40):
        var h := absi(seed * 31 + k * 7919)
        var n := "%s %s" % [RIVAL_PREFIX[h % RIVAL_PREFIX.size()], RIVAL_SUFFIX[(h / 7) % RIVAL_SUFFIX.size()]]
        if not _taken(n, taken):
            return n
    return "Company %d" % (absi(seed) % 1000)

## A dominant rival goes big: "Parallax" -> "Parallax Global".
static func big_name(current: String, seed: int, taken: Array) -> String:
    var base := String(words(current)[0]).capitalize() if not words(current).is_empty() else current
    for k in range(BIG_SUFFIX.size()):
        var n := "%s %s" % [base, BIG_SUFFIX[(absi(seed) + k) % BIG_SUFFIX.size()]]
        if not _taken(n, taken) and key(n) != key(current):
            return n
    return rival_name(seed, taken)

## The buyer marks a merger: "Parallax" + "Zerohour" -> "Parallax Zerohour", "Parallax-Zerohour"...
static func merged_name(buyer: String, target: String, seed: int, taken: Array) -> String:
    var a := String(words(buyer)[0]).capitalize() if not words(buyer).is_empty() else buyer
    var b := String(words(target)[0]).capitalize() if not words(target).is_empty() else target
    var options := ["%s %s" % [a, b], "%s-%s" % [a, b], "%s & %s" % [a, b], "%s %s Group" % [a, b]]
    for k in range(options.size()):
        var n := String(options[(absi(seed) + k) % options.size()])
        if not _taken(n, taken) and n.length() <= MAX_LEN:
            return n
    return big_name(buyer, seed, taken)

static func _taken(n: String, taken: Array) -> bool:
    for t in taken:
        if key(String(t)) == key(n):
            return true
    return false

## Sorts a HASHWIRE headline into a category.
static func categorize(text: String) -> String:
    var t := text.to_lower()
    if t.contains("services contract") or t.contains("partnership"):
        return "DEALS"
    for w in ["renames", "rebrand", "now known as", "returns:", "new name", "trademark"]:
        if t.contains(w):
            return "REBRANDS"
    for w in ["poach", "ovr", "draft", "releases", "extends", "keeps ", "signs ", "hires", "morale"]:
        if t.contains(w):
            return "STAFF"
    for w in ["goes public", "stock", "shares", "stake", "bid", "vote", "ipo", "listed", "white knight", "buy back", "greenmail"]:
        if t.contains(w):
            return "STOCK"
    for w in ["acquires", "rescues", "takeover", "swallows", "sells", "folds", "buys", "claims", "closes", "scoops", "outbids",
            "orders", "inks", "contract", "play for", "merger", "cashes out", "talks", "walks away", "partnership"]:
        if t.contains(w):
            return "DEALS"
    return "MARKETS"
