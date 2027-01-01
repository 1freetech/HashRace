extends "res://scripts/world_v164.gd"

# Hash Race v0.193: five-region world, 1 MW - 10 GW sites, and a calendar
# clock that can run until the last satoshi (2140) or any number of years.
#
# - Calendar: the campaign opens 1 Jan 2027 at block ~981,984. Halvings and
#   the block subsidy come from block height (144 blocks/day, 210,000 blocks
#   per halving), so the subsidy reaches zero around 2140. As the subsidy
#   shrinks, a fee floor rises (transition era, then fee era).
# - Turns: Day / Week / Month / Quarter / Year / Custom (world_time_scale.gd),
#   plus NEXT EVENT mode. Every turn stops early at a halving, a module going
#   live, a delivery, a permit decision or a contract expiry.
# - Regions: HQ City is this world. Walk to a glowing gate at the middle of a
#   map edge, or press G for the world map, to travel to Partner Ridge (N),
#   the Frontier (W), the Supply Port (E) or Grid & Government (S).
# - Sites: four Frontier sites (wind, hydro, oil-field gas, snow). Each grows
#   one module per purchase up to 10 GW; modular containers or big halls.

const RGN_REVISION := 1
const RGN_REGIONS = preload("res://scripts/region_catalog.gd")
const RGN_SITES = preload("res://scripts/site_modules.gd")
const RGN_MAP_WIDGET = preload("res://scripts/region_world_map.gd")
const RGN_CAMERA_BAR = preload("res://scripts/camera_bar.gd")
const RGN_REGION_SCENE := "res://scenes/region.tscn"

const RGN_START_YEAR := 2027
const RGN_START_HEIGHT := 981984
const RGN_BLOCKS_PER_DAY := 144.0
const RGN_HALVING_INTERVAL := 210000
const RGN_GENESIS_SUBSIDY_SATS := 5000000000
const RGN_MAX_EVENT_SKIP_DAYS := 3652.5
const RGN_MONTHS: Array = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

## Demand response pays per MW of curtailable load per day enrolled, and
## costs a slice of mining revenue for the hours you switch off.
const RGN_DR_RATE_PER_MW_DAY := 55.0
const RGN_DR_REVENUE_SHARE := 0.03
const RGN_SITE_CLAIM_ACRES := 20.0
const RGN_PERMIT_COST := 250000.0
const RGN_PERMIT_DAYS := 90.0
const RGN_USED_DISCOUNT := 0.35
const RGN_USED_LEAD_DAYS := 30.0
const RGN_USED_DOA := 0.05
const RGN_SCRAP_SHARE := 0.10
const RGN_COMMUNITY_FUND := 150000.0

var rgn_sites: Array = []
var rgn_orders: Array = []
var rgn_dr_enrolled: bool = false
var rgn_fixed_price: float = 0.0
var rgn_fixed_until_day: float = -1.0
var rgn_event_mode: bool = false
var rgn_last_message: String = ""
var rgn_news: Array = []
var rgn_gate_cooldown: float = 2.0
var rgn_start_unix: int = 0

var rgn_layer: CanvasLayer
var rgn_calendar_label: Label
var rgn_event_button: Button
var rgn_minimap: Control
var rgn_world_map: Control

func _ready() -> void:
    rgn_start_unix = int(Time.get_unix_time_from_datetime_dict({"year": RGN_START_YEAR, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}))
    _rgn_init_sites()
    super._ready()
    _rgn_sync_chain()
    _rgn_install_ui()
    _recalculate_campaign_turns()
    _refresh_ui()
    set_meta("hashrace_rgn_revision", RGN_REVISION)

# ---------------------------------------------------------------------------
# Calendar and block clock
# ---------------------------------------------------------------------------

func rgn_date_dict(day_offset: float) -> Dictionary:
    return Time.get_datetime_dict_from_unix_time(rgn_start_unix + int(floor(maxf(0.0, day_offset))) * 86400)

func rgn_date_text(day_offset: float) -> String:
    var d := rgn_date_dict(day_offset)
    return "%d %s %d" % [int(d["day"]), String(RGN_MONTHS[int(d["month"]) - 1]), int(d["year"])]

func rgn_current_year() -> int:
    return int(rgn_date_dict(elapsed_campaign_days)["year"])

func rgn_block_height(day_offset: float = -1.0) -> int:
    var d := elapsed_campaign_days if day_offset < 0.0 else day_offset
    return RGN_START_HEIGHT + int(floor(d * RGN_BLOCKS_PER_DAY))

@warning_ignore("integer_division")
func rgn_subsidy_sats(height: int) -> int:
    var epoch: int = height / RGN_HALVING_INTERVAL
    if epoch >= 63:
        return 0
    return RGN_GENESIS_SUBSIDY_SATS >> epoch

@warning_ignore("integer_division")
func rgn_halving_number(height: int) -> int:
    return height / RGN_HALVING_INTERVAL

## Campaign day of the next halving, or -1 once the subsidy is gone.
@warning_ignore("integer_division")
func rgn_next_halving_day() -> float:
    var h := rgn_block_height()
    if rgn_subsidy_sats(h) <= 0:
        return -1.0
    var next_h: int = (h / RGN_HALVING_INTERVAL + 1) * RGN_HALVING_INTERVAL
    return float(next_h - RGN_START_HEIGHT) / RGN_BLOCKS_PER_DAY

func _rgn_sync_chain() -> void:
    block_subsidy_btc = float(rgn_subsidy_sats(rgn_block_height())) / SATS_PER_BTC
    var nh := rgn_next_halving_day()
    next_halving_day = nh if nh >= 0.0 else 1.0e15

func rgn_era_name() -> String:
    var sub := block_subsidy_btc
    var fees := maxf(0.0001, average_fees_btc)
    if sub <= 0.0:
        return "FEE ERA - NO SUBSIDY LEFT"
    if sub < fees:
        return "FEE ERA"
    if sub < fees * 4.0:
        return "TRANSITION ERA"
    return "HALVING ERA"

## As the subsidy shrinks, transaction fees must carry miner revenue.
func rgn_fee_floor() -> float:
    return clampf(0.04 + (3.125 - block_subsidy_btc) * 0.15, 0.04, 0.60)

func _advance_market_scaled(days: float, halving_happened: bool) -> String:
    var note: String = super._advance_market_scaled(days, halving_happened)
    _rgn_sync_chain()
    var fee_floor := rgn_fee_floor()
    if average_fees_btc < fee_floor:
        average_fees_btc = fee_floor
    if halving_happened:
        note += " HALVING: block subsidy now %s BTC (halving #%d)." % [_rgn_btc_text(block_subsidy_btc), rgn_halving_number(rgn_block_height())]
    return note

func _rgn_btc_text(value: float) -> String:
    if value <= 0.0:
        return "0"
    if value >= 0.01:
        return "%.4f" % value
    return "%.8f" % value

# ---------------------------------------------------------------------------
# Turns: early stops and NEXT EVENT mode
# ---------------------------------------------------------------------------

func turn_length_name() -> String:
    if rgn_event_mode:
        return "NEXT EVENT"
    return super.turn_length_name()

func turn_length_days() -> float:
    var base: float = super.turn_length_days()
    if rgn_event_mode:
        base = RGN_MAX_EVENT_SKIP_DAYS
    var nxt := _rgn_days_to_next_event()
    if nxt > 0.0 and nxt < base:
        return maxf(0.05, nxt)
    return base

## Turns-remaining estimate uses the chosen length, not early event stops.
func _recalculate_campaign_turns() -> void:
    var base: float = RGN_MAX_EVENT_SKIP_DAYS if rgn_event_mode else super.turn_length_days()
    var remaining := maxf(0.0, float(campaign_years) * DAYS_PER_YEAR - elapsed_campaign_days)
    campaign_turns = (turn - 1) + int(ceil(remaining / maxf(0.05, base)))

func _rgn_events() -> Array:
    var out: Array = []
    var nh := rgn_next_halving_day()
    if nh >= 0.0:
        out.append({"in": nh - elapsed_campaign_days + 0.01, "label": "Bitcoin halving on %s" % rgn_date_text(nh + 0.01)})
    for i in range(rgn_sites.size()):
        var site: Dictionary = rgn_sites[i]
        for m in site.get("modules", []):
            var module: Dictionary = m
            if float(module.get("days_left", 0.0)) > 0.0:
                out.append({"in": float(module["days_left"]), "label": "%s goes live at %s" % [String(module["label"]), _rgn_site_name(i)]})
    for o in rgn_orders:
        var order: Dictionary = o
        out.append({"in": float(order.get("days_left", 0.0)), "label": String(order.get("label", "Delivery"))})
    if rgn_fixed_until_day > 0.0:
        out.append({"in": rgn_fixed_until_day - elapsed_campaign_days, "label": "Fixed power contract expires"})
    return out

func _rgn_days_to_next_event() -> float:
    var best := -1.0
    for e in _rgn_events():
        var d := float((e as Dictionary)["in"])
        if d > 0.0 and (best < 0.0 or d < best):
            best = d
    return best

func rgn_next_event_label() -> String:
    var best := -1.0
    var label := ""
    for e in _rgn_events():
        var entry: Dictionary = e
        var d := float(entry["in"])
        if d > 0.0 and (best < 0.0 or d < best):
            best = d
            label = String(entry["label"])
    if best < 0.0:
        return ""
    return "%s (in %d days)" % [label, int(ceil(best))]

func rgn_toggle_event_mode() -> void:
    if live_quarter_confirmation_pending:
        _cancel_live_quarter_confirmation()
    rgn_event_mode = not rgn_event_mode
    _recalculate_campaign_turns()
    _refresh_turn_scale_button()
    _refresh_ui()
    _feedback("NEXT EVENT mode %s. %s" % ["ON: each turn runs until the next event (max 10 years)" if rgn_event_mode else "OFF: back to %s turns" % super.turn_length_name(), rgn_next_event_label()])

func _set_turn_length(idx: int) -> void:
    rgn_event_mode = false
    super._set_turn_length(idx)

func _end_quarter() -> void:
    var before := elapsed_campaign_days
    var was_pending: bool = live_quarter_confirmation_pending
    super._end_quarter()
    var advanced := elapsed_campaign_days - before
    if advanced > 0.0:
        var notes := _rgn_advance(advanced)
        _rgn_sync_chain()
        var extra := "\n%s • block %s • subsidy %s BTC • %s." % [rgn_date_text(elapsed_campaign_days), _rgn_group(rgn_block_height()), _rgn_btc_text(block_subsidy_btc), rgn_era_name()]
        if not notes.is_empty():
            extra += "\n" + " • ".join(PackedStringArray(notes))
        if is_instance_valid(dialog_text):
            dialog_text.text += extra
        _refresh_ui()
        queue_redraw()
    elif live_quarter_confirmation_pending and not was_pending:
        var stop := rgn_next_event_label()
        var clipped := _rgn_days_to_next_event()
        if stop != "" and clipped > 0.0 and clipped <= turn_length_days() + 0.01:
            _rgn_toast("This turn stops early: %s" % stop)

## Move builds, orders and contracts forward. Returns news lines.
func _rgn_advance(days: float) -> Array:
    var notes: Array = []
    for i in range(rgn_sites.size()):
        var site: Dictionary = rgn_sites[i]
        var modules: Array = site.get("modules", [])
        for j in range(modules.size()):
            var module: Dictionary = modules[j]
            var left := float(module.get("days_left", 0.0))
            if left <= 0.0:
                continue
            left -= days
            if left <= 0.001:
                module["days_left"] = 0.0
                _rgn_energize(module)
                notes.append("%s ONLINE at %s (+%s)" % [String(module["label"]).to_upper(), _rgn_site_name(i), RGN_SITES.format_mw(float(module["mw"]))])
            else:
                module["days_left"] = left
            modules[j] = module
        site["modules"] = modules
        rgn_sites[i] = site
    var remaining: Array = []
    for o in rgn_orders:
        var order: Dictionary = o
        order["days_left"] = float(order.get("days_left", 0.0)) - days
        if float(order["days_left"]) <= 0.001:
            notes.append(_rgn_complete_order(order))
        else:
            remaining.append(order)
    rgn_orders = remaining
    if rgn_fixed_until_day > 0.0 and elapsed_campaign_days >= rgn_fixed_until_day - 0.001:
        rgn_fixed_price = 0.0
        rgn_fixed_until_day = -1.0
        notes.append("Fixed power contract expired: back on market power")
    for n in notes:
        _rgn_news(String(n))
    return notes

func _rgn_energize(module: Dictionary) -> void:
    var mw := float(module["mw"])
    player["mw"] = float(player.get("mw", 0.0)) + mw
    player["machine_capacity"] = int(player.get("machine_capacity", 0)) + RGN_SITES.slots_for(mw)

func _rgn_complete_order(order: Dictionary) -> String:
    match String(order.get("kind", "")):
        "grid":
            var i := int(order["site_idx"])
            var site: Dictionary = rgn_sites[i]
            site["grid_limit_mw"] = float(order["limit_mw"])
            rgn_sites[i] = site
            return "%s energized at %s: grid limit %s" % [String(order["name"]), _rgn_site_name(i), RGN_SITES.format_mw(float(order["limit_mw"]))]
        "used_miners":
            var n := int(order["count"])
            var dead := int(floor(float(n) * RGN_USED_DOA))
            player["machines"] = int(player["machines"]) + n - dead
            return "Used miner lot delivered: %d working, %d dead on arrival" % [n - dead, dead]
        "permit":
            var i2 := int(order["site_idx"])
            var site2: Dictionary = rgn_sites[i2]
            var chance := clampf(0.45 + _rating("reputation") / 100.0 * 0.5, 0.35, 0.95)
            if randf() < chance:
                site2["permit"] = "approved"
                rgn_sites[i2] = site2
                return "Large-load permit APPROVED for %s" % _rgn_site_name(i2)
            site2["permit"] = "denied"
            rgn_sites[i2] = site2
            player["cash"] = float(player["cash"]) + RGN_PERMIT_COST * 0.5
            return "Large-load permit DENIED for %s (half the fee refunded; reputation helps next time)" % _rgn_site_name(i2)
    return String(order.get("label", "Order complete"))

# ---------------------------------------------------------------------------
# Economy hooks: site power markets, contracts and demand response
# ---------------------------------------------------------------------------

func rgn_energized_site_mw() -> float:
    var total := 0.0
    for i in range(rgn_sites.size()):
        total += rgn_site_mw(i, false)
    return total

## True when a finished module's MW is the company's own to mine with (not
## leased out or hosting someone else's machines).
func _rgn_module_mining(module: Dictionary) -> bool:
    return float(module.get("days_left", 0.0)) <= 0.0 and String(module.get("use", "self")) == "self"

## Power price multiplier of a site (the ownership layer adds partner perks).
func _rgn_site_power(i: int) -> float:
    return float(RGN_REGIONS.site_def(i)["power"])

## Extra capacity from deals: [MW, MW x price multiplier]. The ownership
## layer (world_v195.gd) adds rented pods and hosted machines here.
func _rgn_deal_power_terms(_base: float) -> Array:
    return [0.0, 0.0]

## Weighted power-price multiplier across HQ-city MW, every site the company
## mines on, and capacity it rents or is hosted in. base = $/kWh before it.
func _rgn_power_blend(base: float = 0.0) -> float:
    var total := maxf(0.001, float(player.get("mw", 0.0)))
    var site_total := 0.0
    var weighted := 0.0
    for i in range(rgn_sites.size()):
        var power := _rgn_site_power(i)
        for m in (rgn_sites[i] as Dictionary).get("modules", []):
            var module: Dictionary = m
            if not _rgn_module_mining(module):
                continue
            var mw := float(module["mw"])
            site_total += mw
            weighted += mw * power * float(RGN_SITES.STYLE_POWER_FACTOR[String(module["style"])])
    var deals := _rgn_deal_power_terms(base)
    site_total += float(deals[0])
    weighted += float(deals[1])
    var center := maxf(0.0, total - site_total)
    return clampf((center + weighted) / maxf(0.001, center + site_total), 0.3, 1.5)

## $/kWh before site markets: the market (or fixed contract) price.
func _rgn_market_power() -> float:
    var base: float = super._effective_power_cost()
    if rgn_fixed_price > 0.0:
        base = rgn_fixed_price
    return maxf(0.012, base)

func _effective_power_cost() -> float:
    var base := _rgn_market_power()
    return maxf(0.012, base * _rgn_power_blend(base))

func _uptime() -> float:
    var base: float = super._uptime()
    var total := maxf(0.001, float(player.get("mw", 0.0)))
    var adj := 0.0
    for i in range(rgn_sites.size()):
        var d: Dictionary = RGN_REGIONS.site_def(i)
        for m in (rgn_sites[i] as Dictionary).get("modules", []):
            var module: Dictionary = m
            if not _rgn_module_mining(module):
                continue
            var share := float(module["mw"]) / total
            adj += share * (float(d["uptime"]) + float(RGN_SITES.STYLE_UPTIME[String(module["style"])]))
    return clampf(base + adj, 0.5, 0.999)

func _scaled_financial_preview(days: float) -> Dictionary:
    var p: Dictionary = super._scaled_financial_preview(days)
    if rgn_dr_enrolled:
        var load_mw := _machine_load_kw() / 1000.0
        var credit := load_mw * days * RGN_DR_RATE_PER_MW_DAY
        var curtail := float(p.get("mining_revenue", 0.0)) * RGN_DR_REVENUE_SHARE
        p["dr_credit"] = credit - curtail
        p["profit"] = float(p["profit"]) + credit - curtail
    return p

func _feedback(message: String) -> void:
    rgn_last_message = message
    super._feedback(message)

func _open_message(title_text: String, body_text: String) -> void:
    rgn_last_message = body_text
    super._open_message(title_text, body_text)

func _rgn_toast(message: String) -> void:
    rgn_last_message = message
    if has_method("_show_toast") and is_inside_tree():
        call("_show_toast", message)

func _rgn_news(line: String) -> void:
    rgn_news.push_front("%s  %s" % [rgn_date_text(elapsed_campaign_days), line])
    while rgn_news.size() > 40:
        rgn_news.pop_back()

func _rgn_expansion_mult() -> float:
    return _expansion_cost_multiplier() if has_method("_expansion_cost_multiplier") else 1.0

func _rgn_group(value: int) -> String:
    var s := str(absi(value))
    var out := ""
    while s.length() > 3:
        out = "," + s.substr(s.length() - 3) + out
        s = s.substr(0, s.length() - 3)
    return ("-" if value < 0 else "") + s + out

func _rgn_money(value: float) -> String:
    if absf(value) >= 1.0e9:
        return "$%.2fB" % (value / 1.0e9)
    if absf(value) >= 1.0e6:
        return "$%.2fM" % (value / 1.0e6)
    return "$" + _rgn_group(int(round(value)))

# ---------------------------------------------------------------------------
# Frontier sites
# ---------------------------------------------------------------------------

func _rgn_init_sites() -> void:
    rgn_sites.clear()
    for i in range(RGN_REGIONS.site_count()):
        rgn_sites.append(_rgn_blank_site(i))

## An unclaimed site: grid service included with the land, no modules.
func _rgn_blank_site(i: int) -> Dictionary:
    var d: Dictionary = RGN_REGIONS.site_def(i)
    return {"claimed": false, "grid_limit_mw": float(d.get("grid_mw", RGN_SITES.STARTING_GRID_LIMIT_MW)), "modules": [], "permit": "none"}

func _rgn_site_name(i: int) -> String:
    return String(RGN_REGIONS.site_def(clampi(i, 0, RGN_REGIONS.site_count() - 1))["name"])

## Price of the starting claim at site i (land market x the parcel's
## multiplier, after partner discounts).
func rgn_claim_cost(i: int) -> float:
    var discount := clampf(float(player.get("land_discount", 0.0)), 0.0, 0.35)
    var mult := float(RGN_REGIONS.site_def(i).get("land_mult", 1.0))
    return (land_price_per_acre * mult * RGN_SITE_CLAIM_ACRES * (1.0 - discount) + 15000.0) * _rgn_expansion_mult()

func rgn_site(i: int) -> Dictionary:
    return rgn_sites[i]

## Total MW of a site's modules; include_building counts unfinished modules.
func rgn_site_mw(i: int, include_building: bool = true) -> float:
    var total := 0.0
    for m in (rgn_sites[i] as Dictionary).get("modules", []):
        var module: Dictionary = m
        if include_building or float(module.get("days_left", 0.0)) <= 0.0:
            total += float(module["mw"])
    return total

func rgn_site_options(i: int) -> Array:
    return RGN_SITES.options_for(rgn_site_mw(i, true))

func rgn_claim_site(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    if bool(site["claimed"]):
        return "%s is already your site." % _rgn_site_name(i)
    var cost := rgn_claim_cost(i)
    if float(player["cash"]) < cost:
        return "Need %s to claim a %s site at %s." % [_rgn_money(cost), UNITS.land(RGN_SITE_CLAIM_ACRES, 0), _rgn_site_name(i)]
    player["cash"] = float(player["cash"]) - cost
    player["acres"] = float(player.get("acres", 0.0)) + RGN_SITE_CLAIM_ACRES
    site["claimed"] = true
    site["land"] = "own"
    site["acres"] = RGN_SITE_CLAIM_ACRES
    site["bought_from"] = String(RGN_REGIONS.site_def(i).get("seller", ""))
    rgn_sites[i] = site
    _rgn_news("Claimed %s for %s" % [_rgn_site_name(i), _rgn_money(cost)])
    _refresh_ui()
    return "SITE CLAIMED: %s, %s for %s. First %s of grid service is included." % [_rgn_site_name(i), UNITS.land(RGN_SITE_CLAIM_ACRES, 0), _rgn_money(cost), RGN_SITES.format_mw(RGN_SITES.STARTING_GRID_LIMIT_MW)]

func rgn_module_quote(i: int, tier: int, style: String) -> Dictionary:
    var o: Dictionary = RGN_SITES.option(tier, style)
    var biome: Dictionary = RGN_REGIONS.site_def(i)
    var mw := float(o["mw"])
    var acres := RGN_SITES.acres_for(mw, style)
    var discount := clampf(float(player.get("land_discount", 0.0)), 0.0, 0.35)
    var build := mw * float(o["cost_per_mw"]) * float(biome["capex"]) * _rgn_expansion_mult()
    var land := acres * land_price_per_acre * float(biome.get("land_mult", 1.0)) * (1.0 - discount)
    # On ground-leased land the extra acres are added to the lease (rent),
    # not bought.
    if String((rgn_sites[i] as Dictionary).get("land", "own")) == "lease":
        land = 0.0
    var days := float(o["days"]) * (1.2 if String(biome["id"]) == "arctic" else 1.0)
    return {"mw": mw, "acres": acres, "cost": build + land, "days": days, "label": String(o["label"])}

## Most MW site i can hold (10 GW on the Frontier; parcels are smaller).
func rgn_site_cap(i: int) -> float:
    return minf(RGN_SITES.SITE_CAP_MW, float(RGN_REGIONS.site_def(i).get("cap_mw", RGN_SITES.SITE_CAP_MW)))

func rgn_build_module(i: int, tier: int, style: String) -> String:
    var site: Dictionary = rgn_sites[i]
    if not bool(site["claimed"]):
        return "Claim %s first." % _rgn_site_name(i)
    var site_mw := rgn_site_mw(i, true)
    if tier > RGN_SITES.highest_tier(site_mw):
        return "That size unlocks at %s on this site." % RGN_SITES.format_mw(float(RGN_SITES.TIERS[tier]["unlock_mw"]))
    var q := rgn_module_quote(i, tier, style)
    var mw := float(q["mw"])
    var cap := rgn_site_cap(i)
    if site_mw + mw > cap + 0.001:
        return "Site cap is %s. %s left at %s." % [RGN_SITES.format_mw(cap), RGN_SITES.format_mw(maxf(0.0, cap - site_mw)), _rgn_site_name(i)]
    if site_mw + mw > float(site["grid_limit_mw"]) + 0.001:
        return "Grid limit %s reached. Order a substation upgrade at the Supply Port transformer yard." % RGN_SITES.format_mw(float(site["grid_limit_mw"]))
    if mw >= RGN_SITES.PERMIT_THRESHOLD_MW and String(site.get("permit", "none")) != "approved":
        return "A %s module needs a large-load permit. Apply at the Permits Office (Grid & Government)." % RGN_SITES.format_mw(mw)
    var cost := float(q["cost"])
    if float(player["cash"]) < cost:
        return "Need %s for a %s (have %s)." % [_rgn_money(cost), String(q["label"]), _rgn_money(float(player["cash"]))]
    player["cash"] = float(player["cash"]) - cost
    player["acres"] = float(player.get("acres", 0.0)) + float(q["acres"])
    var modules: Array = site["modules"]
    modules.append({"style": style, "tier": tier, "mw": mw, "label": String(q["label"]), "days_left": float(q["days"]), "cost": cost, "use": "self"})
    site["modules"] = modules
    site["acres"] = float(site.get("acres", RGN_SITE_CLAIM_ACRES)) + float(q["acres"])
    rgn_sites[i] = site
    _rgn_news("Started %s at %s" % [String(q["label"]), _rgn_site_name(i)])
    _refresh_ui()
    return "BUILD STARTED: %s at %s for %s. Goes live in %d days%s." % [String(q["label"]), _rgn_site_name(i), _rgn_money(cost), int(ceil(float(q["days"]))), "" if style == "modular" else " (a hall mines nothing until finished)"]

## Demolish the smallest finished modular unit for salvage (frees MW and land).
func rgn_demolish_module(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    var modules: Array = site["modules"]
    var pick := -1
    for j in range(modules.size()):
        var m: Dictionary = modules[j]
        if String(m["style"]) == "modular" and _rgn_module_mining(m):
            if pick < 0 or float(m["mw"]) < float((modules[pick] as Dictionary)["mw"]):
                pick = j
    if pick < 0:
        return "No finished modular unit of your own to demolish here (halls stay put; recall leased pods first)."
    var module: Dictionary = modules[pick]
    var mw := float(module["mw"])
    var slots := RGN_SITES.slots_for(mw)
    if int(player["machines"]) > ModularMiningHall.machine_slots(player) - slots:
        return "Move or scrap miners first: demolishing frees %d machine slots you are using." % slots
    if _machine_load_kw() > (float(player["mw"]) - mw) * 1000.0:
        return "Your fleet needs that power. Scrap miners or add MW before demolishing."
    modules.remove_at(pick)
    site["modules"] = modules
    rgn_sites[i] = site
    player["mw"] = maxf(0.0, float(player["mw"]) - mw)
    player["machine_capacity"] = maxi(0, int(player.get("machine_capacity", 0)) - slots)
    player["acres"] = maxf(0.0, float(player.get("acres", 0.0)) - RGN_SITES.acres_for(mw, "modular"))
    site["acres"] = maxf(RGN_SITE_CLAIM_ACRES, float(site.get("acres", RGN_SITE_CLAIM_ACRES)) - RGN_SITES.acres_for(mw, "modular"))
    rgn_sites[i] = site
    var salvage := float(module.get("cost", 0.0)) * RGN_SITES.SALVAGE_SHARE
    player["cash"] = float(player["cash"]) + salvage
    _refresh_ui()
    return "Demolished %s for %s salvage. Build a bigger module in its place." % [String(module["label"]), _rgn_money(salvage)]

func rgn_order_grid(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    if not bool(site["claimed"]):
        return "Claim %s first." % _rgn_site_name(i)
    for o in rgn_orders:
        if String((o as Dictionary).get("kind", "")) == "grid" and int((o as Dictionary)["site_idx"]) == i:
            return "A substation for %s is already on order." % _rgn_site_name(i)
    var step: Dictionary = RGN_SITES.next_grid_step(float(site["grid_limit_mw"]))
    if step.is_empty():
        return "%s already has the 10 GW yard." % _rgn_site_name(i)
    var added := float(step["limit_mw"]) - float(site["grid_limit_mw"])
    var cost := added * float(step["cost_per_mw"]) * _rgn_expansion_mult()
    if float(player["cash"]) < cost:
        return "Need %s for a %s (%s)." % [_rgn_money(cost), String(step["name"]), RGN_SITES.format_mw(float(step["limit_mw"]))]
    player["cash"] = float(player["cash"]) - cost
    var lead := float(step["lead_days"])
    rgn_orders.append({"kind": "grid", "site_idx": i, "limit_mw": float(step["limit_mw"]), "name": String(step["name"]),
        "days_left": lead, "label": "%s for %s" % [String(step["name"]), _rgn_site_name(i)]})
    _refresh_ui()
    return "ORDERED %s for %s: %s. Transformer lead time %d days." % [String(step["name"]), _rgn_site_name(i), _rgn_money(cost), int(lead)]

func rgn_order_permit(i: int) -> String:
    var site: Dictionary = rgn_sites[i]
    if not bool(site["claimed"]):
        return "Claim %s first." % _rgn_site_name(i)
    var status := String(site.get("permit", "none"))
    if status == "approved":
        return "%s already holds a large-load permit." % _rgn_site_name(i)
    if status == "pending":
        return "The %s permit is still under review." % _rgn_site_name(i)
    if float(player["cash"]) < RGN_PERMIT_COST:
        return "Need %s for the permit application." % _rgn_money(RGN_PERMIT_COST)
    player["cash"] = float(player["cash"]) - RGN_PERMIT_COST
    site["permit"] = "pending"
    rgn_sites[i] = site
    rgn_orders.append({"kind": "permit", "site_idx": i, "days_left": RGN_PERMIT_DAYS, "label": "Permit decision for %s" % _rgn_site_name(i)})
    _refresh_ui()
    var chance := clampf(0.45 + _rating("reputation") / 100.0 * 0.5, 0.35, 0.95)
    return "Permit filed for %s (%s). Decision in %d days. Approval odds about %d%% (reputation helps)." % [_rgn_site_name(i), _rgn_money(RGN_PERMIT_COST), int(RGN_PERMIT_DAYS), int(chance * 100.0)]

# ---------------------------------------------------------------------------
# Supply Port: miners in bulk, used lots, scrap
# ---------------------------------------------------------------------------

func _rgn_unit_price() -> float:
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    var discount := clampf(float(player.get("machine_discount", 0.0)), 0.0, 0.25)
    return float(machine["price"]) * (1.0 - discount) * _rgn_expansion_mult()

func _rgn_unit_kw() -> float:
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    return float(machine["kw"]) * 1.06

func rgn_miner_room() -> int:
    var slot_room := ModularMiningHall.machine_slots(player) - int(player["machines"])
    var kw_room := int(floor((float(player["mw"]) * 1000.0 - _machine_load_kw()) / maxf(0.001, _rgn_unit_kw())))
    return maxi(0, mini(slot_room, kw_room))

func rgn_buy_miners(count: int) -> String:
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    var room := rgn_miner_room()
    if room <= 0:
        return "No room: every machine slot or every kW is in use. Build site modules first."
    var n := mini(count, room)
    var unit := _rgn_unit_price()
    n = mini(n, int(floor(float(player["cash"]) / maxf(1.0, unit))))
    if n <= 0:
        return "Need %s per %s." % [_rgn_money(unit), String(machine["name"])]
    player["cash"] = float(player["cash"]) - unit * float(n)
    player["machines"] = int(player["machines"]) + n
    _refresh_ui()
    var capped := "" if n == count else " (capped by %s)" % ("room" if n == room else "cash")
    return "Installed %s × %s for %s%s." % [_rgn_group(n), String(machine["name"]), _rgn_money(unit * float(n)), capped]

func rgn_fill_miners() -> String:
    return rgn_buy_miners(rgn_miner_room())

func rgn_order_used_miners(count: int) -> String:
    var room := rgn_miner_room()
    var queued := 0
    for o in rgn_orders:
        if String((o as Dictionary).get("kind", "")) == "used_miners":
            queued += int((o as Dictionary)["count"])
    var n := mini(count, room - queued)
    if n <= 0:
        return "No free room for another used lot (deliveries already queued fill it)."
    var cost := _rgn_unit_price() * (1.0 - RGN_USED_DISCOUNT) * float(n)
    if float(player["cash"]) < cost:
        return "Need %s for %d used miners." % [_rgn_money(cost), n]
    player["cash"] = float(player["cash"]) - cost
    rgn_orders.append({"kind": "used_miners", "count": n, "days_left": RGN_USED_LEAD_DAYS, "label": "Used miner lot (%d) arrives" % n})
    _refresh_ui()
    return "Won a used lot of %d miners for %s (35%% off). Ships in %d days; about 5%% arrive dead." % [n, _rgn_money(cost), int(RGN_USED_LEAD_DAYS)]

func rgn_scrap_miners(count: int) -> String:
    var n := mini(count, int(player["machines"]))
    if n <= 0:
        return "No miners to scrap."
    var machine: Dictionary = MACHINES[int(player["machine_tier"])]
    var value := float(machine["price"]) * RGN_SCRAP_SHARE * float(n)
    player["machines"] = int(player["machines"]) - n
    player["cash"] = float(player["cash"]) + value
    _refresh_ui()
    return "Scrapped %d miners for %s." % [n, _rgn_money(value)]

# ---------------------------------------------------------------------------
# Grid & Government
# ---------------------------------------------------------------------------

func rgn_toggle_dr() -> String:
    rgn_dr_enrolled = not rgn_dr_enrolled
    _refresh_ui()
    if rgn_dr_enrolled:
        return "ENROLLED in demand response: paid $%d per MW-day of load; you switch off during grid emergencies (about %d%% of mining revenue)." % [int(RGN_DR_RATE_PER_MW_DAY), int(RGN_DR_REVENUE_SHARE * 100.0)]
    return "Left the demand response program."

func rgn_sign_fixed(years: int) -> String:
    if rgn_fixed_price > 0.0:
        return "A fixed contract is already active until %s." % rgn_date_text(rgn_fixed_until_day)
    var market: float = super._effective_power_cost()
    # Longer terms buy a bigger discount but lock you in.
    var discount := 0.04 + 0.012 * float(years)
    rgn_fixed_price = maxf(0.012, market * (1.0 - discount))
    rgn_fixed_until_day = elapsed_campaign_days + float(years) * DAYS_PER_YEAR
    _refresh_ui()
    return "FIXED %d-YEAR CONTRACT at $%.4f/kWh (market $%.4f) until %s." % [years, rgn_fixed_price, market, rgn_date_text(rgn_fixed_until_day)]

func rgn_release_contract() -> String:
    if rgn_fixed_price <= 0.0:
        return "You are already on market power."
    var fee := 25000.0 + float(player["mw"]) * 1500.0
    if float(player["cash"]) < fee:
        return "Breaking the contract early costs %s." % _rgn_money(fee)
    player["cash"] = float(player["cash"]) - fee
    rgn_fixed_price = 0.0
    rgn_fixed_until_day = -1.0
    _refresh_ui()
    return "Contract broken for %s. Back on market power." % _rgn_money(fee)

## What the Grid & Government boards show: the market price before any
## fixed contract, the player's contract, and demand-response terms.
func rgn_power_board() -> Dictionary:
    return {"market": maxf(0.012, float(super._effective_power_cost())), "fixed": rgn_fixed_price,
        "fixed_until": rgn_date_text(rgn_fixed_until_day) if rgn_fixed_price > 0.0 else "",
        "dr": rgn_dr_enrolled, "dr_rate": RGN_DR_RATE_PER_MW_DAY, "dr_share": RGN_DR_REVENUE_SHARE}

## What the Partner Ridge boards show: lending terms on Lenders' Row, the
## chip and cooling programs, and how many partners are signed.
func rgn_ridge_board() -> Dictionary:
    var offer: Dictionary = _eligible_lender()
    var chip := clampi(int(player.get("chip_level", 0)), 0, 3)
    var chip_names: Array = ["Strategic wafer deal", "Co-designed silicon", "Captive chip manufacturing"]
    var chip_costs: Array = [150000.0, 700000.0, 4000000.0]
    var research := 1.0 if player_personality.is_empty() else float(_research_cost_multiplier())
    var cooling := clampi(int(player.get("cooling_level", 0)), 0, 2)
    var cooling_names: Array = ["Air", "Immersion", "Hydro Cooling"]
    var cooling_costs: Array = [160000.0, 650000.0]
    var signed := 0
    for p in PARTNERS:
        if signed_partners.has(String(p["id"])):
            signed += 1
    return {
        "fed": float(federal_rate),
        "offer": String(offer.get("name", "")),
        "offer_rate": float(_loan_rate(offer)) if not offer.is_empty() else 0.0,
        "room": float(_loan_room()),
        "debt": float(player.get("debt", 0.0)),
        "debt_rate": float(player.get("debt_rate", 0.0)),
        "chip_level": chip,
        "chip_next": String(chip_names[chip]) if chip < 3 else "",
        "chip_cost": float(chip_costs[chip]) * research if chip < 3 else 0.0,
        "discount": float(player.get("machine_discount", 0.0)),
        "cooling": String(cooling_names[cooling]),
        "cooling_level": cooling,
        "cooling_next": String(cooling_names[cooling + 1]) if cooling < 2 else "",
        "cooling_cost": float(cooling_costs[cooling]) if cooling < 2 else 0.0,
        "signed": signed,
        "partners": PARTNERS.size(),
    }

func rgn_community_fund() -> String:
    if float(player["cash"]) < RGN_COMMUNITY_FUND:
        return "A community fund needs %s." % _rgn_money(RGN_COMMUNITY_FUND)
    if player_personality.is_empty():
        return "Company culture is not initialized yet."
    player["cash"] = float(player["cash"]) - RGN_COMMUNITY_FUND
    player_personality["reputation"] = clampi(int(player_personality.get("reputation", 50)) + 3, 0, 100)
    _refresh_ui()
    return "Funded schools and noise walls (%s). Reputation now %d/100." % [_rgn_money(RGN_COMMUNITY_FUND), int(player_personality["reputation"])]

func rgn_partner_info(idx: int) -> Dictionary:
    if idx < 0 or idx >= PARTNERS.size():
        return {}
    var p: Dictionary = (PARTNERS[idx] as Dictionary).duplicate()
    p["signed"] = signed_partners.has(String(p["id"]))
    p["price"] = float(p["cost"]) * (_partner_cost_multiplier() if has_method("_partner_cost_multiplier") else 1.0)
    return p

func rgn_machine_info() -> Dictionary:
    var tier := int(player["machine_tier"])
    var m: Dictionary = (MACHINES[tier] as Dictionary).duplicate()
    m["tier"] = tier
    m["top"] = tier >= MACHINES.size() - 1
    m["unit_price"] = _rgn_unit_price()
    m["room"] = rgn_miner_room()
    m["fleet"] = int(player["machines"])
    m["slots"] = ModularMiningHall.machine_slots(player)
    return m

func rgn_company_line() -> String:
    return "%s  •  CASH %s  •  %s energized  •  %s miners  •  %s" % [
        String(player.get("name", "")), _rgn_money(float(player.get("cash", 0.0))),
        RGN_SITES.format_mw(float(player.get("mw", 0.0))), _rgn_group(int(player.get("machines", 0))),
        rgn_date_text(elapsed_campaign_days)]

## Two-step END TURN usable from any region. Returns the message to show.
func rgn_region_end_turn() -> String:
    if campaign_complete:
        return "Campaign complete."
    rgn_last_message = ""
    _end_quarter()
    if live_quarter_confirmation_pending:
        return rgn_last_message + "\nPress CONFIRM TURN to settle."
    return dialog_text.text if is_instance_valid(dialog_text) else rgn_last_message

func rgn_cycle_turn_length() -> String:
    if rgn_event_mode:
        rgn_event_mode = false
        _set_turn_length(turn_length_idx)
    else:
        _cycle_turn_length()
    return "Turn length: %s" % turn_length_name()

## Call an existing world action (partner, loan, chips...) and return its message.
func rgn_run_world_action(method: String, args: Array = []) -> String:
    if not has_method(method):
        return "That action is not available in this build."
    rgn_last_message = ""
    callv(method, args)
    _refresh_ui()
    return rgn_last_message if rgn_last_message != "" else "Done."

# ---------------------------------------------------------------------------
# Regions and travel
# ---------------------------------------------------------------------------

func _rgn_gate_points() -> Dictionary:
    return {
        "north": Vector2(WORLD_SIZE.x * 0.5, 150.0),
        "south": Vector2(WORLD_SIZE.x * 0.5, WORLD_SIZE.y - 100.0),
        "west": Vector2(100.0, WORLD_SIZE.y * 0.5),
        "east": Vector2(WORLD_SIZE.x - 100.0, WORLD_SIZE.y * 0.5),
    }

func rgn_return_position(region_id: String) -> Vector2:
    var gates := _rgn_gate_points()
    if not gates.has(region_id):
        return rep_pos
    var g: Vector2 = gates[region_id]
    var inward := (WORLD_SIZE * 0.5 - g).normalized()
    return g + inward * 260.0

## Same 70 px trigger as the region maps' gates. (95 px reached the spots
## beside Quintus Routerius and Claudia Nimbus at the south gate road, so
## stepping round them to talk could pull the player through the gate.)
func _rgn_gate_at(pos: Vector2) -> String:
    var gates := _rgn_gate_points()
    for id in gates:
        if pos.distance_to(gates[id]) <= 70.0:
            return String(id)
    return ""

func rgn_can_travel() -> bool:
    if SceneManager.is_transitioning():
        return false
    if has_method("_negotiation_is_active") and bool(call("_negotiation_is_active")):
        return false
    return true

func rgn_travel_to(region_id: String) -> void:
    if is_instance_valid(rgn_world_map):
        rgn_world_map.visible = false
    if region_id == RGN_REGIONS.CENTER or not RGN_REGIONS.REGIONS.has(region_id):
        return
    if not rgn_can_travel():
        _feedback("Finish the current conversation before travelling.")
        return
    if live_quarter_confirmation_pending:
        _cancel_live_quarter_confirmation()
    get_tree().set_meta("hashrace_region_id", region_id)
    get_tree().set_meta("hashrace_region_world", self)
    SceneManager.transition_to(RGN_REGION_SCENE, "", true, {"region": region_id})

func apply_scene_spawn(spawn_name: String, payload: Dictionary) -> void:
    super.apply_scene_spawn(spawn_name, payload)
    rgn_gate_cooldown = 1.5
    if get_tree().has_meta("hashrace_region_id"):
        get_tree().remove_meta("hashrace_region_id")
    _refresh_ui()

func _process(delta: float) -> void:
    super._process(delta)
    if rgn_gate_cooldown > 0.0:
        rgn_gate_cooldown -= delta
        return
    var gate := _rgn_gate_at(rep_pos)
    if gate != "" and rgn_can_travel():
        rgn_gate_cooldown = 3.0
        rgn_travel_to(gate)

func _draw() -> void:
    super._draw()
    var font := ThemeDB.fallback_font
    var pulse := 0.55 + 0.45 * absf(sin(float(Time.get_ticks_msec()) / 300.0))
    var gates := _rgn_gate_points()
    for id in gates:
        var g: Vector2 = gates[id]
        var region: Dictionary = RGN_REGIONS.region(String(id))
        var accent: Color = region["accent"]
        # Keep the sign inside the 3000 x 1900 HQ map even at the edge gates.
        var c := Vector2(clampf(g.x, 125.0, 2875.0), clampf(g.y, 46.0, 1854.0))
        var plate := Rect2(c - Vector2(120.0, 42.0), Vector2(240.0, 84.0))
        draw_rect(plate, Color(0.02, 0.05, 0.07, 0.78), true)
        var lit := night_bright(accent)
        draw_rect(plate, Color(lit.r, lit.g, lit.b, pulse), false, 3.0)
        # The whole name always fits: long ones are set smaller.
        var title := String(region["name"])
        var fs := 20
        while fs > 13 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 192.0:
            fs -= 1
        var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        draw_string(font, c + Vector2(-tw * 0.5 + 11.0, -8.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, lit)
        var way: Vector2 = {"north": Vector2.UP, "south": Vector2.DOWN, "west": Vector2.LEFT, "east": Vector2.RIGHT}[id]
        var tip := c + Vector2(-tw * 0.5 - 6.0, -15.0)
        draw_colored_polygon(PackedVector2Array([tip + way * 7.0, tip - way * 5.0 + way.orthogonal() * 6.0, tip - way * 5.0 - way.orthogonal() * 6.0]), lit)
        draw_string(font, c + Vector2(-114.0, 22.0), "walk in to travel", HORIZONTAL_ALIGNMENT_CENTER, 228.0, 15, night_bright(Color("dffaff")))

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey:
        var k := event as InputEventKey
        if k.pressed and not k.echo and get_viewport().gui_get_focus_owner() == null:
            if k.keycode == KEY_G:
                rgn_toggle_world_map()
                get_viewport().set_input_as_handled()
                return
            if k.keycode == KEY_N:
                rgn_toggle_event_mode()
                get_viewport().set_input_as_handled()
                return
            if k.keycode == KEY_ESCAPE and is_instance_valid(rgn_world_map) and rgn_world_map.visible:
                rgn_world_map.visible = false
                get_viewport().set_input_as_handled()
                return
    super._unhandled_input(event)

func rgn_toggle_world_map() -> void:
    if not is_instance_valid(rgn_world_map):
        return
    rgn_world_map.visible = not rgn_world_map.visible
    rgn_world_map.queue_redraw()

## Short status line per region for the map screens.
func rgn_region_status(region_id: String) -> String:
    match region_id:
        "west":
            var claimed := 0
            var building := 0
            var live := 0.0
            var ids: Array = RGN_REGIONS.sites_in("west")
            for i in ids:
                if bool((rgn_sites[i] as Dictionary)["claimed"]):
                    claimed += 1
                live += rgn_site_mw(i, false)
                for m in (rgn_sites[i] as Dictionary)["modules"]:
                    if float((m as Dictionary).get("days_left", 0.0)) > 0.0:
                        building += 1
            return "%d/%d sites • %s live • %d building" % [claimed, ids.size(), RGN_SITES.format_mw(live), building]
        "east":
            var deliveries := 0
            for o in rgn_orders:
                if String((o as Dictionary).get("kind", "")) != "permit":
                    deliveries += 1
            return "%d deliveries on the way • room for %s miners" % [deliveries, _rgn_group(rgn_miner_room())]
        "south":
            return "DR %s • %s" % ["ON" if rgn_dr_enrolled else "off", ("fixed $%.3f" % rgn_fixed_price) if rgn_fixed_price > 0.0 else "market power"]
        "north":
            return "%d/%d partners signed" % [signed_partners.size(), PARTNERS.size()]
    return "%s • %d MW" % [String(player.get("name", "HQ")), int(float(player.get("mw", 0.0)))]

func rgn_region_alerts(region_id: String) -> int:
    match region_id:
        "west":
            var n := 0
            for i in RGN_REGIONS.sites_in("west"):
                for m in (rgn_sites[i] as Dictionary)["modules"]:
                    if float((m as Dictionary).get("days_left", 0.0)) > 0.0:
                        n += 1
            return n
        "east":
            var d := 0
            for o in rgn_orders:
                if String((o as Dictionary).get("kind", "")) != "permit":
                    d += 1
            return d
        "south":
            var p := 0
            for o in rgn_orders:
                if String((o as Dictionary).get("kind", "")) == "permit":
                    p += 1
            return p
    return 0

# ---------------------------------------------------------------------------
# HUD: calendar, NEXT EVENT, minimap and world map
# ---------------------------------------------------------------------------

func _rgn_install_ui() -> void:
    rgn_layer = CanvasLayer.new()
    rgn_layer.name = "V193RegionLayer"
    rgn_layer.layer = 13
    add_child(rgn_layer)

    var panel := Panel.new()
    panel.name = "CalendarPanel"
    panel.position = Vector2(1040.0, 176.0)
    panel.size = Vector2(370.0, 82.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("071018e6")
    style.border_color = Color("28596b")
    style.set_border_width_all(2)
    style.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("panel", style)
    rgn_layer.add_child(panel)

    rgn_calendar_label = Label.new()
    rgn_calendar_label.position = Vector2(10.0, 4.0)
    rgn_calendar_label.size = Vector2(250.0, 74.0)
    rgn_calendar_label.add_theme_font_size_override("font_size", 11)
    rgn_calendar_label.add_theme_color_override("font_color", Color("dffaff"))
    panel.add_child(rgn_calendar_label)

    rgn_event_button = Button.new()
    rgn_event_button.position = Vector2(264.0, 8.0)
    rgn_event_button.size = Vector2(98.0, 66.0)
    rgn_event_button.add_theme_font_size_override("font_size", 11)
    rgn_event_button.tooltip_text = "N: each turn runs until the next event (halving, build done, delivery, permit, contract)."
    rgn_event_button.focus_mode = Control.FOCUS_NONE
    rgn_event_button.pressed.connect(rgn_toggle_event_mode)
    panel.add_child(rgn_event_button)

    rgn_minimap = RGN_MAP_WIDGET.new()
    rgn_minimap.name = "RegionMinimap"
    rgn_minimap.set("compact", true)
    rgn_minimap.set("world", self)
    rgn_minimap.set("current_region", RGN_REGIONS.CENTER)
    rgn_minimap.position = Vector2(1242.0, 260.0)
    rgn_minimap.size = Vector2(168.0, 84.0)
    rgn_minimap.tooltip_text = "G: world map"
    rgn_minimap.connect("open_requested", rgn_toggle_world_map)
    rgn_layer.add_child(rgn_minimap)
    # Camera buttons under the minimap: closer, further, all nine maps.
    var bar := RGN_CAMERA_BAR.new()
    bar.position = rgn_minimap.position + Vector2(0.0, rgn_minimap.size.y + 4.0)
    bar.zoom_in_pressed.connect(func() -> void: get("camera_proportion_controller").call("zoom_in"))
    bar.zoom_out_pressed.connect(func() -> void: get("camera_proportion_controller").call("zoom_out"))
    rgn_layer.add_child(bar)

    rgn_world_map = RGN_MAP_WIDGET.new()
    rgn_world_map.name = "RegionWorldMap"
    rgn_world_map.set("compact", false)
    rgn_world_map.set("world", self)
    rgn_world_map.set("current_region", RGN_REGIONS.CENTER)
    rgn_world_map.position = Vector2(120.0, 90.0)
    rgn_world_map.size = Vector2(1200.0, 700.0)
    rgn_world_map.visible = false
    rgn_world_map.connect("travel_requested", rgn_travel_to)
    # Over the clock and the calendar, which would cover two of its regions.
    var map_layer := CanvasLayer.new()
    map_layer.name = "WorldMapLayer"
    map_layer.layer = 28
    add_child(map_layer)
    map_layer.add_child(rgn_world_map)

func _refresh_ui() -> void:
    super._refresh_ui()
    if is_instance_valid(rgn_calendar_label):
        var nh := rgn_next_halving_day()
        var end_day := float(campaign_years) * DAYS_PER_YEAR
        rgn_calendar_label.text = "%s  •  BLOCK %s\nSUBSIDY %s BTC  •  %s\n%s\nENDS %s" % [
            rgn_date_text(elapsed_campaign_days), _rgn_group(rgn_block_height()),
            _rgn_btc_text(block_subsidy_btc), rgn_era_name(),
            ("NEXT HALVING %s" % rgn_date_text(nh + 0.01)) if nh >= 0.0 else "ALL 21M BTC MINED",
            rgn_date_text(maxf(0.0, end_day - 1.0)),
        ]
    if is_instance_valid(rgn_event_button):
        rgn_event_button.text = "NEXT\nEVENT\n%s" % ("ON" if rgn_event_mode else "off")
    if is_instance_valid(rgn_minimap):
        rgn_minimap.queue_redraw()
    if is_instance_valid(rgn_world_map) and rgn_world_map.visible:
        rgn_world_map.queue_redraw()

func debug_rgn_ready() -> bool:
    return RGN_REVISION == 1 and rgn_sites.size() == RGN_REGIONS.site_count() and is_instance_valid(rgn_world_map) and block_subsidy_btc > 0.0
