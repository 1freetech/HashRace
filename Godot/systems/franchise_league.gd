extends RefCounted
## Franchise league: the statistics database, seasons, records and awards.
## Pure data and maths. The world hands in one snapshot per company (live
## values from the simulation) and the day's flows; this file keeps season,
## previous-season, career and all-time numbers and decides the awards.
##
## Stat kinds:
##   level  read at season close (fleet size, MW, cash, ...)
##   avg    time-weighted over the season (uptime, utilised MW, power price)
##   flow   summed over the season (revenue, net income, research)

const CATEGORIES := ["Computing", "Efficiency", "Energy", "Hardware", "Finance", "Infrastructure", "Personnel", "Research"]

const STATS := [
    {"id": "total_hash", "cat": "Computing", "name": "Total hashrate", "unit": "hash", "kind": "level", "higher": true},
    {"id": "op_hash", "cat": "Computing", "name": "Operational hashrate", "unit": "hash", "kind": "avg", "higher": true},
    {"id": "net_share", "cat": "Computing", "name": "Network share", "unit": "pct3", "kind": "level", "higher": true},
    {"id": "hash_growth", "cat": "Computing", "name": "Hashrate growth", "unit": "pct1", "kind": "level", "higher": true},
    {"id": "fleet_jth", "cat": "Efficiency", "name": "Fleet J/TH", "unit": "jth", "kind": "level", "higher": false},
    {"id": "pue", "cat": "Efficiency", "name": "Facility PUE", "unit": "pue", "kind": "level", "higher": false},
    {"id": "uptime", "cat": "Efficiency", "name": "Uptime", "unit": "pct1", "kind": "avg", "higher": true},
    {"id": "installed_mw", "cat": "Energy", "name": "Installed MW", "unit": "mw", "kind": "level", "higher": true},
    {"id": "utilized_mw", "cat": "Energy", "name": "Utilized MW", "unit": "mw", "kind": "avg", "higher": true},
    {"id": "power_cost", "cat": "Energy", "name": "Electricity cost", "unit": "kwh", "kind": "avg", "higher": false},
    {"id": "asic_count", "cat": "Hardware", "name": "ASIC count", "unit": "int", "kind": "level", "higher": true},
    {"id": "avg_th", "cat": "Hardware", "name": "Average TH/s per ASIC", "unit": "th", "kind": "level", "higher": true},
    {"id": "equip_age", "cat": "Hardware", "name": "Equipment age", "unit": "years", "kind": "level", "higher": false},
    {"id": "revenue", "cat": "Finance", "name": "Revenue", "unit": "money", "kind": "flow", "higher": true},
    {"id": "net_income", "cat": "Finance", "name": "Net income", "unit": "money", "kind": "flow", "higher": true},
    {"id": "assets", "cat": "Finance", "name": "Assets", "unit": "money", "kind": "level", "higher": true},
    {"id": "debt", "cat": "Finance", "name": "Debt", "unit": "money", "kind": "level", "higher": false},
    {"id": "btc_reserve", "cat": "Finance", "name": "BTC reserves", "unit": "btc", "kind": "level", "higher": true},
    {"id": "facilities", "cat": "Infrastructure", "name": "Facilities", "unit": "int", "kind": "level", "higher": true},
    {"id": "land", "cat": "Infrastructure", "name": "Land", "unit": "acres", "kind": "level", "higher": true},
    {"id": "rack_capacity", "cat": "Infrastructure", "name": "Rack capacity", "unit": "int", "kind": "level", "higher": true},
    {"id": "employees", "cat": "Personnel", "name": "Employee count", "unit": "int", "kind": "level", "higher": true},
    {"id": "avg_ovr", "cat": "Personnel", "name": "Average rating", "unit": "ovr", "kind": "level", "higher": true},
    {"id": "avg_exp", "cat": "Personnel", "name": "Average experience", "unit": "years", "kind": "level", "higher": true},
    {"id": "patents", "cat": "Research", "name": "Patents", "unit": "int", "kind": "level", "higher": true},
    {"id": "research", "cat": "Research", "name": "Chip development", "unit": "pts", "kind": "flow", "higher": true},
    {"id": "rnd_spend", "cat": "Research", "name": "R&D expenditure", "unit": "money", "kind": "flow", "higher": true},
]

const SCOPES := ["season", "last", "career", "records"]
const SCOPE_NAMES := {"season": "THIS SEASON", "last": "LAST SEASON", "career": "CAREER", "records": "ALL-TIME"}

const AWARDS := [
    {"id": "hashrate", "name": "Hashrate Champion", "stat": "op_hash", "basis": "Highest operational hashrate"},
    {"id": "efficiency", "name": "Efficiency Champion", "stat": "fleet_jth", "basis": "Lowest weighted fleet J/TH"},
    {"id": "energy", "name": "Energy Champion", "stat": "utilized_mw", "basis": "Highest energized MW"},
    {"id": "hardware", "name": "Hardware Champion", "stat": "asic_count", "basis": "Largest operational ASIC fleet"},
    {"id": "operations", "name": "Operations Excellence", "stat": "uptime", "basis": "Highest annual uptime"},
    {"id": "financial", "name": "Financial Champion", "stat": "net_income", "basis": "Highest annual net income"},
    {"id": "growth", "name": "Growth Champion", "stat": "hash_growth", "basis": "Highest eligible hashrate growth (start of season 1 PH/s+)"},
    {"id": "research", "name": "Research Excellence", "stat": "patents_season", "basis": "Most patents granted, then chip development"},
    {"id": "coty", "name": "Company of the Year", "stat": "coty", "basis": "Weighted overall performance"},
]
## Company of the Year weights (rank points in each stat).
const COTY_WEIGHTS := {"op_hash": 0.25, "net_income": 0.25, "fleet_jth": 0.15, "uptime": 0.10, "hash_growth": 0.15, "research": 0.10}
const GROWTH_MIN_START_PH := 1.0
const PATENT_POINTS := 100.0

static func stat(id: String) -> Dictionary:
    for s in STATS:
        if String(s["id"]) == id:
            return s
    return {}

static func stats_in(cat: String) -> Array:
    return STATS.filter(func(s: Dictionary) -> bool: return String(s["cat"]) == cat)

static func better(id: String, a: float, b: float) -> bool:
    return a > b if bool(stat(id).get("higher", true)) else a < b

# -- formatting --------------------------------------------------------------------

static func fmt(id: String, v: float) -> String:
    match String(stat(id).get("unit", "")):
        "hash":
            if v >= 1000.0:
                return "%.2f EH/s" % (v / 1000.0)
            return "%.2f PH/s" % v
        "pct3":
            return "%.4f%%" % (v * 100.0)
        "pct1":
            return "%.1f%%" % (v * 100.0)
        "jth":
            return "%.2f J/TH" % v
        "pue":
            return "%.3f" % v
        "mw":
            return "%.2f MW" % v
        "kwh":
            return "$%.4f/kWh" % v
        "int":
            return "%d" % int(round(v))
        "th":
            return "%.0f TH/s" % v
        "years":
            return "%.1f yrs" % v
        "money":
            return money(v)
        "btc":
            return "%.4f BTC" % v
        "acres":
            return preload("res://systems/units.gd").land(v, 0)
        "ovr":
            return "%.1f OVR" % v
        "pts":
            return "%.0f pts" % v
    return "%.2f" % v

static func money(v: float) -> String:
    var a := absf(v)
    var s := ""
    if a >= 1e9:
        s = "$%.2fB" % (a / 1e9)
    elif a >= 1e6:
        s = "$%.2fM" % (a / 1e6)
    elif a >= 1e3:
        s = "$%.1fK" % (a / 1e3)
    else:
        s = "$%.0f" % a
    return ("-" if v < 0.0 else "") + s

# -- seasons -----------------------------------------------------------------------

static func new_acc() -> Dictionary:
    return {"days": 0.0, "sums": {}, "flows": {}, "start_hash": -1.0, "patents_start": 0}

## Add `days` of a company's live snapshot and its flows to a season.
static func sample(acc: Dictionary, snap: Dictionary, days: float, flows: Dictionary) -> void:
    if float(acc.get("start_hash", -1.0)) < 0.0:
        acc["start_hash"] = float(snap.get("total_hash", 0.0))
        acc["patents_start"] = int(snap.get("patents", 0))
    if days <= 0.0:
        return
    acc["days"] = float(acc["days"]) + days
    var sums: Dictionary = acc["sums"]
    for s in STATS:
        if String(s["kind"]) == "avg":
            var id := String(s["id"])
            sums[id] = float(sums.get(id, 0.0)) + float(snap.get(id, 0.0)) * days
    var fl: Dictionary = acc["flows"]
    for k in flows:
        fl[k] = float(fl.get(k, 0.0)) + float(flows[k])

## Every stat's season-to-date value for one company.
static func season_values(acc: Dictionary, snap: Dictionary) -> Dictionary:
    var out := {}
    var days := float(acc.get("days", 0.0))
    for s in STATS:
        var id := String(s["id"])
        match String(s["kind"]):
            "avg":
                out[id] = float((acc["sums"] as Dictionary).get(id, 0.0)) / days if days > 0.0 else float(snap.get(id, 0.0))
            "flow":
                out[id] = float((acc["flows"] as Dictionary).get(id, 0.0))
            _:
                out[id] = float(snap.get(id, 0.0))
    var start := float(acc.get("start_hash", -1.0))
    out["hash_growth"] = (float(snap.get("total_hash", 0.0)) - start) / start if start > 0.0 else 0.0
    out["start_hash"] = maxf(0.0, start)
    out["patents_season"] = float(int(snap.get("patents", 0)) - int(acc.get("patents_start", 0)))
    return out

## Fold a finished season into a company's career line.
static func add_career(career: Dictionary, values: Dictionary, days: float) -> void:
    career["seasons"] = int(career.get("seasons", 0)) + 1
    career["days"] = float(career.get("days", 0.0)) + days
    for s in STATS:
        var id := String(s["id"])
        var v := float(values.get(id, 0.0))
        match String(s["kind"]):
            "flow":
                career[id] = float(career.get(id, 0.0)) + v
            "avg":
                career[id + "_sum"] = float(career.get(id + "_sum", 0.0)) + v * days
                career[id] = float(career[id + "_sum"]) / maxf(1.0, float(career["days"]))
            _:
                if not career.has(id) or better(id, v, float(career[id])):
                    career[id] = v

## Update all-time single-season records. Returns the records broken.
static func update_records(records: Dictionary, table: Dictionary, year: int) -> Array:
    var broken: Array = []
    for s in STATS:
        var id := String(s["id"])
        for key in table:
            var row: Dictionary = table[key]
            if id in ["fleet_jth", "avg_th", "equip_age", "pue", "power_cost"] and float(row.get("asic_count", 0.0)) <= 0.0:
                continue
            var v := float(row.get(id, 0.0))
            if not records.has(id) or better(id, v, float((records[id] as Dictionary)["value"])):
                var old_holder := String((records.get(id, {}) as Dictionary).get("name", ""))
                records[id] = {"value": v, "name": String(row["name"]), "key": String(key), "year": year}
                if old_holder != "":
                    broken.append({"stat": id, "name": String(row["name"]), "value": v})
    return broken

# -- awards ------------------------------------------------------------------------

static func _ranked(table: Dictionary, id: String, eligible: Callable) -> Array:
    var keys: Array = table.keys().filter(func(k) -> bool: return eligible.call(table[k]))
    keys.sort_custom(func(a, b) -> bool:
        return better(id, float((table[a] as Dictionary).get(id, 0.0)), float((table[b] as Dictionary).get(id, 0.0))))
    return keys

## Company of the Year score: weighted rank points (1 = first, 0 = last).
static func coty_scores(table: Dictionary) -> Dictionary:
    var scores := {}
    var keys: Array = table.keys()
    for k in keys:
        scores[k] = 0.0
    var n := keys.size()
    for id in COTY_WEIGHTS:
        var order := _ranked(table, id, func(_r) -> bool: return true)
        for i in range(order.size()):
            scores[order[i]] = float(scores[order[i]]) + float(COTY_WEIGHTS[id]) * (1.0 - float(i) / float(maxi(1, n - 1)))
    return scores

## Decide every award from a season table {key: {name, stat values...}}.
static func decide_awards(table: Dictionary) -> Array:
    var out: Array = []
    var coty := coty_scores(table)
    for award in AWARDS:
        var id := String(award["id"])
        var stat_id := String(award["stat"])
        var winner := ""
        var value := 0.0
        if id == "coty":
            for k in coty:
                if winner == "" or float(coty[k]) > float(coty[winner]):
                    winner = String(k)
            value = float(coty.get(winner, 0.0))
        elif id == "research":
            var best := -1.0
            for k in table:
                var row: Dictionary = table[k]
                var score := float(row.get("patents_season", 0.0)) * 10000.0 + float(row.get("research", 0.0))
                if score > best and float(row.get("research", 0.0)) > 0.0:
                    best = score
                    winner = String(k)
                    value = float(row.get("patents_season", 0.0))
        else:
            var eligible := func(row: Dictionary) -> bool:
                if stat_id in ["fleet_jth"] and float(row.get("asic_count", 0.0)) <= 0.0:
                    return false
                if stat_id == "hash_growth" and float(row.get("start_hash", 0.0)) < GROWTH_MIN_START_PH:
                    return false
                return true
            var order := _ranked(table, stat_id, eligible)
            if not order.is_empty():
                winner = String(order[0])
                value = float((table[winner] as Dictionary).get(stat_id, 0.0))
        if winner != "":
            out.append({"id": id, "name": String(award["name"]), "key": winner,
                "company": String((table[winner] as Dictionary)["name"]), "value": value, "stat": stat_id})
    return out

static func award_value_text(a: Dictionary) -> String:
    match String(a["id"]):
        "coty":
            return "score %.2f" % float(a["value"])
        "research":
            return "%d patents" % int(a["value"])
    return fmt(String(a["stat"]), float(a["value"]))

## Prestige a company earns from an award.
static func award_prestige(id: String) -> float:
    return 3.0 if id == "coty" else 1.0
