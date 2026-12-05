extends CanvasLayer
class_name HashRaceNegotiationScene

## Hash Race negotiation table (v0.190).
##
## Both sides sit at the table as their real character models: full-resolution
## portraits of the player model and the counterparty, each switching to an
## "action" stride pose and leaning in when that side moves. You type the exact
## number you want to put on the table; a live DEAL LIKELIHOOD meter shows how
## likely the counterparty is to accept that number right now. Their hidden
## walk-away price comes from their power and greed against your reputation and
## leverage; every rejected round they counter part of the way toward you, and
## repeated lowballs burn their patience until talks collapse.

signal negotiation_finished(result: Dictionary)
signal scene_closed(result: Dictionary)

const CharacterVariants = preload("res://scripts/character_variants.gd")
const CharacterCustomization = preload("res://scripts/character_customization.gd")
const Sheet = preload("res://scripts/default_player_sprite_sheet.gd")
const CAST_PORTRAITS_PATH := "res://art/characters/npc_cast_portraits.png"
# Portrait crop: head and torso of a 160x240 / sheet frame.
const BUST_FRACTION := 0.66
const PATIENCE_ROUNDS := 4

@export var opponent_name: String = "Rival Miner"
@export var opponent_company: String = "Independent Miner"
@export var player_company: String = "Player Mining Co."
@export_range(0, 100, 1) var opponent_power: int = 60
@export_range(0, 100, 1) var opponent_greed: int = 40
@export_range(0, 100, 1) var player_reputation: int = 50
@export_range(0, 100, 1) var player_leverage: int = 50
@export var deal_value_usd: float = 12000.0
@export var player_cash_usd: float = 100000.0
@export var reward_mw: float = 0.05
@export var deal_label: String = "SHARED POWER CAPACITY"
@export var target_asset_label: String = "0.05 MW FLEX CAPACITY"
@export var rival_idx: int = -1

var negotiation_active: bool = false
var resolved: bool = false
var player_offer: float = 0.0
var opponent_offer: float = 0.0
var draft_offer: float = 0.0
var rounds: int = 0
var patience: int = PATIENCE_ROUNDS
var last_result: Dictionary = {}
var _context: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var offer_input: LineEdit
var likelihood_label: Label
var meter_fill: StyleBoxFlat
var player_portrait: TextureRect
var opponent_portrait: TextureRect
var _portrait_frames := {}
var _ui_built := false

@onready var background: ColorRect = $Background
@onready var intro_anim: AnimationPlayer = $IntroAnimation
@onready var intro_title: Label = $IntroTitle
@onready var player_card: PanelContainer = $PlayerCard
@onready var opponent_card: PanelContainer = $OpponentCard
@onready var player_name_label: Label = $PlayerCard/Margin/VBox/PlayerName
@onready var player_stat_label: Label = $PlayerCard/Margin/VBox/PlayerStat
@onready var opponent_tag_label: Label = $OpponentCard/Margin/VBox/OpponentTag
@onready var opponent_name_label: Label = $OpponentCard/Margin/VBox/OpponentName
@onready var opponent_stat_label: Label = $OpponentCard/Margin/VBox/OpponentStat
@onready var negotiation_panel: PanelContainer = $NegotiationPanel
@onready var deal_label_node: Label = $NegotiationPanel/Margin/VBox/StatusRow/DealLabel
@onready var offer_state_label: Label = $NegotiationPanel/Margin/VBox/StatusRow/OfferState
@onready var pressure_label: Label = $NegotiationPanel/Margin/VBox/PressureLabel
@onready var dialogue: RichTextLabel = $NegotiationPanel/Margin/VBox/DialogueBox
@onready var success_meter: ProgressBar = $NegotiationPanel/Margin/VBox/SuccessMeter
@onready var result_label: RichTextLabel = $NegotiationPanel/Margin/VBox/ResultLabel
@onready var make_offer_button: Button = $NegotiationPanel/Margin/VBox/OfferBox/MakeOfferButton
@onready var counter_button: Button = $NegotiationPanel/Margin/VBox/OfferBox/CounterOfferButton
@onready var walk_away_button: Button = $NegotiationPanel/Margin/VBox/OfferBox/WalkAwayButton

func configure(context_data: Dictionary) -> void:
    _context = context_data.duplicate(false)
    opponent_name = String(context_data.get("opponent_name", opponent_name))
    opponent_company = String(context_data.get("opponent_company", opponent_company))
    player_company = String(context_data.get("player_company", player_company))
    opponent_power = clampi(int(context_data.get("opponent_power", opponent_power)), 0, 100)
    opponent_greed = clampi(int(context_data.get("opponent_greed", opponent_greed)), 0, 100)
    player_reputation = clampi(int(context_data.get("player_reputation", player_reputation)), 0, 100)
    player_leverage = clampi(int(context_data.get("player_leverage", player_leverage)), 0, 100)
    deal_value_usd = maxf(1.0, float(context_data.get("deal_value_usd", deal_value_usd)))
    player_cash_usd = maxf(0.0, float(context_data.get("player_cash_usd", player_cash_usd)))
    reward_mw = maxf(0.0, float(context_data.get("reward_mw", reward_mw)))
    deal_label = String(context_data.get("deal_label", deal_label))
    target_asset_label = String(context_data.get("target_asset_label", target_asset_label))
    rival_idx = int(context_data.get("rival_idx", rival_idx))

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _rng.randomize()
    _build_table_ui()
    _connect_buttons()
    _apply_context_to_ui()
    _build_intro_animation()
    call_deferred("_play_intro")

# ------------------------------------------------------------------ layout
func _build_table_ui() -> void:
    if _ui_built:
        return
    _ui_built = true
    # Taller character cards so the portraits read at a glance.
    for card in [player_card, opponent_card]:
        card.anchor_top = 0.03
        card.anchor_bottom = 0.535
    negotiation_panel.anchor_top = 0.555
    negotiation_panel.anchor_bottom = 0.985
    var line := get_node_or_null("CenterLine") as ColorRect
    if line != null:
        line.anchor_top = 0.05
        line.anchor_bottom = 0.52
    player_portrait = _install_portrait(player_card, true, Color(0.35, 1.0, 0.5))
    opponent_portrait = _install_portrait(opponent_card, false, Color(1.0, 0.45, 0.2))

    # Likelihood readout + coloured meter.
    var vbox := $NegotiationPanel/Margin/VBox as VBoxContainer
    vbox.add_theme_constant_override("separation", 7)
    dialogue.custom_minimum_size = Vector2(0, 54)
    likelihood_label = Label.new()
    likelihood_label.name = "LikelihoodLabel"
    likelihood_label.add_theme_font_size_override("font_size", 13)
    vbox.add_child(likelihood_label)
    vbox.move_child(likelihood_label, success_meter.get_index())
    success_meter.custom_minimum_size = Vector2(0, 18)
    var track := StyleBoxFlat.new()
    track.bg_color = Color(0.06, 0.09, 0.12)
    track.set_corner_radius_all(6)
    track.set_border_width_all(1)
    track.border_color = Color(0.2, 0.3, 0.38)
    meter_fill = StyleBoxFlat.new()
    meter_fill.set_corner_radius_all(6)
    success_meter.add_theme_stylebox_override("background", track)
    success_meter.add_theme_stylebox_override("fill", meter_fill)

    # Literal offer input with quick adjustments.
    var row := HBoxContainer.new()
    row.name = "OfferInputRow"
    row.add_theme_constant_override("separation", 8)
    var tag := Label.new()
    tag.text = "YOUR NUMBER  $"
    tag.add_theme_font_size_override("font_size", 13)
    tag.add_theme_color_override("font_color", Color(0.35, 1.0, 0.5))
    row.add_child(tag)
    offer_input = LineEdit.new()
    offer_input.name = "OfferInput"
    offer_input.custom_minimum_size = Vector2(170, 38)
    offer_input.placeholder_text = "type an amount"
    offer_input.add_theme_font_size_override("font_size", 16)
    offer_input.text_changed.connect(_on_offer_typed)
    offer_input.text_submitted.connect(func(_t: String) -> void: _make_offer())
    row.add_child(offer_input)
    for spec in [["-5%", -0.05], ["+5%", 0.05]]:
        var nudge := Button.new()
        nudge.text = String(spec[0])
        nudge.custom_minimum_size = Vector2(58, 38)
        nudge.pressed.connect(_nudge_offer.bind(float(spec[1])))
        row.add_child(nudge)
    var match_ask := Button.new()
    match_ask.name = "MatchAskButton"
    match_ask.text = "MATCH ASK"
    match_ask.custom_minimum_size = Vector2(110, 38)
    match_ask.pressed.connect(_match_ask)
    row.add_child(match_ask)
    vbox.add_child(row)
    vbox.move_child(row, $NegotiationPanel/Margin/VBox/OfferBox.get_index())
    make_offer_button.text = "PUT IT ON THE TABLE"
    counter_button.text = "SPLIT THE GAP"

func _install_portrait(card: PanelContainer, left: bool, accent: Color) -> TextureRect:
    var margin := card.get_node("Margin") as MarginContainer
    var info := margin.get_node("VBox") as VBoxContainer
    margin.remove_child(info)
    var hbox := HBoxContainer.new()
    hbox.name = "PortraitRow"
    hbox.add_theme_constant_override("separation", 16)
    margin.add_child(hbox)
    var frame := Panel.new()
    frame.name = "PortraitFrame"
    frame.custom_minimum_size = Vector2(250, 0)
    frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
    frame.clip_contents = true
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.02, 0.03, 0.04, 0.95)
    style.set_border_width_all(2)
    style.border_color = Color(accent, 0.75)
    style.set_corner_radius_all(8)
    frame.add_theme_stylebox_override("panel", style)
    # Soft spotlight behind the character.
    var glow := TextureRect.new()
    var gradient := Gradient.new()
    gradient.set_color(0, Color(accent, 0.38))
    gradient.set_color(1, Color(accent, 0.0))
    var light := GradientTexture2D.new()
    light.gradient = gradient
    light.fill = GradientTexture2D.FILL_RADIAL
    light.fill_from = Vector2(0.5, 0.42)
    light.fill_to = Vector2(0.5, 0.98)
    glow.texture = light
    glow.set_anchors_preset(Control.PRESET_FULL_RECT)
    glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    glow.stretch_mode = TextureRect.STRETCH_SCALE
    frame.add_child(glow)
    # Desk edge across the bottom of the portrait.
    var desk := ColorRect.new()
    desk.color = Color(0.13, 0.10, 0.08, 0.95)
    desk.anchor_left = 0.0
    desk.anchor_right = 1.0
    desk.anchor_top = 0.94
    desk.anchor_bottom = 1.0
    frame.add_child(desk)
    var portrait := TextureRect.new()
    portrait.name = "Portrait"
    portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
    portrait.offset_top = 10
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    portrait.flip_h = not left
    frame.add_child(portrait)
    info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    if left:
        hbox.add_child(frame)
        hbox.add_child(info)
    else:
        hbox.add_child(info)
        hbox.add_child(frame)
    return portrait

func _connect_buttons() -> void:
    make_offer_button.pressed.connect(Callable(self, "_make_offer"))
    counter_button.pressed.connect(Callable(self, "_counter_offer"))
    walk_away_button.pressed.connect(Callable(self, "_walk_away"))

func _apply_context_to_ui() -> void:
    player_name_label.text = player_company
    player_stat_label.text = "REP %d  //  LEVERAGE %d" % [player_reputation, player_leverage]
    var counterparty_role := String(_context.get("counterparty_role", "RIVAL MINER"))
    opponent_tag_label.text = "COUNTERPARTY // %s" % counterparty_role
    opponent_name_label.text = opponent_name
    opponent_stat_label.text = "%s  //  POWER %d  //  GREED %d" % [opponent_company, opponent_power, opponent_greed]
    for label in [player_name_label, opponent_name_label, player_stat_label, opponent_stat_label]:
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    deal_label_node.text = deal_label
    dialogue.text = ""
    result_label.text = ""
    _setup_portraits()
    draft_offer = _round_money(deal_value_usd * 0.80)
    offer_input.text = str(int(draft_offer))
    _refresh_offer_state()

# ------------------------------------------------------------------ portraits
func _setup_portraits() -> void:
    var mine: Dictionary = _context.get("player_portrait", {})
    if mine.is_empty():
        mine = _fallback_player_portrait()
    var theirs: Dictionary = _context.get("opponent_portrait", {})
    if theirs.is_empty():
        theirs = _fallback_opponent_portrait()
    _portrait_frames["player"] = mine
    _portrait_frames["opponent"] = theirs
    _show_pose("player", "idle")
    _show_pose("opponent", "idle")

func _fallback_player_portrait() -> Dictionary:
    var texture := CharacterVariants.build_texture(CharacterCustomization.look_for({}))
    if texture == null:
        return {}
    return {"texture":texture, "idle":Rect2(Sheet.frame_region("down", 0)), "action":Rect2(Sheet.frame_region("down", 2))}

func _fallback_opponent_portrait() -> Dictionary:
    if not ResourceLoader.exists(CAST_PORTRAITS_PATH):
        return {}
    var person := absi(opponent_name.hash()) % 12
    var cell := Vector2(160, 240)
    return {"texture":load(CAST_PORTRAITS_PATH), "idle":Rect2(Vector2(0, cell.y * person), cell), "action":Rect2(Vector2(cell.x * 2, cell.y * person), cell)}

func _show_pose(side: String, pose: String) -> void:
    var data: Dictionary = _portrait_frames.get(side, {})
    var target: TextureRect = player_portrait if side == "player" else opponent_portrait
    if data.is_empty() or target == null or data.get("texture") == null:
        return
    var region: Rect2 = data.get(pose, data["idle"])
    var atlas := AtlasTexture.new()
    atlas.atlas = data["texture"]
    atlas.region = _bust_region(data["texture"], region)
    atlas.filter_clip = true
    target.texture = atlas

var _bust_cache := {}

## Head-and-torso crop from the character's real pixel bounds, so every
## portrait (tight player-sheet crops or padded 160x240 crew cells) frames the
## person at the same scale.
func _bust_region(texture: Texture2D, region: Rect2) -> Rect2:
    var key := "%d:%s" % [texture.get_instance_id(), str(region)]
    if _bust_cache.has(key):
        return _bust_cache[key]
    var result := Rect2(region.position, Vector2(region.size.x, roundf(region.size.y * BUST_FRACTION)))
    var image := texture.get_image()
    if image != null:
        if image.is_compressed():
            image.decompress()
        var used := image.get_region(Rect2i(region)).get_used_rect()
        if used.size.y > 0:
            var height := roundf(float(used.size.y) * BUST_FRACTION)
            var width := maxf(float(used.size.x), height * 0.86)
            var cx := region.position.x + float(used.position.x) + float(used.size.x) * 0.5
            result = Rect2(Vector2(roundf(cx - width * 0.5), region.position.y + float(used.position.y) - 4.0), Vector2(roundf(width), height + 4.0))
    _bust_cache[key] = result
    return result

func _act(side: String) -> void:
    # Lean in on the action pose, then settle back to idle.
    var target: TextureRect = player_portrait if side == "player" else opponent_portrait
    if target == null:
        return
    _show_pose(side, "action")
    var lean := 14.0 if side == "player" else -14.0
    var tween := create_tween()
    tween.tween_property(target, "position:x", lean, 0.12).as_relative().set_trans(Tween.TRANS_QUAD)
    tween.tween_interval(0.35)
    tween.tween_property(target, "position:x", -lean, 0.18).as_relative().set_trans(Tween.TRANS_QUAD)
    tween.tween_callback(_show_pose.bind(side, "idle"))

# ------------------------------------------------------------------ intro
func _build_intro_animation() -> void:
    if intro_anim.has_animation(&"intro"):
        return
    var animation: Animation = Animation.new()
    animation.length = 0.72

    var bg_track: int = animation.add_track(Animation.TYPE_VALUE)
    animation.track_set_path(bg_track, NodePath("Background:modulate"))
    animation.track_insert_key(bg_track, 0.0, Color(1.0, 1.0, 1.0, 0.0))
    animation.track_insert_key(bg_track, 0.42, Color(1.0, 1.0, 1.0, 1.0))

    var title_track: int = animation.add_track(Animation.TYPE_VALUE)
    animation.track_set_path(title_track, NodePath("IntroTitle:modulate"))
    animation.track_insert_key(title_track, 0.0, Color(0.35, 1.0, 0.50, 0.0))
    animation.track_insert_key(title_track, 0.18, Color(0.35, 1.0, 0.50, 1.0))
    animation.track_insert_key(title_track, 0.46, Color(1.0, 1.0, 1.0, 1.0))
    animation.track_insert_key(title_track, 0.72, Color(0.35, 1.0, 0.50, 1.0))

    var library: AnimationLibrary = AnimationLibrary.new()
    library.add_animation(&"intro", animation)
    intro_anim.add_animation_library(&"", library)

func _play_intro() -> void:
    negotiation_active = false
    negotiation_panel.visible = false
    intro_title.visible = true
    background.modulate = Color(1.0, 1.0, 1.0, 0.0)
    intro_title.modulate = Color(0.35, 1.0, 0.50, 0.0)

    await get_tree().process_frame
    var player_target: Vector2 = player_card.position
    var opponent_target: Vector2 = opponent_card.position
    player_card.position = player_target + Vector2(-360.0, 0.0)
    opponent_card.position = opponent_target + Vector2(360.0, 0.0)

    var slide_tween: Tween = create_tween()
    slide_tween.set_parallel(true)
    slide_tween.tween_property(player_card, "position", player_target, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    slide_tween.tween_property(opponent_card, "position", opponent_target, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

    intro_anim.play(&"intro")
    await intro_anim.animation_finished
    _screen_shake()
    await get_tree().create_timer(0.10).timeout

    intro_title.visible = false
    negotiation_panel.visible = true
    negotiation_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
    var panel_tween: Tween = create_tween()
    panel_tween.tween_property(negotiation_panel, "modulate", Color.WHITE, 0.18)

    negotiation_active = true
    _open_ask()
    dialogue.text = "[b]NEGOTIATION OPEN[/b]  %s from %s opens at [b]%s[/b] for %s. Type your number and put it on the table." % [opponent_name, opponent_company, _money(opponent_offer), target_asset_label]
    _refresh_offer_state()
    offer_input.grab_focus()

func _screen_shake() -> void:
    var shake: Tween = create_tween()
    shake.tween_property(self, "offset", Vector2(7.0, -5.0), 0.04).from(Vector2.ZERO)
    shake.tween_property(self, "offset", Vector2(-5.0, 4.0), 0.04)
    shake.tween_property(self, "offset", Vector2.ZERO, 0.05)

# ------------------------------------------------------------------ the deal
## Their hidden walk-away price. Greed and power push it up; your reputation
## and leverage pull it down.
func _reservation_price() -> float:
    var factor := 0.80 + float(opponent_greed) * 0.0024 + float(opponent_power) * 0.0012 \
        - float(player_reputation) * 0.0018 - float(player_leverage) * 0.0014
    return deal_value_usd * clampf(factor, 0.55, 1.15)

## Probability (0-100) that they accept this number right now.
func _deal_likelihood(offer_value: float) -> float:
    if offer_value <= 0.0:
        return 0.0
    if opponent_offer > 0.0 and offer_value >= opponent_offer:
        return 100.0
    var spread := maxf(1.0, deal_value_usd * 0.05)
    var chance := 100.0 / (1.0 + exp(-(offer_value - _reservation_price()) / spread))
    # Each burnt round of patience makes them less willing to deal at all.
    chance *= lerpf(0.6, 1.0, float(patience) / float(PATIENCE_ROUNDS))
    return clampf(chance, 0.0, 99.0)

## Kept for older callers: score of an offer, optionally with table noise.
func _calculate_success(offer_value: float, include_random: bool) -> float:
    var noise: float = _rng.randf_range(-6.0, 6.0) if include_random else 0.0
    return clampf(_deal_likelihood(offer_value) + noise, 0.0, 100.0)

func _open_ask() -> void:
    if opponent_offer <= 0.0:
        opponent_offer = _round_money(deal_value_usd * (0.92 + float(opponent_greed) * 0.003))

func _parse_money(text: String) -> float:
    var cleaned := text.strip_edges().to_lower().replace(",", "").replace("$", "").replace(" ", "")
    var multiplier := 1.0
    if cleaned.ends_with("k"):
        multiplier = 1000.0
        cleaned = cleaned.trim_suffix("k")
    elif cleaned.ends_with("m"):
        multiplier = 1000000.0
        cleaned = cleaned.trim_suffix("m")
    if not cleaned.is_valid_float():
        return 0.0
    return maxf(0.0, cleaned.to_float() * multiplier)

func _on_offer_typed(text: String) -> void:
    draft_offer = _round_money(_parse_money(text))
    _refresh_offer_state()

func _set_draft(value: float) -> void:
    draft_offer = _round_money(maxf(0.0, value))
    if offer_input != null:
        offer_input.text = str(int(draft_offer))
        offer_input.caret_column = offer_input.text.length()
    _refresh_offer_state()

func _nudge_offer(fraction: float) -> void:
    _set_draft(draft_offer + deal_value_usd * fraction)

func _match_ask() -> void:
    _open_ask()
    _set_draft(opponent_offer)

func _make_offer() -> void:
    if not negotiation_active or resolved:
        return
    _open_ask()
    if draft_offer <= 0.0:
        _set_draft(deal_value_usd * 0.80)
    elif player_offer > 0.0 and is_equal_approx(draft_offer, player_offer):
        # Pressing again without typing a new number raises your offer a step.
        _set_draft(minf(opponent_offer, player_offer + deal_value_usd * 0.06))
    player_offer = draft_offer
    rounds += 1
    _act("player")
    dialogue.text = "You put [b]%s[/b] on the table for %s." % [_money(player_offer), target_asset_label]
    if player_offer > player_cash_usd:
        dialogue.text += "\n[color=#ffb454]That is more cash than your company has on hand.[/color]"
    var chance := _deal_likelihood(player_offer)
    if _rng.randf() * 100.0 < chance:
        _resolve(true, "offer_accepted" if player_offer < opponent_offer else "ask_met", player_offer, 1)
        return
    _respond_to(player_offer, chance)

## Their answer to a rejected number: move part-way toward you, or walk.
func _respond_to(offer_value: float, chance: float) -> void:
    if chance < 15.0:
        patience -= 1
    if patience <= 0:
        dialogue.text += "\n\n%s closes the folder: \"We're done here.\"" % opponent_name
        _resolve(false, "talks_collapsed", 0.0, -1)
        return
    var floor_price := maxf(offer_value, _reservation_price())
    var step := 0.30 + float(100 - opponent_greed) * 0.002
    opponent_offer = _round_money(maxf(floor_price, opponent_offer - (opponent_offer - offer_value) * step))
    _act("opponent")
    var mood := "considers it" if chance >= 45.0 else ("pushes back" if chance >= 15.0 else "looks insulted")
    dialogue.text += "\n\n%s %s and counters at [b]%s[/b]. Posture: %s. Patience %d/%d." % [opponent_name, mood, _money(opponent_offer), _pressure_band(), patience, PATIENCE_ROUNDS]
    _refresh_offer_state()

func _counter_offer() -> void:
    if not negotiation_active or resolved:
        return
    _open_ask()
    var base := player_offer if player_offer > 0.0 else maxf(draft_offer, deal_value_usd * 0.72)
    _set_draft((base + opponent_offer) * 0.5)
    _make_offer()

func _walk_away() -> void:
    if resolved:
        return
    dialogue.text = "You walk away with your cash and optionality intact."
    _resolve(false, "walked_away", 0.0, 0)

func _pressure_band() -> String:
    var resistance: int = clampi(int(roundf(float(opponent_power + opponent_greed) * 0.50)), 0, 100)
    if resistance >= 75:
        return "HARD"
    if resistance >= 50:
        return "FIRM"
    return "OPEN"

func _resolve(success: bool, outcome: String, final_cost_usd: float, reputation_delta: int) -> void:
    if resolved:
        return

    var success_state: bool = success
    var outcome_state: String = outcome
    var cost_state: float = maxf(0.0, final_cost_usd)
    var rep_state: int = reputation_delta

    if success_state and cost_state > player_cash_usd:
        success_state = false
        outcome_state = "insufficient_cash"
        cost_state = 0.0
        rep_state = 0

    resolved = true
    negotiation_active = false
    _set_buttons_disabled(true)

    last_result = {
        "success": success_state,
        "outcome": outcome_state,
        "final_cost_usd": cost_state,
        "reputation_delta": rep_state,
        "reward_mw": reward_mw,
        "reward_machines": int(_context.get("reward_machines", 0)),
        "reward_efficiency_bonus": float(_context.get("reward_efficiency_bonus", 0.0)),
        "deal_type": String(_context.get("deal_type", "rival_capacity")),
        "source_kind": String(_context.get("source_kind", "mining_company")),
        "computer_company_id": String(_context.get("computer_company_id", "")),
        "deal_label": deal_label,
        "target_asset_label": target_asset_label,
        "rival_idx": rival_idx,
        "opponent_name": opponent_name,
        "opponent_company": opponent_company,
        "rounds": rounds
    }

    if success_state:
        _act("player")
        _act("opponent")
        var saved := opponent_offer - cost_state if opponent_offer > cost_state else 0.0
        result_label.text = "[color=#62ff82][b]DEAL CLOSED[/b][/color]  %s for %s%s\nPress ESC to return to the district." % [
            target_asset_label, _money(cost_state), ("  (%s under their ask)" % _money(saved)) if saved > 0.0 else ""]
    elif outcome_state == "insufficient_cash":
        result_label.text = "[color=#ffb454][b]DEAL STALLED[/b][/color]  The terms exceed available cash.\nPress ESC to return."
    else:
        result_label.text = "[color=#ff6666][b]NO DEAL[/b][/color]  Outcome: %s\nPress ESC to return." % outcome_state.replace("_", " ").to_upper()

    _refresh_offer_state()
    negotiation_finished.emit(last_result.duplicate(true))

func _set_buttons_disabled(disabled_state: bool) -> void:
    make_offer_button.disabled = disabled_state
    counter_button.disabled = disabled_state
    walk_away_button.disabled = disabled_state
    if offer_input != null:
        offer_input.editable = not disabled_state

func _refresh_offer_state() -> void:
    var offer_text: String = "--" if player_offer <= 0.0 else _money(player_offer)
    var ask_text: String = "--" if opponent_offer <= 0.0 else _money(opponent_offer)
    offer_state_label.text = "YOUR LAST %s   //   THEIR ASK %s" % [offer_text, ask_text]
    var probe := draft_offer if draft_offer > 0.0 else (player_offer if player_offer > 0.0 else deal_value_usd * 0.80)
    var chance := _deal_likelihood(probe)
    success_meter.value = chance
    if meter_fill != null:
        var bad := Color(0.95, 0.30, 0.25)
        var mid := Color(1.0, 0.76, 0.25)
        var good := Color(0.35, 1.0, 0.5)
        meter_fill.bg_color = bad.lerp(mid, chance / 50.0) if chance < 50.0 else mid.lerp(good, (chance - 50.0) / 50.0)
    if likelihood_label != null:
        likelihood_label.text = "DEAL LIKELIHOOD AT %s:  %.0f%%" % [_money(probe), chance]
        likelihood_label.add_theme_color_override("font_color", meter_fill.bg_color if meter_fill != null else Color.WHITE)
    make_offer_button.text = "PUT %s ON THE TABLE" % _money(probe) if not resolved else "PUT IT ON THE TABLE"
    pressure_label.text = "LEVERAGE %d/100  •  REP %d/100  •  PATIENCE %d/%d  •  CASH %s  •  TARGET %s" % [player_leverage, player_reputation, patience, PATIENCE_ROUNDS, _money(player_cash_usd), target_asset_label]

func _round_money(value: float) -> float:
    return roundf(value / 100.0) * 100.0

func _money(value: float) -> String:
    var whole := int(roundf(value))
    var text := str(absi(whole))
    var out := ""
    while text.length() > 3:
        out = "," + text.substr(text.length() - 3) + out
        text = text.substr(0, text.length() - 3)
    return "$" + text + out

func _input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        if not resolved:
            _resolve(false, "walked_away", 0.0, 0)
        scene_closed.emit(last_result.duplicate(true))
        get_viewport().set_input_as_handled()
        queue_free()

func debug_force_open() -> void:
    intro_anim.stop()
    intro_title.visible = false
    background.modulate = Color.WHITE
    player_card.modulate = Color.WHITE
    opponent_card.modulate = Color.WHITE
    negotiation_panel.visible = true
    negotiation_panel.modulate = Color.WHITE
    negotiation_active = true
    offset = Vector2.ZERO
    _open_ask()
    dialogue.text = "[b]NEGOTIATION OPEN[/b]  %s opens at [b]%s[/b]." % [opponent_name, _money(opponent_offer)]
    _refresh_offer_state()

func debug_type_offer(text: String) -> void:
    offer_input.text = text
    _on_offer_typed(text)

func debug_ready() -> bool:
    return (
        is_instance_valid(dialogue)
        and is_instance_valid(success_meter)
        and is_instance_valid(make_offer_button)
        and is_instance_valid(counter_button)
        and is_instance_valid(walk_away_button)
        and is_instance_valid(intro_anim)
        and is_instance_valid(offer_input)
        and is_instance_valid(player_portrait) and player_portrait.texture != null
        and is_instance_valid(opponent_portrait) and opponent_portrait.texture != null
    )

func debug_snapshot() -> Dictionary:
    return {
        "active": negotiation_active,
        "resolved": resolved,
        "player_offer": player_offer,
        "opponent_offer": opponent_offer,
        "draft_offer": draft_offer,
        "likelihood": _deal_likelihood(draft_offer),
        "meter": float(success_meter.value) if is_instance_valid(success_meter) else 0.0,
        "patience": patience,
        "opponent": opponent_name,
        "company": opponent_company,
        "deal": deal_label,
        "target": target_asset_label,
        "result": last_result.duplicate(true)
    }
