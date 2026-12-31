extends "res://scripts/world_v193.gd"

# Hash Race v0.195: who owns what.
#
# A mining site splits into three layers, and each can belong to someone
# different:
#   LAND     buy a claim or parcel outright (freehold), or ground-lease it from
#            its owner for a yearly rent per acre; buy a lease out later; sell
#            a whole site to another company.
#   PODS     mine in your own pods; lease a pod to a tenant (they bring their
#            own machines and pay their own power, you collect rent); or host a
#            client's machines (you pay the grid, they pay you all-in per kWh).
#   MACHINES buy miners, or lease them from an equipment lender.
# The company can also take capacity from others: rent a pod at a
# third-party facility (rent plus power at that site's price) or have a host
# run its miners (one all-in price per kWh). Tech partners in Compute Park
# and the Energy Tech Park add perks. rgn_codex() describes any site, pod or
# building for the region maps' mouse-hover card.

const RGN_CORNER = preload("res://scripts/corner_catalog.gd")
const RGN_OWNERSHIP_REVISION := 1
## Yearly ground rent as a share of the land's value; the signing fee share.
const RGN_LAND_LEASE_YIELD := 0.07
const RGN_LEASE_SIGN_SHARE := 0.10
## A tenant pays this per MW per month to rent one of your pods.
const RGN_POD_RENT := 8500.0
## A hosting client pays you this all-in per kWh; it keeps this share of the
## pod running.
const RGN_HOST_RATE := 0.066
const RGN_HOST_LOAD := 0.92
## One-off install fee per MW when a host takes your machines.
const RGN_HOST_SETUP_PER_MW := 12000.0
## Monthly payment per leased miner, as a share of its price.
const RGN_MINER_LEASE_MONTHLY := 0.028
const RGN_MINER_LESSOR := "Apex Equipment Finance"
## A buyer pays this share of what finished pods cost (building ones: 40%).
const RGN_SALE_SHARE := 0.60
const RGN_DAYS_PER_MONTH := 30.4375
## Who runs each kind of building, and what it is for (hover cards).
const RGN_BUILDING_ROLES := {
    "lender": ["Lenders' Row banks", "Loans priced on your assets, reputation and the Fed rate."],
    "chips": ["Silicon Campus", "Chip programmes: each level cuts machine prices."],
    "cooling_rnd": ["Cooling Lab", "Cooling upgrades: more uptime, hydro-class miners."],
    "cooling_dealer": ["Immersion & Cooling Co.", "Cooling upgrades for every site."],
    "asic_market": ["HashWorks Supply", "New miners in bulk, delivered to your free slots."],
    "used_auction": ["Port Auction House", "Used miners at 35% off; some arrive dead."],
    "transformer_yard": ["Port Transformer Yard", "Substation upgrades with long lead times."],
    "scrap": ["Harbor Recycling", "Buys old miners for scrap."],
    "dock": ["Container Dock", "Everything on its way to you."],
    "grid_operator": ["Regional Grid Operator", "Demand response: get paid to curtail."],
    "contract_desk": ["Power Contract Desk", "Fixed-price power contracts."],
    "permits": ["County Permits Office", "Large-load permits for 100 MW+ modules."],
    "county": ["County Hall", "Community funds raise your reputation."],
    "land_office": ["Sage Flats Land Exchange", "Parcels to buy or ground-lease, and land to sell."],
    "registry": ["County Title & Registry", "The public record of who owns every site, pod and lease."],
    "tech_hub": ["Park Authority", "Tech partnerships signed here."],
    "hosting_exchange": ["Hosting Exchange", "Place your miners with a host or rent a pod."],
    "tenant_desk": ["Tenant Desk", "Find tenants or hosting clients for your own pods."],
    "equipment_finance": [RGN_MINER_LESSOR, "Lease miners instead of buying them."],
}

## Capacity taken at other companies' facilities:
## {kind "pod_rent" | "hosted", facility id, module, mw, price, since}.
var rgn_deals: Array = []
## Tech partner id -> true once signed.
var rgn_tech: Dictionary = {}
var rgn_leased_miners: int = 0

# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------

## Every signed partner with this perk counts: multipliers (fallback 1.0)
## multiply, bonuses (fallback 0.0) add up.
func _rgn_perk(perk: String, fallback: float) -> float:
    var out := fallback
    for p in RGN_CORNER.TECH_PARTNERS:
        if String(p["perk"]) == perk and rgn_tech.has(String(p["id"])):
            out = out * float(p["value"]) if fallback == 1.0 else out + float(p["value"])
    return out

func _rgn_company() -> String:
    var n := String(player.get("name", ""))
    return n if n != "" else "Your company"

func _rgn_land_discount() -> float:
    return clampf(float(player.get("land_discount", 0.0)), 0.0, 0.35)

## Acres held at site i: the starting claim plus every module's land.
func rgn_site_acres(i: int) -> float:
    var site: Dictionary = rgn_sites[i]
    if not bool(site.get("claimed", false)):
        return 0.0
    if site.has("acres"):
        return float(site["acres"])
    var acres := RGN_SITE_CLAIM_ACRES
    for m in site.get("modules", []):
        acres += RGN_SITES.acres_for(float((m as Dictionary)["mw"]), String((m as Dictionary)["style"]))
    return acres

## Today's value of acres at site i.
func rgn_land_value(i: int, acres: float = -1.0) -> float:
    var a := rgn_site_acres(i) if acres < 0.0 else acres
    return a * land_price_per_acre * float(RGN_REGIONS.site_def(i).get("land_mult", 1.0))

func _rgn_land_kind(i: int) -> String:
    return String((rgn_sites[i] as Dictionary).get("land", "own"))

## Yearly ground rent at site i (0 on freehold land).
func rgn_land_rent(i: int) -> float:
    if not bool((rgn_sites[i] as Dictionary).get("claimed", false)) or _rgn_land_kind(i) != "lease":
        return 0.0
    return rgn_land_value(i) * RGN_LAND_LEASE_YIELD

## Signing fee and first-year rent to ground-lease site i.
func rgn_lease_quote(i: int) -> Dictionary:
    var value := land_price_per_acre * float(RGN_REGIONS.site_def(i).get("land_mult", 1.0)) * RGN_SITE_CLAIM_ACRES * (1.0 - _rgn_land_discount())
    return {"fee": (value * RGN_LEASE_SIGN_SHARE + 15000.0) * _rgn_expansion_mult(), "rent": value * RGN_LAND_LEASE_YIELD}

func _rgn_module_cost(m: Dictionary) -> float:
    var cost := float(m.get("cost", 0.0))
    if cost <= 0.0:
        var o: Dictionary = RGN_SITES.option(int(m.get("tier", 0)), String(m.get("style", "modular")))
        cost = float(m["mw"]) * float(o["cost_per_mw"])
    return cost

## Rent a tenant pays per MW-month for one of your pods (AI partners pay more).
func rgn_pod_rent_rate() -> float:
    return RGN_POD_RENT * (1.0 + _rgn_perk("rent_bonus", 0.0))

func rgn_host_rate() -> float:
    return RGN_HOST_RATE

func rgn_miner_lessor() -> String:
    return RGN_MINER_LESSOR

## $/kWh it costs you to run power at site i.
func rgn_site_power_cost(i: int, style: String = "modular") -> float:
    return _rgn_market_power() * _rgn_site_power(i) * float(RGN_SITES.STYLE_POWER_FACTOR.get(style, 1.0))

func _rgn_tenant_for(i: int, j: int) -> String:
    return String(RGN_CORNER.TENANTS[absi(i * 7 + j * 3 + 1) % RGN_CORNER.TENANTS.size()])

## Can the fleet give up mw of capacity? "" when it can, else why not.
func _rgn_capacity_block(mw: float) -> String:
    var slots := RGN_SITES.slots_for(mw)
    if int(player["machines"]) > ModularMiningHall.machine_slots(player) - slots:
        return "Move or scrap miners first: that frees %s machine slots you are using." % _rgn_group(slots)
    if _machine_load_kw() > (float(player["mw"]) - mw) * 1000.0 + 0.5:
        return "Your fleet needs that power. Scrap or return miners, or add MW first."
    return ""

func _rgn_take_capacity(mw: float) -> void:
    player["mw"] = maxf(0.0, float(player["mw"]) - mw)
    player["machine_capacity"] = maxi(0, int(player.get("machine_capacity", 0)) - RGN_SITES.slots_for(mw))

func _rgn_give_capacity(mw: float) -> void:
    player["mw"] = float(player.get("mw", 0.0)) + mw
    player["machine_capacity"] = int(player.get("machine_capacity", 0)) + RGN_SITES.slots_for(mw)

# ---------------------------------------------------------------------------
# Land: lease, buy out, sell
# ---------------------------------------------------------------------------

func rgn_claim_site(i: int) -> String:
    var msg := super.rgn_claim_site(i)
    if msg.begins_with("SITE CLAIMED"):
        msg += " You own the land outright (freehold)."
    return msg

## Ground-lease site i from its owner: a signing fee now, rent every year.
func rgn_lease_site(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    if bool(site["claimed"]):
        return "%s is already your site." % _rgn_site_name(i)
    var q := rgn_lease_quote(i)
    var fee := float(q["fee"])
    if float(player["cash"]) < fee:
        return "Need %s to sign a ground lease at %s." % [_rgn_money(fee), _rgn_site_name(i)]
    var seller := String(RGN_REGIONS.site_def(i).get("seller", "the owner"))
    player["cash"] = float(player["cash"]) - fee
    player["acres"] = float(player.get("acres", 0.0)) + RGN_SITE_CLAIM_ACRES
    site["claimed"] = true
    site["land"] = "lease"
    site["landlord"] = seller
    site["acres"] = RGN_SITE_CLAIM_ACRES
    rgn_sites[i] = site
    _rgn_news("Ground-leased %s from %s" % [_rgn_site_name(i), seller])
    _refresh_ui()
    return "GROUND LEASE SIGNED: %s from %s. Signing fee %s, rent about %s a year (grows as you build). %s still owns the land." % [
        _rgn_site_name(i), seller, _rgn_money(fee), _rgn_money(float(q["rent"])), seller]

## Buy the land under a ground-leased site.
func rgn_buy_land(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    if not bool(site["claimed"]):
        return "Claim or lease %s first." % _rgn_site_name(i)
    if _rgn_land_kind(i) != "lease":
        return "You already own the land at %s." % _rgn_site_name(i)
    var cost := rgn_land_value(i) * (1.0 - _rgn_land_discount())
    if float(player["cash"]) < cost:
        return "Need %s to buy the %s under %s." % [_rgn_money(cost), UNITS.land(rgn_site_acres(i), 0), _rgn_site_name(i)]
    var landlord := String(site.get("landlord", "the landlord"))
    player["cash"] = float(player["cash"]) - cost
    site["land"] = "own"
    site["bought_from"] = landlord
    site.erase("landlord")
    rgn_sites[i] = site
    _rgn_news("Bought the land under %s from %s" % [_rgn_site_name(i), landlord])
    _refresh_ui()
    return "LAND BOUGHT: %s at %s from %s for %s. No more ground rent." % [UNITS.land(rgn_site_acres(i), 0), _rgn_site_name(i), landlord, _rgn_money(cost)]

## What a buyer pays for site i today, and the MW of your own that leaves.
func rgn_sale_quote(i: int) -> Dictionary:
    var site: Dictionary = rgn_sites[i]
    var value := 0.0
    var own_mw := 0.0
    for m in site.get("modules", []):
        var module: Dictionary = m
        var cost := _rgn_module_cost(module)
        if float(module.get("days_left", 0.0)) > 0.0:
            value += cost * 0.4
        else:
            value += cost * RGN_SALE_SHARE
            if String(module.get("use", "self")) == "self":
                own_mw += float(module["mw"])
    if _rgn_land_kind(i) == "own":
        value += rgn_land_value(i)
    return {"value": value, "own_mw": own_mw, "buyer": _rgn_tenant_for(i, 5)}

## Sell site i: the land (if freehold), every pod and its tenants.
func rgn_sell_site(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    if not bool(site["claimed"]):
        return "%s is not yours to sell." % _rgn_site_name(i)
    var q := rgn_sale_quote(i)
    var own_mw := float(q["own_mw"])
    var block := _rgn_capacity_block(own_mw)
    if block != "":
        return block
    _rgn_take_capacity(own_mw)
    player["acres"] = maxf(0.0, float(player.get("acres", 0.0)) - rgn_site_acres(i))
    player["cash"] = float(player["cash"]) + float(q["value"])
    var kept: Array = []
    for o in rgn_orders:
        if int((o as Dictionary).get("site_idx", -1)) != i:
            kept.append(o)
    rgn_orders = kept
    var leased := _rgn_land_kind(i) == "lease"
    rgn_sites[i] = _rgn_blank_site(i)
    _rgn_news("Sold %s to %s for %s" % [_rgn_site_name(i), String(q["buyer"]), _rgn_money(float(q["value"]))])
    _refresh_ui()
    return "SITE SOLD: %s to %s for %s%s. The land is back on the market." % [_rgn_site_name(i), String(q["buyer"]),
        _rgn_money(float(q["value"])), " (the ground lease passes with it)" if leased else ", land included"]

# ---------------------------------------------------------------------------
# Your pods: lease out, host clients, recall
# ---------------------------------------------------------------------------

## Smallest finished module at site i with this use, or -1.
func _rgn_pick_module(i: int, use: String) -> int:
    var modules: Array = (rgn_sites[i] as Dictionary).get("modules", [])
    var pick := -1
    for j in range(modules.size()):
        var m: Dictionary = modules[j]
        if float(m.get("days_left", 0.0)) > 0.0 or String(m.get("use", "self")) != use:
            continue
        if pick < 0 or float(m["mw"]) < float((modules[pick] as Dictionary)["mw"]):
            pick = j
    return pick

func _rgn_hand_over(i: int, use: String) -> String:
    var site: Dictionary = rgn_sites[i]
    if not bool(site.get("claimed", false)):
        return "Claim %s first." % _rgn_site_name(i)
    var j := _rgn_pick_module(i, "self")
    if j < 0:
        return "No finished pod of your own at %s to hand over." % _rgn_site_name(i)
    var modules: Array = site["modules"]
    var m: Dictionary = modules[j]
    var mw := float(m["mw"])
    var block := _rgn_capacity_block(mw)
    if block != "":
        return block
    _rgn_take_capacity(mw)
    var tenant := _rgn_tenant_for(i, j)
    m["use"] = use
    m["tenant"] = tenant
    m["rate"] = RGN_HOST_RATE if use == "host_out" else 0.0
    modules[j] = m
    site["modules"] = modules
    rgn_sites[i] = site
    _refresh_ui()
    if use == "lease_out":
        _rgn_news("Leased a %s at %s to %s" % [String(m["label"]), _rgn_site_name(i), tenant])
        return "POD LEASED: your %s at %s to %s for %s/MW a month (%s a month). They bring their own miners and pay their own power." % [
            String(m["label"]), _rgn_site_name(i), tenant, _rgn_money(rgn_pod_rent_rate()), _rgn_money(rgn_pod_rent_rate() * mw)]
    _rgn_news("Hosting %s's miners in a %s at %s" % [tenant, String(m["label"]), _rgn_site_name(i)])
    return "HOSTING CLIENT SIGNED: %s's miners fill your %s at %s. They pay you $%.3f/kWh all-in; you pay the grid ($%.3f/kWh here)." % [
        tenant, String(m["label"]), _rgn_site_name(i), RGN_HOST_RATE, rgn_site_power_cost(i, String(m["style"]))]

func rgn_lease_out_pod(i: int) -> String:
    return _rgn_hand_over(i, "lease_out")

func rgn_host_clients(i: int) -> String:
    return _rgn_hand_over(i, "host_out")

## Take one leased or hosting pod at site i back for your own miners.
func rgn_recall_pod(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    var j := _rgn_pick_module(i, "lease_out")
    if j < 0:
        j = _rgn_pick_module(i, "host_out")
    if j < 0:
        return "No leased or hosting pods at %s." % _rgn_site_name(i)
    var modules: Array = site["modules"]
    var m: Dictionary = modules[j]
    var tenant := String(m.get("tenant", "the tenant"))
    m["use"] = "self"
    m.erase("tenant")
    m.erase("rate")
    modules[j] = m
    site["modules"] = modules
    rgn_sites[i] = site
    _rgn_give_capacity(float(m["mw"]))
    _refresh_ui()
    return "POD RECALLED: %s moved out of your %s at %s. It is yours to mine in again." % [tenant, String(m["label"]), _rgn_site_name(i)]

## How many finished modules at site i have each use.
func rgn_site_uses(i: int) -> Dictionary:
    var out := {"self": 0, "lease_out": 0, "host_out": 0, "building": 0}
    for m in (rgn_sites[i] as Dictionary).get("modules", []):
        var module: Dictionary = m
        if float(module.get("days_left", 0.0)) > 0.0:
            out["building"] = int(out["building"]) + 1
        else:
            var use := String(module.get("use", "self"))
            out[use] = int(out.get(use, 0)) + 1
    return out

# ---------------------------------------------------------------------------
# Capacity at other companies' facilities
# ---------------------------------------------------------------------------

func _rgn_deal_for(fid: String, j: int) -> int:
    for k in range(rgn_deals.size()):
        var d: Dictionary = rgn_deals[k]
        if String(d["facility"]) == fid and int(d["module"]) == j:
            return k
    return -1

## One pod at facility fi: its size, deal, client, price and whether the
## company has taken it.
func rgn_facility_pod(fi: int, j: int) -> Dictionary:
    var f: Dictionary = RGN_CORNER.FACILITIES[fi]
    var spec: Array = (f["pods"] as Array)[j]
    var o: Dictionary = RGN_SITES.option(int(spec[0]), String(spec[1]))
    var deal := String(spec[2])
    var price := float(f["rate"]) if deal in ["hosted", "vacant_host"] else float(f["rent"])
    var mine := _rgn_deal_for(String(f["id"]), j) >= 0
    return {"tier": int(spec[0]), "style": String(spec[1]), "mw": float(o["mw"]), "label": String(o["label"]),
        "deal": deal, "client": String(spec[3]), "price": price, "yours": mine,
        "open": deal.begins_with("vacant") and not mine}

## Rent a vacant pod, or have the operator host your miners in it.
func rgn_take_pod(fi: int, j: int) -> String:
    var f: Dictionary = RGN_CORNER.FACILITIES[fi]
    var pod := rgn_facility_pod(fi, j)
    if bool(pod["yours"]):
        return "That pod is already yours."
    if not bool(pod["open"]):
        return "That pod is taken by %s." % String(pod["client"])
    var mw := float(pod["mw"])
    var hosted := String(pod["deal"]) == "vacant_host"
    var upfront := mw * RGN_HOST_SETUP_PER_MW if hosted else mw * float(pod["price"])
    if float(player["cash"]) < upfront:
        return "Need %s %s." % [_rgn_money(upfront), "for the install fee" if hosted else "for the first month's rent"]
    player["cash"] = float(player["cash"]) - upfront
    _rgn_give_capacity(mw)
    rgn_deals.append({"kind": "hosted" if hosted else "pod_rent", "facility": String(f["id"]), "module": j,
        "mw": mw, "price": float(pod["price"]), "since": elapsed_campaign_days})
    _rgn_news("%s %s at %s" % ["Hosted miners in" if hosted else "Rented", String(pod["label"]), String(f["name"])])
    _refresh_ui()
    if hosted:
        return "HOSTING DEAL: %s runs %s of your miners in a %s for $%.3f/kWh all-in (power included). Install fee %s. Buy miners at the Supply Port to fill it." % [
            String(f["operator"]), RGN_SITES.format_mw(mw), String(pod["label"]), float(pod["price"]), _rgn_money(upfront)]
    return "POD RENTED: a %s at %s for %s/MW a month (%s a month, first month paid). You bring the miners and pay power at market x%.2f." % [
        String(pod["label"]), String(f["name"]), _rgn_money(float(pod["price"])), _rgn_money(float(pod["price"]) * mw), float(f["power"])]

## End deal k (the capacity must be free).
func rgn_end_deal(k: int) -> String:
    if k < 0 or k >= rgn_deals.size():
        return "No such deal."
    var d: Dictionary = rgn_deals[k]
    var block := _rgn_capacity_block(float(d["mw"]))
    if block != "":
        return block
    _rgn_take_capacity(float(d["mw"]))
    rgn_deals.remove_at(k)
    var f: Dictionary = RGN_CORNER.FACILITIES[RGN_CORNER.facility_index(String(d["facility"]))]
    _refresh_ui()
    return "DEAL ENDED: %s of %s at %s handed back." % [RGN_SITES.format_mw(float(d["mw"])), "hosting" if String(d["kind"]) == "hosted" else "rented pod", String(f["name"])]

func rgn_end_deal_at(fi: int, j: int) -> String:
    return rgn_end_deal(_rgn_deal_for(String(RGN_CORNER.FACILITIES[fi]["id"]), j))

# ---------------------------------------------------------------------------
# Leased miners
# ---------------------------------------------------------------------------

func rgn_miner_lease_payment() -> float:
    return _rgn_unit_price() * RGN_MINER_LEASE_MONTHLY

func rgn_lease_miners(count: int) -> String:
    var room := rgn_miner_room()
    var n := mini(count, room)
    if n <= 0:
        return "No room: every machine slot or kW is in use. Add capacity first."
    var first := rgn_miner_lease_payment() * float(n)
    if float(player["cash"]) < first:
        n = int(floor(float(player["cash"]) / maxf(1.0, rgn_miner_lease_payment())))
        first = rgn_miner_lease_payment() * float(n)
    if n <= 0:
        return "Need %s for the first month on one leased miner." % _rgn_money(rgn_miner_lease_payment())
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    player["cash"] = float(player["cash"]) - first
    player["machines"] = int(player["machines"]) + n
    rgn_leased_miners += n
    _refresh_ui()
    return "LEASED %s x %s from %s: %s a month (first month paid). %s still owns them." % [
        _rgn_group(n), String(machine["name"]), RGN_MINER_LESSOR, _rgn_money(rgn_miner_lease_payment() * float(n)), RGN_MINER_LESSOR]

func rgn_return_leased(count: int) -> String:
    var n := mini(count, mini(rgn_leased_miners, int(player["machines"])))
    if n <= 0:
        return "No leased miners to return."
    player["machines"] = int(player["machines"]) - n
    rgn_leased_miners -= n
    _refresh_ui()
    return "Returned %s leased miners to %s." % [_rgn_group(n), RGN_MINER_LESSOR]

## Leased miners belong to the lender: only your own can be scrapped.
func rgn_scrap_miners(count: int) -> String:
    var owned := maxi(0, int(player["machines"]) - rgn_leased_miners)
    if owned <= 0 and rgn_leased_miners > 0:
        return "Every miner you run is leased from %s: return them instead of scrapping." % RGN_MINER_LESSOR
    return super.rgn_scrap_miners(mini(count, owned))

# ---------------------------------------------------------------------------
# Tech partners
# ---------------------------------------------------------------------------

func rgn_tech_info(idx: int) -> Dictionary:
    if idx < 0 or idx >= RGN_CORNER.TECH_PARTNERS.size():
        return {}
    var p: Dictionary = (RGN_CORNER.TECH_PARTNERS[idx] as Dictionary).duplicate()
    p["signed"] = rgn_tech.has(String(p["id"]))
    p["price"] = float(p["cost"]) * (_partner_cost_multiplier() if has_method("_partner_cost_multiplier") else 1.0)
    return p

func rgn_sign_tech(idx: int) -> String:
    var p := rgn_tech_info(idx)
    if p.is_empty():
        return "No such partner."
    if bool(p["signed"]):
        return "%s is already your partner." % String(p["name"])
    var price := float(p["price"])
    if float(player["cash"]) < price:
        return "Need %s to sign %s." % [_rgn_money(price), String(p["name"])]
    player["cash"] = float(player["cash"]) - price
    rgn_tech[String(p["id"])] = true
    match String(p["perk"]):
        "efficiency":
            player["machine_efficiency_bonus"] = float(player.get("machine_efficiency_bonus", 0.0)) + float(p["value"])
        "machine_discount":
            player["machine_discount"] = float(player.get("machine_discount", 0.0)) + float(p["value"])
    _rgn_news("Signed tech partner %s" % String(p["name"]))
    _refresh_ui()
    return "TECH PARTNER SIGNED: %s (%s) for %s. %s" % [String(p["name"]), String(p["sector"]), _rgn_money(price), String(p["boost"])]

func rgn_tech_signed_in(hub: String) -> int:
    var n := 0
    for p in RGN_CORNER.TECH_PARTNERS:
        if String(p["hub"]) == hub and rgn_tech.has(String(p["id"])):
            n += 1
    return n

## Reserved transformer slots bring substations in sooner.
func rgn_order_grid(i: int) -> String:
    var msg := super.rgn_order_grid(i)
    var lead := _rgn_perk("grid_lead", 1.0)
    if msg.begins_with("ORDERED") and lead < 1.0:
        for o in rgn_orders:
            var order: Dictionary = o
            if String(order.get("kind", "")) == "grid" and int(order.get("site_idx", -1)) == i:
                order["days_left"] = float(order["days_left"]) * lead
                msg += " Your grid partners cut the wait to %d days." % int(ceil(float(order["days_left"])))
    return msg

# ---------------------------------------------------------------------------
# Economy hooks
# ---------------------------------------------------------------------------

func _rgn_market_power() -> float:
    return maxf(0.012, super._rgn_market_power() * _rgn_perk("power", 1.0))

func _rgn_site_power(i: int) -> float:
    var p := super._rgn_site_power(i)
    var site_id := String(RGN_REGIONS.site_def(i).get("id", ""))
    if site_id == "flare":
        p *= _rgn_perk("flare", 1.0)
    # Westlands partners cut power on their own parcels only.
    for tp in RGN_CORNER.TECH_PARTNERS:
        if String(tp["perk"]) == "site_power" and rgn_tech.has(String(tp["id"])) and (tp.get("sites", []) as Array).has(site_id):
            p *= float(tp["value"])
    return p

## Rented pods pay power at their facility's price; hosted miners pay the
## host's all-in rate.
func _rgn_deal_power_terms(base: float) -> Array:
    var mw := 0.0
    var weighted := 0.0
    for d in rgn_deals:
        var deal: Dictionary = d
        var f: Dictionary = RGN_CORNER.FACILITIES[RGN_CORNER.facility_index(String(deal["facility"]))]
        var m := float(deal["mw"])
        mw += m
        if String(deal["kind"]) == "hosted":
            weighted += m * float(deal["price"]) / maxf(0.001, base)
        else:
            weighted += m * float(f["power"])
    return [mw, weighted]

func _uptime() -> float:
    var base: float = super._uptime()
    var total := maxf(0.001, float(player.get("mw", 0.0)))
    var adj := 0.0
    for d in rgn_deals:
        var deal: Dictionary = d
        var f: Dictionary = RGN_CORNER.FACILITIES[RGN_CORNER.facility_index(String(deal["facility"]))]
        adj += float(deal["mw"]) / total * float(f["uptime"])
    adj += _rgn_perk("uptime", 0.0)
    if rgn_tech.has("gridstack"):
        adj += 0.005
    return clampf(base + adj, 0.5, 0.999)

func _hashrate_th() -> float:
    return super._hashrate_th() * (1.0 + _rgn_perk("hash", 0.0))

## Money that moves every day because of who owns what.
func rgn_deal_flows() -> Dictionary:
    var land_rent := 0.0
    var lease_income := 0.0
    var host_income := 0.0
    for i in range(rgn_sites.size()):
        land_rent += rgn_land_rent(i) / 365.0
        for m in (rgn_sites[i] as Dictionary).get("modules", []):
            var module: Dictionary = m
            if float(module.get("days_left", 0.0)) > 0.0:
                continue
            match String(module.get("use", "self")):
                "lease_out":
                    lease_income += float(module["mw"]) * rgn_pod_rent_rate() / RGN_DAYS_PER_MONTH
                "host_out":
                    var margin := float(module.get("rate", RGN_HOST_RATE)) - rgn_site_power_cost(i, String(module["style"]))
                    host_income += float(module["mw"]) * 1000.0 * 24.0 * RGN_HOST_LOAD * margin
    var pod_rent := 0.0
    for d in rgn_deals:
        if String((d as Dictionary)["kind"]) == "pod_rent":
            pod_rent += float(d["mw"]) * float(d["price"]) / RGN_DAYS_PER_MONTH
    var miner_lease := float(rgn_leased_miners) * rgn_miner_lease_payment() / RGN_DAYS_PER_MONTH
    var heat := _machine_load_kw() * 24.0 / 1000.0 * _uptime() * _rgn_perk("heat", 0.0)
    return {"land_rent": land_rent, "pod_rent": pod_rent, "miner_lease": miner_lease,
        "lease_income": lease_income, "host_income": host_income, "heat_income": heat,
        "rent": land_rent + pod_rent + miner_lease, "income": lease_income + host_income + heat}

func _scaled_financial_preview(days: float) -> Dictionary:
    var p: Dictionary = super._scaled_financial_preview(days)
    var flows := rgn_deal_flows()
    var rent := float(flows["rent"]) * days
    var income := float(flows["income"]) * days
    if rgn_dr_enrolled and rgn_tech.has("gridstack"):
        income += _machine_load_kw() / 1000.0 * days * RGN_DR_RATE_PER_MW_DAY * _rgn_perk("dr", 0.0)
    p["rent_cost"] = rent
    p["deal_income"] = income
    p["profit"] = float(p["profit"]) + income - rent
    return p

## Leased land and leased miners are not the company's assets.
func _asset_value() -> float:
    var leased_acres := 0.0
    for i in range(rgn_sites.size()):
        if bool((rgn_sites[i] as Dictionary).get("claimed", false)) and _rgn_land_kind(i) == "lease":
            leased_acres += rgn_site_acres(i)
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    return super._asset_value() - leased_acres * land_price_per_acre - float(rgn_leased_miners) * float(machine["price"]) * 0.70

# ---------------------------------------------------------------------------
# Map screens
# ---------------------------------------------------------------------------

func rgn_region_status(region_id: String) -> String:
    match region_id:
        "southwest":
            var owned := 0
            var ids: Array = RGN_REGIONS.sites_in("southwest")
            for i in ids:
                if bool((rgn_sites[i] as Dictionary)["claimed"]):
                    owned += 1
            return "%d/%d parcels yours • land %s/%s" % [owned, ids.size(), _rgn_money(UNITS.per_land(land_price_per_acre)), UNITS.land_unit()]
        "northwest", "northeast":
            var total := 0
            for p in RGN_CORNER.TECH_PARTNERS:
                if String(p["hub"]) == region_id:
                    total += 1
            var lots := 0
            for i in RGN_REGIONS.sites_in(region_id):
                if bool((rgn_sites[i] as Dictionary)["claimed"]):
                    lots += 1
            return "%d/%d tech partners • %d lots yours" % [rgn_tech_signed_in(region_id), total, lots]
        "cascade", "caldera", "oldstation", "sunbasin", "gashub", "landfill", "ironworks", "polytech":
            var ids2: Array = RGN_REGIONS.sites_in(region_id)
            var mine := 0
            var live := 0.0
            for i in ids2:
                if bool((rgn_sites[i] as Dictionary)["claimed"]):
                    mine += 1
                live += rgn_site_mw(i, false)
            var parts := 0
            var signed := 0
            for p in RGN_CORNER.TECH_PARTNERS:
                if String(p["hub"]) == region_id:
                    parts += 1
                    if rgn_tech.has(String(p["id"])):
                        signed += 1
            var text := "%d/%d sites yours • %s live" % [mine, ids2.size(), RGN_SITES.format_mw(live)]
            return text + (" • partner %s" % ("signed" if signed >= parts else "open") if parts > 0 else "")
        "neonheights", "neoncore", "neonfoundry":
            var info: Dictionary = call("metro_talent_info", region_id)
            return "%d/%d tech partners • %d local free agents" % [int(info["signed"]), int(info["partners"]), int(info["local"])]
        "westgate":
            return "Stock %s • %d in the league" % ["listed" if bool((player.get("stock", {}) as Dictionary).get("public", false)) else "private", rivals.size() + 1]
        "southeast":
            var out := 0
            for i in range(rgn_sites.size()):
                var u := rgn_site_uses(i)
                out += int(u["lease_out"]) + int(u["host_out"])
            return "%d hosted/rented deals • %d of your pods leased out • %s leased miners" % [rgn_deals.size(), out, _rgn_group(rgn_leased_miners)]
    return super.rgn_region_status(region_id)

func rgn_region_alerts(region_id: String) -> int:
    if RGN_REGIONS.is_hub(region_id):
        var n := 0
        for i in RGN_REGIONS.sites_in(region_id):
            for m in (rgn_sites[i] as Dictionary)["modules"]:
                if float((m as Dictionary).get("days_left", 0.0)) > 0.0:
                    n += 1
        return n
    return super.rgn_region_alerts(region_id)

# ---------------------------------------------------------------------------
# The codex: who owns what, for the map's hover card
# ---------------------------------------------------------------------------

func _rgn_card(title: String, subtitle: String, accent: Color) -> Dictionary:
    return {"title": title, "subtitle": subtitle, "accent": accent, "rows": []}

func _rgn_row(card: Dictionary, label: String, value: String, color: Color = Color("dffaff")) -> void:
    (card["rows"] as Array).append([label, value, color])

func _rgn_land_line(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    var seller := String(RGN_REGIONS.site_def(i).get("seller", "the county"))
    if not bool(site.get("claimed", false)):
        return "%s • for sale or lease" % seller
    if _rgn_land_kind(i) == "lease":
        return "%s • ground-leased to you for %s a year" % [String(site.get("landlord", seller)), _rgn_money(rgn_land_rent(i))]
    var from := String(site.get("bought_from", seller))
    return "YOU • freehold, %s%s" % [UNITS.land(rgn_site_acres(i), 0), (" (bought from %s)" % from) if from != "" else ""]

## About how many of your own miners sit in mw of your own capacity.
func _rgn_miners_in(mw: float) -> int:
    var total := maxf(0.001, float(player.get("mw", 0.0)))
    return mini(RGN_SITES.slots_for(mw), int(roundf(float(player.get("machines", 0)) * minf(1.0, mw / total))))

func _rgn_price_line(i: int, style: String = "modular") -> String:
    return "$%.3f/kWh (market x%.2f)" % [rgn_site_power_cost(i, style), _rgn_site_power(i)]

## Card data for whatever the mouse is over. ref.type is one of "site",
## "module", "site_part", "facility", "facility_module" or "building".
func rgn_codex(ref: Dictionary) -> Dictionary:
    match String(ref.get("type", "")):
        "site":
            return _rgn_codex_site(int(ref["site"]))
        "module":
            return _rgn_codex_module(int(ref["site"]), int(ref["module"]))
        "site_part":
            return _rgn_codex_part(int(ref["site"]), String(ref.get("part", "")), int(ref.get("level", 0)))
        "facility":
            return _rgn_codex_facility(int(ref["facility"]))
        "facility_module":
            return _rgn_codex_facility_pod(int(ref["facility"]), int(ref["module"]))
        "building":
            return _rgn_codex_building(ref)
    return {}

func _rgn_codex_site(i: int) -> Dictionary:
    var d: Dictionary = RGN_REGIONS.site_def(i)
    var site: Dictionary = rgn_sites[i]
    var region_name := String(RGN_REGIONS.region(String(d["region"]))["name"])
    if not bool(site.get("claimed", false)):
        var card := _rgn_card(String(d["name"]), "%s  •  LAND FOR SALE" % region_name, Color("ffcf72"))
        _rgn_row(card, "OWNER", String(d.get("seller", "")))
        _rgn_row(card, "BUY", "%s for %s, freehold" % [_rgn_money(rgn_claim_cost(i)), UNITS.land(RGN_SITE_CLAIM_ACRES, 0)], Color("64ff8c"))
        var lq := rgn_lease_quote(i)
        _rgn_row(card, "LEASE", "%s to sign + about %s a year; the owner keeps the land" % [_rgn_money(float(lq["fee"])), _rgn_money(float(lq["rent"]))], Color("8fd3ff"))
        _rgn_row(card, "POWER", "%s • uptime %+.1f%% • build x%.2f" % [_rgn_price_line(i), float(d["uptime"]) * 100.0, float(d["capex"])])
        _rgn_row(card, "SIZE", "up to %s • %s of grid included" % [RGN_SITES.format_mw(rgn_site_cap(i)), RGN_SITES.format_mw(float(site.get("grid_limit_mw", 10.0)))])
        _rgn_row(card, "NOTE", String(d["note"]), Color("b8dce5"))
        return card
    var card2 := _rgn_card(String(d["name"]), "%s  •  YOUR SITE" % region_name, Color("64ff8c"))
    _rgn_row(card2, "LAND", _rgn_land_line(i))
    _rgn_row(card2, "SITE", "operated by %s (you)" % _rgn_company())
    var u := rgn_site_uses(i)
    var parts: Array = ["%d mining for you" % int(u["self"])]
    if int(u["lease_out"]) > 0:
        parts.append("%d leased to tenants" % int(u["lease_out"]))
    if int(u["host_out"]) > 0:
        parts.append("%d hosting clients" % int(u["host_out"]))
    if int(u["building"]) > 0:
        parts.append("%d building" % int(u["building"]))
    _rgn_row(card2, "PODS", ", ".join(PackedStringArray(parts)))
    _rgn_row(card2, "MW", "%s live • grid %s • cap %s" % [RGN_SITES.format_mw(rgn_site_mw(i, false)), RGN_SITES.format_mw(float(site["grid_limit_mw"])), RGN_SITES.format_mw(rgn_site_cap(i))])
    _rgn_row(card2, "ENERGY", "you pay the grid %s" % _rgn_price_line(i))
    var money: Array = []
    if rgn_land_rent(i) > 0.0:
        money.append("ground rent %s/yr" % _rgn_money(rgn_land_rent(i)))
    if int(u["lease_out"]) > 0 or int(u["host_out"]) > 0:
        var inc := 0.0
        for m in site["modules"]:
            var module: Dictionary = m
            if float(module.get("days_left", 0.0)) > 0.0:
                continue
            if String(module.get("use", "self")) == "lease_out":
                inc += float(module["mw"]) * rgn_pod_rent_rate()
            elif String(module.get("use", "self")) == "host_out":
                inc += float(module["mw"]) * 1000.0 * 24.0 * RGN_HOST_LOAD * (RGN_HOST_RATE - rgn_site_power_cost(i, String(module["style"]))) * RGN_DAYS_PER_MONTH
        money.append("tenants pay you about %s/month" % _rgn_money(inc))
    if not money.is_empty():
        _rgn_row(card2, "MONEY", " • ".join(PackedStringArray(money)), Color("ffcf72"))
    return card2

func _rgn_codex_module(i: int, j: int) -> Dictionary:
    var site: Dictionary = rgn_sites[i]
    var modules: Array = site.get("modules", [])
    if j < 0 or j >= modules.size():
        return _rgn_codex_site(i)
    var m: Dictionary = modules[j]
    var left := float(m.get("days_left", 0.0))
    var status := "LIVE" if left <= 0.0 else "BUILDING • %d days left" % int(ceil(left))
    var card := _rgn_card(String(m["label"]).to_upper(), "%s  •  %s" % [_rgn_site_name(i), status], Color("64ff8c") if left <= 0.0 else Color("ffcf72"))
    _rgn_row(card, "LAND", _rgn_land_line(i))
    _rgn_row(card, "POD", "owned by YOU (%s) • %s • cost %s" % [_rgn_company(), RGN_SITES.format_mw(float(m["mw"])), _rgn_money(_rgn_module_cost(m))])
    var style := String(m["style"])
    if left > 0.0:
        _rgn_row(card, "USE", "under construction%s" % (" (a hall mines nothing until finished)" if style == "hall" else ""), Color("ffcf72"))
        _rgn_row(card, "MACHINES", "none yet: %s slots when it goes live" % _rgn_group(RGN_SITES.slots_for(float(m["mw"]))))
        return card
    var tenant := String(m.get("tenant", ""))
    match String(m.get("use", "self")):
        "lease_out":
            _rgn_row(card, "USE", "leased to %s for %s/month" % [tenant, _rgn_money(rgn_pod_rent_rate() * float(m["mw"]))], Color("ffcf72"))
            _rgn_row(card, "MACHINES", "%s's own miners" % tenant)
            _rgn_row(card, "ENERGY", "the tenant pays its own power (%s)" % _rgn_price_line(i, style))
        "host_out":
            _rgn_row(card, "USE", "hosting %s's miners for $%.3f/kWh all-in" % [tenant, float(m.get("rate", RGN_HOST_RATE))], Color("ffcf72"))
            _rgn_row(card, "MACHINES", "%s owns them; your crew runs them" % tenant)
            _rgn_row(card, "ENERGY", "you pay the grid %s; the client pays you" % _rgn_price_line(i, style))
        _:
            _rgn_row(card, "USE", "mining for you", Color("64ff8c"))
            var leased := ""
            if rgn_leased_miners > 0:
                leased = " (part of a fleet with %s leased from %s)" % [_rgn_group(rgn_leased_miners), RGN_MINER_LESSOR]
            _rgn_row(card, "MACHINES", "about %s of your miners%s" % [_rgn_group(_rgn_miners_in(float(m["mw"]))), leased])
            _rgn_row(card, "ENERGY", "you pay the grid %s" % _rgn_price_line(i, style))
    return card

func _rgn_codex_part(i: int, part: String, level: int) -> Dictionary:
    var site: Dictionary = rgn_sites[i]
    var title := "SITE OFFICE"
    match part:
        "substation":
            title = "SUBSTATION"
        "laydown":
            title = "LAYDOWN YARD"
    var card := _rgn_card(title, _rgn_site_name(i), Color("8fd3ff"))
    _rgn_row(card, "LAND", _rgn_land_line(i))
    _rgn_row(card, "OWNER", "YOU (%s)" % _rgn_company())
    if part == "substation":
        var names: Array = ["12 kV service", "69 kV", "138 kV", "345 kV", "345 kV double bank", "765 kV yard"]
        _rgn_row(card, "GRID", "%s • limit %s" % [String(names[clampi(level, 0, names.size() - 1)]), RGN_SITES.format_mw(float(site["grid_limit_mw"]))])
        _rgn_row(card, "UPGRADE", "order the next step at the Supply Port transformer yard")
    elif part == "laydown":
        _rgn_row(card, "HOLDS", "cable drums, pipe and kit for the next modules")
    else:
        _rgn_row(card, "STAFF", "your site crew and security")
    return card

func _rgn_codex_facility(fi: int) -> Dictionary:
    var f: Dictionary = RGN_CORNER.FACILITIES[fi]
    var card := _rgn_card(String(f["name"]), "THIRD-PARTY FACILITY  •  %s" % String(f["operator"]), Color("ff7ab8"))
    _rgn_row(card, "LAND", "%s • %s" % [String(f["land_owner"]), String(f["land_terms"])])
    _rgn_row(card, "SITE", "operated by %s" % String(f["operator"]))
    var counts := {"rent": 0, "hosted": 0, "self": 0, "open": 0, "yours": 0}
    var pods: Array = f["pods"]
    for j in range(pods.size()):
        var pod := rgn_facility_pod(fi, j)
        if bool(pod["yours"]):
            counts["yours"] = int(counts["yours"]) + 1
        elif bool(pod["open"]):
            counts["open"] = int(counts["open"]) + 1
        else:
            counts[String(pod["deal"])] = int(counts.get(String(pod["deal"]), 0)) + 1
    var parts: Array = []
    var words := {"rent": "rented to tenants", "hosted": "hosting clients", "self": "mined by the owner", "yours": "YOURS", "open": "open"}
    for key in ["rent", "hosted", "self", "yours", "open"]:
        if int(counts[key]) > 0:
            parts.append("%d %s" % [int(counts[key]), String(words[key])])
    _rgn_row(card, "PODS", "%d pods: %s" % [pods.size(), ", ".join(PackedStringArray(parts))])
    if float(f["rent"]) > 0.0:
        _rgn_row(card, "RENT", "%s per MW a month + power at market x%.2f" % [_rgn_money(float(f["rent"])), float(f["power"])], Color("ffcf72"))
    if float(f["rate"]) > 0.0:
        _rgn_row(card, "HOSTING", "$%.3f/kWh all-in, power included" % float(f["rate"]), Color("ffcf72"))
    _rgn_row(card, "OFFER", String(f["pitch"]), Color("b8dce5"))
    return card

func _rgn_codex_facility_pod(fi: int, j: int) -> Dictionary:
    var f: Dictionary = RGN_CORNER.FACILITIES[fi]
    var pod := rgn_facility_pod(fi, j)
    var card := _rgn_card(String(pod["label"]).to_upper(), "%s  •  %s" % [String(f["name"]), RGN_SITES.format_mw(float(pod["mw"]))], Color("ff7ab8"))
    _rgn_row(card, "LAND", "%s • %s" % [String(f["land_owner"]), String(f["land_terms"])])
    _rgn_row(card, "POD", "owned by %s" % String(f["operator"]))
    var client := String(pod["client"])
    var mw := float(pod["mw"])
    var power_text := "$%.3f/kWh (market x%.2f)" % [_rgn_market_power() * float(f["power"]), float(f["power"])]
    if bool(pod["yours"]):
        if String(pod["deal"]) == "vacant_host":
            _rgn_row(card, "DEAL", "hosting YOUR miners for $%.3f/kWh all-in" % float(pod["price"]), Color("64ff8c"))
            _rgn_row(card, "MACHINES", "about %s of your miners, run by %s" % [_rgn_group(_rgn_miners_in(mw)), String(f["operator"])])
            _rgn_row(card, "ENERGY", "%s pays the grid; you pay the all-in rate" % String(f["operator"]))
        else:
            _rgn_row(card, "DEAL", "rented by YOU for %s/month" % _rgn_money(float(pod["price"]) * mw), Color("64ff8c"))
            _rgn_row(card, "MACHINES", "about %s of your miners" % _rgn_group(_rgn_miners_in(mw)))
            _rgn_row(card, "ENERGY", "you pay power at %s" % power_text)
        return card
    match String(pod["deal"]):
        "rent":
            _rgn_row(card, "DEAL", "rented by %s for %s/MW a month" % [client, _rgn_money(float(pod["price"]))])
            _rgn_row(card, "MACHINES", "%s's own miners" % client)
            _rgn_row(card, "ENERGY", "the tenant pays its own power at %s" % power_text)
        "hosted":
            _rgn_row(card, "DEAL", "hosting %s for $%.3f/kWh all-in" % [client, float(pod["price"])])
            _rgn_row(card, "MACHINES", "owned by %s, run by %s" % [client, String(f["operator"])])
            _rgn_row(card, "ENERGY", "%s pays the grid; the client pays the all-in rate" % String(f["operator"]))
        "self":
            _rgn_row(card, "DEAL", "%s mines here for itself" % client)
            _rgn_row(card, "MACHINES", "%s's own miners" % client)
            _rgn_row(card, "ENERGY", "%s pays its own power" % client)
        "vacant_rent":
            _rgn_row(card, "DEAL", "FOR RENT: %s/MW a month (%s/month)" % [_rgn_money(float(pod["price"])), _rgn_money(float(pod["price"]) * mw)], Color("ffcf72"))
            _rgn_row(card, "MACHINES", "empty: bring your own miners")
            _rgn_row(card, "ENERGY", "the renter pays power at %s" % power_text)
            _rgn_row(card, "HOW", "walk onto the site and press E to rent it", Color("b8dce5"))
        "vacant_host":
            _rgn_row(card, "DEAL", "OPEN FOR HOSTING: $%.3f/kWh all-in" % float(pod["price"]), Color("ffcf72"))
            _rgn_row(card, "MACHINES", "empty: %s miners would fit" % _rgn_group(RGN_SITES.slots_for(mw)))
            _rgn_row(card, "ENERGY", "%s pays the grid; you pay one all-in rate" % String(f["operator"]))
            _rgn_row(card, "HOW", "walk onto the site and press E to host here", Color("b8dce5"))
    return card

func _rgn_codex_building(ref: Dictionary) -> Dictionary:
    var kind := String(ref.get("kind", ""))
    var name_text := String(ref.get("name", "BUILDING"))
    if kind == "tech":
        var p := rgn_tech_info(int(ref.get("tech_idx", -1)))
        var card := _rgn_card(String(p.get("name", name_text)).to_upper(), "TECH PARTNER  •  %s" % String(p.get("sector", "")), Color(p.get("accent", Color("b48cff"))))
        _rgn_row(card, "STATUS", "SIGNED with you" if bool(p.get("signed", false)) else "available for %s" % _rgn_money(float(p.get("price", 0.0))),
            Color("64ff8c") if bool(p.get("signed", false)) else Color("ffcf72"))
        _rgn_row(card, "PERK", String(p.get("boost", "")))
        _rgn_row(card, "HOW", "walk up and press E to sign", Color("b8dce5"))
        return card
    if kind == "partner" and has_method("rgn_partner_info"):
        var info: Dictionary = rgn_partner_info(int(ref.get("partner_idx", -1)))
        var card2 := _rgn_card(String(info.get("name", name_text)).to_upper(), "PARTNER  •  %s" % String(info.get("sector", "")), Color("8fd3ff"))
        _rgn_row(card2, "STATUS", "SIGNED with you" if bool(info.get("signed", false)) else "available for %s" % _rgn_money(float(info.get("price", 0.0))),
            Color("64ff8c") if bool(info.get("signed", false)) else Color("ffcf72"))
        _rgn_row(card2, "PERK", String(info.get("boost", "")))
        return card2
    var role: Array = RGN_BUILDING_ROLES.get(kind, ["", ""])
    var card3 := _rgn_card(name_text, "BUILDING", Color(ref.get("accent", Color("8fd3ff"))))
    if String(role[0]) != "":
        _rgn_row(card3, "RUN BY", String(role[0]))
    if String(role[1]) != "":
        _rgn_row(card3, "FOR", String(role[1]))
    _rgn_row(card3, "HOW", "walk up and press E", Color("b8dce5"))
    return card3

## Plain-text register of every site and deal (the title registry).
func rgn_registry_text() -> String:
    var lines: Array = []
    for i in range(rgn_sites.size()):
        var site: Dictionary = rgn_sites[i]
        if not bool(site.get("claimed", false)):
            continue
        var u := rgn_site_uses(i)
        lines.append("%s — land: %s • pods: %d yours, %d leased out, %d hosting, %d building" % [_rgn_site_name(i), _rgn_land_line(i),
            int(u["self"]), int(u["lease_out"]), int(u["host_out"]), int(u["building"])])
    for d in rgn_deals:
        var deal: Dictionary = d
        var f: Dictionary = RGN_CORNER.FACILITIES[RGN_CORNER.facility_index(String(deal["facility"]))]
        lines.append("%s — %s of %s: land %s, pod %s, machines YOURS" % [String(f["name"]), RGN_SITES.format_mw(float(deal["mw"])),
            "hosting" if String(deal["kind"]) == "hosted" else "rented pod", String(f["land_owner"]), String(f["operator"])])
    if rgn_leased_miners > 0:
        lines.append("Leased miners — %s owned by %s" % [_rgn_group(rgn_leased_miners), RGN_MINER_LESSOR])
    if lines.is_empty():
        return "No titles in your name yet. Buy or lease land on the Frontier or here in Sage Flats."
    return "\n".join(PackedStringArray(lines))
