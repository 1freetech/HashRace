extends SceneTree
const E = preload("res://systems/halving_economy.gd")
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
    print("HALVING ECONOMY TEST: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)
