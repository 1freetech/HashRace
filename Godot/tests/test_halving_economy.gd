extends SceneTree
const E = preload("res://systems/halving_economy.gd")
const Save = preload("res://systems/campaign_save.gd")
func _initialize() -> void:
    var pre := E.machine_quote(200, 3.5, 1900, 0.05, 118000, 850000000, 3.125, 0.955)
    var post := E.machine_quote(200, 3.5, 1900, 0.05, 118000, 850000000, 1.5625, 0.955)
    var ok := is_equal_approx(float(post["gross"]), float(pre["gross"]) * 0.5)
    ok = ok and float(post["breakeven"]) <= float(pre["breakeven"])
    ok = ok and E.phase(100, 200, 0, -1) == "BUILDUP"
    ok = ok and E.phase(201, 1600, 1, 200) == "RECOVERY"
    ok = ok and E.purchase_factor("RECOVERY") < E.purchase_factor("BUILDUP")
    ok = ok and E.goal_met("survive", 0, 3, false) and not E.goal_met("survive", 0, 2, false)
    ok = ok and E.goal_met("share", 0.0001, 0, false) and E.goal_met("acquire", 0, 0, true)
    # Scenario drift covers the first halving cycle only; crash recovers.
    ok = ok and E.market_factor("crash", "NORMAL", 365.0, 0.0) > 1.0
    ok = ok and E.market_factor("bear", "NORMAL", 365.0, 0.0) < 1.0
    ok = ok and is_equal_approx(E.market_factor("bear", "NORMAL", 365.0, 2000.0), 1.0)
    ok = ok and is_equal_approx(E.market_factor("bull", "NORMAL", 100.0, 1410.0), exp(0.15 * 50.0 / 365.0))
    # Splitting a period into shorter turns gives the same scenario move.
    var whole := E.market_factor("bull", "BUILDUP", 360.0, 1200.0)
    var split := 1.0
    for i in range(12):
        split *= E.market_factor("bull", "BUILDUP", 30.0, 1200.0 + 30.0 * i)
    ok = ok and is_equal_approx(whole, split)
    # Capitulation only when the typical machine loses money.
    ok = ok and E.capitulation_factor(1.4, 90.0) == 1.0 and E.capitulation_factor(0.8, 90.0) < 1.0
    var pre_ratio := E.network_margin_ratio(118000, 850000000, 3.165, 0.055, 0)
    var post_ratio := E.network_margin_ratio(118000, 850000000, 1.6025, 0.055, 0)
    ok = ok and pre_ratio > 1.0 and post_ratio < pre_ratio
    # An old-fleet rival earns before the cut and bleeds after it.
    var catalog := [{"name": "Garage", "th": 90.0, "kw": 3.0, "price": 450.0}]
    var rival := {"tech_level": 0, "mw": 2.0, "machines": 500, "debt": 0.0}
    ok = ok and E.rival_margin(rival, catalog, 118000, 850000000, 3.165, 0.055) > 0.0
    ok = ok and E.rival_margin(rival, catalog, 118000, 850000000, 1.6025, 0.055) < 0.0
    # Fleet margin: efficient lots get the power first; idle machines still pay ops.
    var old_lot := {"th": 104.0, "kw": 3.068, "jth": 29.5, "count": 100}
    var new_lot := {"th": 270.0, "kw": 3.645, "jth": 13.5, "count": 100}
    var full := E.lots_margin([old_lot, new_lot], 1000000.0, 0.0, 118000, 850000000, 3.165, 0.055)
    var tight := E.lots_margin([old_lot, new_lot], 100.0 * 3.645 * 1.06 + 1.0, 0.0, 118000, 850000000, 3.165, 0.055)
    var new_only := E.lots_margin([new_lot], 1000000.0, 0.0, 118000, 850000000, 3.165, 0.055)
    ok = ok and full > tight and is_equal_approx(tight, new_only - 100.0 * 0.38)
    ok = ok and E.lots_margin([old_lot], 1000000.0, 0.0, 118000, 850000000, 1.6025, 0.09) == -100.0 * 0.38
    var path := "user://hashrace_halving_regression.save"
    var snapshot := {"company_idx": 2, "elapsed_campaign_days": 44.0, "player": {"cash": 80000.0}, "rivals": [], "rep_pos": Vector2(20, 40)}
    ok = Save.write(snapshot, path) and ok
    ok = Save.read_file(path) == snapshot and ok
    snapshot["elapsed_campaign_days"] = 45.0
    ok = Save.write(snapshot, path) and ok
    ok = Save.read_file(path) == snapshot and ok
    ok = float(Save.read_file(path + ".bak").get("elapsed_campaign_days", -1)) == 44.0 and ok
    for suffix in ["", ".tmp", ".bak"]:
        if FileAccess.file_exists(path + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
    print("HALVING ECONOMY TEST: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)
