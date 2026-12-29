extends Control

const Profiles = preload("res://scripts/company_profiles.gd")
const CharacterCustomization = preload("res://scripts/character_customization.gd")
const CharacterPreview = preload("res://scripts/character_preview.gd")
const SkylineBackdrop = preload("res://scripts/skyline_backdrop.gd")
const Lore = preload("res://systems/character_lore.gd")
const GREEN := Color("64ff8c")
const CYAN := Color("52e7ff")
const WHITE := Color("dffaff")
const PANEL := Color("091119f2")
const MAX_CAMPAIGN_YEARS: int = 10000
## The campaign calendar opens on 1 Jan of this year (see world_v193.gd).
const CAMPAIGN_START_YEAR: int = 2027
## Years from the start until the last block subsidy (31 Dec 2140).
const YEARS_TO_LAST_SATOSHI: int = 2140 - CAMPAIGN_START_YEAR + 1
const YEAR_PRESETS: Array = [1, 4, 10, 25, 50, 100]

const Names = preload("res://systems/start_names.gd")
const SUBTITLE := "Name your company and yourself. The presets are optional starting points."
var company_edit: LineEdit
var person_edit: LineEdit
var name_note: Label
var company_option: OptionButton
var years_spin: SpinBox
var skin_tone_option: OptionButton
var suit_color_option: OptionButton
var suit_secondary_option: OptionButton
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
var origin_option: OptionButton
var origin_from: Label
var origin_story: Label
var origin_wants: Label

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    build_background()
    build_origin_card()
    build_menu()
    _run_menu()

## The campus at night behind the menu, at any screen width.
func build_background() -> void:
    var scene := SkylineBackdrop.new()
    scene.name = "Backdrop"
    scene.set("phase", "night")
    scene.set("ground", "grid")
    # Low enough to show under the side panels.
    scene.set("horizon", 0.83)
    scene.set("disc_at", Vector2(0.91, 0.69))
    add_child(scene)

## Who you were before the race. Each ready-made look brings its own past;
## the list swaps in any other. It is a story, so it changes no numbers.
func build_origin_card() -> void:
    var card := _side_panel(Vector2(1156, 30), Vector2(272, 450))
    _side_title(card, "YOUR PAST")
    origin_option = OptionButton.new()
    origin_option.position = Vector2(14, 48)
    origin_option.size = Vector2(244, 38)
    origin_option.add_theme_font_size_override("font_size", 14)
    origin_option.fit_to_longest_item = false
    origin_option.clip_text = true
    origin_option.tooltip_text = "Your story before the race. It doesn't change your starting numbers."
    for i in range(Lore.ORIGINS.size()):
        origin_option.add_item(String(Lore.ORIGINS[i]["trade"]), i)
    origin_option.item_selected.connect(func(_i: int) -> void: _refresh_origin())
    card.add_child(origin_option)
    var lines := VBoxContainer.new()
    lines.position = Vector2(14, 98)
    lines.size = Vector2(244, 0)
    lines.add_theme_constant_override("separation", 8)
    card.add_child(lines)
    origin_from = _origin_line(lines, 13)
    origin_story = _origin_line(lines, 15)
    var goal := _origin_line(lines, 13)
    goal.text = "YOU WANT TO"
    origin_wants = _origin_line(lines, 15)

func _origin_line(parent: Control, font_size: int) -> Label:
    var label := Label.new()
    label.custom_minimum_size = Vector2(244, 0)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", WHITE)
    parent.add_child(label)
    return label

func _refresh_origin() -> void:
    var life := Lore.origin(origin_option.selected)
    origin_from.text = String(life["from"])
    origin_story.text = String(life["story"])
    origin_wants.text = String(life["wants"])

## A framed column beside the main panel.
func _side_panel(pos: Vector2, panel_size: Vector2) -> Panel:
    var side := Panel.new()
    side.position = pos
    side.size = panel_size
    var style := StyleBoxFlat.new()
    style.bg_color = PANEL
    style.border_color = Color("28596b")
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    side.add_theme_stylebox_override("panel", style)
    add_child(side)
    WideLayout.track(side, "center")
    return side

func _side_title(side: Control, text_value: String) -> void:
    var label := Label.new()
    label.position = Vector2(14, 12)
    label.size = Vector2(244, 28)
    label.text = text_value
    label.add_theme_font_size_override("font_size", 17)
    label.add_theme_color_override("font_color", CYAN)
    side.add_child(label)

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
    WideLayout.track(panel, "center")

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
    subtitle.text = SUBTITLE
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 14)
    subtitle.add_theme_color_override("font_color", WHITE)
    panel.add_child(subtitle)
    name_note = subtitle

    # v0.228 Your own names come first; the presets are optional.
    company_edit = _name_field(panel, "COMPANY NAME", Vector2(78, 94), 336.0, Names.COMPANY_MAX)
    company_edit.text_changed.connect(func(_t: String) -> void: _on_company_changed(company_option.selected))
    person_edit = _name_field(panel, "YOUR NAME", Vector2(426, 94), 336.0, Names.PERSON_MAX)
    person_edit.text_changed.connect(func(_t: String) -> void: _on_character_changed(0))

    _small_label(panel, "STARTING STYLE  •  optional preset: sets your strengths, and your name if you leave it blank", Vector2(78, 168), 684.0)
    company_option = OptionButton.new()
    company_option.position = Vector2(78, 188)
    company_option.size = Vector2(684, 34)
    company_option.add_theme_font_size_override("font_size", 13)
    for i in range(Profiles.PROFILES.size()):
        var profile: Dictionary = Profiles.PROFILES[i]
        company_option.add_item("%s  //  %s  //  %s" % [profile["name"], profile["posture"], profile["strengths"]], i)
    company_option.item_selected.connect(_on_company_changed)
    panel.add_child(company_option)

    company_label = Label.new()
    company_label.position = Vector2(78, 228)
    company_label.size = Vector2(684, 134)
    company_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    company_label.add_theme_font_size_override("font_size", 11)
    company_label.add_theme_color_override("font_color", Color("b8dce5"))
    panel.add_child(company_label)

    var character_hdr := Label.new()
    character_hdr.position = Vector2(78, 365)
    character_hdr.size = Vector2(300, 28)
    character_hdr.text = "YOUR LOOK"
    character_hdr.add_theme_font_size_override("font_size", 17)
    character_hdr.add_theme_color_override("font_color", CYAN)
    panel.add_child(character_hdr)

    character_preview = CharacterPreview.new()
    character_preview.name = "CharacterPreview"
    character_preview.position = Vector2(526, 392)
    character_preview.size = Vector2(236, 300)
    panel.add_child(character_preview)

    # Row 1: ready-made people + presentation.
    _small_label(panel, "READY-MADE LOOK (OPTIONAL PRESET)", Vector2(78, 397), 280.0)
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

    # Row 3: suit (main + secondary) and scouter.
    _small_label(panel, "SUIT COLOR", Vector2(78, 535), 100.0)
    suit_color_option = _identity_option(panel, Vector2(78, 556), 100.0, CharacterCustomization.SUIT_COLORS.size(),
        func(i: int) -> String: return String(CharacterCustomization.SUIT_COLORS[i]["name"]), CharacterCustomization.DEFAULT_SUIT_COLOR)
    _small_label(panel, "SUIT 2ND COLOR", Vector2(186, 535), 100.0)
    suit_secondary_option = _identity_option(panel, Vector2(186, 556), 100.0, CharacterCustomization.SUIT_SECONDARY_COLORS.size(),
        func(i: int) -> String: return String(CharacterCustomization.SUIT_SECONDARY_COLORS[i]["name"]), CharacterCustomization.DEFAULT_SUIT_SECONDARY)
    _small_label(panel, "SCOUTER COLOR", Vector2(294, 535), 100.0)
    scouter_color_option = _identity_option(panel, Vector2(294, 556), 100.0, CharacterCustomization.SCOUTER_COLORS.size(),
        func(i: int) -> String: return String(CharacterCustomization.SCOUTER_COLORS[i]["name"]), CharacterCustomization.DEFAULT_SCOUTER_COLOR)
    _small_label(panel, "SCOUTER EYE", Vector2(402, 535), 108.0)
    scouter_eye_option = _identity_option(panel, Vector2(402, 556), 108.0, CharacterCustomization.SCOUTER_EYES.size(),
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

    # Any whole number of years; quick picks fill the box.
    years_spin = SpinBox.new()
    years_spin.position = Vector2(78, 666)
    years_spin.size = Vector2(110, 38)
    years_spin.min_value = 1
    years_spin.max_value = MAX_CAMPAIGN_YEARS
    years_spin.step = 1
    years_spin.rounded = true
    years_spin.allow_greater = false
    years_spin.value = 4
    years_spin.suffix = " yrs"
    years_spin.add_theme_font_size_override("font_size", 14)
    years_spin.value_changed.connect(_on_clock_changed)
    panel.add_child(years_spin)
    var quick := HBoxContainer.new()
    # The row must end before x 526, where the character preview starts.
    quick.position = Vector2(194, 666)
    quick.size = Vector2(326, 38)
    quick.add_theme_constant_override("separation", 3)
    panel.add_child(quick)
    for preset in YEAR_PRESETS:
        var b := Button.new()
        b.text = str(preset)
        b.custom_minimum_size = Vector2(36, 38)
        b.add_theme_font_size_override("font_size", 12)
        b.pressed.connect(func() -> void: years_spin.value = float(preset))
        quick.add_child(b)
    var last_sat := Button.new()
    last_sat.text = "UNTIL 2140"
    last_sat.tooltip_text = "Play until the last bitcoin block subsidy is mined (%d years)." % YEARS_TO_LAST_SATOSHI
    last_sat.custom_minimum_size = Vector2(84, 38)
    last_sat.add_theme_font_size_override("font_size", 11)
    last_sat.pressed.connect(func() -> void: years_spin.value = float(YEARS_TO_LAST_SATOSHI))
    quick.add_child(last_sat)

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
    start.pressed.connect(_on_start_pressed)
    panel.add_child(start)

    _on_company_changed(0)
    _apply_preset(CharacterCustomization.DEFAULT_PRESET)
    _on_clock_changed(years_spin.value)

func _name_field(parent: Control, label_text: String, pos: Vector2, width: float, limit: int) -> LineEdit:
    var label := Label.new()
    label.position = pos
    label.size = Vector2(width, 26)
    label.text = label_text
    label.add_theme_font_size_override("font_size", 17)
    label.add_theme_color_override("font_color", CYAN)
    parent.add_child(label)
    var edit := LineEdit.new()
    edit.position = pos + Vector2(0, 27)
    edit.size = Vector2(width, 40)
    edit.max_length = limit
    edit.add_theme_font_size_override("font_size", 17)
    edit.text_changed.connect(func(_t: String) -> void: _check_names())
    parent.add_child(edit)
    return edit

## What you typed, or the preset's name when the box is blank.
func chosen_company() -> String:
    var typed := Names.clean(company_edit.text)
    return typed if typed != "" else String(Profiles.PROFILES[company_option.selected]["name"])

func chosen_person() -> String:
    var typed := Names.clean(person_edit.text)
    return typed if typed != "" else String(CharacterCustomization.preset(preset_idx)["name"])

## "" when both names work; otherwise what to fix, shown under the title.
func _check_names() -> String:
    var why := Names.company_problem(chosen_company(), company_option.selected)
    if why == "":
        why = Names.person_problem(chosen_person())
    name_note.text = why if why != "" else SUBTITLE
    name_note.add_theme_color_override("font_color", Color("ff8a6b") if why != "" else WHITE)
    return why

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
    # Keep the column width: long names clip instead of widening the box.
    option.fit_to_longest_item = false
    option.clip_text = true
    option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
    origin_option.select(clampi(index, 0, Lore.ORIGINS.size() - 1))
    _refresh_origin()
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
    if name_note != null:
        _check_names()
    var profile: Dictionary = Profiles.PROFILES[index]
    company_label.text = "POSTURE: %s  •  STARTING STRENGTH: %s\n%s\nBACKGROUND: %s\nCONTROVERSY: %s" % [
        String(profile["posture"]), String(profile["strengths"]), _ratings_line(profile),
        String(profile["background"]), String(profile["controversy"])
    ]
    if company_edit != null:
        company_label.text = company_label.text.replace(String(profile["name"]), chosen_company())
    if company_edit != null:
        company_edit.placeholder_text = "Type a name (blank: %s)" % String(profile["name"])

func _on_character_changed(_index: int) -> void:
    if not is_instance_valid(character_summary) or applying_preset:
        return
    var skin_idx: int = skin_tone_option.get_item_id(skin_tone_option.selected)
    var gender_idx: int = gender_option.get_item_id(gender_option.selected)
    var scouter_color_idx: int = scouter_color_option.get_item_id(scouter_color_option.selected)
    var scouter_eye_idx: int = scouter_eye_option.get_item_id(scouter_eye_option.selected)
    var suit_color_idx: int = suit_color_option.get_item_id(suit_color_option.selected)
    var suit_secondary_idx: int = suit_secondary_option.get_item_id(suit_secondary_option.selected)
    var hair_style_idx: int = hair_style_option.get_item_id(hair_style_option.selected)
    var hair_color_idx: int = hair_color_option.get_item_id(hair_color_option.selected)
    var person_name := String(CharacterCustomization.preset(preset_idx)["name"])
    if not _preset_matches():
        person_name = "Custom"
    preset_label.text = person_name
    if person_edit != null:
        person_edit.placeholder_text = "Type a name (blank: %s)" % String(CharacterCustomization.preset(preset_idx)["name"])
        person_name = chosen_person()
    character_summary.text = "%s skin  •  %s %s hair  •  %s / %s suit  •  %s\n%s scouter / %s" % [
        String(CharacterCustomization.skin_tone(skin_idx)["name"]),
        CharacterCustomization.hair_color_name(hair_color_idx),
        CharacterCustomization.hair_style_name(hair_style_idx).to_lower(),
        String(CharacterCustomization.suit_color(suit_color_idx)["name"]),
        String(CharacterCustomization.suit_secondary(suit_secondary_idx)["name"]),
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
            person_name,
            suit_secondary_idx
        )

func _selected_years() -> int:
    return clampi(int(roundf(years_spin.value)), 1, MAX_CAMPAIGN_YEARS)

func _on_clock_changed(_value: float) -> void:
    var years := _selected_years()
    var end_year := CAMPAIGN_START_YEAR + years - 1
    # Halvings land in 2028, 2032, ... and stop after the subsidy reaches zero.
    var halving_count := 0
    var y := 2028
    while y <= end_year and y <= 2136:
        halving_count += 1
        y += 4
    var era := "halving era"
    if end_year >= 2140:
        era = "past the last satoshi: fees-only mining"
    elif end_year >= 2090:
        era = "into the fee era"
    elif end_year >= 2050:
        era = "into the transition era"
    summary_label.text = "Campaign: Jan %d to Dec %d (%d year%s, %s)  •  about %d monthly turns  •  %d halving%s  •  Turn length can change any time: day, week, month, quarter, year or custom." % [
        CAMPAIGN_START_YEAR, end_year, years, "" if years == 1 else "s", era, years * 12, halving_count, "" if halving_count == 1 else "s"
    ]

func start_campaign() -> void:
    if _check_names() != "":
        return
    get_tree().set_meta("hashrace_company_name", chosen_company())
    get_tree().set_meta("hashrace_player_name", chosen_person())
    var years := _selected_years()
    for key in run_choices:
        var entry: Dictionary = run_choices[key]
        var option: OptionButton = entry["option"]
        get_tree().set_meta("hashrace_run_" + String(key), entry["ids"][option.selected])
    if String(get_tree().get_meta("hashrace_run_goal", "")) == "survive":
        years = maxi(12, years)
    get_tree().set_meta("hashrace_company_idx", company_option.get_item_id(company_option.selected))
    get_tree().set_meta("hashrace_campaign_years", years)
    get_tree().set_meta("hashrace_character_skin_tone", skin_tone_option.get_item_id(skin_tone_option.selected))
    get_tree().set_meta("hashrace_character_suit_color", suit_color_option.get_item_id(suit_color_option.selected))
    get_tree().set_meta("hashrace_character_suit_secondary", suit_secondary_option.get_item_id(suit_secondary_option.selected))
    get_tree().set_meta("hashrace_character_gender", gender_option.get_item_id(gender_option.selected))
    get_tree().set_meta("hashrace_character_outfit", CharacterCustomization.DEFAULT_OUTFIT)
    get_tree().set_meta("hashrace_character_scouter_color", scouter_color_option.get_item_id(scouter_color_option.selected))
    get_tree().set_meta("hashrace_character_scouter_eye", scouter_eye_option.get_item_id(scouter_eye_option.selected))
    get_tree().set_meta("hashrace_character_hair_style", hair_style_option.get_item_id(hair_style_option.selected))
    get_tree().set_meta("hashrace_character_hair_color", hair_color_option.get_item_id(hair_color_option.selected))
    get_tree().set_meta("hashrace_character_origin", origin_option.selected)
    if run_difficulty.is_empty():
        run_difficulty = Difficulty.load_default()
    Difficulty.save_default(run_difficulty)
    get_tree().set_meta("hashrace_run_difficulty", Difficulty.normalize(run_difficulty))
    if get_tree().has_meta("hashrace_campaign_turns"):
        get_tree().remove_meta("hashrace_campaign_turns")
    get_tree().set_meta("hashrace_tutorial", tutorial_check == null or tutorial_check.button_pressed)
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

func debug_character_preview_suit_secondary() -> int:
    if not is_instance_valid(character_preview):
        return -1
    return int(character_preview.suit_secondary_idx)

func debug_character_preview_suit_color() -> int:
    if not is_instance_valid(character_preview):
        return -1
    return int(character_preview.suit_color_idx)


const RunSave = preload("res://systems/campaign_save.gd")
var run_choices: Dictionary = {}
const Difficulty = preload("res://systems/difficulty.gd")
const Legacy = preload("res://systems/legacy.gd")
const DifficultyPanel = preload("res://scripts/difficulty_panel.gd")
var run_difficulty: Dictionary = {}
var difficulty_button: Button
var difficulty_panel: CanvasLayer

func _open_difficulty() -> void:
    if not is_instance_valid(difficulty_panel):
        difficulty_panel = DifficultyPanel.new(run_difficulty, _on_difficulty_changed)
        add_child(difficulty_panel)
    difficulty_panel.call("open")

func _on_difficulty_changed(v: Dictionary) -> void:
    run_difficulty = Difficulty.normalize(v)
    _refresh_difficulty_button()

func _refresh_difficulty_button() -> void:
    if is_instance_valid(difficulty_button):
        difficulty_button.text = "DIFFICULTY: %s  ▸" % Difficulty.label(run_difficulty)

var tutorial_check: CheckBox

func _run_option(box: VBoxContainer, key: String, label_text: String, names: Array, ids: Array) -> void:
    var label := Label.new()
    label.text = label_text
    label.add_theme_font_size_override("font_size", 13)
    box.add_child(label)
    var opt := OptionButton.new()
    opt.fit_to_longest_item = false
    opt.clip_text = true
    opt.custom_minimum_size = Vector2(244, 0)
    for label_name in names:
        opt.add_item(String(label_name))
    box.add_child(opt)
    run_choices[key] = {"option": opt, "ids": ids}

func _run_menu() -> void:
    var side := _side_panel(Vector2(12, 30), Vector2(272, 530))
    _side_title(side, "CAMPAIGN SCENARIO")
    var box := VBoxContainer.new()
    box.position = Vector2(14, 46)
    box.size = Vector2(244, 0)
    box.add_theme_constant_override("separation", 9)
    side.add_child(box)
    _run_option(box, "goal", "Victory objective", ["Survive 3 halvings", "0.01% global hashrate", "Buy the starting leader"], ["survive", "share", "acquire"])
    # v0.225 Milestones from earlier campaigns unlock more scenarios and
    # founding charters (systems/legacy.gd).
    var profile := Legacy.load_profile()
    var m_names := ["Bull", "Bear", "Crash"]
    var m_ids := ["bull", "bear", "crash"]
    for sc in Legacy.SCENARIOS.keys():
        if Legacy.unlocked(profile, String(Legacy.SCENARIOS[sc]["unlock"])):
            m_names.append(String(Legacy.SCENARIOS[sc]["name"]))
            m_ids.append(String(sc))
    _run_option(box, "market", "Market", m_names, m_ids)
    var c_names: Array = []
    var c_ids: Array = []
    for ch in Legacy.CHARTER_ORDER:
        if Legacy.unlocked(profile, String(Legacy.CHARTERS[ch]["unlock"])):
            c_names.append(String(Legacy.CHARTERS[ch]["name"]))
            c_ids.append(String(ch))
    _run_option(box, "charter", "Founding charter (%d of %d unlocked)" % [c_ids.size(), Legacy.CHARTER_ORDER.size()], c_names, c_ids)
    (run_choices["charter"]["option"] as OptionButton).tooltip_text = "Earn milestones in any campaign (Z in game) to unlock more charters, scenarios, vehicles and logos."
    _run_option(box, "power", "Starting power", ["Market rate", "4-year fixed $0.045/kWh", "2-year fixed $0.065/kWh"], ["market", "fixed", "premium"])
    _run_option(box, "region", "Starting region", ["Central campus", "North", "South", "West", "East"], ["center", "north", "south", "west", "east"])
    # v0.217 Difficulty: a preset (Easy to Expert) or your own sliders.
    run_difficulty = Difficulty.load_default()
    difficulty_button = Button.new()
    difficulty_button.tooltip_text = "Easy, Medium, Hard or Expert, or set every slider yourself."
    difficulty_button.pressed.connect(_open_difficulty)
    box.add_child(difficulty_button)
    _refresh_difficulty_button()
    tutorial_check = CheckBox.new()
    tutorial_check.text = "Robot tutorial (BOLT)"
    tutorial_check.button_pressed = true
    tutorial_check.tooltip_text = "BOLT, a humanoid robot, walks up and talks you through the game. You can replay it from the robot by your HQ."
    box.add_child(tutorial_check)
    var load_button := Button.new()
    load_button.text = "LOAD SAVED CAMPAIGN"
    load_button.disabled = RunSave.read(RunSave.slot(get_tree())).is_empty()
    load_button.pressed.connect(_run_load)
    box.add_child(load_button)
    var hint := Label.new()
    hint.text = "F5 save • F6 goals and ASIC economics. Autosave after turns."
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", 13)
    box.add_child(hint)

func _run_load() -> void:
    var state := RunSave.read(RunSave.slot(get_tree()))
    if state.is_empty():
        return
    var tree := get_tree()
    tree.set_meta("hashrace_company_idx", int(state["company_idx"]))
    tree.set_meta("hashrace_campaign_years", int(state.get("campaign_years", 12)))
    # A save from before there was a past to pick keeps none.
    if tree.has_meta("hashrace_character_origin"):
        tree.remove_meta("hashrace_character_origin")
    for key in state:
        if String(key).begins_with("hashrace_character_"):
            tree.set_meta(key, state[key])
    tree.set_meta("hashrace_resume_state", state)
    tree.change_scene_to_file("res://scenes/world.tscn")

## A new campaign autosaves into the single slot after its first turn, so
## warn before that replaces an existing saved campaign.
func _on_start_pressed() -> void:
    if _check_names() != "":
        return
    if RunSave.read(RunSave.slot(get_tree())).is_empty():
        start_campaign()
        return
    var confirm := ConfirmationDialog.new()
    confirm.title = "Replace saved campaign?"
    confirm.dialog_text = "You have a saved campaign. A new campaign replaces it after its first turn.\nUse LOAD SAVED CAMPAIGN to continue it instead."
    confirm.ok_button_text = "Start new campaign"
    confirm.cancel_button_text = "Keep my save"
    confirm.confirmed.connect(start_campaign)
    confirm.canceled.connect(confirm.queue_free)
    add_child(confirm)
    confirm.popup_centered()
