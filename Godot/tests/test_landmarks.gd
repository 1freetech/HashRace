extends SceneTree

# Neon Bay's landmarks and what each region is good and bad at: every landmark
# stands on its map, can be bought once, pays rent, gives its benefit while it
# is yours, is saved and can be sold; every region has a strong and a weak
# side, the words on the map match the numbers, and the metropolis is dear but
# worth it.

const Landmarks = preload("res://scripts/landmark_catalog.gd")
const Traits = preload("res://scripts/region_traits.gd")
const LotCatalog = preload("res://scripts/lot_catalog.gd")
const Catalog = preload("res://scripts/region_catalog.gd")
const RunSave = preload("res://systems/campaign_save.gd")
const PERKS := ["research", "footfall", "pod_rent", "loan", "power", "build", "uptime"]

var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("LANDMARKS FAIL: " + message)

func _near(a: float, b: float, slack: float = 0.0001) -> bool:
    return absf(a - b) <= slack * maxf(1.0, absf(b))

func _run() -> void:
    set_meta("hashrace_campaign_years", 114)
    var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    current_scene = world
    for _i in range(8):
        await process_frame
    _check_places()
    _check_regions(world)
    _check_deals(world)
    _check_benefits(world)
    if not failed:
        print("LANDMARKS PASS: %d landmarks, %d lots in %d regions" % [Landmarks.LANDMARKS.size(), LotCatalog.all_lots().size(), LotCatalog.LOTS.size()])
    quit(1 if failed else 0)

## Each one is a piece of scenery that is really there.
func _check_places() -> void:
    var ids := {}
    for raw in Landmarks.LANDMARKS:
        var l: Dictionary = raw
        var id := String(l["id"])
        _check(not ids.has(id), "two landmarks are called %s" % id)
        ids[id] = true
        var rid := String(l["region"])
        _check(Catalog.METRO.has(rid), "%s is not in Neon Bay" % id)
        _check(PERKS.has(String(l["perk"])) and String(l["gain"]) != "", "%s gives nothing" % id)
        var found := false
        var lay: Dictionary = Catalog.layout(rid)
        for d in (lay["decor"] as Array) + (lay["props"] as Array):
            if String(d["kind"]) == String(l["piece"][0]) and Vector2(d["pos"]).is_equal_approx(l["piece"][1]):
                found = true
        _check(found, "%s: no %s stands at %s" % [id, String(l["piece"][0]), str(l["piece"][1])])
        var map := Rect2(Vector2.ZERO, Catalog.map_size(rid))
        _check(map.encloses(l["rect"]) and map.encloses(l["area"]), "%s runs off its map" % id)
        for lot in LotCatalog.lots(rid):
            _check(not (lot["rect"] as Rect2).intersects(l["rect"]), "%s stands on lot %s" % [id, String(lot["id"])])
    for rid: String in Catalog.METRO:
        _check(Landmarks.in_region(rid).size() == 3, "%s should have three landmarks" % rid)
        _check(LotCatalog.lots(rid).size() == 3, "%s should have three lots" % rid)

## Every region has something for it and something against it.
func _check_regions(world: Node) -> void:
    for rid: String in Catalog.ORDER:
        _check(not Traits.good(rid).is_empty(), "%s is good at nothing" % rid)
        _check(not Traits.bad(rid).is_empty(), "%s is bad at nothing" % rid)
    for rid: String in Traits.TRAITS:
        _check(LotCatalog.LOTS.has(rid), "%s has traits but no lots" % rid)
        for key: String in Traits.TRAITS[rid]:
            _check(Traits.KEYS.has(key), "%s: nothing reads %s" % [rid, key])
    _check(Traits.good("neoncore").has("offices +100%") and Traits.bad("neoncore").has("building costs +35%"), "the words don't match the numbers: %s" % str(Traits.good("neoncore")))
    # City land is the dearest there is.
    var city := INF
    var country := 0.0
    for l in LotCatalog.all_lots():
        if Catalog.METRO.has(String(l["region"])):
            city = minf(city, float(l["mult"]))
        else:
            country = maxf(country, float(l["mult"]))
    _check(city > country, "a lot outside Neon Bay costs more than one in it")
    # No region is best at everything, and none is a waste of money.
    var wins := {}
    for bid in LotCatalog.ids():
        var best := ""
        var most := -INF
        for rid: String in LotCatalog.LOTS:
            var q: Dictionary = world.call("rgn_biz_quote", String((LotCatalog.LOTS[rid] as Array)[0]["id"]), String(bid), 1)
            if float(q["net"]) > most:
                most = float(q["net"])
                best = rid
        if not String(bid) in ["training", "rnd"]:
            wins[best] = int(wins.get(best, 0)) + 1
    _check(wins.size() >= 5, "too few regions are best at something: %s" % str(wins))
    for l in LotCatalog.all_lots():
        var q: Dictionary = world.call("rgn_biz_quote", String(l["id"]), String(world.call("rgn_lot_best", String(l["id"]))), 1)
        _check(float(q["payback"]) > 4.0 and float(q["payback"]) < 20.0, "%s's best business pays back in %.1f months" % [String(l["id"]), float(q["payback"])])
    # The same offices: dearer to build downtown, and they earn more.
    var town: Dictionary = world.call("rgn_biz_quote", "NC1", "office", 1)
    var ridge: Dictionary = world.call("rgn_biz_quote", "N1", "office", 1)
    _check(float(town["cost"]) > float(ridge["cost"]) and float(town["upkeep"]) > float(ridge["upkeep"]) and float(town["net"]) > float(ridge["net"]), "offices downtown should cost more and earn more")
    var flat: Dictionary = world.call("rgn_biz_quote", "SW1", "solar", 1)
    _check(float(flat["net"]) > 2.0 * float((world.call("rgn_biz_quote", "NC1", "solar", 1) as Dictionary)["net"]), "solar should do badly between towers")

func _check_deals(world: Node) -> void:
    var player: Dictionary = world.get("player")
    player["cash"] = 1000.0
    _check(String(world.call("rgn_buy_landmark", "LC1")).begins_with("Need"), "bought Bay One with no money")
    player["cash"] = 5.0e8
    for raw in Landmarks.LANDMARKS:
        var id := String(raw["id"])
        var q: Dictionary = world.call("rgn_landmark_quote", id)
        _check(float(q["payback"]) > 30.0 and float(q["payback"]) < 60.0, "%s pays back in %.1f months" % [id, float(q["payback"])])
    var price := float(world.call("rgn_landmark_price", "LC1"))
    _check(_near(price, 60000000.0), "Bay One costs %.0f at the base land price" % price)
    var before: Dictionary = world.call("_scaled_financial_preview", 1.0)
    var assets := float(world.call("_asset_value"))
    world.call("rgn_buy_landmark", "LC1")
    _check(_near(float(player["cash"]), 5.0e8 - price), "Bay One's price was not paid")
    _check(String(world.call("rgn_buy_landmark", "LC1")).contains("already"), "Bay One was sold twice")
    var after: Dictionary = world.call("_scaled_financial_preview", 1.0)
    var net := float((world.call("rgn_landmark_quote", "LC1") as Dictionary)["net"])
    _check(absf(float(after["profit"]) - float(before["profit"]) - net / LotCatalog.DAYS_PER_MONTH) < 2.0, "Bay One's rent does not reach the books")
    # It cost 100% and sells for 90%.
    _check(absf(float(world.call("_asset_value")) - assets + price * 0.1) < price * 0.001, "Bay One is not counted in the company's assets")
    _check(String((world.call("rgn_landmark_sign", "LC1") as Dictionary)["state"]) == "open", "Bay One's sign still says it is for sale")
    _check(Landmarks.display_name("LC1", "Vantablock Mining", true) == "VANTABLOCK ONE" and Landmarks.display_name("LC2", "Vantablock Mining", false) == "", "a landmark has the wrong name on it")
    _check(String(world.call("rgn_region_status", "neoncore")).contains("1/3 landmarks"), "the world map does not count Bay One")
    # Saved with the run.
    _check(bool(world.call("_run_save")), "the run did not save")
    _check((RunSave.read(RunSave.slot(self)).get("rgn_landmarks", {}) as Dictionary).has("LC1"), "the save forgot Bay One")
    # Price and rent follow the land market, at half its pace.
    var land := float(world.get("land_price_per_acre"))
    world.set("land_price_per_acre", land * 2.0)
    _check(_near(float(world.call("rgn_landmark_price", "LC1")), price * 1.5), "the price does not follow the land market")
    world.set("land_price_per_acre", land)
    # Selling asks twice.
    var cash := float(player["cash"])
    world.call("rgn_sell_landmark", "LC1")
    _check(bool(world.call("rgn_landmark_owned", "LC1")), "one press sold Bay One")
    world.call("rgn_sell_landmark", "LC1")
    _check(not bool(world.call("rgn_landmark_owned", "LC1")) and _near(float(player["cash"]), cash + price * 0.9), "selling Bay One went wrong")

## Each benefit works while the landmark is yours, and only then.
func _check_benefits(world: Node) -> void:
    var office := func(lot: String) -> Dictionary: return world.call("rgn_biz_quote", lot, "office", 1)
    var offer := {"spread": 0.05, "ltv": 0.5, "name": "Test Bank"}
    var read := {
        "LH1": func() -> float: return float(world.call("research_points_mult")),
        "LH2": func() -> float: return float((office.call("NH1") as Dictionary)["revenue"]),
        "LH3": func() -> float: return float(world.call("rgn_pod_rent_rate")),
        "LC1": func() -> float: return float(world.call("_loan_rate", offer)),
        "LC2": func() -> float: return float((office.call("NC1") as Dictionary)["revenue"]),
        "LC3": func() -> float: return float(world.call("_rgn_market_power")),
        "LF1": func() -> float: return float((office.call("N1") as Dictionary)["cost"]),
        "LF2": func() -> float: return float((office.call("NF1") as Dictionary)["revenue"]),
        "LF3": func() -> float: return float(world.call("_uptime")),
    }
    for raw in Landmarks.LANDMARKS:
        var id := String(raw["id"])
        var was: float = read[id].call()
        var elsewhere := float((office.call("S1") as Dictionary)["revenue"])
        world.call("rgn_buy_landmark", id)
        var now: float = read[id].call()
        var value := float(raw["value"])
        if String(raw["perk"]) in ["loan", "uptime"]:
            _check(absf(now - was - value) < 0.00001, "%s: %s went from %f to %f" % [id, String(raw["perk"]), was, now])
        else:
            _check(_near(now, was * value, 0.002), "%s: %s went from %f to %f" % [id, String(raw["perk"]), was, now])
        _check(_near(float((office.call("S1") as Dictionary)["revenue"]), elsewhere), "%s brings customers to another region" % id)
        world.call("rgn_sell_landmark", id)
        world.call("rgn_sell_landmark", id)
        _check(_near(read[id].call(), was), "%s still gives its benefit after the sale" % id)
    # The labs next door: the same R&D building does more in Neon Heights.
    var mults: Array = []
    for lot in ["S1", "NH3"]:
        world.call("rgn_buy_lot", lot)
        world.call("rgn_build_business", lot, "rnd")
        world.call("_rgn_advance", 200.0)
        mults.append(float(world.call("research_points_mult")))
        world.call("rgn_sell_lot", lot)
    _check(_near(mults[1], mults[0] * Traits.value("neonheights", "research")), "an R&D building gains nothing in Neon Heights: %s" % str(mults))
    # And the teachers: a training facility in the Foundry.
    world.call("franchise_ensure")
    world.call("rgn_buy_lot", "NF1")
    world.call("rgn_build_business", "NF1", "training")
    world.call("_rgn_advance", 60.0)
    _check(_near(float(world.call("training_place_mult")), Traits.value("neonfoundry", "xp")), "staff learn no faster in Neon Foundry")
