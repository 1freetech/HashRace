extends RefCounted

# v0.214 Display units. Metric (km, km/h, C, hectares) or US/imperial
# (miles, mph, F, acres). The game keeps every value in its own internal
# unit: km for distance, C for temperature, acres for land. This file only
# changes how they read on screen. The choice is saved in the settings
# file, not the save game, so it follows you between careers.

const CFG_PATH := "user://hashrace_settings.cfg"
const KM_PER_MI := 1.609344
const HA_PER_ACRE := 0.404686
const CM_PER_IN := 2.54
const KG_PER_LB := 0.45359237

static var _loaded := false
static var _imperial := false

static func imperial() -> bool:
    if not _loaded:
        _loaded = true
        var cfg := ConfigFile.new()
        if cfg.load(CFG_PATH) == OK:
            _imperial = bool(cfg.get_value("display", "imperial", false))
    return _imperial

## save=false changes it for this run only (tests use it).
static func set_imperial(on: bool, save: bool = true) -> void:
    _loaded = true
    _imperial = on
    if save:
        var cfg := ConfigFile.new()
        cfg.load(CFG_PATH)
        cfg.set_value("display", "imperial", on)
        cfg.save(CFG_PATH)

static func system_name() -> String:
    return "IMPERIAL" if imperial() else "METRIC"

## A distance held in km: "12 km" or "7 mi".
static func distance(km: float, decimals: int = 0) -> String:
    var fmt := "%." + str(decimals) + "f %s"
    return fmt % [km / KM_PER_MI, "mi"] if imperial() else fmt % [km, "km"]

## A speed held in km/h.
static func speed(kmh: float) -> String:
    return "%.0f mph" % (kmh / KM_PER_MI) if imperial() else "%.0f km/h" % kmh

## A cost per km, shown per mile in imperial: "$1.40/km" or "$2.25/mi".
static func per_distance(cost_per_km: float) -> String:
    return "$%.2f/mi" % (cost_per_km * KM_PER_MI) if imperial() else "$%.2f/km" % cost_per_km

static func distance_unit() -> String:
    return "mi" if imperial() else "km"

static func c_to_f(c: float) -> float:
    return c * 9.0 / 5.0 + 32.0

## A temperature held in C: "21.5 C" or "70.7 F".
static func temperature(c: float, decimals: int = 0) -> String:
    var fmt := "%." + str(decimals) + "f %s"
    return fmt % [c_to_f(c), "F"] if imperial() else fmt % [c, "C"]

## Land held in acres: "12.0 acres" or "4.9 ha".
static func land(acres: float, decimals: int = 1) -> String:
    var fmt := "%." + str(decimals) + "f %s"
    return fmt % [acres, "acres"] if imperial() else fmt % [acres * HA_PER_ACRE, "ha"]

## A length held in centimetres: "41.5 cm" or "16.3 in".
static func length(cm: float, decimals: int = 1) -> String:
    var fmt := "%." + str(decimals) + "f %s"
    return fmt % [cm / CM_PER_IN, "in"] if imperial() else fmt % [cm, "cm"]

## A weight held in kilograms: "0.85 kg" or "1.87 lb".
static func mass(kg: float) -> String:
    var v := kg / KG_PER_LB if imperial() else kg
    return ("%.2f %s" if v < 10.0 else "%.1f %s") % [v, "lb" if imperial() else "kg"]

## The land unit as a noun after "per" or "/": "acre" or "hectare".
static func land_unit() -> String:
    return "acre" if imperial() else "hectare"

## A price per acre, shown per hectare in metric.
static func per_land(price_per_acre: float) -> float:
    return price_per_acre if imperial() else price_per_acre / HA_PER_ACRE
