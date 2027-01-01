extends "res://scripts/world_v197.gd"

# Hash Race: Neon Bay's landmarks (landmark_catalog.gd).
#
# Buy a tower, a square or a works outright. It pays rent every day, less its
# running costs; price and rent both follow the land market. Each one gives a
# benefit for as long as you own it. Selling brings today's price less the
# agents' share.

const RGN_LANDMARKS = preload("res://scripts/landmark_catalog.gd")
## Share of today's price a sale brings.
const RGN_LANDMARK_RESALE := 0.90

## id -> {"paid": price, "day": campaign day it was bought}
var rgn_landmarks: Dictionary = {}

func rgn_landmark_owned(id: String) -> bool:
    return rgn_landmarks.has(id)

## City property moves half as much as open land does.
func rgn_property_market() -> float:
    return 0.5 + 0.5 * land_price_per_acre / RGN_LANDMARKS.LAND_BASE

func rgn_landmark_price(id: String) -> float:
    return roundf(float(RGN_LANDMARKS.landmark(id).get("price", 0.0)) * rgn_property_market() / 10000.0) * 10000.0

## What it makes a month today: rent, upkeep, energy, net, payback.
func rgn_landmark_quote(id: String) -> Dictionary:
    var l := RGN_LANDMARKS.landmark(id)
    if l.is_empty():
        return {}
    var market := rgn_property_market()
    var rent := float(l["rent"]) * market
    var upkeep := float(l["upkeep"]) * market
    var energy := float(l["kw"]) * float(l["load"]) * RGN_LOT_CATALOG.MONTH_HOURS * _rgn_market_power() * RGN_TRAITS.value(String(l["region"]), "power")
    var net := rent - upkeep - energy
    var price := rgn_landmark_price(id)
    return {"price": price, "rent": rent, "upkeep": upkeep, "energy": energy, "net": net, "payback": price / net if net > 0.0 else -1.0}

func rgn_landmark_sale_value(id: String) -> float:
    return roundf(rgn_landmark_price(id) * RGN_LANDMARK_RESALE / 10000.0) * 10000.0 if rgn_landmarks.has(id) else 0.0

func rgn_buy_landmark(id: String) -> String:
    var l := RGN_LANDMARKS.landmark(id)
    if l.is_empty():
        return "No such landmark."
    if rgn_landmarks.has(id):
        return "%s is already yours." % String(l["name"])
    var price := rgn_landmark_price(id)
    if float(player["cash"]) < price:
        return "Need %s to buy %s." % [_rgn_money(price), String(l["name"])]
    player["cash"] = float(player["cash"]) - price
    rgn_landmarks[id] = {"paid": price, "day": elapsed_campaign_days}
    _rgn_news("%s BUYS %s for %s" % [_rgn_company().to_upper(), String(l["name"]).to_upper(), _rgn_money(price)])
    _refresh_ui()
    return "%s is yours for %s. It pays about %s a month. %s" % [String(l["name"]), _rgn_money(price), _rgn_money(float(rgn_landmark_quote(id)["net"])), String(l["gain"])]

## Takes two presses: a sale costs the agents' share and the benefit.
func rgn_sell_landmark(id: String) -> String:
    if not rgn_landmarks.has(id):
        return "That landmark is not yours."
    var l := RGN_LANDMARKS.landmark(id)
    var value := rgn_landmark_sale_value(id)
    if rgn_demolish_armed != id:
        rgn_demolish_armed = id
        return "Selling %s brings %s, and its benefit ends. Press SELL again to go ahead." % [String(l["name"]), _rgn_money(value)]
    rgn_demolish_armed = ""
    player["cash"] = float(player["cash"]) + value
    rgn_landmarks.erase(id)
    _refresh_ui()
    return "Sold %s to %s for %s." % [String(l["name"]), String(l["owner"]), _rgn_money(value)]

# ---------------------------------------------------------------------------
# What they give
# ---------------------------------------------------------------------------

## The benefit your landmarks give: multipliers (fallback 1.0) multiply,
## bonuses (fallback 0.0) add up. region "" counts all of them.
func rgn_landmark_perk(perk: String, fallback: float, region: String = "") -> float:
    var out := fallback
    for id in rgn_landmarks:
        var l := RGN_LANDMARKS.landmark(String(id))
        if String(l.get("perk", "")) != perk or (region != "" and String(l["region"]) != region):
            continue
        out = out * float(l["value"]) if fallback == 1.0 else out + float(l["value"])
    return out

func _rgn_footfall(region: String) -> float:
    return super._rgn_footfall(region) * rgn_landmark_perk("footfall", 1.0, region)

func _rgn_build_cost_mult(region: String, biz_id: String) -> float:
    var base: float = super._rgn_build_cost_mult(region, biz_id)
    return base if biz_id == "training" else base * rgn_landmark_perk("build", 1.0)

func _rgn_market_power() -> float:
    return maxf(0.012, super._rgn_market_power() * rgn_landmark_perk("power", 1.0))

func rgn_pod_rent_rate() -> float:
    return super.rgn_pod_rent_rate() * rgn_landmark_perk("pod_rent", 1.0)

func _loan_rate(offer: Dictionary) -> float:
    return clampf(super._loan_rate(offer) + rgn_landmark_perk("loan", 0.0), 0.02, 0.30)

func _uptime() -> float:
    return clampf(super._uptime() + rgn_landmark_perk("uptime", 0.0), 0.5, 0.999)

## Their money for one day, with the open businesses'.
func rgn_lot_flows() -> Dictionary:
    var out: Dictionary = super.rgn_lot_flows()
    for id in rgn_landmarks:
        var q := rgn_landmark_quote(String(id))
        if q.is_empty():
            continue
        out["revenue"] = float(out["revenue"]) + float(q["rent"]) / RGN_LOT_CATALOG.DAYS_PER_MONTH
        out["costs"] = float(out["costs"]) + (float(q["upkeep"]) + float(q["energy"])) / RGN_LOT_CATALOG.DAYS_PER_MONTH
        out["net"] = float(out["net"]) + float(q["net"]) / RGN_LOT_CATALOG.DAYS_PER_MONTH
    return out

func _asset_value() -> float:
    var extra := 0.0
    for id in rgn_landmarks:
        extra += rgn_landmark_sale_value(String(id))
    return super._asset_value() + extra

# ---------------------------------------------------------------------------
# Signs, hover cards, the registry and the world map
# ---------------------------------------------------------------------------

func rgn_landmark_sign(id: String) -> Dictionary:
    var l := RGN_LANDMARKS.landmark(id)
    var title := String(l["name"]).to_upper()
    if not rgn_landmarks.has(id):
        return {"title": "%s • FOR SALE" % title, "line": "%s • press E" % _rgn_money(rgn_landmark_price(id)), "state": "sale"}
    # A tower's own name is out of sight from its door, so the banner says it.
    if String(l["kind"]) == "tower":
        title = RGN_LANDMARKS.display_name(id, _rgn_company(), true)
    return {"title": "%s • YOURS" % title, "line": "+%s a month" % _rgn_money(float(rgn_landmark_quote(id)["net"])), "state": "open"}

func rgn_codex(ref: Dictionary) -> Dictionary:
    if String(ref.get("type", "")) != "landmark":
        return super.rgn_codex(ref)
    var id := String(ref.get("id", ""))
    var l := RGN_LANDMARKS.landmark(id)
    if l.is_empty():
        return {}
    var owned := rgn_landmarks.has(id)
    var green := Color("64ff8c")
    var gold := Color("ffcf72")
    var dim := Color("b8dce5")
    var q := rgn_landmark_quote(id)
    var card := _rgn_card(String(l["name"]).to_upper(), "NEON BAY LANDMARK  •  %s" % ("YOURS" if owned else "FOR SALE"), green if owned else gold)
    _rgn_row(card, "OWNER", "%s (you)" % _rgn_company() if owned else String(l["owner"]), green if owned else Color("dffaff"))
    if owned:
        _rgn_row(card, "WORTH", "%s if you sell it" % _rgn_money(rgn_landmark_sale_value(id)))
    else:
        _rgn_row(card, "PRICE", "%s  •  pays back in about %d months" % [_rgn_money(float(q["price"])), int(ceil(float(q["payback"])))], gold)
    _rgn_row(card, "BENEFIT", String(l["gain"]), green)
    _rgn_row(card, "RENT", "%s a month, follows the land market" % _rgn_money(float(q["rent"])))
    _rgn_row(card, "COSTS", "upkeep %s • power %s a month" % [_rgn_money(float(q["upkeep"])), _rgn_money(float(q["energy"]))], Color("ff9f6b"))
    _rgn_row(card, "NET", "%s a month" % _rgn_money(float(q["net"])), green)
    _rgn_row(card, "WHAT", String(l["blurb"]), dim)
    return card

func rgn_registry_text() -> String:
    var text: String = super.rgn_registry_text()
    for id in rgn_landmarks:
        var l := RGN_LANDMARKS.landmark(String(id))
        text += "\nLANDMARK %s (%s): YOU, freehold" % [String(l["name"]), String(l["region"])]
    return text

func rgn_region_status(region_id: String) -> String:
    var text: String = super.rgn_region_status(region_id)
    var here: Array = RGN_LANDMARKS.in_region(region_id)
    if here.is_empty():
        return text
    var mine := 0
    for l in here:
        if rgn_landmarks.has(String((l as Dictionary)["id"])):
            mine += 1
    return "%s • %d/%d landmarks yours" % [text, mine, here.size()]

## The region's strong and weak points for the world map and the menus.
func rgn_region_good(region_id: String, most: int = 99) -> String:
    return RGN_TRAITS.line(RGN_TRAITS.good(region_id, most))

func rgn_region_bad(region_id: String, most: int = 99) -> String:
    return RGN_TRAITS.line(RGN_TRAITS.bad(region_id, most))
