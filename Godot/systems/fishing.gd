extends RefCounted

# Fishing: a quiet hour by the water. This file holds the rules and nothing
# that draws: the rods, the bait, what lives in which water, and one session of
# casting, waiting, hooking and reeling. scripts/fishing_spot.gd plays it on the
# map, scripts/fishing_desk.gd shows the tackle box and the fish log.
#
# It is a pastime, not a business. A rod costs a little pocket money once; every
# fish goes back in the water and into the log. Nothing here earns cash or
# changes the company.

## In the order you would buy them. forgive: how much pull the line takes.
## reel: speed. hook: seconds to answer a bite. luck: weight of rare fish.
const RODS: Array = [
    {"id": "cane", "name": "Cane Pole", "price": 45.0, "forgive": 1.0, "reel": 1.0, "hook": 1.10, "luck": 1.0,
        "color": Color("c9a052"), "dark": Color("7a5822"), "trim": Color("eef2ea"),
        "blurb": "A length of cane, a line and a bobber. It has caught more fish than every other rod put together."},
    {"id": "spinning", "name": "Spinning Rod", "price": 180.0, "forgive": 1.35, "reel": 1.25, "hook": 1.35, "luck": 1.3,
        "color": Color("3f86c8"), "dark": Color("1b3f68"), "trim": Color("e0503c"),
        "blurb": "Fibreglass with a proper reel. The drag gives when a fish runs, so the line forgives a slow thumb."},
    {"id": "carbon", "name": "Carbon Pro Rod", "price": 650.0, "forgive": 1.8, "reel": 1.5, "hook": 1.60, "luck": 1.8,
        "color": Color("3a4148"), "dark": Color("14171a"), "trim": Color("ff7a1a"),
        "blurb": "Light, stiff and far too good for a lunch break. You feel a fish think about the bait."},
]

const BAITS: Array = [
    {"id": "worm", "name": "Worms", "blurb": "Everything eats worms. The safe choice."},
    {"id": "lure", "name": "Minnow Lure", "blurb": "Hunters chase it: bass, pike, trout, mackerel."},
    {"id": "dough", "name": "Dough Balls", "blurb": "Sits on the bottom for carp, catfish and flounder."},
]

const WATERS: Dictionary = {
    "sea": {"name": "The Sea", "where": "HQ City's beaches"},
    "harbour": {"name": "The Harbour", "where": "Supply Port's quay and pier, and the bay at Hosting Exchange"},
    "lake": {"name": "Ridge Lake", "where": "Partner Ridge, from the pier or the bank"},
    "river": {"name": "The River", "where": "The Frontier's River Valley, and below Cascade Dam"},
    "reservoir": {"name": "The Reservoir", "where": "Above Cascade Dam"},
    "ice": {"name": "The Frozen Lake", "where": "The Frontier's Snow Country, through a hole in the ice"},
}

const COMMON := 0
const UNCOMMON := 1
const RARE := 2
const LEGEND := 3
const FIND := 4
const RARITY_NAMES: Array = ["COMMON", "UNCOMMON", "RARE", "LEGEND", "ODD FIND"]
const RARITY_WEIGHT: Array = [100.0, 46.0, 17.0, 1.6, 2.6]

## Everything on the line, in the order of art/fishing/fish_atlas.png
## (tools/generate_fishing_art.py). cm: smallest and biggest. k: kilograms of a
## fish one metre long. pull: strength in the fight. when: the hours it likes
## ("" any, "day", "night", "dusk" for dawn and dusk).
const SPECIES: Array = [
    {"id": "bluegill", "name": "Bluegill", "rarity": COMMON, "in": ["lake"], "bait": "worm", "cm": [11.0, 26.0], "k": 20.0, "pull": 0.30, "when": "day",
        "note": "Small, round and convinced it is a shark."},
    {"id": "perch", "name": "Yellow Perch", "rarity": COMMON, "in": ["lake", "ice", "reservoir"], "bait": "worm", "cm": [14.0, 36.0], "k": 14.0, "pull": 0.35, "when": "",
        "note": "Swims in schools. Where there is one, stay seated."},
    {"id": "largemouth", "name": "Largemouth Bass", "rarity": UNCOMMON, "in": ["lake"], "bait": "lure", "cm": [24.0, 62.0], "k": 17.0, "pull": 0.62, "when": "dusk",
        "note": "Hides under the lily pads and hits like a dropped wrench."},
    {"id": "smallmouth", "name": "Smallmouth Bass", "rarity": UNCOMMON, "in": ["river", "reservoir"], "bait": "lure", "cm": [22.0, 55.0], "k": 16.0, "pull": 0.66, "when": "",
        "note": "Pound for pound the loudest fish in the river."},
    {"id": "carp", "name": "Common Carp", "rarity": COMMON, "in": ["lake", "river"], "bait": "dough", "cm": [30.0, 88.0], "k": 15.5, "pull": 0.55, "when": "",
        "note": "Slow, wise and very fond of bread."},
    {"id": "catfish", "name": "Channel Catfish", "rarity": UNCOMMON, "in": ["river", "lake"], "bait": "dough", "cm": [32.0, 98.0], "k": 11.0, "pull": 0.62, "when": "night",
        "note": "Tastes with its whole skin. Comes out when the lamps do."},
    {"id": "rainbow", "name": "Rainbow Trout", "rarity": COMMON, "in": ["river", "reservoir"], "bait": "worm", "cm": [20.0, 66.0], "k": 11.5, "pull": 0.52, "when": "",
        "note": "Jumps first and asks questions later."},
    {"id": "brown", "name": "Brown Trout", "rarity": UNCOMMON, "in": ["river"], "bait": "lure", "cm": [24.0, 78.0], "k": 11.5, "pull": 0.60, "when": "dusk",
        "note": "The spots are its fingerprint: no two are alike."},
    {"id": "salmon", "name": "Chinook Salmon", "rarity": RARE, "in": ["river"], "bait": "lure", "cm": [58.0, 124.0], "k": 12.5, "pull": 0.86, "when": "",
        "note": "Going home, whatever the dam thinks about it."},
    {"id": "walleye", "name": "Walleye", "rarity": UNCOMMON, "in": ["reservoir", "ice"], "bait": "lure", "cm": [28.0, 84.0], "k": 10.0, "pull": 0.55, "when": "night",
        "note": "Those pale eyes see in the dark far better than yours."},
    {"id": "laketrout", "name": "Lake Trout", "rarity": RARE, "in": ["reservoir", "ice"], "bait": "lure", "cm": [40.0, 110.0], "k": 11.0, "pull": 0.76, "when": "",
        "note": "Lives where the water is coldest and never hurries."},
    {"id": "pike", "name": "Northern Pike", "rarity": RARE, "in": ["ice", "lake", "reservoir"], "bait": "lure", "cm": [45.0, 122.0], "k": 7.5, "pull": 0.82, "when": "day",
        "note": "Mostly teeth. Mind your fingers."},
    {"id": "char", "name": "Arctic Char", "rarity": UNCOMMON, "in": ["ice"], "bait": "worm", "cm": [26.0, 80.0], "k": 11.0, "pull": 0.58, "when": "",
        "note": "Wears a sunset on its belly all winter."},
    {"id": "mackerel", "name": "Atlantic Mackerel", "rarity": COMMON, "in": ["sea", "harbour"], "bait": "lure", "cm": [22.0, 50.0], "k": 9.5, "pull": 0.50, "when": "day",
        "note": "Never stops swimming. Never."},
    {"id": "striper", "name": "Striped Bass", "rarity": UNCOMMON, "in": ["sea", "harbour"], "bait": "lure", "cm": [40.0, 122.0], "k": 11.5, "pull": 0.74, "when": "dusk",
        "note": "Follows the tide in and the ferries out."},
    {"id": "snapper", "name": "Red Snapper", "rarity": UNCOMMON, "in": ["sea"], "bait": "worm", "cm": [28.0, 86.0], "k": 15.0, "pull": 0.66, "when": "",
        "note": "Bright enough to stop traffic."},
    {"id": "flounder", "name": "Summer Flounder", "rarity": COMMON, "in": ["harbour", "sea"], "bait": "dough", "cm": [26.0, 80.0], "k": 11.5, "pull": 0.42, "when": "",
        "note": "Two eyes on one side and still never saw you coming."},
    {"id": "genesis", "name": "Genesis Carp", "rarity": LEGEND, "in": ["lake"], "bait": "dough", "cm": [96.0, 118.0], "k": 17.0, "pull": 0.92, "when": "",
        "note": "They say it was the first fish in the lake. Nobody has ever moved it."},
    {"id": "halving", "name": "Halving Sturgeon", "rarity": LEGEND, "in": ["river"], "bait": "worm", "cm": [170.0, 262.0], "k": 7.0, "pull": 1.0, "when": "",
        "note": "Seen once every four years, and each time half as many people believe it."},
    {"id": "coldstorage", "name": "Cold Storage Pike", "rarity": LEGEND, "in": ["ice"], "bait": "lure", "cm": [118.0, 146.0], "k": 7.8, "pull": 0.96, "when": "",
        "note": "Has kept perfectly still under the ice for years. Very safe. Very cold."},
    {"id": "deepreserve", "name": "Deep Reserve Trout", "rarity": LEGEND, "in": ["reservoir"], "bait": "lure", "cm": [104.0, 134.0], "k": 12.0, "pull": 0.95, "when": "",
        "note": "The dam's engineers have it on the drawings as \"unknown load\"."},
    {"id": "dockside", "name": "Dockside Grouper", "rarity": LEGEND, "in": ["harbour"], "bait": "dough", "cm": [112.0, 168.0], "k": 16.0, "pull": 0.97, "when": "",
        "note": "Lives under the container ship and signs for the deliveries."},
    {"id": "moonfish", "name": "Moonfish", "rarity": LEGEND, "in": ["sea"], "bait": "worm", "cm": [92.0, 156.0], "k": 22.0, "pull": 0.94, "when": "night",
        "note": "Everyone has a friend who swears it is going there."},
    {"id": "boot", "name": "Old Work Boot", "rarity": FIND, "in": ["lake", "river", "reservoir", "ice", "sea", "harbour"], "bait": "", "cm": [30.0, 30.0], "k": 40.0, "pull": 0.10, "when": "",
        "note": "Left foot. The right one is still down there."},
    {"id": "hashboard", "name": "Drowned Hashboard", "rarity": FIND, "in": ["lake", "river", "reservoir", "ice", "sea", "harbour"], "bait": "", "cm": [38.0, 38.0], "k": 22.0, "pull": 0.12, "when": "",
        "note": "Somebody took water cooling literally."},
    {"id": "harddrive", "name": "Rusty Hard Drive", "rarity": FIND, "in": ["lake", "river", "reservoir", "ice", "sea", "harbour"], "bait": "", "cm": [15.0, 15.0], "k": 190.0, "pull": 0.08, "when": "",
        "note": "The label says HOMEWORK. It is always homework."},
]

static func rod(id: String) -> Dictionary:
    for r in RODS:
        if String(r["id"]) == id:
            return r
    return {}

static func bait(id: String) -> Dictionary:
    for b in BAITS:
        if String(b["id"]) == id:
            return b
    return BAITS[0]

static func species(id: String) -> Dictionary:
    for s in SPECIES:
        if String(s["id"]) == id:
            return s
    return {}

static func species_index(id: String) -> int:
    for i in range(SPECIES.size()):
        if String(SPECIES[i]["id"]) == id:
            return i
    return -1

static func is_fish(s: Dictionary) -> bool:
    return int(s.get("rarity", FIND)) != FIND

## The fish of one water, legends last.
static func living_in(water: String) -> Array:
    return SPECIES.filter(func(s: Dictionary) -> bool: return is_fish(s) and water in s["in"])

static func fish_count() -> int:
    return SPECIES.filter(is_fish).size()

## How much a fish cares for this hour: its own time counts double.
static func hour_factor(when: String, hour: float) -> float:
    var night := hour < 5.5 or hour >= 20.5
    var dusk := (hour >= 5.0 and hour < 8.5) or (hour >= 17.5 and hour < 21.5)
    match when:
        "day":
            return 0.35 if night else 1.4
        "night":
            return 2.0 if night else 0.6
        "dusk":
            return 2.0 if dusk else 0.85
    return 1.0

## The chance of each catch as {id: weight}.
static func odds(water: String, bait_id: String, rod_id: String, hour: float, distance: float = 0.5) -> Dictionary:
    var out := {}
    var luck := float(rod(rod_id).get("luck", 1.0))
    for s in SPECIES:
        if not water in s["in"]:
            continue
        var rarity := int(s["rarity"])
        var w: float = RARITY_WEIGHT[rarity]
        if rarity != FIND:
            w *= hour_factor(String(s["when"]), hour)
            w *= 2.2 if String(s["bait"]) == bait_id else 0.75
        if rarity in [RARE, LEGEND]:
            # Big fish keep away from the bank.
            w *= luck * lerpf(0.6, 1.5, clampf(distance, 0.0, 1.0))
        out[String(s["id"])] = w
    return out

static func pick(water: String, bait_id: String, rod_id: String, hour: float, distance: float, rng: RandomNumberGenerator) -> Dictionary:
    var table := odds(water, bait_id, rod_id, hour, distance)
    var total := 0.0
    for w in table.values():
        total += float(w)
    var roll := rng.randf() * total
    var id := ""
    for key in table:
        id = String(key)
        roll -= float(table[key])
        if roll <= 0.0:
            break
    var s := species(id)
    if s.is_empty():
        return {}
    # Most are middling; a big one is worth a story.
    var size := clampf((rng.randf() + rng.randf() + rng.randf()) / 3.0 + (distance - 0.5) * 0.12, 0.0, 1.0)
    var cm := lerpf(float(s["cm"][0]), float(s["cm"][1]), size)
    cm = snappedf(cm, 0.1)
    return {"id": id, "cm": cm, "kg": weight(s, cm), "size": size}

static func weight(s: Dictionary, cm: float) -> float:
    return snappedf(maxf(0.01, float(s["k"]) * pow(cm / 100.0, 3.0)), 0.01)

# ---------------------------------------------------------------------------
# What the player owns and has caught, kept in player["fishing"]
# ---------------------------------------------------------------------------

static func blank_state() -> Dictionary:
    return {"rods": [], "rod": "", "bait": "worm", "casts": 0, "log": {}}

## The state in a player record, with anything missing or wrong filled in.
static func state_of(player: Dictionary) -> Dictionary:
    var raw: Variant = player.get("fishing", null)
    var state: Dictionary = raw if raw is Dictionary else {}
    for key in blank_state():
        if not state.has(key) or typeof(state[key]) != typeof(blank_state()[key]):
            state[key] = blank_state()[key]
    if not String(state["rod"]) in state["rods"]:
        state["rod"] = String(state["rods"][-1]) if not (state["rods"] as Array).is_empty() else ""
    player["fishing"] = state
    return state

## Writes a catch in the log. Returns {"first": bool, "best": bool}.
static func record(state: Dictionary, caught: Dictionary, day: float, water: String) -> Dictionary:
    var log: Dictionary = state["log"]
    var id := String(caught["id"])
    var row: Dictionary = log.get(id, {"n": 0, "cm": 0.0, "kg": 0.0, "day": day, "water": water})
    var first := int(row["n"]) == 0
    var best := float(caught["cm"]) > float(row["cm"])
    row["n"] = int(row["n"]) + 1
    if best:
        row["cm"] = float(caught["cm"])
        row["kg"] = float(caught["kg"])
        row["day"] = day
        row["water"] = water
    log[id] = row
    return {"first": first, "best": best and not first}

static func species_caught(state: Dictionary) -> int:
    var n := 0
    for id in state["log"]:
        if is_fish(species(String(id))):
            n += 1
    return n

static func total_caught(state: Dictionary) -> int:
    var n := 0
    for id in state["log"]:
        if is_fish(species(String(id))):
            n += int(state["log"][id]["n"])
    return n

# ---------------------------------------------------------------------------
# One session by the water
# ---------------------------------------------------------------------------

## Drives itself from tick(): "ready" (sitting, rod up), "power" (holding to
## set the cast), "cast" (the line is flying), "wait", "bite", "fight",
## "landed" and "lost". events lists what happened in the last tick, for the
## drawing: cast, splash, nibble, bite, missed, hooked, run, landed, snapped,
## slack, early.
class Session extends RefCounted:
    const Rules = preload("res://systems/fishing.gd")
    const CAST_SECONDS := 0.55
    const POWER_SECONDS := 1.15
    const SNAP := 1.0
    const SLACK_SECONDS := 2.6

    var water := "lake"
    var rod_id := "cane"
    var bait_id := "worm"
    var hour := 12.0
    var rng := RandomNumberGenerator.new()
    var phase := "ready"
    var clock := 0.0          # seconds in this phase
    var power := 0.0          # 0..1
    var distance := 0.5       # how far the cast went, 0..1
    var wait_for := 0.0       # seconds to the bite
    var nibbles: Array = []   # moments of a false bite
    var catch_info: Dictionary = {}
    var tension := 0.0        # 0..1, snaps at 1
    var line := 1.0           # line still out, 1..0
    var running := false      # the fish is pulling
    var run_left := 0.0
    var slack := 0.0
    var why := ""             # how the last fish got away
    var events: Array = []

    func setup(water_kind: String, rod_kind: String, bait_kind: String, at_hour: float, seed_value: int = 0) -> void:
        water = water_kind
        rod_id = rod_kind
        bait_id = bait_kind
        hour = at_hour
        if seed_value != 0:
            rng.seed = seed_value
        else:
            rng.randomize()
        _go("ready")

    func _go(next: String) -> void:
        phase = next
        clock = 0.0

    func rod() -> Dictionary:
        return Rules.rod(rod_id)

    ## The button went down.
    func press() -> void:
        match phase:
            "ready":
                power = 0.0
                _go("power")
            "wait":
                # Reeled in too soon: nothing lost but the wait.
                events.append("early")
                _go("ready")
            "bite":
                _hook()
            "landed", "lost":
                if clock > 0.45:
                    _go("ready")

    ## The button came up.
    func release() -> void:
        if phase == "power":
            distance = power
            events.append("cast")
            _go("cast")

    func _hook() -> void:
        catch_info = Rules.pick(water, bait_id, rod_id, hour, distance, rng)
        tension = 0.30
        line = 1.0
        slack = 0.0
        running = false
        run_left = rng.randf_range(0.9, 1.7)
        events.append("hooked")
        _go("fight")

    func _new_wait() -> void:
        var quick := 0.85 if water == "ice" else 1.0
        wait_for = rng.randf_range(2.4, 7.5) * quick
        nibbles.clear()
        for _i in range(rng.randi_range(0, 2)):
            nibbles.append(rng.randf_range(0.8, maxf(0.9, wait_for - 0.9)))
        nibbles.sort()
        _go("wait")

    ## Moves time on. held: the button is down.
    func tick(delta: float, held: bool) -> void:
        events.clear()
        clock += delta
        match phase:
            "power":
                # Up and down again while you hold.
                power = pingpong(clock / POWER_SECONDS, 1.0)
            "cast":
                if clock >= CAST_SECONDS:
                    events.append("splash")
                    _new_wait()
            "wait":
                while not nibbles.is_empty() and clock >= float(nibbles[0]):
                    nibbles.pop_front()
                    events.append("nibble")
                if clock >= wait_for:
                    events.append("bite")
                    _go("bite")
            "bite":
                if clock >= float(rod()["hook"]):
                    events.append("missed")
                    _new_wait()
            "fight":
                _fight(delta, held)

    func _fight(delta: float, held: bool) -> void:
        var s := Rules.species(String(catch_info["id"]))
        var gear := rod()
        # A bigger one of its kind pulls harder.
        var pull := float(s["pull"]) * lerpf(0.85, 1.15, float(catch_info["size"]))
        run_left -= delta
        if run_left <= 0.0:
            running = not running
            run_left = rng.randf_range(0.6, 0.8 + pull * 1.1) if running else rng.randf_range(1.0, 2.6 - pull)
            if running:
                events.append("run")
        var tired := lerpf(0.75, 1.0, line)
        if held:
            var rise := (0.95 * pull + 0.35) * tired if running else 0.12 + 0.20 * pull
            tension += rise / float(gear["forgive"]) * delta
            line -= (0.06 if running else 0.21) * float(gear["reel"]) * lerpf(1.35, 0.72, pull) * delta
        else:
            tension -= (0.30 if running else 0.62) * delta
            if running:
                line = minf(1.0, line + 0.05 * pull * delta)
        tension = maxf(tension, 0.0)
        slack = slack + delta if tension <= 0.0 else 0.0
        if tension >= SNAP:
            why = "The line snapped. Let go when it pulls."
            events.append("snapped")
            _go("lost")
        elif slack >= SLACK_SECONDS:
            why = "Too much slack: it shook the hook."
            events.append("slack")
            _go("lost")
        elif line <= 0.0:
            line = 0.0
            events.append("landed")
            _go("landed")
