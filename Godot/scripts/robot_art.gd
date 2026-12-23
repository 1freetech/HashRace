extends RefCounted
## v0.229 Pictures of the robots on the ROBOTS market page and on campus.
## The humanoids are BOLT's sheet repainted in each maker's colours, with
## model-specific hardware drawn on in the same art pixels, so all of them
## walk, talk and wave. The four-legged inspector is drawn in full.

const SHEET_PATH := "res://art/characters/tutorial_bot.png"
const FRAME := Vector2i(48, 80)
## The walk-pass frame stands one art pixel lower than the others.
const LOW_FRAME := 5

## body: the shell colour. stripe: the trim. light: face, chest and foot lights.
## joint: hands, knees and waist. parts: [x, y, w, h, colour key] in frame pixels.
const LOOKS := {
    "steward": {"body": Color("9ec9e8"), "stripe": Color("f4f6f7"), "light": Color("52e7ff"), "joint": Color("5a6d80"), "parts": [
        [32, 9, 3, 7, "dark"], [33, 10, 1, 5, "light"], [30, 17, 4, 1, "dark"], [22, 26, 4, 1, "stripe"]]},
    "foreman": {"body": Color("f2b632"), "stripe": Color("1b1f24"), "light": Color("ffd84a"), "joint": Color("565d66"), "parts": [
        [17, 1, 14, 6, "dark"], [18, 2, 12, 5, "hat"], [22, 1, 4, 6, "hat_hi"], [14, 7, 20, 2, "dark"], [15, 7, 18, 1, "hat"],
        [17, 31, 3, 7, "stripe"], [28, 31, 3, 7, "stripe"]]},
    "haulmark": {"body": Color("c8512b"), "stripe": Color("ffd84a"), "light": Color("ff9f43"), "joint": Color("6d757f"), "parts": [
        [6, 21, 11, 10, "dark"], [7, 22, 9, 8, "body"], [8, 23, 7, 2, "stripe"], [31, 21, 11, 10, "dark"], [32, 22, 9, 8, "body"], [33, 23, 7, 2, "stripe"],
        [11, 10, 4, 11, "dark"], [12, 11, 2, 9, "joint"], [33, 10, 4, 11, "dark"], [34, 11, 2, 9, "joint"]]},
    "overseer": {"body": Color("4a4f7c"), "stripe": Color("b48cff"), "light": Color("c9a6ff"), "joint": Color("2f3450"), "parts": [
        [13, 2, 3, 13, "dark"], [14, 3, 1, 11, "light"], [32, 2, 3, 13, "dark"], [33, 3, 1, 11, "light"], [20, 5, 8, 1, "light"]]},
    "paragon": {"body": Color("f7f1e3"), "stripe": Color("e2ad2f"), "light": Color("ffe07a"), "joint": Color("8b6a1e"), "parts": [
        [21, 0, 6, 6, "dark"], [22, 0, 4, 6, "stripe"], [9, 23, 8, 3, "stripe"], [31, 23, 8, 3, "stripe"], [16, 6, 16, 1, "stripe"]]},
}

static var _sheets := {}

static func _look_color(look: Dictionary, key: String) -> Color:
    match key:
        "dark": return Color8(21, 25, 28)
        "hat": return Color("ff8a1f")
        "hat_hi": return Color("ffb35c")
    return look[key]

## BOLT's flat colours, repainted for one model.
static func _repaint(c: Color, look: Dictionary) -> Color:
    if c.a < 0.5:
        return c
    var r := c.r8
    var g := c.g8
    var b := c.b8
    if r == 255 and g == 122:
        return look["stripe"]
    if g >= 140 and g > r + 60 and g > b + 60:
        return look["light"] if g > 200 else (look["light"] as Color).darkened(0.35)
    var v := maxf(c.r, maxf(c.g, c.b))
    if v > 0.55:
        # The shell: keep the sheet's own light and shade.
        var shade := inverse_lerp(0.60, 0.99, v)
        var body: Color = look["body"]
        return body.darkened(0.34 * (1.0 - clampf(shade * 1.25, 0.0, 1.0))).lerp(Color.WHITE, 0.28 if v > 0.97 else 0.0)
    if v > 0.24:
        return (look["joint"] as Color).darkened(clampf(0.75 - v * 1.4, 0.0, 0.5))
    return c

static func sheet(id: String) -> Texture2D:
    if _sheets.has(id):
        return _sheets[id]
    var out: Texture2D = null
    var tex := load(SHEET_PATH) as Texture2D if ResourceLoader.exists(SHEET_PATH) else null
    if tex != null and LOOKS.has(id):
        var look: Dictionary = LOOKS[id]
        var img := tex.get_image()
        if img.is_compressed():
            img.decompress()
        img.convert(Image.FORMAT_RGBA8)
        for y in range(img.get_height()):
            for x in range(img.get_width()):
                img.set_pixel(x, y, _repaint(img.get_pixel(x, y), look))
        for f in range(int(img.get_width() / FRAME.x)):
            var drop := 1 if f == LOW_FRAME else 0
            for p in look["parts"]:
                img.fill_rect(Rect2i(f * FRAME.x + int(p[0]), int(p[1]) + drop, int(p[2]), int(p[3])), _look_color(look, String(p[4])))
        out = ImageTexture.create_from_image(img)
    _sheets[id] = out
    return out

static func frames(id: String) -> Array[Texture2D]:
    var out: Array[Texture2D] = []
    var tex := sheet(id)
    if tex == null:
        return out
    for i in range(int(tex.get_width() / FRAME.x)):
        var part := AtlasTexture.new()
        part.atlas = tex
        part.region = Rect2(Vector2(i * FRAME.x, 0), FRAME)
        out.append(part)
    return out

## The shop picture on the catalog's 240 x 170 stage.
static func draw_shop(c: CanvasItem, id: String, t: float) -> void:
    c.draw_rect(Rect2(0.0, 0.0, 240.0, 170.0), Color("10161c"))
    # A showroom: back wall panels, a lit plinth.
    for i in range(6):
        c.draw_rect(Rect2(4.0 + i * 39.0, 8.0, 36.0, 118.0), Color("161e26"))
        c.draw_rect(Rect2(4.0 + i * 39.0, 8.0, 36.0, 2.0), Color("22303b"))
    var glow: Color = LOOKS[id]["light"] if LOOKS.has(id) else Color("64ff8c")
    c.draw_rect(Rect2(0.0, 126.0, 240.0, 44.0), Color("0c1116"))
    _ellipse(c, Vector2(120.0, 156.0), 62.0, 11.0, Color(glow.r, glow.g, glow.b, 0.25))
    _ellipse(c, Vector2(120.0, 154.0), 54.0, 8.0, Color("29343e"))
    if id == "patch":
        _draw_patch(c, t)
        return
    var tex := sheet(id)
    if tex == null:
        return
    # Waves now and then, blinks in between.
    var beat := fmod(t, 6.0)
    var f := 0
    if t > 0.0 and beat > 4.4:
        f = 6
    elif t > 0.0 and fmod(t, 2.7) < 0.12:
        f = 1
    var s := 1.9
    c.draw_texture_rect_region(tex, Rect2(Vector2(120.0 - 24.0 * s, 156.0 - 79.0 * s), Vector2(FRAME) * s), Rect2(Vector2(f * FRAME.x, 0), FRAME))

static func _ellipse(c: CanvasItem, at: Vector2, rx: float, ry: float, col: Color) -> void:
    var pts := PackedVector2Array()
    for i in range(24):
        var a := TAU * float(i) / 24.0
        pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
    c.draw_colored_polygon(pts, col)

## The four-legged inspector, side on, trotting on the spot.
static func _draw_patch(c: CanvasItem, t: float) -> void:
    var shell := Color("e4c23a")
    var dark := Color("15191c")
    var mid := Color("4a525c")
    var bob := sin(t * 6.0) * 1.0 if t > 0.0 else 0.0
    for i in range(4):
        var far := i % 2 == 1
        var hip := Vector2(76.0 if i < 2 else 152.0, 100.0 + bob) + (Vector2(8.0, -3.0) if far else Vector2.ZERO)
        var swing := sin(t * 6.0 + (PI if i in [1, 2] else 0.0)) * 5.0 if t > 0.0 else (3.0 if far else -3.0)
        var knee := hip + Vector2(-13.0 + swing * 0.4, 25.0)
        var toe := Vector2(hip.x + swing, 152.0 - (3.0 if far else 0.0))
        var leg := mid.darkened(0.35) if far else mid
        c.draw_line(hip, knee, dark, 13.0)
        c.draw_line(knee, toe, dark, 10.0)
        c.draw_line(hip, knee, shell.darkened(0.45) if far else shell, 8.0)
        c.draw_line(knee, toe, leg, 5.0)
        c.draw_circle(knee, 6.0, dark)
        c.draw_circle(knee, 3.0, leg.lightened(0.2))
        c.draw_rect(Rect2(toe + Vector2(-5.0, -3.0), Vector2(10.0, 5.0)), dark)
    var y := 74.0 + bob
    # Body, side vents and the maker's stripe.
    c.draw_rect(Rect2(58.0, y, 118.0, 32.0), dark)
    c.draw_rect(Rect2(61.0, y + 3.0, 112.0, 26.0), shell)
    c.draw_rect(Rect2(61.0, y + 3.0, 112.0, 5.0), shell.lightened(0.35))
    c.draw_rect(Rect2(61.0, y + 22.0, 112.0, 7.0), shell.darkened(0.22))
    for i in range(5):
        c.draw_rect(Rect2(92.0 + i * 8.0, y + 12.0, 4.0, 9.0), dark)
    # Head: a flat sensor block with two camera eyes and a status bar.
    c.draw_rect(Rect2(172.0, y + 2.0, 26.0, 24.0), dark)
    c.draw_rect(Rect2(175.0, y + 5.0, 20.0, 18.0), Color("222a32"))
    c.draw_circle(Vector2(182.0, y + 12.0), 3.5, Color("52e7ff"))
    c.draw_circle(Vector2(191.0, y + 12.0), 3.5, Color("52e7ff"))
    c.draw_rect(Rect2(178.0, y + 18.0, 15.0, 2.0), Color("39ff14") if fmod(t, 1.0) < 0.7 else Color("16610c"))
    # Lidar puck and the thermal mast.
    c.draw_rect(Rect2(140.0, y - 9.0, 20.0, 10.0), dark)
    c.draw_rect(Rect2(142.0, y - 7.0, 16.0, 3.0), Color("ff7a1a"))
    c.draw_line(Vector2(80.0, y), Vector2(80.0, y - 26.0), dark, 5.0)
    c.draw_rect(Rect2(72.0, y - 38.0, 18.0, 13.0), dark)
    c.draw_circle(Vector2(84.0, y - 32.0), 3.5, Color("ff5a5a"))
