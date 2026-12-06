extends CanvasLayer
class_name HashRaceNegotiationScene

# Battle-style negotiation. The counterparty stands front-on at the upper right
# with their info card at the top left; your negotiator is seen from behind at
# the lower left with your card at the right; dialogue runs in the classic
# bordered box along the bottom with the command menu beside it.
#
# Deal logic (offers, counters, success scoring and results) is unchanged and
# synchronous; the presentation layer only animates what has been decided.

signal negotiation_finished(result: Dictionary)
signal scene_closed(result: Dictionary)

const CharacterCustomization = preload("res://scripts/character_customization.gd")
const Palettes = preload("res://scripts/character_palettes.gd")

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
var last_result: Dictionary = {}
var _context: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _type_tween: Tween

const INK := Color("1f2a33")
const PAPER := Color("f6f2e4")
const RULE := Color("2a3440")

@onready var background: ColorRect = $Background
@onready var stage: HashRaceNegotiationStage = $BattleStage
@onready var intro_anim: AnimationPlayer = $IntroAnimation
@onready var intro_title: Label = $IntroTitle
@onready var player_card: PanelContainer = $PlayerCard
@onready var opponent_card: PanelContainer = $OpponentCard
@onready var player_tag_label: Label = $PlayerCard/Margin/VBox/PlayerTag
@onready var player_name_label: Label = $PlayerCard/Margin/VBox/PlayerName
@onready var player_stat_label: Label = $PlayerCard/Margin/VBox/PlayerStat
@onready var player_flavor_label: Label = $PlayerCard/Margin/VBox/PlayerFlavor
@onready var player_meter: ProgressBar = $PlayerCard/Margin/VBox/MeterRow/PlayerMeter
@onready var opponent_tag_label: Label = $OpponentCard/Margin/VBox/OpponentTag
@onready var opponent_name_label: Label = $OpponentCard/Margin/VBox/OpponentName
@onready var opponent_stat_label: Label = $OpponentCard/Margin/VBox/OpponentStat
@onready var opponent_flavor_label: Label = $OpponentCard/Margin/VBox/OpponentFlavor
@onready var opponent_meter: ProgressBar = $OpponentCard/Margin/VBox/MeterRow/OpponentMeter
@onready var negotiation_panel: PanelContainer = $NegotiationPanel
@onready var command_panel: PanelContainer = $NegotiationPanel/Margin/Layout/CommandPanel
@onready var deal_label_node: Label = $NegotiationPanel/Margin/Layout/VBox/StatusRow/DealLabel
@onready var offer_state_label: Label = $NegotiationPanel/Margin/Layout/VBox/StatusRow/OfferState
@onready var pressure_label: Label = $NegotiationPanel/Margin/Layout/VBox/PressureLabel
@onready var dialogue: RichTextLabel = $NegotiationPanel/Margin/Layout/VBox/DialogueBox
@onready var result_label: RichTextLabel = $NegotiationPanel/Margin/Layout/VBox/ResultLabel
@onready var footer_label: Label = $NegotiationPanel/Margin/Layout/VBox/Footer
@onready var success_meter: ProgressBar = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/ChanceRow/SuccessMeter
@onready var make_offer_button: Button = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/OfferBox/MakeOfferButton
@onready var counter_button: Button = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/OfferBox/CounterOfferButton
@onready var size_up_button: Button = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/OfferBox/SizeUpButton
@onready var walk_away_button: Button = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/OfferBox/WalkAwayButton

func configure(context_data: Dictionary) -> void:
    _context = context_data.duplicate(true)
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
    _style_ui()
    _connect_buttons()
    _apply_context_to_ui()
    stage.set_looks(_player_look(), _opponent_look())
    _build_intro_animation()
    call_deferred("_play_intro")

# ---------------------------------------------------------------------------
# Look and feel
# ---------------------------------------------------------------------------

func _box(bg: Color, border: Color, width: int, radius: int, shadow: bool = true) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.border_color = border
    box.set_border_width_all(width)
    box.set_corner_radius_all(radius)
    if shadow:
        box.shadow_color = Color(0, 0, 0, 0.35)
        box.shadow_size = 6
        box.shadow_offset = Vector2(4, 5)
    return box

func _style_ui() -> void:
    background.color = Color("0b1016")
    var card := _box(PAPER, RULE, 4, 10)
    opponent_card.add_theme_stylebox_override("panel", card)
    player_card.add_theme_stylebox_override("panel", card.duplicate())
    var panel := _box(PAPER, RULE, 5, 12)
    panel.expand_margin_left = 0
    negotiation_panel.add_theme_stylebox_override("panel", panel)
    command_panel.add_theme_stylebox_override("panel", _box(Color("ece6d2"), Color("4a5a66"), 3, 8, false))
    for label in [opponent_name_label, player_name_label]:
        label.add_theme_color_override("font_color", INK)
    for label in [opponent_tag_label, player_tag_label]:
        label.add_theme_color_override("font_color", Color("6b7a86"))
    for label in [opponent_stat_label, player_stat_label, opponent_flavor_label, player_flavor_label, deal_label_node, offer_state_label, pressure_label, footer_label]:
        label.add_theme_color_override("font_color", Color("3c4a56"))
    for node in [$OpponentCard/Margin/VBox/MeterRow/MeterLabel, $PlayerCard/Margin/VBox/MeterRow/MeterLabel, $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/ChanceRow/ChanceLabel]:
        (node as Label).add_theme_color_override("font_color", Color("b2552c"))
    dialogue.add_theme_color_override("default_color", INK)
    result_label.add_theme_color_override("default_color", INK)
    intro_title.add_theme_color_override("font_color", Color("f6f2e4"))
    intro_title.add_theme_color_override("font_outline_color", Color("1f2a33"))
    intro_title.add_theme_constant_override("outline_size", 12)
    for meter in [opponent_meter, player_meter, success_meter]:
        meter.add_theme_stylebox_override("background", _box(Color("2e3a44"), Color("1a2229"), 2, 6, false))
    _paint_meter(player_meter)
    _paint_meter(opponent_meter)
    _paint_meter(success_meter)
    for button in [make_offer_button, counter_button, size_up_button, walk_away_button]:
        var normal := _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 6, false)
        var focus := _box(Color("d9e8de"), Color("2f8a52"), 2, 6, false)
        button.add_theme_stylebox_override("normal", normal)
        button.add_theme_stylebox_override("hover", focus)
        button.add_theme_stylebox_override("pressed", focus)
        button.add_theme_stylebox_override("focus", focus)
        button.add_theme_stylebox_override("disabled", normal)
        button.add_theme_color_override("font_color", INK)
        button.add_theme_color_override("font_hover_color", INK)
        button.add_theme_color_override("font_focus_color", INK)
        button.add_theme_color_override("font_pressed_color", INK)
        button.add_theme_color_override("font_disabled_color", Color("9aa4aa"))
        button.add_theme_font_size_override("font_size", 22)
        button.focus_entered.connect(_refresh_cursor)
        button.mouse_entered.connect(func() -> void: if not button.disabled: button.grab_focus())

func _paint_meter(meter: ProgressBar) -> void:
    var v := meter.value / maxf(meter.max_value, 1.0)
    var c := Color("3fcf6a") if v > 0.5 else (Color("f2c230") if v > 0.2 else Color("e8503a"))
    meter.add_theme_stylebox_override("fill", _box(c, c.darkened(0.25), 2, 6, false))

func _refresh_cursor() -> void:
    var labels := {make_offer_button: "OFFER", counter_button: "COUNTER", size_up_button: "SIZE UP", walk_away_button: "WALK AWAY"}
    for button in labels:
        var b := button as Button
        b.text = ("▶ " if b.has_focus() else "   ") + String(labels[button])

func _player_look() -> Dictionary:
    if _context.has("player_look"):
        return Dictionary(_context["player_look"])
    # Standalone use: fall back to the choices made on the start screen.
    var tree := get_tree()
    var state := {}
    var metas := {"skin_tone_idx": "skin_tone", "hair_style_idx": "hair_style", "hair_color_idx": "hair_color",
        "suit_color_idx": "suit_color", "scouter_color_idx": "scouter_color"}
    for key in metas:
        var meta := "hashrace_character_" + String(metas[key])
        if tree != null and tree.has_meta(meta):
            state[key] = int(tree.get_meta(meta))
    return CharacterCustomization.look_for(state)

func _opponent_look() -> Dictionary:
    if _context.has("opponent_look"):
        return Dictionary(_context["opponent_look"])
    # Unknown counterparties get a stable member of the generic cast.
    var pool: Array = []
    for person in Palettes.NPC_CAST:
        if String(person["key"]) == "":
            pool.append(person)
    var pick: Dictionary = pool[absi(opponent_name.hash()) % pool.size()]
    return {"skin": pick["skin"], "hair_style": pick["hair_style"], "hair_color": pick["hair_color"],
        "armor": pick["armor"], "accent": pick["accent"], "lens": pick["lens"], "hat": pick["hat"]}

# ---------------------------------------------------------------------------

func _connect_buttons() -> void:
    make_offer_button.pressed.connect(Callable(self, "_make_offer"))
    counter_button.pressed.connect(Callable(self, "_counter_offer"))
    size_up_button.pressed.connect(Callable(self, "_size_up"))
    walk_away_button.pressed.connect(Callable(self, "_walk_away"))

func _apply_context_to_ui() -> void:
    player_name_label.text = player_company
    player_stat_label.text = "REP %d  //  LEVERAGE %d" % [player_reputation, player_leverage]
    player_flavor_label.text = "CASH %s" % _money(player_cash_usd)
    player_meter.value = float(player_leverage)
    var counterparty_role := String(_context.get("counterparty_role", "RIVAL MINER"))
    opponent_tag_label.text = "COUNTERPARTY // %s" % counterparty_role
    opponent_name_label.text = opponent_name
    opponent_stat_label.text = "%s  //  POWER %d  //  GREED %d" % [opponent_company, opponent_power, opponent_greed]
    opponent_flavor_label.text = "POSTURE %s" % _pressure_band()
    deal_label_node.text = deal_label
    pressure_label.text = "TARGET %s" % target_asset_label
    dialogue.text = ""
    result_label.text = ""
    success_meter.value = 0.0
    _refresh_offer_state()
    _refresh_cursor()

func _build_intro_animation() -> void:
    if intro_anim.has_animation(&"intro"):
        return
    var animation: Animation = Animation.new()
    animation.length = 0.72
    var title_track: int = animation.add_track(Animation.TYPE_VALUE)
    animation.track_set_path(title_track, NodePath("IntroTitle:modulate"))
    animation.track_insert_key(title_track, 0.0, Color(1.0, 1.0, 1.0, 0.0))
    animation.track_insert_key(title_track, 0.16, Color(1.0, 1.0, 1.0, 1.0))
    animation.track_insert_key(title_track, 0.56, Color(1.0, 1.0, 1.0, 1.0))
    animation.track_insert_key(title_track, 0.72, Color(1.0, 1.0, 1.0, 0.0))
    var library: AnimationLibrary = AnimationLibrary.new()
    library.add_animation(&"intro", animation)
    intro_anim.add_animation_library(&"", library)

func _play_intro() -> void:
    negotiation_active = false
    negotiation_panel.visible = false
    intro_title.visible = true
    intro_title.modulate = Color(1, 1, 1, 0)
    opponent_card.modulate = Color(1, 1, 1, 0)
    player_card.modulate = Color(1, 1, 1, 0)
    # Battle transition: stripes close, title flashes, stripes open on the
    # stage while both negotiators slide into place.
    stage.wipe = 0.0
    stage.opponent_slide = 1.0
    stage.player_slide = 1.0
    var close := create_tween()
    close.tween_property(stage, "wipe", 1.0, 0.30)
    intro_anim.play(&"intro")
    await intro_anim.animation_finished
    intro_title.visible = false
    var open := create_tween()
    open.set_parallel(true)
    open.tween_property(stage, "wipe", 0.0, 0.26)
    open.tween_property(stage, "opponent_slide", 0.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    open.tween_property(stage, "player_slide", 0.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    await open.finished
    _screen_shake()
    _slide_in_card(opponent_card, Vector2(-80.0, 0.0))
    _slide_in_card(player_card, Vector2(80.0, 0.0))
    negotiation_panel.visible = true
    negotiation_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
    var panel_tween: Tween = create_tween()
    panel_tween.tween_property(negotiation_panel, "modulate", Color.WHITE, 0.14)
    negotiation_active = true
    _say("[b]NEGOTIATION OPEN[/b]\n%s of %s wants to talk terms! On the table: %s." % [opponent_name, opponent_company, target_asset_label])
    _refresh_offer_state()
    make_offer_button.grab_focus()

func _slide_in_card(card: Control, from: Vector2) -> void:
    var target := card.position
    card.position = target + from
    card.modulate = Color(1, 1, 1, 0)
    var t := create_tween()
    t.set_parallel(true)
    t.tween_property(card, "position", target, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    t.tween_property(card, "modulate", Color.WHITE, 0.18)

func _screen_shake() -> void:
    var shake: Tween = create_tween()
    shake.tween_property(self, "offset", Vector2(7.0, -5.0), 0.04).from(Vector2.ZERO)
    shake.tween_property(self, "offset", Vector2(-5.0, 4.0), 0.04)
    shake.tween_property(self, "offset", Vector2.ZERO, 0.05)

## Dialogue appears letter by letter; the full text is set immediately so the
## game state (and anything reading it) never waits on the animation.
func _say(text: String, append: bool = false) -> void:
    if append:
        dialogue.text += text
    else:
        dialogue.text = text
    if _type_tween != null and _type_tween.is_valid():
        _type_tween.kill()
    var total := dialogue.get_total_character_count()
    var start := 0 if not append else maxi(0, total - text.length())
    dialogue.visible_characters = start
    _type_tween = create_tween()
    _type_tween.tween_property(dialogue, "visible_characters", total, clampf(float(total - start) / 90.0, 0.12, 0.9))
    _type_tween.finished.connect(func() -> void: dialogue.visible_characters = -1)

func _lunge(side: String) -> void:
    var t := create_tween()
    var prop := "player_lunge" if side == "player" else "opponent_lunge"
    var pose_prop := "player_pose" if side == "player" else "opponent_pose"
    stage.set(pose_prop, 2)
    t.tween_property(stage, prop, 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    t.tween_property(stage, prop, 0.0, 0.18)
    t.tween_callback(func() -> void: stage.set(pose_prop, 0))
    var target_flash := "opponent_flash" if side == "player" else "player_flash"
    var f := create_tween()
    f.tween_interval(0.08)
    f.tween_property(stage, target_flash, 1.0, 0.03)
    f.tween_property(stage, target_flash, 0.0, 0.10)
    f.tween_property(stage, target_flash, 0.8, 0.03)
    f.tween_property(stage, target_flash, 0.0, 0.12)

# ---------------------------------------------------------------------------
# Deal logic (unchanged rules)
# ---------------------------------------------------------------------------

func _make_offer() -> void:
    if not negotiation_active or resolved:
        return
    if player_offer <= 0.0:
        player_offer = _round_money(deal_value_usd * 0.72)
    else:
        player_offer = _round_money(minf(deal_value_usd * 1.08, player_offer + deal_value_usd * 0.06))

    _say("You put %s on the table for %s." % [_money(player_offer), target_asset_label])
    _lunge("player")
    stage.popup("player", _money(player_offer), Color("8dffad"))
    var success_score: float = _calculate_success(player_offer, true)
    if success_score >= 67.0:
        _resolve(true, "offer_accepted", player_offer, 1)
        return

    _issue_counter()
    _refresh_offer_state()

func _counter_offer() -> void:
    if not negotiation_active or resolved:
        return
    if player_offer <= 0.0:
        player_offer = _round_money(deal_value_usd * 0.72)
    if opponent_offer <= 0.0:
        _issue_counter()
        if resolved:
            return

    player_offer = _round_money((player_offer + opponent_offer) * 0.50)
    _say("You counter at %s and ask %s to close the gap." % [_money(player_offer), opponent_name])
    _lunge("player")
    stage.popup("player", _money(player_offer), Color("8dffad"))
    var success_score: float = _calculate_success(player_offer, true)
    if success_score >= 62.0 or player_offer >= opponent_offer * 0.93:
        _resolve(true, "counter_accepted", player_offer, 1)
        return

    opponent_offer = _round_money(maxf(player_offer, opponent_offer - deal_value_usd * 0.04))
    _say("\n%s moves only slightly: %s." % [opponent_name, _money(opponent_offer)], true)
    _opponent_reply()
    _refresh_offer_state()

func _issue_counter() -> void:
    opponent_offer = _round_money(deal_value_usd * (0.92 + float(opponent_greed) * 0.003))
    if player_offer >= opponent_offer * 0.94:
        _resolve(true, "offer_accepted", player_offer, 1)
        return
    _say("\n%s counters at %s. Their posture is %s." % [opponent_name, _money(opponent_offer), _pressure_band()], true)
    _opponent_reply()
    _refresh_offer_state()

func _opponent_reply() -> void:
    var t := create_tween()
    t.tween_interval(0.34)
    t.tween_callback(func() -> void:
        _lunge("opponent")
        stage.popup("opponent", _money(opponent_offer), Color("ffb36b")))

## Read the room: costs nothing and changes nothing, but tells you where they stand.
func _size_up() -> void:
    if not negotiation_active or resolved:
        return
    var expected_ask := _round_money(deal_value_usd * (0.92 + float(opponent_greed) * 0.003))
    var read := _calculate_success(player_offer if player_offer > 0.0 else deal_value_usd * 0.72, false)
    var tell := "They look ready to deal." if read >= 60.0 else ("They are listening, but want more." if read >= 40.0 else "They are dug in.")
    _say("You size up %s. Posture %s, power %d, greed %d. Expect an ask near %s. %s" % [opponent_name, _pressure_band(), opponent_power, opponent_greed, _money(expected_ask), tell])

func _walk_away() -> void:
    if resolved:
        return
    _say("You walk away with your cash and optionality intact.")
    var t := create_tween()
    t.tween_property(stage, "player_slide", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    _resolve(false, "walked_away", 0.0, 0)

func _calculate_success(offer_value: float, include_random: bool) -> float:
    var fair_value: float = maxf(1.0, deal_value_usd)
    var offer_ratio: float = clampf(offer_value / fair_value, 0.0, 1.35)
    var noise: float = _rng.randf_range(-8.0, 8.0) if include_random else 0.0
    var score: float = offer_ratio * 50.0
    score += float(player_reputation) * 0.28
    score += float(player_leverage) * 0.22
    score -= float(opponent_greed) * 0.25
    score -= float(opponent_power) * 0.18
    score += noise
    return clampf(score, 0.0, 100.0)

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
        "opponent_company": opponent_company
    }

    if success_state:
        result_label.text = "[color=#1f8a45][b]DEAL CLOSED![/b][/color]  %s for %s  •  ESC to return" % [target_asset_label, _money(cost_state)]
        var party := create_tween()
        party.tween_property(stage, "celebrate", 1.4, 1.2).from(0.01)
        opponent_meter.value = 0.0
        _paint_meter(opponent_meter)
    elif outcome_state == "insufficient_cash":
        result_label.text = "[color=#b5651d][b]DEAL STALLED[/b][/color]  The terms exceed available cash  •  ESC to return"
        var sag := create_tween()
        sag.tween_property(stage, "player_flash", 0.6, 0.06)
        sag.tween_property(stage, "player_flash", 0.0, 0.2)
    else:
        result_label.text = "[color=#c0392b][b]NO DEAL[/b][/color]  %s  •  ESC to return" % outcome_state.replace("_", " ").to_upper()

    _refresh_offer_state()
    negotiation_finished.emit(last_result.duplicate(true))

func _set_buttons_disabled(disabled_state: bool) -> void:
    make_offer_button.disabled = disabled_state
    counter_button.disabled = disabled_state
    size_up_button.disabled = disabled_state
    walk_away_button.disabled = disabled_state

func _refresh_offer_state() -> void:
    var parts: Array[String] = []
    if player_offer > 0.0:
        parts.append("YOUR OFFER %s" % _money(player_offer))
    if opponent_offer > 0.0:
        parts.append("THEIR ASK %s" % _money(opponent_offer))
    offer_state_label.text = "   //   ".join(parts) if not parts.is_empty() else "FAIR VALUE ~%s" % _money(deal_value_usd)
    var probe_offer: float = player_offer if player_offer > 0.0 else deal_value_usd * 0.72
    var estimate: float = _calculate_success(probe_offer, false)
    success_meter.value = estimate
    if not resolved or not bool(last_result.get("success", false)):
        var resolve_tween := create_tween()
        resolve_tween.tween_property(opponent_meter, "value", clampf(100.0 - estimate, 4.0, 100.0), 0.35)
        resolve_tween.tween_callback(func() -> void: _paint_meter(opponent_meter))
    _paint_meter(success_meter)
    pressure_label.text = "LEVERAGE %d/100  •  REP %d/100  •  DEAL READ %.0f/100  •  TARGET %s" % [player_leverage, player_reputation, estimate, target_asset_label]

func _round_money(value: float) -> float:
    return roundf(value / 100.0) * 100.0

func _money(value: float) -> String:
    var whole := int(roundf(value))
    var text := str(absi(whole))
    var grouped := ""
    while text.length() > 3:
        grouped = "," + text.substr(text.length() - 3) + grouped
        text = text.substr(0, text.length() - 3)
    return ("-" if whole < 0 else "") + "$" + text + grouped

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
    stage.wipe = 0.0
    stage.opponent_slide = 0.0
    stage.player_slide = 0.0
    negotiation_panel.visible = true
    negotiation_panel.modulate = Color.WHITE
    negotiation_active = true
    offset = Vector2.ZERO
    dialogue.text = "[b]NEGOTIATION OPEN[/b] // DEBUG"
    _refresh_offer_state()

func debug_ready() -> bool:
    return (
        is_instance_valid(dialogue)
        and is_instance_valid(success_meter)
        and is_instance_valid(make_offer_button)
        and is_instance_valid(counter_button)
        and is_instance_valid(walk_away_button)
        and is_instance_valid(intro_anim)
        and is_instance_valid(stage)
    )

func debug_snapshot() -> Dictionary:
    return {
        "active": negotiation_active,
        "resolved": resolved,
        "player_offer": player_offer,
        "opponent_offer": opponent_offer,
        "meter": float(success_meter.value) if is_instance_valid(success_meter) else 0.0,
        "opponent": opponent_name,
        "company": opponent_company,
        "deal": deal_label,
        "target": target_asset_label,
        "characters": stage.player_texture != null and stage.opponent_texture != null,
        "result": last_result.duplicate(true)
    }
