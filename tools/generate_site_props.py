#!/usr/bin/env python3
"""Draw the campus site props (switchgear, cooling, safety and utility kit)
as full-resolution pixel art.

Every sprite is authored at its final on-screen size: one image pixel is one
world pixel, so nothing is upscaled in the game. The style follows the campus
equipment art (kVA transformer, substation): dark outlines, light from the
upper left, bevelled steel, amber status lamps, bolts and hazard striping.

Run from the repository root:  python3 tools/generate_site_props.py
Writes Godot/art/props/site_props/<name>.png
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "Godot" / "art" / "props" / "site_props"

# Palette -------------------------------------------------------------------
OUTLINE = (21, 25, 28, 255)
STEEL_D = (46, 53, 58, 255)
STEEL = (70, 79, 86, 255)
STEEL_L = (104, 115, 122, 255)
STEEL_H = (146, 158, 164, 255)
GREY_D = (88, 92, 92, 255)
GREY = (128, 132, 130, 255)
GREY_L = (166, 170, 166, 255)
GREY_H = (198, 202, 196, 255)
CONC_D = (112, 112, 104, 255)
CONC = (150, 150, 140, 255)
CONC_L = (180, 180, 170, 255)
GREEN_D = (52, 70, 52, 255)
GREEN = (78, 100, 74, 255)
GREEN_L = (110, 134, 102, 255)
GREEN_H = (146, 168, 134, 255)
AMBER = (244, 176, 52, 255)
AMBER_D = (184, 118, 28, 255)
YELLOW = (240, 200, 48, 255)
YELLOW_D = (176, 138, 24, 255)
BLACK = (28, 30, 32, 255)
RED = (200, 44, 40, 255)
RED_D = (130, 26, 26, 255)
RED_L = (236, 96, 80, 255)
CYAN = (82, 220, 232, 255)
GREEN_LED = (90, 240, 120, 255)
BLUE = (48, 104, 196, 255)
BLUE_D = (28, 62, 128, 255)
BLUE_L = (96, 150, 228, 255)
WHITE = (232, 236, 232, 255)
WOOD_D = (98, 62, 34, 255)
WOOD = (142, 94, 52, 255)
WOOD_L = (184, 132, 80, 255)
COPPER = (196, 120, 64, 255)
GLASS = (60, 96, 120, 255)
GLASS_L = (120, 176, 200, 255)
NONE = (0, 0, 0, 0)


class Art:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), NONE)
        self.d = ImageDraw.Draw(self.img)

    # primitives (inclusive pixel rectangles) --------------------------------
    def rect(self, x, y, w, h, c):
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), c)

    def hline(self, x, y, w, c):
        self.rect(x, y, w, 1, c)

    def vline(self, x, y, h, c):
        self.rect(x, y, 1, h, c)

    def line(self, a, b, c, width=1):
        self.d.line([a, b], fill=c, width=width)

    def ellipse(self, x, y, w, h, c, outline=None):
        self.d.ellipse([x, y, x + w - 1, y + h - 1], fill=c, outline=outline)

    # composites --------------------------------------------------------------
    def bevel(self, x, y, w, h, base, light, dark, hi=None):
        """Filled block with a lit top/left edge and shaded bottom/right."""
        self.rect(x, y, w, h, base)
        self.hline(x, y, w, hi or light)
        self.vline(x, y, h, light)
        self.hline(x, y + h - 1, w, dark)
        self.vline(x + w - 1, y, h, dark)

    def cabinet(self, x, y, w, h, top, body=(STEEL, STEEL_L, STEEL_D, STEEL_H), roof_h=4):
        """Equipment housing seen at 3/4: a lit roof strip over the front face."""
        base, light, dark, hi = body
        self.rect(x, y, w, h, OUTLINE)
        self.bevel(x + 1, y + 1, w - 2, roof_h, light, hi, base, hi)
        self.bevel(x + 1, y + 1 + roof_h, w - 2, h - 2 - roof_h, base, light, dark)
        self.hline(x + 1, y + 1 + roof_h, w - 2, dark)

    def door(self, x, y, w, h, body=(STEEL, STEEL_L, STEEL_D), handle=GREY_H):
        base, light, dark = body
        self.rect(x, y, w, h, dark)
        self.bevel(x + 1, y + 1, w - 2, h - 2, base, light, dark)
        hy = y + h // 2 - 2
        self.rect(x + w - 4, hy, 2, 4, OUTLINE)
        self.vline(x + w - 4, hy, 3, handle)

    def louver(self, x, y, w, h, slat=STEEL_D, gap=BLACK):
        self.rect(x, y, w, h, gap)
        for yy in range(y + 1, y + h - 1, 2):
            self.hline(x + 1, yy, w - 2, slat)

    def bolt(self, x, y):
        self.px(x, y, GREY_H)
        self.px(x + 1, y + 1, OUTLINE)

    def bolts(self, x, y, w, h):
        for bx, by in ((x, y), (x + w - 2, y), (x, y + h - 2), (x + w - 2, y + h - 2)):
            self.bolt(bx, by)

    def lamp(self, x, y, c=AMBER):
        self.rect(x - 1, y - 1, 4, 4, OUTLINE)
        self.rect(x, y, 2, 2, c)
        self.px(x, y, WHITE)

    def led(self, x, y, c):
        self.px(x, y, c)
        self.px(x + 1, y, OUTLINE)

    def hazard(self, x, y, w, h):
        self.rect(x, y, w, h, BLACK)
        for i in range(-h, w, 6):
            for yy in range(h):
                for k in range(3):
                    xx = i + yy + k
                    if 0 <= xx < w:
                        self.px(x + xx, y + yy, YELLOW)

    def plate(self, x, y, w, h, c=GREY_H):
        self.rect(x, y, w, h, OUTLINE)
        self.rect(x + 1, y + 1, w - 2, h - 2, c)
        for i in range(x + 2, x + w - 2, 2):
            self.px(i, y + h // 2, STEEL_D)

    def warning(self, cx, y):
        """Yellow high-voltage triangle, 7 px tall."""
        for row in range(7):
            half = row // 2 + 1 if row else 0
            self.hline(cx - half, y + row, half * 2 + 1, OUTLINE if row in (0, 6) else YELLOW)
            self.px(cx - half, y + row, OUTLINE)
            self.px(cx + half, y + row, OUTLINE)
        self.vline(cx, y + 2, 2, OUTLINE)
        self.px(cx, y + 5, OUTLINE)

    def plinth(self, x, y, w, h=4):
        self.rect(x, y, w, h, OUTLINE)
        self.bevel(x + 1, y, w - 2, h - 1, CONC, CONC_L, CONC_D)

    def skid(self, x, y, w, h=4):
        self.rect(x, y, w, h, OUTLINE)
        self.bevel(x + 1, y + 1, w - 2, h - 2, STEEL_D, STEEL, OUTLINE)
        for i in range(x + 4, x + w - 4, 10):
            self.vline(i, y + 1, h - 2, STEEL)

    def fan(self, cx, cy, r):
        self.ellipse(cx - r, cy - r, 2 * r + 1, 2 * r + 1, OUTLINE)
        self.ellipse(cx - r + 1, cy - r + 1, 2 * r - 1, 2 * r - 1, STEEL_D)
        for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            for t in range(1, r):
                self.px(cx + dx * t - dy * (t // 3), cy + dy * t + dx * (t // 3), STEEL_L)
        self.ellipse(cx - r + 1, cy - r + 1, 2 * r - 1, 2 * r - 1, None, outline=STEEL)
        self.rect(cx - 1, cy - 1, 3, 3, GREY_H)
        self.px(cx, cy, STEEL_D)

    def cylinder(self, x, y, w, h, base, light, dark, cap=True):
        """Vertical tank: shaded columns and an elliptical top."""
        self.rect(x, y + 2, w, h - 2, OUTLINE)
        for i in range(1, w - 1):
            t = i / max(1, w - 2)
            c = light if t < 0.3 else (base if t < 0.75 else dark)
            self.vline(x + i, y + 3, h - 4, c)
        self.vline(x + max(2, w // 4), y + 4, h - 7, GREY_H)
        if cap:
            self.ellipse(x, y, w, 6, OUTLINE)
            self.ellipse(x + 1, y + 1, w - 2, 4, light)

    def tank_h(self, x, y, w, h, base, light, dark):
        """Horizontal vessel with rounded ends."""
        r = h // 2
        self.ellipse(x, y, h, h, OUTLINE)
        self.ellipse(x + w - h, y, h, h, OUTLINE)
        self.rect(x + r, y, w - h, h, OUTLINE)
        self.ellipse(x + 1, y + 1, h - 2, h - 2, base)
        self.ellipse(x + w - h + 1, y + 1, h - 2, h - 2, base)
        self.rect(x + r, y + 1, w - h, h - 2, base)
        self.rect(x + r - 2, y + 2, w - h + 4, 2, light)
        self.hline(x + r - 1, y + 2, w - h + 2, GREY_H)
        self.rect(x + r, y + h - 4, w - h, 3, dark)

    def insulator(self, x, y, h, c=GREY_H, dark=GREY):
        """Stacked porcelain sheds on a stalk."""
        self.vline(x + 1, y, h, OUTLINE)
        for yy in range(y + 1, y + h - 1, 3):
            self.rect(x - 1, yy, 5, 2, OUTLINE)
            self.hline(x, yy, 3, c)
            self.px(x + 2, yy, dark)
        self.rect(x, y - 2, 3, 3, OUTLINE)
        self.px(x + 1, y - 1, COPPER)

    def pipe_h(self, x, y, w, c=STEEL_L, dark=STEEL_D):
        self.rect(x, y - 1, w, 4, OUTLINE)
        self.hline(x, y, w, c)
        self.hline(x, y + 1, w, dark)

    def pipe_v(self, x, y, h, c=STEEL_L, dark=STEEL_D):
        self.rect(x - 1, y, 4, h, OUTLINE)
        self.vline(x, y, h, c)
        self.vline(x + 1, y, h, dark)

    def finish(self):
        """1 px outline around the silhouette, for a crisp read on any ground."""
        src = self.img.copy()
        sp = src.load()
        dp = self.img.load()
        for yy in range(self.h):
            for xx in range(self.w):
                if sp[xx, yy][3] != 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = xx + dx, yy + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and sp[nx, ny][3] == 255 and sp[nx, ny] != OUTLINE:
                        dp[xx, yy] = OUTLINE
                        break
        return self.img


# Items ----------------------------------------------------------------------
# Each function returns the finished image. Sizes are world pixels; the field
# operator is about 64 px tall, so cabinets stand roughly head height.

def ats():
    a = Art(88, 62)
    a.plinth(1, 56, 86, 5)
    for i in range(3):
        x = 3 + i * 27
        a.cabinet(x, 8, 28, 49, None)
        a.door(x + 3, 16, 22, 36)
        a.plate(x + 6, 19, 14, 5)
        a.lamp(x + 7, 28, AMBER if i != 1 else GREEN_LED)
        a.lamp(x + 15, 28, RED if i == 2 else AMBER)
        a.louver(x + 6, 41, 14, 7)
    a.warning(44, 1)
    a.rect(32, 8, 25, 2, OUTLINE)
    return a.finish()


def handhole():
    # Concrete pull box with a bolted steel lid and a yellow marker post.
    a = Art(48, 36)
    a.rect(2, 18, 40, 16, OUTLINE)
    a.bevel(3, 19, 38, 14, CONC, CONC_L, CONC_D)
    a.rect(7, 21, 30, 10, OUTLINE)
    a.bevel(8, 22, 28, 8, STEEL, STEEL_L, STEEL_D)
    for i in range(10, 34, 4):
        a.vline(i, 23, 6, STEEL_D)
    a.bolts(9, 23, 26, 6)
    a.rect(18, 24, 8, 3, OUTLINE)
    a.hline(19, 25, 6, YELLOW)
    # marker post
    a.rect(41, 2, 5, 30, OUTLINE)
    a.rect(42, 3, 3, 28, YELLOW)
    a.vline(42, 3, 28, (250, 226, 120, 255))
    a.rect(42, 8, 3, 3, BLACK)
    a.rect(42, 15, 3, 2, BLACK)
    return a.finish()


def bollards():
    a = Art(56, 38)
    for i in range(4):
        x = 2 + i * 14
        a.ellipse(x - 1, 33, 12, 5, (60, 60, 56, 255))
        a.rect(x, 6, 10, 30, OUTLINE)
        a.rect(x + 1, 7, 8, 28, YELLOW)
        a.vline(x + 2, 8, 26, (252, 232, 140, 255))
        a.vline(x + 7, 8, 26, YELLOW_D)
        a.rect(x + 1, 13, 8, 3, BLACK)
        a.rect(x + 1, 22, 8, 3, BLACK)
        a.ellipse(x, 3, 10, 6, OUTLINE)
        a.ellipse(x + 1, 4, 8, 4, (252, 232, 140, 255))
    return a.finish()


def cooling_unit():
    a = Art(92, 56)
    a.skid(1, 50, 90, 5)
    a.cabinet(3, 14, 86, 37, None)
    for i in range(4):
        a.louver(8 + i * 20, 24, 16, 20)
    a.lamp(84, 22, GREEN_LED)
    # fan deck on the roof
    a.rect(5, 2, 82, 14, OUTLINE)
    a.bevel(6, 3, 80, 12, STEEL_L, STEEL_H, STEEL)
    for i in range(3):
        a.fan(19 + i * 27, 9, 6)
    a.pipe_h(0, 40, 4, CYAN, (40, 140, 150, 255))
    a.pipe_h(88, 30, 4, CYAN, (40, 140, 150, 255))
    return a.finish()


def electrical_unit():
    a = Art(56, 64)
    a.plinth(1, 58, 54, 5)
    a.cabinet(4, 6, 48, 53, None, roof_h=5)
    a.door(8, 15, 19, 40)
    a.door(29, 15, 19, 40)
    a.warning(17, 20)
    a.plate(33, 19, 12, 5)
    a.lamp(34, 28, GREEN_LED)
    a.lamp(40, 28, AMBER)
    a.louver(10, 44, 14, 6)
    a.louver(31, 44, 14, 6)
    # conduits into the roof
    for x in (14, 24, 36):
        a.pipe_v(x, 0, 7, GREY_H, GREY)
    return a.finish()


def energy_unit():
    # Battery storage enclosure: ribbed doors, HVAC and a status column.
    a = Art(94, 60)
    a.plinth(1, 54, 92, 5)
    a.cabinet(3, 8, 88, 47, None, roof_h=5)
    for i in range(4):
        x = 7 + i * 17
        a.door(x, 16, 15, 34, (GREY_L, GREY_H, GREY))
        for yy in range(19, 46, 3):
            a.hline(x + 2, yy, 10, GREY)
    a.cabinet(76, 16, 12, 34, None, (STEEL_D, STEEL, OUTLINE, STEEL_L), roof_h=2)
    a.lamp(81, 22, GREEN_LED)
    a.lamp(81, 28, GREEN_LED)
    a.lamp(81, 34, AMBER)
    a.rect(20, 2, 22, 8, OUTLINE)
    a.bevel(21, 3, 20, 6, STEEL_L, STEEL_H, STEEL)
    a.fan(31, 6, 3)
    a.plate(52, 3, 18, 5, YELLOW)
    return a.finish()


def harmonic_filter():
    a = Art(82, 62)
    a.plinth(1, 56, 80, 5)
    a.cabinet(3, 22, 76, 35, None)
    a.door(7, 30, 22, 23)
    a.door(31, 30, 22, 23)
    a.louver(57, 30, 18, 22)
    a.lamp(12, 34, AMBER)
    a.lamp(36, 34, GREEN_LED)
    # capacitor cans and air-core reactors on top
    for i in range(4):
        a.cylinder(6 + i * 12, 6, 9, 17, GREY_L, GREY_H, GREY)
        a.insulator(9 + i * 12, 2, 5)
    for x in (56, 68):
        a.rect(x - 1, 6, 12, 17, OUTLINE)
        for yy in range(7, 22, 2):
            a.hline(x, yy, 10, COPPER if yy % 4 == 1 else (150, 88, 44, 255))
    return a.finish()


def bench():
    a = Art(72, 44)
    # work top
    a.rect(2, 14, 68, 8, OUTLINE)
    a.bevel(3, 15, 66, 6, WOOD, WOOD_L, WOOD_D)
    # legs and shelf
    for x in (5, 63):
        a.rect(x, 21, 4, 21, OUTLINE)
        a.vline(x + 1, 22, 19, STEEL_L)
        a.vline(x + 2, 22, 19, STEEL)
    a.rect(8, 33, 56, 4, OUTLINE)
    a.hline(9, 34, 54, STEEL_L)
    a.hline(9, 35, 54, STEEL)
    # toolbox, vise, laptop
    a.rect(10, 4, 20, 11, OUTLINE)
    a.bevel(11, 5, 18, 9, RED, RED_L, RED_D)
    a.rect(16, 2, 8, 3, OUTLINE)
    a.hline(11, 9, 18, RED_D)
    a.rect(50, 7, 12, 8, OUTLINE)
    a.bevel(51, 8, 10, 6, BLUE_D, BLUE, OUTLINE)
    a.rect(53, 9, 6, 3, GLASS_L)
    a.rect(36, 8, 8, 7, OUTLINE)
    a.rect(37, 9, 6, 5, STEEL_L)
    a.hline(34, 10, 12, STEEL_D)
    # crates under the shelf
    a.rect(14, 26, 14, 8, OUTLINE)
    a.bevel(15, 27, 12, 6, WOOD, WOOD_L, WOOD_D)
    a.rect(40, 28, 10, 6, OUTLINE)
    a.bevel(41, 29, 8, 4, GREEN, GREEN_L, GREEN_D)
    return a.finish()


def lightning_protection():
    a = Art(28, 72)
    a.plinth(3, 66, 22, 5)
    a.rect(9, 60, 10, 7, OUTLINE)
    a.bevel(10, 61, 8, 5, CONC, CONC_L, CONC_D)
    # tapered steel mast
    a.rect(12, 8, 4, 53, OUTLINE)
    a.vline(13, 9, 51, STEEL_H)
    a.vline(14, 9, 51, STEEL)
    for yy in (20, 34, 48):
        a.rect(11, yy, 6, 2, OUTLINE)
    # air terminal
    a.vline(13, 0, 9, COPPER)
    a.px(13, 0, WHITE)
    a.rect(11, 6, 6, 3, OUTLINE)
    a.hline(12, 7, 4, COPPER)
    # down conductor to the ground rod
    for yy in range(9, 62):
        a.px(17 + (1 if yy > 30 else 0), yy, COPPER)
    a.rect(18, 60, 5, 4, OUTLINE)
    a.rect(19, 61, 3, 2, COPPER)
    a.lamp(4, 40, RED)
    a.hline(6, 41, 6, OUTLINE)
    return a.finish()


def load_bank():
    a = Art(92, 56)
    a.skid(1, 50, 90, 5)
    a.cabinet(3, 10, 86, 41, None, (GREY_L, GREY_H, GREY, WHITE))
    # resistor grille ends and control panel
    a.louver(7, 18, 30, 28, GREY, (60, 30, 24, 255))
    for yy in range(19, 45, 4):
        a.hline(8, yy, 28, (220, 90, 50, 255))
    a.louver(41, 18, 22, 28, GREY, BLACK)
    a.rect(67, 18, 18, 28, OUTLINE)
    a.bevel(68, 19, 16, 26, STEEL, STEEL_L, STEEL_D)
    a.rect(70, 22, 12, 6, (20, 50, 30, 255))
    a.hline(71, 24, 8, GREEN_LED)
    a.lamp(71, 33, RED)
    a.lamp(78, 33, AMBER)
    a.plate(70, 39, 12, 4)
    a.hazard(4, 46, 84, 3)
    # exhaust hood
    a.rect(10, 2, 26, 10, OUTLINE)
    a.bevel(11, 3, 24, 8, STEEL, STEEL_L, STEEL_D)
    a.louver(13, 5, 20, 5)
    return a.finish()


def eyewash():
    a = Art(36, 56)
    a.plinth(4, 50, 28, 5)
    a.rect(15, 14, 6, 37, OUTLINE)
    a.vline(16, 15, 35, GREEN_H)
    a.vline(17, 15, 35, GREEN_L)
    a.vline(18, 15, 35, GREEN)
    a.pipe_h(18, 42, 10, GREEN_L, GREEN_D)
    a.rect(26, 38, 6, 6, OUTLINE)
    a.rect(27, 39, 4, 4, YELLOW)
    # bowl
    a.rect(6, 24, 24, 6, OUTLINE)
    a.ellipse(6, 20, 24, 8, OUTLINE)
    a.ellipse(7, 21, 22, 6, YELLOW)
    a.ellipse(10, 22, 16, 4, YELLOW_D)
    a.rect(7, 25, 22, 4, YELLOW)
    a.px(14, 22, CYAN)
    a.px(21, 22, CYAN)
    # green safety sign
    a.rect(7, 1, 22, 14, OUTLINE)
    a.rect(8, 2, 20, 12, (40, 150, 80, 255))
    a.rect(16, 4, 4, 8, WHITE)
    a.rect(12, 6, 12, 4, WHITE)
    return a.finish()


def cable_reel():
    a = Art(54, 50)
    a.ellipse(4, 44, 46, 6, (60, 60, 56, 255))
    # stand
    for x in (6, 44):
        a.line((x, 46), (x + 2, 26), OUTLINE, 3)
    a.rect(3, 44, 48, 4, OUTLINE)
    a.hline(4, 45, 46, STEEL_L)
    # drum flange
    a.ellipse(7, 3, 40, 42, OUTLINE)
    a.ellipse(8, 4, 38, 40, WOOD)
    a.ellipse(10, 6, 34, 36, WOOD_L)
    a.ellipse(13, 9, 28, 30, (40, 40, 40, 255))
    for r in range(13, 15):
        a.ellipse(27 - r, 24 - r, 2 * r, 2 * r, None, outline=BLACK)
    a.ellipse(19, 15, 16, 18, WOOD_D)
    a.ellipse(23, 19, 8, 10, OUTLINE)
    a.rect(26, 22, 2, 4, STEEL_H)
    for ang in ((27, 7), (27, 40), (10, 24), (44, 24)):
        a.px(ang[0], ang[1], WOOD_D)
    # cable tail
    a.line((40, 34), (50, 42), BLACK, 3)
    a.rect(49, 40, 4, 4, AMBER)
    return a.finish()


def mv_equipment():
    a = Art(78, 66)
    a.plinth(1, 60, 76, 5)
    a.cabinet(3, 14, 72, 47, None, (GREEN, GREEN_L, GREEN_D, GREEN_H), roof_h=5)
    for i in range(3):
        x = 7 + i * 22
        a.door(x, 23, 20, 33, (GREEN, GREEN_L, GREEN_D))
        a.plate(x + 4, 26, 12, 4, WHITE)
        a.lamp(x + 5, 34, AMBER if i else GREEN_LED)
        a.lamp(x + 12, 34, RED if i == 1 else AMBER)
        a.louver(x + 4, 46, 12, 6, GREEN_D, OUTLINE)
    a.warning(39, 15)
    for x in (16, 38, 60):
        a.insulator(x, 3, 12)
    a.hazard(3, 57, 72, 3)
    return a.finish()


def hydrant():
    a = Art(38, 46)
    a.ellipse(2, 40, 34, 6, (60, 60, 56, 255))
    # pillar hydrant
    a.rect(6, 14, 14, 28, OUTLINE)
    a.rect(7, 15, 12, 26, RED)
    a.vline(8, 15, 26, RED_L)
    a.vline(17, 15, 26, RED_D)
    a.ellipse(5, 8, 16, 10, OUTLINE)
    a.ellipse(6, 9, 14, 8, RED)
    a.rect(10, 4, 6, 6, OUTLINE)
    a.rect(11, 5, 4, 4, RED_L)
    a.rect(2, 22, 22, 7, OUTLINE)
    a.rect(3, 23, 20, 5, RED)
    a.rect(1, 23, 3, 5, GREY_H)
    a.rect(22, 23, 3, 5, GREY_H)
    a.rect(5, 38, 16, 4, OUTLINE)
    a.hline(6, 39, 14, RED_D)
    # post indicator valve
    a.rect(27, 10, 8, 32, OUTLINE)
    a.rect(28, 11, 6, 30, RED)
    a.vline(28, 11, 30, RED_L)
    a.rect(26, 14, 10, 6, OUTLINE)
    a.rect(27, 15, 8, 4, WHITE)
    a.hline(28, 16, 6, BLACK)
    a.rect(29, 6, 4, 5, OUTLINE)
    a.px(30, 7, RED_L)
    return a.finish()


def truck_scale():
    a = Art(96, 42)
    # weighbridge deck with ramps
    a.rect(2, 22, 92, 18, OUTLINE)
    a.bevel(3, 23, 90, 16, CONC, CONC_L, CONC_D)
    a.rect(12, 24, 72, 14, OUTLINE)
    a.bevel(13, 25, 70, 12, STEEL, STEEL_L, STEEL_D)
    for x in range(16, 82, 6):
        a.vline(x, 26, 10, STEEL_D)
    a.hazard(13, 25, 70, 2)
    a.hazard(13, 35, 70, 2)
    for x in (4, 86):
        a.rect(x, 26, 6, 11, CONC_D)
        for yy in range(27, 36, 2):
            a.hline(x + 1, yy, 4, CONC)
    # indicator post and display
    a.rect(4, 2, 4, 22, OUTLINE)
    a.vline(5, 3, 20, STEEL_L)
    a.vline(6, 3, 20, STEEL)
    a.rect(0, 2, 16, 11, OUTLINE)
    a.bevel(1, 3, 14, 9, STEEL_D, STEEL, OUTLINE)
    a.rect(3, 5, 10, 5, (20, 40, 24, 255))
    a.hline(4, 7, 8, GREEN_LED)
    a.lamp(90, 16, RED)
    a.rect(90, 19, 2, 4, OUTLINE)
    return a.finish()


def mv_termination():
    a = Art(62, 70)
    a.plinth(1, 64, 60, 5)
    # steel frame
    for x in (5, 54):
        a.rect(x, 18, 4, 47, OUTLINE)
        a.vline(x + 1, 19, 45, STEEL_L)
        a.vline(x + 2, 19, 45, STEEL)
    a.rect(4, 18, 55, 5, OUTLINE)
    a.bevel(5, 19, 53, 3, STEEL_L, STEEL_H, STEEL)
    a.rect(4, 40, 55, 4, OUTLINE)
    a.hline(5, 41, 53, STEEL)
    # three cable terminations: porcelain sheds over black cables
    for i in range(3):
        x = 17 + i * 13
        a.insulator(x, 4, 15)
        a.rect(x, 23, 3, 41, OUTLINE)
        a.vline(x + 1, 23, 41, BLACK)
        a.rect(x - 1, 32, 5, 6, OUTLINE)
        a.rect(x, 33, 3, 4, RED if i == 0 else (YELLOW if i == 1 else BLUE))
    a.rect(20, 46, 24, 10, OUTLINE)
    a.rect(21, 47, 22, 8, YELLOW)
    a.warning(32, 47)
    return a.finish()


def diagnostic_station():
    a = Art(48, 58)
    a.rect(4, 52, 6, 6, OUTLINE)
    a.rect(38, 52, 6, 6, OUTLINE)
    a.rect(5, 53, 4, 4, STEEL_D)
    a.rect(39, 53, 4, 4, STEEL_D)
    a.cabinet(3, 26, 42, 28, None, (BLUE_D, BLUE, OUTLINE, BLUE_L), roof_h=3)
    a.rect(7, 33, 34, 7, OUTLINE)
    a.bevel(8, 34, 32, 5, STEEL, STEEL_L, STEEL_D)
    a.rect(7, 42, 34, 8, OUTLINE)
    a.bevel(8, 43, 32, 6, STEEL, STEEL_L, STEEL_D)
    a.hline(20, 46, 8, GREY_H)
    a.hline(20, 36, 8, GREY_H)
    # monitor with a waveform
    a.rect(8, 4, 32, 21, OUTLINE)
    a.bevel(9, 5, 30, 19, STEEL_D, STEEL, OUTLINE)
    a.rect(11, 7, 26, 14, (12, 30, 24, 255))
    pts = [(11, 15), (15, 15), (17, 10), (19, 19), (21, 12), (24, 15), (28, 15), (30, 11), (32, 17), (36, 15)]
    for p, q in zip(pts, pts[1:]):
        a.line(p, q, GREEN_LED)
    a.rect(22, 24, 4, 3, OUTLINE)
    # probe leads
    a.line((44, 30), (46, 44), RED, 1)
    a.line((43, 30), (45, 46), BLACK, 1)
    a.lamp(38, 29, GREEN_LED)
    return a.finish()


def weather_station():
    a = Art(36, 72)
    a.plinth(5, 66, 26, 5)
    # tripod legs
    a.line((18, 30), (8, 66), OUTLINE, 2)
    a.line((18, 30), (28, 66), OUTLINE, 2)
    a.line((18, 30), (18, 66), STEEL, 2)
    a.rect(16, 10, 4, 52, OUTLINE)
    a.vline(17, 11, 50, STEEL_H)
    a.vline(18, 11, 50, STEEL)
    # cup anemometer
    a.hline(9, 5, 19, OUTLINE)
    for x in (7, 26):
        a.rect(x, 3, 4, 4, OUTLINE)
        a.rect(x + 1, 4, 2, 2, WHITE)
    a.rect(16, 2, 4, 9, OUTLINE)
    a.rect(17, 3, 2, 7, GREY_H)
    # wind vane
    a.hline(19, 15, 13, OUTLINE)
    a.rect(29, 12, 5, 7, OUTLINE)
    a.rect(30, 13, 3, 5, RED)
    # radiation shield and solar panel
    a.rect(8, 22, 9, 10, OUTLINE)
    for yy in range(23, 31, 2):
        a.hline(9, yy, 7, WHITE)
    a.rect(20, 34, 13, 9, OUTLINE)
    a.rect(21, 35, 11, 7, GLASS)
    a.hline(21, 38, 11, GLASS_L)
    a.vline(26, 35, 7, GLASS_L)
    # logger box
    a.rect(11, 46, 14, 11, OUTLINE)
    a.bevel(12, 47, 12, 9, GREY_L, GREY_H, GREY)
    a.led(15, 50, GREEN_LED)
    return a.finish()


def power_service():
    a = Art(54, 62)
    a.plinth(1, 56, 52, 5)
    a.cabinet(4, 8, 46, 49, None, (GREY_L, GREY_H, GREY, WHITE), roof_h=4)
    a.door(8, 16, 18, 36, (GREY_L, GREY_H, GREY))
    # meter windows
    for y in (19, 33):
        a.ellipse(9, y, 14, 11, OUTLINE)
        a.ellipse(10, y + 1, 12, 9, GLASS)
        a.ellipse(12, y + 2, 7, 4, GLASS_L)
        a.px(15, y + 6, OUTLINE)
    a.door(28, 16, 18, 36, (GREY_L, GREY_H, GREY))
    a.warning(37, 20)
    a.lamp(33, 32, AMBER)
    a.lamp(39, 32, GREEN_LED)
    a.plate(31, 40, 12, 5)
    # service conduits
    for x in (14, 24, 40):
        a.pipe_v(x, 0, 9, GREY_H, GREY)
    return a.finish()


def cooling_service():
    # Pump skid: twin pumps, header pipes in cyan and valves.
    a = Art(74, 52)
    a.skid(1, 46, 72, 5)
    a.pipe_h(2, 12, 70, CYAN, (40, 140, 150, 255))
    a.pipe_h(2, 22, 70, (60, 170, 220, 255), (30, 100, 150, 255))
    for x in (12, 42):
        a.pipe_v(x + 6, 14, 14, CYAN, (40, 140, 150, 255))
        a.rect(x, 26, 18, 18, OUTLINE)
        a.bevel(x + 1, 27, 16, 16, BLUE, BLUE_L, BLUE_D)
        a.ellipse(x + 3, 29, 12, 12, OUTLINE)
        a.ellipse(x + 4, 30, 10, 10, BLUE_D)
        a.rect(x + 8, 34, 2, 2, GREY_H)
    for x in (6, 34, 64):
        a.rect(x - 2, 7, 6, 4, OUTLINE)
        a.hline(x - 1, 8, 4, RED)
        a.vline(x, 9, 3, OUTLINE)
    a.cabinet(62, 28, 10, 18, None, roof_h=2)
    a.lamp(66, 33, GREEN_LED)
    return a.finish()


def washdown_station():
    a = Art(54, 52)
    # drain pad with a grate
    a.rect(1, 42, 52, 9, OUTLINE)
    a.bevel(2, 43, 50, 7, CONC, CONC_L, CONC_D)
    a.rect(30, 44, 16, 4, OUTLINE)
    for x in range(31, 45, 2):
        a.vline(x, 45, 2, STEEL)
    # hose cabinet with a reel
    a.cabinet(4, 6, 24, 38, None, (RED, RED_L, RED_D, RED_L), roof_h=3)
    a.ellipse(7, 13, 18, 18, OUTLINE)
    a.ellipse(8, 14, 16, 16, (230, 200, 60, 255))
    for r in (6, 4):
        a.ellipse(16 - r, 22 - r, 2 * r, 2 * r, None, outline=YELLOW_D)
    a.rect(14, 20, 4, 4, OUTLINE)
    a.plate(8, 34, 16, 5, WHITE)
    # standpipe, valve and hose loop
    a.pipe_v(36, 8, 35, GREY_H, GREY)
    a.rect(33, 16, 10, 4, OUTLINE)
    a.hline(34, 17, 8, RED)
    a.line((28, 30), (44, 28), (60, 60, 60, 255), 2)
    a.line((44, 28), (48, 38), (60, 60, 60, 255), 2)
    a.rect(46, 36, 5, 5, OUTLINE)
    a.rect(47, 37, 3, 3, YELLOW)
    return a.finish()


def pump():
    a = Art(66, 42)
    a.skid(1, 36, 64, 5)
    # motor with cooling fins
    a.rect(4, 14, 26, 20, OUTLINE)
    a.bevel(5, 15, 24, 18, BLUE, BLUE_L, BLUE_D)
    for x in range(7, 28, 3):
        a.vline(x, 16, 16, BLUE_D)
    a.rect(2, 17, 3, 14, OUTLINE)
    a.rect(14, 9, 8, 6, OUTLINE)
    a.bevel(15, 10, 6, 4, GREY_L, GREY_H, GREY)
    # coupling guard and volute
    a.rect(29, 19, 8, 11, OUTLINE)
    a.rect(30, 20, 6, 9, YELLOW)
    a.ellipse(36, 12, 22, 22, OUTLINE)
    a.ellipse(37, 13, 20, 20, BLUE)
    a.ellipse(39, 15, 12, 12, BLUE_L)
    a.ellipse(42, 18, 8, 8, BLUE_D)
    # suction and discharge flanges
    a.pipe_v(46, 0, 14, GREY_H, GREY)
    a.rect(42, 4, 12, 3, OUTLINE)
    a.pipe_h(56, 26, 10, GREY_H, GREY)
    a.rect(58, 22, 3, 10, OUTLINE)
    a.lamp(9, 6, GREEN_LED)
    a.vline(10, 9, 6, OUTLINE)
    return a.finish()


def salt_storage():
    # Brine-maker salt bin: a hopper on legs with salt showing at the top.
    a = Art(60, 58)
    a.plinth(2, 52, 56, 5)
    for x in (8, 48):
        a.rect(x, 34, 4, 19, OUTLINE)
        a.vline(x + 1, 35, 17, STEEL_L)
        a.vline(x + 2, 35, 17, STEEL)
    # hopper body
    a.rect(4, 8, 52, 24, OUTLINE)
    a.bevel(5, 9, 50, 22, GREY_L, GREY_H, GREY)
    for x in range(10, 52, 8):
        a.vline(x, 10, 20, GREY)
    a.d.polygon([(6, 31), (54, 31), (36, 45), (24, 45)], fill=OUTLINE)
    a.d.polygon([(8, 32), (52, 32), (35, 44), (25, 44)], fill=GREY)
    a.rect(26, 44, 8, 6, OUTLINE)
    a.rect(27, 45, 6, 4, STEEL)
    # salt heap at the open top
    a.ellipse(7, 2, 46, 12, OUTLINE)
    a.ellipse(8, 3, 44, 10, (236, 232, 220, 255))
    a.ellipse(16, 4, 20, 5, WHITE)
    for x, y in ((12, 8), (30, 9), (42, 7), (24, 7)):
        a.px(x, y, (196, 192, 180, 255))
    a.plate(20, 18, 20, 6, BLUE_L)
    a.hline(23, 20, 14, WHITE)
    return a.finish()


def trench():
    # Covered cable trench: checker-plate lids in a concrete kerb, an open
    # end showing the cable tray, and a yellow route marker.
    a = Art(92, 34)
    a.rect(2, 12, 84, 20, OUTLINE)
    a.bevel(3, 13, 82, 18, CONC, CONC_L, CONC_D)
    for i in range(4):
        x = 6 + i * 16
        a.rect(x, 15, 15, 14, OUTLINE)
        a.bevel(x + 1, 16, 13, 12, STEEL_L, STEEL_H, STEEL)
        for yy in range(17, 27, 3):
            for xx in range(x + 2 + (yy % 2), x + 13, 3):
                a.px(xx, yy, STEEL_D)
        a.rect(x + 5, 21, 5, 2, OUTLINE)
    # open end: cable tray with cables
    a.rect(70, 15, 13, 14, BLACK)
    a.hline(71, 22, 11, STEEL_L)
    for i, c in enumerate((RED, BLACK, BLUE, YELLOW_D)):
        a.rect(72 + i * 3, 19, 2, 3, c)
    a.hazard(70, 15, 13, 2)
    # marker post
    a.rect(86, 2, 5, 28, OUTLINE)
    a.rect(87, 3, 3, 26, YELLOW)
    a.rect(87, 8, 3, 3, BLACK)
    return a.finish()


def security_firewall():
    a = Art(48, 66)
    a.plinth(1, 60, 46, 5)
    a.cabinet(4, 4, 40, 57, None, (STEEL_D, STEEL, OUTLINE, STEEL_L), roof_h=4)
    # glass door over rack units with blinking ports
    a.rect(8, 11, 32, 46, OUTLINE)
    a.rect(9, 12, 30, 44, (24, 34, 42, 255))
    for i in range(7):
        y = 14 + i * 6
        a.rect(10, y, 28, 5, OUTLINE)
        a.bevel(11, y + 1, 26, 3, STEEL, STEEL_L, STEEL_D)
        for k in range(4):
            a.px(13 + k * 2, y + 2, GREEN_LED if (i + k) % 3 else AMBER)
        a.px(33, y + 2, CYAN if i % 2 else RED)
    a.line((10, 13), (20, 55), (90, 130, 150, 255))
    a.vline(38, 30, 8, GREY_H)
    a.plate(14, 0, 20, 5, RED)
    return a.finish()


def cctv():
    a = Art(30, 72)
    a.plinth(5, 66, 20, 5)
    a.rect(13, 12, 4, 55, OUTLINE)
    a.vline(14, 13, 53, STEEL_H)
    a.vline(15, 13, 53, STEEL)
    # camera housing on a bracket, IR lamp underneath
    a.rect(14, 8, 3, 6, OUTLINE)
    a.rect(1, 3, 22, 9, OUTLINE)
    a.bevel(2, 4, 20, 7, WHITE, WHITE, GREY_L)
    a.rect(0, 5, 3, 6, OUTLINE)
    a.rect(0, 6, 2, 4, GLASS)
    a.hline(4, 3, 18, OUTLINE)
    a.rect(4, 12, 8, 4, OUTLINE)
    a.rect(5, 13, 6, 2, (120, 30, 30, 255))
    a.lamp(19, 6, RED)
    # junction box
    a.rect(16, 40, 10, 12, OUTLINE)
    a.bevel(17, 41, 8, 10, GREY_L, GREY_H, GREY)
    a.led(19, 44, GREEN_LED)
    return a.finish()


def oil_water_separator():
    a = Art(84, 46)
    a.rect(1, 34, 82, 11, OUTLINE)
    a.bevel(2, 35, 80, 9, CONC, CONC_L, CONC_D)
    # saddles and horizontal vessel
    for x in (14, 62):
        a.rect(x, 30, 8, 7, OUTLINE)
        a.rect(x + 1, 31, 6, 5, STEEL)
    a.tank_h(4, 10, 76, 24, GREEN, GREEN_L, GREEN_D)
    # access manways
    for x in (20, 48):
        a.rect(x, 4, 12, 8, OUTLINE)
        a.bevel(x + 1, 5, 10, 6, GREEN_L, GREEN_H, GREEN)
        a.ellipse(x - 1, 2, 14, 5, OUTLINE)
        a.ellipse(x, 3, 12, 3, GREY_L)
    # inlet and outlet
    a.pipe_h(0, 18, 6, GREY_H, GREY)
    a.pipe_h(78, 24, 6, GREY_H, GREY)
    a.plate(34, 16, 12, 5, YELLOW)
    a.lamp(70, 14, AMBER)
    return a.finish()


def statcom():
    # Power-electronics container with heat exchangers on the roof.
    a = Art(94, 62)
    a.plinth(1, 56, 92, 5)
    a.cabinet(3, 18, 88, 39, None, (GREY_L, GREY_H, GREY, WHITE), roof_h=4)
    for i in range(3):
        x = 7 + i * 22
        a.door(x, 26, 20, 26, (GREY_L, GREY_H, GREY))
        a.lamp(x + 5, 30, GREEN_LED)
        a.plate(x + 4, 36, 10, 4)
    a.louver(73, 26, 14, 26, GREY, BLACK)
    a.warning(58, 27)
    a.rect(5, 2, 84, 17, OUTLINE)
    a.bevel(6, 3, 82, 15, STEEL, STEEL_L, STEEL_D)
    for i in range(4):
        a.fan(16 + i * 21, 10, 6)
    a.hazard(3, 54, 88, 2)
    return a.finish()


def fiber_pedestal():
    a = Art(30, 46)
    a.plinth(2, 40, 26, 5)
    a.rect(7, 6, 16, 35, OUTLINE)
    a.bevel(8, 7, 14, 33, GREEN, GREEN_L, GREEN_D)
    a.ellipse(6, 2, 18, 9, OUTLINE)
    a.ellipse(7, 3, 16, 7, GREEN_L)
    a.ellipse(10, 4, 8, 3, GREEN_H)
    a.rect(10, 13, 10, 20, GREEN_D)
    a.rect(11, 14, 8, 18, GREEN)
    a.rect(17, 22, 2, 4, GREY_H)
    a.plate(10, 34, 10, 4, (240, 140, 40, 255))
    a.led(12, 16, CYAN)
    a.led(15, 16, GREEN_LED)
    # orange fibre duct
    a.rect(22, 30, 6, 11, OUTLINE)
    a.rect(23, 31, 4, 9, (240, 140, 40, 255))
    return a.finish()


def gate_control():
    # Gate operator and boom barrier.
    a = Art(74, 52)
    a.plinth(1, 46, 24, 5)
    a.cabinet(3, 16, 20, 31, None, (YELLOW, (252, 226, 120, 255), YELLOW_D, (252, 236, 160, 255)), roof_h=3)
    a.rect(7, 23, 12, 7, OUTLINE)
    a.rect(8, 24, 10, 5, (20, 40, 24, 255))
    a.hline(9, 26, 6, GREEN_LED)
    a.lamp(12, 34, RED)
    a.plate(7, 39, 12, 4, WHITE)
    # boom arm, red and white
    a.rect(20, 18, 54, 6, OUTLINE)
    for i in range(21, 73):
        c = RED if ((i - 21) // 8) % 2 == 0 else WHITE
        a.px(i, 19, c)
        a.px(i, 20, c)
        a.px(i, 21, c)
        a.px(i, 22, (130, 26, 26, 255) if c == RED else GREY_L)
    a.rect(18, 17, 6, 8, OUTLINE)
    a.rect(19, 18, 4, 6, STEEL_L)
    # warning beacon and card reader post
    a.rect(9, 9, 8, 8, OUTLINE)
    a.rect(10, 10, 6, 6, AMBER)
    a.rect(11, 10, 2, 2, WHITE)
    a.rect(64, 26, 5, 22, OUTLINE)
    a.vline(65, 27, 20, STEEL_L)
    a.vline(66, 27, 20, STEEL)
    a.rect(61, 24, 11, 8, OUTLINE)
    a.bevel(62, 25, 9, 6, STEEL_D, STEEL, OUTLINE)
    a.led(64, 27, GREEN_LED)
    a.rect(62, 46, 9, 4, OUTLINE)
    return a.finish()


def telecom():
    # Lattice mast with panel antennas and a microwave dish over a cabinet.
    a = Art(56, 72)
    a.plinth(1, 66, 54, 5)
    # lattice mast
    for x in (13, 21):
        a.vline(x, 4, 52, OUTLINE)
        a.vline(x + 1, 4, 52, STEEL_L)
    for y in range(6, 56, 6):
        a.line((14, y), (21, y + 6), STEEL, 1)
        a.line((21, y), (14, y + 6), STEEL, 1)
        a.hline(13, y, 10, OUTLINE)
    a.lamp(17, 1, RED)
    # panel antennas
    for x in (6, 25):
        a.rect(x, 8, 6, 16, OUTLINE)
        a.bevel(x + 1, 9, 4, 14, WHITE, WHITE, GREY_L)
    a.ellipse(24, 28, 12, 12, OUTLINE)
    a.ellipse(25, 29, 10, 10, GREY_H)
    a.ellipse(27, 31, 6, 6, WHITE)
    # equipment cabinet
    a.cabinet(28, 38, 26, 29, None, (GREY_L, GREY_H, GREY, WHITE), roof_h=3)
    a.door(31, 44, 20, 19, (GREY_L, GREY_H, GREY))
    a.lamp(35, 48, GREEN_LED)
    a.lamp(41, 48, AMBER)
    a.louver(34, 54, 14, 5, GREY, BLACK)
    # feeder cables
    a.line((22, 40), (30, 44), BLACK, 2)
    return a.finish()


def compressed_air():
    a = Art(66, 60)
    a.plinth(1, 54, 64, 5)
    # vertical receiver tank
    a.cylinder(4, 4, 18, 51, GREY_L, GREY_H, GREY)
    a.plate(7, 22, 12, 6, YELLOW)
    a.ellipse(8, 32, 8, 8, OUTLINE)
    a.ellipse(9, 33, 6, 6, WHITE)
    a.px(12, 35, RED)
    a.rect(11, 1, 4, 5, OUTLINE)
    a.rect(12, 2, 2, 3, RED)
    # compressor package
    a.cabinet(26, 18, 38, 37, None, (BLUE, BLUE_L, BLUE_D, BLUE_L), roof_h=4)
    a.louver(30, 26, 16, 22, BLUE_D, OUTLINE)
    a.rect(49, 26, 11, 9, OUTLINE)
    a.rect(50, 27, 9, 7, (20, 40, 24, 255))
    a.hline(51, 29, 6, GREEN_LED)
    a.lamp(51, 39, GREEN_LED)
    a.lamp(56, 39, AMBER)
    a.pipe_h(20, 46, 8, GREY_H, GREY)
    a.pipe_v(36, 8, 11, GREY_H, GREY)
    a.pipe_h(13, 8, 24, GREY_H, GREY)
    return a.finish()


def drain():
    # Stormwater catch basin: cast grate in a concrete apron with a kerb
    # and a marker bollard so it reads from the overview camera.
    a = Art(48, 32)
    a.rect(2, 12, 40, 19, OUTLINE)
    a.bevel(3, 13, 38, 17, CONC, CONC_L, CONC_D)
    a.rect(3, 13, 38, 3, CONC_L)
    a.rect(9, 17, 26, 11, OUTLINE)
    a.rect(10, 18, 24, 9, BLACK)
    for x in range(11, 34, 3):
        a.vline(x, 18, 9, STEEL_L)
    a.hline(10, 22, 24, STEEL)
    a.px(30, 24, (40, 90, 140, 255))
    a.px(16, 20, (40, 90, 140, 255))
    # marker bollard
    a.rect(40, 2, 7, 28, OUTLINE)
    a.rect(41, 3, 5, 26, YELLOW)
    a.vline(41, 3, 26, (252, 232, 140, 255))
    a.rect(41, 8, 5, 3, BLACK)
    a.rect(41, 17, 5, 3, BLACK)
    return a.finish()


ITEMS = {
    "ats": ats, "handhole": handhole, "bollards": bollards,
    "cooling_unit": cooling_unit, "electrical_unit": electrical_unit, "energy_unit": energy_unit,
    "harmonic_filter": harmonic_filter, "bench": bench, "lightning_protection": lightning_protection,
    "load_bank": load_bank, "eyewash": eyewash, "cable_reel": cable_reel,
    "mv_equipment": mv_equipment, "hydrant": hydrant, "truck_scale": truck_scale,
    "mv_termination": mv_termination, "diagnostic_station": diagnostic_station, "weather_station": weather_station,
    "power_service": power_service, "cooling_service": cooling_service, "washdown_station": washdown_station,
    "pump": pump, "salt_storage": salt_storage, "trench": trench,
    "security_firewall": security_firewall, "cctv": cctv, "oil_water_separator": oil_water_separator,
    "statcom": statcom, "fiber_pedestal": fiber_pedestal, "gate_control": gate_control,
    "telecom": telecom, "compressed_air": compressed_air, "drain": drain,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in ITEMS.items():
        img = fn()
        assert img.width <= 96 and img.height <= 72, (name, img.size)
        img.save(OUT / f"{name}.png", optimize=True)
    print(f"wrote {len(ITEMS)} site props to {OUT}")


if __name__ == "__main__":
    main()
