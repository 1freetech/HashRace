extends Control

const Profiles = preload("res://scripts/company_profiles.gd")
const CharacterCustomization = preload("res://scripts/character_customization.gd")
const CharacterPreview = preload("res://scripts/character_preview.gd")
const GREEN := Color("64ff8c")
const CYAN := Color("52e7ff")
const WHITE := Color("dffaff")
const PANEL := Color("091119f2")
const MAX_CAMPAIGN_YEARS: int = 100

var company_option: OptionButton
var years_option: OptionButton
var skin_tone_option: OptionButton
var suit_color_option: OptionButton
var gender_option: OptionButton
var scouter_color_option: OptionButton
var scouter_eye_option: OptionButton
var company_label: Label
var summary_label: Label
var character_summary: Label
var character_preview
var hair_style_option: OptionButton
var hair_color_option: OptionButton
var preset_label: Label
var preset_idx: int = CharacterCustomization.DEFAULT_PRESET
var applying_preset: bool = false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    build_background()
    build_menu()

func build_background() -> void:
    var bg := ColorRect.new()
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.color = Color("061015")
    add_child(bg)
    for x in range(0, 1440, 48):
        var line := ColorRect.new()
        line.position = Vector2(x, 0)
        line.size = Vector2(1, 900)
        line.color = Color("0b1b22")
        bg.add_child(line)
    for y in range(0, 900, 48):
        var line := ColorRect.new()
        line.position = Vector2(0, y)
        line.size = Vector2(1440, 1)
        line.color = Color("0b1b22")
        bg.add_child(line)

func build_menu() -> void:
    var panel := Panel.new()
    panel.position = Vector2(300, 30)
    panel.size = Vector2(840, 840)
    var style := StyleBoxFlat.new()
    style.bg_color = PANEL
    style.border_width_left = 2
    style.border_width_top = 2
    style.border_width_right = 2
    style.border_width_bottom = 2
    style.border_color = Color("28596b")
    style.corner_radius_top_left = 14
    style.corner_radius_top_right = 14
    style.corner_radius_bottom_left = 14
    style.corner_radius_bottom_right = 14
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)

    var title := Label.new()
    title.position = Vector2(34, 14)
    title.size = Vector2(772, 44)
    title.text = "HASH RACE // NEW CAMPAIGN"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", GREEN)
    panel.add_child(title)

    var subtitle := Label.new()
    subtitle.position = Vector2(40, 58)
    subtitle.size = Vector2(760, 38)
    subtitle.text = "Pick a Bitcoin mining company, then create the representative you will walk around the world as."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 14)
    subtitle.add_theme_color_override("font_color", WHITE)
    panel.add_child(subtitle)

    var company_hdr := Label.new()
    company_hdr.position = Vector2(78, 100)
    company_hdr.size = Vector2(300, 28)
    company_hdr.text = "MINING COMPANY"
    company_hdr.add_theme_font_size_override("font_size", 17)
    company_hdr.add_theme_color_override("font_color", CYAN)
    panel.add_child(company_hdr)

    company_option = OptionButton.new()
    company_option.position = Vector2(78, 130)
    company_option.size = Vector2(684, 42)
    company_option.add_theme_font_size_override("font_size", 14)
    for i in range(Profiles.PROFILES.size()):
        var profile: Dictionary = Profiles.PROFILES[i]
        company_option.add_item("%s  //  %s  //  %s" % [profile["name"], profile["posture"], profile["strengths"]], i)
    company_option.item_selected.connect(_on_company_changed)
    panel.add_child(company_option)

    company_label = Label.new()
    company_label.position = Vector2(78, 180)
    company_label.size = Vector2(684, 176)
    company_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    company_label.add_theme_font_size_override("font_size", 11)
    company_label.add_theme_color_override("font_color", Color("b8dce5"))
    panel.add_child(company_label)

    var character_hdr := Label.new()
    character_hdr.position = Vector2(78, 365)
    character_hdr.size = Vector2(300, 28)
    character_hdr.text = "YOUR CHARACTER"
    character_hdr.add_theme_font_size_override("font_size", 17)
    character_hdr.add_theme_color_override("font_color", CYAN)
    panel.add_child(character_hdr)

    character_preview = CharacterPreview.new()
    character_preview.name = "CharacterPreview"
    character_preview.position = Vector2(526, 392)
    character_preview.size = Vector2(236, 300)
    panel.add_child(character_preview)

    # Row 1: ready-made people + presentation.
    _small_label(panel, "CHARACTER", Vector2(78, 397), 280.0)
    var prev_button := Button.new()
    prev_button.position = Vector2(78, 418)
    prev_button.size = Vector2(40, 40)
    prev_button.text = "<"
    prev_button.pressed.connect(_cycle_preset.bind(-1))
    panel.add_child(prev_button)
    preset_label = Label.new()
    preset_label.position = Vector2(122, 418)
    preset_label.size = Vector2(194, 40)
    preset_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    preset_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    preset_label.add_theme_font_size_override("font_size", 15)
    preset_label.add_theme_color_override("font_color", WHITE)
    panel.add_child(preset_label)
    var next_button := Button.new()
    next_button.position = Vector2(320, 418)
    next_button.size = Vector2(40, 40)
    next_button.text = ">"
    next_button.pressed.connect(_cycle_preset.bind(1))
    panel.add_child(next_button)

    _small_label(panel, "GENDER / PRESENTATION", Vector2(368, 397), 142.0)
    gender_option = _identity_option(panel, Vector2(368, 418), 142.0, CharacterCustomization.GENDERS.size(),
        func(i: int) -> String: return String(CharacterCustomization.GENDERS[i]["name"]), CharacterCustomization.DEFAULT_GENDER)

    # Row 2: skin and hair.
    _small_label(panel, "SKIN TONE", Vector2(78, 466), 135.0)
    skin_tone_option = _identity_option(panel, Vector2(78, 487), 135.0, CharacterCustomization.SKIN_TONES.size(),
        func(i: int) -> String: return String(CharacterCustomization.SKIN_TONES[i]["name"]), CharacterCustomization.DEFAULT_SKIN_TONE)
    _small_label(panel, "HAIR STYLE", Vector2(223, 466), 135.0)
    hair_style_option = _identity_option(panel, Vector2(223, 487), 135.0, CharacterCustomization.hair_style_count(),
        func(i: int) -> String: return CharacterCustomization.hair_style_name(i), CharacterCustomization.DEFAULT_HAIR_STYLE)
    _small_label(panel, "HAIR COLOR", Vector2(368, 466), 142.0)
    hair_color_option = _identity_option(panel, Vector2(368, 487), 142.0, CharacterCustomization.hair_color_count(),
        func(i: int) -> String: return CharacterCustomization.hair_color_name(i), CharacterCustomization.DEFAULT_HAIR_COLOR)

    # Row 3: suit and scouter.
    _small_label(panel, "SUIT COLOR", Vector2(78, 535), 135.0)
    suit_color_option = _identity_option(panel, Vector2(78, 556), 135.0, CharacterCustomization.SUIT_COLORS.size(),
        func(i: int) -> String: return String(CharacterCustomization.SUIT_COLORS[i]["name"]), CharacterCustomization.DEFAULT_SUIT_COLOR)
    _small_label(panel, "SCOUTER COLOR", Vector2(223, 535), 135.0)
    scouter_color_option = _identity_option(panel, Vector2(223, 556), 135.0, CharacterCustomization.SCOUTER_COLORS.size(),
        func(i: int) -> String: return String(CharacterCustomization.SCOUTER_COLORS[i]["name"]), CharacterCustomization.DEFAULT_SCOUTER_COLOR)
    _small_label(panel, "SCOUTER EYE", Vector2(368, 535), 142.0)
    scouter_eye_option = _identity_option(panel, Vector2(368, 556), 142.0, CharacterCustomization.SCOUTER_EYES.size(),
        func(i: int) -> String: return String(CharacterCustomization.SCOUTER_EYES[i]["name"]), CharacterCustomization.DEFAULT_SCOUTER_EYE)

    character_summary = Label.new()
    character_summary.position = Vector2(78, 602)
    character_summary.size = Vector2(432, 36)
    character_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    character_summary.add_theme_font_size_override("font_size", 11)
    character_summary.add_theme_color_override("font_color", GREEN)
    panel.add_child(character_summary)

    var clock_label := Label.new()
    clock_label.position = Vector2(78, 640)
    clock_label.size = Vector2(300, 28)
    clock_label.text = "CAMPAIGN LENGTH"
    clock_label.add_theme_font_size_override("font_size", 17)
    clock_label.add_theme_color_override("font_color", CYAN)
    panel.add_child(clock_label)

    years_option = OptionButton.new()
    years_option.position = Vector2(78, 666)
    years_option.size = Vector2(432, 38)
    years_option.add_theme_font_size_override("font_size", 14)
    for years in range(1, MAX_CAMPAIGN_YEARS + 1):
        years_option.add_item("%d year%s" % [years, "" if years == 1 else "s"], years)
    years_option.select(3)
    years_option.item_selected.connect(_on_clock_changed)
    panel.add_child(years_option)

    summary_label = Label.new()
    summary_label.position = Vector2(78, 706)
    summary_label.size = Vector2(684, 44)
    summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary_label.add_theme_font_size_override("font_size", 12)
    summary_label.add_theme_color_override("font_color", Color("b8dce5"))
    panel.add_child(summary_label)

    var rule := Label.new()
    rule.position = Vector2(78, 756)
    rule.size = Vector2(684, 22)
    rule.text = "Identity choices are free. Extra outfit skins are bought with in-game company cash from the Wardrobe menu."
    rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rule.add_theme_font_size_override("font_size", 12)
    rule.add_theme_color_override("font_color", Color("ffcf72"))
    panel.add_child(rule)

    var start := Button.new()
    start.position = Vector2(250, 786)
    start.size = Vector2(340, 46)
    start.text = "START MINING RACE"
    start.add_theme_font_size_override("font_size", 18)
    start.pressed.connect(start_campaign)
    panel.add_child(start)

    # Continue the newest saved campaign, if there is one.
    var continue_slot := _newest_save_slot()
    if continue_slot != "":
        start.position = Vector2(70, 786)
        var resume := Button.new()
        resume.name = "ContinueButton"
        resume.position = Vector2(430, 786)
        resume.size = Vector2(340, 46)
        resume.text = "CONTINUE CAMPAIGN"
        resume.add_theme_font_size_override("font_size", 18)
        resume.pressed.connect(func() -> void:
            get_tree().set_meta("hashrace_load_slot", continue_slot)
            get_tree().change_scene_to_file("res://scenes/world.tscn"))
        panel.add_child(resume)

    _on_company_changed(0)
    _apply_preset(CharacterCustomization.DEFAULT_PRESET)
    _on_clock_changed(years_option.selected)

func _small_label(parent: Control, text_value: String, pos: Vector2, width: float) -> void:
    var label := Label.new()
    label.position = pos
    label.size = Vector2(width, 20)
    label.text = text_value
    label.add_theme_font_size_override("font_size", 11)
    label.add_theme_color_override("font_color", Color("b8dce5"))
    parent.add_child(label)

func _identity_option(parent: Control, pos: Vector2, width: float, count: int, namer: Callable, default_idx: int) -> OptionButton:
    var option := OptionButton.new()
    option.position = pos
    option.size = Vector2(width, 40)
    option.add_theme_font_size_override("font_size", 12)
    for i in range(count):
        option.add_item(String(namer.call(i)), i)
    option.select(default_idx)
    option.item_selected.connect(_on_character_changed)
    parent.add_child(option)
    return option

func _cycle_preset(step: int) -> void:
    _apply_preset(posmod(preset_idx + step, CharacterCustomization.CHARACTER_PRESETS.size()))

func _apply_preset(index: int) -> void:
    preset_idx = index
    var person: Dictionary = CharacterCustomization.preset(index)
    applying_preset = true
    skin_tone_option.select(int(person["skin"]))
    hair_style_option.select(int(person["hair_style"]))
    hair_color_option.select(int(person["hair_color"]))
    suit_color_option.select(int(person["suit"]))
    gender_option.select(int(person["gender"]))
    applying_preset = false
    _on_character_changed(0)

func _preset_matches() -> bool:
    var person: Dictionary = CharacterCustomization.preset(preset_idx)
    return skin_tone_option.selected == int(person["skin"]) \
        and hair_style_option.selected == int(person["hair_style"]) \
        and hair_color_option.selected == int(person["hair_color"]) \
        and suit_color_option.selected == int(person["suit"])

func _ratings_line(profile: Dictionary) -> String:
    return "AGG %d  RISK %d  GROW %d  R&D %d  TREAS %d  OPS %d  REP %d" % [
        int(profile["aggression"]), int(profile["risk"]), int(profile["growth"]), int(profile["research"]),
        int(profile["treasury"]), int(profile["operations"]), int(profile["reputation"])
    ]

func _on_company_changed(index: int) -> void:
    var profile: Dictionary = Profiles.PROFILES[index]
    company_label.text = "POSTURE: %s  •  STARTING STRENGTH: %s\n%s\n\nBACKGROUND: %s\n\nCONTROVERSY: %s" % [
        String(profile["posture"]), String(profile["strengths"]), _ratings_line(profile),
        String(profile["background"]), String(profile["controversy"])
    ]

func _on_character_changed(_index: int) -> void:
    if not is_instance_valid(character_summary) or applying_preset:
        return
    var skin_idx: int = skin_tone_option.get_item_id(skin_tone_option.selected)
    var gender_idx: int = gender_option.get_item_id(gender_option.selected)
    var scouter_color_idx: int = scouter_color_option.get_item_id(scouter_color_option.selected)
    var scouter_eye_idx: int = scouter_eye_option.get_item_id(scouter_eye_option.selected)
    var suit_color_idx: int = suit_color_option.get_item_id(suit_color_option.selected)
    var hair_style_idx: int = hair_style_option.get_item_id(hair_style_option.selected)
    var hair_color_idx: int = hair_color_option.get_item_id(hair_color_option.selected)
    var person_name := String(CharacterCustomization.preset(preset_idx)["name"])
    if not _preset_matches():
        person_name = "Custom"
    preset_label.text = person_name
    character_summary.text = "%s skin  •  %s %s hair  •  %s suit  •  %s\n%s scouter / %s" % [
        String(CharacterCustomization.skin_tone(skin_idx)["name"]),
        CharacterCustomization.hair_color_name(hair_color_idx),
        CharacterCustomization.hair_style_name(hair_style_idx).to_lower(),
        String(CharacterCustomization.suit_color(suit_color_idx)["name"]),
        String(CharacterCustomization.gender(gender_idx)["name"]),
        String(CharacterCustomization.scouter_color(scouter_color_idx)["name"]),
        String(CharacterCustomization.scouter_eye(scouter_eye_idx)["name"])
    ]
    if is_instance_valid(character_preview):
        character_preview.set_character(
            skin_idx,
            gender_idx,
            CharacterCustomization.DEFAULT_OUTFIT,
            scouter_color_idx,
            scouter_eye_idx,
            suit_color_idx,
            hair_style_idx,
            hair_color_idx,
            person_name
        )

func _on_clock_changed(index: int) -> void:
    var years := years_option.get_item_id(index)
    var monthly_turns := years * 12
    var halving_count := int(years / 4)
    summary_label.text = "Selected campaign: %d year%s  •  Default month scale: about %d turns  •  Bitcoin halvings: %d  •  Turn length can change in game." % [
        years, "" if years == 1 else "s", monthly_turns, halving_count
    ]

func _newest_save_slot() -> String:
    var best := ""
    var best_time := 0
    for slot in ["auto", "1", "2", "3"]:
        var path := "user://saves/%s.save" % slot
        if FileAccess.file_exists(path):
            var t := FileAccess.get_modified_time(path)
            if t > best_time:
                best_time = t
                best = slot
    return best

func start_campaign() -> void:
    if get_tree().has_meta("hashrace_load_slot"):
        get_tree().remove_meta("hashrace_load_slot")
    var years := years_option.get_item_id(years_option.selected)
    get_tree().set_meta("hashrace_company_idx", company_option.get_item_id(company_option.selected))
    get_tree().set_meta("hashrace_campaign_years", years)
    get_tree().set_meta("hashrace_character_skin_tone", skin_tone_option.get_item_id(skin_tone_option.selected))
    get_tree().set_meta("hashrace_character_suit_color", suit_color_option.get_item_id(suit_color_option.selected))
    get_tree().set_meta("hashrace_character_gender", gender_option.get_item_id(gender_option.selected))
    get_tree().set_meta("hashrace_character_outfit", CharacterCustomization.DEFAULT_OUTFIT)
    get_tree().set_meta("hashrace_character_scouter_color", scouter_color_option.get_item_id(scouter_color_option.selected))
    get_tree().set_meta("hashrace_character_scouter_eye", scouter_eye_option.get_item_id(scouter_eye_option.selected))
    get_tree().set_meta("hashrace_character_hair_style", hair_style_option.get_item_id(hair_style_option.selected))
    get_tree().set_meta("hashrace_character_hair_color", hair_color_option.get_item_id(hair_color_option.selected))
    if get_tree().has_meta("hashrace_campaign_turns"):
        get_tree().remove_meta("hashrace_campaign_turns")
    get_tree().change_scene_to_file("res://scenes/world.tscn")


func debug_character_preview_ready() -> bool:
    return is_instance_valid(character_preview) and character_preview.has_method("debug_preview_ready") and bool(character_preview.debug_preview_ready())

func debug_character_preview_selection() -> Vector2i:
    if not is_instance_valid(character_preview):
        return Vector2i(-1, -1)
    return Vector2i(int(character_preview.skin_idx), int(character_preview.gender_idx))

func debug_character_preview_scouter_selection() -> Vector2i:
    if not is_instance_valid(character_preview):
        return Vector2i(-1, -1)
    return Vector2i(int(character_preview.scouter_color_idx), int(character_preview.scouter_eye_idx))

func debug_character_preview_suit_color() -> int:
    if not is_instance_valid(character_preview):
        return -1
    return int(character_preview.suit_color_idx)
