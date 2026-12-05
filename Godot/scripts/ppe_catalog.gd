extends RefCounted
class_name HashRacePpeCatalog

## Site PPE and field kit for Hash Race (v0.190).
##
## Every crew member is built in work clothes; protective gear is bought with
## company cash and drawn on the player's sprite while equipped. Each site in
## the world has a safety profile, so walking into your own mining hall, a
## utility substation or a chip fab checks the gear you actually have on.
##
## Wearables live in a visible slot (glasses, ear, gloves, boots,
## pack, scouter). Carried kit rides in the backpack: it only counts while a
## backpack is equipped.

const Palettes = preload("res://scripts/character_palettes.gd")

const SLOTS := ["glasses", "ear", "gloves", "boots", "pack", "scouter"]
const STARTER_ITEMS := ["field_backpack"]

# "covers" are the requirement tags an item satisfies.
const ITEMS: Array = [
    {"id":"safety_glasses", "name":"Safety Glasses", "spec":"ANSI Z87.1+ impact", "slot":"glasses", "cost":18.0, "covers":["eyes"]},
    {"id":"earmuffs", "name":"Hearing Protection", "spec":"Earmuffs, NRR 27 dB", "slot":"ear", "cost":35.0, "covers":["ears"]},
    {"id":"leather_gloves", "name":"Leather Work Gloves", "spec":"General handling", "slot":"gloves", "cost":22.0, "covers":["hands"], "glove":"leather"},
    {"id":"cut_gloves", "name":"Cut-Resistant Gloves", "spec":"ANSI A4, rack + sheet metal", "slot":"gloves", "cost":28.0, "covers":["hands", "cut_hands"], "glove":"cut"},
    {"id":"insulated_gloves", "name":"Insulated Rubber Gloves", "spec":"ASTM D120 Class 0, 1 kV", "slot":"gloves", "cost":160.0, "covers":["hands", "electrical_hands"], "glove":"rubber"},
    {"id":"steel_toe_boots", "name":"Steel-Toe Boots", "spec":"ASTM F2413 I/75 C/75", "slot":"boots", "cost":140.0, "covers":["feet"], "boots":"steel"},
    {"id":"composite_toe_boots", "name":"Composite-Toe Boots", "spec":"ASTM F2413 EH rated", "slot":"boots", "cost":165.0, "covers":["feet", "eh_feet"], "boots":"composite"},
    {"id":"field_backpack", "name":"Field Backpack", "spec":"Carries your tools and kit", "slot":"pack", "cost":60.0, "covers":["pack"]},
    {"id":"scouter", "name":"HashScan Scouter", "spec":"Monocular thermal + hashrate HUD", "slot":"scouter", "cost":2500.0, "covers":["scan"]},
    {"id":"arc_flash_kit", "name":"Arc-Flash Kit", "spec":"8 cal/cm2 FR suit + face shield", "slot":"", "cost":450.0, "covers":["arc"]},
    {"id":"loto_kit", "name":"Lockout/Tagout Kit", "spec":"Locks, hasps, tags (OSHA 1910.147)", "slot":"", "cost":95.0, "covers":["loto"]},
    {"id":"voltage_tester", "name":"Voltage Tester", "spec":"CAT IV 1000 V tester", "slot":"", "cost":35.0, "covers":["tester"]},
    {"id":"gas_monitor", "name":"4-Gas Monitor", "spec":"LEL, O2, CO, H2S", "slot":"", "cost":650.0, "covers":["gas"]},
    {"id":"fall_harness", "name":"Fall-Arrest Harness", "spec":"ANSI Z359 harness + SRL", "slot":"", "cost":180.0, "covers":["fall"]},
    {"id":"cleanroom_suit", "name":"Cleanroom Coverall", "spec":"ISO 5 bunny suit + booties", "slot":"", "cost":120.0, "covers":["cleanroom"]},
    {"id":"esd_strap", "name":"ESD Wrist Strap", "spec":"Wrist strap + heel grounders", "slot":"", "cost":25.0, "covers":["esd"]},
    {"id":"respirator", "name":"Half-Mask Respirator", "spec":"P100 + organic vapour", "slot":"", "cost":40.0, "covers":["respirator"]},
    {"id":"first_aid_kit", "name":"First-Aid Kit", "spec":"ANSI Z308.1 Class A", "slot":"", "cost":60.0, "covers":["first_aid"]},
    {"id":"two_way_radio", "name":"Two-Way Radio", "spec":"UHF site radio", "slot":"", "cost":120.0, "covers":["radio"]},
]

const TAG_NAMES := {
    "eyes":"safety glasses", "ears":"hearing protection",
    "feet":"safety-toe boots", "eh_feet":"EH-rated composite boots", "hands":"work gloves",
    "cut_hands":"cut-resistant gloves", "electrical_hands":"insulated rubber gloves", "arc":"arc-flash kit",
    "loto":"lockout/tagout kit", "tester":"voltage tester", "gas":"4-gas monitor", "fall":"fall-arrest harness",
    "cleanroom":"cleanroom coverall", "esd":"ESD wrist strap", "respirator":"respirator",
    "first_aid":"first-aid kit", "radio":"two-way radio", "pack":"backpack", "scan":"scouter",
}

# Site safety profiles. "require" blocks normal entry until worn; "fine" is the
# citation for walking in anyway; "equipment" is what that institution runs.
const SITE_PROFILES := {
    "mining": {"label":"Bitcoin mining site", "require":["eyes", "ears", "feet"], "fine":1500.0,
        "why":"ASIC halls run at 90-100 dB with live 415 V distribution and forklift traffic."},
    "electrical": {"label":"Utility substation", "require":["eyes", "eh_feet", "electrical_hands", "arc", "loto", "tester"], "fine":5000.0,
        "why":"Energized switchgear and transformers: NFPA 70E arc-flash boundary."},
    "construction": {"label":"Construction site", "require":["eyes", "feet", "hands"], "fine":2000.0,
        "why":"Cranes, excavation and steel erection overhead."},
    "power_plant": {"label":"Hydro power plant", "require":["eyes", "ears", "feet", "fall"], "fine":3000.0,
        "why":"Turbine floor noise, dam galleries and work at height."},
    "fab": {"label":"Semiconductor fab", "require":["cleanroom", "eyes", "esd"], "fine":4000.0,
        "why":"ISO 5 cleanroom: particles and static destroy wafers."},
    "field": {"label":"Field survey", "require":["feet"], "fine":500.0,
        "why":"Raw land, survey stakes and heavy equipment on site."},
    "office": {"label":"Office", "require":[], "fine":0.0, "why":"Front office: no site PPE needed."},
}

# Which profile each place in the world uses.
const KIND_PROFILE := {"hq":"mining", "rival":"mining", "machines":"office", "power":"office", "bank":"office", "land":"field"}
const PARTNER_PROFILE := {"utility":"electrical", "land":"field", "infra":"construction", "semi":"fab", "finance":"office",
    "food":"office", "sports":"office", "energy":"power_plant", "treasury":"office"}

# What each institution runs (shown when you visit), so every place in the
# world accounts for its own equipment, not only your mining site.
const INSTITUTION_EQUIPMENT := {
    "machines":["ASIC test benches + burn-in racks", "Hashboard rework stations (BGA)", "ESD-safe workbenches", "PSU load testers", "Forklifts + pallet racking", "RMA cages + spare fans/PSUs"],
    "power":["SCADA control room", "Revenue-grade meters (CT/PT)", "Line trucks + bucket trucks", "Interconnect study software", "Mobile substation", "Demand-response dispatch"],
    "bank":["Vault + time locks", "Teller terminals + cash recyclers", "ATMs", "CCTV + alarm panel", "Standby generator + UPS", "Core banking servers"],
    "land":["GNSS survey rover", "Total station", "Survey drone (LiDAR)", "Soil + geotech rig", "Plat + title records", "Zoning maps"],
    "utility":["138/34.5 kV substation", "Breakers + reclosers", "Protective relays", "Capacitor banks", "Line crews + insulated tools", "Outage management system"],
    "infra":["Mobile cranes", "Excavators + compactors", "Rebar + formwork", "Concrete batch trucks", "Duct banks + conduit", "Prefab skids"],
    "semi":["EUV/DUV lithography", "Etch + deposition tools", "Wafer probers", "Cleanroom air handlers (FFU)", "DI water plant", "Chip packaging line"],
    "finance":["Trading terminals", "Risk engine", "Custody HSMs", "Compliance desk", "Secure meeting rooms", "Backup data center"],
    "food":["Commercial kitchen line", "Walk-in coolers", "POS terminals", "Delivery vans", "Fire suppression hoods", "Grease traps"],
    "sports":["Stadium lighting", "Broadcast truck", "Scoreboards + LED ribbons", "Turf maintenance fleet", "Ticketing gates", "Medical room"],
    "energy":["Hydro turbines + generators", "Penstocks + intake gates", "Step-up transformers", "Spillway controls", "Fish ladders", "Dam safety instrumentation"],
    "treasury":["Multisig hardware wallets", "HSM key ceremony room", "Lightning nodes", "Cold-storage vault", "Proof-of-reserves dashboard", "Air-gapped signing laptops"],
}

# ------------------------------------------------------------------ helpers
static func item(item_id: String) -> Dictionary:
    for raw in ITEMS:
        if String(raw["id"]) == item_id:
            return raw
    return {}

static func is_wearable(item_id: String) -> bool:
    return String(item(item_id).get("slot", "")) != ""

static func new_gear_state() -> Dictionary:
    var owned := {}
    var equipped := {}
    for id in STARTER_ITEMS:
        owned[id] = true
        equipped[String(item(id)["slot"])] = id
    return {"owned":owned, "equipped":equipped, "pack_color":"olive", "scouter_lenses":[0]}

static func gear(state: Dictionary) -> Dictionary:
    if not state.has("gear") or typeof(state["gear"]) != TYPE_DICTIONARY:
        state["gear"] = new_gear_state()
    return state["gear"]

static func owns(state: Dictionary, item_id: String) -> bool:
    return bool(Dictionary(gear(state)["owned"]).get(item_id, false))

static func equipped_in(state: Dictionary, slot: String) -> String:
    return String(Dictionary(gear(state)["equipped"]).get(slot, ""))

static func is_equipped(state: Dictionary, item_id: String) -> bool:
    var info := item(item_id)
    if info.is_empty():
        return false
    if String(info["slot"]) == "":
        return owns(state, item_id) and equipped_in(state, "pack") != ""
    return equipped_in(state, String(info["slot"])) == item_id

## Tags currently satisfied by worn gear plus kit carried in a worn backpack.
static func active_tags(state: Dictionary) -> Dictionary:
    var tags := {}
    for raw in ITEMS:
        var id := String(raw["id"])
        if is_equipped(state, id):
            for tag in raw["covers"]:
                tags[String(tag)] = true
    return tags

static func profile_for(entity: Dictionary, partners: Array = []) -> String:
    var kind := String(entity.get("kind", ""))
    if kind == "partner":
        var idx := int(entity.get("partner_idx", -1))
        if idx >= 0 and idx < partners.size():
            return String(PARTNER_PROFILE.get(String(Dictionary(partners[idx]).get("id", "")), "office"))
        return "office"
    return String(KIND_PROFILE.get(kind, ""))

static func equipment_key(entity: Dictionary, partners: Array = []) -> String:
    var kind := String(entity.get("kind", ""))
    if kind == "partner":
        var idx := int(entity.get("partner_idx", -1))
        if idx >= 0 and idx < partners.size():
            return String(Dictionary(partners[idx]).get("id", ""))
    return kind

static func missing_for(state: Dictionary, profile_id: String) -> Array:
    var missing: Array = []
    var tags := active_tags(state)
    for tag in Dictionary(SITE_PROFILES.get(profile_id, {})).get("require", []):
        if not tags.has(String(tag)):
            missing.append(String(tag))
    return missing

static func describe_tags(tags: Array) -> String:
    var names: Array = []
    for tag in tags:
        names.append(String(TAG_NAMES.get(String(tag), String(tag))))
    return ", ".join(names)

## Items that would satisfy a missing tag, cheapest first.
static func items_for_tag(tag: String) -> Array:
    var out: Array = []
    for raw in ITEMS:
        if tag in raw["covers"]:
            out.append(raw)
    out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["cost"]) < float(b["cost"]))
    return out

static func buy(state: Dictionary, item_id: String) -> String:
    var info := item(item_id)
    if info.is_empty():
        return "Unknown item."
    if owns(state, item_id):
        return equip(state, item_id)
    var cost := float(info["cost"])
    if float(state.get("cash", 0.0)) < cost:
        return "Need $%s for %s." % [_money(cost), String(info["name"])]
    state["cash"] = float(state["cash"]) - cost
    Dictionary(gear(state)["owned"])[item_id] = true
    if String(info["slot"]) != "":
        Dictionary(gear(state)["equipped"])[String(info["slot"])] = item_id
    return "Bought %s (%s) for $%s." % [String(info["name"]), String(info["spec"]), _money(cost)]

static func equip(state: Dictionary, item_id: String) -> String:
    var info := item(item_id)
    if info.is_empty() or not owns(state, item_id):
        return "You do not own that yet."
    var slot := String(info["slot"])
    if slot == "":
        return "%s rides in your backpack." % String(info["name"])
    var equipped: Dictionary = gear(state)["equipped"]
    if String(equipped.get(slot, "")) == item_id:
        equipped.erase(slot)
        return "Took off %s." % String(info["name"])
    equipped[slot] = item_id
    return "Put on %s." % String(info["name"])

# Scouter lens colours: the first comes with the scouter, more are bought.
const LENS_COST := 250.0

static func owned_lenses(state: Dictionary) -> Array:
    var g := gear(state)
    if not g.has("scouter_lenses"):
        g["scouter_lenses"] = [0]
    return g["scouter_lenses"]

static func owns_lens(state: Dictionary, index: int) -> bool:
    return index in owned_lenses(state)

static func buy_lens(state: Dictionary, index: int, lens_name: String) -> String:
    if not owns(state, "scouter"):
        return "Buy the HashScan Scouter first."
    if owns_lens(state, index):
        return "%s lens already owned." % lens_name
    if float(state.get("cash", 0.0)) < LENS_COST:
        return "Need $%s for the %s lens." % [_money(LENS_COST), lens_name]
    state["cash"] = float(state["cash"]) - LENS_COST
    owned_lenses(state).append(index)
    return "Bought the %s scouter lens for $%s." % [lens_name, _money(LENS_COST)]

## Buy (if needed) and wear the cheapest item for every missing tag.
static func gear_up(state: Dictionary, profile_id: String) -> Dictionary:
    var spent := 0.0
    var added: Array = []
    for tag in missing_for(state, profile_id):
        if active_tags(state).has(tag):
            continue
        var choice: Dictionary = {}
        for raw in items_for_tag(String(tag)):
            if owns(state, String(raw["id"])):
                choice = raw
                break
        if choice.is_empty():
            var options := items_for_tag(String(tag))
            if options.is_empty():
                continue
            choice = options[0]
        var id := String(choice["id"])
        # Carried kit needs a pack to ride in.
        if String(choice["slot"]) == "" and equipped_in(state, "pack") == "":
            if not owns(state, "field_backpack"):
                var pack_cost := float(item("field_backpack")["cost"])
                if float(state.get("cash", 0.0)) < pack_cost:
                    break
                spent += pack_cost
                buy(state, "field_backpack")
            Dictionary(gear(state)["equipped"])["pack"] = "field_backpack"
        if owns(state, id):
            if String(choice["slot"]) != "":
                Dictionary(gear(state)["equipped"])[String(choice["slot"])] = id
            added.append(String(choice["name"]))
            continue
        if float(state.get("cash", 0.0)) < float(choice["cost"]):
            break
        spent += float(choice["cost"])
        buy(state, id)
        added.append(String(choice["name"]))
    return {"spent":spent, "items":added, "missing":missing_for(state, profile_id)}

static func gear_up_cost(state: Dictionary, profile_id: String) -> float:
    var total := 0.0
    var pack_needed := false
    for tag in missing_for(state, profile_id):
        var options := items_for_tag(String(tag))
        if options.is_empty():
            continue
        var owned_option := false
        for raw in options:
            if owns(state, String(raw["id"])):
                owned_option = true
                break
        if not owned_option:
            total += float(options[0]["cost"])
        if String(options[0]["slot"]) == "" and equipped_in(state, "pack") == "" and not owns(state, "field_backpack"):
            pack_needed = true
    if pack_needed:
        total += float(item("field_backpack")["cost"])
    return total

## Look data for the sprite builder (see CharacterVariants.build_texture).
static func look_gear(state: Dictionary) -> Dictionary:
    var g := gear(state)
    var out := {"pack":null, "gloves":null, "ear":null, "glasses":false, "scouter":false}
    if equipped_in(state, "pack") != "":
        out["pack"] = Palettes.PACK_COLORS.get(String(g.get("pack_color", "olive")), Palettes.PACK_COLORS["olive"])
    var glove := equipped_in(state, "gloves")
    if glove != "":
        out["gloves"] = Palettes.GLOVE_COLORS.get(String(item(glove).get("glove", "leather")), Palettes.GLOVE_COLORS["leather"])
    if equipped_in(state, "ear") != "":
        out["ear"] = Palettes.EARMUFF_COLOR
    out["glasses"] = equipped_in(state, "glasses") != ""
    out["scouter"] = equipped_in(state, "scouter") != ""
    var boot_kind := "none"
    var boot_id := equipped_in(state, "boots")
    if boot_id != "":
        boot_kind = String(item(boot_id).get("boots", "steel"))
    var boot_colors: Array = Palettes.BOOT_COLORS.get(boot_kind, Palettes.BOOT_COLORS["none"])
    out["boot"] = boot_colors[0]
    out["toe"] = boot_colors[1]
    return out

static func gear_key(state: Dictionary) -> String:
    var g := gear(state)
    var parts: Array = []
    for slot in SLOTS:
        parts.append(equipped_in(state, slot))
    parts.append(String(g.get("pack_color", "")))
    return "|".join(parts)

static func _money(value: float) -> String:
    var whole := int(round(value))
    var text := str(absi(whole))
    var out := ""
    while text.length() > 3:
        out = "," + text.substr(text.length() - 3) + out
        text = text.substr(0, text.length() - 3)
    return ("-" if whole < 0 else "") + text + out
