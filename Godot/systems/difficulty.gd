extends RefCounted

# v0.217 Difficulty. Four presets (Easy, Medium, Hard, Expert) are sets of
# slider values; moving any slider makes the run CUSTOM. Medium is the game
# as it was balanced before v0.217 (every slider at 1.0). The values are
# kept with the campaign (player["difficulty"]) and the last ones chosen are
# remembered in user://hashrace_settings.cfg as the next campaign's default.

const SETTINGS_PATH := "user://hashrace_settings.cfg"

## key, label, range, and what the slider does. "higher" says which way is
## harder: +1 = a higher value is harder, -1 = a higher value is easier.
const SLIDERS: Array = [
    {"key": "cash", "name": "Starting cash", "min": 0.25, "max": 3.0, "step": 0.05, "higher": -1,
        "hint": "Money in the bank on day one."},
    {"key": "volatility", "name": "Market swings", "min": 0.5, "max": 2.0, "step": 0.05, "higher": 1,
        "hint": "How hard the Bitcoin price moves, up and down."},
    {"key": "power", "name": "Power prices", "min": 0.6, "max": 1.6, "step": 0.05, "higher": 1,
        "hint": "Your electricity bill (rivals pay the market rate)."},
    {"key": "hardware", "name": "Hardware prices", "min": 0.6, "max": 1.6, "step": 0.05, "higher": 1,
        "hint": "What new ASICs cost at the market."},
    {"key": "interest", "name": "Loan interest", "min": 0.5, "max": 2.0, "step": 0.05, "higher": 1,
        "hint": "The lender's spread over the Fed rate."},
    {"key": "rivals", "name": "Rival strength", "min": 0.5, "max": 2.0, "step": 0.05, "higher": 1,
        "hint": "Rivals' starting war chest and how well they ride booms and busts."},
    {"key": "events", "name": "Crises and events", "min": 0.0, "max": 2.5, "step": 0.1, "higher": 1,
        "hint": "How often energy crises, heatwaves, fee spikes and rate shocks hit."},
    {"key": "breakdowns", "name": "Breakdowns", "min": 0.0, "max": 2.5, "step": 0.1, "higher": 1,
        "hint": "How often sites call in faults that need a run or a crew."},
    {"key": "rush", "name": "Rush time", "min": 0.5, "max": 2.0, "step": 0.05, "higher": -1,
        "hint": "Seconds you get to make a rush delivery for its bonus."},
]

const ORDER: Array = ["easy", "medium", "hard", "expert"]

const PRESETS := {
    "easy": {"name": "EASY", "blurb": "A big bank balance, calm markets, cheap power and forgiving rivals.",
        "values": {"cash": 2.0, "volatility": 0.7, "power": 0.85, "hardware": 0.85, "interest": 0.7, "rivals": 0.7, "events": 0.6, "breakdowns": 0.5, "rush": 1.5}},
    "medium": {"name": "MEDIUM", "blurb": "The game as designed: real-world prices and a fair fight.",
        "values": {"cash": 1.0, "volatility": 1.0, "power": 1.0, "hardware": 1.0, "interest": 1.0, "rivals": 1.0, "events": 1.0, "breakdowns": 1.0, "rush": 1.0}},
    "hard": {"name": "HARD", "blurb": "Less cash, wilder markets, dearer power and hungrier rivals.",
        "values": {"cash": 0.7, "volatility": 1.25, "power": 1.1, "hardware": 1.1, "interest": 1.25, "rivals": 1.3, "events": 1.3, "breakdowns": 1.4, "rush": 0.8}},
    "expert": {"name": "EXPERT", "blurb": "A shoestring start in a brutal market. Hedge or die.",
        "values": {"cash": 0.45, "volatility": 1.6, "power": 1.25, "hardware": 1.25, "interest": 1.6, "rivals": 1.7, "events": 1.8, "breakdowns": 2.0, "rush": 0.65}},
}

static func slider(key: String) -> Dictionary:
    for raw in SLIDERS:
        if String((raw as Dictionary)["key"]) == key:
            return raw
    return {}

static func keys() -> Array:
    var out: Array = []
    for raw in SLIDERS:
        out.append(String((raw as Dictionary)["key"]))
    return out

## A preset's slider values (a copy). Unknown names give Medium.
static func preset(name: String) -> Dictionary:
    var p: Dictionary = PRESETS.get(name, PRESETS["medium"])
    return (p["values"] as Dictionary).duplicate()

## Fill missing sliders with Medium and keep each inside its range.
static func normalize(values: Dictionary) -> Dictionary:
    var out := {}
    var base := preset("medium")
    for raw in SLIDERS:
        var s: Dictionary = raw
        var k := String(s["key"])
        var v: Variant = values.get(k, base[k])
        var f := float(v) if (v is float or v is int) else float(base[k])
        out[k] = clampf(snappedf(f, float(s["step"])), float(s["min"]), float(s["max"]))
    return out

## The preset these values match, or "custom".
static func match_preset(values: Dictionary) -> String:
    var v := normalize(values)
    for name in ORDER:
        var p := preset(String(name))
        var same := true
        for k in p:
            if absf(float(p[k]) - float(v[k])) > 0.001:
                same = false
                break
        if same:
            return String(name)
    return "custom"

static func label(values: Dictionary) -> String:
    var m := match_preset(values)
    return "CUSTOM" if m == "custom" else String(PRESETS[m]["name"])

## 0 = easiest possible, 1 = hardest possible, across every slider.
static func score(values: Dictionary) -> float:
    var v := normalize(values)
    var total := 0.0
    for raw in SLIDERS:
        var s: Dictionary = raw
        var t := inverse_lerp(float(s["min"]), float(s["max"]), float(v[String(s["key"])]))
        total += t if int(s["higher"]) > 0 else 1.0 - t
    return total / float(SLIDERS.size())

## How a slider value reads on screen: "1.25x", "+25%", ...
static func value_text(key: String, value: float) -> String:
    if key == "rush":
        return "%d%% time" % int(roundf(value * 100.0))
    if key in ["events", "breakdowns"] and value <= 0.001:
        return "OFF"
    return "%d%%" % int(roundf(value * 100.0))

static func load_default() -> Dictionary:
    var cfg := ConfigFile.new()
    if cfg.load(SETTINGS_PATH) != OK:
        return preset("medium")
    var saved: Variant = cfg.get_value("difficulty", "values", {})
    if not (saved is Dictionary):
        return preset("medium")
    return normalize(saved)

static func save_default(values: Dictionary) -> void:
    var cfg := ConfigFile.new()
    cfg.load(SETTINGS_PATH)
    cfg.set_value("difficulty", "values", normalize(values))
    cfg.save(SETTINGS_PATH)
