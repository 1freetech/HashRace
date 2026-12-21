extends RefCounted
## v0.224 Company logos: 48 vector marks, drawn at any size in two colors
## (primary p, secondary q) on any CanvasItem, plus 16 palettes. Monogram
## marks use the company's initials, so they follow a rename.

const NAMES := [
    "Hex Block", "Bolt", "Pickaxe", "Twin Peaks", "Sun Grid", "Orbit", "Chevrons", "Wave",
    "Flame", "Gear", "Facet", "Crown", "Shield", "Circuit", "Chain Stack", "Ascent",
    "Watcher", "Leaf", "Star", "Atom", "Key", "Anvil", "Coin", "Prism",
    "Loop", "Cube", "Turbine", "Drop", "Compass", "Target", "Pulse", "Spiral",
    "Pylon", "Wing", "Hive", "Bars", "Crescent", "Frost", "Gate", "Links",
    "Monogram Ring", "Monogram Hex", "Monogram Crest", "Monogram Slab", "Split", "Triad", "Rocket", "Chip",
    "Exahash Crown", "Laurel", "Veteran Star", "Freight Wheel",
]
## v0.225 COUNT includes four legacy marks (ids 48-51) that campaign
## milestones unlock (systems/legacy.gd); rivals only use the first BASE.
const COUNT := 52
const BASE := 48
const LOGO_UNLOCK := {48: "logo_crown", 49: "logo_laurel", 50: "logo_star", 51: "logo_wheel"}
const BASE_PALETTES := 16
const PALETTE_UNLOCK := {16: "pal_legacy", 17: "pal_legacy", 18: "pal_bullion", 19: "pal_blackgold"}

## [name, primary, secondary]
const PALETTES := [
    ["NEON", Color("64ff8c"), Color("0b1a10")], ["EMBER", Color("ff9f43"), Color("2a1405")],
    ["GLACIER", Color("7fe3ff"), Color("0a1c26")], ["VIOLET", Color("b388ff"), Color("1a1030")],
    ["GOLD", Color("ffd84d"), Color("2a2208")], ["CRIMSON", Color("ff5a5a"), Color("2a0a0a")],
    ["MINT", Color("9dffd6"), Color("0e2a22")], ["STEEL", Color("c8d2dc"), Color("1c232a")],
    ["MAGENTA", Color("ff6ad5"), Color("2a0a24")], ["OCEAN", Color("2f7dff"), Color("e8f2ff")],
    ["FOREST", Color("3ea85f"), Color("f2f7e8")], ["SUNSET", Color("ff7a45"), Color("ffe7a0")],
    ["MIDNIGHT", Color("2a3a7a"), Color("7fe3ff")], ["COPPER", Color("c87533"), Color("fff0e0")],
    ["LIME", Color("c6ff3d"), Color("1a2205")], ["MONO", Color("ffffff"), Color("111111")],
    ["OPENING BELL", Color("e8f0ff"), Color("1d4ed8")], ["TICKER", Color("22e07a"), Color("06140c")],
    ["BULLION", Color("f4c542"), Color("5a3d05")], ["BLACK GOLD", Color("111111"), Color("e6b422")],
]

static func logo_unlock(id: int) -> String:
    return String(LOGO_UNLOCK.get(id, ""))

static func palette_unlock(i: int) -> String:
    return String(PALETTE_UNLOCK.get(i, ""))

static func initials(name: String) -> String:
    var out := ""
    for w in name.replace("-", " ").split(" ", false):
        var s := String(w)
        if s.length() > 0 and s.to_lower() not in ["inc", "co", "co.", "llc", "ltd", "the", "&", "of"]:
            out += s[0].to_upper()
        if out.length() >= 2:
            break
    return out if out != "" else "?"

static func ngon(c: Vector2, r: float, n: int, rot: float = 0.0) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(n):
        var a := rot + TAU * float(i) / float(n)
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    return pts

static func star(c: Vector2, r1: float, r2: float, n: int, rot: float = -PI / 2.0) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(n * 2):
        var a := rot + PI * float(i) / float(n)
        pts.append(c + Vector2(cos(a), sin(a)) * (r1 if i % 2 == 0 else r2))
    return pts

static func _pts(c: Vector2, s: float, raw: Array) -> PackedVector2Array:
    var out := PackedVector2Array()
    for p in raw:
        out.append(c + (p as Vector2) * s)
    return out

static func _ring(ci: CanvasItem, c: Vector2, r: float, w: float, col: Color) -> void:
    ci.draw_arc(c, r, 0.0, TAU, 48, col, w, true)

static func _text(ci: CanvasItem, c: Vector2, s: float, text: String, col: Color, scale: float = 0.9) -> void:
    var font := ThemeDB.fallback_font
    var fs := maxi(6, int(s * scale * (1.0 if text.length() < 2 else 0.78)))
    var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
    ci.draw_string(font, c + Vector2(-size.x * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

## Draws logo `id` centred on c, fitting in a square of half-size s.
static func draw(ci: CanvasItem, c: Vector2, s: float, id: int, p: Color, q: Color, name: String = "") -> void:
    var w := maxf(1.0, s * 0.12)
    match posmod(id, COUNT):
        0:  # Hex Block
            ci.draw_colored_polygon(ngon(c, s, 6, PI / 6.0), p)
            ci.draw_colored_polygon(ngon(c, s * 0.62, 6, PI / 6.0), q)
            ci.draw_colored_polygon(ngon(c, s * 0.3, 6, PI / 6.0), p)
        1:  # Bolt
            ci.draw_circle(c, s, p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0.15, -0.8), Vector2(-0.45, 0.1), Vector2(-0.02, 0.1), Vector2(-0.2, 0.8), Vector2(0.45, -0.15), Vector2(0.03, -0.15)]), q)
        2:  # Pickaxe
            ci.draw_circle(c, s, p)
            ci.draw_line(c + Vector2(-0.02, -0.42) * s, c + Vector2(0.12, 0.78) * s, q, w * 1.5)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.78, -0.1), Vector2(-0.4, -0.5), Vector2(0.0, -0.62), Vector2(0.4, -0.55), Vector2(0.78, -0.25),
                Vector2(0.35, -0.36), Vector2(0.0, -0.4), Vector2(-0.38, -0.32)]), q)
        3:  # Twin Peaks
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-1, 0.75), Vector2(-0.35, -0.55), Vector2(0.15, 0.25), Vector2(0.45, -0.85), Vector2(1, 0.75)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0.45, -0.85), Vector2(0.62, -0.5), Vector2(0.45, -0.42), Vector2(0.3, -0.52)]), q)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.35, -0.55), Vector2(-0.2, -0.25), Vector2(-0.35, -0.2), Vector2(-0.5, -0.28)]), q)
        4:  # Sun Grid
            ci.draw_circle(c, s, q)
            ci.draw_colored_polygon(_semi(c, s * 0.85), p)
            for k in range(4):
                ci.draw_line(c + Vector2(-0.9, 0.15 + k * 0.2) * s, c + Vector2(0.9, 0.15 + k * 0.2) * s, p, w * (0.6 + k * 0.25))
        5:  # Orbit
            ci.draw_circle(c, s * 0.42, p)
            ci.draw_arc(c, s * 0.82, -0.4, PI * 1.6, 40, p, w)
            ci.draw_circle(c + Vector2(cos(-0.4), sin(-0.4)) * s * 0.82, s * 0.14, p)
        6:  # Chevrons
            for k in range(3):
                var y := (-0.55 + k * 0.5)
                ci.draw_polyline(_pts(c, s, [Vector2(-0.8, y + 0.35), Vector2(0, y - 0.15), Vector2(0.8, y + 0.35)]), p if k != 1 else p.lightened(0.3), w * 1.6)
        7:  # Wave
            ci.draw_rect(Rect2(c - Vector2(s, s) * 0.92, Vector2(s, s) * 1.84), p)
            for k in range(3):
                var pts := PackedVector2Array()
                for i in range(17):
                    var x := -0.75 + 1.5 * float(i) / 16.0
                    pts.append(c + Vector2(x, -0.4 + k * 0.4 + sin(x * 5.0) * 0.12) * s)
                ci.draw_polyline(pts, q, w)
        8:  # Flame
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -1), Vector2(0.35, -0.45), Vector2(0.7, 0.1), Vector2(0.6, 0.6), Vector2(0.2, 0.95), Vector2(-0.3, 0.92), Vector2(-0.65, 0.55), Vector2(-0.6, 0.0), Vector2(-0.3, -0.3), Vector2(-0.2, 0.1)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0.05, -0.2), Vector2(0.35, 0.35), Vector2(0.15, 0.8), Vector2(-0.25, 0.75), Vector2(-0.3, 0.35)]), q)
        9:  # Gear
            ci.draw_colored_polygon(star(c, s, s * 0.78, 10, 0.0), p)
            ci.draw_circle(c, s * 0.7, p)
            ci.draw_circle(c, s * 0.32, q)
        10:  # Facet
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -1), Vector2(0.8, -0.2), Vector2(0, 1), Vector2(-0.8, -0.2)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.8, -0.2), Vector2(-0.35, -0.2), Vector2(0, 1)]), p.darkened(0.3))
            ci.draw_polyline(_pts(c, s, [Vector2(-0.8, -0.2), Vector2(0.8, -0.2)]), q, w * 0.7)
            ci.draw_polyline(_pts(c, s, [Vector2(-0.35, -0.2), Vector2(0, -1), Vector2(0.35, -0.2), Vector2(0, 1)]), q, w * 0.5)
        11:  # Crown
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.9, 0.6), Vector2(-0.9, -0.5), Vector2(-0.45, 0.0), Vector2(0, -0.8), Vector2(0.45, 0.0), Vector2(0.9, -0.5), Vector2(0.9, 0.6)]), p)
            ci.draw_rect(Rect2(c + Vector2(-0.9, 0.62) * s, Vector2(1.8, 0.22) * s), p.darkened(0.25))
            ci.draw_circle(c + Vector2(0, 0.25) * s, s * 0.13, q)
        12:  # Shield
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.8, -0.85), Vector2(0.8, -0.85), Vector2(0.8, 0.1), Vector2(0, 1), Vector2(-0.8, 0.1)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -0.85), Vector2(0.8, -0.85), Vector2(0.8, 0.1), Vector2(0, 1)]), p.darkened(0.25))
            ci.draw_colored_polygon(star(c + Vector2(0, -0.05) * s, s * 0.38, s * 0.16, 5), q)
        13:  # Circuit
            ci.draw_rect(Rect2(c - Vector2(s, s) * 0.9, Vector2(s, s) * 1.8), q)
            ci.draw_rect(Rect2(c - Vector2(s, s) * 0.9, Vector2(s, s) * 1.8), p, false, w)
            for t in [[Vector2(-0.6, -0.5), Vector2(0, -0.5), Vector2(0.3, -0.2)], [Vector2(-0.6, 0.0), Vector2(0.55, 0.0)], [Vector2(-0.3, 0.55), Vector2(0.2, 0.55), Vector2(0.5, 0.3)]]:
                ci.draw_polyline(_pts(c, s, t), p, w)
                ci.draw_circle(c + (t[t.size() - 1] as Vector2) * s, s * 0.1, p)
                ci.draw_circle(c + (t[0] as Vector2) * s, s * 0.07, p)
        14:  # Chain Stack
            for k in range(3):
                var off := Vector2(-0.25 + k * 0.25, 0.45 - k * 0.45)
                ci.draw_rect(Rect2(c + (off + Vector2(-0.55, -0.22)) * s, Vector2(1.1, 0.44) * s), p if k % 2 == 0 else p.lightened(0.25))
                ci.draw_rect(Rect2(c + (off + Vector2(-0.55, -0.22)) * s, Vector2(1.1, 0.44) * s), q, false, w * 0.5)
        15:  # Ascent
            ci.draw_circle(c, s, p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -0.7), Vector2(0.55, -0.05), Vector2(0.2, -0.05), Vector2(0.2, 0.65), Vector2(-0.2, 0.65), Vector2(-0.2, -0.05), Vector2(-0.55, -0.05)]), q)
        16:  # Watcher
            ci.draw_colored_polygon(_eye(c, s), p)
            ci.draw_circle(c, s * 0.38, q)
            ci.draw_circle(c, s * 0.17, p)
        17:  # Leaf
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.8, 0.8), Vector2(-0.75, 0.0), Vector2(-0.4, -0.55), Vector2(0.2, -0.85), Vector2(0.85, -0.85), Vector2(0.8, -0.2), Vector2(0.5, 0.4), Vector2(0.0, 0.75)]), p)
            ci.draw_line(c + Vector2(-0.8, 0.8) * s, c + Vector2(0.55, -0.55) * s, q, w)
        18:  # Star
            ci.draw_colored_polygon(star(c, s, s * 0.42, 5), p)
            ci.draw_colored_polygon(star(c, s * 0.45, s * 0.19, 5), q)
        19:  # Atom
            for k in range(3):
                ci.draw_polyline(_ellipse(c, s * 0.95, s * 0.35, PI * float(k) / 3.0), p, w * 0.8)
            ci.draw_circle(c, s * 0.2, p)
        20:  # Key
            _ring(ci, c + Vector2(-0.4, 0) * s, s * 0.35, w * 1.3, p)
            ci.draw_rect(Rect2(c + Vector2(-0.05, -0.09) * s, Vector2(0.95, 0.18) * s), p)
            ci.draw_rect(Rect2(c + Vector2(0.55, 0.05) * s, Vector2(0.14, 0.3) * s), p)
            ci.draw_rect(Rect2(c + Vector2(0.78, 0.05) * s, Vector2(0.12, 0.22) * s), p)
        21:  # Anvil
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.95, -0.45), Vector2(0.75, -0.45), Vector2(0.75, -0.15), Vector2(0.3, 0.05), Vector2(0.35, 0.45), Vector2(0.6, 0.7), Vector2(-0.6, 0.7), Vector2(-0.35, 0.45), Vector2(-0.3, 0.05), Vector2(-0.6, -0.15)]), p)
            ci.draw_line(c + Vector2(-0.6, -0.3) * s, c + Vector2(0.6, -0.3) * s, q, w * 0.6)
        22:  # Coin
            ci.draw_circle(c, s, p)
            _ring(ci, c, s * 0.78, w * 0.8, q)
            for k in range(12):
                var a := TAU * float(k) / 12.0
                ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.86, c + Vector2(cos(a), sin(a)) * s * 0.97, q, w * 0.5)
            _text(ci, c, s, initials(name).substr(0, 1), q, 0.95)
        23:  # Prism
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -0.85), Vector2(0.85, 0.7), Vector2(-0.85, 0.7)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -0.35), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]), q)
            ci.draw_line(c + Vector2(-1, 0.05) * s, c + Vector2(-0.3, 0.05) * s, p.lightened(0.4), w)
        24:  # Loop
            ci.draw_arc(c + Vector2(-0.42, 0) * s, s * 0.42, 0.0, TAU, 32, p, w * 1.4)
            ci.draw_arc(c + Vector2(0.42, 0) * s, s * 0.42, 0.0, TAU, 32, p.lightened(0.25), w * 1.4)
        25:  # Cube
            var top := _pts(c, s, [Vector2(0, -0.95), Vector2(0.85, -0.5), Vector2(0, -0.05), Vector2(-0.85, -0.5)])
            ci.draw_colored_polygon(top, p.lightened(0.25))
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.85, -0.5), Vector2(0, -0.05), Vector2(0, 0.95), Vector2(-0.85, 0.5)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0.85, -0.5), Vector2(0, -0.05), Vector2(0, 0.95), Vector2(0.85, 0.5)]), p.darkened(0.3))
        26:  # Turbine
            ci.draw_circle(c, s, p)
            for k in range(3):
                var a := -PI / 2.0 + TAU * float(k) / 3.0
                var d := Vector2(cos(a), sin(a))
                var n := Vector2(-d.y, d.x)
                ci.draw_colored_polygon(PackedVector2Array([c + n * s * 0.16, c + d * s * 0.6 + n * s * 0.12, c + d * s * 0.86, c - n * s * 0.06]), q)
            ci.draw_circle(c, s * 0.16, q)
        27:  # Drop
            var pts := PackedVector2Array([c + Vector2(0, -1) * s])
            for i in range(19):
                var a := -0.35 + (PI + 0.7) * float(i) / 18.0
                pts.append(c + Vector2(0, 0.3) * s + Vector2(cos(a), sin(a)) * s * 0.62)
            ci.draw_colored_polygon(pts, p)
            ci.draw_arc(c + Vector2(0, 0.3) * s, s * 0.4, PI * 0.55, PI * 0.95, 10, q, w)
        28:  # Compass
            _ring(ci, c, s * 0.92, w, p)
            ci.draw_colored_polygon(star(c, s * 0.8, s * 0.18, 4), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -0.8), Vector2(0.18, -0.18), Vector2(0, 0)]), q)
        29:  # Target
            ci.draw_circle(c, s, p)
            ci.draw_circle(c, s * 0.7, q)
            ci.draw_circle(c, s * 0.45, p)
            ci.draw_circle(c, s * 0.2, q)
        30:  # Pulse
            ci.draw_rect(Rect2(c - Vector2(s, s * 0.7), Vector2(s * 2.0, s * 1.4)), p)
            ci.draw_polyline(_pts(c, s, [Vector2(-0.85, 0.1), Vector2(-0.35, 0.1), Vector2(-0.2, -0.45), Vector2(0.0, 0.5), Vector2(0.18, -0.15), Vector2(0.3, 0.1), Vector2(0.85, 0.1)]), q, w)
        31:  # Spiral
            var sp := PackedVector2Array()
            for i in range(60):
                var t := float(i) / 59.0
                var a := t * TAU * 2.25
                sp.append(c + Vector2(cos(a), sin(a)) * s * (0.1 + 0.85 * t))
            ci.draw_polyline(sp, p, w * 1.2)
        32:  # Pylon
            ci.draw_polyline(_pts(c, s, [Vector2(-0.55, 0.95), Vector2(-0.15, -0.9), Vector2(0.15, -0.9), Vector2(0.55, 0.95)]), p, w)
            ci.draw_line(c + Vector2(-0.8, -0.5) * s, c + Vector2(0.8, -0.5) * s, p, w)
            ci.draw_line(c + Vector2(-0.6, -0.05) * s, c + Vector2(0.6, -0.05) * s, p, w)
            ci.draw_polyline(_pts(c, s, [Vector2(-0.4, 0.4), Vector2(0.25, -0.05), Vector2(-0.25, -0.5), Vector2(0.15, -0.9)]), p.lightened(0.3), w * 0.6)
        33:  # Wing
            for k in range(4):
                var y := -0.6 + k * 0.38
                ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.85, y), Vector2(0.85 - k * 0.3, y - 0.12), Vector2(0.75 - k * 0.3, y + 0.2), Vector2(-0.85, y + 0.25)]), p if k % 2 == 0 else p.darkened(0.2))
        34:  # Hive
            ci.draw_colored_polygon(ngon(c, s * 0.3, 6), p)
            for k in range(6):
                var a := PI / 6.0 + TAU * float(k) / 6.0
                ci.draw_colored_polygon(ngon(c + Vector2(cos(a), sin(a)) * s * 0.6, s * 0.3, 6), p if k % 2 == 0 else p.darkened(0.3))
        35:  # Bars
            for k in range(4):
                var hgt := 0.4 + k * 0.4
                ci.draw_rect(Rect2(c + Vector2(-0.9 + k * 0.48, 0.85 - hgt) * s, Vector2(0.36, hgt) * s), p if k < 3 else p.lightened(0.35))
            ci.draw_line(c + Vector2(-0.95, 0.9) * s, c + Vector2(0.95, 0.9) * s, q.lightened(0.5), w * 0.6)
        36:  # Crescent
            ci.draw_circle(c, s * 0.9, p)
            ci.draw_circle(c + Vector2(0.35, -0.2) * s, s * 0.72, q)
            ci.draw_colored_polygon(star(c + Vector2(0.4, 0.15) * s, s * 0.2, s * 0.08, 4), p)
        37:  # Frost
            for k in range(3):
                var a := PI * float(k) / 3.0
                var d := Vector2(cos(a), sin(a))
                ci.draw_line(c - d * s * 0.92, c + d * s * 0.92, p, w)
                for sgn in [-1.0, 1.0]:
                    var tip: Vector2 = c + d * s * 0.6 * sgn
                    var back: Vector2 = d * s * 0.22 * sgn
                    ci.draw_line(tip, tip + back.rotated(0.8), p, w * 0.7)
                    ci.draw_line(tip, tip + back.rotated(-0.8), p, w * 0.7)
        38:  # Gate
            ci.draw_rect(Rect2(c + Vector2(-0.85, -0.2) * s, Vector2(0.4, 1.1) * s), p)
            ci.draw_rect(Rect2(c + Vector2(0.45, -0.2) * s, Vector2(0.4, 1.1) * s), p)
            ci.draw_arc(c + Vector2(0, -0.2) * s, s * 0.65, PI, TAU, 24, p, s * 0.4)
        39:  # Links
            ci.draw_arc(c + Vector2(-0.3, 0) * s, s * 0.55, 0.0, TAU, 32, p, w * 1.2)
            ci.draw_arc(c + Vector2(0.3, 0) * s, s * 0.55, 0.0, TAU, 32, p.lightened(0.3), w * 1.2)
            ci.draw_arc(c + Vector2(-0.3, 0) * s, s * 0.55, -0.6, 0.6, 8, p, w * 1.2)
        40:  # Monogram Ring
            ci.draw_circle(c, s, p)
            _ring(ci, c, s * 0.82, w * 0.6, q)
            _text(ci, c, s, initials(name), q)
        41:  # Monogram Hex
            ci.draw_colored_polygon(ngon(c, s, 6), p)
            _text(ci, c, s, initials(name), q)
        42:  # Monogram Crest
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.85, -0.9), Vector2(0.85, -0.9), Vector2(0.85, 0.15), Vector2(0, 1), Vector2(-0.85, 0.15)]), p)
            ci.draw_line(c + Vector2(-0.85, -0.62) * s, c + Vector2(0.85, -0.62) * s, q, w * 0.6)
            _text(ci, c + Vector2(0, 0.08) * s, s, initials(name), q, 0.8)
        43:  # Monogram Slab
            ci.draw_rect(Rect2(c - Vector2(s, s * 0.75), Vector2(s * 2.0, s * 1.5)), p)
            ci.draw_rect(Rect2(c + Vector2(-1, 0.55) * s, Vector2(2, 0.2) * s), q)
            _text(ci, c + Vector2(0, -0.08) * s, s, initials(name), q, 0.95)
        44:  # Split
            ci.draw_circle(c, s, p)
            ci.draw_colored_polygon(_semi(c, s, PI / 2.0), q)
            ci.draw_circle(c + Vector2(0, -0.5) * s, s * 0.5, p)
            ci.draw_circle(c + Vector2(0, 0.5) * s, s * 0.5, q)
            _ring(ci, c, s, w * 0.5, p)
        45:  # Triad
            for k in range(3):
                var a := -PI / 2.0 + TAU * float(k) / 3.0
                ci.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.45, s * 0.42, p if k != 0 else p.lightened(0.3))
            ci.draw_circle(c, s * 0.15, q)
        46:  # Rocket
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -1), Vector2(0.3, -0.5), Vector2(0.3, 0.45), Vector2(-0.3, 0.45), Vector2(-0.3, -0.5)]), p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(0.3, 0.05), Vector2(0.65, 0.6), Vector2(0.3, 0.45)]), p.darkened(0.25))
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.3, 0.05), Vector2(-0.65, 0.6), Vector2(-0.3, 0.45)]), p.darkened(0.25))
            ci.draw_circle(c + Vector2(0, -0.35) * s, s * 0.13, q)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.18, 0.5), Vector2(0.18, 0.5), Vector2(0, 0.95)]), Color("ffb347"))
        47:  # Chip
            ci.draw_rect(Rect2(c - Vector2(s, s) * 0.62, Vector2(s, s) * 1.24), p)
            ci.draw_rect(Rect2(c - Vector2(s, s) * 0.32, Vector2(s, s) * 0.64), q)
            for k in range(4):
                var o := -0.45 + k * 0.3
                for side in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
                    var along := Vector2(-side.y, side.x) * o
                    ci.draw_line(c + (side * 0.62 + along) * s, c + (side * 0.92 + along) * s, p, w * 0.7)
        48:  # Exahash Crown
            ci.draw_circle(c, s, p)
            ci.draw_colored_polygon(_pts(c, s, [Vector2(-0.62, 0.42), Vector2(-0.7, -0.38), Vector2(-0.34, -0.02), Vector2(0, -0.6), Vector2(0.34, -0.02),
                Vector2(0.7, -0.38), Vector2(0.62, 0.42)]), q)
            ci.draw_rect(Rect2(c + Vector2(-0.62, 0.5) * s, Vector2(1.24, 0.16) * s), q)
            for x in [-0.7, 0.0, 0.7]:
                ci.draw_circle(c + Vector2(x, -0.42 if x != 0.0 else -0.66) * s, s * 0.09, p.lightened(0.3))
            ci.draw_circle(c + Vector2(0, 0.14) * s, s * 0.12, p)
        49:  # Laurel
            ci.draw_circle(c, s, q)
            ci.draw_circle(c, s * 0.34, p)
            for side: float in [-1.0, 1.0]:
                for k in range(6):
                    var a: float = PI * 0.5 + side * (0.35 + float(k) * 0.36)
                    var at := c + Vector2(cos(a), sin(a)) * s * 0.66
                    ci.draw_colored_polygon(_ellipse(at, s * 0.17, s * 0.07, a + side * 0.9), p)
        50:  # Veteran Star
            ci.draw_circle(c, s, p)
            _ring(ci, c, s * 0.86, w * 0.6, q)
            ci.draw_colored_polygon(star(c + Vector2(0, -0.12) * s, s * 0.5, s * 0.2, 5), q)
            for k in range(2):
                var y := 0.48 + float(k) * 0.2
                ci.draw_polyline(_pts(c, s, [Vector2(-0.34, y), Vector2(0, y + 0.14), Vector2(0.34, y)]), q, w * 0.8)
        51:  # Freight Wheel
            ci.draw_circle(c, s, q)
            ci.draw_circle(c, s * 0.8, p)
            ci.draw_circle(c, s * 0.56, q)
            ci.draw_circle(c, s * 0.2, p)
            for k in range(6):
                var a := TAU * float(k) / 6.0
                ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.2, c + Vector2(cos(a), sin(a)) * s * 0.56, p, w)
            for k2 in range(5):
                var a2 := TAU * float(k2) / 5.0 + 0.3
                ci.draw_circle(c + Vector2(cos(a2), sin(a2)) * s * 0.38, s * 0.05, q)

static func _semi(c: Vector2, r: float, rot: float = 0.0) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(25):
        var a := rot + PI + PI * float(i) / 24.0
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    return pts

static func _eye(c: Vector2, s: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(17):
        var x := -1.0 + 2.0 * float(i) / 16.0
        pts.append(c + Vector2(x, -0.6 * (1.0 - x * x)) * s)
    for i in range(1, 16):
        var x := 1.0 - 2.0 * float(i) / 16.0
        pts.append(c + Vector2(x, 0.6 * (1.0 - x * x)) * s)
    return pts

static func _ellipse(c: Vector2, a: float, b: float, rot: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(41):
        var t := TAU * float(i) / 40.0
        pts.append(c + Vector2(cos(t) * a, sin(t) * b).rotated(rot))
    return pts
