extends SceneTree
## Catalog rules: real lineup, projected generations each halving, pricing.
const C = preload("res://systems/asic_catalog.gd")

func _initialize() -> void:
    var ok := true
    var notes: Array = []
    var start := C.released(0)
    ok = _check(start.size() == C.REAL_MODELS.size(), "campaign opens with the real lineup only", notes) and ok
    ok = _check(is_equal_approx(C.best_jth(start), 8.9), "the 1.3 PH/s, 8.9 J/TH unit sets the opening frontier", notes) and ok
    # Each halving releases air, immersion and hydro machines, each better than the last.
    var last := C.best_jth(start)
    for gen in range(1, 7):
        var g := C.generation(gen)
        ok = _check(g.size() == C.GEN_LINEUP.size(), "generation %d ships the full range" % gen, notes) and ok
        var hydro := C.find(g, "e%d_hydro" % (C.START_EPOCH + gen))
        var lite := C.find(g, "e%d_air_lite" % (C.START_EPOCH + gen))
        var pro := C.find(g, "e%d_air_pro" % (C.START_EPOCH + gen))
        ok = _check(float(hydro["jth"]) < last and float(hydro["jth"]) > C.FLOOR_JTH, "generation %d improves toward the floor" % gen, notes) and ok
        ok = _check(float(pro["jth"]) > float(hydro["jth"]) and float(lite["jth"]) > float(pro["jth"]), "air tiers trail hydro in generation %d" % gen, notes) and ok
        var fr := C.best_jth(C.released(gen))
        ok = _check(C.unit_price(lite, fr) < C.unit_price(pro, fr) and C.unit_price(pro, fr) < C.unit_price(hydro, fr), "generation %d air range is cheaper than hydro" % gen, notes) and ok
        for m in g:
            var model: Dictionary = m
            ok = _check(abs(float(model["kw"]) * 1000.0 / float(model["th"]) - float(model["jth"])) < 0.05, "%s kW matches TH x J/TH" % model["name"], notes) and ok
        last = float(hydro["jth"])
    # Gains shrink each generation (diminishing returns) and follow the 10%/yr metric.
    var g1 := C.frontier_jth(0) - C.frontier_jth(1)
    var g2 := C.frontier_jth(1) - C.frontier_jth(2)
    ok = _check(g2 < g1 and is_equal_approx(g2 / g1, pow(0.9, 4)), "gains shrink by 0.9^4 per epoch", notes) and ok
    ok = _check(String(C.find(C.generation(1), "e5_hydro")["name"]) == "E5 Hydro", "2028 halving ships epoch 5", notes) and ok
    ok = _check(C.released(2).size() == C.REAL_MODELS.size() + 2 * C.GEN_LINEUP.size(), "released list grows per halving", notes) and ok
    # Prices: frontier machines cost most per TH; Luxor band anchors hold.
    var f := C.FRONTIER_JTH_2026
    ok = _check(C.price_per_th(9.5, f) > C.price_per_th(13.0, f) and C.price_per_th(13.0, f) > C.price_per_th(30.0, f), "price per TH falls with efficiency gap", notes) and ok
    ok = _check(abs(C.price_per_th(16.5, f) - 6.03) < 0.01, "14-19 J/TH band anchor", notes) and ok
    ok = _check(C.price_per_th(9.5, C.frontier_jth(1)) < C.price_per_th(9.5, f), "a TH gets cheaper as the frontier improves", notes) and ok
    # Old machines drop off sale; cooling gates hydro and immersion.
    var later := C.released(3)
    ok = _check(C.find(C.on_sale(later, 2), "s19j_pro").is_empty(), "S19j Pro leaves sale after three halvings", notes) and ok
    var air_now := C.on_sale(C.released(1), 0)
    ok = _check(not C.find(air_now, "e5_air_lite").is_empty() and not C.find(air_now, "e5_air_pro").is_empty(), "air-only farms can buy the new generation", notes) and ok
    for m in C.on_sale(start, 0):
        ok = _check(String((m as Dictionary)["cooling"]) == "air", "air-only cooling sells air machines", notes) and ok
    ok = _check(float((C.rival_model(start, 0))["jth"]) > float((C.rival_model(start, 200))["jth"]), "rival research reaches better machines", notes) and ok
    # Company standing decides what it buys; cash caps the price.
    var hp := 0.065
    var weak := C.strategy_model(start, "DISTRESSED", 2000000.0, hp, 0.055)
    var steady := C.strategy_model(start, "STABLE", 2000000.0, hp, 0.055)
    var strong := C.strategy_model(start, "STRONG", 2000000.0, hp, 0.055)
    var top := C.strategy_model(start, "DOMINANT", 5000000.0, hp, 0.055)
    var poor_top := C.strategy_model(start, "DOMINANT", 100000.0, hp, 0.055)
    ok = _check(String(weak["cooling"]) == "air" and String(steady["cooling"]) == "air" and String(strong["cooling"]) == "air", "weak, stable and strong companies buy air", notes) and ok
    ok = _check(float(weak["price"]) <= float(steady["price"]) and float(steady["price"]) <= float(strong["price"]), "weaker companies buy cheaper machines", notes) and ok
    ok = _check(float(strong["jth"]) < float(weak["jth"]), "strong companies buy more efficient air", notes) and ok
    ok = _check(String(top["id"]) == "s23_hyd_3u", "dominant companies buy the frontier", notes) and ok
    ok = _check(float(poor_top["price"]) * 50.0 <= 100000.0, "cash caps a dominant company's purchase", notes) and ok
    ok = _check(float(weak["daily"]) > 0.0, "survival buys still earn", notes) and ok
    for n in notes:
        print("  FAIL: ", n)
    print("ASIC CATALOG TEST: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _check(cond: bool, label: String, notes: Array) -> bool:
    if not cond:
        notes.append(label)
    return cond
