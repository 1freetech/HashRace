extends SceneTree
## Catalog rules: real lineup, projected generations each halving, pricing.
const C = preload("res://systems/asic_catalog.gd")

func _initialize() -> void:
    var ok := true
    var notes: Array = []
    var start := C.released(0)
    ok = _check(start.size() == C.REAL_MODELS.size(), "campaign opens with the real lineup only", notes) and ok
    ok = _check(is_equal_approx(C.best_jth(start), 5.510 * 1000.0 / 580.0), "S23 Hyd sets the opening frontier", notes) and ok
    # Each halving releases air, immersion and hydro machines, each better than the last.
    var last := C.best_jth(start)
    for gen in range(1, 7):
        var g := C.generation(gen)
        ok = _check(g.size() == 3, "generation %d has three cooling variants" % gen, notes) and ok
        var hydro: Dictionary = g[2]
        ok = _check(float(hydro["jth"]) < last and float(hydro["jth"]) > C.FLOOR_JTH, "generation %d improves toward the floor" % gen, notes) and ok
        ok = _check(float((g[0] as Dictionary)["jth"]) > float(hydro["jth"]), "air trails hydro in generation %d" % gen, notes) and ok
        ok = _check(abs(float(hydro["kw"]) * 1000.0 / float(hydro["th"]) - float(hydro["jth"])) < 0.05, "generation %d kW matches TH x J/TH" % gen, notes) and ok
        last = float(hydro["jth"])
    # Gains shrink each generation (diminishing returns) and follow the 10%/yr metric.
    var g1 := C.frontier_jth(0) - C.frontier_jth(1)
    var g2 := C.frontier_jth(1) - C.frontier_jth(2)
    ok = _check(g2 < g1 and is_equal_approx(g2 / g1, pow(0.9, 4)), "gains shrink by 0.9^4 per epoch", notes) and ok
    ok = _check(String((C.generation(1)[2] as Dictionary)["name"]) == "E5 Hydro", "2028 halving ships epoch 5", notes) and ok
    ok = _check(C.released(2).size() == C.REAL_MODELS.size() + 6, "released list grows per halving", notes) and ok
    # Prices: frontier machines cost most per TH; Luxor band anchors hold.
    var f := C.FRONTIER_JTH_2026
    ok = _check(C.price_per_th(9.5, f) > C.price_per_th(13.0, f) and C.price_per_th(13.0, f) > C.price_per_th(30.0, f), "price per TH falls with efficiency gap", notes) and ok
    ok = _check(abs(C.price_per_th(9.5 * 1.74, f) - 6.03) < 0.01, "14-19 J/TH band anchor", notes) and ok
    ok = _check(C.price_per_th(9.5, C.frontier_jth(1)) < C.price_per_th(9.5, f), "a TH gets cheaper as the frontier improves", notes) and ok
    # Old machines drop off sale; cooling gates hydro and immersion.
    var later := C.released(3)
    ok = _check(C.find(C.on_sale(later, 2), "s19j_pro").is_empty(), "S19j Pro leaves sale after three halvings", notes) and ok
    for m in C.on_sale(start, 0):
        ok = _check(String((m as Dictionary)["cooling"]) == "air", "air-only cooling sells air machines", notes) and ok
    ok = _check(float((C.rival_model(start, 0))["jth"]) > float((C.rival_model(start, 200))["jth"]), "rival research reaches better machines", notes) and ok
    for n in notes:
        print("  FAIL: ", n)
    print("ASIC CATALOG TEST: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _check(cond: bool, label: String, notes: Array) -> bool:
    if not cond:
        notes.append(label)
    return cond
