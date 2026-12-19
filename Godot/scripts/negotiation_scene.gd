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
var _history: Array[String] = []
var patience: int = 10
var patience_max: int = 10
var talk_count: int = 0
var counter_count: int = 0
var final_offer_made: bool = false
var position_score: float = 0.0
var position_band: String = "STABLE"
var position_reason: String = ""
var fire_sale_price: float = 0.0

# Lines are game-flavoured corporate speak. {name} {company} {target} {you}
# {ask} {amount} are filled in when spoken.
const UNSOLICITED_OPENERS := [
    "{name} here, {company}. Got a sec? We're seeing real synergies between our roadmap and your hashrate goals. We want to do a partnership.",
    "Hey! {name} from {company}. We'd love to explore a strategic supply partnership. New iron, better efficiency, win-win.",
    "Quick touch base: {company} has allocation opening up and we see you as an anchor customer. Can we align on terms?",
    "{name}, {company}. I'll keep it high level: we think {target} is a needle-mover for you, and we're ready to move fast.",
]
const MEETING_OPENERS := [
    "Thanks for reaching out. {company} is open to a partnership if the numbers move the needle for both sides.",
    "Let's circle back on {target}. We're bullish on this, but the deal has to respect the value we bring.",
    "Appreciate you taking the meeting. Let's put some wood behind the arrow and find a number.",
    "Happy to explore this. {company} likes long-term partners, not one-off transactions.",
]
const ASK_LINES := [
    "Our number for this is {ask}. That's already a best-in-class rate.",
    "We're anchored at {ask}. It reflects real value at this point in the cycle.",
    "To get this across the finish line we need {ask}.",
]
const PITCH_LINES := [
    "You pitch the long game: steady volume, on-time payments, and a reference customer they can brag about.",
    "You walk them through your growth roadmap and how this deal scales with it.",
    "You mention the other options on your desk and that you can sign this week.",
    "You frame it as a pilot: fair price now, more business next quarter.",
    "You point to your uptime numbers. Partners who bet on you look smart.",
]
const TALK_WIN_LINES := [
    "Fair point. We can sharpen the pencil: {ask}.",
    "Okay, we hear you. Let's meet you partway at {ask}.",
    "That's a compelling value prop. We'll take a haircut: {ask}.",
    "Let me take that offline... done. We can do {ask}.",
]
const TALK_LOSE_LINES := [
    "With respect, that doesn't move the needle. We're holding at {ask}.",
    "Love the energy, but our board won't sign off below {ask}.",
    "We've heard that pitch before. {ask} stands.",
    "Let's not boil the ocean here. {ask} is where we are.",
]
const FLOOR_LINES := [
    "We're already at our floor. {ask} is as low as this goes.",
    "There's no more juice to squeeze. {ask}, or we park it.",
]
const OFFER_LINES := [
    "You counter at {amount}.",
    "You slide {amount} across the table.",
    "You put {amount} on the table and wait.",
]
const COUNTER_LINES := [
    "Closer. We can come down to {ask}, but you need to meet us.",
    "We're aligned on direction, not on price. Counter at {ask}.",
    "Directionally good. Let's land the plane at {ask}.",
]
const LOWBALL_LINES := [
    "{amount}? Let's be serious. That's not a counter, that's a nonstarter.",
    "That number is off-strategy for us. Let's not waste each other's cycles.",
    "{amount} is a hard pass. You're testing our patience.",
]
const FINAL_LINES := [
    "Let's be transparent: {ask} is our best and final. Take it or we walk.",
    "I'm out of runway. {ask}, final offer.",
]
const WALKOUT_LINES := [
    "We're going to pass for now. Circle back when the numbers make sense.",
    "This isn't a fit. We'll take our capacity elsewhere.",
]
const ACCEPT_LINES := [
    "Done. Let's put pen to paper. Great doing business, {you}.",
    "That works. Looking forward to a long, mutually beneficial partnership.",
    "Deal. I'll have legal send paper over within the hour.",
]
# Position-specific lines. A struggling company needs the deal; a dominant
# one doesn't, and talks like it.
const DISTRESSED_OPENERS := [
    "Thanks for coming. I'll be candid: it's been a tough quarter at {company}. We're motivated to get {target} done.",
    "Let's skip the slide deck. {company} needs to close something this month, and you might be the right partner.",
    "We're rightsizing at {company}. That means there's value on the table for a buyer who can move fast.",
]
const STRONG_OPENERS := [
    "{company} is having a record quarter, so I'll be brief. We have options. Convince me you're one of them.",
    "Demand for {target} is through the roof. We're taking meetings, not begging for them.",
    "We're the market leader here. If you want {target}, you'll pay leader pricing.",
]
const DISTRESSED_TALK_WIN := [
    "Fine. We need to close this quarter. {ask}.",
    "You drive a hard bargain, and we can't afford to lose this one. {ask}.",
    "Okay. Our CFO will hate it, but {ask}.",
]
const STRONG_TALK_LOSE := [
    "We don't need this deal. {ask}, or we move on.",
    "There's a line of buyers behind you. {ask} stands.",
    "Cute pitch. The price is {ask}.",
]
const PLAYER_WALK_LINES := [
    "You thank them for their time and walk away with your cash and optionality intact.",
    "You close your notebook. Not this time.",
]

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
## v0.209 A player contract: the salary typed is per year, so the screen
## also shows what the whole deal is worth (years x salary + the bonus).
var contract_years := 0
var contract_bonus_rate := 0.0
## v0.210 The term can be changed at the table: −/+ asks the world for the
## person's number at the new length (context "contract_ask").
var contract_min_years := 1
var contract_max_years := 20
var term_label: Label

@onready var offer_state_label: Label = $NegotiationPanel/Margin/Layout/VBox/StatusRow/OfferState
@onready var pressure_label: Label = $NegotiationPanel/Margin/Layout/VBox/PressureLabel
@onready var dialogue: RichTextLabel = $NegotiationPanel/Margin/Layout/VBox/DialogueBox
@onready var result_label: RichTextLabel = $NegotiationPanel/Margin/Layout/VBox/ResultLabel
@onready var footer_label: Label = $NegotiationPanel/Margin/Layout/VBox/Footer
@onready var success_meter: ProgressBar = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/ChanceRow/SuccessMeter
@onready var make_offer_button: Button = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/OfferBox/MakeOfferButton
@onready var counter_button: Button = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/OfferBox/CounterOfferButton
@onready var amount_input: LineEdit = $NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/AmountRow/AmountInput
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
    contract_years = int(context_data.get("contract_years", 0))
    contract_bonus_rate = float(context_data.get("contract_bonus_rate", 0.0))
    contract_min_years = int(context_data.get("contract_min_years", 1))
    contract_max_years = int(context_data.get("contract_max_years", 20))
    rival_idx = int(context_data.get("rival_idx", rival_idx))
    position_score = clampf(float(context_data.get("position_score", 0.0)), -1.0, 1.0)
    position_band = String(context_data.get("position_band", "STABLE"))
    position_reason = String(context_data.get("position_reason", ""))
    fire_sale_price = float(context_data.get("fire_sale_price", 0.0))

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _rng.randomize()
    _style_ui()
    _connect_buttons()
    _apply_context_to_ui()
    stage.set_looks(_player_look(), _opponent_look())
    _build_intro_animation()
    _add_close_button()
    call_deferred("_play_intro")

## Top-right X: same as Esc (walks away if the deal is still open).
func _add_close_button() -> void:
    var close := Button.new()
    close.name = "V197CloseButton"
    close.text = "X"
    close.tooltip_text = "Close (Esc)"
    close.focus_mode = Control.FOCUS_NONE
    close.add_theme_font_size_override("font_size", 18)
    close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    close.offset_left = -46.0
    close.offset_right = -10.0
    close.offset_top = 10.0
    close.offset_bottom = 46.0
    close.pressed.connect(close_screen)
    add_child(close)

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
    var input_box := _box(Color("fffdf4"), Color("4a5a66"), 2, 6, false)
    input_box.content_margin_left = 10.0
    amount_input.add_theme_stylebox_override("normal", input_box)
    var input_focus := _box(Color("fffdf4"), Color("2f8a52"), 3, 6, false)
    input_focus.content_margin_left = 10.0
    amount_input.add_theme_stylebox_override("focus", input_focus)
    amount_input.add_theme_color_override("font_color", INK)
    amount_input.add_theme_color_override("font_placeholder_color", Color("9aa4aa"))
    amount_input.add_theme_color_override("caret_color", INK)
    ($NegotiationPanel/Margin/Layout/CommandPanel/Margin/VBox/AmountRow/AmountLabel as Label).add_theme_color_override("font_color", Color("b2552c"))
    for button in [make_offer_button, counter_button, walk_away_button]:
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
        button.add_theme_font_size_override("font_size", 19)
        button.focus_entered.connect(_refresh_cursor)
        button.mouse_entered.connect(func() -> void: if not button.disabled: button.grab_focus())

func _paint_meter(meter: ProgressBar) -> void:
    var v := meter.value / maxf(meter.max_value, 1.0)
    var c := Color("3fcf6a") if v > 0.5 else (Color("f2c230") if v > 0.2 else Color("e8503a"))
    meter.add_theme_stylebox_override("fill", _box(c, c.darkened(0.25), 2, 6, false))

func _refresh_cursor() -> void:
    var labels := {make_offer_button: "NEGOTIATE", counter_button: "COUNTER OFFER", walk_away_button: "WALK AWAY"}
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
        "suit_color_idx": "suit_color", "scouter_color_idx": "scouter_color",
        "suit_secondary_idx": "suit_secondary"}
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
    # MakeOfferButton is the NEGOTIATE (talk) command; COUNTER OFFER sends the typed number.
    make_offer_button.pressed.connect(Callable(self, "_negotiate"))
    counter_button.pressed.connect(Callable(self, "_counter_offer"))
    amount_input.text_submitted.connect(func(_t: String) -> void: _counter_offer())
    amount_input.text_changed.connect(func(_t: String) -> void: _refresh_offer_state())
    walk_away_button.pressed.connect(Callable(self, "_walk_away"))

func _apply_context_to_ui() -> void:
    player_name_label.text = player_company
    player_stat_label.text = "REP %d  //  LEVERAGE %d" % [player_reputation, player_leverage]
    player_flavor_label.text = "CASH %s" % _money(player_cash_usd)
    player_meter.value = float(player_leverage)
    var default_role := "HARDWARE SUPPLIER" if String(_context.get("source_kind", "")) == "computer_company" else "RIVAL MINER"
    var counterparty_role := String(_context.get("counterparty_role", default_role))
    opponent_tag_label.text = "COUNTERPARTY // %s" % counterparty_role
    opponent_name_label.text = opponent_name
    opponent_stat_label.text = "%s  //  POWER %d  //  GREED %d" % [opponent_company, opponent_power, opponent_greed]
    opponent_flavor_label.text = "POSTURE %s" % _pressure_band()
    opponent_meter.value = 100.0
    deal_label_node.text = deal_label
    pressure_label.text = "TARGET %s" % target_asset_label
    _build_term_row()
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
    _history.clear()
    var hail := "%s of %s approaches you!" if _is_unsolicited() else "%s of %s sits down to talk terms."
    _history.append("[b]NEGOTIATION OPEN[/b]  " + hail % [opponent_name, opponent_company])
    _start_talks()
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
    var start := 0 if not append else maxi(0, total - _plain_length(text))
    dialogue.visible_characters = start
    _type_tween = create_tween()
    _type_tween.tween_property(dialogue, "visible_characters", total, clampf(float(total - start) / 90.0, 0.12, 0.9))
    _type_tween.finished.connect(func() -> void: dialogue.visible_characters = -1)

func _plain_length(bbcode: String) -> int:
    var re := RegEx.new()
    re.compile("\\[[^\\]]*\\]")
    return re.sub(bbcode, "", true).length()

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
# Deal logic
#
# NEGOTIATE is a talk round: make your case and, depending on your leverage and
# reputation against their greed and power, they shave their ask or lose
# patience. COUNTER OFFER sends the dollar amount typed in the box (prefilled
# with a sensible next number). Patience runs out on stalling and lowballs:
# at one left they give a final offer, at zero they walk out.
# ---------------------------------------------------------------------------

## A strong company opens higher, and higher still if you look like you need
## the deal more than they do. A distressed one opens lower.
func _opening_ask() -> float:
    var multiplier := (0.92 + float(opponent_greed) * 0.003) * (1.0 + 0.12 * position_score)
    if _you_need_it_more():
        multiplier += 0.05
    return _round_money(deal_value_usd * multiplier)

func _floor_price() -> float:
    return _round_money(deal_value_usd * (0.78 + float(opponent_greed) * 0.0025 + float(opponent_power) * 0.001) * (1.0 + 0.15 * position_score))

func _you_need_it_more() -> bool:
    return position_score >= 0.2 and player_cash_usd < deal_value_usd * 1.5

func _you_can_rescue_them() -> bool:
    return position_score <= -0.15 and player_cash_usd >= deal_value_usd * 4.0

func _is_distressed() -> bool:
    return position_band == "DISTRESSED" or position_band == "STRETCHED"

func _is_strong() -> bool:
    return position_band == "STRONG" or position_band == "DOMINANT"

func _start_talks() -> void:
    if opponent_offer > 0.0:
        return
    # Companies that need the deal sit through more rounds.
    # Patience is rated out of 10. Greedy, strong companies start low; those
    # that need the deal (or like you) start high.
    patience_max = 10
    patience = clampi(4 + int((100 - opponent_greed) / 25) + int(player_reputation / 50) - int(roundf(position_score * 2.0)) + (1 if _you_can_rescue_them() else 0), 2, 10)
    opponent_offer = _opening_ask()
    _log(opponent_name, _line(_opening_lines()))
    _log(opponent_name, _line(_bank("ask", ASK_LINES)).format({"ask": _money(opponent_offer)}))
    for note in _context.get("opening_notes", []):
        _log(opponent_name, String(note))
    if fire_sale_price > 0.0:
        _log(opponent_name, "Off the record: our board would sell the whole company, somewhere around %s. Ask me about a merger." % _money(fire_sale_price))
    elif _you_need_it_more():
        _log(opponent_name, "No offense, but with %s in the bank you need this more than we do." % _money(player_cash_usd))
    elif _you_can_rescue_them():
        _log(opponent_name, "A buyer with your balance sheet who can close fast? We'll be flexible.")
    _refresh_amount_suggestion()

func _is_unsolicited() -> bool:
    return String(_context.get("source_kind", "")) == "computer_company" or bool(_context.get("unsolicited", false))

func _opening_lines() -> Array:
    var vars := {"name": opponent_name, "company": opponent_company, "target": target_asset_label, "you": player_company}
    var bank: Array = UNSOLICITED_OPENERS if _is_unsolicited() else MEETING_OPENERS
    if _is_distressed():
        bank = DISTRESSED_OPENERS
    elif _is_strong():
        bank = STRONG_OPENERS
    bank = _bank("openers", bank)
    var out: Array = []
    for line in bank:
        out.append(String(line).format(vars))
    return out

## A line bank from the context (e.g. a person negotiating their own contract)
## or the default corporate one.
func _bank(key: String, fallback: Array) -> Array:
    var lines: Dictionary = _context.get("lines", {})
    var custom: Array = lines.get(key, [])
    return custom if not custom.is_empty() else fallback

func _line(bank: Array) -> String:
    return String(bank[_rng.randi_range(0, bank.size() - 1)])

## NEGOTIATE: talk them down without naming a number.
func _negotiate() -> void:
    if not negotiation_active or resolved:
        return
    if opponent_offer <= 0.0:
        _start_talks()
        return
    talk_count += 1
    _log("YOU", _line(_bank("pitch", PITCH_LINES)))
    _lunge("player")
    var chance := 40.0 + float(player_leverage) * 0.35 + float(player_reputation) * 0.20
    chance -= float(opponent_greed) * 0.30 + float(opponent_power) * 0.10
    chance -= float(talk_count - 1) * 12.0
    chance -= position_score * 18.0
    chance += _rng.randf_range(-10.0, 10.0)
    var floor_price := _floor_price()
    if chance >= 50.0 and opponent_offer > floor_price:
        var before := opponent_offer
        opponent_offer = maxf(floor_price, _round_money(opponent_offer - deal_value_usd * _rng.randf_range(0.03, 0.07)))
        _opponent_says(_line(_bank("talk_win", DISTRESSED_TALK_WIN if _is_distressed() else TALK_WIN_LINES)).format({"ask": _money(opponent_offer)}), "-%s" % _money(before - opponent_offer), Color("8dffad"))
    else:
        patience -= 1
        var bank: Array = _bank("floor", FLOOR_LINES) if opponent_offer <= floor_price else _bank("talk_lose", STRONG_TALK_LOSE if _is_strong() else TALK_LOSE_LINES)
        _opponent_says(_line(bank).format({"ask": _money(opponent_offer)}), "PATIENCE -1", Color("ffb36b"))
    _after_round()

## COUNTER OFFER: send the number in the box.
func _counter_offer() -> void:
    if not negotiation_active or resolved:
        return
    var amount := _typed_amount()
    if amount <= 0.0:
        amount = _suggested_amount()
    if amount > player_cash_usd and player_cash_usd > 0.0 and opponent_offer > 0.0 and amount <= opponent_offer:
        _log("YOU", "(You only have %s on hand. That number would bounce.)" % _money(player_cash_usd))
        return
    _submit_offer(amount)

## Quick offer at the suggested number (used by keyboard shortcuts and proofs).
func _make_offer() -> void:
    if not negotiation_active or resolved:
        return
    _submit_offer(_suggested_amount())

func _submit_offer(amount: float) -> void:
    _start_talks()
    amount = maxf(100.0, _round_money(amount))
    player_offer = amount
    _log("YOU", _line(OFFER_LINES).format({"amount": _money(amount)}))
    _lunge("player")
    stage.popup("player", _money(amount), Color("8dffad"))
    var outcome := "offer_accepted" if talk_count == 0 and counter_count == 0 else "counter_accepted"
    counter_count += 1
    if amount >= opponent_offer:
        _close(minf(amount, opponent_offer), outcome)
        return
    var floor_price := _floor_price()
    if amount >= opponent_offer * 0.93 or (amount >= floor_price and _calculate_success(amount, true) >= 66.0):
        _close(amount, outcome)
        return
    if amount < opponent_offer * (0.60 + 0.08 * position_score):
        patience -= 2
        _opponent_says(_line(_bank("lowball", LOWBALL_LINES)).format({"amount": _money(amount)}), "PATIENCE -2", Color("ff7a6b"))
    else:
        patience -= 1
        var gap := opponent_offer - amount
        var step := maxf(deal_value_usd * 0.04, gap * (0.20 + float(100 - opponent_greed) * 0.003)) * (1.0 - 0.45 * position_score)
        opponent_offer = maxf(maxf(floor_price, amount), _round_money(opponent_offer - step))
        _opponent_says(_line(_bank("counter", COUNTER_LINES)).format({"ask": _money(opponent_offer)}), _money(opponent_offer), Color("ffb36b"))
    _after_round()

func _close(price: float, outcome: String) -> void:
    _log(opponent_name, _line(_bank("accept", ACCEPT_LINES)).format({"you": player_company}))
    _resolve(true, outcome, price, 1)

func _after_round() -> void:
    if resolved:
        return
    if patience <= 0:
        _log(opponent_name, _line(_bank("walkout", WALKOUT_LINES)))
        var t := create_tween()
        t.tween_property(stage, "opponent_fade", 0.0, 0.5)
        _resolve(false, "they_walked", 0.0, 0)
        return
    if patience == 1 and not final_offer_made:
        final_offer_made = true
        _log(opponent_name, _line(_bank("final", FINAL_LINES)).format({"ask": _money(opponent_offer)}))
    _refresh_amount_suggestion()
    _refresh_offer_state()

func _opponent_says(text: String, popup_text: String, popup_color: Color) -> void:
    _log(opponent_name, text)
    var t := create_tween()
    t.tween_interval(0.34)
    t.tween_callback(func() -> void:
        _lunge("opponent")
        stage.popup("opponent", popup_text, popup_color))

func _suggested_amount() -> float:
    if opponent_offer <= 0.0:
        return _round_money(deal_value_usd * 0.72)
    if player_offer <= 0.0:
        return _round_money(maxf(deal_value_usd * 0.72, opponent_offer * 0.75))
    return _round_money(minf(opponent_offer, maxf(player_offer + deal_value_usd * 0.06, (player_offer + opponent_offer) * 0.5)))

func _refresh_amount_suggestion() -> void:
    if is_instance_valid(amount_input):
        amount_input.text = str(int(_suggested_amount()))
        _refresh_offer_state()

## Accepts "27500", "$27,500" or "27.5k".
func _typed_amount() -> float:
    if not is_instance_valid(amount_input):
        return 0.0
    var raw := amount_input.text.strip_edges().to_lower().replace("$", "").replace(",", "").replace(" ", "")
    var multiplier := 1.0
    if raw.ends_with("k"):
        multiplier = 1000.0
        raw = raw.trim_suffix("k")
    elif raw.ends_with("m"):
        multiplier = 1000000.0
        raw = raw.trim_suffix("m")
    if not raw.is_valid_float():
        return 0.0
    return maxf(0.0, raw.to_float() * multiplier)

func _walk_away() -> void:
    if resolved:
        return
    _log("YOU", _line(PLAYER_WALK_LINES))
    if opponent_offer > 0.0:
        _log(opponent_name, "Door's open if you change your mind.")
    var t := create_tween()
    t.tween_property(stage, "player_slide", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    _resolve(false, "walked_away", 0.0, 0)

## Conversation log: the last few lines, newest typed out.
func _log(speaker: String, text: String) -> void:
    var you := speaker == "YOU"
    var tag := "[color=#2f8a52][b]YOU[/b][/color]  " if you else "[color=#b2552c][b]%s[/b][/color]  " % speaker.to_upper()
    var body := text if you or text.begins_with("(") else "\u201c%s\u201d" % text
    _history.append(tag + body)
    while _history.size() > 4:
        _history.pop_front()
    var earlier := "\n".join(_history.slice(0, _history.size() - 1))
    dialogue.text = earlier
    var start := dialogue.get_total_character_count()
    _say(("\n" if earlier != "" else "") + _history[_history.size() - 1], true)
    dialogue.visible_characters = start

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
        "contract_years": contract_years,
        "rival_idx": rival_idx,
        "opponent_name": opponent_name,
        "opponent_company": opponent_company
    }

    if success_state:
        result_label.text = "[color=#1f8a45][b]DEAL CLOSED![/b][/color]  %s for %s  •  ESC to return" % [target_asset_label, _money(cost_state)]
        var party := create_tween()
        party.tween_property(stage, "celebrate", 1.4, 1.2).from(0.01)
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
    amount_input.editable = not disabled_state
    walk_away_button.disabled = disabled_state

func _refresh_offer_state() -> void:
    var parts: Array[String] = []
    if player_offer > 0.0:
        parts.append("YOUR LAST %s%s" % [_money(player_offer), "/YR" if contract_years > 0 else ""])
    if opponent_offer > 0.0:
        parts.append("THEIR ASK %s%s" % [_money(opponent_offer), "/YR" if contract_years > 0 else ""])
    offer_state_label.text = "   //   ".join(parts) if not parts.is_empty() else "FAIR VALUE ~%s" % _money(deal_value_usd)
    # DEAL CHANCE reads the number currently in the box.
    var probe_offer: float = _typed_amount() if is_instance_valid(amount_input) else 0.0
    if contract_years > 0:
        var shown := probe_offer if probe_offer > 0.0 else (opponent_offer if opponent_offer > 0.0 else deal_value_usd)
        offer_state_label.text += "\n%s = %d YRS, %s TOTAL" % ["YOUR NUMBER" if probe_offer > 0.0 else ("THEIR ASK" if opponent_offer > 0.0 else "FAIR VALUE"),
            contract_years, _money(contract_total(shown))]
    if probe_offer <= 0.0:
        probe_offer = player_offer if player_offer > 0.0 else deal_value_usd * 0.72
    var estimate: float = _calculate_success(probe_offer, false)
    if opponent_offer > 0.0:
        if probe_offer >= opponent_offer * 0.93:
            estimate = 98.0
        elif probe_offer < opponent_offer * 0.60:
            estimate = minf(estimate, 5.0)
        elif probe_offer < _floor_price():
            estimate = minf(estimate, 20.0)
    success_meter.value = estimate
    _paint_meter(success_meter)
    var patience_value := 100.0 * float(maxi(patience, 0)) / float(maxi(patience_max, 1))
    var meter_tween := create_tween()
    meter_tween.tween_property(opponent_meter, "value", patience_value, 0.35)
    meter_tween.tween_callback(func() -> void: _paint_meter(opponent_meter))
    opponent_flavor_label.text = "%s%s  //  PATIENCE %d/%d%s" % [position_band, (" (%s)" % position_reason) if position_reason != "" else "", maxi(patience, 0), patience_max, "  //  FINAL OFFER" if final_offer_made and not resolved else ""]
    pressure_label.text = "LEVERAGE %d/100  •  REP %d/100  •  CASH %s  •  TARGET %s" % [player_leverage, player_reputation, _money(player_cash_usd), target_asset_label]

func _round_money(value: float) -> float:
    return roundf(value / 100.0) * 100.0

## v0.210 YEARS − / + under the number box, for player contracts.
func _build_term_row() -> void:
    if contract_years <= 0 or not (_context.get("contract_ask") is Callable) or is_instance_valid(term_label):
        return
    var vbox := amount_input.get_parent().get_parent()
    var row := HBoxContainer.new()
    row.name = "TermRow"
    row.add_theme_constant_override("separation", 8)
    var cap := Label.new()
    cap.text = "TERM"
    cap.add_theme_font_size_override("font_size", 13)
    cap.add_theme_color_override("font_color", Color("ff9f43"))
    row.add_child(cap)
    for step in [-1, 1]:
        var b := Button.new()
        b.text = "−" if step < 0 else "+"
        b.custom_minimum_size = Vector2(34.0, 26.0)
        b.focus_mode = Control.FOCUS_NONE
        b.pressed.connect(change_term.bind(step))
        row.add_child(b)
        if step < 0:
            term_label = Label.new()
            term_label.custom_minimum_size = Vector2(84.0, 0.0)
            term_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            term_label.add_theme_font_size_override("font_size", 16)
            term_label.add_theme_color_override("font_color", Color("64ff8c"))
            row.add_child(term_label)
    vbox.add_child(row)
    vbox.move_child(row, amount_input.get_parent().get_index() + 1)
    # Make room for the extra row so DEAL CHANCE stays on screen.
    vbox.add_theme_constant_override("separation", 3)
    amount_input.custom_minimum_size.y = 30.0
    for raw in vbox.find_children("*", "Button", true, false):
        var btn: Button = raw
        if btn.get_parent() != row:
            btn.custom_minimum_size.y = minf(btn.custom_minimum_size.y, 29.0)
    _refresh_term_label()

func _refresh_term_label() -> void:
    if is_instance_valid(term_label):
        term_label.text = "%d YR%s" % [contract_years, "" if contract_years == 1 else "S"]

## Change the length of the deal on the table. Their number moves with it
## (a term they dislike costs more).
func change_term(step: int) -> void:
    if resolved or contract_years <= 0:
        return
    var years := clampi(contract_years + step, contract_min_years, contract_max_years)
    if years == contract_years or not (_context.get("contract_ask") is Callable):
        return
    var ask: Dictionary = (_context["contract_ask"] as Callable).call(years)
    if ask.is_empty():
        return
    var fair := maxf(1.0, float(ask.get("salary", deal_value_usd)))
    var ratio := fair / maxf(1.0, deal_value_usd)
    deal_value_usd = fair
    contract_years = years
    contract_bonus_rate = float(ask.get("bonus", 0.0)) / fair
    target_asset_label = "%d-YEAR DEAL, SALARY PER YEAR" % years
    pressure_label.text = "TARGET %s" % target_asset_label
    _refresh_term_label()
    if opponent_offer > 0.0:
        opponent_offer = _round_money(opponent_offer * ratio)
        var fit := float(ask.get("fit", 1.0))
        var line := "%d years? Then it's %s a year." % [years, _money(opponent_offer)]
        if fit < 1.0:
            line = "%d years isn't what I want. For that it's %s a year." % [years, _money(opponent_offer)]
        _log(opponent_name, line)
        _refresh_amount_suggestion()
    _refresh_offer_state()

## The whole deal at `per_year`: every year's salary and the signing bonus.
func contract_total(per_year: float) -> float:
    var bonus := roundf(per_year * contract_bonus_rate / 500.0) * 500.0
    return per_year * float(contract_years) + bonus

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
        get_viewport().set_input_as_handled()
        close_screen()

## Close the negotiation now (Esc or the X button).
func close_screen() -> void:
    if is_queued_for_deletion():
        return
    if not resolved:
        _resolve(false, "walked_away", 0.0, 0)
    scene_closed.emit(last_result.duplicate(true))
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
    _history.clear()
    _history.append("[b]NEGOTIATION OPEN[/b] // DEBUG")
    dialogue.text = _history[0]
    _start_talks()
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
        "patience": patience,
        "talks": talk_count,
        "position": position_band,
        "result": last_result.duplicate(true)
    }
