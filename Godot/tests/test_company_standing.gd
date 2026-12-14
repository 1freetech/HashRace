extends SceneTree
## Standing comes from a company's own books: the same numbers give the same
## band whoever else is in the race.
const S = preload("res://systems/company_standing.gd")
const E = preload("res://systems/halving_economy.gd")

func _initialize() -> void:
    var ok := true
    var notes: Array = []
    # cash, debt, daily margin, daily opex, assets, fleet J/TH, frontier, last month's cash
    var healthy := S.evaluate(3000000.0, 200000.0, 6000.0, 4000.0, 6000000.0, 12.0, 8.9, 2800000.0)
    var collapsed := S.evaluate(20000.0, 3000000.0, -500.0, 4000.0, 400000.0, 29.5, 8.9, 200000.0)
    var giant := S.evaluate(80000000.0, 0.0, 120000.0, 50000.0, 200000000.0, 9.5, 8.9, 70000000.0)
    ok = _check(String(collapsed["band"]) == "DISTRESSED", "little cash, heavy debt and losses read DISTRESSED (%s)" % collapsed["band"], notes) and ok
    ok = _check(String(giant["band"]) == "DOMINANT", "a cash-rich frontier giant reads DOMINANT (%s)" % giant["band"], notes) and ok
    ok = _check(float(healthy["score"]) > float(collapsed["score"]) and float(giant["score"]) > float(healthy["score"]), "scores order by health", notes) and ok
    ok = _check(String(collapsed["reason"]).contains("heavy debt") and String(collapsed["reason"]).contains("losing money"), "reasons name the problems", notes) and ok
    # Same books, same band: nothing relative to other companies.
    var again := S.evaluate(3000000.0, 200000.0, 6000.0, 4000.0, 6000000.0, 12.0, 8.9, 2800000.0)
    ok = _check(is_equal_approx(float(again["score"]), float(healthy["score"])), "standing is deterministic from the books", notes) and ok
    # Old fleets drag standing down.
    var old_fleet := S.evaluate(3000000.0, 200000.0, 6000.0, 4000.0, 6000000.0, 30.0, 8.9, 2800000.0)
    ok = _check(float(old_fleet["score"]) < float(healthy["score"]), "an old fleet lowers standing", notes) and ok
    ok = _check(is_equal_approx(S.fleet_jth([{"count": 1, "th": 100.0, "kw": 3.0}, {"count": 1, "th": 300.0, "kw": 3.0}]), 15.0), "fleet J/TH is hashrate-weighted", notes) and ok
    # Network expansion answers fat margins; capitulation answers losses.
    ok = _check(E.expansion_factor(1.5, 90.0) == 1.0 and E.expansion_factor(3.0, 90.0) > 1.0, "network expands only on strong margins", notes) and ok
    ok = _check(E.expansion_factor(50.0, 365.0) <= 1.25, "expansion is capped per turn", notes) and ok
    for n in notes:
        print("  FAIL: ", n)
    print("COMPANY STANDING TEST: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _check(cond: bool, label: String, notes: Array) -> bool:
    if not cond:
        notes.append(label)
    return cond
