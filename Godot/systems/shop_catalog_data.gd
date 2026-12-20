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
    ["VEHICLES", "VEHICLES", Color("ff7a1a")],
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
