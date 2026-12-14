extends RefCounted
class_name HashRaceCharacterCustomization

const DEFAULT_SKIN_TONE: int = 2
const DEFAULT_GENDER: int = 1
const DEFAULT_OUTFIT: int = 0
const DEFAULT_SCOUTER_COLOR: int = 0
const DEFAULT_SCOUTER_EYE: int = 1
const DEFAULT_SUIT_COLOR: int = 1
const DEFAULT_SUIT_SECONDARY: int = 0
const DEFAULT_HAIR_STYLE: int = 0
const DEFAULT_HAIR_COLOR: int = 0
const DEFAULT_PRESET: int = 0
const Palettes = preload("res://scripts/character_palettes.gd")

const SKIN_TONES: Array = [
    {"id":"deep", "name":"Deep", "skin":Color("5d3526"), "highlight":Color("875239")},
    {"id":"rich", "name":"Rich", "skin":Color("75452f"), "highlight":Color("a96b49")},
    {"id":"medium", "name":"Medium", "skin":Color("9a5d3c"), "highlight":Color("c47b4c")},
    {"id":"warm", "name":"Warm", "skin":Color("b87750"), "highlight":Color("dfa073")},
    {"id":"light", "name":"Light", "skin":Color("d59a73"), "highlight":Color("f0bb91")},
    {"id":"fair", "name":"Fair", "skin":Color("e7b690"), "highlight":Color("ffd0aa")}
]

const GENDERS: Array = [
    {"id":"woman", "name":"Woman"},
    {"id":"man", "name":"Man"}
]

# The eye scouter is independent from the suit palette. Players can pick its
# lens color and which eye wears it during campaign setup, then change both
# later from the same in-game character customization panel.
const SCOUTER_COLORS: Array = [
    {"id":"neon_green", "name":"Neon Green", "color":Color("39ff75")},
    {"id":"cyan", "name":"Cyan", "color":Color("52e7ff")},
    {"id":"electric_blue", "name":"Electric Blue", "color":Color("4b7cff")},
    {"id":"violet", "name":"Violet", "color":Color("bd8cff")},
    {"id":"magenta", "name":"Magenta", "color":Color("ff66c4")},
    {"id":"amber", "name":"Amber", "color":Color("ffd36e")},
    {"id":"orange", "name":"Orange", "color":Color("ff8d28")},
    {"id":"red", "name":"Red", "color":Color("ff5c68")}
]

const SCOUTER_EYES: Array = [
    {"id":"left", "name":"Left Eye", "scanner":"left"},
    {"id":"right", "name":"Right Eye", "scanner":"right"}
]

# Free suit-color choices recolor only the orange armor panels in the approved
# player sheet. White armor, black outlines, shading and animation geometry are
# preserved from the exact validated PNG.
const SUIT_COLORS: Array = [
    {"id":"orange", "name":"Original Orange", "color":Color("ff6a00")},
    {"id":"neon_green", "name":"Neon Green", "color":Color("39ff75")},
    {"id":"electric_blue", "name":"Electric Blue", "color":Color("4b7cff")},
    {"id":"cyan", "name":"Cyan", "color":Color("52e7ff")},
    {"id":"violet", "name":"Violet", "color":Color("bd8cff")},
    {"id":"red", "name":"Red", "color":Color("ff5c68")},
    # Charcoal base: the suit tint darkens shadows toward black and keeps a
    # light highlight, so the suit reads black without losing its shading.
    {"id":"black", "name":"Black", "color":Color("33373e")}
]

# Secondary suit color: the white armour plates and the headphone ear cups.
# Entry 0 keeps whatever armour colour the equipped outfit uses.
const SUIT_SECONDARY_COLORS: Array = [
    {"id":"outfit", "name":"White (Outfit)", "color":Color("f4f6f7")},
    {"id":"black", "name":"Black", "color":Color("33373e")},
    {"id":"gunmetal", "name":"Gunmetal", "color":Color("6b7480")},
    {"id":"neon_green", "name":"Neon Green", "color":Color("39ff75")},
    {"id":"neon_orange", "name":"Neon Orange", "color":Color("ff7a1a")},
    {"id":"electric_blue", "name":"Electric Blue", "color":Color("4b7cff")},
    {"id":"cyan", "name":"Cyan", "color":Color("52e7ff")},
    {"id":"violet", "name":"Violet", "color":Color("bd8cff")},
    {"id":"red", "name":"Red", "color":Color("ff5c68")},
    {"id":"gold", "name":"Gold", "color":Color("ffd36e")}
]

# Skin tone, gender/presentation and scouter settings are free identity choices.
# Outfit skins are gameplay cosmetics purchased with company cash after the
# campaign begins.
const OUTFITS: Array = [
    {"id":"operator", "name":"Neon Operator Armor", "cost":0.0, "primary":Color("171b20"), "secondary":Color("39ff75"), "neon":Color("39ff75"), "armor":Color("f4f6f7")},
    {"id":"grid_runner", "name":"Grid Runner", "cost":12000.0, "primary":Color("17273a"), "secondary":Color("315d78"), "neon":Color("52e7ff"), "armor":Color("4a7fae")},
    {"id":"silicon_tech", "name":"Silicon Tech", "cost":18000.0, "primary":Color("21182f"), "secondary":Color("60447a"), "neon":Color("bd8cff"), "armor":Color("7a5c9e")},
    {"id":"hydro_tech", "name":"Hydro Tech", "cost":24000.0, "primary":Color("0f2930"), "secondary":Color("276b75"), "neon":Color("4df0ff"), "armor":Color("3a8f94")},
    {"id":"executive_miner", "name":"Executive Miner", "cost":35000.0, "primary":Color("2a2418"), "secondary":Color("725c2f"), "neon":Color("ffd36e"), "armor":Color("d1b064")},
    {"id":"night_shift", "name":"Night Shift", "cost":50000.0, "primary":Color("120f1d"), "secondary":Color("3f315b"), "neon":Color("ff66c4"), "armor":Color("3a3450")}
]

# Ready-made people in the player's build. Picking one fills in every identity
# control; each control can still be changed afterwards.
const CHARACTER_PRESETS: Array = [
    {"name":"Dex", "skin":2, "hair_style":0, "hair_color":0, "suit":1, "gender":1},
    {"name":"Amara", "skin":0, "hair_style":2, "hair_color":0, "suit":4, "gender":0},
    {"name":"Kai", "skin":4, "hair_style":1, "hair_color":1, "suit":3, "gender":1},
    {"name":"Rosa", "skin":3, "hair_style":3, "hair_color":2, "suit":5, "gender":0},
    {"name":"Viktor", "skin":5, "hair_style":4, "hair_color":3, "suit":2, "gender":1},
    {"name":"Lena", "skin":5, "hair_style":2, "hair_color":3, "suit":1, "gender":0},
    {"name":"Malik", "skin":1, "hair_style":1, "hair_color":0, "suit":0, "gender":1},
    {"name":"Yuki", "skin":4, "hair_style":3, "hair_color":5, "suit":3, "gender":0},
    {"name":"Ines", "skin":2, "hair_style":4, "hair_color":6, "suit":4, "gender":0},
    {"name":"Omar", "skin":0, "hair_style":1, "hair_color":4, "suit":2, "gender":1},
    {"name":"Sam", "skin":3, "hair_style":5, "hair_color":1, "suit":0, "gender":1},
    {"name":"Zoe", "skin":5, "hair_style":6, "hair_color":2, "suit":3, "gender":0},
    {"name":"Hank", "skin":1, "hair_style":7, "hair_color":0, "suit":0, "gender":1},
]

static func hair_style_name(index: int) -> String:
    return String(Palettes.HAIR_STYLES[clampi(index, 0, Palettes.HAIR_STYLES.size() - 1)])

static func hair_color_name(index: int) -> String:
    return String(Palettes.HAIR_RAMPS[clampi(index, 0, Palettes.HAIR_RAMPS.size() - 1)]["name"])

static func hair_style_count() -> int:
    return Palettes.HAIR_STYLES.size()

static func hair_color_count() -> int:
    return Palettes.HAIR_RAMPS.size()

static func preset(index: int) -> Dictionary:
    return CHARACTER_PRESETS[clampi(index, 0, CHARACTER_PRESETS.size() - 1)]

static func suit_secondary(index: int) -> Dictionary:
    return SUIT_SECONDARY_COLORS[clampi(index, 0, SUIT_SECONDARY_COLORS.size() - 1)]

## Armour plates and ear cups: the chosen secondary colour, or the outfit's own.
static func suit_armor(state: Dictionary) -> Color:
    var idx := int(state.get("suit_secondary_idx", DEFAULT_SUIT_SECONDARY))
    if idx > 0:
        return Color(suit_secondary(idx)["color"])
    return outfit_armor(int(state.get("outfit_idx", DEFAULT_OUTFIT)))

static func outfit_armor(index: int) -> Color:
    return Color(outfit(index).get("armor", Color("f4f6f7")))

## Everything the sprite builder needs from a player-like dictionary.
static func look_for(state: Dictionary) -> Dictionary:
    return {
        "skin": int(state.get("skin_tone_idx", DEFAULT_SKIN_TONE)),
        "hair_style": int(state.get("hair_style_idx", DEFAULT_HAIR_STYLE)),
        "hair_color": int(state.get("hair_color_idx", DEFAULT_HAIR_COLOR)),
        "accent": Color(suit_color(int(state.get("suit_color_idx", DEFAULT_SUIT_COLOR)))["color"]),
        "armor": suit_armor(state),
        "lens": scouter_lens_color(int(state.get("scouter_color_idx", DEFAULT_SCOUTER_COLOR))),
        "hat": Palettes.HAT_DEFAULT,
    }

static func look_key(state: Dictionary) -> String:
    var look := look_for(state)
    return "%d|%d|%d|%s|%s|%s" % [look["skin"], look["hair_style"], look["hair_color"], Color(look["accent"]).to_html(), Color(look["armor"]).to_html(), Color(look["lens"]).to_html()]

static func skin_tone(index: int) -> Dictionary:
    return SKIN_TONES[clampi(index, 0, SKIN_TONES.size() - 1)]

static func gender(index: int) -> Dictionary:
    return GENDERS[clampi(index, 0, GENDERS.size() - 1)]

## "woman" or "man": compare by id, not by index.
static func gender_id(index: int) -> String:
    return String(gender(index)["id"])

static func outfit(index: int) -> Dictionary:
    return OUTFITS[clampi(index, 0, OUTFITS.size() - 1)]

static func scouter_color(index: int) -> Dictionary:
    return SCOUTER_COLORS[clampi(index, 0, SCOUTER_COLORS.size() - 1)]

static func scouter_eye(index: int) -> Dictionary:
    return SCOUTER_EYES[clampi(index, 0, SCOUTER_EYES.size() - 1)]

static func suit_color(index: int) -> Dictionary:
    return SUIT_COLORS[clampi(index, 0, SUIT_COLORS.size() - 1)]

static func scouter_lens_color(index: int) -> Color:
    return Color(scouter_color(index)["color"])

static func scouter_scanner_side(index: int) -> String:
    return String(scouter_eye(index)["scanner"])

static func outfit_name(index: int) -> String:
    return String(outfit(index)["name"])

static func outfit_cost(index: int) -> float:
    return float(outfit(index)["cost"])
