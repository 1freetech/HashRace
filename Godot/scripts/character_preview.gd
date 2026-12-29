extends Control
class_name HashRaceCharacterPreview

const CharacterCustomization = preload("res://scripts/character_customization.gd")
const DefaultPlayerSheet = preload("res://scripts/default_player_sprite_sheet.gd")
const CharacterVariants = preload("res://scripts/character_variants.gd")
const PortraitFrame = preload("res://scripts/portrait_frame.gd")

var skin_idx: int = CharacterCustomization.DEFAULT_SKIN_TONE
var gender_idx: int = CharacterCustomization.DEFAULT_GENDER
var outfit_idx: int = CharacterCustomization.DEFAULT_OUTFIT
var scouter_color_idx: int = CharacterCustomization.DEFAULT_SCOUTER_COLOR
var scouter_eye_idx: int = CharacterCustomization.DEFAULT_SCOUTER_EYE
var suit_color_idx: int = CharacterCustomization.DEFAULT_SUIT_COLOR
var suit_secondary_idx: int = CharacterCustomization.DEFAULT_SUIT_SECONDARY
var hair_style_idx: int = CharacterCustomization.DEFAULT_HAIR_STYLE
var hair_color_idx: int = CharacterCustomization.DEFAULT_HAIR_COLOR
var display_name: String = ""
var preview_texture: Texture2D
var preview_frame: int = 0
var preview_elapsed: float = 0.0
var facing_elapsed: float = 0.0
var facing_index: int = 0
const PREVIEW_FACINGS := ["down", "right", "up", "left"]

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(250.0, 270.0)
    _rebuild_texture()
    set_process(true)
    queue_redraw()

func set_character(
    new_skin_idx: int,
    new_gender_idx: int,
    new_outfit_idx: int = CharacterCustomization.DEFAULT_OUTFIT,
    new_scouter_color_idx: int = CharacterCustomization.DEFAULT_SCOUTER_COLOR,
    new_scouter_eye_idx: int = CharacterCustomization.DEFAULT_SCOUTER_EYE,
    new_suit_color_idx: int = CharacterCustomization.DEFAULT_SUIT_COLOR,
    new_hair_style_idx: int = CharacterCustomization.DEFAULT_HAIR_STYLE,
    new_hair_color_idx: int = CharacterCustomization.DEFAULT_HAIR_COLOR,
    new_display_name: String = "",
    new_suit_secondary_idx: int = CharacterCustomization.DEFAULT_SUIT_SECONDARY
) -> void:
    suit_secondary_idx = new_suit_secondary_idx
    skin_idx = new_skin_idx
    gender_idx = new_gender_idx
    outfit_idx = new_outfit_idx
    scouter_color_idx = new_scouter_color_idx
    scouter_eye_idx = new_scouter_eye_idx
    suit_color_idx = new_suit_color_idx
    hair_style_idx = new_hair_style_idx
    hair_color_idx = new_hair_color_idx
    display_name = new_display_name
    _rebuild_texture()
    queue_redraw()

func _process(delta: float) -> void:
    preview_elapsed += delta
    facing_elapsed += delta
    var frame_time := 1.0 / DefaultPlayerSheet.WALK_FPS
    if preview_elapsed >= frame_time:
        preview_elapsed = fposmod(preview_elapsed, frame_time)
        preview_frame = 1 + (preview_frame % DefaultPlayerSheet.WALK_FRAME_COUNT)
        queue_redraw()
    # Turn on the spot every couple of seconds so every side of the look shows.
    if facing_elapsed >= 2.2:
        facing_elapsed = 0.0
        facing_index = (facing_index + 1) % PREVIEW_FACINGS.size()

func _rebuild_texture() -> void:
    var tone: Dictionary = CharacterCustomization.skin_tone(skin_idx)
    var state := {
        "skin_tone_idx": skin_idx, "suit_color_idx": suit_color_idx, "scouter_color_idx": scouter_color_idx,
        "outfit_idx": outfit_idx, "hair_style_idx": hair_style_idx, "hair_color_idx": hair_color_idx,
        "suit_secondary_idx": suit_secondary_idx,
    }
    preview_texture = CharacterVariants.build_texture(CharacterCustomization.look_for(state))
    if preview_texture == null:
        # Fallback: palette-only recolour of the approved sheet.
        var suit: Dictionary = CharacterCustomization.suit_color(suit_color_idx)
        preview_texture = DefaultPlayerSheet.build_customized_texture(
            Color(tone["skin"]),
            Color(suit["color"]),
            CharacterCustomization.scouter_lens_color(scouter_color_idx)
        )

func _draw() -> void:
    # Your suit colour lights the scene.
    var glow := Color(CharacterCustomization.suit_color(suit_color_idx)["color"])
    if glow.v < 0.4:
        glow = Color("7d8794")
    PortraitFrame.paint_scene(self, size, glow)
    draw_string(
        get_theme_default_font(), Vector2(16.0, 24.0), "ACTUAL PLAYER PREVIEW",
        HORIZONTAL_ALIGNMENT_CENTER, size.x - 32.0, 10, Color("64ff8c")
    )

    if preview_texture != null:
        var facing: String = PREVIEW_FACINGS[facing_index]
        var compact := Vector2i(preview_texture.get_size()) == CharacterVariants.compact_size()
        var scale := minf(1.25, (size.y - 64.0) / 225.0)
        var foot := Vector2(size.x * 0.5, size.y - 36.0)
        var shadow := PackedVector2Array()
        for i in range(20):
            var a := TAU * float(i) / 20.0
            shadow.append(foot + Vector2(cos(a) * 46.0 * scale, sin(a) * 10.0 * scale))
        # A lit pad under the feet.
        var pad := PackedVector2Array()
        for i in range(32):
            var a := TAU * float(i) / 32.0
            pad.append(foot + Vector2(cos(a) * 84.0, sin(a) * 15.0))
        draw_colored_polygon(pad, Color("1a232b"))
        draw_polyline(pad + PackedVector2Array([pad[0]]), Color(glow.r, glow.g, glow.b, 0.8), 2.0)
        draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.35))
        if compact:
            var cell := CharacterVariants.compact_region(facing, preview_frame)
            var dest := Rect2(foot - Vector2(CharacterVariants.Palettes.FRAME_FOOT) * scale, cell.size * scale)
            draw_texture_rect_region(preview_texture, dest, cell)
        else:
            var region := DefaultPlayerSheet.frame_region(facing, preview_frame)
            var offset := DefaultPlayerSheet.frame_offset(region) - Vector2(DefaultPlayerSheet.FOOT_ANCHOR)
            draw_texture_rect_region(preview_texture, Rect2(foot + offset * scale, Vector2(region.size) * scale), Rect2(region))

    var caption := display_name if display_name != "" else "exact in-game sheet"
    draw_string(
        get_theme_default_font(), Vector2(16.0, size.y - 12.0), caption,
        HORIZONTAL_ALIGNMENT_CENTER, size.x - 32.0, 13 if display_name != "" else 8, Color("dffaff") if display_name != "" else Color("88aab6")
    )
    draw_rect(Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), Color(glow.r, glow.g, glow.b, 0.7), false, 2.0)

func debug_preview_ready() -> bool:
    return preview_texture != null \
        and (Vector2i(preview_texture.get_size()) == CharacterVariants.compact_size() \
            or Vector2i(preview_texture.get_size()) == DefaultPlayerSheet.SHEET_SIZE) \
        and CharacterCustomization.SUIT_COLORS.size() >= 6
