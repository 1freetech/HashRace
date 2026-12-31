extends Control

# What fishing shows on the screen: the "F to fish" tag by the water, the cast
# meter, the line's tension, and the card for a catch. Neon words on black, like
# the rest of the game (autoloads/neon_ui.gd).

const Fishing = preload("res://systems/fishing.gd")
const FishArt = preload("res://scripts/fishing_art.gd")
const Neon = preload("res://autoloads/neon_ui.gd")
const Units = preload("res://systems/units.gd")

const RARITY_COLORS: Array = [Color("9fe8a8"), Color("7fe3ff"), Color("c79bff"), Color("ffd24a"), Color("c8ced2")]

var spot: Node

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

## HQ City leaves the tree while you are in a region, and comes back.
func _enter_tree() -> void:
    _fit()
    get_viewport().size_changed.connect(_fit)

func _exit_tree() -> void:
    get_viewport().size_changed.disconnect(_fit)

func _fit() -> void:
    position = Vector2.ZERO
    size = get_viewport().get_visible_rect().size

func _panel(r: Rect2, color: Color = Neon.GREEN) -> void:
    for k in range(4):
        draw_rect(r.grow(2.0 + float(k) * 2.0), Color(color.r, color.g, color.b, 0.07), true)
    draw_rect(r, Color(0.0, 0.0, 0.0, 0.93), true)
    draw_rect(r, color, false, 2.0)

func _text(at: Vector2, words: String, size_px: int, color: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
    draw_string(ThemeDB.fallback_font, at, words, align, width, size_px, color)

func _wide(words: String, size_px: int) -> float:
    return ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x

## A map point in this layer's own coordinates.
func _on_screen(p: Vector2) -> Vector2:
    return get_viewport().get_canvas_transform() * p

func _draw() -> void:
    if spot == null or spot.host == null or not spot.host.is_inside_tree():
        return
    if not spot.active():
        if not (spot.spot as Dictionary).is_empty():
            _tag()
        return
    var s: Fishing.Session = spot.session
    match s.phase:
        "ready":
            _ready_bar(s)
        "power":
            _power_bar(s)
        "wait":
            _hint("Wait for the bobber to go under…", "SPACE reels in  •  walk away to stop", Neon.GREEN)
        "bite":
            _bite()
        "fight":
            _fight(s)
        "landed":
            if s.clock > 0.35:
                _card(s)
        "lost":
            _hint(s.why, "SPACE to cast again", Neon.ORANGE)

func _tag() -> void:
    var foot: Vector2 = spot.host.call("fishing_foot")
    var at := _on_screen(foot + Vector2(0.0, -122.0))
    var words := "FISH HERE"
    var w := _wide(words, 14) + 46.0
    var r := Rect2((at - Vector2(w * 0.5, 24.0)).round(), Vector2(w, 24.0))
    draw_rect(r, Color(0.0, 0.0, 0.0, 0.88), true)
    draw_rect(r, Neon.GREEN, false, 1.0)
    draw_rect(Rect2(r.position + Vector2(5.0, 4.0), Vector2(20.0, 16.0)), Neon.ORANGE, false, 1.0)
    _text(r.position + Vector2(5.0, 17.0), "F", 13, Neon.ORANGE, 20.0, HORIZONTAL_ALIGNMENT_CENTER)
    _text(r.position + Vector2(33.0, 17.0), words, 14, Neon.GREEN)

## Where a message goes: under the player, or wherever it covers neither them
## nor the bobber (near the edge of a map they are not in the middle).
func _box(height: float, width: float = 520.0) -> Rect2:
    var scene := Rect2(_on_screen((spot.seat as Vector2) + Vector2(0.0, -118.0)), Vector2.ZERO)
    for p: Vector2 in [(spot.seat as Vector2) + Vector2(0.0, 12.0), spot.bob, spot.tip if spot.tip != Vector2.ZERO else spot.seat]:
        scene = scene.expand(_on_screen(p))
    scene = scene.grow(26.0)
    var best := Rect2(Vector2((size.x - width) * 0.5, size.y * 0.69).round(), Vector2(width, height))
    for y: float in [0.69, 0.80, 0.60, 0.36, 0.26, 0.17]:
        var r := Rect2(Vector2(best.position.x, roundf(size.y * y)), best.size)
        if not r.intersects(scene) and r.end.y < size.y - 12.0:
            return r
    return best

func _hint(line: String, under: String, color: Color) -> void:
    var r := _box(64.0, maxf(420.0, _wide(line, 18) + 48.0))
    _panel(r, color)
    _text(r.position + Vector2(0.0, 28.0), line, 18, color, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    _text(r.position + Vector2(0.0, 50.0), under, 13, Neon.GREEN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _ready_bar(s: Fishing.Session) -> void:
    var r := _box(84.0, 560.0)
    _panel(r)
    var ice := s.water == "ice"
    _text(r.position + Vector2(0.0, 30.0), "SPACE to drop your line" if ice else "Hold SPACE, let go to cast", 19, Neon.ORANGE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    _text(r.position + Vector2(0.0, 53.0), "%s  •  %s  •  %s" % [String(Fishing.WATERS[s.water]["name"]), String(s.rod()["name"]), String(Fishing.bait(s.bait_id)["name"])], 14, Neon.GREEN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    _text(r.position + Vector2(0.0, 73.0), "SHIFT+F tackle box and fish log  •  walk away or Esc to stop", 12, Color(Neon.GREEN, 0.72), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _power_bar(s: Fishing.Session) -> void:
    var r := _box(70.0)
    _panel(r)
    _text(r.position + Vector2(0.0, 25.0), "Let go to cast. Far out is where the big ones are.", 15, Neon.GREEN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    var bar := Rect2(r.position + Vector2(24.0, 38.0), Vector2(r.size.x - 48.0, 18.0))
    draw_rect(bar, Color("0c140e"), true)
    var cells := 28
    for i in range(cells):
        var k := (float(i) + 0.5) / float(cells)
        if k <= s.power:
            draw_rect(Rect2(bar.position + Vector2(float(i) * bar.size.x / float(cells) + 1.0, 2.0), Vector2(bar.size.x / float(cells) - 2.0, 14.0)), Neon.GREEN.lerp(Neon.ORANGE, clampf((k - 0.55) / 0.4, 0.0, 1.0)), true)
    draw_rect(bar, Neon.GREEN, false, 1.0)

func _bite() -> void:
    var pulse := 0.5 + 0.5 * sin(float(spot.time) * 24.0)
    var at := _on_screen((spot.bob as Vector2) + Vector2(0.0, -34.0))
    draw_circle(at + Vector2(0.0, -8.0), 19.0 + pulse * 3.0, Color(0.0, 0.0, 0.0, 0.88))
    draw_arc(at + Vector2(0.0, -8.0), 19.0 + pulse * 3.0, 0.0, TAU, 28, Neon.ORANGE, 2.0)
    _text(at + Vector2(-20.0, 1.0), "!", 27, Neon.ORANGE, 40.0, HORIZONTAL_ALIGNMENT_CENTER)
    _hint("BITE!  Press SPACE now", "before it spits out the hook", Neon.ORANGE)

func _fight(s: Fishing.Session) -> void:
    var r := _box(122.0, 560.0)
    var alarm := s.running or s.tension > 0.78
    _panel(r, Neon.ORANGE if alarm else Neon.GREEN)
    var words := "It's pulling: LET GO!" if s.running else ("Easy, the line is tight" if s.tension > 0.78 else "Hold SPACE to reel in")
    _text(r.position + Vector2(0.0, 29.0), words, 20, Neon.ORANGE if alarm else Neon.GREEN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
    var bar := Rect2(r.position + Vector2(96.0, 42.0), Vector2(r.size.x - 120.0, 20.0))
    _text(r.position + Vector2(20.0, 58.0), "TENSION", 13, Neon.GREEN)
    draw_rect(bar, Color("10240f"), true)
    draw_rect(Rect2(bar.position + Vector2(bar.size.x * 0.78, 0.0), Vector2(bar.size.x * 0.22, bar.size.y)), Color("4a1206"), true)
    draw_rect(Rect2(bar.position, Vector2(bar.size.x * 0.06, bar.size.y)), Color("2c2a10"), true)
    var tense := clampf(s.tension, 0.0, 1.0)
    draw_rect(Rect2(bar.position + Vector2(0.0, 3.0), Vector2(bar.size.x * tense, bar.size.y - 6.0)), Neon.GREEN if tense < 0.6 else Neon.GREEN.lerp(Color("ff3018"), clampf((tense - 0.6) / 0.25, 0.0, 1.0)), true)
    draw_rect(bar, Neon.ORANGE if alarm else Neon.GREEN, false, 1.0)
    # The line still out, with the fish on its end.
    var track := Rect2(r.position + Vector2(96.0, 88.0), Vector2(r.size.x - 120.0, 4.0))
    _text(r.position + Vector2(20.0, 95.0), "LINE", 13, Neon.GREEN)
    draw_rect(track, Color("1a3a1c"), true)
    draw_rect(Rect2(track.position, Vector2(track.size.x * s.line, 4.0)), Neon.GREEN, true)
    var x := track.position.x + track.size.x * s.line
    # No telling what it is yet: just a fish, heading for open water or not.
    var c := Vector2(x, 90.0 + r.position.y)
    var out := 1.0 if s.running else -1.0
    var ink := Neon.ORANGE if s.running else Neon.GREEN
    var flick := sin(float(spot.time) * (22.0 if s.running else 8.0)) * 3.0
    draw_colored_polygon(PackedVector2Array([c + Vector2(out * 15.0, 0.0), c + Vector2(out * 7.0, -7.0), c + Vector2(out * -5.0, -6.0), c + Vector2(out * -11.0, 0.0), c + Vector2(out * -5.0, 6.0), c + Vector2(out * 7.0, 7.0)]), ink)
    draw_colored_polygon(PackedVector2Array([c + Vector2(out * -8.0, 0.0), c + Vector2(out * -18.0, -7.0 + flick), c + Vector2(out * -18.0, 7.0 + flick)]), ink)
    draw_circle(c + Vector2(out * 9.0, -2.0), 1.6, Color.BLACK)
    _text(track.position + Vector2(0.0, 26.0), "shore", 11, Color(Neon.GREEN, 0.7))

static func size_text(cm: float, kg: float) -> String:
    return "%s  •  %s" % [Units.length(cm), Units.mass(kg)]

func _card(s: Fishing.Session) -> void:
    var info := s.catch_info
    var sp := Fishing.species(String(info["id"]))
    var rarity := int(sp["rarity"])
    var color: Color = RARITY_COLORS[rarity]
    # On the side away from the rod, so the fish on the line stays in view.
    var at := _on_screen((spot.seat as Vector2) + Vector2(0.0, -60.0))
    var x := at.x + 90.0 if String(spot.facing) == "left" else at.x - 90.0 - 440.0
    if x < 16.0 or x + 440.0 > size.x - 16.0:
        x = at.x - 230.0 - 440.0 if String(spot.facing) == "left" else at.x + 230.0
    var r := Rect2(Vector2(clampf(x, 16.0, size.x - 456.0), clampf(at.y - 180.0, 112.0, size.y - 360.0)).round(), Vector2(440.0, 344.0))
    _panel(r, color if rarity >= Fishing.RARE else Neon.GREEN)
    var pic := Rect2(r.position + Vector2(16.0, 16.0), Vector2(408.0, 196.0))
    # The picture's own bit of water.
    for i in range(14):
        var k := float(i) / 13.0
        draw_rect(Rect2(pic.position + Vector2(0.0, pic.size.y * float(i) / 14.0), Vector2(pic.size.x, pic.size.y / 14.0 + 1.0)), Color("1d5a78").lerp(Color("0a2233"), k), true)
    if rarity == Fishing.LEGEND:
        for i in range(12):
            var a := TAU * float(i) / 12.0 + float(spot.time) * 0.25
            var c := pic.get_center()
            var wedge := PackedVector2Array([c, c + Vector2.from_angle(a) * 260.0, c + Vector2.from_angle(a + 0.24) * 260.0])
            for poly in Geometry2D.intersect_polygons(wedge, PackedVector2Array([pic.position, Vector2(pic.end.x, pic.position.y), pic.end, Vector2(pic.position.x, pic.end.y)])):
                draw_colored_polygon(poly, Color(1.0, 0.85, 0.35, 0.10))
    for i in range(9):
        var rise := fmod(float(spot.time) * (0.10 + 0.02 * float(i % 4)) + float(i) * 0.37, 1.0)
        draw_arc(pic.position + Vector2(fmod(float(i) * 97.0 + 23.0, pic.size.x - 20.0) + 10.0, pic.size.y * (1.0 - rise * 0.94)), 2.0 + float(i % 3), 0.0, TAU, 10, Color(0.75, 0.92, 1.0, 0.35 * (1.0 - rise)), 1.0)
    FishArt.draw_in(self, FishArt.FISH_TEX, FishArt.fish_region(String(info["id"])), Rect2(pic.position + Vector2(0.0, sin(float(spot.time) * 1.8) * 3.0), pic.size))
    draw_rect(pic, Color(color, 0.55), false, 1.0)
    var badge := ""
    if bool(spot.result.get("first", false)):
        badge = "NEW IN YOUR LOG"
    elif bool(spot.result.get("best", false)):
        badge = "YOUR BIGGEST YET"
    if badge != "":
        var w := _wide(badge, 13) + 20.0
        draw_rect(Rect2(pic.position + Vector2(pic.size.x - w - 8.0, 8.0), Vector2(w, 22.0)), Neon.ORANGE, true)
        _text(pic.position + Vector2(pic.size.x - w - 8.0, 24.0), badge, 13, Color.BLACK, w, HORIZONTAL_ALIGNMENT_CENTER)
    _text(r.position + Vector2(18.0, 240.0), String(sp["name"]), 23, Neon.ORANGE)
    _text(r.position + Vector2(18.0, 240.0), String(Fishing.RARITY_NAMES[rarity]), 13, color, r.size.x - 36.0, HORIZONTAL_ALIGNMENT_RIGHT)
    if Fishing.is_fish(sp):
        _text(r.position + Vector2(18.0, 264.0), size_text(float(info["cm"]), float(info["kg"])), 16, Neon.GREEN)
    draw_multiline_string(ThemeDB.fallback_font, r.position + Vector2(18.0, 287.0), String(sp["note"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36.0, 13, 2, Color(Neon.GREEN, 0.85))
    _text(r.position + Vector2(0.0, 330.0), ("Back in the water it goes  •  " if Fishing.is_fish(sp) else "") + "SPACE to cast again", 13, Neon.ORANGE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
