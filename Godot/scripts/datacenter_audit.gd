extends RefCounted
class_name HashRaceDatacenterAudit

## Every system a working Bitcoin mining data center needs (v0.190), mapped to
## the infrastructure items that provide it. Shown at your HQ so the player can
## see what the site is still missing, from the substation to the eyewash.

const SYSTEMS: Array = [
    {"id":"grid", "name":"Grid + generation", "items":["electrical_substation", "transformer_5mw", "transformer_1mw", "kva_transformer", "solar_array", "wind_farm", "gas_turbine", "nuclear_smr", "hydro_turbine", "geothermal_generator", "diesel_generator", "lpg_generator", "methane_generator", "coal_plant", "oil_field", "microturbine", "hydrogen_fuel_cell"], "player_mw":true},
    {"id":"distribution", "name":"MV/LV distribution", "items":["switchgear", "lv_switchboard", "pdu", "busway"]},
    {"id":"backup", "name":"Backup + controls power", "items":["backup_gen", "battery", "ats_panel", "controls_ups", "fuel_tank"]},
    {"id":"power_quality", "name":"Power quality + curtailment", "items":["pf_correction", "curtailment_controller"]},
    {"id":"miners", "name":"Miners + housing", "items":["asic_gen1", "asic_s19", "asic_s21", "asic_hydro", "container", "modular_dc", "warehouse", "site_pads"], "player_machines":true},
    {"id":"cooling", "name":"Cooling + airflow", "items":["exhaust_fan_wall", "evap_pads", "dry_cooler", "immersion_tank", "hydro_loop", "pump_skid"]},
    {"id":"air_water", "name":"Filtration + water treatment", "items":["intake_filters", "water_treatment"]},
    {"id":"network", "name":"Network + uplinks", "items":["fiber", "satellite_backup", "core_switch", "access_switches"]},
    {"id":"cyber", "name":"Firewall + pool/firmware", "items":["firewall", "stratum_proxy"]},
    {"id":"monitoring", "name":"Monitoring + NOC", "items":["monitoring", "noc_office", "ai_rack_system"]},
    {"id":"security", "name":"Physical security", "items":["security", "perimeter_fence"]},
    {"id":"fire_life", "name":"Fire + life safety", "items":["fire_system", "safety_station", "grounding_grid", "spill_containment"]},
    {"id":"maintenance", "name":"Maintenance + logistics", "items":["repair_lab", "spares", "thermal_camera", "air_compressor", "forklift"]},
    {"id":"community", "name":"Noise + community", "items":["noise_wall"]},
]

static func system_ready(system: Dictionary, inventory, player: Dictionary) -> bool:
    if bool(system.get("player_mw", false)) and float(player.get("mw", 0.0)) > 0.0:
        return true
    if bool(system.get("player_machines", false)) and int(player.get("machines", 0)) > 0:
        return true
    if inventory == null:
        return false
    for id in system["items"]:
        if inventory.deployed_quantity(String(id)) > 0:
            return true
    return false

static func report(inventory, player: Dictionary) -> Dictionary:
    var ready: Array = []
    var missing: Array = []
    for raw in SYSTEMS:
        var system: Dictionary = raw
        if system_ready(system, inventory, player):
            ready.append(String(system["name"]))
        else:
            missing.append(String(system["name"]))
    return {"ready":ready, "missing":missing, "total":SYSTEMS.size()}

static func summary(inventory, player: Dictionary) -> String:
    var r := report(inventory, player)
    var line := "DATA CENTER AUDIT %d/%d systems in place" % [Array(r["ready"]).size(), int(r["total"])]
    if Array(r["missing"]).is_empty():
        return line + " - every system accounted for."
    return line + "\nStill missing: " + ", ".join(r["missing"]) + " (Infrastructure menu)."
