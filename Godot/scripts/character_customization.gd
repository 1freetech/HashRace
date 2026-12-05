extends RefCounted
class_name HashRaceCharacterCustomization

const DEFAULT_SKIN_TONE: int = 2
const DEFAULT_GENDER: int = 0
const DEFAULT_OUTFIT: int = 0
const DEFAULT_SCOUTER_COLOR: int = 0
const DEFAULT_SCOUTER_EYE: int = 1
const DEFAULT_SUIT_COLOR: int = 0
const DEFAULT_HAIR_STYLE: int = 0
const DEFAULT_HAIR_COLOR: int = 0
const DEFAULT_PRESET: int = 0
const Palettes = preload("res://scripts/character_palettes.gd")
const Ppe = preload("res://scripts/ppe_catalog.gd")

const SKIN_TONES: Array = [
    {"id":"deep", "name":"Deep", "skin":Color("5d3526"), "highlight":Color("875239")},
    {"id":"rich", "name":"Rich", "skin":Color("75452f"), "highlight":Color("a96b49")},
    {"id":"medium", "name":"Medium", "skin":Color("9a5d3c"), "highlight":Color("c47b4c")},
    {"id":"warm", "name":"Warm", "skin":Color("b87750"), "highlight":Color("dfa073")},
    {"id":"light", "name":"Light", "skin":Color("d59a73"), "highlight":Color("f0bb91")},
    {"id":"fair", "name":"Fair", "skin":Color("e7b690"), "highlight":Color("ffd0aa")}
]

const GENDERS: Array = [
    {"id":"neutral", "name":"Neutral"},
    {"id":"woman", "name":"Woman"},
    {"id":"man", "name":"Man"}
]

# The scouter is no longer part of the starting look: it is a HashScan Scouter
# bought from the Site Supply counter. Once owned, its lens colour and eye can
# be changed for free from the wardrobe.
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

# Free work-shirt colours. (Kept under the SUIT_* names the rest of the game
# already passes around.)
const SUIT_COLORS: Array = [
    {"id":"navy", "name":"Navy Work Shirt", "color":Palettes.SHIRT_COLORS["navy"]},
    {"id":"khaki", "name":"Khaki Work Shirt", "color":Palettes.SHIRT_COLORS["khaki"]},
    {"id":"charcoal", "name":"Charcoal Work Shirt", "color":Palettes.SHIRT_COLORS["charcoal"]},
    {"id":"denim", "name":"Denim Work Shirt", "color":Palettes.SHIRT_COLORS["denim"]},
    {"id":"brick", "name":"Brick Red Work Shirt", "color":Palettes.SHIRT_COLORS["brick"]},
    {"id":"forest", "name":"Forest Work Shirt", "color":Palettes.SHIRT_COLORS["forest"]},
    {"id":"hivis", "name":"Hi-Vis Work Shirt", "color":Palettes.SHIRT_COLORS["hivis"]},
    {"id":"sand", "name":"Sand Work Shirt", "color":Palettes.SHIRT_COLORS["sand"]}
]

# Skin tone, presentation, hair and shirt colour are free identity choices.
# Workwear sets are gameplay cosmetics bought with company cash; "shirt" set
# to null keeps the player's own shirt colour. ("primary"/"secondary"/"neon"/
# "armor" stay for the legacy block renderer.)
const OUTFITS: Array = [
    {"id":"starter", "name":"Starter Workwear", "cost":0.0, "pants":Palettes.PANTS_COLORS["charcoal"], "shirt":null, "primary":Color("3b4048"), "secondary":Color("5a6168"), "neon":Color("c6f03a"), "armor":Color("2e5b8a")},
    {"id":"duck_canvas", "name":"Duck Canvas Carpenter", "cost":12000.0, "pants":Palettes.PANTS_COLORS["brown"], "shirt":Palettes.SHIRT_COLORS["khaki"], "primary":Color("5e4630"), "secondary":Color("8f7a4f"), "neon":Color("ffb02e"), "armor":Color("b59a62")},
    {"id":"denim", "name":"Denim + Chambray", "cost":18000.0, "pants":Palettes.PANTS_COLORS["denim"], "shirt":Palettes.SHIRT_COLORS["denim"], "primary":Color("34507a"), "secondary":Color("4f78a8"), "neon":Color("52e7ff"), "armor":Color("4f78a8")},
    {"id":"fr_coverall", "name":"FR Coverall (Arc-Rated)", "cost":24000.0, "pants":Color("2c3e63"), "shirt":Color("2c3e63"), "primary":Color("2c3e63"), "secondary":Color("3d5a8a"), "neon":Color("c9d3da"), "armor":Color("2c3e63")},
    {"id":"site_manager", "name":"Site Manager Khakis", "cost":35000.0, "pants":Palettes.PANTS_COLORS["khaki"], "shirt":Color("e9ecef"), "primary":Color("8f7a4f"), "secondary":Color("d4c49a"), "neon":Color("ffd36e"), "armor":Color("e9ecef")},
    {"id":"night_shift", "name":"Hi-Vis Night Shift", "cost":50000.0, "pants":Palettes.PANTS_COLORS["black"], "shirt":Palettes.SHIRT_COLORS["hivis"], "primary":Color("26282c"), "secondary":Color("3f315b"), "neon":Color("e8f040"), "armor":Color("e8f040")}
]

# Ready-made people in the player's build. Picking one fills in every identity
# control; each control can still be changed afterwards.
const CHARACTER_PRESETS: Array = [
    {"name":"Dex", "skin":2, "hair_style":0, "hair_color":0, "suit":1, "gender":0},
    {"name":"Amara", "skin":0, "hair_style":2, "hair_color":0, "suit":4, "gender":1},
    {"name":"Kai", "skin":4, "hair_style":1, "hair_color":1, "suit":3, "gender":2},
    {"name":"Rosa", "skin":3, "hair_style":3, "hair_color":2, "suit":5, "gender":1},
    {"name":"Viktor", "skin":5, "hair_style":4, "hair_color":3, "suit":2, "gender":2},
    {"name":"Lena", "skin":5, "hair_style":2, "hair_color":3, "suit":1, "gender":1},
    {"name":"Malik", "skin":1, "hair_style":1, "hair_color":0, "suit":0, "gender":2},
    {"name":"Yuki", "skin":4, "hair_style":3, "hair_color":5, "suit":3, "gender":0},
    {"name":"Ines", "skin":2, "hair_style":4, "hair_color":6, "suit":4, "gender":1},
    {"name":"Omar", "skin":0, "hair_style":1, "hair_color":4, "suit":2, "gender":2},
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

static func outfit_armor(index: int) -> Color:
    return Color(outfit(index).get("armor", Color("f4f6f7")))

## Everything the sprite builder needs from a player-like dictionary: identity,
## workwear and whatever PPE is currently worn (see ppe_catalog.gd).
static func look_for(state: Dictionary) -> Dictionary:
    var outfit_data := outfit(int(state.get("outfit_idx", DEFAULT_OUTFIT)))
    var shirt: Color = Color(suit_color(int(state.get("suit_color_idx", DEFAULT_SUIT_COLOR)))["color"])
    if outfit_data.get("shirt") != null:
        shirt = Color(outfit_data["shirt"])
    var look := {
        "skin": int(state.get("skin_tone_idx", DEFAULT_SKIN_TONE)),
        "hair_style": int(state.get("hair_style_idx", DEFAULT_HAIR_STYLE)),
        "hair_color": int(state.get("hair_color_idx", DEFAULT_HAIR_COLOR)),
        "shirt": shirt,
        "pants": Color(outfit_data.get("pants", Palettes.PANTS_COLORS["charcoal"])),
        "lens": scouter_lens_color(int(state.get("scouter_color_idx", DEFAULT_SCOUTER_COLOR))),
        # Legacy keys kept for older callers.
        "accent": shirt,
        "armor": outfit_armor(int(state.get("outfit_idx", DEFAULT_OUTFIT))),
    }
    look.merge(Ppe.look_gear(state), true)
    return look

static func look_key(state: Dictionary) -> String:
    var look := look_for(state)
    return "%d|%d|%d|%s|%s|%s|%s" % [look["skin"], look["hair_style"], look["hair_color"], Color(look["shirt"]).to_html(), Color(look["pants"]).to_html(), Color(look["lens"]).to_html(), Ppe.gear_key(state)]

static func skin_tone(index: int) -> Dictionary:
    return SKIN_TONES[clampi(index, 0, SKIN_TONES.size() - 1)]

static func gender(index: int) -> Dictionary:
    return GENDERS[clampi(index, 0, GENDERS.size() - 1)]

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
