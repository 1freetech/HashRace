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
