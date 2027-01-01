extends "res://scripts/world_v196.gd"

# Hash Race v0.197: open land you can build on.
#
# OPEN LOTS   Every region map has staked plots of unclaimed land (lot_catalog
#             .gd). BUY one from its owner (acres x the land market x the
#             lot's location multiple), then BUILD one business on it: a
#             diner, an ASIC repair shop, offices, a freight depot, a
#             heat-recovery greenhouse, a solar farm, battery storage, an AI
#             inference hall or a hosting yard. It is a building site until
#             its days run out, then it earns every day: revenue (scaled by
#             how well it suits the region) less upkeep and the power it draws.
#             Sell the lot (and the business at 60% of its cost) or demolish
#             the business to build another.

const RGN_V197_REVISION := 1
const RGN_LOT_CATALOG = preload("res://scripts/lot_catalog.gd")
## What each region is good and bad at (building costs, wages, power...).
const RGN_TRAITS = preload("res://scripts/region_traits.gd")
## A business sells for this share of what it cost to build.
const RGN_BIZ_RESALE := 0.60
## Uptime from each running level of ASIC repair (a Lv2 center counts
## twice), and how many levels count.
const RGN_REPAIR_UPTIME := 0.001
const RGN_REPAIR_MAX := 3

## id -> {"biz": business id or "", "level": its level (v0.204, 1 if absent),
## "days_left": build days left, "paid": land price, "built": spent on it}
var rgn_lots: Dictionary = {}
## Lot whose DEMOLISH was pressed once (the next press goes ahead).
var rgn_demolish_armed := ""

# ---------------------------------------------------------------------------
# Lots
# ---------------------------------------------------------------------------

func rgn_lot_acres(id: String) -> float:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    return RGN_LOT_CATALOG.acres(lot_def) if not lot_def.is_empty() else 0.0

## Today's price of the land under lot id.
func rgn_lot_price(id: String) -> float:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    if lot_def.is_empty():
        return 0.0
    return roundf(RGN_LOT_CATALOG.acres(lot_def) * land_price_per_acre * float(lot_def.get("mult", 1.0)) / 100.0) * 100.0

func rgn_lot_owned(id: String) -> bool:
    return rgn_lots.has(id)

## {"owned", "biz", "level", "levels", "max_level", "running", "upgrading",
## "days_left", "progress", "open"} for the map. While an upgrade is being
## built the level below keeps running ("open" stays true, "upgrading").
func rgn_lot_state(id: String) -> Dictionary:
    if not rgn_lots.has(id):
        return {"owned": false, "biz": "", "level": 0, "levels": 0, "max_level": 0, "running": 0, "upgrading": false, "days_left": 0.0, "progress": 0.0, "open": false}
    var l: Dictionary = rgn_lots[id]
    var biz := String(l.get("biz", ""))
    var left := float(l.get("days_left", 0.0))
    if biz == "":
        return {"owned": true, "biz": "", "level": 0, "levels": 0, "max_level": 0, "running": 0, "upgrading": false, "days_left": left, "progress": 0.0, "open": false}
    var level := int(l.get("level", 1))
    var spec := RGN_LOT_CATALOG.level_spec(biz, level)
    var progress := 1.0
    if left > 0.0:
        progress = clampf(1.0 - left / maxf(1.0, float(spec.get("days", 1.0)) * _rgn_build_days_mult(String(RGN_LOT_CATALOG.lot(id).get("region", "")), biz)), 0.0, 0.999)
    var running := rgn_lot_running_level(id)
    return {"owned": true, "biz": biz, "level": level, "levels": RGN_LOT_CATALOG.level_count(biz), "max_level": RGN_LOT_CATALOG.max_level(RGN_LOT_CATALOG.lot(id), biz),
        "running": running, "upgrading": left > 0.0 and level > 1, "days_left": left, "progress": progress, "open": running > 0}

## The level that earns today: the built level, or the one below while an
## upgrade is going up (0 while a new business is being built).
func rgn_lot_running_level(id: String) -> int:
    if not rgn_lots.has(id):
        return 0
    var l: Dictionary = rgn_lots[id]
    if String(l.get("biz", "")) == "":
        return 0
    var level := int(l.get("level", 1))
    return level - 1 if float(l.get("days_left", 0.0)) > 0.0 else level

## What the region does to a business's price and build time. The training
## facility has one price everywhere (franchise_staff.gd FACILITIES).
func _rgn_build_cost_mult(region: String, biz_id: String) -> float:
    return 1.0 if biz_id == "training" else RGN_TRAITS.value(region, "build")

func _rgn_build_days_mult(region: String, biz_id: String) -> float:
    return 1.0 if biz_id == "training" else RGN_TRAITS.value(region, "days")

## Extra customers for your businesses in a region (landmarks bring them).
func _rgn_footfall(_region: String) -> float:
    return 1.0

## Money a business makes a month on lot id at `level` (0 = the level on
## the lot if it has this business, else Lv1): revenue, upkeep, energy, net,
## and "cost"/"days" to build that level (Lv1 new, or the upgrade to it).
func rgn_biz_quote(id: String, biz_id: String, level: int = 0) -> Dictionary:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    if level <= 0:
        level = 1
        if rgn_lots.has(id) and String((rgn_lots[id] as Dictionary).get("biz", "")) == biz_id:
            level = int((rgn_lots[id] as Dictionary).get("level", 1))
    var b := RGN_LOT_CATALOG.level_spec(biz_id, level)
    if b.is_empty() or lot_def.is_empty():
        return {}
    var region := String(lot_def["region"])
    var fit := float((b.get("fit", {}) as Dictionary).get(region, 1.0))
    # Solar sells at the market price; what a business draws costs the local one.
    var market := _rgn_market_power()
    var price := market * RGN_TRAITS.value(region, "power")
    var footfall := _rgn_footfall(region)
    var revenue := float(b["rev"]) * fit * footfall
    var hours := RGN_LOT_CATALOG.MONTH_HOURS
    if b.has("sell_kw"):
        revenue += float(b["sell_kw"]) * hours * float(RGN_LOT_CATALOG.SUN.get(region, 0.2)) * market * RGN_LOT_CATALOG.SOLAR_PREMIUM
    var energy := float(b.get("kw", 0.0)) * hours * float(b.get("load", 1.0)) * price
    if b.has("host_kw"):
        var kwh := float(b["host_kw"]) * hours * float(b.get("load", 0.92))
        revenue += kwh * maxf(rgn_host_rate(), price + RGN_LOT_CATALOG.HOST_MARGIN)
        energy += kwh * price
    var upkeep := float(b["upkeep"]) * RGN_TRAITS.value(region, "upkeep")
    var net := revenue - upkeep - energy
    var cost := roundf(float(b["cost"]) * _rgn_build_cost_mult(region, biz_id) / 1000.0) * 1000.0
    return {"cost": cost, "days": float(b["days"]) * _rgn_build_days_mult(region, biz_id), "revenue": revenue, "upkeep": upkeep, "energy": energy, "net": net,
        "fit": fit * footfall, "payback": cost / net if net > 0.0 else -1.0, "level": int(b["level"]), "levels": int(b["levels"]), "name": String(b["name"])}

## The business that pays itself back soonest on lot id.
func rgn_lot_best(id: String) -> String:
    var best := ""
    var best_months := INF
    for bid in RGN_LOT_CATALOG.ids():
        var q := rgn_biz_quote(id, String(bid))
        var months := float(q.get("payback", -1.0))
        if months > 0.0 and months < best_months:
            best_months = months
            best = String(bid)
    return best if best != "" else "diner"

func rgn_buy_lot(id: String) -> String:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    if lot_def.is_empty():
        return "No such lot."
    if rgn_lots.has(id):
        return "%s is already yours." % String(lot_def["name"])
    var price := rgn_lot_price(id)
    if float(player["cash"]) < price:
        return "Need %s to buy %s (%s)." % [_rgn_money(price), String(lot_def["name"]), UNITS.land(rgn_lot_acres(id))]
    player["cash"] = float(player["cash"]) - price
    rgn_lots[id] = {"biz": "", "days_left": 0.0, "paid": price, "built": 0.0}
    _refresh_ui()
    return "Bought %s from %s for %s: %s. Choose a business to build on it." % [String(lot_def["name"]), String(lot_def["owner"]), _rgn_money(price), UNITS.land(rgn_lot_acres(id))]

## Builds Lv1 of biz_id on an empty lot, or, when the lot already runs
## biz_id, its next level (if the lot has room for it). The level below
## keeps earning while the upgrade is built.
func rgn_build_business(id: String, biz_id: String) -> String:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    var b := RGN_LOT_CATALOG.business(biz_id)
    if lot_def.is_empty() or b.is_empty():
        return "Nothing to build."
    if not rgn_lots.has(id):
        return "Buy %s first." % String(lot_def["name"])
    var l: Dictionary = rgn_lots[id]
    var here := String(l.get("biz", ""))
    if here != "" and here != biz_id:
        return "%s already has a %s. Demolish it first to build something else." % [String(lot_def["name"]), String(RGN_LOT_CATALOG.level_spec(here, int(l.get("level", 1)))["name"])]
    var level := 1
    if here == biz_id:
        var now := RGN_LOT_CATALOG.level_spec(here, int(l.get("level", 1)))
        if float(l.get("days_left", 0.0)) > 0.0:
            return "The %s on %s is still being built (%d days)." % [String(now["name"]), String(lot_def["name"]), int(ceil(float(l["days_left"])))]
        level = int(now["level"]) + 1
        if level > int(now["levels"]):
            return "The %s is as big as it gets." % String(now["name"])
    var spec := RGN_LOT_CATALOG.level_spec(biz_id, level)
    if not RGN_LOT_CATALOG.level_fits(lot_def, biz_id, level):
        var fits := rgn_lots_for_level(biz_id, level)
        return "%s (%s) has no room for a %s. Lots that do: %s." % [String(lot_def["name"]), UNITS.land(rgn_lot_acres(id)), String(spec["name"]),
            ", ".join(fits.slice(0, 4)) + (" +%d more" % (fits.size() - 4) if fits.size() > 4 else "") if not fits.is_empty() else "none"]
    var q := rgn_biz_quote(id, biz_id, level)
    var cost := float(q["cost"])
    if float(player["cash"]) < cost:
        return "Need %s to build a %s." % [_rgn_money(cost), String(spec["name"])]
    player["cash"] = float(player["cash"]) - cost
    l["biz"] = biz_id
    l["level"] = level
    l["days_left"] = float(q["days"])
    l["built"] = float(l.get("built", 0.0)) + cost if level > 1 else cost
    rgn_lots[id] = l
    _refresh_ui()
    if level > 1:
        return "Upgrading to a %s (Lv%d) on %s for %s: done in %d days, then about %s a month. The Lv%d keeps running meanwhile." % [String(spec["name"]), level,
            String(lot_def["name"]), _rgn_money(cost), int(ceil(float(q["days"]))), _rgn_money(float(q["net"])), level - 1]
    return "Building a %s on %s for %s: open in %d days, then about %s a month." % [String(spec["name"]), String(lot_def["name"]), _rgn_money(cost), int(ceil(float(q["days"]))), _rgn_money(float(q["net"]))]

## The next level of whatever stands on lot id.
func rgn_upgrade_business(id: String) -> String:
    if not rgn_lots.has(id) or String((rgn_lots[id] as Dictionary).get("biz", "")) == "":
        return "Nothing to upgrade."
    return rgn_build_business(id, String((rgn_lots[id] as Dictionary)["biz"]))

## Names of the lots with room for level n of biz_id.
func rgn_lots_for_level(biz_id: String, level: int) -> Array:
    var out: Array = []
    for l in RGN_LOT_CATALOG.all_lots():
        if RGN_LOT_CATALOG.level_fits(l, biz_id, level):
            out.append("%s (%s)" % [String(l["name"]), String(l["region"])])
    return out

## Takes two presses: the first only warns (nothing comes back from a
## demolition; selling the lot gets the business's resale value).
func rgn_demolish_business(id: String) -> String:
    if not rgn_lots.has(id) or String((rgn_lots[id] as Dictionary).get("biz", "")) == "":
        return "Nothing to demolish."
    var l: Dictionary = rgn_lots[id]
    var b := RGN_LOT_CATALOG.level_spec(String(l["biz"]), int(l.get("level", 1)))
    if rgn_demolish_armed != id:
        rgn_demolish_armed = id
        return "Demolishing the %s writes off the %s it cost; selling the lot would bring %s. Press DEMOLISH again to go ahead." % [
            String(b.get("name", "business")), _rgn_money(float(l.get("built", 0.0))), _rgn_money(rgn_lot_sale_value(id))]
    rgn_demolish_armed = ""
    l["biz"] = ""
    l.erase("level")
    l["days_left"] = 0.0
    l["built"] = 0.0
    rgn_lots[id] = l
    _refresh_ui()
    return "Demolished the %s. The lot is empty again." % String(b.get("name", "business"))

## What selling lot id brings: the land at today's price and the business at
## RGN_BIZ_RESALE of its cost (half that while it is still being built).
func rgn_lot_sale_value(id: String) -> float:
    if not rgn_lots.has(id):
        return 0.0
    var l: Dictionary = rgn_lots[id]
    var built := float(l.get("built", 0.0)) * RGN_BIZ_RESALE
    if float(l.get("days_left", 0.0)) > 0.0:
        built *= 0.5
    return rgn_lot_price(id) + built

func rgn_sell_lot(id: String) -> String:
    if not rgn_lots.has(id):
        return "That lot is not yours."
    var lot_def := RGN_LOT_CATALOG.lot(id)
    var value := rgn_lot_sale_value(id)
    player["cash"] = float(player["cash"]) + value
    rgn_lots.erase(id)
    rgn_demolish_armed = ""
    _refresh_ui()
    return "Sold %s back to %s for %s." % [String(lot_def["name"]), String(lot_def["owner"]), _rgn_money(value)]

## The open businesses' money for one day.
func rgn_lot_flows() -> Dictionary:
    var revenue := 0.0
    var costs := 0.0
    var open := 0
    for id in rgn_lots.keys():
        var l: Dictionary = rgn_lots[id]
        var running := rgn_lot_running_level(String(id))
        if running <= 0:
            continue
        var q := rgn_biz_quote(String(id), String(l["biz"]), running)
        if q.is_empty():
            continue
        revenue += float(q["revenue"])
        costs += float(q["upkeep"]) + float(q["energy"])
        open += 1
    var per_day := 1.0 / RGN_LOT_CATALOG.DAYS_PER_MONTH
    return {"revenue": revenue * per_day, "costs": costs * per_day, "net": (revenue - costs) * per_day, "open": open}

func _rgn_open_count(biz_id: String) -> int:
    var n := 0
    for id in rgn_lots.keys():
        if String((rgn_lots[id] as Dictionary).get("biz", "")) == biz_id and rgn_lot_running_level(String(id)) > 0:
            n += 1
    return n

## Running levels of biz_id added up (a Lv3 repair plant counts 3).
func _rgn_open_levels(biz_id: String) -> int:
    var n := 0
    for id in rgn_lots.keys():
        if String((rgn_lots[id] as Dictionary).get("biz", "")) == biz_id:
            n += rgn_lot_running_level(String(id))
    return n

# ---------------------------------------------------------------------------
# Economy hooks
# ---------------------------------------------------------------------------

func _scaled_financial_preview(days: float) -> Dictionary:
    var p: Dictionary = super._scaled_financial_preview(days)
    var flows := rgn_lot_flows()
    p["biz_revenue"] = float(flows["revenue"]) * days
    p["biz_costs"] = float(flows["costs"]) * days
    p["profit"] = float(p["profit"]) + float(flows["net"]) * days
    return p

func _uptime() -> float:
    var base: float = super._uptime()
    return clampf(base + RGN_REPAIR_UPTIME * float(mini(_rgn_open_levels("repair"), RGN_REPAIR_MAX)), 0.5, 0.999)

func _asset_value() -> float:
    var extra := 0.0
    for id in rgn_lots.keys():
        extra += rgn_lot_sale_value(String(id))
    return super._asset_value() + extra

func _rgn_events() -> Array:
    var out: Array = super._rgn_events()
    for id in rgn_lots.keys():
        var l: Dictionary = rgn_lots[id]
        if String(l.get("biz", "")) != "" and float(l.get("days_left", 0.0)) > 0.0:
            var lv := int(l.get("level", 1))
            out.append({"in": float(l["days_left"]), "label": "%s %s at %s" % [String(RGN_LOT_CATALOG.level_spec(String(l["biz"]), lv)["name"]),
                "opens" if lv <= 1 else "(Lv%d) is finished" % lv, String(RGN_LOT_CATALOG.lot(String(id))["name"])]})
    return out

func _rgn_advance(days: float) -> Array:
    var notes: Array = super._rgn_advance(days)
    rgn_demolish_armed = ""
    for id in rgn_lots.keys():
        var l: Dictionary = rgn_lots[id]
        var left := float(l.get("days_left", 0.0))
        if String(l.get("biz", "")) == "" or left <= 0.0:
            continue
        left -= days
        if left <= 0.001:
            l["days_left"] = 0.0
            var q := rgn_biz_quote(String(id), String(l["biz"]))
            var lv := int(l.get("level", 1))
            var line := "%s %s at %s (about %s a month)" % [String(RGN_LOT_CATALOG.level_spec(String(l["biz"]), lv)["name"]).to_upper(),
                "OPEN" if lv <= 1 else "Lv%d OPEN" % lv, String(RGN_LOT_CATALOG.lot(String(id))["name"]), _rgn_money(float(q.get("net", 0.0)))]
            notes.append(line)
            _rgn_news(line)
        else:
            l["days_left"] = left
        rgn_lots[id] = l
    return notes

# ---------------------------------------------------------------------------
# Signs, the registry and the codex
# ---------------------------------------------------------------------------

## The lot sign's two lines for the map.
func rgn_lot_sign(id: String) -> Dictionary:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    var s := rgn_lot_state(id)
    if not bool(s["owned"]):
        return {"title": "%s • FOR SALE" % String(lot_def["name"]).to_upper(), "line": "%s • %s • press E" % [UNITS.land(rgn_lot_acres(id)), _rgn_money(rgn_lot_price(id))], "state": "sale"}
    var biz := String(s["biz"])
    if biz == "":
        return {"title": "%s • YOUR LOT" % String(lot_def["name"]).to_upper(), "line": "empty • press E to build", "state": "empty"}
    var spec := RGN_LOT_CATALOG.level_spec(biz, int(s["level"]))
    var title := "%s %s  Lv%d" % [RGN_LOT_CATALOG.brand(_rgn_company()), String(spec["sign"]), int(s["level"])] if int(s["levels"]) > 1 else RGN_LOT_CATALOG.title(biz, _rgn_company())
    if not bool(s["open"]):
        return {"title": title, "line": "being built • opens in %d days" % int(ceil(float(s["days_left"]))), "state": "building"}
    var q := rgn_biz_quote(id, biz, int(s["running"]))
    if bool(s["upgrading"]):
        return {"title": title, "line": "upgrading • %d days • Lv%d open %s%s/mo" % [int(ceil(float(s["days_left"]))), int(s["running"]), "+" if float(q["net"]) >= 0.0 else "", _rgn_money(float(q["net"]))], "state": "building"}
    return {"title": title, "line": "open • %s%s a month" % ["+" if float(q["net"]) >= 0.0 else "", _rgn_money(float(q["net"]))], "state": "open"}

func rgn_registry_text() -> String:
    var text: String = super.rgn_registry_text()
    var lines: Array = []
    for id in rgn_lots.keys():
        var lot_def := RGN_LOT_CATALOG.lot(String(id))
        var s := rgn_lot_state(String(id))
        var what := "empty"
        if String(s["biz"]) != "":
            what = "%s Lv%d" % [String(RGN_LOT_CATALOG.level_spec(String(s["biz"]), int(s["level"]))["name"]), int(s["level"])] + ("" if float(s["days_left"]) <= 0.0 else " (building)")
        lines.append("LOT %s (%s): YOU, freehold %s • %s" % [String(lot_def["name"]), String(lot_def["region"]), UNITS.land(rgn_lot_acres(String(id))), what])
    if lines.is_empty():
        return text
    return text + "\n" + "\n".join(PackedStringArray(lines))

func rgn_codex(ref: Dictionary) -> Dictionary:
    if String(ref.get("type", "")) == "lot":
        return _rgn_codex_lot(String(ref.get("id", "")))
    return super.rgn_codex(ref)

## The region's strong and weak points on a hover card.
func _rgn_trait_rows(card: Dictionary, region: String) -> void:
    var good: Array = RGN_TRAITS.good(region, 4)
    var bad: Array = RGN_TRAITS.bad(region, 4)
    if not good.is_empty():
        _rgn_row(card, "GOOD HERE", RGN_TRAITS.line(good), Color("64ff8c"))
    if not bad.is_empty():
        _rgn_row(card, "WATCH OUT", RGN_TRAITS.line(bad), Color("ff9f6b"))

func _rgn_codex_lot(id: String) -> Dictionary:
    var lot_def := RGN_LOT_CATALOG.lot(id)
    if lot_def.is_empty():
        return {}
    var s := rgn_lot_state(id)
    var biz := String(s["biz"])
    var gold := Color("ffcf72")
    var green := Color("64ff8c")
    var dim := Color("b8dce5")
    if not bool(s["owned"]):
        var card := _rgn_card(String(lot_def["name"]).to_upper(), "OPEN LAND  •  %.1f ACRES  •  FOR SALE" % rgn_lot_acres(id), gold)
        _rgn_row(card, "OWNER", "%s (not built on)" % String(lot_def["owner"]))
        _rgn_row(card, "PRICE", "%s  •  land %s/%s x%.1f for the location" % [_rgn_money(rgn_lot_price(id)), _rgn_money(UNITS.per_land(land_price_per_acre)), UNITS.land_unit(), float(lot_def.get("mult", 1.0))], gold)
        var best := rgn_lot_best(id)
        var bq := rgn_biz_quote(id, best)
        _rgn_row(card, "BUILD", "diner, repair shop, offices, freight, greenhouse, solar, storage, AI hall or hosting", dim)
        _rgn_trait_rows(card, String(lot_def["region"]))
        _rgn_row(card, "BEST HERE", "%s • %s a month, pays back in %d months" % [String(RGN_LOT_CATALOG.business(best)["name"]), _rgn_money(float(bq["net"])), int(ceil(float(bq["payback"])))], green)
        _rgn_row(card, "HOW", "walk onto the lot and press E to buy it", dim)
        return card
    if biz == "":
        var card2 := _rgn_card(String(lot_def["name"]).to_upper(), "YOUR LOT  •  %.1f ACRES  •  EMPTY" % rgn_lot_acres(id), green)
        _rgn_row(card2, "OWNER", "%s (you) • bought from %s" % [_rgn_company(), String(lot_def["owner"])], green)
        _rgn_row(card2, "WORTH", _rgn_money(rgn_lot_sale_value(id)))
        _rgn_trait_rows(card2, String(lot_def["region"]))
        _rgn_row(card2, "HOW", "press E on the lot to build a business on it", dim)
        return card2
    var b := RGN_LOT_CATALOG.level_spec(biz, int(s["level"]))
    var q2 := rgn_biz_quote(id, biz, maxi(1, int(s["running"])))
    var title := RGN_LOT_CATALOG.title(biz, _rgn_company())
    var sub := "%s Lv%d  •  %s" % [String(b["name"]).to_upper(), int(s["level"]), "UPGRADING" if bool(s["upgrading"]) else ("OPEN" if bool(s["open"]) else "UNDER CONSTRUCTION")]
    var card3 := _rgn_card(title, sub, green if bool(s["open"]) else gold)
    _rgn_row(card3, "OWNER", "%s (you) • land and business" % _rgn_company(), green)
    _rgn_row(card3, "LOT", "%s • %s, %s" % [String(lot_def["name"]), UNITS.land(rgn_lot_acres(id)), String(lot_def["region"])])
    if float(s["days_left"]) > 0.0:
        _rgn_row(card3, "STATUS", "building, %d%% done • %s in %d days" % [int(float(s["progress"]) * 100.0), "Lv%d opens" % int(s["level"]) if bool(s["upgrading"]) else "opens", int(ceil(float(s["days_left"])))], gold)
    _rgn_row(card3, "SIZE", "Lv%d of %d • this lot has room up to Lv%d" % [int(s["level"]), int(s["levels"]), int(s["max_level"])])
    _rgn_row(card3, "REVENUE", "%s a month%s" % [_rgn_money(float(q2["revenue"])), ("  (region fit x%.2f)" % float(q2["fit"])) if absf(float(q2["fit"]) - 1.0) > 0.01 else ""])
    _rgn_row(card3, "COSTS", "upkeep %s • power %s a month" % [_rgn_money(float(q2["upkeep"])), _rgn_money(float(q2["energy"]))], Color("ff9f6b"))
    _rgn_row(card3, "NET", "%s a month%s" % [_rgn_money(float(q2["net"])), "" if bool(s["open"]) else " once open"], green if float(q2["net"]) >= 0.0 else Color("ff6b6b"))
    _rgn_row(card3, "WHAT", String(b["blurb"]), dim)
    return card3
