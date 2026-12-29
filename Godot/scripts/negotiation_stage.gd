extends Control
class_name HashRaceNegotiationStage

# Battle-style negotiation stage, after the Game Boy era monster-battle layout:
# the counterparty stands front-on, on a platform at the upper right; your
# character is seen from behind, larger, on a platform at the lower left. Both
# are the real in-game characters (the shared chibi build at full detail).
# Behind them is your campus at the current hour (skyline_backdrop.gd).
#
# The stage only draws. HashRaceNegotiationScene drives its state: slide-ins,
# lunges, hit flashes, floating offer tags and the outcome effect.

const CharacterVariants = preload("res://scripts/character_variants.gd")
const SkylineBackdrop = preload("res://scripts/skyline_backdrop.gd")

const OPPONENT_FOOT := Vector2(1060.0, 404.0)
const PLAYER_FOOT := Vector2(360.0, 640.0)
const OPPONENT_SCALE := 1.45
const PLAYER_SCALE := 1.8

var player_texture: Texture2D
var opponent_texture: Texture2D
var opponent_accent := Color("ff8d28")
var player_accent := Color("39ff75")

# Animated state (written by the scene, usually through tweens).
var opponent_slide := 0.0      # 0 = in place, 1 = fully off to the left
var player_slide := 0.0        # 0 = in place, 1 = fully off to the right
var opponent_lunge := 0.0
var player_lunge := 0.0
var opponent_flash := 0.0
var player_flash := 0.0
var opponent_fade := 1.0
var player_fade := 1.0
var wipe := 0.0               # battle-transition stripes, 1 = fully covered
var celebrate := 0.0          # deal closed sparkle burst
var opponent_pose := 0
var player_pose := 0

## The campus behind the table, at the hour the talks happen.
var backdrop: Control

var _time := 0.0
var _popups: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	backdrop = SkylineBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.show_behind_parent = true
	backdrop.set("horizon", 0.44)
	add_child(backdrop)
	set_process(true)

## 0 to 24. The sky follows the campaign clock.
func set_hour(hour: float) -> void:
	backdrop.set("phase", SkylineBackdrop.phase_for_hour(hour))
	backdrop.queue_redraw()

func set_looks(player_look: Dictionary, opponent_look: Dictionary) -> void:
	var p := CharacterVariants.build_compact_image(player_look)
	if p != null:
		player_texture = ImageTexture.create_from_image(p)
	var o := CharacterVariants.build_compact_image(opponent_look)
	if o != null:
		opponent_texture = ImageTexture.create_from_image(o)
	player_accent = Color(player_look.get("accent", player_accent))
	opponent_accent = Color(opponent_look.get("accent", opponent_accent))
	queue_redraw()

## Floating tag above a fighter, e.g. "$9,800". side: "player" or "opponent".
func popup(side: String, text: String, color: Color) -> void:
	_popups.append({"side": side, "text": text, "color": color, "age": 0.0})

func _process(delta: float) -> void:
	_time += delta
	for p in _popups:
		p["age"] = float(p["age"]) + delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return float(p["age"]) < 1.6)
	queue_redraw()

# ---------------------------------------------------------------------------

func _draw() -> void:
	var view := get_viewport_rect().size
	# The fighters and their platforms are placed for the 1440 canvas.
	draw_set_transform(Vector2(roundf(WideLayout.extra() * 0.5), 0.0))
	var opp_foot := OPPONENT_FOOT + Vector2(-opponent_slide * 900.0, 0.0) + Vector2(-26.0, 14.0) * opponent_lunge
	var ply_foot := PLAYER_FOOT + Vector2(player_slide * 1000.0, 0.0) + Vector2(34.0, -22.0) * player_lunge
	_draw_platform(OPPONENT_FOOT + Vector2(-opponent_slide * 900.0, 6.0), Vector2(190.0, 40.0), opponent_accent)
	_draw_platform(PLAYER_FOOT + Vector2(player_slide * 1000.0, 8.0), Vector2(250.0, 50.0), player_accent)
	# Both negotiators hold the standing frame; feet stay planted and only a
	# slow breath (and a forward lean when they push an offer) moves them.
	var breath_o := sin(_time * 2.2) * 0.012
	var breath_p := sin(_time * 2.2 + 1.7) * 0.012
	_draw_fighter(opponent_texture, "down", opponent_pose, opp_foot, OPPONENT_SCALE, opponent_flash, opponent_fade, breath_o)
	_draw_fighter(player_texture, "up", player_pose, ply_foot, PLAYER_SCALE, player_flash, player_fade, breath_p)
	if celebrate > 0.0:
		_draw_celebration(view)
	_draw_popups()
	draw_set_transform(Vector2.ZERO)
	if wipe > 0.0:
		_draw_wipe(view)

## A round steel pad with a ring of lights in the negotiator's own colour.
func _draw_platform(center: Vector2, radius: Vector2, color: Color) -> void:
	_fill_ellipse(center + Vector2(0.0, 12.0), radius * 1.06, Color(0.0, 0.0, 0.0, 0.30))
	_fill_ellipse(center + Vector2(0.0, 8.0), radius, Color("0d1319"))
	_fill_ellipse(center, radius, Color("2b353f"))
	_fill_ellipse(center + Vector2(0.0, -1.0), radius * 0.95, Color("46525d"))
	_fill_ellipse(center + Vector2(0.0, -1.0), radius * 0.80, Color("38434d"))
	_fill_ellipse(center + Vector2(0.0, -1.0), radius * 0.78, Color("414d57"))
	# Lights around the rim, with a pulse running through them.
	var lamps := 28
	for i in range(lamps):
		var a := TAU * float(i) / float(lamps)
		var at := center + Vector2(cos(a) * radius.x * 0.875, sin(a) * radius.y * 0.875 - 1.0)
		var pulse := 0.55 + 0.45 * maxf(0.0, cos(a * 2.0 - _time * 2.4))
		draw_rect(Rect2((at - Vector2(5.0, 2.0)).round(), Vector2(10.0, 4.0)), Color(color.r, color.g, color.b, pulse))
	_fill_ellipse(center, radius * 0.60, Color(color.r, color.g, color.b, 0.07 + 0.03 * sin(_time * 2.4)))

func _fill_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(48):
		var a := TAU * float(i) / 48.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)

## STANDING_POSE is the idle frame of the shared character sheet. pose is a
## stance, not a sheet frame: 0 = at ease, anything else = leaning in.
const STANDING_POSE := 0

func _draw_fighter(tex: Texture2D, facing: String, pose: int, foot: Vector2, scale_value: float, flash: float, fade: float, breath: float = 0.0) -> void:
	if tex == null or fade <= 0.0:
		return
	var cell := CharacterVariants.compact_region(facing, STANDING_POSE)
	var foot_anchor := Vector2(CharacterVariants.Palettes.FRAME_FOOT)
	var lean := 0.05 if pose != 0 else 0.0
	var scale_xy := Vector2(scale_value * (1.0 + lean * 0.6), scale_value * (1.0 + breath - lean))
	var dest := Rect2((foot - foot_anchor * scale_xy).round(), (cell.size * scale_xy).round())
	# Soft contact shadow on the platform.
	var shadow := PackedVector2Array()
	for i in range(24):
		var a := TAU * float(i) / 24.0
		shadow.append(foot + Vector2(cos(a) * 52.0 * scale_value, sin(a) * 9.0 * scale_value))
	draw_colored_polygon(shadow, Color(0.05, 0.12, 0.06, 0.35 * fade))
	draw_texture_rect_region(tex, dest, cell, Color(1, 1, 1, fade))
	if flash > 0.0:
		# Hit flash: a white silhouette pass over the fighter.
		draw_texture_rect_region(tex, dest, cell, Color(1.6, 1.6, 1.6, flash * 0.75 * fade))

func _draw_popups() -> void:
	var font := get_theme_default_font()
	for p in _popups:
		var age := float(p["age"])
		var base := OPPONENT_FOOT + Vector2(0.0, -400.0) if String(p["side"]) == "opponent" else PLAYER_FOOT + Vector2(140.0, -470.0)
		var pos := base + Vector2(0.0, -age * 46.0)
		var alpha := clampf(1.6 - age, 0.0, 1.0)
		var text := String(p["text"])
		var size := 34
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := pos - Vector2(w * 0.5, 0.0)
		for o in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
			draw_string(font, at + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.05, 0.06, 0.08, alpha))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(p["color"], alpha))

func _draw_celebration(view: Vector2) -> void:
	var colors := [Color("ffd36e"), Color("39ff75"), Color("52e7ff"), Color("ff66c4")]
	for i in range(36):
		var a := float(i) * 2.399
		var r := 60.0 + celebrate * (220.0 + float(i % 7) * 20.0)
		var p := OPPONENT_FOOT + Vector2(-300.0, -180.0) + Vector2(cos(a), sin(a)) * r
		var s := 6.0 + float(i % 3) * 3.0
		draw_rect(Rect2(p, Vector2(s, s)), Color(colors[i % colors.size()], clampf(1.4 - celebrate, 0.0, 1.0)), true)

func _draw_wipe(view: Vector2) -> void:
	# Classic battle transition: alternating stripes sweep in from both sides.
	var stripes := 12
	var h := view.y / float(stripes)
	for i in range(stripes):
		var w := view.x * clampf(wipe * 1.25 - float(i % 3) * 0.08, 0.0, 1.0)
		var c := Color("0b1016") if i % 2 == 0 else Color("16212c")
		if i % 2 == 0:
			draw_rect(Rect2(0.0, float(i) * h, w, h + 1.0), c, true)
		else:
			draw_rect(Rect2(view.x - w, float(i) * h, w, h + 1.0), c, true)
