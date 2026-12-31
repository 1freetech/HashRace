extends RefCounted
## v0.218 Shop catalog: categories, their order and colours, and the short
## buyer's-guide copy shown under each picture. Pure data.

## [id, label, accent colour] in tab order. "ALL" lists everything.
const CATEGORIES: Array = [
    ["ALL", "ALL ITEMS", Color("64ff8c")],
    ["MINERS", "MINERS", Color("f0b429")],
    ["ENERGY", "ENERGY", Color("ff8a3d")],
    ["POWER", "POWER", Color("ffd84a")],
    ["COOLING", "COOLING", Color("4fc3f7")],
    ["FACILITY", "FACILITY", Color("b39ddb")],
    ["NETWORK", "NETWORK", Color("2f9fff")],
    ["MAINTENANCE", "MAINTENANCE", Color("9ccc65")],
    ["RESILIENCE", "RESILIENCE", Color("ef5350")],
    ["STRATEGIC", "STRATEGIC", Color("ce93d8")],
    ["USED", "USED & REFURB", Color("d7a86e")],
    ["VEHICLES", "VEHICLES", Color("ff7a1a")],
    ["LAND", "LAND & LOTS", Color("c9ad74")],
    ["COMPANIES", "COMPANIES", Color("ff5a7a")],
    ["POOLS", "CHOOSE YOUR MINING POOL", Color("7fe3ff")],
    ["ROBOTS", "ROBOTS", Color("ffb347")],
    ["LEISURE", "LEISURE", Color("6fd3a8")],
]

## Sort orders the SORT button cycles through.
const SORTS := ["price_up", "price_down", "name"]
const SORT_LABELS := {"price_up": "PRICE ↑", "price_down": "PRICE ↓", "name": "NAME A–Z"}

## Legacy rack items: the ASIC models replace them in the shop.
const HIDDEN_ITEMS := ["asic_gen1", "asic_s19", "asic_s21", "asic_hydro"]

## Art id for an infrastructure item when it is not the item id.
const ART_ALIAS := {}

const BLURBS := {
    "battery": "Lithium-iron-phosphate cells in a 40-foot container. Charges when power is cheap, carries the site through price spikes and short outages.",
    "coal_plant": "A 40 MW coal-fired block: steady, cheap baseload, high upkeep and the dirtiest power you can own.",
    "diesel_generator": "A skid-mounted 3 MW diesel set. Starts in seconds and runs flat out, but every MWh burns fuel.",
    "fuel_tank": "A double-walled fuel reserve with level monitoring. Keeps the diesel and backup sets fed through a long outage.",
    "gas_turbine": "An 18 MW aeroderivative gas turbine. Fast ramp, high capacity factor and a lower power bill than the grid.",
    "geothermal_generator": "25 MW of binary-cycle geothermal: near-constant output from the heat under the site, with long payback.",
    "hydro_turbine": "A 30 MW run-of-river turbine. Cheap, clean and reliable once it's in, though it costs a lot up front.",
    "hydrogen_fuel_cell": "A 10 MW hydrogen fuel-cell stack: silent, emission-free and almost always available.",
    "lpg_generator": "A 6 MW propane generator for sites far from a gas pipe. Trucked fuel, steady output.",
    "methane_generator": "Captures flare and landfill methane and burns it for 8 MW. Turns a waste gas into cheap power.",
    "microturbine": "A bank of recuperated microturbines making 4 MW. Small, quiet and happy on field gas.",
    "nuclear_smr": "A 65 MW small modular reactor campus. The best power on the map: constant, cheap and very expensive to build.",
    "oil_field": "A stripper well with a 25 MW associated-gas generator. Burns gas that would otherwise be flared.",
    "solar_array": "5 MW of single-axis tracking solar. Free power on sunny days, nothing at night: about a third capacity factor.",
    "wind_farm": "Three utility turbines making 12 MW in good wind. Cheap power when it blows, none when it doesn't.",
    "electrical_substation": "A site substation that steps grid voltage down for the halls. Fewer trips and better power delivery.",
    "kva_transformer": "A dry-type distribution transformer feeding a row of racks. Cuts losses between the switchboard and the miners.",
    "pdu": "A bank of metered mining PDUs. Every rack on its own breaker, so one fault no longer drops a row.",
    "switchgear": "Medium-voltage switchgear: breakers and protection relays that isolate faults before they spread.",
    "transformer_1mw": "A 1,000 kVA pad-mount transformer. Adds 1 MW of usable site capacity.",
    "transformer_5mw": "A 5 MVA substation transformer with radiator banks and fans. Adds 5 MW of site capacity.",
    "dry_cooler": "A fan-cooled dry cooler that rejects heat without water. Keeps the halls in their temperature band.",
    "hydro_loop": "A closed water loop with plate exchangers for hydro-cooled miners. Cuts the power the fans would use.",
    "immersion_tank": "Miners sunk in dielectric fluid. No fans, quieter, cooler chips and less power lost to cooling.",
    "pump_skid": "A duty and standby pump pair on one skid. Keeps coolant moving if a pump trips.",
    "ai_rack_system": "GPU racks that run site analytics and predictive maintenance. Spot failing boards before they fail.",
    "container": "A 40-foot mining container with racks, fans and power distribution for 200 miners.",
    "modular_dc": "A modular mining hall for 1,200 miners: hot and cold aisles, its own switchboard and exhaust.",
    "warehouse": "A converted warehouse with room for 2,000 miners and the loading docks to fill it.",
    "core_switch": "The site's core network switch. Redundant uplinks so a single port failure doesn't drop the pool connection.",
    "fiber": "Two diverse fiber routes to the site. If one is cut, the miners stay on the pool.",
    "monitoring": "A fleet monitoring server with dashboards and alerts. Finds a dead miner in minutes, not days.",
    "repair_lab": "A hashboard repair bench with a microscope and rework station. Fix boards on site instead of shipping them out.",
    "spares": "A pallet of fans, PSUs, hashboards and cables. Swap a part the same day instead of waiting a week.",
    "thermal_camera": "A handheld thermal imager. Hot spots on a board or a loose busbar show up before they burn.",
    "backup_gen": "A containerised standby generator. Starts automatically when the grid drops and keeps the site running.",
    "fire_system": "A clean-agent fire suppression system. Puts out an electrical fire without destroying the miners.",
    "security": "Fencing, pan cameras, floodlights and card access. Deters theft and vandalism on remote sites.",
    "semi_deal": "A stake in a chip foundry's supply line. Every new miner you buy is cheaper. Applies at once and can't be undone.",
}

static func category_color(cat: String) -> Color:
    for row in CATEGORIES:
        if String(row[0]) == cat:
            return row[2]
    return Color("64ff8c")

static func category_label(cat: String) -> String:
    for row in CATEGORIES:
        if String(row[0]) == cat:
            return String(row[1])
    return cat

static func blurb(id: String, fallback: String = "") -> String:
    return String(BLURBS.get(id, fallback))

## The infrastructure item's effect, said plainly.
static func effect_lines(item: Dictionary) -> Array:
    var out: Array = []
    var amount := float(item.get("effect_amount", 0.0))
    match String(item.get("effect", "")):
        "energy_source":
            var mw := float(item.get("power_output_mw", 0.0))
            var cf := float(item.get("capacity_factor", 1.0))
            out.append(["Output", "%s MW nameplate" % _num(mw)])
            out.append(["Capacity factor", "%d%%  (%s MW average)" % [roundi(cf * 100.0), _num(mw * cf)]])
        "mw":
            out.append(["Site capacity", "+%s MW" % _num(amount)])
        "uptime":
            out.append(["Uptime", "+%.1f%%" % (amount * 100.0)])
        "efficiency":
            out.append(["Power use", "×%.2f  (%d%% less)" % [amount, roundi((1.0 - amount) * 100.0)]])
        "machine_capacity":
            out.append(["Miner slots", "+%s" % _group(int(amount))])
        "machine_discount":
            out.append(["New miners", "%d%% cheaper" % roundi(amount * 100.0)])
        "ops_cost":
            out.append(["Operating cost", "%d%% lower" % roundi((1.0 - amount) * 100.0)])
        "asset_protection":
            out.append(["Theft & damage risk", "−%d%%" % roundi(amount * 100.0)])
        "distribution":
            out.append(["Power delivery", ("+%s%s" % [_num(amount), "%"]) if String(item.get("unit", "")) == "percent" else ("+%s pts" % _num(amount))])
        "power_storage":
            out.append(["Storage", "%s MWh" % _num(amount)])
        "fuel_reserve":
            out.append(["Fuel reserve", "%s MWh" % _num(amount)])
    var cooling := float(item.get("cooling_capacity_mw", 0.0))
    if cooling > 0.0:
        out.append(["Heat removed", "%s MW" % _num(cooling)])
    var uptime := float(item.get("uptime_bonus", 0.0))
    if absf(uptime) > 0.0 and String(item.get("effect", "")) != "uptime":
        out.append(["Uptime", "%+.1f%%" % (uptime * 100.0)])
    var pcd := float(item.get("power_cost_delta", 0.0))
    if absf(pcd) > 0.0:
        out.append(["Power price", "%+.2f¢ / kWh" % (pcd * 100.0)])
    var load := float(item.get("load_mw", item.get("power_draw_mw", 0.0)))
    if load > 0.0:
        out.append(["Draws", "%s kW" % _num(load * 1000.0)])
    return out

static func _num(v: float) -> String:
    if absf(v - roundf(v)) < 0.001:
        return _group(roundi(v))
    return ("%.2f" % v).rstrip("0").rstrip(".")

static func _group(n: int) -> String:
    var s := str(absi(n))
    var out := ""
    while s.length() > 3:
        out = "," + s.right(3) + out
        s = s.left(s.length() - 3)
    return ("-" if n < 0 else "") + s + out

# ---------------------------------------------------------------- v0.219

## Delivery and stock by price tier: cheap parts sit on the shelf, large
## plant is built to order. [max price, lead days, shelf stock].
const LEAD_TIERS: Array = [[60000.0, 0, 8], [400000.0, 5, 4], [2000000.0, 14, 2], [1.0e12, 30, 1]]
## Paying to expedite halves the lead time.
const EXPEDITE_COST := 0.35
## A sold-out item comes back after its lead time plus this many days.
const RESTOCK_EXTRA_DAYS := 10.0
## Chance per day that a rival buys one of a built-to-order item.
const RIVAL_BUY_PER_DAY := 0.02

## Equipment finance: down payment, term and the premium over your lender.
const FINANCE_MIN_PRICE := 200000.0
const FINANCE_DOWN := 0.2
const FINANCE_MONTHS := 36
const FINANCE_PREMIUM := 0.01
## Rate with no lender yet: the federal rate plus this.
const FINANCE_NO_LENDER_SPREAD := 0.06

## Used market: offers a month, condition range, the price at a given
## condition (share of new), and how much wear costs in uptime.
const USED_OFFERS := 4
const USED_COND_MIN := 0.62
const USED_COND_MAX := 0.95
const USED_PRICE_BASE := 0.25
const USED_PRICE_PER_COND := 0.4
const USED_UPTIME_PER_WEAR := 0.25
const USED_UPTIME_CAP := 0.08

## Cooling retrofits the catalog sells ([name, price, art]), by current level.
const COOLING_RETROFITS: Array = [["Immersion Cooling Retrofit", 160000.0, "immersion_tank"], ["Hydro Cooling Retrofit", 650000.0, "hydro_loop"]]

## Price history: a point every few days, kept for about a year.
const HISTORY_EVERY_DAYS := 7.0
const HISTORY_POINTS := 52

## Compare: at most this many pinned items. Row labels where the lowest or
## the highest value wins.
const COMPARE_MAX := 3
const BETTER_LOW := ["Price", "Efficiency", "Payback", "Upkeep", "Power", "Delivery", "Fuel", "Draws", "Power price"]
const BETTER_HIGH := ["Hashrate", "Profit now", "After the next halving", "Output", "Capacity factor", "Miner slots",
    "Site capacity", "Uptime", "Heat removed", "Top speed", "Cargo", "Speed on the map", "Storage", "Condition"]

## What each item needs first, and what it leads to.
const NEEDS := {
    "immersion_tank": "Immersion or hydro miners to sink in it.",
    "hydro_loop": "Hydro-cooled miners to plumb in.",
    "fuel_tank": "A diesel or backup generator to feed.",
    "pump_skid": "A cooling loop to circulate.",
    "repair_lab": "Pays off with a large or refurbished fleet.",
    "spares": "Pays off with a large or refurbished fleet.",
}
const NEXT_STEP := {
    "container": "More power to run the miners it holds (POWER or ENERGY).",
    "modular_dc": "Several MW of new power: a 5 MW transformer or a generator.",
    "warehouse": "Tens of MW of power and a lot of miners.",
    "transformer_1mw": "Miners to use the new megawatt (MINERS).",
    "transformer_5mw": "Miner slots and miners to fill 5 MW (FACILITY).",
    "diesel_generator": "A fuel reserve tank so it can run through outages.",
    "backup_gen": "A fuel reserve tank so it can run through outages.",
    "solar_array": "A grid battery to carry the night.",
    "wind_farm": "A grid battery for calm days.",
    "dry_cooler": "Denser racks, then hydro or immersion cooling.",
}

static func lead_tier(price: float) -> Array:
    for row in LEAD_TIERS:
        if price < float(row[0]):
            return row
    return LEAD_TIERS[-1]

static func lead_days(price: float) -> int:
    return int(lead_tier(price)[1])

static func shelf_stock(price: float) -> int:
    return int(lead_tier(price)[2])

## Level monthly payment on `principal` at annual `rate` over `months`.
static func monthly_payment(principal: float, rate: float, months: int) -> float:
    var r := rate / 12.0
    if r <= 0.0:
        return principal / float(months)
    return principal * r / (1.0 - pow(1.0 + r, -months))

static func used_price_share(cond: float) -> float:
    return USED_PRICE_BASE + USED_PRICE_PER_COND * cond

## First number in a spec value ("$1,250 / day" -> 1250), or NAN.
static func spec_number(text: String) -> float:
    var digits := ""
    var started := false
    var neg := false
    for ch in text:
        if ch in "0123456789" or (started and ch == "."):
            digits += ch
            started = true
        elif ch == "," and started:
            continue
        elif started:
            break
        elif ch == "-" or ch == "−":
            neg = true
    if digits == "":
        return NAN
    var v := float(digits)
    var low := text.to_lower()
    if started and (low.contains("m ") or low.ends_with("m")) and text.contains("$"):
        v *= 1000000.0
    return -v if neg else v
