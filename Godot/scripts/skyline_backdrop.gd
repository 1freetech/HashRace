extends Control
## A pixel-art mining campus on the horizon: sky, hills with wind turbines,
## power lines, mining halls with lit windows, and the ground in front. The
## start screen and the negotiation screen stand in front of it.
##
## The scene is painted once into a small image (one art pixel is PX screen
## pixels) and only the few things that move are drawn live, so it costs
## almost nothing per frame.

const PX := 3

## Sky top, middle and horizon; far and near hills; hall wall and its lit
## edge; ground far and near; how many windows are lit, 0 to 1.
const PHASES := {
    "night": {"sky": [Color("050817"), Color("0c1733"), Color("1d3a5f")], "hills": [Color("0f1d33"), Color("0a1424")],
        "wall": Color("101c2c"), "edge": Color("27425e"), "ground": [Color("161d25"), Color("262e37")], "lit": 0.72, "stars": 1.0, "cloud": Color("22344f")},
    "dawn": {"sky": [Color("28396a"), Color("8a6a97"), Color("f7c08c")], "hills": [Color("6a5f86"), Color("443f63")],
        "wall": Color("2c2f4a"), "edge": Color("c98f7e"), "ground": [Color("6d6a72"), Color("85817f")], "lit": 0.40, "stars": 0.25, "cloud": Color("f3b79c")},
    "day": {"sky": [Color("2b6cae"), Color("66a6d6"), Color("d3e9ef")], "hills": [Color("86adb4"), Color("5b8a74")],
        "wall": Color("475c72"), "edge": Color("8fa8ba"), "ground": [Color("9a9f98"), Color("aeb2a9")], "lit": 0.22, "stars": 0.0, "cloud": Color("f4f9fb")},
    "dusk": {"sky": [Color("15193a"), Color("5c3b72"), Color("f2895a")], "hills": [Color("40305a"), Color("2b2344")],
        "wall": Color("1f2039"), "edge": Color("b0607a"), "ground": [Color("3b3947"), Color("524f5a")], "lit": 0.60, "stars": 0.45, "cloud": Color("c56b7c")},
}
const LAMPS := [Color("ffd98a"), Color("6ff0a8"), Color("ffd98a"), Color("7fe3ff")]
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

## Where the ground starts, as a share of the height.
@export var horizon := 0.44
@export var phase := "dusk"
## "yard": the concrete pad outside the halls. "grid": a dark neon floor.
@export var ground := "yard"
## Where the sun or moon stands, as shares of the width and the sky's height.
## Below zero: the usual place for the phase.
@export var disc_at := Vector2(-1.0, -1.0)

var _texture: ImageTexture
var _baked := ""
var _time := 0.0
var _tick := 0.0
var _windows: Array = []   # [Rect2, Color]
var _beacons: Array = []   # Vector2
var _turbines: Array = []  # [hub: Vector2, blade: float]
var _stars: Array = []     # Vector2

static func phase_for_hour(hour: float) -> String:
    if hour >= 5.0 and hour < 8.0:
        return "dawn"
    if hour >= 8.0 and hour < 17.0:
        return "day"
    if hour >= 17.0 and hour < 20.0:
        return "dusk"
    return "night"

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    resized.connect(queue_redraw)

func _process(delta: float) -> void:
    if not is_visible_in_tree():
        return
    _time += delta
    # Twelve steps a second is plenty for blinking lights and slow blades.
    _tick += delta
    if _tick >= 1.0 / 12.0:
        _tick = 0.0
        queue_redraw()

func _draw() -> void:
    var key := "%dx%d %s %s %.3f" % [int(size.x), int(size.y), phase, ground, horizon]
    if key != _baked:
        _baked = key
        _bake()
    if _texture == null:
        return
    draw_texture_rect(_texture, Rect2(Vector2.ZERO, _texture.get_size() * float(PX)), false)
    _draw_live()

# -- things that move ---------------------------------------------------------------

func _draw_live() -> void:
    var look: Dictionary = PHASES[phase]
    var px := float(PX)
    for i in range(_stars.size()):
        var glow := sin(_time * (0.7 + float(i % 5) * 0.3) + float(i) * 1.7)
        if glow > 0.55:
            var at: Vector2 = _stars[i]
            draw_rect(Rect2(at * px, Vector2(px, px)), Color(1.0, 1.0, 1.0, (glow - 0.4) * float(look["stars"])))
    # Clouds drift across and wrap.
    var span := size.x + 420.0
    for i in range(5):
        var cx := fposmod(float(i) * 397.0 + _time * (4.0 + float(i % 3) * 2.0), span) - 210.0
        var cy := size.y * horizon * (0.16 + 0.13 * float((i * 3) % 5))
        _cloud(Vector2(cx, cy), 1.0 + float(i % 3) * 0.35, look["cloud"])
    for i in range(_windows.size()):
        # A few windows switch off for a moment.
        if int(floor(_time * 0.6 + float(i) * 0.37)) % 7 == 0:
            draw_rect(Rect2((_windows[i][0] as Rect2).position * px, (_windows[i][0] as Rect2).size * px), (look["wall"] as Color).lightened(0.04))
    if fmod(_time, 1.8) < 0.9:
        for b in _beacons:
            draw_rect(Rect2((b as Vector2) * px, Vector2(px, px)), Color("ff5a4a"))
            draw_circle(((b as Vector2) + Vector2(0.5, 0.5)) * px, 9.0, Color(1.0, 0.3, 0.25, 0.22))
    for k in range(_turbines.size()):
        var hub: Vector2 = _turbines[k][0]
        var r: float = _turbines[k][1]
        for blade in range(3):
            var a := _time * 0.8 + float(k) * 1.1 + TAU * float(blade) / 3.0
            for step in range(int(r)):
                var p := (hub + Vector2(cos(a), sin(a)) * float(step + 1)).floor()
                draw_rect(Rect2(p * px, Vector2(px, px)), (look["edge"] as Color).lightened(0.15))

func _cloud(at: Vector2, scale_value: float, color: Color) -> void:
    var px := float(PX)
    var c := Color(color.r, color.g, color.b, 0.34)
    for row in [[0, 26, 0], [-10, 48, 1], [-18, 66, 2], [-12, 52, 3]]:
        var w := roundf(float(row[1]) * scale_value)
        draw_rect(Rect2((at + Vector2(roundf(float(row[0]) * scale_value), float(row[2])) * px).snapped(Vector2(px, px)), Vector2(w * px, px * 2.0)), c)

# -- the painted scene ----------------------------------------------------------------

func _bake() -> void:
    var w := int(ceilf(size.x / float(PX)))
    var h := int(ceilf(size.y / float(PX)))
    _windows.clear()
    _beacons.clear()
    _turbines.clear()
    _stars.clear()
    if w < 8 or h < 8:
        _texture = null
        return
    var look: Dictionary = PHASES[phase]
    var hz := int(float(h) * horizon)
    var img := Image.create(w, h, false, Image.FORMAT_RGB8)
    _paint_sky(img, w, hz, look)
    _paint_ground(img, w, h, hz, look)
    _paint_sky_lights(img, w, hz, look)
    _paint_hills(img, w, hz, look)
    _paint_power_line(img, w, hz, look)
    _paint_halls(img, w, hz, look)
    _texture = ImageTexture.create_from_image(img)

## Banded colours with ordered dithering, the way a small palette would do it.
## The dither repeats every four pixels, so one strip is painted and tiled.
func _paint_sky(img: Image, w: int, hz: int, look: Dictionary) -> void:
    var bands := 12
    var sky: Array = []
    for i in range(bands + 1):
        var f := float(i) / float(bands)
        sky.append((look["sky"][0] as Color).lerp(look["sky"][1], f * 2.0) if f < 0.5 else (look["sky"][1] as Color).lerp(look["sky"][2], f * 2.0 - 1.0))
    for y in range(hz):
        for x in range(4):
            var v := float(y) / float(hz) * float(bands - 1) + (float(BAYER[(y % 4) * 4 + x]) + 0.5) / 16.0
            img.set_pixel(x, y, sky[mini(int(v), bands)])
    var done := 4
    while done < w:
        img.blit_rect(img.get_region(Rect2i(0, 0, mini(done, w - done), hz)), Rect2i(0, 0, mini(done, w - done), hz), Vector2i(done, 0))
        done *= 2

## Slabs in perspective: joints meet at the middle of the horizon, and cross
## joints close up towards it.
func _paint_ground(img: Image, w: int, h: int, hz: int, look: Dictionary) -> void:
    var neon := ground == "grid"
    var rows := maxi(1, h - hz)
    for y in range(hz, h):
        var d := float(y - hz) + 1.0
        var fade := d / float(rows)
        var base: Color = Color("04090c").lerp(Color("081318"), fade) if neon else (look["ground"][0] as Color).lerp(look["ground"][1], fade)
        var joint := base.lerp(Color("39ff14"), 0.10 + 0.22 * fade) if neon else base.darkened(0.14)
        # A cross joint falls on this row when the slab number changes.
        var slab := int(floor(81.0 / (d + 6.0) + 0.35))
        var next := int(floor(81.0 / (d + 7.0) + 0.35))
        var cross := slab != next and d > 5.0
        img.fill_rect(Rect2i(0, y, w, 1), joint if cross else base)
        if cross or d <= 9.0:
            continue
        # Joints fade out before they get thinner than a pixel.
        var step := d + 6.0
        for n in range(-int(float(w) * 0.5 / step) - 1, int(float(w) * 0.5 / step) + 2):
            _dot(img, int(float(w) * 0.5 + float(n) * step), y, joint)
    if neon:
        return
    for i in range(int(float(w * rows) / 30.0)):
        var at := Vector2i(_roll(i, 81) % w, hz + _roll(i, 83) % rows)
        var c := img.get_pixelv(at)
        img.set_pixelv(at, c.darkened(0.10) if i % 2 == 0 else c.lightened(0.05))

func _roll(n: int, salt: int) -> int:
    var v := (n * 374761393 + salt * 668265263) & 0x7fffffff
    v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
    return v ^ (v >> 16)

func _dot(img: Image, x: int, y: int, c: Color) -> void:
    if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
        img.set_pixel(x, y, c)

func _paint_sky_lights(img: Image, w: int, hz: int, look: Dictionary) -> void:
    var stars := float(look["stars"])
    if stars > 0.0:
        for i in range(int(float(w) * 0.34 * stars)):
            var at := Vector2i(_roll(i, 3) % w, _roll(i, 7) % maxi(1, int(float(hz) * 0.72)))
            img.set_pixelv(at, img.get_pixelv(at).lerp(Color.WHITE, 0.25 + 0.45 * float(_roll(i, 11) % 10) / 10.0))
            if i % 6 == 0:
                _stars.append(Vector2(at))
    # The sun low on the horizon, or the moon.
    var disc := {"night": [0.80, 0.24, 9, Color("e9f0ff")], "dawn": [0.24, 0.80, 13, Color("fff0c9")],
        "day": [0.74, 0.22, 10, Color("fffbe0")], "dusk": [0.70, 0.84, 15, Color("ffd9a0")]}
    var s: Array = disc[phase]
    var share := disc_at if disc_at.x >= 0.0 else Vector2(float(s[0]), float(s[1]))
    var c := Vector2i(int(float(w) * share.x), int(float(hz) * share.y))
    var r := int(s[2])
    var glow := r * 4
    for y in range(-glow, glow + 1):
        for x in range(-glow, glow + 1):
            var at := c + Vector2i(x, y)
            if at.x < 0 or at.y < 0 or at.x >= w or at.y >= hz:
                continue
            var dist := sqrt(float(x * x + y * y))
            if dist <= float(r):
                var crater := phase == "night" and ((x + 3) * (x + 3) + (y + 2) * (y + 2) < 6 or (x - 4) * (x - 4) + (y - 3) * (y - 3) < 5)
                img.set_pixelv(at, (s[3] as Color).darkened(0.14) if crater else s[3])
            elif dist < float(glow):
                # Three flat rings read as pixel art better than a smooth blur.
                var ring := 0.22 if dist < float(r) * 1.7 else (0.12 if dist < float(r) * 2.7 else 0.05)
                img.set_pixelv(at, img.get_pixelv(at).lerp(s[3], ring))

func _hill(x: float, layer: int) -> float:
    if layer == 0:
        return 25.0 + 11.0 * sin(x * 0.017 + 0.6) + 6.0 * sin(x * 0.041 + 2.0) + 2.0 * sin(x * 0.13)
    return 13.0 + 6.0 * sin(x * 0.023 + 3.1) + 4.0 * sin(x * 0.057 + 0.4) + 1.5 * sin(x * 0.17)

func _paint_hills(img: Image, w: int, hz: int, look: Dictionary) -> void:
    for layer in range(2):
        var c: Color = look["hills"][layer]
        for x in range(w):
            var top := hz - int(_hill(float(x), layer))
            img.fill_rect(Rect2i(x, top, 1, hz - top), c)
            _dot(img, x, top, c.lightened(0.10))
        if layer == 0:
            # Turbines stand on the far ridge.
            var x := 24
            var n := 0
            while x < w - 10:
                var foot := hz - int(_hill(float(x), 0))
                var tall := 24 + _roll(n, 5) % 9
                var pole := c.lightened(0.24)
                img.fill_rect(Rect2i(x, maxi(0, foot - tall), 1, mini(tall, foot)), pole)
                _turbines.append([Vector2(x, foot - tall), 9.0 + float(_roll(n, 9) % 3)])
                x += 58 + _roll(n, 13) % 46
                n += 1

func _paint_line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
    var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
    for i in range(n + 1):
        var p := a.lerp(b, float(i) / float(n))
        _dot(img, int(p.x), int(p.y), c)

func _paint_power_line(img: Image, w: int, hz: int, look: Dictionary) -> void:
    var steel := (look["wall"] as Color).lerp(look["edge"], 0.35)
    var prev := Vector2(-1.0, -1.0)
    var x := 10
    while x < w + 120:
        var top := Vector2(x, hz - 58)
        _paint_line(img, top, Vector2(x - 6, hz), steel)
        _paint_line(img, top, Vector2(x + 6, hz), steel)
        for k in range(5):
            var y := hz - 50 + k * 10
            var half := 1.0 + float(k) * 1.1
            _paint_line(img, Vector2(x - half, y), Vector2(x + half + 1.0, y + 10), steel)
            _paint_line(img, Vector2(x + half, y), Vector2(x - half - 1.0, y + 10), steel)
        for arm in range(3):
            var ay := hz - 54 + arm * 8
            img.fill_rect(Rect2i(x - 8 + arm, ay, 17 - arm * 2, 1).intersection(Rect2i(0, 0, w, img.get_height())), steel)
        if prev.x >= 0.0:
            for arm in range(3):
                for side in [-1.0, 1.0]:
                    var from := prev + Vector2(side * (8.0 - float(arm)), 4.0 + float(arm) * 8.0)
                    var to := top + Vector2(side * (8.0 - float(arm)), 4.0 + float(arm) * 8.0)
                    for step in range(int(to.x - from.x)):
                        var f := float(step) / (to.x - from.x)
                        var at := Vector2i(int(from.x) + step, int(lerpf(from.y, to.y, f) + sin(f * PI) * 9.0))
                        if at.x >= 0 and at.x < w and at.y >= 0:
                            img.set_pixelv(at, img.get_pixelv(at).lerp(steel, 0.65))
        prev = top
        x += 112

func _paint_halls(img: Image, w: int, hz: int, look: Dictionary) -> void:
    var wall: Color = look["wall"]
    var edge: Color = look["edge"]
    var lit := float(look["lit"])
    var bounds := Rect2i(0, 0, w, img.get_height())
    var x := -8
    var n := 0
    while x < w:
        var kind := _roll(n, 21) % 5
        var bw := 26 + _roll(n, 23) % 34
        var bh := 13 + _roll(n, 27) % 10
        if kind == 1:
            bw = 16 + _roll(n, 23) % 10
            bh = 30 + _roll(n, 27) % 18
        var tone := wall.lightened(0.03 * float(_roll(n, 31) % 3))
        var top := hz - bh
        img.fill_rect(Rect2i(x, top, bw, bh).intersection(bounds), tone)
        img.fill_rect(Rect2i(x, top, bw, 1).intersection(bounds), edge)
        img.fill_rect(Rect2i(x + bw - 2, top + 1, 2, bh - 1).intersection(bounds), tone.darkened(0.22))
        if kind == 1:
            # Office tower: a window grid and a beacon on the mast.
            for wy in range(top + 4, hz - 3, 4):
                for wx in range(x + 3, x + bw - 4, 4):
                    _window(img, Rect2i(wx, wy, 2, 2), n * 131 + wx * 7 + wy, lit, tone, bounds)
            img.fill_rect(Rect2i(x + bw / 2, top - 8, 1, 8).intersection(bounds), edge.darkened(0.2))
            if x + bw / 2 > 0 and x + bw / 2 < w:
                _beacons.append(Vector2(x + bw / 2, top - 9))
        elif kind == 2:
            # Containers, stacked two high, each with its own stripe.
            for row in range(2):
                for cx in range(x, x + bw - 8, 13):
                    var shell := tone.lerp([Color("2f7d5a"), Color("3a6ea8"), Color("b5652f")][_roll(cx, row + 41) % 3], 0.32)
                    img.fill_rect(Rect2i(cx, hz - 7 - row * 7, 12, 6).intersection(bounds), shell)
                    img.fill_rect(Rect2i(cx, hz - 7 - row * 7, 12, 1).intersection(bounds), shell.lightened(0.18))
                    _window(img, Rect2i(cx + 9, hz - 4 - row * 7, 1, 1), cx * 3 + row, 0.9, shell, bounds)
        else:
            # Mining hall: a fan wall, a lit window band and roof vents.
            for vx in range(x + 4, x + bw - 6, 9):
                img.fill_rect(Rect2i(vx, top - 3, 5, 3).intersection(bounds), tone.lightened(0.06))
                img.fill_rect(Rect2i(vx, top - 3, 5, 1).intersection(bounds), edge.darkened(0.15))
            for wx in range(x + 3, x + bw - 4, 4):
                _window(img, Rect2i(wx, top + 4, 3, 1), n * 17 + wx * 5, lit + 0.2, tone, bounds)
            for fx in range(x + 3, x + bw - 6, 7):
                img.fill_rect(Rect2i(fx, hz - 8, 5, 5).intersection(bounds), tone.darkened(0.35))
                img.fill_rect(Rect2i(fx + 2, hz - 6, 1, 1).intersection(bounds), LAMPS[1] if _roll(fx, 51) % 3 != 0 else edge)
            if kind == 3:
                img.fill_rect(Rect2i(x + bw - 10, top - 14, 3, 14).intersection(bounds), tone.lightened(0.05))
                img.fill_rect(Rect2i(x + bw - 10, top - 13, 3, 1).intersection(bounds), Color("c9503f").lerp(tone, 0.35))
        x += bw + 2 + _roll(n, 37) % 7
        n += 1
    # A verge and a fence between the halls and the yard.
    if ground == "yard":
        var grass: Color = (look["ground"][0] as Color).lerp(Color("4c8a48"), 0.55)
        img.fill_rect(Rect2i(0, hz, w, 3), grass)
        img.fill_rect(Rect2i(0, hz + 3, w, 1), grass.darkened(0.3))
        for fx in range(0, w, 9):
            img.fill_rect(Rect2i(fx, hz - 3, 1, 4), edge.darkened(0.1))
        img.fill_rect(Rect2i(0, hz - 3, w, 1), edge.darkened(0.25))
    else:
        img.fill_rect(Rect2i(0, hz, w, 1), Color("39ff14").darkened(0.35))

func _window(img: Image, r: Rect2i, salt: int, lit: float, wall: Color, bounds: Rect2i) -> void:
    var box := r.intersection(bounds)
    if not box.has_area():
        return
    if float(_roll(salt, 61) % 100) / 100.0 < lit:
        var lamp: Color = (LAMPS[_roll(salt, 67) % LAMPS.size()] as Color).lerp(wall, 0.15)
        img.fill_rect(box, lamp)
        if _roll(salt, 71) % 5 == 0:
            _windows.append([Rect2(box), lamp])
    else:
        img.fill_rect(box, wall.lightened(0.10))
